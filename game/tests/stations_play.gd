extends SceneTree
var farm
var out=OS.get_environment("STATION_CAPTURE")
var held={}
var failures=0
var samples=[]
var prev=0
# Keep an isolated render running if another desktop window receives focus.
# The station suite separately injects focus loss and checks cancellation.
func _process(_dt:float)->bool:
 if is_instance_valid(farm) and farm.station_suspended:
  farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 return false

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeStationsPlay-") or out.is_empty():
  quit(2)
  return
 call_deferred("play")
func check(ok,label):
 print("ROUTE_CHECK ",label," ",ok)
 if not ok: failures+=1
func mark(tag):
 print("ROUTE_MARK ",tag," pos=",farm.player.position," bag=",farm.sim.bag," money=",farm.sim.money," cash=",farm.sim.cash," market=",farm.sim.market," mill=",farm.sim.mill," capacity=",farm.sim.capacity," worker=",farm.sim.worker," tractor=",farm.sim.tractor," fps=",Engine.get_frames_per_second())
 root.get_texture().get_image().save_png(out+"/"+tag+".png")
func steer(v):
 for key in [KEY_W,KEY_A,KEY_S,KEY_D]:
  var down=bool({KEY_W:v.y<-.12,KEY_S:v.y>.12,KEY_A:v.x<-.12,KEY_D:v.x>.12}[key])
  # macOS can release physical keys between events when a window loses focus.
  if held.get(key,false)!=down or (down and not Input.is_physical_key_pressed(key)):
   held[key]=down
   var e=InputEventKey.new(); e.physical_keycode=key; e.keycode=key; e.pressed=down
   Input.parse_input_event(e)
func go(x,z):
 var until=Time.get_ticks_msec()+14000
 while Time.get_ticks_msec()<until:
  var p=farm.player.position+farm.velocity*farm.velocity.length()/44.0
  var v=farm.world_to_stick(Vector3(x,0,z)-p)
  if v.length()<.20: break
  steer(v if v.length()<.7 else v.normalized())
  await process_frame
 steer(Vector2.ZERO)
 await create_timer(.22).timeout
 check(farm.player.position.distance_to(Vector3(x,0,z))<.5,"walk arrival "+str(Vector2(x,z)))
func click(title):
 for button in farm.controls.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and (button.text.begins_with(title) or button.tooltip_text==title):
   if farm.controls.sheet.visible and farm.controls.sheet_scroll.is_ancestor_of(button):
    farm.controls.sheet_scroll.ensure_control_visible(button)
    await process_frame
    await process_frame
   for down in [true,false]:
    var e=InputEventMouseButton.new(); e.position=button.get_global_rect().get_center();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
    root.push_input(e,true)
    await process_frame
   await create_timer(.15).timeout
   return
 check(false,"button "+title)
func fill():
 for pos in [Vector2(-6,1),Vector2(-6,-5),Vector2(-4,-5),Vector2(-4,1),Vector2(-2,1),Vector2(-2,-5),Vector2(0,-5),Vector2(0,1),Vector2(2,1),Vector2(2,-5),Vector2(4,-5),Vector2(4,1)]:
  await go(pos.x,pos.y)
  if farm.sim.total(farm.sim.bag)>=farm.sim.capacity: break
func sell():
 await go(farm.MARKET.x,farm.MARKET.z)
 await create_timer(3.0).timeout
 check(farm.sim.total(farm.sim.bag)==0,"paced delivery emptied pack")
 mark("delivery")
 await go(farm.CASH.x,farm.CASH.z)
 var deadline=Time.get_ticks_msec()+28000
 while (farm.sim.total(farm.sim.market)>0 or farm.sim.cash>0) and Time.get_ticks_msec()<deadline:
  if farm.sim.worker and farm.sim.money>=100: break
  await process_frame
 await create_timer(.4).timeout
 mark("cash")
func frame():
 var now=Time.get_ticks_usec()
 if prev and farm.elapsed>1: samples.append((now-prev)*.001)
 prev=now
func play():
 farm=load("res://scenes/farm.tscn").instantiate();root.add_child(farm)
 await create_timer(.5).timeout
 RenderingServer.frame_post_draw.connect(frame)
 if OS.get_environment("STATION_RESTORE")=="yes":
  check(farm.sim.worker and farm.sim.tractor and farm.sim.capacity==20,"normal save restored purchases")
  mark("reload")
  quit(failures)
  return
 check(farm.sim.money==0 and farm.sim.total(farm.sim.bag)==0 and farm.sim.capacity==12,"fresh normal save")
 mark("start")
 await fill()
 mark("harvest")
 check(farm.sim.bag.corn>=12,"harvested twelve corn")
 await sell()
 await click("Farm")
 await click("Hire hand")
 check(farm.controls.sheet.visible and farm.sim.money==36,"insufficient hire leaves sheet and cash")
 mark("failure")
 await click("Done")
 await go(-1,9.5)
 await create_timer(2.1).timeout
 check(farm.sim.capacity==20 and farm.sim.money==11,"pack pad purchase")
 mark("pack")
 await create_timer(2.1).timeout
 check(farm.sim.capacity==20 and farm.sim.money==11,"standing pack does not repeat")
 await fill()
 await sell()
 await go(-10.15,2.85)
 await create_timer(2.1).timeout
 check(farm.sim.worker,"hire pad purchase")
 mark("worker")
 await fill()
 await sell()
 if farm.sim.money<90:
  await fill()
  await sell()
 await go(9,-3)
 await create_timer(2.1).timeout
 check(farm.sim.tractor,"tractor pad purchase")
 mark("tractor")
 # Normal wheat harvest, separate deposit and pickup.
 await go(0,-3)
 await go(4,-3)
 await go(4,1)
 check(farm.sim.bag.wheat>0,"normal wheat harvest")
 await go(5.6,4)
 await create_timer(3).timeout
 check(farm.sim.bag.wheat==0,"input deposited wheat")
 mark("mill-input")
 var before=farm.sim.bag.flour
 await create_timer(6).timeout
 check(farm.sim.bag.flour==before and farm.sim.mill.flour>0,"input never picks up flour")
 mark("mill-ready")
 await go(5.6,7)
 await create_timer(1).timeout
 check(farm.sim.bag.flour>0,"distinct output pickup")
 mark("mill-pickup")
 await sell()
 await go(9,0)
 await click("Ride")
 check(farm.driving,"normal tractor enter")
 await go(4,-1)
 mark("drive")
 await click("Step down")
 check(not farm.driving,"tractor exit")
 farm.save_game()
 samples.sort()
 print("ROUTE_RENDER samples=",samples.size()," median_ms=",samples[samples.size()/2]," p95_ms=",samples[int(samples.size()*.95)])
 print("STATIONS_NORMAL_GRAPHICAL_RESULT failures=",failures)
 quit(failures)
