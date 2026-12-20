extends RefCounted
# Painted hardware in tractor-local metres. Keep the original GLB and sockets.
var wheels=[]
var reel:Node3D
var batches={}
var last:Vector3
const RUBBER="263442"
const ENAMEL="c93624"
const HONEY="ffac28"
const STEEL="42525b"
const CREAM="ffe2a1"

func part(color:String,p:Vector3,size:Vector3,rot=Vector3.ZERO):
 if not batches.has(color): batches[color]=[]
 batches[color].append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))

func finish(farm,parent):
 for color in batches:
  var node=MultiMeshInstance3D.new()
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=BoxMesh.new()
  batch.instance_count=batches[color].size()
  for i in range(batch.instance_count):
   batch.set_instance_transform(i,batches[color][i])
  node.multimesh=batch
  node.material_override=farm.mat(Color(color))
  parent.add_child(node)
 batches.clear()

func disc(farm,parent,p,r,h,color):
 var cap=MeshInstance3D.new()
 var mesh=CylinderMesh.new()
 mesh.radial_segments=14
 mesh.top_radius=r
 mesh.bottom_radius=r
 mesh.height=h
 cap.mesh=mesh
 cap.material_override=farm.mat(Color(color))
 cap.position=p
 cap.rotation.z=PI/2
 parent.add_child(cap)

func setup(farm):
 var car=farm.tractor
 last=car.position
 var model=car.get_child(-1)
 if model is MeshInstance3D: return # retain original fallback
 model.rotation.y=PI
 for w in model.find_children("wheel*","MeshInstance3D",true,false):
  var pivot=Node3D.new()
  car.add_child(pivot)
  pivot.position=car.to_local(w.global_position)
  var rear=pivot.position.z>0
  var radius=.446 if rear else .387
  pivot.position.y=radius
  var side=signf(pivot.position.x)
  w.reparent(pivot,true)
  w.position=Vector3.ZERO
  w.scale*=1.16 if rear else 1.0
  wheels.append([pivot,radius])
  for i in range(14):
   var a=TAU*i/14
   part(RUBBER,Vector3(0,cos(a),sin(a))*(radius-.037),Vector3(.35,.074,.105),Vector3(a,0,.06))
  finish(farm,pivot)
  disc(farm,pivot,Vector3(.184*side,0,0),radius*.58,.039,CREAM)
  disc(farm,pivot,Vector3(.213*side,0,0),radius*.36,.05,ENAMEL)
  disc(farm,pivot,Vector3(.244*side,0,0),.061,.024,HONEY)
 reel=Node3D.new()
 car.add_child(reel)
 reel.position=Vector3(0,.327,-1.41)
 disc(farm,reel,Vector3.ZERO,.073,2.34,STEEL)
 for i in range(5):
  var a=TAU*i/5
  var offset=Vector3(0,cos(a),sin(a))
  part(HONEY,offset*.249,Vector3(2.15,.055,.055),Vector3(a,0,0))
  for x in [-.98,0,.98]:
   part(HONEY,offset*.125+Vector3.RIGHT*x,Vector3(.04,.25,.042),Vector3(a,0,0))
 finish(farm,reel)
 for s in [-1,1]:
  disc(farm,car,Vector3(1.1*s,.327,-1.41),.289,.081,ENAMEL)
  part(STEEL,Vector3(.36*s,.365,-1.03),Vector3(.09,.11,.69),Vector3(.11,0,0))
  part(ENAMEL,Vector3(.694*s,.982,.65),Vector3(.45,.095,.78))
  for end in [-1,1]:
   part(ENAMEL,Vector3(.694*s,.875,.65+.46*end),Vector3(.45,.095,.27),Vector3(.78*end,0,0))
  part(HONEY,Vector3(.56*s,1.12,-.455),Vector3(.04,.08,.85))
  part(STEEL,Vector3(.398*s,1.18,-.949),Vector3(.232,.212,.106))
  part("fff2bb",Vector3(.398*s,1.18,-1.011),Vector3(.18,.15,.046))
  part("ad6028",Vector3(.398*s,.902,1.042),Vector3(.047,.276,.414))
 part("874126",Vector3(0,.776,1.04),Vector3(.836,.078,.435))
 for y in [.866,.991]: part("d99844",Vector3(0,y,1.238),Vector3(.82,.087,.05))
 part(STEEL,Vector3(0,.997,-.938),Vector3(.504,.54,.09))
 for i in range(5):
  part(CREAM,Vector3(0,.793+i*.099,-.99),Vector3(.451,.037,.035))
 part(ENAMEL,Vector3(0,1.396,-.433),Vector3(.85,.095,.79))
 part(CREAM,Vector3(0,1.45,-.433),Vector3(.112,.036,.8))
 part(STEEL,Vector3(0,1.189,.069),Vector3(.065,.498,.065),Vector3(.36,0,0))
 var steering=MeshInstance3D.new()
 var rim=TorusMesh.new()
 rim.inner_radius=.18
 rim.outer_radius=.228
 rim.rings=16
 rim.ring_segments=6
 steering.mesh=rim
 steering.position=Vector3(0,1.423,.145)
 steering.rotation.x=.73
 steering.material_override=farm.mat(Color(RUBBER))
 car.add_child(steering)
 finish(farm,car)

func tick(farm,dt):
 var car=farm.tractor
 var distance=(car.position-last).dot(-car.basis.z)
 last=car.position
 if not farm.driving or not reel: return
 distance=clampf(distance,-dt*9,dt*9)
 for wheel in wheels: wheel[0].rotate_x(-distance/wheel[1])
 reel.rotate_x(-dt*3-distance*1.25)
