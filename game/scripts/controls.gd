extends CanvasLayer

const INK = Color("143e3b")
const PAPER = Color("fff5dc")
const GOLD = Color("ffc44e")
const Cat=preload("res://systems/farm_catalog.gd")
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
var head:HBoxContainer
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
var zoom := 12.3
var status:Label
var purchase_feedback := ""
var ui_scale := 1.0
var mobile_ui := false
var usable_bounds := Rect2()
const MIN_TOUCH_POINTS=44.0

var icons=preload("res://scripts/badges.gd").new()
var bold=FontVariation.new()
var guiding=false
var goal=Vector3.ZERO
var target_icon:TextureRect
var farm_button:Button
var map_button:Button
var mission:Button
var book=preload("res://scripts/road_book.gd").new()
var settings_button:Button
var badges:HBoxContainer
var top_actions:HBoxContainer
var guide_time=0.0
var guide_text=""
var last_cash=0
var last_n=0
var bump=0.0
var pack_bump=0.0
var current_tab=0
var team_load:Label
var team_activity:Label
var mill_stock:Label
var move_started=false

func pref(key, fallback):
 return prefs.get_value("controls",key,fallback)

func skin(fill:Color,r:int=20,depth:int=3):
 var shape=StyleBoxFlat.new()
 shape.bg_color=fill
 shape.set_corner_radius_all(r)
 shape.content_margin_left=12
 shape.content_margin_right=12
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
 l.add_theme_font_override("font",bold)
 l.add_theme_font_size_override("font_size",size)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE

func action(parent,title:String,fn:Callable,b:=Button.new(),fill:=PAPER):
 parent.add_child(b)
 b.text=title
 b.custom_minimum_size=Vector2(84,62)
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_override("font",bold)
 b.add_theme_font_size_override("font_size",21)
 b.add_theme_constant_override("icon_max_width",37)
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
 var style=skin(Color("103b38ed"),32,3)
 style.content_margin_left=5
 style.content_margin_right=17
 style.border_color=Color("feffdc80")
 style.set_border_width_all(2)
 card.add_theme_stylebox_override("panel",style)
 var bar=HBoxContainer.new()
 card.add_child(bar)
 bar.alignment=BoxContainer.ALIGNMENT_CENTER
 bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var icon=TextureRect.new()
 bar.add_child(icon)
 icon.texture=icons.get_icon("capacity" if pack else "cash")
 icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.custom_minimum_size=Vector2(45,46)
 label(bar,l,"",24,PAPER if pack else Color.WHITE)
 card.size_flags_vertical=Control.SIZE_SHRINK_CENTER

func hud_button(title:String,fn:Callable):
 var b=action(top_actions,"",fn,Button.new(),GOLD if title=="Farm" else PAPER)
 b.tooltip_text=title
 b.icon=icons.get_icon(title.to_lower())
 b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
 b.custom_minimum_size=Vector2(64,64)
 b.add_theme_constant_override("icon_max_width",38)
 return b

func setup(f):
 farm=f
 prefs.load(PREFS)
 # The camera stretches a landscape canvas in portrait. Rasterize the HUD
 # independently so scaled touch targets do not magnify a tiny glyph atlas.
 var typeface=ThemeDB.fallback_font.duplicate()
 if typeface is FontFile:
  typeface.oversampling=2.5
  typeface.generate_mipmaps=true
 bold.base_font=typeface
 bold.variation_embolden=.64
 add_child(safe)
 safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
 badges=HBoxContainer.new()
 safe.add_child(badges)
 badges.mouse_filter=Control.MOUSE_FILTER_IGNORE
 badges.add_theme_constant_override("separation",10)
 badge(badges,money,false)
 badge(badges,load_text,true)
 top_actions=HBoxContainer.new()
 top_actions.add_theme_constant_override("separation",12)
 top_actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
 safe.add_child(top_actions)
 farm_button=hud_button("Farm",open_farm)
 map_button=hud_button("Map",open_map)
 settings_button=hud_button("Settings",open_settings)
 mission=action(safe,"",open_orders,Button.new(),Color("ffe8aa"))
 mission.custom_minimum_size=Vector2(72,62)
 mission.add_theme_font_size_override("font_size",17)
 mission.add_theme_constant_override("icon_max_width",28)
 mission.clip_text=true
 mission.hide()
 label(safe,objective,"",21,PAPER)
 objective.clip_text=true
 objective.add_theme_stylebox_override("normal",skin(Color("113937e5"),26,2))
 target_icon=TextureRect.new()
 safe.add_child(target_icon)
 target_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 target_icon.texture=icons.get_icon("arrow")
 target_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 target_icon.size=Vector2(53,53)
 target_icon.pivot_offset=target_icon.size*.5
 target_icon.hide()
 for item in [pad,thumb]:
  safe.add_child(item)
  item.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var base=skin(Color("25483e4e"),130,1)
 base.set_border_width_all(3)
 base.border_color=Color("fffde6ab")
 pad.add_theme_stylebox_override("panel",base)
 thumb.add_theme_stylebox_override("panel",skin(Color("fffff3bd"),90,3))
 action(safe,"Ride",farm.toggle_vehicle,ride,GOLD)
 ride.size=Vector2(196,68)
 action(safe,"Buy now",farm.station_action,station_buy,GOLD)
 station_buy.size=Vector2(209,66)
 station_buy.hide()
 add_child(sheet)
 sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 sheet.color=Color("12312688")
 sheet.hide()
 sheet.add_child(sheet_panel)
 var frame=skin(INK,30,8)
 frame.set_content_margin_all(16)
 frame.border_color=Color("faf4ce")
 frame.set_border_width_all(3)
 sheet_panel.add_theme_stylebox_override("panel",frame)
 # Purchases give feedback above the scrolling list, even on a short phone.
 var body=VBoxContainer.new()
 body.add_theme_constant_override("separation",8)
 sheet_panel.add_child(body)
 head=HBoxContainer.new()
 body.add_child(head)
 status=Label.new()
 label(body,status,"",20,PAPER)
 status.custom_minimum_size.y=41
 body.add_child(sheet_scroll)
 sheet_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 sheet_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sheet_scroll.follow_focus=true
 sheet_scroll.add_child(page)
 page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 page.add_theme_constant_override("separation",10)
 get_viewport().size_changed.connect(viewport_changed)
 apply()
 tick(f,0)

static func touch_scale(pixel_scale:float,screen_scale:float)->float:
 var points_per_unit=maxf(.1,pixel_scale/maxf(1.0,screen_scale))
 return maxf(1.0,MIN_TOUCH_POINTS/(62.0*points_per_unit))

func display_metrics()->Dictionary:
 return {"mobile":OS.get_name() in ["iOS","Android"],"area":Rect2(DisplayServer.get_display_safe_area()),"scale":DisplayServer.screen_get_scale()}

func viewport_changed():
 # A touch held through rotation belongs to the old coordinate system.
 stop()
 farm.cancel_station_intent()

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
 elif size.y>size.x:
  ui_scale=touch_scale(pixel_transform.get_scale().x,1.0)
 usable_bounds=bounds
 safe.scale=Vector2.ONE*ui_scale
 safe.position=bounds.position+Vector2(16,16)*ui_scale
 safe.size=bounds.size/ui_scale-Vector2(32,32)
 var right=bool(pref("right",false))
 ride.position=Vector2(8 if right else safe.size.x-204,safe.size.y-93)
 station_buy.position=Vector2(8 if right else safe.size.x-217,safe.size.y-168)
 var radius=float(pref("radius",80))
 pad.size=Vector2.ONE*radius*2
 thumb.size=Vector2.ONE*radius*.83
 var edge=radius+float(pref("inset",42))
 origin=Vector2(safe.size.x-edge if right else edge,safe.size.y-edge)
 if pref("fixed",false) and edge+radius+12>safe.size.x-217:
  # At the widest inset a fixed thumb may reach across a narrow phone.
  ride.position.y=origin.y-radius-82
  station_buy.position.y=ride.position.y-76
 var compact=safe.size.x<770
 farm_button.text="" if compact else ("Build" if farm.valley.active else "Farm")
 farm_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
 map_button.text="" if compact else "Map"
 map_button.icon_alignment=farm_button.icon_alignment
 settings_button.text=""
 top_actions.size=top_actions.get_combined_minimum_size()
 top_actions.position=Vector2(safe.size.x-top_actions.size.x,0)
 badges.position=Vector2(0,5)
 layout_sheet(bounds)
 place_pad()

func layout_sheet(bounds:Rect2):
 var wanted=page.get_combined_minimum_size()+Vector2(46,46+head.get_combined_minimum_size().y)
 if status.visible: wanted.y+=status.get_combined_minimum_size().y+8
 var width=minf(681,bounds.size.x/ui_scale-26)
 sheet_panel.scale=Vector2.ONE*ui_scale
 sheet_panel.size=Vector2(width,minf(wanted.y,bounds.size.y/ui_scale-26))
 sheet_panel.position=bounds.position+(bounds.size-sheet_panel.size*ui_scale)*.5

func layout_goal():
 var normal=badges.get_combined_minimum_size()
 var max_badge_size=maxf(120.0,top_actions.position.x-12)
 badges.size=normal
 badges.scale=Vector2.ONE*minf(1.0,max_badge_size/maxf(1.0,normal.x))
 var lower=badges.size.x*badges.scale.x+14
 var upper=top_actions.position.x-14
 var row2=upper-lower<376
 var width=safe.size.x if row2 else upper-lower
 var font_size=21
 var preferred=bold.get_string_size(objective.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+32
 while preferred>width and font_size>16:
  font_size-=1
  preferred=bold.get_string_size(objective.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+32
 objective.add_theme_font_size_override("font_size",font_size)
 objective.size=Vector2(minf(width,preferred),46)
 var center=clampf(safe.size.x*.5,lower+objective.size.x*.5,upper-objective.size.x*.5) if not row2 else safe.size.x*.5
 objective.position=Vector2(center-objective.size.x*.5,78 if row2 else 9)
 objective.visible=not objective.text.is_empty() and not sheet.visible
 mission.visible=farm.valley.active and not sheet.visible and not farm.protected_slot
 var anchor=objective.position.y+objective.size.y+9 if objective.visible else 73.
 if mission.visible:
  var lot=farm.valley.lot
  var done=farm.valley.toast_time>0
  mission.text=farm.valley.order_toast if done else "%s   %d/%d    +%s"%[lot.contract_title(),lot.progress,lot.order.target,Cat.money(lot.order.reward)]
  mission.icon=icons.get_icon("cash" if done else lot.spec.kind)
  var needed=bold.get_string_size(mission.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+70
  mission.size=Vector2(minf(needed,safe.size.x),62)
  mission.position=Vector2((safe.size.x-mission.size.x)*.5,anchor)
 target_icon.visible=guiding and not sheet.visible and goal.distance_to(farm.player.position)>2.85 and pref("guide",true)
 if not target_icon.visible: return
 var p=control_point(farm.camera.unproject_position(goal+Vector3.UP*1.7))
 var y=anchor+99 if mission.visible else (157 if row2 else 103)
 var bounds=Rect2(Vector2(33,y),safe.size-Vector2(66,y+39))
 var clipped=p.clamp(bounds.position,bounds.end)
 if clipped.distance_to(p)>1:
  target_icon.rotation=(p-clipped).angle()+PI*.5
 else:
  target_icon.rotation=PI
 var bob=0.0 if reduced_motion else 4.5*sin(farm.elapsed*4)
 target_icon.position=clipped-target_icon.size*.5+Vector2(0,bob)

func control_point(point:Vector2)->Vector2:
 return (point-safe.position)/ui_scale

func place_pad():
 pad.position=origin-pad.size*.5
 thumb.position=origin-thumb.size*.5+farm.joystick*pad.size.x*.34

func apply():
 sfx=pref("sound",.8)
 haptics=pref("buzz",true)
 reduced_motion=pref("calm",false)
 if farm.get("music"): farm.music.set_volume(float(pref("music",.45)))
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
 # A floating stick's graphic can be clamped away from the screen edge.
 # Measure the actual drag from the finger, so the direction stays correct.
 var base=origin if pref("fixed",false) else control_point(pressed_at)
 var v=(control_point(point)-base)/(pad.size.x*.4)
 var dead=float(pref("dead",.13))
 farm.joystick=v.normalized()*clampf((v.length()-dead)/(1-dead)*pref("gain",1.0),0,1)
 place_pad()

func _unhandled_input(e):
 if sheet.visible or finger!=-1 or not e is InputEventScreenTouch or not e.pressed: return
 var p=control_point(e.position)
 var side=p.x/safe.size.x
 if pref("right",false): side=1-side
 var fixed=pref("fixed",false)
 stick_allowed=p.distance_to(origin)<pad.size.x*.68 if fixed else p.y>safe.size.y*.27
 if not fixed and pref("tap",false) and side>.64: stick_allowed=false
 pending_tap=pref("tap",false)
 if not stick_allowed and not pending_tap: return
 stop_motion()
 finger=e.index
 pressed_at=e.position
 if stick_allowed:
  move_started=true
  if not pref("fixed",false): origin=p.clamp(pad.size*.5,safe.size-pad.size*.5)
  if not pending_tap and pref("fixed",false): move_stick(e.position)
  place_pad()

func stop_motion():
 walking=false
 farm.joystick=Vector2.ZERO

func close_sheet():
 book.clear()
 stop()
 farm.cancel_station_intent()
 sheet.hide()
 for button in safe.find_children("*","Button",true,false):
  button.focus_mode=Control.FOCUS_ALL
 get_viewport().gui_release_focus()

func begin(title:String):
 book.clear()
 stop()
 farm.cancel_station_intent()
 purchase_feedback=""
 team_load=null
 team_activity=null
 mill_stock=null
 sheet.show()
 for button in safe.find_children("*","Button",true,false):
  button.focus_mode=Control.FOCUS_NONE
 for body in [head,page]:
  for child in body.get_children():
   body.remove_child(child)
   child.queue_free()
 status.hide()
 status.add_theme_font_size_override("font_size",20)
 var name_label=Label.new()
 label(head,name_label,title,28,PAPER)
 name_label.clip_text=true
 name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 name_label.custom_minimum_size=Vector2(0,66)
 name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var done=action(head,"Done",close_sheet,Button.new(),GOLD)
 done.size_flags_horizontal=Control.SIZE_SHRINK_END
 done.custom_minimum_size.x=126
 done.grab_focus()
 sheet_scroll.scroll_vertical=0

func line():
 var row=HBoxContainer.new()
 page.add_child(row)
 row.add_theme_constant_override("separation",9)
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
 # Leave room for the longest paired settings on a 320-point portrait.
 button.add_theme_font_size_override("font_size",18)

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
 row=line()
 choice(row,"Music","music",[.45,.7,1.0,0.0,.2],["45%","70%","100%","Off","20%"])
 choice(row,"Guide","guide",[true,false],["On","Off"])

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


func store_button(kind:String,title:String,benefit:String):
 var s=farm.sim
 if not s.available(kind): return
 var b=action(page,title,buy.bind(kind),Button.new(),PAPER)
 b.icon=icons.get_icon(kind)
 b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 b.add_theme_constant_override("icon_max_width",48)
 b.add_theme_constant_override("h_separation",13)
 b.custom_minimum_size=Vector2(0,87)
 b.add_theme_constant_override("outline_size",0)
 for key in ["normal","pressed","focus","hover","hover_pressed"]:
  var style=b.get_theme_stylebox(key)
  style.content_margin_top=11
  style.content_margin_bottom=39
  style.content_margin_left=14
 var note=Label.new()
 label(b,note,benefit,17,Color("3b6560"))
 note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 note.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 note.offset_top=-39
 note.offset_bottom=-9
 note.offset_left=22
 var cost=Label.new()
 label(b,cost,"$"+str(s.remaining(kind)),23,INK)
 cost.add_theme_stylebox_override("normal",skin(GOLD if s.money>=s.remaining(kind) else Color("f4dfb5"),19,1))
 cost.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
 cost.offset_left=-108
 cost.offset_right=-13
 cost.offset_top=-24
 cost.offset_bottom=24
 note.offset_right=-110
 note.clip_text=true
 if s.funded.get(kind,0)>0:
  note.text="$%d paid  •  $%d left"%[s.funded[kind],s.remaining(kind)]

func line_note(value:String):
 var l=Label.new()
 label(page,l,value,19,Color("d0efdc"))
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.custom_minimum_size.y=44
 return l

func refresh_team(s):
 if team_load:
  team_load.text="Your team   •   %d per trip   •   %d on the pallet"%[s.worker_capacity(),s.total(s.pallet)]
  team_activity.text=farm.worker_reason
 if mill_stock:
  mill_stock.text="Mill  •  %d wheat   /   %d flour   •   %ds per bag"%[s.mill.wheat,s.mill.flour,s.mill_duration()]

func change_tab(tab:int):
 # A physical touch dispatches an emulated mouse release before its own
 # release. Keep the pressed button alive until both have finished.
 if tab!=current_tab: finish_tab_change.call_deferred(tab)

func finish_tab_change(tab:int):
 if sheet.visible: show_farm(tab)

func open_map():
 if farm.protected_slot: show_farm(2)
 else: book.open(self,0)

func open_farm():
 if farm.valley.active: book.open(self,1)
 else: show_farm()

func open_orders():
 if farm.valley.active: book.open(self,2)

func show_farm(tab:int=0):
 if farm.valley.active and tab!=2:
  book.open(self,1)
  return
 current_tab=tab
 var s=farm.sim
 begin("Farm saves" if farm.valley.active else "Cider Hollow")
 var tabs=line()
 if farm.valley.active:
  action(tabs,"Farm road",open_map)
 else:
  for i in range(3):
   action(tabs,["Upgrades","Team","Saves"][i],change_tab.bind(i),Button.new(),GOLD if tab==i else Color("daeddb"))
 status.show()
 if tab==0:
  if not farm.protected_slot and (s.earned>=400 or s.money>=500 or s.road.farms.size()>0):
   var road_link=action(page,"Farm road    •    Get more land",open_map,Button.new(),GOLD)
   road_link.icon=icons.get_icon("map")
  store_button("worker","Hire hands","2 pickers and a driver")
  store_button("capacity","Pack +8","Carry %d items"%(s.capacity+8))
  store_button("seller","Hire seller","Sell twice as fast")
  store_button("region","North garden","Carrots and tomatoes")
  store_button("greengrocer","Garden seller","+$2 per carrot or tomato")
  store_button("tractor","Tractor","Drive to cut wider rows")
  store_button("crew","Team training","Faster trips • carry %d"%(s.worker_capacity()+2))
  store_button("irrigation","Irrigation","Crops grow faster")
  store_button("mill_speed","Mill power","Flour in %d seconds"%int(s.mill_duration()-1))
  line_note("Stand on a spot to pay in parts.")
 elif tab==1:
  if s.worker:
   team_load=line_note("")
   for key in ["market","pallet","corn","mill"]:
    var title={"market":"All crops","pallet":"Stock pallet","corn":"Corn only","mill":"Mill flour"}[key]
    action(page,title,assign.bind(key),Button.new(),GOLD if key==s.worker_job else PAPER)
   line_note("With Stock pallet, all three hands pick and you take goods to Sell.")
   team_activity=line_note("")
   store_button("crew","Team training","Faster trips • carry %d"%(s.worker_capacity()+2))
  else:
   line_note("Two pickers fill the pallet. The driver brings goods to the counter or mill.")
   store_button("worker","Hire hands","2 pickers and a driver")
  if s.seller: line_note("Seller on duty  •  4 items per second")
  else: store_button("seller","Hire seller","Sell twice as fast")
  if s.greengrocer: line_note("Garden seller  •  Carrots $%d  /  Tomatoes $%d"%[s.garden_price("carrot"),s.garden_price("tomato")])
  else: store_button("greengrocer","Garden seller","+$2 per carrot or tomato")
  mill_stock=line_note("")
  line_note("Irrigation  •  %s× growth"%str(s.growth_rate()))
 else:
  line_note("Slot %d  •  %s"%[farm.slot,s.road.current.spec.name if s.road.current else ("North garden" if s.region else "Greenfield")])
  if not farm.protected_slot: action(page,"Save now",func(): farm.save_game(); close_sheet())
  action(page,"Slot %d   •   Switch"%farm.slot,func(): farm.switch_slot(); close_sheet())
  if farm.valley.active: action(page,"Visit Cider Hollow",func(): close_sheet(); farm.visit_farm(0))
  elif s.unlocked:
   action(page,"Visit Greenfield" if s.region else "Visit north garden",func(): farm.travel(); close_sheet())
  line_note("Saved every 10 seconds and when you leave. Existing stock sells, crops grow and the mill runs while you’re away.")
 tick(farm,0)

func developer():
 begin("Development")
 action(page,"Add $200",func(): farm.sim.money+=200)
 action(page,"Toggle 5×",func(): farm.speed=5 if farm.speed==1 else 1)

func goal_at(pos:Vector3,hint:String)->String:
 guiding=true
 goal=pos
 return hint

func guide(f,n:int)->String:
 var s=f.sim
 guiding=false
 if f.valley.active: return f.valley.guide(f)
 var here=f.station_id
 if s.PRICES.has(here):
  if f.station_latched and f.station_success: return f.notice if remaining>0 else "Step off the pad before buying again"
  return f.station_hint()
 if here=="market" and n>0 or here=="cash" and s.cash>0: return f.station_hint()
 if here=="garden_sell" and s.fresh_count()>0 or here=="garden_cash" and s.garden_cash>0: return f.station_hint()
 if s.greengrocer and s.region==1:
  if s.fresh_count() and (n>=4 or n>=s.capacity or f.player.position.x>5):
   return goal_at(f.GARDEN_SELL,"Sell garden crops  •  +$2 each")
  if s.garden_cash or s.total(s.garden_market):
   return goal_at(f.GARDEN_CASH,"Collect at the garden till")
  if here in ["garden_sell","garden_cash"] and n==0: return f.station_hint()
 if s.unlocked and not s.greengrocer and s.money>=s.remaining("greengrocer") and s.region==1:
  return goal_at(f.GARDEN_SELL,"Hire garden seller  •  $%d"%s.remaining("greengrocer"))
 if here in ["mill_in","mill_out","pallet"] and n<s.capacity: return f.station_hint()
 if not n and s.road.farms.is_empty() and s.money>=s.road.remaining("deed"):
  return "Open the map  •  Choose a new farm"
 if n>=s.capacity: return goal_at(f.MARKET,"Pack full  •  Take it to Sell")
 if n and (n>=4 or f.player.position.z>2.2 or s.bag.flour>0):
  return goal_at(f.MARKET,"Deliver %d to the counter"%n)
 if s.cash>0 and (n==0 or f.player.position.z>2):
  return goal_at(f.CASH,"Collect $%d at the till"%s.cash)
 if s.garden_cash>0 and n==0:
  return goal_at(f.GARDEN_CASH,"Garden till  •  $%d ready"%s.garden_cash)
 if s.total(s.market)>0 and not n and not s.worker: return goal_at(f.CASH,"Collect sales at the till")
 if not s.worker and s.money>=mini(s.remaining("worker"),25) and n==0:
  return goal_at(f.station_position("worker"),"Hire the team  •  $%d left"%s.remaining("worker"))
 if s.mill.flour and not n: return goal_at(f.MILL_OUT,"Pick up %d flour"%s.mill.flour)
 if s.worker and s.worker_job=="pallet" and s.total(s.pallet)>=3 and not n:
  return goal_at(f.PALLET,"Carry the team’s harvest to Sell")
 if s.worker and not s.seller and s.money>=s.remaining("seller") and not n:
  return goal_at(f.station_position("seller"),"Hire a seller  •  $%d"%s.remaining("seller"))
 if not s.unlocked and s.worker and s.money>=minf(60,s.remaining("region")) and not n:
  return goal_at(f.GATE,"Open the garden  •  $%d left"%s.remaining("region"))
 if s.total(s.pallet)>=3 and not n: return goal_at(f.PALLET,"Load from the team’s pallet")
 if n==0 and s.total(s.market)>0 and here!="cash": return goal_at(f.CASH,"Collect your sales")
 if n: return "Walk through ripe crops"
 var nearest=INF
 var crop=null
 for i in range(s.crops.size()):
  if not s.crop_open(i) or s.crops[i].growth<1: continue
  var distance=f.crops[i].position.distance_to(f.player.position)
  if distance<nearest:
   nearest=distance
   crop=f.crops[i]
 if crop and s.earned==0 and f.player.position.distance_to(f.START)<1: return goal_at(Vector3(-5,0,-1),"Walk through the ripe crops")
 if crop: return goal_at(crop.position,"Walk through the ripe crops")
 return "Crops are growing"

func tick(f,delta):
 if sheet.visible: layout_sheet(usable_bounds)
 if walking and not sheet.visible:
  var d=waypoint-f.player.position
  if d.length()<.28+f.velocity.length_squared()/44: stop()
  else: f.joystick=f.world_to_stick(d).normalized()
 var sim=f.sim
 var n=f.valley.lot.pack.harvest if f.valley.active else sim.total(sim.bag)
 if last_cash!=sim.money:
  bump=1.0
  last_cash=sim.money
 if last_n!=n:
  pack_bump=1.0
  last_n=n
 bump=maxf(0,bump-delta*5)
 pack_bump=maxf(0,pack_bump-delta*5)
 money.text=Cat.money(sim.money)
 load_text.text="%d/%d"%[n,sim.capacity]
 for l in [money,load_text]:
  l.pivot_offset=l.size*.5
  var k=bump if l==money else pack_bump
  l.scale=Vector2.ONE if reduced_motion else Vector2.ONE*(1+.12*sin(k*PI))
 load_text.modulate=GOLD if n>=sim.capacity else Color.WHITE
 ride.visible=f.driving or (sim.tractor and f.player.position.distance_to(f.tractor.position)<3)
 ride.text="Step down" if f.driving else "Ride tractor"
 if last_notice!=f.notice:
  last_notice=f.notice
  if delta>0 or last_notice.begins_with("Away"): remaining=1.8
 remaining-=delta
 var hint=guide(f,n)
 if f.protected_slot: objective.text="Unreadable save • switch slots"
 elif remaining>0 and (not f.is_purchase(f.station_id) or f.station_latched): objective.text=last_notice
 else: objective.text=hint
 if not pref("guide",true):
  guiding=false
  if remaining<=0 and f.station_id.is_empty() and not f.protected_slot: objective.text=""
 station_buy.visible=not sheet.visible and not f.driving and not f.station_latched and f.is_purchase(f.station_id) and f.purchase_reason(f.station_id).is_empty()
 if station_buy.visible: station_buy.text="Buy now  "+Cat.money(f.due(f.station_id))
 var fixed=pref("fixed",false)
 var visible_stick=fixed or (finger>=0 and stick_allowed)
 pad.visible=visible_stick
 thumb.visible=visible_stick
 pad.modulate.a=1.0 if fixed or finger>=0 else .55
 thumb.modulate.a=pad.modulate.a
 if is_instance_valid(status) and status.is_inside_tree() and sheet.visible:
  if book.active: book.tick(self,delta)
  else:
   if mill_stock: refresh_team(sim)
   var tills="Tills" if sim.greengrocer else "Till"
   var detail="%s   •   Stock %d   •   %s %s"%[Cat.money(sim.money),sim.total(sim.market)+sim.total(sim.garden_market),tills,Cat.money(sim.cash+sim.garden_cash)]
   if f.valley.active: detail="%s   •   %s"%[Cat.money(sim.money),f.valley.lot.spec.name]
   status.text=purchase_feedback if not purchase_feedback.is_empty() else detail
   status.modulate=GOLD if not purchase_feedback.is_empty() else Color.WHITE
 layout_goal()
