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
 var data=JSON.parse_string(JSON.stringify(s.snapshot(),"",true,true))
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
 for i in range(600): s.tick(.1)
 expect(s.money-before==rate and road.dividends==rate,"one minute of managed output")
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
   expect(after.road.buy(after,id),"full ladder "+id+" tier "+str(level+1))
   if after.road.level(id)==level: break
   expect(after.road.price(id)>due or after.road.price(id)==0,"each tier costs more "+id)
 expect(last.built()==30,"thirty distinct local purchases per property")
 if last.sold<last.targets().sales:
  expect(not after.road.buy(after,"deed"),"cash cannot skip the last few sales")
  for i in range(180):
   after.tick(.25)
   if last.sold>=last.targets().sales: break
 expect(last.requirement().is_empty(),"well-developed opening farm unlocks the next deed")
 expect(after.road.buy(after,"deed") and after.road.visit(after,2),"new property beyond the first")
 expect(after.road.current.built()==0 and after.road.shares_at_home()>rate,"older farm retained and earns enhanced income")
 var again=reload_book(after)
 expect(again.road.active==2 and again.road.farms.size()==2 and again.road.farms[0].built()==30,"return to a saved network")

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
 var n=1
 for i in range(2500):
  var a=Cat.offer(n,0)
  var b=Cat.offer(n,1)
  seen[a.kind]=true
  if a!=Cat.offer(n,0) or b.kind==a.kind or a.price>=Cat.deed(n+1) or a.start_rows*a.cols<=48 or a.rows>22 or a.cols>16 or a.cols%2:
   expect(false,"generation limits "+str(n))
   return
  n+=1 if i<2000 else 2107
 expect(seen.size()==8 and n>1000000,"two offers per stop, stable maps and increasing prices after a million farms")

func _init():
 migration()
 revenue()
 home()
 generator()
 print("ROAD_RESULT passed=",checks-failures," failed=",failures)
 quit(1 if failures else 0)
