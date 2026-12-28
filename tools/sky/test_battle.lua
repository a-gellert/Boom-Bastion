-- Rules of the battle, without the engine:   luajit tools/sky/test_battle.lua       SHOTS=1 prints more
package.path = "./?.lua;" .. package.path
local Battle = require("src.sim.battle")
local Side = require("src.sim.side")
local AI = require("src.sim.ai")
local crew = require("src.data.crew_db")
local lay = require("src.data.layouts_db")
local R = require("src.sim.rng")
local bad, n = 0, 0
local function ok(v, name) n = n + 1 if not v then bad = bad + 1 print("FAIL " .. name) end end
local t0 = os.clock()
local loud = os.getenv("SHOTS")

local function side(l, y, k) local rows, spots = lay.read(l) return { w = l.w, rows = rows, y = y or 0, k = k }, spots end
local function team(r, spots, m, level, only)
	local out = {}
	for i = 1, math.min(m, #spots) do out[i] = { key = only or crew.list[r:int(1, #crew.list)].key, level = level or 1, c = spots[i][1], r = spots[i][2] } end
	return out
end
local function battle(r, l1, l2, o)
	o = o or {}
	local a, sa = side(l1, 0) local b, sb = side(l2, o.y or 0)
	local m = o.n or 3
	local t1, t2 = team(r, sa, m, o.level, o.only), nil
	if o.same then t2 = {} for i, h in ipairs(t1) do t2[i] = { key = h.key, level = h.level, c = sb[i][1], r = sb[i][2] } end else t2 = team(r, sb, m, o.level, o.only) end
	return Battle.new({ seed = r:int(1, 1e6), sides = { a, b }, crews = { t1, t2 }, wind = o.wind or 1.5, first = o.first or 1, sky = o.sky, gap = o.gap, rage = o.rage, rage2 = o.rage })
end
local function sound(B) -- no broken numbers, every block is where it thinks it is
	for _, u in ipairs(B.units) do if u.x ~= u.x or u.y ~= u.y or u.hp ~= u.hp then return "number of " .. u.key end if u.alive and u.hp <= 0 then return u.key .. " lives without health" end end
	for t = 1, 2 do local s = B.sides[t] for i, b in pairs(s.g) do if s:at(b.c, b.r) ~= b then return "a lost block " .. b.key end if b.hp <= 0 then return "a dead block " .. b.key end end end
end
local worst = {}
local function run(B, u, a, p, sv, tap)
	local was = B.time
	if not B:shoot(u, a, p, sv) then return false end
	local done = false
	while B.phase == "fly" do
		B:frame()
		if tap and not done and B.shots[1] and B.shots[1].t > tap then done = true B:tap() end
		if B.time - was > 120 then return false end
	end
	return true, B.time - was
end

-- the drawings hold and every place of the crew has something under it
for _, l in ipairs(lay.list) do
	local a, spots = side(l)
	for _, line in ipairs(l.rows) do ok(#line == l.w, l.id .. ": a line of a wrong length") end
	local s = Side.new(1, a, 12)
	local w, loose, lean = s:check()
	ok(#loose == 0, l.id .. ": " .. #loose .. " blocks in the air")
	ok(not lean, l.id .. ": leans")
	ok(s.heart ~= nil, l.id .. ": no heart")
	ok(#spots >= 2 or l.tier == 1, l.id .. ": places " .. #spots)
	for i, q in ipairs(spots) do ok(not s:at(q[1], q[2]) and (q[2] == 1 or s:at(q[1], q[2] - 1)), l.id .. ": place " .. i .. " is in the air") end
	if loud then print(("  %-9s weight %d, height %d, crew %d"):format(l.id, w, #l.rows, #spots)) end
end

-- every beast with every trick: the shot comes to its end, nothing breaks
for _, h in ipairs(crew.list) do
	local r = R.new(h.n * 101)
	local hits, long, tricks = 0, 0, 0
	for g = 1, 10 do
		local l = lay.list[(g * 5 + h.n) % #lay.list + 1]
		local B = battle(r, lay.by_id.keep, l, { only = h.key })
		B:begin()
		for _ = 1, 8 do
			if B.phase ~= "aim" then break end
			local u = B:crew_ready()[1]
			local fine, t = run(B, u, r:range(0.1, 1.2), r:range(0.6, 1), false, r:chance(0.7) and r:range(0.3, 1.4) or nil)
			ok(fine, h.key .. ": the shot has no end")
			long = math.max(long, t or 0)
			for _, e in ipairs(B:drain()) do if e.e == "hurt" or e.e == "crack" then hits = hits + 1 elseif e.e == "trick" then tricks = tricks + 1 end end
			local why = sound(B)
			ok(not why, h.key .. ": " .. tostring(why))
		end
	end
	ok(hits > 0 and tricks > 0, h.key .. ": no harm or no trick")
	ok(long < 16, h.key .. ": the longest shot " .. long)
	if loud then print(("  %-9s hits %4d tricks %3d longest %.1f s"):format(h.key, hits, tricks, long)) end
end

-- whole battles by the computer: they end, a copy plays like the original, the same battle comes out the same
local rounds, storms, hearts, all = 0, 0, 0, 0
for g = 1, 60 do
	local r = R.new(g * 17)
	local l1, l2 = lay.list[g % #lay.list + 1], lay.list[(g * 7) % #lay.list + 1]
	local B = battle(r, l1, l2, { level = g % 8 + 1, first = g % 2 + 1, y = r:range(-2, 2) })
	B:begin()
	local shots = 0
	while B.phase == "aim" and shots < 200 do
		shots = shots + 1
		local ai = AI.new(B, 0.4, g)
		while not ai:think(500) do end
		local u, a, p, sv = ai:choice()
		if g <= 12 and shots % 4 == 1 then
			local c = B:clone()
			run(c, c.units[u], a, p, sv) run(B, B.units[u], a, p, sv)
			local same = true
			for i, q in ipairs(B.units) do if math.abs(q.hp - c.units[i].hp) > 0.01 or math.abs(q.x - c.units[i].x) > 1e-6 then same = false end end
			ok(same, "battle " .. g .. ": a copy plays differently")
		else run(B, B.units[u], a, p, sv) end
		B:drain()
	end
	ok(B.phase == "over", "battle " .. g .. ": no end after " .. shots .. " shots")
	all, rounds = all + 1, rounds + B.round
	if B.round > Battle.STORM then storms = storms + 1 end
	if B.sides[3 - (B.winner or 1)].fallen then hearts = hearts + 1 end
end
print(("  battles %d, rounds %.1f, to the storm %d, won by the heart %d"):format(all, rounds / all, storms, hearts))
ok(storms < all * 0.15, "too many battles come to the storm")

-- both sides are equal: the same shelter and crew, the same skill
local w1, wf, tot, h = 0, 0, 0, { 0, 0 }
for g = 1, 240 do
	local r = R.new(g * 41 + 5)
	local l = lay.list[g % #lay.list + 1]
	local first = r:chance(0.5) and 1 or 2
	local B = battle(r, l, l, { same = true, first = first, level = 3 })
	B:begin()
	while B.phase == "aim" do
		local ai = AI.new(B, 0.35, g)
		while not ai:think() do end
		local t = B.team
		local u, a, p, sv = ai:choice()
		run(B, B.units[u], a, p, sv)
		for _, e in ipairs(B:drain()) do if e.e == "hurt" then h[t] = h[t] + e.v end end
	end
	tot, w1, wf = tot + 1, w1 + (B.winner == 1 and 1 or 0), wf + (B.winner == first and 1 or 0)
end
print(("  sides: the left wins %.0f%%, the first to shoot wins %.0f%%, harm %d and %d"):format(w1 / tot * 100, wf / tot * 100, h[1], h[2]))
ok(math.abs(w1 / tot - 0.5) < 0.11, "one side is stronger")
ok(math.abs(h[1] / h[2] - 1) < 0.15, "one side hits harder")

-- a second chance
for g = 1, 12 do
	local r = R.new(g)
	local B = battle(r, lay.by_id.keep, lay.by_id.vault, {})
	B:begin()
	if g % 2 == 0 then B:smash(B.sides[1], B.sides[1].heart, "test") else for _, u in ipairs(B.units) do if u.team == 1 then B:kill(u, "test") end end end
	B:check_over()
	ok(B.winner == 2, "not over")
	B:revive(1)
	ok(B.phase == "aim" and B:alive(1) >= 2 and B.sides[1].heart.hp > 0 and #B:crew_ready() > 0, "no second chance " .. g)
	local why = sound(B) ok(not why, "after the chance: " .. tostring(why))
end
print(("%d checks, %d failed, %.1f s"):format(n, bad, os.clock() - t0))
os.exit(bad == 0 and 0 or 1)
