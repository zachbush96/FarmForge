extends "res://scripts/garden.gd"
# Farm Road specialties, CC0-1.0. One vertex-painted surface per pose.
# The silhouette, fruit and cargo all use the same palette and shapes.
const BERRIES=["424fba","537ae5","354893","668dea"]
const GRAPES=["773aa5","a25ec9","602882","8744be"]
const APPLES=["e33030","ff4734","c82539"]
const PEARS=["ffdb45","d4de38","ffec63"]
const LEAVES=["267344","6cac35","458d36","93c53d"]

func _init():
 super()
 shapes["tip"]=orb(5,1)
 shapes["fruit"]=orb(5,2)
 shapes["leaf"]=orb(6,2)
 shapes["crown"]=orb(8,3)

# Full fields repeat these thousands of times. Use one vertex at each pole
# and one ring seam so no duplicate cap triangles reach the shadow pass.
func orb(sides:int,rings:int)->Mesh:
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_normal(Vector3.UP)
 surface.add_vertex(Vector3.UP)
 var bottom=1+sides*rings
 for ring in range(rings):
  var theta=PI*(ring+1)/(rings+1)
  for j in range(sides):
   var a=j*TAU/sides
   var v=Vector3(sin(theta)*sin(a),cos(theta),sin(theta)*cos(a))
   surface.set_normal(v)
   surface.add_vertex(v)
 surface.set_normal(Vector3.DOWN)
 surface.add_vertex(Vector3.DOWN)
 for ring in range(rings):
  for j in range(sides):
   var a=1+ring*sides+j
   var b=1+ring*sides+(j+1)%sides
   if ring==0:
    for i in [0,b,a]: surface.add_index(i)
   else:
    for i in [a-sides,b-sides,b,a-sides,b,a]: surface.add_index(i)
   if ring==rings-1:
    for i in [a,b,bottom]: surface.add_index(i)
 return surface.commit()

func sprig(p:Vector3,size:Vector3,tint:String,angle:float):
 put("tip",p,size,tint,Vector3(0,0,angle))

func orchard_fruit(p:Vector3,pear:bool,i:int,s:float):
 if pear:
  put("fruit",p,Vector3(.167,.16,.166)*s,PEARS[i%3])
  sprig(p+Vector3(.032,.129,0)*s,Vector3(.126,.181,.127)*s,PEARS[i%3],-.19)
 else:
  bead(p,Vector3(.19,.184,.182)*s,APPLES[i%3])
 sprig(p+Vector3(.072,.28 if pear else .179,0)*s,Vector3(.118,.059,.09)*s,"4f912c",.56)

func fruit_tree(pear:bool):
 put("bud",Vector3(0,.396,0),Vector3(.116,.81,.11),"834733")
 for side in [-1,1]:
  block(Vector3(side*.19,.612,0),Vector3(.095,.59,.105),"914f36",Vector3(0,0,-side*.72))
  bead(Vector3(side*.318,.828,.027),Vector3(.433,.372,.46),"4a913f" if side<0 else "72a036")
 bead(Vector3(-.044,1.076,-.096),Vector3(.527,.387,.492),"92bc32" if pear else "61a528")
 var fruit=[Vector3(-.366,1.009,.327),Vector3(.168,.852,.414),Vector3(.559,.981,.198),Vector3(.103,1.306,.08)]
 for i in range(fruit.size()):
  orchard_fruit(fruit[i],pear,i,.915 if pear else 1)
 if not pear: orchard_fruit(Vector3(-.363,1.235,-.174),false,1,.96)

func blueberry():
 for side in [-1,1]:
  var p=Vector3(side*.33,0,-side*.106)
  bead(p+Vector3.UP*.31,Vector3(.43,.365,.432),"387845")
  bead(p+Vector3(.06,.554,0),Vector3(.39,.344,.37),"64a934")
  sprig(p+Vector3(.072,.821,-.08),Vector3(.255,.101,.147),"96cd34",side*.45)
  for i in range(5):
   var angle=i*2.4
   var at=p+Vector3(.318*cos(angle),.466+.092*i,.277*sin(angle)+.084)
   put("fruit",at,Vector3.ONE*.154,BERRIES[i%4])

func vineyard():
 for x in [-.55,.55]:
  block(Vector3(x,.485,0),Vector3(.081,1.02,.09),"825538")
 block(Vector3(0,.957,0),Vector3(1.48,.086,.107),"bd824c")
 for i in range(4):
  sprig(Vector3((i-1.5)*.339,.989,.022),Vector3(.31,.241,.344),LEAVES[i],.25 if i%2 else -.28)
 for i in range(3):
  var at=Vector3((i-1)*.496,.74 if i!=1 else .629,.205)
  for j in range(4):
   var offset=[Vector3(-.095,.11,0),Vector3(.115,.107,0),Vector3(.015,-.017,.103),Vector3(.009,-.167,0)][j]
   put("fruit",at+offset,Vector3.ONE*(.146 if j<3 else .108),GRAPES[(i+j)%4])

func petals(p:Vector3,angle:Vector3,s:float):
 var tilt=Basis.from_euler(angle)
 for i in range(8):
  var a=i*TAU/8
  var at=p+tilt*Vector3(cos(a),sin(a),0)*.236*s
  var rot=(tilt*Basis(Vector3.BACK,a)).get_euler()
  put("tip",at,Vector3(.179,.112,.064)*s,"ffba12" if i%2 else "ffe24c",rot)
 put("fruit",p+tilt.z*.044*s,Vector3(.194,.194,.085)*s,"753920",angle)

func sunflower():
 for side in [-1,1]:
  var h=1.209 if side<0 else .88
  var p=Vector3(side*.332,0,.142*side)
  block(p+Vector3.UP*(h*.49),Vector3(.067,h,.082),"517834")
  sprig(p+Vector3(.127*side,.497,-.038),Vector3(.298,.113,.216),"72b035",.53*side)
  petals(p+Vector3.UP*h,Vector3(-.552,.55+side*.26,0),1 if side<0 else .89)
 sprig(Vector3(.058,.479,.166),Vector3(.291,.133,.22),"387e36",-.22)

func gourd(at:Vector3,s:float):
 for i in range(6):
  var a=i*TAU/6
  var p=at+Vector3(cos(a),0,sin(a))*.172*s
  put("fruit",p,Vector3(.235,.328,.207)*s,"ff9120" if i%2 else "f76d13",Vector3(0,-a,0))
 block(at+Vector3(.013,.336,0)*s,Vector3(.095,.24,.099)*s,"668337",Vector3(0,0,-.242))

func pumpkins():
 for i in range(5):
  var a=i*TAU/5
  put("tip",Vector3(.482*cos(a),.122,.427*sin(a)),Vector3(.32,.144,.227),LEAVES[i%4],Vector3(0,-a,.317))
 gourd(Vector3(-.264,.321,-.119),1.14)
 gourd(Vector3(.329,.235,.202),.866)

func lavender():
 for i in range(5):
  var a=i*TAU/5
  put("tip",Vector3(.406*cos(a),.264,.289*sin(a)),Vector3(.34,.126,.193),LEAVES[i%4],Vector3(0,-a,.62))
 for i in range(7):
  var a=i*TAU/7
  var h=.714+.265*sin(i*2.41)
  var d=Vector3(.476*cos(a),h,.381*sin(a))
  block(d*.48,Vector3(.045,d.length(),.044),"55783e",Vector3(0,-a,-atan2(d.x*cos(a)+d.z*sin(a),h)))
  var tilt=Vector3(0,-a,-.37)
  put("tip",d,Vector3(.135,.341,.139),"8545c3" if i%2 else "995ae2",tilt)
  put("tip",d+Vector3(.067*cos(a),.183,.067*sin(a)),Vector3(.095,.164,.098),"d59bfa",tilt)

func boll(p:Vector3,s:float):
 for i in range(3):
  var at=p+[Vector3(-.108,0,0),Vector3(.111,.025,.028),Vector3(.021,.131,-.066)][i]*s
  put("fruit",at,Vector3.ONE*.173*s,["fff6d9","f6ebd8","ffffff"][i])

func cotton():
 for i in range(3):
  var side=i-1
  var h=.71 if side else 1.01
  var p=Vector3(side*.44,h,-.168 if i==1 else .104)
  block(p*.5,Vector3(.058,p.length(),.062),"906133",Vector3(0,0,-side*.549))
  sprig(p*.52+Vector3(.126,.06,0),Vector3(.23,.127,.232),LEAVES[i],.51)
  sprig(p-Vector3.UP*.097,Vector3(.287,.135,.227),"6a9027",-.22)
  boll(p,1.0)

func field_mesh(kind:String,phase:int)->Mesh:
 if phase==2:
  match kind:
   "apple","pear": fruit_tree(kind=="pear")
   "berry": blueberry()
   "grape": vineyard()
   "sunflower": sunflower()
   "pumpkin": pumpkins()
   "lavender": lavender()
   "cotton": cotton()
 elif kind in ["apple","pear"]:
  put("bud",Vector3(0,.25,0),Vector3(.131,.544,.131),"77432c")
  put("penny",Vector3(0,.517,0),Vector3(.079,.025,.079),"e4b679")
  if phase:
   for side in [-1,1]:
    bead(Vector3(.181*side,.629,0),Vector3(.334,.269,.316),"609835" if side<0 else "7db131")
   bead(Vector3(0,.834,-.079),Vector3(.307,.217,.326),"a5c645")
 else:
  for x in [-.34,.34]:
   var p=Vector3(x,0,x*.39)
   if phase:
    for side in [-1,1]:
     sprig(p+Vector3(.132*side,.295,0),Vector3(.138,.341,.146),"589c36" if side<0 else "92c831",-side*.61)
    sprig(p+Vector3(.01,.359,.159),Vector3(.102,.316,.132),"bfd748",.02)
   else:
    for dx in [-.112,.112]:
     block(p+Vector3(dx,.066,0),Vector3(.099,.171,.102),"babe56",Vector3(0,0,-dx*1.78))
 return bake()

func crate():
 block(Vector3(0,-.09,0),Vector3(.707,.142,.389),"945131")
 block(Vector3(0,-.036,0),Vector3(.728,.068,.419),"efab53")
 for x in [-.292,.292]:
  block(Vector3(x,-.09,0),Vector3(.07,.133,.424),"f8d188")

func bundle(kind:String)->Mesh:
 match kind:
  "apple","pear":
   crate()
   for i in range(3):
    orchard_fruit(Vector3((i-1)*.227,.032,.018 if i%2 else -.035),kind=="pear",i,.534 if kind=="pear" else .631)
  "grape","berry":
   crate()
   for i in range(8):
    var at=Vector3((i%4-1.5)*.154,.039+.025*(i%2),.084 if i<4 else -.084)
    sprig(at,Vector3.ONE*.111,(GRAPES if kind=="grape" else BERRIES)[i%4],0.)
   sprig(Vector3(-.126,.124,-.033),Vector3(.126,.05,.098),"82c04b",-.12)
  "pumpkin":
   gourd(Vector3(.035,-.039,0),.51)
   sprig(Vector3(-.207,.009,0),Vector3(.174,.074,.202),"66a431",-.425)
   sprig(Vector3(.24,-.011,.045),Vector3(.129,.066,.168),"88ba36",.259)
  "sunflower":
   block(Vector3(-.031,-.04,-.03),Vector3(.641,.061,.092),"518831")
   sprig(Vector3(-.122,.013,.081),Vector3(.197,.09,.107),"86b633",.21)
   petals(Vector3(.164,.016,.019),Vector3(-.783,0,0),.495)
  "lavender":
   for i in range(4):
    var z=(i-1.5)*.091
    block(Vector3(-.097,-.02,z),Vector3(.513,.061,.044),"709545")
    sprig(Vector3(.149,.017,z),Vector3(.228,.099,.081),"8348c2" if i%2 else "b174ed",.157)
   block(Vector3(-.142,-.025,0),Vector3(.078,.229,.414),"fdc35e")
  "cotton":
   block(Vector3(0,-.035,0),Vector3(.689,.247,.387),"fff4d4")
   for side in [-1,1]:
    boll(Vector3(side*.154,.031,0),.526)
    block(Vector3(side*.185,-.009,0),Vector3(.068,.312,.406),"d29055")
 # A shared cargo footprint keeps mixed bundles centered as stacks turn.
 var model=bake()
 var box=model.get_aabb()
 var fit=Basis.from_scale(Vector3(.72,.32,.42)/box.size)
 var bundle_mesh=SurfaceTool.new()
 bundle_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 bundle_mesh.set_material(paint)
 bundle_mesh.append_from(model,0,Transform3D(fit,-(fit*box.get_center())))
 return bundle_mesh.commit()

# Four rows per band give the camera coarse culling. Only changed bands need
# new instance transforms. The wind bends the mature layer at ground level.
class Band:
 var start:int
 var stop:int
 var used:=0
 var stages:Array[MultiMesh]=[]
 var wind:MultiMeshInstance3D

const RIPE=25
const POP=.28
var bands:Array[Band]=[]
var poses:Array[Transform3D]=[]
var heights:=PackedFloat32Array()
var growth_steps:=PackedInt32Array()
var ages:=PackedFloat32Array()
var cols:int
var rows:int
var open:int
var first_new:int
var progress:=0.
var breeze:=0.
var farmer:=Vector3(0,0,999)
var plots:MultiMesh
var survey:MultiMesh
var sparks:MultiMesh
var flags:MeshInstance3D

func batch(parent:Node3D,label:String,model:Mesh,capacity:int,shadow:=true)->MultiMeshInstance3D:
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=model
 mm.instance_count=capacity
 mm.visible_instance_count=0
 var node=MultiMeshInstance3D.new()
 node.name=label
 node.multimesh=mm
 if not shadow: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func furrow(soil:Color):
 var reach=cols*.9-.728
 for i in range(2):
  var radius=.68-.083*i
  var p=Vector3(0,-.04+.014*i,0)
  var tone=(soil.darkened(.23) if i==0 else soil).to_html(false)
  block(p,Vector3(reach*2,.019,radius*2),tone)
  for side in [-1,1]:
   put("penny",p+Vector3.RIGHT*reach*side,Vector3(radius,.019,radius),tone)
 var shade=soil.darkened(.158).to_html(false)
 for col in range(cols):
  var p=Vector3((col-(cols-1)*.5)*1.8,-.01,0)
  dot(p,.612,.399,shade)
  for side in [-1,1]:
   block(p+Vector3.BACK*side*.419,Vector3(1.64,.009,.048),shade)
 return bake()

func fallow(lawn:Color):
 var mark=lawn.lerp(Color("fff3b7"),.36).to_html(false)
 block(Vector3(0,-.038,0),Vector3(cols*1.8-.27,.015,1.32),lawn.darkened(.156).to_html(false))
 for i in range(cols*2):
  var x=(i+.5-cols)*.9
  if absf(x)<2.2: continue
  for side in [-1,1]:
   block(Vector3(x,-.026,side*.628),Vector3(.576,.009,.092),mark)
 return bake()

func plant_field(parent:Node3D,spec:Dictionary,soil:Color,lawn:Color,trim:String):
 cols=spec.cols
 rows=spec.rows
 open=spec.open_rows
 first_new=open
 plots=batch(parent,"Furrows",furrow(soil),rows,false).multimesh
 survey=batch(parent,"Survey",fallow(lawn),rows,false).multimesh
 # The inner markers frame the expansion pad even on a 16-column farm.
 # All four posts sit just beyond the traversable edge of the current land.
 for side in [-1,1]:
  var p=Vector3(3.15*side,0,-1.48)
  var reach=cols*.9+.38-3.15
  post(p,.672)
  post(p+Vector3.RIGHT*side*reach,.672)
  block(p+Vector3(.5*side*reach,.489,0),Vector3(reach,.122,.107),"ffe392")
  block(p+Vector3.UP*.999,Vector3(.077,.743,.081),"8b4e32")
  for j in range(3):
   block(p+Vector3(side*(.116+j*.186),1.137,0),Vector3(.191,.43-j*.123,.075),trim if j!=1 else "ffffcf")
 flags=MeshInstance3D.new()
 flags.mesh=bake()
 parent.add_child(flags)
 sprig(Vector3.ZERO,Vector3(.082,.217,.077),"ffde58",0.)
 block(Vector3.ZERO,Vector3(.307,.072,.082),"fff6ce")
 sparks=batch(parent,"Bloom",bake(),cols*6,false).multimesh
 var models=[field_mesh(spec.kind,0),field_mesh(spec.kind,1),field_mesh(spec.kind,2)]
 for row in range(0,rows,4):
  var band=Band.new()
  band.start=row*cols
  band.stop=mini(row+4,rows)*cols
  for j in range(models.size()):
   var node=batch(parent,"Plants_%d_%d"%[row,j],models[j],band.stop-band.start,j==2)
   # The reserved slots have identity transforms until first use. Keep
   # uncropped bands out of the view and shadow passes regardless.
   var lower=mini(row+4,rows)
   node.multimesh.custom_aabb=AABB(Vector3(-cols*.9-.16,-.15,-2.94-(lower-1)*1.8),Vector3(cols*1.8+.32,2.35,(lower-row)*1.8+.08))
   band.stages.append(node.multimesh)
   if j==2: band.wind=node
  bands.append(band)
 for row in range(rows):
  for col in range(cols):
   var pos=Vector3((col-(cols-1)*.5)*1.8,0,-2.-1.8*row)
   var orientation=Basis(Vector3.UP,rng.randf_range(-.115,.115))
   poses.append(Transform3D(orientation.scaled(Vector3.ONE*rng.randf_range(.94,1.049)),pos))
 heights.resize(poses.size())
 growth_steps.resize(poses.size())
 growth_steps.fill(-1)
 ages.resize(poses.size())
 ages.fill(POP)
 draw_land()

func draw_land():
 var built=0
 for row in range(rows):
  var tr=Transform3D(Basis.IDENTITY,Vector3(0,0,-2.-1.8*row))
  var t=progress-(row-first_new)*.15
  if row<open and (row<first_new or t>.01):
   if row>=first_new:
    tr.basis.x.x=maxf(.001,smoothstep(0,.51,t))
    tr.basis.z.z=maxf(.001,smoothstep(0,.32,t))
   plots.set_instance_transform(built,tr)
   built+=1
  else: survey.set_instance_transform(row-built,tr)
 plots.visible_instance_count=built
 survey.visible_instance_count=rows-built
 flags.visible=open<rows
 flags.position.z=-2.-open*1.8
 var count=0
 for i in range(first_new*cols,open*cols):
  var p=poses[i].origin
  var t=(progress-.17-.15*(i/cols-first_new)-.37*absf(p.x)/(cols*.9))/.56
  if t<=0 or t>=1: continue
  var scale=sin(PI*t)
  var point=p+Vector3(.28*sin(2*i+t),.619+t*1.21+scale*.919,.23*cos(i*4))
  var face=Basis.from_euler(Vector3(-.66,.618,t+.354*sin(i*4.28)))
  sparks.set_instance_transform(count,Transform3D(face.scaled(Vector3.ONE*scale),point))
  count+=1
 sparks.visible_instance_count=count

func redraw(band:Band):
 var counts=[0,0,0]
 for i in range(band.start,band.used):
  var value=growth_steps[i]
  var stage=2 if value==RIPE else 1 if value>0 else 0
  var tr=poses[i]
  var h=heights[i]
  if h<=0: continue
  tr.basis=tr.basis.scaled_local(Vector3(minf(h*1.5,1.),h,minf(h*1.5,1.)))
  band.stages[stage].set_instance_transform(counts[stage],tr)
  counts[stage]+=1
 for j in range(3): band.stages[j].visible_instance_count=counts[j]

func tend(growth:Array,open_rows:int,motion:bool,dt:float):
 var changed=open_rows!=open
 if changed:
  first_new=mini(open,open_rows) if motion else open_rows
  open=open_rows
  progress=0
 if changed or first_new<open:
  progress+=dt
  if not motion or progress>1.16+(open-first_new)*.15: first_new=open
  draw_land()
 breeze=fmod(breeze+dt,TAU) if motion else 0.
 for band in bands:
  var stop=mini(open*cols,band.stop)
  var dirty=band.used!=stop
  band.used=stop
  if motion and stop>band.start:
   var swing=.038*sin(breeze*2.+band.start*.062)
   band.wind.basis=Basis(Vector3.RIGHT,Vector3(swing,1,swing*.36),Vector3.BACK)
  elif band.wind.basis!=Basis.IDENTITY: band.wind.basis=Basis.IDENTITY
  for i in range(band.start,stop):
   var g:float=growth[i]
   var step=RIPE if g>=1. else 0 if g<.145 else 1+int(g*23.)
   var old=growth_steps[i]
   if step!=old:
    if old>=0 and (step==RIPE or old==0): ages[i]=0.
    growth_steps[i]=step
    dirty=true
   var h=1. if step==0 or step==RIPE else .423+step*.031
   var p=poses[i].origin
   if ages[i]<POP:
    ages[i]=minf(POP,ages[i]+dt) if motion else POP
    var t=ages[i]/POP
    h*=.63+.37*smoothstep(0,.78,t)+.11*sin(PI*t)
   if i>=first_new*cols:
    var t=(progress-.095-.15*(i/cols-first_new)-.365*absf(p.x)/(cols*.9))/.363
    h*=smoothstep(0,1,t)+.13*sin(PI*smoothstep(.35,1,t))
   var d=p-farmer
   if step==RIPE and d.length_squared()<2.74 and d.x*.588+d.z*.809>-.48:
    h*=lerpf(.35,1.,smoothstep(.47,1.65,d.length()))
   if absf(h-heights[i])>.001:
    heights[i]=h
    dirty=true
  if dirty: redraw(band)
