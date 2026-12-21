extends SceneTree
var farm
var failures=0
var out=OS.get_environment("STATION_CAPTURE")
# Keep an isolated render running if another desktop window receives focus.
# The station suite separately injects focus loss and checks cancellation.
func _process(_dt:float)->bool:
 if is_instance_valid(farm) and farm.station_suspended:
  farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 return false

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeStationsTouch-") or out.is_empty(): quit(2);return
 call_deferred("play")
func check(ok,label):
 print("TOUCH_CHECK ",label," ",ok)
 if not ok: failures+=1
func touch(i,p,down,cancel=false):
 var e=InputEventScreenTouch.new();e.index=i;e.position=p;e.pressed=down;e.canceled=cancel;root.push_input(e,true)
func drag(i,p):
 var e=InputEventScreenDrag.new();e.index=i;e.position=p;root.push_input(e,true)
func click(title):
 for b in farm.controls.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and (b.text.begins_with(title) or b.tooltip_text==title):
   if farm.controls.sheet.visible and farm.controls.sheet_scroll.is_ancestor_of(b):
    farm.controls.sheet_scroll.ensure_control_visible(b)
    await process_frame
    await process_frame
   for down in [true,false]:
    var e=InputEventMouseButton.new();e.position=b.get_global_rect().get_center();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
    await process_frame
   await create_timer(.12).timeout
   return
 check(false,"button "+title)
func mark(tag):
 print("TOUCH_MARK ",tag," pos=",farm.player.position," viewport=",root.size)
 root.get_texture().get_image().save_png(out+"/"+tag+".png")
func walk_tap(world):
 var p=farm.camera.unproject_position(world)
 touch(3,p,true);touch(3,p,false)
 check(farm.controls.walking,"tap accepted "+str(world))
 var end=Time.get_ticks_msec()+6500
 while farm.controls.walking and Time.get_ticks_msec()<end: await process_frame
 await create_timer(.32).timeout
 check(farm.player.position.distance_to(world)<.7,"tap arrived "+str(world))
func play():
 farm=load("res://scenes/farm.tscn").instantiate();root.add_child(farm)
 await create_timer(.5).timeout
 var c=farm.controls
 var p=c.safe.position+c.origin
 var before=farm.player.position
 touch(1,p,true);drag(1,p+Vector2(58,-58))
 touch(2,p,true);touch(2,p,false)
 check(c.finger==1 and farm.joystick.x>.3 and farm.joystick.y<-.3 and farm.joystick.length()<=1.001,"diagonal stick ignores second finger")
 await create_timer(.45).timeout
 check(farm.world_to_stick(farm.player.position-before).x>.4 and farm.world_to_stick(farm.player.position-before).y<-.4,"simulated touch moves farmer diagonally")
 mark("touch-stick")
 touch(1,p,false)
 check(c.finger==-1 and farm.joystick.is_zero_approx(),"touch up stops joystick")
 await click("Settings");await click("Stick");await click("Hand")
 check(c.pref("fixed",false) and c.pref("right",false),"fixed right handed options")
 mark("touch-settings")
 await click("Done")
 p=c.safe.position+c.origin
 touch(1,p,true);drag(1,p+Vector2(2,2))
 check(farm.joystick.is_zero_approx(),"deadzone stays still")
 drag(1,p+Vector2(-60,-40));await create_timer(.3).timeout
 check(farm.joystick.x<-.3,"right stick moves")
 touch(1,p,false,true)
 check(c.finger==-1 and farm.joystick.is_zero_approx(),"canceled touch clears input")
 await click("Settings");await click("Tap to move");await click("Reduce motion");await click("Effects");await click("Effects");await click("Haptics")
 check(c.pref("tap",false) and c.reduced_motion and c.sfx==0 and not c.haptics,"tap and accessibility settings")
 await click("Done")
 await walk_tap(farm.MARKET)
 mark("touch-market")
 await walk_tap(farm.CASH)
 mark("touch-till")
 var before_money=farm.sim.money
 await walk_tap(Vector3(-1,0,9.5))
 await create_timer(1).timeout
 check(farm.sim.money==before_money and farm.sim.capacity==12,"unaffordable dwell does not charge")
 mark("touch-purchase")
 await click("Farm")
 check(c.sheet.visible and farm.joystick.is_zero_approx() and not c.walking,"UI tap opens sheet without movement")
 await click("Hire hand")
 check(c.sheet.visible and c.purchase_feedback==farm.purchase_reason("worker"),"touch-path failure remains readable")
 mark("touch-failure")
 await click("Done")
 p=c.safe.position+c.origin;touch(1,p,true);drag(1,p+Vector2.LEFT*60)
 c.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);farm.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(c.finger==-1 and farm.joystick.is_zero_approx() and farm.station_suspended,"focus loss clears touch and station intent")
 farm.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
 check(not farm.station_suspended,"resume gate clears")
 farm.save_game()
 print("STATIONS_SIMULATED_TOUCH_RESULT failures=",failures)
 quit(failures)
