extends RefCounted
# Original Cider Hollow wayfinding, CC0-1.0. Presentation only.
# The outer edge is the runtime radius; no visual owns inventory or purchase state.
const CREAM=Color("fff1cc")
const APRICOT=Color("eda15f")
const SPRUCE=Color("285c50")
const GOLD=Color("ffd061")
const CLAY=Color("b9573f")
const SEGMENTS=48
var pads:Dictionary={}
var host

func paint(color:Color)->StandardMaterial3D:
 var material=StandardMaterial3D.new()
 material.albedo_color=color
 material.roughness=.94
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 if color.a<1:
  material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return material

func ring_mesh(radius:float,inner:float,fraction:float=1.0)->ArrayMesh:
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var steps=maxi(1,ceili(SEGMENTS*fraction))
 for i in range(steps):
  var a=TAU*fraction*float(i)/steps-PI*.5
  var b=TAU*fraction*float(i+1)/steps-PI*.5
  var p=Vector3(cos(a),0,sin(a))
  var q=Vector3(cos(b),0,sin(b))
  for vertex in [p*inner,q*radius,p*radius,p*inner,q*inner,q*radius]:
   surface.set_normal(Vector3.UP)
   surface.add_vertex(vertex)
 return surface.commit()

func mesh(parent:Node3D,shape:Mesh,material:Material,y:float)->MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=shape
 node.material_override=material
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 node.position.y=y
 return node

func bar(parent:Node3D,at:Vector3,size:Vector3,color:Color,angle:float=0):
 var shape=BoxMesh.new()
 shape.size=size
 var node=mesh(parent,shape,paint(color),at.y)
 node.position=at
 node.rotation.y=angle
 return node

func caption(parent:Node3D,size:int,pixel:float)->Label3D:
 var label=Label3D.new()
 parent.add_child(label)
 label.font_size=size
 label.pixel_size=pixel
 label.outline_size=9
 label.outline_modulate=SPRUCE.darkened(.28)
 label.modulate=CREAM
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.no_depth_test=true
 return label

func icon(parent:Node3D,id:String)->Node3D:
 # Simple original painted symbols, built from bars and disks, face the lane.
 var root=Node3D.new()
 parent.add_child(root)
 root.position.y=.043
 if id=="cash":
  var disk=CylinderMesh.new()
  disk.top_radius=.28
  disk.bottom_radius=.28
  disk.height=.014
  disk.radial_segments=20
  mesh(root,disk,paint(APRICOT),0)
  bar(root,Vector3(0,.018,0),Vector3(.055,.018,.33),SPRUCE)
  for z in [-.12,0,.12]: bar(root,Vector3(0,.018,z),Vector3(.21,.018,.04),SPRUCE)
 elif id in ["market","mill_in","mill_out"]:
  var outward=id=="mill_out"
  bar(root,Vector3(0,0,0),Vector3(.10,.02,.48),APRICOT)
  var direction=-1.0 if outward else 1.0
  for side in [-1,1]:
   bar(root,Vector3(side*.10,0,.18*direction),Vector3(.09,.02,.29),APRICOT,side*direction*.73)
  if id=="market":
   for x in [-.25,.25]: bar(root,Vector3(x,0,-.23),Vector3(.07,.02,.20),SPRUCE)
   bar(root,Vector3(0,0,-.31),Vector3(.55,.02,.07),SPRUCE)
  else:
   for side in [-1,1]:
    bar(root,Vector3(side*.24,0,-.18*direction),Vector3(.055,.02,.24),SPRUCE,side*.5)
 elif id=="capacity":
  bar(root,Vector3(0,0,.04),Vector3(.48,.018,.43),APRICOT)
  for x in [-.18,.18]: bar(root,Vector3(x,.012,-.23),Vector3(.055,.018,.17),CREAM)
  bar(root,Vector3(0,.012,-.30),Vector3(.39,.018,.055),CREAM)
  bar(root,Vector3(0,.024,.04),Vector3(.08,.018,.24),SPRUCE)
  bar(root,Vector3(0,.024,.04),Vector3(.24,.018,.08),SPRUCE)
 elif id=="worker":
  var head=CylinderMesh.new()
  head.top_radius=.13
  head.bottom_radius=.13
  head.height=.018
  head.radial_segments=16
  var node=mesh(root,head,paint(APRICOT),0)
  node.position.z=-.21
  bar(root,Vector3(0,0,.06),Vector3(.33,.018,.25),APRICOT)
  for side in [-1,1]:
   bar(root,Vector3(side*.12,0,.25),Vector3(.09,.018,.20),SPRUCE,side*.16)
 elif id=="tractor":
  bar(root,Vector3(0,0,.02),Vector3(.29,.018,.48),APRICOT)
  for side in [-1,1]:
   for z in [-.16,.20]: bar(root,Vector3(side*.24,0,z),Vector3(.13,.018,.19 if z>0 else .14),SPRUCE)

 return root

func make_pad(view:Dictionary):
 var root=Node3D.new()
 host.add_child(root)
 root.name="Station_"+str(view.id)
 root.position=view.position
 var radius=float(view.radius)
 # Solid cream edge makes the precise trigger perimeter readable without color.
 var rim=mesh(root,ring_mesh(radius,maxf(0,radius-.085)),paint(CREAM),.022)
 var inner=mesh(root,ring_mesh(radius-.10,maxf(0,radius-.16)),paint(APRICOT),.025)
 var progress=mesh(root,ring_mesh(radius-.19,maxf(0,radius-.27)),paint(GOLD),.030)
 progress.hide()
 var symbol=icon(root,str(view.id))
 var title=caption(root,32,.014)
 title.position=Vector3(0,.38,radius+.12)
 var detail=caption(root,27,.015)
 detail.position=Vector3(0,.08,radius+.31)
 var feedback_label=caption(root,33,.013)
 feedback_label.modulate=GOLD
 feedback_label.hide()
 pads[view.id]={"root":root,"rim":rim,"inner":inner,"symbol":symbol,"progress":progress,"title":title,"detail":detail,"feedback":feedback_label,"age":0.0,"last_feedback":"","steps":-1,"radius":radius}

func setup(farm):
 host=farm
 for view in farm.station_view(): make_pad(view)

func state_color(state:String)->Color:
 if state in ["full","blocked","unaffordable","wrong","wrong_cargo","insufficient"]: return CLAY
 if state in ["active","ready","buying","dwelling","processing"]: return GOLD
 if state in ["empty","owned","idle"]: return SPRUCE
 return APRICOT

func caption_fits(farm,label:Label3D)->bool:
 var bounds:Rect2=farm.controls.usable_bounds
 bounds.position.y+=88*farm.controls.ui_scale
 bounds.size.y-=88*farm.controls.ui_scale
 return bounds.grow(-12).has_point(farm.camera.unproject_position(label.global_position))

func tick(farm,delta:float):
 if host==null: setup(farm)
 for view in farm.station_view():
  if not pads.has(view.id): make_pad(view)
  var pad:Dictionary=pads[view.id]
  pad.age=maxf(0,float(pad.age)-maxf(0,delta))
  var visible=bool(view.get("visible",true))
  pad.root.visible=visible or pad.age>0
  pad.root.position=view.position
  for part in [pad.rim,pad.inner,pad.symbol]: part.visible=visible
  if not pad.root.visible: continue
  var state=str(view.get("state","idle"))
  pad.inner.material_override.albedo_color=state_color(state)
  pad.title.text=str(view.get("title",""))
  pad.detail.text=str(view.get("detail",""))
  var near=farm.player.position.distance_to(view.position)<2.4
  pad.detail.visible=near
  # Keep far labels quiet, and avoid showing instructions over open sheets.
  var quiet=farm.controls.sheet.visible
  pad.title.visible=visible and not quiet and caption_fits(farm,pad.title)
  pad.detail.visible=visible and near and not quiet and caption_fits(farm,pad.detail)
  var progress=clampf(float(view.get("progress",0)),0,1)
  var steps=ceili(progress*SEGMENTS)
  pad.progress.visible=visible and steps>0
  if steps>0 and steps!=int(pad.steps):
   pad.progress.mesh=ring_mesh(pad.radius-.19,maxf(0,pad.radius-.27),float(steps)/SEGMENTS)
  pad.steps=steps
  pad.feedback.visible=pad.age>0 and not quiet and caption_fits(farm,pad.feedback)
  if pad.feedback.visible:
   var rise=0.0 if farm.controls.reduced_motion else (1.0-pad.age/1.1)*.34
   pad.feedback.position=Vector3(0,2.7+rise,0)

func feedback(id:String,text:String):
 if not pads.has(id): return
 var pad:Dictionary=pads[id]
 # Exactly one feedback label per station, so rapid commits cannot queue effects.
 pad.feedback.text=text
 pad.last_feedback=text
 pad.age=1.1
 pad.feedback.position=Vector3(0,2.7,0)
 pad.feedback.show()
