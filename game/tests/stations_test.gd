extends SceneTree
# Runtime fixtures require a unique copied project name; never open the player's slots.
const Sim=preload("res://systems/simulation.gd")
const PURCHASES={"capacity":Vector3(-1,0,9.5),"worker":Vector3(-10.15,0,2.85),"tractor":Vector3(9,0,-3)}
const CENTERS={"market":Vector3(-5.8,0,4.35),"cash":Vector3(-2.65,0,4.95),"mill_in":Vector3(5.6,0,4),"mill_out":Vector3(5.6,0,7)}
var passed=0
var failed=0
var farm

func check(ok:bool,label:String):
 if ok: passed+=1
 else:
  failed+=1
  push_error("STATIONS_FAIL "+label)

func stable(s)->String:
 var state=s.snapshot()
 state.erase("saved_at")
 return JSON.stringify(state)

func _initialize():
 call_deferred("run")

func run():
 simulation_checks()
 if not ProjectSettings.globalize_path("user://").contains("ForgeStations-"):
  push_error("Copy game to a fresh temp project named ForgeStations-* before runtime tests; refusing ordinary save directory.")
  quit(2)
  return
 for file in DirAccess.get_files_at("user://"):
  if file.begins_with("farm_slot_"):
   push_error("Runtime fixtures require a fresh ForgeStations-* project; refusing to reuse existing test slots.")
   quit(2)
   return
 farm=load("res://scenes/farm.tscn").instantiate()
 root.add_child(farm)
 farm.set_process(false)
 farm.controls.set_process_input(false)
 farm.controls.set_process_unhandled_input(false)
 farm.slot=91
 fresh_fixture()
 boundary_checks()
 transfer_checks()
 dwell_checks()
 success_feedback_checks()
 lifecycle_checks()
 crew_checks()
 installment_checks()
 garden_checks()
 team_page_checks()
 await input_checks()
 view_checks()
 print("STATIONS_RESULT passed=",passed," failed=",failed)
 await create_timer(.6).timeout
 farm.queue_free()
 await process_frame
 quit(1 if failed else 0)

func simulation_checks():
 var s=Sim.new()
 s.money=36
 check(s.buy_reason("worker").contains("9"),"hire gives exact $9 shortfall")
 var before=stable(s)
 check(not s.buy("worker") and stable(s)==before,"failed purchase is atomic")
 check(not s.buy_reason("unknown").is_empty(),"unknown purchase explains rejection")
 for kind in ["worker","tractor","region"]:
  s=Sim.new()
  s.money=500
  check(s.buy(kind),"first singleton purchase "+kind)
  before=stable(s)
  check(not s.buy(kind) and stable(s)==before and not s.buy_reason(kind).is_empty(),"owned singleton refuses debit "+kind)
 s=Sim.new()
 s.money=500
 s.capacity=99996
 before=stable(s)
 check(not s.buy("capacity") and stable(s)==before and not s.buy_reason("capacity").is_empty(),"capacity cap explains atomic refusal")
 for player_first in [true,false]:
  s=Sim.new()
  s.worker=true
  s.bag.wheat=3
  s.worker_bag.wheat=3
  s.mill.wheat=39
  var first=s.bag if player_first else s.worker_bag
  var second=s.worker_bag if player_first else s.bag
  check(s.transfer(first,s.mill,"wheat",1,40),"contested mill last slot accepted")
  check(not s.transfer(second,s.mill,"wheat",1,40),"contested mill second writer rejected")
  check(s.bag.wheat+s.worker_bag.wheat+s.mill.wheat==45,"contested wheat conserved")
 s=Sim.new()
 s.mill.wheat=2
 s.mill.flour=19
 s.tick(100)
 check(s.mill.wheat==0 and s.mill.flour==20,"last output batch consumes exactly two wheat")
 before=stable(s)
 s.produce("flour",100)
 check(stable(s)==before,"full output never consumes extra input")
 s=Sim.new()
 s.mill.wheat=1
 s.tick(100)
 check(s.mill.wheat==1 and s.mill.flour==0,"single wheat remainder retained")
 s.market.merge({"corn":1,"wheat":1,"flour":1},true)
 s.tick(3)
 var expected=int(s.content.crops.corn.price)+int(s.content.crops.wheat.price)+int(s.content.recipes.flour.price)
 check(s.cash==expected and s.total(s.market)==0,"existing prices remain unchanged")
 check(s.collect()==expected and s.collect()==0 and s.money==expected,"cash collected exactly once")
 var copy=Sim.new()
 check(copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and JSON.parse_string(stable(copy))==JSON.parse_string(stable(s)),"schema compatible JSON roundtrip")
 var invalid=s.snapshot()
 invalid.bag.wheat=-1
 before=stable(copy)
 check(not copy.restore(invalid) and stable(copy)==before,"invalid save rejected atomically")

func fresh_fixture():
 farm.controls.sheet.hide()
 farm.station_suspended=false
 farm.driving=false
 farm.protected_slot=false
 farm.sim=Sim.new()
 farm.sync_slot()
 farm.player.position=Vector3.ZERO
 farm.velocity=Vector3.ZERO
 farm.joystick=Vector2.ZERO
 farm.station_tick(0)
 farm.cancel_station_intent()
 farm.station_tick(0)

func settle(seconds:float):
 var remaining=seconds
 while remaining>0.00001:
  var dt=minf(.1,remaining)
  farm.station_tick(dt)
  remaining-=dt

func leave():
 farm.player.position=Vector3.ZERO
 farm.station_tick(.01)

func boundary_checks():
 var half={"market":Vector2(1.46,1.01),"cash":Vector2(1.11,.89),"mill_in":Vector2(1.18,1.04),"mill_out":Vector2(1.18,1.04)}
 for id in CENTERS:
  for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
   fresh_fixture()
   farm.sim.bag={"corn":2,"wheat":2,"flour":2}
   farm.sim.mill.flour=2
   farm.sim.cash=12
   var radius=half[id].x if direction.x else half[id].y
   var source=stable(farm.sim)
   farm.interact(CENTERS[id]+direction*(radius+.01),farm.sim.bag,farm.sim.capacity)
   check(stable(farm.sim)==source,id+" outside footprint "+str(direction))
   source=stable(farm.sim)
   farm.interact(CENTERS[id]+direction*(radius-.01),farm.sim.bag,farm.sim.capacity)
   check(stable(farm.sim)!=source,id+" inside footprint "+str(direction))
 for kind in PURCHASES:
  for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
   fresh_fixture()
   farm.sim.money=200
   var ext={"capacity":Vector2(1.4,1.18),"worker":Vector2(1.5,1.26),"tractor":Vector2(1.6,1.35)}[kind]
   var radius=ext.x if direction.x else ext.y
   farm.player.position=PURCHASES[kind]+direction*(radius+.01)
   settle(1)
   check(farm.sim.money==200,kind+" outside purchase footprint "+str(direction))
   farm.player.position=PURCHASES[kind]+direction*(radius-.01)
   settle(2.3)
   check(farm.sim.money==200-Sim.PRICES[kind],kind+" inside purchase footprint "+str(direction))

func transfer_checks():
 fresh_fixture()
 farm.sim.bag={"corn":3,"wheat":3,"flour":3}
 farm.sim.mill.flour=2
 farm.interact(CENTERS.mill_in,farm.sim.bag,12)
 check(farm.sim.bag.wheat==2 and farm.sim.mill.wheat==1 and farm.sim.bag.flour==3 and farm.sim.mill.flour==2,"mill input deposits one wheat and never picks up flour")
 farm.interact(CENTERS.mill_out,farm.sim.bag,12)
 check(farm.sim.bag.wheat==2 and farm.sim.mill.wheat==1 and farm.sim.bag.flour==4 and farm.sim.mill.flour==1,"mill output picks up one flour and never deposits wheat")
 var stock=farm.sim.total(farm.sim.bag)+farm.sim.total(farm.sim.market)
 farm.interact(CENTERS.market,farm.sim.bag,12)
 check(farm.sim.total(farm.sim.market)==1 and farm.sim.total(farm.sim.bag)+farm.sim.total(farm.sim.market)==stock,"mixed market delivery is one conserved unit")
 fresh_fixture()
 farm.sim.bag.corn=3
 farm.sim.market.wheat=99
 farm.interact(CENTERS.market,farm.sim.bag,12)
 farm.interact(CENTERS.market,farm.sim.bag,12)
 check(farm.sim.bag.corn==2 and farm.sim.total(farm.sim.market)==100,"market 99/100 accepts only one")
 fresh_fixture()
 farm.sim.bag.wheat=3
 farm.sim.mill.wheat=39
 farm.interact(CENTERS.mill_in,farm.sim.bag,12)
 farm.interact(CENTERS.mill_in,farm.sim.bag,12)
 check(farm.sim.bag.wheat==2 and farm.sim.mill.wheat==40,"mill 39/40 accepts only one")
 fresh_fixture()
 farm.sim.bag.corn=11
 farm.sim.mill.flour=19
 farm.interact(CENTERS.mill_out,farm.sim.bag,12)
 farm.interact(CENTERS.mill_out,farm.sim.bag,12)
 check(farm.sim.bag.flour==1 and farm.sim.mill.flour==18 and farm.sim.total(farm.sim.bag)==12,"last bag slot receives only one flour")
 fresh_fixture()
 farm.sim.bag.corn=12
 farm.sim.mill={"wheat":2,"flour":1}
 var before=stable(farm.sim)
 farm.interact(CENTERS.mill_out,farm.sim.bag,12)
 check(stable(farm.sim)==before,"full bag does not consume output")
 farm.sim.bag={"corn":2,"wheat":0,"flour":0}
 before=stable(farm.sim)
 farm.interact(CENTERS.mill_in,farm.sim.bag,12)
 check(stable(farm.sim)==before,"wrong cargo leaves input unchanged")
 farm.sim.cash=21
 farm.interact(CENTERS.market,farm.sim.bag,12)
 check(farm.sim.money==0 and farm.sim.cash==21,"delivery pad cannot collect till")
 var bag=farm.sim.bag.duplicate()
 farm.interact(CENTERS.cash,farm.sim.bag,12)
 check(farm.sim.money==3 and farm.sim.cash==18 and farm.sim.earned==3,"first cash packet is paced")
 for i in range(6): farm.interact(CENTERS.cash,farm.sim.bag,12)
 check(farm.sim.money==21 and farm.sim.cash==0 and farm.sim.bag==bag,"till cannot deliver cargo")
 farm.interact(CENTERS.cash,farm.sim.bag,12)
 check(farm.sim.money==21,"standing till cannot duplicate cash")
 fresh_fixture()
 farm.sim.bag.corn=12
 farm.player.position=CENTERS.market
 farm.station_tick(.001)
 var moved=farm.sim.total(farm.sim.market)
 farm.station_tick(8)
 check(farm.sim.total(farm.sim.market)-moved<=1,"long frame cannot burst transfer catchup")
 leave()
 var after=farm.sim.total(farm.sim.market)
 settle(.36)
 check(farm.sim.total(farm.sim.market)==after,"exit stops transfer")
 fresh_fixture()
 farm.sim.worker=true
 farm.sim.bag.wheat=2
 farm.sim.worker_bag.wheat=6
 farm.sim.mill.wheat=39
 farm.interact(CENTERS.mill_in,farm.sim.bag,12)
 farm.sim.worker_transfer("mill")
 check(farm.sim.bag.wheat+farm.sim.worker_bag.wheat+farm.sim.mill.wheat==47 and farm.sim.total(farm.sim.mill)<=40,"player and worker input conserve contested stock")

func dwell_checks():
 fresh_fixture()
 farm.sim.money=200
 farm.player.position=PURCHASES.capacity
 settle(.44)
 check(farm.sim.money==200 and farm.sim.capacity==12,"0.44 seconds does not purchase")
 leave()
 check(farm.sim.money==200,"leaving incomplete dwell costs nothing")
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==175 and farm.sim.capacity==20,"standing through all installments buys once")
 settle(10)
 check(farm.sim.money==175 and farm.sim.capacity==20,"ten seconds standing never repeats pack buy")
 leave()
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==150 and farm.sim.capacity==28,"exit and reentry permit one more pack")
 for kind in ["worker","tractor"]:
  fresh_fixture()
  farm.sim.money=300
  farm.player.position=PURCHASES[kind]
  settle(2.3)
  var expected=300-Sim.PRICES[kind]
  settle(2)
  check(farm.sim.money==expected and farm.sim.get(kind),"owned "+kind+" never auto-funds a following purchase")
  leave()
  farm.player.position=PURCHASES[kind]
  settle(2.3)
  if kind=="worker":
   check(farm.sim.level("crew")==1 and farm.sim.money==expected-50,"reentry now funds team training")
  else:
   check(farm.sim.money==expected,"retired tractor pad is inactive")
 fresh_fixture()
 farm.sim.money=24
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==0 and farm.sim.capacity==12 and farm.sim.remaining("capacity")==1,"partial funds retained at the pad")
 farm.sim.money=100
 settle(2)
 check(farm.sim.money==100 and farm.sim.capacity==12,"failed entry remains latched after money appears")
 leave()
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==99 and farm.sim.capacity==20,"reentry only costs the remaining dollar")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 farm.station_tick(.01)
 farm.station_action()
 farm.station_action()
 settle(1)
 check(farm.sim.money==75 and farm.sim.capacity==20,"repeated explicit action uses same per-entry latch")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 farm.station_tick(10)
 check(farm.sim.money==100,"single long purchase frame cannot complete dwell")

func success_feedback_checks():
 fresh_fixture()
 farm.sim.money=25
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 var detail=""
 for view in farm.station_view():
  if view.id=="capacity": detail=view.detail
 check(detail.begins_with("Purchased"),"successful purchase keeps local confirmation after spending all money")
 check(not str(farm.stations.pads.capacity.last_feedback).begins_with("Need"),"post-purchase shortfall cannot overwrite committed success feedback")

func lifecycle_checks():
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.cancel_station_intent()
 settle(1)
 check(farm.sim.money==100,"explicit cancellation requires leaving before rearm")
 leave()
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==75,"canceled pad rearms after leave")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.controls.show_farm()
 settle(2)
 check(farm.sim.money==100,"open sheet cancels and blocks purchase")
 farm.controls.sheet.hide()
 settle(1)
 check(farm.sim.money==100,"closing sheet cannot complete stale dwell")
 fresh_fixture()
 farm.sim.money=36
 farm.controls.show_farm()
 farm.controls.buy("worker")
 check(farm.controls.sheet.visible and farm.sim.money==36,"failed Farm purchase retains sheet and money")
 check(farm.controls.status.text.contains("9") and farm.controls.objective.text.contains("9"),"$9 shortfall visible in sheet and HUD")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 settle(2)
 check(farm.sim.money==100,"focus loss blocks partial purchase")
 farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 settle(1)
 check(farm.sim.money==100,"focus return cannot resume stale dwell")
 leave()
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==75,"focus return plus reentry buys normally")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 settle(1)
 check(farm.sim.money==100,"application pause blocks dwell")
 farm.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 settle(1)
 check(farm.sim.money==100,"resume cannot complete stale purchase")
 farm.sim.market.corn=8
 farm.sim.crops[0].growth=0.
 farm.sim.mill.wheat=4
 farm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 farm.paused_at-=6.1
 farm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check(farm.station_suspended,"focus alone cannot end application suspension")
 farm.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(farm.sim.cash==24 and farm.sim.crops[0].growth>.70 and farm.sim.mill.flour==1,"backgrounding advances sales, crops and milling")
 var resumed=stable(farm.sim)
 farm.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(stable(farm.sim)==resumed and farm.station_latched,"duplicate resume never awards twice or restarts funding")
 var written=JSON.parse_string(FileAccess.get_file_as_string(farm.save_path()))
 check(written.cash==24 and written.market.corn==0 and written.mill.flour==1,"resume persisted the updated balances")
 fresh_fixture()
 farm.sim.money=100
 farm.sim.unlocked=true
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.travel()
 farm.player.position=PURCHASES.capacity
 settle(.44)
 check(farm.sim.money==100 and farm.sim.region==1,"garden travel cancels partial dwell")
 fresh_fixture()
 farm.slot=91
 farm.sim.money=100
 farm.sim.bag.corn=2
 farm.player.position=CENTERS.market
 farm.interact(CENTERS.market,farm.sim.bag,12)
 farm.player.position=PURCHASES.capacity
 settle(.36)
 farm.save_game()
 var saved=JSON.parse_string(FileAccess.get_file_as_string(farm.save_path()))
 check(saved.money==100 and saved.bag.corn==1 and saved.market.corn==1,"save records committed transfer and no partial debit")
 farm.sim=Sim.new()
 farm.load_game()
 settle(.4)
 check(farm.sim.money==100 and farm.sim.capacity==12,"reload does not resume partial dwell")
 check(farm.sim.bag.corn==1 and farm.sim.market.corn+farm.sim.cash/3==1,"reload retains deposited unit exactly once including offline sale")
 farm.slot=91
 farm.switch_slot()
 check(farm.slot==2 and farm.player.position==Vector3(-5,0,2.5) and farm.sim.money==0,"slot switch starts separate state and resets location")
 farm.player.position=PURCHASES.capacity
 farm.sim.money=100
 settle(.4)
 check(farm.sim.money==100,"slot switch cannot inherit dwell progress")

func crew_checks():
 fresh_fixture()
 var s=farm.sim
 s.worker=true
 s.unlocked=true
 farm.team.restore(farm)
 var seen={}
 for frame in range(900):
  s.tick(.1)
  farm.team.tick(farm,.1)
  for kind in s.GOODS:
   if s.pallet[kind]+s.market[kind]+s.worker_bag[kind]>0: seen[kind]=true
 check(seen.has("tomato") and seen.has("carrot"),"all crops reaches both unlocked garden products")
 check(seen.has("corn") and seen.has("wheat"),"opening the garden still supplies both starter crops")
 fresh_fixture()
 s=farm.sim
 s.worker=true
 s.worker_job="mill"
 farm.team.restore(farm)
 farm.team.job="mill"
 farm.team.loading=true
 s.worker_bag.wheat=1
 farm.worker.position=farm.MILL_IN
 farm.team.tick_driver(farm,.1)
 check(s.mill.wheat==1 and s.total(s.worker_bag)==0,"driver supplies a single loose wheat to the mill even with no pallet stock")
 s.mill.wheat=20
 s.mill.flour=20
 s.worker_bag.wheat=1
 farm.worker.position=farm.MILL_OUT
 farm.team.transfer_clock=0.
 farm.team.tick_driver(farm,.1)
 check(s.worker_bag.flour==1 and s.mill.flour==19,"driver clears a full mill through the flour shelf")
 farm.worker.position=farm.MARKET
 farm.team.transfer_clock=0.
 farm.team.tick_driver(farm,.1)
 check(s.market.flour==1 and s.worker_bag.wheat==1,"finished flour leaves before raw wheat")
 fresh_fixture()
 s=farm.sim
 s.worker=true
 s.worker_bag.flour=1
 s.worker_job="pallet"
 farm.team.restore(farm)
 for frame in range(780):
  s.tick(.1)
  farm.team.tick(farm,.1)
 check(s.pallet.flour==1 and s.total(s.pallet)==48 and s.total(s.worker_bag)==0,"stocking mode returns the driver's load and fills the pallet")
 check(s.cash==0 and s.total(s.market)==0 and farm.team.picked.min()>0,"all three hands harvest for the player without automatic sales")
 check(s.transfer(s.pallet,s.bag,"flour",1,s.capacity),"player can make room on a full pallet")
 for frame in range(120):
  s.tick(.1)
  farm.team.tick(farm,.1)
 check(s.total(s.pallet)==48 and s.bag.flour==1,"stocking resumes after pickup")
 var copy=Sim.new()
 check(copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and copy.worker_job=="pallet" and copy.pallet==s.pallet,"collection job and full pallet round-trip")
 s.worker_job="market"
 for frame in range(200):
  s.tick(.1)
  farm.team.tick(farm,.1)
 check(s.cash>0,"switching back to all crops resumes staffed deliveries")

func key_event(code:int,pressed:bool,echo:bool=false):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=pressed
 e.echo=echo
 root.push_input(e,true)

func team_page_checks():
 fresh_fixture()
 var s=farm.sim
 s.worker=true
 s.mill.wheat=10
 farm.sync_slot()
 var ui=farm.controls
 ui.show_farm(1)
 check(ui.team_load.text.contains("0 on the pallet") and ui.mill_stock.text.contains("10 wheat"),"team page opens with current quantities")
 s.pallet.corn=8
 s.tick(10.)
 farm.worker_reason="Stocking the pallet"
 ui.tick(farm,.05)
 check(ui.team_load.text.contains("8 on the pallet") and ui.team_activity.text==farm.worker_reason,"pallet and assignment refresh while the tab stays open")
 check(ui.mill_stock.text.contains("6 wheat") and ui.mill_stock.text.contains("2 flour"),"mill counts track live batches without reopening")
 ui.show_farm(0)
 check(not ui.mill_stock and not ui.team_load and not ui.team_activity,"leaving the tab releases the previous labels")
 ui.close_sheet()
 fresh_fixture()

func garden_checks():
 fresh_fixture()
 var s=farm.sim
 var pad=farm.GARDEN_SELL
 var till=farm.GARDEN_CASH
 check(farm.station_at(pad)=="" and farm.station_at(till)=="" and not farm.garden_stand.booth.visible,"garden facilities unavailable behind the gate")
 s.unlocked=true
 s.money=50
 farm.sync_slot()
 check(farm.station_at(pad)=="greengrocer" and farm.station_at(till)=="" and farm.garden_stand.lock.visible,"only the hiring pad works while the second counter is locked")
 farm.player.position=pad
 settle(2.5)
 check(s.money==0 and s.remaining("greengrocer")==75 and not s.greengrocer,"second counter keeps a partial hire")
 leave()
 s.money=100
 s.bag.tomato=4
 s.bag.carrot=3
 s.bag.wheat=5
 farm.player.position=pad
 settle(3)
 check(s.greengrocer and s.money==25 and farm.station_at(pad)=="garden_sell","the paid spot becomes a real selling zone")
 check(farm.garden_shop.seller.visible and farm.garden_shop.seller!=farm.shop.seller and not farm.shop.seller.visible,"staffing the garden does not hire the main cashier")
 farm.garden_stand.tick(farm,1.1)
 check(not farm.garden_stand.lock.visible and farm.garden_stand.canopy.visible,"the new seller opens a separate canopy")
 check(s.garden_market.carrot==3 and s.garden_market.tomato==4 and s.bag.wheat==5 and s.fresh_count()==0,"the garden sells only vegetables")
 s.market.corn=4
 s.tick(.5)
 farm.shop.tick(farm,.5)
 farm.garden_shop.tick(farm,.5)
 check(s.cash==3 and s.garden_cash==10 and farm.garden_shop.left==3 and farm.shop.left==3,"both visible orders update on real simultaneous receipts")
 s.tick(3.)
 check(s.garden_cash==64 and s.cash==12,"complete sale proceeds land in the corresponding tills")
 farm.player.position=till
 settle(.22)
 check(s.garden_cash<64 and s.garden_cash>0 and s.cash==12,"garden cash moves in packets without touching the original till")
 settle(3.)
 check(s.garden_cash==0 and s.cash==12 and s.money==89,"the full local payment clears once")
 farm.player.position=farm.CASH
 settle(1.)
 check(s.money==101 and s.earned==76 and s.cash==0,"regular till also settles once after the second shop opens")
 s.garden_market.tomato=36
 s.bag.carrot=1
 farm.player.position=pad
 settle(1.)
 check(s.bag.carrot==1 and s.total(s.garden_market)==36,"a full garden shelf cannot eat the last carrot")
 fresh_fixture()
 check(not farm.garden_stand.booth.visible and not farm.garden_shop.seller.visible and not farm.garden_shop.label_anchor.visible,"changing to an earlier farm hides the entire second shop")

func input_checks():
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 farm.station_tick(.01)
 key_event(KEY_E,true)
 key_event(KEY_E,true,true)
 key_event(KEY_E,true,true)
 key_event(KEY_E,false)
 await process_frame
 check(farm.sim.money==75 and farm.sim.capacity==20,"injected E input and held echoes debit once")
 key_event(KEY_E,true)
 key_event(KEY_E,false)
 check(farm.sim.money==75,"second E press in same entry remains latched")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 farm.controls.show_farm()
 key_event(KEY_E,true)
 key_event(KEY_E,false)
 check(farm.sim.money==100,"E cannot purchase through open sheet")
 var pack_button
 for b in farm.controls.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and b.text.begins_with("Pack +8"): pack_button=b
 check(is_instance_valid(pack_button) and pack_button.focus_mode==Control.FOCUS_ALL,"pack menu action accepts keyboard focus")
 if is_instance_valid(pack_button):
  pack_button.grab_focus()
  key_event(KEY_ENTER,true)
  await process_frame
  key_event(KEY_ENTER,false)
  await process_frame
  check(farm.sim.money==75 and farm.sim.capacity==20 and not farm.controls.sheet.visible,"focused Enter uses checked menu purchase")
 fresh_fixture()
 farm.sim.money=100
 farm.player.position=PURCHASES.capacity
 farm.driving=true
 settle(2)
 farm.station_action()
 check(farm.sim.money==100,"driving cannot purchase accidentally")
 farm.driving=false
 settle(1)
 check(farm.sim.money==100,"dismount does not rearm occupied purchase pad")
 leave()
 farm.player.position=PURCHASES.capacity
 settle(2.3)
 check(farm.sim.money==75,"dismount and reentry permit purchase")
 fresh_fixture()
 farm.driving=true
 farm.sim.bag.corn=2
 farm.player.position=CENTERS.market
 settle(.25)
 check(farm.sim.bag.corn==0 and farm.sim.market.corn==2,"driving retains paced station deliveries")
 fresh_fixture()
 farm.sim.bag.corn=2
 farm.player.position=CENTERS.market
 farm.controls.show_farm()
 settle(1)
 check(farm.sim.bag.corn==2 and farm.sim.market.corn==0,"sheet suspends station transfers")
 farm.controls.sheet.hide()
 farm.station_suspended=true
 settle(1)
 check(farm.sim.bag.corn==2 and farm.sim.market.corn==0,"app suspension blocks station transfers")

func view_checks():
 fresh_fixture()
 var views=farm.station_view()
 check(views.size()>=7,"all station footprints exposed")
 var expected={"market":[CENTERS.market,Vector2(1.46,1.01)],"cash":[CENTERS.cash,Vector2(1.11,.89)],"mill_in":[CENTERS.mill_in,Vector2(1.18,1.04)],"mill_out":[CENTERS.mill_out,Vector2(1.18,1.04)],"capacity":[PURCHASES.capacity,Vector2(1.4,1.18)],"worker":[PURCHASES.worker,Vector2(1.5,1.26)],"tractor":[PURCHASES.tractor,Vector2(1.6,1.35)]}
 var by_id={}
 for view in views: by_id[view.id]=view
 for id in expected:
  check(by_id.has(id) and by_id[id].position==expected[id][0] and by_id[id].half==expected[id][1],id+" visible footprint equals checked boundary")
  if by_id.has(id):
   check(not by_id[id].title.is_empty() and not by_id[id].detail.is_empty(),id+" status has text alternative to color")
 for i in range(views.size()):
  for j in range(i+1,views.size()):
   if not views[i].visible or not views[j].visible: continue
   var d=(views[i].position-views[j].position).abs()
   var gap=views[i].half+views[j].half
   check(d.x>gap.x or d.z>gap.y,"footprints do not overlap "+views[i].id+"/"+views[j].id)
 farm.sim.mill.wheat=1
 var input_detail=""
 for view in farm.station_view():
  if view.id=="mill_in": input_detail=view.detail
 check(input_detail.contains("1") and (input_detail.to_lower().contains("need") or input_detail.to_lower().contains("more")),"one wheat remainder explains missing input")
 farm.sim.worker=true
 farm.sim.tractor=true
 var retired=true
 for view in farm.station_view():
  if view.id in ["worker","tractor"]: retired=retired and not view.visible
 check(retired,"owned singleton buy footprints retire")

func installment_checks():
 fresh_fixture()
 farm.sim.money=37
 farm.player.position=farm.GATE
 farm.velocity=Vector3(3,0,0)
 settle(2)
 check(farm.sim.money==37,"crossing the spot does not spend")
 farm.velocity=Vector3.ZERO
 settle(.78)
 var first=37-farm.sim.money
 check(first>0 and first<37 and farm.sim.remaining("region")==120-first,"stream starts with a smaller payment")
 farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 settle(1)
 farm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 settle(1)
 check(farm.sim.money==37-first and not farm.sim.unlocked,"interrupted payment stays stopped")
 var saved=JSON.parse_string(FileAccess.get_file_as_string(farm.save_path()))
 check(saved.funded.region==first and saved.money==37-first,"focus loss flushed the partial payment")
 leave()
 farm.sim=Sim.new()
 farm.load_game()
 check(farm.sim.remaining("region")==120-first and farm.sim.money==37-first,"partial progress survived reload")
 farm.player.position=farm.GATE
 settle(3)
 check(farm.sim.remaining("region")==83 and farm.sim.money==0,"second visit leaves correct balance")
 check(farm.bounded(Vector3(0,0,-17)).z>=-8.15,"physical gate keeps player out")
 leave()
 farm.sim.money=90
 farm.player.position=farm.GATE
 settle(3)
 check(farm.sim.unlocked and farm.sim.money==7 and farm.station_at(farm.GATE)=="","opening retired the gate price")
 check(farm.bounded(Vector3(0,0,-17)).z==-17,"new fields reachable by walking")
 for kind in ["seller","mill_speed","irrigation","worker","crew","tractor","capacity"]:
  fresh_fixture()
  if kind=="crew": farm.sim.worker=true
  var due=farm.sim.remaining(kind)
  farm.sim.money=due+13
  var pos=farm.station_position(kind)
  farm.player.position=pos
  settle(.8)
  var balance=farm.sim.money
  check(balance<due+13 and balance>13,kind+" has intermediate payments")
  var active={}
  for view in farm.station_view():
   if view.id==kind: active=view
  check(active.amount==balance-13 and active.progress>0 and active.progress<1,kind+" fill and outstanding balance agree")
  farm.controls.show_farm()
  settle(1)
  farm.controls.close_sheet()
  settle(1)
  check(farm.sim.money==balance,kind+" sheet cancels payment stream")
  leave()
  farm.player.position=pos
  settle(4)
  check(farm.sim.money==13 and farm.sim.level(kind)==1,kind+" bought once, leaving change")
 fresh_fixture()
 farm.sim.worker=true
 farm.sim.pallet.corn=8
 farm.sim.bag.wheat=10
 farm.player.position=farm.PALLET
 settle(2)
 check(farm.sim.bag.corn==2 and farm.sim.pallet.corn==6,"pallet stops exactly at pack limit")
 var before=stable(farm.sim)
 farm.station_tick(300)
 check(stable(farm.sim)==before,"full bag cannot drain the pallet")
 fresh_fixture()
 farm.sim.money=100
 farm.protected_slot=true
 farm.player.position=farm.station_position("irrigation")
 settle(3)
 check(farm.sim.money==100 and farm.sim.level("irrigation")==0,"unreadable save cannot pay")
 farm.protected_slot=false
