extends SceneTree
# No disk access or real slots. All economics here run through game classes.
const Sim=preload("res://systems/simulation.gd")
const Cat=preload("res://systems/farm_catalog.gd")
var checks=0
var failures=0

func expect(ok:bool,label:String):
 checks+=1
 if not ok:
  failures+=1
  push_error("FARM_ROAD_FAIL "+label)

func reload_book(s):
 var copy=Sim.new()
 var data=JSON.parse_string(JSON.stringify(s.snapshot()))
 expect(copy.restore(data),"JSON round trip")
 return copy

func same(s)->String:
 var data=s.snapshot()
 data.erase("saved_at")
 return JSON.stringify(data)

func equal_state(a,b)->bool:
 if a is Dictionary:
  if not b is Dictionary or a.size()!=b.size(): return false
  for k in a:
   if not b.has(k) or not equal_state(a[k],b[k]): return false
  return true
 if a is Array:
  if not b is Array or a.size()!=b.size(): return false
  for i in range(a.size()):
   if not equal_state(a[i],b[i]): return false
  return true
 if a is float and b is float: return absf(a-b)<.00000001
 return a==b

func migration():
 var s=Sim.new()
 s.money=4000
 s.worker=true
 s.tractor=true
 s.capacity=100
 s.unlocked=true
 s.greengrocer=true
 s.bag.carrot=6
 s.garden_market.tomato=12
 s.cash=180
 s.garden_cash=92
 s.pallet.wheat=32
 var old=s.snapshot()
 old.erase("road")
 old.erase("old_pack")
 old.version=2
 old.funded={"capacity":19,"seller":29}
 var copy=Sim.new()
 expect(copy.restore(JSON.parse_string(JSON.stringify(old))),"old v2 farm migrates")
 expect(copy.money==4000 and copy.cash==180 and copy.garden_cash==92 and copy.greengrocer and copy.tractor and copy.pallet.wheat==32,"wallet, gear, counter and field stock retained")
 expect(copy.remaining("capacity")==6 and copy.remaining("seller")==36,"ongoing purchases keep their original quotes")
 copy=reload_book(copy)
 expect(copy.fund("capacity",9999)==6 and copy.capacity==108 and copy.price("capacity")>25,"settled the old price before applying the curve")
 expect(copy.road.farms.is_empty() and copy.road.price("deed")==1250,"the farm road begins in Cider Hollow")
 expect(copy.road.choose(1) and copy.road.fund(copy,"deed",314)==314,"lock in a second location on first payment")
 copy=reload_book(copy)
 expect(not copy.road.choose(0) and copy.road.fork==1 and copy.road.remaining("deed")==936,"a deed remembers the location and money paid")
 expect(copy.road.buy(copy,"deed") and copy.money==2744 and copy.road.active==0,"buying preserves the home inventory until travelling")
 expect(copy.road.visit(copy,1) and copy.road.current.spec.kind=="lavender" and copy.bag.carrot==6,"enter a distinct second property without losing the original bag")
 expect(not copy.road.visit(copy,99) and copy.road.active==1,"unowned travel refused")
 var lot=copy.road.current
 expect(copy.road.price("deed")>1250 and not copy.road.buy(copy,"deed"),"the next deed has a higher price and work requirements")
 for i in range(10): expect(lot.cut(i,copy.capacity),"pick crop "+str(i))
 expect(not lot.cut(0,copy.capacity) and not lot.cut(lot.open_count(),copy.capacity),"no double harvesting or cuts beyond farm")
 expect(lot.pack.harvest==10 and lot.send(false,3)==3,"partial sale")
 expect(copy.road.fund(copy,"crew",49)==49,"partial hire")
 copy=reload_book(copy)
 lot=copy.road.current
 expect(lot.pack.harvest==7 and lot.picked==10 and lot.stock.harvest==3 and lot.paid.crew==49,"preserved pack, stock, history and hire")
 expect(copy.road.visit(copy,0) and copy.bag.carrot==6,"returning home restores pack")
 copy.tick(18.)
 expect(copy.road.visit(copy,1) and lot.cash==3*lot.price_raw() and lot.stock.harvest==0,"stored goods sell while away")
 expect(lot.collect(copy,999)==3*lot.price_raw() and lot.collect(copy,999)==0,"cannot collect a paid till twice")
 expect(copy.road.buy(copy,"crew") and copy.road.buy(copy,"haul") and copy.road.buy(copy,"press"),"buy crew, truck, workshop")
 for i in range(1200): copy.tick(.1)
 expect(lot.batches>0 and lot.sold>3 and lot.contracts>0,"automation picks, ships, crafts, sells and earns bonuses")
 var stable=same(copy)
 for key in ["road","old_pack"]:
  var d=copy.snapshot()
  d.erase(key)
  expect(not copy.restore(d) and stable==same(copy),"reject missing key "+key)
 for pair in [["active",2],["generation",99],["farms",{}],["tools",[]],["paid",{"deed":999999}],["share_fraction",NAN],["elapsed",-1]]:
  var d=copy.snapshot()
  d.road[pair[0]]=pair[1]
  expect(not copy.restore(d) and stable==same(copy),"reject bad book "+pair[0])
 for pair in [["pack",{"harvest":-1}],["picked",0],["stock",{}],["earned",-10],["growing",[99,-1]],["growing",[0,.25,0,.25]],["levels",{}],["order","xyz"],["route",null],["cash",999999999999],["paid",{"press":9999999}],["fork",2]]:
  var d=copy.snapshot()
  d.road.farms[0][pair[0]]=pair[1]
  expect(not copy.restore(d) and stable==same(copy),"reject damaged property "+pair[0])
 var rechecked=reload_book(copy).snapshot()
 rechecked.erase("saved_at")
 var before=copy.snapshot()
 before.erase("saved_at")
 expect(same(copy)==stable and equal_state(before,rechecked),"rejected changes cannot corrupt a good property")

func revenue():
 var s=Sim.new()
 s.money=4000
 s.earned=4000
 var road=s.road
 expect(road.buy(s,"deed") and road.visit(s,1),"first farm reachable with $4,000")
 var lot=road.current
 expect(lot.spec.cols==8 and lot.open_count()==64 and lot.growth.size()==112,"larger physical field with unbought extensions")
 for key in ["crew","crew","haul","press","bank"]:
  expect(road.buy(s,key),"starter investment "+key)
 expect(s.money==194 and road.spent==3806,"entire starting set affordable without free upgrades")
 var before=s.money
 for i in range(720):
  s.tick(.25)
  if i%24==0:
   if lot.order.kind=="deliver" and lot.order.target>lot.progress:
    for j in range(lot.open_count()):
     if lot.pack.harvest>=12: break
     lot.cut(j,12)
    lot.send(false,12)
   expect(lot.picked==lot.pack.harvest+lot.pallet.harvest+lot.hopper+lot.units()+lot.sold+lot.batches,"workshop stock conservation "+str(i))
 expect(lot.sold>70 and lot.batches>12 and s.money>before+1200 and lot.contracts>=3,"productive active farm and rotating orders")
 expect(lot.earned+4000==s.money+road.spent+lot.cash,"receipts reconcile with wallet, upgrades and till")
 expect(road.buy(s,"manager"),"manager available when developed")
 var rate=road.minute_rate
 expect(rate>0 and road.shares_at_home()==0,"working valley does not pay duplicate dividends")
 expect(road.visit(s,0),"go home")
 before=s.money
 var banked=lot.earned-lot.cash
 for i in range(600): s.tick(.1)
 var receipts=lot.earned-lot.cash-banked
 expect(s.money-before==rate+receipts and road.dividends==rate,"one minute of manager income plus actual autodeposits")
 var cash=s.money
 var report=s.offline(86400.)
 expect(report.manager_income==rate*480 and s.money==cash+rate*480,"only the manager shift has an eight-hour limit")
 var snapshot=s.snapshot()
 var after=reload_book(s)
 after.offline(0)
 expect(after.money==s.money and after.road.minute_rate==rate,"no retroactive double dividend on reload")
 expect(after.road.visit(after,1) and after.road.current.regrowing.is_empty(),"away field has fully regrown")
 var last=after.road.current
 var existing=last.open_count()
 for row in range(3):
  expect(after.road.buy(after,"land"),"buy an extension "+str(row))
  expect(last.open_count()==existing+last.spec.cols*2*(row+1),"extension makes two more rows playable")
 expect(last.open_count()==last.growth.size() and not after.road.buy(after,"land"),"completed farm cannot charge past its boundary")
 for id in Cat.LOCAL:
  while after.road.price(id)>0:
   var level=after.road.level(id)
   var due=after.road.price(id)
   if after.money<due:
    for frame in range(4*600):
     after.tick(.25)
     if after.money>=due: break
   expect(after.road.buy(after,id),"full ladder "+id+" tier "+str(level+1))
   if after.road.level(id)==level: break
   expect(after.road.price(id)>due or after.road.price(id)==0,"each tier costs more "+id)
 expect(last.built()==33,"thirty-three local purchases per property")
 if last.sold<last.targets().sales:
  expect(not after.road.buy(after,"deed"),"cash cannot skip the last few sales")
  for i in range(180):
   after.tick(.25)
   if last.sold>=last.targets().sales: break
 expect(last.requirement().is_empty(),"well-developed opening farm unlocks the next deed")
 for frame in range(4*180):
  if after.money>=after.road.remaining("deed"): break
  after.tick(.25)
 expect(after.road.buy(after,"deed") and after.road.visit(after,2),"new property beyond the first")
 expect(after.road.current.built()==0 and after.road.shares_at_home()>rate,"older farm retained and earns enhanced income")
 var again=reload_book(after)
 expect(again.road.active==2 and again.road.farms.size()==2 and again.road.farms[0].built()==33,"return to a saved network")

func home():
 var s=Sim.new()
 s.money=5000000
 s.worker=true
 s.greengrocer=true
 s.unlocked=true
 for k in Cat.TOOLS:
  while s.road.price(k)>0:
   var tier=s.road.level(k)
   expect(s.road.buy(s,k),"permanent service "+k)
   if s.road.level(k)==tier: break
  expect(not s.road.buy(s,k),"service max cannot charge "+k)
 s.pallet.carrot=5
 s.pallet.corn=5
 s.pallet.wheat=3
 s.worker_job="pallet"
 s.tick(3.)
 expect(s.total(s.pallet)==13,"manual pallet assignment stays manual")
 s.worker_job="mill"
 s.tick(3.)
 expect(s.pallet.wheat==3 and s.garden_market.carrot==5 and s.market.corn==5,"express cart prioritizes vegetable premium and protects mill grain")
 var before=s.money
 s.tick(3.)
 expect(s.money==before+5*(s.garden_price("carrot")+s.unit_price("corn")) and s.cash==0 and s.garden_cash==0,"both upgraded tills auto-deposit once")
 expect(reload_book(s).road.tools==s.road.tools,"permanent upgrades survive saves")

func generator():
 var seen={}
 var perks={}
 var n=1
 for i in range(2500):
  var a=Cat.offer(n,0)
  var b=Cat.offer(n,1)
  seen[a.kind]=true
  if n>1:
   perks[a.perk]=true
   if a.perk==b.perk or a.bonus=="": expect(false,"contrasting specialties "+str(n))
  if a!=Cat.offer(n,0) or b.kind==a.kind or a.price>=Cat.deed(n+1) or a.start_rows*a.cols<=48 or a.rows>22 or a.cols>16 or a.cols%2:
   expect(false,"generation limits "+str(n))
   return
  n+=1 if i<2000 else 2107
 expect(seen.size()==8 and n>1000000,"two offers per stop, stable maps and increasing prices after a million farms")
 expect(perks.size()==8,"all eight local advantages offered")

func deposits():
 for fps in [30,60,120]:
  var s=Sim.new()
  s.worker=true
  s.money=5000
  s.road.buy(s,"home_bank")
  s.road.buy(s,"express")
  var balance=s.money
  s.cash=71
  s.pallet.corn=3
  for frame in range(fps*3):
   s.tick(1./fps)
   if frame==fps*3-2: s=reload_book(s)
  s=reload_book(s)
  expect(s.money==balance+71 and s.pallet.corn==0 and s.market.corn==3,"exactly one bank and cart action at %d fps"%fps)
  expect(s.road.bank_clock<.00001 and s.road.cart_clock<.00001,"intervals wrap at %d fps"%fps)
  var snap=s.snapshot()
  snap.road.bank_clock=3.
  snap.road.cart_clock=3.
  snap.cash=23
  snap.pallet.tomato=0
  snap.pallet.corn=7
  expect(s.restore(snap),"recover a three-second boundary")
  s.tick(.001)
  s.tick(.001)
  expect(s.money==balance+94 and s.pallet.corn==2,"recover once without duplicate deposit")
  snap.road.cart_clock=3.1
  expect(not s.restore(snap),"reject genuine timer corruption")

func freight_sales():
 var s=Sim.new()
 s.money=100000
 s.earned=100000
 s.capacity=100
 var r=s.road
 r.buy(s,"deed")
 r.visit(s,1)
 var lot=r.current
 expect(not r.buy(s,"rail"),"requires a working farm before freight")
 for id in Cat.OPENING_CREW: expect(r.buy(s,id),"opening crew "+id)
 for i in range(64): lot.cut(i,s.capacity)
 lot.send(false,50)
 lot.sell(50)
 expect(r.buy(s,"manager") and r.buy(s,"rail"),"manager can open export line")
 lot.send(true,14)
 for j in range(7): lot.process_stock(lot.work_time())
 expect(lot.batches==7 and lot.freight==6 and lot.stock.parcel==1,"train cap and local overflow never overlap")
 lot.ship(18.)
 expect(r.buy(s,"rail") and absf(lot.rail_clock-16.)<.00001,"upgrade preserves fraction of journey")
 lot.exporting=false
 s=reload_book(s)
 lot=s.road.current
 expect(not lot.exporting and lot.freight==6 and lot.rail_limit()==14,"reopen in-transit local route")
 lot.ship(15.97)
 var till=lot.cash
 lot.ship(.03)
 expect(lot.cash==till+6*lot.rail_price() and lot.exported==6 and lot.sold==56,"premium paid exactly once")
 lot.ship(32.)
 expect(lot.cash==till+6*lot.rail_price() and lot.sold==56,"empty train never pays a second time")
 lot.exporting=true
 s.tick(.25)
 for i in range(900): s.tick(.25)
 expect(lot.exported>30 and lot.batches>lot.exported and lot.picked==lot.pack.harvest+lot.pallet.harvest+lot.hopper+lot.units()+lot.freight+lot.sold+lot.batches,"freight conserves goods across several cycles")
 var second=reload_book(s)
 var loaded=second.road.current
 var exports=loaded.exported
 var pending=loaded.freight
 second.offline(1000.)
 expect(loaded.exported>=exports+pending and not loaded.freight and loaded.earned+100000+second.road.dividends==second.money+second.road.spent+loaded.cash,"offline exports paid and balanced")
 var corrupt=second.snapshot()
 corrupt.road.farms[0].exported=loaded.sold+1
 expect(not second.restore(corrupt),"impossible lifetime export count rejected")

func pending_orders():
 for fps in [0,30,60]:
  var s=Sim.new()
  s.money=4000
  s.road.buy(s,"deed")
  s.road.visit(s,1)
  s.road.buy(s,"bank")
  var lot=s.road.current
  for i in range(10): lot.cut(i,s.capacity)
  lot.send(false,10)
  s.road.visit(s,0)
  var initial=s.money
  s=reload_book(s)
  if fps:
   for frame in range(30*fps): s.tick(1./fps)
  else: s.offline(30.)
  lot=s.road.farms[0]
  expect(s.road.pending.is_empty() and lot.sold==10 and s.money==initial+120,"ten unattended apples paid promptly at %d fps"%fps)
  expect(s.road.buy(s,"quality"),"research while away from orchard")
  s.road.visit(s,1)
  expect(s.money==initial+120-1200 and lot.price_raw()==13 and not lot.cash,"price increase cannot affect settled sales")

func businesses():
 var s=Sim.new()
 s.money=5000000
 s.earned=s.money
 var r=s.road
 r.buy(s,"deed")
 r.visit(s,1)
 expect(not r.buy(s,"outlet") and not r.can_outfit(),"town contracts and starting packages need progress")
 for k in Cat.OPENING_CREW: r.buy(s,k)
 for i in range(500): s.tick(.25)
 expect(r.buy(s,"manager") and r.shop_limit()==3,"a manager supplies three outlets")
 expect(r.fund(s,"outlet",273)==273 and r.outlets==0 and r.store_rate==0,"no store return before full payment")
 s=reload_book(s)
 r=s.road
 var rate=0
 var price=0
 for index in range(1,4):
  var offer=Cat.outlet(index)
  var balance=s.money
  expect(offer.price>price and r.buy(s,"outlet") and balance-s.money==offer.price-(273 if index==1 else 0),"hire merchant "+str(index))
  rate+=offer.rate
  price=offer.price
  expect(r.store_rate==rate and r.shares_at_home()==rate,"recurring revenue "+str(index))
 expect(not r.buy(s,"outlet") and r.outlets==3,"no unpaid permit")
 s=reload_book(s)
 r=s.road
 var before=r.dividends
 for frame in range(1800): s.tick(1./30.)
 expect(r.dividends-before==rate and r.minute_rate==r.store_rate+r.current.pay_per_minute(),"one minute of store income on active property")
 var broken=s.snapshot()
 broken.road.outlets=4
 expect(not s.restore(broken),"extra shop without permit rejected")
 if r.blocked(s,"deed")!="": r.buy_early(s,r.market_price())
 else: r.buy(s,"deed")
 expect(r.visit(s,2) and r.can_outfit(),"package offered at second farm")
 var due=r.outfit_cost()
 var cash=s.money
 expect(not r.outfit(s,due-1) and cash==s.money,"stale quote leaves wallet unchanged")
 expect(r.buy(s,"outfit") and s.money==cash-due and r.current.built()==5,"one purchase opens a staffed field at listed local prices")
 expect(not r.buy(s,"outfit") and r.current.levels.crew==2 and r.current.levels.bank==1,"package cannot be charged twice")
 var fresh=reload_book(s)
 expect(fresh.road.outlets==3 and fresh.road.current.built()==5,"shops and staff persist")
 for i in range(4,2000):
  var next=Cat.outlet(i)
  if next.price<=price:
   expect(false,"increasing merchant prices")
   break
  price=next.price
 expect(price>1000000,"growing store prices beyond early game")

func _init():
 migration()
 revenue()
 home()
 generator()
 deposits()
 freight_sales()
 pending_orders()
 businesses()
 print("ROAD_RESULT passed=",checks-failures," failed=",failures)
 quit(1 if failures else 0)
