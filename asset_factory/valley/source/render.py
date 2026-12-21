"""CC0-1.0. Run in Blender 4.5 LTS with factory startup. Render shipped GLBs."""

from pathlib import Path
import json
import sys
import bpy
from mathutils import Vector

KIT = Path(__file__).resolve().parents[1]
ROOT = KIT.parents[1]
selection = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 3
scene.render.resolution_x = scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
scene.view_settings.view_transform = "Standard"
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.76, 0.865, 1, 1)
scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.81


def clear():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)


def aim(obj, target):
    obj.rotation_euler = (target - obj.location).to_track_quat("-Z", "Y").to_euler()


def render(asset):
    clear()
    bpy.ops.import_scene.gltf(filepath=str(ROOT / asset["path"]))
    points = [o.matrix_world @ v.co for o in scene.objects if o.type == "MESH" for v in o.data.vertices]
    bpy.ops.object.camera_add()
    cam = bpy.context.object
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.location = (6.6, 10, 7.6) if not asset["id"].endswith("van") else (10, 7, 8)
    aim(cam, Vector())
    inv = cam.rotation_euler.to_matrix().transposed()
    coords = [inv @ p for p in points]
    lo = Vector([min(p[i] for p in coords) for i in range(3)])
    hi = Vector([max(p[i] for p in coords) for i in range(3)])
    cam.data.ortho_scale = max((hi - lo).xy) * 1.21
    cam.location += inv.transposed() @ ((lo + hi) * 0.5)
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.002))
    ground = bpy.data.materials.new("Porcelain")
    ground.diffuse_color = (0.746, 0.689, 0.535, 1)
    bpy.context.object.data.materials.append(ground)
    bpy.ops.object.light_add(type="SUN", location=(-4, 5, 9))
    sun = bpy.context.object
    aim(sun, Vector())
    sun.data.energy = 2.03
    sun.data.angle = 0.148
    sun.data.color = (1, 0.919, 0.781)
    bpy.ops.object.light_add(type="AREA", location=(2, -4, 6))
    lamp = bpy.context.object
    lamp.data.energy = 124
    lamp.data.shape = "DISK"
    lamp.data.size = 4
    aim(lamp, Vector((0, 0, 1)))
    scene.render.filepath = str(ROOT / asset["preview_path"])
    bpy.ops.render.render(write_still=True)


for item in json.loads((KIT / "manifest.json").read_text())["assets"]:
    if not selection or item["id"] in selection:
        render(item)
