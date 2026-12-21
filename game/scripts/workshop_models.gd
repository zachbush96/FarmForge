extends RefCounted
# Farm Road workshops. Original procedural models and palette, CC0-1.0.
# All distances in metres. Each static part or moving assembly bakes into
# one indexed surface with a shared vertex-colour material and no textures.

const WARM="fff1be"
const BRASS="ffb33e"
const WOOD="ac5a38"
const OAK="df9051"
const INK="203c4a"
const IRON="385764"
const GLASS="65c8d4"
const MINT="86f4cd"
const RED="ef4d36"
# Awning, shaded fabric, painted timber and produce highlight.
const PALETTES=[
 ["e8473c","9f3441","256965","ff6850"],
 ["398dd4","305a96","237475","6278c3"],
 ["955ccc","633b89","2b736d","a66adb"],
 ["ffb323","df732d","266958","ffcd37"],
 ["f97929","b94433","38654f","ffa234"],
 ["a57ada","674d99","4c6481","c5a5fc"],
 ["219b90","176c6c","345576","fffdeb"],
 ["ed7596","a53c67","277265","bddd44"]
]
const FRONT=Vector3(PI*.5,0,0)
const SIDE=Vector3(0,0,-PI*.5)
var fabric:String
var shade:String
var timber:String
var fruit:String
var crop:String
var variant:int
var material:=StandardMaterial3D.new()
var surface:SurfaceTool
var primitives:Dictionary={}
var count:=0

func _init(spec:Dictionary):
 var dyes=PALETTES[posmod(int(spec.theme),PALETTES.size())]
 fabric=dyes[0]
 shade=dyes[1]
 timber=dyes[2]
 fruit=dyes[3]
 crop=spec.kind
 variant=posmod(int(spec.seed),3)
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.roughness=.84
 primitives["box"]=BoxMesh.new().surface_get_arrays(0)
 var orb=SphereMesh.new()
 orb.radial_segments=7
 orb.rings=3
 orb.radius=.5
 orb.height=1.
 primitives["orb"]=orb.surface_get_arrays(0)
 begin()

func begin():
 surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(material)
 count=0

func finish(parent:Node3D,label:String,center:=Vector3.ZERO)->MeshInstance3D:
 var node=MeshInstance3D.new()
 node.name=label
 node.mesh=surface.commit()
 parent.add_child(node)
 node.position=center
 begin()
 return node

func part(id,p:Vector3,size:Vector3,tint:String,angles:=Vector3.ZERO):
 var data=primitives[id]
 var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var basis=Basis.from_euler(angles)
 var tr=Transform3D(basis.scaled_local(size),p)
 var inv=basis.scaled_local(Vector3.ONE/size)
 surface.set_color(Color(tint))
 for i in range(vertices.size()):
  surface.set_normal((inv*normals[i]).normalized())
  surface.add_vertex(tr*vertices[i])
 for i in data[Mesh.ARRAY_INDEX]:
  surface.add_index(count+i)
 count+=vertices.size()

func box(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,angles:=Vector3.ZERO):
 part("box",Vector3(x,y,z),Vector3(w,h,d),tint,angles)

func orb(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,angles:=Vector3.ZERO):
 part("orb",Vector3(x,y,z),Vector3(w,h,d),tint,angles)

func drum(x:float,y:float,z:float,r:float,h:float,tint:String,angles:=Vector3.ZERO,ratio:=1.0):
 if not primitives.has(ratio):
  var wheel=CylinderMesh.new()
  wheel.height=1.
  wheel.radial_segments=12
  wheel.rings=0
  wheel.bottom_radius=1.
  wheel.top_radius=ratio
  primitives[ratio]=wheel.surface_get_arrays(0)
 part(ratio,Vector3(x,y,z),Vector3(r,h,r),tint,angles)

# Mitred corners break up the straight edges of counters and vehicle bodies.
func deck(x:float,y:float,z:float,w:float,h:float,d:float,cut:float,tint:String):
 var a=w*.5
 var b=d*.5
 var ring=[Vector2(a,b-cut),Vector2(a-cut,b),Vector2(-a+cut,b),Vector2(-a,b-cut),
  Vector2(-a,-b+cut),Vector2(-a+cut,-b),Vector2(a-cut,-b),Vector2(a,-b+cut)]
 surface.set_color(Color(tint))
 var mid=Vector3(x,y,z)
 var rise=Vector3.UP*h*.5
 for i in range(8):
  var v=ring[i]
  var u=ring[(i+1)%8]
  var p=mid+Vector3(v.x,0,v.y)
  var q=mid+Vector3(u.x,0,u.y)
  surface.set_normal(Vector3.UP.cross(q-p).normalized())
  for point in [p-rise,q-rise,q+rise,p+rise]: surface.add_vertex(point)
  for j in [0,1,2,0,2,3]: surface.add_index(count+j)
  count+=4
 for sign_y in [-1,1]:
  surface.set_normal(Vector3.UP*sign_y)
  for v in ring: surface.add_vertex(mid+Vector3(v.x,0,v.y)+rise*sign_y)
  for i in range(1,7):
   surface.add_index(count)
   surface.add_index(count+i+(1 if sign_y<0 else 0))
   surface.add_index(count+i+(0 if sign_y<0 else 1))
  count+=8

func slant(degrees:float)->Vector3:
 return Vector3(0,0,deg_to_rad(degrees))

# Hand-painted farm medallions, with a raised silhouette for each crop.
func crest(x:float,y:float,z:float,r:float):
 drum(x,y,z,r,r*.24,shade,FRONT)
 drum(x,y,z+r*.13,r*.91,r*.12,("708e94" if crop=="cotton" else WARM),FRONT)
 z+=r*.22
 match crop:
  "berry","grape":
   for row in range(3):
    for j in range(3-row):
     orb(x+r*(j-1+row*.5)*.39,y+r*(.28-.39*row),z,.46*r,.45*r,.26*r,fruit if j%2==0 else shade)
  "sunflower":
   for i in range(9):
    var a=i*TAU/9
    orb(x+r*cos(a)*.52,y+r*sin(a)*.52,z,.54*r,.31*r,.21*r,fruit,Vector3(0,0,a))
   drum(x,y,z+.09*r,.37*r,r*.24,"82402a",FRONT)
   return
  "lavender":
   for side in [-1,0,1]:
    var tilt=slant(-side*17)
    box(x+side*.27*r,y,z,.074*r,1.16*r,.1*r,"32875d",tilt)
    for i in range(3):
     orb(x+side*(.26+i*.083)*r,y+(i*.23-.025)*r,z+.07*r,.31*r,.39*r,.21*r,shade if i==0 else fruit,tilt)
   return
  "pumpkin","cotton":
   for i in [-1,1,0]:
    orb(x+i*.31*r,y-.14*r,z+(.08*r if i==0 else 0.),r*.65,r*(1.-.19*absf(i)),r*.35,fruit if i==0 else ("c9dbd8" if crop=="cotton" else fabric))
  "pear":
   orb(x,y-.28*r,z,r*.99,r*.86,r*.33,fruit)
   orb(x,y+.09*r,z,r*.62,r,r*.35,fruit)
  _:
   for side in [-1,1]:
    orb(x+side*.22*r,y-.12*r,z,.78*r,1.03*r,.31*r,fruit,slant(side*-15))
 orb(x+.21*r,y+.51*r,z+.05*r,r*.58,r*.28,r*.23,"398254",slant(25))

# The shop canopy sits over the register at the left. The full selling,
# cash and stock surfaces remain unobstructed, even at maximum level.
func counter(parent:Node3D):
 deck(-1.13,.46,0,4.94,1.0,1.12,.12,timber)
 deck(-1.13,.105,0,5.04,.18,1.2,.14,INK)
 for i in range(16):
  var x=i*.288-3.29
  box(x,.55,.569,.255,.67,.044,timber if i%2==0 else IRON)
 for x in [-3.39,-1.45,1.18]:
  box(x,.54,.59,.13,.85,.073,OAK)
  for y in [.27,.81]:
   box(x,y,.64,.08,.08,.036,BRASS)
 deck(-1.13,.936,0,5.07,.14,1.31,.15,WOOD)
 deck(-1.13,1.002,0,5.12,.084,1.36,.16,"ffd794")
 box(0,1.043,0,2.55,.014,1.09,OAK)
 for x in [-3.49,-2.26]:
  box(x,1.76,.2,.12,1.63,.125,WOOD)
  for y in [1.15,2.26]:
   box(x,y,.2,.16,.11,.16,BRASS)
 # Curved canvas at the orchards, a saltbox by the lake, a ridged canopy
 # in the vineyards and a raised centre on the prairie market.
 var lake=crop in ["berry","cotton"]
 var ridge=crop in ["grape","lavender"]
 var prairie=crop in ["sunflower","pear"]
 for j in range(8):
  var x=-3.923+j*.282
  var tint=fabric if j%2==0 else WARM
  var rise=.18 if prairie and j in [2,3,4,5] else 0.
  if lake:
   box(x,2.548,.232,.283,.121,1.726,tint,Vector3(.183,0,0))
   box(x,2.448,.005,.282,.203,1.224,shade)
  for side in [-1,1]:
   if ridge:
    box(x,2.645,.23+side*.407,.283,.126,.968,tint,Vector3(side*.555,0,0))
   elif not lake:
    for k in [0,1]:
     box(x,2.61-.14*k+rise,.23+side*(.215+k*.413),.283,.104,.474,tint,Vector3(side*(.16+.32*k),0,0))
   var edge=.23+side*.819
   box(x,2.268+rise*.5,edge,.28,.22+rise,.082,tint)
   if lake or ridge:
    box(x,2.178,edge,.19,.19,.078,tint,slant(45))
   else:
    drum(x,2.168,edge,.141,.079,tint,FRONT)
 if ridge: box(-2.936,2.908,.23,2.375,.123,.141,WOOD)
 if prairie: deck(-2.936,2.538,.23,1.19,.322,1.649,.065,timber)
 box(-2.936,2.36,.227,2.24,.1,1.6,WOOD)
 box(-2.936,2.677,.899,.125,.467,.192,WOOD)
 crest(-2.936,2.943,1.091,.468)
 deck(-1.74,1.142,.138,.72,.194,.56,.092,INK)
 box(-1.74,1.38,.258,.624,.31,.128,IRON,Vector3(-.26,0,0))
 box(-1.74,1.405,.328,.49,.163,.035,MINT,Vector3(-.26,0,0))
 box(-1.74,1.248,.03,.53,.043,.18,WARM)
 for i in range(6):
  box(-1.04+i*.414,.50,.612,.225,.225,.067,BRASS if i%2 else WARM,slant(45))
 finish(parent,"Market")

func till(parent:Node3D):
 deck(0,.27,0,1.54,.62,1.12,.094,timber)
 deck(0,.065,0,1.6,.14,1.18,.075,INK)
 deck(0,.562,0,1.68,.112,1.24,.08,"fac475")
 deck(0,.632,0,1.59,.056,1.16,.052,INK)
 box(0,.324,.573,1.05,.25,.044,IRON)
 box(0,.352,.6,.59,.104,.055,BRASS)
 for x in [-.672,.672]:
  box(x,.316,.572,.079,.33,.051,BRASS)
 finish(parent,"CashDesk")

func pallet(parent:Node3D):
 for x in [-1.08,0,1.08]: box(x,.043,0,.25,.16,2.108,WOOD)
 for i in range(7):
  var z=(i-3)*.31
  box(0,.124,z,2.56,.092,.287,OAK if i%2 else "d27a45")
  for x in [-1.105,1.105]:
   box(x,.165,z,.058,.01,.063,IRON)
 for x in [-1.27,1.27]:
  for z in [-.922,.922]:
   box(x,.102,z,.082,.132,.233,timber)
 finish(parent,"StockPallet")

func shop(parent:Node3D,level:int):
 # Secondary wrap desk and receipt roll occupy the gap beside the main tray.
 deck(1.824,.37,0,.935,.82,1.06,.071,timber)
 deck(1.824,.786,0,1.03,.095,1.16,.083,OAK)
 deck(1.824,.838,0,1.02,.061,1.14,.075,WARM)
 for i in range(3):
  box(1.82,.195+i*.206,.537,.74,.167,.058,IRON)
  box(1.82,.195+i*.206,.571,.223,.056,.062,BRASS)
 box(1.82,.91,-.18,.69,.08,.49,shade)
 drum(1.82,.995,-.34,.12,.6,WARM,SIDE)
 if level>=2:
  # Brass roof rails and corner finials flank the crop medallion.
  box(-2.936,2.372,1.104,2.33,.091,.079,BRASS)
  for x in [-4.011,-1.862]:
   drum(x,2.651,.195,.066,.512,WOOD)
   drum(x,2.882,.195,.104,.132,BRASS)
   orb(x,3.016,.195,.222,.239,.222,BRASS)
 if level>=3:
  for x in [-3.882,-2.111]:
   box(x,1.995,.56,.049,.41,.06,INK)
   drum(x,1.844,.56,.138,.111,BRASS)
   orb(x,1.706,.56,.323,.354,.323,"ffec87")
   drum(x,1.525,.56,.087,.059,BRASS)
  box(.0,.89,.643,2.39,.074,.084,BRASS)
 if level>=4:
  deck(-4.168,.44,0,1.14,.94,1.08,.067,IRON)
  deck(-4.168,.956,0,1.19,.133,1.214,.083,OAK)
  for i in range(4):
   box(-4.543+.25*i,.537,.556,.22,.675,.031,fabric if i%2 else WARM)
  drum(-4.211,1.225,.099,.266,.414,shade,Vector3.ZERO,1.21)
  for i in range(5):
   var a=i*TAU/5
   orb(-4.211+cos(a)*.229,1.45+.162*absf(cos(a)),.099+sin(a)*.19,.322,.44,.27,"509a3c")
   orb(-4.211+cos(a)*.272,1.646+.173*absf(cos(a)),.1+sin(a)*.23,.2,.189,.189,fabric if i%2 else WARM)
 if level>=5:
  drum(-4.576,1.916,-.37,.059,1.86,WOOD)
  drum(-4.576,2.846,-.37,.106,.11,BRASS)
  for i in range(3):
   box(-4.577-.265*i,2.8-i*.059,-.37,.268,.456-.087*i,.053,fabric if i%2==0 else WARM)
  deck(1.824,1.134,.166,.64,.178,.338,.064,IRON)
  box(1.824,1.144,.34,.444,.086,.034,MINT)
 finish(parent,"WrapDesk")

func bank(parent:Node3D):
 deck(1.36,.386,0,.796,.84,.88,.14,INK)
 deck(1.36,.561,0,.871,.775,.956,.12,timber)
 for y in [.263,.972]: deck(1.36,y,0,.941,.119,1.035,.139,BRASS)
 drum(1.36,.612,.496,.293,.112,INK,FRONT)
 drum(1.36,.612,.563,.245,.071,"9bccb9",FRONT)
 drum(1.36,.612,.622,.112,.081,IRON,FRONT)
 for i in range(3):
  box(1.36,.612,.67,.362,.051,.061,WARM,Vector3(0,0,PI*i/3))
 deck(1.36,1.131,0,.674,.239,.749,.09,IRON)
 box(1.36,1.148,.39,.527,.094,.034,MINT)
 finish(parent,"Safe")
 drum(0,0,0,.356,.122,BRASS,FRONT)
 for side in [-1,1]:
  drum(0,0,.061*side,.299,.021,"ef8c25",FRONT)
  box(0,0,.075*side,.271,.271,.025,"fff085",slant(45))
 finish(parent,"Coin",Vector3(1.36,1.646,0))

func building_site(parent:Node3D):
 deck(0,.054,0,3.085,.18,2.27,.174,"897762")
 deck(0,.132,0,2.911,.124,2.098,.136,"baa184")
 for x in [-1.24,1.24]:
  for z in [-.853,.853]:
   var h=1.04 if z<0 else 1.58
   box(x,h*.5,z,.153,h,.158,WOOD)
   box(x,h,z,.215,.117,.226,BRASS)
 for y in [.521,1.035]:
  box(0,y,.853,2.64,.235,.128,OAK)
  for i in range(8):
   box(-1.113+i*.315,y,.931,.159,.243,.036,WARM if i%2 else shade,slant(-23))
 for i in range(4):
  box(-.412,.243+i*.113,-.226,1.413,.109,.277,OAK if i%2 else WOOD,Vector3(0,.045*i,0))
 drum(.646,.398,-.129,.421,.32,fabric)
 drum(.646,.576,-.129,.361,.077,INK)
 drum(.646,.658,-.129,.161,.158,BRASS)
 for i in range(4):
  box(.646,.398,-.129,.949,.242,.148,fabric,Vector3(0,i*PI*.25,0))
 finish(parent,"Scaffold")

func press(parent:Node3D,level:int):
 # Short apron on the field-facing edge. Taller machinery stays to the left
 # and rear so the player and the offload pad remain visible from the path.
 deck(0,.105,0,3.15,.289,2.35,.177,IRON)
 deck(0,.245,0,3.091,.112,2.31,.15,OAK)
 deck(-.16,.562,.049,2.689,.514,1.79,.161,timber)
 deck(-.16,.823,.049,2.78,.131,1.86,.169,INK)
 deck(-.16,.923,.049,2.71,.083,1.783,.152,"8eaea7")
 box(.466,.806,-.93,1.204,.102,.494,"648d96",Vector3(-.274,0,0))
 for x in [-.133,1.064]:
  box(x,.877,-.933,.084,.239,.48,BRASS,Vector3(-.274,0,0))
 for j in range(5):
  box(.46,.897,-.781-j*.085,.92,.014,.028,INK,Vector3(-.274,0,0))
 # Spindle and squeeze cage under the crosshead.
 for x in [-.54,.942]:
  box(x,1.626,.078,.221,1.492,.362,fabric)
  for y in [1.089,2.119]: box(x,y,.078,.287,.139,.425,BRASS)
 deck(.201,2.333,.078,1.879,.309,.65,.1,fabric)
 deck(.201,2.489,.078,1.94,.075,.686,.11,shade)
 drum(.201,1.07,.076,.581,.234,WOOD)
 drum(.201,1.177,.076,.61,.097,BRASS)
 drum(.201,1.237,.076,.529,.053,INK)
 drum(.201,2.512,.076,.191,.131,IRON)
 for i in range(6): box(-1.142+i*.191,.587,.967,.108,.2,.055,INK,slant(-19))
 # Cast side drive.
 deck(-1.014,1.349,.05,.676,.94,1.514,.073,shade)
 drum(-1.017,1.694,.04,.342,.239,fabric)
 drum(-.876,1.426,.502,.258,.375,INK,FRONT)
 if level>=2:
  # Gravity feed hopper, brass band and return pipe.
  drum(-1.017,1.952,.04,.232,.416,IRON)
  drum(-1.017,2.335,.04,.225,.474,BRASS,Vector3.ZERO,2.17)
  drum(-1.017,2.585,.04,.52,.103,fabric)
  drum(-1.017,2.637,.04,.451,.028,INK)
  drum(.917,.669,.941,.167,.158,IRON,FRONT)
  drum(.917,.669,1.039,.106,.088,MINT,FRONT)
 if level>=3:
  drum(-.359,1.936,-.56,.143,1.87,IRON)
  drum(-.359,2.916,-.56,.195,.19,BRASS)
  drum(-.359,3.035,-.56,.151,.119,INK)
  drum(.197,2.487,.444,.347,.174,shade,FRONT)
  drum(.197,2.487,.549,.288,.07,WARM,FRONT)
  for i in range(5):
   var a=.34+.61*i
   box(.197+.212*cos(a),2.487+.212*sin(a),.59,.036,.065,.027,RED if i==0 else INK,Vector3(0,0,a-PI*.5))
 if level>=4:
  deck(1.222,1.152,.359,.557,.959,1.091,.103,shade)
  deck(1.222,1.655,.359,.594,.135,1.126,.106,fabric)
  for i in range(4): box(1.514,1.199,.02+.189*i,.021,.398,.111,INK)
  for x in [-.52,.942]:
   drum(x,1.724,.501,.104,1.137,IRON)
   drum(x,1.958,.501,.151,.521,BRASS)
 if level>=5:
  # Extra compressor and gauge crown.
  drum(-.914,2.267,-.677,.173,1.612,shade)
  drum(-.914,3.13,-.677,.232,.157,fabric)
  drum(-.914,3.22,-.677,.169,.052,INK)
  box(.195,2.69,-.034,1.619,.25,.32,timber)
  for x in [-.5,.88]:
   drum(x,2.819,-.034,.133,.176,BRASS)
   orb(x,2.966,-.034,.228,.23,.228,MINT)
 finish(parent,"Press")
 drum(0,0,0,.512,.157,shade,FRONT)
 drum(0,0,.092,.406,.087,INK,FRONT)
 for i in range(4):
  var a=i*PI*.25
  box(0,0,.151,.831,.079,.069,BRASS,Vector3(0,0,a))
  box(0,0,0,1.166,.141,.145,shade,Vector3(0,0,a))
 drum(0,0,.197,.152,.087,WARM,FRONT)
 drum(.288,0,.178,.063,.085,RED,FRONT)
 finish(parent,"Flywheel",Vector3(-.876,1.415,.872)).scale=Vector3(.85,.85,1.)
 drum(0,.565,0,.103,1.16,"98abb1")
 drum(0,.21,0,.176,.311,IRON)
 drum(0,.035,0,.488,.167,shade)
 drum(0,-.059,0,.511,.078,BRASS)
 finish(parent,"Ram",Vector3(.201,1.87,.076))
 if level>=3:
  box(0,.085,0,.041,.244,.042,RED)
  drum(0,0,.021,.056,.075,INK,FRONT)
  finish(parent,"Needle",Vector3(.197,2.487,.611))

func water(parent:Node3D,level:int):
 var h=1.476+level*.135
 for x in [-.632,.632]:
  for z in [-.632,.632]:
   box(x,h*.5,z,.145,h+.082,.145,WOOD)
   deck(x,.095,z,.284,.269,.284,.047,IRON)
  box(x,h*.533,0,.107,.13,1.724,OAK,Vector3(.789*signf(x),0,0))
  box(0,h*.533,x,1.724,.148,.119,OAK,slant(44*signf(x)))
 deck(0,h,0,1.922,.144,1.922,.203,timber)
 var height=1.126+.199*level
 drum(0,h+height*.5,0,.882,height,"4a9ab6")
 for y in [h+.139,h+height-.087]:
  drum(0,y,0,.932,.122,IRON)
 drum(0,h+height+.189,0,1.013,.437,fabric,Vector3.ZERO,.24)
 drum(0,h+height+.429,0,.276,.12,BRASS)
 box(.333,h+height*.49,.838,.158,height*.83,.089,INK,Vector3(0,.472,0))
 var amount=height*.76*level/4.
 box(.365,h+.288+amount*.5,.896,.076,amount,.068,"9ff8f9",Vector3(0,.472,0))
 if level>=2:
  for x in [-.414,-.102]:
   box(x,h*.49+height*.478,.934,.039,h+height,.051,IRON)
  for i in range(10):
   box(-.261,.317+i*.291,.96,.376,.044,.054,BRASS)
 if level>=3:
  drum(.793,(h+height)*.5,.376,.104,h+height,BRASS)
  drum(1.018,.461,.376,.117,.588,BRASS,SIDE)
  drum(1.283,.33,.376,.142,.454,IRON)
 if level>=4:
  drum(0,h+height+.774,0,.072,.72,IRON)
  drum(0,h+height+1.017,.21,.114,.493,BRASS,FRONT)
 finish(parent,"WaterTower")
 if level>=4:
  for i in range(8):
   var a=i*PI*.25
   box(.351*cos(a),.351*sin(a),0,.679,.149,.062,WARM if i%2 else fabric,Vector3(0,0,a))
  drum(0,0,.055,.135,.15,BRASS,FRONT)
  finish(parent,"WindPump",Vector3(0,h+height+1.017,.449))

func silos(parent:Node3D,level:int):
 for i in range(level):
  var x=[.522,-.782,.369][i]
  var z=[-.671,.151,.88][i]
  var h=[2.53,1.964,2.084][i]+.12*variant
  drum(x,.091,z,.712,.229,INK)
  drum(x,h*.5,z,.634,h,WARM if i%2==0 else timber)
  for j in range(10):
   var a=j*TAU/10
   box(x+.621*cos(a),h*.5,z+.621*sin(a),.048,h,.049,"ddb37a" if i%2==0 else IRON)
  for y in [.323,h*.55,h-.153]:
   drum(x,y,z,.664,.101,shade)
  drum(x,h+.03,z,.72,.109,fabric)
  drum(x,h+.326,z,.72,.526,fabric,Vector3.ZERO,.167)
  drum(x,h+.626,z,.142,.158,IRON)
  box(x,.665,z+.613,.493,.932,.159,INK)
  box(x,.654,z+.71,.401,.754,.066,OAK)
  box(x,.938,z+.749,.324,.081,.051,BRASS)
 if level==3:
  drum(-.188,2.613,.231,.07,1.637,IRON,SIDE)
  for x in [-.836,.41]: drum(x,2.36,.231,.074,.545,IRON)
 finish(parent,"Silos")

func office(parent:Node3D):
 # Half-timber dispatch house. The short eaves stay behind the seller lane.
 deck(0,.156,0,2.845,.389,1.974,.122,IRON)
 box(0,1.059,0,2.64,1.623,1.764,WARM)
 for x in [-1.24,-.302,1.24]:
  box(x,1.125,.891,.147,1.767,.171,WOOD)
 for z in [-.82,.82]:
  box(1.313,1.083,z,.123,1.616,.133,WOOD)
 for y in [.352,1.836]:
  deck(0,y,0,2.836,.141,1.948,.064,timber)
 box(-.787,.872,.923,.736,1.503,.105,shade)
 box(-.787,.872,.99,.582,1.39,.058,fabric)
 box(-.787,1.213,1.031,.452,.474,.043,GLASS)
 drum(-.585,.739,1.059,.058,.075,BRASS,FRONT)
 box(.477,1.104,.916,1.236,.916,.128,timber)
 for i in range(3):
  box(.084+.386*i,1.175,.987,.318,.563,.066,GLASS)
  box(.059+.386*i,1.3,1.026,.268,.059,.033,"b9f4de",slant(21))
 deck(.477,.734,1.04,1.372,.129,.438,.046,OAK)
 box(1.328,1.136,0,.069,.716,1.159,INK)
 for z in [-.251,.251]: box(1.367,1.136,z,.027,.54,.428,GLASS)
 if crop in ["grape","lavender","pumpkin"]:
  # High, braced gable with overhanging eaves and a ridge beam.
  for i in range(6):
   box(0,1.975+i*.16,0,2.464-i*.403,.18,1.819,WARM)
  for side in [-1,1]:
   box(.746*side,2.357,0,1.883,.185,2.082,fabric,slant(-side*37))
   box(.746*side,2.337,1.048,1.896,.161,.087,shade,slant(-side*37))
  box(0,2.912,0,.179,.144,2.212,shade)
 elif crop in ["berry","cotton","pear"]:
  # A vented clerestory and dormer above the seaside post office.
  deck(0,1.924,0,3.041,.194,2.117,.123,shade)
  for side in [-1,1]:
   box(0,2.146,.554*side,3.05,.147,1.166,fabric,Vector3(side*.33,0,0))
  deck(0,2.34,0,1.731,.433,.66,.071,timber)
  for x in [-.521,0,.521]:
   box(x,2.403,.346,.378,.179,.041,GLASS)
  deck(0,2.631,0,1.942,.168,.871,.074,shade)
 else:
  for i in range(5):
   deck(0,1.876+i*.148,0,3.054-.319*i,.188,2.177-.388*i,.076,fabric if i%2==0 else shade)
  deck(0,2.586,0,1.699,.169,.489,.079,shade)
 drum(.255,2.181,1.007,.416,.377,timber,FRONT)
 drum(.255,2.181,1.203,.349,.094,WARM,FRONT)
 box(.255,2.286,1.258,.038,.264,.049,INK)
 box(.333,2.216,1.258,.199,.044,.049,INK,slant(31))
 drum(.255,2.181,1.279,.052,.069,RED,FRONT)
 box(-.837,2.581,-.396,.259,.701,.336,WOOD)
 box(-.837,2.938,-.396,.364,.114,.456,WARM)
 # Dispatched letters and packages on the office side.
 for i in range(2):
  deck(1.24,.499+i*.251,.988,.551,.241,.522,.036,OAK)
  box(1.24,.519+i*.251,.988,.153,.231,.532,WARM)
 finish(parent,"Office")

func tools(parent:Node3D,level:int):
 deck(0,.133,0,1.206,.321,1.801,.146,WOOD)
 for x in [-.509,.509]:
  box(x,.433,0,.084,.513,1.75,OAK)
 for z in [-.836,.836]:
  box(0,.433,z,1.024,.513,.075,timber)
 deck(0,.688,0,1.173,.085,1.796,.062,BRASS)
 deck(0,.729,0,.918,.029,1.608,.072,INK)
 # A rake or spade for each hand.
 for i in range(level):
  var side=1 if i%2 else -1
  var x=side*.206
  var z=-.572+.382*floori(i/2.)
  var h=.414+.105*posmod(i+variant,3)
  box(x, .73+h*.5,z,.067,h,.067,OAK)
  if i%3:
   box(x,.825+h,z,.333,.244,.058,IRON)
   box(x,.944+h,z,.271,.044,.067,GLASS)
  else:
   box(x,.746+h,z,.408,.062,.065,shade)
   for j in [-1,0,1]: box(x+.151*j,.845+h,z,.046,.211,.049,fabric)
 finish(parent,"ToolCrib")

func van(parent:Node3D,level:int):
 # Local forward -Z. Both axles are separate assemblies, so their rotation
 # is driven by distance travelled rather than a running idle animation.
 deck(0,.416,0,1.446,.246,2.489,.127,INK)
 deck(0,.676,0,1.486,.524,2.476,.16,fabric)
 deck(0,.81,-.661,1.536,.129,1.231,.135,WARM)
 deck(0,1.051,-.596,1.346,.631,1.033,.132,IRON)
 box(0,1.091,-1.113,1.083,.394,.038,GLASS)
 for side in [-1,1]:
  box(.682*side,1.094,-.69,.039,.408,.55,GLASS)
  box(.71*side,1.097,-.723,.021,.344,.063,"c2f2ed",Vector3(-.36,0,0))
  box(.712*side,.936,-.219,.032,.107,.168,INK)
  box(.77*side,1.047,-.984,.191,.144,.14,IRON)
  drum(.498*side,.694,-1.204,.157,.128,INK,FRONT)
  drum(.498*side,.694,-1.28,.116,.036,"fff486",FRONT)
  box(.509*side,.547,1.243,.238,.132,.064,RED)
 deck(0,1.387,-.593,1.488,.148,1.225,.18,WARM)
 box(0,.642,-1.247,.547,.224,.075,INK)
 for y in [.609,.689]: box(0,y,-1.291,.451,.028,.026,"c4d9ce")
 for z in [-1.274,1.256]:
  deck(0,.434,z,1.451,.147,.179,.079,IRON)
 deck(0,1.067,.596,1.443,.783,1.29,.081,WARM)
 deck(0,1.472,.596,1.506,.099,1.342,.071,fabric)
 box(0,1.039,1.245,1.294,.74,.043,timber)
 for side in [-1,1]:
  box(.311*side,1.063,1.275,.564,.621,.043,fabric)
  box(.559*side,1.04,1.314,.076,.198,.045,BRASS)
  for i in range(3):
   box(.725*side,.952+.129*i,.543,.026,.078,.876-i*.167,fabric)
 crest(0,1.067,1.318,.319)
 if level>=2:
  for side in [-1,1]: box(side*.631,1.594,.595,.069,.165,1.164,INK)
  for i in range(3): box(0,1.632,.125+i*.486,1.372,.074,.074,IRON)
  for i in range(2):
   deck(i*.579-.29,1.826,.492,.489,.322,.685,.042,OAK)
   box(i*.579-.29,1.837,.492,.125,.316,.71,WARM)
 if level>=3:
  deck(0,1.491,-.666,.772,.094,.396,.056,IRON)
  for x in [-.219,.219]:
   drum(x,1.622,-.666,.134,.183,BRASS)
   drum(x,1.727,-.666,.124,.045,"ffeb83")
 finish(parent,"Coach")
 for z in [-.734,.749]:
  for side in [-1,1]:
   drum(.688*side,0,0,.324,.241,INK,SIDE)
   drum(.819*side,0,0,.212,.045,WARM,SIDE)
   drum(.851*side,0,0,.115,.052,timber,SIDE)
   for i in range(3):
    var angle=i*TAU/3
    drum(.851*side,.156*cos(angle),.156*sin(angle),.03,.036,IRON,SIDE)
  finish(parent,"Front" if z<0 else "Rear",Vector3(0,.306,z))
