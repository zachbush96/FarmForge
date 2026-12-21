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
 s.money=s.price("capacity")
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
 var route=Sim.new()
 route.worker=true
 var legacy=route.snapshot()
 legacy.erase("worker_job")
 for job in ["market","corn","mill"]:
  route.worker_job=job
  check(copy.restore(JSON.parse_string(JSON.stringify(route.snapshot()))) and copy.worker_job==job,"Restore job "+job)
 for bad_job in ["invalid",42,null]:
  var invalid=route.snapshot()
  invalid.worker_job=bad_job
  invalid.money=50
  check(not copy.restore(invalid) and copy.worker_job=="mill" and copy.money==0,"Reject malformed job atomically")
 check(copy.restore(legacy) and copy.worker_job=="market","Legacy job default")
 check(route.harvest(3,route.worker_bag,6) and route.harvest(4,route.worker_bag,6),"Worker harvests two wheat")
 check(route.worker_transfer("mill")==2 and route.mill.wheat==2 and route.total(route.worker_bag)==0,"Deposit worker wheat")
 route.tick(5)
 check(route.worker_transfer("mill")==1 and route.worker_bag.flour==1 and route.total(route.mill)==0,"Worker collects flour")
 check(route.worker_transfer("market")==1 and route.worker_transfer("market")==0,"Deliver flour once")
 route.tick(1)
 check(route.collect()==12 and route.collect()==0 and route.total(route.market)==0,"Worker flour sale")
 route.worker_bag.wheat=6
 route.mill.wheat=40
 check(route.worker_transfer("mill")==0 and route.worker_bag.wheat==6,"Full grain storage")
 route.tick(10)
 check(route.worker_transfer("mill")==4 and route.worker_bag.wheat==4 and route.worker_bag.flour==2 and route.mill.wheat==38,"Partial deposit and output pickup")
 route.market.corn=100
 check(route.worker_transfer("market")==0 and route.total(route.worker_bag)==6,"Full market retains worker goods")
 route.tick(route.sale_interval())
 check(route.worker_transfer("market")==1 and route.total(route.worker_bag)==5 and route.total(route.market)==100,"Sell into one open space")
 check(route.worker_transfer("unknown")==0,"Unknown destination")
 print("ECONOMY_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)
