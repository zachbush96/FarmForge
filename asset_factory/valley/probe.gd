# CC0-1.0. Run only in the disposable project created by test_import.py.
extends SceneTree

func _initialize():
    run.call_deferred()

func vec(a):
    return Vector3(a[0], a[1], a[2])

func xyz(p):
    return [snapped(p.x, 0.00001), snapped(p.y, 0.00001), snapped(p.z, 0.00001)]

func sample_albedo(mat):
    # Read the texture back via the Compatibility material path on a unit quad.
    var viewport = SubViewport.new()
    viewport.size = Vector2i(128,128)
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 1.0
    camera.position.z = 1.0
    viewport.add_child(camera)
    var panel = MeshInstance3D.new()
    panel.mesh = QuadMesh.new()
    var probe = mat.duplicate()
    probe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    panel.material_override = probe
    viewport.add_child(panel)
    await RenderingServer.frame_post_draw
    var pixels = viewport.get_texture().get_image()
    var samples = [pixels.get_pixel(30,30).r8, pixels.get_pixel(113,113).r8]
    viewport.free()
    return samples

func check_asset(a):
    var errors = []
    var scene = load("res://" + a.path)
    if not scene is PackedScene:
        return {"id": a.id, "errors": ["scene_load"]}
    var model = scene.instantiate()
    root.add_child(model)
    var bounds = AABB()
    var surfaces = 0
    var triangles = 0
    var levels = 0
    var stack = [model]
    var sample = null
    var gpu = []
    while not stack.is_empty():
        var n = stack.pop_back()
        stack.append_array(n.get_children())
        if n is Camera3D or n is Light3D:
            errors.append("unexpected camera/light")
        if n is MeshInstance3D:
            var box = n.global_transform * n.get_aabb()
            bounds = box if surfaces == 0 else bounds.merge(box)
            for i in n.mesh.get_surface_count():
                surfaces += 1
                var arrays = n.mesh.surface_get_arrays(i)
                triangles += int(arrays[Mesh.ARRAY_INDEX].size()/3.0)
                if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_COLOR] == null:
                    errors.append("missing UV or tint")
                var mat = n.get_active_material(i)
                if not mat is StandardMaterial3D or not mat.vertex_color_use_as_albedo:
                    errors.append("material")
                    continue
                if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
                    errors.append("transparency")
                if mat.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
                    errors.append("filter " + str(mat.texture_filter))
                if not mat.albedo_texture or mat.albedo_texture.get_size() != Vector2(128,128):
                    errors.append("albedo")
                    continue
                var img = mat.albedo_texture.get_image()
                levels = img.get_mipmap_count()
                if levels != 7:
                    errors.append("mipmap count")
                if img.is_compressed():
                    img.decompress()
                if DisplayServer.get_name() != "headless":
                    gpu = await sample_albedo(mat)
                    if gpu[0] < 245 or abs(gpu[1]-209) > 10:
                        errors.append("sRGB draw")
                sample = img.get_pixel(113,113).r8
                if abs(sample - 209) > 10 or img.get_pixel(30,30).r8 < 245:
                    errors.append("atlas samples")
    if surfaces != 1+a.moving_parts.size() or triangles != a.triangle_count:
        errors.append("geometry counts")
    for key in a.sockets:
        var socket = model.find_child(key,true,false)
        if not socket is Node3D or socket.get_child_count() or socket is VisualInstance3D:
            errors.append("missing empty " + key)
        elif socket.global_position.distance_to(vec(a.socket_positions_m[key])) > .0001:
            errors.append("position " + key)
    for part in a.moving_parts:
        var rotor = model.find_child(part.node,true,false)
        if not rotor is MeshInstance3D or rotor.position.distance_to(vec(part.pivot_m)) > .0001:
            errors.append("rotor")
        else:
            var pivot = rotor.global_position
            rotor.rotate_object_local(Vector3.BACK, PI/2)
            if not rotor.global_position.is_equal_approx(pivot) or not rotor.global_basis.x.is_equal_approx(Vector3.UP):
                errors.append("rotor spin")
    if bounds.position.distance_to(vec(a.bounds_m.min)) > .001 or bounds.end.distance_to(vec(a.bounds_m.max)) > .001:
        errors.append("bounds")
    var result = {"id":a.id,"sha256":FileAccess.get_sha256("res://"+a.path),
        "bounds_min_m":xyz(bounds.position),"bounds_max_m":xyz(bounds.end),
        "surfaces":surfaces,"triangles":triangles,"sockets":a.sockets,
        "mip_levels_after_base":levels,"albedo_sample_R8":sample,"unshaded_gpu_R8":gpu,"errors":errors}
    model.free()
    return result

func run():
    var data = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
    var results = []
    var passed = 0
    for asset in data.assets:
        var result = await check_asset(asset)
        results.append(result)
        if result.errors.is_empty():
            passed += 1
    var report = {"engine":Engine.get_version_info().string,"build":Engine.get_version_info().hash.left(9),
        "rendering_method":RenderingServer.get_current_rendering_method(),
        "driver":RenderingServer.get_current_rendering_driver_name(),
        "checks":["PackedScene instantiate", "world bounds", "surface and triangle counts",
            "empty socket transforms", "rotor local +Z quarter turn", "StandardMaterial3D",
            "opaque vertex tint", "UV", "linear mip filter", "128px albedo texture and pixels"],
        "passed":passed, "results":results}
    var out = FileAccess.open("res://result.json",FileAccess.WRITE)
    out.store_string(JSON.stringify(report,"  "))
    out.close()
    print("FF025 ",passed,"/",results.size())
    quit(0 if passed == results.size() else 1)
