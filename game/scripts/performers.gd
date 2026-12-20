extends RefCounted
# Original Cider Hollow cast and synthesized Foley, CC0-1.0.
# Each articulated part has one vertex-painted surface, including its trim.
var cast={}
var paint=StandardMaterial3D.new()
var surface:SurfaceTool
var voices=[]
var samples={}
var voice=0
var last_sound={}
var step_clock=0.0

func begin():
 surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent,pos=Vector3.ZERO):
 var part=MeshInstance3D.new()
 part.mesh=surface.commit()
 part.material_override=paint
 parent.add_child(part)
 part.position=pos
 return part

# Ring profile is height, radius, forward offset. Local forward is -Z.
func form(pos:Vector3,size:Vector3,tint:Color,rings:Array=[],sides:int=9):
 if rings.is_empty(): rings=[[-1,0,0],[-.65,.82,0],[.1,1,0],[.7,.78,0],[1,0,0]]
 var last=[]
 for r in rings:
  var band=[]
  for i in range(sides):
   var a=TAU*i/sides
   band.append(pos+size*Vector3(cos(a)*r[1],r[0],sin(a)*r[1]-r[2]))
  if not last.is_empty():
   for i in range(sides):
    var j=(i+1)%sides
    var n:Vector3=(band[j]-last[i]).cross(last[j]-last[i]).normalized()
    if n.is_zero_approx(): n=(band[i]-last[i]).cross(band[j]-last[i]).normalized()
    for p in [last[i],last[j],band[j],last[i],band[j],band[i]]:
     surface.set_color(tint)
     surface.set_normal(n)
     surface.add_vertex(p)
  last=band

func actor(farm,color:Color,role:String)->Node3D:
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=.92
 var root=Node3D.new()
 farm.add_child(root)
 var body=Node3D.new()
 root.add_child(body)
 var guest=role=="customer"
 var helper=role=="worker"
 var skin=Color("b76843") if helper or (guest and color.g>.35) else Color("ffb77e")
 var hair=Color("522932") if not helper else Color("302237")
 if guest and color.g>.35: hair=Color("402533")
 if guest and color.r>.7: hair=Color("e3a552")
 var ink=Color("241933")
 var trim=Color("ffc046")
 var cloth=Color("fff0c4") if not helper else Color("badcc7")
 var boots=Color("653737")
 var pack=Node3D.new()
 body.add_child(pack)
 begin()
 form(Vector3(0,.79,0),Vector3(.346,.4,.263),color,[[-1,0,0],[-.84,.88,0],[-.35,1,0],[.68,.84,0],[1,0,0]])
 form(Vector3(0,1.03,0),Vector3(.31,.18,.225),cloth)
 for side in [-1,1]:
  form(Vector3(side*.156,1,-.19),Vector3(.059,.145,.05),color)
  form(Vector3(side*.156,.97,-.244),Vector3.ONE*.033,trim,[],6)
 form(Vector3(0,.79,-.243),Vector3(.13,.09,.026),color.lightened(.25))
 finish(body)
 begin()
 form(Vector3.ZERO,Vector3(.407,.37,.369),skin,[[-1,0,0],[-.81,.68,.04],[-.4,.98,0],[.33,1,0],[.85,.7,0],[1,0,0]],12)
 form(Vector3(0,.082,.12),Vector3(.43,.359,.341),hair)
 for s in [-1,1]:
  form(Vector3(.391*s,-.04,0),Vector3(.075,.098,.073),skin)
  form(Vector3(.33*s,.119,-.17),Vector3(.102,.185,.108),hair)
  form(Vector3(.154*s,-.044,-.331),Vector3(.047,.076,.039),ink)
  form(Vector3(.154*s,-.024,-.366),Vector3.ONE*.017,Color.WHITE,[],6)
  form(Vector3(.24*s,-.128,-.271),Vector3(.067,.04,.036),Color("ea775b"))
  form(Vector3(.047*s,-.169,-.35),Vector3(.022,.023,.021),ink,[],6)
 form(Vector3(0,-.188,-.35),Vector3(.046,.022,.018),ink,[],6)
 form(Vector3(-.13,.206,-.258),Vector3(.223,.125,.117),hair)
 if guest and color.g>.35:
  form(Vector3(0,.22,.08),Vector3(.45,.22,.40),hair)
  form(Vector3(0,.29,-.22),Vector3(.44,.07,.24),color)
 elif guest and color.r>.7:
  for s in [-1,1]:
   form(Vector3(.35*s,.02,.23),Vector3(.15,.20,.15),hair)
 elif guest:
  form(Vector3(.22,.32,.116),Vector3(.188,.18,.172),hair)
  form(Vector3(.20,.273,-.05),Vector3(.222,.068,.128),color)
 elif helper:
  form(Vector3(0,.318,0),Vector3(.44,.207,.432),color)
  form(Vector3(0,.217,-.294),Vector3(.43,.051,.239),color)
 else:
  form(Vector3(0,.24,0),Vector3(.632,.317,.575),trim,[[0,0,0],[-.16,.93,0],[-.04,1,0],[.045,.98,0],[.06,.67,0],[.75,.61,0],[.9,.52,0],[.96,0,0]],14)
  form(Vector3(0,.32,0),Vector3(.439,.064,.408),Color("c54130"),[[-1,.99,0],[1,.97,0]],14)
  form(Vector3(.38,.34,-.18),Vector3(.09,.102,.078),cloth)
 var head=finish(body,Vector3(0,1.435,0))
 if not guest:
  begin()
  for j in range(3):
   form(Vector3(0,.596+j*.093,.356),Vector3(.355+.025*j,.075,.224),Color("99542f") if j==1 else Color("d78a3e"))
  finish(pack)
 var legs=[]
 var arms=[]
 for s in [-1,1]:
  begin()
  form(Vector3(0,-.137,0),Vector3(.143,.207,.149),color.darkened(.27))
  form(Vector3(0,-.314,0),Vector3(.141,.151,.151),boots)
  form(Vector3(0,-.417,-.048),Vector3(.155,.106,.208),boots,[[-1,0,0],[-.95,.94,0],[0,1,0],[1,.61,0],[1,0,0]])
  legs.append(finish(body,Vector3(s*.158,.524,0)))
  begin()
  form(Vector3(0,-.084,0),Vector3(.127,.184,.14),cloth)
  form(Vector3(0,-.29,-.048),Vector3(.108,.181,.11),skin)
  form(Vector3(0,-.407,-.096),Vector3(.122,.123,.131),skin)
  arms.append(finish(body,Vector3(s*.35,1.012,0)))
 var tool=Node3D.new()
 arms[1].add_child(tool)
 if not guest:
  begin()
  form(Vector3(0,-.4,-.224),Vector3(.044,.044,.33),boots)
  for i in range(9):
   var t=i/8.0
   form(Vector3(.45*t,-.4,-.48+.24*t*t),Vector3(.081,.028,.09-.036*t),Color("c1dfdd"),[],6)
  finish(tool)
 cast[root]={"body":body,"head":head,"arms":arms,"legs":legs,"tool":tool,"pack":pack,"phase":float(cast.size()),"last":null,"timer":0.0,"swing":false,"role":role}
 return root

func tick(farm,dt):
 var reduced=farm.controls.reduced_motion
 for node in cast:
  var rig=cast[node]
  var dist=0.0 if rig.last==null else node.position.distance_to(rig.last)
  rig.last=node.position
  if not node.visible: continue
  var seated=node==farm.player and farm.driving
  var moving=clampf(dist/maxf(dt,.001)/3.0,0,1) if not seated else 0.0
  rig.phase+=minf(.85,dist*4.4)
  var stride=sin(rig.phase)*moving
  rig.timer=maxf(0,rig.timer-dt)
  var act=sin(PI*rig.timer/.32)
  var held=(node==farm.player and farm.sim.total(farm.sim.bag)>0) or (node==farm.worker and farm.sim.total(farm.sim.worker_bag)>0)
  rig.pack.visible=not seated
  rig.tool.visible=not seated
  rig.body.position=Vector3(0,.53,.42) if seated else Vector3.UP*(.014*(1+sin(farm.elapsed*3+rig.phase))-.074*stride*stride if not reduced else 0.0)
  rig.body.rotation.x=-act*.26 if not seated and not reduced else 0.0
  rig.head.rotation.x=.23+.05*sin(farm.elapsed*2+rig.phase) if not reduced else .13
  for i in range(2):
   var leg=stride*(1 if i else -1)
   rig.legs[i].rotation.x=1.16 if seated else leg*.63
   rig.arms[i].rotation.x=1.12 if seated else -.55*leg+(.24 if held else 0.0)+act*(1.56 if rig.swing and i else .58)
  if rig.role=="customer" and moving>0:
   node.rotation.y=lerp_angle(node.rotation.y,0.0,dt*6)
 step_clock-=dt
 if farm.velocity.length()>1 and step_clock<=0:
  step_clock=.17 if farm.driving else .23
  play(farm,"engine" if farm.driving else "step")

func action(farm,node,kind:String):
 if cast.has(node):
  cast[node].timer=.32
  cast[node].swing=kind=="harvest"
 if node==farm.player and farm.controls.haptics and OS.has_feature("mobile"):
  Input.vibrate_handheld(16)
 if node!=farm.worker: play(farm,kind)

func play(farm,kind:String):
 if farm.controls.sfx<=0 or farm.elapsed-last_sound.get(kind,-1.0)<.12: return
 last_sound[kind]=farm.elapsed
 if not samples.has(kind):
  var notes={"step":[125],"engine":[68,71],"harvest":[587,880],"cash":[988,1319],"sale":[1175],"deposit":[523,392],"mill":[220,330],"buy":[392,494,587,784]}
  var data=PackedByteArray()
  var hz=22050
  var length=1600 if kind!="engine" else 1850
  for f in notes.get(kind,[440]):
   for i in range(length):
    var t=float(i)/hz
    var u=float(i)/length
    var wave=sin(TAU*t*f*(1.0-.29*u if kind=="step" else 1.0))+.25*sin(TAU*t*f*2)
    var sample=int(wave*19000*minf(1,t*200)*pow(1-u,2))
    data.append(sample & 255)
    data.append((sample >> 8) & 255)
  var clip=AudioStreamWAV.new()
  clip.format=AudioStreamWAV.FORMAT_16_BITS
  clip.mix_rate=hz
  clip.data=data
  samples[kind]=clip
 if voices.size()<6:
  var player=AudioStreamPlayer.new()
  farm.add_child(player)
  voices.append(player)
 var sound=voices[voice%voices.size()]
 voice+=1
 sound.stream=samples[kind]
 sound.volume_db=linear_to_db(farm.controls.sfx)-(20 if kind in ["sale","engine","step"] else 10)
 sound.play()
