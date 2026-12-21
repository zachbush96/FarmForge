extends RefCounted
# Farm Road regional scenery, CC0-1.0. Positions are local to the property.
const Plants=preload("res://scripts/valley_plants.gd")
const LAWN=["7f9d3f","448858","819e49","96a23e","809546","699d73","57994c","70a94b"]
const TRIM=["bf4834","357a98","8054a0","f1ad32","d66d27","866cb0","327d77","d7728b"]
const SOIL=["935537","795037","a06648","946135","804633","936151","774b32","995839"]
# Three foliage tones, far hill colour, wildflower, shoreline.
const WOODS=[
 ["aa3628","cf5c23","ea932b","829259","ffe7ae","56a5a1"],
 ["195b50","27735d","509858","5c8590","b9c9ff","428ab1"],
 ["427237","6e9a37","90b539","9c9760","c095ff","5daba5"],
 ["6d9137","8eb13b","c0c94a","ae9e55","ffdc4b","86b5ad"],
 ["893b2c","b44625","e7782f","798960","f7b037","438c90"],
 ["2c6b61","569180","7cb160","8586a1","d598f1","70abb3"],
 ["2e7753","5a973a","87bf46","6aa278","fff3c6","449f99"],
 ["b75879","e5819b","ffc2c9","77a56d","ffd6ea","68bcaf"]
]
var field=Plants.new()
var theme:int
var edge:float
var north:float
var lawn:Color
var root:Node3D
var palette:Array
var waterfront:int
var phase:float
var rotor:MeshInstance3D
var speed:=.0

static func harvest_mesh(kind:String)->Mesh:
 return Plants.new().bundle(kind)

func setup(parent:Node3D,spec:Dictionary):
 root=parent
 theme=spec.theme
 field.rng.seed=spec.seed
 edge=maxf(13.,spec.cols*.9+2.)
 north=-2.-spec.rows*1.8-1.15
 palette=WOODS[theme]
 phase=field.rng.randf_range(0,TAU)
 lawn=Color(LAWN[theme]).lightened(field.rng.randf_range(-.032,.039))
 waterfront=1 if spec.seed%2==0 else -1
 if theme in [2,3,5]: waterfront=0
 terrain()
 road()
 borders(spec.cols*.9)
 if waterfront: river()
 scenery()
 verges()
 landmark()
 field.plant_field(parent,spec,Color(SOIL[theme]),lawn,TRIM[theme])

func set_farmer(position:Vector3):
 field.farmer=position

func update_field(growth:Array,open_rows:int,motion:bool,dt:float):
 field.tend(growth,open_rows,motion,dt)
 if rotor and motion: rotor.rotate_z(dt*speed)

func model(label:String,mesh:Mesh,shadow:=true)->MeshInstance3D:
 var piece=MeshInstance3D.new()
 piece.name=label
 piece.mesh=mesh
 if not shadow: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(piece)
 return piece

func terrain():
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(field.paint)
 surface.set_normal(Vector3.UP)
 for row in range(45):
  for col in range(39):
   var x=(col-19)*2.25
   var z=(row-22)*2.25+(north+12)*.5
   var margin=maxf(absf(x)-edge,maxf(north-z,z-12))
   var wash=smoothstep(1,15,margin)
   var n=.48+.204*sin(x*.431+phase)+.227*sin(z*.59+x*.176)+field.rng.randf_range(-.11,.11)
   var tint=lawn.darkened(.104).lerp(lawn.lightened(.046),n)
   surface.set_color(tint.lerp(Color(palette[3]),wash))
   if col==0 or col==38: x*=2.
   if row==0 or row==44: z*=2.
   surface.add_vertex(Vector3(x,-.05,z))
   if row>0 and col>0:
    var index=row*39+col
    for k in [index-40,index-39,index,index-40,index,index-1]: surface.add_index(k)
 model("Pasture",surface.commit(),false)

func road():
 var tile=PlaneMesh.new()
 tile.size=Vector2.ONE
 field.shapes["paver"]=tile
 field.block(Vector3(0,-.041,9),Vector3(132,.016,6),"99876b")
 var half=ceili((edge+4)/.81)
 # The southern branch covers both the queue at -5 and the exit at -7.5.
 field.block(Vector3(-6.,-.041,33.),Vector3(4.86,.016,42.),"99876b")
 for row in range(29):
  var width=half if row<8 else 3
  for col in range(-width,width):
   var x=(col+.5)*.81-(6. if row>=8 else 0.)
   var p=Vector3(x,-.021,6.375+row*.75)
   var trim=row==0 or (row==7 and absf(x+6)>2.43) or (row>=8 and absf(x+6)>1.96)
   var tone=Color("caba9c") if trim else Color("bcaf91")
   tone=tone.lerp(Color(TRIM[theme]),.077).lightened(field.rng.randf_range(-.019,.029))
   field.put("paver",p,Vector3(.772,1,.709),tone.to_html(false))
 model("TradingLane",field.bake(),false)

func rail(p:Vector3,across:bool,length:float,index:int):
 # Keep the posts beyond the playable rectangle, including at full expansion.
 var d=Vector3.RIGHT if across else Vector3.BACK
 var thick=Vector3.BACK if across else Vector3.RIGHT
 if theme in [2,5]:
  for i in range(3):
   var at=p+d*(i+.5)*length/3.
   field.block(at+Vector3.UP*.198,d*(length/3.-.034)+Vector3.UP*.49+thick*.43,"bc9f79" if theme==2 else "9a9b9c")
  field.block(p+d*(length*.5)+Vector3.UP*.494,d*(length-.03)+Vector3.UP*.147+thick*.49,"e7ca94" if theme==2 else "ceccc1")
 else:
  var beam="d09654" if theme in [0,3,4] else "ffdc99" if theme==7 else "aa714e"
  field.block(p+Vector3.UP*.364,Vector3(.186,.815,.187),beam)
  field.block(p+Vector3.UP*.765,Vector3(.245,.095,.236),TRIM[theme])
  for h in [.246,.562]:
   field.block(p+d*length*.5+Vector3.UP*h,d*(length-.13)+Vector3.UP*.133+thick*.105,"fff0bb" if theme in [1,6,7] else "ffcc84")
 if index%3==1:
  var at=p+d*(length*.49)+thick*(.42 if across else -.41*signf(p.x))
  field.bead(at+Vector3.UP*.104,Vector3(.428,.321,.424),"39814c")
  field.daisy(at+Vector3.UP*.413,palette[4])

func borders(limit:float):
 var n=ceili(edge*2./2.21)
 for j in range(n):
  rail(Vector3(-edge+2.*edge*j/n,0,north-.68),true,2.*edge/n,j)
 for side in [-1,1]:
  var pieces=ceili((5.62-north)/2.15)
  var w=(5.62-north)/pieces
  for j in range(pieces):
   rail(Vector3(side*(edge+.68),0,north+j*w),false,w,j)
  # Two unobstructed, mown service strips flank the vegetable beds.
  var x=side*(limit+1.04)
  var tone=lawn.lightened(.029).to_html(false)
  field.put("paver",Vector3(x,-.037,(north-1.)*.5),Vector3(1.33,1,-north-1),tone)
  for i in range(ceili(-north*.7)):
   var z=-1.74-i*1.36
   var p=Vector3(x+field.rng.randf_range(-.51,.51),-.023,z)
   field.dot(p,.185,.106,lawn.darkened(.036).to_html(false))
   field.dot(p+Vector3(.167,0,.133),.093,.05,lawn.lightened(.088).to_html(false))
  field.shrub(side*(edge+.63),12.73,.56)
 # Low foreground beds frame two unobstructed shopper lanes.
 for line in [[-edge,-8.52],[-3.48,-2.1],[6.5,edge]]:
  var pieces=ceili((line[1]-line[0])/1.53)
  var step=(line[1]-line[0])/pieces
  for i in range(pieces):
   var at=Vector3(line[0]+(i+.5)*step,0,13.82)
   field.block(at+Vector3.UP*.139,Vector3(step-.03,.36,.704),"3f863e")
   field.block(at+Vector3.UP*.353,Vector3(step-.064,.151,.708),"75ac3f")
   field.daisy(at+Vector3(.211,.443,.096),palette[4] if i%2 else "fff5c8")
   if i%2: field.daisy(at+Vector3(-.244,.441,-.08),palette[4])
 for x in [-8.68,-3.32]:
  var p=Vector3(x,0,13.83)
  field.post(p,.929)
  field.put("penny",p+Vector3.UP*1.093,Vector3(.172,.244,.172),TRIM[theme])
  field.put("penny",p+Vector3.UP*1.224,Vector3(.195,.069,.195),"ffce63")
  field.shrub(x+signf(x+6)*.551,14.92,.631)
 field.plant(root,"Hedgerows")

func bank(z:float)->Vector2:
 var width=3.84 if theme==1 else 2.77 if theme==6 else 1.973
 var far=width*(1.+.113*cos(phase+z*.26))
 return Vector2(waterfront*(edge+far+1.859+.41*sin(phase+z*.397)),far)

func river():
 # A continuous shoreline, shallows and channel share one opaque surface.
 var water=Color(palette[5])
 var values=[-1.079,-1.,-.76,.76,1.,1.079]
 var colors=[Color("d5b97b"),water.lightened(.26),water,water.lightened(.26),Color("d5b97b")]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(field.paint)
 st.set_normal(Vector3.UP)
 var z=north-25.
 while z<42:
  var a=bank(z)
  var b=bank(z+1.32)
  for j in range(5):
   st.set_color(colors[j])
   for pair in [[a,j,z],[a,j+1,z],[b,j+1,z+1.32],[a,j,z],[b,j+1,z+1.32],[b,j,z+1.32]]:
    st.add_vertex(Vector3(pair[0].x+pair[0].y*values[pair[1]],-.024,pair[2]))
  if z<5.4 or (z>12.4 and z<13.8) or z>17.2:
   for i in range(2):
    var at=Vector3(a.x+a.y*field.rng.randf_range(-.81,.81),-.012,z+.48*i)
    field.put("paver",at,Vector3(field.rng.randf_range(.212,.81),1,.082),water.lightened(.49).to_html(false))
   var edge_point=Vector3(a.x-a.y*waterfront*.932,0,z)
   if theme in [6,7] and field.rng.randf()<.6:
    field.dot(edge_point,.357,.225,"72bc4c")
    field.daisy(edge_point+Vector3.UP*.075,"f9839c")
   elif field.rng.randf()<.69:
    field.bead(edge_point,Vector3(.453,.343,.372),"96a598")
    field.bead(edge_point+Vector3(0,0,.287),Vector3(.286,.201,.25),"c1baa1")
  z+=1.32
 model("Shallows",st.commit(),false)
 field.plant(root,"Ripples",false)
 # The paved lane continues over a low wooden bridge.
 var half=bank(9).y+1.16
 var center=Vector3(waterfront*(edge+half+.647),0,9)
 var n=ceili(half*2/.53)
 for i in range(n):
  var p=center+Vector3.RIGHT*((i+.5-n*.5)*half*2/n)
  field.block(p+Vector3.UP*.017,Vector3(2*half/n-.027,.144,5.974),"bf8150" if i%2 else "c99057")
 for side in [-1,1]:
  var p=center+Vector3.BACK*side*2.938
  field.block(p+Vector3.UP*.56,Vector3(half*2.03,.135,.135),TRIM[theme])
  for i in range(5): field.post(p+Vector3.RIGHT*(i-2)*half*.5,.635)
 field.plant(root,"Bridge")

func tree(p:Vector3,h:float,style:int):
 var leaf=palette
 var trunk="754736" if theme!=5 else "726061"
 field.put("bud",p+Vector3.UP*.246*h,Vector3(.22,.53*h,.22),trunk)
 if style==1:
  # Fir boughs.
  for j in range(3):
   var w=h*(.302-.061*j)
   field.put("spire",p+Vector3.UP*h*(.439+j*.174),Vector3(w,h*.592,w),leaf[j])
 elif style==2:
  field.put("crown",p+Vector3.UP*h*.562,Vector3(.156,.47,.156)*h,leaf[0])
  field.put("crown",p+Vector3.UP*h*.817,Vector3(.121,.298,.121)*h,leaf[1])
 else:
  var colors=leaf if style==0 else ["326b45","398749","7cb12f"]
  for j in range(4):
   var a=j*TAU/3.+.19
   var shift=Vector3(cos(a)*.213,.59,sin(a)*.205) if j<3 else Vector3.UP*.815
   var size=Vector3(.29,.291,.29) if j<3 else Vector3(.356,.294,.335)
   field.put("crown",p+shift*h,size*h,colors[[0,1,1,2][j]],Vector3(.06,a,.14))
   if theme==6 and j<3:
    field.bead(p+shift*h*Vector3(1.76,.764,1.76),Vector3(.121,.291,.135)*h,colors[j])
   if theme==7 and style==0:
    field.bead(p+(shift+Vector3(.076,.14,.19))*h,Vector3(.336,.255,.34),"fff0d2")

func treeside(p:Vector3,height:float):
 if waterfront:
  var water=bank(p.z)
  if absf(p.x-water.x)<water.y*1.079+.37: return
 var style=[0,1,2,3,0,2,0,0][theme]
 if style==0 and theme!=6 and field.rng.randf()<.23: style=3
 elif style==2 and field.rng.randf()<.18: style=3
 tree(p,height,style)

func scenery():
 var peak=CylinderMesh.new()
 peak.radial_segments=8
 peak.rings=0
 peak.top_radius=.034
 peak.bottom_radius=1
 peak.height=1
 field.shapes["spire"]=peak
 # Distant rolling country. Higher, snow-capped ridges frame the lake.
 for x in range(-40,42,6):
  var p=Vector3(x,-.47,north-field.rng.randf_range(20,25))
  var h=field.rng.randf_range(5.,9.)
  if theme in [1,5]:
   h*=1.55
   field.put("spire",p+Vector3.UP*h*.5,Vector3(8.59,h,7.69),palette[3])
   if theme==1: field.put("spire",p+Vector3.UP*h*.879,Vector3(2.528,h*.286,2.255),"e0f5ef")
  else: field.put("crown",p,Vector3(8.68,h,9.),palette[3])
  var tint=Color(palette[3]).lerp(lawn,.594).to_html(false)
  field.put("crown",p+Vector3(1.6,0,5.34),Vector3(6.7,h*.464,6.49),tint)
 field.plant(root,"Hills",false)
 for side in [-1,1]:
  var z=north-4.
  while z<33:
   var x=edge+field.rng.randf_range(3.88,5.77)
   if side==waterfront: x=absf(bank(z).x)+bank(z).y+1.61
   if z<4.12 or z>18.8:
    treeside(Vector3(side*x,0,z),field.rng.randf_range(2.847,4.27))
   if z<3.3 or z>18.8:
    treeside(Vector3(side*(x+4.73),0,z+1.667),field.rng.randf_range(3.83,6.31))
    field.put("crown",Vector3(side*(x+13.59),0,z),Vector3(7.82,field.rng.randf_range(2.,5.31),6.776),palette[3])
   z+=field.rng.randf_range(3.16,4.71)
  field.plant(root,"WestGrove" if side<0 else "EastGrove")
 for x in range(-21,22,3):
  var p=Vector3(x,0,north-field.rng.randf_range(6.62,8.27))
  treeside(p,field.rng.randf_range(3.07,5.46))
  if x<-7 or x>2:
   treeside(Vector3(x,0,north-2.592),field.rng.randf_range(2.237,3.84))
 field.plant(root,"NorthernGrove")
 for x in range(-19,21,4):
  if absf(x+6)>4.45:
   treeside(Vector3(x,0,field.rng.randf_range(18.8,20.5)),field.rng.randf_range(2.44,3.641))
  if absf(x+7.5)>5.17: treeside(Vector3(x+1.5,0,23.46),field.rng.randf_range(3.827,5.624))
 for i in range(8):
  var x=-8.926 if i%2 else -3.074
  field.shrub(x,17.6+i*.913,.51)
 for x in [-11.012,1.624,6.956,11.62]:
  var p=Vector3(x,0,18.1)
  if theme==3: hive(p)
  elif theme==2: barrel(p)
  elif theme==4:
   field.gourd(p+Vector3.UP*.279,.991)
   field.gourd(p+Vector3(.529,.192,.36),.664)
  else:
   field.shrub(x,p.z,.696)
   field.bead(p+Vector3(.511,.143,.353),Vector3(.413,.345,.458),"93a48a")
 field.plant(root,"MarketGrove")

func barrel(p:Vector3):
 field.put("penny",p+Vector3.UP*.446,Vector3(.414,.894,.414),"aa5c35")
 for y in [.134,.747]:
  field.put("penny",p+Vector3.UP*y,Vector3(.428,.092,.428),"4a5853")
 field.put("penny",p+Vector3.UP*.891,Vector3(.371,.039,.371),"e6a761")

func hive(p:Vector3):
 for i in range(3):
  field.block(p+Vector3.UP*(.161+i*.312),Vector3(1.097,.301,.891),"f6b235" if i!=1 else "f9e4ae")
 field.block(p+Vector3.DOWN*.012,Vector3(1.31,.147,1.018),"824d36")
 field.block(p+Vector3.UP*.981,Vector3(1.235,.134,1.02),"428b86")
 field.block(p+Vector3(0,.49,.457),Vector3(.506,.087,.038),"573825")
 field.block(p+Vector3(0,.418,.523),Vector3(.661,.065,.26),"8e552f")

func verges():
 # Local roadside details beyond the boundary break up the long side rails.
 for side in [-1,1]:
  var z=field.rng.randf_range(1.9,3.2)
  while z>north:
   var p=Vector3((edge+2.13)*side,0,z)
   if side==waterfront:
    p.x=bank(z).x-bank(z).y*side
    for i in range(5):
     var h=field.rng.randf_range(.234,.726)
     var root_pos=p+Vector3(.229*sin(i),h*.47,.194*cos(i))
     field.sprig(root_pos,Vector3(.072,h*.608,.076),"77af41" if i%2 else "aabc42",.42*sin(i))
     if i<2: field.sprig(root_pos+Vector3.UP*h*.465,Vector3(.061,.134,.061),"974c32",0.)
   elif theme==3:
    hive(p)
   elif theme==2:
    barrel(p)
    barrel(p+Vector3.BACK*.93)
   elif theme==4:
    field.gourd(p+Vector3.UP*.31,1.18)
    field.gourd(p+Vector3(.49,.213,.458),.794)
   elif theme==5:
    for i in range(6):
     var offset=Vector3(.215*cos(i),.252,.252*i)
     field.sprig(p+offset,Vector3(.242,.549,.223),"9064a9" if i%2 else "b979cb",.304*sin(i))
   else:
    field.shrub(p.x,p.z,.72)
    field.bead(p+Vector3(.082,.117,.831),Vector3(.682,.521,.487),"879887")
   z-=field.rng.randf_range(5.15,7.6)
  # Small, irregular ground marks around the groves, outside playable turf.
  for i in range(56):
   var x=field.rng.randf_range(1.087,9.)+edge
   if side==waterfront: x+=bank(0).y*2+2.18
   var at=Vector3(side*x,-.03,field.rng.randf_range(north,5.4))
   field.dot(at,.281,.159,(lawn.lightened(.083) if i%2 else lawn.darkened(.114)).to_html(false))
   if i%4==0:
    for j in [-1,1]:
     field.sprig(at+Vector3(.067*j,.107,0),Vector3(.082,.188,.051),palette[2],-.649*j)
 field.plant(root,"WildMargins")

func roof(p:Vector3,span:float,depth:float,tint:String):
 # The eaves and ridge share a pitch, even on the longer covered bridge.
 for side in [-1,1]:
  var pitch=Vector3(side*.463,0,0)
  var center=p+Vector3(0,.239*depth,side*.489*depth)
  field.block(center,Vector3(span,.145,depth*1.131),tint,pitch)
  field.block(p+Vector3(0,-.045,side*depth),Vector3(span+.075,.144,.149),"713d33")
  for end in [-1,1]:
   field.block(center+Vector3.RIGHT*end*span*.5,Vector3(.112,.198,depth*1.177),"ffe1a2",pitch)
 field.block(p+Vector3.UP*depth*.488,Vector3(span+.15,.153,.139),"ffbe5c")

func cone_roof(p:Vector3,r:float,tint:String):
 field.put("penny",p-Vector3.UP*.051,Vector3(r*.926,.116,r*.926),"8a5137")
 field.put("spire",p+Vector3.UP*r*.446,Vector3(r*1.025,r*.894,r*1.025),tint)
 field.bead(p+Vector3.UP*r*.924,Vector3(.148,.216,.148),"ffc453")

func trestle(p:Vector3,h:float):
 for x in [-.788,.788]:
  for z in [-.687,.687]:
   field.block(p+Vector3(x,h*.5,z),Vector3(.144,h,.144),"824b34")
  field.block(p+Vector3(x,h*.488,0),Vector3(.116,h*.915,.126),"b57545",Vector3(-.553,0,0))
 for side in [-1,1]:
  field.block(p+Vector3(0,h*.478,.69),Vector3(.115,h*.986,.114),"c48248",Vector3(0,0,side*.614))
 field.block(p+Vector3.UP*h,Vector3(2.346,.206,2.081),"864b2f")

func mill_tower(p:Vector3,clock:bool):
 field.put("bud",p+Vector3.UP*1.49,Vector3(1.236,3.041,1.236),"f7deac" if not clock else "efe0cd")
 for y in [.17,.92,2.873]:
  var r=1.303-.167*y
  field.put("penny",p+Vector3.UP*y,Vector3(r,.146,r),"815147" if not clock else "727586")
 field.block(p+Vector3(0,.627,1.041),Vector3(.692,1.327,.193),"713929")
 field.block(p+Vector3(0,.578,1.149),Vector3(.513,1.161,.187),"ac5437" if not clock else "486c89")
 for x in [-.983,.983]:
  field.block(p+Vector3(x,1.692,.097),Vector3(.157,.473,.465),"ffe59a")
  field.block(p+Vector3(x*1.081,1.692,.097),Vector3(.042,.337,.307),"3e5861")
 cone_roof(p+Vector3.UP*3.056,1.256,"80529e" if clock else "bd432e")
 if clock:
  field.put("penny",p+Vector3(0,2.26,.887),Vector3(.664,.225,.664),"634572",Vector3(PI*.5,0,0))
  field.put("penny",p+Vector3(0,2.26,1.009),Vector3(.556,.033,.556),"ffecb2",Vector3(PI*.5,0,0))
  field.block(p+Vector3(.12,2.389,1.032),Vector3(.068,.431,.057),"473f69",Vector3(0,0,-.704))
  field.block(p+Vector3(-.124,2.315,1.038),Vector3(.062,.331,.061),"473f69",Vector3(0,0,1.011))

func vineyard_arch(p:Vector3):
 for side in [-1,1]:
  for i in range(5):
   var width=.692 if i in [0,4] else .51
   field.block(p+Vector3(side*1.358,.218+.436*i,0),Vector3(width,.426,.739),"d59962" if i%2 else "ffda94")
 for i in range(12):
  var a=(i+.5)*PI/12
  var shift=Vector3(cos(a),sin(a),0)
  field.block(p+Vector3.UP*2.174+shift*1.346,Vector3(.51,.384,.742),"e5b77d" if i%2 else "ffda94",Vector3(0,0,a))
  field.bead(p+Vector3(0,2.143,-.16)+shift*1.667,Vector3(.429,.323,.42),"528637" if i%2 else "73a535")
  if i%3==0:
   for j in range(3):
    var at=p+Vector3(.113*j,2.149-.159*j,.329)+shift*1.608
    field.bead(at,Vector3.ONE*.153,Plants.GRAPES[j])
 barrel(p+Vector3(2.23,0,.363))
 barrel(p+Vector3(-1.912,0,.673))

func lodge(p:Vector3):
 var raised=theme==1
 var h=2.107 if raised else 0.
 var timber="985032" if not raised else "845339"
 if raised: trestle(p,h)
 var base=p+Vector3.UP*h
 var width=2.051 if raised else 3.652
 var eaves=1.274 if raised else 2.012
 var tint="246078" if raised else "ba4831" if theme==4 else "35897f"
 field.block(base+Vector3.UP*eaves*.5,Vector3(width,eaves,1.715),timber)
 for j in [-1,1]:
  field.block(base+Vector3(j*(width*.5-.097),eaves*.5,.842),Vector3(.188,eaves,.192),"edb464")
  if raised or theme==6:
   var x=j*width*.209
   field.block(base+Vector3(x,eaves*.555,.877),Vector3(.722,.835,.093),"ffe4a7")
   field.block(base+Vector3(x,eaves*.551,.936),Vector3(.569,.686,.044),"2f6681")
   field.block(base+Vector3(x,eaves*.55,.965),Vector3(.082,.754,.065),"ffedbc")
   field.block(base+Vector3(j*width*.5,eaves*.538,0),Vector3(.095,.654,.741),"fac675")
  else:
   field.block(base+Vector3(j*.809,eaves*.5,.888),Vector3(.142,2.32,.138),"f1af68",Vector3(0,0,-j*.704))
 if theme==4:
  field.block(p+Vector3(0,1.018,1.004),Vector3(1.152,2.127,.15),"542e29")
  for j in [-1,1]:
   field.block(p+Vector3(j*.538,1.,1.14),Vector3(.111,2.122,.144),"f5be72")
   field.gourd(p+Vector3(j*1.118,.323,1.133),1.16)
 roof(base+Vector3.UP*eaves,width+.452,1.171,tint)

func pavilion(p:Vector3):
 field.put("penny",p+Vector3.UP*.119,Vector3(1.747,.349,1.747),"d2946d")
 field.put("penny",p+Vector3.UP*.327,Vector3(1.612,.108,1.612),"ffe5c0")
 for i in range(6):
  var a=TAU*i/6.
  var at=p+Vector3(1.248*cos(a),0,1.248*sin(a))
  field.block(at+Vector3.UP*1.385,Vector3(.155,2.094,.155),"b64149")
  field.block(at+Vector3.UP*.536,Vector3(.23,.34,.23),"ffe4a2")
  field.bead(at+Vector3(cos(a)*.333,2.12,sin(a)*.333),Vector3(.179,.288,.176),"ff8b73")
 cone_roof(p+Vector3.UP*2.484,1.863,"37977f")
 cone_roof(p+Vector3.UP*3.283,1.197,"277867")

func paddles(at:Vector3):
 var n=4 if theme==0 else 12 if theme==3 else 8
 var r=1.581 if theme==0 else 1.071
 for i in range(n):
  var a=i*TAU/n
  var d=Vector3(cos(a),sin(a),0)
  var tilt=Vector3(0,0,a)
  field.block(d*r*.521,Vector3(r,.099,.094),"774131",tilt)
  if theme==6:
   field.block(d*r,Vector3(.249,.361,.579),"c07735",tilt)
  else:
   var size=Vector3(r*.716,.355,.067) if theme==0 else Vector3(.551,.209,.088)
   field.block(d*r*.719+Vector3.BACK*.062,size,"ffefba" if i%2 or theme==0 else "e7952b",tilt)
   if theme==0:
    field.block(d*r*.97+Vector3.BACK*.107,Vector3(.096,.362,.034),"c84929",tilt)
 field.put("penny",Vector3.BACK*.128,Vector3(.249,.346,.249),"f1a340",Vector3(PI*.5,0,0))
 rotor=model("Sails",field.bake())
 rotor.position=at
 rotor.rotation.z=.36
 speed=.428 if theme==0 else 1.028 if theme==3 else -.586

func landmark():
 # Keep each regional silhouette north of the last fully playable row.
 var p=Vector3(field.rng.randf_range(-3.39,-1.16),0,north-3.133)
 field.dot(p-Vector3.UP*.032,2.63,1.499,lawn.darkened(.123).to_html(false))
 if theme==6:
  var pool=p+Vector3(1.32,-.023,1.343)
  field.dot(pool,1.938,.936,"b89c64")
  field.dot(pool+Vector3.UP*.012,1.875,.862,"5bc6b6")
  field.dot(pool+Vector3.UP*.024,1.726,.773,palette[5])
  for side in [-1,1]:
   field.dot(pool+Vector3(side*1.024,.038,.217),.35,.069,"b8e8d8")
   field.bead(pool+Vector3(side*1.596,.067,-.27),Vector3(.308,.247,.317),"8d9d91")
 else:
  for j in range(3):
   field.dot(p+Vector3(.117*sin(j*4.),-.018,1.281+j*.394),.479,.211,"d0b17f")
 if theme in [0,1,5,7]:
  for side in [-1,1]:
   var edge_x=p.x+side*2.31
   field.shrub(edge_x,p.z+.81,.546)
   if theme==5:
    for i in range(5):
     field.sprig(Vector3(edge_x+.518,.463,p.z+.31*i),Vector3(.217,.562,.182),"a167c8" if i%2 else "cea4f1",.48*sin(i))
   elif theme==1:
    for i in range(3):
     var at=Vector3(edge_x-.53,.157 if i<2 else .475,p.z+(.36*i-.18 if i<2 else 0.))
     field.put("penny",at,Vector3(.185,1.139,.185),"95623f",Vector3(0,0,PI*.5))
 match theme:
  0,5: mill_tower(p,theme==5)
  1,4,6: lodge(p)
  2: vineyard_arch(p)
  3:
   trestle(p,2.631)
   hive(p+Vector3(-2.103,0,.595))
   hive(p+Vector3(1.964,0,.741))
  7: pavilion(p)
 model("Landmark",field.bake())
 match theme:
  0: paddles(p+Vector3(0,2.442,1.299))
  3: paddles(p+Vector3(0,2.968,1.079))
  6: paddles(p+Vector3(1.31,1.171,1.318))
