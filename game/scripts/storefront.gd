extends RefCounted
# Original Cider Hollow counter, CC0-1.0. A single reusable line of shoppers.
# Receipts come from the simulation even while customers are walking away.
const COLORS=["cf5254","276383","7e59a8","278577","e58c21","5a83ab","bd5277","e16636","3988a5","4f9c79"]
const ORDERS=[4,3,4,2,3,4,4,2]
var seller:Node3D
var sign_light:MeshInstance3D
var party=0
var left=4
var kind="corn"
var flash=0.0
var leaving:Dictionary={}
var seller_age=10.0
var boards:Node3D
var surface:SurfaceTool
var label_anchor:Control
var shape=BoxMesh.new()

# Bake static painted slats into a single vertex-coloured mesh per object.
func begin():
 surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func plank(p:Vector3,size:Vector3,tint:String,rot:Vector3=Vector3.ZERO):
 var basis=Basis.from_euler(rot)
 var data=shape.surface_get_arrays(0)
 for index in data[Mesh.ARRAY_INDEX]:
  surface.set_color(Color(tint))
  surface.set_normal(basis*data[Mesh.ARRAY_NORMAL][index])
  surface.add_vertex(p+basis*(data[Mesh.ARRAY_VERTEX][index]*size))

func finish(farm,at:Vector3)->MeshInstance3D:
 var model=MeshInstance3D.new()
 model.mesh=surface.commit()
 var paint=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=.87
 model.material_override=paint
 farm.add_child(model)
 model.position=at
 return model

func counter(farm):
 begin()
 plank(Vector3(-.73,.49,0),Vector3(4.1,.95,1.16),"255e62")
 for i in range(16):
  var x=-2.635+i*.255
  plank(Vector3(x,.52,.597),Vector3(.23,.69,.046),"3a8176" if i%2==0 else "348879")
 for y in [.115,.91]:
  plank(Vector3(-.73,y,0),Vector3(4.27,.108,1.29),"784a35")
 plank(Vector3(-.73,.985,0),Vector3(4.32,.13,1.36),"ffcf79")
 plank(Vector3(.01,1.047,0),Vector3(2.49,.009,1.09),"d79351")
 for x in [-2.73,-1.34]:
  for y in [.28,.6,.81]:
   plank(Vector3(x,y,.62),Vector3(.112,.12,.092),"ffbe49")
 # A short striped awning shades only the register. Keep stock in open view.
 for x in [-2.73,-1.38]:
  plank(Vector3(x,1.66,.31),Vector3(.10,1.65,.10),"8b4933")
  plank(Vector3(x,2.28,.28),Vector3(.14,.07,.99),"682f28")
 for i in range(7):
  var x=-2.887+i*.273
  var color="f1643f" if i%2==0 else "fff2c3"
  for side in [-1,1]:
   plank(Vector3(x,2.5,.15+side*.39),Vector3(.274,.109,.88),color,Vector3(side*.37,0,0))
   plank(Vector3(x,2.244+(.03 if i%2 else 0),.15+side*.79),Vector3(.272,.245,.074),color)
 # Brass scale and dark receipt terminal.
 plank(Vector3(-2.1,1.12,-.24),Vector3(.67,.16,.4),"234350")
 plank(Vector3(-2.1,1.30,-.14),Vector3(.62,.27,.13),"193643",Vector3(-.31,0,0))
 plank(Vector3(-2.1,1.32,-.061),Vector3(.47,.145,.036),"71cbbc",Vector3(-.31,0,0))
 for x in [-1.18,1.15]:
  plank(Vector3(x,.53,.639),Vector3(.12,.78,.09),"f1b35a")
 for i in range(6):
  plank(Vector3(i*.39-1,.72,.668),Vector3(.239,.23,.05),"ffedbe" if i%2 else "ee5c3e",Vector3(0,0,PI*.25))
 finish(farm,farm.STALL)
 sign_light=farm.box(farm,farm.STALL+Vector3(-2.1,1.52,-.14),Vector3(.18,.11,.1),Color("ffcc55"))
 begin()
 plank(Vector3(0,.29,0),Vector3(1.53,.59,1.12),"245561")
 plank(Vector3(0,.56,0),Vector3(1.68,.12,1.25),"50b89c")
 plank(Vector3(0,.63,0),Vector3(1.56,.066,1.12),"204a50")
 plank(Vector3(0,.29,.57),Vector3(.65,.18,.03),"ffd375")
 plank(Vector3(0,.29,.61),Vector3(.21,.071,.042),"905631")
 finish(farm,farm.TILL)

func pallet(farm):
 begin()
 for x in [-1.0,0.0,1.0]:
  plank(Vector3(x,.046,0),Vector3(.23,.12,2.17),"6c3f32")
 for i in range(7):
  var z=(i-3)*.308
  plank(Vector3(0,.13,z),Vector3(2.56,.08,.288),"c87a43" if i%2==0 else "da9553")
  for x in [-1.0,1.0]:
   plank(Vector3(x,.173,z),Vector3(.044,.014,.044),"614234")
 boards=finish(farm,farm.PALLET)
 # Two service shelves sit beside the mill, aligned with the transfer arcs.
 for at in [farm.MILL_IN+Vector3(1.37,0,0),farm.MILL_OUT+Vector3(1.29,0,-.7)]:
  begin()
  plank(Vector3(0,.4,0),Vector3(.84,.82,.8),"8c5030")
  for y in [.19,.67,.84]:
   plank(Vector3(0,y,0),Vector3(.94,.09,.85),"f3b965")
  finish(farm,at)

func setup(farm):
 counter(farm)
 pallet(farm)
 for tint in COLORS:
  farm.customers.append(farm.troupe.actor(farm,Color(tint),"customer"))
 seller=farm.troupe.actor(farm,Color("237365"),"seller")
 seller.position=farm.STALL+Vector3(-2.05,0,-2.15)
 seller.rotation.y=PI
 label_anchor=Control.new()
 label_anchor.mouse_filter=Control.MOUSE_FILTER_IGNORE
 farm.controls.add_child(label_anchor)
 farm.controls.move_child(label_anchor,0)
 label_anchor.draw.connect(draw_order.bind(farm))

func restore(farm):
 party=0
 left=ORDERS[0]
 kind="corn"
 flash=0
 leaving.clear()
 seller_age=10.0
 seller.visible=farm.sim.seller
 seller.scale=Vector3.ONE
 boards.visible=farm.sim.worker
 for i in range(farm.customers.size()):
  var node=farm.customers[i]
  node.position=spot(farm,i)
  node.rotation.y=0
  node.visible=i<5

func hire(farm):
 seller_age=0
 seller.show()
 farm.stations.burst(farm,seller.position,Color("ffe065"),true)

func spot(farm,rank:int)->Vector3:
 return farm.STALL+Vector3(.22+sin(rank*3.3)*.08,0,1.44+rank*1.38)

func handoff(farm,key:String):
 var buyer=farm.customers[0]
 kind=key
 left-=1
 flash=.24
 farm.cargo.move(farm,key,"market",buyer)
 farm.cargo.move(farm,"cash",buyer,"till",farm.sim.unit_price(key))
 farm.troupe.action(farm,buyer,"sale")
 if farm.sim.seller: farm.troupe.action(farm,seller,"serve")
 if left==0:
  leaving[buyer]=0.0
  farm.customers.pop_front()
  farm.customers.append(buyer)
  party=(party+1)%ORDERS.size()
  left=ORDERS[party]

func walk(node:Node3D,target:Vector3,dt:float,speed:float):
 var d=target-node.position
 if d.length_squared()<.005:
  node.rotation.y=lerp_angle(node.rotation.y,0.0,1-exp(-dt*12))
  return
 node.rotation.y=lerp_angle(node.rotation.y,atan2(-d.x,-d.z),1-exp(-dt*13))
 node.position=node.position.move_toward(target,speed*dt)

func tick(farm,dt:float):
 var s=farm.sim
 seller.visible=s.seller
 boards.visible=s.worker
 seller_age+=dt
 if seller.visible:
  var t=minf(1.0,seller_age/.6)
  var calm=farm.controls.reduced_motion
  seller.scale=Vector3.ONE*(1.0 if calm else maxf(.04,1-pow(1-t,2)*cos(t*5)))
  seller.position.y=0 if calm else sin(PI*t)*.36
  seller.rotation.y=PI-.36+(.17*sin(farm.elapsed*1.8) if not calm else 0.0)
 flash=maxf(0,flash-dt)
 for receipt in s.sale_events:
  for i in range(receipt.units): handoff(farm,receipt.kind)
 sign_light.material_override.albedo_color=Color("6dffad") if s.seller or flash else Color("ffc35e")
 for i in range(farm.customers.size()):
  var node=farm.customers[i]
  if leaving.has(node):
   leaving[node]+=dt
   var age=leaving[node]
   if age<.34: continue
   var target=farm.STALL+Vector3(2.64,0,2.0) if age<1.12 else farm.STALL+Vector3(3.38,0,8)
   walk(node,target,dt,3.45)
   if node.position.z>13.65:
    leaving.erase(node)
    farm.cargo.release(node)
    node.position=spot(farm,i)
    node.rotation.y=0
    node.hide()
   continue
  if i<5:
   node.show()
   walk(node,spot(farm,i),dt,3.85)
  else:
   node.position=spot(farm,i)
   node.hide()
 for item in s.SALE_ORDER:
  if s.market[item]>0:
   kind=item
   break
 if s.total(s.market)==0:
  for item in s.SALE_ORDER:
   if s.bag[item]>0:
    kind=item
    break
 var c=farm.controls
 var p=farm.camera.unproject_position(farm.customers[0].position+Vector3.UP*2.36)
 label_anchor.position=p+Vector2(73,43)*c.ui_scale
 label_anchor.scale=Vector2.ONE*c.ui_scale
 label_anchor.visible=not c.sheet.visible and c.usable_bounds.grow(-42*c.ui_scale).has_point(label_anchor.position)
 if label_anchor.visible: label_anchor.queue_redraw()

func draw_order(farm):
 var c=farm.controls
 var bg=Color("0b8879") if flash>0 else Color("123738")
 var r=Rect2(-38,-20,76,41)
 var bubble=c.skin(bg,14,2)
 bubble.border_color=Color("fffcdd")
 bubble.set_border_width_all(2)
 label_anchor.draw_style_box(bubble,r)
 label_anchor.draw_colored_polygon(PackedVector2Array([Vector2(-37,-5),Vector2(-46,-2),Vector2(-37,8)]),bg)
 label_anchor.draw_texture_rect(c.icons.get_icon(kind),Rect2(-34,-17,34,34),false)
 label_anchor.draw_string(c.bold,Vector2(4,10),str(left),HORIZONTAL_ALIGNMENT_CENTER,26,27,Color.WHITE)
