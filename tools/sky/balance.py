# Plays the game with several virtual players at once and puts their results together.
#   python tools/sky/balance.py [players=9] [skill=0.45] [battles a day=14] [days=22]
import subprocess, sys, os
from collections import defaultdict
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
lj = os.path.join(root, "..", "_tools", "luajit", "luajit-64.exe")
a = sys.argv[1:] + [None] * 4
n, skill, per, days = int(a[0] or 9), a[1] or "0.45", a[2] or "14", a[3] or "22"
runs = [subprocess.Popen([lj, "tools/sky/balance.lua", str(i + 1), skill, per, days, "short"], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(n)]
win, tries, day, mine, rounds, foe, raids = defaultdict(list), defaultdict(list), defaultdict(list), defaultdict(list), defaultdict(list), {}, [0, 0]
for r in runs:
    for line in r.communicate()[0].splitlines():
        q = line.split()
        if q and q[0] == "L":
            k = int(q[1])
            win[k].append(int(q[2])); tries[k].append(int(q[3])); day[k].append(int(q[4])); mine[k].append(float(q[5])); foe[k] = float(q[6]); rounds[k].append(int(q[7]))
        elif q and q[0] == "R": raids[0] += int(q[1]); raids[1] += int(q[2])
        elif line.strip(): print(line)
m = lambda l: sum(l) / len(l)
for k in sorted(win):
    print(f"{k:2d}: first try {m(win[k])*100:3.0f}%  tries {m(tries[k]):4.1f} max {max(tries[k]):2d}  day {m(day[k]):4.1f}  me {m(mine[k]):.1f} foe {foe[k]:.1f}  rounds {m(rounds[k]):.1f}  players {len(win[k])}")
for s in range(6):
    l = [x for k in win if (k - 1) // 10 == s for x in win[k]]
    t = [x for k in tries if (k - 1) // 10 == s for x in tries[k]]
    if l: print(f"sky {s+1}: first try {m(l)*100:.0f}%, tries {m(t):.1f}")
print(f"raids {raids[0]}, won {raids[1] / max(1, raids[0]) * 100:.0f}%")
