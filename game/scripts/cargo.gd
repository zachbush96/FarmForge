extends RefCounted
# Cider Hollow cargo, CC0-1.0. Only the simulation owns items and money.
# A flight hides its committed quantity at the destination until landing.
# All stacks share one MultiMesh per type, including the moving pieces.

const MAX_FLIGHTS = 16
const MAX_CHIPS = 40
const BUNDLE = 5
const TOWER_HEIGHT = 8.35
const PRODUCE = ["corn", "wheat", "flour", "carrot", "tomato"]
const PURCHASES_META = &"carried_produce"

class Pile:
 var base: Transform3D
 var inventory: Dictionary
 var limit: int
 var cols: int
 var rows: int
 var stride: Vector3
 var size: float
 var bundle: int
 var carried: bool
 var height_limit := 2.65
 var underneath := 0.0
 var layers: Array[String] = []
 var counts := {}
 var landing := 0.0
 var lean := Vector3.ZERO
 var sway := Vector3.ZERO
 var last := Vector3.ZERO
 var shoulder := 1.0
 var lean_offset := 0.0

 func _init(top:Vector3, yaw:float, cap:int, grid:Vector2i, spacing:Vector3, scale:float, cash:=false, moving:=false):
  base = Transform3D(Basis(Vector3.UP, yaw), top)
  limit = cap
  cols = grid.x
  rows = grid.y
  stride = spacing
  size = scale
  bundle = BUNDLE if cash else 1
  carried = moving
  if carried: height_limit = TOWER_HEIGHT

 # Preserve the pickup order of surviving layers. For extreme inventories
 # apportion a bounded number of layers, including every type present.
 func sync(visible:Dictionary):
  if counts == visible: return
  counts = visible.duplicate()
  var target := {}
  var total := 0
  for key in counts:
   var n := ceili(layer_count(int(counts[key])))
   if n > 0:
    target[key] = n
    total += n
  if total > limit:
   var space := limit - target.size()
   var remaining := total - target.size()
   for key in target:
    var extra := int(target[key]) - 1
    var scaled := roundi(float(extra) * space / remaining) if remaining > 0 else 0
    target[key] = 1 + scaled
    space -= scaled
    remaining -= extra
  var cursor := 0
  for key in layers:
   if target.get(key, 0) <= 0: continue
   layers[cursor] = key
   cursor += 1
   target[key] -= 1
  layers.resize(cursor)
  for key in target:
   for i in range(target[key]): layers.append(key)

 func step() -> float:
  # Only compress very tall loads. Single layers retain their silhouette.
  var rows_used := ceili(float(layers.size()) / (cols * rows))
  return minf(stride.y, height_limit / maxi(1, rows_used))

 func layer_count(n:int)->float:
  # Start with $5 bands. Banknotes get higher denominations as the wallet
  # grows, leaving room above them for a readable, moving stack of crops.
  if carried and bundle>1 and n>60:
   return minf(limit,12.+log(float(n)/60.)/log(3.))
  return float(n)/bundle

 func last_fraction() -> float:
  if bundle==1 or layers.is_empty(): return 1.0
  return clampf(layer_count(counts.get("cash",0))-layers.size()+1.,.25,1.0)

 func tower_top() -> float:
  if layers.is_empty(): return underneath
  return underneath + (layers.size()-1 + last_fraction()) * step()

 func pose(index:int) -> Transform3D:
  index = clampi(index, 0, limit - 1)
  var level := floori(float(index) / (cols * rows))
  var offset := Vector3(
   (index % cols - (cols - 1) * .5) * stride.x,
   underneath + (level + .5) * step(),
   (floori(float(index) / cols) % rows - (rows - 1) * .5) * stride.z
  )
  # A partly filled money band visibly thins as individual dollars move.
  var fraction := 1.0
  if bundle > 1 and index == layers.size()-1:
   fraction = last_fraction()
   offset.y -= step() * .5 * (1 - fraction)
  var pressure := landing * maxf(0, 1.0 - (layers.size() - index - 1) * .22)
  var frame := base
  frame.origin = base * offset
  if carried:
   var t := clampf(offset.y / 6.0, 0.0, 1.35)
   frame.origin += lean * t * (t + .45)
   var axis := Vector3.UP.cross(lean)
   if axis.length_squared() > .00001:
    frame.basis = Basis(axis.normalized(), lean.length() * t * .17) * frame.basis
  # A little alternating twist separates individual items even end-on.
  frame.basis = frame.basis.rotated(Vector3.UP, (.039 if index % 2 else -.039))
  frame.basis = frame.basis.scaled_local(Vector3(1 + .08 * pressure, fraction * (step() / stride.y) * (1 - .10 * pressure), 1 + .08 * pressure) * size)
  return frame

class Flight:
 var kind: String
 var amount: int
 var target
 var start: Transform3D
 var pose: Transform3D
 var duration: float
 var age: float
 var lift: float
 var swing: float

var piles := {}
var batches := {}
var used := {}
var flights: Array[Flight] = []
var chips := []
var held := {}
var camera_yaw := 0.0
var serial := 0
var lot=null
var home_piles:Dictionary={}

func enter_valley(farm,property,origin:Vector3,fruit:Mesh,parcel:Mesh):
 clear()
 lot=property
 home_piles=piles
 piles={"player":home_piles.player,"wallet":home_piles.wallet,"worker":home_piles.worker}
 piles.market=Pile.new(origin+Vector3(-5,1.05,6),0,48,Vector2i(3,2),Vector3(.74,.26,.44),.81)
 piles.market.height_limit=1.68
 piles.till=Pile.new(origin+Vector3(-1.75,.66,6),0,36,Vector2i(2,2),Vector3(.706,.188,.464),.8,true)
 register_pile("pallet",origin+Vector3(7.1,.17,5.9),lot.pallet)
 piles.pallet.height_limit=2.08
 for key in ["harvest","parcel"]:
  var mesh=fruit if key=="harvest" else parcel
  if batches.has(key): batches[key].mesh=mesh
  else: _batch(farm,key,mesh)
 tick(farm,0)

func leave_valley():
 if lot==null: return
 clear()
 lot=null
 piles=home_piles
 home_piles={}
 clear()

func setup(farm, counter_top:Vector3, till_top:Vector3, counter_yaw:float=0.0):
 piles.player = Pile.new(Vector3.ZERO, 0, 32, Vector2i.ONE, Vector3(0,.351,0), 1, false, true)
 piles.wallet = Pile.new(Vector3.ZERO, 0, 32, Vector2i.ONE, Vector3(0,.251,0), 1, true, true)
 piles.worker = Pile.new(Vector3.ZERO, 0, 20, Vector2i.ONE, Vector3(0,.315,0), .90, false, true)
 piles.market = Pile.new(counter_top, counter_yaw, 100, Vector2i(3,2), Vector3(.765,.255,.43), .77)
 # Keep the hired cashier visible behind a fully stocked counter.
 piles.market.height_limit = 1.57
 piles.till = Pile.new(till_top, counter_yaw, 36, Vector2i(2,2), Vector3(.706,.188,.464), .80, true)
 _models(farm)
 tick(farm, 0)

func register_pile(id:String, top:Vector3, inventory:Dictionary, yaw:float=0.0):
 var pile := Pile.new(top, yaw, 48, Vector2i(3,4), Vector3(.779,.26,.476), .79)
 pile.inventory = inventory
 pile.sync(inventory)
 piles[id] = pile

func garden_checkout(counter_top:Vector3, till_top:Vector3):
 piles.garden_market = Pile.new(counter_top,0,36,Vector2i(2,2),Vector3(.77,.24,.43),.74)
 piles.garden_market.height_limit = 1.57
 piles.garden_till = Pile.new(till_top,0,36,Vector2i(2,2),Vector3(.706,.188,.464),.80,true)

func active_count() -> int:
 return flights.size()

func stack_height() -> float:
 var height := 0.0
 for id in ["player","wallet"]:
  if piles.has(id) and not piles[id].layers.is_empty():
   var p:Pile = piles[id]
   height = maxf(height, p.base.origin.y + p.tower_top())
 return height

func top_kind(id:String) -> String:
 return piles[id].layers.back() if piles.has(id) and not piles[id].layers.is_empty() else ""

func release(node:Node3D):
 held.erase(node)
 if is_instance_valid(node) and node.has_meta(PURCHASES_META): node.remove_meta(PURCHASES_META)
 for i in range(flights.size()-1,-1,-1):
  if is_same(flights[i].target, node): flights.remove_at(i)

func clear():
 for node in held.keys():
  if is_instance_valid(node): release(node)
 held.clear()
 flights.clear()
 chips.clear()
 for p in piles.values():
  p.layers.clear()
  p.counts.clear()
  p.lean = Vector3.ZERO
  p.sway = Vector3.ZERO
  p.last = Vector3.ZERO
  p.landing = 0
  p.shoulder = 1.0
  p.lean_offset = 0.0
  p.underneath = 0.0
  if p.carried: p.height_limit = TOWER_HEIGHT
 for batch in batches.values(): batch.visible_instance_count = 0

func _hand(node:Node3D, index:int) -> Transform3D:
 var hand := node.global_transform
 hand.origin = hand * Vector3(0, .99 + .247 * index, -.535)
 hand.basis = hand.basis.scaled_local(Vector3.ONE * .735)
 return hand

func _endpoint(point, index:int) -> Transform3D:
 if point is String and piles.has(point): return piles[point].pose(index)
 if point is Node3D and is_instance_valid(point): return _hand(point, index)
 return Transform3D(Basis(Vector3.UP,camera_yaw), point if point is Vector3 else Vector3.ZERO)

func _hold(target, kind:String):
 if not target is Node3D or not is_instance_valid(target) or kind == "cash": return
 if not held.has(target): held[target] = []
 if held[target].size() < 4: held[target].append(kind)
 target.set_meta(PURCHASES_META, true)

# If an item is sold or collected before its arrival, continue from its
# actual airborne position. There must never be two copies of that item.
func _take(point, kind:String, n:int) -> Transform3D:
 var pose := _endpoint(point, 0)
 if point is Vector3: return pose
 if point is String and piles.has(point):
  var p:Pile = piles[point]
  var index := p.layers.rfind(kind)
  if index >= 0:
   pose = p.pose(index)
   var rest := p.counts.duplicate()
   var take := mini(n, int(rest[kind]))
   rest[kind] -= take
   n -= take
   p.sync(rest)
 elif point is Node3D and held.has(point):
  var index:int = held[point].rfind(kind)
  if index >= 0:
   pose = _hand(point, index)
   held[point].remove_at(index)
   n -= 1
   if held[point].is_empty():
    held.erase(point)
    if point.has_meta(PURCHASES_META): point.remove_meta(PURCHASES_META)
 if n > 0:
  for flight in flights.duplicate():
   if not is_same(flight.target, point) or flight.kind != kind: continue
   pose = flight.pose
   var take := mini(n, flight.amount)
   flight.amount -= take
   if flight.amount == 0: flights.erase(flight)
   n -= take
   if n <= 0: break
 return pose

# Call after a checked transfer. Accounts are in dollars, goods in units.
# Endpoints are named piles, world positions, or moving actors' hands.
func move(farm, kind:String, source, target, amount:int=1):
 if amount <= 0 or (kind not in PRODUCE and kind != "cash" and not (lot and kind in ["harvest","parcel"])) or is_same(source,target): return
 if kind == "cash":
  if source is String and source == "player": source = "wallet"
  if target is String and target == "player": target = "wallet"
 var pieces := mini(8, ceili(float(amount) / (BUNDLE if kind == "cash" else 1)))
 var quiet:bool = farm.controls.reduced_motion
 if not quiet and source is Vector3 and ((kind in PRODUCE and kind != "flour") or (kind=="harvest" and target is String and target in ["player","pallet"])):
  _chaff(source)
 for i in range(pieces):
  var n := ceili(float(amount) / (pieces - i))
  amount -= n
  var start := _take(source, kind, n)
  if quiet or flights.size() >= MAX_FLIGHTS:
   _hold(target,kind)
   continue
  var flight := Flight.new()
  flight.kind = kind
  flight.amount = n
  flight.target = target
  flight.start = start
  flight.pose = start
  var distance := start.origin.distance_to(_endpoint(target,0).origin)
  var extra := clampf((distance - 3.0) / 10.0, 0, 1)
  flight.duration = .29 if kind == "cash" else .33 + extra * .19
  flight.age = -.045 * i
  flight.lift = .78 if kind == "cash" else .94 + extra * 1.15
  flight.swing = 1.0 if serial % 2 else -1.0
  serial += 1
  flights.append(flight)

func _follow(farm, p:Pile, node:Node3D, dt:float, calm:bool):
 var driving:bool = node == farm.player and farm.driving
 var carrier:Node3D = farm.tractor if driving else node
 var base := carrier.global_transform
 var top := base * (Vector3(0,1.05,1.2) if driving else Vector3(0,.83,.686))
 var body:Node3D = node.get_node_or_null("Body")
 if body and not driving: top.y += body.position.y*.80
 var screen := Basis(Vector3.UP, camera_yaw)
 var turn := screen.x.dot(base.basis.z)
 var toward := screen.z.dot(base.basis.z)
 # Move the carrying board to the outside shoulder when the load would
 # obscure the head. Hysteresis avoids flicker when running straight away.
 if absf(turn) > .23: p.shoulder = signf(turn)
 var reach := .69
 var clear := (p.shoulder * reach - turn * .686) * smoothstep(-.15,.26,toward)
 if driving: clear *= .56
 if calm or dt <= 0: p.lean_offset = clear
 else: p.lean_offset = move_toward(p.lean_offset,clear,dt * 8.2)
 top += screen.x * p.lean_offset
 p.base = Transform3D(Basis(Vector3.UP, camera_yaw + .28 * turn), top)
 var delta := top - p.last
 delta.y = 0
 p.last = top
 if calm or dt <= 0 or delta.length_squared() > 1.0:
  p.lean = Vector3.ZERO
  p.sway = Vector3.ZERO
  return
 # Damped tip response to acceleration and turning, stable on slow frames.
 var rest := (-delta / dt).limit_length(7) * .072
 var substeps := maxi(1, ceili(dt * 70))
 var h := dt / substeps
 for i in range(substeps):
  p.sway += ((rest - p.lean) * 148 - p.sway * 16) * h
  p.lean += p.sway * h
 p.lean = p.lean.limit_length(.55)

func _rack(p:Pile, driving:bool):
 var screen := Basis(Vector3.UP,camera_yaw)
 var extra := maxf(0,absf(p.lean_offset) - .29)
 var pos := p.base.origin - screen.x * signf(p.lean_offset) * extra * .5
 var width := .94 + extra
 if driving: width = maxf(1.0,width)
 _draw("rack",Transform3D(screen.scaled_local(Vector3(width,1,1)),pos-Vector3.UP*.06))

func _sync(farm, dt:float, calm:bool):
 piles.player.inventory = lot.pack if lot else farm.sim.bag
 piles.wallet.inventory = {"cash":farm.sim.money}
 piles.worker.inventory = {} if lot else farm.sim.worker_bag
 piles.market.inventory = lot.stock if lot else farm.sim.market
 piles.till.inventory = {"cash":lot.cash if lot else farm.sim.cash}
 if piles.has("garden_market"):
  piles.garden_market.inventory = farm.sim.garden_market
  piles.garden_till.inventory = {"cash":farm.sim.garden_cash}
 var pending := {}
 for flight in flights:
  var key = flight.target
  if key is String and piles.has(key):
   if not pending.has(key): pending[key] = piles[key].inventory.duplicate()
   pending[key][flight.kind] = maxi(0, int(pending[key].get(flight.kind,0)) - flight.amount)
 for key in piles:
  var pile:Pile = piles[key]
  pile.sync(pending.get(key,pile.inventory))
  pile.landing = 0.0 if calm else maxf(0,pile.landing - dt * 6.4)
 camera_yaw = farm.camera.global_rotation.y
 var goods:Pile = piles.player
 var wallet:Pile = piles.wallet
 _follow(farm, goods, farm.player, dt, calm)
 _follow(farm, piles.worker, farm.worker, dt, calm)
 # The wallet and the pack remain independent accounts. On the rack,
 # they form one continuous tower with the notes underneath the produce.
 wallet.base = goods.base
 wallet.lean = goods.lean
 var cash_height := wallet.layers.size() * wallet.stride.y
 var goods_height := goods.layers.size() * goods.stride.y
 var compression := TOWER_HEIGHT / maxf(TOWER_HEIGHT, cash_height + goods_height)
 wallet.height_limit = cash_height * compression if cash_height>0 else TOWER_HEIGHT
 goods.height_limit = goods_height * compression if goods_height>0 else TOWER_HEIGHT
 goods.underneath = wallet.tower_top()

func _render_flights():
 var reserved := {}
 for flight in flights:
  var target = flight.target
  var index := 0
  if target is String and piles.has(target):
   var pile:Pile = piles[target]
   reserved[target] = reserved.get(target,0) + flight.amount
   if pile.bundle > 1:
    index = ceili(pile.layer_count(pile.counts.get("cash",0) + reserved[target])) - 1
   else: index = pile.layers.size() + reserved[target] - 1
  elif target is Node3D:
   index = held.get(target,[]).size() + reserved.get(target,0)
   reserved[target] = reserved.get(target,0) + 1
  var end := _endpoint(target, index)
  var t := clampf(flight.age / flight.duration, 0, 1)
  var arc := t * (1 - t) * 4
  # A light roll marks the airborne phase. Land flush in the destination.
  var pose := flight.start.interpolate_with(end, t * t * (3 - 2 * t))
  pose.origin += (Vector3.UP * flight.lift + Vector3.RIGHT * flight.swing * .28) * arc
  if flight.kind == "cash":
   if target is Vector3:
    # A fan of notes remains visible on either side of the player's body.
    pose.origin += Basis(Vector3.UP,camera_yaw).x * (.69 * flight.swing * arc)
   pose.basis.y *= clampf(float(flight.amount)/BUNDLE,.45,1)
  pose.basis = pose.basis.rotated(Vector3.FORWARD, flight.swing * .72 * arc)
  pose.basis = pose.basis.scaled_local(Vector3.ONE * (1 + .20 * arc))
  if target is Vector3 and t > .73:
   pose.basis = pose.basis.scaled_local(Vector3.ONE * lerpf(1,.28,(t-.73)/.27))
  flight.pose = pose
  _draw(flight.kind, pose)

func _chaff(point:Vector3):
 for i in range(5):
  if chips.size() >= MAX_CHIPS: return
  var angle := i * TAU / 5 + serial * 1.3
  var velocity := Vector3(cos(angle)*1.55, 2.65-i*.27, sin(angle)*1.55)
  chips.append([point,velocity,0.0,angle])

func tick(farm, delta:float):
 var dt := clampf(delta, 0, .1) if is_finite(delta) else 0.0
 var calm:bool = farm.controls.reduced_motion
 if calm: chips.clear()
 for kind in batches: used[kind] = 0
 for i in range(flights.size()-1,-1,-1):
  var f := flights[i]
  f.age += dt
  if typeof(f.target) == TYPE_OBJECT and not is_instance_valid(f.target):
   flights.remove_at(i)
  elif calm or f.age >= f.duration:
   if f.target is String and piles.has(f.target): piles[f.target].landing = 1.0
   else: _hold(f.target, f.kind)
   flights.remove_at(i)
 _sync(farm,dt,calm)
 if not piles.player.layers.is_empty() or not piles.wallet.layers.is_empty():
  _rack(piles.player, farm.driving)
 if not piles.worker.layers.is_empty() and farm.worker.visible:
  _rack(piles.worker, false)
 for key in piles:
  if key == "worker" and not farm.worker.visible: continue
  var p:Pile = piles[key]
  for i in range(p.layers.size()): _draw(p.layers[i],p.pose(i))
 for node in held.keys():
  if not is_instance_valid(node):
   held.erase(node)
   continue
  if not node.visible: continue
  for i in range(held[node].size()): _draw(held[node][i], _hand(node,i))
 _render_flights()
 for i in range(chips.size()-1,-1,-1):
  var chip = chips[i]
  chip[2] += dt
  var t:float = chip[2]
  if t >= .36:
   chips.remove_at(i)
   continue
  var at:Vector3 = chip[0] + chip[1]*t + Vector3.DOWN*8.2*t*t
  var rot := Basis(Vector3.UP,chip[3]).rotated(Vector3.RIGHT,t*12)
  _draw("leaf",Transform3D(rot.scaled_local(Vector3.ONE*(1-t/.36)),at))
 for kind in batches: batches[kind].visible_instance_count = used[kind]

func _draw(kind:String, pose:Transform3D):
 if not batches.has(kind): return
 var batch:MultiMesh = batches[kind]
 var i:int = used[kind]
 if i >= batch.instance_count: return
 batch.set_instance_transform(i,pose)
 used[kind] = i + 1

func _batch(farm, kind:String, mesh:Mesh):
 var node := MultiMeshInstance3D.new()
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.mesh = mesh
 batch.instance_count = MAX_CHIPS if kind=="leaf" else 2 if kind=="rack" else 336
 batch.visible_instance_count = 0
 node.multimesh = batch
 node.name = "Cargo_" + kind
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 farm.add_child(node)
 batches[kind] = batch

# Keep the textured models intact. Center, turn and size the sheaves once.
func _cider_model(farm, kind:String, model_id:String, dimensions:Vector3, yaw:float):
 var model = farm.asset_model(model_id, farm)
 var parts:Array = model.find_children("*","MeshInstance3D",true,false) if model else []
 if parts.is_empty() or not parts[0].mesh:
  var fallback := BoxMesh.new()
  fallback.size = dimensions
  var material := StandardMaterial3D.new()
  material.albedo_color = Color({"corn":"ffc04d","wheat":"e69f32","flour":"fff2c5"}[kind])
  fallback.material = material
  _batch(farm,kind,fallback)
  if model: model.free()
  return
 var part:MeshInstance3D = parts[0]
 var source := part.mesh
 var box := source.get_aabb()
 var turn := Basis(Vector3.BACK, yaw)
 var tr := Transform3D(turn.scaled(dimensions / (turn * box.size).abs()), Vector3.ZERO)
 tr.origin = -(tr.basis * box.get_center())
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.append_from(source,0,tr)
 st.set_material(part.get_active_material(0))
 _batch(farm,kind,st.commit())
 model.free()

# Original runtime details share one vertex-painted surface per silhouette.
func _part(st:SurfaceTool, mesh:Mesh, pos:Vector3, size:Vector3, color:Color, rotation:=0.0):
 var points := mesh.get_faces()
 var tr := Transform3D(Basis(Vector3.BACK,rotation).scaled_local(size),pos)
 for i in range(0,points.size(),3):
  var a := tr * points[i]
  var b := tr * points[i+1]
  var c := tr * points[i+2]
  var normal := (c-a).cross(b-a).normalized()
  for point in [a,b,c]:
   st.set_normal(normal)
   st.set_color(color)
   st.add_vertex(point)

func _models(farm):
 _cider_model(farm,"corn","resource_corn",Vector3(.868,.34,.39),-PI*.5)
 _cider_model(farm,"wheat","resource_wheat_bundle",Vector3(.86,.338,.32),-PI*.5)
 _cider_model(farm,"flour","resource_flour_bag",Vector3(.47,.36,.377),0)
 var brick := BoxMesh.new()
 var round := SphereMesh.new()
 round.radial_segments = 8
 round.rings = 3
 var cone := CylinderMesh.new()
 cone.radial_segments = 8
 cone.top_radius = .50
 cone.bottom_radius = .06
 cone.height = 1
 var paint := StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo = true
 paint.vertex_color_is_srgb = true
 paint.roughness = .83
 for kind in ["cash","tomato","carrot","leaf","rack"]:
  var st := SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_material(paint)
  match kind:
   "rack":
    _part(st,brick,Vector3.ZERO,Vector3(1,.086,.451),Color("a0542d"))
    _part(st,brick,Vector3(0,.044,0),Vector3(1,.034,.469),Color("ecac54"))
    for i in [-1,1]:
     _part(st,brick,Vector3(i*.397,0,0),Vector3(.072,.107,.472),Color("81432c"))
   "cash":
    _part(st,brick,Vector3.ZERO,Vector3(.738,.174,.414),Color("16885c"))
    _part(st,brick,Vector3(0,.092,0),Vector3(.764,.038,.438),Color("77e657"))
    _part(st,brick,Vector3(0,.114,0),Vector3(.673,.016,.36),Color("21b751"))
    _part(st,brick,Vector3.ZERO,Vector3(.154,.239,.43),Color("fff0a3"))
    _part(st,brick,Vector3(0,.13,0),Vector3(.195,.022,.20),Color("fbb734"))
   "tomato":
    _part(st,round,Vector3.ZERO,Vector3(.458,.36,.426),Color("f23d35"))
    for i in [-1,1]:
     _part(st,round,Vector3(i*.073,.146,0),Vector3(.186,.06,.15),Color("7ab935"),i*.24)
   "carrot":
    _part(st,cone,Vector3(.063,0,0),Vector3(.358,.68,.329),Color("ff7b1b"),PI*.5)
    for i in [-1,1]:
     _part(st,round,Vector3(-.332,i*.039,0),Vector3(.262,.116,.115),Color("64b526"),-i*.348)
   "leaf":
    _part(st,round,Vector3.ZERO,Vector3(.09,.235,.048),Color("ffe268"))
  _batch(farm,kind,st.commit())
