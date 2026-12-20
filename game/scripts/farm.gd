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
var hud:Label
var message:Label
var region_title:Label
var cash_mesh:Node3D
var goods:Array[Node3D]=[]
var customers:Array[Node3D]=[]
var joystick:Vector2=Vector2.ZERO
var joy_origin:Vector2=Vector2.ZERO
var joy_id:int=-1
var joy_base:Panel
var joy_knob:Panel
var velocity:Vector3=Vector3.ZERO
var driving:bool=false
var elapsed:float=0
var autosave:float=0
var harvest_clock:float=0
var worker_target:int=-1
var worker_reason:String="Waiting for ripe crops"
var notice:String="Welcome! Walk into the golden corn."
var slot:int=1
var speed:float=1
var developer:bool=false
var dev_panel:VBoxContainer
var floor_mesh:MeshInstance3D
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
func decorate():
 for pos in [Vector3(-11,0,-9),Vector3(10,0,-8),Vector3(11,0,8),Vector3(-11,0,9)]:
  var tree=asset_model("tree",self,1.5)
  if tree: tree.position=pos
 var barn=asset_model("small_barn",self,1.6)
 if barn: barn.position=Vector3(7,0,-7)
 var shed=asset_model("storage_shed",self,1.4)
 if shed: shed.position=Vector3(-10,0,-4)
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
 label.font_size=42
 label.outline_size=8
 label.pixel_size=0.008
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 add_child(label)
 label.position=pos
func actor(color:Color)->Node3D:
 var n=Node3D.new()
 add_child(n)
 box(n,Vector3(0,0.8,0),Vector3(0.65,0.9,0.5),color)
 sphere(n,Vector3(0,1.5,0),0.3,Color("ffd6a0"))
 box(n,Vector3(0,1.8,0),Vector3(0.9,0.12,0.7),Color("e7b45b"))
 box(n,Vector3(-0.2,0.2,0),Vector3(0.23,0.5,0.3),Color("273c50"))
 box(n,Vector3(0.2,0.2,0),Vector3(0.23,0.5,0.3),Color("273c50"))
 return n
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
 floor_mesh=box(self,Vector3(0,-0.3,0),Vector3(30,0.5,26),Color("7eaa64"))
 box(self,Vector3(0,-0.01,5.5),Vector3(27,0.05,4),Color("c2aa7c"))
 for x in [-13,13]:
  box(self,Vector3(x,0.55,-1),Vector3(0.15,1.1,23),Color("e1c59a"))
 for z in range(4):
  box(self,Vector3(-1,0,-5+z*2),Vector3(12,0.08,1.5),Color("806146"))
 for c in sim.crops:
  var crop=Node3D.new()
  add_child(crop)
  crop.position=Vector3(c.x,0,c.z)
  for dx in [-0.35,0.35]:
   box(crop,Vector3(dx,0.55,0),Vector3(0.12,1.1,0.12),Color("4f863d"))
   box(crop,Vector3(dx,1,0),Vector3(0.32,0.55,0.28),Color("efd15b") if c.type=="corn" else Color("d5b37b"))
  replace_with_asset("crop_"+str(c.type)+"_mature",crop,1.4)
  crops.append(crop)
 player=actor(Color("3374a2"))
 player.position=Vector3(-5,0,2.5)
 worker=actor(Color("c85c43"))
 worker.position=Vector3(-9,0,1)
 var market_root=Node3D.new()
 add_child(market_root)
 market_root.position=MARKET
 box(market_root,Vector3(0,0.6,0),Vector3(3,1.2,1.4),Color("906346"))
 box(market_root,Vector3(0,2,0),Vector3(3.5,0.25,2),Color("d56b46"))
 replace_with_asset("market_stall",market_root,1.7)
 sign_at("MARKET • auto deposit",MARKET+Vector3(0,2.8,0))
 cash_mesh=Node3D.new()
 add_child(cash_mesh)
 cash_mesh.position=CASH
 for i in range(5):
  var coin=asset_model("resource_coin",cash_mesh,3.6)
  coin.position=Vector3(.07*sin(i),i*.125,0)
 sign_at("Till",CASH+Vector3(0,1.35,0))
 var mill_root=Node3D.new()
 add_child(mill_root)
 mill_root.position=MILL
 box(mill_root,Vector3(0,1,0),Vector3(2.5,2,2),Color("e3d5b7"))
 box(mill_root,Vector3(0,2.1,0),Vector3(2.9,0.25,2.4),Color("627e93"))
 replace_with_asset("feed_mill",mill_root,1.4)
 sign_at("MILL • 2 wheat → flour\nStand nearby to transfer",MILL+Vector3(0,3,0))
 tractor=Node3D.new()
 add_child(tractor)
 tractor.position=Vector3(9,0,0)
 box(tractor,Vector3(0,0.9,0),Vector3(1.5,1.1,2.2),Color("cf5440"))
 box(tractor,Vector3(0,1.7,0.4),Vector3(1,0.7,0.8),Color("a6cdd0"))
 for x in [-0.9,0.9]:
  for z in [-0.7,0.7]: sphere(tractor,Vector3(x,0.5,z),0.5,Color("344046"))
 replace_with_asset("basic_tractor",tractor,1.3)
 decorate()
 sign_at("TRACTOR • buy then Ride",Vector3(9,3,0))
 for i in range(3):
  var customer=actor([Color("935192"),Color("297065"),Color("bc5832")][i])
  customer.position=MARKET+Vector3(-i*1.25,0,1.95)
  customers.append(customer)
 camera=Camera3D.new()
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=25
 camera.position=Vector3(15,24,24)
 camera.look_at(Vector3.ZERO)
 make_ui()
 update_region()
 if "--playtest" in OS.get_cmdline_user_args(): call_deferred("run_playtest")
func make_ui():
 var canvas=CanvasLayer.new()
 add_child(canvas)
 var root=Control.new()
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 canvas.add_child(root)
 var top=PanelContainer.new()
 root.add_child(top)
 top.position=Vector2(20,16)
 top.size=Vector2(940,95)
 var vb=VBoxContainer.new()
 top.add_child(vb)
 region_title=Label.new()
 region_title.add_theme_font_size_override("font_size",26)
 vb.add_child(region_title)
 hud=Label.new()
 hud.add_theme_font_size_override("font_size",18)
 vb.add_child(hud)
 message=Label.new()
 message.position=Vector2(24,117)
 message.add_theme_font_size_override("font_size",19)
 root.add_child(message)
 var buttons=VBoxContainer.new()
 root.add_child(buttons)
 buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 buttons.position=Vector2(1010,18)
 buttons.size=Vector2(245,600)
 add_button(buttons,"Backpack +8 • $25",func():purchase("capacity"))
 add_button(buttons,"Hire worker • $45",func():purchase("worker"))
 add_button(buttons,"Buy tractor • $90",func():purchase("tractor"))
 add_button(buttons,"Ride / exit tractor [E]",toggle_vehicle)
 add_button(buttons,"Unlock Orchard • $120",func():purchase("region"))
 add_button(buttons,"Travel to other farm",travel)
 add_button(buttons,"Save now",save_game)
 add_button(buttons,"Save slot: 1 / 2 / 3",switch_slot)
 add_button(buttons,"Zoom camera",func():camera.size=20 if camera.size>22 else 28)
 add_button(buttons,"30 / 60 FPS",func():Engine.max_fps=30 if Engine.max_fps==60 else 60)
 var help=Label.new()
 root.add_child(help)
 help.position=Vector2(240,674)
 help.text="WASD / arrows / controller • Drag lower-left to move • Harvest & deposit automatically"
 joy_base=Panel.new()
 root.add_child(joy_base)
 joy_base.position=Vector2(45,490)
 joy_base.size=Vector2(160,160)
 joy_base.modulate=Color(0.7,0.85,0.85,0.5)
 joy_base.mouse_filter=Control.MOUSE_FILTER_IGNORE
 joy_knob=Panel.new()
 root.add_child(joy_knob)
 joy_knob.size=Vector2(55,55)
 joy_knob.position=Vector2(97,542)
 joy_knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
 dev_panel=VBoxContainer.new()
 root.add_child(dev_panel)
 dev_panel.position=Vector2(350,210)
 dev_panel.visible=false
 add_button(dev_panel,"DEV: add $200",func():sim.money+=200)
 add_button(dev_panel,"DEV: speed 1x / 5x",func():speed=5 if speed==1 else 1)
 add_button(dev_panel,"DEV: test same gameplay actions",run_playtest)
func add_button(parent:Node,text:String,action:Callable):
 var b=Button.new()
 b.text=text
 b.custom_minimum_size=Vector2(235,43)
 b.pressed.connect(action)
 parent.add_child(b)
func purchase(kind:String):
 notice="Purchased "+kind if sim.buy(kind) else "Need more money, or already owned. Harvest and sell to earn."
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
 if floor_mesh: floor_mesh.material_override=mat(Color("7eaa64") if sim.region==0 else Color("89a474"))
func toggle_vehicle():
 if not sim.tractor:
  notice="Purchase the tractor for $90."
 elif driving or player.position.distance_to(tractor.position)<3:
  driving=not driving
  notice="Tractor: faster movement and wider harvesting" if driving else "Walking"
 else: notice="Walk to the red tractor, then Ride."
func switch_slot():
 save_game()
 slot=slot%3+1
 sim=Sim.new()
 load_game()
 driving=false
 worker_target=-1
 player.position=Vector3(-5,0,2.5)
 notice="Loaded save slot %d"%slot
 update_region()
func save_path()->String: return "user://farm_slot_%d.json"%slot
func save_game():
 var path=save_path()
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(sim.snapshot()))
  f.close()
  DirAccess.rename_absolute(path+".tmp",path)
func load_game():
 if FileAccess.file_exists(save_path()):
  var data=JSON.parse_string(FileAccess.get_file_as_string(save_path()))
  if data is Dictionary and sim.restore(data):
   var seconds=maxf(0,Time.get_unix_time_from_system()-float(data.get("saved_at",Time.get_unix_time_from_system())))
   var summary=sim.offline(seconds)
   notice="Offline %.0fs: $%d market cash, %d flour. Workers paused."%[seconds,summary.revenue,summary.flour_produced]
   save_game()
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED: save_game()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  joystick=Vector2.ZERO
  joy_id=-1
  velocity=Vector3.ZERO
func _unhandled_input(event):
 if event is InputEventKey and event.pressed:
  if event.keycode==KEY_E: toggle_vehicle()
  if event.keycode==KEY_F10:
   developer=not developer
   dev_panel.visible=developer
 if event is InputEventScreenTouch:
  var pos=event.position
  if event.pressed and pos.x<get_viewport().get_visible_rect().size.x*0.4 and pos.y>200:
   joy_id=event.index
   joy_origin=pos
  elif event.index==joy_id:
   joy_id=-1
   joystick=Vector2.ZERO
 if event is InputEventScreenDrag and event.index==joy_id:
  joystick=((event.position-joy_origin)/65).limit_length()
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
  var sale=create_tween()
  sale.tween_property(buyer,"position",MARKET+Vector3(.8,0,3.3),.36)
  sale.tween_property(buyer,"position",MARKET+Vector3(-2.5,0,3.3),.47)
  sale.tween_property(buyer,"position",MARKET+Vector3(-2.5,0,1.95),.16)
  var tip=asset_model("resource_coin",self,3)
  tip.position=MARKET+Vector3(1,1.6,1)
  var fly=create_tween()
  fly.tween_property(tip,"position",tip.position+Vector3.UP*1.5,.22)
  fly.tween_property(tip,"position",CASH+Vector3.UP*.6,.36)
  fly.tween_callback(tip.queue_free)
 var move=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
 if joystick.length()>0.1: move=joystick
 if Input.get_connected_joypads().size()>0:
  var id=Input.get_connected_joypads()[0]
  var axis=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
  if axis.length()>0.18: move=axis
 var direction=Vector3(move.x,0,move.y).limit_length()
 velocity=velocity.move_toward(direction*(8 if driving else 5),dt*22)
 player.position+=velocity*dt
 player.position.x=clampf(player.position.x,-12,12)
 player.position.z=clampf(player.position.z,-11,11)
 if direction.length()>0.1: player.rotation.y=lerp_angle(player.rotation.y,atan2(-direction.x,-direction.z),dt*12)
 if driving: tractor.position=player.position; tractor.rotation.y=player.rotation.y
 player.visible=not driving
 worker.visible=sim.worker
 tractor.visible=sim.tractor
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
 cash_mesh.visible=sim.cash>0
 cash_mesh.scale.y=.6+minf(sim.cash/30.0,1.2)
 for i in range(customers.size()):
  if i<2:
   var goal=MARKET+Vector3(-i*1.25,0,1.95)
   customers[i].position=customers[i].position.move_toward(goal,dt*3)
 var target=player.position*0.18+Vector3(15,24,24)
 camera.position=camera.position.lerp(target,delta*3)
 camera.look_at(player.position*0.18)
 joy_knob.position=Vector2(97,542)+joystick*55
 region_title.text="FARMFORGE  /  "+("Greenfield Valley" if sim.region==0 else "Orchard County")
 hud.text="$%d  |  Backpack %d/%d  |  Market %d  |  Cash $%d  |  Mill: %d wheat / %d flour"%[sim.money,sim.total(sim.bag),sim.capacity,sim.total(sim.market),sim.cash,sim.mill.wheat,sim.mill.flour]
 message.text=notice+"\n"+("Worker: "+worker_reason if sim.worker else "Goal: harvest → market → collect cash → hire worker ($45)")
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
   item.position=MARKET+Vector3((i%4-1.5)*.52,1.55,.87-(i/4)*.32)
  else:
   item.position=Vector3((i%3-1)*.21,.67+(i/3)*.33,.41+(i/3)*.14)
   if parent==tractor: item.position+=Vector3(0,.15,.54)
   item.rotation.z=(1-i%3)*.24
func bounce(pos:Vector3,destination:Node3D,kind:String):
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
  sim.transfer_up_to(inv,sim.mill,"wheat",40)
  sim.transfer_up_to(sim.mill,inv,"flour",limit)
 if pos.distance_to(MARKET)<2.6:
  for key in ["corn","wheat","flour"]:
   if sim.transfer_up_to(inv,sim.market,key,100)>0: bounce(pos+Vector3.UP,self_marker(MARKET),key)
 if pos.distance_to(CASH)<1.8 and inv==sim.bag:
  var n:int=sim.collect()
  if n>0: notice="Collected $%d! Try an upgrade or hire a worker."%n
func self_marker(pos:Vector3)->Node3D:
 var n=Node3D.new()
 add_child(n)
 n.position=pos
 get_tree().create_timer(0.5).timeout.connect(n.queue_free)
 return n
func worker_tick(dt:float):
 if not sim.worker: return
 var destination=MARKET
 if sim.total(sim.worker_bag)<6 and sim.total(sim.market)<95:
  if worker_target<0 or sim.crops[worker_target].growth<1:
   worker_target=-1
   var best:float=10000
   for i in range(crops.size()):
    var distance=worker.position.distance_to(crops[i].position)
    if sim.crops[i].growth>=1 and distance<best: best=distance; worker_target=i
  if worker_target>=0:
   destination=crops[worker_target].position
   worker_reason="Harvesting "+str(sim.crops[worker_target].type)
  elif sim.total(sim.worker_bag)==0:
   worker_reason="Waiting for ripe crops"
   return
 else: worker_reason="Delivering to market" if sim.total(sim.market)<100 else "Market full; waiting for customers"
 var dir=destination-worker.position
 if dir.length()>0.5:
  worker.position+=dir.normalized()*minf(dt*3,dir.length())
  worker.rotation.y=atan2(-dir.x,-dir.z)
 elif destination==MARKET:
  for key in ["corn","wheat","flour"]:
   if sim.transfer_up_to(sim.worker_bag,sim.market,key,100)>0:
    bounce(worker.position+Vector3.UP,self_marker(MARKET),key)
  worker_target=-1
 elif worker_target>=0:
  if sim.harvest(worker_target,sim.worker_bag,6): bounce(crops[worker_target].position+Vector3.UP,worker,sim.crops[worker_target].type)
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
