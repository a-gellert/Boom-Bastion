"""blender -b --factory-startup --python tools/sky/blender/build_cover.py -- [wide square tall icon] [--draft]
The beasts for the store pictures, without any text -> dist/store_raw/*.png (transparent sky). Put together by tools/sky/gen_store.js."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from geo import *  # noqa: E402,F403
import look  # noqa: E402
import crew as BH  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
only = [a for a in args if not a.startswith("--")]
draft = "--draft" in args
OUT = os.path.join(REPO, "dist", "store_raw")
os.makedirs(OUT, exist_ok=True)
MAKE = dict(BH.LIST)
B, R = "3a8cff", "ff3f56"

# name, team, x, y, z, yaw, scale, pitch, roll: the face looks to +Z, the camera stands there
SHOTS = {
    "wide": dict(size=(1920, 1080), eye=(0, 2.6, 13.0), at=(0, 2.35, 0), fov=42, crew=[
        ("cat", B, -3.15, -0.95, 1.2, 30, 1.45, 0, 3), ("walrus", B, -1.75, -0.75, -0.8, 26, 1.12, 0, 0), ("hedgehog", B, -4.75, -0.45, -0.9, 32, 1.12, 0, 0),
        ("dragon", R, 3.05, -1.0, 1.2, -30, 1.45, 0, -3), ("octopus", R, 1.7, -0.75, -0.8, -26, 1.08, 0, 0), ("bat", R, 4.75, 0.55, -0.9, -32, 1.05, 0, 8)]),
    "square": dict(size=(1200, 1200), eye=(0, 2.6, 13.0), at=(0, 2.5, 0), fov=42, crew=[
        ("cat", B, -2.45, -2.1, 1.4, 28, 2.05, 0, 3), ("walrus", B, -3.75, -1.0, -2.0, 28, 1.35, 0, 0),
        ("dragon", R, 2.4, -2.1, 1.0, -28, 2.05, 0, -3), ("octopus", R, 4.0, -0.9, -2.0, -28, 1.3, 0, 0)]),
    "tall": dict(size=(1080, 1920), eye=(0, 3.4, 16.0), at=(0, 3.0, 0), fov=44, crew=[
        ("cat", B, -1.55, -3.3, 2.6, 24, 2.15, 0, 3), ("walrus", B, -2.25, 0.35, -1.4, 26, 1.45, 0, 0),
        ("dragon", R, 1.6, -3.2, 1.6, -26, 2.15, 0, -3), ("octopus", R, 2.3, 0.4, -1.6, -26, 1.4, 0, 0)]),
    "icon": dict(size=(1024, 1024), eye=(0, 1.75, 9.0), at=(0, 1.42, 0), fov=20, crew=[("cat", B, 0.0, -0.18, 0.0, 14, 1.18, 0, -4)]),
}

for name, q in SHOTS.items():
    if only and name not in only:
        continue
    w, h = q["size"]
    k = 0.5 if draft else 1.0
    sc = look.scene(int(w * k), int(h * k), 24 if draft else 96, transparent=True, sun=(-0.35, 0.75, 0.72), power=4.0)
    mats = {t: look.material(rgb(t), rgb("ffd23a"), "t" + t) for t in (B, R)}
    for key, team, x, y, z, yaw, s, pitch, roll in q["crew"]:
        look.obj(key, MAKE[key]().pack(limit=99999), mats[team], mat(x, y, z, yaw, s, pitch, roll))
    look.camera(sc, q["eye"], q["at"], fov=q["fov"])
    look.render(sc, os.path.join(OUT, name + ".png"))
    print("COVER", name, flush=True)
