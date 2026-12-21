extends RefCounted
const Catalog=preload("res://systems/farm_catalog.gd")
# Labels stay on the ground so the actors, goods and order bubble stay legible.
const FOOTPRINT=preload("res://scripts/footprint.gdshader")
const INK=Color("163936")
const WHITE=Color("fffbea")
var pads={}
var fx=[]
var ranger:MeshInstance3D

func flat(parent:Node3D,dimensions:Vector2,pos:Vector3,paint:Material)->MeshInstance3D:
 var quad=MeshInstance3D.new()
 var shape=QuadMesh.new()
 shape.size=dimensions
 quad.mesh=shape
 quad.material_override=paint
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(quad)
 quad.rotation.x=-PI*.5
 quad.position=pos
 return quad

func ink_texture(texture:Texture2D)->StandardMaterial3D:
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_texture=texture
 material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 material.render_priority=2
 return material

func make(farm,view:Dictionary):
 var id=view.id
 var selling=id in ["market","garden_sell"]
 var ext=view.half
 var root=Node3D.new()
 root.name="Station_"+id
 root.position=view.position
 root.position.y=.185 if id=="pallet" else .098
 farm.add_child(root)
 var shader=ShaderMaterial.new()
 shader.shader=FOOTPRINT
 shader.set_shader_parameter("extent",ext)
 shader.set_shader_parameter("corner",farm.CORNER)
 shader.set_shader_parameter("trade",not view.buy)
 shader.set_shader_parameter("sell",selling)
 shader.set_shader_parameter("timber",id=="pallet")
 flat(root,2.0*ext,Vector3.ZERO,shader)
 var size=1.30 if view.buy else 1.04
 var icon=Node3D.new()
 root.add_child(icon)
 if not selling:
  var key={"mill_in":"wheat","mill_out":"flour","garden_cash":"cash","dock":"rail"}.get(id,id)
  var width=size*minf(1.05,ext.y*.88)
  flat(icon,Vector2(width,width*1.10),Vector3(0,.017,-.34*ext.y),ink_texture(farm.controls.icons.get_icon(key)))
 var label=Label3D.new()
 root.add_child(label)
 label.font=ThemeDB.fallback_font
 label.font_size=72
 label.outline_size=16
 label.outline_modulate=INK
 label.modulate=WHITE
 label.render_priority=3
 label.outline_render_priority=2
 label.rotation.x=-PI*.5
 label.pixel_size=.0109 if selling else .0086 if view.buy else .0071
 label.scale.y=1.15
 label.position=Vector3(0,.024,0 if selling else ext.y*.46)
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pads[id]={"root":root,"mat":shader,"icon":icon,"label":label,"age":0.0,"pulse":0.0,"last_feedback":"","highlight":0.0}

func setup(farm):
 for view in farm.station_view(): make(farm,view)
 ranger=flat(farm,Vector2(1.09,1.09),Vector3.ZERO,ink_texture(farm.controls.icons.get_icon("arrow")))
 ranger.visible=false
 tick(farm,0)

func restore():
 for pad in pads.values():
  pad.age=0
  pad.pulse=0
  pad.highlight=0.0
  pad.last_feedback=""
 for effect in fx:
  if is_instance_valid(effect.node): effect.node.queue_free()
 fx.clear()

func text_for(view:Dictionary)->String:
 if view.buy: return Catalog.money(view.amount)
 match view.id:
  "market","garden_sell": return "SELL"
  "cash","garden_cash": return Catalog.money(view.amount)
  "mill_in","feed": return "IN  "+str(view.amount)
  "mill_out": return "OUT  "+str(view.amount)
  "pallet": return str(view.amount) if view.amount>0 else "PICK UP"
 return view.title

func tick(farm,dt:float):
 var calm=farm.controls.reduced_motion
 for view in farm.station_view():
  var id=view.id
  var pad=pads[id]
  pad.root.position.x=view.position.x
  pad.root.position.z=view.position.z
  pad.root.visible=view.visible
  if not view.visible: continue
  pad.pulse=maxf(0,pad.pulse-dt*4.9)
  pad.age=maxf(0,pad.age-dt)
  var here=farm.station_id==id
  var near=farm.player.position.distance_to(view.position)<2.55
  pad.highlight=move_toward(pad.highlight,1.0 if here else 0.,dt*9) if not calm else float(here)
  pad.mat.set_shader_parameter("glow",pad.highlight)
  pad.mat.set_shader_parameter("approach",1.0 if near else 0.0)
  pad.mat.set_shader_parameter("progress",view.progress)
  pad.mat.set_shader_parameter("charge",float(view.get("intent",0)))
  pad.label.text=text_for(view)
  if id in ["cash","garden_cash"] or view.buy:
   pad.label.pixel_size=minf(.0086 if view.buy else .0071,.039/maxf(1,pad.label.text.length()))
  var pulse_scale=1.0 if calm else 1.0+pad.pulse*.09
  pad.icon.scale=Vector3.ONE*pulse_scale
  pad.label.modulate=Color("ffeb93") if here else WHITE
  if id=="pallet":
   pad.icon.visible=view.amount==0 or farm.valley.active
   pad.label.visible=view.amount==0 or farm.valley.active
 update_effects(dt,calm)
 var dst=farm.controls.goal
 var forward=dst-farm.player.position
 ranger.visible=farm.controls.guiding and not farm.controls.sheet.visible and forward.length()>2.5
 if ranger.visible:
  var reach=1.3 if farm.driving else .99
  if not calm: reach+=sin(farm.elapsed*4.2)*.065
  ranger.position=farm.player.position+forward.normalized()*reach
  ranger.position.y=.155
  ranger.rotation=Vector3(-PI*.5,atan2(-forward.x,-forward.z),0)

func pulse(id:String):
 if pads.has(id): pads[id].pulse=1.0

func feedback(id:String,text:String):
 if not pads.has(id): return
 pads[id].age=1.16
 pads[id].last_feedback=text
 pulse(id)

func celebrate(farm,id:String):
 if pads.has(id): burst(farm,pads[id].root.position,Color("ffc844"))

func burst(farm,pos:Vector3,tint:Color,arrival:=false):
 if farm.controls.reduced_motion or fx.size()>=6: return
 var node=Node3D.new()
 farm.add_child(node)
 node.position=pos
 var halo=TorusMesh.new()
 halo.inner_radius=.52
 halo.outer_radius=.61
 halo.rings=24
 halo.ring_segments=6
 var ring=MeshInstance3D.new()
 ring.mesh=halo
 ring.material_override=farm.mat(tint)
 ring.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(ring)
 ring.position.y=.14
 # Light briefly rises around a new hire, with a clear opening for the face.
 var column=null
 if arrival:
  column=MeshInstance3D.new()
  var cone=CylinderMesh.new()
  cone.height=1.
  cone.top_radius=.32
  cone.bottom_radius=.58
  cone.radial_segments=12
  cone.cap_top=false
  cone.cap_bottom=false
  column.mesh=cone
  var glow=StandardMaterial3D.new()
  glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
  glow.albedo_color=Color(tint,.42)
  column.material_override=glow
  column.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.add_child(column)
 var chips=[]
 for i in range(12):
  var chip=farm.box(node,Vector3.ZERO,Vector3(.10,.21,.071),[Color("fff0a3"),tint,Color("f56834"),Color("64fbd8")][i%4])
  chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  chip.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  chips.append(chip)
 fx.append({"node":node,"ring":ring,"chips":chips,"column":column,"age":0.0})
 update_effects(0,false)

func update_effects(dt:float,calm:bool):
 for i in range(fx.size()-1,-1,-1):
  var effect=fx[i]
  effect.age+=dt
  var u=effect.age/.76
  if u>=1 or calm:
   effect.node.queue_free()
   fx.remove_at(i)
   continue
  var width=.62+u*2.38
  effect.ring.scale=Vector3(width,.72,width)
  effect.ring.visible=u<.46
  if effect.column:
   var height=.05+3.16*smoothstep(.0,.27,u)
   effect.column.position.y=height*.5+u*u*1.5
   effect.column.scale=Vector3(1.-.6*u,height,1.-.6*u)
   effect.column.material_override.albedo_color.a=.48*(1.-smoothstep(.12,.77,u))
  for j in range(effect.chips.size()):
   var a=TAU*j/12+.27
   var chip=effect.chips[j]
   chip.position=Vector3(cos(a),0,sin(a))*(.31+u*1.44)
   chip.position.y=.15+(1.75+.27*(j%4))*4.*u*(1.-u)
   chip.rotation=Vector3(6*u,a+5*u,j-4*u)
   chip.scale=Vector3.ONE*(1.-u*u)
