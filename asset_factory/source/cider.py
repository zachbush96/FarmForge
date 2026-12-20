"""Cider Hollow original CC0-1.0 geometry and brushed enamel atlas. Blender 5.2."""
import bpy, json, hashlib, struct
from math import sin, cos, tau
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[2]
manifest = root/'ASSET_MANIFEST.json'
batch = json.loads(manifest.read_bytes())
atlas = Path(__file__).with_name('cider.png')
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

# Each swatch has a tint, tapered grain and slight cross-weave.
colors = '223e40 805037 af6139 e39755 b63b30 e85834 ffe6ab f9b221 337048 71a743 b8cd4a ef8719 d19a44 ffce58 ffed95 318687'.split()
pixels = []
for y in range(128):
    for x in range(128):
        tile = y//32*4+x//32
        wave = y + sin(x*.19)*.75
        value = .96+.055*sin(wave*2)+.05*sin(wave*.54)+.02*cos(x*2)
        if tile in (7,11,13):
            value -= .16*(x%8==0 or y%7==0)
        pixels.extend([min(1,value*int(colors[tile][i:i+2],16)/255) for i in (0,2,4)]+[1])
img = bpy.data.images.new('Cider',128,128,alpha=False)
img.pixels[:] = pixels
img.filepath_raw = str(atlas)
img.file_format = 'PNG'
img.save()
mat = bpy.data.materials.new('Cider')
mat.use_nodes = True
tree = mat.node_tree
tex = tree.nodes.new('ShaderNodeTexImage')
tex.image = bpy.data.images.load(str(atlas))
tree.nodes.active = tex
shader = tree.nodes.get('Principled BSDF')
tree.links.new(tex.outputs[0],shader.inputs['Base Color'])
shader.inputs['Roughness'].default_value = .86

def loft(rows,c):
    """Join closed counterclockwise sections. Tapers share ring topology."""
    n = len(rows[0])
    rings = []
    for row in rows:
        rings.append(list(range(len(verts),len(verts)+n)))
        verts.extend(row)
    faces.extend([rings[0][::-1],rings[-1]])
    tiles.extend([c,c])
    for j,(a,b) in enumerate(zip(rings,rings[1:])):
        for i in range(n):
            faces.append([a[i-1],a[i],b[i],b[i-1]])
            tiles.append(c if isinstance(c,int) else c[j])

def planks(x,y,z,w,d,h,c,tilt=0):
    r=min(w,d)*.17
    ring=[(-w/2+r,-d/2),(w/2-r,-d/2),(w/2,-d/2+r),(w/2,d/2-r),
          (w/2-r,d/2),(-w/2+r,d/2),(-w/2,d/2-r),(-w/2,-d/2+r)]
    loft([[(x+i,y+j,z+k+tilt*j) for i,j in ring] for k in (-h/2,h/2)],c)

def bud(x,y,z,r,h,c,n=6,dx=0,sy=1,profile=((0,.55),(.2,1),(.78,.84),(1,.34))):
    loft([[(x+dx*k+r*f*cos(i*tau/n),y+r*sy*f*sin(i*tau/n),z+h*k)
           for i in range(n)] for k,f in profile],c)

def stall():
    planks(0,0,.43,1.56,.76,.84,1)
    for i in range(10):
        planks((i-4.5)*.153,-.38,.44,.142,.05,.75,2+i%2)
    for z,c in [(.06,0),(.78,15),(.87,3)]:
        planks(0,0,z,1.68,.9,.12,c)
    for x in (-.73,.73):
        planks(x,.23,1.31,.11,.13,1.15,1)
        planks(x,.23,1.68,.15,.16,.12,7)
        planks(x,-.4,.4,.1,.08,.78,15)
        planks(x,0,.42,.12,.89,.09,3)
    planks(0,0,1.81,1.84,.16,.12,1)
    for i in range(9):
        x=(i-4)*.211
        c=6 if i%2 else 5
        for side in [-1,1]:
            planks(x,side*.29,1.9,.211,.58,.08,c,-side*.34)
            bud(x,side*.57,1.61,.105,.2,c,8,sy=.28,profile=((0,.26),(.19,.8),(.41,1),(1,1)))
    planks(0,0,2,.02+1.88,.084,.08,4)
    for i in [-1,0,1]:
        x=i*.45
        for j in [-1,1]:
            planks(x,.02+j*.235,.99,.43,.04,.14,3)
            planks(x+j*.2,.02,.99,.035,.46,.14,2)
        for j in range(6):
            bud(x+(j%3-1)*.115,-.06+j//3*.16,.93,.064,.16,[5,7,9][i+1])
    # Carved sunflower medallion on the service counter
    for i in range(8):
        a=i*tau/8
        bud(.14*cos(a),-.433,.355+.14*sin(a),.063,.13,7,sy=.45)
    bud(0,-.45,.315,.11,.21,4,sy=.45)
    for name,pos in [('socket_interact',(0,-.8,0)),('socket_cargo',(0,0,.95))]:
        bpy.context.collection.objects.link(obj:=bpy.data.objects.new(name,None))
        obj.location=pos

def leaf(x,y,z,a,w,h,d,c):
    rows=[]
    for t,l,k in [(0,0,.22),(.35,.67,1),(.7,1,.72),(1,.63,.045)]:
        rows.append([(x+cos(a)*t*d-sin(a)*u*w*k,y+sin(a)*t*d+cos(a)*u*w*k,z+h*l+v*k*w)
                     for u,v in [(-1,0),(0,-.13),(1,0),(0,.52)]])
    loft(rows,c)

def corn():
    for s in [-1,1]:
        x=.113*s
        z=.5+s*.025
        bud(x,0,0,.029,z+.12,8,5,profile=((0,1),(1,.66)))
        bud(x,-.014,z,.087,.33,7,8,.056*s)
        for j in range(5):
            leaf(x,0,.12+j*.082,s*(j*2.4+.22),.066,.22,.20,8+j%3)

def wheat(bundle=False):
    for i in range(7 if bundle else 5):
        a=tau*i/(7 if bundle else 5)
        x=.16*cos(a)
        y=.067*sin(a)
        z=.60+i*.036
        if bundle:
            bud(x,y,0,.072,z,12+i%2,4,.04*cos(a),profile=((0,1),(1,.88)))
            bud(x+.04*cos(a),y,z-.02,.087,.25,13,4,.038*cos(a),profile=((0,.68),(.55,1),(1,.18)))
            continue
        bud(x,y,0,.024,z,12,4,.06*cos(a),profile=((0,1),(1,.65)))
        bud(x+.06*cos(a),y,z-.02,.065,.25,13,5,.043*cos(a))
        for s in [-1,1]:
            bud(x+.06*cos(a)+s*.03,y,z+.10,.021,.16,14,3,s*.04,profile=((0,1),(1,.09)))
        if not bundle:
            leaf(x,y,.21+i*.047,a,.039,.25,.177,12)
    if bundle:
        bud(0,0,.34,.25,.14,4,8,sy=.68,profile=((0,1),(1,1)))
        bud(0,0,.385,.26,.044,6,8,sy=.69,profile=((0,1),(1,1)))

def ear():
    bud(0,0,.02,.07,.32,7,10,.032)
    for i in range(4):
        leaf(0,0,0,tau*i/4,.046,.19,.09,8+i%3)

def sack():
    bud(0,0,0,.125,.30,6,10,sy=.74,profile=((0,.8),(.19,1),(.59,.92),(.82,.35),(1,.62)))
    bud(0,0,.231,.062,.03,4,10,sy=.78,profile=((0,1),(1,1)))
    bud(0,0,.081,.128,.08,15,10,sy=.74,profile=((0,1),(1,.96)))
    bud(0,-.09,.068,.045,.105,7,8,sy=.4)

models={'market_stall':stall,'crop_corn_mature':corn,'crop_wheat_mature':wheat,
        'resource_corn':ear,'resource_wheat_bundle':lambda:wheat(True),'resource_flour_bag':sack}

for item in batch['assets']:
    name=item['id']
    if name not in models:
        continue
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    verts,faces,tiles=[],[],[]
    models[name]()
    dims=item['dimensions_m']
    # Keep same horizontal reach and vertical scale. Leaves may spread in depth.
    target=[dims[0],None if name.startswith('crop_') else dims[2],dims[1]]
    for i,t in enumerate(target):
        low=min(v[i] for v in verts)
        high=max(v[i] for v in verts)
        factor=(t or high-low)/(high-low)
        for j,v in enumerate(verts):
            p=list(v)
            p[i]=(p[i]-(low if i==2 else (low+high)/2))*factor
            verts[j]=tuple(p)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new()
    for poly,t in zip(mesh.polygons,tiles):
        major=max(range(3),key=lambda i:abs(poly.normal[i]))
        axes=[i for i in range(3) if i!=major]
        for k in poly.loop_indices:
            v=verts[mesh.loops[k].vertex_index]
            uv.data[k].uv=tuple((tile+.5+.35*v[axis]/max(target[axis] or .5,.1)*(2 if axis!=2 else 1))/4
                                 for tile,axis in zip((t%4,t//4),axes))
    bpy.context.view_layer.update()
    path=root/item['path']
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,export_image_format='AUTO')
    data=path.read_bytes()
    glb=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    count=sum(glb['accessors'][p['indices']]['count']//3 for m in glb['meshes'] for p in m['primitives'])
    script=Path(__file__).resolve()
    item.update(version=2,sha256=sha(path),dimensions_m=[round(obj.dimensions[i],4) for i in (0,2,1)],
                triangle_count=count,material_count=1,generator=str(script.relative_to(root)),source_hash=sha(script),
                texture_count=1,textures=[dict(source=str(atlas.relative_to(root)),sha256=sha(atlas),
                role='baseColor',size=[128,128],format='sRGB PNG opaque',rgba8_mip_bytes=87380)],
                migration='Single static mesh named by ID replaces internal component meshes/materials. Sockets unchanged. Leaves spread on depth axis. Use existing game proximity zones.',
                validation_status='pending')
    scene=bpy.context.scene
    scene.render.engine='BLENDER_WORKBENCH'
    shade=scene.display.shading
    shade.color_type='TEXTURE'
    shade.light='STUDIO'
    shade.show_cavity=True
    shade.show_shadows=True
    shade.background_type='WORLD'
    scene.world.color=(.07,.10,.13)
    scene.view_settings.view_transform='Standard'
    scene.render.resolution_x=scene.render.resolution_y=384
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.render.filepath=str(root/item['preview_path'])
    center=Vector((0,0,dims[1]/2))
    bpy.ops.object.camera_add(location=center+Vector((1.2,-2.4,1.4)))
    cam=bpy.context.object
    cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=max(dims)*1.53
    scene.camera=cam
    bpy.ops.render.render(write_still=True)
manifest.write_text(json.dumps(batch,indent=2))
