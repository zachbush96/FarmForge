extends CanvasLayer

const INK = Color("183d36")
const PAPER = Color("fff5dc")
const GOLD = Color("ffc765")
const PREFS = "user://cider.cfg"
var farm
var reduced_motion := false
var haptics := true
var sfx := 0.8
var prefs := ConfigFile.new()
var safe := Control.new()
var money := Label.new()
var load_text := Label.new()
var objective := Label.new()
var ride := Button.new()
var station_buy := Button.new()
var pad := Panel.new()
var thumb := Panel.new()
var sheet := ColorRect.new()
var sheet_panel := PanelContainer.new()
var sheet_scroll := ScrollContainer.new()
var page := VBoxContainer.new()
var finger := -1
var pressed_at:=Vector2.ZERO
var pending_tap:=false
var stick_allowed:=false
const TAP_SLOP=14.0
var origin := Vector2.ZERO
var walking := false
var waypoint := Vector3.ZERO
var last_notice := ""
var remaining := 0.0
var zoom := 14.2
var status:Label
var purchase_feedback := ""
var ui_scale := 1.0
var mobile_ui := false
var usable_bounds := Rect2()
const MIN_TOUCH_POINTS=44.0

func pref(key, fallback):
 return prefs.get_value("controls",key,fallback)

func skin(fill:Color,r:int=20,depth:int=3):
 var shape=StyleBoxFlat.new()
 shape.bg_color=fill
 shape.set_corner_radius_all(r)
 shape.content_margin_left=16
 shape.content_margin_right=16
 shape.shadow_color=Color("10272060")
 shape.shadow_size=depth
 shape.shadow_offset=Vector2(0,depth)
 return shape

func label(parent,l:Label,value:String,size:int,color:Color):
 parent.add_child(l)
 l.text=value
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",size)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE

func action(parent,title:String,fn:Callable,b:=Button.new(),fill:=PAPER):
 parent.add_child(b)
 b.text=title
 b.custom_minimum_size=Vector2(84,62)
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",23)
 for state in ["normal","hover","pressed","hover_pressed","focus"]:
  b.add_theme_stylebox_override(state,skin(GOLD if state=="pressed" else fill.lightened(.1) if state=="hover" else fill))
 for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
  b.add_theme_color_override(key,INK)
 b.focus_mode=Control.FOCUS_ALL
 var focus=skin(fill.lightened(.12))
 focus.border_color=INK
 focus.set_border_width_all(3)
 b.add_theme_stylebox_override("focus",focus)
 b.pressed.connect(fn)
 return b

func badge(parent,l:Label,pack:bool):
 var card=PanelContainer.new()
 parent.add_child(card)
 card.mouse_filter=Control.MOUSE_FILTER_IGNORE
 card.add_theme_stylebox_override("panel",skin(PAPER,30))
 var bar=HBoxContainer.new()
 card.add_child(bar)
 bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var icon=Control.new()
 bar.add_child(icon)
 icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 icon.custom_minimum_size=Vector2(41,62)
 icon.draw.connect(func():
  if pack:
   icon.draw_arc(Vector2(18,21),7,PI,TAU,14,INK,4,true)
   icon.draw_style_box(skin(INK,8,0),Rect2(2,20,32,28))
   icon.draw_style_box(skin(Color("e99058"),6,0),Rect2(5,22,26,23))
   icon.draw_line(Vector2(5,32),Vector2(31,32),INK,3)
   icon.draw_rect(Rect2(15,29,6,8),GOLD)
  else:
   icon.draw_circle(Vector2(18,31),17,Color("cb772b"),true,-1,true)
   icon.draw_circle(Vector2(18,29),15,GOLD,true,-1,true)
   icon.draw_line(Vector2(18,22),Vector2(18,36),Color("bf7126"),5,true)
 )
 label(bar,l,"",26,INK)

func setup(f):
 farm=f
 prefs.load(PREFS)
 zoom=farm.camera.size
 add_child(safe)
 safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var row=HBoxContainer.new()
 safe.add_child(row)
 row.mouse_filter=Control.MOUSE_FILTER_IGNORE
 row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 row.add_theme_constant_override("separation",12)
 badge(row,money,false)
 badge(row,load_text,true)
 label(row,objective,"",22,PAPER)
 objective.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 objective.clip_text=true
 objective.add_theme_stylebox_override("normal",skin(Color("183d36ef"),30))
 for title in ["Farm","Settings"]:
  var button=action(row,title,show_farm if title=="Farm" else open_settings,Button.new(),GOLD if title=="Farm" else PAPER)
  button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 for item in [pad,thumb]:
  safe.add_child(item)
  item.mouse_filter=Control.MOUSE_FILTER_IGNORE
 pad.add_theme_stylebox_override("panel",skin(Color("153e3759"),110,0))
 thumb.add_theme_stylebox_override("panel",skin(Color("fff5dcaa"),55,1))
 action(safe,"Ride",farm.toggle_vehicle,ride,GOLD)
 ride.size=Vector2(196,74)
 action(safe,"Buy now",farm.station_action,station_buy,GOLD)
 station_buy.size=Vector2(246,66)
 station_buy.hide()
 add_child(sheet)
 sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 sheet.color=Color("12312688")
 sheet.hide()
 sheet.add_child(sheet_panel)
 sheet_panel.add_theme_stylebox_override("panel",skin(INK,32,6))
 sheet_panel.add_child(sheet_scroll)
 sheet_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sheet_scroll.follow_focus=true
 sheet_scroll.add_child(page)
 page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 page.custom_minimum_size.x=660
 page.add_theme_constant_override("separation",14)
 get_viewport().size_changed.connect(layout)
 apply()
 tick(f,0)

static func touch_scale(pixel_scale:float,screen_scale:float)->float:
 var points_per_unit=maxf(.1,pixel_scale/maxf(1.0,screen_scale))
 return maxf(1.0,MIN_TOUCH_POINTS/(62.0*points_per_unit))

func display_metrics()->Dictionary:
 return {"mobile":OS.get_name() in ["iOS","Android"],"area":Rect2(DisplayServer.get_display_safe_area()),"scale":DisplayServer.screen_get_scale()}

func layout():
 var size=get_viewport().get_visible_rect().size
 var bounds=Rect2(Vector2.ZERO,size)
 var metrics=display_metrics()
 mobile_ui=metrics.mobile
 var pixel_transform=get_viewport().get_final_transform()
 ui_scale=1.0
 if metrics.mobile:
  if metrics.area.has_area(): bounds=bounds.intersection(pixel_transform.affine_inverse()*metrics.area)
  # Godot canvas units → physical pixels → UIKit points. Keep buttons >=44pt.
  ui_scale=touch_scale(pixel_transform.get_scale().x,float(metrics.scale))
 usable_bounds=bounds
 safe.scale=Vector2.ONE*ui_scale
 safe.position=bounds.position+Vector2(22,18)*ui_scale
 safe.size=bounds.size/ui_scale-Vector2(44,36)
 var right=bool(pref("right",false))
 ride.position=Vector2(8 if right else safe.size.x-204,safe.size.y-104)
 station_buy.position=Vector2(8 if right else safe.size.x-254,safe.size.y-184)
 var radius=float(pref("radius",80))
 pad.size=Vector2.ONE*radius*2
 thumb.size=Vector2.ONE*radius*.82
 var edge=radius+float(pref("inset",42))
 origin=Vector2(safe.size.x-edge if right else edge,safe.size.y-edge)
 layout_sheet(bounds)
 place_pad()

func layout_sheet(bounds:Rect2):
 var wanted=page.get_combined_minimum_size()+Vector2(32,32)
 sheet_panel.scale=Vector2.ONE*ui_scale
 sheet_panel.size=Vector2(minf(704,bounds.size.x/ui_scale-36),minf(wanted.y,bounds.size.y/ui_scale-36))
 sheet_panel.position=bounds.position+(bounds.size-sheet_panel.size*ui_scale)*.5

func control_point(point:Vector2)->Vector2:
 return (point-safe.position)/ui_scale

func place_pad():
 pad.position=origin-pad.size*.5
 thumb.position=origin-thumb.size*.5+farm.joystick*pad.size.x*.34

func apply():
 sfx=pref("sound",.8)
 haptics=pref("buzz",true)
 reduced_motion=pref("calm",false)
 farm.camera.size=zoom*pref("zoom",1.0)
 Engine.max_fps=pref("fps",60)
 for child in farm.get_children():
  if child is DirectionalLight3D: child.shadow_enabled=pref("shadows",true)
 layout()

func stop():
 finger=-1
 pending_tap=false
 walking=false
 if farm:
  farm.joystick=Vector2.ZERO
  layout()

func _notification(what):
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
  stop()
  if farm: farm.cancel_station_intent()

func _input(e):
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_F10: developer()
  if e.keycode==KEY_ESCAPE:
   close_sheet()
   get_viewport().set_input_as_handled()
  if walking: stop()
 if e is InputEventScreenTouch and e.index==finger and (not e.pressed or e.canceled):
  var tapped=pending_tap and not e.canceled and pressed_at.distance_to(e.position)<=TAP_SLOP*ui_scale
  stop()
  if tapped:
   var ray=farm.camera.project_ray_origin(e.position)
   var dir=farm.camera.project_ray_normal(e.position)
   var hit=Plane(Vector3.UP,0).intersects_ray(ray,dir)
   if hit!=null:
    waypoint=farm.tap_target(ray,dir,hit)
    walking=true
  get_viewport().set_input_as_handled()
 if e is InputEventScreenDrag and e.index==finger:
  if pressed_at.distance_to(e.position)>TAP_SLOP*ui_scale: pending_tap=false
  if not pending_tap and stick_allowed: move_stick(e.position)
  get_viewport().set_input_as_handled()

func move_stick(point:Vector2):
 var v=(control_point(point)-origin)/(pad.size.x*.4)
 var dead=float(pref("dead",.13))
 farm.joystick=v.normalized()*clampf((v.length()-dead)/(1-dead)*pref("gain",1.0),0,1)
 place_pad()

func _unhandled_input(e):
 if sheet.visible or finger!=-1 or not e is InputEventScreenTouch or not e.pressed: return
 var p=control_point(e.position)
 var side=p.x/safe.size.x
 if pref("right",false): side=1-side
 stick_allowed=p.y>safe.size.y*.35 and side<.45 and (not pref("fixed",false) or p.distance_to(origin)<pad.size.x*.68)
 pending_tap=pref("tap",false)
 if not stick_allowed and not pending_tap: return
 stop_motion()
 finger=e.index
 pressed_at=e.position
 if stick_allowed:
  if not pref("fixed",false): origin=p.clamp(pad.size*.5,safe.size-pad.size*.5)
  if not pending_tap: move_stick(e.position)

func stop_motion():
 walking=false
 farm.joystick=Vector2.ZERO

func close_sheet():
 stop()
 farm.cancel_station_intent()
 sheet.hide()
 for button in safe.find_children("*","Button",true,false):
  button.focus_mode=Control.FOCUS_ALL
 get_viewport().gui_release_focus()

func begin(title:String):
 stop()
 farm.cancel_station_intent()
 purchase_feedback=""
 sheet.show()
 for button in safe.find_children("*","Button",true,false):
  button.focus_mode=Control.FOCUS_NONE
 for child in page.get_children():
  page.remove_child(child)
  child.queue_free()
 var head=line()
 var name_label=Label.new()
 label(head,name_label,title,28,PAPER)
 name_label.custom_minimum_size=Vector2(466,84)
 var done=action(head,"Done",close_sheet,Button.new(),GOLD)
 done.grab_focus()

func line():
 var row=HBoxContainer.new()
 page.add_child(row)
 row.add_theme_constant_override("separation",14)
 return row

func choice(row,title,key,values,names):
 var index=values.find(pref(key,values[0]))
 var button=Button.new()
 action(row,title+"  "+names[index],func():
  var i=(values.find(pref(key,values[0]))+1)%values.size()
  prefs.set_value("controls",key,values[i])
  prefs.save(PREFS)
  button.text=title+"  "+names[i]
  apply()
 ,button)

func open_settings():
 begin("Settings")
 var row=line()
 choice(row,"Stick","fixed",[false,true],["Floating","Fixed"])
 choice(row,"Hand","right",[false,true],["Left","Right"])
 row=line()
 choice(row,"Size","radius",[80,100,62],["M","L","S"])
 choice(row,"Inset","inset",[42,80,12],["Mid","Wide","Low"])
 row=line()
 choice(row,"Sensitivity","gain",[1.0,1.4,.7],["1×","1.4×","0.7×"])
 choice(row,"Dead zone","dead",[.13,.24,.06],["13%","24%","6%"])
 row=line()
 choice(row,"Tap to move","tap",[false,true],["Off","On"])
 choice(row,"Reduce motion","calm",[false,true],["Off","On"])
 row=line()
 choice(row,"Effects","sound",[.8,1.0,0.0,.4],["80%","100%","Off","40%"])
 choice(row,"Haptics","buzz",[true,false],["On","Off"])
 row=line()
 choice(row,"Zoom","zoom",[1.0,.74,1.35],["Mid","Near","Far"])
 choice(row,"FPS","fps",[60,30],["60","30"])
 choice(row,"Shadows","shadows",[true,false],["On","Off"])

func buy(kind):
 if farm.purchase(kind):
  close_sheet()
 else:
  purchase_feedback=farm.purchase_reason(kind)
  last_notice=purchase_feedback
  remaining=3.2
  tick(farm,0)

func assign(job):
 farm.sim.worker_job=job
 farm.worker_target=-1
 farm.save_game()
 close_sheet()

func show_farm():
 begin("Greenfield" if farm.sim.region==0 else "Orchard preview")
 status=Label.new()
 label(page,status,"",21,PAPER)
 var row=line()
 action(row,"Pack +8   $25",buy.bind("capacity"))
 if not farm.sim.worker: action(row,"Hire hand   $45",buy.bind("worker"))
 row=line()
 if not farm.sim.tractor: action(row,"Tractor   $90",buy.bind("tractor"))
 if farm.sim.unlocked:
  action(row,"Switch theme",func(): farm.travel(); close_sheet())
 else: action(row,"Orchard theme   $120",buy.bind("region"))
 label(page,Label.new(),"Orchard changes the scenery only. Crops, workers and money stay shared.",18,PAPER)
 row=line()
 if farm.sim.worker:
  for key in ["market","corn","mill"]:
   var title={"market":"All crops","corn":"Corn only","mill":"Mill flour"}[key]
   action(row,title,assign.bind(key),Button.new(),GOLD if key==farm.sim.worker_job else PAPER)
  row=line()
 action(row,"Save now",func(): farm.save_game(); close_sheet())
 action(row,"Slot %d   •   Switch"%farm.slot,func(): farm.switch_slot(); close_sheet())

func developer():
 begin("Development")
 action(page,"Add $200",func(): farm.sim.money+=200)
 action(page,"Toggle 5×",func(): farm.speed=5 if farm.speed==1 else 1)

func tick(f,delta):
 if sheet.visible: layout_sheet(usable_bounds)
 if walking and not sheet.visible:
  var d=waypoint-f.player.position
  if d.length()<.35+f.velocity.length_squared()/44: stop()
  else: f.joystick=Vector2(d.x,d.z).normalized()
 var sim=f.sim
 var n=sim.total(sim.bag)
 money.text="$%d"%sim.money
 load_text.text="%d / %d"%[n,sim.capacity]
 ride.visible=f.driving or (sim.tractor and f.player.position.distance_to(f.tractor.position)<3)
 ride.text="Step down" if f.driving else "Ride tractor"
 if last_notice!=f.notice:
  last_notice=f.notice
  if delta>0 or last_notice.begins_with("Away"): remaining=2.2
 remaining-=delta
 # Keep transaction notices ahead of routine goals. A rejected menu purchase
 # also stays in the sheet until the next attempt or close.
 var hint:String=f.station_hint()
 if f.protected_slot: objective.text="Unreadable save • switch slots"
 elif remaining>0: objective.text=last_notice
 elif not hint.is_empty(): objective.text=hint
 elif n>=sim.capacity: objective.text="Pack full  •  Deliver produce or mill wheat"
 elif sim.capacity==12 and sim.money>=25: objective.text="Stand on Pack +8 • $25, or open Farm"
 elif sim.cash>0: objective.text="Collect $%d on the till footprint"%sim.cash
 elif sim.mill.flour>0 and n<sim.capacity: objective.text="Flour ready • visit the mill output"
 elif sim.bag.wheat>0: objective.text="Wheat → mill input, or deliver to market"
 elif n: objective.text="Deliver produce on the market footprint"
 elif sim.total(sim.market): objective.text="Selling • %d left on display"%sim.total(sim.market)
 elif sim.mill.wheat>=2: objective.text="Milling • flour arrives at the output"
 elif sim.mill.wheat==1: objective.text="Mill needs 1 more wheat"
 elif sim.money>=45 and not sim.worker: objective.text="Hire a hand • stand on $45 pad or open Farm"
 elif not sim.tractor and sim.money>=90: objective.text="Tractor • stand on $90 pad or open Farm"
 elif sim.worker: objective.text="Hand • "+f.worker_reason
 else: objective.text="Walk through the golden corn"
 station_buy.visible=false
 if not sheet.visible and not f.driving:
  for view in f.station_view():
   if view.id in ["capacity","worker","tractor"] and view.visible and f.player.position.distance_to(view.position)<=float(view.radius):
    station_buy.text="Buy now • $%d"%f.sim.PRICES[view.id]
    station_buy.visible=not bool(view.get("latched",false))
    break
 if is_instance_valid(status) and status.is_inside_tree() and sheet.visible:
  status.text="$%d   •   Market %d   •   Till $%d   •   Mill %d wheat / %d flour\n%s"%[sim.money,sim.total(sim.market),sim.cash,sim.mill.wheat,sim.mill.flour,purchase_feedback if not purchase_feedback.is_empty() else f.worker_reason if sim.worker else "No hired hand"]
