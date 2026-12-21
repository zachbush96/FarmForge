extends RefCounted
# Farm Road freight siding, original CC0-1.0 art. The simulation owns the
# cargo and the clock. Missing a train animation cannot cancel a shipment.
const Models=preload("res://scripts/freight_models.gd")
const RAIL_Z=15.55
const YARD_Z=13.402
const CENTER=2.85
const ENGINE=4.296
const RAIL_TOP=.196
const DRIVERS=.429
const PILOTS=.278
const ARRIVE=.77
const STOP=.96
const LEAVE=.055
const GONE=.24
const MAX_BOXES=32
const COLUMNS=[-.5,.5,-1.5,1.5]
const PUFFS=7
var root:Node3D
var train:Node3D
var body:MeshInstance3D
var platform:MeshInstance3D
var signal_lamp:StandardMaterial3D
var hand:MeshInstance3D
var models:Models
var drivers:MultiMesh
var pilots:MultiMesh
var links:MultiMesh
var cranks:MultiMesh
var crates:MultiMesh
var exhaust:MultiMesh
var timer:=0.
var tier:=0
var last_phase:=-1.
var slots:=0
var onboard:=0
var pending:Array[float]=[]
var fresh:=0
var departing_wait:Array[float]=[]
var limit:=1
var last_offset:=INF

func piece(parent:Node3D,label:String,mesh:Mesh,p:Vector3)->MeshInstance3D:
 var part=MeshInstance3D.new()
 part.mesh=mesh
 part.name=label
 parent.add_child(part)
 part.position=p
 return part

func batch(parent:Node3D,label:String,mesh:Mesh,count:int)->MultiMesh:
 var group=MultiMeshInstance3D.new()
 group.name=label
 parent.add_child(group)
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=count
 group.multimesh=mm
 return mm

func setup(parent:Node3D,spec:Dictionary):
 root=Node3D.new()
 root.name="Freight"
 parent.add_child(root)
 models=Models.new(spec)
 var road=batch(root,"RailBed",models.track(),26)
 for i in range(26):
  road.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(i*4.-50.,0,RAIL_Z)))
 piece(root,"Crossing",models.crossing(),Vector3(-6.,0,RAIL_Z))
 platform=piece(root,"Platform",models.platform(1),Vector3(0,0,YARD_Z))
 var lamp=piece(root,"Signal",models.lens(),Vector3(5.243,2.127,YARD_Z+.484))
 signal_lamp=StandardMaterial3D.new()
 signal_lamp.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 lamp.material_override=signal_lamp
 hand=piece(root,"DepartureHand",models.hand(),Vector3(.602,1.987,YARD_Z+.955))
 train=Node3D.new()
 train.name="Downline"
 root.add_child(train)
 body=piece(train,"Locomotive",models.engine(),Vector3(ENGINE,0,0))
 piece(train,"Flatcar",models.wagon(),Vector3.ZERO)
 drivers=batch(train,"Drivers",models.axle(true),2)
 pilots=batch(train,"WagonAndLeadAxles",models.axle(false),3)
 links=batch(train,"SideRods",models.rod(true),2)
 cranks=batch(train,"PistonRods",models.rod(false),2)
 crates=batch(root,"Parcels",models.crate(),MAX_BOXES*2)
 var puff=SphereMesh.new()
 puff.height=1.
 puff.radius=.5
 puff.radial_segments=7
 puff.rings=3
 var cloud=StandardMaterial3D.new()
 cloud.albedo_color=Color("fff6d8")
 puff.material=cloud
 exhaust=batch(train,"Steam",puff,PUFFS)
 train.get_node("Steam").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tier=1
 slots=0
 onboard=0
 pending.clear()
 departing_wait.clear()
 fresh=0
 last_phase=-1.
 last_offset=INF
 timer=0.
 update(0.,false,1,0,1,0.)

# The workshop can finish a parcel on the same tick that the train ships.
# Call this before input_at() and update() for each committed load receipt.
func arriving(amount:int):
 fresh=clampi(fresh+maxi(0,amount),0,MAX_BOXES)

func input_at()->Vector3:
 # Aim for the next bin on the current tier. The valley itself is translated.
 return root.to_global(dock_position(mini(slots,maxi(0,limit-1))))

func dock_position(i:int)->Vector3:
 return Vector3(CENTER+COLUMNS[i%4]*.872,.673+floori(i/8.)*.373,YARD_Z+(floori(i/4.)%2-.5)*.674)

func wagon_position(i:int)->Vector3:
 return train.position+Vector3(COLUMNS[i%4]*.872,1.046+floori(i/8.)*.373,(floori(i/4.)%2-.5)*.641)

func route(phase:float)->float:
 # Constant deceleration to a full stop. The wrap happens during the dwell.
 if phase>=ARRIVE and phase<STOP:
  var u=(STOP-phase)/(STOP-ARRIVE)
  return -48.*u*u
 if phase>LEAVE and phase<=GONE:
  var u=(phase-LEAVE)/(GONE-LEAVE)
  return 48.*u*u
 return 0.

func roll(dx:float):
 # Axle angles derive directly from wheel travel. Offset crank pins on the
 # far side by a quarter turn and solve each connecting rod's slider height.
 var drive_angle=-dx/DRIVERS
 var pilot_angle=-dx/PILOTS
 var y=RAIL_TOP+DRIVERS
 var x=ENGINE-1.222
 var rotation=Basis(Vector3.BACK,drive_angle)
 for i in range(2):
  drivers.set_instance_transform(i,Transform3D(rotation,Vector3(x+i*1.005,y,0)))
  var side=1. if i==0 else -1.
  var a=drive_angle+PI*.5*i
  var pin=Vector3(x+.18*cos(a),y+.18*sin(a),.817*side)
  links.set_instance_transform(i,Transform3D(Basis.IDENTITY,pin))
  var pitch=asin(.652-pin.y)
  cranks.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,pitch),pin+Vector3(1.005,0,.094*side)))
 var small=Basis(Vector3.BACK,pilot_angle)
 for i in range(3):
  var axle=ENGINE+1.113 if i==2 else (i-.5)*2.615
  pilots.set_instance_transform(i,Transform3D(small,Vector3(axle,RAIL_TOP+PILOTS,0)))

func steam(dt:float,pace:float):
 timer=fposmod(timer+dt*(.57+.692*pace),1.)
 for i in range(PUFFS):
  var u=fposmod(timer+i/float(PUFFS),1.)
  var at=Vector3(ENGINE+1.118-u*u*(.644+pace*1.916),2.896+u*1.158,.082*sin(6.28*u))
  var size=(.123+.346*pace+.106*sin(u*PI))*sin(PI*u)
  var basis=Basis.IDENTITY.scaled(Vector3(1.,1.044,.948)*maxf(.001,size))
  exhaust.set_instance_transform(i,Transform3D(basis,at))
 exhaust.visible_instance_count=PUFFS

func elapse(queue:Array[float],dt:float):
 for i in range(queue.size()-1,-1,-1):
  queue[i]-=dt
  if queue[i]<=0.: queue.remove_at(i)

func place_parcels(phase:float):
 var count=0
 # By the time a train starts to move, every package is on the flatcar.
 # New production after the sale stays at the dock for the following train.
 for i in range(onboard-departing_wait.size()):
  var end=wagon_position(i)
  var pose=Transform3D(Basis.IDENTITY,end)
  if phase<LEAVE:
   var delay=(COLUMNS[i%4]+1.5)*.109+(1-floori(i/4.)%2)*.143
   var layer=floori(i/8.)
   var t=clampf(inverse_lerp(.028*(3-layer)+delay,.423+.03*layer+delay,phase/LEAVE),0.,1.)
   var arc=t*(1.-t)*4.
   pose.origin=dock_position(i).lerp(end,smoothstep(0.,1.,t))+Vector3.UP*(1.03+.134*layer)*arc
   pose.basis=Basis(Vector3.RIGHT,-.371*arc)
  crates.set_instance_transform(count,pose)
  count+=1
 for i in range(slots-pending.size()):
  crates.set_instance_transform(count,Transform3D(Basis.IDENTITY,dock_position(i)))
  count+=1
 crates.visible_instance_count=count

func update(dt:float,motion:bool,level:int,stored:int,capacity:int,phase:float):
 root.visible=level>0
 if not root.visible: return
 var delta=clampf(dt,0.,.1) if is_finite(dt) else 0.
 phase=clampf(phase,0.,1.) if is_finite(phase) else 0.
 level=clampi(level,1,3)
 if tier!=level:
  tier=level
  platform.mesh=models.platform(tier)
 hand.visible=tier==3
 if hand.visible: hand.rotation.z=-TAU*phase if motion else -.73
 var docked=phase>=STOP or phase<=LEAVE
 train.visible=not motion or phase>=ARRIVE or phase<=GONE
 var dx=route(phase) if motion else 0.
 if dx!=last_offset and train.visible:
  train.position=Vector3(CENTER+dx,0,RAIL_Z)
  roll(dx)
  last_offset=dx
 if motion and train.visible:
  steam(delta,sqrt(absf(dx)/48.))
 else:
  exhaust.visible_instance_count=0
 signal_lamp.albedo_color=Color("72ffd1") if docked else Color("ffbb45") if train.visible else Color("ff6850")
 # Hold back the new boxes while the workshop's cargo arcs are airborne.
 # Pending parcels transfer to the outbound consignment on the wrap.
 if motion:
  for i in range(mini(fresh,MAX_BOXES-pending.size())):
   pending.append(.402+i*.045)
  elapse(pending,delta)
  elapse(departing_wait,delta)
 else: pending.clear()
 if not motion or phase>GONE:
  onboard=0
  departing_wait.clear()
 elif last_phase>=STOP and phase<LEAVE:
  onboard=mini(MAX_BOXES,slots+fresh)
  departing_wait.assign(pending)
  pending.clear()
 fresh=0
 # One box per shipment unit at all three capacities. Bound custom lots.
 limit=clampi(capacity,0,MAX_BOXES)
 slots=ceili(float(clampi(stored,0,maxi(0,capacity)))*limit/capacity) if capacity>0 else 0
 if pending.size()>slots: pending.resize(slots)
 if onboard>0 or crates.visible_instance_count!=slots-pending.size():
  place_parcels(phase)
 last_phase=phase
