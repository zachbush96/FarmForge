extends RefCounted
# Only the simulation changes quantities. A visual flight reports an already
# committed transfer, so canceling it cannot duplicate cargo or currency.
const MAX_CAPACITY=100000
# Summing frame deltas can fall a fraction of a nanosecond short of a batch.
const CLOCK_EPSILON=1e-9
const PALLET_CAPACITY=48
const MARKET_CAPACITY=100
const GARDEN_CAPACITY=36
const GARDEN_GOODS=["tomato","carrot"]
const GARDEN_INTERVAL=1./3.
const MILL_CAPACITY=40
const FIRST_FIELD_SIZE=24
const GOODS=["corn","wheat","flour","carrot","tomato"]
const SALE_ORDER=["flour","tomato","carrot","wheat","corn"]
const PRICES={"capacity":25,"worker":45,"tractor":90,"region":120,"seller":65,"crew":50,"mill_speed":40,"irrigation":35,"greengrocer":125}
const UPGRADES={
 "crew":[PRICES.crew,90,140],
 "mill_speed":[PRICES.mill_speed,75,110],
 "irrigation":[PRICES.irrigation,65,95]
}
const SAVE_VERSION=3
const Road=preload("res://systems/road.gd")
var road=Road.new()
var old_pack=false
const SAVE_KEYS=[
 "money","cash","capacity","bag","market","worker_bag","pallet","mill",
 "worker","worker_job","tractor","region","unlocked","crops","sale_clock",
 "mill_clock","earned","seller","upgrades","funded",
 "greengrocer","garden_market","garden_cash","garden_clock"
]
var money:int=0
var cash:int=0
var capacity:int=12
var bag:Dictionary={}
var market:Dictionary={}
var worker_bag:Dictionary={}
var pallet:Dictionary={}
var mill:Dictionary={"wheat":0,"flour":0}
var worker:bool=false
var worker_job:String="market"
var tractor:bool=false
var seller:bool=false
var greengrocer:bool=false
var garden_market:Dictionary={"tomato":0,"carrot":0}
var garden_cash:int=0
var garden_clock:float=0.
var region:int=0
var unlocked:bool=false
var crops:Array=[]
var sale_clock:float=0
var mill_clock:float=0
var content:Dictionary
var earned:int=0
var upgrades:Dictionary={"crew":0,"mill_speed":0,"irrigation":0}
# A pad only holds installments for its current level. Completed entries are
# removed before the next price becomes available.
var funded:Dictionary={}
# Transient receipts from the last tick. At most one per product, even offline.
var sale_events:Array=[]
var garden_events:Array=[]
var sales_count:int=0
var sales_revenue:int=0

func _init():
 content=JSON.parse_string(FileAccess.get_file_as_string("res://data/content.json"))
 for inv in [bag,market,worker_bag,pallet]:
  for kind in GOODS: inv[kind]=0
 # Existing saves depend on the first 24 positions and their original order.
 for z in range(4):
  for x in range(6):
   crops.append({"x":float(x*2-6),"z":float(z*2-5),"type":"corn" if x<3 else "wheat","growth":1.0})
 for z in [-10,-12,-14,-16]:
  for x in range(-6,6,2):
   crops.append({"x":float(x),"z":float(z),"type":"carrot" if z>=-12 else "tomato","growth":1.0})

func total(inv:Dictionary)->int:
 var n:int=0
 for v in inv.values(): n+=int(v)
 return n

func crop_open(index:int)->bool:
 return index>=0 and index<crops.size() and (index<FIRST_FIELD_SIZE or unlocked)

func worker_capacity()->int:
 return 6+2*int(upgrades.crew)

func worker_speed()->float:
 return 3.0+0.75*int(upgrades.crew)

func mill_duration()->float:
 return float(content.recipes.flour.duration)-int(upgrades.mill_speed)

func growth_rate()->float:
 return [1.0,1.25,1.5,2.0][int(upgrades.irrigation)]

func sale_interval()->float:
 return 0.25 if seller else 0.5

func unit_price(kind:String)->int:
 var base=0
 if content.crops.has(kind): base=int(content.crops[kind].price)
 if content.recipes.has(kind): base=int(content.recipes[kind].price)
 return base+ceili(base*road.tools.quality*.08)

func garden_price(kind:String)->int:
 return unit_price(kind)+2 if kind in GARDEN_GOODS else 0

func fresh_count()->int:
 return bag.tomato+bag.carrot

# A route can request a smaller load, but cannot exceed a station's capacity.
func _limit(inv:Dictionary,requested:int)->int:
 if is_same(inv,bag): return mini(requested,capacity)
 if is_same(inv,worker_bag): return mini(requested,worker_capacity())
 if is_same(inv,market): return mini(requested,MARKET_CAPACITY)
 if is_same(inv,garden_market): return mini(requested,GARDEN_CAPACITY) if greengrocer else 0
 if is_same(inv,pallet): return mini(requested,PALLET_CAPACITY) if worker else 0
 if is_same(inv,mill): return mini(requested,MILL_CAPACITY)
 return requested

func transfer(src:Dictionary,dst:Dictionary,key:String,n:int,limit:int)->bool:
 if is_same(src,dst) or not dst.has(key): return false
 if n<=0 or int(src.get(key,0))<n or total(dst)+n>_limit(dst,limit): return false
 if is_same(dst,mill) and key=="flour" and mill.flour+n>20: return false
 src[key]=int(src[key])-n
 dst[key]=int(dst[key])+n
 return true

func transfer_up_to(src:Dictionary,dst:Dictionary,key:String,limit:int,maximum:int=MAX_CAPACITY)->int:
 var room:int=_limit(dst,limit)-total(dst)
 if is_same(dst,mill) and key=="flour": room=mini(room,20-int(mill.flour))
 var n:int=mini(maximum,mini(int(src.get(key,0)),room))
 return n if transfer(src,dst,key,n,limit) else 0

# One shared budget for both unloading and collecting on a mill visit.
func worker_transfer(station:String,maximum:int=MARKET_CAPACITY)->int:
 if not worker or maximum<=0: return 0
 var moved:int=0
 if station=="mill":
  moved=transfer_up_to(worker_bag,mill,"wheat",MILL_CAPACITY,maximum)
  moved+=transfer_up_to(mill,worker_bag,"flour",worker_capacity(),maximum-moved)
 elif station=="market":
  for key in GOODS:
   moved+=transfer_up_to(worker_bag,market,key,MARKET_CAPACITY,maximum-moved)
   if moved>=maximum: break
 return moved

func harvest(index:int,inv:Dictionary,limit:int)->bool:
 if not crop_open(index): return false
 var c:Dictionary=crops[index]
 if not inv.has(c.type) or c.growth<1 or total(inv)>=_limit(inv,limit): return false
 inv[c.type]=int(inv.get(c.type,0))+1
 c.growth=0.0
 return true

func level(kind:String)->int:
 match kind:
  "capacity": return maxi(0,floori((capacity-12)/8.0))
  "worker": return int(worker)
  "tractor": return int(tractor)
  "region": return int(unlocked)
  "seller": return int(seller)
  "greengrocer": return int(greengrocer)
 return int(upgrades.get(kind,0))

func max_level(kind:String)->int:
 if kind=="capacity": return floori((MAX_CAPACITY-12)/8.0)
 if UPGRADES.has(kind): return UPGRADES[kind].size()
 return 1 if PRICES.has(kind) else 0

func _blocked(kind:String)->String:
 if not PRICES.has(kind): return "Unknown purchase"
 if kind=="crew" and not worker: return "Hire the team first"
 if kind=="greengrocer" and not unlocked: return "Open the north garden first"
 if kind=="capacity":
  return "Pack capacity limit reached" if capacity+8>MAX_CAPACITY else ""
 if level(kind)>=max_level(kind):
  return "Fully upgraded" if UPGRADES.has(kind) else "Already owned"
 return ""

# Availability is independent of wallet size. Only the immediate menu action
# requires the entire outstanding balance.
func available(kind:String)->bool:
 return _blocked(kind).is_empty()

func price(kind:String)->int:
 if not available(kind): return 0
 if kind=="capacity" and not old_pack:
  var extra=maxi(0,level(kind)-2)
  return 25+35*extra+2*extra*mini(45,extra)
 if UPGRADES.has(kind): return int(UPGRADES[kind][level(kind)])
 return int(PRICES[kind])

func remaining(kind:String)->int:
 return price(kind)-int(funded.get(kind,0))

func buy_reason(kind:String)->String:
 var reason=_blocked(kind)
 if not reason.is_empty(): return reason
 var shortfall=remaining(kind)-money
 return "Need $%d more"%shortfall if shortfall>0 else ""

func buy(kind:String)->bool:
 if not buy_reason(kind).is_empty(): return false
 return fund(kind,remaining(kind))>0

func fund(kind:String,maximum:int)->int:
 if maximum<=0 or money<=0: return 0
 var due=remaining(kind)
 if due<=0: return 0
 var paid=mini(maximum,mini(money,due))
 money-=paid
 if paid<due:
  funded[kind]=int(funded.get(kind,0))+paid
  return paid
 funded.erase(kind)
 # Preserve progress through the current sale or recipe, never award an
 # immediate extra batch just because the new level runs faster.
 match kind:
  "capacity":
   capacity+=8
   old_pack=false
  "worker": worker=true
  "tractor": tractor=true
  "region": unlocked=true
  "greengrocer": greengrocer=true
  "seller":
   var old_interval=sale_interval()
   seller=true
   sale_clock*=sale_interval()/old_interval
  "mill_speed":
   var old_duration=mill_duration()
   upgrades[kind]+=1
   mill_clock*=mill_duration()/old_duration
  "crew","irrigation": upgrades[kind]+=1
 return paid

func collect(maximum:int=9223372036854775807,garden:bool=false)->int:
 var n:int=mini(garden_cash if garden else cash,maxi(0,maximum))
 money+=n
 earned+=n
 if garden: garden_cash-=n
 else: cash-=n
 return n

func _clear_sales():
 sale_events.clear()
 garden_events.clear()
 sales_count=0
 sales_revenue=0

func sell_stock(inv:Dictionary,events:Array,order:Array,demand:float,garden:bool)->int:
 var proceeds=0
 for key in order:
  if demand<1: break
  var n:int=int(minf(demand,float(inv.get(key,0))))
  if n<=0: continue
  var revenue=n*(garden_price(key) if garden else unit_price(key))
  inv[key]-=n
  proceeds+=revenue
  sales_count+=n
  sales_revenue+=revenue
  events.append({"kind":key,"units":n,"revenue":revenue})
  demand-=n
 return proceeds

func tick(dt:float,away:bool=false):
 _clear_sales()
 if not is_finite(dt) or dt<=0: return
 var growth_seconds=dt*growth_rate()
 for c in crops:
  if c.growth<1:
   c.growth+=growth_seconds/float(content.crops[c.type].regrow)
   if c.growth>=1.0-CLOCK_EPSILON: c.growth=1.0
 var interval=sale_interval()
 var demand:float=floor((sale_clock+dt+CLOCK_EPSILON)/interval)
 sale_clock=maxf(0.0,sale_clock+dt-demand*interval)
 cash+=sell_stock(market,sale_events,SALE_ORDER,demand,false)
 if greengrocer:
  var orders:float=floor((garden_clock+dt+CLOCK_EPSILON)/GARDEN_INTERVAL)
  garden_clock=maxf(0.,garden_clock+dt-orders*GARDEN_INTERVAL)
  garden_cash+=sell_stock(garden_market,garden_events,GARDEN_GOODS,orders,true)
 produce("flour",dt)
 road.advance(self,dt,away)

func produce(recipe_id:String,dt:float):
 if not content.recipes.has(recipe_id) or not is_finite(dt) or dt<=0: return
 var recipe:Dictionary=content.recipes[recipe_id]
 var duration:float=mill_duration() if recipe_id=="flour" else float(recipe.duration)
 var batches:float=floor((mill_clock+dt+CLOCK_EPSILON)/duration)
 var possible:int=MILL_CAPACITY
 for key in recipe.inputs:
  possible=mini(possible,int(mill.get(key,0))/int(recipe.inputs[key]))
 for key in recipe.outputs:
  possible=mini(possible,maxi(0,20-int(mill.get(key,0)))/int(recipe.outputs[key]))
 if possible<=0:
  mill_clock=0
  return
 var n:int=int(minf(batches,possible))
 for key in recipe.inputs: mill[key]-=n*int(recipe.inputs[key])
 for key in recipe.outputs: mill[key]=int(mill.get(key,0))+n*int(recipe.outputs[key])
 mill_clock=maxf(0.0,mill_clock+dt-batches*duration) if n<possible else 0.0

func offline(elapsed_seconds:float)->Dictionary:
 var elapsed=maxf(0,elapsed_seconds) if is_finite(elapsed_seconds) else 0.0
 var before_wheat:int=mill.wheat
 var before_flour:int=mill.flour
 var before_income=road.dividends
 tick(elapsed,true)
 return {
  "elapsed":elapsed,"revenue":sales_revenue,"sold":sales_count,
  "wheat_consumed":before_wheat-int(mill.wheat),"flour_produced":int(mill.flour)-before_flour,
  "manager_income":road.dividends-before_income,
  "limitation":"Pickers rest. Managers pay for up to eight hours away. Stock, growth and the mill continue."
 }

func snapshot()->Dictionary:
 var result={"version":SAVE_VERSION,"saved_at":Time.get_unix_time_from_system(),"road":road.snapshot(),"old_pack":old_pack}
 for key in SAVE_KEYS:
  var value=get(key)
  result[key]=value.duplicate(true) if value is Dictionary or value is Array else value
 return result

func _nonnegative(value)->bool:
 return (value is int or value is float) and is_finite(float(value)) and value>=0

func valid_count(value)->bool:
 return _nonnegative(value) and float(value)==floor(float(value)) and value<=9007199254740991

func _read_inventory(inv,into:Dictionary,keys:Array,limit:int)->bool:
 if not inv is Dictionary or inv.size()!=keys.size(): return false
 for key in keys:
  if not valid_count(inv.get(key)): return false
  into[key]=int(inv[key])
 return total(into)<=limit

# Parse into a fresh simulation. Missing v1 fields thus receive clean defaults
# even when restoring a different slot over a fully upgraded farm.
func _read_save(s:Dictionary)->bool:
 if not valid_count(s.get("version")) or int(s.version) not in [1,2,SAVE_VERSION]: return false
 var legacy:bool=s.version==1
 if s.has("saved_at") and not _nonnegative(s.saved_at): return false
 for key in ["money","cash","capacity","region","earned"]:
  if not valid_count(s.get(key)): return false
  set(key,int(s[key]))
 if capacity<1 or capacity>MAX_CAPACITY or region>1: return false
 var job=s.get("worker_job","market")
 if not job is String or job not in ["market","corn","mill","pallet"]: return false
 if job=="pallet" and legacy: return false
 worker_job=job
 for key in ["worker","tractor","unlocked"]:
  if not s.get(key) is bool: return false
  set(key,s[key])
 if region==1 and not unlocked: return false
 for key in ["sale_clock","mill_clock"]:
  if not _nonnegative(s.get(key)): return false
  set(key,float(s[key]))
 if legacy:
  # An old till took one second per sale. Preserve the fraction in progress.
  sale_clock*=sale_interval()
 if not legacy:
  if not s.get("seller") is bool: return false
  seller=s.seller
  # Early v2 fixtures had only one checkout. Never recover an incomplete
  # second checkout by silently throwing away its outstanding receipts.
  if s.version>=3 or s.has("greengrocer") or s.has("garden_market") or s.has("garden_clock") or s.has("garden_cash"):
   if not s.get("greengrocer") is bool: return false
   greengrocer=s.greengrocer
   if greengrocer and not unlocked: return false
   if not _read_inventory(s.get("garden_market"),garden_market,GARDEN_GOODS,GARDEN_CAPACITY if greengrocer else 0): return false
   if not valid_count(s.get("garden_cash")) or not _nonnegative(s.get("garden_clock")): return false
   garden_cash=int(s.garden_cash)
   garden_clock=float(s.garden_clock)
   if not greengrocer and (garden_cash>0 or garden_clock>0): return false
  if not s.get("upgrades") is Dictionary or s.upgrades.size()!=UPGRADES.size(): return false
  for kind in UPGRADES:
   var tier=s.upgrades.get(kind)
   if not valid_count(tier) or tier>max_level(kind): return false
   upgrades[kind]=int(tier)
  if upgrades.crew>0 and not worker: return false
  if not s.get("funded") is Dictionary: return false
  if s.version==2: old_pack=s.funded.has("capacity")
  else:
   if not s.get("old_pack") is bool: return false
   old_pack=s.old_pack
   if old_pack and not s.funded.has("capacity"): return false
  for kind in s.funded:
   if not kind is String or not available(kind): return false
   var paid=s.funded[kind]
   if not valid_count(paid) or paid<=0 or paid>=price(kind): return false
   funded[kind]=int(paid)
  if not _read_inventory(s.get("pallet"),pallet,GOODS,PALLET_CAPACITY if worker else 0): return false
 var resources:Array=["corn","wheat","flour"] if legacy else GOODS
 if not _read_inventory(s.get("bag"),bag,resources,capacity): return false
 if not _read_inventory(s.get("market"),market,resources,MARKET_CAPACITY): return false
 if not _read_inventory(s.get("worker_bag"),worker_bag,resources,worker_capacity()): return false
 if not _read_inventory(s.get("mill"),mill,["wheat","flour"],MILL_CAPACITY) or mill.flour>20: return false
 if not unlocked:
  for inv in [bag,market,worker_bag,pallet]:
   if inv.carrot>0 or inv.tomato>0: return false
 var expected=FIRST_FIELD_SIZE if legacy else crops.size()
 if not s.get("crops") is Array or s.crops.size()!=expected: return false
 for i in range(expected):
  var c=s.crops[i]
  if not c is Dictionary or not c.get("type") is String or c.type!=crops[i].type: return false
  for axis in ["x","z"]:
   if not (c.get(axis) is int or c.get(axis) is float) or c[axis]!=crops[i][axis]: return false
  if not _nonnegative(c.get("growth")) or c.growth>1: return false
  crops[i].growth=float(c.growth)
 if s.version>=3:
  if not s.get("road") is Dictionary or not road.read(self,s.road): return false
 return true

func restore(s:Dictionary)->bool:
 var candidate=get_script().new()
 if not candidate._read_save(s): return false
 for key in SAVE_KEYS: set(key,candidate.get(key))
 road=candidate.road
 old_pack=candidate.old_pack
 _clear_sales()
 return true
