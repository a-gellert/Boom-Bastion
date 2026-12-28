-- The campaign: six skies, ten islands in each, the tenth is a captain. A level is made here from a drawing, a crew and what hangs in the sky.
-- Rhythm of a sky: 1 rest and something new, 2-3 rise, 4 a peak, 5 a rest with a golden chest, 6-8 rise, 9 the hardest, 10 the captain.
local crew = require("src.data.crew_db")
local lay = require("src.data.layouts_db")
local E = require("src.data.economy_db")
local R = require("src.sim.rng")
local M = { N = 60, SKIES = { "meadow", "dunes", "frost", "ember", "glow", "storm" } }

-- layout, crew (the captain or the strongest first), wind, sky things, goals
local X = function(x, y, kind, r, move) return { t = "ring", kind = kind or "x2", x = x, y = y, r = r or 1.15, move = move } end
local G = function(x, y, kind, move) return { t = "gift", kind = kind, x = x, y = y, r = 0.7, move = move } end
local K = function(x, y, r, move) return { t = "rock", x = x, y = y, r = r or 0.9, hp = 3, move = move } end
local V = function(x, w, v) return { t = "vent", x = x, w = w or 2.4, v = v or 22, top = 8 } end
local C = function(x, y, r, move) return { t = "cloud", x = x, y = y, r = r or 1.6, move = move } end
local D = function(x, y, x2, y2) return { t = "gate", x = x, y = y, x2 = x2, y2 = y2 } end
local UP = { 0, 1.3 }
local L = {
	-- 1: the green islands
	{ "fence", "hedgehog", goals = { "alive", "fast5" } },
	{ "porch", "walrus owl", goals = { "alive", "fast5" }, sky = { G(0, 5.2, "coins") } },
	{ "hut", "hedgehog walrus", goals = { "alive", "sink" } },
	{ "twins", "owl mole", goals = { "crew", "fast5" }, sky = { G(0.5, 4.6, "heal") } },
	{ "steps", "mole hedgehog", goals = { "alive", "sink" }, sky = { X(0, 6.4) } },
	{ "loft", "hen walrus", goals = { "alive", "ring" }, sky = { X(-0.5, 5.6) } },
	{ "pillbox", "fox mole owl", goals = { "alive", "fast6" }, sky = { G(0, 5.0, "rage") } },
	{ "bridge", "hen frog walrus", goals = { "heart", "sink" }, wind = 1.0 },
	{ "keep", "bear hedgehog owl", goals = { "alive", "fast6" }, wind = 1.2, sky = { X(0, 6.6), G(1.5, 3.4, "heal") } },
	{ "boss1", "walrus", goals = { "alive", "fast7" }, boss = "walrus" },
	-- 2: the dunes: wind
	{ "tower", "penguin mole frog", goals = { "alive", "fast6" }, wind = 2.0 },
	{ "cave", "fox walrus hen", goals = { "crew", "ring" }, wind = 1.5, sky = { X(0, 6.2, "fire") } },
	{ "stairs", "beaver owl hedgehog", goals = { "alive", "fast6" }, wind = 2.4, sky = { K(0, 4.2) } },
	{ "barn", "bear frog fox", goals = { "heart", "sink" }, wind = 2.0, sky = { X(-1, 6.6), K(1.4, 4.6, 0.8) } },
	{ "clinic", "raccoon hen owl", goals = { "alive", "ring" }, wind = 1.5, sky = { X(0.4, 5.8, "giant"), G(-1.6, 4, "coins") } },
	{ "battery", "penguin walrus mole", goals = { "alive", "fast7" }, wind = 2.4, sky = { G(0, 6.4, "fix", UP) } },
	{ "smithy", "fox beaver hedgehog", goals = { "crew", "heart" }, wind = 2.6, sky = { K(0, 5.6, 1.0, UP) } },
	{ "gallows", "raccoon bear frog", goals = { "alive", "sink" }, wind = 2.0, sky = { X(0, 6.8, "x2", 1.1, UP) } },
	{ "chimney", "penguin owl fox", goals = { "heart", "fast7" }, wind = 3.0, sky = { K(-0.8, 4.4), G(1.6, 6, "rage") } },
	{ "boss2", "fox", goals = { "alive", "fast8" }, wind = 2.0, boss = "fox" },
	-- 3: the frost: updraughts
	{ "cellar", "ram mole hen", goals = { "alive", "fast7" }, wind = 1.5, sky = { V(0) } },
	{ "bridge", "penguin beaver ram", goals = { "crew", "ring" }, wind = 1.5, sky = { X(0, 7.4), V(0, 2.2) } },
	{ "clinic", "bear fox ram", goals = { "alive", "sink" }, wind = 2.2, sky = { V(-1.4, 2), V(2.4, 2) } },
	{ "vault", "raccoon penguin walrus owl", goals = { "heart", "fast8" }, wind = 2.2, sky = { K(0, 5, 1, UP), G(1.8, 6.6, "heal") } },
	{ "spring", "rabbit frog hedgehog", goals = { "alive", "ring" }, wind = 1.5, sky = { X(0.6, 6.0, "fire"), G(-1.4, 4.4, "coins") } },
	{ "temple", "rabbit bear mole penguin", goals = { "crew", "fast8" }, wind = 2.5, sky = { V(0.4, 2.6) } },
	{ "dock", "ram beaver fox owl", goals = { "alive", "sink" }, wind = 2.2, sky = { V(0, 2), X(0, 7.6, "fast") } },
	{ "maze", "rabbit raccoon hen walrus", goals = { "heart", "fast8" }, wind = 2.8, sky = { K(-1, 4.6), K(1.4, 6.2) } },
	{ "vault", "bear rabbit penguin ram", goals = { "alive", "ring" }, wind = 2.4, sky = { X(0, 7, "giant", 1.1, UP), V(1.6, 2) } },
	{ "boss3", "penguin", goals = { "alive", "fast8" }, wind = 2.0, boss = "penguin" },
	-- 4: the embers: gates
	{ "spire", "turtle fox mole ram", goals = { "alive", "fast8" }, wind = 1.5, sky = { D(-2.2, 6.2, 2.4, 3.0) } },
	{ "temple", "turtle raccoon hedgehog bear", goals = { "crew", "sink" }, wind = 2.0, sky = { D(-1.8, 3.6, 2, 7) } },
	{ "dock", "rabbit turtle owl penguin", goals = { "heart", "ring" }, wind = 2.4, sky = { X(0, 6.6, "fire"), G(1.8, 4, "rage") } },
	{ "maze", "ram fox bear turtle", goals = { "alive", "fast8" }, wind = 2.8, sky = { D(-2, 5, 2.2, 7.2), K(0.4, 4) } },
	{ "spring", "bat raccoon walrus frog", goals = { "alive", "ring" }, wind = 1.8, sky = { X(0, 6.4, "x3", 0.95), G(-1.6, 4.2, "coins") } },
	{ "bastion", "bat beaver penguin turtle rabbit", goals = { "crew", "fast9" }, wind = 2.4, sky = { V(0, 2.4) } },
	{ "spire", "turtle ram fox bat", goals = { "heart", "sink" }, wind = 2.8, sky = { K(0, 5.2, 1.1, UP), G(1.8, 7, "fix") } },
	{ "citadel", "rabbit bear raccoon mole bat", goals = { "alive", "fast9" }, wind = 2.6, sky = { D(-2.2, 6.8, 2.2, 3.6) } },
	{ "temple", "bat turtle fox penguin", goals = { "heart", "ring" }, wind = 3.0, sky = { X(0, 7.2, "giant", 1.1, UP), K(1.6, 4.4) } },
	{ "boss4", "turtle", goals = { "alive", "fast9" }, wind = 2.0, boss = "turtle" },
	-- 5: the glow: thick clouds
	{ "vault", "cat walrus hedgehog ram", goals = { "alive", "fast9" }, wind = 1.5, sky = { C(0, 5) } },
	{ "citadel", "cat bat beaver owl raccoon", goals = { "crew", "ring" }, wind = 2.0, sky = { X(0, 7, "x3", 0.95), C(0.4, 3.8, 1.3) } },
	{ "bastion", "rabbit cat penguin mole turtle", goals = { "heart", "sink" }, wind = 2.4, sky = { C(-0.6, 5.4, 1.6, UP), G(2, 4, "heal") } },
	{ "maze", "bear cat fox bat", goals = { "alive", "fast9" }, wind = 3.0, sky = { C(0, 6), K(0, 3.8) } },
	{ "dock", "octopus frog raccoon ram", goals = { "alive", "ring" }, wind = 1.8, sky = { X(0.4, 6.2, "fire"), G(-1.6, 4.6, "coins") } },
	{ "citadel", "octopus turtle rabbit hen bear", goals = { "crew", "fast9" }, wind = 2.6, sky = { D(-2, 5.6, 2.4, 3.2), C(0.4, 7, 1.3) } },
	{ "spire", "octopus cat penguin bat", goals = { "heart", "sink" }, wind = 2.8, sky = { V(0, 2.4), C(0, 7.6, 1.4) } },
	{ "bastion", "cat octopus beaver ram fox", goals = { "alive", "fast9" }, wind = 2.8, sky = { K(-1, 5, 1, UP), K(1.4, 4) } },
	{ "citadel", "octopus rabbit turtle raccoon cat", goals = { "heart", "ring" }, wind = 3.2, sky = { X(0, 7, "giant", 1.05, UP), C(1.2, 4, 1.3) } },
	{ "boss5", "octopus", goals = { "alive", "fast9" }, wind = 2.0, boss = "octopus" },
	-- 6: the storm: everything
	{ "temple", "dragon bat bear owl", goals = { "alive", "fast9" }, wind = 2.4, sky = { V(0, 2.2), G(1.6, 5, "rage") } },
	{ "bastion", "dragon cat turtle raccoon ram", goals = { "crew", "sink" }, wind = 3.0, sky = { D(-2.2, 4, 2.2, 7) } },
	{ "citadel", "octopus dragon penguin rabbit beaver", goals = { "heart", "ring" }, wind = 3.2, sky = { X(0, 6.8, "x3", 0.95, UP) } },
	{ "vault", "dragon bear fox octopus", goals = { "alive", "fast9" }, wind = 3.6, sky = { K(0, 5, 1.1, UP), C(1.6, 6.6, 1.3) } },
	{ "spring", "cat dragon frog walrus", goals = { "alive", "ring" }, wind = 2.0, sky = { X(0.4, 6.2, "fire"), G(-1.4, 4.4, "coins") } },
	{ "citadel", "dragon octopus bat turtle mole", goals = { "crew", "fast9" }, wind = 3.2, sky = { D(-2, 7, 2, 3.4), V(0, 1.8) } },
	{ "bastion", "octopus cat rabbit bear raccoon", goals = { "heart", "sink" }, wind = 3.4, sky = { C(0, 5, 1.7), G(1.8, 7, "fix") } },
	{ "maze", "dragon ram beaver cat", goals = { "alive", "fast9" }, wind = 3.6, sky = { K(-1.2, 4.4), K(1.2, 6.4, 0.9, UP) } },
	{ "citadel", "dragon cat octopus bat turtle", goals = { "alive", "ring" }, wind = 3.6, sky = { X(0, 7.2, "giant", 1.05, UP), V(1.8, 2) } },
	{ "boss6", "dragon", goals = { "alive", "fast9" }, wind = 2.4, boss = "dragon" },
}
M.raw = L

--- How strong an enemy is there, as a level of the crew and of the blocks (with a fraction). ADJ is made by tools/sky/tune.py.
local ADJ = require("src.data.gen.ladder")
function M.strength(n) return math.max(0, 0.5 + 6.0 * ((n - 1) / 59) ^ 0.7 + (ADJ[n] or 0)) end
--- How well it aims: 0..1
function M.skill(n) return math.min(0.58, 0.02 + 0.54 * ((n - 1) / 59) ^ 0.85 + (n % 10 == 0 and 0.04 or 0)) end

--- Fraction of a level -> level and a factor for the health and the harm.
function M.split(l) local n = math.max(1, math.floor(l)) return n, 1.10 ^ (l - n) end
--- The level that is written on the enemies: it only grows along the map. What is left up to strength() is a hidden factor:
--- a late fortress is hard by itself, its crew is weaker than the number says.
function M.shown(n) return math.floor(1 + 7 * ((n - 1) / 59) ^ 0.7 + (n % 10 == 0 and 0.6 or 0)) end

local BOSS = { hp = 3.0, atk = 1.15, size = 1.5 }
local HELP = { "hedgehog owl", "mole hen frog", "bear raccoon ram", "rabbit fox bat", "cat turtle penguin", "octopus cat ram bat" }
function M.get(n)
	local q = L[n]
	local l = lay.by_id[q[1]]
	local rows, spots = lay.read(l)
	local lv = M.shown(n)
	local k = 1.10 ^ (M.strength(n) - lv)
	local keys = {}
	for w in q[2]:gmatch("%a+") do keys[#keys + 1] = w end
	if q.boss then for w in HELP[n / 10]:gmatch("%a+") do keys[#keys + 1] = w end end
	local list = {}
	for i, key in ipairs(keys) do
		if spots[i] then
			local h = { key = key, level = lv, c = spots[i][1], r = spots[i][2], k = k, katk = k }
			if q.boss and i == 1 then h.k, h.katk, h.size, h.boss = k * (BOSS.hp - (n == 10 and 0.8 or 0)), k * BOSS.atk, BOSS.size, true end
			list[#list + 1] = h
		end
	end
	return { n = n, sky = math.ceil(n / 10), place = M.SKIES[math.ceil(n / 10)], layout = l.id, w = l.w, rows = rows, crew = list, levels = { all = lv }, k = k, wind = q.wind or 0, things = q.sky or {}, goals = q.goals, boss = q.boss, skill = M.skill(n) }
end

--- What the first victory brings: beasts and materials that open there, chests.
M.gives = {}
for n = 1, M.N do
	local t = {}
	for _, h in ipairs(crew.list) do if h.from == n and h.rarity < 4 then t[#t + 1] = { "hero", h.key } end end
	for _, b in ipairs(require("src.data.blocks_db").list) do if b.from == n then t[#t + 1] = { "block", b.key, b.kind == "wall" and 4 or 1 } end end
	if n % 10 == 0 then t[#t + 1] = { "chest", 4 } if n < 60 then t[#t + 1] = { "look", "i_" .. M.SKIES[n / 10 + 1] } end
	elseif n % 5 == 0 then t[#t + 1] = { "chest", 3 }
	elseif #t == 0 and n > 1 then t[#t + 1] = { "chest", n % 2 == 0 and 2 or 1 } end
	M.gives[n] = t
end
return M
