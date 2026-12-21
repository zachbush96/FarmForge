extends RefCounted
# Two field hands stock a shared pallet. Their driver fills the stall or runs the
# mill. A standing player can collect from the same boards between deliveries.
var cutters:Array[Node3D]=[]
var targets=[-1,-1,-1]
var cooldowns=[0.0,0.0,0.0]
var picked=[0,0,0]
var arrival_age=10.0
var transfer_clock=0.0
var loading=false
var job=""

func setup(farm):
 for tint in ["367882","935078"]:
  cutters.append(farm.troupe.actor(farm,Color(tint),"worker"))

func restore(farm):
 arrival_age=10.0
 transfer_clock=0
 loading=false
 job=""
 farm.worker_target=-1
 targets=[-1,-1,-1]
 cooldowns=[.3,.55,.12]
 picked=[0,0,0]
 var actors=[farm.worker,cutters[0],cutters[1]]
 for i in range(3):
  actors[i].position=farm.PALLET+Vector3(1.55,0,1.45-i*1.45)
  actors[i].rotation.y=-PI*.5
  actors[i].visible=farm.sim.worker
  actors[i].scale=Vector3.ONE

func arrive(farm):
 restore(farm)
 if farm.controls.reduced_motion: return
 arrival_age=0
 for actor in [farm.worker,cutters[0],cutters[1]]: actor.hide()

func arrival(farm,dt:float):
 var old=arrival_age
 arrival_age+=dt
 var actors=[farm.worker,cutters[0],cutters[1]]
 for i in range(3):
  var begin=.13+i*.23
  var node=actors[i]
  if old<begin and arrival_age>=begin:
   node.show()
   farm.stations.burst(farm,node.position,Color("67ebcf"),true)
   farm.troupe.action(farm,node,"hire")
  if node.visible:
   var u=clampf((arrival_age-begin)/.42,0,1)
   var amount=1.0-(1-u)*(1-u)*cos(u*5.3)
   node.scale=Vector3.ONE*maxf(.01,amount)
   node.position.y=sin(PI*u)*.38
 if arrival_age>=1.25 or farm.controls.reduced_motion:
  for actor in actors:
   actor.show()
   actor.scale=Vector3.ONE
   actor.position.y=0

func walk(actor:Node3D,goal:Vector3,step:float,dt:float,reach:float=.5)->bool:
 var delta=goal-actor.position
 if delta.length()>.06:
  actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-delta.x,-delta.z),1-exp(-dt*13))
 if delta.length()<=reach: return true
 actor.position=actor.position.move_toward(goal,step)
 return false

func ripe(farm,i:int)->bool:
 return farm.sim.crop_open(i) and farm.sim.crops[i].growth>=1

func find_crop(farm,node:Node3D,kind:String,hand:int=-1)->int:
 var choice=-1
 var best=INF
 for i in range(farm.crops.size()):
  if not ripe(farm,i) or i==farm.worker_target or i in targets: continue
  if not kind.is_empty() and farm.sim.crops[i].type!=kind: continue
  var pos=farm.crops[i].position
  var cost=node.position.distance_to(pos)
  if hand in [0,1]:
   if (i%6<3)!=(hand==0): cost+=5.5
   cost+=.15*pos.distance_to(farm.PALLET)
   # Rotate one picker between wheat, carrots and tomatoes. A nearest-only
   # search starves the garden as corn regrows.
   if farm.sim.unlocked and kind.is_empty():
    var wanted="corn"
    if hand==1:
     var phase=picked[hand]%12
     wanted="wheat" if phase<6 else "carrot" if phase<9 else "tomato"
    if farm.sim.crops[i].type==wanted: cost-=33.0
  if pos.distance_to(farm.player.position)<2.6: cost+=14
  if cost<best:
   best=cost
   choice=i
 return choice

func tick_cutter(farm,dt:float,hand:int):
 var s=farm.sim
 if s.total(s.pallet)>=s.PALLET_CAPACITY: return
 cooldowns[hand]-=dt
 if cooldowns[hand]>0: return
 var node=cutters[hand] if hand<2 else farm.worker
 if not ripe(farm,targets[hand]):
  targets[hand]=-1
  var kind="corn" if job=="corn" else "wheat" if job=="mill" else ""
  targets[hand]=find_crop(farm,node,kind,hand)
 if targets[hand]<0:
  cooldowns[hand]=.23
  return
 var index=targets[hand]
 var pos=farm.crops[index].position
 if not walk(node,pos,s.worker_speed()*dt,dt,.62): return
 if s.harvest(index,s.pallet,s.PALLET_CAPACITY):
  picked[hand]+=1
  farm.troupe.action(farm,node,"harvest")
  farm.cargo.move(farm,s.crops[index].type,pos+Vector3.UP,"pallet")
  farm.stations.pulse("pallet")
  cooldowns[hand]=1.14-.17*s.level("crew")
 targets[hand]=-1

func stock_pallet(farm,dt:float):
 var s=farm.sim
 if s.total(s.pallet)>=s.PALLET_CAPACITY:
  farm.worker_reason="Pallet full • carry goods to Sell"
  return
 # When changing jobs, first put down anything the driver already holds.
 if s.total(s.worker_bag)>0:
  farm.worker_reason="Unloading at the pallet"
  if not walk(farm.worker,farm.PALLET+Vector3(.7,0,.42),s.worker_speed()*dt,dt) or transfer_clock>0: return
  for key in s.GOODS:
   if s.transfer(s.worker_bag,s.pallet,key,1,s.PALLET_CAPACITY):
    transfer_clock=.13
    farm.cargo.move(farm,key,"worker","pallet")
    farm.troupe.action(farm,farm.worker,"deposit")
    farm.stations.pulse("pallet")
    break
  return
 farm.worker_reason="All three hands stocking the pallet"
 tick_cutter(farm,dt,2)

func pallet_kind(s)->String:
 if job=="mill": return "wheat" if s.pallet.wheat>0 else ""
 if job=="corn": return "corn" if s.pallet.corn>0 else ""
 for key in s.SALE_ORDER:
  if s.pallet[key]>0: return key
 return ""

func tick_driver(farm,dt:float):
 var s=farm.sim
 var driver=farm.worker
 var bag=s.worker_bag
 var held=s.total(bag)
 var limit=s.worker_capacity()
 var step=s.worker_speed()*dt
 var milling=job=="mill"
 var reason="Delivering to market"
 var station="market"
 var dest=farm.MARKET
 var can_take=s.total(s.mill)<s.MILL_CAPACITY
 var has_output=s.mill.flour>0
 var pile=pallet_kind(s)
 var mixed=held>bag.wheat
 var send_wheat=held>0 and can_take and (held>=limit or not loading or pile.is_empty())
 if milling and not mixed and (send_wheat or (has_output and held<limit)):
  station="mill"
  var deliver=bag.wheat>0 and can_take
  reason="Supplying mill" if deliver else "Collecting flour"
  dest=farm.MILL_IN if deliver else farm.MILL_OUT
 elif milling and not mixed and not can_take and s.mill.flour<20:
  farm.worker_reason="Waiting for mill space"
  return
 elif held<limit and (not mixed or not milling) and (held==0 or loading) and (not milling or can_take):
  if not pile.is_empty() and (loading or held==0):
   reason="Loading the pallet"
   station="pallet"
   dest=farm.PALLET+Vector3(.7,0,.42)
   farm.worker_target=-1
  elif not loading or held==0:
   if not ripe(farm,farm.worker_target):
    farm.worker_target=-1
    var kind="wheat" if milling else "corn" if job=="corn" else ""
    farm.worker_target=find_crop(farm,driver,kind)
   if farm.worker_target>=0:
    dest=farm.crops[farm.worker_target].position
    reason="Picking "+str(s.crops[farm.worker_target].type)
    station="crop"
   elif held==0:
    farm.worker_reason="Waiting for ripe crops"
    return
 if station!="crop": farm.worker_target=-1
 if station=="market":
  loading=false
  if held==0:
   farm.worker_reason="Waiting for mill space" if milling else "Waiting for crops"
   return
  if s.total(s.market)>=s.MARKET_CAPACITY:
   farm.worker_reason="Waiting for market space"
   return
 farm.worker_reason=reason
 if not walk(driver,dest,step,dt): return
 if transfer_clock>0: return
 transfer_clock=.13
 if station=="crop":
  var index=farm.worker_target
  if s.harvest(index,bag,limit):
   farm.cargo.move(farm,s.crops[index].type,dest+Vector3.UP,"worker")
   farm.troupe.action(farm,driver,"harvest")
   loading=true
  farm.worker_target=-1
  return
 if station=="pallet":
  if s.transfer(s.pallet,bag,pile,1,limit):
   farm.cargo.move(farm,pile,"pallet","worker")
   farm.troupe.action(farm,driver,"deposit")
   loading=s.total(bag)<limit and not pallet_kind(s).is_empty()
  return
 loading=false
 var prior=bag.duplicate()
 # When full, clear finished flour before giving up any raw wheat.
 var moved=0
 if station=="market" and milling and bag.flour>0:
  moved=s.transfer_up_to(bag,s.market,"flour",s.MARKET_CAPACITY,1)
 else:
  moved=s.worker_transfer(station,1)
 if moved>0:
  farm.troupe.action(farm,driver,"deposit")
  for key in s.GOODS:
   if prior[key]>bag[key]:
    var endpoint="market" if station=="market" else farm.MILL_IN+Vector3(1.37,.98,0)
    farm.cargo.move(farm,key,"worker",endpoint)
   elif prior[key]<bag[key]:
    farm.cargo.move(farm,key,farm.MILL_OUT+Vector3(1.29,.9,-.7),"worker")
 farm.worker_target=-1

func tick(farm,dt:float):
 if not farm.sim.worker: return
 if arrival_age<1.25:
  arrival(farm,dt)
  return
 arrival_age+=dt
 if farm.sim.worker_job!=job:
  job=farm.sim.worker_job
  targets=[-1,-1,-1]
  farm.worker_target=-1
  loading=false
 transfer_clock=maxf(0,transfer_clock-dt)
 for i in range(cutters.size()): tick_cutter(farm,dt,i)
 if job=="pallet": stock_pallet(farm,dt)
 else: tick_driver(farm,dt)
