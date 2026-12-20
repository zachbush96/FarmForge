# Asset contract v1

- Format: binary glTF 2.0 (.glb); source is Blender Python.
- Scale: meters, glTF Y up, -Z forward, origin centered on the ground footprint.
- Stable snake_case identifiers match filenames and manifest IDs.
- Category directories under game/assets. Per-asset JSON metadata and PNG preview alongside each GLB.
- Meshes use solid shared palette colors, no external textures.
- Sockets are glTF empty nodes: socket_cargo, socket_driver, socket_entrance, socket_interact, socket_input, socket_output where relevant.
- Collision is intentionally omitted: gameplay should use simple box/convex proxies based on dimensions_m, not detailed mesh collision.
- dimensions_m order: X width, Y height, Z depth after glTF conversion.
- Character clips reserved: idle, walk, run, carry_idle, carry_walk, harvest, interact, celebrate. Static assets in this batch contain no animations.
- Assets are original procedural geometry, CC0-1.0. No third-party model sources.
- Initial budgets: crops 500, resources 300, environment 1000, buildings 8000, equipment 6000 triangles. Metadata records actual counts.
