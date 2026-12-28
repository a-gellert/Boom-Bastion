-- What the shelter is built of. hp: level 1; w: weight, the lift of the island limits the sum; span: how many cells it holds sideways without a support below.
-- kind: "wall" is only a wall, "gear" does something at the start of the turn or all the time, "heart" keeps the island in the air.
-- price: gold for one more piece, `more`: how much dearer every next one is; from: the campaign level that opens it.
local M = {}
M.list = {
	{ key = "wood", kind = "wall", hp = 70, w = 1, span = 2, burns = true, price = 40, more = 6, from = 0 },
	{ key = "stone", kind = "wall", hp = 150, w = 2, span = 2, price = 90, more = 12, from = 0 },
	{ key = "steel", kind = "wall", hp = 290, w = 3, span = 4, price = 240, more = 30, from = 11 },
	{ key = "rubber", kind = "wall", hp = 120, w = 2, span = 2, bounce = 0.72, price = 200, more = 30, from = 16 },
	{ key = "heart", kind = "heart", hp = 260, w = 0, span = 1, max = 1 },
	{ key = "medbay", kind = "gear", hp = 90, w = 2, span = 1, burns = true, v = 0.10, r = 3.2, price = 500, more = 700, max = 2, from = 6 },
	{ key = "turret", kind = "gear", hp = 120, w = 3, span = 1, v = 30, price = 700, more = 900, max = 2, from = 9 },
	{ key = "workshop", kind = "gear", hp = 100, w = 2, span = 1, burns = true, v = 0.30, n = 2, price = 800, more = 900, max = 2, from = 13 },
	{ key = "dome", kind = "gear", hp = 100, w = 3, span = 1, v = 90, r = 2.6, wait = 3, price = 1200, more = 1500, max = 2, from = 18 },
	{ key = "banner", kind = "gear", hp = 80, w = 1, span = 1, burns = true, v = 0.35, price = 900, more = 1200, max = 1, from = 22 },
	{ key = "powder", kind = "gear", hp = 60, w = 2, span = 1, burns = true, v = 0.15, blast = 95, r = 2.3, price = 1000, more = 1400, max = 2, from = 26 },
	{ key = "magnet", kind = "gear", hp = 160, w = 3, span = 1, v = 9, r = 4.6, price = 1600, more = 2000, max = 1, from = 32 },
}
M.by_key = {}
for i, b in ipairs(M.list) do M.by_key[b.key] = b b.n = i end
M.GROWTH = 1.10 -- one level of a material
M.MAX_LEVEL = 10
function M.hp(key, level) return math.floor(M.by_key[key].hp * M.GROWTH ^ ((level or 1) - 1) + 0.5) end

--- Letters of the drawings in layouts_db.lua and of the saved island.
M.letters = { w = "wood", s = "stone", i = "steel", r = "rubber", H = "heart", M = "medbay", T = "turret", W = "workshop", D = "dome", B = "banner", P = "powder", G = "magnet" }
M.letter = {}
for l, k in pairs(M.letters) do M.letter[k] = l end
return M
