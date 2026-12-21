extends RefCounted
# Farm Road workshop district, CC0-1.0. Presentation only. The caller owns
# levels, cargo, production time and the delivery vehicle's route.
const Models=preload("res://scripts/workshop_models.gd")
const CENTERS={
 "shop":Vector3(-5,0,6), "bank":Vector3(-1.75,0,6),
 "pallet":Vector3(7.1,0,5.9), "press":Vector3(2.55,0,6.35),
 "crew":Vector3(9.198,0,6.39), "haul":Vector3(10,0,3.8),
 "water":Vector3(-10.91,0,10.736), "land":Vector3(11.48,0,10.039),
 "manager":Vector3(-11.425,0,6.088)
}
const MAXIMUM={"shop":5,"press":5,"crew":8,"water":4,"haul":3,"land":3,"manager":1,"bank":1}
const ALWAYS=["shop","bank","pallet","press"]
const STEAM=9
const SPARKS=16
const BUILD_TIME=.62
const STATIC_CAPACITY=STEAM+SPARKS*8
const FESTIVE=[Color("ffda58"),Color("81ffcf"),Color("fffac7")]

# Stable, grounded attachment points for alternative art. Parent a validated
# model to sites[id] and hide that site's Fallback to replace its geometry.
var sites:Dictionary={}
var van:Node3D
var models:Models
var built:Dictionary={}
var constructing:Dictionary={}
var jets:MultiMesh
var previous:Vector3
var running:=0.0
var press_time:=0.0
var steam_time:=0.0
var speed:=0.0
var clock:=0.0
var wheels:=0.0

func setup(parent:Node3D,spec:Dictionary):
 sites.clear()
 built.clear()
 constructing.clear()
 models=Models.new(spec)
 clock=0.
 running=0.
 steam_time=0.
 press_time=0.
 speed=0.
 wheels=0.
 for id in CENTERS:
  var site=Node3D.new()
  site.name=id
  parent.add_child(site)
  site.position=CENTERS[id]
  sites[id]=site
  var fallback=Node3D.new()
  fallback.name="Fallback"
  site.add_child(fallback)
  match id:
   "shop": models.counter(fallback)
   "bank": models.till(fallback)
   "pallet": models.pallet(fallback)
 van=sites.haul
 previous=van.position
 prepare_effects(parent)
 refresh({},true)

# Unchanged levels do not allocate geometry. An upgrade rebuilds only the
# affected assembly. The counter, cash top and pallet stay fixed under stock.
func refresh(levels:Dictionary,instant:bool):
 if instant: finish_construction()
 for id in MAXIMUM:
  var level=clampi(int(levels.get(id,0)),0,MAXIMUM[id])
  if built.get(id,-1)==level: continue
  var site:Node3D=sites[id]
  var base=site.get_node("Fallback")
  var old=base.get_node_or_null("Assembly")
  if old: old.free()
  constructing.erase(id)
  built[id]=level
  site.visible=id in ALWAYS or level>0
  if level==0 and id!="press": continue
  var body=Node3D.new()
  body.name="Assembly"
  base.add_child(body)
  match id:
   "shop": models.shop(body,level)
   "press":
    if level: models.press(body,level)
    else: models.building_site(body)
    running=0.
    press_time=0.
    steam_time=0.
   "crew": models.tools(body,level)
   "water": models.water(body,level)
   "haul": models.van(body,level)
   "land": models.silos(body,level)
   "manager": models.office(body)
   "bank": models.bank(body)
  if level and not instant:
   constructing[id]=0.
   body.scale=Vector3(.85,.045,.85)

func prepare_effects(parent:Node3D):
 var group=MultiMeshInstance3D.new()
 group.name="WorkshopEffects"
 parent.add_child(group)
 group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # One preallocated mesh for steam puffs and short construction bursts.
 var shape=SphereMesh.new()
 shape.radial_segments=6
 shape.rings=2
 shape.radius=.5
 shape.height=1.
 jets=MultiMesh.new()
 jets.transform_format=MultiMesh.TRANSFORM_3D
 jets.use_colors=true
 jets.mesh=shape
 jets.instance_count=STATIC_CAPACITY
 jets.visible_instance_count=0
 group.multimesh=jets
 group.material_override=models.material

func finish_construction():
 for id in constructing:
  sites[id].get_node("Fallback/Assembly").scale=Vector3.ONE
 constructing.clear()
 jets.visible_instance_count=0

func reveal(dt:float)->int:
 var index=0
 for id in constructing.keys():
  var t=minf(1.,constructing[id]+dt/BUILD_TIME)
  var body=sites[id].get_node("Fallback/Assembly")
  if t>=1.:
   body.scale=Vector3.ONE
   constructing.erase(id)
   continue
  constructing[id]=t
  var u=1.-t
  var h=1.-u*u*cos(t*5.4)
  var w=minf(1.,1.-.15*u*u*cos(t*8.3))
  body.scale=Vector3(w,maxf(.045,h),w)
  var here:Vector3=sites[id].position
  if id=="shop": here.x+=1.811
  if id=="bank": here.x+=1.36
  for i in range(SPARKS):
   var a=i*2.39996
   var p=here+Vector3(cos(a),0,sin(a))*(.68+t*.934)+Vector3.UP*(.32+sin(PI*t)*(.844+.345*(i%5)))
   var b=Basis.from_euler(Vector3(a+t*3.,a,t*4.+a)).scaled_local(Vector3(.158,.314,.13)*maxf(.001,sin(t*PI)))
   jets.set_instance_transform(index,Transform3D(b,p))
   jets.set_instance_color(index,FESTIVE[i%3])
   index+=1
 return index

func drive(dt:float,motion:bool):
 var offset=van.position-previous
 previous=van.position
 if not built.haul: return
 var body=van.get_node("Fallback/Assembly")
 var stride=-offset.dot(van.basis.z.normalized())
 if absf(stride)>2. or not motion: stride=0.
 speed=move_toward(speed,clampf(absf(stride)/maxf(dt,.001),0.,5.),dt*22.) if motion else 0.
 wheels=fposmod(wheels-stride/.324,TAU)
 body.get_node("Front").rotation.x=wheels
 body.get_node("Rear").rotation.x=wheels
 body.get_node("Coach").position.y=(sin(wheels*2.)+.5*sin(wheels*3.))*.004*speed

func machine(dt:float,motion:bool,busy:bool,index:int)->int:
 if not built.press: return index
 var body=sites.press.get_node("Fallback/Assembly")
 running=move_toward(running,1. if busy else 0.,dt*5.6) if motion else 0.
 if running>0.:
  press_time=fposmod(press_time+dt*running*(4.6+built.press*.76),TAU)
 else:
  press_time=lerp_angle(press_time,0.,1.-exp(-dt*10.)) if motion else 0.
 var stroke=(1.-cos(press_time))*.5 if motion else 0.
 body.get_node("Flywheel").rotation.z=press_time
 body.get_node("Ram").position.y=1.87-.495*stroke
 if built.press>=3:
  body.get_node("Needle").rotation.z=1.01-running*(1.27+.69*stroke)
  if running>0. and sites.press.get_node("Fallback").visible:
   steam_time=fposmod(steam_time+dt*running,1.)
   for i in range(STEAM):
    var t=fposmod(steam_time+i/float(STEAM),1.)
    var dual=built.press==5 and i%2
    var pipe=Vector3(-.914,3.24,-.677) if dual else Vector3(-.359,3.077,-.56)
    var p=sites.press.position+pipe*body.scale+Vector3(-t*t*.73,t*1.19,t*.148)
    var size=(.104+.178*sin(PI*t))*(1.-t*t)*running
    jets.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*maxf(.001,size)),p))
    jets.set_instance_color(index,Color("faf6dc" if i%2 else "e0f8ee"))
    index+=1
 return index

# motion=false applies the finished buildings immediately. No reveal, rocking,
# turning mechanisms, drifting particles or moving tokens in reduced motion.
func tick(dt:float,motion:bool,busy:bool):
 var delta=clampf(dt,0.,.1) if is_finite(dt) else 0.
 if not motion and not constructing.is_empty(): finish_construction()
 if motion: clock=fposmod(clock+delta,TAU*10.)
 var index=reveal(delta) if not constructing.is_empty() else 0
 jets.visible_instance_count=machine(delta,motion,busy,index)
 if built.bank:
  var coin=sites.bank.get_node("Fallback/Assembly/Coin")
  coin.rotation.y=clock*2.2 if motion else .28
  coin.position.y=1.646+(.056*sin(clock*3.2) if motion else 0.)
 if built.water==4:
  sites.water.get_node("Fallback/Assembly/WindPump").rotation.z=clock*1.8 if motion else 0.
 drive(delta,motion)
