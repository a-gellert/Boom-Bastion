"""The crew of the flying island: eighteen beasts. The scarf of every one takes the colour of the team (surface code TEAM)."""
from figure import *  # noqa: F403

NOSE = rgb("2a2028")
PINK = rgb("ff9aa8")


def scarf(f, back=True):
    """The sign of the team: a scarf with a tail in the wind."""
    f.add(1, torus((0, 1.13, 0.0), 0.285, 0.085, 22, 7, WHT, TEAM, 1.08, 0.98))
    f.add(1, ball((0.20, 1.07, 0.27), (0.085, 0.075, 0.07), WHT, TEAM, 10, 7))
    if back:
        f.add(6, tube([(0.10, 1.12, -0.24), (0.16, 1.05, -0.46), (0.10, 1.10, -0.72), (0.20, 1.00, -0.94)], [0.07, 0.095, 0.10, 0.085], 10, WHT, TEAM, flat=0.34, up=(1, 0, 0)))
        f.piv[6] = (0, 1.12, -0.22)


def feet(f, c, x=0.19, size=1.0, toes=None):
    """Bare paws instead of boots."""
    for s in (-1, 1):
        g = ball((s * x, TOP + 0.075 * size, 0.07), (0.145 * size, 0.085 * size, 0.20 * size), c, SKIN, 14, 8, 2.2)
        if toes:
            for k in (-1, 0, 1):
                g += ball((s * x + k * 0.075 * size, TOP + 0.05 * size, 0.07 + 0.19 * size), (0.040 * size, 0.040 * size, 0.045 * size), toes, SKIN, 8, 5)
        f.add(1, g)


def stubs(f, c, x=0.18, r=0.15):
    for s in (-1, 1):
        f.add(1, tube([(s * x, 0.66, 0), (s * (x + 0.02), 0.44, 0.02)], [r, r * 0.9], 10, c, SKIN))


def belly(f, c, y=0.80, w=0.27, h=0.30, z=0.20):
    f.add(1, ball((0, y, z), (w, h, 0.20), c, SKIN, 18, 11))


def round_ear(x, y, z, r, c, inner, d=0.07):
    s = 1 if x > 0 else -1
    g = ball((0, 0, 0), (r, r, d), c, SKIN, 14, 9) + ball((0, -0.01, d * 0.55), (r * 0.66, r * 0.66, d * 0.6), inner, SKIN, 12, 7)
    return g.rot(rz=-s * 24, ry=s * 12).move(x, y, z)


def muzzle(c, y=-0.13, z=0.36, r=(0.26, 0.19, 0.24), nose_=NOSE, nr=0.075, smile=True, w=0.22):
    g = ball((0, y, z), r, c, SKIN, 20, 12, 2.2)
    if nose_:
        g += ball((0, y + r[1] * 0.55, z + r[2] * 0.86), (nr * 1.15, nr * 0.80, nr * 0.8), nose_, SKIN, 14, 8) + ball((-nr * 0.35, y + r[1] * 0.55 + nr * 0.35, z + r[2] * 0.86 + nr * 0.6), nr * 0.20, WHT, GLOW, 6, 4)
    if smile:
        g += mouth(w, y - r[1] * 0.30, z + r[2] * 0.93, rgb("5a2430"), 0.045, 0.016)
    return g


def whiskers(y=-0.12, z=0.44, c=WHT, L=0.34):
    g = Geo()
    for s in (-1, 1):
        for k in (-1, 0, 1):
            g += tube([(s * 0.20, y + k * 0.03, z), (s * (0.20 + L), y + k * 0.085 + 0.02, z - 0.10)], [0.010, 0.004], 4, c, SKIN)
    return g


def goggles(c=GOLD, lens=rgb("8ff0ff"), y=0.30, z=0.40, strap=INK, r=0.13, x=0.165):
    g = torus((0, y - 0.02, -0.02), 0.505, 0.038, 30, 6, strap, SKIN, 1.0, 0.96)
    for s in (-1, 1):
        g += torus((0, 0, 0), r, 0.038, 18, 6, c, METAL).rot(rx=62, ry=s * 14).move(s * x, y, z) + ball((s * x, y, z), (r * 0.92, r * 0.84, 0.065), lens, GLASS, 14, 7)
    return g


def bushy(f, pts, r, c, tip=None, at=0.62):
    """A tail: thick in the middle; the end may have its own colour."""
    n = len(pts)
    rad = [r * (0.45 + 0.75 * math.sin(math.pi * min(1, 0.12 + 0.80 * i / (n - 1)))) for i in range(n - 1)] + [r * 0.10]
    g = tube(pts, rad, 12, c, SKIN)
    if tip:
        L = [Vector(p) for p in pts]
        end, start = L[-1], L[0]
        q = (end - start).length
        g.f = [(i, tip if (g.fc(i) - start).length > q * at else col, k) for i, col, k in g.f]
    f.add(6, g)
    f.piv[6] = tuple(pts[0])


def wing_arm(f, s, c, tip, up=0.0):
    """A wing for an arm."""
    g = Geo()
    for i in range(4):
        a = 28 + i * 19 - up
        g += feather(0.62 - 0.05 * i, 0.125, 0.045, mix(c, tip, i / 3.0)).rot(rx=8).rot(rz=-s * (180 - a)).move(s * 0.02 * i, -0.02 * i, 0.03 * i)
    g += ball((0, 0, 0), (0.15, 0.17, 0.12), c, SKIN, 12, 8)
    f.add(3 if s < 0 else 4, g.move(s * 0.37, 1.02, 0.05))


# ================================================================== COMMON
def walrus():
    f = Fig()
    sk, lt = rgb("a8806e"), rgb("ead0b8")
    f.legs(rgb("3a4a7a"), INK, 1.15)
    f.torso(WHT, w=1.24, belly=1.10, d=0.98, belt=LEATHER)
    for y in (0.62, 0.90, 1.00):
        r = 0.425 if y < 0.95 else 0.385
        f.add(1, lathe([(r - 0.03, y - 0.032), (r + 0.004, y - 0.026), (r, y + 0.026), (r - 0.03, y + 0.032)], 24, rgb("3a6ad0"), SKIN, 1.23, 0.97))
    f.arms(WHT, sk, right=(-0.66, 0.86, 0.30), left=(0.56, 0.86, 0.42), r=0.14, hr=0.15)
    f.add(4, ball((0.58, 1.10, 0.52), 0.215, rgb("34344a"), SKIN, 18, 11) + tube([(0.58, 1.30, 0.52), (0.62, 1.40, 0.54), (0.70, 1.43, 0.56)], 0.022, 6, rgb("e8d8b0"), SKIN) + ball((0.71, 1.44, 0.56), 0.055, rgb("ffb02a"), GLOW, 9, 6) + ball((0.50, 1.20, 0.69), 0.034, WHT, SKIN, 7, 4))
    scarf(f)
    f.head(sk, r=(0.52, 0.45, 0.47), ears=False, chin=0.8, cheeks=0, blush=0)
    h = eyes(0.18, 0.09, 0.405, 0.098, iris=rgb("3a2414"), lid=sk) + brows(rgb("6a4a3c"), tilt=8, r=0.040, y=0.24)
    for s in (-1, 1):
        h += ball((s * 0.135, -0.13, 0.42), (0.185, 0.150, 0.155), lt, SKIN, 16, 10)
        for i in range(5):
            h += ball((s * (0.10 + 0.045 * (i % 3)), -0.10 - 0.045 * (i // 3), 0.565 - 0.02 * (i % 3)), 0.012, rgb("8a6a58"), SKIN, 5, 3)
        h += horn(s, [(0.10, -0.22, 0.47), (0.12, -0.38, 0.52), (0.105, -0.56, 0.49)], 0.056, WHT, None, 0)
    h += ball((0, -0.035, 0.555), (0.085, 0.060, 0.06), NOSE, SKIN, 14, 8)
    h += lathe([(0.0, 0.34), (0.44, 0.33), (0.45, 0.42), (0.41, 0.44)], 26, rgb("3a6ad0"), SKIN, 1, 0.96) + lathe(spline([(0.41, 0.43), (0.50, 0.50), (0.47, 0.60), (0.30, 0.64), (0.0, 0.65)], 2), 26, WHT, SKIN, 1, 0.96) + ball((0, 0.66, 0), (0.075, 0.05, 0.075), rgb("ff4a5e"), SKIN, 10, 6)
    f.h(h)
    f.add(5, Geo())
    return f


def hedgehog():
    f = Fig()
    cr, br, dk = rgb("ffdcb0"), rgb("8a5a3c"), rgb("5a3826")
    stubs(f, br)
    feet(f, cr, 0.18, 0.95)
    f.torso(br, w=0.98)
    belly(f, cr, 0.80, 0.27, 0.32, 0.19)
    f.arms(cr, cr, right=(-0.54, 0.88, 0.36), left=(0.54, 0.96, 0.40), r=0.095, hr=0.115)
    # a slingshot
    g = tube([(0, -0.22, 0), (0, 0.16, 0)], 0.040, 8, WOOD, SKIN)
    for s in (-1, 1):
        g += tube([(0, 0.14, 0), (s * 0.12, 0.28, 0), (s * 0.13, 0.46, 0)], [0.040, 0.036, 0.034], 8, WOOD, SKIN) + torus((s * 0.13, 0.42, 0), 0.038, 0.014, 10, 5, rgb("ff5a4a"), SKIN)
        g += tube([(s * 0.13, 0.42, 0), (0, 0.38, -0.16)], 0.011, 4, rgb("3a2a2a"), SKIN)
    f.add(4, g.move(0.55, 0.96, 0.44))
    f.add(3, merge(*[tube([(-0.54 + k * 0.05, 0.80, 0.40), (-0.54 + k * 0.10, 1.30, 0.44)], [0.022, 0.004], 5, mix(dk, WHT, 0.25), SKIN) for k in (-1, 0, 1)]))
    scarf(f, False)
    rnd = np.random.default_rng(4)

    def spikes(c, r, n, lo, front, L):
        q = Geo()
        for i in range(n):
            y = 1 - (i + 0.5) / n * (1 - lo)
            a = i * 2.39996
            k = math.sqrt(max(0, 1 - y * y))
            d = V(math.sin(a) * k, y, -math.cos(a) * k)
            if d.z > front:
                continue
            p = V(d.x * r[0], d.y * r[1], d.z * r[2]) + V(*c)
            t = (d + V(0, -0.10, -0.55)).normalized()
            q += cone(p - d * 0.04, p + t * L * float(rnd.uniform(0.85, 1.15)), 0.085, 6, br if i % 3 else dk, SKIN)
        return q
    f.add(1, spikes((0, 0.82, -0.02), (0.36, 0.36, 0.30), 44, -0.7, -0.15, 0.24))
    f.head(cr, r=(0.47, 0.43, 0.44), ears=False, blush=0.8)
    h = eyes(0.165, 0.04, 0.395, 0.108, iris=rgb("3a2414")) + brows(dk, tilt=14, r=0.032, y=0.20, z=0.41)
    h += tube([(0, -0.08, 0.34), (0, -0.09, 0.50), (0, -0.05, 0.60)], [0.15, 0.10, 0.055], 12, cr, SKIN) + ball((0, -0.035, 0.635), (0.070, 0.060, 0.055), NOSE, SKIN, 12, 7) + mouth(0.18, -0.205, 0.425, drop=0.045)
    h += ball((0, 0.06, -0.10), (0.485, 0.475, 0.42), br, SKIN, 24, 13)
    h += spikes((0, 0.06, -0.08), (0.48, 0.46, 0.42), 86, -0.55, 0.42, 0.30)
    for s in (-1, 1):
        h += round_ear(s * 0.40, 0.23, 0.20, 0.10, cr, PINK, 0.05)
    f.h(h)
    return f


def owl():
    f = Fig()
    br, lt, dk = rgb("a8764a"), rgb("ffe8c4"), rgb("6a452c")
    feet(f, rgb("ffb52a"), 0.17, 0.85, rgb("ff9a1a"))
    f.add(1, lathe(spline([(0.0, 0.44), (0.24, 0.45), (0.37, 0.58), (0.41, 0.78), (0.36, 0.98), (0.24, 1.13), (0.0, 1.20)], 2), 24, br, SKIN, 1.02, 0.90))
    for r in range(4):
        for i in range(6 - (r % 2)):
            a = (i - (5 - (r % 2)) / 2) * 0.30
            f.add(1, ellipsoid((0, -0.05, 0), (0.072, 0.085, 0.028), 9, 5, lt if (r + i) % 2 else mix(lt, br, 0.35), SKIN).rot(rx=-10).rot(ry=math.degrees(a)).move(math.sin(a) * 0.385, 0.99 - r * 0.115, math.cos(a) * 0.355))
    wing_arm(f, -1, br, dk)
    f.arm(1, (0.50, 0.94, 0.42), br, dk, r=0.095, hr=0.10)
    # a crossbow with a glass
    b = rbox((0, 0, 0.12), (0.085, 0.09, 0.62), 0.028, WOOD, SKIN) + tube([(-0.30, 0.03, 0.26), (-0.17, 0.03, 0.40), (0, 0.03, 0.44), (0.17, 0.03, 0.40), (0.30, 0.03, 0.26)], [0.014, 0.028, 0.034, 0.028, 0.014], 7, STEEL, METAL)
    b += tube([(-0.30, 0.04, 0.26), (0, 0.05, 0.10), (0.30, 0.04, 0.26)], 0.008, 4, WHT, SKIN) + cone((0, 0.065, 0.40), (0, 0.065, 0.56), 0.036, 6, STEEL, METAL) + tube([(0, 0.13, -0.05), (0, 0.13, 0.20)], [0.045, 0.055], 10, rgb("4a5470"), METAL) + ball((0, 0.13, 0.22), (0.048, 0.048, 0.02), rgb("ff5a5a"), GLOW, 9, 5)
    f.add(4, b.rot(rx=-8, ry=-6).move(0.42, 1.00, 0.52))
    scarf(f)
    f.head(br, r=(0.53, 0.46, 0.46), ears=False, cheeks=0, blush=0)
    h = Geo()
    for s in (-1, 1):
        h += lathe([(0.0, 0.05), (0.19, 0.045), (0.235, 0.0), (0.0, -0.04)], 22, lt, SKIN).rot(rx=90).rot(ry=s * 14).move(s * 0.205, 0.03, 0.385)
        for i in range(9):
            a = math.radians(i * 40)
            h += ellipsoid((0, 0.215, 0), (0.030, 0.060, 0.018), 7, 4, mix(lt, br, 0.45), SKIN).rot(rz=i * 40).rot(ry=s * 14).move(s * 0.205, 0.03, 0.425)
        h += eye(s * 0.200, 0.03, 0.430, 0.138, rgb("ffb01a"), tall=1.05, out=10)
        h += lock([(s * 0.26, 0.34, 0.16), (s * 0.40, 0.55, 0.12), (s * 0.50, 0.74, 0.02)], 0.13, dk)
    h += cone((0, 0.00, 0.44), (0, -0.16, 0.60), 0.085, 10, rgb("ffb52a"), SKIN)
    h += brows(dk, tilt=24, r=0.045, y=0.24, z=0.42, L=0.28)
    f.h(h)
    return f


def mole():
    f = Fig()
    fu, pk, yl = rgb("7a6aa8"), rgb("ffb0b0"), rgb("ffc61a")
    f.legs(rgb("4a5a8a"), LEATHER, 1.05)
    f.torso(fu, w=1.08, belly=1.05)
    f.add(1, rbox((0, 0.80, 0.31), (0.44, 0.36, 0.13), 0.05, rgb("4a5a8a"), SKIN) + rbox((0, 0.82, 0.385), (0.20, 0.13, 0.03), 0.012, rgb("36436a"), SKIN))
    for s in (-1, 1):
        f.add(1, tube([(s * 0.18, 0.95, 0.34), (s * 0.23, 1.13, 0.18), (s * 0.18, 1.0, -0.27)], 0.042, 7, rgb("4a5a8a"), SKIN) + ball((s * 0.17, 0.94, 0.375), 0.034, GOLD, METAL, 8, 5))
    f.arms(fu, pk, right=(-0.60, 0.80, 0.34), left=(0.56, 0.86, 0.40), r=0.12, hr=0.15)
    for k in (-1, 0, 1):
        f.add(3, cone((-0.60 + k * 0.075, 0.80, 0.46), (-0.60 + k * 0.095, 0.74, 0.66), 0.040, 7, BONE, SKIN))
    d = lathe([(0.0, -0.02), (0.15, -0.02), (0.17, 0.02), (0.17, 0.10), (0.13, 0.14), (0.0, 0.14)], 16, yl, METAL)
    for i in range(4):
        d += lathe([(0.0, 0.0), (0.145 - i * 0.034, 0.0), (0.112 - i * 0.034, 0.115), (0.0, 0.115)], 14, STEEL if i % 2 == 0 else rgb("9aa4bc"), METAL).move(0, 0.14 + i * 0.10, 0)
    d += cone((0, 0.52, 0), (0, 0.66, 0), 0.045, 8, STEEL, METAL)
    f.add(4, d.rot(rx=78, ry=-8).move(0.56, 0.90, 0.46))
    scarf(f)
    f.head(fu, r=(0.49, 0.44, 0.45), ears=False, cheeks=0, blush=0)
    h = eyes(0.165, 0.05, 0.415, 0.078, iris=rgb("2a1c14"), tall=1.1) + brows(rgb("4a3c70"), tilt=-6, r=0.034, y=0.17)
    h += tube([(0, -0.12, 0.30), (0, -0.11, 0.52), (0, -0.05, 0.68)], [0.22, 0.155, 0.095], 14, mix(fu, pk, 0.45), SKIN) + ball((0, -0.03, 0.755), (0.105, 0.090, 0.075), rgb("ff8a98"), SKIN, 14, 9)
    for s in (-1, 1):
        h += tube([(s * 0.045, -0.21, 0.58), (s * 0.045, -0.29, 0.585)], 0.036, 6, WHT, SKIN)
    h += whiskers(-0.10, 0.56, rgb("d8d0f0"), 0.26)
    h += ellipsoid((0, 0.13, -0.02), (0.54, 0.44, 0.52), 26, 8, yl, SKIN, 8, 90) + lathe([(0.0, 0.17), (0.60, 0.17), (0.615, 0.205), (0.53, 0.24)], 28, yl, SKIN, 1.0, 1.06)
    h += merge(*[crest(0.13, -0.02, (0, 0.445 - 0.02 * abs(q), 0.525), 0.038, -48, 84, rgb("ffe06a"), SKIN).move(q * 0.15, -0.025 * abs(q), 0) for q in (-1, 0, 1)])
    h += ball((0, 0.34, 0.50), (0.125, 0.125, 0.07), rgb("fff6b0"), GLOW, 16, 8) + torus((0, 0, 0), 0.135, 0.036, 18, 6, STEEL, METAL).rot(rx=80).move(0, 0.34, 0.49)
    f.h(h)
    return f


def hen():
    f = Fig()
    wh, or_, rd = rgb("fffaf0"), rgb("ffa82a"), rgb("ff4a4e")
    feet(f, or_, 0.16, 0.80, or_)
    f.add(1, lathe(spline([(0.0, 0.46), (0.25, 0.47), (0.42, 0.60), (0.47, 0.78), (0.38, 0.99), (0.24, 1.13), (0.0, 1.20)], 2), 26, wh, SKIN, 1.05, 1.0))
    f.add(1, lathe([(0.445, 0.60), (0.485, 0.62), (0.485, 0.70), (0.45, 0.72)], 26, rgb("6ab0ff"), SKIN, 1.05, 1.0) + cloth([(0.17, 0.70, 0.47), (0.19, 0.58, 0.485), (0.15, 0.47, 0.44)], 0.018, rgb("6ab0ff"), SKIN, 4, 0.0, WHT))
    wing_arm(f, -1, wh, rgb("e8dcc8"), 8)
    f.arm(1, (0.52, 0.88, 0.42), wh, wh, r=0.10, hr=0.115)
    eg = ellipsoid((0.54, 1.10, 0.50), (0.155, 0.20, 0.155), 16, 11, rgb("fff0d0"), SKIN)
    f.add(4, eg + merge(*[ball((0.54 + math.sin(a) * 0.12, 1.08 + 0.09 * math.sin(a * 2.3), 0.50 + math.cos(a) * 0.12), 0.034, rgb("ff8a5a"), SKIN, 8, 5) for a in np.linspace(-1.0, 1.4, 5)]))
    for i, a in enumerate((-36, -12, 12, 36)):
        f.add(6, feather(0.62, 0.13, 0.045, wh if i % 2 else rgb("f0e4d0")).rot(rx=-52).rot(ry=a).move(math.sin(math.radians(a)) * 0.10, 0.80, -0.36))
    f.piv[6] = (0, 0.80, -0.34)
    f.add(1, torus((0, 1.13, 0.0), 0.285, 0.080, 22, 7, WHT, TEAM, 1.08, 0.98) + ball((0.20, 1.07, 0.27), (0.08, 0.07, 0.07), WHT, TEAM, 10, 7))
    f.head(wh, r=(0.47, 0.46, 0.44), ears=False, cheeks=0, blush=0.5)
    h = eyes(0.19, 0.06, 0.385, 0.118, iris=rgb("5a3414")) + brows(rgb("c8b090"), tilt=16, r=0.030, y=0.235)
    h += cone((0, -0.03, 0.38), (0, -0.09, 0.64), 0.115, 12, or_, SKIN) + cone((0, -0.12, 0.38), (0, -0.14, 0.55), 0.085, 10, shade(or_, 0.85), SKIN)
    for s in (-1, 1):
        h += ball((s * 0.055, -0.27, 0.42), (0.060, 0.105, 0.05), rd, SKIN, 10, 7)
    f.h(h)
    c = merge(*[tube([(0, 0.38, z), (0, 0.38 + L * 0.6, z - 0.02), (0, 0.38 + L, z - 0.07)], [0.085, 0.10, 0.055], 10, rd, SKIN) for z, L in ((0.20, 0.17), (0.06, 0.25), (-0.09, 0.22), (-0.23, 0.14))])
    f.spring(fuse(c, 320, 0.024, 2, 0), (0, 0.40, 0.0))
    return f


def frog():
    f = Fig()
    gr, lt, dk = rgb("6ad84a"), rgb("f0f8b0"), rgb("3a9a30")
    stubs(f, gr, 0.20, 0.13)
    feet(f, dk, 0.24, 1.15)
    f.torso(gr, w=1.12, belly=1.05)
    belly(f, lt, 0.82, 0.31, 0.32, 0.20)
    t = torus((0, 0.62, 0), 0.44, 0.115, 28, 9, rgb("ffd23a"), SKIN, 1.08, 0.95)
    t.f = [(i, rgb("ff5a4a") if int((math.atan2(t.fc(i).x, t.fc(i).z) + 9.6) / 0.785) % 2 else c, k) for i, c, k in t.f]
    f.add(1, t)
    f.arms(gr, dk, right=(-0.62, 0.92, 0.30), left=(0.54, 0.92, 0.42), r=0.095, hr=0.12)
    f.add(4, ball((0.56, 1.14, 0.50), 0.19, rgb("9af0ff"), GLASS, 18, 11) + ball((0.56, 1.14, 0.50), 0.09, rgb("34344a"), SKIN, 12, 8) + ball((0.50, 1.23, 0.64), 0.03, WHT, GLOW, 7, 4))
    scarf(f)
    f.head(gr, r=(0.57, 0.40, 0.45), ears=False, cheeks=0, blush=0)
    h = ball((0, -0.17, 0.08), (0.53, 0.24, 0.42), lt, SKIN, 26, 12)
    for s in (-1, 1):
        h += ball((s * 0.27, 0.34, 0.16), (0.195, 0.19, 0.18), gr, SKIN, 18, 11) + eye(s * 0.275, 0.36, 0.27, 0.140, rgb("e89a1a"), tall=1.05, lid=dk)
        h += ball((s * 0.38, -0.05, 0.33), (0.085, 0.055, 0.045), rgb("ffa8a0"), SKIN, 10, 6)
        h += ball((s * 0.055, 0.03, 0.455), 0.018, dk, SKIN, 6, 4)
    h += tube([(t_ * 0.40, -0.085 - 0.055 * (1 - t_ * t_), 0.470 - 0.17 * t_ * t_) for t_ in np.linspace(-1, 1, 11)], 0.020, 6, dk, SKIN, sharp=True)
    f.h(h)
    c = lathe([(0.0, 0.0), (0.20, 0.0), (0.205, 0.05), (0.17, 0.13), (0.09, 0.18), (0.0, 0.19)], 18, rgb("a8622c"), SKIN) + ball((0, 0.19, 0), 0.03, GOLD, METAL, 8, 5)
    f.spring(c.rot(rx=-10).move(0, 0.42, -0.02), (0, 0.40, 0))
    return f


# ==================================================================== RARE
def fox():
    f = Fig()
    or_, wh, dk = rgb("ff7f2a"), rgb("fff4e4"), rgb("4a2c20")
    stubs(f, or_)
    feet(f, dk, 0.18, 0.95)
    f.torso(or_, w=0.96)
    belly(f, wh, 0.86, 0.23, 0.28, 0.185)
    f.add(1, tube([(0.33, 1.08, 0.10), (0.0, 0.86, 0.35), (-0.33, 0.66, 0.22)], 0.042, 8, LEATHER, SKIN) + merge(*[tube([(x, 0.80 + 0.12 * k, 0.375), (x, 0.92 + 0.12 * k, 0.365)], 0.036, 8, rgb("ff4a3c"), SKIN) for k, x in enumerate((-0.10, 0.06))]))
    f.arms(or_, dk, right=(-0.56, 0.94, 0.34), left=(0.54, 0.96, 0.40), r=0.095, hr=0.115)
    b = lathe([(0.0, 0.0), (0.10, 0.0), (0.115, 0.04), (0.115, 0.20), (0.05, 0.28), (0.045, 0.36), (0.06, 0.37), (0.0, 0.38)], 14, rgb("6ae08a"), GLASS) + tube([(0, 0.36, 0), (0.02, 0.44, 0)], 0.036, 7, rgb("f0e0c0"), SKIN) + flame(rgb("ff7a1a"), rgb("fff07a"), 0.30, 0.10).move(0.02, 0.42, 0)
    f.add(4, b.move(0.56, 0.90, 0.48))
    scarf(f, False)
    bushy(f, [(0, 0.58, -0.28), (0.12, 0.50, -0.62), (0.30, 0.74, -0.92), (0.30, 1.12, -0.98), (0.20, 1.40, -0.86)], 0.24, or_, wh, 0.74)
    f.head(or_, r=(0.50, 0.42, 0.44), ears=False, cheeks=0, blush=0)
    h = Geo()
    for s in (-1, 1):
        h += tube([(s * 0.16, -0.12, 0.34), (s * 0.36, -0.10, 0.22), (s * 0.58, 0.0, 0.05)], [0.17, 0.155, 0.012], 12, wh, SKIN)
        h += leaf_ear(0.44, 0.17, 0.07, or_, rgb("ffd8c0")).rot(rz=-s * 20).move(s * 0.29, 0.26, -0.02)
        h += leaf_ear(0.20, 0.090, 0.075, dk).rot(rz=-s * 20).move(s * 0.385, 0.505, -0.025)
    h += tube([(0, -0.10, 0.30), (0, -0.11, 0.50), (0, -0.09, 0.62)], [0.20, 0.13, 0.065], 14, wh, SKIN) + tube([(0, 0.06, 0.38), (0, -0.01, 0.54), (0, -0.05, 0.62)], [0.10, 0.075, 0.045], 10, or_, SKIN)
    h += ball((0, -0.055, 0.665), (0.065, 0.052, 0.05), NOSE, SKIN, 12, 7) + mouth(0.18, -0.195, 0.50, drop=0.04)
    h += eyes(0.185, 0.07, 0.385, 0.108, iris=rgb("5aa82a"), lid=mix(or_, dk, 0.25), tilt=8) + brows(dk, tilt=20, r=0.032, y=0.225, z=0.40)
    f.h(h)
    return f


def bear():
    f = Fig()
    br, lt, dk = rgb("9a623c"), rgb("e8c090"), rgb("5a3826")
    stubs(f, br, 0.21, 0.18)
    feet(f, dk, 0.22, 1.20)
    f.torso(br, w=1.32, belly=1.12, d=1.0)
    f.add(1, cloth([(0.20, 1.02, 0.36), (0.30, 0.86, 0.455), (0.31, 0.62, 0.475), (0.28, 0.48, 0.44)], 0.022, rgb("6a4a3a"), SKIN, 6, 0.0, rgb("c89a5a")))
    f.add(1, rbox((0, 0.62, 0.50), (0.26, 0.14, 0.05), 0.02, rgb("5a3c2e"), SKIN))
    f.arms(br, dk, right=(-0.74, 0.86, 0.26), left=(0.70, 1.02, 0.30), r=0.155, hr=0.165)
    b = lathe([(0.0, -0.30), (0.17, -0.30), (0.215, -0.12), (0.225, 0.0), (0.215, 0.12), (0.17, 0.30), (0.0, 0.30)], 18, rgb("b8743c"), SKIN)
    for y in (-0.20, 0.0, 0.20):
        b += torus((0, y, 0), 0.212 - abs(y) * 0.10, 0.024, 20, 5, rgb("5a6480"), METAL)
    f.add(4, b.rot(rz=74, ry=12).move(0.66, 1.30, 0.20))
    scarf(f, False)
    f.head(br, r=(0.55, 0.47, 0.48), ears=False, cheeks=0.6, blush=0)
    h = eyes(0.20, 0.08, 0.425, 0.090, iris=rgb("2a1c14")) + brows(dk, tilt=12, r=0.050, y=0.235, z=0.43) + muzzle(lt, -0.13, 0.36, (0.25, 0.19, 0.23), NOSE, 0.090)
    for s in (-1, 1):
        h += round_ear(s * 0.40, 0.36, -0.02, 0.165, br, lt, 0.085)
    h += tube([(-0.36, 0.26, 0.30), (-0.30, 0.14, 0.40), (-0.33, 0.02, 0.41)], 0.014, 5, rgb("e8a890"), SKIN)
    f.h(h)
    return f


def penguin():
    f = Fig()
    nv, wh, or_ = rgb("2c3c70"), rgb("fbfdff"), rgb("ffa82a")
    feet(f, or_, 0.17, 1.0, or_)
    f.add(1, lathe(spline([(0.0, 0.44), (0.27, 0.45), (0.41, 0.60), (0.43, 0.80), (0.36, 1.00), (0.24, 1.13), (0.0, 1.20)], 2), 26, nv, SKIN, 1.05, 0.95))
    f.add(1, ball((0, 0.78, 0.13), (0.34, 0.35, 0.32), wh, SKIN, 20, 12))
    for s in (-1, 1):
        g = tube([(0, 0, 0), (s * 0.20, -0.20, 0.06), (s * 0.27, -0.44, 0.14)], [0.12, 0.135, 0.05], 12, nv, SKIN, flat=0.45, up=(0, 0, 1))
        f.add(3 if s < 0 else 4, g.rot(rz=s * 34, rx=-24).move(s * 0.37, 1.02, 0.04))
    f.add(4, ball((0.72, 0.98, 0.34), 0.165, rgb("eefaff"), SKIN, 16, 10) + merge(*[crystal(rgb("8fe8ff"), 0.045, 0.24).rot(rz=a).move(0.72, 0.98, 0.36) for a in (0, 60, 120)]))
    scarf(f)
    f.head(nv, r=(0.50, 0.45, 0.45), ears=False, cheeks=0, blush=0)
    h = Geo()
    for s in (-1, 1):
        h += ball((s * 0.17, -0.01, 0.14), (0.25, 0.29, 0.335), wh, SKIN, 20, 12) + ball((s * 0.31, -0.14, 0.37), (0.075, 0.050, 0.04), rgb("ffb0b8"), SKIN, 10, 6)
    h += eyes(0.175, 0.05, 0.435, 0.100, iris=rgb("1f7fd0")) + cone((0, -0.06, 0.42), (0, -0.12, 0.62), 0.105, 12, or_, SKIN) + brows(nv, tilt=6, r=0.030, y=0.20, z=0.44)
    b = ellipsoid((0, 0.15, -0.01), (0.515, 0.42, 0.475), 26, 8, rgb("ff5a6a"), SKIN, 8, 90) + torus((0, 0.21, -0.01), 0.50, 0.075, 30, 7, wh, SKIN, 1.0, 0.93)
    b.f = [(i, wh if b.fc(i).y > 0.33 and int(b.fc(i).y * 11) % 2 else c, k) for i, c, k in b.f]
    h += b
    f.h(h)
    f.spring(fur((0, 0.62, -0.02), 0.05, 0.085, wh, 7), (0, 0.56, 0))
    return f


def beaver():
    f = Fig()
    br, lt, dk = rgb("a8683a"), rgb("e8b880"), rgb("6a3c22")
    f.legs(rgb("4a6ab0"), LEATHER, 1.1)
    f.torso(rgb("e8503a"), w=1.12, belly=1.05, belt=LEATHER)
    for a in np.linspace(-1.2, 1.2, 5):
        f.add(1, tube([(math.sin(a) * 0.38, 1.02, math.cos(a) * 0.30), (math.sin(a) * 0.45, 0.60, math.cos(a) * 0.36)], 0.014, 5, rgb("8a2a22"), SKIN))
    f.arms(rgb("e8503a"), br, right=(-0.58, 0.92, 0.38), left=(0.58, 0.92, 0.38), r=0.125, hr=0.135)
    g = tube([(-0.46, 0, 0), (0.46, 0, 0)], 0.135, 14, rgb("9a6238"), SKIN)
    for s in (-1, 1):
        g += lathe([(0.0, 0.0), (0.125, 0.0), (0.10, 0.012), (0.0, 0.014)], 14, rgb("f0cc90"), SKIN).rot(rz=-s * 90).move(s * 0.535, 0, 0) + torus((0, 0, 0), 0.065, 0.010, 12, 4, rgb("b88a54"), SKIN).rot(rz=90).move(s * 0.548, 0, 0)
    g += tube([(0.12, 0.10, 0.04), (0.18, 0.24, 0.08)], [0.045, 0.036], 7, rgb("9a6238"), SKIN)
    f.add(4, g.rot(rz=10, ry=-10).move(0.30, 1.06, 0.50))
    scarf(f, False)
    t = ellipsoid((0, 0, -0.40), (0.25, 0.055, 0.42), 20, 8, dk, SKIN)
    for k in range(-2, 3):
        t += tube([(k * 0.085, 0.052, -0.08), (k * 0.085, 0.058, -0.68)], 0.010, 4, shade(dk, 0.6), SKIN)
    f.add(6, t.rot(rx=-28).move(0, 0.56, -0.26))
    f.piv[6] = (0, 0.56, -0.26)
    f.head(br, r=(0.51, 0.45, 0.45), ears=False, cheeks=1.2, blush=0)
    h = eyes(0.185, 0.07, 0.405, 0.098, iris=rgb("3a2414")) + brows(dk, tilt=-4, r=0.040, y=0.215)
    for s in (-1, 1):
        h += ball((s * 0.105, -0.13, 0.42), (0.145, 0.115, 0.125), lt, SKIN, 14, 9) + round_ear(s * 0.42, 0.24, -0.02, 0.10, br, lt, 0.055)
        h += rbox((s * 0.052, -0.285, 0.485), (0.088, 0.14, 0.04), 0.014, WHT, SKIN)
    h += ball((0, -0.045, 0.53), (0.090, 0.065, 0.06), NOSE, SKIN, 14, 8)
    yl = rgb("ffb52a")
    h += ellipsoid((0, 0.16, -0.02), (0.53, 0.42, 0.50), 26, 8, yl, SKIN, 10, 90) + lathe([(0.0, 0.22), (0.58, 0.22), (0.595, 0.25), (0.51, 0.28)], 28, yl, SKIN, 1.0, 1.06) + crest(0.16, -0.02, (0, 0.43, 0.51), 0.045, -50, 84, rgb("ffd86a"), SKIN)
    h += tube([(0.42, 0.18, 0.18), (0.62, 0.30, 0.36)], 0.026, 6, rgb("ff5a3a"), SKIN) + cone((0.62, 0.30, 0.36), (0.67, 0.33, 0.405), 0.024, 6, rgb("f0cc90"), SKIN)
    f.h(h)
    return f


def raccoon():
    f = Fig()
    gy, lt, dk = rgb("8f98b0"), rgb("f0f2fa"), rgb("33384e")
    stubs(f, gy)
    feet(f, dk, 0.18, 0.95)
    f.torso(gy, w=1.0, belt=LEATHER)
    belly(f, lt, 0.88, 0.24, 0.26, 0.19)
    f.add(1, rbox((0, 0.92, -0.40), (0.50, 0.46, 0.24), 0.08, rgb("7a8a4a"), SKIN) + rbox((0, 1.00, -0.54), (0.42, 0.16, 0.06), 0.025, rgb("65743c"), SKIN) + tube([(-0.26, 1.20, -0.38), (0.26, 1.20, -0.38)], 0.075, 10, rgb("c8a060"), SKIN))
    f.arms(gy, dk, right=(-0.56, 0.88, 0.34), left=(0.54, 0.94, 0.42), r=0.10, hr=0.12)
    b = ball((0, 0, 0), 0.17, rgb("8a3ad8"), SKIN, 18, 11)
    for i in range(10):
        y = 1 - 2 * (i + 0.5) / 10
        a = i * 2.4
        k = math.sqrt(1 - y * y)
        b += cone((math.sin(a) * k * 0.15, y * 0.15, math.cos(a) * k * 0.15), (math.sin(a) * k * 0.25, y * 0.25, math.cos(a) * k * 0.25), 0.038, 6, rgb("c89aff"), SKIN)
    f.add(4, b.move(0.56, 1.14, 0.48) + ball((0.56, 1.14, 0.655), (0.05, 0.05, 0.03), rgb("ff4a5a"), GLOW, 9, 5))
    scarf(f, False)
    g = tube([(0, 0.58, -0.28), (-0.12, 0.50, -0.62), (-0.32, 0.70, -0.88), (-0.38, 1.04, -0.90), (-0.30, 1.30, -0.76)], [0.10, 0.19, 0.22, 0.19, 0.03], 14, gy, SKIN, step=9)
    g.f = [(i, dk if int((g.fc(i).y * 1.0 - g.fc(i).z * 0.8) * 6.2) % 2 else c, k) for i, c, k in g.f]
    f.add(6, g)
    f.piv[6] = (0, 0.58, -0.28)
    f.head(gy, r=(0.52, 0.43, 0.44), ears=False, cheeks=0, blush=0)
    h = Geo()
    for s in (-1, 1):
        h += tube([(s * 0.10, 0.03, 0.325), (s * 0.27, 0.01, 0.275), (s * 0.50, -0.13, 0.11)], [0.14, 0.165, 0.02], 12, dk, SKIN)
        h += tube([(s * 0.10, 0.22, 0.36), (s * 0.30, 0.20, 0.30), (s * 0.48, 0.08, 0.14)], [0.06, 0.060, 0.012], 10, lt, SKIN)
        h += tube([(s * 0.12, -0.17, 0.33), (s * 0.32, -0.20, 0.24), (s * 0.52, -0.16, 0.05)], [0.13, 0.115, 0.012], 10, lt, SKIN)
        h += round_ear(s * 0.36, 0.33, -0.02, 0.145, gy, dk, 0.065)
    h += eyes(0.185, 0.045, 0.440, 0.108, iris=rgb("5a8fd0")) + tube([(0, -0.11, 0.32), (0, -0.10, 0.54)], [0.17, 0.09], 12, lt, SKIN) + ball((0, -0.055, 0.60), (0.070, 0.055, 0.05), NOSE, SKIN, 12, 7) + mouth(0.17, -0.20, 0.475, drop=0.045)
    f.h(h)
    c = lathe(spline([(0.0, 0.0), (0.34, 0.0), (0.42, 0.06), (0.38, 0.14), (0.20, 0.18), (0.0, 0.18)], 2), 22, rgb("c8303a"), SKIN) + tube([(0, 0.17, 0), (0.02, 0.24, 0)], 0.022, 6, rgb("c8303a"), SKIN)
    f.spring(c.rot(rx=-6, rz=-14).move(0.08, 0.36, 0.0), (0, 0.36, 0))
    return f


# ==================================================================== EPIC
def ram():
    f = Fig()
    wo, sk, hn = rgb("fff8ec"), rgb("6a5a78"), rgb("ffcf6a")
    stubs(f, sk, 0.17, 0.115)
    feet(f, INK, 0.18, 0.85)
    r = np.random.default_rng(2)
    w = lathe([(0.0, 0.50), (0.32, 0.56), (0.42, 0.76), (0.36, 1.00), (0.0, 1.14)], 16, wo, SKIN, 1.05, 0.95)
    for i in range(38):
        y = 1 - 2 * (i + 0.5) / 38
        a = i * 2.39996
        k = math.sqrt(1 - y * y)
        w += ball((math.sin(a) * k * 0.40, 0.82 + y * 0.30, math.cos(a) * k * 0.36), float(r.uniform(0.115, 0.145)), wo, SKIN, 10, 7)
    f.add(1, fuse(w, 1100, 0.030, 1, 0))
    f.arms(sk, INK, right=(-0.60, 0.94, 0.32), left=(0.56, 0.90, 0.38), r=0.095, hr=0.12)
    s = staff(1.30, rgb("5a4a8a"), 0.040) + plate([(0.05, 0.34), (-0.17, -0.02), (-0.03, -0.02), (-0.08, -0.32), (0.17, 0.09), (0.03, 0.09), (0.13, 0.34)], 0.045, rgb("ffe95a"), GLOW, 0.0, (0, 0.03)).move(0, 1.14, 0) + torus((0, 0.84, 0), 0.07, 0.03, 14, 6, GOLD, METAL)
    f.add(3, s.rot(rx=8, rz=8).move(-0.62, 0.94, 0.36))
    scarf(f)
    f.head(sk, r=(0.42, 0.45, 0.42), ears=False, cheeks=0, blush=0)
    h = eyes(0.165, 0.05, 0.375, 0.105, iris=rgb("ffb01a")) + brows(INK, tilt=22, r=0.036, y=0.215, z=0.38) + ball((0, -0.20, 0.30), (0.22, 0.17, 0.20), mix(sk, WHT, 0.30), SKIN, 16, 10)
    for q in (-1, 1):
        h += ball((q * 0.07, -0.16, 0.485), (0.026, 0.020, 0.018), INK, SKIN, 7, 4)
        P = [(q * (0.34 + 0.30 * math.sin(t * 0.55)), 0.22 + 0.24 * math.cos(t) * (1 - t * 0.075), -0.02 + 0.24 * math.sin(t) * (1 - t * 0.075) * -1 + 0.04 * t) for t in np.linspace(0.2, 5.4, 11)]
        h += horn(1, P, 0.145, hn, None, 6)
        h += tube([(q * 0.38, -0.02, 0.05), (q * 0.56, -0.10, 0.10), (q * 0.66, -0.20, 0.12)], [0.055, 0.08, 0.02], 9, sk, SKIN, flat=0.5)
    h += mouth(0.16, -0.27, 0.465, drop=0.035)
    t = ball((0, 0.30, 0.02), (0.34, 0.24, 0.34), wo, SKIN, 16, 9)
    for i in range(14):
        a = i * 2.4
        k = 0.30 * math.sqrt((i + 0.5) / 14)
        t += ball((math.sin(a) * k, 0.50 - k * k * 1.6, 0.04 + math.cos(a) * k), 0.115, wo, SKIN, 10, 7)
    h += fuse(t, 460, 0.028, 1, 0)
    f.h(h)
    return f


def rabbit():
    f = Fig()
    wh, pk, vi = rgb("fff2f6"), rgb("ff9ab8"), rgb("7a4ae0")
    stubs(f, wh)
    feet(f, wh, 0.19, 1.15)
    f.torso(vi, w=0.96, belt=GOLD, buckle=rgb("ff4a5e"))
    f.add(1, tube([(0, 1.08, 0.30), (0, 0.62, 0.375)], 0.016, 5, GOLD, METAL))
    f.arms(vi, wh, right=(-0.52, 0.92, 0.40), left=(0.56, 0.98, 0.36), r=0.105, hr=0.115)
    g = tube([(0, 0, -0.46), (0, 0, 0.40)], 0.125, 14, rgb("5a6480"), METAL) + torus((0, 0, 0), 0.135, 0.030, 18, 6, GOLD, METAL).rot(rx=90).move(0, 0, 0.42) + torus((0, 0, 0), 0.135, 0.030, 18, 6, GOLD, METAL).rot(rx=90).move(0, 0, -0.48)
    g += lathe([(0.0, 0.0), (0.095, 0.0), (0.09, 0.10), (0.0, 0.26)], 14, rgb("ff4a5e"), SKIN).rot(rx=90).move(0, 0, 0.40) + rbox((0, -0.17, 0.06), (0.06, 0.18, 0.09), 0.02, INK, SKIN)
    f.add(3, g.rot(rx=-10, ry=5).move(-0.50, 1.10, 0.24))
    scarf(f)
    f.head(wh, r=(0.47, 0.44, 0.43), ears=False, cheeks=1.0, blush=0.7)
    h = eyes(0.18, 0.03, 0.385, 0.118, iris=rgb("e0406a")) + brows(rgb("c89aaa"), tilt=18, r=0.030, y=0.205) + ball((0, -0.085, 0.455), (0.050, 0.038, 0.035), rgb("ff7a98"), SKIN, 10, 6)
    for s in (-1, 1):
        h += ball((s * 0.075, -0.155, 0.41), (0.095, 0.070, 0.075), WHT, SKIN, 12, 7)
        h += rbox((s * 0.030, -0.245, 0.435), (0.052, 0.080, 0.03), 0.010, WHT, SKIN)
    h += whiskers(-0.14, 0.42, rgb("e0c0cc"), 0.28)
    h += torus((0, 0.22, -0.01), 0.475, 0.050, 28, 6, INK, SKIN, 1.0, 0.94) + goggles(GOLD, rgb("ffd86a"), 0.255, 0.385, INK, 0.125, 0.155)
    f.h(h)
    e = Geo()
    for s in (-1, 1):
        t = leaf_ear(0.78, 0.150, 0.060, wh) + leaf_ear(0.66, 0.095, 0.050, pk).move(0, 0.05, 0.030)
        e += t.rot(rx=-8, rz=-s * (10 if s < 0 else 22)).move(s * 0.17, 0.34, -0.04)
    f.spring(e, (0, 0.36, 0))
    return f


def turtle():
    f = Fig()
    gr, sh, lt = rgb("7ad88a"), rgb("2f8a5a"), rgb("fff0c0")
    stubs(f, gr, 0.20, 0.155)
    feet(f, gr, 0.22, 1.05, lt)
    f.torso(lt, w=1.12, belly=1.05, d=0.90)
    for y in (0.66, 0.80, 0.94):
        f.add(1, tube([(-0.30, y, 0.30), (0, y - 0.02, 0.375), (0.30, y, 0.30)], 0.012, 5, rgb("d8b878"), SKIN))
    s = ellipsoid((0, 0.84, -0.13), (0.55, 0.50, 0.45), 26, 12, sh, SKIN)
    s.f = [q for q in s.f if s.fc(q[0]).z < -0.02]
    s += torus((0, 0, 0), 0.52, 0.065, 32, 7, lt, SKIN, 1.04, 0.95).rot(rx=90).move(0, 0.84, -0.05)
    for a, r, k in ((0, 0, 0.21), (30, 0.33, 0.16), (90, 0.33, 0.16), (150, 0.33, 0.16), (210, 0.33, 0.16), (270, 0.33, 0.16), (330, 0.33, 0.16)):
        x, y = math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r
        z = -0.13 - 0.45 * math.sqrt(max(0, 1 - (x / 0.55) ** 2 - (y / 0.50) ** 2))
        n = V(x / 0.30, y / 0.25, (z + 0.13) / 0.20).normalized()
        s += aim(plate([(k * math.sin(i * math.pi / 3), k * math.cos(i * math.pi / 3)) for i in range(6)], 0.028, rgb("56c07a"), SKIN, 0.22, None, 0.015), (x, 0.84 + y, z), n)
    f.add(1, s)
    f.arms(gr, gr, right=(-0.60, 0.88, 0.34), left=(0.58, 0.96, 0.38), r=0.115, hr=0.13)
    b = rbox((0, 0, 0), (0.38, 0.27, 0.17), 0.05, WHT, SKIN) + rbox((0, 0, 0.088), (0.17, 0.055, 0.02), 0.008, rgb("ff4a5e"), SKIN) + rbox((0, 0, 0.088), (0.055, 0.17, 0.02), 0.008, rgb("ff4a5e"), SKIN) + tube([(-0.09, 0.13, 0), (-0.07, 0.20, 0), (0.07, 0.20, 0), (0.09, 0.13, 0)], 0.022, 6, rgb("c8303a"), SKIN)
    f.add(3, b.move(-0.62, 0.68, 0.42))
    f.add(1, torus((0, 1.13, 0.0), 0.27, 0.080, 22, 7, WHT, TEAM, 1.05, 0.98) + ball((0.20, 1.07, 0.26), (0.08, 0.07, 0.07), WHT, TEAM, 10, 7))
    f.head(gr, r=(0.48, 0.44, 0.45), ears=False, cheeks=1.0, blush=0.35)
    h = eyes(0.18, 0.05, 0.405, 0.108, iris=rgb("6a4020"), lid=rgb("5ab870")) + brows(rgb("3a8a50"), tilt=-12, r=0.036, y=0.215)
    for q in (-1, 1):
        h += torus((0, 0, 0), 0.125, 0.018, 20, 5, GOLD, METAL).rot(rx=86, ry=q * 12).move(q * 0.18, 0.045, 0.475)
        h += ball((q * 0.035, -0.09, 0.455), 0.013, sh, SKIN, 6, 4)
    h += tube([(-0.06, 0.06, 0.485), (0, 0.075, 0.495), (0.06, 0.06, 0.485)], 0.014, 5, GOLD, METAL) + mouth(0.26, -0.17, 0.44, drop=0.06)
    h += lathe([(0.0, 0.36), (0.31, 0.34), (0.33, 0.42), (0.30, 0.54), (0.0, 0.56)], 22, WHT, SKIN) + rbox((0, 0.45, 0.31), (0.15, 0.048, 0.02), 0.008, rgb("ff4a5e"), SKIN) + rbox((0, 0.45, 0.31), (0.048, 0.15, 0.02), 0.008, rgb("ff4a5e"), SKIN)
    f.h(h)
    return f


def membrane(s, c, inner, L=0.9):
    """A wing of a bat with two fingers."""
    tips = [V(0.26, 0.86, -0.02), V(0.88, 0.52, -0.04), V(0.92, -0.06, -0.04), V(0.52, -0.42, -0.02)]
    root = V(0, 0, 0)
    g = Geo()
    grid = []
    for i in range(3):
        for j in range(4 if i < 2 else 5):
            t = j / 4
            sag = 4 * t * (1 - t)
            e = tips[i].lerp(tips[i + 1], t).lerp(root, 0.20 * sag)
            grid.append([root.lerp(e, u) + V(0, 0, 0.05 * math.sin(math.pi * u)) for u in (0, 0.35, 0.7, 1)])
    for side in (1, -1):
        base = len(g.v)
        for col in grid:
            g.v += [V(s * p.x * L, p.y * L, p.z + 0.010 * side) for p in col]
        for i in range(len(grid) - 1):
            for k in range(3):
                a, b, e, d = base + i * 4 + k, base + i * 4 + 4 + k, base + i * 4 + 5 + k, base + i * 4 + k + 1
                g.f.append((((a, b, e, d) if (side > 0) == (s > 0) else (d, e, b, a)), inner if side > 0 else c, SKIN))
    for q in tips:
        g += tube([root, V(s * q.x * L * 0.55, q.y * L * 0.62, 0.05), V(s * q.x * L, q.y * L, q.z)], [0.050, 0.036, 0.010], 7, c, SKIN)
    return g


def bat():
    f = Fig()
    vi, dk, pk = rgb("8a5ad8"), rgb("4a2c8a"), rgb("ffa8d0")
    stubs(f, vi, 0.15, 0.10)
    feet(f, dk, 0.16, 0.80)
    f.torso(vi, w=0.92)
    belly(f, rgb("d8c0ff"), 0.86, 0.22, 0.26, 0.18)
    for s in (-1, 1):
        f.add(3 if s < 0 else 4, membrane(s, dk, rgb("c070ff"), 0.92).rot(ry=s * 16, rx=-8).move(s * 0.30, 1.0, -0.06))
    f.add(1, plate([(-0.17, 0.06), (0, -0.01), (0.17, 0.06), (0.17, -0.10), (0, -0.03), (-0.17, -0.10)], 0.035, rgb("ff4a6a"), SKIN, 0.1, (0, 0)).move(0, 1.04, 0.33))
    f.add(1, torus((0, 1.13, 0.0), 0.27, 0.075, 22, 7, WHT, TEAM, 1.05, 0.98))
    f.head(vi, r=(0.51, 0.43, 0.44), ears=False, cheeks=0.5, blush=0)
    h = eyes(0.195, 0.05, 0.395, 0.130, iris=rgb("ffd21a"), lid=dk, tilt=6) + brows(dk, tilt=24, r=0.036, y=0.245, z=0.41)
    h += ball((0, -0.075, 0.455), (0.060, 0.045, 0.04), pk, SKIN, 10, 6) + ball((0, -0.17, 0.39), (0.17, 0.085, 0.07), rgb("3a1c50"), SKIN, 14, 7)
    for s in (-1, 1):
        h += cone((s * 0.085, -0.115, 0.455), (s * 0.082, -0.215, 0.465), 0.027, 7, WHT, SKIN)
        h += (leaf_ear(0.62, 0.25, 0.070, vi) + leaf_ear(0.50, 0.17, 0.055, pk).move(0, 0.04, 0.035)).rot(rz=-s * 30).move(s * 0.30, 0.18, -0.03)
    h += lock([(0.0, 0.40, 0.18), (0.10, 0.46, 0.32), (0.16, 0.32, 0.43)], 0.085, dk) + lock([(-0.04, 0.40, 0.18), (-0.08, 0.44, 0.33), (-0.06, 0.32, 0.45)], 0.075, dk)
    f.h(h)
    return f


# =============================================================== LEGENDARY
def cat():
    f = Fig()
    or_, wh, dk = rgb("ffa24a"), rgb("fff6e8"), rgb("c86a22")
    nv, rd = rgb("2f3a78"), rgb("d8303a")
    f.legs(rgb("f0e4c8"), INK)
    f.torso(WHT, w=1.0, belt=INK)
    n, rows = 21, ((0.49, 0.42), (0.465, 0.56), (0.44, 0.74), (0.42, 0.90), (0.375, 1.06), (0.27, 1.17))
    aa = np.linspace(0.62, 2 * math.pi - 0.62, n)
    out = [[V(math.sin(a) * r * 1.04, y, math.cos(a) * r * 0.94) for a in aa] for r, y in rows]
    ins = [[V(p.x * 0.94, p.y, p.z * 0.94) for p in r] for r in out]
    f.add(1, loft([o + i[::-1] for o, i in zip(out, ins)], nv, SKIN, cap0=True, cap1=True))
    for k in (0, -1):
        f.add(1, tube([r[k] for r in out], 0.026, 6, GOLD, METAL) + merge(*[ball(tuple(out[i][k] + V((-1 if k == 0 else 1) * -0.075, 0.03, -0.005)), 0.030, GOLD, METAL, 8, 5) for i in (1, 2, 3)]))
    f.add(1, tube(out[0], 0.022, 6, GOLD, METAL))
    f.arms(nv, or_, right=(-0.60, 0.96, 0.34), left=(0.56, 0.96, 0.38), r=0.125, hr=0.12)
    for s, p, d in ((-1, (-0.555, 0.955, 0.25), (-0.22, 0, 0.4)), (1, (0.52, 0.965, 0.29), (0.18, 0, 0.4))):
        f.add(3 if s < 0 else 4, cuff(p, d, 0.125, 0.045, rd, SKIN, 14))
    f.add(3, sword(0.80, 0.085, guard=GOLD, curve=-0.10).rot(rx=-10, rz=22).move(-0.62, 0.98, 0.38))
    t = tube([(0, 0, -0.06), (0, 0, 0.16)], 0.062, 10, LEATHER, SKIN) + tube([(0, 0, 0.14), (0, 0, 0.34)], 0.050, 10, GOLD, METAL) + torus((0, 0, 0), 0.055, 0.018, 12, 5, GOLD, METAL).rot(rx=90).move(0, 0, 0.35)
    f.add(4, t.rot(rx=-16).move(0.57, 1.04, 0.40))
    scarf(f, False)
    g = tube([(0, 0.56, -0.26), (0.06, 0.46, -0.54), (0.26, 0.60, -0.76), (0.34, 0.96, -0.74), (0.24, 1.24, -0.66), (0.34, 1.42, -0.60)], [0.085, 0.085, 0.082, 0.080, 0.078, 0.055], 11, or_, SKIN, step=10)
    g.f = [(i, dk if int((g.fc(i).y - g.fc(i).z * 0.9) * 7) % 2 else c, k) for i, c, k in g.f]
    f.add(6, g)
    f.piv[6] = (0, 0.56, -0.26)
    f.head(or_, r=(0.52, 0.43, 0.44), ears=False, cheeks=0, blush=0)
    h = Geo()
    for s in (-1, 1):
        h += ball((s * 0.095, -0.145, 0.405), (0.130, 0.100, 0.100), wh, SKIN, 14, 9) + leaf_ear(0.34, 0.16, 0.06, or_, PINK).rot(rz=-s * 40).move(s * 0.34, 0.16, -0.04)
        for k in (0, 1):
            h += tube([(s * 0.49, -0.02 - k * 0.10, 0.10), (s * 0.40, -0.04 - k * 0.09, 0.27)], [0.028, 0.008], 6, dk, SKIN)
    h += eye(0.19, 0.04, 0.395, 0.120, rgb("3fd06a")) + ball((-0.19, 0.04, 0.395), (0.135, 0.130, 0.05), INK, SKIN, 16, 8) + torus((0, 0.10, -0.01), 0.49, 0.020, 28, 5, INK, SKIN, 1.02, 0.92).rot(rz=-14)
    h += ball((0, -0.075, 0.485), (0.055, 0.040, 0.035), rgb("ff7a88"), SKIN, 10, 6) + mouth(0.17, -0.185, 0.475, drop=0.035) + whiskers(-0.14, 0.44, WHT, 0.34) + brows(dk, tilt=14, r=0.036, y=0.20)
    N = 45
    an = np.linspace(0, 2 * math.pi, N + 1)[:-1]

    def brim(k, off):
        t_ = smooth(0.40, 0.70, k)
        q = []
        for a in an:
            e = 0.5 + 0.5 * math.cos(3 * a)
            r = k * (1 - 0.30 * t_ * (1 - e) ** 0.8 + 0.16 * t_ * e)
            y = 0.24 + 0.04 * t_ + t_ * (0.32 * (1 - e) ** 0.7 + 0.10 * e)
            q.append(V(math.sin(a) * (r + off), y + off * 0.4, math.cos(a) * (r + off) * 0.96))
        return q
    ks = (0.42, 0.54, 0.65, 0.72)
    lo, hi = [brim(k, 0.0) for k in ks], [brim(k, -0.022) for k in ks[::-1]]
    w = loft(lo + hi, rd, SKIN) + loop([(p + q) / 2 for p, q in zip(lo[-1], hi[0])], 0.032, GOLD, METAL, 6, (0, 0.5, 0))
    w += lathe(spline([(0.46, 0.21), (0.44, 0.38), (0.36, 0.54), (0.18, 0.62), (0.0, 0.63)], 2), 24, rd, SKIN) + skull(0.62, WHT).rot(rx=-14).move(0, 0.43, 0.53)
    h += w.rot(rx=-6, pivot=(0, 0.3, 0)).move(0, 0.05, 0)
    f.h(h)
    fe = feather(0.66, 0.11, 0.03, WHT).rot(rx=-46, rz=-34).move(0.30, 0.46, -0.10)
    f.spring(fe, (0.3, 0.46, -0.1))
    return f


def octopus():
    f = Fig()
    pk, lt, dk = rgb("e85ac8"), rgb("ffc0ec"), rgb("8a2a90")
    b = ball((0, 0.92, 0), (0.33, 0.28, 0.30), pk, SKIN, 20, 12)
    sucker = []
    for i in range(8):
        a = math.radians(i * 45 + 22)
        r = 0.62 + 0.08 * (i % 2)
        P = [(math.sin(a) * 0.20, 0.82, math.cos(a) * 0.18), (math.sin(a) * 0.44, 0.60, math.cos(a) * 0.40), (math.sin(a + 0.25) * r, 0.42, math.cos(a + 0.25) * r * 0.9), (math.sin(a + 0.60) * (r + 0.12), 0.44, math.cos(a + 0.60) * (r + 0.06)), (math.sin(a + 0.85) * r, 0.56, math.cos(a + 0.85) * r * 0.9)]
        b += tube(P, [0.13, 0.115, 0.095, 0.070, 0.015], 11, pk, SKIN)
        sucker += [ball((P[2][0] * 1.02, 0.385, P[2][2] * 1.02), (0.050, 0.03, 0.05), lt, SKIN, 8, 5)]
    f.add(1, fuse(b, 1500, 0.030, 2, 0, tint=lambda p, n, c: mix(c, lt, smooth(0.3, -0.6, n.y))))
    f.arms(pk, pk, right=(-0.60, 1.02, 0.32), left=(0.60, 1.06, 0.34), r=0.095, hr=0.105, fist=False)
    f.add(4, ball((0.64, 1.28, 0.38), 0.185, rgb("2a1050"), SKIN, 18, 11) + torus((0, 0, 0), 0.235, 0.022, 24, 5, rgb("ff9af0"), GLOW).rot(rx=66, rz=20).move(0.64, 1.28, 0.38) + ball((0.58, 1.34, 0.53), 0.036, WHT, GLOW, 7, 4))
    f.add(1, torus((0, 1.13, 0.0), 0.30, 0.080, 22, 7, WHT, TEAM, 1.05, 0.98))
    f.head(pk, r=(0.52, 0.50, 0.48), ears=False, cheeks=0.8, blush=0.4, p=2.1)
    h = ball((0, 0.24, -0.10), (0.50, 0.46, 0.50), pk, SKIN, 24, 13)
    h += eyes(0.195, -0.02, 0.415, 0.125, iris=rgb("7a2ae0"), lid=rgb("c03aa8")) + brows(dk, tilt=10, r=0.034, y=0.175, z=0.44)
    h += torus((0, -0.21, 0.455), 0.060, 0.030, 14, 6, dk, SKIN).rot(rx=78, pivot=(0, -0.21, 0.455))
    for x, y, z, r in ((0.30, 0.50, 0.22, 0.07), (-0.24, 0.58, 0.16, 0.055), (-0.38, 0.42, 0.14, 0.045), (0.08, 0.66, 0.12, 0.045)):
        h += ball((x, y, z), (r, r * 0.8, r * 0.7), lt, SKIN, 10, 6)
    f.h(h)
    c = Geo()  # a small crown of coral
    for i in range(5):
        a = i * 1.2566
        c += tube([(math.sin(a) * 0.15, 0.66, -0.06 + math.cos(a) * 0.15), (math.sin(a) * 0.20, 0.84, -0.06 + math.cos(a) * 0.20)], [0.050, 0.022], 8, GOLD, METAL) + ball((math.sin(a) * 0.205, 0.87, -0.06 + math.cos(a) * 0.205), 0.036, rgb("6af0ff"), GLOW, 8, 5)
    f.spring(c + torus((0, 0.67, -0.06), 0.155, 0.040, 20, 6, GOLD, METAL), (0, 0.64, -0.05))
    return f


def dragon():
    f = Fig()
    rd, yl, dk, or_ = rgb("ff4a32"), rgb("ffe09a"), rgb("b02420"), rgb("ff9a3a")
    b = lathe(spline([(0.0, 0.42), (0.32, 0.45), (0.43, 0.62), (0.44, 0.80), (0.36, 1.00), (0.26, 1.14), (0.0, 1.22)], 2), 24, rd, SKIN, 1.0, 0.94)
    for s in (-1, 1):
        b += ball((s * 0.27, 0.51, 0.05), (0.19, 0.21, 0.24), rd, SKIN, 16, 10) + ball((s * 0.29, 0.41, 0.19), (0.145, 0.07, 0.16), rd, SKIN, 14, 8)
    f.add(1, fuse(b, 700, 0.030, 3))
    for s in (-1, 1):
        for k in (-1, 0, 1):
            f.add(1, cone((s * 0.29 + k * 0.085, 0.41, 0.31), (s * 0.29 + k * 0.10, 0.375, 0.44), 0.040, 7, BONE, SKIN))
    for i in range(5):
        f.add(1, ellipsoid((0, 0.52 + i * 0.125, (0.31, 0.365, 0.36, 0.31, 0.24)[i]), ((0.25, 0.29, 0.28, 0.24, 0.18)[i], 0.075, 0.08), 16, 7, mix(rgb("f2b45a"), yl, i / 4), SKIN))
    f.arms(rd, rd, right=(-0.52, 0.88, 0.40), left=(0.52, 0.92, 0.42), r=0.115, hr=0.12)
    f.add(4, flame(rgb("ff7a1a"), rgb("fff07a"), 0.42, 0.14).move(0.54, 1.04, 0.46))
    for s in (-1, 1):
        f.add(3 if s < 0 else 4, membrane(s, dk, or_, 0.86).rot(ry=s * 24, rx=-10).move(s * 0.20, 1.02, -0.28))
    t = tube([(0, 0.58, -0.28), (0.10, 0.46, -0.54), (0.40, 0.44, -0.66), (0.60, 0.62, -0.56)], [0.22, 0.155, 0.095, 0.03], 12, rd, SKIN) + plate([(0, 0.22), (0.14, 0.03), (0.05, -0.02), (0, -0.11), (-0.05, -0.02), (-0.14, 0.03)], 0.028, or_, SKIN, 0.15, (0, 0.04), 0.02).rot(rz=-30).move(0.64, 0.72, -0.54)
    f.add(6, t)
    f.piv[6] = (0, 0.58, -0.28)
    f.add(1, torus((0, 1.14, 0.0), 0.27, 0.080, 22, 7, WHT, TEAM, 1.05, 0.98))
    f.head(rd, r=(0.50, 0.44, 0.45), ears=False, cheeks=0, blush=0)
    m = ball((0, -0.12, 0.36), (0.32, 0.19, 0.29), rd, SKIN, 20, 12, 2.4) + ball((0, 0.05, 0.34), (0.13, 0.12, 0.22), rd, SKIN, 14, 9)
    for s in (-1, 1):
        m += torus((0, 0, 0), 0.055, 0.032, 12, 6, dk, SKIN).rot(rx=38, rz=-s * 18).move(s * 0.13, 0.03, 0.575)
    h = fuse(m, 520, 0.024, 3) + ball((0, -0.25, 0.31), (0.29, 0.11, 0.27), yl, SKIN, 18, 8, 2.3)
    for s in (-1, 1):
        h += eye(s * 0.21, 0.16, 0.365, 0.125, rgb("ffb01a"), lid=dk) + cone((s * 0.17, -0.18, 0.585), (s * 0.17, -0.30, 0.60), 0.034, 7, WHT, SKIN)
        h += horn(s, [(0.27, 0.30, -0.06), (0.42, 0.54, -0.16), (0.44, 0.78, -0.18), (0.36, 0.94, -0.12)], 0.115, BONE, GOLD, 4) + leaf_ear(0.34, 0.13, 0.05, rd, or_).rot(rz=-s * 74).move(s * 0.42, 0.04, -0.06)
    h += brows(dk, tilt=24, r=0.050, y=0.31, z=0.375)
    f.h(h)
    c = Geo()
    for i in range(5):
        a = math.radians(-26 + i * 31)
        p = V(0, math.cos(a) * 0.40, -math.sin(a) * 0.41)
        L = (0.20, 0.28, 0.30, 0.24, 0.18)[i]
        c += loft([ring(p.x, p.y, p.z, 0.048, 0.105, 8), ring(p.x, p.y + math.cos(a) * L, p.z - math.sin(a) * L - 0.05, 0.0, 0.0, 8)], or_, SKIN)
    f.spring(c.oriented(), (0, 0.4, 0))
    return f


LIST = [(n, globals()[n]) for n in ("walrus", "hedgehog", "owl", "mole", "hen", "frog", "fox", "bear", "penguin", "beaver", "raccoon", "ram", "rabbit", "turtle", "bat", "cat", "octopus", "dragon")]
