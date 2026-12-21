"""Cider Hollow valley kit. CC0-1.0. Run with Python + NumPy or Blender Python."""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import KIT, SHEET, Mesh, export, paint, rel, sha, A, X, Y, Z, np, pi, sin, cos, json  # noqa: E402

ink, tyre, slate, ocean, teal = "19383D", "252F39", "275064", "287890", "12988F"
mint, foam, glass, white = "66CFA6", "A2EEE0", "64C8D6", "FFF1BD"
sun, gold, brass, orange, red = "FFDF63", "FCAD32", "B86628", "FF7639", "D53D30"
wine, bark, cedar, oak, straw = "882D2B", "693C31", "A95730", "D98743", "F7B75A"
leaf, lime, soil, stone = "398749", "A8D943", "583532", "AA9981"
sides = (-1, 1)


def crate(m, x, y, z, w=0.55, fruit=False):
    def plank(a, b, c, i, j, k, col):
        m.box((x + a * w, y + b * w, z + c * w), (i * w, j * w, k * w), col, tile=1)

    plank(0, 0.29, 0, 0.91, 0.55, 0.83, bark)
    for s in sides:
        for t in sides:
            plank(0.43 * s, 0.34, 0.405 * t, 0.1, 0.68, 0.09, straw)
        for i in range(3):
            h = 0.115 + 0.225 * i
            col = (oak, straw, oak)[i]
            plank(0, h, 0.455 * s, 1, 0.183, 0.08, col)
            plank(0.464 * s, h, 0, 0.076, 0.183, 0.84, col)
    if fruit:
        for i in range(3):
            for j in range(2):
                p = A((x + (i - 1) * 0.28 * w, y + 0.62 * w, z + (j - 0.5) * 0.34 * w))
                m.drum(p, 0.16 * w, 0.22 * w, (orange, red, red)[(i + j) % 3], 7, end=0.115 * w)
                m.beam(p + 0.1 * w * Y, p + w * (0.21 * Y + 0.1 * X), 0.07 * w, leaf)


def parcel(m, x, y, z, w):
    m.box((x, y + w * 0.34, z), (w, w * 0.68, w * 0.85), straw, 0.04 * w, 1)
    m.box((x, y + w * 0.345, z), (w * 0.2, w * 0.7, w * 0.86), white)
    m.box((x + w * 0.29, y + w * 0.44, z - w * 0.43), (w * 0.23, w * 0.19, w * 0.025), white)


def van(m):
    b, d = m.box, m.drum
    b((0, 0.39, 0), (1.25, 0.27, 2.96), ink, 0.12)
    b((0, 0.69, -0.66), (1.41, 0.55, 1.76), red, 0.13, 2)
    b((0, 0.96, -1.235), (1.39, 0.21, 0.59), orange, 0.12, 2)
    b((0, 1.03, -1.24), (0.32, 0.09, 0.53), sun, 0.035)
    b((0, 1.29, -0.445), (1.32, 0.67, 1.04), ink, 0.115)
    b((0, 1.31, -0.968), (1.14, 0.48, 0.032), glass, tile=3)
    b((0, 1.32, -0.994), (0.043, 0.51, 0.045), white)
    b((0, 1.62, -0.49), (1.51, 0.16, 1.29), white, 0.15)
    b((0, 1.719, -0.455), (1.42, 0.1, 1.12), orange, 0.15, 2)
    for i in (-1, 0, 1):
        b((i * 0.35, 1.77, -0.44), (0.055, 0.04, 0.78), gold, 0.02)
    b((0, 0.76, -1.55), (0.66, 0.33, 0.056), ink, 0.024)
    for i in range(3):
        b((0, 0.66 + i * 0.094, -1.585), (0.56, 0.033, 0.022), stone)
    b((0, 0.445, -1.51), (1.47, 0.155, 0.17), white, 0.05)
    b((0, 0.715, 0.85), (1.49, 0.18, 1.49), cedar, 0.05, 1)
    b((0, 0.48, 1.5), (1.45, 0.165, 0.19), ink, 0.04)
    for s in sides:
        d((s * 0.48, 0.81, -1.537), 0.151, 0.094, brass, axis=Z)
        d((s * 0.48, 0.81, -1.584), 0.114, 0.026, sun, axis=Z)
        b((s * 0.665, 1.32, -0.436), (0.03, 0.45, 0.78), glass, tile=3)
        b((s * 0.69, 0.873, -0.45), (0.083, 0.34, 0.86), orange, 0.03, 2)
        b((s * 0.711, 1.052, -0.45), (0.04, 0.069, 1.02), white)
        b((s * 0.741, 0.941, -0.22), (0.025, 0.049, 0.19), brass)
        d((s * 0.741, 0.8, -0.55), 0.11, 0.028, sun, 8, X)
        for z in (-0.899, 0.017):
            b((s * 0.609, 1.315, z), (0.14, 0.57, 0.14), orange, 0.035)
        b((s * 0.738, 1.28, -0.86), (0.15, 0.196, 0.1), ink, 0.032)
        for z in (-1.025, 0.99):
            d((0.645 * s, 0.342, z), 0.342, 0.302, tyre, 16, X)
            d((0.793 * s, 0.342, z), 0.221, 0.036, white, 12, X)
            d((0.811 * s, 0.342, z), 0.124, 0.024, red, 10, X)
            b((s * 0.698, 0.701, z), (0.224, 0.108, 0.69), orange, 0.06)
        for y in (0.86, 1.045):
            b((s * 0.699, y, 0.855), (0.084, 0.147, 1.46), straw, tile=1)
            b((0, y, 1.54), (1.38, 0.147, 0.091), oak, tile=1)
        b((s * 0.699, 1.126, 0.835), (0.107, 0.043, 1.438), straw)
        for z in (0.193, 0.851, 1.485):
            b((s * 0.727, 0.944, z), (0.081, 0.49, 0.08), red)
        b((s * 0.511, 0.595, 1.553), (0.21, 0.118, 0.07), red)
        crate(m, 0.316 * s, 0.794, 0.5, 0.594, True)
        crate(m, 0.316 * s, 0.794, 1.17, 0.594, s == 1)
    b((0, 1.128, 1.541), (1.292, 0.047, 0.107), straw)
    return {"socket_driver": [0, 0.94, -0.43], "socket_cargo": [0, 1.31, 0.84]}


def cap(m, y, r, h, col, trim):
    m.drum((0, y, 0), r, 0.1, ink, 20)
    m.drum((0, y + 0.056, 0), r, 0.07, trim, 20)
    m.drum((0, y + 0.09 + h / 2, 0), r * 0.995, h, col, 20, end=r * 0.19, tile=2)
    for i in range(10):
        v = A((sin(i * pi / 5), 0, cos(i * pi / 5)))
        m.beam(v * r * 0.991 + Y * (y + 0.084), v * r * 0.185 + Y * (y + h + 0.098), 0.048, trim)
    m.drum((0, y + h + 0.154, 0), r * 0.195, 0.14, ink, 12)
    m.drum((0, y + h + 0.255, 0), r * 0.24, 0.091, trim, 12, end=r * 0.17)


def tower(m):
    b, d, line = m.box, m.drum, m.beam
    for s in sides:
        for t in sides:
            b((s * 0.88, 0.15, t * 0.88), (0.4, 0.3, 0.4), stone, 0.063)
            line((s * 0.88, 0.22, t * 0.88), (s * 0.66, 2.37, t * 0.66), 0.21, cedar, tile=1)
            line((s * 0.82, 0.44, t * 0.82), (-s * 0.664, 2.15, t * 0.664), 0.112, oak, tile=1)
            line((s * 0.82, 0.44, t * 0.82), (s * 0.664, 2.15, -t * 0.664), 0.112, oak, tile=1)
        b((s * 0.755, 1.3, 0), (0.173, 0.15, 1.66), bark)
        b((0, 1.3, s * 0.755), (1.66, 0.15, 0.173), bark)
    b((0, 2.302, 0), (2.36, 0.19, 2.36), oak, 0.23, 1)
    d((0, 3.25, 0), 1.11, 1.74, teal, 20, tile=2)
    for i in range(20):
        v = A((sin(i * pi / 10), 0, cos(i * pi / 10)))
        line(v * 1.109 + Y * 2.43, v * 1.109 + Y * 4.1, 0.04, mint)
    for y, r, h, col in [
        (2.49, 1.166, 0.19, slate),
        (2.65, 1.145, 0.086, white),
        (3.86, 1.144, 0.085, white),
        (4.035, 1.17, 0.166, slate),
    ]:
        d((0, y, 0), r, h, col, 20)
    cap(m, 4.13, 1.34, 0.48, red, orange)
    for z, r, col in [(-1.104, 0.507, ink), (-1.185, 0.451, gold), (-1.242, 0.395, white)]:
        d((0, 3.27, z), r, 0.103, col, 20, Z)
    for i in range(-3, 4):
        u = A([sin(i * 0.62), cos(i * 0.62), 0])
        p = A([0, 3.27, -1.306])
        line(p + u * 0.263, p + u * 0.354, 0.046, red if i == 3 else teal)
    line((-0.07, 3.21, -1.317), (0.205, 3.444, -1.317), 0.055, red)
    d((0, 3.27, -1.32), 0.075, 0.056, ink, 10, Z)
    d((0, 1.95, 0), 0.148, 0.81, brass)
    d((0, 1.61, -0.59), 0.135, 1.19, gold, axis=Z)
    d((0, 1.463, -1.151), 0.152, 0.495, gold)
    d((0, 1.226, -1.151), 0.194, 0.119, brass)
    d((0, 1.81, -0.997), 0.056, 0.284, ink)
    d((0, 1.941, -0.997), 0.217, 0.071, red, 8)
    for z in (-0.51, 0.025):
        for y in (2.31, 4.037):
            line((0.941, y, z), (1.247, y, z), 0.088, slate)
        line((1.235, 0.059, z), (1.235, 4.161, z), 0.081, slate)
    for i in range(14):
        b((1.235, 0.217 + 0.288 * i, -0.2425), (0.084, 0.063, 0.59), straw)
    return {}


def wheat(m, origin, scale):
    p = A(origin)

    def point(x, y):
        return p + scale * A((x, y, 0))

    m.beam(point(0, -0.45), point(0, 0.36), 0.059 * scale, sun)
    for i in range(3):
        for s in sides:
            h = -0.265 + i * 0.19
            m.beam(point(0, h), point(s * 0.235, h + 0.17), 0.116 * scale, gold if i == 0 else sun)
    m.beam(point(0, 0.21), point(0, 0.466), 0.14 * scale, sun)


def silo(m):
    d, b = m.drum, m.box
    d((0, 0.19, 0), 1.372, 0.38, stone, 24)
    d((0, 2.205, 0), 1.25, 3.76, white, 24, tile=2)
    for i in range(27):
        y = 0.405 + i * 0.136
        d((0, y, 0), 1.279, 0.053, straw if i % 9 == 0 else "DEC690", 24)
    for y in (0.426, 1.622, 2.844, 4.028):
        d((0, y, 0), 1.318, 0.123, red, 24)
    # Raised vertical seams, and the cooperative's ear of grain.
    for i in range(12):
        v = A([sin(i * pi / 6), 0, cos(i * pi / 6)])
        m.beam(1.282 * v + Y * 0.33, 1.282 * v + Y * 4.07, 0.062, oak)
    cap(m, 4.117, 1.482, 0.531, slate, ocean)
    d((0, 2.934, -1.268), 0.676, 0.18, red, 16, Z)
    d((0, 2.934, -1.367), 0.595, 0.059, wine, 16, Z)
    wheat(m, (0, 2.934, -1.414), 1.023)
    b((0, 0.931, -1.231), (1.085, 1.315, 0.274), cedar, 0.066)
    b((0, 0.961, -1.371), (0.863, 1.071, 0.108), ink)
    for i in range(5):
        b((0, 0.867 + i * 0.131, -1.44), (0.8, 0.116, 0.057), teal, tile=2)
    b((0, 0.82, -1.445), (0.87, 0.095, 0.088), gold)
    for s in sides:
        b((s * 0.488, 0.958, -1.39), (0.112, 1.249, 0.14), red)
    return {"socket_input": [0, 4.958, 0], "socket_output": [0, 0.601, -1.492]}


def window(m, x, y, z, w, h, side=0):
    def panel(dx, dy, dz, i, j, k, col, tile=0):
        pos = (x - dz * side, y + dy, z + dx) if side else (x + dx, y + dy, z + dz)
        m.box(pos, (k, j, i) if side else (i, j, k), col, tile=tile)

    panel(0, 0, 0, w + 0.13, h + 0.136, 0.098, ink)
    panel(0, 0, -0.054, w, h, 0.042, glass, 3)
    for s in sides:
        panel(s * w / 2, 0, -0.08, 0.078, h + 0.085, 0.073, white)
        panel(0, s * h / 2, -0.08, w + 0.18, 0.079, 0.105, white)
    panel(0, 0, -0.084, 0.051, h, 0.052, white)
    panel(0, 0.083, -0.084, w, 0.052, 0.052, white)


def hall(m, w, col, trim, eave, peak):
    b = m.box
    b((0, 0.207, 0), (w - 0.09, 0.414, 3.13), bark, 0.122)
    for i in range(14):
        x = (i - 6.5) * (w - 0.06) / 14
        b((x, 0.422, 0), ((w - 0.06) / 14 - 0.014, 0.094, 3.15), oak if i % 3 else straw, tile=1)
    b((0, (eave + 0.44) / 2, 0.479), (w - 0.35, eave - 0.44, 1.949), col, tile=1)
    m.plaque(
        [(-w / 2 + 0.174, eave - 0.035), (w / 2 - 0.174, eave - 0.035), (0, peak - 0.057)],
        -0.498,
        1.951,
        col,
    )
    for s in sides:
        for z in (-0.464, 1.389):
            b((s * (w / 2 - 0.185), eave / 2 + 0.206, z), (0.145, eave - 0.352, 0.145), white)
        for i in range(6):
            b(
                (s * (w / 2 - 0.168), eave / 2 + 0.242, -0.309 + i * 0.31),
                (0.058, eave - 0.491, 0.049),
                trim,
            )
        window(m, s * (w / 2 - 0.132), 1.424, 0.45, 0.97, 0.716, s)
        for y in (0.568, eave - 0.12):
            b((s * (w / 2 - 0.133), y, 0.471), (0.106, 0.132, 2.05), trim)
        m.beam((s * (w / 2 - 0.025), eave, -0.589), (0, peak, -0.589), 0.136, white)
        for i in range(7):
            x = s * (w / 2 - 0.056) / 7
            dy = (eave - peak) / 7
            m.beam(
                (i * x, peak + i * dy, 0.466),
                ((i + 1) * x, peak + (i + 1) * dy, 0.466),
                2.158,
                slate if i % 3 == 0 else "245E6B",
                0.123,
                tile=2,
            )
            b(((i + 1) * x, peak + (i + 1) * dy + 0.065, 0.466), (0.066, 0.081, 2.195), ocean)
    b((0, peak + 0.071, 0.467), (0.223, 0.127, 2.208), ocean, 0.048)
    b((0, eave - 0.098, -0.548), (w - 0.297, 0.12, 0.112), white)
    for x in (-1.42, 0, 1.42):
        b((x, 0.222, -1.55), (0.204, 0.349, 0.086), cedar)


def belt(m, x, y, z, w, length, n):
    for s in sides:
        m.box((x, y - 0.04, z + s * length * 0.48), (w, 0.17, 0.084), ink)
        for t in sides:
            m.box((x + t * w * 0.422, y * 0.5, z + s * length * 0.41), (0.091, y, 0.091), slate)
    for i in range(n):
        m.drum(
            (x + w * ((i + 0.5) / n - 0.5), y, z),
            w / n * 0.446,
            length,
            "B3CCBD" if i % 2 else white,
            8,
            Z,
        )


def dispatch(m):
    hall(m, 4.139, teal, slate, 2.23, 3.01)
    b = m.box
    window(m, 1.166, 1.506, -0.532, 0.875, 0.844)
    b((-0.544, 1.23, -0.536), (1.873, 1.566, 0.145), ink)
    for x in (-1.501, 0.412):
        b((x, 1.225, -0.638), (0.14, 1.571, 0.151), straw)
    for i in range(4):
        b((-0.545, 1.952 - 0.123 * i, -0.637), (1.801, 0.106, 0.083), ocean, tile=2)
    for x in (-1.652, 1.652):
        b((x, 1.173, -1.329), (0.123, 1.531, 0.137), cedar)
        m.beam((x, 1.451, -1.33), (x, 1.94, -0.775), 0.084, straw)
        b((x, 0.61, -1.329), (0.194, 0.32, 0.187), gold)
    for i in range(11):
        x = (i - 5) * 0.343
        col = orange if i % 2 == 0 else white
        m.beam((x, 2.134, -0.561), (x, 1.895, -1.507), 0.343, col, 0.108)
        b((x, 1.817, -1.504), (0.341, 0.216, 0.128), col, 0.028)
    b((1.124, 0.719, -1.066), (0.818, 0.569, 0.574), cedar, 0.042, 1)
    b((1.124, 1.02, -1.066), (0.916, 0.107, 0.61), straw, 0.048)
    parcel(m, 1.241, 1.078, -1.014, 0.362)
    for x, w in [(-1.006, 0.654), (-0.296, 0.62)]:
        parcel(m, x, 0.477, -1.075, w)
    parcel(m, -0.937, 0.932, -1.023, 0.491)
    # Bold isometric package seal above the apron.
    m.drum((0, 2.568, -0.665), 0.489, 0.161, ink, 12, Z)
    m.drum((0, 2.568, -0.761), 0.431, 0.059, teal, 12, Z)

    def seal(points, col):
        m.plaque([(x, 2.568 + y) for x, y in points], -0.825, 0.058, col)

    seal([(-0.319, 0.154), (0, 0.32), (0.319, 0.154), (0, 0.018)], sun)
    seal([(-0.319, 0.114), (-0.018, -0.018), (-0.018, -0.341), (-0.319, -0.179)], gold)
    seal([(0.319, 0.114), (0.018, -0.018), (0.018, -0.341), (0.319, -0.179)], "E88927")
    m.beam((-0.161, 2.79, -0.841), (0.149, 2.651, -0.841), 0.05, white)
    m.beam((0.149, 2.651, -0.841), (0.149, 2.486, -0.841), 0.05, white)
    return {"socket_interact": [1.08, 1.077, -1.58], "socket_output": [-0.489, 0.48, -1.588]}


def packhouse(m):
    hall(m, 4.33, red, wine, 2.196, 3.024)
    b = m.box
    b((0, 1.228, -0.565), (2.041, 1.546, 0.148), ink)
    for s in sides:
        x = 1.424 * s
        b((x, 1.232, -0.621), (0.799, 1.534, 0.098), cedar, tile=1)
        for dx in (-0.343, 0.343):
            b((x + dx, 1.231, -0.684), (0.081, 1.521, 0.076), straw)
        m.beam((x - 0.344 * s, 0.527, -0.695), (x + 0.344 * s, 1.946, -0.695), 0.089, white)
        b((s * 1.823, 1.219, -1.308), (0.138, 1.596, 0.158), oak)
        m.beam((s * 1.823, 1.416, -1.307), (s * 1.406, 1.95, -1.307), 0.107, straw)
        b((s * 1.824, 0.557, -1.307), (0.208, 0.232, 0.212), slate)
    b((0, 1.967, -1.044), (4.092, 0.163, 0.927), cedar, 0.053)
    for i in range(12):
        x = (i - 5.5) * 0.344
        m.beam((x, 2.156, -0.538), (x, 1.969, -1.533), 0.348, teal if i % 3 else "20AA96", 0.102)
    b((0, 1.951, -1.521), (4.171, 0.137, 0.097), white)
    # Loft vent and gable truss.
    b((0, 2.587, -0.566), (0.771, 0.477, 0.084), wine)
    for i in range(4):
        b((0, 2.404 + i * 0.112, -0.631), (0.685, 0.058, 0.077), straw)
    belt(m, 0, 0.796, -1.122, 1.914, 0.699, 12)
    for x in (-0.619, 0.13):
        parcel(m, x, 0.868, -1.113, 0.552)
    crate(m, 1.329, 0.47, -1.126, 0.665, True)
    parcel(m, -1.335, 0.47, -1.133, 0.631)
    parcel(m, -1.342, 0.903, -1.12, 0.534)
    return {"socket_input": [1.347, 0.48, -1.582], "socket_output": [-1.302, 0.48, -1.582]}


def press(m):
    b, d = m.box, m.drum
    b((0, 0.128, 0), (3.108, 0.256, 2.221), ink, 0.193)
    b((0, 0.272, 0), (3.052, 0.102, 2.184), oak, 0.168, 1)
    b((-0.14, 0.794, 0.247), (2.302, 1.021, 1.368), teal, 0.145, 2)
    b((-0.14, 1.263, 0.247), (2.436, 0.163, 1.469), mint, 0.121)
    for x in (-1.077, 0.827):
        b((x, 0.798, 0.228), (0.121, 0.966, 1.463), slate, 0.032)
    # Double crushing rolls in a deep trough, meshing gears face the lane.
    b((-0.357, 1.361, 0.211), (1.369, 0.108, 1.163), ink, 0.084)
    for x in (-0.644, -0.069):
        d((x, 1.553, 0.222), 0.279, 1.028, white, 12, Z, tile=2)
        for i in range(8):
            a = pi * i / 4
            b((x + 0.271 * sin(a), 1.553 + 0.271 * cos(a), 0.223), (0.068, 0.061, 0.95), gold, 0.02)
            b((x + 0.246 * sin(a), 1.533 + 0.246 * cos(a), -0.523), (0.108, 0.108, 0.117), brass)
        d((x, 1.55, -0.362), 0.102, 0.37, ink, 10, Z)
        d((x, 1.533, -0.518), 0.23, 0.135, gold, 12, Z)
        d((x, 1.533, -0.608), 0.107, 0.074, brass, 8, Z)
    # Flared hopper and its cut-away mouth.
    d((0.593, 1.662, 0.229), 0.264, 0.645, red)
    d((0.593, 2.146, 0.229), 0.257, 0.667, orange, 10, end=0.766, tile=2)
    d((0.593, 2.493, 0.229), 0.792, 0.144, red, 10)
    d((0.593, 2.563, 0.229), 0.698, 0.025, wine, 10)
    for i in range(7):
        a = i * 2 * pi / 7
        d(
            (0.593 + sin(a) * 0.43, 2.594, 0.229 + cos(a) * 0.43),
            0.189,
            0.211,
            sun if i % 3 else red,
            7,
            end=0.132,
        )
    d((0.593, 2.692, 0.229), 0.244, 0.26, red, 8, end=0.167)
    b((-1.033, 0.417, -0.794), (0.738, 0.189, 0.631), slate, 0.07)
    d((-0.96, 1.203, -0.616), 0.091, 0.605, gold, axis=Z)
    d((-0.96, 1.136, -0.906), 0.11, 0.223, brass)
    d((-0.96, 0.721, -0.871), 0.206, 0.414, orange, 10)
    d((-0.96, 0.704, -0.871), 0.212, 0.179, white, 10)
    d((-0.96, 0.942, -0.871), 0.188, 0.086, teal, 10)
    for x in (0.117, 0.936):
        crate(m, x, 0.329, -0.781, 0.731, True)
    return {"socket_input": [0.593, 2.841, 0.229], "socket_output": [-0.96, 0.521, -1.144]}


def windpump(m):
    b, d, line = m.box, m.drum, m.beam
    for s in sides:
        for t in sides:
            b((s * 0.751, 0.126, t * 0.751), (0.352, 0.252, 0.352), stone, 0.037)
            line((s * 0.752, 0.135, t * 0.752), (s * 0.161, 3.921, t * 0.161), 0.137, slate)
        for i in range(3):
            y = 0.304 + i * 1.064
            r = 0.728 - i * 0.166
            line((s * r, y, r), (s * (r - 0.166), y + 1.064, -r + 0.166), 0.085, teal)
            line((r, y, s * r), (-r + 0.166, y + 1.064, s * (r - 0.166)), 0.085, teal)
            line((s * r, y, -r), (s * (r - 0.166), y + 1.064, r - 0.166), 0.074, ocean)
            line((-r, y, s * r), (r - 0.166, y + 1.064, s * (r - 0.166)), 0.074, ocean)
            b((s * r, y, 0), (0.144, 0.114, 2 * r + 0.116), oak)
            b((0, y, s * r), (2 * r + 0.116, 0.114, 0.144), oak)
    b((0, 3.515, 0), (0.926, 0.15, 0.928), cedar, 0.068)
    b((0, 3.916, 0.074), (0.585, 0.513, 0.895), orange, 0.126, 2)
    d((0, 3.924, -0.632), 0.115, 0.858, brass, axis=Z)
    d((0, 1.989, 0), 0.084, 3.516, gold)
    d((0, 0.439, 0), 0.253, 0.878, teal)
    d((0, 0.411, -0.4), 0.128, 0.863, gold, axis=Z)
    d((0, 0.326, -0.806), 0.134, 0.312, brass)
    line((0, 3.961, 0.231), (0, 3.961, 1.403), 0.098, cedar)
    for z, h in [(1.032, 0.391), (1.187, 0.567), (1.342, 0.725)]:
        b((0, 3.961, z), (0.085, h, 0.162), white if z == 1.187 else red)
    hub = A([0.0, 3.924, -0.968])
    r = Mesh("rotor", hub)
    for i in range(12):
        a = i * pi / 6
        u, v = A([cos(a), sin(a), 0]), A([-sin(a), cos(a), 0])
        r.beam(hub + 0.095 * u, hub + 1.286 * u, 0.052, brass)
        r.beam(hub + 0.768 * u, hub + 0.768 * (cos(pi / 6) * u + sin(pi / 6) * v), 0.038, ink)
        r.beam(hub + 0.768 * u, hub + 0.768 * u - 0.101 * Z, 0.06, brass)
        for inner, outer, col in [(0.43, 1.046, white), (1.046, 1.29, red if i % 3 else orange)]:

            def edge(t, s):
                return hub + t * (u + v * (0.067 + s * 0.179)) + Z * (s * t * 0.067 - 0.102)

            p = A([edge(inner, -1), edge(outer, -1), edge(outer, 1), edge(inner, 1)])
            r.loft(p, p + Z * 0.059, col, 2)
    r.drum(hub - Z * 0.072, 0.279, 0.346, red, 12, Z)
    r.drum(hub - Z * 0.257, 0.171, 0.111, gold, 12, Z)
    return r


def greenhouse(m):
    b, line = m.box, m.beam
    b((0, 0.177, 0), (4.689, 0.354, 3.128), stone, 0.125)
    b((0, 0.37, 0), (4.633, 0.151, 3.053), teal, 0.064)
    b((0, 1.083, 0), (4.491, 1.35, 2.914), glass, 0.066, 3)
    m.plaque([(-2.242, 1.737), (2.242, 1.737), (0, 2.796)], -1.444, 2.888, foam)
    for s in sides:
        for z in (-1.487, 1.487):
            for i in range(1, 5):
                x = s * i * 0.56
                b((x, 1.112, z), (0.082, 1.464, 0.109), mint)
                line((x, 1.755, z), (x, 2.821 - abs(x) * 0.469, z), 0.066, white)
            line((0, 2.836, z), (2.284 * s, 1.751, z), 0.104, teal)
        for i in range(7):
            z = (i - 3) * 0.496
            b((2.257 * s, 1.111, z), (0.083, 1.417, 0.076), mint)
            line((0, 2.837, z), (s * 2.337, 1.752, z), 0.087, white)
            if i < 6:
                line(
                    (0, 2.812, z + 0.248),
                    (s * 2.333, 1.72, z + 0.248),
                    0.474,
                    "75DECD" if i % 3 else "93E6D6",
                    0.079,
                    3,
                )
        for j in (1, 2, 3, 4):
            b((s * 0.575 * j, 2.865 - j * 0.269, 0), (0.088, 0.094, 3.143), mint)
        b((0, 1.754, s * 1.469), (4.654, 0.113, 0.132), teal)
        b((s * 2.273, 1.751, 0), (0.144, 0.161, 3.094), teal)
        for z in (-0.744, 0.744):
            line((0.235 * s, 2.744, z), (1.053 * s, 2.712, z), 0.765, teal, 0.104)
            line((0.284 * s, 2.805, z), (0.993 * s, 2.773, z), 0.642, foam, 0.034, 3)
            line((0.99 * s, 2.39, z), (0.99 * s, 2.705, z), 0.058, ink)
    b((0, 2.861, 0), (0.199, 0.14, 3.175), teal, 0.041)
    # Deep front planters extend outside the opaque glazing.
    for s in sides:
        x = 1.342 * s
        b((x, 0.514, -1.497), (1.377, 0.347, 0.464), cedar, 0.038, 1)
        b((x, 0.69, -1.497), (1.425, 0.113, 0.501), oak, 0.041, 1)
        b((x, 0.747, -1.5), (1.341, 0.03, 0.389), soil)
        for i in range(4):
            p = A([x + (i - 1.5) * 0.308, 0.755, -1.559])
            for t in sides:
                line(
                    p, p + A([t * 0.114, 0.211 + i % 2 * 0.076, -0.045]), 0.141, lime if t == 1 else leaf
                )
            m.drum(p + Y * 0.152 - Z * 0.1, 0.104, 0.155, red if s == 1 else gold, 7, end=0.07)
        b((s * 0.274, 1.081, -1.518), (0.519, 1.407, 0.1), teal, 0.026)
        b((s * 0.274, 1.259, -1.573), (0.369, 0.799, 0.05), slate, tile=3)
        b((s * 0.12, 0.953, -1.624), (0.059, 0.202, 0.074), gold)
    b((0, 0.147, -1.479), (1.204, 0.294, 0.531), white, 0.051)
    m.drum((0, 2.174, -1.518), 0.353, 0.127, teal, 12, Z)
    for s in sides:
        m.plaque(
            [(0.016 * s, 2.118), (0.158 * s, 2.146), (0.24 * s, 2.305), (0.078 * s, 2.284)],
            -1.627,
            0.085,
            sun,
        )
    line((0, 1.961, -1.602), (0, 2.174, -1.602), 0.053, gold)
    return {"socket_interact": [0, 0.302, -1.72]}


# Each proxy is a ground-based box, specified in XYZ. Keep interaction points clear.
RECIPES = [
    ("delivery_van", van, "equipment", [1.65, 1.9, 3.2], [1.49, 1.65, 3.02]),
    ("water_tower", tower, "buildings", [2.8, 5, 2.8], [2.33, 4.1, 2.33]),
    ("silo", silo, "buildings", [3, 5, 3], [2.59, 4.14, 2.59]),
    ("dispatch", dispatch, "buildings", [4.2, 3.2, 3.2], [3.96, 2.21, 3.01]),
    ("press", press, "equipment", [3.2, 2.9, 2.4], [3.01, 1.53, 2.1]),
    ("packhouse", packhouse, "buildings", [4.4, 3.2, 3.2], [4.13, 2.21, 3.01]),
    ("windpump", windpump, "equipment", [2.8, 5.3, 2.8], [1.84, 3.96, 1.84]),
    ("greenhouse", greenhouse, "buildings", [4.8, 3, 3.2], [4.56, 1.81, 2.94]),
]


def build(recipe):
    suffix, fn, category, limit, proxy = recipe
    name = "valley_" + suffix
    body = Mesh(name + "_body")
    result = fn(body)
    parts = [body, result] if isinstance(result, Mesh) else [body]
    sockets = result if isinstance(result, dict) else {}
    # Compact the conservatory's planting apron. Bake all dimensions into positions.
    if fn == greenhouse:
        for vertex in body.vertices:
            vertex[2] *= 0.95
            vertex[5] /= 0.95
            vertex[3:6] /= np.linalg.norm(vertex[3:6])
        sockets["socket_interact"][2] *= 0.95
    points = np.concatenate([A(p.vertices)[:, :3] + p.pivot for p in parts])
    lo, hi = points.min(0), points.max(0)
    offset = (lo + hi) / 2
    offset[1] = lo[1]
    for vertex in body.vertices:
        vertex[:3] = vertex[:3] - offset
    for p in parts[1:]:
        p.pivot -= offset
    sockets = {k: (A(v) - offset).round(6).tolist() for k, v in sockets.items()}
    out = export(name, parts, sockets)
    count = sum(len(p.indices) // 3 for p in parts)
    print(name, count, (hi - lo).round(5), "limit", limit)
    source = KIT / "source/generate.py"
    image = dict(
        source=rel(SHEET),
        sha256=sha(SHEET),
        size=[128, 128],
        format="PNG",
        role="baseColor",
        color_space="sRGB",
        alpha=False,
        rgba8_mip_bytes=87380,
    )
    return dict(
        id=name,
        path=rel(out),
        version=2,
        license="CC0-1.0",
        category=category,
        sha256=sha(out),
        generator=rel(source),
        source_hash=sha(source),
        sources=[dict(path=rel(p), sha256=sha(p)) for p in (source, KIT / "source/mesh.py", SHEET)],
        dimensions_m=(hi - lo).round(6).tolist(),
        max_dimensions_m=limit,
        bounds_m=dict(min=(lo - offset).round(6).tolist(), max=(hi - offset).round(6).tolist()),
        sockets=list(sockets),
        socket_positions_m=sockets,
        animations=[],
        moving_parts=[
            dict(node=p.name, pivot_m=p.pivot.round(6).tolist(), axis=[0, 0, 1]) for p in parts[1:]
        ],
        collision=dict(shape="BoxShape3D", size_m=proxy, center_m=[0, proxy[1] / 2, 0], embedded=False),
        triangle_count=count,
        triangle_budget=6000 if category == "equipment" else 8000,
        material_count=1,
        materials=["orchard_enamel"],
        texture_count=1,
        textures=[image],
        preview_path=rel(KIT / "reports" / (name + ".png")),
        compatibility="pending",
    )


if __name__ == "__main__":
    paint()
    manifest = dict(
        license="CC0-1.0",
        units="metres",
        up="+Y",
        front="-Z",
        overview=rel(KIT / "reports/overview.png"),
        unique_rgba8_mip_bytes=87380,
        unshared_rgba8_mip_bytes=699040,
        texture_budget_bytes=33554432,
        assets=[build(r) for r in RECIPES],
    )
    (KIT / "manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf8", newline="\n"
    )
