"""One game object per model and an object with factories for all of them: python -B tools/sky/objects.py
-> art/objects/*.go, app/objects.go, app/arenas.go (proxies of the packs with music, see src/view/packs.lua)"""
import glob
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
os.makedirs(os.path.join(ROOT, "art", "objects"), exist_ok=True)
for old in glob.glob(os.path.join(ROOT, "art", "objects", "*.go")):
    os.remove(old)


def go(folder, name):
    open(os.path.join(ROOT, "art", "objects", name + ".go"), "w", newline="\n").write('components {\n  id: "m"\n  component: "/art/models/%s/%s.model"\n}\n' % (folder, name))


def factories(names):
    return "".join('embedded_components {\n  id: "%s"\n  type: "factory"\n  data: "prototype: \\"/art/objects/%s.go\\"\\n"\n  ""\n}\n' % (n, n) for n in names)


def names(folder):
    return sorted(os.path.basename(p)[:-6] for p in glob.glob(os.path.join(ROOT, "art", "models", folder, "*.model")))


things = []
for f in ("crew", "world"):
    for n in names(f):
        go(f, n)
        things.append(n)
open(os.path.join(ROOT, "art", "objects", "node.go"), "w", newline="\n").write("")
open(os.path.join(ROOT, "app", "objects.go"), "w", newline="\n").write(factories(things + ["node"]))

MUSIC = ("music_battle", "music_dark", "music_neon")
packs = os.path.join(ROOT, "app", "packs")
os.makedirs(packs, exist_ok=True)
proxies = ""
for n in MUSIC:
    open(os.path.join(packs, n + ".go"), "w", newline="\n").write('components {\n  id: "s"\n  component: "/art/audio/%s.sound"\n}\n' % n)
    open(os.path.join(packs, n + ".collection"), "w", newline="\n").write('name: "p_%s"\ninstances {\n  id: "a"\n  prototype: "/app/packs/%s.go"\n}\nscale_along_z: 0\n' % (n, n))
    proxies += 'embedded_components {\n  id: "%s"\n  type: "collectionproxy"\n  data: "collection: \\"/app/packs/%s.collection\\"\\n"\n  "exclude: true\\n"\n  ""\n}\n' % (n, n)
open(os.path.join(ROOT, "app", "arenas.go"), "w", newline="\n").write(proxies)
print(len(things), "things")
