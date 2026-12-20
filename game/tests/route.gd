extends SceneTree
var farm
var out=OS.get_environment("ROUTE_DIR")
var start=Time.get_ticks_msec()
var frames=0
var last=0
var keys={}
var samples=[]
var last_frame=0
var timestamps=[]
var events={}
func checkpoint(tag):
 if not events.has(tag):
  events[tag]=true
  print("event ",tag," wall ",(Time.get_ticks_msec()-start)*.001," game ",farm.elapsed)
func click_button(title):
 for button in farm.controls.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and button.text.begins_with(title):
   for down in [true,false]:
    var click=InputEventMouseButton.new()
    click.position=button.get_global_rect().get_center()
    click.button_index=MOUSE_BUTTON_LEFT
    click.pressed=down
    root.push_input(click,true)
    await process_frame
   await create_timer(.25).timeout
   return
 push_error("Missing action "+title)
 quit(4)
func metrics():
 if samples.is_empty(): return
 var f=FileAccess.open(out+"/timestamps.txt",FileAccess.WRITE)
 for t in timestamps: f.store_line(str(t))
 f.close()
 samples.sort()
 print("render samples ",samples.size()," median ms ",samples[samples.size()/2]," p95 ms ",samples[int(samples.size()*.95)])
func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeRoute-") or out.is_empty():
  quit(2)
  return
 seed(187)
 call_deferred("play")
func mark(tag):
 print(tag," ",(Time.get_ticks_msec()-start)*.001," ",farm.elapsed," ",farm.player.position," ",farm.sim.bag," $",farm.sim.money," cash ",farm.sim.cash," fps ",Engine.get_frames_per_second()," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," mem ",OS.get_static_memory_usage())
 root.get_texture().get_image().save_png(out+"/"+tag+".png")
func record():
 var now=Time.get_ticks_usec()
 if last_frame and farm.elapsed>1: samples.append((now-last_frame)*.001)
 last_frame=now
 var sim=farm.sim
 if sim.bag.corn: checkpoint("corn")
 if sim.total(sim.bag)==sim.capacity: checkpoint("full")
 if sim.total(sim.market): checkpoint("deposit")
 if sim.cash+sim.earned: checkpoint("sale")
 if sim.earned: checkpoint("collected")
 if sim.total(sim.worker_bag): checkpoint("worker_pick")
 if farm.driving: checkpoint("driving")
 if sim.mill.wheat: checkpoint("milling")
 if sim.bag.flour: checkpoint("flour")
 if Time.get_ticks_msec()-last>=50:
  last=Time.get_ticks_msec()
  root.get_texture().get_image().save_jpg(out+"/%05d.jpg"%frames,.88)
  timestamps.append(last)
  frames+=1
 if Time.get_ticks_msec()-start>135000: quit(3)
func steer(v):
 for k in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_E]:
  var down=bool({KEY_A:v.x<-.19,KEY_D:v.x>.19,KEY_W:v.y<-.19,KEY_S:v.y>.19,KEY_E:false}[k])
  if keys.get(k,false)!=down:
   keys[k]=down
   var e=InputEventKey.new()
   e.physical_keycode=k
   e.keycode=k
   e.pressed=down
   Input.parse_input_event(e)
func go(x,z):
 var t=farm.elapsed
 while farm.elapsed-t<9:
  var p=farm.player.position+farm.velocity*farm.velocity.length()/44.0
  var v=Vector2(x-p.x,z-p.z)
  steer(v)
  if v.length()<.35: break
  await process_frame
 steer(Vector2.ZERO)
 await create_timer(.31).timeout
func play():
 farm=load("res://scenes/farm.tscn").instantiate()
 root.add_child(farm)
 RenderingServer.frame_post_draw.connect(record)
 await create_timer(.45).timeout
 mark("start")
 if OS.get_environment("RESTORE")=="yes":
  mark("restored")
  if OS.get_environment("SHORT")!="yes" and (not farm.sim.worker or not farm.sim.tractor or not farm.sim.bag.flour):
   quit(6)
   return
  quit()
  return
 await go(-6,1)
 mark("corn")
 for lap in range(6):
  for pos in [Vector2(-6,-5),Vector2(-4,-5),Vector2(-4,1),Vector2(-2,1),Vector2(-2,-5),Vector2(0,-5),Vector2(0,1),Vector2(2,1),Vector2(2,-5)]:
   await go(pos.x,pos.y)
   if farm.sim.total(farm.sim.bag)>=farm.sim.capacity: break
  mark("load%d"%lap)
  await go(-6,4.8)
  mark("market%d"%lap)
  await go(-4,6.6)
  mark("cash%d"%lap)
  if OS.get_environment("SHORT")=="yes":
   farm.controls.open_settings()
   await create_timer(.4).timeout
   mark("settings")
   farm.controls.show_farm()
   await create_timer(.35).timeout
   mark("management")
   farm.save_game()
   quit()
   return
  var kind=["capacity","worker","tractor"][mini(lap,2)]
  var target={"capacity":25,"worker":45,"tractor":90}[kind]
  while farm.sim.money<target and farm.sim.total(farm.sim.market)>0: await process_frame
  await create_timer(.35).timeout
  if farm.sim.money>=target:
   await click_button("Farm")
   await click_button({"capacity":"Pack","worker":"Hire","tractor":"Tractor"}[kind])
   mark(kind)
  if farm.sim.tractor: break
 await go(9,0)
 await click_button("Ride")
 await go(4,-4)
 mark("ride")
 await go(1,-3)
 await go(5,4)
 mark("mill")
 await create_timer(5.6).timeout
 print("driving ",farm.driving," mill ",farm.sim.mill," worker ",farm.sim.worker_bag)
 mark("production")
 farm.save_game()
 metrics()
 if not farm.driving or not farm.sim.worker or not farm.sim.bag.flour: quit(5)
 else: quit()
