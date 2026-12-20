import bpy, math, json, hashlib, random
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'game/assets'; OUT.mkdir(parents=True,exist_ok=True)
random.seed(8341)
COLORS={'green':'679746','leaf':'89B557','yellow':'E4BB55','orange':'E48C42','red':'C95F50','cream':'F1DCAC','brown':'805C42','wood':'B78458','white':'EEE5D0','blue':'648DA7','dark':'41494B','pink':'D79786','soil':'71513E','cash':'75A77C'}
def mat(k):
 m=bpy.data.materials.new(k); h=COLORS[k]; m.diffuse_color=tuple(int(h[i:i+2],16)/255 for i in (0,2,4))+(1,); return m
M={k:mat(k) for k in COLORS}
def mesh(name,pos,scale,c,kind='cube'):
 if kind=='cube': bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
 elif kind=='cone': bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=.5,radius2=.08,depth=1,location=pos)
 elif kind=='cylinder': bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=.5,depth=1,location=pos)
 else: bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=4,radius=.5,location=pos)
 o=bpy.context.object; o.name=name; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(M[c])
 if kind=='cube':
  mod=o.modifiers.new('soft_edges','BEVEL'); mod.width=min(scale)*.09; mod.segments=1
  bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
 return o
def socket(name,pos):
 o=bpy.data.objects.new(name,None); bpy.context.collection.objects.link(o); o.location=pos

def crop(family,stage):
 h=[.16,.43,.85,.045][stage]; color={'corn':'yellow','wheat':'yellow','carrot':'orange','tomato':'red'}[family]
 if stage==3:
  mesh('stubble',(0,0,h/2),(.13,.13,h),'brown','cone'); return
 for x in [-.12,.12]:
  mesh('stem',(x,0,h/2),(.035,.035,h),'green','cylinder')
  for side in [-1,1]:
   o=mesh('leaf',(x+side*.075,0,h*.5),(.22,.07,.05),'leaf','sphere'); o.rotation_euler[1]=side*-.45
  if stage==2:
   if family=='carrot': mesh('carrot',(x,0,.13),(.15,.15,.26),color,'cone')
   else:
    mesh('produce',(x,0,h*.83),(.14,.14,.30 if family in ['corn','wheat'] else .15),color,'sphere')
    if family=='wheat':
     for tip in [-.035,.035]: mesh('awn',(x+tip,0,h*1.04),(.012,.012,.19),'cream','cone')

def resource(f):
 colors={'corn':'yellow','wheat_bundle':'yellow','carrot':'orange','tomato':'red','egg':'cream','milk_container':'white','flour_bag':'cream','bread':'brown','animal_feed':'wood','cash_bundle':'cash','coin':'yellow'}
 sizes={'corn':(.16,.16,.32),'wheat_bundle':(.20,.15,.36),'carrot':(.12,.12,.30),'tomato':(.22,.22,.20),'egg':(.14,.14,.20),'milk_container':(.20,.20,.30),'flour_bag':(.25,.18,.30),'bread':(.34,.18,.16),'animal_feed':(.25,.22,.30),'cash_bundle':(.26,.14,.08),'coin':(.18,.18,.035)}
 s=sizes[f]; kind='cone' if f=='carrot' else ('cylinder' if f in ['coin','milk_container'] else 'sphere'); mesh(f,(0,0,s[2]/2),s,colors[f],kind)
 if f=='milk_container': mesh('cap',(0,0,s[2]+.025),(.16,.16,.05),'blue','cylinder')
 if f=='wheat_bundle':
  for x in [-.07,0,.07]: mesh('stalk',(x,0,.23),(.022,.022,.42),'yellow','cylinder')
 if f in ['corn','tomato','carrot']: mesh('leaf',(0,0,s[2]),(.13,.09,.04),'green','sphere')
 if f in ['flour_bag','animal_feed','cash_bundle']: mesh('band',(0,-s[1]*.4,s[2]*.5),(s[0]*.4,.025,s[2]*.6),'cream')

def environment(f):
 if f in ['grass_terrain','soil_plot','dirt_path','purchase_zone']:
  mesh(f,(0,0,.025),(2,2,.05),'green' if f=='grass_terrain' else 'soil')
  if f=='soil_plot':
   for x in [-.7,-.35,0,.35,.7]: mesh('furrow',(x,0,.06),(.09,1.8,.04),'brown')
  if f=='purchase_zone':
   for x,y,sx,sy in [(0,-.95,2,.07),(0,.95,2,.07),(-.95,0,.07,2),(.95,0,.07,2)]: mesh('border',(x,y,.07),(sx,sy,.07),'yellow')
 elif f=='fence':
  for x in [-.85,.85]: mesh('post',(x,0,.45),(.14,.14,.9),'wood')
  for z in [.3,.65]: mesh('rail',(0,0,z),(1.9,.10,.12),'cream')
 elif f=='tree':
  mesh('trunk',(0,0,.6),(.22,.22,1.2),'wood','cylinder'); mesh('crown',(0,0,1.6),(1.25,1.1,1.4),'green','sphere'); mesh('crown_high',(.2,0,2.05),(.8,.8,.8),'leaf','sphere')
 elif f=='bush':
  for x in [-.25,0,.25]: mesh('foliage',(x,0,.3),(.6,.6,.6),'green','sphere')
 elif f=='rock': mesh('stone',(0,0,.2),(.7,.6,.4),'dark','sphere')
 elif f=='flowers':
  for x in [-.17,0,.17]:
   mesh('stem',(x,0,.13),(.025,.025,.26),'green','cylinder'); mesh('bloom',(x,0,.27),(.14,.14,.08),'pink','sphere')

def building(f):
 if f in ['market_stall','cash_point']:
  mesh('counter',(0,0,.45),(1.6,.8,.9),'wood')
  for x in [-.7,.7]: mesh('post',(x,.25,1.2),(.1,.1,1.6),'wood')
  mesh('awning',(0,0,1.95),(1.9,1.2,.18),'red'); socket('socket_interact',(0,-.8,0)); socket('socket_cargo',(0,0,.95)); return
 w,d,h={'farmhouse':(2.6,2,1.8),'small_barn':(3,2.6,2),'storage_shed':(2,1.8,1.5),'feed_mill':(2,2,2.4),'bakery':(2.5,2,1.7),'chicken_coop':(1.5,1.2,1.1)}[f]
 mesh('walls',(0,0,h/2),(w,d,h),'red' if f=='small_barn' else 'cream')
 for side in [-1,1]:
  roof=mesh('roof',(side*w*.25,0,h+.24),(w*.62,d+ .3,.14),'blue'); roof.rotation_euler[1]=side*.45
 mesh('door',(0,-d/2-.025,.55),(.55,.07,1.1),'wood')
 for x in [-w*.32,w*.32]: mesh('window',(x,-d/2-.045,h*.63),(.38,.06,.4),'blue')
 socket('socket_entrance',(0,-d/2-.5,0)); socket('socket_interact',(w/2+.4,0,0))
 if f in ['feed_mill','bakery']: socket('socket_input',(-w/2-.3,0,.5)); socket('socket_output',(w/2+.3,0,.5)); mesh('chimney',(.6,.4,h+.4),(.3,.3,.9),'brown')

def equipment(f):
 if f in ['scythe','sickle']:
  mesh('handle',(0,0,.5),(.06,.06,1),'wood','cylinder'); blade=mesh('blade',(.2,0,.95),(.5,.04,.13),'dark'); blade.rotation_euler[1]=-.3
 else:
  mesh('chassis',(0,0,.5),(1,1.6,.25),'blue'); mesh('cargo' if f=='utility_cart' else 'hood',(0,-.35,.85),(.85,.7,.5),'wood' if f=='utility_cart' else 'red')
  for x in [-.53,.53]:
   for y in [-.5,.5]:
    o=mesh('wheel',(x,y,.3),(.55,.55,.24),'dark','cylinder'); o.rotation_euler[1]=math.pi/2
  if f=='basic_tractor':
   mesh('seat',(0,.4,.85),(.5,.4,.2),'dark'); mesh('seat_back',(0,.62,1.05),(.5,.12,.4),'dark'); mesh('exhaust',(.3,-.4,1.28),(.09,.09,.5),'dark','cylinder')
  else:
   for x in [-.46,.46]: mesh('cargo_rail',(x,.1,.85),(.08,1.4,.5),'wood')
  socket('socket_cargo',(0,.4,.8)); socket('socket_driver',(0,.35,.8))

assets=[]
for f in ['corn','wheat','carrot','tomato']:
 for st,label in enumerate(['seedling','intermediate','mature','harvested']): assets.append((f'crop_{f}_{label}','crops',lambda f=f,st=st:crop(f,st)))
for f in ['corn','wheat_bundle','carrot','tomato','egg','milk_container','flour_bag','bread','animal_feed','cash_bundle','coin']: assets.append(('resource_'+f,'resources',lambda f=f:resource(f)))
for f in ['grass_terrain','soil_plot','dirt_path','fence','tree','bush','rock','flowers','purchase_zone']: assets.append((f,'environment',lambda f=f:environment(f)))
for f in ['market_stall','cash_point','farmhouse','small_barn','storage_shed','feed_mill','bakery','chicken_coop']: assets.append((f,'buildings',lambda f=f:building(f)))
for f in ['scythe','sickle','basic_tractor','utility_cart']: assets.append((f,'equipment',lambda f=f:equipment(f)))
manifest=[]
for aid,cat,build in assets:
 bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False); build()
 bpy.context.view_layer.update(); objects=list(bpy.context.scene.objects); meshes=[o for o in objects if o.type=='MESH']; bounds=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]; lo=[min(v[i] for v in bounds) for i in range(3)]; hi=[max(v[i] for v in bounds) for i in range(3)]
 # All geometry is grounded at z=0 before glTF converts Z-up to Y-up.
 for o in objects: o.location.z-=lo[2]
 bpy.context.view_layer.update()
 path=OUT/cat/(aid+'.glb'); path.parent.mkdir(exist_ok=True)
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,export_animations=False)
 triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
 preview=path.with_suffix('.png')
 scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.light='STUDIO'; scene.display.shading.color_type='MATERIAL'; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True; scene.display.shading.background_type='WORLD'; scene.world.color=(.11,.14,.18); scene.render.resolution_x=256; scene.render.resolution_y=256; scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'; scene.render.filepath=str(preview)
 center=Vector((0,0,(hi[2]-lo[2])/2)); extent=max(hi[i]-lo[i] for i in range(3)); bpy.ops.object.camera_add(location=center+Vector((1.4,-1.9,1.35))*max(extent,0.3)); cam=bpy.context.object; cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.type='ORTHO'; cam.data.ortho_scale=max(extent*1.8,.3); scene.camera=cam; bpy.ops.render.render(write_still=True)
 entry={'id':aid,'category':cat,'path':path.relative_to(ROOT).as_posix(),'version':1,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'dimensions_m':[round(hi[i]-lo[i],4) for i in [0,2,1]],'triangle_count':triangles,'material_count':len({m.name for o in meshes for m in o.data.materials}),'animation_clips':[],'sockets':[o.name for o in objects if o.type=='EMPTY'],'preview_path':preview.relative_to(ROOT).as_posix(),'license':'CC0-1.0','generator':'asset_factory/generate_assets.py','validation_status':'pending'}
 path.with_suffix('.json').write_text(json.dumps(entry,indent=2)); manifest.append(entry)
(ROOT/'ASSET_MANIFEST.json').write_text(json.dumps({'schema_version':1,'seed':8341,'assets':manifest},indent=2))
print('GENERATED',len(manifest))
