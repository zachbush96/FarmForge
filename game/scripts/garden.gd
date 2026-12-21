extends RefCounted
# Cider Hollow, CC0-1.0. Repeated details share a small number of instanced
# surfaces. The few moving parts and crop poses are baked once at startup.
var rng := RandomNumberGenerator.new()
var parts := {}
var shapes := {}
var paint := StandardMaterial3D.new()

func _init():
 rng.seed=44126
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=.96
 shapes["timber"]=BoxMesh.new()
 for key in ["penny","bud"]:
  var sleeve=CylinderMesh.new()
  sleeve.radial_segments=10 if key=="penny" else 7
  sleeve.rings=0
  sleeve.bottom_radius=1
  sleeve.top_radius=1.0 if key=="penny" else .57
  sleeve.height=1
  shapes[key]=sleeve
 for key in ["leaf","crown"]:
  var globe=SphereMesh.new()
  globe.radial_segments=8 if key=="crown" else 6
  globe.rings=3 if key=="crown" else 2
  globe.radius=1
  globe.height=2
  shapes[key]=globe

func put(kind:String,point:Vector3,size:Vector3,tint:String,angles:=Vector3.ZERO):
 if not parts.has(kind): parts[kind]=[]
 parts[kind].append([Transform3D(Basis.from_euler(angles).scaled_local(size),point),Color(tint)])

func block(p:Vector3,size:Vector3,tint:String,angles:=Vector3.ZERO):
 put("timber",p,size,tint,angles)

func bead(p:Vector3,radii:Vector3,tint:String,angles:=Vector3.ZERO):
 put("leaf",p,radii,tint,angles)

func dot(p:Vector3,x:float,z:float,tint:String):
 put("penny",p,Vector3(x,.009,z),tint)

func plant(parent:Node3D,label:String,shadows:=true):
 var layer=Node3D.new()
 parent.add_child(layer)
 layer.name=label
 for key in parts:
  var group=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=shapes[key]
  mm.instance_count=parts[key].size()
  for i in range(mm.instance_count):
   var item=parts[key][i]
   mm.set_instance_transform(i,item[0])
   mm.set_instance_color(i,item[1])
  group.multimesh=mm
  group.material_override=paint
  if not shadows or key=="penny":
   group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  layer.add_child(group)
 parts.clear()
 return layer

# Bake a small vertex-painted model when one mesh will be shared by many actors.
func bake()->ArrayMesh:
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(paint)
 var count=0
 for key in parts:
  var arrays=shapes[key].surface_get_arrays(0)
  var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  for piece in parts[key]:
   var tr:Transform3D=piece[0]
   var normal_basis=tr.basis.inverse().transposed()
   surface.set_color(piece[1])
   for i in range(verts.size()):
    surface.set_normal((normal_basis*normals[i]).normalized())
    surface.add_vertex(tr*verts[i])
   for n in arrays[Mesh.ARRAY_INDEX]: surface.add_index(count+n)
   count+=verts.size()
 parts.clear()
 return surface.commit()

func paving(parent:Node3D):
 # Stone strip across the front of the mill, turning into the customer lane.
 # Flat surface below station footprints and above the lawn at -0.05.
 block(Vector3(-.25,-.045,5.45),Vector3(14.48,.037,4.36),"a3916c")
 block(Vector3(-4.69,-.045,19.53),Vector3(5.62,.037,23.81),"a3916c")
 for row in range(39):
  var columns=18 if row<6 else 7
  var z=3.65+.72*row
  for col in range(columns):
   var x=-7.09+.8*col
   var edge=col==0 or col==columns-1 or row==0 or (row==5 and col>=7)
   var tint=["b7ad90","bdb092","bbae8c","beaf91"][rng.randi_range(0,3)]
   if edge: tint="c4b797" if (row+col)%2 else "c7b797"
   block(Vector3(x,-.024,z),Vector3(.755,.019,.68),tint)
   if not edge and rng.randf()<.065:
    block(Vector3(x,-.009,z),Vector3(.24,.006,.24),"ab997c",Vector3(0,PI*.25,0))
    block(Vector3(x,-.004,z),Vector3(.16,.006,.16),"c7b595",Vector3(0,PI*.25,0))
 plant(parent,"MarketWalk",false)

func post(p:Vector3,h:=.89):
 block(p+Vector3.UP*(h*.5),Vector3(.22,h,.23),"edc986")
 block(p+Vector3.UP*.11,Vector3(.3,.23,.28),"ae7245")
 block(p+Vector3.UP*(h-.09),Vector3(.275,.067,.262),"b47a50")
 block(p+Vector3.UP*h,Vector3(.32,.12,.29),"ffeaad")

func fence(x1:float,x2:float,z:float,height:=.88):
 var n=ceili((x2-x1)/2.35)
 var length=(x2-x1)/n
 for i in range(n+1):
  var here=Vector3(x1+i*length,0,z)
  post(here,height)
  if i<n:
   for y in [.25,.65]:
    block(here+Vector3(length*.5,height*y,0),Vector3(length-.18,.135,.104),"ffdfad")

func hedge(x:float,z:float,across:int,along:int):
 for i in range(across):
  for j in range(along):
   var p=Vector3(x+i,0,z+j)
   var h=.58 if (i+j)%4 else .73
   block(p+Vector3.UP*.08,Vector3(1,.31,.94),"42703f")
   block(p+Vector3.UP*h*.57,Vector3(.985,h*.84,.915),"498b40")
   block(p+Vector3.UP*h,Vector3(.89,.12,.84),"84bd35")
   for k in [-1,1]:
    var at=p+Vector3(k*.28,h+.056,.17*k)
    bead(at,Vector3(.17,.046,.128),"a4cf43")

func daisy(p:Vector3,tint:String):
 for i in range(5):
  var a=TAU*i/5
  bead(p+Vector3(cos(a)*.063,.002,sin(a)*.063),Vector3(.066,.048,.062),tint)
 bead(p+Vector3.UP*.039,Vector3(.058,.051,.058),"fbb32f")

func shrub(x:float,z:float,r:=.58):
 var p=Vector3(x,0,z)
 dot(p+Vector3.DOWN*.036,r*1.11,r,"4e8d47")
 put("crown",p+Vector3.UP*.18,Vector3(r,.48,r*.96),"5d9f3e")
 for i in range(3):
  var a=TAU*i/3
  daisy(p+Vector3(cos(a)*r*.48,.604,sin(a)*r*.48),"fff5c8" if i!=1 else "ff9764")

func tree(x:float,z:float,h:float,cypress:=false):
 var p=Vector3(x,0,z)
 dot(p+Vector3.DOWN*.029,h*.48,h*.46,"4f904e")
 put("bud",p+Vector3.UP*h*.25,Vector3(.235,h*.54,.235),"914d37")
 if cypress:
  put("crown",p+Vector3.UP*h*.62,Vector3(.178,.42,.178)*h,"348357")
  put("crown",p+Vector3.UP*h*.84,Vector3(.132,.36,.132)*h,"6cb548")
  return
 for i in range(4):
  var a=TAU*i/3
  var point=p+Vector3.UP*h*(.855 if i==3 else .62)
  if i!=3: point+=Vector3(cos(a),0,sin(a))*h*.22
  put("crown",point,h*Vector3(.345,.336,.32),["65aa42","42864f","70ae40","9acf43"][i],Vector3(0,a+.2,.16))
  if i<3:
   var fruit=point+Vector3(sin(a)*.11,.015,.29)*h
   bead(fruit,Vector3.ONE*.135,"ef6738")
   bead(fruit+Vector3(-.059,.134,0),Vector3(.105,.05,.073),"417841",Vector3(0,0,-.32))

func meadow(parent:Node3D):
 # The central lanes stay unobstructed. Border details stay outside
 # the shared walkable rectangle, including the whole expansion.
 fence(-12.45,-7.6,11.94,.74)
 fence(-1.68,12.45,11.94,.74)
 fence(-12.45,12.45,-19.94)
 for side in [-1,1]:
  var x=side*12.96
  for z in [-19,-14,-9,-4,1,6,11]:
   hedge(x,z,1,4)
   shrub(x,z+4,.50)
 for x in [-12,-1,5]:
  hedge(x,12.95,5,1)
 for x in [-11.1,-8.9,.2,2.75,6.6,8.7,11.4]: shrub(x,14.15,.68)
 for x in [-12.1,-8.2,-1.5,3.92,9.67,12.04]:
  tree(x,15.7,rng.randf_range(2.75,3.42),true)
 for z in [-16,-11,-6,-1,4,9,14,19,24]:
  if z not in [-6,-1,4]: tree(-15.6,z,rng.randf_range(3.2,4.25))
  tree(18.9,z,rng.randf_range(3.0,4.52),z%2==0)
  tree(-20.2,z+1.5,rng.randf_range(3.55,5.3),z%2==0)
 for x in range(-18,21,4):
  if x!=14: tree(x,-26.45+rng.randf_range(-.82,.43),rng.randf_range(3.88,5.3))
  if x<=-9 or (x>=0 and x<13): tree(x,18.7+rng.randf_range(-.42,.5),rng.randf_range(3.0,4.36))
 for x in range(-24,24,6):
  put("crown",Vector3(x,-.6,rng.randf_range(-40,-37)),Vector3(8.5,rng.randf_range(3.2,6.3),8.1),"69a453")
  put("crown",Vector3(x+1.4,-.6,rng.randf_range(-31,-30)),Vector3(6.8,rng.randf_range(1.7,3.7),5.45),"71aa4e")
 for x in [-11,-4,2,5,12]: shrub(x,-20.8,.7)
 for x in [-12.32,-8.18,-1.32,2.48]:
  hedge(x,21.3,1,4)
  shrub(x,20.36)
 for i in range(240):
  var x=rng.randf_range(-21,21)
  var z=rng.randf_range(-28,23)
  if (x>-12.5 and x<12.5 and z>-19.5 and z<11.5) or (x>-8 and x<-1 and z>11.5): continue
  if x>13 and x<18: continue
  var p=Vector3(x,-.033,z)
  dot(p,.24,.11,"90c84f" if i%2 else "70ad46")
  if i%3==0:
   bead(p,Vector3(.051,.18,.04),"619240",Vector3(0,.24,.32))
   bead(p+Vector3(.08,0,.026),Vector3(.053,.13,.045),"bbdb4e",Vector3(0,.2,-.45))
 for point in [Vector2(-24,-24),Vector2(-21,-29),Vector2(23,19),Vector2(22,25),Vector2(19.3,29),Vector2(10,28),Vector2(6,25)]:
  tree(point.x,point.y,rng.randf_range(3.05,4.92))
 plant(parent,"BoundaryTrees")
 # Thin creek beyond the east hedge keeps the mill in a river valley.
 for i in range(54):
  var z=-43.2+i*1.65
  var p=Vector3(15.98+sin(i*.38)*.34,-.029,z)
  dot(p,2.42,2.05,"c6bc71")
  dot(p+Vector3.UP*.008,2.26,1.93,"57bbae")
  dot(p+Vector3.UP*.016,1.91,1.77,"46a9b0")
  for j in range(2):
   var ripple=p+Vector3(rng.randf_range(-1.2,1.2),.025,.6*j)
   dot(ripple,rng.randf_range(.14,.38),.051,"8ed9c0")
  if i%2:
   var bank=p+Vector3(1.94 if i%3 else -1.93,0,0)
   bead(bank,Vector3(.41,.33,.28),"88a08f")
   dot(bank+Vector3(-signf(bank.x-p.x)*.55,.035,.31),.26,.23,"91bd61")
 plant(parent,"Creek",false)

func bed()->ArrayMesh:
 # The strips line up with the 2 m planting grid. A low lip outlines each row.
 for band in range(2):
  var w=1.49-.17*band
  var p=Vector3(0,-.041+.014*band,0)
  var tint=["744335","915739"][band]
  block(p,Vector3(10.46,.022,w),tint)
  for side in [-1,1]:
   put("penny",p+Vector3.RIGHT*side*5.23,Vector3(w*.5,.022,w*.5),tint)
 for i in range(6):
  for j in [-1,1]:
   var p=Vector3(i*2-5,-.009,.32*j)
   block(p,Vector3(1.82,.013,.055),"804936")
   for dx in [-.43,.43]:
    dot(p+Vector3(dx,.003,0),.245,.175,"754230")
 return bake()

func preview(parent:Node3D):
 for i in range(4):
  var center=Vector3(-1,-.041,-10-2*i)
  block(center,Vector3(11.79,.012,1.45),"5a8e3d")
  for j in range(14):
   for side in [-1,1]:
    block(center+Vector3((j-6.5)*.84,.01,.678*side),Vector3(.44,.012,.052),"9cb862")
 for x in [-7.32,5.32]:
  for z in [-9.46,-16.54]:
   var p=Vector3(x,0,z)
   block(p+Vector3.UP*.24,Vector3(.116,.55,.116),"ab7645")
   block(p+Vector3.UP*.484,Vector3(.163,.089,.158),"ffcc76")
 return plant(parent,"Survey")

func rail()->ArrayMesh:
 post(Vector3(-1.0375,0,0),1.02)
 for y in [.281,.735]:
  block(Vector3(0,y,0),Vector3(1.91,.156,.134),"ffe2aa")
 block(Vector3(0,.49,-.058),Vector3(1.74,.11,.087),"ce995e",Vector3(0,0,.265))
 block(Vector3(-1.0375,.735,.137),Vector3(.075,.075,.052),"95553c")
 return bake()

func padlock()->ArrayMesh:
 for i in range(8):
  var a=PI*(i+.5)/8
  block(Vector3(.232*cos(a),.289+.232*sin(a),0),Vector3(.113,.113,.136),"ffd176",Vector3(0,0,a))
 for x in [-.231,.231]: block(Vector3(x,.227,0),Vector3(.107,.217,.129),"ffcc60")
 block(Vector3.ZERO,Vector3(.76,.538,.204),"805943")
 block(Vector3(0,.031,.087),Vector3(.734,.539,.15),"1f7068")
 block(Vector3(0,.216,.182),Vector3(.72,.062,.044),"82c7ab")
 bead(Vector3(0,.049,.178),Vector3(.095,.094,.04),"ffe38e")
 block(Vector3(0,-.055,.187),Vector3(.083,.145,.035),"ffe38e")
 return bake()

func growing(kind:String,stage:int)->ArrayMesh:
 # Keep a silhouette and cut stubble until the exact tick that fruit returns.
 for x in [-.43,.43]:
  for z in [-.319,.319]:
   var p=Vector3(x,0,z)
   if stage==0:
    for k in [-1,1]:
     put("bud",p+Vector3(k*.074,.079,0),Vector3(.058,.146,.057),"d4aa52" if kind in ["corn","wheat"] else "82af3e",Vector3(0,0,-.14*k))
   elif stage==1:
    for k in [-1,1]:
     bead(p+Vector3(k*.127,.211,0),Vector3(.107,.256,.081),"72ae31" if k==1 else "3c8d45",Vector3(.17,0,-k*.62))
    bead(p+Vector3(.01,.252,.09),Vector3(.069,.275,.098),"aae143",Vector3(.48,0,-.09))
   elif kind in ["corn","wheat"]:
    put("bud",p+Vector3.UP*.404,Vector3(.056,.86,.056),"679941")
    bead(p+Vector3.UP*.894,Vector3(.157,.271,.156),"f7c44b")
   elif kind=="carrot":
    put("bud",p+Vector3(0,.162,0),Vector3(.135,.34,.135),"fa6928",Vector3(0,0,PI))
    put("crown",p+Vector3(0,.32,0),Vector3(.202,.135,.205),"ff8e24")
    for i in range(5):
     var a=i*TAU/5
     var q=p+Vector3(cos(a)*.123,.622,sin(a)*.123)
     bead(q,Vector3(.114,.346,.086),["51a233","8fc727","387f39"][i%3],Vector3(0,-a,-.554))
    bead(p+Vector3.UP*.68,Vector3(.077,.378,.077),"b8dd36")
   else:
    put("bud",p+Vector3.UP*.48,Vector3(.054,1.02,.054),"5d8033")
    for i in range(4):
     var a=i*TAU/4+.3
     var q=p+Vector3(cos(a)*.152,.338+.106*i,sin(a)*.152)
     bead(q,Vector3(.253,.124,.171),"3a9244" if i%2==0 else "63b238",Vector3(0,-a,.31))
    for i in range(3):
     var a=TAU*i/3+.94
     var q=p+Vector3(cos(a)*.203,.691+i*.142,sin(a)*.203)
     bead(q,Vector3(.203,.188,.205),["ef4028","c82835","fe5432"][i])
     bead(q+Vector3.UP*.168,Vector3(.123,.048,.108),"4b9636")
    bead(p+Vector3(.04,.972,-.036),Vector3(.211,.097,.124),"86be38",Vector3(0,.49,.55))
 return bake()

func lawn(floor_mesh:MeshInstance3D):
 # A soft mown pattern and a cooler border. No texture sampling or extra pass.
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_normal(Vector3.UP)
 var width=43
 for row in range(width):
  for col in range(width):
   var x=(col-21)*2.0
   var z=(row-21)*2.0-4
   # Stretch the outermost strip beyond the widest zoom in either orientation.
   if col==0 or col==width-1: x*=1.9
   if row==0 or row==width-1: z*=1.9
   var warmth=.49+sin(x*.41+z*.1)*.18+sin(z*.63+x*.21)*.21+rng.randf_range(-.11,.11)
   var edge=smoothstep(12.,19.,maxf(absf(x),absf(z+4)*.74))
   var color=Color("588f3a").lerp(Color("6e9f3b"),warmth)
   surface.set_color(color.lerp(Color("558e48"),edge))
   surface.add_vertex(Vector3(x,.25,z))
   if col>0 and row>0:
    var n=row*width+col
    for index in [n-width-1,n-width,n,n-width-1,n,n-1]: surface.add_index(index)
 floor_mesh.mesh=surface.commit()
 floor_mesh.material_override=paint
 floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func yard(parent:Node3D):
 # Short flower borders mark the gate corners without narrowing the opening.
 for side in [-1,1]:
  var x=9.72*side
  for z in [-10.2,-17.5]:
   if side>0 and z>-11: continue # Access to the garden counter.
   var mid=Vector3(x,0,z)
   block(mid,Vector3(3.07,.11,.74),"4f8436")
   block(mid+Vector3.UP*.128,Vector3(2.96,.19,.668),"71b139")
   for i in range(6):
    var p=mid+Vector3((i-2.5)*.47,.214,.126 if i%2 else -.124)
    bead(p,Vector3(.221,.139,.19),"96c643")
    daisy(p+Vector3.UP*.115,"fff4bb" if i%3 else "ff875f")
   for end in [-1,1]:
    var edge=mid+Vector3.RIGHT*1.66*end
    put("crown",edge+Vector3.UP*.124,Vector3(.389,.42,.389),"508e3a")
    daisy(edge+Vector3.UP*.523,"ffde74")
 for i in range(7):
  var p=Vector3(.978+i*.555,0,9.64)
  bead(p,Vector3(.372,.263,.31),"568f3a")
  daisy(p+Vector3.UP*.242,"fff1c1" if i%2 else "ff8e4e")
 for x in [-11.85,11.85]:
  for z in [-6.96,-6.2,.42,1.08,10.53]: shrub(x,z,.385)
 for i in range(105):
  var p=Vector3(rng.randf_range(-12.1,12.1),-.032,rng.randf_range(-19.13,11.06))
  if p.x>-7.52 and p.x<5.63 and p.z<2.5 and p.z>-17.33: continue
  if p.x>-7.51 and p.x<7 and p.z>=2.5: continue
  if p.z>-5.7 and p.z<10.2 and absf(p.x)<11.3: continue
  dot(p,.19,.119,"75ad3f" if i%2 else "56903c")
  if i%3: dot(p+Vector3(.226,0,.157),.084,.056,"7cb742")
  if i%4==0:
   bead(p,Vector3(.04,.137,.05),"47843c",Vector3(0,0,-.39))
   bead(p+Vector3(-.082,0,.013),Vector3(.041,.102,.044),"99ca41",Vector3(0,0,.49))
 plant(parent,"FlowerBorders",false)
