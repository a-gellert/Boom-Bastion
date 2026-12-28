"""The world of the battles: blocks of the shelters in three states, gears, shells, islands, what floats in the sky, chests.
Blocks and gears are drawn from the side: +X looks at the enemy, +Z at the player; a cell is 1 x 1, its middle is the origin."""
from figure import *  # noqa: F403
from mathutils import noise as mnoise
from isles import NEAR_ISLES, FAR_ISLES, leaflet

W_ = (1.0, 1.0, 1.0)
R_, B_, Y_, GR_, PK_, VI_, OR_, CY_ = rgb("ff3f55"), rgb("3f8cff"), rgb("ffd23a"), rgb("5fd84a"), rgb("ff6fb8"), rgb("9a5cff"), rgb("ff8f2a"), rgb("4af0ff")


def cracks(paths, z=0.512, c=rgb("2a1c1c"), r=0.016):
    g = Geo()
    for p in paths:
        g += tube([(x, y, z) for x, y in p], [r * (1.0 if 0 < i < len(p) - 1 else 0.35) for i in range(len(p))], 4, c, MATTE, sharp=True, flat=0.5)
    return g


CR1 = [[(-0.10, 0.48), (-0.02, 0.26), (-0.14, 0.10), (0.02, -0.08)], [(-0.02, 0.26), (0.16, 0.16)]]
CR2 = CR1 + [[(0.02, -0.08), (-0.08, -0.26), (0.06, -0.47)], [(0.02, -0.08), (0.24, -0.14), (0.46, -0.06)], [(-0.14, 0.10), (-0.34, 0.04), (-0.48, 0.12)]]


def notch(g, spots, c):
    """Broken corners: the pieces near them sink, dark splinters are seen instead."""
    for x, y, r in spots:
        g += rock((x, y, 0.36), (r, r, 0.30), shade(c, 0.50), SKIN, int(x * 100 + y * 37) & 255, 0.05, 0.16, 30, 12)
    return g


# ================================================================== BLOCKS
def grain(x, y, w, z, c, seed):
    """Lines of the grain and a knot on a plank."""
    r = np.random.default_rng(seed)
    g = Geo()
    for k in (-0.045, 0.040):
        a, b = x - w / 2 + float(r.uniform(0.03, 0.16)), x + w / 2 - float(r.uniform(0.03, 0.20))
        g += G.tube([(a, y + k, z), ((a + b) / 2, y + k + float(r.uniform(-0.012, 0.012)), z), (b, y + k, z)], [0.003, 0.0075, 0.003], 3, c, MATTE)
    return g


def wood(n):
    """Planks between two posts."""
    c = [rgb("b9783f"), rgb("a5672f"), rgb("c98c50"), rgb("ad6f38")]
    post, dk = rgb("8a5530"), rgb("4a2c1c")
    g = rbox((0, 0, -0.06), (0.92, 0.94, 0.80), 0.02, dk, MATTE)
    for i in range(4):
        y = -0.372 + i * 0.248
        q = shade(c[i], 0.90 if n > 1 else 1.0)
        if n == 3 and i == 1:
            g += rbox((-0.26, y, -0.03), (0.30, 0.225, 0.92), 0.022, q, MATTE).rot(rz=-9, pivot=(-0.42, y, 0)) + rbox((0.33, y, -0.03), (0.20, 0.225, 0.92), 0.022, q, MATTE).rot(rz=11, pivot=(0.44, y, 0))
            continue
        w = 0.60 if n == 3 and i == 3 else 0.98
        x = -(0.98 - w) / 2
        g += rbox((x, y, -0.03), (w, 0.228, 0.92), 0.022, q, MATTE) + grain(x, y, w - 0.34, 0.432, shade(q, 0.66), i * 7 + n)
    for s in (-1, 1):
        if n == 3 and s == 1:
            g += rbox((0.405, -0.20, 0.0), (0.165, 0.58, 1.0), 0.026, post, MATTE) + rbox((0.40, 0.34, 0.0), (0.155, 0.26, 0.98), 0.026, post, MATTE).rot(rz=-10, pivot=(0.40, 0.45, 0))
        else:
            g += rbox((s * 0.405, 0, 0), (0.165, 0.99, 1.0), 0.026, post, MATTE)
        for y in (-0.36, 0.0, 0.36):
            g += G.ellipsoid((s * 0.405, y, 0.502), (0.030, 0.030, 0.018), 6, 3, rgb("d8c8a8"), METAL)
    if n >= 2:
        g += cracks([[(-0.20, 0.44), (-0.12, 0.30), (-0.17, 0.18)], [(0.10, 0.24), (0.18, 0.10), (0.08, 0.0)], [(-0.12, -0.26), (0.02, -0.38), (-0.04, -0.48)]], 0.440)
    if n == 3:
        g += cracks([[(0.26, -0.27), (0.14, -0.40)]], 0.440)
    return g


def stone(n):
    """Hewn stones in dark mortar."""
    c = [rgb("b4bccc"), rgb("98a2b8"), rgb("c6ccd8"), rgb("a4a8b8"), rgb("8c96b0"), rgb("bcb8b8")]
    g = rbox((0, 0, -0.04), (0.97, 0.97, 0.90), 0.02, rgb("4c5268"), MATTE)
    cells = [(-0.275, 0.335, 0.43, 0.32), (0.220, 0.335, 0.54, 0.32), (-0.345, 0.005, 0.30, 0.32), (0.040, 0.005, 0.45, 0.32), (0.385, 0.005, 0.22, 0.32), (-0.215, -0.330, 0.56, 0.33), (0.285, -0.330, 0.42, 0.33)]
    for i, (x, y, w, h) in enumerate(cells):
        col = shade(c[i % 6], 0.92 if n > 1 else 1.0)
        k = 1.0
        if n == 3 and i in (1, 4):
            k = 0.80
        q = G.rbox((0, 0, 0 if k == 1 else -0.10), ((w - 0.016) * k, (h - 0.016) * k, 1.0 if k == 1 else 0.80), 0.045, col, MATTE)
        q.deform(lambda v: v + mnoise.noise_vector(V(v.x * 2.3 + i * 5, v.y * 2.3, v.z)) * 0.030)
        q.f = [(idx, shade(cc, 1.10) if q.fc(idx).y > h * 0.44 else cc, kk) for idx, cc, kk in q.f]
        # the faces that touch the next cell stay flat
        q.deform(lambda v: V(clamp(v.x + x, -0.497, 0.497), clamp(v.y + y, -0.497, 0.497), clamp(v.z, -0.5, 0.51)))
        g += q
    if n >= 2:
        g += cracks(CR1 if n == 2 else CR2, 0.512, rgb("262a3a"), 0.020)
    if n == 3:
        for x, y, q in ((0.30, 0.20, 0.17), (0.14, 0.16, 0.11), (0.42, 0.13, 0.10)):
            g += rock((x, y, 0.42), (q, q * 0.8, q), c[2], MATTE, int(q * 100), 0.06, 0.12, 30, 9)
    return g


def steel(n):
    c, lt, dk = rgb("7484ac"), rgb("b4c0dc"), rgb("3a4464")
    g = rbox((0, 0, -0.03), (0.98, 0.98, 0.92), 0.03, dk, METAL)
    for x, y in ((-1, 0), (1, 0), (0, 1), (0, -1)):  # four plates inside
        g += plate([(0, 0.03), (0.335, 0.365), (-0.335, 0.365)], 0.02, shade(c, 0.86 if x else 1.0), METAL, 0.10, (0, 0.25)).rot(rz=-90 * x if x else (0 if y > 0 else 180)).move(0, 0, 0.445)
    for s in (-1, 1):
        g += rbox((s * 0.435, 0, 0.0), (0.125, 0.99, 1.0), 0.030, lt, METAL) + rbox((0, s * 0.440, -0.004), (0.98, 0.120, 0.985), 0.030, lt, METAL)
        g += rbox((0, 0, 0.475), (1.02, 0.10, 0.045), 0.014, lt, METAL).rot(rz=s * 45)
        for q in (-1, 1):
            g += G.ellipsoid((s * 0.432, q * 0.432, 0.503), (0.040, 0.040, 0.026), 8, 4, GOLD, METAL)
    g += G.ellipsoid((0, 0, 0.50), (0.075, 0.075, 0.035), 10, 4, GOLD, METAL)
    if n >= 2:
        g += cracks([[(-0.30, 0.34), (-0.16, 0.14), (-0.22, 0.0)], [(0.12, -0.10), (0.26, -0.22), (0.20, -0.36)]], 0.505, rgb("141a2c"), 0.024)
        g += ball((0.22, 0.24, 0.47), (0.13, 0.11, 0.025), rgb("2e3854"), METAL, 10, 5)
    if n == 3:
        g += ball((-0.20, -0.22, 0.47), (0.17, 0.15, 0.03), rgb("141a2c"), MATTE, 9, 5) + cracks(CR2, 0.508, rgb("141a2c"), 0.024)
    return g


def ledge(kind):
    """The edge on top of a wall that has nothing above it; the origin is the middle of the cell under it."""
    g = Geo()
    if kind == "wood":
        for i in range(3):
            g += rbox((-0.335 + 0.335 * i, 0.515, 0.0), (0.325, 0.055, 1.13), 0.014, (rgb("c98c50"), rgb("b87c42"), rgb("d69c60"))[i], MATTE)
    elif kind == "stone":
        r = np.random.default_rng(4)
        for i, w in enumerate((0.36, 0.30, 0.34)):
            g += rbox(((-0.32, 0.01, 0.33)[i], 0.505, 0.0), (w - 0.012, 0.075, 1.12), 0.026, (rgb("c8cedc"), rgb("b2bacc"), rgb("d2d6e0"))[i], MATTE).rot(rz=float(r.uniform(-1.5, 1.5)), pivot=(0, 0.5, 0))
        for i in range(5):
            x = float(r.uniform(-0.46, 0.46))
            for q in range(3):
                g += leaflet((x + 0.03 * q, 0.50, 0.555), (0.5 * (q - 1), -0.9, 0.3), 0.085, 0.035, rgb("6ab84a"))
    elif kind == "steel":
        g += rbox((0, 0.510, 0.0), (1.0, 0.055, 1.12), 0.018, rgb("8e9cc0"), METAL) + merge(*[G.ellipsoid((x, 0.512, 0.562), (0.022, 0.022, 0.012), 6, 3, GOLD, METAL) for x in (-0.36, 0, 0.36)])
    else:
        g += rbox((0, 0.505, 0.0), (1.0, 0.07, 1.08), 0.030, rgb("ffb0d2"), SKIN)
    return one(g)


def pennant():
    """The cloth of the team on a wall."""
    g = G.tube([(-0.24, 0.32, 0.57), (0.24, 0.32, 0.57)], [0.020, 0.020], 5, rgb("6a4630"), MATTE) + merge(*[ball((q * 0.25, 0.32, 0.57), 0.034, GOLD, METAL, 7, 5) for q in (-1, 1)])
    pts = [(-0.19, 0.32), (0.19, 0.32), (0.19, -0.16), (0.0, -0.34), (-0.19, -0.16)]
    f = Geo()
    f.v = [V(x, y, 0.565 + 0.012 * math.sin(y * 14)) for x, y in pts]
    f.f = [((0, 4, 3, 2, 1), W_, TEAM)]
    f = front_(f)
    t = Geo()
    for (x0, y0), (x1, y1) in (((-0.165, 0.30), (-0.165, -0.14)), ((-0.165, -0.14), (0.0, -0.30)), ((0.0, -0.30), (0.165, -0.14)), ((0.165, -0.14), (0.165, 0.30))):
        t += G.tube([(x0, y0, 0.574), (x1, y1, 0.574)], [0.012, 0.012], 4, GOLD, METAL)
    return one(g + f + t + star5(0.105, 0.010, GOLD).move(0, 0.05, 0.582))


def front_(g):
    out = []
    for idx, c, k in g.f:
        n = (g.v[idx[1]] - g.v[idx[0]]).cross(g.v[idx[2]] - g.v[idx[0]])
        out.append((idx if n.z >= 0 else idx[::-1], c, k))
    g.f = out
    return g


def torch():
    """A light on a wall."""
    g = rbox((0, -0.05, 0.53), (0.11, 0.24, 0.06), 0.018, rgb("4a4658"), METAL) + G.tube([(0, -0.10, 0.55), (0, -0.02, 0.68)], [0.024, 0.024], 5, rgb("4a4658"), METAL) + lathe([(0.0, -0.05), (0.045, -0.05), (0.085, 0.05), (0.0, 0.05)], 9, rgb("4a4658"), METAL).move(0, 0.01, 0.69)
    return one(g + flame(rgb("ff8a1a"), rgb("fff07a"), 0.30, 0.085).move(0, 0.04, 0.69))


def rubber(n):
    c = [rgb("ff7ab0"), rgb("ff96c4")]
    g = Geo()
    for i in range(3):
        k = 1.0 if n < 3 or i != 2 else 0.82
        g += rbox((0, -0.33 + i * 0.33, 0), (0.98 * k, 0.33, 0.98), 0.11, c[i % 2] if n < 3 else shade(c[i % 2], 0.88), SKIN)
    for s in (-1, 1):
        g += ball((s * 0.30, 0.42, 0.40), (0.055, 0.03, 0.03), W_, SKIN, 8, 5)
    if n >= 2:
        g += cracks([[(-0.30, 0.10), (-0.18, 0.02), (-0.26, -0.10)], [(0.20, 0.20), (0.30, 0.06)]], 0.496, rgb("8a2a5a"), 0.020)
        g += rbox((0.16, -0.16, 0.496), (0.26, 0.11, 0.02), 0.01, rgb("ffe0b0"), SKIN).rot(rz=24, pivot=(0.16, -0.16, 0)) + rbox((0.16, -0.16, 0.50), (0.26, 0.11, 0.02), 0.01, rgb("ffe0b0"), SKIN).rot(rz=-50, pivot=(0.16, -0.16, 0))
    if n == 3:
        g += cracks([[(-0.05, 0.45), (0.05, 0.30), (-0.05, 0.18)], [(-0.44, -0.30), (-0.20, -0.34), (-0.10, -0.46)]], 0.498, rgb("8a2a5a"), 0.022)
    return g


# =================================================================== GEARS
def heart():
    b = lathe([(0.0, -0.50), (0.46, -0.50), (0.48, -0.44), (0.40, -0.34), (0.30, -0.30), (0.0, -0.29)], 18, rgb("8a94b4"), SKIN, 1.0, 0.9) + torus((0, -0.36, 0), 0.38, 0.045, 22, 6, GOLD, METAL, 1.0, 0.9)
    for i in range(4):
        a = i * math.pi / 2 + 0.78
        b += tube([(math.sin(a) * 0.36, -0.36, math.cos(a) * 0.32), (math.sin(a) * 0.47, -0.12, math.cos(a) * 0.42), (math.sin(a) * 0.36, 0.12, math.cos(a) * 0.32)], [0.055, 0.045, 0.014], 8, GOLD, METAL)
    c = loft([ring(0, -0.30, 0, 0.0, 0.0, 6), ring(0, -0.05, 0, 0.27, 0.24, 6), ring(0, 0.16, 0, 0.255, 0.225, 6), ring(0, 0.52, 0, 0.0, 0.0, 6)], rgb("59e6ff"), GLOW)
    c += loft([ring(0.02, -0.18, 0.05, 0.0, 0.0, 6), ring(0.02, 0.0, 0.10, 0.145, 0.135, 6), ring(0.02, 0.14, 0.10, 0.135, 0.13, 6), ring(0.02, 0.36, 0.05, 0.0, 0.0, 6)], rgb("d8fbff"), GLOW)
    for a, l in ((40, 0.22), (150, 0.18), (265, 0.20)):
        c += crystal(rgb("8af0ff"), 0.055, l, GLOW).move(math.sin(math.radians(a)) * 0.36, 0.16, math.cos(math.radians(a)) * 0.30)
    return [(b, 0, (0, 0, 0)), (c, 5, (0, 0.05, 0))]


def crate_base(c=rgb("9a6a42")):
    return rbox((0, -0.40, 0), (0.94, 0.20, 0.88), 0.04, c, SKIN) + merge(*[rbox((s * 0.38, -0.40, 0.0), (0.10, 0.215, 0.90), 0.02, shade(c, 0.72), SKIN) for s in (-1, 1)])


def medbay():
    g = crate_base(rgb("d8e0f0"))
    g += rbox((0, -0.02, -0.05), (0.76, 0.58, 0.66), 0.09, W_, SKIN) + rbox((0, 0.30, -0.05), (0.84, 0.10, 0.74), 0.04, R_, SKIN)
    g += rbox((0, -0.02, 0.295), (0.36, 0.125, 0.03), 0.012, R_, SKIN) + rbox((0, -0.02, 0.295), (0.125, 0.36, 0.03), 0.012, R_, SKIN)
    g += ball((0, 0.42, -0.05), (0.10, 0.09, 0.10), rgb("7dff9a"), GLOW, 14, 8) + torus((0, 0.36, -0.05), 0.11, 0.022, 16, 5, STEEL, METAL)
    return [(g, 0, (0, 0, 0))]


def turret():
    g = lathe([(0.0, -0.50), (0.44, -0.50), (0.46, -0.44), (0.40, -0.34), (0.30, -0.30), (0.26, -0.10), (0.0, -0.08)], 18, rgb("6a5a48"), SKIN) + torus((0, -0.33, 0), 0.36, 0.045, 20, 6, GOLD, METAL)
    for s in (-1, 1):
        g += rbox((0, 0.0, s * 0.235), (0.30, 0.30, 0.07), 0.03, rgb("8a5a38"), SKIN) + ball((0, 0.07, s * 0.28), (0.055, 0.055, 0.03), GOLD, METAL, 10, 6)
    b = lathe([(0.0, -0.30), (0.12, -0.29), (0.185, -0.20), (0.19, -0.02), (0.155, 0.14), (0.145, 0.38), (0.19, 0.40), (0.19, 0.49), (0.12, 0.50), (0.11, 0.30), (0.0, 0.30)], 18, rgb("48506c"), METAL)
    b += torus((0, -0.02, 0), 0.19, 0.026, 18, 5, GOLD, METAL) + torus((0, 0.24, 0), 0.152, 0.022, 18, 5, GOLD, METAL) + ball((0, -0.33, 0), 0.055, GOLD, METAL, 9, 6)
    return [(g, 0, (0, 0, 0)), (b.rot(rz=-48).move(0, 0.08, 0), 2, (0, 0.08, 0))]


def workshop():
    g = crate_base()
    g += lathe([(0.0, -0.30), (0.17, -0.30), (0.15, -0.20), (0.10, -0.10), (0.0, -0.10)], 12, rgb("5a6480"), METAL) + rbox((0.04, -0.02, 0), (0.52, 0.17, 0.24), 0.035, rgb("6c7898"), METAL) + cone((0.28, -0.01, 0), (0.48, 0.03, 0), 0.075, 9, rgb("6c7898"), METAL)
    h = hammer(0.50, STEEL, WOOD, 0.52, GOLD).rot(rz=62).move(-0.02, 0.20, 0.10)
    w = Geo()
    for a in range(0, 360, 45):
        w += rbox((0, 0.235, 0), (0.105, 0.11, 0.10), 0.022, Y_, METAL).rot(rz=a)
    w += torus((0, 0, 0), 0.165, 0.058, 20, 7, Y_, METAL).rot(rx=90) + ball((0, 0, 0), (0.06, 0.06, 0.05), rgb("c8303a"), SKIN, 10, 6)
    return [(g + h, 0, (0, 0, 0)), (w.move(-0.18, 0.18, -0.22), 3, (-0.18, 0.18, -0.22))]


def dome():
    g = lathe([(0.0, -0.50), (0.45, -0.50), (0.47, -0.42), (0.38, -0.32), (0.24, -0.28), (0.18, 0.02), (0.0, 0.03)], 20, rgb("5a4ab0"), SKIN) + torus((0, -0.40, 0), 0.44, 0.040, 24, 6, GOLD, METAL)
    for i in range(4):
        g += torus((0, -0.22 + i * 0.075, 0), 0.215 - i * 0.012, 0.030, 18, 6, rgb("e08a4a"), METAL)
    o = ball((0, 0.24, 0), 0.20, rgb("7ad8ff"), GLOW, 18, 11) + torus((0, 0.24, 0), 0.29, 0.024, 26, 5, GOLD, METAL).rot(rx=20, rz=14, pivot=(0, 0.24, 0)) + torus((0, 0.24, 0), 0.29, 0.024, 26, 5, GOLD, METAL).rot(rx=86, pivot=(0, 0.24, 0))
    return [(g, 0, (0, 0, 0)), (o, 5, (0, 0.24, 0))]


def banner():
    g = crate_base(rgb("8a94b4")) + lathe([(0.0, -0.30), (0.14, -0.30), (0.09, -0.20), (0.0, -0.20)], 12, GOLD, METAL) + tube([(0, -0.25, 0), (0, 0.98, 0)], 0.036, 8, WOOD, SKIN) + ball((0, 1.02, 0), 0.075, GOLD, METAL, 12, 8)
    xs = np.linspace(0, 0.86, 8)
    top = [V(-x, 0.92 - 0.02 * i, 0.055 * math.sin(i * 1.1)) for i, x in enumerate(xs)]
    bot = [V(-x, 0.34 + (0.10 if i == 7 else 0.0) + (0.0 if i % 2 else 0.02), 0.055 * math.sin(i * 1.1 + 0.3)) for i, x in enumerate(xs)]
    f = Geo()
    for z, fl in ((0.012, False), (-0.012, True)):
        f += loft([[p + V(0, 0, z) for p in bot], [p + V(0, 0, z) for p in top]], W_, TEAM, closed=False, flip=fl)
    f += star5(0.13, 0.02, GOLD).move(-0.40, 0.63, 0.06)
    return [(g, 0, (0, 0, 0)), (f, 6, (0, 0.63, 0))]


def keg(r=0.20, h=0.50, c=rgb("e8432f")):
    g = lathe([(0.0, -h / 2), (r * 0.82, -h / 2), (r, -h * 0.16), (r, h * 0.16), (r * 0.82, h / 2), (0.0, h / 2)], 16, c, SKIN)
    for y in (-h * 0.30, h * 0.30):
        g += torus((0, y, 0), r * 0.945, r * 0.10, 18, 5, rgb("3a3a48"), METAL)
    return g


def powder():
    g = keg(0.215, 0.56).move(-0.235, -0.21, 0.08) + keg(0.215, 0.56).move(0.235, -0.21, 0.08) + keg(0.215, 0.56).move(0, -0.21, -0.26) + keg(0.215, 0.56).rot(rz=90).move(0, 0.265, 0.02)
    for x in (-0.235, 0.235):
        g += star5(0.12, 0.010, Y_, SKIN, 0.55, 8).move(x, -0.21, 0.300)
    g += tube([(0.28, 0.30, 0.02), (0.36, 0.38, 0.05), (0.42, 0.34, 0.08)], 0.018, 5, rgb("f0e0b0"), SKIN) + ball((0.43, 0.33, 0.085), 0.038, rgb("ffb02a"), GLOW, 8, 5)
    return [(g, 0, (0, 0, 0))]


def magnet():
    g = crate_base(rgb("5a5fa8")) + rbox((0, -0.24, 0), (0.30, 0.16, 0.34), 0.05, rgb("4a5470"), METAL)
    m = tube([(-0.25, 0.34, 0), (-0.25, 0.12, 0), (-0.17, -0.06, 0), (0, -0.12, 0), (0.17, -0.06, 0), (0.25, 0.12, 0), (0.25, 0.34, 0)], 0.105, 12, R_, SKIN, up=(0, 0, 1))
    for s in (-1, 1):
        m += tube([(s * 0.25, 0.32, 0), (s * 0.25, 0.47, 0)], 0.108, 12, W_, METAL)
    z = tube([(-0.20 + 0.40 * i / 5, 0.50 + (0.05 if i % 2 else -0.03), 0) for i in range(6)], 0.018, 5, CY_, GLOW, sharp=True)
    return [(g + m, 0, (0, 0, 0)), (z, 5, (0, 0.5, 0))]


# ================================================================== SHELLS (fly along +X)
def one(g):
    return [(g, 0, (0, 0, 0))]


def s_bomb():
    g = ball((0, 0, 0), 0.27, rgb("34344a"), SKIN, 18, 12) + lathe([(0.075, 0.25), (0.09, 0.26), (0.09, 0.33), (0.0, 0.33)], 12, rgb("7a7f96"), METAL) + tube([(0, 0.32, 0), (-0.03, 0.42, 0), (-0.12, 0.47, 0)], 0.022, 6, rgb("e8d8b0"), SKIN) + ball((-0.14, 0.48, 0), 0.055, rgb("ffb02a"), GLOW, 9, 6)
    return one(g + ball((0.08, 0.11, 0.20), (0.055, 0.042, 0.03), W_, SKIN, 8, 5))


def s_needle():
    return one(tube([(-0.34, 0, 0), (0.0, 0, 0), (0.40, 0, 0)], [0.05, 0.062, 0.004], 8, rgb("6a452c"), SKIN, sharp=True) + torus((0, 0, 0), 0.055, 0.02, 10, 5, rgb("ffdcb0"), SKIN).rot(rz=90).move(-0.28, 0, 0))


def s_dart():
    g = tube([(-0.42, 0, 0), (0.26, 0, 0)], 0.030, 7, WOOD, SKIN) + cone((0.22, 0, 0), (0.50, 0, 0), 0.075, 8, STEEL, METAL)
    for a in (0, 120, 240):
        g += plate([(0, 0), (-0.05, 0.13), (-0.22, 0.15), (-0.18, 0)], 0.012, rgb("ff5a5a"), SKIN).rot(rx=a).move(-0.22, 0, 0)
    return one(g)


def s_drill():
    g = Geo()
    for i in range(4):
        g += lathe([(0.0, 0.0), (0.195 - i * 0.045, 0.0), (0.150 - i * 0.045, 0.14), (0.0, 0.14)], 14, STEEL if i % 2 == 0 else rgb("8a96b4"), METAL).move(0, i * 0.125, 0)
    g += cone((0, 0.48, 0), (0, 0.66, 0), 0.055, 8, STEEL, METAL) + lathe([(0.0, -0.16), (0.16, -0.16), (0.21, -0.10), (0.21, 0.0), (0.0, 0.0)], 16, Y_, METAL) + ball((0, -0.17, 0), (0.09, 0.05, 0.09), rgb("ff5a3a"), GLOW, 10, 6)
    return one(g.rot(rz=-90).move(-0.18, 0, 0))


def s_egg():
    g = ellipsoid((0, 0, 0), (0.25, 0.20, 0.20), 18, 11, rgb("fff0d0"), SKIN)
    return one(g + merge(*[ball((0.25 * math.cos(a) * 0.86, 0.20 * math.sin(a) * 0.86, 0.095), 0.036, rgb("ff8a5a"), SKIN, 8, 5) for a in (0.4, 1.9, 3.3, 4.8)]))


def s_chick():
    y = rgb("ffd83a")
    g = ball((0, 0, 0), 0.20, y, SKIN, 16, 10) + ball((0.10, 0.15, 0), 0.145, y, SKIN, 14, 9) + cone((0.22, 0.14, 0), (0.33, 0.13, 0), 0.048, 7, rgb("ff8a1a"), SKIN)
    for s in (-1, 1):
        g += ball((0.19, 0.20, s * 0.075), 0.028, INK, SKIN, 8, 5) + ball((-0.04, 0.03, s * 0.18), (0.12, 0.06, 0.04), rgb("ffb82a"), SKIN, 9, 5).rot(rz=30, pivot=(0, 0, 0))
    return one(g)


def s_bubble():
    return one(ball((0, 0, 0), 0.25, rgb("8af0ff"), GLASS, 20, 13) + ball((0, 0, 0), 0.13, rgb("34344a"), SKIN, 14, 9) + ball((0.08, 0.12, 0.17), 0.036, W_, GLOW, 8, 5))


def s_bottle():
    g = lathe([(0.0, -0.22), (0.12, -0.22), (0.14, -0.18), (0.14, 0.04), (0.06, 0.13), (0.055, 0.22), (0.075, 0.23), (0.0, 0.24)], 14, rgb("6ae08a"), GLASS) + tube([(0, 0.22, 0), (0.01, 0.30, 0)], 0.045, 7, rgb("f0e0c0"), SKIN) + flame(rgb("ff7a1a"), rgb("fff07a"), 0.34, 0.12).move(0, 0.27, 0)
    return one(g)


def s_barrel():
    g = lathe([(0.0, -0.28), (0.20, -0.28), (0.265, -0.10), (0.275, 0.0), (0.265, 0.10), (0.20, 0.28), (0.0, 0.28)], 18, rgb("b8743c"), SKIN)
    for y in (-0.19, 0.0, 0.19):
        g += torus((0, y, 0), 0.262 - abs(y) * 0.16, 0.026, 20, 5, rgb("5a6480"), METAL)
    return one(g.rot(rx=90) + star5(0.13, 0.014, Y_, SKIN, 0.55, 8).move(0, 0, 0.285))


def s_snow():
    g = ball((0, 0, 0), 0.23, rgb("e8f8ff"), SKIN, 16, 10)
    for a in (0, 60, 120):
        g += crystal(rgb("8fe8ff"), 0.055, 0.66).rot(rz=a)
    return one(g + crystal(rgb("8fe8ff"), 0.055, 0.60).rot(rx=90))


def s_icicle():
    return one(crystal(rgb("a8f0ff"), 0.11, 0.70).rot(rz=-90) + crystal(rgb("d8fbff"), 0.06, 0.34).rot(rz=-60).move(-0.10, 0.07, 0.03))


def s_log():
    g = tube([(-0.42, 0, 0), (0.42, 0, 0)], 0.15, 14, rgb("9a6238"), SKIN)
    for s in (-1, 1):
        g += lathe([(0.0, 0.0), (0.14, 0.0), (0.11, 0.012), (0.0, 0.014)], 14, rgb("f0cc90"), SKIN).rot(rz=-s * 90).move(s * 0.505, 0, 0) + torus((0, 0, 0), 0.075, 0.010, 12, 4, rgb("b88a54"), SKIN).rot(rz=90).move(s * 0.518, 0, 0)
    return one(g + tube([(0.10, 0.11, 0.04), (0.17, 0.26, 0.08)], [0.05, 0.04], 7, rgb("9a6238"), SKIN))


def s_sticky():
    b = ball((0, 0, 0), 0.20, rgb("8a3ad8"), SKIN, 18, 11)
    for i in range(12):
        y = 1 - 2 * (i + 0.5) / 12
        a = i * 2.4
        k = math.sqrt(1 - y * y)
        b += cone((math.sin(a) * k * 0.17, y * 0.17, math.cos(a) * k * 0.17), (math.sin(a) * k * 0.31, y * 0.31, math.cos(a) * k * 0.31), 0.045, 6, rgb("c89aff"), SKIN)
    return one(b + ball((0, 0, 0.19), (0.065, 0.065, 0.035), rgb("ff4a5a"), GLOW, 10, 6))


def s_spark():
    g = ball((0, 0, 0), 0.17, rgb("fff6a0"), GLOW, 14, 9)
    for i in range(6):
        a = i * 60
        g += plate([(0.05, 0.0), (0.0, 0.12), (0.07, 0.13), (-0.02, 0.36), (0.0, 0.20), (-0.07, 0.19), (-0.05, 0.0)], 0.03, rgb("ffe02a"), GLOW, 0.0, (0, 0.12)).rot(rz=a).move(math.sin(-math.radians(a)) * 0.08, math.cos(math.radians(a)) * 0.08, 0)
    return one(g)


def s_rocket():
    g = lathe([(0.0, -0.30), (0.12, -0.30), (0.145, -0.16), (0.145, 0.12), (0.10, 0.28), (0.0, 0.42)], 16, rgb("f0f4ff"), SKIN)
    g.f = [(i, rgb("ff4a5e") if g.fc(i).y > 0.12 else c, k) for i, c, k in g.f]
    for a in range(0, 360, 90):
        g += plate([(0.12, -0.05), (0.27, -0.22), (0.27, -0.36), (0.12, -0.28)], 0.018, rgb("ff4a5e"), SKIN).rot(ry=a)
    g += torus((0, -0.02, 0), 0.147, 0.022, 18, 5, GOLD, METAL) + ball((0, 0.06, 0.135), (0.055, 0.055, 0.03), rgb("6ad8ff"), GLASS, 10, 6) + flame(rgb("ff7a1a"), rgb("fff07a"), 0.36, 0.11).rot(rz=180).move(0, -0.28, 0)
    return one(g.rot(rz=-90))


def s_shell():
    g = ellipsoid((0, -0.04, 0), (0.30, 0.20, 0.30), 22, 9, rgb("2f8a5a"), SKIN, -10, 90) + ellipsoid((0, -0.04, 0), (0.28, 0.09, 0.28), 20, 6, rgb("fff0c0"), SKIN, -90, 0) + torus((0, -0.05, 0), 0.30, 0.045, 24, 6, rgb("fff0c0"), SKIN)
    for a, r, k in [(0, 0, 0.115)] + [(i * 60, 0.185, 0.085) for i in range(6)]:
        x, z = math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r
        y = -0.04 + 0.20 * math.sqrt(max(0, 1 - (r / 0.30) ** 2))
        g += aim(plate([(k * math.sin(i * math.pi / 3), k * math.cos(i * math.pi / 3)) for i in range(6)], 0.016, rgb("56c07a"), SKIN, 0.22), (x, y, z), (x * 2.2, 0.20, z * 2.2), (0, 0, 1))
    return one(g)


def s_wave():
    g = Geo()
    for i, r in enumerate((0.16, 0.27, 0.38)):
        g += torus((0, 0, 0), r, 0.030, 22, 6, (rgb("f0d8ff"), rgb("d09aff"), rgb("a860ff"))[i], GLOW, arc=(-62, 62)).rot(ry=90).rot(rx=90).move(0.05 * i - 0.10, 0, 0)
    return one(g)


def s_flare():
    return one(keg(0.10, 0.40, R_).rot(rz=-90) + flame(rgb("ff4a6a"), rgb("ffe0e0"), 0.42, 0.14).rot(rz=90).move(-0.18, 0, 0) + ball((0.24, 0, 0), 0.08, rgb("ffd0d8"), GLOW, 10, 7))


def s_void():
    g = ball((0, 0, 0), 0.21, rgb("1c0a3a"), SKIN, 18, 12)
    for a in (0, 60, 120):
        g += torus((0, 0, 0), 0.30, 0.018, 26, 5, (rgb("ff7af0"), rgb("a86aff"), rgb("6ad8ff"))[a // 60], GLOW).rot(rx=70, rz=a)
    return one(g)


def s_meteor():
    g = rock((0, 0, 0), (0.46, 0.44, 0.44), rgb("5a3a3a"), SKIN, 7, 0.06, 0.09, 20, 22)
    for i in range(5):
        a = i * 72
        g += ball((0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a)), 0.13), (0.06, 0.05, 0.04), rgb("ffb02a"), GLOW, 9, 5)
    return one(g + flame(rgb("ff5a1a"), rgb("ffe05a"), 0.66, 0.25).rot(rz=90).move(-0.10, 0, 0))


def s_shot():
    return one(ball((0, 0, 0), 0.20, rgb("3a3f56"), METAL, 16, 10) + ball((0.06, 0.09, 0.14), (0.045, 0.034, 0.024), W_, SKIN, 7, 5))


def s_ember():
    return one(flame(rgb("ff6a1a"), rgb("fff07a"), 0.44, 0.17).move(0, -0.18, 0))


# =============================================================== IN THE SKY
def glyph(s):
    """x2 and x3 of thick tubes."""
    g = tube([(-0.36, 0.13, 0), (-0.12, -0.17, 0)], 0.055, 8, W_, SKIN) + tube([(-0.12, 0.13, 0), (-0.36, -0.17, 0)], 0.055, 8, W_, SKIN)
    if s == "2":
        p = [(0.04, 0.16, 0), (0.12, 0.28, 0), (0.28, 0.27, 0), (0.31, 0.13, 0), (0.18, -0.06, 0), (0.05, -0.24, 0), (0.34, -0.24, 0)]
    else:
        p = [(0.05, 0.22, 0), (0.18, 0.30, 0), (0.31, 0.20, 0), (0.25, 0.05, 0), (0.17, 0.03, 0), (0.28, -0.01, 0), (0.33, -0.14, 0), (0.20, -0.26, 0), (0.05, -0.18, 0)]
    return g + tube(p, 0.060, 8, W_, SKIN)


def hoop(kind):
    """A ring that shells fly through; paint1 is its colour. Seen from the side as a circle."""
    g = Geo()
    for i in range(8):
        g += torus((0, 0, 0), 0.92, 0.095, 40, 8, W_, TEAM, arc=(i * 45 + 5, i * 45 + 40)).rot(rx=90)
        g += rbox((0, 0.92, 0), (0.15, 0.25, 0.25), 0.045, GOLD, METAL).rot(rz=i * 45)
    if kind in ("2", "3"):
        s = glyph(kind)
    elif kind == "fire":
        s = flame(rgb("ff7a1a"), rgb("fff07a"), 0.80, 0.26).move(0, -0.36, 0)
    elif kind == "giant":
        s = plate([(0, 0.42), (0.34, 0.06), (0.15, 0.06), (0.15, -0.34), (-0.15, -0.34), (-0.15, 0.06), (-0.34, 0.06)], 0.07, W_, SKIN, 0.10, (0, 0.02))
    else:
        s = merge(*[plate([(-0.12, 0.28), (0.02, 0.28), (0.22, 0.0), (0.02, -0.28), (-0.12, -0.28), (0.08, 0.0)], 0.06, W_, SKIN, 0.0, (0.06, 0)).move(x, 0, 0) for x in (-0.24, 0.08)])
    return [(g, 0, (0, 0, 0)), (s, 5, (0, 0, 0))]


def gift(kind):
    """A present under a balloon."""
    c = {"heal": rgb("ff6a8a"), "rage": rgb("ffb02a"), "coins": rgb("ffd84a"), "fix": rgb("5ab0ff")}[kind]
    b = lathe(spline([(0.0, -0.10), (0.10, -0.06), (0.30, 0.16), (0.42, 0.46), (0.36, 0.78), (0.18, 0.95), (0.0, 0.99)], 2), 20, c, SKIN)
    b.f = [(i, mix(c, W_, 0.62) if int((math.atan2(b.fc(i).x, b.fc(i).z) + 6.3) / 0.785) % 2 else q, k) for i, q, k in b.f]
    g = Geo()
    for s in (-1, 1):
        g += tube([(s * 0.10, -0.06, 0), (s * 0.19, -0.42, 0)], 0.014, 4, rgb("f0e0b0"), SKIN)
    g += rbox((0, -0.62, 0), (0.46, 0.42, 0.42), 0.05, rgb("c98a4e"), SKIN) + rbox((0, -0.62, 0), (0.11, 0.44, 0.44), 0.02, c, SKIN) + rbox((0, -0.62, 0), (0.48, 0.11, 0.44), 0.02, c, SKIN)
    if kind == "heal":
        i = rbox((0, 0, 0), (0.24, 0.08, 0.05), 0.016, R_, SKIN) + rbox((0, 0, 0), (0.08, 0.24, 0.05), 0.016, R_, SKIN)
    elif kind == "rage":
        i = plate([(0.04, 0.16), (-0.10, -0.02), (-0.01, -0.02), (-0.04, -0.16), (0.10, 0.03), (0.01, 0.03), (0.09, 0.16)], 0.025, rgb("ff5a1a"), GLOW, 0.0, (0, 0.0))
    elif kind == "coins":
        i = coin_(0.13)
    else:
        i = torus((0, 0, 0), 0.075, 0.034, 16, 6, STEEL, METAL, arc=(-140, 140)).rot(rx=90, rz=180) + rbox((0, -0.13, 0), (0.05, 0.16, 0.05), 0.014, STEEL, METAL)
    return [(b + g + i.move(0, 0.48, 0.42), 0, (0, 0, 0))]


def boulder():
    g = rock((0, 0, 0), (1.7, 1.5, 1.4), rgb("8d93ac"), SKIN, 21, 0.05, 0.10, 6, 34) + rock((0.40, -0.62, 0.1), (0.8, 0.7, 0.7), rgb("7a8098"), SKIN, 22, 0.05, 0.10, 6, 20)
    m = fuse(ball((0, 0.62, 0), (0.72, 0.18, 0.60), GR_, SKIN, 20, 8) + merge(*[tube([(math.sin(a) * 0.60, 0.62, math.cos(a) * 0.50), (math.sin(a) * 0.72, 0.32, math.cos(a) * 0.60)], [0.14, 0.05], 8, GR_, SKIN) for a in np.linspace(0, 5.6, 8)]), 320, 0.045, 2, 1, tint=lambda v, n, c: mix(rgb("3f8a34"), rgb("9be05a"), smooth(-0.2, 0.9, n.y)))
    return one(g + m)


def fan():
    """A propeller that blows upwards."""
    g = lathe([(0.0, -0.30), (0.70, -0.30), (0.95, -0.16), (0.98, 0.0), (0.88, 0.02), (0.80, -0.10), (0.0, -0.12)], 28, rgb("5a6a9a"), METAL) + torus((0, 0.0, 0), 0.94, 0.055, 32, 6, GOLD, METAL) + ball((0, -0.36, 0), (0.30, 0.16, 0.30), rgb("4a5470"), METAL, 14, 8)
    b = ball((0, 0.02, 0), (0.15, 0.11, 0.15), GOLD, METAL, 12, 7)
    for i in range(4):
        b += ellipsoid((0.44, 0.0, 0), (0.38, 0.028, 0.15), 14, 6, rgb("ff6a5a"), SKIN).rot(rx=20).rot(ry=i * 90)
    return [(g, 0, (0, 0, 0)), (b, 3, (0, 0, 0))]


def storm():
    g = Geo()
    r = np.random.default_rng(5)
    for i in range(16):
        a = i * 2.4
        k = math.sqrt((i + 0.5) / 16)
        g += ball((math.sin(a) * k * 1.25, 0.10 + 0.32 * (1 - k) + float(r.uniform(-0.08, 0.08)), math.cos(a) * k * 0.6), float(r.uniform(0.42, 0.62)) * (1.15 - 0.4 * k), rgb("8a90c0"), SKIN, 14, 9)
    c = fuse(g, 900, 0.070, 2, 0, tint=lambda v, n, q: mix(rgb("3a3e70"), rgb("9aa0d0"), smooth(-0.7, 0.8, n.y)))
    for x, y in ((-0.45, -0.42), (0.35, -0.50)):
        c += plate([(0.05, 0.24), (-0.12, -0.02), (-0.01, -0.02), (-0.06, -0.26), (0.13, 0.05), (0.02, 0.05), (0.11, 0.24)], 0.03, rgb("ffe95a"), GLOW, 0.0, (0, 0.0)).move(x, y, 0.2)
    return one(c)


def portal():
    g = Geo()
    for i in range(6):
        g += torus((0, 0, 0), 0.82, 0.10, 36, 7, rgb("6a5ab8"), METAL, arc=(i * 60 + 6, i * 60 + 46)).rot(rx=90) + rbox((0, 0.82, 0), (0.22, 0.24, 0.26), 0.05, W_, TGLOW).rot(rz=i * 60 - 4)
    s = Geo()
    for k in range(3):
        P = [(math.cos(t + k * 2.094) * (0.08 + 0.20 * t), math.sin(t + k * 2.094) * (0.08 + 0.20 * t), 0) for t in np.linspace(0, 3.2, 12)]
        s += tube(P, [0.02 + 0.05 * math.sin(math.pi * i / 11) for i in range(12)], 7, W_, TGLOW, sharp=True)
    return [(g, 0, (0, 0, 0)), (s, 3, (0, 0, 0))]


def bird():
    b = ellipsoid((0, 0, 0), (0.30, 0.13, 0.13), 14, 8, W_, SKIN) + ball((0.27, 0.07, 0), 0.10, W_, SKIN, 12, 7) + cone((0.35, 0.06, 0), (0.48, 0.04, 0), 0.036, 6, rgb("ffa82a"), SKIN) + plate([(-0.25, 0.02), (-0.50, 0.08), (-0.50, -0.06)], 0.02, rgb("d8e0f0"), SKIN)
    for s in (-1, 1):
        b += ball((0.31, 0.10, s * 0.075), 0.018, INK, SKIN, 6, 4)
    wings = []
    for s, p in ((-1, 3), (1, 4)):
        w = Geo()
        for i in range(5):
            w += ellipsoid((0.06 - 0.07 * i, 0.0, s * (0.20 + 0.11 * i)), (0.13 - 0.014 * i, 0.020, 0.16), 9, 5, W_ if i < 3 else rgb("5a6480"), SKIN)
        wings.append((w, p, (0, 0.05, s * 0.06)))
    return [(b, 0, (0, 0, 0))] + wings


def inner(kind=1):
    """The wall behind a room of the shelter: planks in the shade of the ceiling, some with a window or a shelf."""
    g = Geo()
    for i in range(4):
        g += rbox((-0.375 + i * 0.25, 0, -0.52), (0.238, 1.0, 0.05), 0.012, (rgb("8a5c40"), rgb("7a4e36"), rgb("946646"), rgb("80543a"))[i], MATTE)
    g += rbox((0, 0, -0.555), (1.0, 1.0, 0.03), 0.004, rgb("2e1c18"), MATTE)
    if kind == 2:  # a window
        fr = rgb("b98a58")
        g += rbox((0, 0.06, -0.488), (0.44, 0.46, 0.02), 0.004, rgb("aee4ff"), GLOW)
        for q in (-1, 1):
            g += rbox((q * 0.235, 0.06, -0.47), (0.06, 0.56, 0.06), 0.012, fr, MATTE) + rbox((0, 0.06 + q * 0.25, -0.47), (0.56, 0.06, 0.07), 0.012, fr, MATTE)
        g += rbox((0, 0.06, -0.475), (0.028, 0.46, 0.03), 0.006, fr, MATTE) + rbox((0, 0.06, -0.475), (0.44, 0.028, 0.03), 0.006, fr, MATTE)
    elif kind == 3:  # a shelf with jars
        g += rbox((0, 0.02, -0.40), (0.74, 0.045, 0.20), 0.010, rgb("b98a58"), MATTE)
        for x, h, c in ((-0.25, 0.17, rgb("e8604a")), (-0.06, 0.12, rgb("5ac0a0")), (0.11, 0.20, rgb("f0c04a")), (0.27, 0.13, rgb("6a8ae0"))):
            g += lathe([(0.0, 0.0), (0.060, 0.0), (0.066, h * 0.6), (0.036, h * 0.85), (0.040, h), (0.0, h)], 8, c, SKIN).move(x, 0.043, -0.40)

    def dusk(p, c):  # the ceiling keeps the light out
        return shade(c, lerp(0.86, 0.46, smooth(-0.35, 0.50, p.y)))
    g.f = [(i, [dusk(g.v[j], c) for j in i] if k == MATTE else c, k) for i, c, k in g.f]
    return one(g)


def airship(c1, c2):
    b = ellipsoid((0, 0, 0), (0.62, 1.55, 0.62), 24, 14, c1, SKIN)  # its bands go round the long side
    b.f = [(i, c2 if int(math.degrees(math.asin(clamp(b.fc(i).y / 1.55, -1, 1))) + 90) // 26 % 2 else q, k) for i, q, k in b.f]
    b.rot(rz=-90).move(0, 0.75, 0)
    for a in (0, 90, 180, 270):
        b += plate([(-1.15, 0.30), (-1.75, 0.62), (-1.75, 0.10), (-1.35, 0.0)], 0.03, rgb("ffd23a"), SKIN).rot(rx=a, pivot=(0, 0, 0)).move(0, 0.75, 0)
    h = fuse(ellipsoid((0, -0.22, 0), (0.80, 0.30, 0.28), 20, 10, rgb("a8683a"), SKIN) + rbox((0, -0.12, 0), (1.30, 0.14, 0.44), 0.05, rgb("a8683a"), SKIN), 300, 0.05, 1)
    for x in (-0.5, 0, 0.5):
        h += tube([(x, -0.05, 0.18), (x * 0.9, 0.36, 0.30)], 0.014, 4, rgb("f0e0b0"), SKIN) + ball((x, -0.18, 0.27), (0.07, 0.07, 0.03), rgb("ffe9a0"), GLOW, 9, 5)
    return one(b + h)


# ================================================================== CHESTS and other things of the menu
def coin_(r=0.27):
    g = lathe([(0.0, -0.18 * r), (0.88 * r, -0.18 * r), (r, -0.08 * r), (r, 0.08 * r), (0.88 * r, 0.18 * r), (0.76 * r, 0.18 * r), (0.72 * r, 0.10 * r), (0.0, 0.10 * r)], 24, rgb("ffc52a"), METAL)
    return (g + star5(0.52 * r, 0.10 * r, rgb("fff0a0"), METAL).rot(rx=-90).move(0, 0.14 * r, 0)).rot(rx=90)


def chest(kind):
    """Part 2 is the lid, the hinge at the back."""
    body, trim, gem = ((rgb("b8743c"), rgb("9aa4bc"), GR_), (rgb("5f86d8"), rgb("e4eaf8"), CY_), (rgb("e84a5a"), GOLD, rgb("ffe04a")), (rgb("7a3fd8"), GOLD, rgb("ff5ae0")))[kind - 1]
    w, d, h = 1.0, 0.70, 0.62
    g = rbox((0, h / 2, 0), (w * 1.92, h, d * 1.92), 0.08, body, SKIN)
    if kind == 1:
        g += merge(*[rbox((0, 0.10 + i * 0.15, 0), (w * 1.95, 0.012, d * 1.95), 0.004, shade(body, 0.6), SKIN) for i in range(4)])
    for x in (-0.94, 0.94):
        for z in (-0.64, 0.64):
            g += rbox((x, h / 2 + 0.01, z), (0.17, h + 0.06, 0.17), 0.04, trim, METAL)
    g += rbox((0, 0.03, 0), (2.02, 0.12, 1.44), 0.04, trim, METAL) + rbox((0, h - 0.01, 0), (2.0, 0.10, 1.42), 0.03, trim, METAL) + rbox((0, h + 0.05, 0), (1.80, 0.02, 1.24), 0.005, rgb("a8620c"), SKIN)
    r = np.random.default_rng(kind)
    hill = lambda x, z: 0.24 * max(0.0, 1 - (x / 0.92) ** 2) * max(0.0, 1 - (z / 0.66) ** 2)
    for i in range(44):
        x, z = float(r.uniform(-0.78, 0.78)), float(r.uniform(-0.48, 0.48))
        g += lathe([(0.0, -0.022), (0.13, -0.022), (0.135, 0.0), (0.13, 0.022), (0.09, 0.022), (0.0, 0.012)], 11, (rgb("ffd84a"), rgb("ffe676"), rgb("ffc62e"))[i % 3], METAL).rot(rx=90).rot(rx=-90 + float(r.uniform(-24, 24)), rz=float(r.uniform(-24, 24))).move(x, h + 0.06 + hill(x, z), z)
    for i, c in enumerate(((GR_, CY_), (CY_, B_, GR_), (R_, GR_, B_, W_), (PK_, VI_, CY_, R_, W_))[kind - 1]):
        g += crystal(c, 0.10, 0.27).rot(rx=26 - 40 * (i % 2), rz=32 * (1 if i % 2 else -1)).move(-0.5 + 0.28 * i, h + 0.26, 0.10 - 0.15 * (i % 2))
    lid = Geo()
    n = 14
    prof = [(math.cos(math.pi * i / (n - 1)) * d, math.sin(math.pi * i / (n - 1)) * 0.46) for i in range(n)]

    def arch(x0, x1, k0, k1, c, cd):
        q = Geo()
        for i in range(n - 1):
            (za, ya), (zb, yb) = prof[i], prof[i + 1]
            four = [(za * k0, ya * k0), (zb * k0, yb * k0), (zb * k1, yb * k1), (za * k1, ya * k1)]
            q += loft([[V(x0, y, z) for z, y in four], [V(x1, y, z) for z, y in four]], c, cd, cap0=True, cap1=True).oriented()
        return q
    dark = shade(body, 0.38)
    lid += arch(-0.96, 0.96, 1.0, 0.92, body, SKIN) + arch(-0.90, 0.90, 0.92, 0.87, dark, SKIN)
    for x0, x1 in ((-1.02, -0.80), (0.80, 1.02), (-0.13, 0.13)):
        lid += arch(x0, x1, 1.07, 0.98, trim, METAL)
    for s in (-1, 1):
        lid += loft([[V(min(s * 0.96, s * 0.90), y, z) for z, y in prof], [V(max(s * 0.96, s * 0.90), y, z) for z, y in prof]], body, SKIN, cap0=True, cap1=True).oriented()
        lid += rbox((0, 0.02, s * 0.68), (2.02, 0.10, 0.10), 0.03, trim, METAL) + rbox((s * 0.96, 0.02, 0), (0.12, 0.10, 1.46), 0.03, trim, METAL)
    lid += rbox((0, -0.04, d * 1.06), (0.42, 0.40, 0.14), 0.06, trim, METAL) + ellipsoid((0, -0.04, d * 1.06 + 0.08), (0.12, 0.13, 0.07), 16, 9, gem, GLOW)
    if kind >= 3:
        lid += crystal(gem, 0.15, 0.42).move(0, 0.62, 0)
    lid.move(0, h + 0.06, 0)
    return [(g, 0, (0, 0, 0)), (lid, 2, (0, h + 0.06, -d))]


def podium():
    """A small flying rock under the hero of the window."""
    g = lathe([(0.0, -1.9), (0.35, -1.6), (0.9, -0.95), (1.45, -0.45), (1.75, -0.12), (1.72, 0.0), (0.0, 0.0)], 22, rgb("a07858"), SKIN)
    g.deform(lambda v: v + mnoise.noise_vector(v * 1.4) * 0.16 * smooth(-0.1, -0.6, v.y))
    gr = rgb("7ed84e")
    e = lathe([(0.0, -0.02), (1.70, -0.06), (1.80, -0.02), (1.72, 0.03), (0.0, 0.05)], 30, gr, SKIN)
    for i in range(26):
        a = i * 2 * math.pi / 26
        L = 0.22 + 0.20 * ((i * 7) % 5) / 4
        e += tube([(math.sin(a) * 1.66, 0.0, math.cos(a) * 1.66), (math.sin(a) * 1.80, -0.06, math.cos(a) * 1.80), (math.sin(a) * 1.80, -L, math.cos(a) * 1.80)], [0.13, 0.15, 0.04], 7, gr, SKIN)
    g += fuse(e, 1000, 0.055, 1, 1, tint=lambda p, n, c: mix(shade(gr, 0.70), mix(gr, W_, 0.10), smooth(-0.4, 0.02, p.y)))
    for i in range(5):
        g += crystal(CY_, 0.10, 0.6, GLOW).rot(rz=-24 + 12 * i).move(-0.4 + 0.2 * i, -1.35 - 0.1 * (i % 2), 0.55)
    return one(g)


def gem():
    c = rgb("4ae8ff")
    g = loft([ring(0, -0.42, 0, 0.0, 0.0, 8), ring(0, 0.06, 0, 0.42, 0.42, 8), ring(0, 0.24, 0, 0.28, 0.28, 8), ring(0, 0.24, 0, 0.0, 0.0, 8)], c, GLASS)
    return one(g)


def plank():
    """The deck of the player's builder: a ghost of a cell. paint1 is its colour."""
    g = Geo()
    for s in (-1, 1):
        g += tube([(-0.47, s * 0.47, 0.5), (0.47, s * 0.47, 0.5)], 0.022, 6, W_, TGLOW) + tube([(s * 0.47, -0.47, 0.5), (s * 0.47, 0.47, 0.5)], 0.022, 6, W_, TGLOW)
    return one(g)


STATES = (("wood", wood), ("stone", stone), ("steel", steel), ("rubber", rubber))
LIST = [("%s%d" % (k, n), (lambda f, m: lambda: one(f(m)))(fn, n)) for k, fn in STATES for n in (1, 2, 3)]
LIST += [(k, globals()[k]) for k in ("heart", "medbay", "turret", "workshop", "dome", "banner", "powder", "magnet")]
LIST += [(k, globals()[k]) for k in ("s_bomb", "s_needle", "s_dart", "s_drill", "s_egg", "s_chick", "s_bubble", "s_bottle", "s_barrel", "s_snow", "s_icicle", "s_log", "s_sticky", "s_spark", "s_rocket", "s_shell", "s_wave", "s_flare", "s_void", "s_meteor", "s_shot", "s_ember")]
LIST += [("ring_x2", lambda: hoop("2")), ("ring_x3", lambda: hoop("3")), ("ring_fire", lambda: hoop("fire")), ("ring_giant", lambda: hoop("giant")), ("ring_fast", lambda: hoop("fast"))]
LIST += [("gift_" + k, (lambda q: lambda: gift(q))(k)) for k in ("heal", "rage", "coins", "fix")]
LIST += [("boulder", boulder), ("fan", fan), ("storm", storm), ("portal", portal), ("bird", bird), ("ship1", lambda: airship(rgb("ff6a5a"), rgb("fff0d8"))), ("ship2", lambda: airship(rgb("5a9aff"), rgb("f0f8ff")))]
LIST += [("chest%d" % k, (lambda q: lambda: chest(q))(k)) for k in (1, 2, 3, 4)] + [("podium", podium), ("coin", lambda: one(coin_())), ("gem", gem), ("plank", plank), ("inner1", lambda: inner(1)), ("inner2", lambda: inner(2)), ("inner3", lambda: inner(3)), ("pennant", pennant), ("torch", torch)] + [("ledge_" + k, (lambda q: lambda: ledge(q))(k)) for k in ("wood", "stone", "steel", "rubber")]
ISLANDS = NEAR_ISLES + FAR_ISLES


def pack(parts, limit=None, dist=0.32, strength=0.55, brush=True):
    """Solids -> arrays: hidden faces go, corners get darker, edges lighter."""
    P = [(merge(*[q.oriented() for q in pieces(q4[0])]) if len(q4) < 4 else q4[0], *q4[1:3], q4[3] if len(q4) > 3 else 52) for q4 in parts]
    P = [(unseen(g) if len(g.f) < 9000 and s == 52 else g, i, p, s) for g, i, p, s in P]
    solid = bvh_of([q[0] for q in P])
    out = []
    for g, i, p, sharp in P:
        ao = ao_with(g, solid, dist, strength, None)
        cur = curvature(g) if brush else [0] * len(g.v)

        def paint(v, c, code, ao=ao, cur=cur):
            if code in (GLOW, TGLOW):
                return c
            if code in (TEAM, STAND, GLASS):
                return tuple(x * ao[v] for x in c)
            c = shade(c, ao[v] * (1 - clamp(-cur[v] * 1.2, 0, 0.28)))
            return mix(c, mix(c, (1, 1, 1), 0.75), clamp((cur[v] - 0.20) * 1.5) * (0.26 if code == METAL else 0.14))
        out.append(tagged(arrays(g, sharp, paint), i, p))
    return join(out)
