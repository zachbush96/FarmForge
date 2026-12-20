extends RefCounted
# Cider Hollow. Geometry is decorative, harvest boundaries stay in simulation.
var rng := RandomNumberGenerator.new()
var patches := {}
var focus := Vector3.ZERO
const VIEW = Vector3(6, 24, 27)

func oval(center:Vector3, radii:Vector3, tint:String, yaw:float=0.0):
 if not patches.has(tint): patches[tint]=[]
 patches[tint].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(radii),center))

func flush(farm):
 var shape=SphereMesh.new()
 shape.radial_segments=9
 shape.rings=4
 shape.radius=1
 shape.height=2
 var disk=CylinderMesh.new()
 disk.radial_segments=14
 disk.top_radius=.97
 disk.bottom_radius=1
 disk.height=2
 for tint in patches:
  var group=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=disk if patches[tint][0].basis.y.length()<0.09 else shape
  mm.instance_count=patches[tint].size()
  for i in range(mm.instance_count): mm.set_instance_transform(i,patches[tint][i])
  group.multimesh=mm
  group.material_override=farm.mat(Color(tint))
  if patches[tint][0].basis.y.length()<0.09:
   group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  farm.add_child(group)
 patches.clear()

func lane(points:Array,width:float):
 for i in range(1,points.size()):
  var a:Vector2=points[i-1]
  var b:Vector2=points[i]
  var steps=ceili(a.distance_to(b)*2.0)
  for j in range(steps):
   var p=a.lerp(b,float(j)/steps)
   var r=width*rng.randf_range(0.97,1.05)
   oval(Vector3(p.x,-0.047,p.y),Vector3(r,0.044,r),"dfb878",rng.randf())
   for k in range(2):
    oval(Vector3(p.x+rng.randf_range(-r,r),-0.004,p.y+rng.randf_range(-r,r)),Vector3(rng.randf_range(.07,.19),.009,.07),"eccd91" if k else "cfa269",rng.randf())

func grove(x:float,z:float,h:float):
 oval(Vector3(x,0,z),Vector3(.14,h*.63,.14),"85533a")
 for i in range(4):
  var a=i*TAU/3
  var p=Vector3(x,h*.64,z)
  if i==3: p.y+=h*.22
  else: p+=Vector3(cos(a),0,sin(a))*h*.21
  oval(p,Vector3(.34,.36,.33)*h,["498460","589451","639944","91b444"][i],a)
  if i<3:
   oval(p+Vector3(.08,0,.31)*h,Vector3.ONE*.12,"ee7541")
 oval(Vector3(x,-.042,z),Vector3(1.65,.03,1.5),"65964e")

func blossoms(x:float,z:float):
 for i in range(6):
  var p=Vector3(x+rng.randf_range(-.68,.68),0,z+rng.randf_range(-.38,.38))
  oval(p,Vector3(.17,.18,.1),"629d49",rng.randf()*PI)
  oval(p+Vector3.UP*.2,Vector3(.082,.066,.082),"fff2bf" if i%3 else "ffa446")

func place(farm,id:String,x:float,z:float,s:float):
 var node=farm.asset_model(id,farm,s)
 if node:
  node.position=Vector3(x,0,z)
  if id!="fence": farm.register_building(node)

# One shared mesh per species with repeated stalks grouped by material.
# The root of each tuft still follows the original growth and harvest state.
func thicken(farm):
 var meshes={}
 for i in range(farm.crops.size()):
  var root=farm.crops[i]
  var kind=farm.sim.crops[i].type
  var source=root.get_child(-1)
  if source is MeshInstance3D: continue # procedural fallback
  if not meshes.has(kind):
   var groups={}
   for piece in source.find_children("*","MeshInstance3D",true,false):
    var local=root.global_transform.affine_inverse()*piece.global_transform
    for surface in range(piece.mesh.get_surface_count()):
     var paint=piece.get_active_material(surface)
     if not groups.has(paint):
      var st=SurfaceTool.new()
      st.begin(Mesh.PRIMITIVE_TRIANGLES)
      st.set_material(paint)
      groups[paint]=st
     for row in [-1,0,1]:
      for col in [-1,0,1]:
       if row==0 and col!=0: continue
       var offset=Vector3(col*.54,0,row*.5)
       var tr=Transform3D(Basis(Vector3.UP,col*.42+row*.23),offset)
       tr.basis=tr.basis.scaled(Vector3.ONE*(1-.08*absf(col)))
       groups[paint].append_from(piece.mesh,surface,tr*local)
   if groups.is_empty(): continue
   var combined=ArrayMesh.new()
   for st in groups.values(): st.commit(combined)
   meshes[kind]=combined
  var tuft=MeshInstance3D.new()
  tuft.mesh=meshes[kind]
  tuft.rotation.y=rng.randf_range(-.21,.21)
  tuft.scale.y=rng.randf_range(.85,1.06)
  root.add_child(tuft)
  source.queue_free()

func setup(farm,sun,env):
 rng.seed=4251
 env.ambient_light_color=Color("c8e1ec")
 env.ambient_light_energy=.45
 sun.light_color=Color("ffedcf")
 sun.light_energy=.36
 sun.rotation_degrees=Vector3(-48,-34,0)
 sun.directional_shadow_max_distance=65
 sun.shadow_blur=1.5
 farm.floor_mesh.mesh.size=Vector3(126,.5,126)
 farm.floor_mesh.material_override=farm.mat(Color("89b957"))
 lane([Vector2(-40,9),Vector2(-7,6.3),Vector2(-4,6.8),Vector2(1,5.5),Vector2(6,5),Vector2(32,9)],1.65)
 lane([Vector2(-7,6),Vector2(-5,3.2),Vector2(-8.5,1),Vector2(-8.5,-6),Vector2(-5,-9),Vector2(7,-8)],.91)
 lane([Vector2(-6,3),Vector2(-1,3.4),Vector2(5,2.9),Vector2(8,0),Vector2(8,-7)],.79)
 for z in [-5,-3,-1,1]:
  for x in [-4,2]:
   for j in range(-4,5):
    var p=Vector3(x+j*.59,-.054,z)
    oval(p,Vector3(.69,.12,.92),"85503c")
    oval(p+Vector3.UP*.02,Vector3(.55,.12,.76),"9a6041" if j%2 else "a86b45")
 for x in [-11,-9,-7,-5,-3,1,3,5,7,9,11]:
  place(farm,"fence",x,11.8,1.08)
  place(farm,"fence",x,-11.8,1.08)
 for side in [-1,1]:
  for j in range(-9,10):
   if j==3 or j==4: continue
   grove(side*rng.randf_range(13.8,16.8),j*2.5,rng.randf_range(2.3,4.35))
   grove(j*3,side*rng.randf_range(15,18),rng.randf_range(2.7,4.8))
   oval(Vector3(j*4,0,side*24),Vector3(8,rng.randf_range(1,5),7),"76a455")
   oval(Vector3(side*23,0,j*4),Vector3(7,rng.randf_range(1,5),7),"76a455")
 for p in [Vector2(-11,-7),Vector2(-11,2),Vector2(11,-4),Vector2(3,-10),Vector2(-12.7,10)]:
  grove(p.x,p.y,3.4)
  blossoms(p.x+.9,p.y+.66)
 for p in [Vector2(-8.6,4.5),Vector2(-5,9.5),Vector2(3,7.7),Vector2(1.8,4),Vector2(-7.7,-3),Vector2(5.8,-2),Vector2(7,8),Vector2(-1,-6.7),Vector2(-3,10.9)]:
  blossoms(p.x,p.y)
 for j in range(220):
  var x=rng.randf_range(-15,15)
  var z=rng.randf_range(-13,13)
  if x>-7.5 and x<5.5 and z>-6 and z<2: continue
  oval(Vector3(x,-.043,z),Vector3(.34,.016,.15),"98c35a" if j%2 else "7eae51",rng.randf())
 place(farm,"small_barn",8,-8,1.5)
 place(farm,"farmhouse",-4,-10,1.26)
 place(farm,"storage_shed",-11,-2.7,1.24)
 flush(farm)
 thicken(farm)
 farm.camera.size=14.2
 focus=farm.player.position*.68
 farm.camera.position=focus+VIEW
 farm.camera.look_at(focus)

func tick(farm,delta):
 focus=focus.lerp(farm.player.position*.72+farm.velocity*.13,1-exp(-5.4*delta))
 farm.camera.position=focus+VIEW
