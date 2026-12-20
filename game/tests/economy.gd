extends SceneTree
const Sim=preload("res://systems/simulation.gd")
var passed=0
var failed=0
func check(ok:bool,label:String):
 if ok: passed+=1
 else:
  failed+=1
  push_error(label)

func state(sim):
 var saved=sim.snapshot()
 saved.erase("saved_at")
 return JSON.stringify(saved)

func _init():
 var s=Sim.new()
 s.money=1000000
 check(not s.buy("typo") and s.money==1000000,"Unknown purchase charged")
 s.capacity=99988
 check(s.buy("capacity") and s.capacity==99996,"Last valid pack upgrade")
 var before=state(s)
 check(not s.buy("capacity") and state(s)==before,"Upgrade crosses save limit")
 var snapshot=JSON.parse_string(JSON.stringify(s.snapshot()))
 var copy=Sim.new()
 check(copy.restore(snapshot),"Last pack size survives JSON")
 snapshot.bag.corn=900
 snapshot.crops[0].growth=0
 check(copy.bag.corn==0 and copy.crops[0].growth==1,"Save aliases live state")
 for field in ["version","saved_at","position","output","locked"]:
  var bad=s.snapshot()
  match field:
   "version": bad.version=[]
   "saved_at": bad.saved_at="invalid"
   "position": bad.crops[0].x={}
   "output": bad.mill.flour=21
   "locked": bad.region=1
  check(not s.restore(bad) and state(s)==before,"Accepted invalid "+field)
 for player_first in [true,false]:
  var farm=Sim.new()
  farm.worker=true
  var first=farm.bag if player_first else farm.worker_bag
  var second=farm.worker_bag if player_first else farm.bag
  check(farm.harvest(0,first,6) and not farm.harvest(0,second,6),"Contested crop")
  check(not farm.transfer(first,first,"corn",1,6),"Self transfer")
  check(not farm.transfer(first,farm.mill,"corn",1,40),"Unsupported mill input")
  farm.market.corn=100
  check(farm.transfer_up_to(first,farm.market,"corn",100)==0 and first.corn==1,"Market backpressure")
  farm.tick(1)
  check(farm.transfer_up_to(first,farm.market,"corn",100)==1,"Delivery recovery")
  farm.offline(31536000)
  check(farm.collect()==303 and farm.collect()==0 and first.corn+second.corn+farm.market.corn==0,"101 units sold exactly once")
 print("ECONOMY_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)
