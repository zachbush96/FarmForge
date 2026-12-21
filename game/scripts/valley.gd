extends RefCounted
# Only the property in view has actors, terrain, a dispatcher and a shop.
# A distant local origin keeps the home scene intact during an excursion.
const ORIGIN=Vector3(0,0,-180)
const START=Vector3(-1,0,.7)
const COUNTER=Vector3(-5,0,6)
const TILL=Vector3(-1.75,0,6)
const WOOD=Vector3(7.1,0,5.9)
const COLORS=["eb613c","454ca2","268873","dfae3b","9155a8","2287b0","bf4976","729f43"]
const Cat=preload("res://systems/farm_catalog.gd")
const Art=preload("res://scripts/valley_art.gd")
const Kit=preload("res://scripts/valley_kit.gd")
const Workshop=preload("res://scripts/workshop.gd")
const Freight=preload("res://scripts/freight_art.gd")
const Pads=preload("res://scripts/stations.gd")
const Shop=preload("res://scripts/storefront.gd")
const AREAS=[
 ["market",-5.,3.45,1.46,1.06,"Sell"],
 ["cash",-1.75,3.45,1.12,1.01,"Till"],
 ["press",2.55,3.45,1.44,1.07,"Workshop"],
 ["feed",2.55,3.45,1.44,1.07,"IN"],
 ["pallet",7.1,3.45,1.43,1.05,"Pick up"],
 ["crew",-9.25,3.45,1.48,1.13,"Picker"],
 ["haul",10.86,3.45,1.37,1.10,"Truck"],
 ["shop",-9.10,8.65,1.43,1.10,"Faster sales"],
 ["bank",-1.85,8.72,1.34,1.10,"Auto deposit"],
 ["water",10.50,8.05,1.45,1.04,"Water tower"],
 ["manager",4.32,8.03,1.48,1.01,"Manager"],
 ["rail",-1.55,11.04,1.43,.92,"Freight line"],
 ["dock",-1.55,11.04,1.43,.92,"Train"],
 ["land",0.,0.,2.02,1.16,"More plots"]
]
var root:Node3D
var art
var works
var kit
var train
var shop
var pads
var lot
var hand_nodes=[]
var worker_age=[]
var employees=[]
var blueprints=[]
var building_start=0
var tractor_home:Transform3D
var was_home=[]
var home_actors=[]
var van_target=0.
var active=false
var order_toast=""
var toast_time=0.
var land_focus=0.
var old_boundary=Vector3.ZERO
var lock:MeshInstance3D

func enter(farm):
 lot=farm.sim.road.current
 root=Node3D.new()
 root.name="FarmRoad"+str(lot.spec.number)
 root.position=ORIGIN
 farm.add_child(root)
 building_start=farm.buildings.size()
 tractor_home=farm.tractor.transform
 for node in farm.troupe.cast:
  if node!=farm.player:
   home_actors.append(node)
   was_home.append(node.visible)
   node.hide()
 farm.shop.label_anchor.hide()
 farm.garden_shop.label_anchor.hide()
 farm.stations.ranger.hide()
 farm.player.position=ORIGIN+START
 farm.tractor.position=ORIGIN+Vector3(-11.75,0,-.34)
 farm.tractor.rotation.y=-1.3
 farm.tractor.visible=farm.sim.tractor
 art=Art.new()
 art.setup(root,lot.spec)
 works=Workshop.new()
 works.setup(root,lot.spec)
 kit=Kit.new()
 kit.setup(farm,root,works)
 shop=Shop.new()
 shop.setup(farm,false,lot,ORIGIN+COUNTER)
 shop.seller.position=ORIGIN+Vector3(-7.08,0,4.78)
 shop.restore(farm)
 lock=MeshInstance3D.new()
 lock.mesh=preload("res://scripts/garden.gd").new().padlock()
 root.add_child(lock)
 lock.scale=Vector3.ONE*.81
 for a in AREAS:
  blueprints.append({"id":a[0],"position":ORIGIN+Vector3(a[1],0,a[2]),"half":Vector2(a[3],a[4]),"title":a[5],"buy":a[0] in Cat.LOCAL})
 active=true
 pads=Pads.new()
 refresh(farm,true)
 farm.cargo.enter_valley(farm,lot,ORIGIN,Art.harvest_mesh(lot.spec.kind),Kit.product_mesh(lot.spec))
 pads.setup(farm)
 farm.orchard.frame_farm(farm,0.,true,true)
 farm.orchard.tick_contacts(farm)
 workers(farm,0.)
 drive(0.,false)
 farm.notice=lot.spec.name+"  •  "+lot.spec.crop
 farm.controls.remaining=2.

func leave(farm):
 if not active: return
 active=false
 farm.cargo.leave_valley()
 farm.buildings.resize(building_start)
 farm.tractor.transform=tractor_home
 for i in range(home_actors.size()):
  if is_instance_valid(home_actors[i]): home_actors[i].visible=was_home[i]
 for node in hand_nodes+employees+shop.line+[shop.seller]:
  farm.troupe.cast.erase(node)
  node.queue_free()
 shop.label_anchor.queue_free()
 pads.restore()
 for pad in pads.pads.values(): pad.root.queue_free()
 pads.ranger.queue_free()
 root.queue_free()
 farm.stations.ranger.hide()

func refresh(farm,snap:bool=false):
 var calm=farm.controls.reduced_motion
 works.refresh(lot.levels,snap or calm)
 kit.refresh(lot.levels,snap or calm)
 if lot.levels.rail and not train:
  train=Freight.new()
  train.setup(root,lot.spec)
  train.update(0.,not calm,lot.levels.rail,lot.freight,lot.rail_limit(),lot.rail_clock/lot.rail_time())
 lot.ensure_hands()
 while hand_nodes.size()<lot.levels.crew:
  var i=hand_nodes.size()
  var n=farm.troupe.actor(farm,Color(COLORS[i]),"worker")
  n.position=ORIGIN+lot.hands[i].position
  hand_nodes.append(n)
  worker_age.append(2. if snap or calm else 0.)
  if not snap: pads.burst(farm,n.position,Color("ffdb72"),true)
 if lot.levels.manager and employees.is_empty():
  var manager=farm.troupe.actor(farm,Color("307b71"),"seller")
  manager.position=ORIGIN+Vector3(-10.04,0,6.97)
  manager.rotation.y=PI-.9
  employees.append(manager)
  if not snap: pads.burst(farm,manager.position,Color("a5ffbd"),true)
 for blueprint in blueprints:
  if blueprint.id=="land": blueprint.position=ORIGIN+lot.extend_at()
 lock.visible=lot.levels.land<3
 lock.position=lot.extend_at()+Vector3(0,1.12,-1.16)
 art.update_field(lot.growth,lot.spec.open_rows,not calm,0.)

func bounds(pos:Vector3)->Vector3:
 var edge=lot.width()
 return ORIGIN+(pos-ORIGIN).clamp(Vector3(-edge,0,lot.north()),Vector3(edge,0,12))

func position(id:String)->Vector3:
 for b in blueprints:
  if b.id==id: return b.position
 return ORIGIN+START

func available(id:String)->bool:
 match id:
  "pallet": return lot.levels.crew>0
  "feed": return lot.levels.press>0
  "market","cash": return true
  "press": return lot.levels.press==0
  "rail": return not lot.levels.rail and lot.dependencies(id).is_empty()
  "dock": return lot.levels.rail>0
  _: return lot.dependencies(id).is_empty()

func station_at(pos:Vector3)->String:
 for b in blueprints:
  var off=pos-b.position
  if absf(off.x)>b.half.x or absf(off.z)>b.half.y: continue
  var p=Vector2(absf(off.x),absf(off.z))-b.half+Vector2.ONE*.34
  if p.max(Vector2.ZERO).length_squared()<=.1156 and available(b.id): return b.id
 return ""

func tap(hit:Vector3)->Vector3:
 var near=station_at(hit)
 if near!="": return position(near)
 var p=hit-ORIGIN
 if p.distance_to(COUNTER)<1.68: return position("market")
 if p.distance_to(TILL)<1.23: return position("cash")
 if p.distance_to(WOOD)<1.6: return position("pallet")
 if p.distance_to(works.sites.press.position)<1.85: return position("feed")
 if train and p.z>12. and p.x>=-.8 and p.x<=6.5: return position("dock")
 return bounds(hit)

func station_total(id:String)->int:
 match id:
  "dock": return lot.freight
  "market","feed": return lot.pack.harvest
  "cash": return lot.cash
  "pallet": return lot.pallet.harvest
 return 0

func hint(farm,id:String)->String:
 if id in Cat.LOCAL:
  var due=farm.sim.road.remaining(id)
  if farm.station_latched and farm.station_success: return "Upgrade ready  •  step away"
  if farm.station_latched: return "%s saved  •  %s left"%[Cat.money(lot.paid.get(id,0)),Cat.money(due)]
  return "%s  •  %s left"%[Cat.TITLES[id],Cat.money(due)]
 match id:
  "dock": return "%d/%d crates   •   Train in %ds"%[lot.freight,lot.rail_limit(),ceili(lot.rail_time()-lot.rail_clock)]
  "cash": return "Collect "+Cat.exact(lot.cash) if lot.cash else "Till clear  •  "+str(lot.units())+" to sell"
  "market":
   if lot.units()>=lot.STOCK_LIMIT: return "Stand full  •  selling"
   if lot.pack.harvest: return "Unloading  •  %d left"%lot.pack.harvest
   return "Selling %d  •  %s each"%[lot.units(),Cat.money(lot.price_raw())] if lot.units() else "%s  •  %s each"%[lot.spec.crop,Cat.money(lot.price_raw())]
  "feed":
   if lot.hopper>=lot.HOPPER_LIMIT: return "Workshop full"
   if lot.hopper==1 and not lot.pack.harvest: return "One more crop makes "+lot.spec.product
   return "%d in  •  %s worth %s"%[lot.hopper,lot.spec.product,Cat.money(lot.price_made())]
  "pallet":
   if lot.pack.harvest>=farm.sim.capacity: return "Full  •  visit the market"
   return "Pallet  •  "+Cat.count(lot.pallet.harvest,"crop")+" ready"
 return ""

func views(farm)->Array:
 var result=[]
 for source in blueprints:
  var b=source.duplicate()
  var id=b.id
  var here=id==farm.station_id
  b.visible=available(id)
  b.amount=farm.sim.road.remaining(id) if b.buy else station_total(id)
  b.progress=0.
  b.intent=0.
  b.latched=here and farm.station_latched
  b.detail=hint(farm,id) if here else ""
  if b.buy:
   if lot.price(id): b.progress=1.-float(b.amount)/lot.price(id)
   if here and not b.latched: b.intent=clampf(farm.station_dwell/farm.PURCHASE_DWELL,0.,1.)
  elif id=="dock" and lot.levels.rail:
   b.title="%ds"%ceili(lot.rail_time()-lot.rail_clock)
   b.progress=lot.rail_clock/lot.rail_time()
  elif id=="feed":
   b.amount=lot.hopper
   if lot.hopper>=2 and lot.work_time()>0: b.progress=lot.work_clock/lot.work_time()
  elif here and farm.station_total: b.progress=clampf(float(farm.station_volume)/farm.station_total,0.,1.)
  result.append(b)
 return result

func guide(farm)->String:
 var ui=farm.controls
 var s=farm.sim
 var here=farm.station_id
 if here!="":
  if here in Cat.LOCAL: return hint(farm,here)
  if here=="dock": return hint(farm,here)
  if here=="cash" and (lot.cash or lot.units()): return hint(farm,here)
  if here in ["market","feed"] and lot.pack.harvest: return hint(farm,here)
  if here=="pallet" and lot.pallet.harvest and lot.pack.harvest<s.capacity: return hint(farm,here)
 var n=lot.pack.harvest
 if n and (n>=s.capacity or n>=maxi(8,s.capacity/2) or farm.player.position.z-ORIGIN.z>.7):
  if lot.levels.press and lot.route=="smart" and lot.hopper<5 and (n+lot.hopper)>=2:
   return ui.goal_at(position("feed"),"Make "+lot.spec.product+"  •  "+Cat.money(lot.price_made()))
  return ui.goal_at(position("market"),"Sell %d  •  %s each"%[n,Cat.money(lot.price_raw())])
 if not lot.levels.bank and lot.cash and (not n or lot.cash>lot.price_raw()*12):
  return ui.goal_at(position("cash"),"Collect "+Cat.money(lot.cash))
 if not n and lot.pallet.harvest>=5 and (not lot.levels.haul or lot.route=="hold"): return ui.goal_at(position("pallet"),"Load the pickers’ harvest")
 if not n and not lot.levels.crew and s.money>=s.road.remaining("crew"):
  return ui.goal_at(position("crew"),"Hire your first picker  •  "+Cat.money(s.road.remaining("crew")))
 if not n and lot.levels.crew and not lot.levels.haul and s.money>=s.road.remaining("haul"):
  return ui.goal_at(position("haul"),"Automate deliveries  •  "+Cat.money(s.road.remaining("haul")))
 if not n and s.road.farms.back()==lot and lot.requirement()=="" and s.money>=s.road.remaining("deed"):
  return "Next farm ready  •  open the map"
 var at=farm.player.position-ORIGIN
 var nearest=INF
 var best=-1
 for i in range(lot.open_count()):
  if lot.growth[i]<1. or lot.reserved.has(i): continue
  var d=at.distance_squared_to(lot.position(i))
  if d<nearest:
   nearest=d
   best=i
 if best>=0: return ui.goal_at(ORIGIN+lot.position(best),"Pick "+lot.spec.crop.to_lower()+"  •  "+lot.spec.name)
 if n: return ui.goal_at(position("market"),"Take the harvest to Sell")
 return "Growing  •  "+lot.spec.name

func interact(farm,id:String)->int:
 var n=0
 var batch=maxi(1,ceili(farm.station_total/32.))
 match id:
  "market","feed": n=lot.send(id=="feed",batch)
  "cash": n=lot.collect(farm.sim,maxi(3,ceili(maxi(farm.station_total,lot.cash)/18.)))
  "pallet": n=lot.pickup(farm.sim.capacity,batch)
 if n:
  farm.troupe.action(farm,farm.player,"cash" if id=="cash" else "deposit")
  pads.pulse(id)
  farm.station_volume+=n
  if id=="cash": farm.notice="+"+Cat.money(farm.station_volume)+" collected"
 return n

func harvest(farm,radius:float):
 var pos=farm.player.position-ORIGIN
 # The grid is regular. Only inspect cells within reach of the player.
 var h=(lot.spec.cols-1)*.5
 var low=maxi(0,ceili((-pos.z-2.-radius)/1.8))
 var high=mini(lot.spec.open_rows-1,floori((-pos.z-2.+radius)/1.8))
 var from=maxi(0,ceili((pos.x-radius)/1.8+h))
 var to=mini(lot.spec.cols-1,floori((pos.x+radius)/1.8+h))
 for z in range(low,high+1):
  for x in range(from,to+1):
   var i=z*lot.spec.cols+x
   if pos.distance_squared_to(lot.position(i))<radius*radius: lot.cut(i,farm.sim.capacity)

func workers(farm,dt:float):
 for i in range(hand_nodes.size()):
  var actor=hand_nodes[i]
  var hand=lot.hands[i]
  var to=hand.position+ORIGIN
  var d=to-actor.position
  if d.length_squared()>.000001: actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-d.x,-d.z),1.-exp(-dt*15.))
  actor.position=to
  if worker_age[i]<.6:
   worker_age[i]+=dt
   var t=1. if farm.controls.reduced_motion else minf(1.,worker_age[i]/.6)
   actor.scale=Vector3.ONE*maxf(.02,1.-(1.-t)*(1.-t)*cos(t*5.))
   actor.position.y+=.32*sin(PI*t)
 if employees:
  employees[0].rotation.y=PI-.75+(.18*sin(farm.elapsed*1.8) if not farm.controls.reduced_motion else 0.)

func drive(dt:float,motion:bool):
 if not lot.levels.haul: return
 var van=works.van
 var p=lot.truck_trip
 var dest=2.55 if lot.truck_mode=="press" else -5.
 var left=smoothstep(.0,1.84,p)*(1.-smoothstep(2.5,4.52,p)) if motion else 0.
 var turn=smoothstep(1.81,2.56,p)*(1.-smoothstep(4.5,5.,p))
 van.position=Vector3(lerpf(8.8,dest,left),.043,.64+sin(left*PI)*.27)
 van.rotation.y=PI*.5+PI*turn if motion else PI*.5

func receipts(farm):
 for r in lot.events:
  match r.id:
   "cut":
    var actor=farm.player if r.hand<0 else hand_nodes[r.hand]
    farm.troupe.action(farm,actor,"harvest")
    farm.cargo.move(farm,"harvest",ORIGIN+lot.position(r.index)+Vector3.UP,"player" if r.hand<0 else "pallet")
   "send":
    farm.cargo.move(farm,"harvest","pallet" if r.driver else "player",kit.input_at() if r.press else "market",r.amount)
    pads.pulse("feed" if r.press else "market")
   "pickup": farm.cargo.move(farm,"harvest","pallet","player",r.amount)
   "made":
    farm.cargo.move(farm,"parcel",kit.output_at(),"market",r.amount)
    if not farm.controls.reduced_motion: farm.troupe.play(farm,"deposit")
   "load":
    if train:
     train.arriving(r.amount)
     farm.cargo.move(farm,"parcel",kit.output_at(),train.input_at(),r.amount)
   "train":
    if train:
     pads.pulse("dock")
     order_toast="Train  •  %s  +%s"%[Cat.count(r.amount,"crate"),Cat.money(r.revenue)]
     toast_time=2.6
     farm.cargo.move(farm,"cash",train.input_at(),"till",r.revenue)
     farm.troupe.play(farm,"buy")
   "cash":
    if farm.player.position.distance_to(ORIGIN+TILL)<13.:
     farm.cargo.move(farm,"cash","till","player",r.amount)
    pads.pulse("cash")
   "sale":
    for i in range(r.amount): shop.handoff(farm,r.kind)
   "bonus":
    order_toast=r.title+"  +"+Cat.money(r.amount)
    toast_time=2.4
    farm.cargo.move(farm,"cash",ORIGIN+COUNTER+Vector3.UP*1.85,"till",r.amount)
    pads.burst(farm,ORIGIN+TILL,Color("ffca5e"))
    farm.troupe.play(farm,"buy")
 lot.events.clear()

func tick(farm,dt:float):
 var calm=farm.controls.reduced_motion
 toast_time=maxf(0.,toast_time-dt)
 workers(farm,dt)
 drive(dt,not calm)
 works.tick(dt,not calm,lot.hopper>=2 and lot.space_for_goods()>0)
 kit.tick(dt,not calm)
 receipts(farm)
 if train:
  train.update(dt,not calm,lot.levels.rail,lot.freight,lot.rail_limit(),lot.rail_clock/lot.rail_time())
 art.set_farmer(farm.player.position-ORIGIN)
 art.update_field(lot.growth,lot.spec.open_rows,not calm,dt)
 farm.rig.tick(farm,dt)
 farm.orchard.frame_farm(farm,dt,calm,false)
 farm.orchard.tick_contacts(farm)
 farm.reveal_actors()
 shop.tick(farm,dt)
 pads.tick(farm,dt)
