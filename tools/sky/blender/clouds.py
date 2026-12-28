"""blender -b --factory-startup --python tools/sky/blender/clouds.py -- [--px=640] [--part=0/2] [--join] [--preview=file.png]
Clouds of the background: a density in a box of voxels, the light goes through it from three sides.
Every cloud -> three grey pictures: lit by the sun from the left, lit from behind (the silver edge), how solid it is.  --join: all of them -> art/photos/clouds.jpg"""
import os
import sys
import bpy
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in args if a.startswith("--"))
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
TMP = os.path.join(ROOT, "tools", "sky", "blender", "__pycache__")
OUT = os.path.join(ROOT, "art", "photos")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)
NX = int(opt.get("px", 640))
NY, NZ = NX // 2, NX // 4
F = np.float32
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def noise3(shape, cell, rng):
    """Smooth random field: a coarse lattice drawn out to the size of the box (axis by axis)."""
    n = [max(4, int(np.ceil(s / cell)) + 3) for s in shape]
    g = rng.standard_normal(n).astype(F)
    for ax, s in enumerate(shape):
        x = np.arange(s, dtype=F) / cell + 1
        i = np.floor(x).astype(int)
        f = (x - i).astype(F)
        f = f * f * (3 - 2 * f)
        sh = [1, 1, 1]
        sh[ax] = s
        f = f.reshape(sh)
        i = np.minimum(i, g.shape[ax] - 2)
        g = np.take(g, i, ax) * (1 - f) + np.take(g, i + 1, ax) * f
    return g


def puffs(seed, kind):
    """Balls on balls on balls: (x, y, z, r); x 0..2, y 0..1 (up), z 0..0.5"""
    r = np.random.default_rng(seed)
    out = []
    if kind == "tower":
        base = [(1.0 + 0.62 * (i / 8 - 0.5) * 2 * 0.9, 0.0, 0.0, 0.0) for i in range(9)]
        core = []
        for i, (x, *_a) in enumerate(base):
            k = 1 - abs(x - 0.96) / 0.72
            h = 0.10 + 0.40 * max(0, k) ** 1.4 + r.uniform(-0.03, 0.05)
            y = 0.24
            while y < 0.24 + h:
                rr = (0.085 + 0.075 * max(0, k)) * r.uniform(0.85, 1.2)
                core.append((x + r.uniform(-0.05, 0.05), y, 0.25 + r.uniform(-0.05, 0.05), rr))
                y += rr * 0.8
    elif kind == "bank":  # long and low
        core = []
        for i in range(17):
            x = 0.26 + 1.48 * i / 16
            k = max(0.0, 1 - abs(x - 1.0) / 0.95)
            rr = (0.055 + 0.085 * k ** 0.7) * r.uniform(0.8, 1.25)
            core.append((x + r.uniform(-0.03, 0.03), 0.30 + 0.10 * k * r.random(), 0.25 + r.uniform(-0.06, 0.06), rr))
            if r.random() < 0.6 * k + 0.2:
                core.append((x, 0.36 + 0.16 * k, 0.25 + r.uniform(-0.05, 0.05), rr * 0.8))
    elif kind == "small":
        core = [(1.0 + 0.30 * r.uniform(-1, 1), 0.36 + 0.08 * r.random(), 0.25, r.uniform(0.08, 0.14)) for _ in range(9)]
    else:  # wisp: torn, thin
        core = [(0.30 + 1.4 * i / 13, 0.40 + 0.10 * np.sin(i * 0.8 + seed), 0.25, r.uniform(0.030, 0.062)) for i in range(14)]
    out += core
    level = core
    for n, a, b in ((13, 0.40, 0.62), (8, 0.36, 0.58)):
        nxt = []
        for x, y, z, q in level:
            for _ in range(n):
                u = r.normal(size=3)
                u /= np.linalg.norm(u)
                if u[1] < -0.35:
                    u[1] = -u[1]
                k = q * (a + (b - a) * r.random() ** 1.6 * 1.25)
                nxt.append((x + u[0] * q * 0.86, y + u[1] * q * 0.86, z + u[2] * q * 0.80, k))
        out += nxt
        level = nxt
    return out


def cloud(seed, kind):
    rng = np.random.default_rng(seed + 100)
    s = NX / 2.0
    d = np.full((NX, NY, NZ), -1.0, F)
    X, Y, Z = (np.arange(n, dtype=F) / s for n in (NX, NY, NZ))
    for x, y, z, r in puffs(seed, kind):
        m = 0.055  # a little more than the ball: the noise pushes the edge out
        a = [max(0, int((c - r - m) * s)) for c in (x, y, z)]
        b = [min(n, int((c + r + m) * s) + 2) for c, n in zip((x, y, z), (NX, NY, NZ))]
        if any(i >= j for i, j in zip(a, b)):
            continue
        q = np.sqrt((X[a[0]:b[0], None, None] - x) ** 2 + (Y[None, a[1]:b[1], None] - y) ** 2 + (Z[None, None, a[2]:b[2]] - z) ** 2)
        v = d[a[0]:b[0], a[1]:b[1], a[2]:b[2]]
        np.maximum(v, r - q, out=v)
    shape = (NX, NY, NZ)
    w = NX / 1024.0
    n = 0.012 * noise3(shape, 40 * w, rng) + 0.0075 * noise3(shape, 19 * w, rng) + 0.0055 * noise3(shape, 9 * w, rng) + 0.0035 * noise3(shape, 4.5 * w, rng)
    if kind == "wisp":  # combed by the wind
        long = lambda c, k: np.repeat(np.repeat(noise3((NX // k + 1, NY, NZ // 4 + 1), c * w, rng), 4, 2)[:, :, :NZ], k, 0)[:NX]
        e = 1 - ((X[:, None, None] - 1.0) / 0.92) ** 2 - ((Y[None, :, None] - 0.45 - 0.05 * np.sin(X * 3.0 + seed)[:, None, None]) / 0.17) ** 2 - ((Z[None, None, :] - 0.25) / 0.12) ** 2
        d = 0.05 * e + 0.030 * long(26, 6) + 0.020 * long(13, 5) + 0.010 * long(7, 4) - 0.030
        n *= 0.5
    k = {"wisp": 1.9, "bank": 1.05}.get(kind, 1.0)
    d += n * k
    # the base is nearly flat, below it only rags hang
    base = 0.235 if kind == "tower" else 0.27 if kind == "bank" else 0.30
    if kind != "wisp":
        lift = step(base - 0.035, base + 0.045, Y[None, :, None] + 0.022 * noise3((NX, 1, NZ), 34 * w, rng))
        d -= (1 - lift) * 0.10
    dens = step(-0.003, 0.024 if kind != "wisp" else 0.09, d)
    # the edge of the box is empty
    for ax, nn in ((0, NX), (1, NY)):
        e = np.minimum(np.arange(nn), nn - 1 - np.arange(nn)).astype(F) / (nn * 0.05)
        sh = [1, 1, 1]
        sh[ax] = nn
        dens *= np.clip(e, 0, 1).reshape(sh)
    del d, n
    K = 0.085 / w * (0.35 if kind == "wisp" else 1.0)

    def shadow(dx, dz, down=True):
        """How much cloud is between a voxel and the light: slices from the top, every next one is moved aside."""
        t = np.zeros_like(dens)
        acc = np.zeros((NX, NZ), F)
        fx = fz = 0.0
        for j in range(NY - 1, -1, -1):
            fx += dx
            fz += dz
            ix, iz = int(round(fx)), int(round(fz))
            if ix:
                acc = np.roll(acc, ix, 0)
                acc[:ix] = 0 if ix > 0 else acc[:ix]
                if ix < 0:
                    acc[ix:] = 0
                fx -= ix
            if iz:
                acc = np.roll(acc, iz, 1)
                if iz > 0:
                    acc[:, :iz] = 0
                else:
                    acc[:, iz:] = 0
                fz -= iz
            t[:, j] = acc
            acc = acc + dens[:, j]
        return t * K * 0.80

    def scat(t):  # light that has bounced many times goes deeper
        return 0.46 * np.exp(-t) + 0.32 * np.exp(-t * 0.26) + 0.22 * np.exp(-t * 0.06)
    # view: from +z (the last slice is in front)
    front = dens[:, :, ::-1]
    tau = np.cumsum(front, axis=2) * K
    T = np.exp(-(tau - front * K))
    wgt = T * (1 - np.exp(-front * K))
    alpha = 1 - np.exp(-tau[:, :, -1])
    a = np.maximum(alpha, 1e-3)
    sun = (wgt * scat(shadow(0.80, -0.42))[:, :, ::-1]).sum(2) / a     # from the left, above and in front
    up = (wgt * scat(shadow(0.0, 0.0) * 0.8)[:, :, ::-1]).sum(2) / a
    # from behind: only thin places let it through
    back = np.exp(-tau[:, :, -1] * 0.45) * 0.9 + 0.25 * (wgt * scat(shadow(-0.3, 1.1))[:, :, ::-1]).sum(2) / a
    lit = np.clip((sun * 0.74 + up * 0.26 - 0.12) / 0.70, 0, 1) ** 1.12
    return lit, np.clip(back, 0, 1), alpha


SET = [("tower", 3), ("tower", 8), ("tower", 21), ("bank", 5), ("bank", 12), ("small", 4), ("bank", 30), ("wisp", 9)]


def write(path, px, fmt="PNG", quality=88):
    """px: height x width x 3, the first row at the bottom."""
    h, w = px.shape[:2]
    im = bpy.data.images.new("o", w, h, alpha=False, float_buffer=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.dstack([px, np.ones((h, w), F)]).astype(F).ravel())
    s = bpy.context.scene
    s.render.image_settings.file_format = fmt
    s.render.image_settings.color_mode = "BW" if opt.get("grey") and fmt == "JPEG" else "RGB"
    s.render.image_settings.quality = quality
    s.view_settings.view_transform = "Raw" if "Raw" in [i.identifier for i in s.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    im.save_render(path, scene=s)
    bpy.data.images.remove(im)


if "join" not in opt:
    todo = list(range(len(SET)))
    if "part" in opt:
        i, n = map(int, opt["part"].split("/"))
        todo = todo[i::n]
    for i in todo:
        import time
        t = time.time()
        l, b, a = cloud(SET[i][1], SET[i][0])
        np.save(os.path.join(TMP, "cloud%d.npy" % i), np.stack([l, b, a]).astype(F))
        print("CLOUD", i, SET[i], "%.0f s" % (time.time() - t), flush=True)
else:
    # 2 x 4 clouds in a sheet; light, silver and body are three quarters of one grey picture: left below, right below, left above
    W, H = 640, 320
    def box(q):
        k = q.shape[0] // W
        return q.reshape(W, k, H, k).mean((1, 3))
    sheets = [np.zeros((H * 4, W * 2), F) for _ in range(3)]
    for i in range(len(SET)):
        q = np.load(os.path.join(TMP, "cloud%d.npy" % i))
        for k in range(3):
            p = q[k]
            if k < 2:  # the colour goes on a little outside the edge, so that the filter does not pull in the dark
                m = q[2]
                p = np.where(m > 0.02, p, p[m > 0.02].mean())
            sheets[k][(i // 2) * H:(i // 2 + 1) * H, (i % 2) * W:(i % 2 + 1) * W] = box(p).T
    whole = np.concatenate([np.concatenate(sheets[:2], 1), np.concatenate([sheets[2], np.full_like(sheets[2], 0.5)], 1)], 0)
    opt["grey"] = "1"
    write(os.path.join(OUT, "clouds.jpg"), np.repeat(whole[:, :, None], 3, 2), "JPEG", 84)
    print("SHEET", whole.shape, os.path.getsize(os.path.join(OUT, "clouds.jpg")) // 1024, "KB")
    if "preview" in opt:
        l, b, a = sheets
        sky = np.array([0.36, 0.62, 0.95], F)
        c = l[..., None] * np.array([1.0, 0.97, 0.90], F) + (1 - l[..., None]) * np.array([0.50, 0.62, 0.86], F) + b[..., None] ** 2 * 0.2
        write(opt["preview"], np.clip(sky * (1 - a[..., None]) + c * a[..., None], 0, 1))
