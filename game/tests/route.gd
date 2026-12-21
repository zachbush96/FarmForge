extends SceneTree
var farm
var out=OS.get_environment("ROUTE_DIR")
var start=Time.get_ticks_msec()
var frames=0
var last=0
var keys={}
var soundtrack:AudioEffectRecord
var samples=[]
var last_frame=0
var timestamps=[]
var events={}
var automated=false
var delivered=false
func checkpoint(tag):
 if not events.has(tag):
  events[tag]=true
  print("event ",tag," wall ",(Time.get_ticks_msec()-start)*.001," game ",farm.elapsed)
func click_button(title):
 for button in farm.controls.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and (button.text.begins_with(title) or button.tooltip_text==title):
   if farm.controls.sheet.visible and farm.controls.sheet_scroll.is_ancestor_of(button):
    farm.controls.sheet_scroll.ensure_control_visible(button)
    await process_frame
    await process_frame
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
 if soundtrack:
  soundtrack.set_recording_active(false)
  soundtrack.get_recording().save_to_wav(out+"/game.wav")
 if samples.is_empty(): return
 var f=FileAccess.open(out+"/timestamps.txt",FileAccess.WRITE)
 for t in timestamps: f.store_line(str(t))
 f.close()
 samples.sort()
 print("render samples ",samples.size()," median ms ",samples[samples.size()/2]," p95 ms ",samples[int(samples.size()*.95)])
# Keep an isolated render running if another desktop window receives focus.
# The station suite separately injects focus loss and checks cancellation.
func _process(_dt:float)->bool:
 if is_instance_valid(farm) and farm.station_suspended:
  farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 return false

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
 if sim.worker_job=="mill" and sim.worker_bag.flour>0:
  automated=true
  checkpoint("worker_flour")
 if automated and sim.worker_bag.flour==0 and farm.worker.position.distance_to(farm.MARKET)<.7:
  delivered=true
  checkpoint("worker_delivery")
 if Time.get_ticks_msec()-last>=50 and OS.get_environment("BENCH")!="yes":
  last=Time.get_ticks_msec()
  root.get_texture().get_image().save_jpg(out+"/%05d.jpg"%frames,.88)
  timestamps.append(last)
  frames+=1
 if Time.get_ticks_msec()-start>135000: quit(3)
func steer(v):
 for k in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_E]:
  var down=bool({KEY_A:v.x<-.19,KEY_D:v.x>.19,KEY_W:v.y<-.19,KEY_S:v.y>.19,KEY_E:false}[k])
  if keys.get(k,false)!=down or (down and not Input.is_physical_key_pressed(k)):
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
  var v=farm.world_to_stick(Vector3(x,0,z)-p)
  steer(v if v.length()<.7 else v.normalized())
  if v.length()<.35: break
  await process_frame
 steer(Vector2.ZERO)
 await create_timer(.31).timeout
func play():
 farm=load("res://scenes/farm.tscn").instantiate()
 root.add_child(farm)
 if OS.get_environment("SOUNDTRACK")=="yes":
  soundtrack=AudioEffectRecord.new()
  AudioServer.add_bus_effect(0,soundtrack)
  soundtrack.set_recording_active(true)
 RenderingServer.frame_post_draw.connect(record)
 await create_timer(.45).timeout
 mark("start")
 if OS.get_environment("REVIEW")=="yes":
  await review()
  return
 if OS.get_environment("GESTURES")=="yes":
  await gestures()
  return
 if OS.get_environment("RESTORE")=="yes":
  mark("restored")
  if OS.get_environment("JOB")=="yes" and farm.sim.worker_job!="mill":
   quit(10)
   return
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
  await go(farm.MARKET.x,farm.MARKET.z)
  await create_timer(2.2).timeout
  mark("market%d"%lap)
  await go(farm.CASH.x,farm.CASH.z)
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
 await go(farm.MILL_OUT.x,farm.MILL_OUT.z)
 await create_timer(.65).timeout
 print("driving ",farm.driving," mill ",farm.sim.mill," worker ",farm.sim.worker_bag)
 mark("production")
 metrics()
 if OS.get_environment("JOB")=="yes":
  await click_button("Farm")
  await click_button("Team")
  mark("jobs")
  await click_button("Mill flour")
  await go(1,4)
  var deadline=farm.elapsed+40.0
  while not delivered and farm.elapsed<deadline:
   await process_frame
  mark("delivery")
  if not delivered:
   quit(9)
   return
 farm.save_game()
 if not farm.driving or not farm.sim.worker or not farm.sim.bag.flour: quit(5)
 else: quit()
func touch(index,point,down):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=point
 e.pressed=down
 root.push_input(e,true)
func gestures():
 var c=farm.controls
 if OS.get_environment("RESTORE")=="yes":
  if not c.pref("fixed",false) or farm.sim.money!=0: quit(7)
  else:
   print("PREFERENCES_RESTORED")
   quit()
  return
 var default_size=farm.camera.size
 var initial=farm.camera.rotation
 for pitch in [32,51]:
  farm.camera.size=10.5 if pitch==32 else 19
  farm.camera.rotation.x=deg_to_rad(-pitch)
  farm.camera.h_offset=0
  farm.camera.v_offset=(farm.camera.to_local(farm.player.position)).y
  await create_timer(.25).timeout
  mark("angle%d"%pitch)
 farm.camera.rotation=initial
 farm.camera.v_offset=0
 farm.camera.size=default_size
 var origin=c.safe.position+c.origin
 var point=origin+Vector2.RIGHT*72
 touch(1,origin,true)
 var drag=InputEventScreenDrag.new()
 drag.index=1
 drag.position=point
 root.push_input(drag,true)
 touch(2,origin,true)
 touch(2,origin,false)
 await create_timer(.32).timeout
 mark("touch")
 var ok=c.finger==1 and farm.joystick.x>.5 and farm.player.position.x>-4.5
 touch(1,point,false)
 ok=ok and farm.joystick.is_zero_approx()
 touch(3,origin,true)
 c.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 ok=ok and c.finger==-1 and farm.joystick.is_zero_approx()
 await click_button("Settings")
 await click_button("Stick")
 ok=ok and c.pref("fixed",false)
 mark("fixed")
 await click_button("Done")
 await click_button("Farm")
 mark("farm")
 await click_button("Done")
 var invalid="user://farm_slot_2.json"
 var file=FileAccess.open(invalid,FileAccess.WRITE)
 file.store_string("invalid")
 file.close()
 farm.switch_slot()
 farm.save_game()
 ok=ok and farm.protected_slot and FileAccess.get_file_as_string(invalid)=="invalid"
 print("GESTURES_AND_PROTECTION ",ok)
 quit(0 if ok else 8)

var failures=0
func check(ok,what):
 print("CHECK ",what," ",ok)
 if not ok: failures+=1

func review():
 var c=farm.controls
 var sim=farm.sim
 if OS.get_environment("RESTORE")=="yes":
  check(sim.unlocked and sim.region==1 and sim.money==0 and sim.tractor,"garden visit restored")
  quit(failures)
  return
 await click_button("Settings")
 await click_button("Tap to move")
 await click_button("Done")
 for hand in ["left","right"]:
  if hand=="right":
   await click_button("Settings")
   await click_button("Hand")
   await click_button("Done")
  check(c.pref("right",false)==(hand=="right"),hand)
  await go(-6,1)
  check(sim.bag.corn>0,"corn")
  for station in ["stall","till","mill"]:
   var world={"stall":farm.STALL+Vector3.UP,"till":farm.CASH,"mill":farm.MILL+Vector3(2,1,0)}[station]
   var pos=farm.camera.unproject_position(world)
   if station=="stall" and hand=="left": pos=farm.camera.unproject_position(farm.MARKET)
   print("tap ",station," ",pos)
   touch(1,pos,true)
   touch(1,pos,false)
   check(c.walking,station+" accepted")
   var deadline=farm.elapsed+5
   while c.walking and farm.elapsed<deadline: await process_frame
   await create_timer(.45).timeout
   var target={"stall":farm.MARKET,"till":farm.CASH,"mill":farm.MILL}[station]
   check(farm.player.position.distance_to(target)<2.15,station+" arrival")
   if station=="stall": check(sim.total(sim.bag)==0,"deposit")
   mark(hand+station)
  var origin=c.safe.position+c.origin
  touch(3,origin,true)
  var drag=InputEventScreenDrag.new()
  drag.position=origin+Vector2.RIGHT*64
  drag.index=3
  root.push_input(drag,true)
  check(farm.joystick.x>.5,"drag")
  touch(3,drag.position,false)
  check(not c.walking and farm.joystick.is_zero_approx(),"release")
 # Separate development fixture. Approach both footprints via movement events.
 for mode in ["foot","tractor"]:
  if mode=="tractor":
   sim.money=90
   farm.purchase("tractor")
   await go(9,0)
   await click_button("Ride")
   check(farm.driving,"ride")
  for p in [Vector2(7.64,4.73),Vector2(8.2,4.7)]:
   await go(p.x,p.y)
   var idx=0
   check(farm.buildings[idx].faded and farm.player.position.distance_to(Vector3(p.x,0,p.y))<.65,"revealed")
   mark(mode+str(idx))
 await click_button("Step down")
 await go(0,3)
 sim.money=120
 await click_button("Farm")
 mark("offer")
 await click_button("North garden")
 check(sim.unlocked and sim.money==0,"price")
 await click_button("Farm")
 await click_button("Saves")
 await click_button("Visit north garden")
 check(sim.region==1 and sim.tractor and sim.money==0,"garden visit")
 farm.save_game()
 quit(failures)
