extends RefCounted
# Ownership, trips, investments and shared services. No node references.
const Catalog=preload("res://systems/farm_catalog.gd")
const Property=preload("res://systems/property.gd")
const SHIFT=8.*3600.
const EPS=.000000001
var farms:Array=[]
var pending={}
var active=0
var current=null
var tools=Catalog.fresh_levels(Catalog.TOOLS)
var paid={}
var fork=0
var elapsed=0.
var minute_rate=0
var share_fraction=0.
var dividends=0
var bank_clock=0.
var cart_clock=0.
var events:Array=[]
var spent=0
var managers=0
var outlets=0
var store_rate=0

func shop_limit()->int: return managers*Catalog.PERMITS
func can_outfit()->bool:
 return current!=null and farms.size()>=2 and current.built()==0 and current.paid.is_empty()

func outfit_cost()->int:
 if not can_outfit(): return 0
 var tiers=Catalog.fresh_levels(Catalog.LOCAL)
 var total=0
 for id in Catalog.OPENING_CREW:
  total+=Catalog.local_price(current.spec,id,tiers[id])
  tiers[id]+=1
 return total

func outfit(s,quote:int)->int:
 var amount=outfit_cost()
 if amount<=0 or amount>quote or s.money<amount: return 0
 s.money-=amount
 spent+=amount
 for id in Catalog.OPENING_CREW: current.upgrade(id)
 current.ensure_hands()
 return amount

func level(id:String)->int:
 if id=="deed": return farms.size()
 if id=="outlet": return outlets
 if id=="outfit": return 0 if can_outfit() else 1
 if id in tools: return tools[id]
 return current.levels.get(id,0) if current else 0

func plan(which:int=-1)->Dictionary:
 return Catalog.offer(farms.size()+1,which if which>=0 else fork)

func choose(which:int)->bool:
 if which not in [0,1] or paid.has("deed"): return false
 fork=which
 return true

func shares_at_home()->int:
 return minute_rate-(current.pay_per_minute() if current else 0)

func assigned(id:String)->Dictionary:
 return current.paid if current and id in Catalog.LOCAL else paid

func price(id:String)->int:
 if id=="deed": return Catalog.deed(farms.size()+1)
 if id=="outlet": return Catalog.outlet(outlets+1).price
 if id=="outfit": return outfit_cost()
 if id in tools:
  var costs=Catalog.HOME[id]
  return costs[tools[id]] if tools[id]<costs.size() else 0
 return current.price(id) if current else 0

func remaining(id:String)->int: return price(id)-int(assigned(id).get(id,0))

func blocked(s,id:String)->String:
 if id=="deed": return "" if farms.is_empty() else farms.back().requirement()
 if id=="outlet": return "" if outlets<shop_limit() else "Hire another farm manager"
 if id=="outfit": return "" if can_outfit() else "Needs an empty farm"
 if id in tools:
  if not price(id): return "Fully upgraded"
  if id=="express" and not s.worker: return "Hire the home team first"
  return ""
 return current.dependencies(id) if current else "Visit a new farm first"

func benefit(id:String)->String:
 var n=level(id)+1
 match id:
  "home_bank": return "Collect both home tills every 3s"
  "express": return "Route %d crops every 3s from home"%[n*5]
  "boots": return "Walk %.0f%% faster on every farm"%(n*12.)
  "reach": return "Harvest within %.1f m on foot"%(1.35+n*.27)
  "belt": return "Unload %.0f%% faster at every stand"%(n*35.)
  "quality": return "+%d%% crop prices across all farms"%(n*8)
  "deed":
   var site=plan()
   return "%s  •  %d plots"%[site.name,site.cols*site.start_rows]
 return current.benefit(id) if current else ""

# The player selects a fork before paying. No switch or tier can silently
# redirect a partially funded purchase.
func fund(s,id:String,maximum:int)->int:
 if maximum<=0 or s.money<=0 or not blocked(s,id).is_empty(): return 0
 if id=="outfit": return outfit(s,maximum)
 var due=remaining(id)
 if due<=0: return 0
 var amount=mini(maximum,mini(due,s.money))
 var account=assigned(id)
 s.money-=amount
 spent+=amount
 if amount<due:
  account[id]=int(account.get(id,0))+amount
  return amount
 account.erase(id)
 if id=="deed":
  var lot=Property.new(farms.size()+1,fork)
  lot.research=tools.quality
  lot.last_seen=elapsed
  farms.append(lot)
  fork=0
 elif id=="outlet":
  outlets+=1
  var offer=Catalog.outlet(outlets)
  minute_rate+=offer.rate
  store_rate+=offer.rate
 elif id in tools:
  tools[id]+=1
  if id=="quality":
   for lot in farms: lot.research=tools.quality
 else:
  var before=current.pay_per_minute()
  current.upgrade(id)
  if id=="manager": managers+=1
  minute_rate+=current.pay_per_minute()-before
 return amount

func buy(s,id:String)->bool:
 var due=remaining(id)
 return due>0 and s.money>=due and fund(s,id,due)==due

func market_price()->int:
 var premium=0 if farms.is_empty() else farms.back().premium()
 return remaining("deed")+premium

func buy_early(s,quoted:int)->bool:
 if farms.is_empty() or paid.has("deed") or farms.back().requirement().is_empty(): return false
 var total=market_price()
 # The displayed quote can fall while an order is filled or the crew sells.
 if total>quoted or s.money<total: return false
 s.money-=total
 spent+=total
 var lot=Property.new(farms.size()+1,fork)
 lot.research=tools.quality
 lot.last_seen=elapsed
 farms.append(lot)
 fork=0
 return true

func visit(s,number:int)->bool:
 if number<0 or number>farms.size() or number==active: return false
 if current:
  current.last_seen=elapsed
  current.hands.clear()
  current.reserved.clear()
  current.events.clear()
  if current.has_work(): pending[active]=current
 active=number
 current=farms[number-1] if number>0 else null
 if current:
  pending.erase(number)
  current.rest(s,elapsed-current.last_seen)
  current.last_seen=elapsed
  current.wake()
 events.clear()
 return true

func _dividend(s,seconds:float,away:bool):
 var rate=minute_rate if away else shares_at_home()
 if rate<=0: return
 # Only a manager's unattended shift is limited. Actual stored stock
 # and crop timers always advance over the full absence.
 var value=share_fraction+rate*(minf(SHIFT,seconds) if away else seconds)/60.
 var deposit=floori(value+.00000001)
 share_fraction=maxf(0.,value-deposit)
 if deposit>0:
  s.money+=deposit
  s.earned+=deposit
  dividends+=deposit

func _express(s):
 if s.worker_job=="pallet": return
 var left=tools.express*5
 for kind in ["tomato","carrot","flour","wheat","corn"]:
  if kind=="wheat" and s.worker_job=="mill": continue
  if left<=0: break
  var north=s.greengrocer and kind in s.GARDEN_GOODS
  if north:
   var n=s.transfer_up_to(s.pallet,s.garden_market,kind,s.GARDEN_CAPACITY,left)
   if n:
    events.append({"id":"cart","kind":kind,"garden":true,"amount":n})
    left-=n
  var normal=s.transfer_up_to(s.pallet,s.market,kind,s.MARKET_CAPACITY,left)
  if normal:
   events.append({"id":"cart","kind":kind,"garden":false,"amount":normal})
   left-=normal

func advance(s,dt:float,away:bool=false):
 events.clear()
 if active==0 and farms.is_empty() and not tools.express and not tools.home_bank: return
 elapsed+=dt
 _dividend(s,dt,away)
 # Empty fields cost nothing per frame. Only prior farms that still have
 # actual inventory, freight or a pending deposit keep running their clocks.
 if not pending.is_empty():
  for index in pending.keys():
   var lot=pending[index]
   lot.rest(s,elapsed-lot.last_seen)
   lot.last_seen=elapsed
   if not lot.has_work(): pending.erase(index)
 if tools.home_bank:
  bank_clock+=dt
  if bank_clock+EPS>=3.:
   bank_clock=maxf(0.,fmod(bank_clock+EPS,3.)-EPS)
   for garden in [false,true]:
    var value=s.collect(9223372036854775807,garden)
    if value and not away: events.append({"id":"bank","amount":value,"garden":garden})
 if tools.express and s.worker and not away:
  cart_clock+=dt
  if cart_clock+EPS>=3.:
   cart_clock=maxf(0.,fmod(cart_clock+EPS,3.)-EPS)
   _express(s)
 if current:
  current.events.clear()
  if away or dt>1.: current.rest(s,dt)
  else: current.tick(s,dt)
  current.last_seen=elapsed

func snapshot()->Dictionary:
 var records=[]
 for lot in farms: records.append(lot.snapshot())
 return {"generation":1,"active":active,"farms":records,"tools":tools.duplicate(),"paid":paid.duplicate(),
  "fork":fork,"elapsed":elapsed,"share_fraction":share_fraction,"dividends":dividends,
  "bank_clock":bank_clock,"cart_clock":cart_clock,"spent":spent,"outlets":outlets}

func read(s,d:Dictionary)->bool:
 if not s.valid_count(d.get("generation")) or d.generation!=1: return false
 var list=d.get("farms")
 if not list is Array or not s.valid_count(d.get("active")) or d.active>list.size(): return false
 if not d.get("tools") is Dictionary or d.tools.size()!=tools.size(): return false
 for key in tools:
  var tier=d.tools.get(key)
  if not s.valid_count(tier) or tier>Catalog.HOME[key].size(): return false
  tools[key]=int(tier)
 if tools.express and not s.worker: return false
 for key in ["dividends","spent","fork","active","outlets"]:
  if not s.valid_count(d.get(key)): return false
  set(key,int(d[key]))
 if fork>1: return false
 for key in ["elapsed","share_fraction","bank_clock","cart_clock"]:
  if not s._nonnegative(d.get(key)): return false
  set(key,float(d[key]))
 # JSON can round an unfinished three-second interval to exactly three.
 # Leave it due for the next tick to avoid skipping the last transaction.
 if share_fraction>=1. or bank_clock>3. or cart_clock>3.: return false
 for entry in list:
  if not entry is Dictionary or not s.valid_count(entry.get("fork")) or entry.fork>1: return false
  var lot=Property.new(farms.size()+1,int(entry.fork))
  if not lot.read(s,entry,elapsed): return false
  lot.research=tools.quality
  minute_rate+=lot.pay_per_minute()
  managers+=lot.levels.manager
  farms.append(lot)
  if lot.spec.number!=active and lot.has_work(): pending[lot.spec.number]=lot
 if outlets>shop_limit(): return false
 for i in range(outlets): store_rate+=Catalog.outlet(i+1).rate
 minute_rate+=store_rate
 if active:
  current=farms[active-1]
  current.wake()
 if not d.get("paid") is Dictionary: return false
 for key in d.paid:
  if key not in ["deed","outlet"] and key not in tools: return false
  var value=d.paid[key]
  if not blocked(s,key).is_empty() or not s.valid_count(value) or value<=0 or value>=price(key): return false
  paid[key]=int(value)
 return true
