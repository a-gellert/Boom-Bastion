"""Particles: pictures and effects. Use the python inside Blender (numpy):
    ../_tools/blender-5.2.6-windows-x64/5.2/python/bin/python.exe tools/gen_fx.py [--sheet=file.ppm] -> Smash Arena/art/fx/*
The pictures are white, colours come from the effects or from the constant "tint". An object with an effect is turned to the camera."""
import math
import os
import struct
import sys
import zlib

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Smash Arena"))
OUT = os.path.join(ROOT, "art", "fx")
os.makedirs(OUT, exist_ok=True)


SEEN, SHEET = [], next((a[8:] for a in sys.argv if a.startswith("--sheet=")), None)


# ------------------------------------------------------------------- pictures
def png(name, rgba):
    a = (np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w = a.shape[:2]
    c = np.zeros((96, 96, 3)) + np.array([0.15, 0.3, 0.55])
    v = np.nan_to_num(rgba[:96, :96])
    c[:v.shape[0], :v.shape[1]] = c[:v.shape[0], :v.shape[1]] * (1 - v[..., 3:]) + v[..., :3] * v[..., 3:]
    SEEN.append(c)
    raw = b"".join(b"\0" + a[y].tobytes() for y in range(h))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(os.path.join(OUT, name + ".png"), "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))


def grid(n, m=None):
    m = m or n
    y, x = np.mgrid[0:m, 0:n]
    return (x + 0.5) / n * 2 - 1, 1 - (y + 0.5) / m * 2


def st(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def white(a, shade=None):
    s = np.ones_like(a) if shade is None else shade
    return np.stack([s, s, s, a], -1)


def pictures():
    x, y = grid(64)
    r = np.hypot(x, y)
    an = np.arctan2(y, x)
    png("soft", white(np.clip(1 - r, 0, 1) ** 1.7))
    png("dot", white(st(0.92, 0.80, r), 0.86 + 0.14 * st(0.5, -0.3, np.hypot(x + 0.25, y - 0.3))))
    x, y = grid(96)
    r = np.hypot(x, y)
    an = np.arctan2(y, x)
    k = 0.40 + 0.56 * np.abs(np.cos(an * 2)) ** 5 + 0.16 * np.abs(np.sin(an * 2)) ** 8
    png("flash", white(st(1.0, 0.72, r / k)))
    # a star with round tips: the edge goes from the tip (1, 0) to the inner corner at 36 degrees
    t = math.pi / 5
    q = np.abs((an - math.pi / 2 + t) % (2 * t) - t)
    bx, by = 0.52 * math.cos(t), 0.52 * math.sin(t)
    edge = by / (by * np.cos(q) + (1 - bx) * np.sin(q))
    png("star", white(st(0.97, 0.86, r / np.minimum(edge, 0.90)), 0.80 + 0.20 * st(-0.6, 0.6, y)))
    png("ring", white(st(0.98, 0.90, r) * st(0.62, 0.86, r)))
    # puff: three soft balls with a lit top
    rng = np.random.default_rng(3)
    a, s = np.zeros_like(x), np.zeros_like(x)
    for cx, cy, q in ((0, -0.1, 0.62), (-0.38, 0.02, 0.44), (0.38, 0.05, 0.46), (0.05, 0.32, 0.46), (-0.2, -0.38, 0.36), (0.3, -0.34, 0.36)):
        d = np.hypot(x - cx, y - cy) / q
        m = st(1.0, 0.72, d)
        l = 0.74 + 0.26 * st(-0.9, 0.9, (y - cy) / q - (x - cx) / q * 0.4)
        s = np.where(m > a, l * m + s * (1 - m), s)
        a = np.maximum(a, m)
    png("puff", white(a, np.clip(s / np.maximum(a, 0.01), 0, 1)))
    x, y = grid(24, 96)
    png("streak", white(np.clip(1 - np.abs(x) ** 1.6, 0, 1) * np.clip(1 - np.abs(y) ** 2.5, 0, 1) * (0.55 + 0.45 * st(-1, 1, y))))
    x, y = grid(32, 48)
    png("drop", white(st(1.0, 0.80, np.where(y < -0.2, np.hypot(x / 0.86, (y + 0.32) / 0.62), np.abs(x) / np.maximum(0.86 * np.clip(1 - (y + 0.2) / 1.16, 0, 1) ** 1.1, 0.02))), 0.78 + 0.22 * st(0.2, -0.5, x)))
    x, y = grid(32)
    png("bit", white(st(1.0, 0.86, np.maximum(np.abs(x) / 0.9, np.abs(y) / 0.62)), 0.78 + 0.22 * st(-0.4, 0.4, y + x * 0.4)))
    x, y = grid(64)
    r, an = np.hypot(x, y), np.arctan2(y, x)
    arm = np.zeros_like(x)
    for i in range(3):
        a0 = i * math.pi / 3
        u, v = x * math.cos(a0) + y * math.sin(a0), -x * math.sin(a0) + y * math.cos(a0)
        arm = np.maximum(arm, st(0.12, 0.05, np.abs(v)) * st(0.95, 0.88, np.abs(u)))
        for q in (0.45, 0.72):
            arm = np.maximum(arm, st(0.10, 0.04, np.abs(np.abs(v) - (q - np.abs(u) + 0.0) * 0 - np.clip(np.abs(u) - q + 0.26, 0, 1) * 0.9)) * st(0.0, 0.05, np.abs(u) - q + 0.24) * st(0.05, 0.0, np.abs(u) - q))
    png("snow", white(arm))
    w = 0.52 * np.sqrt(np.clip(1 - y * y, 0, 1)) * (0.85 + 0.15 * y)
    png("leaf", white(st(1.0, 0.80, np.abs(x) / np.maximum(w, 0.01)) * (np.abs(y) < 0.98), 0.80 + 0.20 * st(-0.05, 0.05, x)))
    # lightning
    x, y = grid(48, 96)
    b = np.zeros_like(x)
    pts = [(0.25, 0.98), (-0.35, 0.05), (0.10, 0.08), (-0.30, -0.98), (0.55, 0.22), (0.08, 0.20), (0.62, 0.98)]
    ins = np.zeros_like(x, bool)
    for i in range(len(pts)):
        (x0, y0), (x1, y1) = pts[i], pts[i - 1]
        ins ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-9) + x0)
    png("bolt", white(ins.astype(float)))
    x, y = grid(64)
    h = (x * 1.12) ** 2 + (y * 1.12 - 0.62 * np.sqrt(np.abs(x * 1.12)) + 0.12) ** 2
    png("heart", white(st(0.92, 0.76, h), 0.84 + 0.16 * st(0.3, -0.2, np.hypot(x + 0.35, y - 0.3))))
    f = np.hypot(x / np.maximum(0.60 * (1 - st(-0.1, 1.0, y)) ** 0.7 + 0.02, 0.02), np.minimum(y + 0.3, 0) / 0.66)
    png("flame", white(st(1.0, 0.55, f)))
    x, y = grid(48)
    png("plus", white(np.maximum(st(0.36, 0.26, np.abs(x)) * st(0.94, 0.84, np.abs(y)), st(0.36, 0.26, np.abs(y)) * st(0.94, 0.84, np.abs(x)))))
    x, y = grid(64)
    r = np.hypot(x, y)
    png("bubble", white(np.maximum(st(0.95, 0.86, r) * st(0.62, 0.90, r) * 0.95, np.maximum(st(0.95, 0.86, r) * 0.28, st(0.20, 0.12, np.hypot(x + 0.38, y - 0.40))))))
    # a crescent: the trace of a blow
    x, y = grid(128)
    r, an = np.hypot(x, y), np.arctan2(y, x)
    d = np.hypot(x, y + 0.42)
    png("slash", white(st(0.98, 0.90, r) * st(0.98, 1.06, d) * 1.0))
    # a shard
    x, y = grid(32, 48)
    png("shard", white(st(1.0, 0.86, np.abs(x) / np.maximum(0.9 * (1 - np.abs(y)) ** 0.8, 0.02)), 0.72 + 0.28 * st(0.05, -0.05, x)))
    x, y = grid(64)
    r = np.maximum(np.abs(x) * 0.866 + np.abs(y) * 0.5, np.abs(y))
    png("hex", white(np.maximum(st(0.86, 0.78, r) * 0.35, st(0.90, 0.84, r) * st(0.66, 0.78, r))))
    # a skull, for poison and death
    x, y = grid(64)
    m = np.maximum(st(0.78, 0.70, np.hypot(x, (y - 0.18) * 1.05)), st(0.44, 0.38, np.abs(x)) * st(0.9, 0.82, np.abs(y + 0.42) + 0.42))
    e = np.maximum(st(0.24, 0.18, np.hypot(np.abs(x) - 0.32, y - 0.10)), st(0.10, 0.05, np.hypot(x, (y + 0.24) * 0.8)))
    e = np.maximum(e, st(0.05, 0.02, np.abs(np.abs(x) - 0.14)) * (y < -0.52))
    png("skull", white(m * (1 - e)))
    if SHEET:
        open(SHEET, "wb").write(b"P6 %d 96 255\n" % (96 * len(SEEN)) + (np.concatenate(SEEN, 1) * 255).astype(np.uint8).tobytes())
    names = sorted(q[:-4] for q in os.listdir(OUT) if q.endswith(".png"))
    open(os.path.join(OUT, "fx.atlas"), "w", newline="\n").write("".join('images {\n  image: "/art/fx/%s.png"\n}\n' % n for n in names) + "margin: 2\nextrude_borders: 2\ninner_padding: 1\n")


# ------------------------------------------------------------------- effects
def curve(key, pts, spread=0.0, tag="properties"):
    s = f"  {tag} {{\n    key: {key}\n"
    for i, (x, y) in enumerate(pts):
        a, b = pts[min(i + 1, len(pts) - 1)], pts[max(i - 1, 0)]
        dx, dy = a[0] - b[0], a[1] - b[1]
        if len(pts) == 1:
            dx, dy = 1.0, 0.0
        n = (dx * dx + dy * dy) ** 0.5 or 1.0
        s += f"    points {{\n      x: {x}\n      y: {y}\n      t_x: {dx / n:.4f}\n      t_y: {dy / n:.4f}\n    }}\n"
    if tag == "properties":
        s += f"    spread: {spread}\n"
    return s + "  }\n"


def E(img, n, life, speed, size, *, shape="CONE", dims=(20, 20, 0), loop=False, dur=0.06, color=(1, 1, 1), color2=None, scale=((0, 1), (1, 0.2)), alpha=((0, 1), (0.6, 1), (1, 0)),
      grav=0.0, drag=0.0, spin=0.0, spread=0.35, stretch=False, add=False, delay=0.0, pos=(0, 0, 0), rot=(0, 0, 0, 1), rot360=True, inherit=0.0, sv=0.45):
    """n: how many (once) or per second (loop)."""
    c2 = color2 or color
    s = "emitters {\n" + f'  id: "e{E.k}"\n  mode: {"PLAY_MODE_LOOP" if loop else "PLAY_MODE_ONCE"}\n  duration: {1.0 if loop else dur}\n  space: EMISSION_SPACE_WORLD\n'
    E.k += 1
    s += "  position {\n    x: %g\n    y: %g\n    z: %g\n  }\n" % pos + "  rotation {\n    x: %.8g\n    y: %.8g\n    z: %.8g\n    w: %.8g\n  }\n" % rot
    s += f'  tile_source: "/art/fx/fx.atlas"\n  animation: "{img}"\n  material: "/art/materials/particle.material"\n'
    s += f"  blend_mode: {'BLEND_MODE_ADD' if add else 'BLEND_MODE_ALPHA'}\n  particle_orientation: {'PARTICLE_ORIENTATION_MOVEMENT_DIRECTION' if stretch else 'PARTICLE_ORIENTATION_DEFAULT'}\n"
    s += f"  inherit_velocity: {inherit}\n" if inherit else ""
    s += f"  max_particle_count: {int(n * life * 1.6) + 3 if loop else max(3, int(n * 1.6))}\n  type: EMITTER_TYPE_{shape}\n  start_delay: {delay}\n"
    s += curve("EMITTER_KEY_SPAWN_RATE", [(0, n if loop else n / dur)])
    for ax, d in zip("XYZ", dims):
        s += curve(f"EMITTER_KEY_SIZE_{ax}", [(0, d)])
    s += curve("EMITTER_KEY_PARTICLE_LIFE_TIME", [(0, life)], life * spread) + curve("EMITTER_KEY_PARTICLE_SPEED", [(0, speed)], speed * sv) + curve("EMITTER_KEY_PARTICLE_SIZE", [(0, size)], size * 0.3 * (spread > 0))
    for k in ("RED", "GREEN", "BLUE", "ALPHA"):
        s += curve(f"EMITTER_KEY_PARTICLE_{k}", [(0, 1.0)])
    s += curve("EMITTER_KEY_PARTICLE_ROTATION", [(0, 0.0)], 180.0 if rot360 and not stretch else 0.0)
    if spin:
        s += curve("EMITTER_KEY_PARTICLE_ANGULAR_VELOCITY", [(0, 0.0)], spin)
    s += curve("PARTICLE_KEY_SCALE", scale, tag="particle_properties")
    for k, a, b in zip(("RED", "GREEN", "BLUE"), color, c2):
        s += curve(f"PARTICLE_KEY_{k}", ((0, a), (1, b)), tag="particle_properties")
    s += curve("PARTICLE_KEY_ALPHA", alpha, tag="particle_properties") + curve("PARTICLE_KEY_ROTATION", ((0, 0.0),), tag="particle_properties")
    mod = "  modifiers {\n    type: MODIFIER_TYPE_%s\n%s    properties {\n      key: MODIFIER_KEY_MAGNITUDE\n      points {\n        x: 0.0\n        y: %g\n        t_x: 1.0\n        t_y: 0.0\n      }\n    }\n  }\n"
    if grav:
        s += mod % ("ACCELERATION", "    rotation {\n      z: 1.0\n      w: 0.0\n    }\n", grav)
    if drag:
        s += mod % ("DRAG", "", drag)
    return s + "}\n"


E.k = 0
PT = dict(shape="SPHERE", dims=(0.01, 0, 0), spread=0)
W, GOLD, HOT, WARM = (1, 1, 1), (1, 0.82, 0.22), (1, 0.42, 0.08), (1, 0.75, 0.25)
SAND, ICE, BLUE, GREY = (0.95, 0.84, 0.62), (0.75, 0.95, 1.0), (0.35, 0.75, 1.0), (0.80, 0.82, 0.88)
GREEN, LIME, VIOLET, PINK = (0.35, 1.0, 0.45), (0.75, 1.0, 0.35), (0.72, 0.42, 1.0), (1.0, 0.55, 0.85)
fade = ((0, 0.8), (1, 0))
grow = ((0, 0.5), (1, 1.6))
out = ((0, 1), (0.7, 1), (1, 0))
air_a = ((0, 0), (0.12, 1), (0.88, 1), (1, 0))
flat = ((0, 1), (1, 1))
BALL = lambda r: dict(shape="SPHERE", dims=(r, 0, 0))
FX = {
    # ------------------------------------------------ one after another; the "tint" ones take the colour of the hero
    "hit": [E("flash", 1, 0.13, 0, 2.4, **PT, color=W, color2=WARM, scale=((0, 0.6), (0.3, 1.2), (1, 0.7))),
            E("streak", 13, 0.32, 10, 0.55, **BALL(0.3), color=W, color2=WARM, stretch=True, add=True, drag=2),
            E("star", 5, 0.50, 6.0, 0.40, **BALL(0.3), color=GOLD, color2=(1, 0.6, 0.1), spin=500, grav=6)],
    "hit_big": [E("flash", 1, 0.20, 0, 5.2, **PT, color=W, color2=WARM, scale=((0, 0.5), (0.25, 1.25), (1, 0.7))), E("ring", 1, 0.34, 0, 5.0, **PT, color=WARM, scale=((0, 0.2), (1, 1.4)), alpha=((0, 0.9), (1, 0))),
                E("streak", 24, 0.46, 16, 0.95, **BALL(0.5), color=W, color2=HOT, stretch=True, add=True, drag=2.2), E("star", 12, 0.80, 9, 0.66, **BALL(0.5), color=GOLD, color2=(1, 0.55, 0.1), grav=10, spin=500),
                E("puff", 9, 0.55, 4.5, 1.3, **BALL(0.6), color=W, color2=GREY, alpha=fade, scale=grow, drag=3)],
    "burst": [E("ring", 1, 0.30, 0, 2.7, **PT, scale=((0, 0.3), (1, 1.5)), alpha=((0, 1), (1, 0)), add=True), E("streak", 14, 0.42, 9, 0.6, **BALL(0.4), stretch=True, add=True, drag=1.5), E("dot", 9, 0.55, 5, 0.26, **BALL(0.4), grav=5)],
    "wall": [E("flash", 1, 0.10, 0, 1.1, **PT, color=W, color2=WARM, add=True), E("streak", 7, 0.26, 7, 0.36, **BALL(0.15), color=(1, 0.95, 0.7), color2=HOT, grav=10, stretch=True, add=True), E("puff", 3, 0.35, 1.6, 0.6, **BALL(0.2), alpha=((0, 0.6), (1, 0)), scale=grow)],
    "bump": [E("ring", 1, 0.30, 0, 4.2, **PT, color=(1, 0.95, 0.5), scale=((0, 0.4), (1, 1.3)), alpha=((0, 1), (1, 0))), E("star", 9, 0.60, 7.5, 0.55, **BALL(0.8), color=GOLD, color2=PINK, spin=500, grav=6), E("flash", 1, 0.14, 0, 3.0, **PT, color=W, color2=GOLD, add=True)],
    "die": [E("flash", 1, 0.20, 0, 5.0, **PT, color=W), E("puff", 16, 0.75, 6.0, 1.7, **BALL(0.7), color=W, color2=GREY, alpha=fade, scale=grow, drag=3), E("star", 14, 1.0, 10, 0.62, **BALL(0.6), grav=12, spin=600), E("bit", 14, 0.95, 9, 0.34, **BALL(0.6), grav=14, spin=700, alpha=out), E("ring", 1, 0.42, 0, 6.0, **PT, scale=((0, 0.2), (1, 1.4)), alpha=((0, 1), (1, 0)))],
    "boom": [E("flash", 1, 0.22, 0, 7.5, **PT, color=W, color2=WARM, scale=((0, 0.5), (0.3, 1.2), (1, 0.7))), E("soft", 1, 0.45, 0, 11, **PT, color=HOT, add=True, scale=((0, 0.6), (1, 1.1)), alpha=((0, 0.8), (1, 0))),
             E("puff", 18, 0.60, 8.0, 2.4, **BALL(1.2), color=(1, 0.85, 0.35), color2=(0.95, 0.25, 0.05), scale=((0, 0.6), (0.4, 1.2), (1, 0.4)), drag=3, alpha=((0, 1), (0.7, 0.9), (1, 0))),
             E("puff", 12, 1.15, 4.0, 2.4, **BALL(1.3), color=(0.42, 0.38, 0.42), color2=(0.65, 0.62, 0.66), scale=((0, 0.4), (1, 1.5)), drag=2.5, delay=0.10, alpha=((0, 0.75), (1, 0))),
             E("streak", 24, 0.62, 15, 1.0, **BALL(0.8), color=(1, 0.95, 0.6), color2=HOT, grav=12, stretch=True, add=True)],
    "heal": [E("plus", 9, 0.95, 2.6, 0.44, **BALL(0.8), color=W, color2=GREEN, rot360=False, grav=-3, alpha=out, scale=((0, 0.4), (0.25, 1.1), (1, 0.7))), E("soft", 1, 0.5, 0, 3.6, **PT, color=GREEN, add=True, alpha=((0, 0.7), (1, 0))), E("ring", 1, 0.45, 0, 2.6, **PT, color=(0.6, 1, 0.7), scale=((0, 0.3), (1, 1.3)), alpha=((0, 0.8), (1, 0)))],
    "shield": [E("hex", 1, 0.42, 0, 3.2, **PT, color=(0.75, 0.92, 1), rot360=False, scale=((0, 0.4), (0.4, 1.1), (1, 1.2)), alpha=((0, 1), (0.5, 0.8), (1, 0))), E("streak", 12, 0.45, 4.5, 0.6, **BALL(0.9), color=W, color2=BLUE, stretch=True, add=True)],
    "block": [E("shard", 9, 0.45, 7, 0.36, **BALL(0.7), color=W, color2=BLUE, spin=500, grav=8, alpha=out), E("hex", 1, 0.2, 0, 2.6, **PT, color=(0.8, 0.95, 1), rot360=False, alpha=((0, 1), (1, 0)))],
    "ice": [E("shard", 18, 0.85, 9, 0.60, **BALL(0.7), color=W, color2=(0.5, 0.85, 1), spin=500, grav=13, alpha=out), E("snow", 12, 0.95, 5, 0.50, **BALL(0.8), color=W, color2=ICE, spin=300, drag=2), E("puff", 8, 0.7, 4, 1.4, **BALL(0.8), color=W, color2=ICE, scale=grow, alpha=fade, drag=2.5)],
    "chip": [E("shard", 6, 0.55, 6, 0.36, **BALL(0.3), color=W, color2=(0.5, 0.85, 1), spin=500, grav=13, alpha=out), E("puff", 3, 0.4, 2, 0.7, **BALL(0.3), color=W, alpha=fade, scale=grow)],
    "crumbs": [E("bit", 11, 0.8, 7.5, 0.34, **BALL(0.4), color=c, grav=14, spin=600, alpha=out) for c in ((1, 0.55, 0.75), (1, 0.93, 0.8), (0.85, 0.55, 0.3))] + [E("puff", 7, 0.6, 3.5, 1.2, **BALL(0.5), color=(1, 0.92, 0.96), alpha=fade, scale=grow)],
    "wood": [E("bit", 16, 0.8, 8, 0.36, **BALL(0.4), color=(0.75, 0.5, 0.3), color2=(0.45, 0.28, 0.18), grav=14, spin=700, alpha=out)],
    "zap": [E("bolt", 5, 0.26, 0.5, 1.2, **BALL(0.7), color=(1, 1, 0.75), color2=(0.5, 0.85, 1), scale=((0, 1.1), (1, 0.8)), rot360=False), E("flash", 1, 0.18, 0, 3.4, **PT, color=(0.85, 0.96, 1), color2=BLUE, add=True), E("streak", 12, 0.32, 9, 0.5, **BALL(0.3), color=W, color2=BLUE, stretch=True, add=True)],
    "strike": [E("flash", 1, 0.24, 0, 7, **PT, color=W, color2=BLUE, add=True), E("streak", 26, 0.5, 13, 0.9, **BALL(0.5), color=W, color2=BLUE, stretch=True, add=True, grav=8), E("puff", 10, 0.8, 4.5, 1.6, **BALL(0.8), color=(0.85, 0.9, 1), color2=(0.45, 0.5, 0.7), alpha=fade, scale=grow, drag=3)],
    "flame": [E("flame", 14, 0.55, 5, 0.95, **BALL(0.5), color=(1, 0.9, 0.35), color2=(1, 0.25, 0.05), rot360=False, scale=((0, 0.5), (0.3, 1.1), (1, 0.3)), grav=-3, add=True), E("soft", 1, 0.3, 0, 3.5, **PT, color=HOT, add=True)],
    "lava": [E("dot", 16, 0.75, 9, 0.36, dims=(1.4, 1.2, 0), color=(1, 0.85, 0.3), color2=(1, 0.25, 0.05), grav=18, alpha=out), E("puff", 6, 0.7, 3, 1.3, **BALL(0.6), color=(0.5, 0.35, 0.35), alpha=fade, scale=grow)],
    "mud": [E("dot", 12, 0.6, 6.5, 0.32, dims=(1.4, 1.0, 0), grav=16, alpha=out)],
    "poison": [E("bubble", 11, 0.9, 2.6, 0.55, **BALL(0.7), color=LIME, color2=(0.45, 0.85, 0.2), rot360=False, grav=-3, scale=((0, 0.3), (0.6, 1), (1, 1.25))), E("skull", 1, 0.8, 1.6, 1.0, **PT, color=(0.8, 1, 0.4), rot360=False, alpha=out)],
    "magic": [E("star", 16, 0.75, 4.2, 0.46, **BALL(0.7), color=W, color2=VIOLET, spin=400, add=True, drag=2), E("puff", 12, 0.6, 3.2, 1.4, **BALL(0.7), color=(0.9, 0.7, 1), color2=(0.6, 0.35, 0.9), alpha=fade, scale=grow, drag=2)],
    "bloom": [E("leaf", 26, 1.1, 8, 0.50, **BALL(0.8), color=(0.7, 1, 0.4), color2=(0.35, 0.8, 0.3), spin=420, drag=3, alpha=out), E("heart", 5, 1.0, 3, 0.5, **BALL(0.8), color=PINK, rot360=False, grav=-2, alpha=out)],
    "leech": [E("drop", 12, 0.5, 5, 0.42, **BALL(0.4), color=(1, 0.3, 0.4), color2=(0.7, 0.05, 0.2), grav=9, stretch=True, alpha=out), E("heart", 3, 0.7, 2, 0.5, **BALL(0.4), color=(1, 0.3, 0.45), rot360=False, grav=-3, alpha=out)],
    "slash": [E("slash", 1, 0.20, 0, 4.0, **PT, color=W, rot360=True, spin=0, scale=((0, 0.7), (1, 1.25)), alpha=((0, 1), (0.4, 0.9), (1, 0)))],
    "dust": [E("puff", 8, 0.5, 3.4, 0.9, **BALL(0.5), color=W, alpha=((0, 0.65), (1, 0)), scale=grow, drag=3)],
    "quake": [E("puff", 22, 0.65, 8.5, 1.5, **BALL(1.0), alpha=((0, 0.75), (1, 0)), scale=grow, drag=3), E("bit", 14, 0.7, 9, 0.32, **BALL(0.8), color=(0.6, 0.5, 0.42), grav=16, spin=500, alpha=out)],
    "spawn": [E("streak", 22, 0.75, 4.5, 0.9, shape="BOX", dims=(2.0, 0.4, 0), color=W, dur=0.30, stretch=True, add=True), E("star", 9, 0.7, 2.5, 0.42, **BALL(0.9), color=W, spin=300, add=True), E("puff", 9, 0.6, 3.5, 1.3, **BALL(0.6), color=W, alpha=fade, scale=grow, drag=3)],
    "bones": [E("puff", 14, 0.8, 3.4, 1.5, **BALL(0.8), color=(0.45, 1, 0.7), color2=(0.1, 0.45, 0.4), alpha=fade, scale=grow, grav=-2), E("skull", 4, 1.0, 2.6, 0.7, **BALL(0.6), color=(0.8, 1, 0.9), rot360=False, grav=-3, alpha=out)],
    "coins": [E("dot", 10, 0.75, 8.5, 0.36, dims=(0.8, 0.6, 0), color=GOLD, color2=(1, 0.65, 0.05), grav=17, alpha=out), E("star", 6, 0.5, 3, 0.4, **BALL(0.6), color=(1, 1, 0.7), color2=GOLD, spin=300, add=True)],
    "sparkle": [E("star", 9, 0.7, 2.2, 0.36, **BALL(0.8), color=(1, 1, 0.8), color2=GOLD, spin=300, add=True)],
    "confetti": [E("bit", 20, 2.4, 12, 0.36, dims=(5, 4, 0), dur=0.35, color=c, grav=7, drag=0.8, spin=700, alpha=((0, 1), (0.85, 1), (1, 0)), scale=((0, 1), (1, 0.8))) for c in ((1, 0.35, 0.45), (1, 0.85, 0.2), (0.3, 0.85, 1), (0.5, 1, 0.4), (0.8, 0.45, 1))],
    "chest": [E("soft", 1, 0.7, 0, 9, **PT, color=(1, 0.85, 0.4), add=True), E("star", 26, 1.1, 9, 0.6, **BALL(0.8), color=(1, 1, 0.8), color2=GOLD, spin=500, grav=7, add=True), E("streak", 26, 0.7, 12, 1.1, **BALL(0.6), color=W, color2=GOLD, stretch=True, add=True, drag=1.5), E("ring", 1, 0.5, 0, 8, **PT, color=W, scale=((0, 0.2), (1, 1.4)), alpha=((0, 1), (1, 0)))],
    # ------------------------------------------------ as long as it lasts, on a hero
    "l_burn": [E("flame", 20, 0.55, 1.6, 0.62, **BALL(0.65), loop=True, color=(1, 0.9, 0.35), color2=(1, 0.22, 0.04), rot360=False, scale=((0, 0.4), (0.3, 1), (1, 0.2)), add=True)],
    "l_pois": [E("bubble", 7, 0.95, 1.2, 0.36, **BALL(0.6), loop=True, color=LIME, color2=(0.4, 0.8, 0.2), rot360=False, scale=((0, 0.3), (0.7, 1), (1, 1.3)))],
    "l_slow": [E("snow", 8, 0.9, 0.8, 0.36, **BALL(0.8), loop=True, color=W, color2=ICE, spin=160)],
    "l_stun": [E("star", 5, 0.7, 1.0, 0.34, **BALL(0.5), loop=True, color=(1, 0.95, 0.4), color2=GOLD, spin=300)],
    "l_boost": [E("streak", 16, 0.42, 3.4, 0.55, **BALL(0.7), loop=True, color=W, color2=GOLD, stretch=True, add=True)],
    "l_smash": [E("flame", 70, 0.42, 1.4, 1.35, **BALL(0.55), loop=True, color=(1, 0.95, 0.45), color2=(1, 0.18, 0.02), scale=((0, 0.8), (0.3, 1.1), (1, 0.2)), add=True), E("soft", 40, 0.30, 0.4, 2.0, **BALL(0.3), loop=True, color=HOT, add=True, alpha=((0, 0.5), (1, 0)))],
    "l_ready": [E("streak", 22, 0.65, 3.0, 0.7, shape="BOX", dims=(1.7, 0.2, 0), loop=True, color=(1, 0.95, 0.5), color2=HOT, stretch=True, add=True)],
    "l_fire": [E("flame", 13, 0.60, 1.5, 0.75, **BALL(0.40), loop=True, color=(1, 0.88, 0.35), color2=(1, 0.22, 0.04), rot360=False, scale=((0, 0.4), (0.3, 1), (1, 0.2)), add=True)],
    "l_smoke": [E("puff", 5, 1.0, 1.2, 0.6, **BALL(0.2), loop=True, color=GREY, alpha=((0, 0.4), (1, 0)), scale=grow, grav=-1)],
    # ------------------------------------------------ the air of the places
    "air_leaf": [E("leaf", 5, 5.0, 1.3, 0.34, shape="BOX", dims=(22, 0.5, 6), loop=True, pos=(-2, 13, 2), rot=(0, 0, 1, 0), color=(0.75, 0.95, 0.35), color2=(0.95, 0.8, 0.3), spin=140, scale=flat, alpha=air_a)],
    "air_soul": [E("soft", 6, 3.6, 0.8, 0.8, shape="BOX", dims=(20, 24, 1), loop=True, color=(0.4, 1, 0.8), color2=(0.3, 0.6, 1), add=True, scale=((0, 0.4), (0.5, 1), (1, 0.4)), alpha=((0, 0), (0.4, 0.5), (1, 0)))],
    "air_ember": [E("soft", 22, 3.0, 1.9, 0.26, shape="BOX", dims=(22, 22, 1), loop=True, pos=(0, -3, 0), color=(1, 0.75, 0.25), color2=(1, 0.25, 0.05), add=True, scale=((0, 1), (1, 0.4)), alpha=((0, 0), (0.15, 1), (1, 0)))],
    "air_snow": [E("dot", 26, 5.0, 2.4, 0.15, shape="BOX", dims=(26, 0.5, 6), loop=True, pos=(-1, 14, 2), rot=(0, 0, 1, 0), color=W, alpha=air_a, scale=flat)],
    "air_sea": [E("soft", 9, 2.0, 0.6, 0.5, shape="BOX", dims=(24, 26, 1), loop=True, color=W, color2=(0.6, 0.95, 1), add=True, scale=((0, 0.2), (0.5, 1), (1, 0.2)), alpha=((0, 0), (0.4, 0.5), (1, 0)))],
    "air_spark": [E("streak", 9, 0.8, 5.0, 0.42, shape="BOX", dims=(20, 24, 1), loop=True, color=(1, 0.95, 0.6), color2=HOT, stretch=True, add=True, grav=8, alpha=((0, 0), (0.1, 1), (1, 0)))],
    "air_sugar": [E("star", 9, 2.8, 0.7, 0.30, shape="BOX", dims=(20, 24, 1), loop=True, color=(1, 0.8, 0.95), color2=(1, 1, 0.7), spin=120, add=True, scale=((0, 0.2), (0.5, 1), (1, 0.2)), alpha=((0, 0), (0.3, 1), (1, 0)))],
    "air_sand": [E("streak", 20, 1.6, 9.0, 0.7, shape="BOX", dims=(26, 0.5, 4), loop=True, pos=(-15, 0, 0), rot=(0, 0, -0.70710678, 0.70710678), color=(1, 0.9, 0.65), stretch=True, alpha=((0, 0), (0.3, 0.35), (1, 0)), scale=flat)],
    "air_rain": [E("streak", 90, 0.75, 26, 0.62, shape="BOX", dims=(28, 0.5, 6), loop=True, pos=(3, 14, 2), rot=(0, 0, 0.98481, 0.17365), color=(0.8, 0.9, 1), stretch=True, alpha=((0, 0), (0.2, 0.5), (1, 0.3)), scale=flat, spread=0.1)],
    "air_star": [E("star", 8, 2.6, 0.15, 0.24, shape="BOX", dims=(26, 30, 1), loop=True, color=W, color2=(0.7, 0.75, 1), add=True, scale=((0, 0.1), (0.5, 1), (1, 0.1)), alpha=((0, 0), (0.5, 1), (1, 0)))],
    "air_neon": [E("bit", 10, 2.6, 1.6, 0.16, shape="BOX", dims=(22, 24, 1), loop=True, color=(0.3, 0.95, 1), color2=(1, 0.3, 0.8), add=True, spin=90, scale=flat, alpha=((0, 0), (0.3, 0.9), (1, 0)))],
    "air_dust": [E("soft", 8, 3.5, 0.5, 0.24, shape="BOX", dims=(20, 24, 1), loop=True, color=(1, 0.95, 0.7), add=True, scale=((0, 0.3), (0.5, 1), (1, 0.3)), alpha=((0, 0), (0.4, 0.7), (1, 0)))],
}
LOOPS = [n for n in FX if n.startswith("l_")]
AIR = [n for n in FX if n.startswith("air_")]
TINTED = ("burst", "die", "slash", "spawn", "dust", "quake", "mud")


def main():
    pictures()
    for name, ems in FX.items():
        open(os.path.join(OUT, name + ".particlefx"), "w", newline="\n").write("".join(ems))
    comp = lambda n: 'components {\n  id: "%s"\n  component: "/art/fx/%s.particlefx"\n}\n' % (n, n)
    open(os.path.join(OUT, "once.go"), "w", newline="\n").write("".join(comp(n) for n in FX if n not in LOOPS and n not in AIR))
    open(os.path.join(OUT, "loop.go"), "w", newline="\n").write("".join(comp(n) for n in LOOPS))
    open(os.path.join(OUT, "air.go"), "w", newline="\n").write("".join(comp(n) for n in AIR))
    os.makedirs(os.path.join(ROOT, "src", "data", "gen"), exist_ok=True)
    ids = {n: [q.split('"')[1] for q in ems] for n, ems in FX.items()}
    open(os.path.join(ROOT, "src", "data", "gen", "fx_emitters.lua"), "w", newline="\n").write(
        "-- created by tools/gen_fx.py: emitters of the effects that take a tint\nreturn {\n" + "".join("%s={%s},\n" % (n, ",".join('"%s"' % i for i in ids[n])) for n in TINTED) + "}\n")
    print(len(FX), "effects")


main()
