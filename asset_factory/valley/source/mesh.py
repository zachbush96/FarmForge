"""FF-025 • CC0-1.0. Flat-shaded geometry in final glTF coordinates, in metres."""

from pathlib import Path
from math import sin, cos, pi
import struct
import json
import zlib
import hashlib
import numpy as np

KIT = Path(__file__).resolve().parents[1]
ROOT = KIT.parents[1]
SHEET = KIT / "source/orchard.png"
X, Y, Z = np.eye(3)
A = np.array


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def rel(path):
    return path.relative_to(ROOT).as_posix()


def paint():
    """128px modulation atlas. Cream, sawn lumber, folded enamel, sky reflections."""
    pixels = np.full((128, 128), 255, dtype=np.uint8)
    for y in range(64):
        for x in range(64):
            vein = (y + round(1.6 * sin(x * 0.103 + y * 0.18))) % 13
            pixels[y, x + 64] = 219 if vein == 1 and (x + 3 * y) % 49 < 35 else 255 if vein < 4 else 245
            pixels[y + 64, x] = 225 if y in (7, 55) else 255 if y < 13 or y == 54 else 245
            pixels[y + 64, x + 64] = 255 if 23 < x + y < 39 or 45 < x + y < 50 else 209
    raw = b"".join(b"\0" + row.tobytes() for row in pixels)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    # Grayscale PNG with an explicit sRGB chunk.
    SHEET.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", 128, 128, 8, 0, 0, 0, 0))
        + chunk(b"sRGB", b"\0")
        + chunk(b"IDAT", zlib.compress(raw, 0))
        + chunk(b"IEND", b"")
    )


def unit(v):
    return v / np.linalg.norm(v)


def basis(axis):
    w = unit(A(axis))
    u = unit(np.cross(Y if abs(w[1]) < 0.95 else Z, w))
    return np.stack((u, np.cross(w, u), w))


def linear(rgb):
    c = A(list(bytes.fromhex(rgb)), dtype=float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


class Mesh:
    def __init__(self, name, pivot=(0, 0, 0)):
        self.name, self.pivot = name, A(pivot)
        self.vertices, self.indices = [], []

    def face(self, pts, inside, color, tile=0):
        p = A(pts)
        normal = unit(np.cross(p[1] - p[0], p[2] - p[0]))
        if np.dot(normal, p.mean(axis=0) - inside) < 0:
            p, normal = p[::-1], -normal
        u = unit(p[1] - p[0])
        uv = p @ np.stack((u, np.cross(normal, u))).T
        uv = (uv - uv.min(axis=0)) / np.ptp(uv, axis=0)
        uv = (uv * 54 + 5 + A([64 * (tile % 2), 64 * (tile // 2)])) / 128
        base = len(self.vertices)
        tint = linear(color)
        for v, t in zip(p, uv):
            self.vertices.append([*(v - self.pivot), *normal, *tint, *t])
        for i in range(1, len(p) - 1):
            self.indices.extend([base, base + i, base + i + 1])

    def loft(self, bottom, top, color, tile=0, caps=True):
        inside = (bottom.mean(axis=0) + top.mean(axis=0)) * 0.5
        if caps:
            for ring in (bottom, top):
                self.face(ring, inside, color, tile)
        for i in range(len(top)):
            self.face([bottom[i - 1], bottom[i], top[i], top[i - 1]], inside, color, tile)

    def box(self, pos, dims, color, cut=0, tile=0, rot=None):
        x, y, z = A(dims) / 2
        c = min(cut, x * 0.9, z * 0.9)
        base = (
            [(-x, -z), (x, -z), (x, z), (-x, z)]
            if not c
            else [
                (-x + c, -z),
                (x - c, -z),
                (x, -z + c),
                (x, z - c),
                (x - c, z),
                (-x + c, z),
                (-x, z - c),
                (-x, -z + c),
            ]
        )

        def ring(h):
            points = A([(a, h, b) for a, b in base])
            return pos + (points if rot is None else points @ rot)

        self.loft(ring(-y), ring(y), color, tile)

    def beam(self, a, b, width, color, thick=None, tile=0):
        d = A(b) - a
        self.box(
            (A(a) + b) / 2, (width, thick or width, np.linalg.norm(d)), color, tile=tile, rot=basis(d)
        )

    def drum(self, pos, radius, height, color, n=12, axis=Y, end=None, tile=0, caps=True):
        u, v, w = basis(axis)
        spokes = A([u * cos(2 * pi * i / n) + v * sin(2 * pi * i / n) for i in range(n)])
        self.loft(
            pos - height / 2 * w + radius * spokes,
            pos + height / 2 * w + (radius if end is None else end) * spokes,
            color,
            tile,
            caps,
        )

    def plaque(self, points, z, depth, color):
        p = A([(x, y, z) for x, y in points])
        self.loft(p, p + Z * depth, color)


def export(name, meshes, sockets):
    """One indexed surface per independently movable part. No editor scene data."""
    data = bytearray()
    doc = dict(
        asset=dict(version="2.0", generator="FarmForge Orchard", copyright="CC0-1.0"),
        scene=0,
        scenes=[dict(nodes=[0])],
        nodes=[dict(name=name, children=list(range(1, 1 + len(meshes) + len(sockets))))],
        meshes=[],
        bufferViews=[],
        accessors=[],
    )

    def view(raw, **kw):
        data.extend(b"\0" * (-len(data) % 4))
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw), **kw))
        data.extend(raw)
        return len(doc["bufferViews"]) - 1

    def accessor(block, count, kind, offset=0, **kw):
        doc["accessors"].append(
            dict(
                bufferView=block,
                count=count,
                byteOffset=offset,
                componentType=5123 if kind == "SCALAR" else 5126,
                type=kind,
                **kw,
            )
        )
        return len(doc["accessors"]) - 1

    for i, mesh in enumerate(meshes):
        verts = A(mesh.vertices, dtype="<f4")
        # Remove signed zero and dot-product noise across Python and Blender NumPy builds.
        verts[np.abs(verts) < 1e-10] = 0.0
        assert len(verts) < 65535 and np.isfinite(verts).all()
        block = view(verts.tobytes(), byteStride=44, target=34962)
        attrs = dict(
            POSITION=accessor(
                block,
                len(verts),
                "VEC3",
                min=verts[:, :3].min(0).tolist(),
                max=verts[:, :3].max(0).tolist(),
            ),
            NORMAL=accessor(block, len(verts), "VEC3", 12),
            COLOR_0=accessor(block, len(verts), "VEC3", 24),
            TEXCOORD_0=accessor(block, len(verts), "VEC2", 36),
        )
        idx = view(A(mesh.indices, dtype="<u2").tobytes(), target=34963)
        prim = dict(attributes=attrs, indices=accessor(idx, len(mesh.indices), "SCALAR"), material=0)
        doc["meshes"].append(dict(name=mesh.name, primitives=[prim]))
        doc["nodes"].append(dict(name=mesh.name, mesh=i, translation=mesh.pivot.tolist()))
    for key, pos in sockets.items():
        doc["nodes"].append(dict(name=key, translation=pos))
    doc["images"] = [dict(name="orchard", mimeType="image/png", bufferView=view(SHEET.read_bytes()))]
    doc["samplers"] = [dict(magFilter=9729, minFilter=9987, wrapS=33071, wrapT=33071)]
    doc["textures"] = [dict(sampler=0, source=0)]
    doc["materials"] = [
        dict(
            name="orchard_enamel",
            pbrMetallicRoughness=dict(
                baseColorTexture=dict(index=0), metallicFactor=0.0, roughnessFactor=0.83
            ),
        )
    ]
    doc["buffers"] = [dict(byteLength=len(data))]
    data.extend(b"\0" * (-len(data) % 4))
    header = json.dumps(doc, separators=(",", ":"), allow_nan=False).encode()
    header += b" " * (-len(header) % 4)
    out = ROOT / "game/assets/valley" / (name + ".glb")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(data) + len(header), len(header), b"JSON")
        + header
        + struct.pack("<I4s", len(data), b"BIN\0")
        + data
    )
    return out
