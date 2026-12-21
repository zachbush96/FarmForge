extends RefCounted
# Cider Hollow scenery, CC0-1.0. The simulation owns all plots and upgrades.
const Garden=preload("res://scripts/garden.gd")
const GATE=Vector3(-1,0,-7.45)
const ROWS=[1,-1,-3,-5,-10,-12,-14,-16]
const REVEAL_DURATION=2.05
const VIEW_DISTANCE=36.0
var focus:=Vector3.ZERO
var poses:Dictionary={}
var plants:Array[MeshInstance3D]=[]
var ages:Array[float]=[]
var beds:Array[MeshInstance3D]=[]
var rails:Array[MeshInstance3D]=[]
var survey:Node3D
var lock:MeshInstance3D
var glints:MultiMeshInstance3D
var current_sim
var unlocked:=false
var reveal:=0.0
var gate_look:=false
var hire_look:=false
var previous_arrival:=2.0
var camera_lift:=1.56
var irrigation:=0
var heads:Array[MeshInstance3D]=[]
var spray:MultiMeshInstance3D
var water_time:=0.0
var contacts:=MultiMesh.new()

func mesh(parent:Node3D,model:Mesh,p:=Vector3.ZERO)->MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=model
 parent.add_child(node)
 node.position=p
 return node

func particles(parent:Node3D,shape:Mesh,material:Material,palette:Array,n:int)->MultiMeshInstance3D:
 var group=MultiMeshInstance3D.new()
 group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=shape
 mm.instance_count=n
 for i in range(n): mm.set_instance_color(i,Color(palette[i%palette.size()]))
 mm.visible_instance_count=0
 group.multimesh=mm
 var ink=material.duplicate()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 group.material_override=ink
 parent.add_child(group)
 return group

func house(farm,id:String,x:float,z:float,amount:float):
 var node=farm.asset_model(id,farm,amount)
 if node:
  node.position=Vector3(x,0,z)
  farm.register_building(node)

# Reuse the painted cob and wheat meshes, preserving their original materials.
# Each cluster is one plot. Harvesting one section leaves a clean gap in its row.
func grain(root:Node3D,source:Node3D,kind:String)->ArrayMesh:
 var groups={}
 var corn=kind=="corn"
 for piece in source.find_children("*","MeshInstance3D",true,false):
  var local=root.global_transform.affine_inverse()*piece.global_transform
  for i in range(piece.mesh.get_surface_count()):
   var material=piece.get_active_material(i)
   if not groups.has(material):
    var surface=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(material)
    groups[material]=surface
   for row in [-1,1]:
    for col in ([-1,1] if corn else [-1,0,1]):
     var offset=Vector3(col*(.41 if corn else .55),0,row*.311)
     var tr=Transform3D(Basis(Vector3.UP,col*.29+row*.26),offset)
     tr.basis=tr.basis.scaled(Vector3(1.06,1.06,1.0) if corn else Vector3(.91,.96,.91))
     groups[material].append_from(piece.mesh,i,tr*local)
 var model=ArrayMesh.new()
 for surface in groups.values(): surface.commit(model)
 return model

func prepare_fields(farm,brush):
 var strip=brush.bed()
 for z in ROWS:
  var bed=mesh(farm,strip,Vector3(-1,0,z))
  bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  beds.append(bed)
 var all_data=farm.sim.crops
 for i in range(farm.crops.size()):
  var root=farm.crops[i]
  var kind=all_data[i].type
  var source=root.get_child(-1)
  if not poses.has(kind):
   var mature:ArrayMesh
   if kind in ["corn","wheat"] and not source is MeshInstance3D:
    mature=grain(root,source,kind)
   if mature==null or mature.get_surface_count()==0: mature=brush.growing(kind,2)
   poses[kind]=[brush.growing(kind,0),brush.growing(kind,1),mature]
  for old in root.get_children():
   old.hide()
   old.queue_free()
  plants.append(mesh(root,poses[kind][2]))
  ages.append(1.0)
 survey=brush.preview(farm)
 var rail=brush.rail()
 for i in range(12):
  rails.append(mesh(farm,rail,Vector3((i-5.5)*2.075,0,-8.8)))
 lock=mesh(farm,brush.padlock())
 glints=particles(farm,brush.shapes["timber"],brush.paint,["ffe585","fff8c9","ffad40","8ce5cd"],48)

func prepare_water(farm,brush):
 brush.put("bud",Vector3(0,.08,0),Vector3(.131,.17,.131),"38625e")
 brush.put("penny",Vector3(0,.194,0),Vector3(.057,.19,.057),"88baac")
 brush.put("penny",Vector3(0,.313,0),Vector3(.128,.078,.128),"1d6161")
 brush.put("penny",Vector3(0,.372,0),Vector3(.11,.056,.11),"fcb248")
 var fitting=brush.bake()
 for z in ROWS:
  for x in [-7.16,5.16]:
   var head=mesh(farm,fitting,Vector3(x,0,z))
   head.hide()
   heads.append(head)
 spray=particles(farm,brush.shapes["leaf"],brush.paint,["52dbf5","c5ffff","69e9ff"],heads.size()*5)

func tick_water(farm,dt:float,calm:bool):
 var level=farm.sim.level("irrigation") if farm.sim.has_method("level") else 0
 if level==0 and irrigation==0: return
 if level>irrigation: water_time=0.0
 irrigation=level
 var count=0
 var drops=spray.multimesh
 var arc_length=1.22+.73*level
 water_time=fmod(water_time+dt,4.8)
 for i in range(heads.size()):
  var head=heads[i]
  head.visible=level>0 and beds[i/2].visible
  if not head.visible or calm: continue
  var phase=water_time-.13*(i/2)
  if phase<=0.0 or phase>=1.54: continue
  var side=1 if i%2==0 else -1
  var reach=arc_length*(.59+.41*sin(phase*2.52))
  for j in range(5):
   var t=fmod(phase*1.7+j*.2,1.0)
   if phase<t*.47 or phase>1.0+t*.47: continue
   var center=head.position+Vector3(t*reach*side,.37*(1.0-t)+sin(PI*t)*1.49,sin(phase*4.8)*t*.4)
   var shape=Basis(Vector3.FORWARD,t*2.12*side).scaled_local(Vector3(.07,.129,.07))
   drops.set_instance_transform(count,Transform3D(shape,center))
   count+=1
 drops.visible_instance_count=count

func reveal_glints():
 var count=0
 var sparks=glints.multimesh
 if unlocked and reveal<REVEAL_DURATION:
  for i in range(48):
   var lane=i%4
   var t=(reveal-.16*lane-.04*(i%7))/.93
   if t<=0 or t>=1: continue
   var a=i*2.399
   var size=sin(t*PI)
   var center=Vector3(-6.5+float(i/4)+cos(a)*.43*t,.56+sin(t*PI)*(1.98+.58*cos(a)),-9.2-lane*2+sin(a)*t*.84)
   var shape=Basis.from_euler(Vector3(a+t*8.0,0,a+t*5.0)).scaled_local(Vector3(.124,.269,.097)*size)
   sparks.set_instance_transform(count,Transform3D(shape,center))
   count+=1
 sparks.visible_instance_count=count

func show_gate():
 survey.visible=not unlocked
 if not unlocked:
  for i in range(24,plants.size()): plants[i].hide()
 for part in rails:
  var x=part.position.x
  var t=smoothstep(.0,.37,reveal-absf(x+1.0)*.037) if unlocked else 0.0
  part.visible=t<1
  part.position.y=sin(t*PI)*.16-1.24*t*t
  part.rotation.z=signf(x+1.0)*.13*t
 var rise=clampf(reveal/.46,0,1) if unlocked else 0.
 lock.visible=rise<1
 lock.position=Vector3(-1,1.04+rise*1.18,-8.63)
 lock.rotation.y=.46+rise*PI*2.0
 lock.scale=Vector3.ONE*maxf(.01,(1.0-rise*rise)+sin(rise*PI)*.16)
 for row in range(4):
  var bed=beds[4+row]
  var u=smoothstep(.0,.21,reveal-.039-.155*row) if unlocked else 0.0
  bed.visible=u>0.
  bed.scale=Vector3(.93+u*.07,1,maxf(.001,u))
 reveal_glints()

func tick_fields(farm,dt:float,calm:bool):
 var expansion=unlocked and reveal<REVEAL_DURATION
 var forward=farm.camera.global_basis.z
 var time=farm.elapsed
 var player=farm.player.position
 for i in range(plants.size()):
  var plant=plants[i]
  var c=farm.sim.crops[i]
  var north=c.z<-8.8
  var scale_in=1.0
  if north:
   if not unlocked: continue
   if expansion:
    var lag=.162+(-10-c.z)*.078+absf(c.x+1)*.024
    var grow=clampf((reveal-lag)/.342,0,1)
    if grow<=0:
     plant.hide()
     continue
    scale_in=1.0+(grow-1)*(grow-1)*(2.46*(grow-1)+1.46)
  plant.show()
  var growth=float(c.growth)
  var stage=2 if growth>=1.0 else 1 if growth>=.23 else 0
  var target=poses[c.type][stage]
  if plant.mesh!=target:
   plant.mesh=target
   ages[i]=0.
  ages[i]=minf(ages[i]+dt,.32)
  var height=1.0
  if stage==1: height=.46+growth*.85
  if not calm:
   if ages[i]<.32:
    var t=ages[i]/.32
    height*=.49+.51*smoothstep(0,.55,t)+.082*sin(t*PI)
   plant.rotation.z=.028*sin(c.x*.85+c.z*.54+time*2.6) if stage==2 else 0.
  else: plant.rotation.z=0.
  if stage==2:
   # Adjacent stalks part in front of the farmer even when the pack is full.
   var offset=Vector3(c.x,0,c.z)-player
   if offset.dot(forward)>-.32:
    height*=lerpf(.42,1.0,smoothstep(.68,1.71,offset.length()))
  plant.scale=Vector3(scale_in,maxf(.001,height*scale_in),scale_in)

# A feathered contact mark keeps feet grounded on the light walkway. One draw
# covers the farmer, helpers and queue even with directional shadows disabled.
func prepare_contacts(farm):
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_normal(Vector3.UP)
 for i in range(14):
  var a=i*TAU/14.
  var b=(i+1)*TAU/14.
  surface.set_color(Color("1033297c"))
  surface.add_vertex(Vector3.ZERO)
  surface.set_color(Color("10332900"))
  surface.add_vertex(Vector3(cos(a),0,sin(a)))
  surface.add_vertex(Vector3(cos(b),0,sin(b)))
 var tint=StandardMaterial3D.new()
 tint.vertex_color_use_as_albedo=true
 tint.vertex_color_is_srgb=true
 tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.cull_mode=BaseMaterial3D.CULL_DISABLED
 contacts.transform_format=MultiMesh.TRANSFORM_3D
 contacts.mesh=surface.commit()
 var group=MultiMeshInstance3D.new()
 group.name="FootShadows"
 group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 group.multimesh=contacts
 group.material_override=tint
 farm.add_child(group)

func tick_contacts(farm):
 var n=0
 var actors=farm.troupe.cast
 if contacts.instance_count<actors.size(): contacts.instance_count=actors.size()
 for actor in actors:
  if not actor.visible or (actor==farm.player and farm.driving): continue
  var r=.57*minf(1.,actor.scale.x)
  var point=Vector3(actor.position.x,.007,actor.position.z)
  contacts.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3(r,1,r*.88)),point))
  n+=1
 contacts.visible_instance_count=n

func frame_farm(farm,dt:float,calm:bool,snap:bool):
 var camera=farm.camera
 var viewport=farm.get_viewport().get_visible_rect().size
 var portrait=viewport.y>viewport.x
 camera.keep_aspect=Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
 var unit=12.9 if portrait else 12.3
 var zoom=clampf(float(farm.controls.pref("zoom",1.0)),.65,1.5)
 var stack=float(farm.cargo.stack_height()) if farm.get("cargo") else 0.0
 var height=maxf(1.56,minf(stack*.43,4.68))
 var view_height=unit*zoom*(viewport.y/maxf(viewport.x,1.) if portrait else 1.0)
 var target_size=unit*zoom*maxf(1.0,stack*1.25/view_height)
 camera.size=target_size if snap or calm else lerpf(camera.size,target_size,1.0-exp(-4.8*dt))
 camera_lift=height if snap or calm else lerpf(camera_lift,height,1.0-exp(-5.6*dt))
 var position=farm.player.position
 var arrival=float(farm.team.arrival_age) if farm.get("team") else 2.0
 if arrival<previous_arrival: hire_look=true
 previous_arrival=arrival
 if calm or farm.velocity.length_squared()>.12 or farm.joystick.length_squared()>.01:
  gate_look=false
  hire_look=false
 var at=position+Vector3.UP*camera_lift
 if gate_look and position.distance_to(GATE)<2.52:
  var bias=smoothstep(.0,.46,reveal)*(1.0-smoothstep(1.15,REVEAL_DURATION,reveal))
  at+=Vector3(0,0,-1.66*bias)
 if hire_look and farm.sim.worker and position.distance_to(farm.station_position("worker"))<2.52:
  var bias=smoothstep(.0,.38,arrival)*(1.0-smoothstep(.9,1.56,arrival))
  at+=(Vector3(-8,0,.1)-position)*.36*bias
 if not calm: at+=farm.velocity*.108
 focus=at if snap or calm or focus.distance_to(at)>7 else focus.lerp(at,1.-exp(-8.8*dt))
 camera.position=focus+camera.global_basis.z*VIEW_DISTANCE

func setup(farm,sun,env):
 env.ambient_light_color=Color("dcf0ff")
 env.ambient_light_energy=.56
 sun.light_color=Color("ffefdb")
 sun.light_energy=.268
 sun.rotation_degrees=Vector3(-54,-24,0)
 sun.directional_shadow_max_distance=62
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.shadow_blur=1.63
 farm.get_viewport().msaa_3d=Viewport.MSAA_2X
 var brush=Garden.new()
 brush.lawn(farm.floor_mesh)
 brush.yard(farm)
 brush.paving(farm)
 brush.meadow(farm)
 house(farm,"farmhouse",-7.6,-22.39,1.38)
 house(farm,"small_barn",7.53,-22.73,1.46)
 house(farm,"storage_shed",-15.29,-1.18,1.39)
 prepare_fields(farm,brush)
 prepare_water(farm,brush)
 prepare_contacts(farm)
 farm.camera.rotation_degrees=Vector3(-43,36,0)
 farm.camera.near=2.0
 farm.camera.far=78.0
 farm.camera.size=12.3
 focus=farm.player.position+Vector3.UP*camera_lift
 farm.camera.position=focus+farm.camera.global_basis.z*VIEW_DISTANCE
 unlocked=farm.sim.unlocked
 reveal=REVEAL_DURATION if unlocked else 0.0
 show_gate()
 tick_fields(farm,0,true)

func tick(farm,delta):
 var dt=clampf(delta,0,.125)
 var calm=farm.controls.reduced_motion
 var snap=current_sim!=farm.sim
 var changed=unlocked!=farm.sim.unlocked
 var playing=reveal<REVEAL_DURATION and unlocked
 if snap or changed:
  current_sim=farm.sim
  unlocked=farm.sim.unlocked
  if snap: ages.fill(1.0)
  reveal=REVEAL_DURATION if unlocked and (snap or calm) else 0.
  gate_look=unlocked and not calm and not snap
  hire_look=false
 if snap or changed or playing:
  if unlocked: reveal=REVEAL_DURATION if calm else minf(REVEAL_DURATION,reveal+dt)
  show_gate()
 tick_fields(farm,dt,calm)
 tick_water(farm,dt,calm)
 tick_contacts(farm)
 frame_farm(farm,dt,calm,snap)
