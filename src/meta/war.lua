-- Battles: whom the player meets, how strong they are, what is won. Settings for src/game/fight.lua.
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local levels = require("src.data.levels_db")
local lay = require("src.data.layouts_db")
local R = require("src.sim.rng")
local P = require("src.meta.profile")
local isle = require("src.meta.island")
local progress = require("src.meta.progress")
local M = {}
local min, max, floor = math.min, math.max, math.floor
M.NAMES = 40 -- names of the captains: texts name_1..name_40

local function mine()
	local s = isle.load()
	isle.fix(s)
	local l = {}
	for i, q in ipairs(s.crew) do l[i] = { key = q[1], level = P.data.lv[q[1]], c = q[2], r = q[3] } end
	return { w = s.w, rows = isle.rows(s), levels = P.data.bl, y = 0, heart_k = isle.heart_k() }, l
end
--- How strong the player is, as a level like in levels_db.strength.
function M.my_level()
	local d = P.data
	local s = isle.load()
	local n, sum = 0, 0
	for _, q in ipairs(s.crew) do n = n + 1 sum = sum + (d.lv[q[1]] or 1) + ({ 0, 0.3, 0.8, 1.3 })[H.by_key[q[1]].rarity] end
	local crew = n > 0 and sum / n or 1
	local cnt, bl = isle.stats()
	return crew * 0.6 + bl * 0.25 + d.crystal * 0.15 + (n - 3) * 0.35 + min(0, (cnt - 18) * 0.03)
end

local function wide(a, b) return 12 end

function M.level(n)
	local me, crew = mine()
	local q = levels.get(n)
	local help = min(3, P.data.lost_at == n and P.data.bad or 0) * 0.06 -- after defeats on the same level the enemy gets weaker
	for _, h in ipairs(q.crew) do h.k = h.k * (1 - help) h.katk = h.katk * (1 - help) end
	local soft = n <= 3 and ({ 0.42, 0.55, 0.75 })[n] or n <= 6 and 0.9 or 1
	for _, h in ipairs(q.crew) do h.k = h.k * soft h.katk = h.katk * (n <= 6 and 0.8 or 1) end
	return { mode = "map", n = n, place = q.place, boss = q.boss, seed = n * 131 + (P.data.lost_at == n and P.data.bad or 0), sides = { me, { w = q.w, rows = q.rows, levels = q.levels, k = q.k * (1 - help) * (n <= 3 and 0.7 or 1), y = 0.4 + (n % 3) * 0.3 } }, crews = { crew, q.crew }, sky = q.things, wind = q.wind,
		first = 1, skill = q.skill * (1 - help * 2), far = n <= 3 and 1.6 or n <= 6 and 1.1 or 0.85, goals = q.goals, look1 = P.data.look, gap = wide() }
end

--- An island of about this level from everything the player may have seen.
--- used: layouts that are already taken by the neighbours.
local function other(rng, lv, map, tiers, used)
	local pool = {}
	for _, t in ipairs(tiers) do for _, l in ipairs(lay.tiers[t] or {}) do pool[#pool + 1] = l end end
	local l
	for _ = 1, 20 do l = pool[rng:int(1, #pool)] if not used or not used[l.id] then break end end
	if used then used[l.id] = true end
	local rows, spots = lay.read(l)
	local n, k = levels.split(lv)
	local keys, w = {}, {}
	for _, h in ipairs(H.list) do if h.from <= max(4, map + 2) then keys[#keys + 1] = h.key w[#w + 1] = ({ 1, 1, 0.8, 0.5 })[h.rarity] end end
	local crew, seen = {}, {}
	for i, p in ipairs(spots) do
		local key
		for _ = 1, 40 do key = keys[rng:weighted(w)] if not seen[key] then break end end
		seen[key] = true
		crew[i] = { key = key, level = n, c = p[1], r = p[2], k = k, katk = k }
	end
	return { w = l.w, rows = rows, levels = { all = n }, k = k, y = rng:range(0, 1.2) }, crew
end
local function tiers_for(map) return map < 12 and { 1, 2 } or map < 22 and { 2, 3 } or map < 34 and { 3, 4 } or { 4, 5 } end
local function things(rng, n)
	local l = {}
	local kinds = { "x2", "x2", "fire", "giant", "fast" }
	if rng:chance(0.75) then l[1] = { t = "ring", kind = kinds[rng:int(1, #kinds)], x = rng:range(-1, 1), y = rng:range(5.6, 7.2), r = 1.1, move = rng:chance(0.4) and { 0, 1.2 } or nil } end
	if rng:chance(0.45) then l[#l + 1] = { t = "gift", kind = ({ "heal", "coins", "rage", "fix" })[rng:int(1, 4)], x = rng:range(-2, 2), y = rng:range(3.4, 5), r = 0.7 } end
	if n > 12 and rng:chance(0.35) then l[#l + 1] = { t = "rock", x = rng:range(-1.6, 1.6), y = rng:range(3.4, 4.8), r = 0.9, hp = 3 } end
	return l
end

--- The next raid: always the same until it is fought. Three islands to choose from: an easy, an equal and a strong one.
function M.raids()
	local d = P.data
	local out, used, names = {}, {}, {}
	local base = M.my_level() - 0.55 + 0.55 * min(1, d.cups / 1500) - min(3, d.raid.bad or 0) * 0.25
	for i = 1, 3 do
		local rng = R.new(d.born % 9973 + (d.raid.all or 0) * 77 + i * 1009)
		local lv = max(0.4, base + ({ -0.55, 0, 0.55 })[i])
		local side, crew = other(rng, lv, d.map, tiers_for(d.map), used)
		local name
		repeat name = rng:int(1, M.NAMES) until not names[name]
		names[name] = true
		out[i] = { i = i, name = name, side = side, crew = crew, cups = ({ 16, 25, 36 })[i], lose = ({ -16, -14, -10 })[i], place = levels.SKIES[rng:int(1, P.sky())], skill = min(0.75, 0.16 + 0.45 * min(1, d.map / 50) + 0.05 * i), seed = rng:int(1, 99999), wind = rng:range(0, 1 + 2 * min(1, d.map / 40)), things = things(rng, d.map) }
	end
	return out
end
function M.raid(i)
	local q = M.raids()[i]
	local me, crew = mine()
	return { mode = "raid", i = i, name = q.name, cups = q.cups, lose = q.lose, place = q.place, seed = q.seed, sides = { me, q.side }, crews = { crew, q.crew }, sky = q.things, wind = q.wind, first = q.seed % 2 + 1, skill = q.skill, far = 0.72, look1 = P.data.look, gap = 12 }
end

-- ============================================================ the expedition
function M.trip_free() return P.data.trip.day ~= require("src.meta.clock").day() end
function M.trip_start()
	local t = P.data.trip
	t.day = require("src.meta.clock").day()
	t.on, t.n, t.perks, t.pick = true, 0, {}, false
	t.seed = floor(P.dice() * 1e6) + 1
end
local function perk(k) return P.data.trip.perks[k] or 0 end
--- Three gifts to choose from after a victory.
function M.trip_offer()
	local t = P.data.trip
	local rng = R.new(t.seed * 13 + t.n * 7)
	local l = {}
	for _, p in ipairs(E.PERKS) do if perk(p.key) < (p.max or 3) then l[#l + 1] = p.key end end
	rng:shuffle(l)
	return { l[1], l[2], l[3] }
end
function M.trip_pick(k) local t = P.data.trip t.perks[k] = perk(k) + 1 t.pick = false end
function M.trip()
	local t = P.data.trip
	local n = t.n + 1
	local rng = R.new(t.seed + n * 101)
	local me, crew = mine()
	local lv = max(0.4, M.my_level() + ({ -1.5, -1.0, -0.5, 0.0, 0.5, 1.1, 1.9 })[n])
	local side, foes = other(rng, lv, max(P.data.map, 14), tiers_for(max(12, P.data.map)))
	for _, h in ipairs(crew) do h.k, h.katk = 1 + 0.25 * perk("hp"), 1 + 0.20 * perk("atk") end
	me.k = 1 + 0.30 * perk("wall")
	me.heart_k = me.heart_k * (1 + 0.40 * perk("core")) / me.k
	side.k = side.k * 0.85 ^ perk("weak")
	for _, h in ipairs(foes) do h.k = h.k * 0.85 ^ perk("weak") end
	local sky = things(rng, P.data.map)
	for i = 1, perk("sky") do sky[#sky + 1] = { t = "gift", kind = i == 1 and "heal" or "rage", x = -2.4 + i * 1.6, y = 3.2 + i, r = 0.75 } end
	return { mode = "trip", n = n, place = levels.SKIES[(t.seed + n) % 6 + 1], seed = t.seed + n * 17, sides = { me, side }, crews = { crew, foes }, sky = sky, wind = perk("calm") > 0 and 0 or 2.2, first = 1, skill = min(0.75, 0.25 + 0.07 * n), rage = perk("rage") * 50, far = 0.8 * (1 + 0.6 * perk("line")), look1 = P.data.look, gap = 12 }
end

--- Two people at one screen: the same shelter, different beasts of the same strength.
function M.duel(seed)
	local rng = R.new(seed)
	local pool = {}
	for t = 2, 4 do for _, l in ipairs(lay.tiers[t]) do pool[#pool + 1] = l end end
	local l = pool[rng:int(1, #pool)]
	local keys = {}
	for i, h in ipairs(H.list) do keys[i] = h.key end
	rng:shuffle(keys)
	local sides, crews = {}, { {}, {} }
	for t = 1, 2 do
		local rows, spots = lay.read(l)
		sides[t] = { w = l.w, rows = rows, levels = { all = 4 }, y = t == 2 and 0.3 or 0 }
		for i, p in ipairs(spots) do crews[t][i] = { key = keys[(t - 1) * #spots + i], level = 4, c = p[1], r = p[2] } end
	end
	return { mode = "duel", two = true, place = levels.SKIES[rng:int(1, 6)], seed = seed, sides = sides, crews = crews, sky = things(rng, 40), wind = 2, first = rng:int(1, 2), look1 = "i_meadow", gap = 12 }
end

-- =================================================================== the end
--- Which goals are reached: s = { rounds, lost, heart = share of the own heart, how = "heart" | "crew", rings }
function M.goal(g, s)
	if g == "alive" then return s.lost == 0 elseif g == "sink" then return s.how == "heart" elseif g == "crew" then return s.how == "crew" elseif g == "heart" then return s.heart >= 0.6 elseif g == "ring" then return s.rings > 0 end
	local n = tonumber(g:match("^fast(%d+)"))
	return n and s.rounds <= n
end
function M.bits(v) return v % 2 + floor(v / 2) % 2 + floor(v / 4) % 2 end
function M.stars(n) return M.bits(P.data.stars[tostring(n)] or 0) end
function M.sky_stars(sky) local v = 0 for n = sky * 10 - 9, sky * 10 do v = v + M.stars(n) end return v end
function M.all_stars() local v = 0 for sky = 1, 6 do v = v + M.sky_stars(sky) end return v end

--- s: { kos, blocks, salvo, tricks, fallen, rings, coins, rounds, lost, heart, how }. Returns what to show.
function M.finish(cfg, won, s)
	local d = P.data
	local out = { won = won, mode = cfg.mode, gold = 0, stats = s, n = cfg.n }
	if cfg.mode == "duel" then return out end
	d.battles = d.battles + 1
	progress.did("battle")
	for _, q in ipairs({ { "ko", s.kos }, { "blocks", s.blocks }, { "salvo", s.salvo }, { "trick", s.tricks }, { "fallen", s.fallen } }) do progress.did(q[1], q[2] or 0) end
	if won then d.wins = d.wins + 1 progress.did("win") if s.how == "heart" then progress.did("sink") end end
	local gold = E.battle_gold(cfg.mode == "map" and cfg.n or d.map, won)
	local extra = (s.coins or 0) * 3
	if cfg.mode == "map" then
		local n = cfg.n
		local key = tostring(n)
		local was = d.stars[key] or 0
		local first = n > d.map
		if won then
			local bits = 1
			out.goals = { true, M.goal(cfg.goals[1], s) and true or false, M.goal(cfg.goals[2], s) and true or false }
			if out.goals[2] then bits = bits + 2 end
			if out.goals[3] then bits = bits + 4 end
			local new = 0
			for i, b in ipairs({ 1, 2, 4 }) do if floor(bits / b) % 2 == 1 and floor(was / b) % 2 == 0 then new = new + 1 was = was + b end end
			d.stars[key] = was
			out.new_stars, out.had = new, was
			if new > 0 then progress.did("stars", new) end
			if first then
				d.map = n
				gold = gold * E.FIRST
				out.first = true
				out.prize = levels.gives[n]
				P.top("map", n)
			else gold = gold * E.AGAIN + new * 12 end
			P.top("all_stars", M.all_stars())
			d.bad, d.lost_at = 0, 0
		else
			if d.lost_at == n then d.bad = d.bad + 1 else d.lost_at, d.bad = n, 1 end
			if not first then gold = gold * E.AGAIN end
		end
	elseif cfg.mode == "raid" then
		local r = d.raid
		local day = require("src.meta.clock").day()
		if r.day ~= day then r.day, r.n = day, 0 end
		r.all = (r.all or 0) + 1
		progress.did("raid")
		local was = d.cups
		if won then
			d.cups = d.cups + cfg.cups
			r.bad = 0
			r.n = r.n + 1
			if r.n <= E.RAID_CHESTS then out.prize = { { "chest", E.RAID_CYCLE[r.n] } } end
			gold = gold * ({ 0.8, 1, 1.25 })[cfg.i]
		else
			d.cups = max(E.LEAGUES[d.league].at, d.cups + cfg.lose)
			r.bad = (r.bad or 0) + 1
		end
		d.best = max(d.best, d.cups)
		out.cups, out.was = d.cups - was, was
		out.points = progress.week_add(won, s.kos)
		while d.league < #E.LEAGUES and d.best >= E.LEAGUES[d.league + 1].at do
			d.league = d.league + 1
			local q = E.LEAGUES[d.league]
			out.league = d.league
			out.prize = out.prize or {}
			out.prize[#out.prize + 1] = { "gold", q.gold }
			out.prize[#out.prize + 1] = { "gems", q.gems }
			P.top("league", d.league)
		end
	elseif cfg.mode == "trip" then
		local t = d.trip
		if won then
			t.n = cfg.n
			out.prize = { E.TRIP_PRIZES[cfg.n] }
			if cfg.n >= E.TRIP_LEN then t.on = false P.count("trip") out.trip = "done" else t.pick = true out.trip = "next" end
		else t.on = false out.trip = "lost" end
		gold = gold * 0.7 * (1 + 0.5 * perk("gold"))
	end
	out.gold = floor(gold + extra + 0.5)
	d.gold = d.gold + out.gold
	return out
end
--- The gold of the battle once more: for a video.
function M.double(out)
	if out.doubled then return 0 end
	out.doubled = true
	P.data.gold = P.data.gold + out.gold * 2
	return out.gold * 2
end
return M
