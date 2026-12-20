extends RefCounted
# Sole authority for quantities. All mutations use checked methods.
const MAX_CAPACITY=100000
const PRICES={"capacity":25,"worker":45,"tractor":90,"region":120}
var money:int = 0
var cash:int = 0
var capacity:int = 12
var bag:Dictionary = {"corn":0,"wheat":0,"flour":0}
var market:Dictionary = {"corn":0,"wheat":0,"flour":0}
var worker_bag:Dictionary = {"corn":0,"wheat":0,"flour":0}
var mill:Dictionary = {"wheat":0,"flour":0}
var worker:bool = false
var worker_job:String = "market"
var tractor:bool = false
var region:int = 0
var unlocked:bool = false
var crops:Array = []
var sale_clock:float = 0
var mill_clock:float = 0
var content:Dictionary
var earned:int = 0
func _init():
 content = JSON.parse_string(FileAccess.get_file_as_string("res://data/content.json"))
 for z in range(4):
  for x in range(6):
   crops.append({"x":float(x*2-6),"z":float(z*2-5),"type":"corn" if x<3 else "wheat","growth":1.0})
func total(inv:Dictionary)->int:
 var n:int=0
 for v in inv.values(): n+=int(v)
 return n
func transfer(src:Dictionary,dst:Dictionary,key:String,n:int,limit:int)->bool:
 if is_same(src,dst) or not dst.has(key): return false
 if n<=0 or int(src.get(key,0))<n or total(dst)+n>limit: return false
 src[key]=int(src.get(key,0))-n
 dst[key]=int(dst.get(key,0))+n
 return true
func transfer_up_to(src:Dictionary,dst:Dictionary,key:String,limit:int)->int:
 var n:int=mini(int(src.get(key,0)),maxi(0,limit-total(dst)))
 return n if transfer(src,dst,key,n,limit) else 0
# Return units moved in both directions, for transaction feedback.
func worker_transfer(station:String)->int:
 if not worker: return 0
 var moved:int=0
 if station=="mill":
  moved=transfer_up_to(worker_bag,mill,"wheat",40)
  moved+=transfer_up_to(mill,worker_bag,"flour",6)
 elif station=="market":
  for key in ["corn","wheat","flour"]:
   moved+=transfer_up_to(worker_bag,market,key,100)
 return moved
func harvest(index:int,inv:Dictionary,limit:int)->bool:
 if index<0 or index>=crops.size(): return false
 var c:Dictionary=crops[index]
 if not inv.has(c.type) or c.growth<1 or total(inv)>=limit: return false
 inv[c.type]=int(inv.get(c.type,0))+1
 c.growth=0.0
 return true
func buy_reason(kind:String)->String:
 if not PRICES.has(kind): return "Unknown purchase"
 if kind=="capacity" and capacity+8>MAX_CAPACITY: return "Pack capacity limit reached"
 if (kind=="worker" and worker) or (kind=="tractor" and tractor) or (kind=="region" and unlocked): return "Already owned"
 if money<int(PRICES[kind]): return "Need $%d more"%(int(PRICES[kind])-money)
 return ""
func buy(kind:String)->bool:
 if not buy_reason(kind).is_empty(): return false
 money-=int(PRICES[kind])
 match kind:
  "capacity": capacity+=8
  "worker": worker=true
  "tractor": tractor=true
  "region": unlocked=true
 return true
func collect()->int:
 var n:int=cash
 money+=n
 earned+=n
 cash=0
 return n
func tick(dt:float):
 if not is_finite(dt) or dt<=0: return
 for c in crops: c.growth=minf(1.0,c.growth+dt/float(content.crops[c.type].regrow))
 # Demand is one unit per second, bounded by actual stock. Work is O(resources).
 var demand:float=floor(sale_clock+dt)
 sale_clock=fmod(sale_clock+dt,1.0)
 for key in ["flour","wheat","corn"]:
  var n:int=int(minf(demand,float(market[key])))
  market[key]-=n
  cash+=n*(int(content.recipes.flour.price) if key=="flour" else int(content.crops[key].price))
  demand-=n
 produce("flour",dt)
func produce(recipe_id:String,dt:float):
 var recipe:Dictionary=content.recipes[recipe_id]
 var duration:float=recipe.duration
 var batches:float=floor((mill_clock+dt)/duration)
 var possible:int=1000000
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
 mill_clock=fmod(mill_clock+dt,duration) if n<possible else 0.0
func offline(elapsed_seconds:float)->Dictionary:
 var before_cash:int=cash
 var before_wheat:int=mill.wheat
 var before_flour:int=mill.flour
 var before_stock:int=total(market)
 tick(maxf(0,elapsed_seconds))
 return {"elapsed":maxf(0,elapsed_seconds),"revenue":cash-before_cash,"sold":before_stock-total(market),"wheat_consumed":before_wheat-int(mill.wheat),"flour_produced":int(mill.flour)-before_flour,"limitation":"Workers pause offline; stored stock, crop growth and mill inputs are simulated."}
func snapshot()->Dictionary:
 return {"version":1,"money":money,"cash":cash,"capacity":capacity,"bag":bag.duplicate(),"market":market.duplicate(),"worker_bag":worker_bag.duplicate(),"mill":mill.duplicate(),"worker":worker,"worker_job":worker_job,"tractor":tractor,"region":region,"unlocked":unlocked,"crops":crops.duplicate(true),"sale_clock":sale_clock,"mill_clock":mill_clock,"earned":earned,"saved_at":Time.get_unix_time_from_system()}
func valid_count(value)->bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value)==floor(float(value)) and value>=0 and value<=1000000000000
func restore(s:Dictionary)->bool:
 if not valid_count(s.get("version")) or s.version!=1: return false
 if s.has("saved_at"):
  var stamp=s.saved_at
  if not (stamp is int or stamp is float) or not is_finite(float(stamp)) or stamp<0: return false
 for key in ["money","cash","capacity","region","earned"]:
  if not s.has(key) or not valid_count(s[key]): return false
 if s.capacity<1 or s.capacity>MAX_CAPACITY or s.region>1: return false
 var job=s.get("worker_job","market")
 if not job is String or job not in ["market","corn","mill"]: return false
 for key in ["worker","tractor","unlocked"]:
  if not s.get(key) is bool: return false
 for key in ["sale_clock","mill_clock"]:
  if not (s.get(key) is float or s.get(key) is int) or not is_finite(float(s[key])) or s[key]<0: return false
 for key in ["bag","market","worker_bag","mill"]:
  if not s.get(key) is Dictionary: return false
  var expected:Array=["wheat","flour"] if key=="mill" else ["corn","wheat","flour"]
  if s[key].size()!=expected.size(): return false
  for resource in expected:
   if not s[key].has(resource) or not valid_count(s[key][resource]): return false
 if total(s.bag)>s.capacity or total(s.market)>100 or total(s.worker_bag)>6 or total(s.mill)>40: return false
 if s.mill.flour>20 or (s.region==1 and not s.unlocked): return false
 if not s.get("crops") is Array or s.crops.size()!=crops.size(): return false
 for i in range(crops.size()):
  var c=s.crops[i]
  if not c is Dictionary or not c.get("type") is String or c.type!=crops[i].type: return false
  for axis in ["x","z"]:
   if not (c.get(axis) is int or c.get(axis) is float) or c[axis]!=crops[i][axis]: return false
  if not (c.get("growth") is float or c.get("growth") is int) or not is_finite(float(c.growth)) or c.growth<0 or c.growth>1: return false
 worker_job=job
 for key in ["money","cash","capacity","bag","market","worker_bag","mill","worker","tractor","region","unlocked","crops","sale_clock","mill_clock","earned"]:
  var value=s[key]
  set(key,value.duplicate(true) if value is Dictionary or value is Array else value)
 return true
