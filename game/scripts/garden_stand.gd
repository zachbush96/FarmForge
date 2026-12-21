extends RefCounted
# Cider Hollow garden stall, CC0-1.0. The simulation owns the sale and hire.
# Four surfaces are visible at rest, including the tiled paths.
const Garden=preload("res://scripts/garden.gd")
const OPEN_TIME=.87
const REGISTER=Vector3(-1.72,1.03,.32)
const LATCH=Vector3(0,1.51,.21)
var booth:Node3D
var counter:MeshInstance3D
var shutter:MeshInstance3D
var lock:MeshInstance3D
var frame:MeshInstance3D
var canopy:MeshInstance3D
var paint:StandardMaterial3D
var age:=-1.0

func piece(model:Mesh,at:=Vector3.ZERO,parent:Node3D=booth)->MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=model
 node.position=at
 parent.add_child(node)
 return node

func pave(brush,first:int,end:int,left:int,right:int):
 var mid=Vector3(-2.4+(left+right)*.4,-.045,-3.9+(first+end)*.36)
 brush.block(mid,Vector3((right-left)*.8,.037,(end-first)*.72),"a3916c")
 for row in range(first,end):
  for col in range(left,right):
   var edge=col==left or col==right-1 or row==0 or row==15 or (col>4 and row==14)
   var tone=["b7ad90","bdb092","bbae8c","beaf91"][(row*3+col*col+col/2)%4]
   if edge: tone="c4b797" if (row+col)%2 else "c7b797"
   brush.put("paver",Vector3(-2.0+col*.8,-.0145,-3.54+row*.72),Vector3(.755,1,.68),tone)

func apron(brush):
 # A broad pad at the counter splits into a queue and a side exit.
 var tile=PlaneMesh.new()
 tile.size=Vector2.ONE
 brush.shapes["paver"]=tile
 pave(brush,0,7,0,8)
 pave(brush,7,9,1,8)
 pave(brush,9,16,1,5)
 pave(brush,9,15,6,8)
 for i in range(5):
  var at=Vector3(2.0,-.024,3.02+i*.84)
  brush.bead(at,Vector3(.31,.096,.342),"559037")
  brush.daisy(at+Vector3(.053 if i%2 else -.063,.091,0),"ffe688" if i%2 else "fff2ca")
 piece(brush.bake()).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func millwork(brush,till:Vector3):
 # The gold-framed fruit board and cash insert end at 1.05 and .66 metres.
 brush.block(Vector3(-.57,.45,0),Vector3(3.19,.94,1.15),"174a50")
 for i in range(13):
  brush.block(Vector3(-2.04+i*.245,.493,.59),Vector3(.226,.73,.057),"218272" if i%2 else "278b75")
 for y in [.115,.885]:
  brush.block(Vector3(-.57,y,0),Vector3(3.3,.103,1.227),"8b5031")
 for x in [-2.12,-1.05,.98]:
  brush.block(Vector3(x,.487,.615),Vector3(.121,.72,.076),"edaa50")
 brush.block(Vector3(-.57,.97,0),Vector3(3.38,.12,1.34),"ffd479")
 brush.block(Vector3(0,1.04,0),Vector3(1.88,.02,1.11),"377d76")
 # A sprout in brass on the front of the counter.
 brush.block(Vector3(0,.42,.642),Vector3(.072,.31,.041),"ffcc54")
 for side in [-1,1]:
  brush.bead(Vector3(.143*side,.565,.651),Vector3(.205,.107,.044),"ffdf7a",Vector3(0,0,.57*side))
 brush.block(till+Vector3.UP*.27,Vector3(1.53,.59,1.09),"195962")
 brush.block(till+Vector3.UP*.567,Vector3(1.66,.12,1.22),"5ab497")
 brush.block(till+Vector3.UP*.6435,Vector3(1.55,.033,1.08),"204a50")
 brush.block(till+Vector3(0,.29,.56),Vector3(.64,.192,.048),"ffc353")
 brush.block(till+Vector3(0,.29,.593),Vector3(.192,.064,.061),"a15a32")
 counter=piece(brush.bake())
 paint=brush.paint.duplicate()
 counter.material_override=paint

func awning(brush,farm):
 # Only cover the register. The two rows of stock and the seller stay in view.
 for x in [-.48,.48]:
  brush.block(Vector3(x,.648,.049),Vector3(.088,1.296,.088),"84492e")
  brush.block(Vector3(x,1.268,0),Vector3(.113,.098,1.18),"ffd57b")
 brush.block(Vector3(0,.087,-.099),Vector3(.74,.171,.43),"213d4a")
 brush.block(Vector3(0,.261,-.032),Vector3(.637,.31,.155),"18414b",Vector3(-.35,0,0))
 brush.block(Vector3(0,.286,.052),Vector3(.492,.16,.033),"65e2bb",Vector3(-.35,0,0))
 frame=piece(brush.bake(),REGISTER)
 for i in range(7):
  var x=(i-3)*.219
  var color="159678" if i%2==0 else "fff2a9"
  for side in [-1,1]:
   brush.block(Vector3(x,.165,side*.382),Vector3(.219,.099,.833),color,Vector3(side*.374,0,0))
   brush.block(Vector3(x,-.052,side*.763),Vector3(.219,.176,.063),color)
   brush.bead(Vector3(x,-.139,side*.763),Vector3(.128,.091,.043),color)
 # Cache only the raised roof for the existing player-occlusion fade.
 var roof=Node3D.new()
 roof.position=REGISTER+Vector3.UP*1.26
 booth.add_child(roof)
 canopy=piece(brush.bake(),Vector3.ZERO,roof)
 farm.register_building(roof)

func setup(farm):
 booth=Node3D.new()
 booth.name="GardenStand"
 farm.add_child(booth)
 booth.position=farm.GARDEN_COUNTER
 var brush=Garden.new()
 apron(brush)
 millwork(brush,farm.GARDEN_TILL-farm.GARDEN_COUNTER)
 awning(brush,farm)
 # A slatted cover rolls away from right to left into the register.
 brush.block(Vector3(1.605,.063,0),Vector3(3.21,.124,1.19),"253f48")
 for i in range(8):
  brush.block(Vector3(.2+i*.4,.152,0),Vector3(.358,.086,1.059),"425964" if i%2 else "50616c")
 brush.block(Vector3(3.12,.159,0),Vector3(.134,.11,1.16),"97aba7")
 for z in [-.57,.57]:
  brush.block(Vector3(1.605,.158,z),Vector3(3.21,.107,.078),"7c9292")
 shutter=piece(brush.bake(),Vector3(-2.17,1.05,0))
 lock=piece(brush.padlock())
 restore(farm)

func restore(farm):
 booth.visible=farm.sim.unlocked
 age=OPEN_TIME if farm.sim.greengrocer else -1.0
 pose()

func open(farm):
 if farm.controls.reduced_motion or not farm.sim.greengrocer or not farm.sim.unlocked:
  restore(farm)
  return
 booth.show()
 age=0.0
 pose()

func tick(farm,dt:float):
 if booth.visible!=farm.sim.unlocked or (age>=0)!=farm.sim.greengrocer:
  restore(farm)
 if not booth.visible or age<0 or age>=OPEN_TIME: return
 age=OPEN_TIME if farm.controls.reduced_motion else minf(OPEN_TIME,age+dt)
 pose()

func pose():
 paint.albedo_color=Color("87949e").lerp(Color.WHITE,smoothstep(.02,.4,age))
 var release=smoothstep(0,.35,age)
 lock.visible=release<1
 lock.position=LATCH+Vector3.UP*(.62*release)
 lock.rotation=Vector3(-.71,PI*.2,-.28*sin(PI*release))
 lock.scale=Vector3.ONE*maxf(.01,1.12+.18*sin(PI*release)-1.12*smoothstep(.41,1,release))
 var slide=smoothstep(.025,.24,age)
 shutter.visible=slide<1
 shutter.scale.x=maxf(.01,1-slide)
 var lift=smoothstep(.24,.69,age)
 frame.visible=lift>0
 frame.scale.y=maxf(.01,lift)
 var unfold=smoothstep(.4,OPEN_TIME,age)
 canopy.visible=unfold>0
 canopy.position.y=1.26*(lift-1)+.087*sin(unfold*PI)
 canopy.scale=Vector3(1,.37+.63*unfold,.118+.882*unfold)
