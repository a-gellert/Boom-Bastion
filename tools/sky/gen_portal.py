# The settings of Playgama Bridge from the numbers of the game: products, achievements, tasks. Run after changes in src/data/economy_db.lua.
#   python tools/sky/gen_portal.py
import json, os, subprocess
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
lj = os.path.join(root, "..", "_tools", "luajit", "luajit-64.exe")
path = os.path.join(root, "webres", "web", "playgama-bridge-config.json")
lua = '''package.path="./?.lua;"..package.path local E,L=require("src.data.economy_db"),require("src.data.lang.en")
for _,p in ipairs(E.PRODUCTS) do print("P\\t"..p.id.."\\t"..p.yan) end for _,a in ipairs(E.ACHIEVEMENTS) do print("A\\t"..a.id.."\\t"..L["ach_"..a.id]) end'''
rows = [l.split("\t") for l in subprocess.run([lj, "-e", lua], cwd=root, capture_output=True, text=True, encoding="utf-8", check=True).stdout.splitlines()]
c = json.load(open(path, encoding="utf-8"))
c["device"]["supportedOrientations"] = ["landscape"]
c["payments"] = [{"id": i, "yandex": {"id": i}, "playgama": {"amount": round(int(y) / 100, 2)}} for k, i, y in rows if k == "P"]
c["achievements"] = [{"id": i, "name": n} for k, i, n in rows if k == "A"]
c["advertisement"]["rewarded"] = {"preloadOnStart": "gold_x3", "placements": [{"id": i} for i in ("gold_x3", "revive", "card")]}
c["leaderboards"] = [{"id": "league", "isMain": True, "yandex": "league"}]
items = [("battle", 50, 30), ("win", 60, 50), ("ko", 300, 50), ("chest", 40, 40), ("upgrade", 40, 40)]
c["tasks"] = [{"id": "career", "type": "permanent", "items": [{"id": "career_" + k, "targets": [{"id": k, "amount": n}], "rewards": [{"id": "gems", "amount": g}]} for k, n, g in items]}]
json.dump(c, open(path, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=2)
print(len(c["payments"]), "products,", len(c["achievements"]), "achievements")
