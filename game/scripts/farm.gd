extends Node3D
const Sim = preload("res://systems/simulation.gd")
var sim = Sim.new()
var asset_paths:Dictionary={}
var asset_cache:Dictionary={}
var player:Node3D
var worker:Node3D
var tractor:Node3D
var camera:Camera3D
var crops:Array[Node3D]=[]
var stack:Array[Node3D]=[]
var worker_stack:Array[Node3D]=[]
var cash_mesh:Node3D
var goods:Array[Node3D]=[]
var customers:Array[Node3D]=[]
var joystick:Vector2=Vector2.ZERO
var velocity:Vector3=Vector3.ZERO
var driving:bool=false
var elapsed:float=0
var autosave:float=0
var harvest_clock:float=0
var worker_target:int=-1
var worker_reason:String="Waiting for ripe crops"
var notice:String="Welcome! Walk into the golden corn."
var slot:int=1
var protected_slot=false
var speed:float=1
var controls=preload("res://scripts/controls.gd").new()
var floor_mesh:MeshInstance3D
const STALL=Vector3(-8.65,0,6)
const MARKET=Vector3(-7,0,6)
const CASH=Vector3(-4,0,7)
const MILL=Vector3(6,0,5)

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
var troupe=preload("res://scripts/performers.gd").new()
var orchard=preload("res://scripts/orchard.gd").new()
var rig=preload("res://scripts/vehicle.gd").new()
var rotor:Node3D
var parking:Label3D
var till:Label3D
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
 player.position=Vector3(-5,0,2.5)
 worker=troupe.actor(self,Color("c85c43"),"worker")
 worker.position=Vector3(-9,0,1)
 var market_root=Node3D.new()
 add_child(market_root)
 market_root.position=STALL
 box(market_root,Vector3(0,0.6,0),Vector3(3,1.2,1.4),Color("906346"))
 box(market_root,Vector3(0,2,0),Vector3(3.5,0.25,2),Color("d56b46"))
 replace_with_asset("market_stall",market_root,1.7)
 register_building(market_root,Vector3(-5.8,0,5.5))
 # Side loading table keeps the delivery lane clear.
 box(self,Vector3(-6.65,.31,6),Vector3(.82,.62,.94),Color("79402c"))
 for y in [.15,.53]:
  box(self,Vector3(-6.65,y,6),Vector3(.91,.08,1.02),Color("e09847"))
 cash_mesh=Node3D.new()
 add_child(cash_mesh)
 cash_mesh.position=CASH+Vector3(.65,.54,.6)
 var post=cash_mesh.position-Vector3.UP*.29
 box(self,post,Vector3(.8,.58,.72),Color("285953"))
 box(self,post+Vector3.UP*.27,Vector3(.88,.09,.8),Color("edb556"))
 for i in range(5):
  var coin=asset_model("resource_coin",cash_mesh,3.6)
  coin.position=Vector3(.07*sin(i),i*.125,0)
 till=sign_at("Till",cash_mesh.position+Vector3(0,1.55,0))
 var mill_root=Node3D.new()
 add_child(mill_root)
 mill_root.position=MILL+Vector3(2.15,0,-.35)
 box(mill_root,Vector3(0,1,0),Vector3(2.5,2,2),Color("e3d5b7"))
 box(mill_root,Vector3(0,2.1,0),Vector3(2.9,0.25,2.4),Color("627e93"))
 replace_with_asset("feed_mill",mill_root,1.4)
 register_building(mill_root,MILL)
 rotor=mill_root.find_child("rotor",true,false)
 sign_at("Mill",mill_root.position+Vector3(0,4.8,0))
 tractor=Node3D.new()
 add_child(tractor)
 tractor.position=Vector3(9,0,0)
 box(tractor,Vector3(0,0.9,0),Vector3(1.5,1.1,2.2),Color("cf5440"))
 box(tractor,Vector3(0,1.7,0.4),Vector3(1,0.7,0.8),Color("a6cdd0"))
 for x in [-0.9,0.9]:
  for z in [-0.7,0.7]: sphere(tractor,Vector3(x,0.5,z),0.5,Color("344046"))
 replace_with_asset("basic_tractor",tractor,1.3)
 rig.setup(self)
 for x in [8,10]:
  for z in [-1,1]:
   box(self,Vector3(x,.04,z),Vector3(.54,.08,.16),Color("fff1b5"))
 parking=sign_at("Tractor",Vector3(9,2.55,0))
 for i in range(3):
  var customer=troupe.actor(self,[Color("935192"),Color("297065"),Color("bc5832")][i],"customer")
  customer.position=STALL+Vector3(.72-i*1.12,0,1.95)
  customers.append(customer)
 camera=Camera3D.new()
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=25
 camera.position=Vector3(15,24,24)
 camera.look_at(Vector3.ZERO)
 orchard.setup(self,sun,env)
 add_child(controls)
 controls.setup(self)
 update_region()
 if "--playtest" in OS.get_cmdline_user_args(): call_deferred("run_playtest")
func purchase(kind:String):
 if sim.buy(kind):
  notice="Purchased "+kind
  troupe.action(self,player,"buy")
 else: notice="Check price and ownership"
 save_game()
func travel():
 if not sim.unlocked:
  notice="Unlock Orchard County first ($120)."
  return
 sim.region=1-sim.region
 player.position=Vector3(-5,0,2.5)
 update_region()
 save_game()
func update_region():
 if floor_mesh: floor_mesh.material_override=mat(Color("89b957") if sim.region==0 else Color("89a474"))
func toggle_vehicle():
 if not sim.tractor:
  notice="Purchase the tractor for $90."
 elif driving or player.position.distance_to(tractor.position)<3:
  driving=not driving
  velocity=Vector3.ZERO
  if driving:
   player.position=tractor.position
   player.rotation.y=tractor.rotation.y
  else:
   var side=tractor.basis.x*1.8
   if absf(player.position.x+side.x)>12 or absf(player.position.z+side.z)>11: side=-side
   player.position+=side
  notice="Tractor • wide harvest" if driving else "Walking"
 else: notice="Walk to the red tractor, then Ride."
func switch_slot():
 save_game()
 slot=slot%3+1
 sim=Sim.new()
 load_game()
 driving=false
 worker_target=-1
 player.position=Vector3(-5,0,2.5)
 if not protected_slot: notice="Loaded save slot %d"%slot
 worker.position=Vector3(-9,0,1)
 tractor.position=Vector3(9,0,0)
 velocity=Vector3.ZERO
 update_region()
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
 protected_slot=false
 if FileAccess.file_exists(save_path()):
  var decoder=JSON.new()
  var data=decoder.data if decoder.parse(FileAccess.get_file_as_string(save_path()))==OK else null
  if data is Dictionary and sim.restore(data):
   var seconds=maxf(0,Time.get_unix_time_from_system()-float(data.get("saved_at",Time.get_unix_time_from_system())))
   var summary=sim.offline(seconds)
   notice="Away %.0fs • $%d sales • %d flour"%[seconds,summary.revenue,summary.flour_produced]
   save_game()
  else:
   protected_slot=true
   notice="Unreadable save • switch slots"
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED: save_game()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  joystick=Vector2.ZERO
  velocity=Vector3.ZERO
func _unhandled_input(event):
 if event is InputEventKey and event.pressed:
  if event.keycode==KEY_E and not event.echo and not controls.sheet.visible: toggle_vehicle()
func _process(delta):
 var dt=minf(delta,0.1)*speed
 elapsed+=dt
 autosave+=dt
 harvest_clock+=dt
 var cash_before=sim.cash
 sim.tick(dt)
 if sim.cash>cash_before:
  var buyer=customers.pop_front()
  customers.push_back(buyer)
  troupe.action(self,buyer,"sale")
  var sale=create_tween()
  sale.tween_property(buyer,"position",STALL+Vector3(1.5,0,3.3),.36)
  sale.tween_property(buyer,"position",STALL+Vector3(-1.52,0,3.3),.47)
  sale.tween_property(buyer,"position",STALL+Vector3(-1.52,0,1.95),.16)
  var tip=asset_model("resource_coin",self,3)
  tip.position=MARKET+Vector3(1,1.6,1)
  var fly=create_tween()
  fly.tween_property(tip,"position",tip.position+Vector3.UP*1.5,.22)
  fly.tween_property(tip,"position",cash_mesh.position+Vector3.UP*.6,.36)
  fly.tween_callback(tip.queue_free)
 var move=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
 if joystick.length()>0.001: move=joystick
 if Input.get_connected_joypads().size()>0:
  var id=Input.get_connected_joypads()[0]
  var axis=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
  if axis.length()>0.18: move=axis
 if controls.sheet.visible: move=Vector2.ZERO
 var direction=Vector3(move.x,0,move.y).limit_length()
 velocity=velocity.move_toward(direction*(8 if driving else 5),dt*22)
 player.position+=velocity*dt
 player.position.x=clampf(player.position.x,-12,12)
 player.position.z=clampf(player.position.z,-11,11)
 if direction.length()>0.1: player.rotation.y=lerp_angle(player.rotation.y,atan2(-direction.x,-direction.z),1-exp(-dt*(6.5 if driving else 13.0)))
 if driving: tractor.position=player.position; tractor.rotation.y=player.rotation.y
 player.visible=true
 worker.visible=sim.worker
 tractor.visible=sim.tractor
 var pixel=camera.unproject_position(tractor.position+Vector3.UP*2.55)
 parking.visible=sim.tractor and not driving and pixel.x>85 and pixel.x<get_viewport().get_visible_rect().size.x-85 and pixel.y>106
 parking.position=tractor.position+Vector3.UP*2.55
 if harvest_clock>=0.18:
  harvest_clock=0
  for i in range(crops.size()):
   if player.position.distance_to(crops[i].position)<(2.5 if driving else 1.35):
    if sim.harvest(i,sim.bag,sim.capacity):
     bounce(crops[i].global_position+Vector3.UP,player,sim.crops[i].type)
  interact(player.position,sim.bag,sim.capacity)
 worker_tick(dt)
 for i in range(crops.size()): crops[i].scale=Vector3.ONE*maxf(0.12,float(sim.crops[i].growth))
 display_stock(stack,tractor if driving else player,sim.bag,6)
 display_stock(worker_stack,worker,sim.worker_bag,4)
 display_stock(goods,self,sim.market,8)
 till.visible=player.position.distance_to(CASH)>2.2
 cash_mesh.visible=sim.cash>0
 cash_mesh.scale.y=.6+minf(sim.cash/30.0,1.2)
 for i in range(customers.size()):
  if i<2:
   var goal=STALL+Vector3(.72-i*1.12,0,1.95)
   customers[i].position=customers[i].position.move_toward(goal,dt*3)
 rig.tick(self,dt)
 if rotor and sim.mill.wheat>=2 and sim.mill.flour<20 and not controls.reduced_motion: rotor.rotate_z(dt*1.35)
 orchard.tick(self,delta)
 reveal_actors()
 troupe.tick(self,dt)
 controls.tick(self,delta)
 if autosave>=10: autosave=0; save_game()
const STOCK={"corn":"resource_corn","wheat":"resource_wheat_bundle","flour":"resource_flour_bag"}
func display_stock(group:Array[Node3D],parent:Node3D,inv:Dictionary,limit:int):
 var types=[]
 for k in STOCK:
  if inv[k]>0: types.append(k)
 var count=mini(limit,sim.total(inv))
 for i in range(limit):
  if i>=count:
   if i<group.size(): group[i].hide()
   continue
  var kind=types[i%types.size()]
  if i==group.size(): group.append(null)
  if not group[i] or group[i].get_meta("kind")!=kind or group[i].get_parent()!=parent:
   if group[i]: group[i].queue_free()
   group[i]=asset_model(STOCK[kind],parent,1.45 if parent==self else 1.12)
   group[i].set_meta("kind",kind)
  var item=group[i]
  item.show()
  if parent==self:
   item.position=STALL+Vector3((i%4-1.5)*.52,1.55,.87-(i/4)*.32)
  else:
   item.position=Vector3((i%3-1)*.21,.67+(i/3)*.33,.41+(i/3)*.14)
   if parent==tractor: item.position+=Vector3(0,.15,.54)
   item.rotation.z=(1-i%3)*.24
func bounce(pos:Vector3,destination:Node3D,kind:String,source:Node3D=null):
 if source: troupe.action(self,source,"deposit")
 elif destination==player or destination==worker:
  troupe.action(self,destination,"harvest")
 else: troupe.action(self,player if pos.distance_to(player.position)<1.2 else worker,"deposit")
 if controls.reduced_motion: return
 if not source and (destination==player or destination==worker):
  for j in range(4):
   var peak=Vector3(cos(j*1.57)*.42,.32+.1*j,sin(j*1.57)*.42)
   var petal=box(self,pos,Vector3(.07,.16,.055),Color("ffda55") if j%2 else Color("9bb33f"))
   petal.rotation.z=j
   var cut=create_tween().set_parallel()
   cut.tween_property(petal,"position",pos+peak,.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
   cut.tween_property(petal,"rotation:x",PI,.32)
   cut.tween_property(petal,"scale",Vector3.ZERO,.19).set_delay(.14)
   cut.chain().tween_callback(petal.queue_free)
 var item=asset_model(STOCK[kind],self,1.65)
 item.position=pos
 var tween=create_tween()
 tween.tween_method(func(t):
  var end=destination.global_position+Vector3(0,1.35,0)
  item.position=pos.lerp(end,t)+Vector3.UP*sin(t*PI)*.85
 ,0.0,1.0,.32)
 tween.tween_callback(item.queue_free)
func interact(pos:Vector3,inv:Dictionary,limit:int):
 if pos.distance_to(MILL)<2.5:
  if sim.transfer_up_to(inv,sim.mill,"wheat",40)>0: troupe.action(self,player,"mill")
  sim.transfer_up_to(sim.mill,inv,"flour",limit)
 if pos.distance_to(MARKET)<2.6:
  for key in ["corn","wheat","flour"]:
   if sim.transfer_up_to(inv,sim.market,key,100)>0: bounce(pos+Vector3.UP,self_marker(STALL+Vector3(1,0,.75)),key)
 if pos.distance_to(CASH)<2.15 and is_same(inv,sim.bag):
  var n:int=sim.collect()
  if n>0:
   troupe.action(self,player,"cash")
   notice="Collected $%d at the till"%n
func self_marker(pos:Vector3)->Node3D:
 var n=Node3D.new()
 add_child(n)
 n.position=pos
 get_tree().create_timer(0.5).timeout.connect(n.queue_free)
 return n
func worker_tick(dt:float):
 if not sim.worker: return
 var cargo=sim.worker_bag
 var milling=sim.worker_job=="mill"
 var destination=MARKET
 var loaded=sim.total(cargo)
 var market_ready=sim.total(sim.market)<100
 var mill_ready=sim.total(sim.mill)<40
 worker_reason="Delivering to market"
 if milling and loaded==6 and not mill_ready:
  # Clear the cargo bed rather than deadlocking with full output storage.
  worker_reason="Mill full • selling load"
 elif milling and cargo.corn==0 and cargo.flour==0 and (sim.mill.flour>0 or loaded>=6 or not mill_ready):
  destination=MILL
  worker_reason="Collecting flour" if sim.mill.flour else "Supplying mill"
  if not mill_ready and not sim.mill.flour:
   worker_reason="Waiting for mill space"
   return
 elif loaded<6 and (market_ready or milling) and not (milling and (cargo.corn or cargo.flour)):
  if worker_target<0 or sim.crops[worker_target].growth<1:
   worker_target=-1
   var best:float=INF
   for i in range(crops.size()):
    if sim.crops[i].growth<1: continue
    if milling and sim.crops[i].type!="wheat": continue
    if sim.worker_job=="corn" and sim.crops[i].type!="corn": continue
    var distance=worker.position.distance_to(crops[i].position)
    if crops[i].position.distance_to(player.position)<2.1: distance+=6
    if distance<best:
     best=distance
     worker_target=i
  if worker_target>=0:
   destination=crops[worker_target].position
   worker_reason="Harvesting "+str(sim.crops[worker_target].type)
  elif loaded==0:
   worker_reason="Waiting for ripe crops"
   return
  elif milling:
   destination=MILL
   worker_reason="Supplying mill"
 if destination==MARKET and not market_ready:
  worker_reason="Waiting for market space"
  return
 var dir=destination-worker.position
 if dir.length()>0.5:
  worker.position+=dir.normalized()*minf(dt*3,dir.length())
  worker.rotation.y=lerp_angle(worker.rotation.y,atan2(-dir.x,-dir.z),1-exp(-dt*12))
 elif destination==MARKET or destination==MILL:
  var prior=cargo.duplicate()
  if sim.worker_transfer("market" if destination==MARKET else "mill")>0:
   var counter=STALL+Vector3(1,0,.75) if destination==MARKET else MILL+Vector3.RIGHT
   for key in prior:
    if prior[key]>cargo[key]: bounce(worker.position+Vector3.UP,self_marker(counter),key,worker)
    if prior[key]<cargo[key]: bounce(counter+Vector3.UP,worker,key,worker)
  worker_target=-1
 elif worker_target>=0:
  if sim.harvest(worker_target,cargo,6): bounce(crops[worker_target].position+Vector3.UP,worker,sim.crops[worker_target].type)
  worker_target=-1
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
 player.position=MILL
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
 update_region()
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

func tap_target(ray:Vector3,dir:Vector3,hit:Vector3)->Vector3:
 # Ground taps on the loading crate should stop alongside it.
 if hit.distance_to(Vector3(-6.65,0,6))<.94: return Vector3(-5.8,0,5.5)
 for house in buildings:
  if house.loading!=null and house.bounds.intersects_ray(ray,dir)!=null:
   return house.loading
 return hit.clamp(Vector3(-12,0,-11),Vector3(12,0,11))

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
