# Evens out the difficulty of the campaign: virtual players play it, too hard levels get weaker, too easy ones stronger.
#   python tools/sky/tune.py [rounds=5] [players=10]      writes src/data/gen/ladder.lua
import subprocess, sys, os, re
from collections import defaultdict
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
lj = os.path.join(root, "..", "_tools", "luajit", "luajit-64.exe")
out = os.path.join(root, "src", "data", "gen", "ladder.lua")
loops, n = int((sys.argv + [5])[1]) if len(sys.argv) > 1 else 5, int(sys.argv[2]) if len(sys.argv) > 2 else 10

def target(k):  # the share of first tries that should be won
    base = 0.96 - 0.36 * ((k - 1) / 59) ** 0.8
    return base + {1: 0.08, 4: -0.06, 5: 0.10, 8: -0.04, 9: -0.10, 0: -0.16}.get(k % 10, 0.0)

def load():
    if not os.path.exists(out): return {}
    v = re.findall(r"-?[\d.]+", open(out, encoding="utf-8").read().split("{", 1)[1])
    return {i + 1: float(x) for i, x in enumerate(v)}
def save(a):
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Made by tools/sky/tune.py: how much stronger or weaker a level is than the line in levels_db.lua\nreturn {\n")
        for r in range(6): f.write("\t" + ", ".join(f"{a.get(r * 10 + i, 0):.2f}" for i in range(1, 11)) + ",\n")
        f.write("}\n")

adj = load()
if not adj: save(adj)
for it in range(loops):
    runs = [subprocess.Popen([lj, "tools/sky/balance.lua", str(i + 1 + it * 50), "0.45", "14", "24", "short"], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(n)]
    win, tries, last = defaultdict(int), defaultdict(int), defaultdict(int)
    cnt, days = defaultdict(int), []
    for r in runs:
        text = r.communicate()[0]
        for line in text.splitlines():
            q = line.split()
            if q and q[0] == "L": k = int(q[1]); win[k] += int(q[2]); tries[k] += int(q[3]); cnt[k] += 1; d = int(q[4])
            elif q and q[0] != "R": print(line)
        days.append(d)
    err = 0
    for k in range(1, 61):
        if not cnt[k]: adj[k] = adj.get(k, 0) + (adj.get(k - 1, 0) - adj.get(k, 0)) * 0.3; continue
        p = 0.5 * win[k] / cnt[k] + 0.5 * cnt[k] / tries[k]
        e = p - target(k)
        err += abs(e)
        w = cnt[k] / (cnt[k] + 4)
        adj[k] = round(max(-4.5, min(3.0, adj.get(k, 0) + max(-1, min(1, e * 3 / (1 + 0.3 * it))) * w)), 2)
    save(adj)
    sky = [sum(win[k] for k in range(s * 10 + 1, s * 10 + 11)) / max(1, sum(cnt[k] for k in range(s * 10 + 1, s * 10 + 11))) for s in range(6)]
    print(f"{it+1}: mean error {err / max(1, len(cnt)) * 100:.0f}%, last day {sum(days) / len(days):.0f}, reached 60: {cnt[60]}/{n}, skies " + " ".join(f"{x*100:.0f}%" for x in sky), flush=True)
