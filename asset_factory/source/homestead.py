"""Cider Hollow homesteads. Original CC0-1.0. Blender 5.2."""
from pathlib import Path
# Load the original palette and mesh tools without running batch one.
base = Path(__file__).with_name('cider.py')
exec(base.read_text().split('def stall():')[0])

def turn(first,a,x=0,z=0):
    for i in range(first,len(verts)):
        u,v,h=verts[i]
        verts[i]=(x+u*cos(a)-h*sin(a),v,z+h*cos(a)+u*sin(a))

def roof(x,y,z,w,d,slope,shade):
    first=len(verts)
    planks(y,x,z,d,w,.105,shade,slope)
    for i in range(first,len(verts)):
        u,v,h=verts[i]
        verts[i]=(v,-u,h)

def home():
    w,d,h,paint={
        'feed_mill':(2,2,2.4,6),'farmhouse':(2.6,2,1.8,6),
        'storage_shed':(2,1.8,1.5,15),'small_barn':(3,2.6,2,4)
    }[name]
    mill=name=='feed_mill'
    shed=name=='storage_shed'
    barn=name=='small_barn'
    house=name=='farmhouse'
    sockets={'socket_entrance':(0,-d/2-.5,0),'socket_interact':(w/2+.4,0,0)}
    if mill:
        sockets.update(socket_input=(-1.3,0,.5),socket_output=(1.3,0,.5))
    for label,pos in sockets.items():
        b=bpy.data.objects.new(label,None)
        bpy.context.collection.objects.link(b)
        b.location=pos
    if mill:
        w,d=1.63,1.54
    front=-d/2
    trim=6 if barn or shed else 1
    planks(0,0,h/2,w,d,h,paint)
    planks(0,0,.1,w+.09,d+.08,.2,0)
    for side in [-1,1]:
        for y in [front,-front]:
            planks(side*(w/2-.04),y,h/2,.14,.14,h,trim)
        for j in range(1,8):
            planks(side*w/2,front+j*d/8,h/2,.025,.026,h*.85,paint if house else (5 if barn else 3))
        for j in [-1,1]:
            y=j*d*.21
            planks(side*(w/2+.02),y,h*.56,.07,.54,.7,trim)
            planks(side*(w/2+.055),y,h*.56,.05,.44,.59,0)
            planks(side*(w/2+.09),y,h*.56,.04,.041,.59,6)
            planks(side*(w/2+.09),y,h*.56,.04,.44,.041,6)
            planks(side*(w/2+.09),y,h*.56-.36,.2,.64,.07,3)
    for z in [h-.09,h*.72] if mill else [h-.09]:
        planks(0,0,z,w+.15,d+.14,.13,trim)
    # Fitted tapered gables under overlapping enamel roof courses.
    rise=.72 if not shed else .42
    loft([[(x*t,y,z) for x,y in [(-w/2,front),(w/2,front),(w/2,-front),(-w/2,-front)]]
          for t,z in [(1,h-.08),(.012,h+rise)]],paint)
    span=w/2+.16
    for side in [-1,1]:
        for j in range(4):
            f=(j+.5)/4
            roof(side*span*f,0,h+rise*(1-f),span*.266,d+.25,-side*rise/span,0 if j!=3 else 15)
            roof(side*span*f,.004,h+rise*(1-f)+.056,span*.029,d+.26,-side*rise/span,15)
        roof(side*span*.5,-front+.125,h+rise*.5,span,.13,-side*rise/span,trim)
    planks(0,0,h+rise+.04,.15,d+.38,.14,1)
    door=1.48 if barn or shed else .78
    height=1.32 if barn else 1.13
    planks(0,front-.047,height*.5,door+.14,.11,height,trim)
    for i in range(8):
        planks((i-3.5)*door/8,front-.115,height*.5,door*.12,.055,height,2+i%2 if not house else 15)
    planks(0,front-.1,height,door+.28,.18,.125,trim)
    if barn or shed:
        for side in [-1,1]:
            pos=len(verts)
            planks(0,front-.15,0,1.14,.054,.082,trim)
            turn(pos,side*1.02,side*.35,height*.5)
        planks(0,front-.15,height*.5,.065,.07,height,trim)
    else:
        bud(.22,front-.16,.52,.055,.11,7)
    if not mill:
        planks(0,front-.036,h+.1,.52,.08,.43,trim)
        planks(0,front-.084,h+.1,.42,.04,.32,0)
        for z in [-.075,.035,.145]:
            planks(0,front-.117,h+.1+z,.43,.035,.046,3)
    if house or mill:
        planks(.62,.38,h+.35,.32,.38,1,4)
        planks(.62,.38,h+.84,.41,.48,.13,1)
    if house or barn:
        for side in [-1,1]:
            x=side*w*.368
            planks(x,front-.04,.91,.46,.12,.6,trim)
            planks(x,front-.1,.91,.37,.08,.49,0)
            planks(x,front-.16,.91,.045,.046,.49,6)
            planks(x,front-.16,.91,.39,.046,.045,6)
            planks(x,front-.13,.58,.56,.26,.126,3)
            for j in [-1,0,1]:
                bud(x+j*.14,front-.205,.62,.084,.15,8)
                bud(x+j*.14,front-.205,.73,.068,.11,7 if barn else 5)
    if mill:
        global rotor_index
        rotor_index=len(verts)
        for i in range(4):
            a=tau*(i+.5)/4
            pos=len(verts)
            planks(.47,-1.105,0,.94,.064,.074,1)
            planks(.612,-1.104,.14,.593,.048,.232,6)
            for j in range(5):
                planks(.34+j*.139,-1.14,.14,.03,.046,.26,3)
            planks(.61,-1.131,.26,.634,.075,.048,2)
            turn(pos,a,0,1.95)
        bud(0,-1.165,1.8,.16,.30,7,8)
        bud(0,-1.265,1.87,.09,.16,4,8)

models=dict.fromkeys(['feed_mill','small_barn','farmhouse','storage_shed'],home)
for item in batch['assets']:
    name=item['id']
    if name not in models:
        continue
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    verts,faces,tiles=[],[],[]
    rotor_index=None
    models[name]()
    dims=item['dimensions_m']
    # Keep same horizontal reach and vertical scale. Leaves may spread in depth.
    target=[dims[0],None if name.startswith('crop_') else dims[2],dims[1]]
    pivot=[0,-1.105,1.95]
    for i,t in enumerate(target):
        low=min(v[i] for v in verts)
        high=max(v[i] for v in verts)
        factor=(t or high-low)/(high-low)
        pivot[i]=(pivot[i]-(low if i==2 else (low+high)/2))*factor
        for j,v in enumerate(verts):
            p=list(v)
            p[i]=(p[i]-(low if i==2 else (low+high)/2))*factor
            verts[j]=tuple(p)
    for part,begin,end,origin in [(name,0,rotor_index,(0,0,0))]+([('rotor',rotor_index,None,pivot)] if rotor_index else []):
        subset=[(f,t) for f,t in zip(faces,tiles) if f[0]>=begin and (end is None or f[0]<end)]
        mesh=bpy.data.meshes.new(part)
        mesh.from_pydata([Vector(v)-Vector(origin) for v in verts[begin:end]],[],[[k-begin for k in f] for f,t in subset])
        mesh.update()
        mesh.materials.append(mat)
        obj=bpy.data.objects.new(part,mesh)
        bpy.context.collection.objects.link(obj)
        obj.location=origin
        uv=mesh.uv_layers.new()
        for poly,t in zip(mesh.polygons,[t for f,t in subset]):
            major=max(range(3),key=lambda i:abs(poly.normal[i]))
            axes=[i for i in range(3) if i!=major]
            for k in poly.loop_indices:
                v=verts[mesh.loops[k].vertex_index+begin]
                uv.data[k].uv=tuple((tile+.5+.35*v[axis]/max(target[axis] or .5,.1)*(2 if axis!=2 else 1))/4
                                     for tile,axis in zip((t%4,t//4),axes))
    bpy.context.view_layer.update()
    path=root/item['path']
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,export_image_format='AUTO')
    data=path.read_bytes()
    glb=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    count=sum(glb['accessors'][p['indices']]['count']//3 for m in glb['meshes'] for p in m['primitives'])
    script=Path(__file__).resolve()
    item.update(version=2,sha256=sha(path),dimensions_m=dims,
                triangle_count=count,material_count=1,generator=str(script.relative_to(root)),source_hash=sha(script),
                texture_count=1,textures=[dict(source=str(atlas.relative_to(root)),sha256=sha(atlas),
                role='baseColor',size=[128,128],format='sRGB PNG opaque',rgba8_mip_bytes=87380)],
                migration='Single mesh by ID replaces internal components and materials. Mill rotor separate. Sockets unchanged. Use existing game proximity zones.',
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
