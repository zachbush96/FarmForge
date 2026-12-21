extends RefCounted
# Authoritative inventory for one property. Coordinates are local metres.
# Every visual receipt below is posted after a mutation, including count > 1.
const Catalog=preload("res://systems/farm_catalog.gd")
const RAW="harvest"
const MADE="parcel"
const STOCK_LIMIT=128
const HOPPER_LIMIT=48
const AUTO_MODES=["smart","fresh","hold"]
const EPS=.000001
var spec:Dictionary
var levels=Catalog.fresh_levels(Catalog.LOCAL)
var paid={}
var pack={RAW:0}
var stock={RAW:0,MADE:0}
var pallet={RAW:0}
var hopper=0
var cash=0
var sold=0
var picked=0
var delivered=0
var batches=0
var freight=0
var exported=0
var rail_clock=0.
var exporting=true
var earned=0
var contracts=0
var progress=0
var order:Dictionary
var route="smart"
var growth:Array=[]
var regrowing:Array=[]
var sale_clock=0.
var work_clock=0.
var haul_clock=0.
var bank_clock=0.
var last_seen=0.
var hands:Array=[]
var events:Array=[]
var reserved={}
var truck_trip=10.
var truck_mode="stock"
var research=0
var passive=0

func _init(number:int=1,fork:int=0):
 spec=Catalog.offer(number,fork)
 growth.resize(spec.rows*spec.cols)
 growth.fill(1.)
 levels=Catalog.fresh_levels(Catalog.LOCAL)
 order=Catalog.contract(spec,levels,0)

func price_raw()->int: return Catalog.raw(spec,levels,research)
func price_made()->int: return Catalog.finished(spec,levels,research)
func pay_per_minute()->int: return Catalog.share(spec,levels) if levels.manager else 0
func period()->float: return 1./Catalog.sell_rate(spec,levels)
func work_time()->float: return Catalog.production_time(spec,levels.press)
func rail_time()->float: return Catalog.FREIGHT_TIME[levels.rail]
func rail_limit()->int: return Catalog.FREIGHT_CAP[levels.rail]
func rail_price()->int: return roundi(price_made()*Catalog.FREIGHT_PERCENT[levels.rail]/100.)
func space_for_goods()->int: return STOCK_LIMIT-units()+(rail_limit()-freight if exporting else 0)
func units()->int: return stock.harvest+stock.parcel
func pallet_limit()->int: return 36+levels.land*16
func open_count()->int: return spec.cols*spec.open_rows
func width()->float: return maxf(13.,spec.cols*.9+2.)
func north()->float: return -2.-spec.open_rows*1.8-1.15
func extend_at()->Vector3: return Vector3(0,0,-2.-spec.open_rows*1.8)
func position(i:int)->Vector3: return Vector3((i%spec.cols-(spec.cols-1)*.5)*1.8,0,-2.-floori(float(i)/spec.cols)*1.8)

func built()->int:
 var total=0
 for v in levels.values(): total+=v
 return total

func targets()->Dictionary: return Catalog.next_goal(spec.number)
func requirement()->String:
 var req=targets()
 if built()<req.work: return "Buy "+Catalog.count(req.work-built(),"more upgrade")+" here"
 if contracts<req.orders: return "Complete "+Catalog.count(req.orders-contracts,"more order")
 if sold<req.sales: return "Sell "+Catalog.count(req.sales-sold,"more item")+" here"
 return ""

func contract_title()->String:
 if levels.rail and order.kind=="sell": return "Sell goods"
 return "Deliver with your team" if levels.manager and order.kind=="deliver" else order.title

func premium()->int:
 # A farm can be bought early at market price. Each milestone lowers that
 # premium continuously, down to the local rate shown beside the offer.
 var req=targets()
 var remaining=.65*(1.-minf(1.,float(sold)/req.sales))
 remaining+=.35*(1.-minf(1.,float(contracts)/req.orders))
 remaining+=.40*(1.-minf(1.,float(built())/req.work))
 return ceili(Catalog.deed(spec.number+1)*remaining)

func dependencies(id:String)->String:
 if id not in levels: return "Unknown upgrade"
 if levels[id]>=Catalog.COSTS[id].size(): return "Fully upgraded"
 if id=="haul" and levels.crew<1: return "Hire a picker first"
 if id=="rail" and not levels.press: return "Build a workshop first"
 if id=="rail" and not levels.manager: return "Hire a manager first"
 if id=="manager":
  if levels.crew<2 or not levels.haul: return "Needs 2 pickers and a truck"
  if sold<50: return "Sell "+Catalog.count(50-sold,"more item")
 return ""

func price(id:String)->int:
 if not levels.has(id) or levels[id]>=Catalog.COSTS[id].size(): return 0
 return Catalog.local_price(spec,id,levels[id])

func upgrade(id:String):
 var sale=period()
 var duration=work_time()
 var old_rail=rail_time()
 levels[id]+=1
 if id=="land": spec.open_rows=spec.start_rows+levels.land*2
 if id=="shop": sale_clock*=period()/sale
 if id=="press" and duration>0: work_clock*=work_time()/duration
 if id=="rail" and old_rail>0: rail_clock*=rail_time()/old_rail

func benefit(id:String)->String:
 if not levels.has(id): return ""
 var n=levels[id]+1
 if n>Catalog.COSTS[id].size(): return "Fully upgraded"
 var after=levels.duplicate()
 after[id]=n
 var increase=Catalog.raw(spec,after,research)-price_raw()
 match id:
  "land": return "+%d plots  •  +$%d per crop"%[2*spec.cols,increase]
  "water": return "Grow in %.1fs  •  +$%d each"%[Catalog.regen(spec,after),increase]
  "crew": return "%d pickers fill the pallet"%n if n>1 else "Harvest to the pallet automatically"
  "haul": return "Move %d crops every 5s"%Catalog.cargo_limit(spec,n)
  "bank": return "Collect this till every 3s"
  "shop": return "%.1f sales per second"%Catalog.sell_rate(spec,after)
  "manager": return "%s/min while away"%Catalog.money(Catalog.share(spec,after))
  "press": return "2 crops → %s every %.2fs"%[Catalog.money(Catalog.finished(spec,after,research)),Catalog.production_time(spec,n)]
  "rail": return "%d crates every %ds  •  +%d%%"%[Catalog.FREIGHT_CAP[n],Catalog.FREIGHT_TIME[n],Catalog.FREIGHT_PERCENT[n]-100]
 return ""

func notify(action:String,amount:int):
 if action!=order.kind or amount<=0: return
 progress+=amount
 if progress<order.target: return
 var bonus=order.reward
 cash+=bonus
 earned+=bonus
 contracts+=1
 events.append({"id":"bonus","amount":bonus,"title":order.client})
 order=Catalog.contract(spec,levels,contracts)
 progress=0

func cut(i:int,limit:int,hand:int=-1)->bool:
 if i<0 or i>=open_count() or growth[i]<1.: return false
 if hand<0:
  if pack.harvest>=limit: return false
  pack.harvest+=1
 else:
  if hand>=levels.crew or pallet.harvest>=pallet_limit(): return false
  pallet.harvest+=1
 growth[i]=0.
 regrowing.append(i)
 picked+=1
 events.append({"id":"cut","index":i,"hand":hand})
 notify("pick",1)
 return true

func pickup(limit:int,amount:int)->int:
 var n=mini(amount,mini(pallet.harvest,limit-pack.harvest))
 if n<=0: return 0
 pack.harvest+=n
 pallet.harvest-=n
 events.append({"id":"pickup","amount":n})
 return n

func send(into_press:bool,maximum:int,driver:bool=false)->int:
 if into_press and not levels.press: return 0
 var source=pallet if driver else pack
 var room=HOPPER_LIMIT-hopper if into_press else STOCK_LIMIT-units()
 var n=mini(maximum,mini(room,source.harvest))
 if n<=0: return 0
 source.harvest-=n
 if into_press: hopper+=n
 else: stock.harvest+=n
 events.append({"id":"send","driver":driver,"press":into_press,"amount":n})
 if not driver:
  delivered+=n
 if not driver or levels.manager:
  notify("deliver",n)
 return n

func collect(s,limit:int)->int:
 var n=mini(cash,limit)
 if n<=0: return 0
 cash-=n
 s.money+=n
 s.earned+=n
 events.append({"id":"cash","amount":n})
 return n

func sell(maximum:int):
 var left=maximum
 for k in [MADE,RAW]:
  var n=mini(left,stock[k])
  if n<=0: continue
  var revenue=n*(price_raw() if k==RAW else price_made())
  stock[k]-=n
  sold+=n
  cash+=revenue
  earned+=revenue
  left-=n
  events.append({"id":"sale","kind":k,"amount":n,"revenue":revenue})
  notify("sell",n)

func grow(dt:float):
 if regrowing.is_empty(): return
 var step=dt/Catalog.regen(spec,levels)
 for j in range(regrowing.size()-1,-1,-1):
  var i=regrowing[j]
  growth[i]+=step
  if growth[i]>=1.-EPS:
   growth[i]=1.
   regrowing.remove_at(j)

func dispatch():
 if not levels.haul or route=="hold" or not pallet.harvest: return
 var budget=Catalog.cargo_limit(spec,levels.haul)
 # Feed the processor only up to the next two truckloads. Sell surplus raw.
 var into=0
 if levels.press and route=="smart":
  var space=maxi(0,2*ceili(8./work_time())-hopper)
  into=send(true,mini(space,budget),true)
 var fresh=send(false,budget-into,true)
 if into+fresh>0:
  truck_trip=0.
  truck_mode="press" if into>fresh else "stock"

func process_stock(dt:float):
 if not levels.press or hopper<2 or space_for_goods()<=0:
  work_clock=0.
  return
 var duration=work_time()
 work_clock+=dt
 var made=mini(mini(floori((work_clock+EPS)/duration),hopper/2),space_for_goods())
 if made<=0: return
 work_clock=maxf(0.,work_clock-made*duration) if hopper-2*made>=2 and made<space_for_goods() else 0.
 hopper-=made*2
 var to_train=mini(made,rail_limit()-freight) if exporting else 0
 freight+=to_train
 stock.parcel+=made-to_train
 batches+=made
 if made>to_train: events.append({"id":"made","amount":made-to_train})
 if to_train: events.append({"id":"load","amount":to_train})
 notify("pack",made)

func ship(dt:float):
 if not levels.rail: return
 rail_clock+=dt
 if rail_clock+EPS<rail_time(): return
 rail_clock=maxf(0.,fmod(rail_clock+EPS,rail_time())-EPS)
 if not freight: return
 var n=freight
 freight=0
 var value=n*rail_price()
 cash+=value
 earned+=value
 sold+=n
 exported+=n
 events.append({"id":"train","amount":n,"revenue":value})
 notify("sell",n)

func wake():
 hands.clear()
 reserved.clear()
 events.clear()
 truck_trip=10.
 ensure_hands()

func ensure_hands():
 while hands.size()<levels.crew:
  var i=hands.size()
  hands.append({"position":Vector3(6.9-(i%4)*1.31,0,1.2+(i/4)*1.1),"target":-1,"rest":i*.15,"moving":false})

func choose_target(hand:Dictionary,which:int)->int:
 var nearest=-1
 var distance=INF
 var focus=which%maxi(1,levels.crew)
 var lane=(float(focus)+.5)/levels.crew*spec.cols
 for i in range(open_count()):
  if growth[i]<1. or reserved.has(i): continue
  var d=position(i).distance_squared_to(hand.position)+absf((i%spec.cols)-lane)*1.3
  if d<distance:
   distance=d
   nearest=i
 return nearest

func work_crew(dt:float):
 ensure_hands()
 for i in range(hands.size()):
  var hand=hands[i]
  hand.moving=false
  hand.rest=maxf(0.,hand.rest-dt)
  if hand.rest>0. or pallet.harvest>=pallet_limit(): continue
  if hand.target>=0 and growth[hand.target]<1.:
   reserved.erase(hand.target)
   hand.target=-1
  if hand.target<0:
   hand.target=choose_target(hand,i)
   if hand.target<0:
    hand.rest=.33
    continue
   reserved[hand.target]=true
  var dest=position(hand.target)
  if dest.distance_to(hand.position)>.45:
   hand.moving=true
   hand.position=hand.position.move_toward(dest,dt*(3.7+levels.land*.36))
  else:
   cut(hand.target,0,i)
   reserved.erase(hand.target)
   hand.target=-1
   hand.rest=.86

func tick(s,dt:float):
 grow(dt)
 if levels.crew: work_crew(dt)
 truck_trip+=dt
 operate(s,dt)

func has_work()->bool:
 return units()>0 or hopper>=2 or freight>0 or (pallet.harvest and levels.haul and route!="hold") or (levels.bank and cash>0)

func operate(s,dt:float):
 if levels.haul:
  haul_clock+=dt
  if haul_clock>=5.-EPS:
   haul_clock=maxf(0.,haul_clock-5.)
   dispatch()
 process_stock(dt)
 ship(dt)
 var interval=period()
 sale_clock+=dt
 var count=floori((sale_clock+EPS)/interval)
 if count:
  sale_clock=maxf(0.,sale_clock-count*interval)
  if units(): sell(count)
 if levels.bank:
  bank_clock+=dt
  if bank_clock>=3.-EPS:
   bank_clock=maxf(0.,bank_clock-3.)
   if cash: collect(s,cash)

# While away, a manager contracts new harvests separately. This function
# only advances existing stock, without inventing manual deliveries or cuts.
func rest(s,dt:float):
 if dt<=0.: return
 events.clear()
 grow(dt)
 var worked=0.
 while worked<minf(dt,600.) and has_work():
  var step=minf(.25,dt-worked)
  operate(s,step)
  worked+=step
  events.clear()
 var idle=dt-worked
 if idle>EPS:
  if levels.rail: ship(idle)
  if levels.haul: haul_clock=fmod(haul_clock+idle,5.)
  if levels.bank: bank_clock=fmod(bank_clock+idle,3.)
  sale_clock=fmod(sale_clock+idle,period())
 events.clear()

func snapshot()->Dictionary:
 var fields={}
 for k in ["levels","paid","pack","stock","pallet","hopper","cash","sold","picked","delivered","batches","freight","exported","exporting","rail_clock","earned","contracts","progress","route","sale_clock","work_clock","haul_clock","bank_clock","last_seen"]:
  var v=get(k)
  fields[k]=v.duplicate(true) if v is Dictionary else v
 fields["fork"]=spec.fork
 fields["order"]=order.kind
 var growing=[]
 for i in regrowing:
  growing.append(i)
  growing.append(growth[i])
 fields["growing"]=growing
 return fields


# The caller loads into a new property and only swaps a complete, valid book
# into the running game. Active crews choose new targets from the saved field.
func read(s,d:Dictionary,now:float)->bool:
 if not d.get("levels") is Dictionary or d.levels.size()!=levels.size(): return false
 for key in levels:
  var value=d.levels.get(key)
  if not s.valid_count(value) or value>Catalog.COSTS[key].size(): return false
  levels[key]=int(value)
 if levels.haul and not levels.crew: return false
 if levels.manager and (levels.crew<2 or not levels.haul): return false
 if levels.rail and (not levels.manager or not levels.press): return false
 spec.open_rows=spec.start_rows+levels.land*2
 if not s._read_inventory(d.get("pack"),pack,[RAW],s.capacity): return false
 if not s._read_inventory(d.get("stock"),stock,[RAW,MADE],STOCK_LIMIT): return false
 if not s._read_inventory(d.get("pallet"),pallet,[RAW],pallet_limit() if levels.crew else 0): return false
 for key in ["hopper","cash","sold","picked","delivered","batches","freight","exported","earned","contracts","progress"]:
  if not s.valid_count(d.get(key)): return false
  set(key,int(d[key]))
 if cash>earned or hopper>HOPPER_LIMIT or delivered>picked or sold>picked: return false
 if not levels.press and (batches or hopper or stock.parcel): return false
 if levels.manager and sold<50: return false
 # A finished bundle consumes two inputs. This identity includes manual,
 # truck and workshop deliveries, every stored item and every sale.
 if not d.get("exporting") is bool: return false
 exporting=d.exporting
 if freight>rail_limit() or exported>sold or (exported and not levels.rail): return false
 if picked!=pack.harvest+pallet.harvest+hopper+units()+freight+sold+batches: return false
 if batches<stock.parcel+freight+exported or batches>sold+stock.parcel+freight: return false
 for key in ["sale_clock","work_clock","haul_clock","bank_clock","rail_clock","last_seen"]:
  if not s._nonnegative(d.get(key)): return false
  set(key,float(d[key]))
 if last_seen>now+EPS or sale_clock>=period()+EPS or work_clock>=work_time()+EPS: return false
 if haul_clock>=5.+EPS or bank_clock>=3.+EPS: return false
 if rail_clock>=rail_time()+EPS: return false
 if d.get("route") not in AUTO_MODES: return false
 route=d.route
 order=Catalog.contract(spec,levels,contracts)
 if d.get("order")!=order.kind:
  # The current order could predate buying the workshop.
  if order.kind!="pack" or d.get("order")!="sell": return false
  order=Catalog.contract(spec,{"press":0},contracts)
 if progress>=order.target: return false
 if not d.get("paid") is Dictionary: return false
 for key in d.paid:
  var payment=d.paid[key]
  if key not in levels or dependencies(key)!="" or not s.valid_count(payment) or payment<=0 or payment>=price(key): return false
  paid[key]=int(payment)
 var growing=d.get("growing")
 if not growing is Array or growing.size()%2 or growing.size()>2*open_count(): return false
 for j in range(0,growing.size(),2):
  var index=growing[j]
  var fraction=growing[j+1]
  if not s.valid_count(index) or index>=open_count() or not s._nonnegative(fraction) or fraction>=1.: return false
  var i=int(index)
  if growth[i]<1.: return false
  regrowing.append(i)
  growth[i]=float(fraction)
 return true
