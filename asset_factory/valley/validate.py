"""CC0-1.0. Independent structural and handoff checks for FF-025's indexed GLB layout."""

import hashlib
import io
import json
from pathlib import Path
import struct
import sys

import numpy as np
from PIL import Image

if not __debug__:
    sys.exit("Run without -O to enable all assertions.")

KIT = Path(__file__).resolve().parent
ROOT = KIT.parents[1]
SPECS = {
    "delivery_van": ([1.65, 1.9, 3.2], 6000, "driver cargo"),
    "water_tower": ([2.8, 5, 2.8], 8000, ""),
    "silo": ([3, 5, 3], 8000, "input output"),
    "dispatch": ([4.2, 3.2, 3.2], 8000, "interact output"),
    "press": ([3.2, 2.9, 2.4], 6000, "input output"),
    "packhouse": ([4.4, 3.2, 3.2], 8000, "input output"),
    "windpump": ([2.8, 5.3, 2.8], 6000, ""),
    "greenhouse": ([4.8, 3, 3.2], 8000, "interact"),
}
MIPS = sum(4 * (128 >> i) ** 2 for i in range(8))


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def near(a, b):
    np.testing.assert_allclose(a, b, atol=2e-6, rtol=0)


def inspect(asset, runtime):
    name = asset["id"]
    limit, budget, empties = SPECS[name.removeprefix("valley_")]
    required = {"socket_" + s for s in empties.split()}
    assert asset["path"] == f"game/assets/valley/{name}.glb"
    path = ROOT / asset["path"]
    assert sha(path) == asset["sha256"] == runtime["sha256"]
    assert not runtime["errors"] and runtime["id"] == name
    assert asset["license"] == "CC0-1.0" and asset["version"] == 2
    assert asset["max_dimensions_m"] == limit and asset["triangle_budget"] == budget
    assert asset["category"] == ("equipment" if budget == 6000 else "buildings")
    sources = {p["path"]: p["sha256"] for p in asset["sources"]}
    assert set(sources) == {
        "asset_factory/valley/source/" + n for n in ("mesh.py", "generate.py", "orchard.png")
    }
    for key, value in sources.items():
        assert sha(ROOT / key) == value
    assert asset["source_hash"] == sources[asset["generator"]]
    assert asset["preview_path"] == f"asset_factory/valley/reports/{name}.png"
    preview = ROOT / asset["preview_path"]
    with Image.open(preview) as im:
        assert im.size == (800, 800) and im.format == "PNG"
        im.verify()
    raw = path.read_bytes()
    magic, version, size, jsize, kind = struct.unpack_from("<4sIII4s", raw)
    assert (magic, version, size, kind) == (b"glTF", 2, len(raw), b"JSON") and jsize % 4 == 0
    g = json.loads(raw[20 : 20 + jsize])
    assert g["asset"]["version"] == "2.0" and g["asset"]["copyright"] == "CC0-1.0"
    assert not set(g).intersection({"animations", "skins", "cameras", "extensions", "extensionsUsed"})
    bsize, kind = struct.unpack_from("<I4s", raw, 20 + jsize)
    binary = raw[28 + jsize :]
    assert bsize == len(binary) and bsize % 4 == 0 and kind == b"BIN\0"
    assert len(g["buffers"]) == 1 and 0 <= bsize - g["buffers"][0]["byteLength"] < 4
    assert all("uri" not in spec for spec in g["images"] + g["buffers"])
    assert all(marker not in raw[20 : 20 + jsize] for marker in (b":/", b":\\", b"../", b"/Users/"))
    for view in g["bufferViews"]:
        assert view["buffer"] == 0 and view["byteOffset"] % 4 == 0 and view["byteLength"] > 0
        assert 0 <= view["byteOffset"] <= g["buffers"][0]["byteLength"] - view["byteLength"]

    def read(index, kind):
        acc = g["accessors"][index]
        view = g["bufferViews"][acc["bufferView"]]
        dtype, n, code = {"SCALAR": ("<u2", 1, 5123), "VEC3": ("<f4", 3, 5126), "VEC2": ("<f4", 2, 5126)}[
            kind
        ]
        assert acc["componentType"] == code and acc["type"] == kind
        offset = acc["byteOffset"]
        width = np.dtype(dtype).itemsize
        stride = view.get("byteStride", width * n)
        count = acc["count"]
        assert count > 0 and offset >= 0 and stride >= width * n and offset % width == 0
        assert offset + stride * (count - 1) + width * n <= view["byteLength"]
        out = np.ndarray((count, n), dtype, binary, view["byteOffset"] + offset, (stride, width))
        assert np.isfinite(out).all()
        return out

    assert len(g["materials"]) == asset["material_count"] == 1
    assert [g["materials"][0]["name"]] == asset["materials"]
    assert g["materials"][0].get("alphaMode", "OPAQUE") == "OPAQUE"
    assert g["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"] == {"index": 0}
    assert len(g["textures"]) == len(g["images"]) == asset["texture_count"] == 1
    assert g["textures"] == [{"source": 0, "sampler": 0}]
    assert g["samplers"][0]["minFilter"] == 9987 and g["samplers"][0]["magFilter"] == 9729
    (meta,) = asset["textures"]
    assert meta["size"] == [128, 128] and meta["rgba8_mip_bytes"] == MIPS
    assert not meta["alpha"] and meta["color_space"] == "sRGB" and meta["role"] == "baseColor"
    (tex,) = g["images"]
    view = g["bufferViews"][tex["bufferView"]]
    start = view["byteOffset"]
    png = binary[start : start + view["byteLength"]]
    assert tex["mimeType"] == "image/png" and png == (ROOT / meta["source"]).read_bytes()
    assert meta["sha256"] == sources[meta["source"]]
    with Image.open(io.BytesIO(png)) as im:
        assert im.size == (128, 128) and im.mode == "L" and im.info["srgb"] == 0
        im.verify()

    nodes = g["nodes"]
    assert g["scenes"] == [{"nodes": [0]}] and g["scene"] == 0
    assert nodes[0] == {"name": name, "children": list(range(1, len(nodes)))}
    assert len(set(n["name"] for n in nodes)) == len(nodes)
    assert set(asset["sockets"]) == required == set(asset["socket_positions_m"])
    assert {n["name"] for n in nodes[1:] if "mesh" not in n} == required
    assert len(g["meshes"]) == (2 if name == "valley_windpump" else 1)
    assert len(asset["moving_parts"]) == len(g["meshes"]) - 1
    assert sorted(n["mesh"] for n in nodes if "mesh" in n) == list(range(len(g["meshes"])))
    triangles = 0
    coords = []
    for node in nodes[1:]:
        assert set(node) <= {"name", "translation", "mesh"}
        t = np.array(node["translation"])
        assert t.shape == (3,) and np.isfinite(t).all()
        if node["name"] in required:
            assert "mesh" not in node
            near(t, asset["socket_positions_m"][node["name"]])
            continue
        mesh = g["meshes"][node["mesh"]]
        assert node["name"] == mesh["name"] == ("rotor" if node["mesh"] else name + "_body")
        (prim,) = mesh["primitives"]
        assert prim.get("mode", 4) == 4 and prim["material"] == 0
        a = prim["attributes"]
        p = read(a["POSITION"], "VEC3")
        norm = read(a["NORMAL"], "VEC3")
        tint = read(a["COLOR_0"], "VEC3")
        uv = read(a["TEXCOORD_0"], "VEC2")
        idx = read(prim["indices"], "SCALAR").reshape(-1, 3)
        assert idx.max() < len(p) == len(norm) == len(tint) == len(uv)
        assert tint.min() >= 0 and tint.max() <= 1 and uv.min() > 0 and uv.max() < 1
        near(np.linalg.norm(norm, axis=1), 1)
        for key, fn in (("min", np.min), ("max", np.max)):
            near(g["accessors"][a["POSITION"]][key], fn(p, axis=0))
        v = p[idx]
        normals = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
        assert (np.sum(normals * norm[idx[:, 0]], axis=1) > 1e-9).all()
        texcoords = uv[idx]
        assert (np.abs(np.linalg.det(texcoords[:, 1:] - texcoords[:, :1])) > 1e-10).all()
        if node["name"] == "rotor":
            (part,) = asset["moving_parts"]
            assert part["node"] == "rotor" and part["axis"] == [0, 0, 1]
            near(part["pivot_m"], t)
            radius = np.linalg.norm(p[:, :2], axis=1).max()
            assert radius + abs(t[0]) <= limit[0] / 2 and radius <= t[1] <= limit[1] - radius
        else:
            near(t, 0)
        coords.append(p + t)
        triangles += len(idx)
    assert triangles == runtime["triangles"] == asset["triangle_count"] <= budget
    xyz = np.concatenate(coords)
    lo, hi = xyz.min(0), xyz.max(0)
    near(lo, asset["bounds_m"]["min"])
    near(hi, asset["bounds_m"]["max"])
    near(hi - lo, asset["dimensions_m"])
    near([lo[1], lo[0] + hi[0], lo[2] + hi[2]], 0)
    assert (hi - lo <= np.array(limit) + 1e-6).all()
    return dict(
        id=name,
        sha256=sha(path),
        status="pass",
        triangles=triangles,
        bytes=len(raw),
        preview_sha256=sha(preview),
    )


def validate():
    manifest = json.loads((KIT / "manifest.json").read_text())
    report = json.loads((KIT / "reports/godot.json").read_text())
    assert report["passed"] == 8 and report["engine"].startswith("4.5.2-")
    assert report["rendering_method"] == "gl_compatibility"
    assert manifest["unique_rgba8_mip_bytes"] == MIPS
    assert (
        manifest["unshared_rgba8_mip_bytes"]
        == 8 * MIPS
        < manifest["texture_budget_bytes"]
        == 32 * 1024**2
    )
    assert [a["id"] for a in manifest["assets"]] == ["valley_" + key for key in SPECS]
    overview = ROOT / manifest["overview"]
    with Image.open(overview) as im:
        assert im.size == (2048, 1500)
        im.verify()
    results = []
    for asset, runtime in zip(manifest["assets"], report["results"], strict=True):
        print("Checking", asset["id"])
        assert asset["compatibility"]["import_and_instantiation"] == "pass"
        results.append(inspect(asset, runtime))
    checks = [
        "GLB chunks, lengths and embedded buffers",
        "node hierarchy and finite transforms",
        "indexed triangles, winding, normals, nonzero UV area, vertex tints",
        "material and texture bindings",
        "original source, atlas, model and engine SHA-256 agreement",
        "sRGB PNG, filter and mip budget",
        "sockets, rotor pivot and swept radius",
        "ground and centered world bounds, category and size limits",
        "preview integrity and dimensions",
        "Godot report match",
    ]
    output = dict(
        passed=len(results),
        checks=checks,
        overview_sha256=sha(overview),
        results=results,
        evidence_sha256={
            p.relative_to(KIT).as_posix(): sha(p)
            for p in [
                KIT / "manifest.json",
                KIT / "reports/godot.json",
                KIT / "source/render.py",
                KIT / "source/sheet.py",
                KIT / "probe.gd",
                KIT / "test_import.py",
                KIT / "validate.py",
            ]
        },
    )
    (KIT / "reports/validation.json").write_text(
        json.dumps(output, indent=2) + "\n", encoding="utf8", newline="\n"
    )
    print("Passed", len(results), "of", len(SPECS))


if __name__ == "__main__":
    validate()
