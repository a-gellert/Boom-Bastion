"""The flying islands: hewn stone in layers, a cap of grass, sand or snow that hangs over the edge, roots and vines, crystals underneath in the colour of the team.
i_*: the ground of a shelter, x from -5 to 5, the top at y = 0, the shelter stands at z from -0.5 to 0.5; f_*: landmarks far away, p_*: plain islets."""
from figure import *  # noqa: F403
from mathutils import noise as mnoise

W_ = (1.0, 1.0, 1.0)
CARVED = 30  # stones: the angle that stays sharp


def limb(pts, radii, n=7, color=W_, code=SKIN, step=26):
    """A bent tube with few sides: trunks, roots, stems."""
    pts = [Vector(p) for p in pts]
    radii = list(radii) if isinstance(radii, (list, tuple)) else [radii] * len(pts)
    pts, radii = bend(pts, radii, step)
    return G.tube(pts, radii, n, color, code)


def nub(c, size, color, seed=0):
    """A small stone without cut edges."""
    return rock(c, size, color, MATTE, seed, 0, 0.16, 25, 9)


def matt(g):
    g.f = [(i, c, MATTE if k == SKIN else k) for i, c, k in g.f]
    return g


def nz(x, y=0.0, z=0.0, s=1.0):
    return mnoise.noise(Vector((x * s, y * s, z * s)))


def recolor(g, fn):
    """fn(point, colour) -> colour for every face or corner; the glowing ones stay."""
    f = []
    for idx, c, k in g.f:
        if k in (GLOW, TGLOW):
            f.append((idx, c, k))
        elif isinstance(c, list):
            f.append((idx, [fn(g.v[i], q) for i, q in zip(idx, c)], k))
        else:
            f.append((idx, fn(g.fc(idx), c), k))
    g.f = f
    return g


# ================================================================== STONE
LAYERS = [  # y of the middle, height, half width, half depth, how square, how many, width of a stone
    (-0.62, 1.05, 4.55, 1.45, 5.0, 14, 1.12),
    (-1.42, 1.35, 3.85, 1.20, 3.0, 11, 1.22),
    (-2.35, 1.60, 2.75, 0.90, 2.4, 8, 1.16),
    (-3.25, 1.65, 1.60, 0.55, 2.2, 4, 1.00),
    (-4.15, 1.70, 0.55, 0.25, 2.0, 2, 0.85),
]


def body(cols, deep, seed, layers=LAYERS, n=15, loose=6, accent=None, cut=0.045):
    r = np.random.default_rng(seed)
    u = lambda a, b: float(r.uniform(a, b))
    g = Geo()
    for li, (y, h, hx, hz, sq, cnt, w) in enumerate(layers):
        for i in range(cnt):
            a = math.radians(-104 + 208 * (i + 0.5 + u(-0.22, 0.22)) / cnt)
            s, c = math.sin(a), math.cos(a)
            x, z = hx * math.copysign(abs(s) ** (2 / sq), s), hz * math.copysign(abs(c) ** (2 / sq), c)
            hh = h * u(0.82, 1.25)
            col = mix(cols[int(r.integers(len(cols)))], W_, u(0, 0.06))
            if accent and r.random() < 0.16:
                col = accent
            q = rock((0, 0, 0), (w * u(0.85, 1.25), hh, w * u(0.8, 1.05)), col, SKIN, seed * 100 + li * 20 + i, cut, 0.12, 7, n)
            top = hh / 2
            q.deform(lambda v: V(v.x * lerp(0.62, 1.05, clamp(v.y / hh + 0.5)), v.y, v.z * lerp(0.62, 1.05, clamp(v.y / hh + 0.5))))
            g += q.move(x + u(-0.08, 0.08), y - (hh - h) / 2 + u(-0.10, 0.10), z - 0.30)
    core = Geo()
    for y, h, hx, hz, sq, cnt, w in layers:
        core += ellipsoid((0, y, -0.45), (hx * 0.98, h * 0.72, max(0.3, hz * 0.95)), 14, 6, shade(cols[0], 0.55), SKIN, power=3.0, vpower=2.4)
    core.deform(lambda v: V(v.x, min(v.y, -0.22), v.z))
    g += core
    recolor(g, lambda p, c: mix(shade(c, 0.98 + 0.10 * nz(p.x, p.y * 2.2, p.z, 0.9)), deep, smooth(-0.9, -4.6, p.y) * 0.80))
    unseen(g.oriented())
    for i in range(loose):  # crumbs that fly along with the island
        a = u(-1, 1)
        y = -1.9 - 2.2 * (1 - abs(a)) * u(0.4, 1.0) - u(0, 0.5)
        s = u(0.13, 0.34)
        g += nub((a * 4.3 + u(-0.3, 0.3), y, u(-0.2, 1.0)), (s, s * 1.2, s), mix(cols[i % len(cols)], deep, 0.35), seed + i * 7).oriented()
    return matt(g)


def cap(lip, low, seed, drip=0.42, hx=4.85, hz=1.70, tris=2300, patch=None, path=None, thick=0.10):
    """What lies on the stone and hangs over its edge."""
    r = np.random.default_rng(seed + 50)
    u = lambda a, b: float(r.uniform(a, b))
    e = Geo()

    def hang(x0, z0, x1, z1, i):
        k = 0.45 + 0.95 * abs(nz(i * 0.37, seed)) * 2.0 + u(-0.18, 0.18)
        L = drip * max(0.25, k)
        return tube([(x0, 0.0, z0), (x1, -0.055, z1), (x1 + u(-0.05, 0.05), -0.10 - L, z1 - 0.02)], [0.15, 0.165, 0.050], 7, lip, SKIN)
    n = 50
    for i in range(n):
        x = -hx + 0.10 + 2 * (hx - 0.10) * i / (n - 1)
        z = hz - 0.34 * abs(x / hx) ** 6 + 0.06 * nz(x, seed, 0, 1.4)
        e += hang(x, z - 0.17, x, z, i)
    for s in (-1, 1):
        for i in range(12):
            z = -2.0 + (hz + 1.6) * i / 11
            e += hang(s * (hx - 0.18), z, s * (hx + 0.02), z, i + 60 * s)
    e += rbox((0, -0.05, (hz - 2.35) / 2), (hx * 2 - 0.05, thick + 0.06, hz + 2.30), 0.05, lip, SKIN)

    def tint(p, nrm, c):
        k = 0.5 + 0.9 * nz(p.x, 0, p.z, 0.85)
        q = mix(lip, shade(lip, 0.80), clamp(k) * 0.7) if p.y > -0.09 else lip
        if patch and p.y > -0.05:
            q = mix(q, patch, smooth(0.10, 0.34, nz(p.x + 9, 3, p.z, 1.25)) * 0.65)
        if path and p.y > -0.04:
            q = mix(q, path, smooth(0.62, 0.30, abs(p.z - 0.72 - 0.10 * math.sin(p.x * 1.4))) * smooth(-0.35, 0.10, nz(p.x, 7, p.z, 2.2)) * 0.80)
        return mix(low, mix(q, W_, 0.10 * smooth(0.6, 1.0, nrm.y)), smooth(-0.10 - drip * 1.1, -0.02, p.y))
    q = fuse(e, tris, 0.070, 1, 0, tint=tint)
    q.deform(lambda v: V(v.x, min(v.y, 0.012) if v.y > -0.06 else v.y, v.z))
    q.f = [f for f in q.f if not (q.fc(f[0]).y < -0.12 and q.fc(f[0]).z < hz - 0.75 and abs(q.fc(f[0]).x) < hx - 0.5)]  # its underside lies on the stone
    return matt(q)


# ================================================================== GREENERY
def front(g):
    """Open pieces look at the player: the light is baked on that side."""
    out = []
    for idx, c, k in g.f:
        n = (g.v[idx[1]] - g.v[idx[0]]).cross(g.v[idx[2]] - g.v[idx[0]])
        out.append((idx, c, k) if n.z + n.y * 0.6 >= 0 else (idx[::-1], c[::-1] if isinstance(c, list) else c, k))
    g.f = out
    return g


def blade(p, d, L, w, c0, c1):
    """One blade: a thin pyramid, darker at the root."""
    p, d = Vector(p), Vector(d).normalized()
    s = d.cross(V(0, 0, 1))
    s = s.normalized() if s.length > 1e-3 else V(1, 0, 0)
    f = s.cross(d)
    g = Geo()
    g.v = [p - s * w, p + s * w, p + f * w * 0.7, p + d * L]
    g.f = [((0, 2, 3), [c0, c0, c1], MATTE), ((2, 1, 3), [c0, c0, c1], MATTE)]
    return front(g)


def tuft(x, z, s, c, r, n=6, y=0.0):
    g = Geo()
    for i in range(n):
        a = (i + 0.5) / n * 2 - 1
        g += blade((x + a * 0.075 * s, y - 0.01, z + float(r.uniform(-0.05, 0.05)) * s), (a * 0.75 + float(r.uniform(-0.15, 0.15)), 1.0, float(r.uniform(-0.25, 0.35))), s * 0.30 * float(r.uniform(0.7, 1.2)) * (1.1 - 0.4 * abs(a)), 0.026 * s, shade(c, 0.72), mix(c, rgb("f6ffa0"), 0.28))
    return g


def leaflet(p, d, L, w, c, up=(0, 0, 1)):
    """A leaf: a flat diamond with a rib."""
    p, d = Vector(p), Vector(d).normalized()
    n = Vector(up) - d * Vector(up).dot(d)
    n = n.normalized() if n.length > 1e-3 else V(0, 1, 0)
    s = d.cross(n)
    m = p + d * L * 0.42
    g = Geo()
    g.v = [p, m - s * w, p + d * L, m + s * w, m + n * w * 0.35]
    lt, dk = mix(c, W_, 0.10), shade(c, 0.88)
    g.f = [((0, 4, 1), dk, MATTE), ((1, 4, 2), lt, MATTE), ((2, 4, 3), lt, MATTE), ((3, 4, 0), dk, MATTE)]
    return front(g)


def vine(x, z, L, c, r, stem=rgb("4a7a34"), y=-0.10, bloom=None, code=SKIN):
    n = max(3, int(L / 0.22))
    sw = float(r.uniform(-0.12, 0.12))
    P = [(x + sw * math.sin(i / n * 3.0) + 0.02 * math.sin(i * 2.1), y - L * i / n, z + 0.06 - 0.28 * smooth(0.3, 1.0, i / n) * 0.6) for i in range(n + 1)]
    g = G.tube(P, [0.022] * n + [0.010], 3, stem, MATTE)
    for i in range(1, n + 1):
        for s in (-1, 1):
            if r.random() < 0.88:
                k = 1.15 - 0.55 * i / n
                g += leaflet(P[i], (s * 0.9, -0.55 + float(r.uniform(-0.2, 0.2)), 0.35), 0.17 * k, 0.062 * k, mix(c, rgb("f4ff90"), 0.22 * float(r.random())), (0, 0.3, 1))
        if bloom and i % 3 == 1:
            g += G.ellipsoid((P[i][0] + 0.05, P[i][1], P[i][2] + 0.05), (0.055, 0.055, 0.04), 6, 3, bloom, code)
    return g


def root(x, y, z, L, r, c, w=0.075):
    s = float(r.uniform(-0.35, 0.35))
    return limb([(x, y + 0.25, z - 0.25), (x + 0.02, y, z + 0.03), (x + s * 0.4, y - L * 0.45, z + 0.02), (x + s, y - L, z - 0.12)], [w, w * 0.95, w * 0.6, w * 0.15], 5, c, MATTE, 40)


def tree(x, z, s, c, r, trunk=rgb("8a5a38"), light=rgb("f4ff8a"), lean=0.0, tris=300, leaves=56, balls_=13, wide=1.0):
    """A crown of clumps with separate leaves on it, a trunk with roots and branches."""
    u = lambda a, b: float(r.uniform(a, b))
    top = V(lean, 1.12, 0)
    g = limb([(0, -0.03, 0), (0.05 - lean * 0.2, 0.35, 0), (lean * 0.55, 0.78, 0), tuple(top)], [0.19, 0.125, 0.105, 0.08], 9, trunk, SKIN)
    for a in range(5):
        q = a * 1.2566 + 0.4
        g += limb([(math.sin(q) * 0.05, 0.16, math.cos(q) * 0.05), (math.sin(q) * 0.20, 0.03, math.cos(q) * 0.20), (math.sin(q) * 0.33, -0.05, math.cos(q) * 0.33)], [0.075, 0.055, 0.015], 4, shade(trunk, 0.92), SKIN, 60)
    for sd, y in ((-1, 0.62), (1, 0.78)):
        g += limb([(lean * 0.4, y, 0), (sd * 0.24 + lean * 0.5, y + 0.22, 0.05), (sd * 0.42 + lean, y + 0.52, 0.05)], [0.06, 0.048, 0.03], 5, trunk, SKIN, 50)
    b = Geo()
    for i in range(balls_):
        k = 1 - 1.85 * (i + 0.5) / balls_
        q = i * 2.4 + 0.5
        w = math.sqrt(max(0, 1 - k * k))
        b += ball((math.sin(q) * w * 0.52 * wide + lean, 1.46 + k * 0.40, math.cos(q) * w * 0.42), u(0.23, 0.35), c, SKIN, 11, 7)
    b += ball((lean, 1.44, 0), (0.46 * wide, 0.36, 0.38), c, SKIN, 12, 8)
    lo, hi = shade(c, 0.62), mix(c, light, 0.46)
    tint = lambda p, n, q: mix(mix(lo, c, smooth(0.95, 1.45, p.y)), hi, smooth(0.0, 0.95, n.y * 0.7 - n.x * 0.35 + n.z * 0.2) * smooth(1.10, 1.90, p.y))
    crown = matt(fuse(b, tris, 0.065, 0, 0, tint=tint))
    bv = bvh_of([crown])
    out = Geo()
    for i in range(leaves):
        k = 1 - 2 * (i + 0.5) / leaves
        q = i * 2.399963
        w = math.sqrt(1 - k * k)
        d = V(math.sin(q) * w, k, math.cos(q) * w)
        if d.z < -0.55:
            continue
        o = V(lean, 1.46, 0)
        hit, nn, _, _ = bv.ray_cast(o + d * 2.0, -d)
        if hit is None:
            continue
        t = (d + V(u(-0.6, 0.6), u(-0.7, 0.3), u(-0.3, 0.5))).normalized()
        out += leaflet(hit - d * 0.03, t, u(0.15, 0.23), u(0.055, 0.078), mix(tint(hit, d, c), light, u(0, 0.22)), d)
    return (g + crown + out).scale(s).move(x, 0, z)


def pine(x, z, s, c, r, snow=None, tiers=4):
    g = tube([(0, -0.03, 0), (0, 0.6, 0)], [0.14, 0.09], 8, rgb("6e4a34"), SKIN)
    for i in range(tiers):
        k = 1 - i / (tiers + 0.4)
        y = 0.34 + i * 0.36
        n = 11
        ph = i * 0.31

        def cone_(r0, dy, col0, col1, h):
            q = Geo()
            q.v = [V(0, y + h, 0)]
            for j in range(n * 2):  # a star: the paws of the branches hang
                a = ph + math.pi * j / n
                m = r0 * k * (1.0 if j % 2 == 0 else 0.70) * (1 + 0.08 * nz(j * 1.7, i, s))
                q.v.append(V(math.sin(a) * m, y + dy + (-0.10 if j % 2 == 0 else 0.03) * k, math.cos(a) * m))
            q.v.append(V(0, y + dy + 0.14, 0))
            m = n * 2
            q.f = [((0, 1 + j, 1 + (j + 1) % m), [col1, col0, col0], SKIN) for j in range(m)] + [((m + 1, 1 + (j + 1) % m, 1 + j), shade(col0, 0.6), SKIN) for j in range(m)]
            return q
        g += cone_(0.62, 0.0, shade(c, 0.72), mix(c, W_, 0.10), 0.66)
        if snow:
            g += cone_(0.47, 0.105, snow, snow, 0.665)
    return g.scale(s).move(x, 0, z)


def bush(x, z, s, c, r, light=rgb("f4ff8a"), berry=None):
    b = merge(*[ball((math.sin(i * 1.3) * 0.30, 0.15 + 0.12 * (i % 2), math.cos(i * 1.3) * 0.20), 0.22, c, SKIN, 10, 7) for i in range(6)])
    tint = lambda p, n, q: mix(shade(c, 0.62), mix(c, light, 0.34 * smooth(0.0, 1.0, n.y)), smooth(-0.02, 0.38, p.y))
    g = matt(fuse(b, 130, 0.06, 0, 0, tint=tint))
    for i in range(22):
        a, k = i * 2.4, (i + 0.5) / 22
        d = V(math.sin(a) * math.sqrt(1 - k * k), k, abs(math.cos(a)) * math.sqrt(1 - k * k))
        g += leaflet((d.x * 0.46, 0.06 + d.y * 0.40, d.z * 0.34), (d.x, d.y + 0.2, d.z), 0.16, 0.055, mix(c, light, 0.35 * float(r.random())), tuple(d))
        if berry and i % 4 == 0:
            g += ball((d.x * 0.52, 0.10 + d.y * 0.42, d.z * 0.42), 0.042, berry, SKIN, 7, 5)
    return g.scale(s).move(x, 0, z)


def flower(x, z, s, c, r, mid=rgb("ffe04a")):
    h = 0.20 * float(r.uniform(0.8, 1.3))
    g = G.tube([(0, 0, 0), (0.02, h, 0)], [0.013, 0.013], 3, rgb("4a9a34"), MATTE)
    for i in range(5):
        a = i * 1.2566
        g += leaflet((0.02, h, 0.0), (math.sin(a), math.cos(a) * 0.85, 0.45), 0.095, 0.040, c, (0, 0, 1))
    return (g + G.ellipsoid((0.02, h, 0.03), (0.030, 0.030, 0.030), 5, 3, mid, SKIN)).scale(s).move(x, 0, z)


def pebbles(r, n, cols, z=(0.75, 1.45), s=(0.10, 0.26)):
    g = Geo()
    for i in range(n):
        q = float(r.uniform(*s))
        x = float(r.uniform(-4.6, 4.6))
        g += nub((x, q * 0.16, float(r.uniform(*z))), (q * 1.4, q * 0.8, q), cols[i % len(cols)], i * 13 + 5)
    return g


def cluster(x, y, z, turn, s, r, n=6, c=W_, code=None, stone=None):
    """A bunch of crystals that grows out of the stone; turn: degrees from straight down, to the right."""
    g = Geo()
    if stone:
        for i in range(3):
            g += nub((-0.18 + 0.18 * i, 0.10, 0.02), (0.30, 0.26, 0.30), stone, i + int(x * 10) % 50)
    for i in range(n):
        a = (i / (n - 1) - 0.5) * 2 if n > 1 else 0
        L = (0.95 - 0.52 * abs(a)) * float(r.uniform(0.62, 1.28))
        w = 0.105 * float(r.uniform(0.85, 1.25)) * (1 - 0.25 * abs(a))
        k = loft([ring(0, 0.10, 0, w * 0.7, w * 0.7, 6), ring(0, -L * 0.70, 0, w, w, 6), ring(0, -L, 0, 0.0, 0.0, 6)], c, TGLOW if code is None else code, cap0=True)
        g += k.rot(rz=a * 40 + float(r.uniform(-6, 6)), rx=float(r.uniform(-28, 8))).move(a * 0.17, 0, float(r.uniform(-0.05, 0.10)))
    return g.scale(s).rot(rz=turn).move(x, y, z)


def lantern(x, z, h=0.95, wood=rgb("6a4630"), glow=rgb("ffd27a"), s=1.0, side=1):
    g = tube([(0, -0.02, 0), (0.0, h, 0)], [0.05, 0.036], 6, wood, SKIN) + tube([(0, h - 0.10, 0), (side * 0.16, h + 0.02, 0), (side * 0.27, h - 0.02, 0)], 0.026, 5, wood, SKIN)
    X, Y = side * 0.27, h - 0.21
    g += tube([(X, h - 0.03, 0), (X, Y + 0.10, 0)], 0.009, 4, INK, SKIN) + lathe([(0.0, 0.11), (0.075, 0.07), (0.095, 0.06), (0.0, 0.055)], 8, rgb("4a4658"), METAL).move(X, Y, 0) + rbox((X, Y - 0.005, 0), (0.115, 0.125, 0.115), 0.022, glow, GLOW) + rbox((X, Y - 0.08, 0), (0.15, 0.03, 0.15), 0.008, rgb("4a4658"), METAL)
    return g.scale(s).move(x, 0, z)


def fence(x0, x1, z, wood=rgb("b0774a"), n=None, h=0.42):
    n = n or max(2, int(abs(x1 - x0) / 0.36) + 1)
    g = Geo()
    for i in range(n):
        x = lerp(x0, x1, i / (n - 1))
        g += rbox((x, h / 2 - 0.03, z), (0.085, h + 0.05 * math.sin(i * 2.7), 0.07), 0.016, shade(wood, 0.92 + 0.10 * ((i * 7) % 3) / 2), SKIN).rot(rz=4 * math.sin(i * 1.9), pivot=(x, 0, z))
    for y in (0.13, 0.30):
        g += rbox(((x0 + x1) / 2, y, z + 0.045), (abs(x1 - x0) + 0.14, 0.055, 0.03), 0.010, wood, SKIN).rot(rz=1.5 * (1 if y < 0.2 else -1), pivot=((x0 + x1) / 2, y, z))
    return g


def mushroom(x, z, s, c, r, dots=W_):
    g = tube([(0, -0.02, 0), (0.02, 0.17, 0)], [0.05, 0.036], 7, rgb("fff0dc"), SKIN) + lathe([(0.0, 0.13), (0.12, 0.13), (0.14, 0.17), (0.10, 0.26), (0.0, 0.31)], 12, c, SKIN)
    for i in range(4):
        a = i * 1.57 + 0.4
        g += ball((math.sin(a) * 0.09, 0.245, math.cos(a) * 0.09), (0.026, 0.017, 0.026), dots, SKIN, 6, 4)
    return g.scale(s).move(x, 0, z)


def isle(cols, deep, lip, low, seed, extra, gem=True, accent=None, rootc=None, **k):
    """All of it: [(geo, part, pivot, sharp angle)]"""
    r = np.random.default_rng(seed)
    b = body(cols, deep, seed, accent=accent)
    c = cap(lip, low, seed, **k)
    e = Geo()
    if rootc:
        for x, y, z, L in ((-3.7, -1.15, 1.15, 1.5), (-2.2, -1.9, 0.95, 1.7), (-0.6, -2.7, 0.80, 1.5), (1.5, -2.2, 0.95, 1.8), (3.3, -1.3, 1.15, 1.6), (2.4, -1.5, 1.2, 1.0), (-1.5, -1.3, 1.35, 1.0)):
            e += root(x + float(r.uniform(-0.2, 0.2)), y, z, L * float(r.uniform(0.8, 1.2)), r, rootc)
    if gem:
        for x, y, z, t, s in ((-2.75, -2.10, 0.75, -24, 1.0), (0.35, -3.55, 0.50, 6, 1.30), (2.85, -2.00, 0.80, 26, 0.95), (-0.95, -3.05, 0.55, -12, 0.75), (1.65, -2.95, 0.55, 20, 0.70)):
            e += cluster(x, y, z, t, s, r, 6 if s > 0.8 else 4, stone=mix(cols[0], deep, 0.5))
    e += extra(r)
    return [(b, 0, (0, 0, 0), CARVED), (c + e, 0, (0, 0, 0), 48)]


# ================================================================== SIX GROUNDS
def i_meadow():
    gr, lo = rgb("86dc48"), rgb("3f9436")

    def ex(r):
        g = tree(-4.15, -1.45, 1.42, rgb("57bf3c"), r, lean=-0.10, leaves=84) + tree(4.25, -1.55, 1.16, rgb("8fd23c"), r, lean=0.08) + tree(-3.0, -2.0, 0.86, rgb("ffc244"), r, light=rgb("fff08a"), tris=220, leaves=40)
        g += bush(-4.45, 0.95, 0.72, rgb("4fb83e"), r, berry=rgb("ff4a6a")) + bush(3.5, -1.5, 1.05, rgb("5cc444"), r) + bush(4.5, 0.85, 0.60, rgb("6ccc46"), r)
        for i in range(9):
            g += vine(-4.4 + 8.8 * (i + float(r.uniform(0.2, 0.8))) / 9, 1.70, float(r.uniform(0.55, 1.75)), rgb("5cc040"), r, bloom=(rgb("ff8ac0"), None, W_)[i % 3])
        for i in range(17):
            x = float(r.uniform(-4.7, 4.7))
            g += flower(x, float(r.uniform(0.95, 1.55)), float(r.uniform(0.8, 1.1)), (rgb("ff6fae"), W_, rgb("ffd93a"), rgb("8a7aff"))[i % 4], r, rgb("ff9a2a") if i % 4 == 2 else rgb("ffe04a"))
        for i in range(34):
            g += tuft(float(r.uniform(-4.8, 4.8)), float(r.uniform(0.80, 1.66)), float(r.uniform(0.55, 1.0)), gr, r, 5)
        g += pebbles(r, 7, [rgb("c4c8d8"), rgb("a8aec4")]) + mushroom(-3.75, 1.25, 0.95, rgb("ff5148"), r) + mushroom(-3.55, 1.36, 0.62, rgb("ff5148"), r) + mushroom(4.05, 1.35, 0.8, rgb("ffa03a"), r)
        return g + fence(-4.75, -3.55, -0.95) + fence(3.7, 4.75, -0.95) + lantern(4.72, 0.15, 1.05, side=-1)
    return isle([rgb("b08664"), rgb("a0765a"), rgb("bf9874"), rgb("94705c")], rgb("4c3c5c"), gr, lo, 3, ex, rootc=rgb("7a5238"), patch=rgb("a4e858"), path=rgb("d8b47c"))


def palm(x, z, s, r, lean=0.5):
    P = [(0, -0.05, 0), (lean * 0.12, 0.5, 0), (lean * 0.42, 1.05, 0), (lean, 1.58, 0)]
    g = limb(P, [0.125, 0.10, 0.085, 0.075], 8, rgb("a8743e"), SKIN)
    for i in range(5):
        t = i / 5
        g += G.torus((0, 0, 0), 0.105 - 0.03 * t, 0.018, 9, 3, rgb("8a5a30"), SKIN).rot(rz=-24 * t * lean * 2).move(lean * (0.12 * min(1, t * 3) + max(0, t - 0.33) * 1.15), 0.12 + 1.4 * t, 0)
    c = rgb("4fae48")
    for i in range(9):
        a = i * 0.698 + 0.2
        d = V(math.sin(a), 0, math.cos(a))
        pts = [V(lean, 1.60, 0) + d * (0.86 * t) + V(0, 0.34 * math.sin(t * 2.3) - 0.62 * t * t, 0) for t in np.linspace(0, 1, 7)]
        g += G.tube(pts[::2], [0.026] * 3 + [0.008], 3, shade(c, 0.8), MATTE)
        for j in range(1, 7):
            dd = (pts[j] - pts[j - 1]).normalized()
            sd = dd.cross(V(0, 1, 0)).normalized()
            for q in (-1, 1):
                g += leaflet(pts[j], dd * 0.7 + sd * q * 0.9 + V(0, -0.35, 0), 0.40 * (1.15 - 0.09 * j), 0.085, mix(c, rgb("d8ff7a"), 0.10 + 0.05 * j), (0, 1, 0))
    for i in range(3):
        g += ball((lean + math.sin(i * 2.1) * 0.09, 1.52, math.cos(i * 2.1) * 0.09), 0.065, rgb("7a4a2a"), SKIN, 9, 6)
    return g.scale(s).move(x, 0, z)


def cactus(x, z, s, r):
    c = rgb("4fae5a")

    def rib(pts, rad):
        q = tube(pts, rad, 12, c, SKIN)
        return recolor(q, lambda p, k: k)
    g = rib([(0, -0.03, 0), (0, 1.12, 0)], [0.17, 0.15]) + rib([(0.12, 0.45, 0), (0.40, 0.48, 0), (0.42, 0.88, 0)], [0.09, 0.10, 0.085]) + rib([(-0.12, 0.62, 0), (-0.36, 0.64, 0), (-0.38, 0.95, 0)], [0.08, 0.09, 0.075])
    for i in range(26):  # needles
        a, y = float(r.uniform(-1.3, 1.3)), float(r.uniform(0.15, 1.15))
        g += blade((math.sin(a) * 0.155, y, math.cos(a) * 0.155), (math.sin(a), 0.1, math.cos(a)), 0.075, 0.010, W_, W_)
    for i in range(6):
        a = i * 1.047
        g += leaflet((0, 1.20, 0), (math.sin(a), 0.8, math.cos(a)), 0.15, 0.05, rgb("ff5fa2"), (0, 1, 0))
    return (g + ball((0, 1.24, 0), 0.045, rgb("ffe04a"), SKIN, 7, 5)).scale(s).move(x, 0, z)


def column(x, z, h, c, broken=False, s=1.0):
    g = rbox((0, 0.06, 0), (0.64, 0.14, 0.64), 0.03, c, SKIN) + torus((0, 0.17, 0), 0.23, 0.05, 18, 6, shade(c, 0.94), SKIN)
    n = 12
    for i in range(n):
        a = i * 2 * math.pi / n
        g += tube([(math.sin(a) * 0.175, 0.16, math.cos(a) * 0.175), (math.sin(a) * 0.150, h - (0.14 * abs(math.sin(i * 2.3)) if broken else 0), math.cos(a) * 0.150)], [0.052, 0.045], 5, c, SKIN)
    if not broken:
        g += torus((0, h, 0), 0.20, 0.05, 18, 6, shade(c, 0.94), SKIN) + rbox((0, h + 0.09, 0), (0.60, 0.12, 0.60), 0.03, c, SKIN)
    return g.scale(s).move(x, 0, z)


def pot(x, z, s, c, band):
    return (lathe(spline([(0.0, 0.0), (0.11, 0.0), (0.19, 0.14), (0.17, 0.28), (0.085, 0.36), (0.12, 0.41), (0.09, 0.41), (0.0, 0.34)], 2), 14, c, SKIN) + torus((0, 0.20, 0), 0.186, 0.018, 16, 4, band, SKIN)).scale(s).move(x, 0, z)


def i_dunes():
    sd, lo = rgb("f8d582"), rgb("cf8f4e")

    def ex(r):
        g = palm(-4.25, -1.3, 1.38, r, 0.42) + palm(-3.5, -1.9, 1.0, r, -0.40) + palm(4.35, -1.6, 1.22, r, -0.45) + cactus(4.55, 0.65, 0.62, r) + cactus(3.35, -1.7, 0.80, r)
        c = rgb("f0c884")
        g += column(-2.7, -2.0, 1.45, c) + column(2.6, -2.05, 0.85, c, True) + rbox((2.0, 0.12, -1.8), (0.55, 0.28, 0.32), 0.05, c, SKIN).rot(rz=12, pivot=(2, 0, 0))
        g += pot(-4.5, 1.05, 0.95, rgb("d0663c"), rgb("ffe0a0")) + pot(-4.15, 1.25, 0.66, rgb("4a8ab8"), rgb("ffe0a0"))
        for i in range(9):
            g += tuft(float(r.uniform(-4.7, 4.7)), float(r.uniform(0.95, 1.6)), float(r.uniform(0.6, 1.0)), rgb("b8b04a"), r, 5)
        # ribs of something large in the front stone
        for i in range(4):
            x = 1.3 + 0.34 * i
            g += tube([(x, -0.52, 1.36), (x + 0.10, -0.85, 1.62), (x + 0.02, -1.25 + 0.08 * i, 1.46)], [0.05, 0.06, 0.02], 6, rgb("fff0d0"), SKIN)
        return g + pebbles(r, 10, [rgb("e0a060"), rgb("f0c080")]) + lantern(-4.72, 0.2, 1.0, glow=rgb("ffb45a"))
    return isle([rgb("e09a5e"), rgb("d08650"), rgb("eeb070"), rgb("c67848")], rgb("6e3a4c"), sd, lo, 7, ex, accent=rgb("f6d096"), drip=0.34, patch=rgb("ffe6a4"), path=rgb("e8b868"))


def snowman(x, z, s):
    g = ball((0, 0.17, 0), (0.22, 0.20, 0.21), W_, SKIN, 14, 9) + ball((0, 0.44, 0), 0.155, W_, SKIN, 13, 8) + ball((0, 0.66, 0), 0.115, W_, SKIN, 12, 8)
    g += cone((0, 0.665, 0.10), (0.03, 0.65, 0.27), 0.026, 6, rgb("ff8a2a"), SKIN) + merge(*[ball((q * 0.042, 0.70, 0.098), 0.016, INK, SKIN, 6, 4) for q in (-1, 1)]) + merge(*[ball((0, 0.38 + 0.09 * i, 0.150), 0.017, INK, SKIN, 6, 4) for i in range(2)])
    g += torus((0, 0.565, 0), 0.105, 0.034, 14, 5, rgb("ff4a5e"), SKIN) + tube([(0.07, 0.56, 0.08), (0.10, 0.40, 0.15)], 0.03, 5, rgb("ff4a5e"), SKIN)
    for q in (-1, 1):
        g += tube([(q * 0.12, 0.47, 0), (q * 0.30, 0.60, 0.03)], 0.014, 4, rgb("6a4630"), SKIN)
    return (g + lathe([(0.0, 0.74), (0.135, 0.74), (0.135, 0.76), (0.085, 0.77), (0.08, 0.90), (0.0, 0.90)], 12, rgb("34344a"), SKIN)).scale(s).move(x, 0, z)


def i_frost():
    sn, lo = rgb("f6fbff"), rgb("a8c8f4")

    def ex(r):
        c = rgb("2f8a72")
        g = pine(-4.2, -1.45, 1.45, c, r, sn) + pine(-3.2, -2.0, 1.0, rgb("3f9c80"), r, sn) + pine(4.25, -1.6, 1.22, c, r, sn) + pine(4.75, -0.9, 0.62, rgb("3f9c80"), r, sn, 3)
        for i in range(24):  # a curtain of icicles
            x = -4.6 + 9.2 * (i + float(r.uniform(-0.3, 0.3))) / 23
            L = 0.30 + 0.75 * abs(nz(x, 4, 0, 1.3)) * 1.6
            g += lathe([(0.0, 0.0), (0.075, 0.0), (0.045, -L * 0.45), (0.0, -L)], 6, rgb("bff0ff"), GLASS).move(x, -0.30, 1.60)
        ice = rgb("8fe4ff")
        for x, y, z, t, s in ((3.25, 0.0, -1.9, 172, 1.05), (-4.65, 0.02, 0.7, 192, 0.55), (-2.4, 0.0, -2.0, 186, 0.8)):
            g += cluster(x, y, z, t, s, r, 5, ice, GLASS)
        return g + snowman(4.35, 0.95, 0.86) + pebbles(r, 6, [rgb("a8bce0"), rgb("c8d8f0")]) + lantern(-4.3, 0.95, 0.9, side=1, s=0.95)
    return isle([rgb("90a6d2"), rgb("7d94c4"), rgb("a6bae0"), rgb("7086b8")], rgb("36407e"), sn, lo, 11, ex, accent=rgb("a4e2ff"), drip=0.36, patch=rgb("e2f0ff"))


def dead_tree(x, z, s, c, r):
    g = limb([(0, -0.04, 0), (0.06, 0.5, 0), (-0.04, 1.0, 0), (0.10, 1.5, 0)], [0.17, 0.11, 0.08, 0.015], 8, c, SKIN)
    for y, d, L in ((0.55, 1, 0.62), (0.80, -1, 0.66), (1.05, 1, 0.45), (1.2, -1, 0.34)):
        g += tube([(0.02, y, 0), (d * L * 0.55, y + 0.20, 0.04), (d * L * 0.80, y + 0.52, 0.0)], [0.062, 0.04, 0.008], 6, c, SKIN) + tube([(d * L * 0.50, y + 0.18, 0.03), (d * L * 1.05, y + 0.26, 0.05)], [0.034, 0.006], 5, c, SKIN)
    return g.scale(s).move(x, 0, z)


def basalt(x, z, n, h, c, r, s=1.0):
    """Six-sided columns of cooled lava."""
    g = Geo()
    for i in range(n):
        a = i * 2.4
        q = 0.215 * math.sqrt(i)
        hh = h * (1 - 0.10 * i) * float(r.uniform(0.75, 1.1))
        g += loft([ring(0, -0.05, 0, 0.17, 0.17, 6), ring(0, hh - 0.03, 0, 0.165, 0.165, 6), ring(0, hh, 0, 0.135, 0.135, 6)], shade(c, float(r.uniform(0.85, 1.0))), SKIN, cap1=True, cap0=True).move(math.sin(a) * q, 0, math.cos(a) * q)
    return g.scale(s).move(x, 0, z)


def i_ember():
    tp, lo = rgb("86707e"), rgb("4a3444")

    def ex(r):
        g = Geo()
        hot = [rgb("ffb03a"), rgb("ff7a1e")]
        for i in range(8):  # lava runs over the edge and down between the stones: a hot vein in a wider, darker one
            x = -4.2 + 8.4 * (i + float(r.uniform(-0.3, 0.3))) / 7
            L = 0.35 + 1.5 * abs(nz(x, 2, 0, 1.7)) * 1.4
            w = 0.10 + 0.07 * float(r.random())
            P = [(x + 0.1, 0.0, 1.05), (x, -0.03, 1.70), (x + 0.04, -0.28, 1.78), (x - 0.05, -0.30 - L * 0.45, 1.70), (x + 0.02, -0.30 - L, 1.52)]
            g += limb(P, [w * 0.5, w * 1.1, w * 0.85, w * 0.55, 0.012], 6, hot[1], GLOW, 24) + limb([V(*q) + V(0, 0.01, 0.055) for q in P[:4]], [w * 0.3, w * 0.62, w * 0.42, 0.01], 5, hot[0], GLOW, 24)
            if L > 0.8:
                g += G.ellipsoid((x + 0.02, -0.46 - L, 1.50), (0.045, 0.07, 0.045), 7, 5, hot[0], GLOW)
        g += basalt(-4.25, -1.4, 7, 1.75, rgb("5c4a5e"), r) + basalt(4.3, -1.5, 6, 1.45, rgb("5c4a5e"), r) + basalt(-3.2, -2.0, 4, 1.0, rgb("6a566a"), r) + dead_tree(3.35, -1.7, 1.12, rgb("3a2a34"), r) + basalt(4.7, 0.6, 3, 0.42, rgb("6a566a"), r, 0.8)
        for i in range(7):
            x, z = float(r.uniform(-4.4, 4.4)), float(r.uniform(0.95, 1.45))
            g += ball((x, 0.006, z), (float(r.uniform(0.14, 0.26)), 0.022, 0.075), hot[0], GLOW, 10, 4)
        for x, z, t, s in ((-4.6, 0.8, 188, 0.55), (-2.3, -2.0, 176, 0.9)):
            g += cluster(x, 0, z, t, s, r, 5, rgb("ffa04a"), GLASS)
        return g + pebbles(r, 12, [rgb("5a4858"), rgb("70606e")])
    return isle([rgb("6e5866"), rgb("5e4a5a"), rgb("806876"), rgb("524052")], rgb("221630"), tp, lo, 13, ex, accent=rgb("8a5a58"), drip=0.24, patch=rgb("a08a92"))


def shroom(x, z, s, c, r, glow=rgb("8affe4")):
    g = limb([(0, -0.03, 0), (0.07, 0.45, 0), (0, 0.98, 0)], [0.17, 0.11, 0.13], 9, rgb("e6dcff"), SKIN)
    cap_ = lathe(spline([(0.0, 0.90), (0.50, 0.80), (0.66, 0.86), (0.60, 1.06), (0.36, 1.28), (0.0, 1.38)], 2), 14, c, SKIN)
    g += recolor(cap_, lambda p, q: mix(shade(q, 0.72), mix(q, W_, 0.22), smooth(0.85, 1.35, p.y)))
    for i in range(14):  # gills
        a = i * 2 * math.pi / 14
        g += leaflet((math.sin(a) * 0.12, 0.90, math.cos(a) * 0.12), (math.sin(a), -0.14, math.cos(a)), 0.48, 0.05, glow, (0, -1, 0)).paint(glow, GLOW)
    for i in range(8):
        a, k = i * 2.4, 0.20 + 0.055 * i
        g += ball((math.sin(a) * k, 1.36 - k * k * 0.92, math.cos(a) * k), (0.075 - 0.003 * i, 0.034, 0.075 - 0.003 * i), rgb("dcfff6"), GLOW, 7, 3)
    g += torus((0.03, 0.72, 0), 0.125, 0.028, 14, 5, rgb("c8b8f4"), SKIN)
    return g.scale(s).move(x, 0, z)


def i_glow():
    tp, lo = rgb("5a78e0"), rgb("3a3a9e")

    def ex(r):
        g = shroom(-4.2, -1.45, 1.42, rgb("c44ee6"), r) + shroom(-3.15, -2.0, 0.90, rgb("4a8cff"), r) + shroom(4.3, -1.55, 1.18, rgb("ff5aae"), r) + shroom(3.45, -2.0, 0.72, rgb("7a5cff"), r) + shroom(-4.72, 0.75, 0.38, rgb("ff5aae"), r) + shroom(4.6, 0.95, 0.46, rgb("4a8cff"), r) + shroom(4.25, 1.2, 0.30, rgb("c44ee6"), r)
        for i in range(8):
            g += vine(-4.3 + 8.6 * (i + float(r.uniform(0.2, 0.8))) / 8, 1.70, float(r.uniform(0.6, 1.8)), rgb("5a6af0"), r, rgb("4a4ab8"), bloom=rgb("8affe4"), code=GLOW)
        for i in range(30):
            g += tuft(float(r.uniform(-4.8, 4.8)), float(r.uniform(0.80, 1.66)), float(r.uniform(0.6, 1.05)), rgb("5a8cf4"), r, 5)
        for i in range(13):
            x, z, h = float(r.uniform(-4.6, 4.6)), float(r.uniform(0.9, 1.5)), float(r.uniform(0.18, 0.36))
            g += tube([(x, 0, z), (x + 0.03, h * 0.6, z), (x + 0.08, h, z)], [0.016, 0.012, 0.008], 4, rgb("5ad8d0"), SKIN) + ball((x + 0.085, h + 0.015, z), 0.040, rgb("aafff0"), GLOW, 7, 5)
        for x, z, t, s in ((-2.3, -2.0, 176, 1.0), (2.5, -2.05, 186, 0.8)):
            g += cluster(x, 0, z, t, s, r, 5, rgb("b08aff"), GLASS)
        return g + pebbles(r, 7, [rgb("6a5aa8"), rgb("8070c0")])
    return isle([rgb("6a5aa4"), rgb("5a4a94"), rgb("7a68b8"), rgb("4e4088")], rgb("1c1650"), tp, lo, 17, ex, accent=rgb("8a6ad0"), rootc=rgb("4a3a80"), patch=rgb("6a98f4"))


def coil(x, z, h, s=1.0):
    st = rgb("5a688e")
    g = lathe([(0.0, 0.0), (0.27, 0.0), (0.28, 0.07), (0.20, 0.13), (0.105, 0.17), (0.085, h), (0.0, h)], 14, st, METAL)
    for k in range(5):
        g += torus((0, h * 0.36 + 0.095 * k, 0), 0.165 - 0.010 * k, 0.034, 18, 5, rgb("ea8a48"), METAL)
    g += torus((0, h * 0.90, 0), 0.13, 0.026, 16, 5, GOLD, METAL) + ball((0, h + 0.11, 0), 0.175, rgb("a4e8ff"), GLOW, 14, 9) + merge(*[tube([(math.sin(a) * 0.10, h * 0.92, math.cos(a) * 0.10), (math.sin(a) * 0.24, h + 0.10, math.cos(a) * 0.24), (math.sin(a) * 0.12, h + 0.28, math.cos(a) * 0.12)], [0.02, 0.022, 0.008], 5, GOLD, METAL) for a in (0.6, 2.7, 4.8)])
    return g.scale(s).move(x, 0, z)


def i_storm():
    tp, lo = rgb("8f9ec4"), rgb("56648e")

    def ex(r):
        st, dk = rgb("6e7da6"), rgb("48557c")
        g = Geo()
        for i in range(10):  # plates of the edge, screwed on
            x = -4.35 + 8.7 * i / 9
            g += rbox((x, -0.20, 1.72), (0.90, 0.36, 0.10), 0.035, (st, rgb("7d8cb4"), dk)[int(r.integers(3))], METAL).rot(rz=float(r.uniform(-1.6, 1.6)), pivot=(x, -0.2, 0)) + merge(*[ball((x + q * 0.36, -0.20 + w * 0.10, 1.775), (0.026, 0.026, 0.016), GOLD, METAL, 6, 4) for q in (-1, 1) for w in (-1, 1)])
        g += tube([(-4.8, 0.0, 1.70), (4.8, 0.0, 1.70)], 0.045, 7, GOLD, METAL)
        for x in (-3.2, -0.4, 2.2):  # pipes go in and out of the stone
            g += tube([(x, -0.42, 1.55), (x, -0.85, 1.72), (x + 0.45, -1.15, 1.66), (x + 0.50, -1.85, 1.10)], [0.085] * 4, 9, rgb("d08a50"), METAL) + torus((0, 0, 0), 0.10, 0.03, 12, 5, GOLD, METAL).move(x, -0.62, 1.64)
        g += coil(-4.25, -1.5, 1.72, 1.12) + coil(4.3, -1.55, 1.45, 1.05) + coil(-3.2, -2.0, 1.0, 0.9) + coil(4.72, 0.6, 0.55, 0.55)
        for x in (-2.35, 2.75):  # screws that hold it all up
            g += lathe([(0.0, -0.34), (0.34, -0.30), (0.46, -0.10), (0.44, 0.06), (0.0, 0.08)], 16, dk, METAL).move(x, -2.15, 1.05) + torus((0, 0, 0), 0.45, 0.04, 22, 5, GOLD, METAL).move(x, -2.18, 1.05) + merge(*[ellipsoid((0.42, 0, 0), (0.44, 0.03, 0.13), 12, 5, rgb("ffc84a"), METAL).rot(rx=18).rot(ry=k * 90 + 20) for k in range(4)]).move(x, -2.62, 1.05) + ball((x, -2.62, 1.05), (0.10, 0.09, 0.10), rgb("ff5a4a"), SKIN, 9, 6)
        for x, z in ((3.45, -1.9), (-2.35, -2.0)):
            g += rbox((x, 0.20, z), (0.50, 0.42, 0.42), 0.04, st, METAL) + rbox((x, 0.20, z + 0.215), (0.34, 0.24, 0.02), 0.008, rgb("ffe07a"), GLOW)
        return g + pebbles(r, 7, [rgb("7a88ac"), rgb("98a6c8")]) + lantern(-4.6, 0.9, 0.95, dk, rgb("a4e8ff"))
    return isle([rgb("76849e"), rgb("66748e"), rgb("8896b2"), rgb("5a6780")], rgb("262c56"), tp, lo, 19, ex, accent=rgb("9aa8c4"), drip=0.10, thick=0.12, patch=rgb("a4b2d4"))


# ================================================================== FAR AWAY (light models, they stand in the haze)
FAR = [(-0.55, 1.0, 2.5, 1.3, 3.0, 8, 1.15), (-1.35, 1.3, 1.9, 1.0, 2.4, 6, 1.1), (-2.25, 1.5, 1.1, 0.6, 2.2, 4, 0.95), (-3.1, 1.5, 0.35, 0.2, 2.0, 2, 0.75)]


def islet(cols, deep, lip, low, seed, extra, k=1.0):
    b = body(cols, deep, seed, FAR, 13, 3, cut=0)
    r = np.random.default_rng(seed)
    top = ellipsoid((0, -0.10, -0.2), (3.0, 0.22, 1.75), 26, 6, lip, SKIN, power=3.0)
    for i in range(20):
        a = math.radians(-110 + 220 * i / 19)
        top += G.tube([(math.sin(a) * 2.75, -0.05, math.cos(a) * 1.5 - 0.2), (math.sin(a) * 2.95, -0.15, math.cos(a) * 1.72 - 0.2), (math.sin(a) * 2.93, -0.30 - 0.45 * float(r.random()), math.cos(a) * 1.70 - 0.2)], [0.14, 0.17, 0.05], 5, lip, SKIN)
    matt(top)
    recolor(top, lambda p, c: mix(low, c, smooth(-0.55, -0.02, p.y)))
    return [(unseen(b + top.oriented()) + extra(r), 0, (0, 0, 0), 42)]


def fall(x, z, L, w=0.34, c=rgb("e8f8ff")):
    """Falling water: a strip that breaks up."""
    g = Geo()
    for i, (dx, ww, k) in enumerate(((0, w, 1.0), (-w * 0.5, w * 0.35, 0.8), (w * 0.55, w * 0.3, 0.7))):
        g += tube([(x + dx, -0.02, z - 0.4), (x + dx, 0.0, z + 0.05), (x + dx * 1.1, -0.35, z + 0.26), (x + dx * 1.3, -L * k * 0.6, z + 0.30), (x + dx * 1.6, -L * k, z + 0.30)], [ww * 0.45, ww * 0.5, ww * 0.42, ww * 0.34, 0.02], 6, mix(c, rgb("9adcff"), 0.25 * i), GLOW, flat=0.5)
    return g


S_ = dict(tris=170, leaves=0, balls_=8)
ME = ([rgb("b08664"), rgb("a0765a"), rgb("bf9874")], rgb("4c3c5c"), rgb("86dc48"), rgb("3f9436"))
DU = ([rgb("e09a5e"), rgb("d08650"), rgb("eeb070")], rgb("6e3a4c"), rgb("f8d582"), rgb("cf8f4e"))
FR = ([rgb("90a6d2"), rgb("7d94c4"), rgb("a6bae0")], rgb("36407e"), rgb("f6fbff"), rgb("a8c8f4"))
EM = ([rgb("6e5866"), rgb("5e4a5a"), rgb("806876")], rgb("221630"), rgb("86707e"), rgb("4a3444"))
GL = ([rgb("6a5aa4"), rgb("5a4a94"), rgb("7a68b8")], rgb("1c1650"), rgb("5a78e0"), rgb("3a3a9e"))
ST = ([rgb("76849e"), rgb("66748e"), rgb("8896b2")], rgb("262c56"), rgb("8f9ec4"), rgb("56648e"))


def f_meadow():
    def ex(r):
        w, br = rgb("fff4e0"), rgb("9a5a3a")
        g = lathe([(0.0, 0.0), (0.72, 0.0), (0.50, 1.7), (0.0, 1.75)], 12, w, SKIN) + lathe([(0.0, 1.62), (0.66, 1.62), (0.36, 2.05), (0.0, 2.35)], 12, rgb("e8553c"), SKIN) + rbox((0, 0.35, 0.60), (0.34, 0.62, 0.16), 0.03, br, SKIN) + rbox((0, 1.15, 0.52), (0.22, 0.26, 0.12), 0.02, rgb("6ac0f0"), SKIN)
        for i in range(4):
            g += (rbox((0, 0.72, 0), (0.05, 1.40, 0.05), 0.01, br, SKIN) + rbox((0.17, 0.86, 0), (0.30, 1.05, 0.03), 0.01, W_, SKIN)).rot(rz=i * 90 + 24).move(0, 1.72, 0.78)
        g = g.move(-0.35, 0, -0.5)
        return g + tree(1.75, -0.6, 1.25, rgb("57bf3c"), r, **S_) + tree(-2.0, -0.7, 1.0, rgb("8fd23c"), r, **S_) + tree(2.3, 0.1, 0.8, rgb("ffa93a"), r, **S_) + fall(1.0, 1.25, 4.2)
    return islet(*ME, 31, ex)


def p_meadow():
    return islet(*ME, 32, lambda r: tree(-0.9, -0.4, 1.5, rgb("57bf3c"), r, **S_) + tree(1.2, -0.5, 1.1, rgb("8fd23c"), r, **S_) + fall(-1.9, 1.05, 3.0, 0.26))


def f_dunes():
    def ex(r):
        c = rgb("f0c884")
        g = Geo()
        for i in range(5):
            g += rbox((0, 0.18 + i * 0.36, -0.4), (3.2 - i * 0.62, 0.38, 2.0 - i * 0.36), 0.04, shade(c, 1 - 0.04 * (i % 2)), SKIN)
        g += rbox((0, 0.50, 0.55), (0.50, 0.95, 0.5), 0.03, shade(c, 0.9), SKIN) + rbox((0, 0.44, 0.80), (0.28, 0.72, 0.03), 0.01, rgb("4a2a3a"), SKIN) + cone((0, 1.92, -0.4), (0, 2.5, -0.4), 0.34, 4, GOLD, METAL)
        return g + palm(-2.2, 0.3, 1.0, r, -0.35) + palm(2.3, 0.2, 0.86, r, 0.4)
    return islet(*DU, 33, ex)


def p_dunes():
    return islet(*DU, 34, lambda r: column(-0.9, -0.4, 1.9, rgb("f0c884")) + column(0.1, -0.5, 1.3, rgb("f0c884"), True) + column(1.1, -0.4, 1.9, rgb("f0c884")) + rbox((0.1, 2.12, -0.42), (2.7, 0.22, 0.60), 0.04, rgb("e8bc78"), SKIN) + palm(-2.0, 0.2, 0.9, r, -0.3))


def f_frost():
    def ex(r):
        w, ic = rgb("d8e8ff"), rgb("8ad0ff")
        g = Geo()
        for x, z, h, q in ((-0.9, -0.5, 1.5, 0.42), (0.1, -0.7, 2.5, 0.50), (1.1, -0.4, 1.8, 0.40), (-1.8, -0.3, 0.9, 0.32), (1.9, -0.3, 1.1, 0.30)):
            g += lathe([(0.0, 0.0), (q * 1.12, 0.0), (q, h * 0.9), (q * 1.22, h), (0.0, h)], 8, w, SKIN).move(x, 0, z) + lathe([(0.0, h), (q * 1.28, h), (0.0, h + q * 2.9)], 8, ic, SKIN).move(x, 0, z) + rbox((x, h * 0.62, z + q * 0.98), (0.12, 0.28, 0.06), 0.02, rgb("ffe9a0"), GLOW)
        return g + rbox((0.1, 0.35, 0.0), (2.4, 0.72, 0.5), 0.05, w, SKIN) + rbox((0.1, 0.30, 0.27), (0.42, 0.56, 0.04), 0.02, rgb("5a78c0"), SKIN) + pine(-2.4, 0.2, 0.8, rgb("2f8a72"), r, W_, 3) + pine(2.5, 0.1, 0.9, rgb("2f8a72"), r, W_, 3)
    return islet(*FR, 35, ex)


def p_frost():
    return islet(*FR, 36, lambda r: pine(-1.0, -0.4, 1.4, rgb("2f8a72"), r, W_, 3) + pine(0.4, -0.7, 1.0, rgb("3f9c80"), r, W_, 3) + pine(1.7, -0.3, 1.2, rgb("2f8a72"), r, W_, 3) + fall(-0.2, 1.3, 3.0, 0.3, rgb("d8f4ff")))


def f_ember():
    def ex(r):
        c = rgb("64505e")
        g = lathe([(0.0, 0.0), (2.2, 0.0), (1.45, 0.8), (0.85, 1.75), (0.58, 2.35), (0.42, 2.25), (0.0, 2.1)], 16, c, SKIN)
        g.deform(lambda v: v + mnoise.noise_vector(v * 1.7) * 0.22 * smooth(0.0, 0.3, v.y))
        g += ball((0, 2.18, 0), (0.46, 0.16, 0.46), rgb("ffc04a"), GLOW, 14, 6)
        for a, L in ((-0.5, 1.0), (0.35, 0.72), (0.95, 0.5)):
            P = [V(math.sin(a + 0.12 * math.sin(t * 7)) * lerp(0.50, 2.0, t * L), 2.32 - 2.2 * t * L, math.cos(a) * lerp(0.50, 1.9, t * L) + 0.08) for t in np.linspace(0, 1, 7)]
            g += tube(P, [0.13, 0.12, 0.10, 0.10, 0.09, 0.09, 0.10], 6, rgb("ff8a2a"), GLOW)
        return g.move(0, 0, -0.4)
    return islet(*EM, 37, ex)


def p_ember():
    return islet(*EM, 38, lambda r: basalt(-0.9, -0.4, 8, 2.1, rgb("5c4a5e"), r, 1.25) + basalt(1.4, -0.4, 5, 1.2, rgb("6a566a"), r, 1.1) + fall(0.4, 1.3, 3.2, 0.24, rgb("ff9a3a")))


def f_glow():
    def ex(r):
        g = shroom(-1.1, -0.5, 2.0, rgb("c44ee6"), r) + shroom(1.5, -0.4, 1.4, rgb("4a8cff"), r) + shroom(2.4, 0.2, 0.8, rgb("ff5aae"), r)
        return g + cluster(0.4, 0, -0.7, 180, 2.1, r, 6, rgb("b08aff"), GLASS)
    return islet(*GL, 39, ex)


def p_glow():
    return islet(*GL, 40, lambda r: cluster(-0.6, 0, -0.4, 176, 2.3, r, 7, rgb("8ad8ff"), GLASS) + shroom(1.5, -0.3, 1.3, rgb("c44ee6"), r) + fall(-1.8, 1.05, 2.8, 0.24, rgb("a0fff0")))


def f_storm():
    def ex(r):
        w, d = rgb("dfe6f6"), rgb("d8505a")
        g = Geo()
        for i in range(4):
            g += lathe([(0.0, 0.0), (0.70 - 0.085 * i, 0.0), (0.62 - 0.085 * i, 0.62), (0.0, 0.62)], 14, d if i % 2 else w, SKIN).move(0, 0.62 * i, 0)
        g += lathe([(0.0, 2.48), (0.56, 2.48), (0.56, 2.58), (0.0, 2.58)], 14, rgb("48557c"), METAL) + lathe([(0.0, 2.58), (0.28, 2.58), (0.28, 2.98), (0.0, 2.98)], 12, rgb("fff0a0"), GLOW) + lathe([(0.0, 2.96), (0.42, 2.96), (0.0, 3.40)], 12, rgb("48557c"), METAL)
        return g.move(-0.3, 0, -0.5) + coil(1.7, -0.3, 1.5, 1.2) + coil(-2.1, -0.2, 1.1, 1.0) + rbox((1.0, 0.3, 0.1), (0.9, 0.62, 0.7), 0.05, rgb("8896b2"), SKIN)
    return islet(*ST, 41, ex)


def p_storm():
    return islet(*ST, 42, lambda r: coil(-0.8, -0.4, 2.2, 1.35) + coil(1.0, -0.3, 1.4, 1.1) + rbox((2.0, 0.25, 0.0), (0.8, 0.5, 0.6), 0.05, rgb("8896b2"), SKIN))


NEAR_ISLES = [(k, globals()[k]) for k in ("i_meadow", "i_dunes", "i_frost", "i_ember", "i_glow", "i_storm")]
FAR_ISLES = [(a + b, globals()[a + b]) for b in ("meadow", "dunes", "frost", "ember", "glow", "storm") for a in ("f_", "p_")]
