extends "res://tests/stations_play.gd"
# UIKit-sized fixtures rendered by Godot, not a claimed physical-device test.
class PhoneControls extends "res://scripts/controls.gd":
 func display_metrics()->Dictionary:
  var pixels=Vector2(get_viewport().size)
  var side=float(OS.get_environment("PHONE_SIDE"))
  var bottom=float(OS.get_environment("PHONE_BOTTOM"))
  var top=float(OS.get_environment("PHONE_TOP"))
  var scale_factor=maxf(1.,float(OS.get_environment("PHONE_DENSITY")))
  return {"mobile":true,"area":Rect2(Vector2(side,top)*scale_factor,pixels-Vector2(side*2,bottom+top)*scale_factor),"scale":scale_factor}

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgePhone-") or out.is_empty():
  quit(2)
  return
 call_deferred("play")

func layout_checks():
 var c=farm.controls
 var pixels=c.get_viewport().get_final_transform()
 var area:Rect2=c.display_metrics().area
 var mapped:Rect2=pixels*c.usable_bounds
 check(mapped.position.distance_to(area.position)<.1 and mapped.size.distance_to(area.size)<.1,"physical safe area maps into canvas")
 check(absf(c.ui_scale-c.touch_scale(pixels.get_scale().x*3,3))<.001,"@3x has identical UIKit point sizing")
 for b in c.safe.find_children("*","Button",true,false):
  if not b.is_visible_in_tree(): continue
  var rect=pixels*b.get_global_rect()
  check(rect.size.y>=43.99,"44pt target "+b.text)
  check(area.encloses(rect),"button inside notch/home safe area "+b.text)
 check(area.encloses(pixels*c.pad.get_global_rect()),"joystick stays inside safe area")
 if c.sheet.visible:
  check(area.encloses(pixels*c.sheet_panel.get_global_rect()),"scrollable sheet within phone safe area")
  for b in c.sheet.find_children("*","Button",true,false):
   if b.is_visible_in_tree(): check((pixels*b.get_global_rect()).size.y>=43.99,"44pt menu target "+b.text)

func touch(i,point,down,cancel=false):
 var e=InputEventScreenTouch.new()
 e.index=i;e.position=point;e.pressed=down;e.canceled=cancel
 root.push_input(e,true)

func thumb_reach_checks():
 var c=farm.controls
 var edge=c.safe.get_global_transform()*Vector2(4,c.safe.size.y*.72)
 touch(9,edge,true)
 var drag=InputEventScreenDrag.new()
 drag.index=9
 drag.position=edge+Vector2(36,-26)*c.ui_scale
 root.push_input(drag,true)
 check(farm.joystick.x>0 and farm.joystick.y<0,"floating stick follows an inward drag at the edge")
 touch(9,drag.position,false,true)
 c.prefs.set_value("controls","fixed",true)
 c.prefs.set_value("controls","radius",100)
 c.prefs.set_value("controls","inset",80)
 for hand in [true,false]:
  c.prefs.set_value("controls","right",hand)
  c.layout()
  for button in [c.station_buy,c.ride]:
   check(not c.pad.get_global_rect().intersects(button.get_global_rect()) and c.usable_bounds.encloses(button.get_global_rect()),"widest stick clears "+button.text+" on either hand")
 for key in ["fixed","radius","inset","right"]: c.prefs.erase_section_key("controls",key)
 c.layout()

func mount_farm():
 farm=load("res://scenes/farm.tscn").instantiate()
 var previous=farm.controls
 for node in [previous.safe,previous.money,previous.load_text,previous.objective,previous.ride,previous.station_buy,previous.pad,previous.thumb,previous.sheet,previous.sheet_panel,previous.sheet_scroll,previous.page]: node.free()
 previous.free()
 farm.controls=PhoneControls.new()
 root.add_child(farm)

func play():
 mount_farm()
 await create_timer(.5).timeout
 if OS.get_environment("PHONE_RESTORE")=="yes":
  check(farm.sim.capacity==20,"phone-fixture purchase survives real reload")
  mark("phone-reload")
  quit(failures)
  return
 check(farm.sim.money==0 and farm.sim.capacity==12,"fresh phone-fixture save")
 layout_checks()
 thumb_reach_checks()
 mark("phone-start")
 await click("Settings")
 layout_checks()
 mark("phone-settings")
 await click("Zoom")
 await click("Done")
 mark("phone-near")
 await click("Settings");await click("Zoom");await click("Done")
 mark("phone-far")
 await click("Settings");await click("Zoom");await click("Done")
 await fill()
 await sell()
 await click("Farm");await click("Hire hand")
 check(farm.controls.sheet.visible and farm.sim.money==36 and farm.controls.purchase_feedback=="Need $9 more","phone failure keeps exact shortfall and open sheet")
 layout_checks()
 mark("phone-failure")
 await click("Mill power")
 check(farm.controls.purchase_feedback=="Need $4 more","last row shows the outstanding balance")
 for pinned in [farm.controls.status,farm.controls.head]:
  var rect=pinned.get_global_rect()
  check(farm.controls.sheet_panel.get_global_rect().encloses(rect) and rect.end.y<=farm.controls.sheet_scroll.get_global_rect().position.y,"close button and balance stay above the list")
 mark("phone-scroll")
 await click("Done")
 await go(-1,7.7)
 var money_before=farm.sim.money
 await go(-1,9.5)
 check(farm.station_dwell>0 and farm.station_dwell<farm.PURCHASE_DWELL,"visible partial phone purchase dwell")
 mark("phone-dwell")
 await go(-1,7.7)
 check(farm.sim.money==money_before and farm.sim.capacity==12,"leaving phone purchase spot cancels without debit")
 await go(-1,9.5)
 await create_timer(2.0).timeout
 check(farm.sim.capacity==20 and farm.sim.money==11,"phone purchase completes through real standing input")
 mark("phone-purchase")
 await create_timer(2.0).timeout
 check(farm.sim.capacity==20 and farm.sim.money==11,"phone entry latch prevents repeat purchase")
 await click("Settings");await click("Hand");await click("Tap to move");await click("Done")
 var c=farm.controls
 layout_checks()
 var origin=c.safe.get_global_transform()*c.origin
 touch(1,origin,true)
 var drag=InputEventScreenDrag.new()
 drag.index=1;drag.position=origin+Vector2(58,-58)*c.ui_scale
 root.push_input(drag,true)
 touch(2,origin,true);touch(2,origin,false)
 check(c.finger==1 and farm.joystick.x>.3 and farm.joystick.y<-.3,"scaled right-hand diagonal stick ignores second finger")
 await create_timer(.3).timeout
 touch(1,drag.position,false,true)
 check(c.finger==-1 and farm.joystick.is_zero_approx(),"scaled touch cancellation clears movement")
 var target=farm.CASH
 var screen=farm.camera.unproject_position(target)
 touch(3,screen,true);touch(3,screen,false)
 check(c.walking,"phone tap-to-move accepted")
 var deadline=Time.get_ticks_msec()+6000
 while c.walking and Time.get_ticks_msec()<deadline: await process_frame
 await create_timer(.32).timeout
 check(farm.player.position.distance_to(target)<.7,"phone tap arrival uses scaled control coordinates")
 var before=farm.player.position
 var key=InputEventKey.new();key.keycode=KEY_RIGHT;key.physical_keycode=KEY_RIGHT;key.pressed=true
 Input.parse_input_event(key)
 await create_timer(.3).timeout
 key=InputEventKey.new();key.keycode=KEY_RIGHT;key.physical_keycode=KEY_RIGHT;key.pressed=false
 Input.parse_input_event(key)
 await create_timer(.3).timeout
 check(farm.player.position.x>before.x+.5,"arrow-key route remains functional")
 mark("phone-touch")
 farm.save_game()
 print("PHONE_LAYOUT_RESULT failures=",failures," ui_scale=",c.ui_scale," resolution=",root.size)
 quit(failures)
