extends RefCounted
# Sole authority for quantities. All mutations use checked methods.
var money:int = 0
var cash:int = 0
var capacity:int = 12
var bag:Dictionary = {"corn":0,"wheat":0,"flour":0}
var market:Dictionary = {"corn":0,"wheat":0,"flour":0}
var worker_bag:Dictionary = {"corn":0,"wheat":0,"flour":0}
var mill:Dictionary = {"wheat":0,"flour":0}
var worker:bool = false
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
 if n<=0 or int(src.get(key,0))<n or total(dst)+n>limit: return false
 src[key]=int(src.get(key,0))-n
 dst[key]=int(dst.get(key,0))+n
 return true
func harvest(index:int,inv:Dictionary,limit:int)->bool:
 if index<0 or index>=crops.size(): return false
 var c:Dictionary=crops[index]
 if c.growth<1 or total(inv)>=limit: return false
 inv[c.type]=int(inv.get(c.type,0))+1
 c.growth=0.0
 return true
func buy(kind:String)->bool:
 var cost:int={"capacity":25,"worker":45,"tractor":90,"region":120}.get(kind,999999)
 if money<cost or (kind=="worker" and worker) or (kind=="tractor" and tractor) or (kind=="region" and unlocked): return false
 money-=cost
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
 for c in crops: c.growth=minf(1.0,c.growth+dt/float(content.crops[c.type].regrow))
 sale_clock+=dt
 while sale_clock>=1:
  sale_clock-=1
  for key in ["flour","wheat","corn"]:
   if market[key]>0:
    market[key]-=1
    cash+=12 if key=="flour" else int(content.crops[key].price)
    break
 if mill.wheat>=2 and mill.flour<20:
  mill_clock+=dt
  if mill_clock>=5:
   mill.wheat-=2
   mill.flour+=1
   mill_clock-=5
 else: mill_clock=0
func snapshot()->Dictionary:
 return {"version":1,"money":money,"cash":cash,"capacity":capacity,"bag":bag.duplicate(),"market":market.duplicate(),"worker_bag":worker_bag.duplicate(),"mill":mill.duplicate(),"worker":worker,"tractor":tractor,"region":region,"unlocked":unlocked,"crops":crops.duplicate(true),"sale_clock":sale_clock,"mill_clock":mill_clock,"earned":earned,"saved_at":Time.get_unix_time_from_system()}
func restore(s:Dictionary)->bool:
 if s.get("version",0)!=1: return false
 for key in ["money","cash","capacity","bag","market","worker_bag","mill","worker","tractor","region","unlocked","crops","sale_clock","mill_clock","earned"]:
  if s.has(key): set(key,s[key])
 return true
