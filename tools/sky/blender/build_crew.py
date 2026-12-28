"""blender -b --factory-startup --python tools/sky/blender/build_crew.py -- [names] [--preview=file.png] [--angle=20] [--tilt=20] [--cols=6] [--px=330] [--dry]
The crew -> art/models/crew/*.glb. The preview is a Cycles picture."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from geo import *  # noqa: E402,F403
import look  # noqa: E402
import crew  # noqa: E402

ART = os.path.join(ROOT, "art", "models", "crew")
LIST = crew.LIST


def model_file(path, glb, material, sampler=None):
    tex = '  textures {\n    sampler: "%s"\n    texture: "/art/photos/blank.png"\n  }\n' % sampler if sampler else ""  # the real one is set by the game
    open(path, "w", newline="\n").write('mesh: "%s"\nname: "{{NAME}}"\nmaterials {\n  name: "default"\n  material: "%s"\n%s}\n' % (glb, material, tex))


def sheet(path, packs, angle, tilt, cols=6, px=330, team=("3a8cff", "ff4a5e"), paint2="ffd23a", step=2.6, lift=0.40):
    n = len(packs)
    cols = min(cols, n)
    rows = (n + cols - 1) // cols
    sc = look.scene(px * cols, int(px * 1.12) * rows, 20, transparent=False)
    mats = [look.material(rgb(t), rgb(paint2), "t" + t) for t in team]
    t = math.radians(tilt)
    up = V(0, math.cos(t), -math.sin(t))
    for i, (name, a) in enumerate(packs.items()):
        o = up * (-(i // cols) * step * 1.12)
        look.obj(name, a, mats[i % 2], mat((i % cols - (cols - 1) / 2) * step, o.y, o.z, angle))
    mid = up * (-(rows - 1) * step * 0.56) + V(0, step * lift, 0)
    e = mid + V(0, math.sin(t), math.cos(t)) * 30
    look.camera(sc, tuple(e), tuple(mid), ortho=step * cols if px * cols >= int(px * 1.12) * rows else step * 1.12 * rows)
    look.render(sc, path)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in args if a.startswith("--"))
    only = [a for a in args if not a.startswith("--")]
    os.makedirs(ART, exist_ok=True)
    packs = {}
    for name, fn in LIST:
        if only and name not in only:
            continue
        a = packs[name] = tidy(fn().pack())
        if "dry" not in opt:
            write_glb(os.path.join(ART, name + ".glb"), [(name, a)], step=1 / 512)
            model_file(os.path.join(ART, name + ".model"), "/art/models/crew/%s.glb" % name, "/art/materials/hero.material")
        print("MODEL %s: %d verts, %d tris" % (name, len(a["pos"]), len(a["tri"])), flush=True)
    if "preview" in opt:
        sheet(opt["preview"], packs, float(opt.get("angle", 20)), float(opt.get("tilt", 20)), int(opt.get("cols", 6)), int(opt.get("px", 330)))


if __name__ == "__main__":
    main()
