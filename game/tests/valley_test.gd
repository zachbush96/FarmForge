extends "res://tests/phone_layout.gd"
# Render the most demanding property state on a fresh, disposable project.
# The road route covers the same UI with real pointer and joystick events.
const Cat=preload("res://systems/farm_catalog.gd")
const Sim=preload("res://systems/simulation.gd")

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeValley-") or out.is_empty() or FileAccess.file_exists("user://farm_slot_1.json"):
  quit(2)
  return
 call_deferred("play")

func advance(n:int):
 for i in range(n): farm._process(1./30.)

func point(tag:String,at:Vector3):
 farm.player.position=farm.valley.ORIGIN+at
 farm.orchard.frame_farm(farm,0.,true,true)
 advance(3)
 for frame in range(3): await process_frame
 await RenderingServer.frame_post_draw
 mark(tag)

func book(tag:String,tab:int):
 var panel=farm.controls
 panel.book.open(panel,tab)
 for i in range(9):
  advance(1)
  await process_frame
 await RenderingServer.frame_post_draw
 mark(tag)
 layout_checks()
 var rect=panel.sheet_scroll.get_global_rect()
 for b in panel.page.find_children("*","Button",true,false):
  var shape=b.get_global_rect()
  check(shape.position.x>=rect.position.x-1 and shape.end.x<=rect.end.x+1,"contained "+b.tooltip_text+" "+b.text)
 panel.close_sheet()

func play():
 mount_farm()
 farm.set_process(false)
 var s=farm.sim
 var r=s.road
 var people=farm.troupe.cast.size()
 var buildings=farm.buildings.size()
 s.money=4000
 s.earned=4000
 s.bag.corn=5
 s.tractor=true
 advance(2)
 await book("map",0)
 await book("tools",3)
 check(farm.invest("deed",1250)==1250 and r.farms.size()==1,"purchase the farm from Cider Hollow")
 check(farm.visit_farm(1) and farm.valley.active,"enter the first property")
 var v=farm.valley
 var lot=r.current
 check(v.kit.models.size()==8 and v.kit.intake and v.kit.outlet and v.kit.rotor,"eight models and live sockets")
 check(lot.open_count()==64 and v.hand_nodes.size()==0,"empty crew and initial plots")
 await point("new",v.START)
 await book("build",1)
 await book("orders",2)
 await book("goals",0)
 await point("edge",lot.extend_at()+Vector3(1.6,0,1.6))
 await point("field",lot.position(23))
 check(lot.pack.harvest>0,"walking amid new crops fills a local pack")
 var keep=lot.pack.harvest
 check(farm.visit_farm(0) and not farm.valley.active and s.bag.corn==5,"home retains its own inventory")
 check(farm.visit_farm(1) and r.current.pack.harvest==keep,"farm retains its own inventory")
 v=farm.valley
 for id in ["crew","crew","haul","press","bank"]:
  var amount=r.remaining(id)
  check(amount>0 and farm.invest(id,amount)==amount,"buy "+id)
 check(s.money==194,"spend $3,806 from the reported $4,000")
 await point("hired",Vector3(1.5,0,1.1))
 advance(180)
 await point("truck",Vector3(4.7,0,1.6))
 advance(540)
 await point("press",Vector3(2.45,0,4.5))
 check(lot.batches>0 and lot.sold>0 and s.money>194,"truck, processor, cashier and bank run without user input")
 farm.player.position=v.ORIGIN+v.START
 for cycle in range(15):
  if lot.sold>=50: break
  advance(180)
  await process_frame
 check(lot.sold>=50,"market serves 50 customers")
 # Stress-fixture funding is isolated from the $4,000 opening above.
 s.money+=1500000
 s.earned+=1500000
 for id in Cat.LOCAL:
  for i in range(lot.levels[id],Cat.COSTS[id].size()):
   var amount=r.remaining(id)
   check(amount>0 and farm.invest(id,amount)==amount,"add "+id+" tier "+str(i+1))
 check(lot.built()==33 and lot.open_count()==112 and v.hand_nodes.size()==8 and v.employees.size()==1,"complete orchard, eight pickers and a manager")
 advance(140)
 await point("mature",v.START)
 await book("complete",1)
 await book("town",4)
 await book("shipping",2)
 await point("stalls",Vector3(-5.2,0,5.25))
 await point("dispatch",Vector3(-8.85,0,5.35))
 await point("water",Vector3(8.85,0,4.32))
 await point("silo",Vector3(4.4,0,8.6))
 farm.player.position=v.position("dock")
 advance(maxi(0,floori((lot.rail_time()*.976-lot.rail_clock)*30)))
 await point("platform",Vector3(.8,0,11.3))
 var crates=lot.freight
 var before_train=lot.exported
 check(v.train and crates>0 and v.train.train.visible,"built a working export siding")
 advance(32)
 await point("train",Vector3(1.3,0,11.5))
 check(lot.exported==before_train+crates or lot.exported==before_train+crates+1,"dock sells actual inventory on departure")
 advance(72)
 await point("rolling",Vector3(2.7,0,11.8))
 farm.controls.reduced_motion=true
 advance(10)
 await point("calm-train",Vector3(2.3,0,11.55))
 check(v.train.train.visible,"calm mode keeps train parked")
 farm.controls.reduced_motion=false
 await point("grove",lot.position(80))
 await point("end",Vector3(1.2,0,lot.north()))
 check(farm.invest("boots",190)==190,"shared equipment installment")
 farm.save_game()
 var copy=Sim.new()
 check(copy.restore(JSON.parse_string(FileAccess.get_file_as_string(farm.save_path()))) and copy.road.active==1 and copy.road.paid.boots==190,"mature site and partial upgrade load from disk")
 check(farm.visit_farm(0),"restore home")
 advance(30)
 await process_frame
 await process_frame
 var count=farm.get_child_count()
 var previous=s.money
 for cycle in range(4):
  check(farm.visit_farm(1),"revisit "+str(cycle))
  advance(3)
  check(farm.visit_farm(0),"return "+str(cycle))
  advance(15)
  await process_frame
  await process_frame
  check(people==farm.troupe.cast.size() and buildings==farm.buildings.size(),"release actors and buildings")
  check(farm.get_child_count()<=count+3,"no accumulating scene props")
 check(s.money>previous,"manager pays while player works elsewhere")
 mark("home")
 print("VALLEY_RESULT failed=",failures," children=",count,"/",farm.get_child_count()," sales=",lot.sold," batches=",lot.batches," orders=",lot.contracts)
 farm.queue_free()
 await process_frame
 quit(1 if failures else 0)
