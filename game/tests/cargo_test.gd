extends SceneTree
# Isolated presentation fixture. No game scene, user slot or settings access.
const Cargo = preload("res://scripts/cargo.gd")
const Performers = preload("res://scripts/performers.gd")

class Fixture extends Node3D:
 var controls = {"reduced_motion":false, "sfx":0.0, "haptics":false}
 var sim = {"bag":{}, "market":{}, "worker_bag":{}, "cash":0, "money":0}
 var player:Node3D
 var worker:Node3D
 var camera := Camera3D.new()
 var tractor := Node3D.new()
 var velocity := Vector3.ZERO
 var elapsed := 0.0
 var driving := false
 var assets = JSON.parse_string(FileAccess.get_file_as_string("res://data/asset_registry.json"))

 func asset_model(id:String, parent:Node3D):
  var model = load(assets[id]).instantiate()
  parent.add_child(model)
  return model

var farm := Fixture.new()
var cargo := Cargo.new()
var actors := Performers.new()
var checks := 0
var failures := 0

func _initialize():
 call_deferred("exercise")

func check(ok:bool, note:String):
 checks += 1
 if not ok:
  failures += 1
  push_error("CARGO_TEST "+note)

func advance(frames:=1):
 for i in range(frames):
  farm.elapsed += 1.0/60
  actors.tick(farm,1.0/60)
  cargo.tick(farm,1.0/60)

func exercise():
 root.add_child(farm)
 farm.add_child(farm.camera)
 farm.add_child(farm.tractor)
 farm.camera.rotation_degrees = Vector3(-43,36,0)
 farm.player = actors.actor(farm,Color("2272a3"),"farmer")
 farm.worker = actors.actor(farm,Color("da6540"),"worker")
 var seller := actors.actor(farm,Color("278977"),"seller")
 var buyer := actors.actor(farm,Color("bf5364"),"customer")
 var s:Dictionary = farm.sim
 cargo.setup(farm,Vector3(2,1.05,1),Vector3(4,.66,1))
 var pallet := {"wheat":0}
 cargo.register_pile("pallet",Vector3(-6,.17,0),pallet)
 check(cargo.stack_height()==0 and cargo.active_count()==0,"empty pockets")
 check(cargo.batches.size()==8,"one batch per silhouette")
 var node_count := farm.get_child_count()

 # Arrival follows the player. An immediate retransfer redirects the
 # original airborne cob without duplicating stock or waiting on a timer.
 s.bag.corn = 1
 cargo.move(farm,"corn",Vector3(-1,1,0),"player")
 advance(6)
 check(cargo.used.corn==1 and cargo.piles.player.layers.is_empty(),"harvest has one representation")
 check(cargo.flights[0].pose.origin.y>1.4,"harvest travels above the ground")
 var mid := cargo.flights[0].pose.origin
 s.bag.corn = 0
 s.market.corn = 1
 cargo.move(farm,"corn","player","market")
 check(cargo.active_count()==1 and cargo.flights[0].start.origin.is_equal_approx(mid),"instant redeposit redirects cob")
 advance(5)
 s.market.corn = 0
 cargo.move(farm,"corn","market",buyer)
 advance(3)
 check(cargo.used.corn==1 and cargo.active_count()==1,"sale before deposit lands")
 buyer.position += Vector3.RIGHT
 advance(32)
 check(cargo.held.get(buyer,[])==["corn"] and buyer.has_meta(&"carried_produce"),"buyer carries product")
 check(cargo.batches.corn.get_instance_transform(0).origin.distance_to(buyer.position)<1.4,"product follows moving hands")
 cargo.release(buyer)
 advance()
 check(cargo.used.corn==0 and not buyer.has_meta(&"carried_produce"),"queue recycle clears hands")

 # Cash uses independent receipts and a partial band for the last few dollars.
 s.cash = 9
 advance()
 check(cargo.piles.till.layers.size()==2,"two bundles represent nine dollars")
 var full:float = cargo.piles.till.pose(0).basis.y.length()
 check(cargo.piles.till.pose(1).basis.y.length()<full,"partial bundle is thinner")
 s.cash = 0
 s.money = 9
 cargo.move(farm,"cash","till","player",9)
 advance(2)
 check(cargo.active_count()==2 and cargo.used.cash==2,"staggered collection with no static duplicate")
 advance(26)
 check(cargo.piles.wallet.layers.size()==2 and cargo.used.cash==2,"money settles on the back")
 s.money = 2
 cargo.move(farm,"cash","player",Vector3(0,.16,-1),7)
 advance(3)
 check(cargo.active_count()==2 and cargo.piles.wallet.counts.cash==2,"partial funding commits before landing")
 advance(30)
 check(cargo.used.cash==1 and s.money==2,"funding animation cannot debit twice")

 s.bag.corn = 2
 advance()
 s.bag.wheat = 1
 advance()
 s.bag.corn += 1
 advance()
 check(cargo.piles.player.layers==["corn","corn","wheat","corn"],"pickup order preserved")
 check(cargo.top_kind("player")=="corn","expose top type for mixed loads")
 s.bag.corn -= 1
 s.market.corn = 1
 cargo.move(farm,"corn","player","market")
 check(cargo.top_kind("player")=="wheat","remove the upper cob first")
 advance(30)
 check(cargo.piles.market.layers==["corn"] and cargo.used.corn==3,"counter receives one cob")
 var goods=cargo.piles.player
 var wallet=cargo.piles.wallet
 check(goods.base.is_equal_approx(wallet.base) and is_equal_approx(goods.underneath,wallet.tower_top()),"goods and bills share the rack in one vertical stack")
 check(is_equal_approx(goods.underneath,.251*.4),"even a partial cash bundle supports the produce")
 check(goods.pose(0).origin.y>wallet.pose(0).origin.y,"produce sits on top of the bills")
 # Compare relative to the rack so the breathing cycle cannot affect this.
 var old_height=goods.tower_top()
 s.money=32
 advance()
 check(goods.tower_top()>old_height+1 and goods.layers.size()==3,"collecting raises existing produce without changing its count")
 s.money=4000
 advance()
 var four_thousand=wallet.tower_top()
 check(wallet.layers.size()==16 and four_thousand<4.1,"larger wallets leave room for the harvest")
 s.money=194
 advance()
 check(wallet.tower_top()<four_thousand-.5,"buying a farm lowers a mature player's cash tower")
 s.money=2
 advance()
 check(is_equal_approx(old_height,goods.tower_top()),"funding lowers the remaining tower")

 # Exercise helper, pallet and vehicle movement without loading a game.
 pallet.wheat = 1
 cargo.move(farm,"wheat",Vector3(4,1,0),"pallet")
 advance(35)
 check(cargo.piles.pallet.layers==["wheat"],"worker drops on the pallet")
 pallet.wheat = 0
 s.worker_bag.wheat = 1
 cargo.move(farm,"wheat","pallet","worker")
 advance(26)
 check(cargo.piles.worker.layers==["wheat"] and cargo.piles.pallet.layers.is_empty(),"driver takes one")
 farm.driving = true
 farm.tractor.position = Vector3(5,0,1)
 advance(9)
 check(cargo.piles.player.base.origin.distance_to(farm.tractor.position)<2.7,"cargo moves to the rear tray")
 check(not actors.cast[farm.player].tool.visible,"driver stows the sickle")
 farm.driving = false
 farm.player.position = farm.tractor.position
 advance(1)
 for i in range(12):
  farm.player.position.x += .07
  advance()
 check(cargo.piles.player.lean.length()>.05,"upper layers trail a moving carrier")
 check(goods.lean==wallet.lean,"the entire tower bends together")
 advance(60)
 check(cargo.piles.player.lean.length()<.01,"stack settles at rest")

 # Calm mode completes pending effects without mutating the committed state.
 s.market.corn = 0
 cargo.move(farm,"corn","market",buyer)
 actors.action(farm,seller,"serve")
 actors.action(farm,farm.player,"unlock")
 advance(2)
 farm.controls.reduced_motion = true
 advance()
 check(cargo.active_count()==0 and cargo.used.leaf==0 and cargo.held.has(buyer),"calm completes pending sale")
 check(actors.cast[farm.player].body.rotation.is_zero_approx(),"calm skips celebratory tilts")
 cargo.release(buyer)
 s.bag.tomato = 1
 cargo.move(farm,"tomato",Vector3.UP,"player")
 advance()
 check(cargo.used.tomato==1 and cargo.active_count()==0,"calm harvest updates immediately")
 check(actors.voices.is_empty(),"muted effects allocate no voices")

 for key in Performers.NOTES:
  var clip := actors._cue(key)
  check(clip.data.size()>2000 and clip.mix_rate==22050 and clip.get_length()>.04,"synthesized "+key)

 # A restored high-balance save cannot allocate visuals proportional to
 # money. All five types must remain visible even in a huge mixed bag.
 s.bag = {"corn":99990,"tomato":2,"carrot":2,"flour":2,"wheat":4}
 s.money = 1000000000000
 s.market = {"carrot":100}
 pallet.wheat = 48
 advance()
 check(cargo.piles.player.layers.size()==32 and cargo.piles.wallet.layers.size()==32,"bounded extreme stacks")
 for kind in Cargo.PRODUCE: check(kind in cargo.piles.player.layers,"retained "+kind)
 check(cargo.piles.market.layers.size()==100 and cargo.piles.pallet.layers.size()==48,"stock remains countable at both caps")
 check(cargo.piles.market.pose(99).origin.y-cargo.piles.market.base.origin.y<=1.58,"full counter stays below the cashier")
 check(cargo.stack_height()<9.5 and cargo.stack_height()>7.5,"camera height bound")
 farm.controls.reduced_motion = false
 for i in range(32): cargo.move(farm,"cash","player",Vector3.ZERO,5)
 s.money -= 160
 advance()
 check(cargo.active_count()==Cargo.MAX_FLIGHTS,"flight pool is bounded")
 cargo.clear()
 check(cargo.active_count()==0 and cargo.stack_height()==0,"slot transition clears effects")
 check(s.money==999999999840 and s.bag.corn==99990,"animation cancellation preserves accounts")
 check(farm.get_child_count()==node_count,"transfers reuse fixed render nodes")
 print("CARGO_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
