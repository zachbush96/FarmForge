extends SceneTree
func _initialize():
 var f = FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../ASSET_MANIFEST.json").simplify_path(), FileAccess.READ)
 var manifest = JSON.parse_string(f.get_as_text())
 var results = []
 var passed = 0
 for a in manifest.assets:
  var scene = load("res://" + a.path.trim_prefix("game/"))
  var errors = []
  var bounds = AABB()
  var first = true
  if scene is PackedScene:
   var node = scene.instantiate()
   var stack = [node]
   while not stack.is_empty():
    var n = stack.pop_back()
    for c in n.get_children(): stack.append(c)
    if n is MeshInstance3D:
     var t = n.transform
     var p = n.get_parent()
     while p != null and p != node:
      if p is Node3D: t = p.transform * t
      p = p.get_parent()
     var b = t * n.get_aabb()
     bounds = b if first else bounds.merge(b)
     first = false
   if first: errors.append("no_meshes")
   if abs(bounds.position.y) > 0.015: errors.append("not_grounded")
   var actual = [bounds.size.x,bounds.size.y,bounds.size.z]
   for i in range(3):
    if abs(actual[i]-a.dimensions_m[i]) > 0.02: errors.append("dimension_mismatch")
   if abs(bounds.get_center().x)>0.5 or abs(bounds.get_center().z)>0.5: errors.append("pivot_offset")
   node.free()
  else: errors.append("not_packed_scene")
  if errors.is_empty(): passed+=1
  results.append({"id":a.id,"errors":errors,"bounds_position":[bounds.position.x,bounds.position.y,bounds.position.z],"bounds_size":[bounds.size.x,bounds.size.y,bounds.size.z]})
 var out=FileAccess.open("user://mac_asset_validation.json",FileAccess.WRITE)
 out.store_string(JSON.stringify({"asset_count":results.size(),"passed":passed,"engine":Engine.get_version_info().string,"results":results},"  "))
 print("ASSET_RUNTIME_CHECK ",passed,"/",results.size())
 quit(0 if passed==results.size() else 1)
