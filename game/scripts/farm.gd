extends Node3D
# Scene coordinator. Cargo, the customer line and the pads visualize checked
# simulation operations. No animation completion callback owns a transaction.
const Sim = preload("res://systems/simulation.gd")
const Valley=preload("res://scripts/valley.gd")
const Catalog=preload("res://systems/farm_catalog.gd")
const STALL=Vector3(-5.95,0,7.05)
const MARKET=Vector3(-5.8,0,4.35)
const CASH=Vector3(-2.65,0,4.95)
const TILL=Vector3(-2.65,0,7.15)
const PALLET=Vector3(-8.75,0,.1)
const MILL=Vector3(6,0,5)
const MILL_IN=Vector3(5.6,0,4)
const MILL_OUT=Vector3(5.6,0,7)
const GATE=Vector3(-1,0,-7.45)
const GARDEN_COUNTER=Vector3(7.85,0,-13.05)
const GARDEN_TILL=Vector3(10.67,0,-13.05)
const GARDEN_SELL=Vector3(7.7,0,-15.42)
const GARDEN_CASH=Vector3(10.67,0,-15.42)
const START=Vector3(-5,0,2.5)
const TRACTOR_HOME=Vector3(9,0,0)
const PURCHASE_DWELL=.46
const TRANSFER_INTERVAL=.098
# Half-extents of each rounded rectangle, in metres on the ground.
const ZONES=[
 {"id":"market","position":MARKET,"half":Vector2(1.46,1.01),"title":"Sell"},
 {"id":"cash","position":CASH,"half":Vector2(1.11,.89),"title":"Collect"},
 {"id":"pallet","position":PALLET,"half":Vector2(1.3,1.12),"title":"Pickup"},
 {"id":"mill_in","position":MILL_IN,"half":Vector2(1.18,1.04),"title":"Wheat"},
 {"id":"mill_out","position":MILL_OUT,"half":Vector2(1.18,1.04),"title":"Flour"},
 {"id":"capacity","position":Vector3(-1,0,9.5),"half":Vector2(1.4,1.18),"title":"Pack +8"},
 {"id":"worker","position":Vector3(-10.15,0,2.85),"half":Vector2(1.5,1.26),"title":"Hire team"},
 {"id":"crew","position":Vector3(-10.15,0,2.85),"half":Vector2(1.5,1.26),"title":"Train team"},
 {"id":"tractor","position":Vector3(9,0,-3),"half":Vector2(1.6,1.35),"title":"Tractor"},
 {"id":"region","position":GATE,"half":Vector2(2.12,1.18),"title":"North garden"},
 {"id":"greengrocer","position":GARDEN_SELL,"half":Vector2(1.33,1.1),"title":"Garden seller"},
 {"id":"garden_sell","position":GARDEN_SELL,"half":Vector2(1.33,1.1),"title":"Garden sale"},
 {"id":"garden_cash","position":GARDEN_CASH,"half":Vector2(1.12,.96),"title":"Garden till"},
 {"id":"seller","position":Vector3(-10.60,0,8.34),"half":Vector2(1.33,1.23),"title":"Hire seller"},
 {"id":"mill_speed","position":Vector3(9,0,8.6),"half":Vector2(1.55,1.29),"title":"Mill power"},
 {"id":"irrigation","position":Vector3(-9.35,0,-4),"half":Vector2(1.58,1.31),"title":"Irrigation"}
]
const CORNER=.34

var sim=Sim.new()
var valley=Valley.new()
var asset_paths:Dictionary={}
var asset_cache:Dictionary={}
var player:Node3D
var worker:Node3D
var tractor:Node3D
var camera:Camera3D
var crops:Array[Node3D]=[]
var customers:Array[Node3D]=[]
var joystick:Vector2=Vector2.ZERO
var velocity:Vector3=Vector3.ZERO
var driving:bool=false
var elapsed:float=0
var autosave:float=0
var harvest_clock:float=0
var worker_target:int=-1
var worker_reason:String="Waiting for ripe crops"
var notice:String=""
var slot:int=1
var protected_slot=false
var speed:float=1
var controls=preload("res://scripts/controls.gd").new()
var floor_mesh:MeshInstance3D
var troupe=preload("res://scripts/performers.gd").new()
var orchard=preload("res://scripts/orchard.gd").new()
var rig=preload("res://scripts/vehicle.gd").new()
var stations=preload("res://scripts/stations.gd").new()
var cargo=preload("res://scripts/cargo.gd").new()
var music=preload("res://scripts/music.gd").new()
var shop=preload("res://scripts/storefront.gd").new()
var garden_shop=preload("res://scripts/storefront.gd").new()
var garden_stand=preload("res://scripts/garden_stand.gd").new()
var team=preload("res://scripts/team.gd").new()
var rotor:Node3D
var station_id:String=""
var station_dwell:float=0
var station_latched:bool=false
var station_success:bool=false
var station_clock:float=0
var station_suspended:bool=false
var paused_at:float=-1.0
var station_paid:int=0
var station_volume:int=0
var station_total:int=0
var station_dirty:bool=false
var active_flights:int:
 get: return cargo.active_count()
var initialized=false

func station_position(id:String)->Vector3:
 if valley.active: return valley.position(id)
 for zone in ZONES:
  if zone.id==id: return zone.position
 return START

func asset_model(id:String,parent:Node3D,scale_factor:float=1)->Node3D:
 if not asset_paths.has(id): return null
 if not asset_cache.has(id):
  asset_cache[id]=load(asset_paths[id])
 var scene=asset_cache[id]
 if not scene is PackedScene: return null
 var model=scene.instantiate()
 parent.add_child(model)
 model.scale=Vector3.ONE*scale_factor
 return model
func replace_with_asset(id:String,parent:Node3D,scale_factor:float=1):
 var old=parent.get_children()
 var model=asset_model(id,parent,scale_factor)
 if model:
  for child in old:
   if child is MeshInstance3D: child.visible=false
func mat(c:Color)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=c
 m.roughness=0.85
 return m
func box(parent:Node3D,pos:Vector3,size:Vector3,color:Color)->MeshInstance3D:
 var n=MeshInstance3D.new()
 var mesh=BoxMesh.new()
 mesh.size=size
 n.mesh=mesh
 n.material_override=mat(color)
 parent.add_child(n)
 n.position=pos
 return n
func sphere(parent:Node3D,pos:Vector3,r:float,color:Color)->MeshInstance3D:
 var n=MeshInstance3D.new()
 var mesh=SphereMesh.new()
 mesh.radius=r
 mesh.height=2*r
 n.mesh=mesh
 n.material_override=mat(color)
 parent.add_child(n)
 n.position=pos
 return n
func sign_at(text:String,pos:Vector3):
 var label=Label3D.new()
 label.text=text
 label.font_size=38
 label.no_depth_test=true
 label.outline_size=13
 label.pixel_size=0.012
 label.outline_modulate=Color("193832")
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 add_child(label)
 label.position=pos
 return label
func _ready():
 asset_paths=JSON.parse_string(FileAccess.get_file_as_string("res://data/asset_registry.json"))
 Engine.max_fps=60
 load_game()
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("9cc8d4")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=0.35
 world.environment=env
 add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-60,-25,0)
 sun.light_energy=0.65
 sun.shadow_enabled=true
 add_child(sun)
 floor_mesh=box(self,Vector3(0,-0.3,0),Vector3(30,0.5,26),Color("89b957"))
 for c in sim.crops:
  var crop=Node3D.new()
  add_child(crop)
  crop.position=Vector3(c.x,0,c.z)
  for dx in [-0.35,0.35]:
   box(crop,Vector3(dx,0.55,0),Vector3(0.12,1.1,0.12),Color("4f863d"))
   box(crop,Vector3(dx,1,0),Vector3(0.32,0.55,0.28),Color("efd15b") if c.type=="corn" else Color("d5b37b"))
  replace_with_asset("crop_"+str(c.type)+"_mature",crop,1.4)
  crops.append(crop)
 player=troupe.actor(self,Color("3374a2"),"farmer")
 player.rotation.y=PI
 player.position=START
 worker=troupe.actor(self,Color("c85c43"),"worker")
 worker.position=Vector3(-9,0,1)
 var mill_root=Node3D.new()
 add_child(mill_root)
 mill_root.position=MILL+Vector3(2.15,0,-.35)
 box(mill_root,Vector3(0,1,0),Vector3(2.5,2,2),Color("e3d5b7"))
 box(mill_root,Vector3(0,2.1,0),Vector3(2.9,0.25,2.4),Color("627e93"))
 replace_with_asset("feed_mill",mill_root,1.4)
 register_building(mill_root,MILL_IN)
 rotor=mill_root.find_child("rotor",true,false)
 tractor=Node3D.new()
 add_child(tractor)
 tractor.position=TRACTOR_HOME
 box(tractor,Vector3(0,0.9,0),Vector3(1.5,1.1,2.2),Color("cf5440"))
 box(tractor,Vector3(0,1.7,0.4),Vector3(1,0.7,0.8),Color("a6cdd0"))
 for x in [-0.9,0.9]:
  for z in [-0.7,0.7]: sphere(tractor,Vector3(x,0.5,z),0.5,Color("344046"))
 replace_with_asset("basic_tractor",tractor,1.3)
 rig.setup(self)
 for x in [8,10]:
  for z in [-1,1]:
   box(self,Vector3(x,.04,z),Vector3(.54,.08,.16),Color("fff1b5"))
 camera=Camera3D.new()
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=25
 camera.position=Vector3(15,24,24)
 camera.look_at(Vector3.ZERO)
 orchard.setup(self,sun,env)
 add_child(controls)
 controls.setup(self)
 music.setup(self)
 music.set_volume(float(controls.pref("music",.45)))
 team.setup(self)
 shop.setup(self)
 garden_stand.setup(self)
 garden_shop.setup(self,true)
 cargo.setup(self,STALL+Vector3.UP*1.05,TILL+Vector3.UP*.66)
 cargo.garden_checkout(GARDEN_COUNTER+Vector3.UP*1.05,GARDEN_TILL+Vector3.UP*.66)
 stations.setup(self)
 initialized=true
 sync_slot()
 if "--playtest" in OS.get_cmdline_user_args() and ProjectSettings.globalize_path("user://").contains("ForgeTest-"):
  call_deferred("run_playtest")

func sync_slot():
 if valley.active:
  valley.leave(self)
  valley=Valley.new()
 cargo.clear()
 cargo.register_pile("pallet",PALLET+Vector3.UP*.17,sim.pallet)
 shop.restore(self)
 garden_shop.restore(self)
 garden_stand.restore(self)
 team.restore(self)
 stations.restore()
 tractor.visible=sim.tractor
 if sim.unlocked and sim.region==1: player.position=Vector3(-1,0,-9.45)
 if sim.road.current:
  var away_notice=notice if notice.begins_with("Managers earned") else ""
  valley.enter(self)
  if not away_notice.is_empty(): notice=away_notice
 controls.layout()

func visit_farm(number:int)->bool:
 if protected_slot or number==sim.road.active or number<0 or number>sim.road.farms.size(): return false
 cancel_station_intent()
 controls.stop()
 if valley.active:
  valley.leave(self)
  valley=Valley.new()
 if not sim.road.visit(sim,number): return false
 driving=false
 velocity=Vector3.ZERO
 player.position=START
 player.rotation.y=PI
 enter_station("")
 notice="Welcome back to Cider Hollow"
 sync_slot()
 orchard.frame_farm(self,0.,true,true)
 save_game()
 return true

func is_purchase(id:String)->bool:
 return id in Catalog.LOCAL if valley.active else Sim.PRICES.has(id)

func due(id:String)->int:
 return sim.road.remaining(id) if valley.active else sim.remaining(id)

func invest_pack(maximum:int)->int:
 if protected_slot or station_suspended: return 0
 var left=sim.remaining("capacity")
 var paid=sim.fund("capacity",maximum)
 if not paid: return 0
 cargo.move(self,"cash","player",player.position+Vector3(1.6,.2,1.3),paid)
 troupe.action(self,player,"buy" if paid==left else "pay")
 notice="Pack upgraded  +8" if paid==left else "Pack  •  "+Catalog.money(left-paid)+" left"
 save_game()
 return paid

func invest(id:String,maximum:int,quote:int=0)->int:
 if protected_slot or station_suspended: return 0
 var owed=sim.road.remaining(id)
 var previous=sim.road.level(id)
 var at=valley.position(id) if valley.active and id in Catalog.LOCAL else player.position+Vector3(1.6,0,1.3)
 var amount=0
 if quote>0 and id=="deed":
  var before=sim.money
  if sim.road.buy_early(sim,quote): amount=before-sim.money
 else: amount=sim.road.fund(sim,id,maximum)
 if amount<=0: return 0
 cargo.move(self,"cash","player",at+Vector3.UP*.2,amount)
 var completed=sim.road.level(id)!=previous
 if completed:
  notice=Catalog.TITLES[id]+"  •  "+str(sim.road.level(id))
  var sound="hire" if id in ["crew","manager","outlet","outfit"] else "unlock" if id in ["deed","land","rail"] else "buy"
  troupe.action(self,player,sound)
  if id=="deed": notice=sim.road.farms.back().spec.name+" is yours!"
  if id=="outlet": notice=Catalog.outlet(sim.road.outlets).name+" opened!"
  if valley.active and (id in Catalog.LOCAL or id=="outfit"):
   valley.pads.burst(self,at,Color("ffcb51"))
   valley.refresh(self)
   if id=="land": notice="New rows  •  +%d plots"%(valley.lot.spec.cols*2)
   if id=="press": notice="Make "+valley.lot.spec.product+" here"
   if id=="outfit": notice="Two pickers, truck, workshop and banking"
   if id=="rail": notice="Freight line  •  export "+valley.lot.spec.product
   if station_id==id:
    station_latched=true
    station_success=true
  station_dirty=false
  save_game()
 else:
  troupe.action(self,player,"pay")
  station_dirty=true
  if sim.money==0 or controls.sheet.visible:
   notice=Catalog.TITLES[id]+"  •  "+Catalog.money(owed-amount)+" left"
   station_latched=true
   save_game()
   station_dirty=false
 return amount

func purchase_reason(kind:String)->String:
 if valley.active and not protected_slot:
  var blocked=sim.road.blocked(sim,kind)
  if not blocked.is_empty(): return blocked
  return "Need %s more"%Catalog.money(due(kind)-sim.money) if sim.money<due(kind) else ""
 return "Unreadable save • switch slots" if protected_slot else sim.buy_reason(kind)

func purchase(kind:String)->bool:
 var reason=purchase_reason(kind)
 if not reason.is_empty():
  notice=reason
  return false
 if valley.active: return invest(kind,due(kind))>0
 var amount=sim.remaining(kind)
 if not sim.buy(kind): return false
 if initialized: cargo.move(self,"cash","player",station_position(kind)+Vector3.UP*.18,amount)
 complete_purchase(kind)
 return true

func complete_purchase(kind:String):
 # Keep the new upgrade at this location disarmed until the player steps out.
 var occupied=station_at(player.position)
 if station_id==kind or occupied==kind or (kind=="worker" and occupied=="crew"):
  station_success=true
  station_latched=true
 station_dirty=false
 var success={
  "capacity":"Pack upgraded  +8",
  "worker":"Team hired!  Check the pallet",
  "tractor":"Tractor ready to ride",
  "region":"North garden open!",
  "seller":"Seller hired  •  2× sales",
  "greengrocer":"Garden seller  •  $2 extra per crop",
  "crew":"Faster crew  •  %d per trip"%sim.worker_capacity(),
  "mill_speed":"Flour in %d seconds"%int(sim.mill_duration()),
  "irrigation":"Crops grow %s× faster"%str(sim.growth_rate())
 }
 notice=success.get(kind,"Purchased")
 var sound="hire" if kind in ["seller","worker","greengrocer"] else "unlock" if kind=="region" else "buy"
 troupe.action(self,player,sound)
 stations.feedback(kind,notice)
 stations.celebrate(self,kind)
 if kind=="worker": team.arrive(self)
 if kind=="seller": shop.hire(self)
 if kind=="greengrocer":
  garden_stand.open(self)
  garden_shop.hire(self)
 if kind=="tractor": tractor.visible=true
 save_game()

func station_open(id:String)->bool:
 if valley.active: return valley.available(id)
 if id=="pallet": return sim.worker
 if id in ["garden_sell","garden_cash"]: return sim.greengrocer
 if Sim.PRICES.has(id): return sim.available(id)
 return true

func station_at(pos:Vector3)->String:
 if valley.active: return valley.station_at(pos)
 for zone in ZONES:
  var offset=pos-zone.position
  if absf(offset.x)>zone.half.x or absf(offset.z)>zone.half.y: continue
  # Same signed distance and corner radius as the painted floor.
  var p=Vector2(absf(offset.x),absf(offset.z))-zone.half+Vector2.ONE*CORNER
  if p.max(Vector2.ZERO).length_squared()<=CORNER*CORNER and station_open(zone.id): return zone.id
 return ""

func enter_station(current:String):
 if station_dirty:
  save_game()
  station_dirty=false
 var next_level=station_id=="worker" and current=="crew"
 station_id=current
 station_dwell=0
 station_clock=0
 station_paid=0
 station_volume=0
 station_total=0
 station_latched=next_level
 station_success=next_level
 if valley.active:
  station_total=valley.station_total(current)
  return
 match current:
  "market": station_total=sim.total(sim.bag)
  "cash": station_total=sim.cash
  "garden_sell": station_total=sim.fresh_count()
  "garden_cash": station_total=sim.garden_cash
  "mill_in": station_total=sim.bag.wheat
  "mill_out": station_total=mini(sim.mill.flour,sim.capacity-sim.total(sim.bag))
  "pallet": station_total=mini(sim.total(sim.pallet),sim.capacity-sim.total(sim.bag))

func cancel_station_intent():
 enter_station(station_at(player.position) if is_instance_valid(player) else "")
 station_latched=true

func station_action()->bool:
 if station_suspended or controls.sheet.visible or protected_slot or driving: return false
 var current=station_at(player.position)
 if not is_purchase(current): return false
 if station_id!=current: enter_station(current)
 if station_latched: return false
 station_latched=true
 station_success=purchase(current)
 if not station_success: (valley.pads if valley.active else stations).feedback(current,notice)
 return station_success

func fund_tick(dt:float):
 if driving:
  cancel_station_intent()
  return
 if station_latched: return
 # Require an intentional stop. Passing through a pad at walking speed is free.
 if velocity.length()>.65:
  station_dwell=0
  station_clock=0
  return
 station_dwell+=dt
 if station_dwell<PURCHASE_DWELL: return
 if sim.money==0:
  station_latched=true
  return
 station_clock+=dt
 if station_clock<.069: return
 station_clock=fmod(station_clock,.069)
 if valley.active:
  var installment=invest(station_id,maxi(1,ceili(sim.road.price(station_id)/16.0)))
  station_paid+=installment
  if installment<=0: station_latched=true
  return
 var due=sim.remaining(station_id)
 # Twelve to twenty visibly separate debits for a full pad.
 var packet=maxi(1,ceili(sim.price(station_id)/16.0))
 var paid=sim.fund(station_id,packet)
 if paid==0:
  station_latched=true
  return
 station_paid+=paid
 station_dirty=true
 cargo.move(self,"cash","player",station_position(station_id)+Vector3.UP*.2,paid)
 troupe.action(self,player,"pay")
 if paid==due:
  complete_purchase(station_id)
 elif sim.money==0:
  station_latched=true
  notice="$%d saved here  •  $%d to go"%[sim.funded[station_id],due-paid]
  stations.feedback(station_id,notice)
  save_game()
  station_dirty=false

func station_tick(delta:float):
 if station_suspended or controls.sheet.visible or protected_slot:
  if not station_latched or station_dirty: cancel_station_intent()
  return
 var current=station_at(player.position)
 if current!=station_id: enter_station(current)
 if current.is_empty(): return
 var dt=clampf(delta,0,.1) if is_finite(delta) else 0.0
 if is_purchase(current):
  fund_tick(dt)
  return
 station_clock+=dt
 var interval=TRANSFER_INTERVAL
 if current in ["cash","garden_cash"]: interval=.072
 elif current=="pallet": interval=.073
 elif current in ["market","garden_sell"]: interval=lerpf(.098,.06,clampf(station_volume/20.0,0,1))
 interval/=1.+sim.road.tools.belt*.35
 if station_clock>=interval:
  station_clock=fmod(station_clock,interval)
  if valley.active: valley.interact(self,current)
  else: interact(player.position,sim.bag,sim.capacity)

func station_view()->Array:
 if valley.active: return valley.views(self)
 var result:Array=[]
 for zone in ZONES:
  var id=zone.id
  var view=zone.duplicate()
  var here=station_id==id
  view["visible"]=station_open(id)
  view["progress"]=0.0
  view["latched"]=here and station_latched
  view["state"]="active" if here else "ready"
  view["buy"]=Sim.PRICES.has(id)
  view["amount"]=0
  var detail=""
  match id:
   "market":
    view.amount=sim.total(sim.market)
    if view.amount>=sim.MARKET_CAPACITY: detail="Counter full • wait for a sale"
    elif sim.total(sim.bag)>0: detail="Unloading  •  %d left"%sim.total(sim.bag)
    elif view.amount>0: detail="%d on display  •  collect at the till"%view.amount
    else: detail="Bring your harvest here"
   "cash":
    view.amount=sim.cash
    detail="Collect $%d"%sim.cash if sim.cash else "Till empty • bring produce to Sell"
   "garden_sell":
    view.amount=sim.total(sim.garden_market)
    if view.amount>=sim.GARDEN_CAPACITY: detail="Garden counter full • wait for a sale"
    elif sim.fresh_count(): detail="Unloading  •  %d veggies left"%sim.fresh_count()
    elif view.amount: detail="Selling %d  •  collect at garden till"%view.amount
    else: detail="Carrots $%d  •  Tomatoes $%d"%[sim.garden_price("carrot"),sim.garden_price("tomato")]
   "garden_cash":
    view.amount=sim.garden_cash
    detail="Garden till  •  $%d ready"%sim.garden_cash if sim.garden_cash else "Garden till empty"
   "pallet":
    view.amount=sim.total(sim.pallet)
    detail="%d ready to carry"%view.amount if view.amount else "Your team stacks goods here"
    if sim.total(sim.bag)>=sim.capacity: detail="Pack full • take goods to Sell"
   "mill_in":
    view.amount=sim.mill.wheat
    detail="2 wheat → flour  •  %ds"%int(sim.mill_duration())
    if sim.total(sim.mill)>=sim.MILL_CAPACITY: detail="Mill full • collect flour"
    elif sim.mill.wheat==1: detail="Add 1 more wheat"
    elif sim.mill.wheat>=2 and sim.mill.flour<20:
     view.progress=clampf(sim.mill_clock/sim.mill_duration(),0,1)
     detail="Milling  •  %d wheat left"%sim.mill.wheat
   "mill_out":
    view.amount=sim.mill.flour
    detail="%d flour ready"%view.amount if view.amount else "Add wheat at the other pad"
    if sim.mill.wheat>=2 and not view.amount: detail="Flour is on the way"
    if sim.total(sim.bag)>=sim.capacity: detail="Pack full • sell first"
   _:
    view.amount=sim.remaining(id)
    var total=sim.price(id)
    if total>0: view.progress=1-float(view.amount)/total
    view["intent"]=clampf(station_dwell/PURCHASE_DWELL,0,1) if here and not station_latched else 0
    detail="%s  •  $%d left"%[view.title,view.amount]
    if view.latched and station_success: detail="Purchased • step away to rearm"
    elif view.latched and sim.money>0: detail="Step off and return to pay"
    elif here and sim.money>0 and station_dwell<PURCHASE_DWELL: detail="Stand still to fund %s"%str(view.title).to_lower()
    elif not sim.money: view.state="empty"
  if not view.buy and here and station_total>0 and id!="mill_in":
   view.progress=clampf(float(station_volume)/station_total,0,1)
  view["detail"]=detail
  result.append(view)
 return result

func station_hint()->String:
 if station_id.is_empty(): return ""
 if valley.active: return valley.hint(self,station_id)
 for view in station_view():
  if view.id==station_id: return view.detail
 return ""

func travel():
 if valley.active:
  visit_farm(0)
  return
 if not sim.unlocked or protected_slot: return
 cancel_station_intent()
 controls.stop()
 sim.region=1-sim.region
 driving=false
 velocity=Vector3.ZERO
 player.position=Vector3(-1,0,-9.45) if sim.region else START
 cargo.clear()
 cargo.register_pile("pallet",PALLET+Vector3.UP*.17,sim.pallet)
 save_game()

func switch_slot():
 cancel_station_intent()
 controls.stop()
 save_game()
 if valley.active:
  valley.leave(self)
  valley=Valley.new()
 slot=slot%3+1
 sim=Sim.new()
 load_game()
 driving=false
 worker_target=-1
 player.position=START
 if not protected_slot: notice="Loaded save slot %d"%slot
 tractor.position=TRACTOR_HOME
 tractor.rotation.y=0
 velocity=Vector3.ZERO
 enter_station("")
 sync_slot()

func bounded(pos:Vector3)->Vector3:
 if valley.active: return valley.bounds(pos)
 return pos.clamp(Vector3(-12,0,-19 if sim.unlocked else -8.15),Vector3(12,0,11))

func toggle_vehicle():
 if not sim.tractor:
  notice="Purchase the tractor for $90"
 elif driving or player.position.distance_to(tractor.position)<3:
  driving=not driving
  velocity=Vector3.ZERO
  controls.stop()
  if driving:
   player.position=tractor.position
   player.rotation.y=tractor.rotation.y
  else:
   var side=tractor.basis.x*1.8
   if not bounded(player.position+side).is_equal_approx(player.position+side): side=-side
   player.position=bounded(player.position+side)
  cancel_station_intent()
  notice="Tractor  •  wide harvest" if driving else "On foot"
 else: notice="Walk to the red tractor, then Ride"

func save_path()->String: return "user://farm_slot_%d.json"%slot
func save_game():
 if protected_slot:
  notice="Unreadable save • switch slots"
  return
 var path=save_path()
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(sim.snapshot()))
  f.flush()
  var ok=f.get_error()==OK
  f.close()
  if ok and DirAccess.rename_absolute(path+".tmp",path)==OK: return
 notice="Could not save slot %d"%slot
func load_game():
 cancel_station_intent()
 protected_slot=false
 if FileAccess.file_exists(save_path()):
  var decoder=JSON.new()
  var data=decoder.data if decoder.parse(FileAccess.get_file_as_string(save_path()))==OK else null
  if data is Dictionary and sim.restore(data):
   if int(data.version)<Sim.SAVE_VERSION and not keep_original(int(data.version)):
    protected_slot=true
    notice="Could not back up this slot"
    return
   apply_away(float(data.get("saved_at",Time.get_unix_time_from_system())))
  else:
   protected_slot=true
   notice="Unreadable save • switch slots"

func keep_original(version:int)->bool:
 # Write a byte-for-byte backup before the first upgrade. A copy failure
 # leaves the original slot protected from autosave.
 var source=ProjectSettings.globalize_path(save_path())
 var path=source+".v%d.bak"%version
 if FileAccess.file_exists(path): return true
 if DirAccess.copy_absolute(source,path+".tmp")!=OK: return false
 if FileAccess.get_file_as_bytes(source)!=FileAccess.get_file_as_bytes(path+".tmp"): return false
 return DirAccess.rename_absolute(path+".tmp",path)==OK

func apply_away(since:float):
 if protected_slot: return
 var seconds=maxf(0,Time.get_unix_time_from_system()-since)
 var summary=sim.offline(seconds)
 if seconds>=1:
  notice="Away %.0fs • $%d sales • %d flour"%[seconds,summary.revenue,summary.flour_produced]
  if summary.manager_income: notice="Managers earned %s while away"%Catalog.money(summary.manager_income)
 save_game()

func _notification(what):
 if not initialized: return
 if what==NOTIFICATION_WM_CLOSE_REQUEST and paused_at<0: save_game()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  music.suspend(true)
  station_suspended=true
  cancel_station_intent()
  joystick=Vector2.ZERO
  velocity=Vector3.ZERO
  if what==NOTIFICATION_APPLICATION_PAUSED and paused_at<0:
   paused_at=Time.get_unix_time_from_system()
   save_game()
 if what==NOTIFICATION_APPLICATION_RESUMED and paused_at>=0:
  # A suspended process keeps the live simulation. Advance the same systems
  # as a cold start once, even with duplicate or out-of-order focus events.
  apply_away(paused_at)
  paused_at=-1.0
 if (what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED) and paused_at<0:
  music.suspend(false)
  station_suspended=false

func _unhandled_input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_E and not event.echo and not controls.sheet.visible:
  if is_purchase(station_at(player.position)): station_action()
  else: toggle_vehicle()

func world_to_stick(delta:Vector3)->Vector2:
 var right=camera.global_basis.x
 return Vector2(delta.dot(right),delta.dot(Vector3(-right.z,0,right.x)))

func move_player(dt:float):
 var move=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
 if joystick.length()>.001: move=joystick
 if Input.get_connected_joypads().size()>0:
  var id=Input.get_connected_joypads()[0]
  var axis=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
  if axis.length()>.18: move=axis
 if controls.sheet.visible or station_suspended: move=Vector2.ZERO
 var right=camera.global_basis.x
 var direction=(move.x*right+move.y*Vector3(-right.z,0,right.x)).limit_length()
 var pace=8. if driving else 5.*(1.+sim.road.tools.boots*.12)
 velocity=velocity.move_toward(direction*pace,dt*(22.+sim.road.tools.boots*3.))
 player.position=bounded(player.position+velocity*dt)
 if direction.length()>.1:
  player.rotation.y=lerp_angle(player.rotation.y,atan2(-direction.x,-direction.z),1-exp(-dt*(6.5 if driving else 15.0)))
 if driving:
  tractor.position=player.position
  tractor.rotation.y=player.rotation.y
 if sim.unlocked and not valley.active: sim.region=int(player.position.z< -8.8)

func harvest_nearby():
 var radius=2.5 if driving else 1.35+sim.road.tools.reach*.27
 if valley.active:
  valley.harvest(self,radius)
  return
 for i in range(crops.size()):
  if not sim.crop_open(i) or player.position.distance_to(crops[i].position)>=radius: continue
  if sim.harvest(i,sim.bag,sim.capacity):
   troupe.action(self,player,"harvest")
   cargo.move(self,sim.crops[i].type,crops[i].position+Vector3.UP,"player")

func _process(delta):
 var dt=minf(delta,.1)*speed
 if station_suspended: return
 music.tick(self,delta)
 elapsed+=dt
 autosave+=dt
 harvest_clock+=dt
 if not protected_slot: sim.tick(dt)
 if not valley.active:
  shop.tick(self,dt)
  garden_stand.tick(self,dt)
  garden_shop.tick(self,dt)
  for receipt in sim.road.events:
   if receipt.id=="cart":
    cargo.move(self,receipt.kind,"pallet","garden_market" if receipt.garden else "market",receipt.amount)
   elif receipt.id=="bank":
    var tray="garden_till" if receipt.garden else "till"
    if player.position.distance_to(GARDEN_TILL if receipt.garden else TILL)<12.:
     cargo.move(self,"cash",tray,"player",receipt.amount)
 move_player(dt)
 tractor.visible=sim.tractor
 if harvest_clock>=.115 and not controls.sheet.visible and not protected_slot:
  harvest_clock=0
  harvest_nearby()
 station_tick(delta)
 if valley.active:
  valley.tick(self,dt)
 else:
  if not protected_slot: team.tick(self,dt)
  rig.tick(self,dt)
  if rotor and sim.mill.wheat>=2 and sim.mill.flour<20 and not controls.reduced_motion:
   rotor.rotate_z(dt*6.75/sim.mill_duration())
  orchard.tick(self,delta)
  reveal_actors()
 troupe.tick(self,dt)
 cargo.tick(self,delta)
 if not valley.active: stations.tick(self,delta)
 controls.tick(self,delta)
 if autosave>=10:
  autosave=0
  if not protected_slot: save_game()

func interact(pos:Vector3,inv:Dictionary,limit:int):
 # Transactions commit before their visual cues. Nothing waits on a tween.
 var here=station_at(pos)
 var moved=0
 match here:
  "mill_in":
   if sim.transfer(inv,sim.mill,"wheat",1,sim.MILL_CAPACITY):
    cargo.move(self,"wheat","player",MILL_IN+Vector3(1.37,.98,0))
    moved=1
  "mill_out":
   if sim.transfer(sim.mill,inv,"flour",1,limit):
    cargo.move(self,"flour",MILL_OUT+Vector3(1.29,.9,-.7),"player")
    moved=1
  "market","garden_sell","pallet":
   var unload=here!="pallet"
   var garden=here=="garden_sell"
   var source=inv if unload else sim.pallet
   var destination=sim.garden_market if garden else sim.market if unload else inv
   var cap=sim.GARDEN_CAPACITY if garden else sim.MARKET_CAPACITY if unload else limit
   var top=cargo.top_kind("player") if unload else ""
   var item=top if source.get(top,0)>0 and destination.has(top) else ""
   if item.is_empty():
    for key in (Sim.GARDEN_GOODS if garden else Sim.GOODS):
     if source.get(key,0)>0:
      item=key
      break
   if not item.is_empty() and sim.transfer(source,destination,item,1,cap):
    var endpoint="garden_market" if garden else "market" if unload else "player"
    cargo.move(self,item,"player" if unload else "pallet",endpoint)
    moved=1
  "cash","garden_cash":
   if is_same(inv,sim.bag):
    # A full tray takes a short run of packets even when a large sale arrives.
    var garden=here=="garden_cash"
    var due=sim.garden_cash if garden else sim.cash
    var packet=maxi(3,ceili(maxi(station_total,due)/18.0))
    moved=sim.collect(packet,garden)
    if moved: cargo.move(self,"cash","garden_till" if garden else "till","player",moved)
 if moved:
  station_volume+=moved
  var collecting=here in ["cash","garden_cash"]
  troupe.action(self,player,"cash" if collecting else "deposit")
  stations.pulse(here)
  if collecting: notice="+$%d collected"%station_volume

func tap_target(ray:Vector3,dir:Vector3,hit:Vector3)->Vector3:
 if valley.active: return valley.tap(hit)
 # Respect a ground target even if the camera looks past an overhanging roof.
 var id=station_at(hit)
 if not id.is_empty(): return station_position(id)
 if hit.distance_to(STALL)<1.83: return MARKET
 if hit.distance_to(TILL)<1.15: return CASH
 if sim.unlocked and hit.distance_to(GARDEN_COUNTER)<1.6: return GARDEN_SELL
 if sim.greengrocer and hit.distance_to(GARDEN_TILL)<1.15: return GARDEN_CASH
 for house in buildings:
  if house.loading!=null and house.bounds.intersects_ray(ray,dir)!=null:
   return house.loading
 return bounded(hit)

func run_playtest():
 # Routes through actual runtime interactions; intentionally isolated from normal save slots.
 var old_slot=slot
 var old_sim=sim
 var old_position=player.position
 slot=99
 sim=Sim.new()
 player.position=crops[0].position
 await get_tree().create_timer(0.5).timeout
 assert(sim.total(sim.bag)>0,"Player must harvest using runtime process")
 player.position=MARKET
 await get_tree().create_timer(2).timeout
 assert(sim.cash>0,"Customers must create collectible cash")
 player.position=CASH
 await get_tree().create_timer(0.5).timeout
 assert(sim.money>0,"Cash collection must credit money")
 sim.money=300
 purchase("worker")
 purchase("tractor")
 purchase("region")
 sim.bag.wheat=4
 player.position=MILL_IN
 await get_tree().create_timer(1).timeout
 player.position=MILL_OUT
 await get_tree().create_timer(6).timeout
 assert(sim.bag.flour>0 or sim.mill.flour>0,"Mill must produce flour")
 player.position=tractor.position
 toggle_vehicle()
 assert(driving,"Tractor must be enterable")
 travel()
 assert(sim.region==1,"Unlocked region must be playable")
 await get_tree().create_timer(10).timeout
 assert(sim.total(sim.worker_bag)>0 or sim.total(sim.market)>0,"Worker must harvest and deliver")
 save_game()
 print("RUNTIME_PLAYTEST_PASS harvest deposit sale cash worker mill tractor region save; FPS=",Engine.get_frames_per_second())
 if not DisplayServer.get_name()=="headless":
  get_viewport().get_texture().get_image().save_png("user://playtest.png")
 slot=old_slot
 sim=old_sim
 player.position=old_position
 driving=false
 sync_slot()
 if "--playtest" in OS.get_cmdline_user_args(): get_tree().quit()

# Cache world bounds once. Shared imported materials stay untouched.
var buildings=[]
func register_building(root:Node3D,loading=null):
 var bounds=AABB(root.global_position,Vector3.ZERO)
 var parts=[]
 for part in root.find_children("*","MeshInstance3D",true,false):
  if not part.visible: continue
  bounds=bounds.merge(part.global_transform*part.get_aabb())
  var ghost=mat(Color("387260"))
  ghost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  ghost.albedo_color.a=.14
  parts.append([part,part.material_override,ghost])
 buildings.append({"bounds":bounds,"parts":parts,"loading":loading,"faded":false})

func reveal_actors():
 var toward_camera=camera.global_basis.z*12
 for house in buildings:
  var blocked=false
  for actor in [player,worker]:
   if not actor.visible: continue
   var point=actor.position+Vector3.UP*.7
   var margin=1.15 if actor==player and driving else .32
   if house.bounds.grow(margin).intersects_segment(point,point+toward_camera)!=null:
    blocked=true
    break
  if blocked==house.faded: continue
  house.faded=blocked
  for part in house.parts:
   part[0].material_override=part[2] if blocked else part[1]
