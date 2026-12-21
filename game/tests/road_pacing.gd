extends SceneTree
# Adjustable production benchmark. A $4,000 test wallet models an existing
# player. The route uses simulated walking, production time and checkout rates.
# It does not measure human discovery, rendering or menu hesitation.
const Sim=preload("res://systems/simulation.gd")
const Cat=preload("res://systems/farm_catalog.gd")
const PLAN=["crew","haul","bank","press","crew","shop","water","land","manager","haul","crew","press","rail","crew","shop","land","water","press","crew","rail","shop","haul","water","land","crew","press","shop","crew","water","press","rail","shop","crew"]
var s=Sim.new()
var seconds=14400
var automatic=false
var complete=false
var early=false
var shops=false
var dt=.25
var clock=0.
var step=0
var spent=0
var visits=0
var longest=0.
var last_purchase=0.
var first_valley=0
var purchases=0
var gaps=[]
var saves=0
var next_try=0.
var raw_units=0
var trade=0
var orders=0
var pos=Vector3.ZERO
var desk=Vector3(-5,0,3.45)
var trips=[]
var sales_value=0
var prev=0
var reserve=0

func demand(ok:bool,label:String)->bool:
 if ok: return true
 push_error("PACE_FAIL "+label+" at "+str(clock))
 quit(1)
 return false

func fork(i:int)->int: return (i/3)%2

func record(id:String,value:int):
 spent+=value
 var gap=clock-last_purchase
 gaps.append(gap)
 longest=maxf(longest,gap)
 last_purchase=clock
 purchases+=1
 next_try=clock+3.

func journey()->bool:
 var road=s.road
 if road.current:
  trade+=road.current.sold
  raw_units+=road.current.picked
  orders+=road.current.contracts
 var amount=road.market_price()
 road.choose(fork(road.farms.size()+1))
 var ok=road.buy(s,"deed") if amount==road.price("deed") else road.buy_early(s,amount)
 if not demand(ok,"deed purchase"): return false
 record("deed",amount)
 visits+=1
 if visits==2: first_valley=int(clock)
 if not demand(road.visit(s,visits),"trip"): return false
 trips.append(int(clock))
 pos=Vector3(0,0,1.)
 step=0
 prev=s.earned
 reserve=Cat.base(visits+1)*(105 if automatic else 64)
 return true

func invest()->bool:
 var r=s.road
 var lot=r.current
 var target=PLAN.size() if complete else mini(24,12+visits)
 if shops and step>=target and r.outlets<r.shop_limit():
  var cost=r.remaining("outlet")
  if s.money>=cost:
   if not demand(r.buy(s,"outlet"),"merchant"): return false
   record("outlet",cost)
  return true
 if step>=target and (early or lot.requirement().is_empty()) and s.money>=r.market_price()+reserve:
  return journey()
 if step>=target: return true
 var key=PLAN[step]
 if key=="manager" and lot.sold<50: return true
 if r.blocked(s,key)!="":
  return demand(false,"unexpected gate "+key+" "+r.blocked(s,key))
 var amount=r.price(key)
 if s.money<amount: return true
 if not demand(r.buy(s,key),"upgrade "+key): return false
 record(key,amount)
 step+=1
 return true

func player():
 var lot=s.road.current
 if automatic: return
 var target=desk
 var walking_to_crops=false
 if lot.pack.harvest>0 and (lot.pack.harvest>=s.capacity or pos.distance_to(desk)<2.):
  target=desk
 elif not lot.levels.bank and lot.cash>=lot.price_raw()*15:
  target=Vector3(-1.75,0,3.45)
 elif lot.pack.harvest<s.capacity:
  var best=INF
  var index=-1
  for i in range(lot.open_count()):
   if lot.growth[i]<1. or i in lot.reserved: continue
   var d=pos.distance_squared_to(lot.position(i))
   if d<best:
    best=d
    index=i
  if index>=0:
   target=lot.position(index)
   walking_to_crops=true
 pos=pos.move_toward(target,dt*5.)
 if walking_to_crops:
  for i in range(lot.open_count()):
   if lot.growth[i]>=1. and pos.distance_squared_to(lot.position(i))<1.35*1.35: lot.cut(i,s.capacity)
 elif pos.distance_to(target)<1.:
  if target==desk: lot.send(false,3)
  else: lot.collect(s,9999999999)

func audit()->bool:
 var totals=0
 var tills=0
 for lot in s.road.farms:
  if not demand(lot.picked==lot.pack.harvest+lot.pallet.harvest+lot.hopper+lot.units()+lot.freight+lot.sold+lot.batches,"inventory"): return false
  if not demand(lot.pack.harvest<=s.capacity and lot.units()<=128 and lot.pallet.harvest<=lot.pallet_limit(),"capacity"): return false
  totals+=lot.earned
  tills+=lot.cash
 if not demand(4000+totals+s.road.dividends==s.earned+tills and s.earned==s.money+spent and spent==s.road.spent,"currency"): return false
 return true

func _init():
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--seconds="): seconds=clampi(a.trim_prefix("--seconds=").to_int(),120,86400)
  if a=="--automatic": automatic=true
  if a=="--complete": complete=true
  if a=="--early": early=true
  if a=="--shops": shops=true
 s.money=4000
 s.earned=4000
 s.capacity=28
 if not journey(): return
 for i in range(1,ceili(seconds/dt)+1):
  clock=i*dt
  s.tick(dt)
  if clock>=next_try and i%4==0:
   if not invest(): return
  player()
  if i%240==0:
   if not audit(): return
   if i%1200==0:
    var copy=Sim.new()
    if not demand(copy.restore(JSON.parse_string(JSON.stringify(s.snapshot()))),"save reload"): return
    s=copy
    saves+=1
   if i%3600==0 or i<1200:
    print("PACE_POINT min=",clock/60.," farm=",s.road.active," orders=",orders+s.road.current.contracts," purchases=",purchases," cash=",s.money," max_gap=",longest)
 if not audit(): return
 gaps.sort()
 var current=s.road.current
 print("PACE_NETWORK merchants=",s.road.outlets," managed=",s.road.managers," income_per_minute=",s.road.shares_at_home())
 print("PACE_RESULT automatic=",automatic," complete=",complete," min=",seconds/60.," properties=",visits," first_move=",first_valley," purchases=",purchases," orders=",orders+current.contracts," sales=",trade+current.sold," harvests=",raw_units+current.picked," earned=",s.earned-4000," manager=",s.road.dividends," spent=",spent," cash=",s.money," median_s=",gaps[gaps.size()/2]," p95_s=",gaps[floori(gaps.size()*.95)]," max_gap=",longest," final_gap=",clock-last_purchase," reloads=",saves," bytes=",JSON.stringify(s.snapshot()).length()," trip_s=",trips.slice(0,22)," waiting=",current.requirement())
 quit(0)
