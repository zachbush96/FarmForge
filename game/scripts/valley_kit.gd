extends RefCounted
# Reviewed original FF-025 models. Keep each procedural fallback functional
# when an optional scene is missing or a new tier changes the machinery.
const Brush=preload("res://scripts/garden.gd")
const MOUNTS={
 "water":["water_tower",.76],
 "haul":["delivery_van",.85],
 "manager":["dispatch",.72],
 "land":["silo",.74],
 "press":["press",.92]
}
const BUILDINGS={
 "greenhouse":["water",2,Vector3(6.6,0,10.68),.86],
 "packhouse":["shop",2,Vector3(1.85,0,10.62),.88],
 "windpump":["water",3,Vector3(-11.68,0,1.15),.70]
}
var models={}
var scales={}
var reveals={}
var rotor:Node3D
var intake:Node3D
var outlet:Node3D
var artist
var root:Node3D

func setup(farm,parent,workshop):
 root=parent
 artist=workshop
 for id in MOUNTS:
  var site=artist.sites[id]
  var entry=MOUNTS[id]
  var node=farm.asset_model("valley_"+entry[0],site,entry[1])
  if not node: continue
  if id!="haul": node.rotation.y=PI
  if id=="press":
   intake=node.find_child("socket_input",true,false)
   outlet=node.find_child("socket_output",true,false)
  models[id]=node
  scales[id]=entry[1]
  if id!="haul": farm.register_building(node)
  node.hide()
 for id in BUILDINGS:
  var item=BUILDINGS[id]
  var node=farm.asset_model("valley_"+id,root,item[3])
  if not node: continue
  node.position=item[2]
  node.rotation.y=PI if id!="windpump" else PI+.42
  if id=="windpump": rotor=node.find_child("rotor",true,false)
  models[id]=node
  scales[id]=item[3]
  farm.register_building(node)
  node.hide()

func refresh(levels:Dictionary,snap:bool):
 for id in models:
  var show_it=false
  if id in MOUNTS:
   show_it=levels[id]>0
   # Show the geared, moving ram and rollers when the press is upgraded.
   if id=="press" and levels.press>1: show_it=false
   if id=="haul" and levels.haul>1: show_it=false
   if id=="land" and levels.land>=3: show_it=false
   artist.sites[id].get_node("Fallback").visible=not show_it
  else:
   var rule=BUILDINGS[id]
   show_it=levels[rule[0]]>=rule[1]
  if show_it and not models[id].visible and not snap:
   reveals[id]=0.
   models[id].scale=Vector3(1.,.015,1.)*scales[id]
  elif snap or not show_it:
   reveals.erase(id)
   models[id].scale=Vector3.ONE*scales[id]
  models[id].visible=show_it

func tick(dt:float,motion:bool):
 if rotor and models.windpump.visible and motion: rotor.rotate_object_local(Vector3.BACK,dt*1.08)
 for id in reveals.keys():
  var time=minf(1.,reveals[id]+dt/.61) if motion else 1.
  var factor=maxf(.015,1.-(1.-time)*(1.-time)*cos(5.4*time))
  models[id].scale=Vector3(1.,factor,1.)*scales[id]
  if time>=1.: reveals.erase(id)
  else: reveals[id]=time

func input_at()->Vector3:
 if intake and models.press.visible: return intake.global_position
 return root.global_position+Vector3(3.016,.85,5.42)

func output_at()->Vector3:
 if outlet and models.press.visible: return outlet.global_position
 return root.global_position+Vector3(1.68,1.21,6.05)

static func product_mesh(spec:Dictionary)->ArrayMesh:
 var brush=Brush.new()
 var accent=spec.color
 if spec.kind in ["cotton","pumpkin"]:
  brush.block(Vector3.ZERO,Vector3(.67,.257,.405),accent)
  brush.block(Vector3(0,.12,0),Vector3(.703,.066,.438),"f5ca7b")
  brush.block(Vector3.ZERO,Vector3(.12,.322,.452),"fff3cd")
  for x in [-.28,.28]: brush.block(Vector3(x,0,0),Vector3(.036,.302,.43),"ac6548")
 else:
  for x in [-.212,0.,.212]:
   var center=Vector3(x,-.01,0)
   brush.put("penny",center,Vector3(.108,.21,.149),accent)
   brush.put("penny",center+Vector3.UP*.12,Vector3(.098,.069,.142),"ffce69")
   brush.put("penny",center,Vector3(.111,.094,.16),"fff2d2")
  brush.block(Vector3(0,-.124,0),Vector3(.72,.059,.39),"aa5637")
  for z in [-.184,.184]: brush.block(Vector3(0,-.065,z),Vector3(.72,.087,.032),"d38d46")
 return brush.bake()
