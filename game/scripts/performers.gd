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
var last_buzz=-1.0
var phrase={}
const NOTES={
 "step":[122],"engine":[72,68],"harvest":[587,880],"cash":[659,880],
 "pay":[659],"deposit":[523,392],"sale":[784,988],"mill":[220,330],
 "buy":[392,494,587,784],"hire":[440,554,659,880],"unlock":[523,659,784,1047,1319]
}
const CELEBRATE=["buy","hire","unlock"]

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
 body.name="Body"
 root.add_child(body)
 var guest=role=="customer"
 var helper=role=="worker"
 var seller=role=="seller"
 var farmer=role=="farmer" or helper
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
 if seller:
  form(Vector3(0,.774,-.22),Vector3(.285,.283,.071),color)
  form(Vector3(0,.739,-.279),Vector3(.162,.094,.025),cloth)
  form(Vector3(.131,1,-.247),Vector3(.074,.042,.026),trim)
 finish(body)
 begin()
 form(Vector3.ZERO,Vector3(.407,.37,.369),skin,[[-1,0,0],[-.81,.68,.04],[-.4,.98,0],[.33,1,0],[.85,.7,0],[1,0,0]],12)
 form(Vector3(0,.082,.12),Vector3(.43,.359,.341),hair)
 for s in [-1,1]:
  form(Vector3(.391*s,-.04,0),Vector3(.075,.098,.073),skin)
  form(Vector3(.33*s,.119,-.17),Vector3(.102,.185,.108),hair)
  form(Vector3(.24*s,-.128,-.271),Vector3(.067,.04,.036),Color("ea775b"))
  form(Vector3(.047*s,-.169,-.35),Vector3(.022,.023,.021),ink,[],6)
 form(Vector3(0,-.188,-.35),Vector3(.046,.022,.018),ink,[],6)
 form(Vector3(-.13,.206,-.258),Vector3(.223,.125,.117),hair)
 if guest:
  form(Vector3(.025,.21,-.006),Vector3(.415,.167,.369),hair,[],12)
 if guest and color.g>.35:
  form(Vector3(0,.22,.08),Vector3(.45,.22,.40),hair)
  form(Vector3(0,.29,-.22),Vector3(.44,.07,.24),color)
 elif guest and color.r>.7:
  for s in [-1,1]:
   form(Vector3(.35*s,.02,.23),Vector3(.15,.20,.15),hair)
 elif guest:
  form(Vector3(.22,.32,.116),Vector3(.188,.18,.172),hair)
  form(Vector3(.20,.273,-.05),Vector3(.222,.068,.128),color)
 elif seller:
  form(Vector3(0,.233,.032),Vector3(.435,.207,.439),hair)
  form(Vector3(-.22,.383,.191),Vector3(.235,.208,.247),hair)
  form(Vector3(0,.196,-.123),Vector3(.446,.084,.355),color)
  form(Vector3(0,.173,-.312),Vector3(.392,.047,.266),trim)
  form(Vector3(0,.217,-.452),Vector3(.075,.08,.019),cloth,[],6)
 elif helper:
  form(Vector3(0,.318,0),Vector3(.44,.207,.432),color)
  form(Vector3(0,.217,-.294),Vector3(.43,.051,.239),color)
 else:
  form(Vector3(0,.24,0),Vector3(.632,.317,.575),trim,[[0,0,0],[-.16,.93,0],[-.04,1,0],[.045,.98,0],[.06,.67,0],[.75,.61,0],[.9,.52,0],[.96,0,0]],14)
  form(Vector3(0,.32,0),Vector3(.439,.064,.408),Color("c54130"),[[-1,.99,0],[1,.97,0]],14)
  form(Vector3(.38,.34,-.18),Vector3(.09,.102,.078),cloth)
 var head=finish(body,Vector3(0,1.435,0))
 begin()
 for s in [-1,1]:
  form(Vector3(.154*s,0,0),Vector3(.047,.076,.039),ink)
  form(Vector3(.154*s,.020,-.035),Vector3.ONE*.017,Color.WHITE,[],6)
 var eyes=finish(head, Vector3(0,-.044,-.331))
 if farmer:
  begin()
  for j in range(3):
   form(Vector3(0,.596+j*.093,.356),Vector3(.355+.025*j,.075,.224),Color("99542f") if j==1 else Color("d78a3e"))
  finish(pack)
 var legs=[]
 var knees=[]
 var arms=[]
 var elbows=[]
 for s in [-1,1]:
  begin()
  form(Vector3(0,-.125,0),Vector3(.143,.186,.149),color.darkened(.27))
  var thigh=finish(body,Vector3(s*.158,.524,0))
  legs.append(thigh)
  begin()
  form(Vector3(0,-.099,0),Vector3(.143,.164,.151),boots)
  form(Vector3(0,-.046,0),Vector3(.153,.052,.164),boots.lightened(.14))
  form(Vector3(0,-.194,-.048),Vector3(.155,.106,.208),boots,[[-1,0,0],[-.95,.94,0],[0,1,0],[1,.61,0],[1,0,0]])
  knees.append(finish(thigh,Vector3(0,-.223,0)))
  begin()
  form(Vector3(0,-.084,0),Vector3(.127,.184,.14),cloth)
  form(Vector3(0,-.161,0),Vector3(.125,.051,.136),color.lightened(.28))
  var shoulder=finish(body,Vector3(s*.35,1.012,0))
  arms.append(shoulder)
  begin()
  form(Vector3(0,-.092,-.015),Vector3(.108,.158,.11),skin)
  form(Vector3(0,-.203,-.052),Vector3(.122,.123,.131),skin)
  elbows.append(finish(shoulder,Vector3(0,-.204,0)))
 var tool=Node3D.new()
 elbows[1].add_child(tool)
 if farmer:
  begin()
  form(Vector3(0,-.203,-.153),Vector3(.044,.044,.322),boots)
  form(Vector3(0,-.203,-.393),Vector3(.055,.055,.064),trim)
  for i in range(9):
   var t=i/8.0
   form(Vector3(.45*t,-.203,-.419+.26*t*t),Vector3(.081-.047*t,.027,.083-.054*t),Color("c1dfdd"),[],6)
  finish(tool)
 cast[root]={"body":body,"head":head,"eyes":eyes,"arms":arms,"elbows":elbows,"legs":legs,"knees":knees,
  "tool":tool,"pack":pack,"phase":float(cast.size()),"last":null,"duration":.32,"timer":0.0,"action":"",
  "role":role,"stride":0.0,"offset":cast.size()*.893}
 return root

func tick(farm,dt:float):
 var reduced:bool=farm.controls.reduced_motion
 for node in cast.keys():
  if not is_instance_valid(node):
   cast.erase(node)
   continue
  var rig:Dictionary=cast[node]
  var dist:float=0.0 if rig.last==null else node.position.distance_to(rig.last)
  rig.last=node.position
  if not node.visible:
   rig.timer=0.0
   rig.stride=0.0
   continue
  var seated:bool=node==farm.player and farm.driving
  var held:bool=node.has_meta(&"carried_produce")
  var pace:float=clampf(dist/maxf(dt,.001)/3.0,0,1) if not seated and dist<1 else 0.0
  rig.stride=move_toward(rig.stride,pace,dt*10)
  rig.phase+=minf(.85,dist*3.73)
  var stride:float=sin(rig.phase)*rig.stride
  var lift:float=cos(rig.phase)*rig.stride
  rig.timer=maxf(0,rig.timer-dt)
  var u:float=1.0-rig.timer/rig.duration
  var act:=maxf(0.0,sin(PI*u))
  var cut:float=act if rig.action=="harvest" else 0.0
  var cheer:float=act if rig.action in CELEBRATE else 0.0
  var pass_item:float=act if rig.action in ["deposit","cash","pay","serve","sale","mill"] else 0.0
  var idle:float=farm.elapsed*2.2+rig.offset
  rig.pack.visible=not seated
  rig.tool.visible=not seated and not held and (rig.timer<=0 or rig.action=="harvest")
  # Feet, hips and the trailing hand move on the same stride phase.
  var bob:=.012*(1+sin(idle))-.054*stride*stride+.15*cheer-.039*cut
  rig.body.position=Vector3(0,.53,.42) if seated else Vector3.UP*(0.0 if reduced else bob)
  rig.body.rotation=Vector3.ZERO if seated or reduced else Vector3(
   -.068*rig.stride-.205*cut-.11*pass_item,
   .080*stride+.48*sin(TAU*u)*cut,
   -.047*stride-.066*cheer
  )
  rig.head.rotation.x=.16 if reduced else .22+.043*sin(idle)-.22*cut+.18*cheer
  rig.head.rotation.y=0.0 if reduced else -.07*stride+.128*sin(idle*.74)*(1.0-rig.stride)
  var blink:float=fmod(farm.elapsed+rig.offset,3.87)
  rig.eyes.scale.y=1.0 if reduced else clampf(absf(blink-.083)*16,.08,1)
  for i in range(2):
   var side:=1.0 if i else -1.0
   var leg:=stride*side
   var swing:=maxf(0,lift*side)
   rig.legs[i].rotation.x=1.32 if seated else leg*.6+swing*.42
   rig.knees[i].rotation.x=-1.04 if seated else -swing*.89
   var reaching:=1.12 if i else .85
   var arm:float=-.53*leg+pass_item*reaching+cut*(1.43 if i else .45)+cheer*1.89
   var elbow:float=.16+rig.stride*.18+.32*pass_item+.27*cut
   if seated or held:
    arm=.91 if held else 1.03
    elbow=.96 if held else .47
   rig.arms[i].rotation=Vector3(arm,0,side*(.08+.54*cheer+.26*cut))
   rig.elbows[i].rotation.x=elbow
 step_clock-=dt
 if farm.velocity.length()>1 and step_clock<=0:
  step_clock=.17 if farm.driving else .23
  play(farm,"engine" if farm.driving else "step")

func action(farm,node,kind:String):
 if cast.has(node):
  var rig:Dictionary=cast[node]
  if rig.action!=kind or rig.timer<rig.duration*.26:
   rig.action=kind
   rig.duration=.55 if kind in CELEBRATE else .29 if kind=="harvest" else .245
   rig.timer=rig.duration
 if node==farm.player and farm.controls.haptics and OS.has_feature("mobile"):
  if farm.elapsed-last_buzz>=.13 or kind in CELEBRATE:
   last_buzz=farm.elapsed
   Input.vibrate_handheld(31 if kind in CELEBRATE else 12)
 if node==farm.player or kind=="sale": play(farm,kind)

# Short plucked sounds, synthesized once per cue. A soft attack and decay
# keep repeated transfers percussive without a click at the loop boundary.
func _cue(kind:String) -> AudioStreamWAV:
 var data=PackedByteArray()
 var hz=22050
 var up=kind in CELEBRATE
 var low=kind in ["step","engine"]
 var length=1960 if up or low else 1060
 var glide=.22 if kind=="harvest" else -.29 if low else 0.0 if up else -.084
 var paper=kind in ["pay","cash"]
 var noise=RandomNumberGenerator.new()
 noise.seed=9271
 var previous=0.0
 for f in NOTES[kind]:
  for i in range(length):
   var t=float(i)/hz
   var u=float(i)/length
   var phase=TAU*t*f*(1.0+glide*u)
   var wave=sin(phase)+.24*sin(phase*2.01)+.105*sin(phase*3.08)
   if paper:
    var current=noise.randf_range(-1.0,1.0)
    wave=wave*.72+(current-previous)*.34
    previous=current
   var env=minf(1,t*310)*pow(1-u,2)
   var sample=int(wave*18700*env)
   data.append(sample & 255)
   data.append((sample >> 8) & 255)
 var clip=AudioStreamWAV.new()
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate=hz
 clip.data=data
 return clip

func play(farm,kind:String):
 if not NOTES.has(kind) or farm.controls.sfx<=0: return
 if AudioServer.get_driver_name()=="Dummy" and Engine.get_write_movie_path().is_empty(): return
 var since:float=farm.elapsed-last_sound.get(kind,-1.0)
 if since<(.062 if kind in ["deposit","pay","cash"] else .11): return
 last_sound[kind]=farm.elapsed
 if not samples.has(kind): samples[kind]=_cue(kind)
 if voices.size()<6:
  var player=AudioStreamPlayer.new()
  farm.add_child(player)
  voices.append(player)
 var sound=voices[voice%voices.size()]
 voice+=1
 sound.stream=samples[kind]
 var run:int=0 if since>.53 else (int(phrase.get(kind,0))+1)%5
 phrase[kind]=run
 sound.pitch_scale=1.0
 if kind in ["deposit","harvest","cash"]: sound.pitch_scale=[1.0,1.125,1.26,1.125,1.0][run]
 if kind=="pay": sound.pitch_scale=[1.0,.891,.75,.667,.75][run]
 sound.volume_db=linear_to_db(farm.controls.sfx)-(23 if kind in ["sale","engine","step"] else 16 if kind in ["cash","deposit","pay"] else 12)
 sound.play()
