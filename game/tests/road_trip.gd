extends "res://tests/field_trip.gd"
# Real touch events starting with a synthetic v2 player, then a second
# process loads the resulting v3 farm. There is no debug money after launch.
const Sim=preload("res://systems/simulation.gd")
const V=preload("res://scripts/valley.gd")
const SLOT="user://farm_slot_1.json"
var lot
var deliveries=0

func _initialize():
 if not ProjectSettings.globalize_path("user://").contains("ForgeRoad-") or out.is_empty():
  quit(2)
  return
 if OS.get_environment("PHONE_RESTORE")!="yes":
  if FileAccess.file_exists(SLOT):
   quit(2)
   return
  seed_old_slot()
 call_deferred("play")

func seed_old_slot():
 var old=Sim.new()
 old.capacity=36
 old.worker=true
 old.worker_job="market"
 old.unlocked=true
 old.seller=true
 old.tractor=true
 old.greengrocer=true
 old.garden_cash=79
 old.money=4000
 old.earned=5400
 old.bag.wheat=3
 old.funded.capacity=11
 old.upgrades={"crew":3,"mill_speed":3,"irrigation":3}
 var data=old.snapshot()
 data.erase("road")
 data.erase("old_pack")
 data.version=2
 var file=FileAccess.open(SLOT,FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()

func beat(tag:String):
 var current=s.road.current
 var counts="home" if not current else "pack=%d pallet=%d press=%d made=%d stock=%d sold=%d orders=%d upgrades=%d"%[current.pack.harvest,current.pallet.harvest,current.hopper,current.batches,current.units(),current.sold,current.contracts,current.built()]
 print("ROAD_TRIP ",tag," frame=",Engine.get_frames_drawn()," t=%.2f"%farm.elapsed," wallet=",s.money," farm=",s.road.active," ",counts)
 root.get_texture().get_image().save_png(out+"/"+tag+".png")

func arrived(number:int)->bool:
 if s.road.active!=number or (number>0 and not s.road.current):
  check(false,"arrival at property "+str(number))
  beat("travel-failed")
  quit(1)
  return false
 return true

func drive_to(points:Array):
 var path=[]
 for p in points: path.append(V.ORIGIN+Vector3(p.x,0,p.y))
 await trace(path)

func on_pad(id:String):
 var before=lot.levels[id]
 var owed=s.road.remaining(id)
 var paid=s.road.spent
 await trace([farm.valley.position(id)])
 await pause(.66)
 beat("paying-"+id)
 await pause(1.01)
 check(lot.levels[id]==before+1 and s.road.spent-paid==owed,"one pad purchase "+id)
 beat("installed-"+id)

func from_book(id:String):
 var before=s.road.level(id)
 var cost=s.road.remaining(id)
 var paid=s.road.spent
 await tap_button(farm.Catalog.TITLES[id])
 check(s.road.level(id)==before+1 and s.road.spent-paid==cost,"one menu purchase "+id)

func row_run(first:int):
 var top=-2.-(lot.spec.open_rows-1)*1.8
 var from=lot.position(first).x
 var end=lot.position(first+1).x
 await drive_to([Vector2(from,-1.75),Vector2(from,top),Vector2(end,top),Vector2(end,-1.65)])
 if lot.pack.harvest<s.capacity-4:
  var x=lot.position(first+2).x
  await drive_to([Vector2(x,-1.65),Vector2(x,top),Vector2(x+1.8,top),Vector2(x+1.8,-1.65)])
 await pause(.3)
 beat("rows-%02d"%deliveries)

func drop_off(id:String):
 var count=lot.pack.harvest
 await trace([farm.valley.position(id)])
 await pause(.3)
 beat(id+"-delivery-%02d"%deliveries)
 var deadline=farm.elapsed+6.
 while lot.pack.harvest and farm.elapsed<deadline: await process_frame
 check(count>0 and lot.pack.harvest==0,"empty pack at "+id)
 deliveries+=1

func raise_by_sales(cost:int)->bool:
 for i in range(22):
  if s.money>=cost: return true
  await row_run((deliveries*2)%6)
  if lot.pack.harvest>0: await drop_off("market")
  await pause(1.)
 check(false,"earn "+str(cost)+" for next expansion")
 return false

func open_freight():
 if not await raise_by_sales(s.road.price("rail")): return
 await on_pad("rail")
 check(lot.levels.rail==1 and farm.valley.train!=null,"open express line from a world pad")
 await drive_to([Vector2(1.4,11.56)])
 await pause(1.3)
 beat("engine")
 var sales=lot.exported
 await row_run(4)
 if lot.pack.harvest: await drop_off("feed")
 await tap_button("Farm")
 await tap_button("Orders")
 beat("shipping-orders")
 await tap_button("Local sales")
 check(not lot.exporting,"switch to local distribution")
 await tap_button("Export first")
 check(lot.exporting,"switch to freight")
 await tap_button("Done")
 await drive_to([Vector2(1.7,11.63)])
 var until=farm.elapsed+lot.rail_time()+3.
 while lot.rail_clock<lot.rail_time()*.967 and lot.exported==sales and farm.elapsed<until: await process_frame
 beat("loaded")
 while lot.exported==sales and farm.elapsed<until: await process_frame
 check(lot.exported>sales,"export paid while at dock")
 await pause(.85)
 beat("departing")
 await pause(3.)
 beat("departed")
 if not await raise_by_sales(s.road.price("outlet")): return
 await tap_button("Map")
 await tap_button("Town")
 await pause(1.)
 beat("for-hire")
 await tap_button("Hire merchant")
 check(s.road.outlets==1 and s.road.store_rate>0,"shop fee paid and merchant working")
 await pause(1.4)
 beat("new-store")
 await tap_button("Done")
 var needed=s.road.market_price()+s.road.plan(0).base*230
 if not await raise_by_sales(needed): return
 await tap_button("Map")
 await pause(1.)
 beat("second-deed")
 await tap_button("Get farm")
 if not arrived(2): return
 lot=s.road.current
 await pause(1.2)
 beat("lake")
 await tap_button("Farm")
 await pause(1.2)
 beat("package")
 var amount=s.road.outfit_cost()
 var paid=s.road.spent
 await tap_button("Starter crew")
 check(lot.built()==5 and s.road.spent==paid+amount,"full second-farm staffing purchase once at local rate")
 await tap_button("Done")
 await pause(.86)
 await row_run(1)
 await drop_off("market")
 await pause(1.1)
 beat("blueberries")
 # The new crew can already have cleared a lane. Walk to a ripe cell
 # outside the reservations, retrying if another picker gets there first.
 var until_ripe=farm.elapsed+lot.spec.speed+8.
 while not lot.pack.harvest and farm.elapsed<until_ripe:
  var best=-1
  var distance=INF
  for i in range(lot.open_count()):
   if lot.growth[i]<1. or lot.reserved.has(i): continue
   var to_crop=farm.player.position.distance_to(V.ORIGIN+lot.position(i))
   if to_crop<distance:
    best=i
    distance=to_crop
  if best<0: await pause(.4)
  else: await trace([V.ORIGIN+lot.position(best)])
 await pause(1.35)
 beat("lake-end")
 check(lot.sold>0 and s.road.farms[0].exported>0 and s.road.outlets==1,"two working farms, freight and a merchant")
 check(lot.pack.harvest>0,"carry ripe berries into the next session")

func play():
 mount_farm()
 s=farm.sim
 await pause(.9)
 check(not farm.protected_slot and s.worker and s.seller and s.greengrocer and s.tractor and s.upgrades.crew==3,"load working v2 farm and upgrades")
 check(s.garden_cash==79 and s.bag.wheat==3,"home assets preserved")
 var path=SLOT+".v2.bak"
 var backup=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
 check(backup is Dictionary and backup.version==2 and backup.money==4000 and backup.funded.capacity==11,"original slot retained before migration")
 if OS.get_environment("PHONE_RESTORE")=="yes":
  if not arrived(2 if OS.get_environment("LONG_ROAD")=="yes" else 1): return
  if s.road.active==2:
   check(s.road.outlets==1 and s.road.current.built()==5 and s.road.current.sold>0,"second turnkey property and merchant saved")
   check(s.road.farms[0].exported>0 and s.road.current.pack.harvest>0,"freight sales and later local harvest restored")
   beat("lake-reload")
   print("ROAD_RELOAD_RESULT failures=",failures)
   quit(failures)
   return
  lot=s.road.current
  check(lot.levels.manager and lot.levels.land and lot.levels.haul and lot.levels.press and lot.contracts>=2,"manager, district, contracts and production restored")
  check(s.capacity==44 and not s.old_pack and s.remaining("capacity")>25,"following pack uses the new price")
  check(lot.pack.harvest>0 and s.road.tools.boots==1,"travel inventory and shared tools restored")
  beat("road-reload")
  print("ROAD_RELOAD_RESULT failures=",failures)
  quit(failures)
  return
 check(s.money==4000 and s.remaining("capacity")==14 and s.old_pack,"original wallet and partial $25 pack")
 beat("home")
 await pause(.9)
 await tap_button("Map")
 await pause(1.5)
 beat("map")
 await tap_button("Moonrise Heights")
 await pause(.8)
 check(s.road.fork==1,"choose lavender")
 beat("alternative")
 await tap_button("Copper Orchard")
 await pause(.5)
 await tap_button("Get farm")
 if not arrived(1): return
 lot=s.road.current
 check(lot.spec.kind=="apple" and s.money==2750,"one $1,250 deed")
 await pause(.8)
 beat("orchard")
 await on_pad("crew")
 await drive_to([Vector2(-8,.55)])
 await tap_button("Farm")
 await pause(1.2)
 beat("marketplace")
 for id in ["crew","haul","press","bank"]: await from_book(id)
 check(s.money==194 and s.road.spent==3806,"first $3,806 spent from $4,000")
 beat("paid")
 await tap_button("Tools")
 await tap_button("Pack +8")
 check(s.money==180 and s.capacity==44,"honor $14 unfinished pack once")
 await tap_button("Done")
 await pause(.47)
 await row_run(0)
 await drop_off("market")
 await pause(.84)
 beat("selling")
 await tap_button("Farm")
 await tap_button("Orders")
 beat("orders")
 await tap_button("Hold")
 check(lot.route=="hold","store produce")
 await tap_button("Sell fresh")
 check(lot.route=="fresh","direct sale")
 await tap_button("Smart")
 check(lot.route=="smart","process with overflow")
 await tap_button("Done")
 await drive_to([Vector2(3.8,.42)])
 await row_run(4)
 await drop_off("feed")
 await pause(.62)
 beat("workshop")
 var before=lot.batches
 await drive_to([Vector2(.42,-1.8),Vector2(0.,lot.extend_at().z+2.)])
 if s.money>=s.road.price("land"):
  await on_pad("land")
 else:
  await drop_off("market")
  await drive_to([Vector2(0.,lot.extend_at().z+2.)])
  await on_pad("land")
 check(lot.open_count()==80,"16 more reachable plots")
 await pause(.75)
 beat("expansion")
 await drive_to([Vector2(-4.5,lot.position(lot.open_count()-1).z),Vector2(-4.5,-1.75)])
 await drop_off("market")
 check(lot.batches>before and lot.delivered>0,"processor ran while working in field")
 await pause(1.2)
 beat("automation")
 for n in range(10):
  if lot.sold>=50 and s.money>=s.road.price("manager")+s.road.price("boots"): break
  await row_run((2*n)%6)
  await drop_off("market")
  await pause(.6)
 check(s.road.blocked(s,"manager").is_empty() and s.money>=s.road.price("manager"),"manager requirements reached")
 await on_pad("manager")
 await pause(.74)
 await tap_button("Map")
 beat("new-offers")
 await pause(1.48)
 await tap_button("Tools")
 await from_book("boots")
 await tap_button("Done")
 await drive_to([Vector2(5.6,-2.),Vector2(4.7,-6.)])
 var stowed=lot.pack.harvest
 check(stowed>0,"some harvest stored before leaving")
 await tap_button("Map")
 await tap_button("Go home")
 if not arrived(0): return
 var before_payment=s.road.dividends
 await pause(2.)
 check(s.road.dividends>before_payment and s.bag.wheat==3,"earn manager income on the home farm")
 beat("home-again")
 await tap_button("Map")
 await pause(.72)
 await tap_button("1.  Copper Orchard")
 if not arrived(1): return
 check(lot.pack.harvest==stowed,"own crop stack restored on return")
 await pause(1.7)
 beat("visit")
 if OS.get_environment("LONG_ROAD")=="yes": await open_freight()
 farm.save_game()
 print("ROAD_TRIP_RESULT failures=",failures," spent=",s.road.spent," wallet=",s.money," sales=",lot.sold," batches=",lot.batches," orders=",lot.contracts," manager=",s.road.dividends," duration=",farm.elapsed," size=",root.size)
 farm.music.stop()
 farm.controls.sfx=0
 await pause(.36)
 quit(failures)
