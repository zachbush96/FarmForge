extends "res://tests/phone_layout.gd"
# Run through tools/stations.sh trip with a unique application identity.
# Only drag input moves the farmer. All money comes from actual stock sales.
var lap=0
var collected_from_pallet=false
var s

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeTrip-") or out.is_empty():
  quit(2)
  return
 call_deferred("play")

func beat(tag:String):
 print("TRIP ",tag," frame=",Engine.get_frames_drawn()," t=%.2f"%farm.elapsed," wallet=",s.money," pack=",s.total(s.bag)," at_counter=",s.total(s.market)," till=",s.cash," pallet=",s.total(s.pallet)," north=",s.total(s.garden_market)," north_till=",s.garden_cash," paid=",s.funded)
 root.get_texture().get_image().save_png(out+"/"+tag+".png")

func trace(path:Array):
 var c=farm.controls
 var origin=c.safe.get_global_transform()*c.origin
 var end=origin
 for i in range(path.size()):
  var goal=path[i]
  var deadline=farm.elapsed+12.
  while farm.elapsed<deadline:
   var last=i==path.size()-1
   var lead=farm.velocity*farm.velocity.length()/44. if last else Vector3.ZERO
   var delta=farm.world_to_stick(goal-farm.player.position-lead)
   if delta.length()<(.145 if last else .52): break
   if c.finger!=5: touch(5,origin,true)
   var drag=InputEventScreenDrag.new()
   drag.index=5
   end=origin+delta.normalized()*67.*c.ui_scale
   drag.position=end
   root.push_input(drag,true)
   await process_frame
  if farm.elapsed>=deadline:
   check(false,"timed out toward "+str(goal))
   break
 touch(5,end,false)
 await create_timer(.23).timeout
 check(farm.player.position.distance_to(path.back())<.49,"stick arrival "+str(path.back()))

func pause(seconds:float):
 await create_timer(seconds).timeout

func tap_button(title:String):
 var c=farm.controls
 var panel=c.sheet if c.sheet.visible else c.safe
 for button in panel.find_children("*","Button",true,false):
  if not button.is_visible_in_tree() or (button.text!=title and button.tooltip_text!=title): continue
  if c.sheet_scroll.is_ancestor_of(button):
   c.sheet_scroll.ensure_control_visible(button)
   await process_frame
   await process_frame
  var screen=root.get_final_transform()*button.get_global_rect().get_center()
  for pressed in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=6
   e.position=screen
   e.pressed=pressed
   Input.parse_input_event(e)
   Input.flush_buffered_events()
   await process_frame
  await pause(.38)
  return
 check(false,"no visible button for "+title)
 beat("missing-"+title)
 quit(1)

func assign_team(label:String,job:String):
 await tap_button("Farm")
 await tap_button("Team")
 beat("team-menu-"+job)
 await pause(.66)
 await tap_button(label)
 var ok=s.worker_job==job and not farm.controls.sheet.visible
 check(ok,"Team selected "+label)
 if not ok: quit(1)

func fill_rows():
 for x in [-6,-2,2]:
  var path=[]
  path.append(Vector3(x,0,1))
  path.append(Vector3(x,0,-5))
  path.append(Vector3(x+2,0,-5))
  path.append(Vector3(x+2,0,1))
  if s.total(s.bag)<s.capacity: await trace(path)
  if s.total(s.bag)>=s.capacity: break

func deliver():
 lap+=1
 await trace([farm.MARKET])
 await pause(.22)
 beat("counter-%02d"%lap)
 var stop=farm.elapsed+6.
 while s.total(s.bag)>0 and farm.elapsed<stop: await process_frame
 check(s.total(s.bag)==0,"emptied the pack on lap "+str(lap))
 await pause(.54)
 await trace([farm.CASH])
 var until=farm.elapsed+(7.5 if not s.worker else 4.5)
 while farm.elapsed<until and (s.cash or s.total(s.market)): await process_frame
 await pause(.38)
 beat("till-%02d"%lap)

func raise_money(goal:int):
 for i in range(6):
  if s.money>=goal: return
  if s.total(s.bag)==0:
   await trace([Vector3(-6.5,0,2.62),farm.PALLET])
   var n=s.total(s.bag)
   await pause(1.5)
   collected_from_pallet=collected_from_pallet or s.total(s.bag)>n
   beat("pallet-%02d"%lap)
   if s.total(s.bag)<s.capacity: await fill_rows()
  await deliver()
 check(s.money>=goal,"earn "+str(goal)+" from sales")

func invest(kind:String):
 var expected=s.remaining(kind)
 # More till receipts can arrive while the player is stepping off Collect.
 var spent=s.earned-s.money
 var tier=s.level(kind)
 await trace([farm.station_position(kind)])
 await pause(.72)
 beat(kind+"-payment")
 await pause(1.08)
 check(s.level(kind)==tier+1 and s.earned-s.money-spent==expected,kind+" charged once at the posted price")
 beat(kind+"-bought")

func open_booth():
 var initial=s.money
 var spent=s.earned-s.money
 var price=s.remaining("greengrocer")
 await trace([farm.GARDEN_SELL])
 await pause(.72)
 beat("booth-invest")
 await trace([Vector3(5.95,0,-15.5)])
 var partial=price-s.remaining("greengrocer")
 check(partial>0 and partial<price and initial-s.money==partial and not s.greengrocer,"left the new locked shop with an installment saved")
 beat("booth-locked")
 # Keep the new crop on the pack and collect the driver's regular sales.
 await trace([Vector3(5.95,0,2.75),farm.CASH])
 var end=farm.elapsed+18.
 while s.money<s.remaining("greengrocer") and farm.elapsed<end: await process_frame
 await pause(.63)
 check(s.money>=s.remaining("greengrocer") and s.fresh_count()>0,"earned the remaining money without unloading the vegetables")
 await trace([Vector3(5.95,0,2.75),Vector3(5.95,0,-15.5),farm.GARDEN_SELL])
 var proceeds=0
 for key in s.GARDEN_GOODS: proceeds+=s.bag[key]*s.garden_price(key)
 end=farm.elapsed+2.6
 while not s.greengrocer and farm.elapsed<end: await process_frame
 check(s.greengrocer and s.earned-s.money-spent==price,"hired the garden seller for the exact posted amount")
 await pause(.31)
 beat("booth-opening")
 await pause(.67)
 beat("booth-selling")
 end=farm.elapsed+3.
 while s.fresh_count()>0 and farm.elapsed<end: await process_frame
 check(s.fresh_count()==0 and s.garden_cash+s.total(s.garden_market)>0,"first load reaches the new counter")
 var wallet=s.money
 var old_till=s.cash
 await trace([farm.GARDEN_CASH])
 beat("booth-collect")
 end=farm.elapsed+11.
 while (s.garden_cash or s.total(s.garden_market)) and farm.elapsed<end: await process_frame
 await pause(.69)
 check(s.garden_cash==0 and s.total(s.garden_market)==0 and s.money==wallet+proceeds and s.cash>=old_till,"collected the garden premium without draining the other till")
 beat("booth-paid")
 await trace([Vector3(2,0,-16),Vector3(-4,0,-16),Vector3(-4,0,-10),Vector3(0,0,-10)])
 await pause(.68)
 check(s.fresh_count()>0,"new load after the garden sale")
 beat("homeward")

func play():
 mount_farm()
 s=farm.sim
 await pause(.77)
 if OS.get_environment("PHONE_RESTORE")=="yes":
  check(s.worker and s.seller and s.greengrocer and s.unlocked and s.capacity>=20,"team, both sellers, pack and garden saved")
  check(s.level("crew")==1 and s.level("mill_speed")==1 and s.level("irrigation")==1,"utility and team tiers saved")
  check(s.total(s.bag)>0 and (s.bag.carrot+s.bag.tomato)>0,"harvested garden produce saved")
  beat("trip-reload")
  print("TRIP_RELOAD_RESULT failures=",failures)
  quit(failures)
  return
 check(s.money==0 and s.capacity==12 and s.total(s.bag)==0 and s.earned==0,"began at the normal starting line")
 beat("arrival")
 await trace([Vector3(-6,0,1),Vector3(-6,0,-5),Vector3(-4,0,-5),Vector3(-4,0,1),Vector3(-2,0,1),Vector3(-2,0,-5)])
 await pause(.33)
 check(s.bag.corn==12,"twelve cobs in a vertical stack")
 beat("corn")
 await deliver()
 check(s.money==36,"sales and till paid the first $36")
 await trace([farm.station_position("worker")])
 await pause(.74)
 beat("funding")
 await pause(.93)
 check(not s.worker and s.money==0 and s.remaining("worker")==9,"$36 paid toward the team")
 beat("nine-left")
 await fill_rows()
 await deliver()
 check(s.remaining("worker")==9,"first payment retained across the second trip")
 await trace([farm.station_position("worker")])
 await pause(1.17)
 beat("arrivals")
 await pause(1.33)
 check(s.worker and s.level("crew")==0 and s.remaining("crew")==50,"hiring did not auto-buy training")
 beat("team")
 await assign_team("Stock pallet","pallet")
 await pause(3.5)
 beat("team-pile")
 await raise_money(s.remaining("seller"))
 await assign_team("All crops","market")
 await trace([Vector3(-9.6,0,4.85)])
 await invest("seller")
 check(is_equal_approx(s.sale_interval(),.25),"hired seller doubles counter speed")
 await pause(.54)
 await raise_money(s.remaining("capacity"))
 await invest("capacity")
 await raise_money(s.remaining("crew"))
 await invest("crew")
 check(s.worker_capacity()==8,"team now carries eight per trip")
 await raise_money(s.remaining("irrigation"))
 await invest("irrigation")
 check(s.growth_rate()>1,"irrigation speeds up the field")
 await raise_money(s.remaining("mill_speed"))
 await invest("mill_speed")
 check(s.mill_duration()==4,"upgraded mill runs a four-second batch")
 await raise_money(s.remaining("region"))
 # A pass to the side of the field keeps space for the new produce.
 await trace([Vector3(6.5,0,3),Vector3(6.5,0,-7.5)])
 await trace([farm.GATE])
 await pause(.86)
 beat("opening-payment")
 await pause(.91)
 beat("opening")
 await pause(1.49)
 check(s.unlocked and farm.station_at(farm.GATE)=="","garden opened without fast travel")
 beat("north")
 await trace([Vector3(-2,0,-10),Vector3(-2,0,-16),Vector3(0,0,-16),Vector3(0,0,-10)])
 await pause(.69)
 check(s.region==1 and s.bag.tomato>0 and s.bag.carrot>0,"walked through the gate and gathered both garden crops")
 check(collected_from_pallet,"transferred the crew's real stock to the pack")
 beat("garden-harvest")
 await open_booth()
 farm.save_game()
 print("TRIP_RESULT failures=",failures," earned=",s.earned," trips=",lap," duration=",farm.elapsed," size=",root.size)
 farm.music.stop()
 farm.controls.sfx=0
 await pause(.31)
 quit(failures)
