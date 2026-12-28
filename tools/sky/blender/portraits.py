"""blender -b --factory-startup --python tools/sky/blender/portraits.py -- [names] [--part=0/3] | --join
Portraits of the crew: transparent pictures -> tools/sky/ui_src/crew/*.png (also used by the covers), then one sheet with
the colours of the rarities -> art/photos/crew.jpg + src/data/gen/photos.lua (6 in a row, 256 x 320 each)."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from geo import *  # noqa: E402,F403
import bpy  # noqa: E402
import look  # noqa: E402
import crew as BH  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in args if a.startswith("--"))
only = [a for a in args if not a.startswith("--")]
OUT = os.path.join(REPO, "tools", "sky", "ui_src", "crew")
os.makedirs(OUT, exist_ok=True)
CW, CH, COLS = 256, 320, 6
RAR = {1: ("8fb8e8", "3f63a8"), 2: ("6fe0ff", "1466d8"), 3: ("e09aff", "6a22c8"), 4: ("ffe27a", "e8661a")}
db = open(os.path.join(ROOT, "src", "data", "crew_db.lua"), encoding="utf-8").read()
HER = [(0, k, int(r)) for i, k, r in re.findall(r'()key = "(\w+)", rarity = (\d)', db)]


def shoot(name, fn):
    a = fn().pack(limit=99999)  # a picture needs no saving of triangles
    sc = look.scene(CW * 2, CH * 2, 48, transparent=True, sun=(-0.6, 0.7, 0.75), power=3.4)
    m = look.material(rgb("3a8cff"), rgb("d89a50"))
    look.obj(name, a, m, mat(0, 0, 0, 14))
    top = float(a["pos"][:, 1].max())
    wide = float(np.abs(a["pos"][a["pos"][:, 1] > 0.25][:, 0]).max())
    # the head and the shoulders: the stand is cut off by the edge of the card
    lo = 0.10
    h = max(top + 0.10 - lo, min(wide * 2.0, 2.5) * CH / CW * 0.86)
    mid = lo + h / 2 - max(0, h - (top + 0.10 - lo)) * 0.25
    look.camera(sc, (0, mid + 3.4, 12), (0, mid, 0), ortho=h * 1.02)
    p = os.path.join(OUT, name + ".png")
    look.render(sc, p)


def pic(path):
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1]


def sheet():
    rows = (len(HER) + COLS - 1) // COLS
    res = np.zeros((rows * CH, COLS * CW, 3), np.float32)
    y, x = np.mgrid[0:CH, 0:CW]
    u, v = (x + 0.5) / CW * 2 - 1, (y + 0.5) / CH * 2 - 1
    r = np.hypot(u, (v + 0.15) * 1.15)
    an = np.arctan2(v + 0.15, u)
    names = []
    for n, (i, k, rar) in enumerate(HER):
        path = os.path.join(OUT, k + ".png")
        if not os.path.exists(path):
            continue
        c0, c1 = (np.array(rgb(c)) for c in RAR[rar])
        q = np.clip(r / 1.25, 0, 1)[..., None]
        bg = c0 * (1 - q) + c1 * q
        ray = np.clip(np.sin(an * 11) * 4 + 0.5, 0, 1) * np.clip(1.1 - r, 0, 1)
        bg = np.clip(bg + ray[..., None] * 0.13, 0, 1)
        a = pic(path)
        a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4
        al = a[..., 3:]
        col = a[..., :3]
        sh = np.zeros((CH, CW), np.float32)
        s = al[..., 0]
        sh[8:, 6:] = s[:-8, :-6]
        for _ in range(3):
            sh = (sh + np.roll(sh, 3, 0) + np.roll(sh, -3, 0) + np.roll(sh, 3, 1) + np.roll(sh, -3, 1)) / 5
        bg = bg * (1 - 0.35 * sh[..., None])
        res[n // COLS * CH:(n // COLS + 1) * CH, n % COLS * CW:(n % COLS + 1) * CW] = bg * (1 - al) + np.clip(col, 0, 1) * al
        names.append((k, n % COLS * CW, n // COLS * CH))
    h, w = res.shape[:2]
    im = bpy.data.images.new("sheet", w, h)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.concatenate([res, np.ones((h, w, 1), np.float32)], -1)[::-1].ravel())
    os.makedirs(os.path.join(ROOT, "art", "photos"), exist_ok=True)
    path = os.path.join(ROOT, "art", "photos", "crew.jpg")
    im.filepath_raw, im.file_format = path, "JPEG"
    bpy.context.scene.render.image_settings.quality = 88
    im.save(filepath=path, quality=88)
    open(os.path.join(ROOT, "src", "data", "gen", "photos.lua"), "w", newline="\n").write(
        "-- created by tools/sky/blender/portraits.py: where the portraits are on the sheet\nreturn { w = %d, h = %d, cw = %d, ch = %d,\n" % (w, h, CW, CH) + "".join("\t%s = { %d, %d },\n" % q for q in names) + "}\n")
    print("SHEET", len(names), w, h, os.path.getsize(path) // 1024, "K")


if "join" in opt:
    sheet()
else:
    todo = [(n, f) for n, f in BH.LIST if not only or n in only]
    if "part" in opt:
        i, n = map(int, opt["part"].split("/"))
        todo = todo[i::n]
    for n, f in todo:
        shoot(n, f)
        print("PIC", n, flush=True)
