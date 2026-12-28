-- Shelters of the enemies: drawings from the roof down to the ground. The left side is the back, the right side looks at the enemy.
-- Letters are those of blocks_db.lua; 1-5 are the places of the crew; tier: how strong the shelter is (from which part of the campaign it is taken).
local M = {}
M.list = {
	-- ---------------------------------------------------------------- tier 1: wood
	{ id = "hut", tier = 1, w = 5, rows = { ".2...", "wwwww", "w...w", "wH.1w" } },
	{ id = "porch", tier = 1, w = 5, rows = { "wwww.", "w1.w2", "wH.ww" } },
	{ id = "steps", tier = 1, w = 5, rows = { ".2...", "www..", "wHw1.", "wwwww" } },
	{ id = "twins", tier = 1, w = 5, rows = { "2...1", "w...w", "wwHww" } },
	{ id = "loft", tier = 1, w = 5, rows = { "wwww.", "w2.w.", "wwwww", "w1.Hw" } },
	{ id = "fence", tier = 1, w = 5, rows = { ".1...", ".w.2w", "wwHww" } },
	-- ---------------------------------------------------------------- tier 2: wood and stone
	{ id = "tower", tier = 2, w = 5, rows = { "..3..", "wwwww", "w.2.w", "wwwww", "s1.Hs", "sssss" } },
	{ id = "bridge", tier = 2, w = 6, rows = { "2....3", "w....w", "wwwwww", "s....s", "sH.1.s" } },
	{ id = "keep", tier = 2, w = 6, rows = { "s....s", "s2.3.s", "wwwwww", "s....s", "sH.1.s" } },
	{ id = "barn", tier = 2, w = 6, rows = { "..ww..", ".wwww.", "wwwwww", "w2..3w", "wwwwww", "s1.H.s" } },
	{ id = "stairs", tier = 2, w = 6, rows = { "3.....", "s.....", "ss2...", "wwww1.", "sH.sss" } },
	{ id = "cave", tier = 2, w = 6, rows = { ".2..3.", "ssssss", "s....s", "sH.1.s", "ssssss" } },
	{ id = "pillbox", tier = 2, w = 6, rows = { "wwww..", "w2.w3.", "ssssss", "sH.1.s" } },
	-- ---------------------------------------------------------------- tier 3: gears come
	{ id = "clinic", tier = 3, w = 6, rows = { "..3...", "wwwwww", "w2.M.w", "ssssss", "s1.H.s", "ssssss" } },
	{ id = "battery", tier = 3, w = 6, rows = { "T....T", "s.2..s", "ssssss", "s....s", "sH.13s" } },
	{ id = "smithy", tier = 3, w = 6, rows = { ".3....", "wwww..", "wW.w2.", "ssssss", "s1.H.s" } },
	{ id = "chimney", tier = 3, w = 6, rows = { "...T..", "...s..", "2..s.3", "wwwwww", "s1...s", "sHM..s" } },
	{ id = "gallows", tier = 3, w = 7, rows = { "wwwww..", "w..2w..", "w.www.3", "sssssss", "s1..H.s" } },
	{ id = "cellar", tier = 3, w = 7, rows = { "..2..3.", "sssssss", "s.1s..s", "sssssss", "sH.sP.s" } },
	-- ---------------------------------------------------------------- tier 4: steel, a dome
	{ id = "vault", tier = 4, w = 7, rows = { "3.....T", "iiiiiii", "i2...4i", "sssssss", "s1.H..s", "iiiiiii" } },
	{ id = "temple", tier = 4, w = 7, rows = { "...3...", "..sss..", ".sssss.", "sssssss", "s2.s.4s", "sssssss", "s1.H.Ds" } },
	{ id = "spire", tier = 4, w = 7, rows = { "...4...", "..www..", "..w3w..", "sssssss", "s2.M..s", "iiiiiii", "i1.H..i" } },
	{ id = "dock", tier = 4, w = 7, rows = { "T.....T", "s3...4s", "wwwwwww", "i2.D..i", "sssssss", "sH..1.s" } },
	{ id = "spring", tier = 4, w = 7, rows = { "rrrrrrr", "r3.s.4r", "sssssss", "s.W.2.s", "iiiiiii", "s1.H..s" } },
	{ id = "maze", tier = 4, w = 7, rows = { "..4....", "ssss..3", "s.2ssss", "sssss.s", "s1..H.s", "iiiiiii" } },
	-- ---------------------------------------------------------------- tier 5: everything
	{ id = "citadel", tier = 5, w = 8, rows = { "T..4..T.", "iiiiiiii", "i3..D.5i", "ssssssss", "s2.sM.1s", "iiiiiiii", "iH.....i", "iiiiiiii" } },
	{ id = "bastion", tier = 5, w = 8, rows = { "5......4", "rrr..rrr", "iiiiiiii", "s3.Gs.2s", "ssssssss", "i.D.W.1i", "iiiiiiii", "i.H....i" } },
	{ id = "palace", tier = 5, w = 8, rows = { "...4....", "..iiii..", ".ii3.ii.", "iiiiiiii", "s2.M.D5s", "ssssssss", "i1..H..i", "iiiiiiii" } },
	{ id = "foundry", tier = 5, w = 8, rows = { "T..TT..T", "s4.ss.5s", "iiiiiiii", "i2.WP.3i", "ssssssss", "i1.H.B.i", "iiiiiiii" } },
	{ id = "zigzag", tier = 5, w = 8, rows = { "4.......", "iiii..5.", "i3.iiiii", "iiii.2.i", "s.Dsssss", "ssssM..s", "iH..s.1i", "iiiiiiii" } },
	-- ---------------------------------------------------------------- the bosses of the six skies
	{ id = "boss1", boss = 1, w = 6, rows = { "..1...", "wwwwww", "w2..3w", "ssssss", "sH...s" } },
	{ id = "boss2", boss = 2, w = 7, rows = { "T..1..T", "sssssss", "s2.s.3s", "sssssss", "s.H.M.s", "sssssss" } },
	{ id = "boss3", boss = 3, w = 7, rows = { "...1...", "..sss..", "sssssss", "i2.D..i", "iiiiiii", "s3.H.4s", "sssssss" } },
	{ id = "boss4", boss = 4, w = 7, rows = { "T..1..T", "iiiiiii", "i2.P.3i", "iiiiiii", "s4.H.Ws", "iiiiiii" } },
	{ id = "boss5", boss = 5, w = 8, rows = { "3......4", "rr.1..rr", "iiiiiiii", "iD.T..2i", "ssssssss", "i.H.M..i", "iiiiiiii" } },
	{ id = "boss6", boss = 6, w = 8, rows = { "T......T", "iiiiiiii", "i3.i1.4i", "iiiiiiii", "i2.D.G5i", "iiiiiiii", "iBH..M.i", "iiiiiiii" } },
}
M.by_id, M.tiers = {}, {}
for _, l in ipairs(M.list) do
	M.by_id[l.id] = l
	if l.tier then M.tiers[l.tier] = M.tiers[l.tier] or {} table.insert(M.tiers[l.tier], l) end
end

--- A drawing -> rows of blocks without digits and the places of the crew { { c, r }, ... }.
function M.read(l)
	local rows, spots, n = {}, {}, #l.rows
	for i, line in ipairs(l.rows) do
		for c = 1, l.w do local d = tonumber(line:sub(c, c)) if d then spots[d] = { c, n - i + 1 } end end
		rows[i] = line:gsub("%d", ".")
	end
	return rows, spots
end
return M
