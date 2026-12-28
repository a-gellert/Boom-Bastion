-- Plays the whole game with a virtual player: battles, chests, upgrades, shopping. How often it wins, how many days it takes, where it gets stuck.
--   luajit tools/sky/balance.lua [seed=1] [skill=0.45] [battles a day=14] [days=30] [short]
package.path = "./?.lua;" .. package.path
local seed, skill, per_day, days, short = tonumber(arg[1]) or 1, tonumber(arg[2]) or 0.45, tonumber(arg[3]) or 14, tonumber(arg[4]) or 30, arg[5]
local clock = require("src.meta.clock")
local now = 1798000000
clock.source = function() return now end
local P = require("src.meta.profile")
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local levels = require("src.data.levels_db")
local crew, isle, war, pr, shop, rewards = require("src.meta.crew"), require("src.meta.island"), require("src.meta.war"), require("src.meta.progress"), require("src.meta.shop"), require("src.meta.rewards")
local Battle, AI = require("src.sim.battle"), require("src.sim.ai")
local R = require("src.sim.rng")
local rng = R.new(seed * 977)
P.data = P.defaults()
P.data.born, P.data.seed = now + seed * 1711, seed * 7331 + 5

local function run(B, u, a, p, sv, tap)
	B:shoot(u, a, p, sv)
	local n = 0
	while B.phase == "fly" and n < 4000 do
		local q = B.shots[1]
		if tap and q and q.t > 0.12 and (q.team == 1 and q.x >= tap or q.team == 2 and q.x <= tap) then tap = nil B:tap() end
		B:update(1 / 60) n = n + 1
	end
end
local function play(cfg)
	local b = Battle.new(cfg)
	local rings, fallen = 0, 0
	b:begin()
	local shots = 0
	while b.phase == "aim" and shots < 160 do
		shots = shots + 1
		local ai = AI.new(b, b.team == 1 and skill or cfg.skill, rng:int(1, 99999))
		while not ai:think(500) do end
		local u, a, p, sv, tap = ai:choice()
		run(b, b.units[u], a, p, sv, tap)
		for _, e in ipairs(b:drain()) do if e.e == "ring" and e.n then rings = rings + 1 elseif e.e == "gone" and b.units[e.u].team == 2 then fallen = fallen + 1 end end
	end
	local kos, lost = 0, 0
	for _, u in ipairs(b.units) do if not u.alive then if u.team == 2 then kos = kos + 1 else lost = lost + 1 end end end
	local h = b.sides[1].heart
	return b.winner == 1, { kos = kos, blocks = b.stats.blocks, salvo = 1, tricks = 3, fallen = fallen, rings = rings, coins = b.coins[1], rounds = b.round, lost = lost, heart = math.max(0, h.hp) / h.max, how = b.sides[b.winner == 1 and 2 or 1].fallen and "heart" or "crew" }
end

local function strongest()
	local l = {}
	for k in pairs(P.data.lv) do l[#l + 1] = k end
	table.sort(l, function(a, b) local x, y = crew.power(a), crew.power(b) if x ~= y then return x > y end return a < b end)
	return l
end
local shelter = 0
local function dress()
	local s = isle.load()
	s.crew = {}
	isle.mend(s)
	local n = isle.auto(s, 1)
	isle.save(n)
end
local function spend()
	for _ = 1, 60 do
		local did = false
		local l = strongest()
		for i = 1, math.min(#l, isle.places() + 1) do if crew.can(l[i]) then crew.upgrade(l[i]) pr.did("upgrade") did = true break end end
		if not did then
			-- the cheapest of: the crystal, a level of a material, a piece
			local opts = {}
			local c = isle.crystal_price()
			if c then opts[#opts + 1] = { c * 0.4, function() return isle.raise_crystal() end } end
			for _, k in ipairs({ "wood", "stone", "steel" }) do if (P.data.own[k] or 0) >= 6 and isle.block_price(k) then opts[#opts + 1] = { isle.block_price(k), function() return isle.raise(k) end } end end
			local s = isle.load()
			if isle.weight(s) < isle.lift() - 3 then for _, k in ipairs({ "wood", "stone", "steel", "medbay", "turret", "dome", "workshop" }) do if isle.can_buy(k) then opts[#opts + 1] = { isle.piece_price(k) * (B.by_key[k].kind == "gear" and 0.8 or 0.9), function() return isle.buy(k) end } end end end
			table.sort(opts, function(a, b) return a[1] < b[1] end)
			for _, o in ipairs(opts) do if o[2]() then did = true dress() break end end
		end
		if not did then break end
	end
	dress()
end

local tries, wins, log = {}, {}, {}
local first = {} -- the first try of a level
local raids, raid_w = 0, 0
local stuck = 0
local t0 = os.clock()
spend()
for day = 1, days do
	pr.login_take() pr.tasks_turn()
	local n = 0
	while n < per_day do
		n = n + 1
		if n % 5 == 1 then now = now + 4 * 3600 + 5 pr.free_take() end
		local lost = P.data.lost_at == P.data.map + 1 and P.data.bad or 0
		if P.data.map < 60 and (lost < 2 or stuck >= 2) then
			stuck = 0
			local k = P.data.map + 1
			local cfg = war.level(k)
			local won, s = play(cfg)
			tries[k] = (tries[k] or 0) + 1
			if first[k] == nil then first[k] = won log[k] = { day, war.my_level(), levels.strength(k), P.data.gold, s.rounds } end
			local r = war.finish(cfg, won, s)
			if r.prize then rewards.give(r.prize) end
		elseif P.data.map >= E.RAID_FROM then
			stuck = stuck + 1
			local cfg = war.raid(P.data.raid.bad and P.data.raid.bad > 1 and 1 or 2)
			local won, s = play(cfg)
			raids, raid_w = raids + 1, raid_w + (won and 1 or 0)
			local r = war.finish(cfg, won, s)
			if r.prize then rewards.give(r.prize) end
		else stuck = 9 end
		for i = 1, 3 do pr.task_take(false, i) pr.task_take(true, i) end
		pr.day_take()
		for i = 1, #E.WEEK_STEPS do pr.week_take(i) end
		for sky = 1, 6 do for i = 1, 3 do pr.star_take(sky, i, war.sky_stars(sky)) end end
		spend()
	end
	for _, a in ipairs(pr.achievements()) do pr.ach_take(a.id) end
	while P.data.gems >= 160 do shop.buy_chest(2) spend() end
	now = (clock.day() + 1) * 86400 - clock.zone + 3600 * 8
	if day == 1 or day % 5 == 0 or P.data.map >= 60 then
		if not short then print(("  day %2d: level %2d, crystal %d, my %.1f, gold %d, gems %d, cups %d, crew %d, stars %d"):format(day, P.data.map, P.data.crystal, war.my_level(), P.data.gold, P.data.gems, P.data.cups, crew.total(), war.all_stars())) end
	end
	if P.data.map >= 60 then break end
end
if short then
	for k = 1, 60 do if log[k] then print(("L %d %d %d %d %.2f %.2f %d"):format(k, first[k] and 1 or 0, tries[k], log[k][1], log[k][2], log[k][3], log[k][5])) end end
	print(("R %d %d"):format(raids, raid_w))
else
	for k = 1, 60 do if log[k] then io.write(("%d:%s%d(%.1f/%.1f) "):format(k, first[k] and "+" or "-", tries[k], log[k][2], log[k][3])) if k % 10 == 0 then print() end end end
	print(("  raids %d, won %d; %.0f s"):format(raids, raid_w, os.clock() - t0))
end
