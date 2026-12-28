"""blender -b --factory-startup --python tools/sky/blender/build_world.py -- [names] [--preview=file.png] [--part=0/3] [--dry]
Blocks, gears, shells, islands, things of the sky -> art/models/world/*.glb"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from geo import *  # noqa: E402,F403
import world as T  # noqa: E402
from build_crew import model_file, sheet  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in args if a.startswith("--"))
only = [a for a in args if not a.startswith("--")]
ART = os.path.join(ROOT, "art", "models", "world")
os.makedirs(ART, exist_ok=True)
todo = [q for q in T.LIST + T.ISLANDS if not only or q[0] in only or any(o.endswith("*") and q[0].startswith(o[:-1]) for o in only)]
if "part" in opt:
    i, n = map(int, opt["part"].split("/"))
    todo = todo[i::n]
packs = {}
for name, fn in todo:
    big = name[:2] in ("i_", "f_", "p_")
    a = packs[name] = tidy(T.pack(fn(), dist=0.7 if big else 0.32, strength=0.5 if big else 0.26 if name[:-1] in ("wood", "stone", "steel", "rubber") else 0.55))
    if "dry" not in opt:
        write_glb(os.path.join(ART, name + ".glb"), [(name, a)], step=1 / 256 if big else 1 / 512)
        model_file(os.path.join(ART, name + ".model"), "/art/models/world/%s.glb" % name, "/art/materials/thing.material")
    print("MODEL %s: %d verts, %d tris" % (name, len(a["pos"]), len(a["tri"])), flush=True)
if "part" not in opt and (not only or "plane" in only):
    # a square from -1 to 1 facing +Z for the flat shaders
    q = np.array([[-1, -1, 0], [1, -1, 0], [1, 1, 0], [-1, 1, 0]], np.float32)
    a = {"pos": q, "nrm": np.tile(np.array([0, 0, 1], np.float32), (4, 1)), "col": np.ones((4, 4), np.float32), "uv": np.stack([q[:, 0] * 0.5 + 0.5, 0.5 - q[:, 1] * 0.5], -1), "uv1": np.zeros((4, 2), np.float32), "tri": np.array([[0, 1, 2], [0, 2, 3]])}
    write_glb(os.path.join(ART, "plane.glb"), [("plane", a)], step=1 / 1024)
    for name, m in (("light", "light"), ("shadow", "shadow"), ("sky", "sky"), ("puff", "cloud")):
        model_file(os.path.join(ART, name + ".model"), "/art/models/world/plane.glb", "/art/materials/%s.material" % m, "sheet" if name == "puff" else None)
if "preview" in opt:
    sheet(opt["preview"], packs, float(opt.get("angle", 14)), float(opt.get("tilt", 14)), int(opt.get("cols", 9)), int(opt.get("px", 220)), step=float(opt.get("step", 1.5)), lift=float(opt.get("lift", 0.4)))
