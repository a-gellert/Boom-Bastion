"""The crew: big-headed beasts that stand on y = 0 and look along +Z. They are drawn on a floor of the height TOP and put down at the end.
Parts for art/materials/hero.vp: 0 what does not move, 1 body, 2 head, 3 right hand (-X) with the weapon, 4 left hand (+X),
5 springy things on the head, 6 cape or tail."""
import math

import geo as G
from geo import *  # noqa: F403
from sculpt import *  # noqa: F403
from sculpt import _weld

INK, STEEL, GOLD, WOOD = rgb("20202c"), rgb("d8deea"), rgb("ffc53a"), rgb("9a6238")
SKN, SKN2, DARKSKIN, PALE = rgb("ffc79a"), rgb("f0a878"), rgb("9a5f3c"), rgb("e8ecff")
WHT, BONE = rgb("fdfdff"), rgb("fff2d8")
LEATHER, FUR = rgb("7a4a2c"), rgb("b98a5a")
TOP = 0.34          # top of the stand
BIG = 1.16
HEAD = (0, 1.58, 0.0)
NECK = (0, 1.16, 0.0)
SH_R, SH_L = (-0.36, 1.03, 0.02), (0.36, 1.03, 0.02)


def plate(pts, d, color, code=METAL, bevel=0.12, mid=None, peak=0.0):
    """A flat figure in the plane XY, the thickness 2d along Z; points in order round the figure, all of them seen from `mid`.
    peak: how far the middle stands out, for stars and gems."""
    cx, cy = mid or (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    if area < 0:
        pts = pts[::-1]
    k = 1 - bevel
    inner = [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in pts]
    layers = [(inner, -d), (pts, -d * 0.35), (pts, d * 0.35), (inner, d)] if bevel else [(pts, -d), (pts, d)]
    g, n = Geo(), len(pts)
    for q, z in layers:
        g.v += [V(x, y, z) for x, y in q]
    for r in range(len(layers) - 1):
        for i in range(n):
            a, b = r * n + i, r * n + (i + 1) % n
            g.f.append(((a, b, b + n, a + n), color, code))
    top = (len(layers) - 1) * n
    g.v += [V(cx, cy, -d - peak), V(cx, cy, d + peak)]
    c0 = len(g.v) - 2
    for i in range(n):
        g.f.append(((c0, (i + 1) % n, i), color, code))
        g.f.append(((c0 + 1, top + i, top + (i + 1) % n), color, code))
    return g


def cloth(pts, d, color, code=SKIN, rows=6, wave=0.0, trim=None):
    """A hanging strip: pts = [(half width, y, z), ...] from the top down, the thickness 2d; trim: the colour of the border."""
    q = [Vector(p) for p in pts]
    n = len(q)
    xs = (-1, -0.80, -0.4, 0, 0.4, 0.80, 1)
    m = len(xs)
    ts = [i / (rows - 1) * 0.90 for i in range(rows)] + [1.0]
    g = Geo()
    for i, t in enumerate(ts):
        t *= n - 1
        k = min(int(t), n - 2)
        p = q[k].lerp(q[k + 1], t - k)
        f = [V(x * p.x, p.y - 0.02 * (i == rows) * (1 - x * x), p.z + wave * (i / rows) * math.cos(x * 5.2)) for x in xs]
        g.v += [v + V(0, 0, d) for v in f] + [v - V(0, 0, d) for v in reversed(f)]
    M = 2 * m
    for i in range(rows):
        for j in range(M):
            a, b = i * M + j, i * M + (j + 1) % M
            edge = trim and (i == rows - 1 or j in (0, m - 2) or j >= m - 1)
            g.f.append(((a + M, b + M, b, a), trim if edge else color, code))
    for i in (0, rows):
        for j in range(m - 1):
            f = (i * M + j, i * M + j + 1, i * M + M - 2 - j, i * M + M - 1 - j)
            g.f.append((f if i == 0 else f[::-1], trim or color, code))
    return g


def stand(r=1.0):
    """The puck: a dark tyre, a band of light in the colour of the team, a metal rim with rivets, the top in the colour of the team."""
    n = 36
    g = lathe([(0.0, 0.0), (0.84, 0.0), (0.95, 0.025), (0.975, 0.06)], n, INK, SKIN)
    g += lathe([(0.965, 0.055), (1.0, 0.075), (1.0, 0.165), (0.985, 0.19)], n, WHT, TEAM)
    g += lathe([(0.985, 0.19), (0.965, 0.20), (0.965, 0.235)], n, WHT, TGLOW)
    g += lathe([(0.965, 0.235), (0.992, 0.255), (0.985, 0.29), (0.945, 0.322), (0.86, 0.332), (0.835, 0.32)], n, WHT, STAND)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        g += ellipsoid((math.sin(a) * 0.905, 0.322, math.cos(a) * 0.905), (0.036, 0.026, 0.036), 6, 2, WHT, STAND, 0, 90)
    g += lathe([(0.835, 0.32), (0.815, 0.295), (0.79, 0.295)], n, INK, SKIN)
    top = rgb("e8e2f4")
    g += lathe([(0.79, 0.295), (0.775, 0.322), (0.70, 0.328)], n, top, TEAM) + lathe([(0.70, 0.328), (0.685, 0.318), (0.665, 0.318), (0.65, 0.330)], n, shade(top, 0.62), TEAM)
    g += lathe([(0.65, 0.330), (0.34, 0.337), (0.0, TOP)], n, top, TEAM)
    return g


class Fig:
    def __init__(self):
        self.parts = {i: Geo() for i in range(7)}
        self.piv = {0: (0, 0, 0), 1: (0, TOP, 0), 2: NECK, 3: SH_R, 4: SH_L, 5: (0, 2.0, 0), 6: (0, 1.05, -0.25)}

    def add(self, part, g):
        self.parts[part] += g
        return self

    # ------------------------------------------------------------ body
    def torso(self, c, c2=None, w=1.0, d=0.82, belly=1.0, code=SKIN, belt=None, buckle=GOLD, y0=0.56, robe=False, skirt=None):
        """robe: a gown to the ground with folds, c2 is its hem; skirt: the colour of the tails of a tunic under the belt."""
        b = belly
        if robe:
            pr = [(0.60, TOP), (0.635, TOP + 0.03), (0.60, 0.46), (0.52, 0.58), (0.43, 0.74), (0.39, 0.86), (0.355, 0.97), (0.27, 1.12), (0.14, 1.19), (0.0, 1.20)]
            rings = []
            for r, y in pr:
                k = 1 - smooth(TOP, 0.80, y)
                rings.append([V(math.sin(a) * r * w * (1 + 0.055 * k * math.cos(9 * a)), y, math.cos(a) * r * d * (1 + 0.055 * k * math.cos(9 * a))) for a in np.linspace(0, 2 * math.pi, 46)[:-1]])
            g = loft(rings, c, SKIN, cap0=True)
            if c2:
                hem = TOP + 0.105
                for i, p in enumerate(g.v):
                    if TOP + 0.02 < p.y < 0.50 and p.y > TOP + 0.05:
                        g.v[i] = V(p.x, hem, p.z)
                g.f = [(i, c2 if g.fc(i).y < hem - 0.01 else q, k) for i, q, k in g.f]
            self.parts[1] += g
        else:
            pr = [(0.0, y0 - 0.05), (0.20, y0 - 0.05), (0.33, y0), (0.375 * b, 0.70), (0.387 * b, 0.86), (0.345, 1.02), (0.25, 1.13), (0.13, 1.19), (0.0, 1.20)]
            self.parts[1] += lathe(spline(pr, 2), 22, c, code, w, d)
        if skirt:
            r = 0.385 * b
            rings = [[V(math.sin(a) * q * w * (1 + k * math.cos(8 * a)), y, math.cos(a) * q * d * (1 + k * math.cos(8 * a))) for a in np.linspace(0, 2 * math.pi, 41)[:-1]]
                     for q, y, k in ((r - 0.10, 0.50, 0.0), (r + 0.045, 0.505, 0.05), (r + 0.065, 0.53, 0.05), (r + 0.03, 0.64, 0.025), (r + 0.005, 0.74, 0.0))]
            self.parts[1] += loft(rings, skirt, SKIN)
        if belt:
            r = 0.415 if robe else 0.385 * b
            self.parts[1] += lathe([(r - 0.03, 0.695), (r + 0.028, 0.70), (r + 0.038, 0.72), (r + 0.038, 0.79), (r + 0.028, 0.81), (r - 0.03, 0.815)], 22, belt, SKIN, w, d)
            if buckle:
                z = (r + 0.036) * d
                self.parts[1] += rbox((0, 0.755, z), (0.21, 0.165, 0.055), 0.022, buckle, METAL) + rbox((0, 0.755, z + 0.018), (0.125, 0.085, 0.045), 0.012, shade(belt, 0.55), SKIN)
                self.parts[1] += rbox((0.012, 0.755, z + 0.035), (0.10, 0.026, 0.03), 0.008, buckle, METAL)
        return self

    def legs(self, c, boots=LEATHER, w=1.0, x=0.17):
        dark = shade(boots, 0.42)
        for s in (-1, 1):
            a, f = s * (x + 0.02) * w, s * (x + 0.04) * w
            self.parts[1] += tube([(s * x * w, 0.62, 0), (a, 0.46, 0.01)], [0.16, 0.145], 12, c, SKIN)
            self.parts[1] += torus((a, 0.485, 0.012), 0.125, 0.042, 14, 6, mix(boots, WHT, 0.16), SKIN)
            b = ball((0, 0.10, 0.045), (0.150, 0.115, 0.20), boots, SKIN, 16, 10, 2.3) + ball((0, 0.075, 0.13), (0.142, 0.095, 0.155), boots, SKIN, 14, 8, 2.2)
            b += lathe([(0.0, 0.0), (0.150, 0.0), (0.160, 0.012), (0.160, 0.036), (0.148, 0.048), (0.0, 0.05)], 16, dark, SKIN, 1.0, 1.42).move(0, 0, 0.062)
            self.parts[1] += b.rot(ry=s * 9).move(f, TOP, 0)
        return self

    def arm(self, s, hand, sleeve, skin=SKN, r=0.115, hr=0.135, pad=None, mid=None, bell=False, grip=None, fist=True):
        """s: 1 left (+X), -1 right; hand: the point where it ends; bell: a wide sleeve of a gown; grip: the axis of the thing in the hand."""
        sh = Vector((s * 0.36, 1.03, 0.02))
        h = Vector(hand)
        m = Vector(mid) if mid else (sh + h) / 2 + Vector((s * 0.09, -0.05, -0.04))
        d = (h - m).normalized()
        e = h - d * hr * 0.55
        g = Geo()
        hnd = fist_(s, hr, skin, d, grip or (0, 1, 0)) if fist else ball((0, 0, 0), hr, skin, SKIN, 14, 9)
        hnd.move(*h)
        if bell:
            pts, rad = bend([sh, m, e], [r * 1.15, r * 1.08, r * 1.42], 15)
            t = tube(pts, rad, 14, sleeve, SKIN, caps=False, sharp=True)
            g += t + cuff(e, d, r * 1.40, 0.030, shade(sleeve, 1.25), SKIN, 16)
            q = lathe([(0.0, -0.03), (r * 1.38, 0.0)], 14, shade(sleeve, 0.30), SKIN)
            t = V(0, 1, 0).rotation_difference(d)
            q.v = [t @ v + e for v in q.v]
            q.f = [turned_over(f) for f in q.f]
            g += q + tube([m, h], [r * 0.6, r * 0.62], 8, skin, SKIN) + hnd
        elif sleeve == skin:
            g += fuse(tube([sh, m, h - d * hr * 0.3], [r * 1.22, r * 1.05, r * 0.86], 12, sleeve, SKIN) + ball(m, r * 1.06, sleeve) + hnd, 430, 0.018, 2)
        else:
            g += tube([sh, m, e], [r * 1.22, r * 1.06, r * 0.98], 12, sleeve, SKIN)
            g += cuff(e, d, r * 0.92, 0.036, shade(sleeve, 0.70), SKIN, 14) + hnd
        if pad:
            c, code, size = pad
            q = sh + Vector((s * 0.05, 0.05, 0))
            g += ball(q, (size, size * 0.86, size), c, code, 18, 10)
            g += torus((0, 0, 0), size * 0.99, 0.028, 22, 5, shade(c, 1.25), code).rot(rz=-s * 24).move(*(q + Vector((0, -0.03, 0))))
        self.parts[3 if s < 0 else 4] += g
        return self

    def arms(self, sleeve, skin=SKN, right=(-0.55, 0.78, 0.30), left=(0.55, 0.78, 0.30), **k):
        return self.arm(-1, right, sleeve, skin, **k).arm(1, left, sleeve, skin, **k)

    # ------------------------------------------------------------ head
    def head(self, skin, r=(0.50, 0.465, 0.46), p=2.15, ears=True, chin=0.0, blush=None, cheeks=1.0):
        """One smooth skull with a jaw, cheeks and shallow eye sockets; blush: how rosy, by default only human skin."""
        n, m = 30 * G.FINE, 17 * G.FINE
        warm = skin[0] > skin[1] > skin[2] and skin[0] - skin[2] < 0.62
        k = blush if blush is not None else (0.55 if warm else 0.0)
        rose = (min(1.0, skin[0] * 1.06), skin[1] * 0.50, skin[2] * 0.50)
        cy = -r[1] * 0.45
        jaw = (r[0] * 0.80, r[1] * 0.62 * chin, r[2] * 0.86)

        def far(u, c, q):  # the distance to an ellipsoid along the ray u
            a = sum((u[i] / q[i]) ** 2 for i in range(3))
            b = sum(u[i] * -c[i] / q[i] ** 2 for i in range(3))
            e = sum((c[i] / q[i]) ** 2 for i in range(3)) - 1
            d = b * b - a * e
            return (-b + math.sqrt(d)) / a if d > 0 else 0.0
        out, col = [], []
        for i in range(m + 1):
            lat = math.radians(-90 + 180 * i / m)
            row = []
            for q in ring(0, math.sin(lat), 0, math.cos(lat), math.cos(lat), n):
                u = q.normalized()
                x, y, z = (abs(u[i_] / r[i_]) ** p for i_ in range(3))
                d = (x + y + z) ** (-1 / p)
                if chin:
                    d2 = far(u, (0, cy, r[2] * 0.12), jaw)
                    w = 0.05
                    d = max(d, d2) + max(0, w - abs(d - d2)) ** 2 / (4 * w)
                v = u * d
                if v.z > 0:
                    b = max(math.exp(-(((v.x - s * 0.285) / 0.13) ** 2 + ((v.y + 0.135) / 0.10) ** 2)) for s in (-1, 1))
                    e = max(math.exp(-(((v.x - s * 0.185) / 0.13) ** 2 + ((v.y - 0.05) / 0.12) ** 2)) for s in (-1, 1))
                    v += Vector((u.x, 0, u.z)).normalized() * (0.030 * b * cheeks - 0.009 * e)
                    t = b * smooth(0.1, 0.25, v.z)
                else:
                    t = 0.0
                row.append(v)
                col.append((v, mix(skin, rose, k * t)))
            out.append(row)
        g = loft(out, skin, SKIN)
        key = {(round(v.x, 4), round(v.y, 4), round(v.z, 4)): c for v, c in col}
        if k:
            g.f = [(idx, [key.get((round(g.v[i].x, 4), round(g.v[i].y, 4), round(g.v[i].z, 4)), skin) for i in idx], q) for idx, _, q in g.f]
        if ears:
            for s in (-1, 1):
                e = torus((0, 0, 0), 0.072, 0.036, 16, 7, mix(skin, rose, k * 0.45), SKIN, 1.0, 1.28).rot(rz=90) + ball((0, 0, 0), (0.030, 0.088, 0.066), shade(mix(skin, rose, k * 0.7), 0.84), SKIN, 12, 7)
                g += e.rot(ry=-s * 22).move(s * (r[0] * 0.98 + 0.012), -0.02, 0.0)
        return self.h(g)

    def h(self, g, part=2):
        """Geometry about the middle of the head: placed and leaned back, so that the face is seen from above."""
        self.parts[part] += g.rot(rx=-15).move(*HEAD)
        return self

    def spring(self, g, piv):
        q = Geo()
        q.v = [Vector(piv)]
        q.rot(rx=-15).move(*HEAD)
        self.piv[5] = tuple(q.v[0])
        return self.h(g, 5)

    def cape(self, c, c2=None, w=0.50, L=0.80, flare=1.35, z=-0.30, collar=None, trim=None, folds=7, torn=0.0):
        """A cloak behind the back with folds, a little open to the sides; trim: the colour of the lower edge, torn: a ragged edge."""
        c2 = c2 or shade(c, 0.55)
        n, m = 25, 7
        rings = []
        for i in range(m + 1):
            t = i / m
            k = w * (1 + (flare - 1) * t)

            def at(a, off):
                f = 0.055 * t * math.cos(a * folds)
                y = 1.12 - L * t - (torn * (0.5 + 0.5 * math.cos(a * 11)) if i == m else 0) + 0.02 * math.cos(a * folds) * t
                return V(math.sin(a) * (k + f + off), y, z * (1 + 0.9 * t) - (f + off) * math.cos(a) + (1 - math.cos(a)) * 0.34 * (1 - 0.35 * t))
            aa = np.linspace(-1.35, 1.35, n)
            rings.append([at(a, 0.016) for a in aa] + [at(a, -0.016) for a in aa[::-1]])
        g = Geo()
        N = 2 * n
        for r in rings:
            g.v += r
        for i in range(m):
            for j in range(N):
                a, b = i * N + j, i * N + (j + 1) % N
                g.f.append(((a, b, b + N, a + N), (trim or c) if (j < n and i == m - 1) else c if (j < n - 1 or j == N - 1) else c2, SKIN))
        for i in (0, m):  # the edges
            for j in range(n - 1):
                g.f.append(((i * N + j, i * N + j + 1, i * N + N - 2 - j, i * N + N - 1 - j)[::1 if i == 0 else -1], c, SKIN))
        self.parts[6] += g
        self.piv[6] = (0, 1.10, z)
        if collar:
            self.parts[1] += fur((0, 1.12, 0.0), 0.30, 0.10, collar, 12)
        else:
            self.parts[1] += torus((0, 1.12, -0.01), 0.27, 0.055, 22, 6, c, SKIN, 1.05, 0.95)
        return self

    def pack(self, limit=5600):
        parts = {0: pieces(self.parts[0])}
        for i in range(1, 7):
            if self.parts[i].f:
                parts[i] = pieces(unseen(merge(*[q.oriented() for q in pieces(self.parts[i])])))
        have = sum(q.tris() for l in parts.values() for q in l)
        soft = [q for i, l in parts.items() if i for q in l if q.tris() > 110 and not isinstance(q.f[0][1], list) and len({(c, k) for _, c, k in q.f}) == 1 and q.f[0][2] != TEAM]
        many = sum(q.tris() for q in soft)
        if have > limit * G.FINE ** 2 and many:
            k = max(0.50, 1 - (have - limit * G.FINE ** 2) / many)
            for q in soft:
                thin(q, k)
        for i in range(1, 7):  # the figure is a little bigger than it was drawn
            self.parts[i] = merge(*parts.get(i, [])).scale(BIG, pivot=(0, TOP, 0))
            x, y, z = self.piv[i]
            self.piv[i] = (x * BIG, TOP + (y - TOP) * BIG, z * BIG)
        for i in self.parts:  # down to the floor
            self.parts[i].move(0, -TOP, 0)
            x, y, z = self.piv[i]
            self.piv[i] = (x, y - TOP, z)
        P = [(g, i, self.piv[i]) for i, g in self.parts.items() if g.f]
        solid = bvh_of([g for g, _, _ in P])
        return join([tagged(arrays(g, 58, painter(g, solid)), i, p) for g, i, p in P])


def unseen(g):
    """Drops the faces that nothing outside can see: the skull under the hair, the ends of tubes inside other solids.
    Only pieces of the same part hide each other: the parts move."""
    bvh = bvh_of([g])
    dirs = G._DIRS[1::2]
    keep = []
    for f in g.f:
        idx = f[0]
        c = g.fc(idx)
        n = Vector((0, 0, 0))
        for i in range(1, len(idx) - 1):
            n += (g.v[idx[i]] - g.v[idx[0]]).cross(g.v[idx[i + 1]] - g.v[idx[0]])
        if n.length < 1e-10:
            continue
        n.normalize()
        turn = V(0, 0, 1).rotation_difference(n)
        rays = [turn @ d for d in dirs]
        spots = [c] + [g.v[i].lerp(c, 0.12) for i in idx]
        for i in range(1, len(idx) - 1):  # a big face may show only between the things that lie on it
            a, b, e = g.v[idx[0]], g.v[idx[i]], g.v[idx[i + 1]]
            k = min(12, int(max((b - a).length, (e - a).length, (e - b).length) / 0.035))
            spots += [a + (b - a) * ((x + 0.33) / k) + (e - a) * ((y + 0.33) / k) for x in range(k) for y in range(k - x)] if k > 1 else []
        for p in spots:
            o = p + n * 0.004
            if any(bvh.ray_cast(o, w, 3.0)[0] is None for w in rays):
                keep.append(f)
                break
    g.f = keep
    return g


def pieces(g):
    """The separate solids of a part."""
    par = list(range(len(g.v)))

    def find(i):
        while par[i] != i:
            par[i] = par[par[i]]
            i = par[i]
        return i
    for idx, _, _ in g.f:
        a = find(idx[0])
        for j in idx[1:]:
            par[find(j)] = a
    res = {}
    for idx, c, k in g.f:
        q, mp = res.setdefault(find(idx[0]), (Geo(), {}))
        out = []
        for i in idx:
            if i not in mp:
                mp[i] = len(q.v)
                q.v.append(g.v[i])
            out.append(mp[i])
        q.f.append((tuple(out), c, k))
    return [q for q, _ in res.values()]


def painter(g, solid, ground=0.0):
    """The brush of a miniature painter: deep corners are darker and richer, edges are lighter, the feet are a bit darker than the head."""
    wide = ao_with(g, solid, 0.32, 0.60, ground)
    near = ao_with(g, solid, 0.085, 0.32, None)
    cur = curvature(g)

    def paint(i, c, code):
        if code in (GLOW, TGLOW):
            return c
        a = wide[i] * near[i]
        if code in (TEAM, STAND, GLASS):
            return tuple(v * a for v in c)
        k = clamp(-cur[i] * 1.3, 0, 0.30)
        e = clamp((cur[i] - 0.20) * 1.5) * (0.30 if code == METAL else 0.16)
        c = shade(c, a * (1 - k) * lerp(0.88, 1.0, smooth(0, 0.9, g.v[i].y)))
        return mix(c, mix(c, (1, 1, 1), 0.75), e)
    return paint


def fist_(s, r, c, d, grip=(0, 1, 0)):
    """A closed hand about the origin: d the direction of the forearm, grip the axis of what it holds."""
    g = ball((0.06 * r, 0, -0.30 * r), (0.80 * r, 0.92 * r, 0.74 * r), c, SKIN, 14, 9)
    for k, y in enumerate((0.60, 0.02, -0.55)):
        q = 0.76 * r * (1 - 0.06 * k)
        g += tube([(math.sin(math.radians(a)) * q, y * r, math.cos(math.radians(a)) * q) for a in (120, 75, 30, -15, -58)], [0.27 * r, 0.33 * r, 0.33 * r, 0.32 * r, 0.27 * r], 10, c, SKIN)
    g += tube([(-0.52 * r, 0.05 * r, -0.45 * r), (-0.82 * r, 0.42 * r, 0.10 * r), (-0.46 * r, 0.80 * r, 0.62 * r)], [0.34 * r, 0.33 * r, 0.26 * r], 10, c, SKIN)
    if s < 0:
        g.xform(Matrix.Diagonal((-1.0, 1.0, 1.0, 1.0)))
    return aim(fuse(g, 270, r * 0.105, 2, 0), (0, 0, 0), Vector(d) - Vector(grip) * Vector(d).dot(Vector(grip)) if abs(Vector(d).dot(Vector(grip))) < 0.93 else (0, 0, 1), grip)


def fur(c, R, r, color, n=12, tip=None, sx=1.08, sz=0.95, seed=1):
    """A thick collar of tufts."""
    q = np.random.default_rng(seed)
    g = torus((0, 0, 0), R, r * 0.85, 22, 7, color, SKIN, sx, sz)
    for i in range(n * 2):
        a = i * math.pi / n + q.uniform(-0.1, 0.1)
        o = 1 if i % 2 else 0
        p = V(math.sin(a) * R * sx, -0.01 + 0.03 * o, math.cos(a) * R * sz)
        d = V(math.sin(a), 0, math.cos(a))
        g += tube([p, p + d * r * 1.05 + V(0, r * (0.35 - 0.75 * o), 0), p + d * r * (1.45 + 0.2 * o) - V(0, r * (0.35 + 0.8 * o), 0)], [r * 0.80, r * 0.62, r * 0.12], 8, color if o else (tip or shade(color, 1.18)), SKIN)
    return fuse(g, 480, 0.024, 1, 1).move(*c)


# =============================================================== FACES (about the middle of the head)
def eye(x, y, z, r=0.115, iris=rgb("3a2418"), white=WHT, tall=1.22, tilt=0, out=12, lid=None, look_=0.0, lash=rgb("33222c")):
    """One smooth ball: the white in the shade of the lid, the iris with a dark rim and light from below, the pupil, two sparks."""
    s = 1 if x > 0 else -1
    N = 20 * G.FINE
    off = V(-s * 0.13 + look_ / r, -0.03, 0)
    dark, light = shade(iris, 0.34), mix(iris, WHT, 0.34)
    pup = rgb("15121c")
    g = Geo()

    def at(rho, a):
        k = 1 - rho * rho
        px, py = rho * math.cos(a) + off.x * k, rho * math.sin(a) + off.y * k
        return V(px * r, py * r * tall, math.sqrt(max(0.0, 1 - px * px - py * py)) * r * 0.62)
    zones = ((0.0, 0.36, 0), (0.36, 0.60, 1), (0.60, 0.70, 2), (0.70, 0.88, 3), (0.88, 1.0, 3))

    def tone(kind, a, rho):
        up = math.sin(a)
        if kind == 0:
            return pup
        if kind == 1:
            return mix(light, mix(iris, dark, 0.55), smooth(-0.9, 0.7, up))
        if kind == 2:
            return dark
        return mix(white, mix(white, rgb("8f8fb8"), 0.62), smooth(0.15, 1.0, up * rho) if rho > 0.5 else 0.0)
    for a0, a1, kind in zones:
        for j in range(N):
            p, q = 2 * math.pi * j / N, 2 * math.pi * (j + 1) / N
            base = len(g.v)
            if a0 == 0:
                g.v += [at(0, 0), at(a1, p), at(a1, q)]
                g.f.append(((base, base + 1, base + 2), [pup] * 3, SKIN))
            else:
                g.v += [at(a0, p), at(a1, p), at(a1, q), at(a0, q)]
                g.f.append(((base, base + 1, base + 2, base + 3), [tone(kind, p, a0), tone(kind, p, a1), tone(kind, q, a1), tone(kind, q, a0)], SKIN))
    _weld_soft(g)
    k = V(off.x * r, off.y * r * tall, 0)
    g += ball((k.x + s * r * 0.24, k.y + r * 0.38, r * 0.545), (r * 0.20, r * 0.23, r * 0.09), (1, 1, 1), GLOW, 9, 5)
    g += ball((k.x - s * r * 0.24, k.y - r * 0.34, r * 0.560), (r * 0.095, r * 0.105, r * 0.05), (1, 1, 1), GLOW, 7, 4)
    if lid:
        g += ellipsoid((0, r * 0.06, -r * 0.02), (r * 1.10, r * tall * 1.06, r * 0.78), 20, 6, lid, SKIN, 14, 90)
        pts = [(math.sin(a) * r * 1.075, r * 0.06 + r * tall * 1.06 * 0.24, math.cos(a) * r * 0.765 - r * 0.02) for a in np.linspace(-1.45, 1.45, 9)]
        g += tube(pts, [r * v for v in (0.05, 0.075, 0.09, 0.10, 0.10, 0.10, 0.09, 0.075, 0.05)], 6, lash, SKIN, sharp=True)
    elif lash:
        aa = np.linspace(168, 8, 9) if s > 0 else np.linspace(12, 172, 9)
        pts = [(math.cos(math.radians(a)) * r * 1.0, math.sin(math.radians(a)) * r * tall * 1.0, r * (0.06 + 0.10 * math.sin(math.radians(a)))) for a in aa]
        pts.append((s * r * 1.17, r * tall * 0.24, r * 0.0))
        g += tube(pts, [r * v for v in (0.03, 0.07, 0.10, 0.12, 0.13, 0.135, 0.13, 0.12, 0.10, 0.02)], 6, lash, SKIN, sharp=True)
    return g.rot(rx=-4, ry=s * out, rz=s * tilt).move(x, y, z)


def _weld_soft(g, eps=1e-5):
    """Equal points become one, the colours stay with the corners."""
    keys, mp, vs = {}, [], []
    for v in g.v:
        k = (round(v.x / eps), round(v.y / eps), round(v.z / eps))
        if k not in keys:
            keys[k] = len(vs)
            vs.append(v)
        mp.append(keys[k])
    g.v = vs
    g.f = [(tuple(mp[i] for i in idx), c, k) for idx, c, k in g.f]
    return g


def glow_eye(x, y, z, r, c, tall=1.0, tilt=0, out=12):
    s = 1 if x > 0 else -1
    g = ball((0, 0, 0), (r, r * tall, r * 0.55), c, GLOW, 16, 8)
    g += ball((0, 0, r * 0.25), (r * 0.55, r * tall * 0.60, r * 0.42), tuple(min(1, v * 0.4 + 0.65) for v in c), GLOW, 12, 6)
    return g.rot(ry=s * out, rz=s * tilt).move(x, y, z)


def eyes(x=0.185, y=0.03, z=0.415, r=0.115, **k):
    return eye(-x, y, z, r, **k) + eye(x, y, z, r, **k)


def brows(c, x=0.19, y=0.215, z=0.42, L=0.21, tilt=16, r=0.034):
    """tilt > 0: angry"""
    g = Geo()
    for s in (-1, 1):
        k = s  # thick at the nose, thin outside
        g += tube([(-k * L * 0.52, -0.004, -0.004), (-k * L * 0.18, 0.016, 0.016), (k * L * 0.22, 0.020, 0.006), (k * L * 0.56, -0.010, -0.05)], [r * 0.95, r * 1.15, r * 0.92, r * 0.28], 8, c, SKIN, flat=1.0, step=14).rot(rz=s * tilt, ry=s * 16).move(s * x, y, z)
    return g


def mouth(w=0.20, y=-0.19, z=0.445, c=rgb("5a2430"), drop=0.05, r=0.018, teeth=False):
    if teeth:
        g = ball((0, y, z - 0.03), (w * 0.62, 0.080, 0.05), c, SKIN, 18, 8)
        g += rbox((0, y + 0.026, z + 0.004), (w * 0.88, 0.046, 0.05), 0.014, WHT, SKIN) + rbox((0, y - 0.044, z - 0.004), (w * 0.56, 0.026, 0.05), 0.010, WHT, SKIN)
        for k in (-1, 0, 1):
            g += rbox((k * w * 0.22, y + 0.026, z + 0.026), (0.008, 0.046, 0.01), 0.002, mix(c, WHT, 0.55), SKIN)
        return g
    pts = [(t * w / 2, y - drop * (1 - t * t), z - 0.05 * t * t) for t in np.linspace(-1, 1, 9)]
    return tube(pts, [r * (0.55 + 0.55 * (1 - abs(t) ** 2)) for t in np.linspace(-1, 1, 9)], 6, c, SKIN, sharp=True)


def nose(c, r=0.065, y=-0.075, z=0.475):
    g = ball((0, y, z), (r, r * 0.86, r), c, SKIN, 14, 9)
    tip = mix(c, (1.0, 0.42, 0.36), 0.45)
    f = lambda p: mix(c, tip, smooth(z + r * 0.1, z + r * 0.9, p.z))
    g.f = [(idx, [f(g.v[i]) for i in idx], k) for idx, _, k in g.f]
    return g


def beard(c, w=0.44, h=0.42, y=-0.20, z=0.16, point=0.0, braids=False):
    """A full beard under the face: strands moulded into one piece, lighter to the tips."""
    g = Geo()
    for row, n, k0 in ((0, 9, 1.0), (1, 6, 0.70)):
        for i in range(n):
            a = lerp(-1.75, 1.75, i / (n - 1)) * (1 if row == 0 else 0.62)
            k = math.cos(a * 0.62)
            L = (h * (0.42 + 0.62 * k) + point * max(0, k - 0.7) * 2) * k0
            b = V(math.sin(a) * w, y + 0.13 * (1 - k), z + math.cos(a) * 0.27 + row * 0.055)
            sw = 0.035 * math.sin(i * 2.4 + row)
            g += tube([b + V(0, 0.09, -0.02), b + V(sw, -L * 0.45, 0.05), b + V(-math.sin(a) * 0.10 - sw, -L, 0.03 - 0.02 * k)], [0.095, 0.105, 0.02], 10, c, SKIN)
    g += ball((0, y - 0.02, z + 0.14), (w * 0.74, h * 0.38, 0.20), c, SKIN, 16, 9)
    lo, light = y - h * 1.0 - point * 0.6, mix(c, WHT, 0.20)
    g = fuse(g, 760, 0.024, 2, 1, tint=lambda p, q, col: mix(shade(c, 0.86), light, 1 - smooth(lo, y - 0.02, p.y)))
    if braids:
        for s in (-1, 1):
            for k in range(3):
                g += ball((s * 0.17, y - h * 0.62 - k * 0.12, z + 0.27), 0.082 - k * 0.012, c, SKIN, 12, 8)
            g += torus((s * 0.17, y - h * 0.62 - 0.33, z + 0.27), 0.045, 0.024, 12, 5, GOLD, METAL)
            g += lock([(s * 0.17, y - h * 0.62 - 0.33, z + 0.27), (s * 0.17, y - h * 0.62 - 0.44, z + 0.28)], 0.045, light)
    return g


def moustache(c, w=0.24, y=-0.145, z=0.47, up=0.04, r=0.055):
    g = Geo()
    for s in (-1, 1):
        g += tube([(s * 0.012, y, z), (s * w * 0.42, y - 0.040, z - 0.012), (s * w * 0.78, y - 0.012 + up * 0.35, z - 0.06), (s * w * 1.02, y + up * 1.15, z - 0.11)], [r * 0.85, r * 1.08, r * 0.66, 0.010], 9, c, SKIN)
        g += tube([(s * 0.02, y + r * 0.35, z + r * 0.45), (s * w * 0.45, y - 0.015, z + r * 0.50), (s * w * 0.80, y + up * 0.6, z - 0.045)], [r * 0.35, r * 0.42, 0.008], 6, mix(c, WHT, 0.18), SKIN)
    return g


def hair_cap(c, r=0.53, cut=12, y=0.02, front=0.0, n=15, tris=760, part=0.10, back=-34, hat=None):
    """Hair over the skull: strands from the crown, moulded into one piece; cut: how high (degrees) the fringe ends;
    hat: above this height the hair is pressed down."""
    g = ball((0, y + 0.05, -0.10), (r * 0.955, r * 0.90, r * 0.86), c, SKIN, 24, 13)
    top = V(part, y + r * 0.93, -0.08)
    q = np.random.default_rng(3)
    for i in range(n):
        az = 2 * math.pi * (i + 0.5) / n
        f = smooth(0.30, 0.52, math.cos(az))  # 1 in front, 0 behind
        end = lerp(back, cut + 2, f) + q.uniform(-4, 4)
        pts = [top]
        for t in (0.35, 0.70, 1.0):
            el = math.radians(lerp(88, end, t))
            a = az + 0.16 * t
            pts.append(V(math.sin(a) * math.cos(el) * r * 0.965, y + math.sin(el) * r * 0.95, math.cos(a) * math.cos(el) * r * 0.945 - 0.03))
        g += tube(pts, [0.07, 0.115, 0.115, 0.045], 10, c, SKIN)
    if hat is not None:
        g.deform(lambda v: v if v.y < hat else V(v.x * 0.78, hat + (v.y - hat) * 0.15, v.z * 0.78))
    light, dark = mix(c, WHT, 0.16), shade(c, 0.80)
    return fuse(g, tris, 0.024, 1, 1, tint=lambda p, k, col: mix(dark, light, smooth(-0.35, 0.45, p.y)))


def lock(pts, r, c, code=SKIN):
    """A strand: thick at the first point, sharp at the last."""
    n = len(pts)
    if n == 2:
        a, b = Vector(pts[0]), Vector(pts[1])
        pts, n = [a, (a + b) / 2, b], 3
    return tube(pts, [max(0.008, r * (1 - (i / (n - 1)) ** 1.6)) for i in range(n)], 9, c, code)


def feather(L, w, d, c, code=SKIN):
    """A feather up from the origin: a rounded blade with a quill."""
    rr = []
    for i in range(6):
        t = i / 5
        k = math.sin(math.pi * min(1, 0.16 + 0.84 * t ** 1.25)) ** 0.62 if t < 1 else 0.0
        rr.append([V(math.cos(a) * w * k, L * t, math.sin(a) * d * k - 0.10 * L * t * t) for a in np.linspace(0, 2 * math.pi, 9)[:-1]])
    g = loft(rr[::-1], c, code, cap1=True)
    return g


def leaf(L, w, c, bend_=0.25, code=SKIN):
    """A pointed leaf up from the origin, folded along the rib and bent forward; lighter on the rib."""
    g = Geo()
    n = 5
    for i in range(n + 1):
        t = i / n
        k = math.sin(math.pi * t ** 0.80) ** 0.85 if 0 < t < 1 else 0.0
        z = bend_ * L * t * t
        g.v += [V(-w * k, L * t, z + w * 0.30 * k), V(0, L * t, z), V(w * k, L * t, z + w * 0.30 * k), V(0, L * t, z - 0.016 - 0.02 * k)]
    lo, hi = shade(c, 0.74), mix(c, rgb("f0ff9a"), 0.35)
    tone = lambda i: hi if i % 4 == 1 else lo if i % 4 == 3 else c
    for i in range(n):
        for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
            q = (i * 4 + a, i * 4 + b, i * 4 + 4 + b, i * 4 + 4 + a)
            g.f.append((q, [tone(x) for x in q], code))
    return g


def crest(y, z, r, w, a0=-10, a1=110, color=GOLD, code=METAL, h=1.0, n=9):
    """A ridge over the crown of a helmet, from the forehead (a0, degrees from the top to the front) to the nape."""
    pts = [(0, y + math.cos(math.radians(a)) * r[1], z - math.sin(math.radians(a)) * r[2]) for a in np.linspace(a0, a1, n)]
    return tube(pts, [w * (0.8 + 0.2 * math.sin(math.pi * i / (n - 1))) for i in range(n)], 8, color, code, sharp=True, up=(1, 0, 0), flat=h)


def horn(s, pts, r, c=BONE, bands=None, ridges=5):
    """A bent horn with growth rings, darker at the root."""
    P, R = bend([Vector((s * x, y, z)) for x, y, z in pts], [max(0.010, r * (1 - (i / (len(pts) - 1)) ** 1.3)) for i in range(len(pts))], 9)
    g = tube(P, R, 12, c, SKIN, sharp=True)
    L = [0.0]
    for a, b in zip(P, P[1:]):
        L.append(L[-1] + (b - a).length)
    root = mix(c, rgb("8a6238"), 0.55)

    def along(p):
        i = min(range(len(P)), key=lambda k: (P[k] - p).length_squared)
        return L[i] / L[-1]
    g.f = [(idx, [mix(root, c, smooth(0.0, 0.55, along(g.v[i]))) for i in idx], k) for idx, _, k in g.f]
    for i in range(ridges if r > 0.08 else 0):
        t = (0.14 + 0.13 * i) * L[-1]
        k = max(j for j in range(len(L)) if L[j] <= t)
        f = (t - L[k]) / (L[k + 1] - L[k])
        g += cuff(P[k].lerp(P[k + 1], f), P[k + 1] - P[k], lerp(R[k], R[k + 1], f) * 0.99, 0.0165, mix(root, c, 0.45 + 0.1 * i), SKIN, 12)
    if bands:
        g += cuff(P[0].lerp(P[1], 0.4), P[1] - P[0], r * 1.04, 0.034, bands, METAL, 14)
    return g


def star5(r, d, c, code=METAL, inner=0.45, n=5):
    return plate([((r if i % 2 == 0 else r * inner) * math.sin(i * math.pi / n), (r if i % 2 == 0 else r * inner) * math.cos(i * math.pi / n)) for i in range(n * 2)], d, c, code, 0.10, None, d * 1.4)


def leaf_ear(h, w, d, c, inner=None):
    rings = []
    for i in range(7):
        t = i / 6
        k = (1 - t ** 1.7) * (0.80 + 0.27 * math.sin(math.pi * min(t * 1.4, 1)))
        rings.append(ring(0, h * t, 0, max(w * k, 0.0), max(d * k, 0.0), 10))
    g = loft(rings, c, SKIN)
    if inner:
        g += loft([ring(0, h * (0.08 + 0.66 * i / 5), d * 0.5 * (1 - i / 5 * 0.6), w * 0.66 * (1 - (i / 5) ** 1.7), d * 0.6 * (1 - (i / 5) ** 1.7), 8) for i in range(6)], inner, SKIN)
    return g


# ================================================================= WEAPONS (the grip at the origin, up along +Y)
def sword(L=0.95, w=0.085, c=STEEL, guard=GOLD, grip=LEATHER, curve=0.0, gw=0.22):
    """A blade with a groove, a bent guard with knobs, a bound grip."""
    g = Geo()
    rings = []
    for t in (0.0, 0.2, 0.4, 0.6, 0.78, 0.90, 1.0):
        k = w * (1.04 - 0.10 * t if t < 0.8 else 0.96 * max(0.03, (1 - t) / 0.22) ** 0.75)
        z = curve * t * t
        y = 0.16 + L * t
        rings.append([V(-k, y, z), V(-k * 0.42, y, z - 0.026), V(0, y, z - 0.014), V(k * 0.42, y, z - 0.026), V(k, y, z), V(k * 0.42, y, z + 0.026), V(0, y, z + 0.014), V(-k * 0.42, y, z + 0.026)])
    g += loft(rings, c, METAL, cap0=True, cap1=True).oriented()
    g.f = [(i, shade(q, 0.86) if len(i) == 4 and abs(g.fc(i).x) < w * 0.36 and g.fc(i).y < 0.16 + L * 0.74 else q, k) for i, q, k in g.f]
    g += tube([(-gw, 0.185, 0), (-gw * 0.5, 0.145, 0), (0, 0.135, 0), (gw * 0.5, 0.145, 0), (gw, 0.185, 0)], [0.030, 0.034, 0.046, 0.034, 0.030], 8, guard, METAL)
    for s in (-1, 1):
        g += ball((s * gw, 0.19, 0), 0.044, guard, METAL, 10, 6)
    g += rbox((0, 0.15, 0), (0.115, 0.10, 0.10), 0.025, guard, METAL)
    g += tube([(0, -0.15, 0), (0, 0.12, 0)], 0.040, 8, grip, SKIN)
    for k in range(4):
        g += torus((0, -0.115 + k * 0.06, 0), 0.040, 0.013, 10, 4, shade(grip, 0.65), SKIN)
    g += ball((0, -0.185, 0), 0.062, guard, METAL, 12, 8) + torus((0, -0.145, 0), 0.044, 0.016, 10, 5, guard, METAL)
    return g


def shaft(y0, y1, r, wood=WOOD, wrap=None):
    """A wooden handle: a bit uneven, bound where the hand is, a metal cap below."""
    n = 6
    g = tube([(0.006 * math.sin(i * 2.1), lerp(y0, y1, i / n), 0.006 * math.cos(i * 1.7)) for i in range(n + 1)], [r * (1 + 0.07 * math.sin(i * 2.6)) for i in range(n + 1)], 8, wood, SKIN, sharp=True)
    w = wrap or shade(wood, 0.55)
    for k in range(4):
        g += torus((0, -0.13 + k * 0.055, 0), r * 1.02, 0.016, 10, 5, w, SKIN)
    return g + ball((0, y0, 0), r * 1.35, shade(STEEL, 0.75), METAL, 10, 7)


def axe(L=0.95, c=STEEL, wood=WOOD, two=False, s=1.0):
    g = shaft(-0.30, L - 0.22, 0.045, wood)
    cv = [(0.36 + 0.115 * math.cos(a), 0.06 + 0.335 * math.sin(a)) for a in np.linspace(1.15, -1.15, 8)]
    p = [(0.03, 0.125), (0.16, 0.16)] + cv + [(0.16, -0.11), (0.03, -0.105)]
    for q in ((1, -1) if two else (1,)):
        b = plate([(q * x * s, y * s) for x, y in p], 0.046, c, METAL, 0.20, (q * 0.25 * s, 0.03 * s)).move(0, L - 0.42, 0)
        g += b + ball((q * 0.215 * s, L - 0.40, 0), (0.055, 0.055, 0.062), GOLD, METAL, 10, 6)
    g += rbox((0, L - 0.42, 0), (0.135, 0.28, 0.135), 0.03, rgb("6a7086"), METAL) + ball((0, L - 0.24, 0), (0.06, 0.05, 0.06), GOLD, METAL, 10, 6)
    if not two:
        g += cone((-0.05, L - 0.41, 0), (-0.21 * s, L - 0.40, 0), 0.060, 8, c, METAL)
    return g


def hammer(L=0.85, c=STEEL, wood=WOOD, s=1.0, band=GOLD):
    g = shaft(-0.25, L - 0.2, 0.048, wood)
    g += rbox((0, L - 0.12, 0), (0.44 * s, 0.29 * s, 0.29 * s), 0.05, c, METAL)
    for q in (-1, 1):
        g += rbox((q * 0.275 * s, L - 0.12, 0), (0.12 * s, 0.37 * s, 0.37 * s), 0.05, c, METAL)
        g += rbox((q * 0.17 * s, L - 0.12, 0), (0.055, 0.34 * s, 0.34 * s), 0.02, band, METAL)
        g += plate([(0, 0.085 * s), (0.05 * s, 0), (0, -0.085 * s), (-0.05 * s, 0)], 0.012, band, METAL, 0.2, None, 0.012).move(0, L - 0.12, q * 0.148 * s)
    return g


def staff(L=1.35, c=WOOD, r=0.04, y0=-0.45):
    n = 7
    g = tube([(0.012 * math.sin(i * 1.9), y0 + L * i / n, 0.010 * math.cos(i * 2.3)) for i in range(n + 1)], [r * (1 + 0.10 * math.sin(i * 2.6 + 1)) for i in range(n + 1)], 8, c, SKIN, sharp=True)
    for k in range(4):
        g += torus((0, -0.12 + k * 0.055, 0), r * 1.03, 0.014, 10, 5, shade(c, 0.55), SKIN)
    return g + ball((0, y0, 0), r * 1.3, shade(c, 0.6), SKIN, 9, 6)


def crystal(c, r=0.13, h=0.36, code=GLASS):
    return loft([ring(0, -h * 0.5, 0, 0.002, 0.002, 6), ring(0, -h * 0.12, 0, r, r, 6), ring(0, h * 0.12, 0, r * 0.92, r * 0.92, 6), ring(0, h * 0.5, 0, 0.002, 0.002, 6)], c, code)


def round_shield(r=0.42, c=rgb("3f7fe8"), rimc=GOLD, boss=GOLD):
    """Faces +Z."""
    g = lathe([(0.0, 0.10), (r * 0.5, 0.085), (r * 0.9, 0.03), (r * 0.9, -0.03), (0.0, -0.02)], 26, c, SKIN)
    g += torus((0, 0.01, 0), r * 0.93, 0.052, 26, 7, rimc, METAL)
    g += torus((0, 0.078, 0), r * 0.60, 0.018, 22, 4, rimc, METAL)
    for i in range(10):
        a = math.radians(i * 36 + 18)
        g += ball((math.sin(a) * r * 0.93, 0.058, math.cos(a) * r * 0.93), (0.028, 0.020, 0.028), shade(rimc, 1.25), METAL, 7, 4)
    g += ball((0, 0.10, 0), (r * 0.27, r * 0.20, r * 0.27), boss, METAL, 16, 9) + torus((0, 0.095, 0), r * 0.27, 0.022, 18, 5, shade(boss, 0.8), METAL)
    return g.oriented().rot(rx=90)


def skull(s=1.0, c=BONE, eyes_=INK, glow=False):
    g = ball((0, 0.04, 0), (0.20, 0.19, 0.20), c, SKIN, 18, 11) + rbox((0, -0.13, 0.06), (0.20, 0.13, 0.17), 0.04, c, SKIN)
    for q in (-1, 1):
        g += ball((q * 0.12, -0.04, 0.12), (0.075, 0.05, 0.07), c, SKIN, 10, 7) + ball((q * 0.08, 0.085, 0.155), (0.07, 0.030, 0.045), c, SKIN, 10, 6)
    g = fuse(g, 420, 0.018, 2, 0)
    for q in (-1, 1):
        g += ball((q * 0.08, 0.022, 0.165), (0.056, 0.062, 0.05), eyes_, GLOW if glow else SKIN, 12, 7)
        g += rbox((q * 0.045, -0.16, 0.152), (0.018, 0.07, 0.02), 0.004, INK, SKIN)
    g += rbox((0, -0.16, 0.152), (0.018, 0.07, 0.02), 0.004, INK, SKIN)
    g += ball((0, -0.05, 0.19), (0.025, 0.035, 0.025), INK, SKIN, 7, 4)
    return g.scale(s)


def flame(c0, c1, h=0.5, r=0.16, code=GLOW):
    """A drop with a curl at the tip, a bright heart in front."""
    g = Geo()
    for k, c, z in ((1.0, c0, 0.0), (0.60, c1, r * 0.42)):
        rr = []
        for i in range(11):
            t = i / 10
            q = r * k * (math.sin(math.pi * min(1, 0.10 + t * 0.90)) ** 0.75) * (1 - t * 0.35) if t < 1 else 0.0
            rr.append(ring(r * 0.55 * k * math.sin(t * 4.4) * t, t * h * k + 0.0, z * (1 - 0.6 * t), max(q, 0.0), max(q * 0.75, 0.0), 14))
        g += loft(rr, c, code, cap0=True)
    return g


def hood(c, inner=INK, r=0.58, back=0.34, open_=0.40, tip=True, trim=None):
    """A deep hood with a thick edge, its peak falls back; below it lies on the shoulders."""
    def form(v):
        y = v.y + (max(0, -v.z - 0.1) * 0.16 - max(0, v.y - 0.3) * 0.10 if tip else 0)
        z = v.z - (max(0, v.y) ** 2 * back * 1.4 if tip else 0)
        k = 1 + 0.16 * smooth(-0.20, -0.56, v.y)
        w = 1 + 0.018 * math.cos(math.atan2(v.x, -v.z) * 9) * smooth(0.35, -0.4, v.y)
        return V(v.x * k * w, y, z * k * w)
    a = math.degrees(math.asin(min(0.95, open_ / r)))
    return shell((0, 0.03, -0.05), (r, r * 0.98, r * 0.98), c, SKIN, a * 1.0, a * 1.08, a * 1.16, 0.045, inner, (0.062, trim or shade(c, 1.10), SKIN), 36, 9, form)


def tagged(a, part=0, piv=(0, 0, 0)):
    n = len(a["pos"])
    a["uv"] = np.tile(np.array([part, piv[0]], np.float32), (n, 1))
    a["uv1"] = np.tile(np.array([piv[1], piv[2]], np.float32), (n, 1))
    return a


def join(parts):
    res = {q: np.concatenate([p[q] for p in parts]) for q in ("pos", "nrm", "col", "uv", "uv1")}
    base, tri = 0, []
    for p in parts:
        tri.append(p["tri"] + base)
        base += len(p["pos"])
    res["tri"] = np.concatenate(tri)
    return res


def ao_with(g, bvh, dist, strength, ground=0.0):
    out = []
    dirs = G._DIRS[::2]
    for p, n in zip(g.v, vertex_normals(g)):
        q = V(0, 0, 1).rotation_difference(n)
        o = p + n * 0.012
        hit = 0.0
        for d in dirs:
            w = q @ d
            loc, _, _, dd = bvh.ray_cast(o, w, dist)
            if loc is not None:
                hit += 1.0 - (dd / dist) ** 2 * 0.6
            elif w.y < -0.05 and ground is not None:
                t = (o.y - ground) / -w.y
                if 0 <= t < dist:
                    hit += 1.0 - (t / dist) ** 2 * 0.6
        out.append(1.0 - strength * hit / len(dirs))
    return out
