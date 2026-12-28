"""blender -b --factory-startup --python tools/sky/blender/icons.py -- [names] [--part=0/3]
Pictures for the interface made of small models -> art/ui/icons/*.png, transparent, 160 x 160. i_*: money and signs, b_*: blocks and gears."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from world import *  # noqa: E402,F403
import world as T  # noqa: E402
import bpy  # noqa: E402
import look  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in args if a.startswith("--"))
only = [a for a in args if not a.startswith("--")]
OUT = os.path.join(ROOT, "art", "ui", "icons")
os.makedirs(OUT, exist_ok=True)


def whole(parts):
    return merge(*[g for g, _, _ in parts])


def gold():
    return T.coin_(1.0).rot(ry=-24, rx=-10)


def pile(n, seed=1):
    g = Geo()
    r = np.random.default_rng(seed)
    for lay in range(4):
        m = max(1, n - lay * (n // 3 + 1))
        for i in range(m):
            a = i * 2 * math.pi / m + lay * 0.7
            d = (0.95 - lay * 0.26) * (1 if m > 1 else 0) * (n / 7) ** 0.4
            g += T.coin_(0.46).rot(rx=-90 + float(r.uniform(-22, 22)), rz=float(r.uniform(-22, 22))).move(math.sin(a) * d, -0.7 + lay * 0.26, math.cos(a) * d * 0.8)
    return g


def gold2():
    return pile(7) + T.coin_(0.62).rot(ry=-14, rx=-14).move(0.1, 0.40, 0.70)


def gold3():
    b, lid = [q[0] for q in T.chest(3)]
    return (b + lid.rot(rx=-72, pivot=(0, 0.68, -0.7))).scale(0.80).move(0, -0.75, 0) + pile(8, 5).scale(0.72, 0.6, 0.5).move(0, 0.20, 0.0) + T.coin_(0.40).rot(rx=-16).move(-0.95, -0.55, 0.9) + T.coin_(0.36).rot(rx=-40, ry=30).move(0.95, -0.62, 0.85)


def gem_(c=rgb("2fe0ff")):
    f = lambda r, y, o=0: ring(0, y, 0, r, r, 8, o * math.pi / 8)
    return loft([f(0.0, -0.98, 1), f(0.98, 0.16, 1), f(0.52, 0.52), f(0.0, 0.52)], c, GLASS).oriented()


def gem():
    return gem_().rot(rx=16, rz=-12)


def gem2():
    return gem_().scale(0.62).move(-0.48, -0.32, 0.1) + gem_(rgb("5a9aff")).scale(0.55).rot(rz=14).move(0.52, -0.42, 0.25) + gem_(rgb("9a6aff")).scale(0.62).rot(rz=-8).move(0.10, 0.44, -0.1)


def gem3():
    g = keg(0.75, 1.15, rgb("b8743c")).move(0, -0.45, 0)
    for x, y, z, s, c in ((-0.28, 0.42, 0.2, 0.36, "2fe0ff"), (0.28, 0.40, 0.22, 0.34, "5a9aff"), (0.02, 0.70, -0.05, 0.42, "2fe0ff"), (-0.95, -0.80, 0.6, 0.30, "9a6aff"), (0.95, -0.82, 0.55, 0.28, "2fe0ff")):
        g += gem_(rgb(c)).scale(s).rot(rz=x * 30).move(x, y, z)
    return g


def trophy():
    g = lathe([(0.0, -0.95), (0.62, -0.95), (0.62, -0.72), (0.0, -0.70)], 28, rgb("2a5a9c"), SKIN) + lathe(spline([(0.40, -0.72), (0.14, -0.50), (0.10, -0.22), (0.44, 0.02), (0.68, 0.42), (0.72, 0.88), (0.62, 0.88), (0.0, 0.40)], 2), 30, GOLD, METAL) + torus((0, 0.88, 0), 0.70, 0.06, 32, 7, rgb("ffe58a"), METAL)
    for s in (-1, 1):
        g += tube([(s * 0.66, 0.70, 0), (s * 1.04, 0.62, 0), (s * 0.98, 0.20, 0), (s * 0.52, 0.06, 0)], 0.075, 9, GOLD, METAL)
    return g + star5(0.30, 0.07, rgb("ff5a4a"), SKIN).move(0, 0.42, 0.70)


def star():
    return star5(1.0, 0.24, rgb("ffd22e"), SKIN, 0.50)


def gift_():
    g = rbox((0, -0.28, 0), (1.45, 1.05, 1.25), 0.08, rgb("ff5a6a"), SKIN) + rbox((0, 0.36, 0), (1.62, 0.34, 1.42), 0.08, rgb("ff7a86"), SKIN) + rbox((0, -0.28, 0), (0.34, 1.08, 1.29), 0.03, GOLD, METAL) + rbox((0, 0.36, 0), (0.36, 0.37, 1.45), 0.03, GOLD, METAL)
    for s in (-1, 1):
        g += torus((0, 0, 0), 0.27, 0.10, 20, 8, GOLD, METAL).scale(1.25, 1, 0.8).rot(rx=90).rot(rz=s * 28).move(s * 0.34, 0.72, 0)
    return g + ball((0, 0.60, 0.05), 0.14, GOLD, METAL)


def scroll():
    g = rbox((0, 0, 0), (1.25, 1.45, 0.08), 0.03, rgb("ffeec8"), SKIN)
    for s in (-1, 1):
        g += tube([(-0.80, s * 0.78, 0), (0.80, s * 0.78, 0)], 0.17, 14, rgb("ffe0a0"), SKIN) + tube([(-0.95, s * 0.78, 0), (0.95, s * 0.78, 0)], 0.09, 10, rgb("3f8cff"), SKIN)
    for i in range(3):
        y = 0.40 - i * 0.40
        g += rbox((0.16, y, 0.05), (0.66, 0.10, 0.03), 0.01, rgb("b08858"), SKIN) + tube([(-0.44, y, 0.07), (-0.36, y - 0.09, 0.07), (-0.22, y + 0.11, 0.07)], 0.045, 7, rgb("2fb84a"), SKIN)
    return g


def bag():
    g = ellipsoid((0, -0.25, 0), (0.92, 0.78, 0.74), 28, 18, rgb("ff8a2a"), SKIN) + lathe([(0.40, 0.34), (0.33, 0.48), (0.60, 0.80), (0.54, 0.82), (0.28, 0.52)], 24, rgb("f0761a"), SKIN) + torus((0, 0.45, 0), 0.36, 0.08, 24, 7, GOLD, METAL)
    return g + T.coin_(0.40).move(0, -0.22, 0.76)


def swords():
    return sword(1.35, 0.12, gw=0.34).scale(1.15).move(0, -0.6, 0).rot(rz=-42) + sword(1.35, 0.12, gw=0.34).scale(1.15).move(0, -0.6, 0).rot(rz=42).move(0, 0, 0.16)


def build_():
    return hammer(1.5, STEEL, WOOD, 1.5, GOLD).move(0, -0.5, 0).rot(rz=-38) + whole(T.one(T.wood(1))).scale(0.80).rot(ry=-24, rx=14).move(-0.62, -0.62, 0.55)


def cannons():
    return whole(T.turret()).scale(1.6)


def isle():
    return whole(T.podium()).scale(0.62).move(0, 0.25, 0) + whole(T.heart()).scale(0.95).move(0, 0.75, 0)


def ship():
    return whole(T.ship1_() if hasattr(T, "ship1_") else T.airship(rgb("ff6a5a"), rgb("fff0d8"))).rot(ry=-24)


def cards():
    g = Geo()
    for i, c in enumerate(("3f8cff", "9a5cff", "ffb52a")):
        q = plate([(-0.46, -0.66), (0.46, -0.66), (0.46, 0.66), (-0.46, 0.66)], 0.05, W_, SKIN, 0.03) + plate([(-0.38, -0.58), (0.38, -0.58), (0.38, 0.58), (-0.38, 0.58)], 0.07, rgb(c), SKIN, 0.02) + star5(0.24, 0.03, W_, SKIN).move(0, 0, 0.09)
        g += q.rot(rz=26 - i * 26, pivot=(0, -0.8, 0)).move(0, 0, i * 0.18)
    return g


def wildcard(c):
    def f():
        return (plate([(-0.62, -0.86), (0.62, -0.86), (0.62, 0.86), (-0.62, 0.86)], 0.06, W_, SKIN, 0.03) + plate([(-0.52, -0.76), (0.52, -0.76), (0.52, 0.76), (-0.52, 0.76)], 0.08, rgb(c), SKIN, 0.02) + star5(0.36, 0.05, rgb("fff0a0"), SKIN).move(0, 0, 0.10)).rot(rz=-8)
    return f


def heart_():
    n = 40
    f = [(0.062 * 16 * math.sin(t) ** 3, 0.062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) + 0.10) for t in np.linspace(0, 2 * math.pi, n + 1)[:-1]]
    g = Geo()
    for s in (1, -1):
        g += loft([[V(x * k, y * k, s * z) for x, y in f] for k, z in ((1, 0), (0.94, 0.16), (0.74, 0.28), (0.40, 0.36), (0.01, 0.38))], rgb("ff3f5f"), SKIN)
    return g.oriented()


def clock_():
    g = lathe([(0.0, -0.18), (0.88, -0.18), (0.96, -0.06), (0.96, 0.10), (0.84, 0.18), (0.78, 0.10), (0.0, 0.10)], 40, rgb("ff8a2a"), SKIN) + lathe([(0.0, 0.11), (0.78, 0.11)], 40, W_, SKIN)
    return g.rot(rx=90) + tube([(0, 0, 0.16), (0, 0.52, 0.16)], 0.055, 8, INK, SKIN) + tube([(0, 0, 0.16), (0.36, -0.14, 0.16)], 0.055, 8, INK, SKIN) + ball((0, 0, 0.16), 0.09, R_, SKIN)


def medal(c, c2, rib):
    def f():
        g = lathe([(0.0, -0.14), (0.66, -0.14), (0.78, -0.05), (0.78, 0.05), (0.66, 0.14), (0.58, 0.08), (0.0, 0.08)], 40, c, METAL) + torus((0, 0.12, 0), 0.64, 0.06, 40, 7, c2, METAL)
        g = (g + star5(0.44, 0.08, c2, METAL).rot(rx=-90).move(0, 0.12, 0)).rot(rx=90).move(0, -0.26, 0)
        for s in (-1, 1):
            g += rbox((s * 0.30, 0.70, -0.10), (0.44, 0.95, 0.10), 0.03, rib, SKIN).rot(rz=s * -18, pivot=(s * 0.30, 0.3, 0)) + rbox((s * 0.30, 0.70, -0.09), (0.14, 0.95, 0.11), 0.03, W_, SKIN).rot(rz=s * -18, pivot=(s * 0.30, 0.3, 0))
        return g
    return f


def flag_():
    return whole(T.banner()).move(0, -0.2, 0).scale(1.2)


def open_(k):
    def f():
        b, lid = [q[0] for q in T.chest(k)]
        return b + lid.rot(rx=-78, pivot=(0, 0.68, -0.7))
    return f


NAMES = [("i_gold", gold, 0, 0), ("i_gold2", gold2, 0, 26), ("i_gold3", gold3, -14, 22), ("i_gem", gem, 0, 8), ("i_gem2", gem2, 0, 8), ("i_gem3", gem3, 0, 12), ("i_trophy", trophy, -8, 8), ("i_star", star, 0, 0), ("i_gift", gift_, -24, 20), ("i_scroll", scroll, -12, 6),
         ("i_bag", bag, -10, 12), ("i_swords", swords, 0, 0), ("i_build", build_, 0, 0), ("i_cannon", cannons, -20, 10), ("i_isle", isle, -14, 12), ("i_ship", ship, 0, 4), ("i_cards", cards, -10, 6), ("i_heart", heart_, -14, 6), ("i_clock", clock_, -16, 8), ("i_flag", flag_, 0, 6),
         ("i_wild1", wildcard("8fa8cc"), -10, 6), ("i_wild2", wildcard("2f9af0"), -10, 6), ("i_wild3", wildcard("a04ae8"), -10, 6), ("i_wild4", wildcard("ff9a1a"), -10, 6),
         ("i_lg1", medal(rgb("d8854a"), rgb("ffb888"), rgb("8a5a3a")), -10, 4), ("i_lg2", medal(rgb("b8c4dc"), rgb("f0f4ff"), rgb("6a7aa0")), -10, 4), ("i_lg3", medal(rgb("ffc02a"), rgb("ffec9a"), rgb("d8432f")), -10, 4), ("i_lg4", medal(rgb("5ae0d0"), rgb("d0fff8"), rgb("1a8a98")), -10, 4), ("i_lg5", medal(rgb("6a9aff"), rgb("d8e8ff"), rgb("3a3ad8")), -10, 4), ("i_lg6", medal(rgb("d85aff"), rgb("ffd8ff"), rgb("6a1ac8")), -10, 4)]
NAMES += [("i_chest%d" % k, (lambda q: lambda: whole(T.chest(q)))(k), -24, 20) for k in (1, 2, 3, 4)] + [("i_open%d" % k, open_(k), -24, 24) for k in (1, 2, 3, 4)]
NAMES += [("b_" + k, (lambda f: lambda: f(1))(fn), 24, 18) for k, fn in T.STATES]
NAMES += [("b_" + k, (lambda f: lambda: whole(f()))(getattr(T, k)), 14, 10) for k in ("heart", "medbay", "turret", "workshop", "dome", "banner", "powder", "magnet")]
NAMES += [("i_" + k, (lambda f: lambda: whole(f()))(fn), 0, 8) for k, fn in T.ISLANDS]
if "part" in opt:
    i, n = map(int, opt["part"].split("/"))
    NAMES = NAMES[i::n]
PX = 160
for name, fn, yaw, tilt in NAMES:
    if only and name not in only:
        continue
    g = fn().oriented()
    a = tagged(arrays(g, 52, ao_with(g, bvh_of([g]), 0.35, 0.5, None)), 0)
    sc = look.scene(PX * 2, PX * 2, 40, transparent=True, sun=(-0.55, 0.7, 0.7), power=3.5)
    m = mat(0, 0, 0, -yaw if name[0] == "b" else yaw)
    look.obj(name, a, look.material(rgb("ff5a5e") if name == "i_flag" else rgb("3a9cff")), m)
    p = a["pos"] @ m[:3, :3].T
    t = math.radians(tilt)
    u, v = p[:, 0], p[:, 1] * math.cos(t) - p[:, 2] * math.sin(t)
    cx, cy = (u.max() + u.min()) / 2, (v.max() + v.min()) / 2
    size = max(np.ptp(u), np.ptp(v)) * 1.05
    tg = V(cx, cy * math.cos(t), -cy * math.sin(t))
    look.camera(sc, tuple(tg + V(0, math.sin(t), math.cos(t)) * 20), tuple(tg), ortho=size)
    path = os.path.join(OUT, name + ".png")
    look.render(sc, path)
    im = bpy.data.images.load(path)
    im.scale(PX, PX)
    im.save(filepath=path)
    print("ICON", name, flush=True)
