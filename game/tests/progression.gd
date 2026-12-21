extends SceneTree
# In-memory only. Never opens a user's save or writes to a game slot.
const Sim=preload("res://systems/simulation.gd")
var passed=0
var failed=0

func check(ok:bool,label:String):
 if ok: passed+=1
 else:
  failed+=1
  push_error("PROGRESSION_FAIL "+label)

func stable(s)->String:
 var state=s.snapshot()
 state.erase("saved_at")
 return JSON.stringify(state)

func reloaded(s):
 var copy=Sim.new()
 check(copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))),"Saved progression loads")
 return copy

func funding():
 var s=Sim.new()
 s.money=40
 check(s.available("worker") and s.price("worker")==45,"An empty pad shows its price before it is affordable")
 check(not s.buy("worker") and s.money==40,"Instant buy never starts a partial payment")
 check(s.fund("worker",0)==0 and s.fund("worker",-10)==0 and s.fund("bogus",10)==0 and s.money==40,"Invalid chips cost nothing")
 check(s.fund("worker",6)==6 and s.money==34 and s.remaining("worker")==39,"One paid chip lowers wallet and balance together")
 check(s.fund("worker",100)==34 and not s.worker and s.money==0 and s.remaining("worker")==5,"Walking away leaves a precise outstanding balance")
 check(s.fund("worker",10)==0 and s.buy_reason("worker")=="Need $5 more","No credit granted with an empty wallet")
 var copy=reloaded(s)
 check(copy.remaining("worker")==5 and copy.money==0 and not copy.worker,"Partial payment survives JSON")
 copy.cash=14
 check(copy.collect(0)==0 and copy.collect(-10)==0 and copy.cash==14,"Invalid collection sizes leave cash intact")
 check(copy.collect(4)==4 and copy.cash==10 and copy.earned==4 and copy.money==4,"Cash pickup advances in checked chunks")
 check(copy.buy_reason("worker")=="Need $1 more" and not copy.buy("worker") and copy.money==4,"Instant buy quotes the unpaid amount")
 check(copy.collect()==10 and copy.collect()==0 and copy.earned==14,"Collecting the remainder cannot pay twice")
 check(copy.buy("worker") and copy.worker and copy.money==9 and copy.remaining("worker")==0,"Menu settles only what remains")
 check(not copy.available("worker") and not copy.buy("worker") and copy.fund("worker",100)==0 and copy.money==9,"No repeat team hire or debit")
 check(s.funded.worker==40 and not s.worker,"Loaded progression owns its own balances")
 s=Sim.new()
 s.money=500
 check(not s.available("crew") and s.fund("crew",50)==0 and s.money==500,"Team training requires hired workers")
 for kind in ["region","tractor","seller","worker","capacity","crew","mill_speed","irrigation"]:
  var initial=s.level(kind)
  var price=s.price(kind)
  var before=s.money
  check(s.fund(kind,price-1)==price-1 and s.level(kind)==initial and s.remaining(kind)==1,"Last dollar required for "+kind)
  check(s.fund(kind,100)==1 and s.level(kind)==initial+1 and s.money==before-price and not s.funded.has(kind),"One installment cannot spill into another "+kind)
  if s.max_level(kind)==1:
   check(s.remaining(kind)==0 and s.fund(kind,1)==0 and not s.available(kind),"Singleton locked after completion "+kind)
 check(s.money==30,"Paid exactly the eight opening prices")
 s.money=1000
 for kind in ["crew","mill_speed","irrigation"]:
  var tiers=Sim.UPGRADES[kind]
  for n in range(1,tiers.size()):
   var before=s.money
   check(s.price(kind)==tiers[n] and s.fund(kind,1)==1 and s.buy(kind) and s.money==before-tiers[n] and s.level(kind)==n+1,"Next level uses its own price "+kind+str(n))
  var before=stable(s)
  check(not s.available(kind) and s.fund(kind,1)==0 and not s.buy(kind) and stable(s)==before,"Max level cannot charge again "+kind)
 check(s.growth_rate()==2 and s.worker_speed()==5.25 and s.worker_capacity()==12 and s.mill_duration()==2,"Final upgrades affect mechanics")
 s.capacity=99988
 var final_cost=s.price("capacity")
 s.money=final_cost+25
 check(final_cost>25 and s.fund("capacity",final_cost-1)==final_cost-1 and s.fund("capacity",2)==1 and s.capacity==99996 and not s.available("capacity"),"Final pack upgrade respects save limit")
 var after=reloaded(s)
 check(stable(after)==stable(s) and after.funded.is_empty(),"Completed levels load without stale payments")

func land_and_logistics():
 var s=Sim.new()
 check(s.crops.size()==48 and s.crop_open(23) and not s.crop_open(24) and not s.crop_open(-1) and not s.crop_open(48),"Only original field starts open")
 var layout=true
 for i in range(24,48):
  var crop=s.crops[i]
  layout=layout and crop.x==-6+2*(i%6) and crop.z==-10-2*((i-24)/6) and crop.type==("carrot" if i<36 else "tomato")
 check(layout,"North garden has two rows each of carrots and tomatoes")
 s.money=200
 check(s.fund("region",119)==119 and not s.harvest(24,s.bag,12) and s.crops[24].growth==1,"Unfinished gate keeps crops out of reach")
 check(s.fund("region",10)==1 and s.crop_open(24) and s.crop_open(47),"Final payment opens the full new area")
 check(s.harvest(24,s.bag,12) and s.harvest(47,s.bag,12) and s.bag.carrot==1 and s.bag.tomato==1,"New crops are real inventory")
 check(not s.harvest(25,s.pallet,48) and s.crops[25].growth==1,"No goods stranded on an unbuilt pallet")
 check(s.buy("worker") and s.harvest(25,s.pallet,48) and not s.harvest(25,s.bag,12),"Contested harvest goes to one owner")
 s.pallet.corn=47
 check(not s.harvest(26,s.pallet,1000) and not s.transfer(s.bag,s.pallet,"tomato",1,1000) and s.crops[26].growth==1,"Full pallet preserves ripe crop and cargo")
 var copy=reloaded(s)
 check(copy.pallet.corn==47 and copy.pallet.carrot==1 and copy.bag.tomato==1,"Pallet survives reload")
 check(copy.transfer_up_to(copy.pallet,copy.worker_bag,"corn",1000)==6 and copy.pallet.corn==41,"Worker load obeys real capacity")
 check(copy.worker_transfer("market",2)==2 and copy.worker_bag.corn==4 and copy.market.corn==2,"Worker deliveries can be paced")
 check(copy.transfer_up_to(copy.pallet,copy.bag,"carrot",12,1)==1 and copy.bag.carrot==2 and copy.pallet.carrot==0,"Player picks up a single pallet item")
 check(copy.transfer_up_to(copy.bag,copy.market,"tomato",100)==1 and copy.transfer_up_to(copy.bag,copy.market,"carrot",100)==2,"Both garden crops accepted by market")
 copy.tick(5)
 check(copy.sales_count==5 and copy.sales_revenue==26 and copy.cash==26 and copy.total(copy.market)==0,"Mixed harvest sells once at its own prices")
 check(copy.sale_events==[{"kind":"tomato","units":1,"revenue":8},{"kind":"carrot","units":2,"revenue":12},{"kind":"corn","units":2,"revenue":6}],"Sale receipts report real source goods and revenue")
 copy.tick(0)
 check(copy.sale_events.is_empty() and copy.sales_count==0 and copy.sales_revenue==0 and copy.cash==26,"A paused frame cannot replay sale effects")
 copy.tick(5)
 check(copy.crops[24].growth==1 and copy.crops[47].growth<1,"Garden crops have distinct growth times")
 copy.tick(2)
 check(copy.crops[47].growth==1 and copy.harvest(47,copy.worker_bag,6) and copy.worker_transfer("market")==5,"Worker can sell the regrown harvest")
 copy.money=100
 check(copy.buy("crew") and copy.worker_capacity()==8 and copy.worker_speed()==3.75,"First training level improves movement and carrying")
 copy.worker_bag.wheat=7
 copy.mill.flour=5
 check(copy.worker_transfer("mill",2)==2 and copy.worker_bag.wheat==5 and copy.worker_bag.flour==0,"Mill transfer budget includes wheat unloading")
 check(copy.worker_transfer("mill",7)==7 and copy.worker_bag.wheat==0 and copy.worker_bag.flour==2 and copy.mill.wheat==7,"Shared budget also bounds flour pickup")

func timing():
 var s=Sim.new()
 s.money=500
 s.market.corn=10
 s.mill.wheat=8
 s.tick(1.25)
 check(s.sales_count==2 and s.cash==6 and s.mill_clock==1.25 and s.sale_clock==0.25,"Base sale and recipe timing")
 check(s.buy("seller") and s.sale_interval()==0.25 and s.sale_clock==0.125 and s.cash==6,"Seller preserves progress through a sale")
 check(s.buy("mill_speed") and s.mill_duration()==4 and s.mill_clock==1 and s.mill.flour==0,"Motor preserves progress through a batch")
 s.tick(0.125)
 check(s.sales_count==1 and s.cash==9,"Staffed checkout completes the next sale faster")
 s.tick(2.875)
 check(s.cash==30 and s.mill.wheat==6 and s.mill.flour==1,"Upgraded mill consumes two wheat per batch")
 check(s.harvest(0,s.bag,12) and s.buy("irrigation"),"Sprinklers unlock mid-harvest")
 s.tick(3.2)
 check(is_equal_approx(s.crops[0].growth,0.5),"Irrigation changes growth speed")
 var copy=reloaded(s)
 check(copy.sale_events.is_empty() and copy.sales_count==0 and copy.sales_revenue==0,"No receipts carried into a new session")
 var before=stable(s)
 for invalid in [0.0,-1.0,NAN,INF]:
  s.tick(invalid)
  check(stable(s)==before,"Invalid elapsed time changes no inventory "+str(invalid))
 for fps in [30,60,120]:
  var active=Sim.new()
  active.money=1000
  active.buy("seller")
  active.buy("mill_speed")
  active.buy("irrigation")
  active.market.wheat=40
  active.mill.wheat=20
  active.harvest(3,active.bag,12)
  var away=reloaded(active)
  var report=away.offline(8)
  for i in range(8*fps): active.tick(1.0/fps)
  check(report.sold==32 and report.revenue==128 and report.flour_produced==2 and report.wheat_consumed==4,"Offline interval uses purchased rates")
  check(active.cash==away.cash and active.market==away.market and active.mill==away.mill and active.crops[3].growth==1,"Live and offline agree at %d fps"%fps)
  check(away.offline(0).revenue==0 and away.cash==128,"No duplicate offline revenue")
 var year=Sim.new()
 year.money=1000
 for kind in ["seller","mill_speed","worker","irrigation","region"]: year.buy(kind)
 year.market.tomato=100
 year.pallet.carrot=48
 year.mill.wheat=40
 year.fund("tractor",7)
 var annual=year.offline(31536000)
 check(annual.sold==100 and annual.revenue==800 and annual.flour_produced==20 and year.sale_events.size()==1,"Long absence bounded by inputs and existing stock")
 check(year.remaining("tractor")==83 and year.pallet.carrot==48 and year.total(year.market)==0,"Away time does not spend installments or move pallet goods")

func legacy_fixture()->Dictionary:
 # Shape emitted by build 3 including pre-expansion inventory and geometry.
 var save={
  "version":1,"money":37,"cash":12,"capacity":20,"earned":133,
  "bag":{"corn":1,"wheat":2,"flour":3},"market":{"corn":12,"wheat":20,"flour":5},
  "worker_bag":{"corn":0,"wheat":3,"flour":2},"mill":{"wheat":15,"flour":7},
  "worker":true,"worker_job":"mill","tractor":true,"region":1,"unlocked":true,
  "crops":[],"sale_clock":0.25,"mill_clock":1.5,"saved_at":1780000000
 }
 for z in range(4):
  for x in range(6):
   save.crops.append({"x":x*2-6,"z":z*2-5,"type":"corn" if x<3 else "wheat","growth":0.75 if x==0 else 1.0})
 return save

func migration():
 var s=Sim.new()
 s.money=500
 s.buy("seller")
 s.buy("irrigation")
 s.fund("worker",20)
 var legacy=JSON.parse_string(JSON.stringify(legacy_fixture()))
 var original=JSON.stringify(legacy)
 check(s.restore(legacy) and JSON.stringify(legacy)==original,"Legacy JSON migrates without changing input")
 check(s.money==37 and s.cash==12 and s.earned==133 and s.capacity==20 and s.region==1 and s.tractor and s.worker and s.worker_job=="mill","Legacy balances, gear, region and assignment retained")
 check(s.total(s.bag)==6 and s.total(s.market)==37 and s.total(s.worker_bag)==5 and s.total(s.mill)==22 and s.mill_clock==1.5 and s.sale_clock==0.125,"Existing inventories and fraction of sale retained")
 check(s.crop_open(24) and s.crops[0].growth==0.75 and s.crops[24].growth==1 and s.crops.size()==48,"Existing region owner receives real plots with original regrowth intact")
 check(not s.seller and s.level("irrigation")==0 and s.funded.is_empty() and s.total(s.pallet)==0 and s.bag.tomato==0 and s.market.carrot==0,"New fields start clean even over an upgraded slot")
 check(s.snapshot().version==3 and stable(reloaded(s))==stable(s),"Migrated farm round-trips as version 3")
 legacy.erase("worker_job")
 legacy.unlocked=false
 legacy.region=0
 check(s.restore(legacy) and s.worker_job=="market" and not s.crop_open(24),"Earlier version 1 saves default to original worker assignment")
 legacy.crops.pop_back()
 var before=stable(s)
 check(not s.restore(legacy) and stable(s)==before,"Truncated legacy field rejected without touching the farm")
 var valid=Sim.new()
 valid.money=1000
 for kind in ["worker","seller","crew","irrigation","mill_speed","region"]: valid.buy(kind)
 valid.fund("crew",9)
 valid.fund("capacity",17)
 valid.pallet.tomato=3
 valid.worker_bag.wheat=8
 var source=valid.snapshot()
 check(s.restore(source) and stable(s)==stable(valid),"Valid mixed upgrade save loads")
 source.upgrades.crew=3
 source.pallet.tomato=44
 source.funded.crew=15
 check(s.upgrades.crew==1 and s.pallet.tomato==3 and s.funded.crew==9,"Save dictionaries never alias live state")
 var corruptions=[
  ["funded","worker",1],["funded","seller",1],["funded","crew",90],["funded","capacity",-1],
  ["funded","tractor",0],["funded","unknown",1],["funded","region",1],["funded","irrigation",2.5],
  ["upgrades","crew",4],["upgrades","mill_speed",[]],["upgrades","irrigation",-1],
  ["pallet","tomato",49],["worker_bag","carrot",1],["bag","tomato",INF],["market","corn",NAN],
  ["crops",47,{}],["crops",23,{"type":"wheat","x":4,"z":1,"growth":2}]
 ]
 before=stable(s)
 for row in corruptions:
  var invalid=valid.snapshot()
  invalid.money=0
  invalid[row[0]][row[1]]=row[2]
  check(not s.restore(invalid) and stable(s)==before,"Atomic validation "+str(row))
 for key in ["funded","upgrades","seller","pallet"]:
  var invalid=valid.snapshot()
  invalid.erase(key)
  check(not s.restore(invalid) and stable(s)==before,"Missing v2 field "+key)
 for flag in ["worker","unlocked"]:
  var invalid=valid.snapshot()
  invalid[flag]=false
  check(not s.restore(invalid) and stable(s)==before,"Reject orphaned purchases or goods "+flag)

# Each bag of flour represents two harvested units. Run with -- --stress.
func input_units(s)->int:
 var stock:int=0
 for inv in [s.bag,s.worker_bag,s.pallet,s.market,s.garden_market,s.mill]:
  for kind in inv:
   stock+=int(inv[kind])*(2 if kind=="flour" else 1)
 return stock
func stress():
 var restored=0
 var harvests=0
 var sold=0
 var revenue=0
 var spent=0
 var s=Sim.new()
 var rng=RandomNumberGenerator.new()
 rng.seed=73337
 var ticks=[0.001,1.0/60.0,0.08,0.37,0.97,8.25,14.0,1800.0,31536000.0]
 var kinds=s.PRICES.keys()
 for i in range(25000):
  var resource=s.GOODS[rng.randi_range(0,4)]
  var kind=kinds[rng.randi_range(0,kinds.size()-1)]
  var chip=rng.randi_range(-5,75)
  var action=rng.randi_range(0,20)
  var old_money=s.money
  match action:
   0,1,2,3,4,5,6:
    var inv=s.bag
    if s.worker and action==0: inv=s.worker_bag
    if s.worker and action==1: inv=s.pallet
    if s.harvest(rng.randi_range(-1,48),inv,150000): harvests+=1
   7,8:
    var destination=s.garden_market if action==8 and s.greengrocer and resource in s.GARDEN_GOODS else s.market
    s.transfer_up_to(s.bag,destination,resource,150000,chip)
   9: s.transfer_up_to(s.bag,s.mill,"wheat",150000,chip)
   10: s.transfer_up_to(s.mill,s.bag,"flour",150000,chip)
   11: s.worker_transfer("mill" if rng.randf()<.25 else "market",chip)
   12: s.transfer_up_to(s.pallet,s.bag if rng.randf()<.5 else s.worker_bag,resource,150000,chip)
   13: s.collect(chip,s.garden_cash>0 and i%2==0)
   14:
    var before=s.remaining(kind)
    var paid=s.fund(kind,chip)
    if paid!=old_money-s.money or paid>before:
     check(false,"Invalid charge at step "+str(i))
     return
    spent+=paid
   15:
    var due=s.remaining(kind)
    if s.buy(kind): spent+=due
   16,17,18,19:
    s.tick(ticks[rng.randi_range(0,ticks.size()-1)])
    for event in s.sale_events:
     sold+=event.units*(2 if event.kind=="flour" else 1)
     revenue+=s.unit_price(event.kind)*event.units
    for event in s.garden_events:
     sold+=event.units
     revenue+=(s.unit_price(event.kind)+2)*event.units
   20:
    var copy=Sim.new()
    if not copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))):
     check(false,"Roundtrip failed on tick "+str(i))
     return
    restored+=1
    s=copy
  var conserved=(revenue==s.earned+s.cash+s.garden_cash and s.earned==s.money+spent and harvests==sold+input_units(s))
  var bounded=(s.total(s.bag)<=s.capacity and s.total(s.worker_bag)<=s.worker_capacity()
   and s.total(s.market)<=100 and s.total(s.garden_market)<=36 and s.total(s.pallet)<=48 and s.total(s.mill)<=40)
  if not conserved or not bounded:
   check(false,"Conservation failed on tick "+str(i))
   return
 print("PROGRESSION_STRESS_PASS actions=25000 reloads=",restored," harvests=",harvests," sold_input_units=",sold," earned=",s.earned," revenue=",revenue," spent=",spent," wallet=",s.money," till=",s.cash," garden_till=",s.garden_cash)

func _init():
 funding()
 land_and_logistics()
 timing()
 migration()
 northern_trade()
 if "--stress" in OS.get_cmdline_user_args(): stress()
 print("PROGRESSION_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)

func northern_trade():
 var s=Sim.new()
 s.money=300
 check(not s.available("greengrocer") and s.fund("greengrocer",125)==0,"garden seller requires an unlocked gate")
 check(s.buy("region") and s.remaining("greengrocer")==125,"opening the gate offers a second seller")
 s.bag.carrot=4
 s.bag.tomato=3
 s.bag.wheat=5
 check(not s.transfer(s.bag,s.garden_market,"carrot",1,100),"closed counter accepts nothing")
 check(s.fund("greengrocer",100)==100 and not s.greengrocer and s.remaining("greengrocer")==25,"locked kiosk keeps the partial investment")
 s=reloaded(s)
 check(s.buy("greengrocer") and s.greengrocer and s.money==55,"garden hire spends exactly the last $25 after reload")
 check(not s.transfer(s.bag,s.garden_market,"wheat",1,100) and s.bag.wheat==5,"garden market leaves grain in the pack")
 check(s.transfer_up_to(s.bag,s.garden_market,"carrot",100)==4 and s.transfer_up_to(s.bag,s.garden_market,"tomato",100)==3,"new seller accepts fresh vegetables")
 check(s.transfer_up_to(s.bag,s.market,"wheat",100)==5,"regular counter still accepts grain")
 s.tick(1.)
 check(s.cash==8 and s.garden_cash==30 and s.sales_count==5 and s.sales_revenue==38,"two concurrent lines have independent rates and receipts")
 check(s.garden_events==[{"kind":"tomato","units":3,"revenue":30}] and s.sale_events==[{"kind":"wheat","units":2,"revenue":8}],"each buyer queue sees only its own handoffs")
 check(s.collect(9,true)==9 and s.garden_cash==21 and s.cash==8 and s.money==64,"partial collection only debits the chosen till")
 var copy=reloaded(s)
 var report=copy.offline(86400)
 check(report.sold==7 and report.revenue==44 and copy.garden_cash==53 and copy.cash==20,"away time sells remaining stock at local prices")
 check(copy.collect(100,true)==53 and copy.collect(100,true)==0 and copy.cash==20,"no duplicate payment from garden till")
 check(copy.collect()==20 and copy.earned==82 and copy.money==137,"total earnings reconcile across both counters")
 copy.bag.carrot=100
 copy.capacity=108
 check(copy.transfer_up_to(copy.bag,copy.garden_market,"carrot",999)==36 and copy.bag.carrot==64,"garden stock capacity checked before transfer")
 var good=stable(copy)
 for key in ["greengrocer","garden_clock","garden_market","garden_cash"]:
  var broken=copy.snapshot()
  broken.erase(key)
  check(not copy.restore(broken) and stable(copy)==good,"missing garden field rejected atomically "+key)
 for row in [["greengrocer",false],["garden_cash",-1],["garden_clock",NAN],["garden_market",{"tomato":37,"carrot":0}],["unlocked",false]]:
  var broken=copy.snapshot()
  broken[row[0]]=row[1]
  check(not copy.restore(broken) and stable(copy)==good,"reject damaged garden account "+str(row[0]))
 var early=Sim.new().snapshot()
 early.version=2
 early.erase("road")
 early.erase("old_pack")
 for key in ["greengrocer","garden_clock","garden_market","garden_cash"]: early.erase(key)
 check(copy.restore(early) and not copy.greengrocer and copy.garden_cash==0 and copy.total(copy.garden_market)==0,"pre-stand v2 snapshots retain an empty closed stall")
