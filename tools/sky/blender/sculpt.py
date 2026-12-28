"""The finer kit of the figures: rounder solids, bent tubes, and Blender itself where a form has to be moulded:
fuse() makes one skin out of overlapping solids, rock() cuts stones, shell() is a cap with a clean opening.
The names of geo.py (ellipsoid, tube, torus, lathe) are replaced on purpose: scenery keeps the light versions."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import geo as G
from geo import *  # noqa: F403
from geo import _weld


def smooth(a, b, v):
    t = clamp((v - a) / (b - a))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return tuple(lerp(a[k], b[k], t) for k in range(3))


def shade(c, k):
    """k < 1: darker and richer, k > 1: lighter."""
    return tuple(clamp(v ** (1 + 0.25 * (1 - k)) * k) for v in c) if k <= 1 else mix(c, (1, 1, 1), min(1, k - 1))


# ================================================================== SOLIDS
def lathe(profile, n=12, color=WHITE, code=MATTE, sx=1.0, sz=1.0, phase=0.0, cap0=False, cap1=False, power=2.0):
    n = round(n * 1.2) if n >= 14 else n
    rings = [ring(0, y, 0, max(r, 0.0) * sx, max(r, 0.0) * sz, n * G.FINE if n > 6 else n, phase, power) for r, y in profile]
    return loft(rings, color, code, cap0=cap0, cap1=cap1)


def spline(profile, k=3):
    """The same (radius, y) profile without corners."""
    pts = [Vector((r, y, 0)) for r, y in profile]
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(k):
            out.append(_cr(a, b, c, d, j / k))
    out.append(pts[-1])
    return [(max(0.0, p.x), p.y) for p in out]


def ellipsoid(c, r, n=14, m=9, color=WHITE, code=MATTE, lat0=-90.0, lat1=90.0, power=2.0, vpower=2.0, phase=0.0):
    size = max(r)
    if size < 0.03:
        n, m = min(n, 7), min(m, 4)
    elif size < 0.055:
        n, m = min(n, 8), min(m, 5)
    elif size < 0.10:
        n, m = min(n, 10), min(m, 6)
    elif size < 0.15:
        n, m = min(n, 14), min(m, 8)
    elif size > 0.40:
        n, m = max(n, 26), m
    n, m = n * G.FINE, m * G.FINE
    rings = []
    for i in range(m + 1):
        lat = math.radians(lerp(lat0, lat1, i / m))
        cl, sl = math.cos(lat), math.sin(lat)
        cl = math.copysign(abs(cl) ** (2.0 / vpower), cl) if abs(cl) > 1e-6 else 0.0
        sl = math.copysign(abs(sl) ** (2.0 / vpower), sl)
        rings.append(ring(c[0], c[1] + r[1] * sl, c[2], r[0] * cl, r[2] * cl, n, phase, power))
    return loft(rings, color, code)


def ball(c, r, color, code=SKIN, n=18, m=11, p=2.0, vp=2.0):
    r = r if isinstance(r, tuple) else (r, r, r)
    return ellipsoid(c, r, n, m, color, code, power=p, vpower=vp)


def torus(c, R, r, n=16, m=6, color=WHITE, code=MATTE, sx=1.0, sz=1.0, arc=(0, 360), flat=1.0):
    full = arc[1] - arc[0] >= 359.9
    n = min(n, 7 if R < 0.04 else 10 if R < 0.085 else 14 if R < 0.13 else 18) if R < 0.2 else max(n, 20) if R < 0.4 else max(n, 30)
    m = min(m, 4 if r < 0.0185 else 5 if r < 0.032 else 6) if r < 0.06 else max(m, 7)
    if not full:
        n = max(3, round(n * (arc[1] - arc[0]) / 360))
    n, m = n * G.FINE, m * G.FINE
    rings = []
    for i in range(n + 1):
        a = math.radians(arc[0] + (arc[1] - arc[0]) * i / n)
        base = Vector(c) + V(math.sin(a) * sx * R, 0, math.cos(a) * sz * R)
        dn = V(math.sin(a) / sx, 0, math.cos(a) / sz).normalized()
        rings.append([base + dn * (math.cos(2 * math.pi * j / m) * r) + V(0, math.sin(2 * math.pi * j / m) * r * flat, 0) for j in range(m)])
    return loft(rings, color, code, cap0=not full, cap1=not full, flip=True)


def _cr(a, b, c, d, t):
    return b + (c - a) * (0.5 * t) + (a * 2 - b * 5 + c * 4 - d) * (0.5 * t * t) + (b * 3 - a - c * 3 + d) * (0.5 * t ** 3)


def bend(pts, radii, step=17.0):
    """A polyline and its radii with the corners turned into bends."""
    n = len(pts)
    if n < 3:
        return pts, radii
    dirs = [(pts[i + 1] - pts[i]) for i in range(n - 1)]
    turn = [0.0] + [math.degrees(dirs[i - 1].angle(dirs[i], 0.0)) for i in range(1, n - 1)] + [0.0]
    P, R = [], []
    for i in range(n - 1):
        k = max(1, min(6, math.ceil((turn[i] + turn[i + 1]) * 0.5 / step)))
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, n - 1)]
        if i == 0:
            a = b * 2 - c
        if i == n - 2:
            d = c * 2 - b
        ra, rb, rc, rd = radii[max(i - 1, 0)], radii[i], radii[i + 1], radii[min(i + 2, n - 1)]
        for j in range(k):
            t = j / k
            P.append(_cr(a, b, c, d, t))
            R.append(max(min(rb, rc) * 0.9, _cr(V(ra, 0, 0), V(rb, 0, 0), V(rc, 0, 0), V(rd, 0, 0), t).x))
    return P + [pts[-1]], R + [radii[-1]]


def tube(pts, radii, n=8, color=WHITE, code=MATTE, caps=True, flat=1.0, up=None, phase=0.0, sharp=False, step=None):
    """A bent tube with round ends; sharp: the corners stay (lightning, cut metal)."""
    pts = [Vector(p) for p in pts]
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(pts)
    rm = max(radii)
    if not sharp:
        pts, radii = bend(pts, list(radii), step or (30 if rm < 0.03 else 20 if rm < 0.07 else 15))
    n = (min(n, 4) if rm < 0.0125 else min(n, 5) if rm < 0.022 else min(n, 6) if rm < 0.04 else min(max(n, 7), 8) if rm < 0.07 else max(n, 10) if rm < 0.13 else max(n, 12)) * G.FINE
    dirs = []
    for i in range(len(pts)):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        dirs.append(d.normalized() if d.length > 1e-6 else V(0, 1, 0))
    ref = Vector(up) if up else (V(0, 0, 1) if abs(dirs[0].y) > 0.9 else V(0, 1, 0))
    nx = (ref - dirs[0] * ref.dot(dirs[0])).normalized()
    frames, prev = [], dirs[0]
    for d in dirs:
        nx = prev.rotation_difference(d) @ nx
        nx = (nx - d * nx.dot(d)).normalized()
        frames.append((nx, d.cross(nx), d))
        prev = d

    def circle(p, fr, r):
        x, y, _ = fr
        return [p + x * (math.cos(phase + 2 * math.pi * j / n) * r) + y * (math.sin(phase + 2 * math.pi * j / n) * r * flat) for j in range(n)]
    rings = []
    round_ = [(0.62, 0.0), (0.42, 0.72)] if rm > 0.022 else [(0.45, 0.0)]
    if caps:
        for h, k in round_:
            rings.append(circle(pts[0] - frames[0][2] * radii[0] * h, frames[0], radii[0] * k))
    for p, fr, r in zip(pts, frames, radii):
        rings.append(circle(p, fr, r))
    if caps:
        for h, k in reversed(round_):
            rings.append(circle(pts[-1] + frames[-1][2] * radii[-1] * h, frames[-1], radii[-1] * k))
    return loft(rings, color, code)


def loop(pts, r, color, code=SKIN, m=6, mid=None, flat=1.0):
    """A closed cord along the points."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    mid = Vector(mid) if mid else sum(pts, Vector((0, 0, 0))) / n
    rings = []
    for i in range(n + 1):
        p, d = pts[i % n], (pts[(i + 1) % n] - pts[i - 1 if i < n else n - 1]).normalized()
        x = p - mid
        x = (x - d * x.dot(d)).normalized()
        y = d.cross(x)
        rings.append([p + x * (math.cos(2 * math.pi * j / m) * r) + y * (math.sin(2 * math.pi * j / m) * r * flat) for j in range(m)])
    return loft(rings, color, code)


def cuff(p, d, R, r, color, code=SKIN, n=16, flat=1.0):
    """A ring round a limb: p the place, d the direction of the limb."""
    g = torus((0, 0, 0), R, r, n, 6, color, code, flat=flat)
    q = V(0, 1, 0).rotation_difference(Vector(d).normalized())
    g.v = [q @ v + Vector(p) for v in g.v]
    return g


def aim(g, p, d, up=(0, 1, 0)):
    """+Z of the piece turns to d, +Y stays as near to `up` as it can."""
    z = Vector(d).normalized()
    y = Vector(up)
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    g.v = [x * v.x + y * v.y + z * v.z + Vector(p) for v in g.v]
    return g


# ================================================================ BLENDER
def _evaluated(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    return bpy.data.meshes.new_from_object(ob.evaluated_get(dg))


def _object(g):
    me = bpy.data.meshes.new("s")
    me.from_pydata([tuple(v) for v in g.v], [], [idx for idx, _, _ in g.f])
    me.update()
    ob = bpy.data.objects.new("s", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _drop(*things):
    for x in things:
        if isinstance(x, bpy.types.Object):
            bpy.data.objects.remove(x)
        else:
            bpy.data.meshes.remove(x)


def fuse(g, tris=700, vox=0.026, rounds=3, soft=1, code=SKIN, tint=None):
    """Overlapping solids -> one skin: voxel remesh, smoothing, decimation. The colours are taken from the solids,
    `soft` is how far they run into each other; tint(point, normal, colour) -> colour paints over."""
    ob = _object(g)
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size, m.adaptivity = "VOXEL", vox, 0.0
    m = ob.modifiers.new("s", "SMOOTH")
    m.factor, m.iterations = 0.5, rounds
    full = _evaluated(ob)
    n = sum(len(p.vertices) - 2 for p in full.polygons)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1.0, tris * G.FINE * G.FINE / max(n, 1))
    me = _evaluated(ob)
    me.calc_loop_triangles()
    src = BVHTree.FromPolygons(g.v, [idx for idx, _, _ in g.f])
    fc = [mix(c[0], c[len(c) // 2], 0.5) if isinstance(c, list) else c for _, c, _ in g.f]
    out = Geo()
    out.v = [v.co.copy() for v in me.vertices]
    col = np.array([fc[src.find_nearest(v)[2]] for v in out.v], np.float32)
    ed = np.array([e.vertices[:] for e in me.edges], np.int64).reshape(-1, 2)
    for _ in range(soft):
        s, k = col.copy(), np.ones(len(col), np.float32)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(s, ed[:, a], col[ed[:, b]])
            np.add.at(k, ed[:, a], 1)
        col = s / k[:, None]
    cs = [tuple(float(x) for x in c) for c in col]
    tr = [tuple(t.vertices) for t in me.loop_triangles]
    if tint:
        out.f = [(t, WHITE, code) for t in tr]
        cs = [tuple(clamp(x) for x in tint(p, q, c)) for p, q, c in zip(out.v, vertex_normals(out), cs)]
    out.f = [(t, [cs[i] for i in t], code) for t in tr]
    _drop(ob, me, full)
    return out


def thin(g, ratio):
    """Fewer triangles in a piece of one colour, the form stays."""
    ob = _object(g)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = ratio
    me = _evaluated(ob)
    _, c, k = g.f[0]
    g.v = [v.co.copy() for v in me.vertices]
    g.f = [(tuple(p.vertices), c, k) for p in me.polygons]
    _drop(ob, me)
    return g


def rbox(c, size, bevel=0.02, color=WHITE, code=MATTE, taper=1.0):
    """The box of geo.py, but a wide bevel is round."""
    if bevel < 0.075:
        return G.rbox(c, size, bevel, color, code, taper)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        t = taper if v.co.y > 0 else 1.0
        v.co = Vector((v.co.x * size[0] * t, v.co.y * size[1], v.co.z * size[2] * t))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.45), segments=3, affect="EDGES", profile=0.5, clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    g = Geo()
    g.v = [v.co + Vector(c) for v in bm.verts]
    g.f = [(tuple(v.index for v in f.verts), color, code) for f in bm.faces]
    bm.free()
    return g


def rock(c, size, color, code=SKIN, seed=0, cut=0.055, rough=0.10, turn=8, n=26):
    """A hewn stone: the hull of random points, its edges cut off."""
    r = np.random.default_rng(seed)
    bm = bmesh.new()
    for i in range(n):  # points spread evenly over a rounded box
        y = 1 - 2 * (i + 0.5) / n
        a = i * 2.399963 + r.uniform(-0.25, 0.25)
        q = math.sqrt(1 - y * y)
        p = [q * math.cos(a), y, q * math.sin(a)]
        p = [math.copysign(abs(v) ** 0.52, v) * (1 + r.uniform(-rough, rough)) for v in p]
        bm.verts.new([p[k] * size[k] / 2 for k in range(3)])
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=0.30, verts=bm.verts, edges=bm.edges)
    if cut:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(size) * cut, segments=1, affect="EDGES", profile=0.5, clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=min(size) * 0.012)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    bm.verts.ensure_lookup_table()
    g = Geo()
    g.v = [v.co.copy() for v in bm.verts]
    for f in bm.faces:
        k = 1.0 + 0.10 * (r.random() - 0.5) if f.calc_area() > min(size) ** 2 * 0.05 else 1.07
        g.f.append((tuple(v.index for v in f.verts), tuple(clamp(v * k) for v in color), code))
    bm.free()
    return g.rot(*r.uniform(-turn, turn, 3)).move(*c)


def shell(c, r, color, code=SKIN, side=60.0, up=40.0, down=110.0, thick=0.03, inner=None, rim=None, n=34, m=9, form=None, square=2.0):
    """A cap over the head, open at the face. The opening is measured in degrees from +Z: to the sides, up and down.
    rim = (radius, colour, code): a cord along the edge. form(point) -> point bends the whole thing."""
    r = r if isinstance(r, tuple) else (r, r, r)
    c = Vector(c)
    n, m = n * G.FINE, m * G.FINE
    form = form or (lambda q: q)

    def at(k, t, f):
        x, y = math.sin(f), math.cos(f)
        a = (abs(x / side) ** square + abs(y / (up if y > 0 else down)) ** square) ** (-1 / square)
        th = math.radians(lerp(min(a, 179), 180, t))
        return V(math.sin(th) * x * (r[0] - k), math.sin(th) * y * (r[1] - k), math.cos(th) * (r[2] - k))
    fs = [2 * math.pi * j / n for j in range(n)]
    out = [[form(at(0, (i / m) ** 1.15, f)) + c for f in fs] for i in range(m + 1)]
    ins = [[form(at(thick, (i / 4) ** 1.15, f)) + c for f in fs] for i in range(5)]
    g = loft(out, color, code) + loft(ins, inner or shade(color, 0.45), SKIN, flip=True)
    g += loft([ins[0], out[0]], color, code)
    _weld(g)
    if rim:
        g += loop(out[0], rim[0], rim[1], rim[2], 6)
    return g


def curvature(g):
    """How much a point sticks out: > 0 on edges and tips, < 0 in grooves."""
    nr = vertex_normals(g)
    s, k = [0.0] * len(g.v), [0] * len(g.v)
    for idx, _, _ in g.f:
        for i in range(len(idx)):
            a, b = idx[i - 1], idx[i]
            d = g.v[b] - g.v[a]
            L = d.length
            if L > 1e-7:
                s[a] -= d.dot(nr[a]) / L
                s[b] += d.dot(nr[b]) / L
                k[a] += 1
                k[b] += 1
    return [x / n if n else 0.0 for x, n in zip(s, k)]
