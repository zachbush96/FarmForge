# Cider Hollow · Valley kit

[Overview](reports/overview.png) · [Asset manifest](manifest.json) · [Geometry checks](reports/validation.json) · [Godot checks](reports/godot.json)

Original FF-025 art for detached Mac review. All original geometry, colors, atlas pixels, generator and validation source, previews and documentation in this kit are dedicated to the public domain under **CC0-1.0**. There are no third-party model or texture inputs.

## Placement

Use the scene root at ground level, with +Y up and the working face toward −Z. Lengths in the manifest are metres in XYZ order. The body has a single opaque surface. Only the windpump has a second mesh, named `rotor`. Spin it about its own local Z at the supplied hub, for example with `rotate_object_local(Vector3.BACK, delta * speed)`. The bounds describe the rest pose. The structural check also tests its swept radius.

Sockets are empty scene nodes. The truck has an opaque cab and a driver anchor inside it. Its cargo anchor sits above the fixed produce. The dispatch interaction anchor is at the counter and the output anchor faces the loading lane. The press and packhouse include decorative stock. Collision boxes are suggested proxies for gameplay and are omitted from the GLBs. There are no animation clips.

## Reproduce

From the repository root, run the following with Python 3.11, NumPy 1.26.4, Pillow 10.4, Blender 4.5.9 LTS and the official Godot 4.5.2 executable on the search path. Substitute the absolute path of the engine for `godot` as needed. Use a disposable checkout for regeneration. To inspect an existing handoff, run only the final command in a review copy.

```sh
python asset_factory/valley/source/generate.py
blender --factory-startup --background -t 8 --python-exit-code 1 --python asset_factory/valley/source/render.py
python asset_factory/valley/source/sheet.py
python asset_factory/valley/test_import.py godot
python asset_factory/valley/validate.py
```

The generator also runs with `blender --factory-startup --background --python-exit-code 1 --python asset_factory/valley/source/generate.py`. Both generation routes produced the same eight GLB hashes on Windows. The writer builds indexed meshes directly in glTF coordinates. No default scene cameras or lights enter the exports. The preview script clears the startup scene and imports those GLBs into Cycles. Previews are individually framed, with rounded dimensions on the overview. Render metadata, denoising and system font availability can affect preview hashes.

The generated 128 × 128 sRGB orchard atlas modulates linear vertex tints with timber, enamel and reflection details. Each GLB embeds the same opaque PNG. Counting the base and all seven lower mip levels as RGBA8 costs 87,380 bytes per unique atlas, or 699,040 bytes if all eight copies are resident separately. Both estimates fit the 32 MiB budget.

## Evidence

The isolated runner copies the GLBs, manifest and probe into a temporary project, imports with the headless editor and instantiates with graphical OpenGL Compatibility. It checks transformed bounds, geometry counts, socket transforms, rotor spin, StandardMaterial3D, UVs, texture filtering and mip levels. A temporary unshaded quad samples each imported material on the GPU. The white and gray sample targets are 255 and 209 in the red channel. The optional headless probe skips GPU readback.

The manifest records exact model and source hashes. The structural report links the tested binaries to the Godot report and records preview and tool hashes. Neither test launches gameplay. The Mac lead owns integration, scenario checks and native builds. Mobile rendering, performance and device behavior remain untested here.
