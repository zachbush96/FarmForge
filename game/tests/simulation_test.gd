extends SceneTree
const Sim=preload("res://systems/simulation.gd")
var checks:int=0
var failures:int=0
func check(ok:bool,label:String):
 if not ok:
  push_error("FAIL: "+label)
  failures+=1
  return
 checks+=1
func _init():
 var s=Sim.new()
 check(s.harvest(0,s.bag,s.capacity),"ripe crop")
 check(not s.harvest(0,s.bag,s.capacity),"no double harvest")
 check(s.total(s.bag)==1,"yield conserved")
 check(not s.transfer(s.bag,s.market,"corn",2,100),"insufficient source")
 check(s.transfer(s.bag,s.market,"corn",1,100),"atomic transfer")
 check(s.bag.corn==0 and s.market.corn==1,"deposit conservation")
 s.tick(1)
 check(s.cash==3 and s.market.corn==0,"sale conservation")
 check(s.collect()==3 and s.collect()==0 and s.money==3,"no double money")
 check(not s.buy("worker") and s.money==3,"reject unaffordable purchase")
 s.bag.corn=12
 check(not s.harvest(1,s.bag,12) and s.crops[1].growth==1,"full bag leaves ripe crop")
 s.bag.corn=0
 s.tick(8)
 check(s.crops[0].growth==1,"regrowth")
 s.mill.wheat=4
 s.tick(5)
 check(s.mill.wheat==2 and s.mill.flour==1,"recipe consumes inputs")
 s.mill.flour=20
 s.tick(10)
 check(s.mill.wheat==2,"full output blocks consumption")
 s.money=300
 check(s.buy("worker") and not s.buy("worker"),"single unlock purchase")
 check(s.buy("tractor") and s.buy("region"),"vehicle and region unlock")
 var restored=Sim.new()
 check(restored.restore(JSON.parse_string(JSON.stringify(s.snapshot()))),"versioned roundtrip")
 check(restored.worker and restored.tractor and restored.unlocked and restored.money==s.money and int(restored.mill.wheat)==int(s.mill.wheat) and int(restored.mill.flour)==int(s.mill.flour),"state roundtrip")
 check(not restored.restore({"version":99}),"future schema rejected")
 print("SIMULATION_TEST_RESULT ",checks," checks passed; ",failures," failed")
 quit(1 if failures else 0)
