extends SceneTree
const Sim=preload("res://systems/simulation.gd")
var passed:int=0
var failed:int=0
func check(ok:bool,label:String):
 if ok: passed+=1
 else:
  failed+=1
  push_error("QA_REGRESSION_FAIL "+label)
func stable(s)->String:
 var state=s.snapshot()
 state.erase("saved_at")
 return JSON.stringify(state)
func _init():
 var s=Sim.new()
 s.mill.wheat=40
 var start=Time.get_ticks_usec()
 s.tick(31536000)
 var duration_us:int=Time.get_ticks_usec()-start
 check(s.mill.wheat==0 and s.mill.flour==20 and s.mill_clock==0,"MAC-QA-002 all twenty batches")
 check(duration_us<1000000,"year tick completes under one second")
 print("QA_YEAR_TICK ms=",duration_us/1000.0," wheat=",s.mill.wheat," flour=",s.mill.flour," clock=",s.mill_clock)
 var whole=Sim.new()
 whole.market.merge({"corn":10,"wheat":7,"flour":3},true)
 whole.mill.wheat=40
 whole.mill_clock=2.25
 var partitioned=Sim.new()
 check(partitioned.restore(JSON.parse_string(JSON.stringify(whole.snapshot()))),"current JSON roundtrip")
 whole.tick(31536000)
 for interval in [0.25,4.75,55,3540,82800,31449600]: partitioned.tick(interval)
 var equivalent:bool=whole.cash==partitioned.cash and whole.sale_clock==partitioned.sale_clock and whole.mill_clock==partitioned.mill_clock
 for inventory in ["market","mill"]:
  for resource in whole.get(inventory):
   equivalent=equivalent and whole.get(inventory)[resource]==partitioned.get(inventory)[resource]
 for i in range(whole.crops.size()): equivalent=equivalent and whole.crops[i].growth==partitioned.crops[i].growth
 check(equivalent,"year tick matches partitioned active rules")
 var target=Sim.new()
 target.money=19
 target.bag.corn=2
 var original=stable(target)
 var invalid=target.snapshot()
 invalid.money=-100
 invalid.capacity=-1
 check(not target.restore(invalid),"MAC-QA-001 negative money and capacity rejected")
 check(stable(target)==original,"invalid restore leaves target unchanged")
 for field in ["money","cash","earned"]:
  invalid=target.snapshot()
  invalid[field]=-1
  check(not target.restore(invalid) and stable(target)==original,"negative scalar "+field)
 for inventory in ["bag","market","worker_bag","mill","pallet"]:
  invalid=target.snapshot()
  invalid[inventory].wheat=-1
  check(not target.restore(invalid) and stable(target)==original,"negative inventory "+inventory)
 invalid=target.snapshot()
 invalid.bag.erase("corn")
 check(not target.restore(invalid) and stable(target)==original,"missing resource rejected atomically")
 invalid=target.snapshot()
 invalid.crops.pop_back()
 check(not target.restore(invalid) and stable(target)==original,"missing crop rejected atomically")
 var legacy=Sim.new().snapshot()
 legacy.mill.wheat=38
 legacy.mill.flour=1
 legacy.mill_clock=31535995.0
 var legacy_sim=Sim.new()
 check(legacy_sim.restore(legacy),"legacy accumulated-clock state accepted")
 legacy_sim.tick(0.1)
 check(legacy_sim.mill.wheat==0 and legacy_sim.mill.flour==20,"legacy accumulated clock reconciles remaining batches")
 print("QA_REGRESSION_RESULT passed=",passed," failed=",failed)
 quit(1 if failed else 0)
