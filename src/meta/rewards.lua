-- Gives things: { "gold", 100 }, { "gems", 5 }, { "chest", 2 }, { "hero", "bear" }, { "wild", rarity, n }, { "cards", hero, n }, { "look", "i_frost" }, { "block", "wood", n }.
-- Chests given as a prize open at once. Every call returns a list of what the player really got, for the window with prizes.
local H = require("src.data.crew_db")
local E = require("src.data.economy_db")
local P = require("src.meta.profile")
local crew = require("src.meta.crew")
local M = {}

local function between(q, arena, k) return math.floor(q[1] + (q[2] - q[1]) * P.dice() + k * (arena - 1) + 0.5) end

--- Whose cards can come out: of the crew; of a legendary beast also before it has joined.
local function pool(rarity, arena, used)
	local l, sum = {}, 0
	for _, h in ipairs(H.list) do
		if h.rarity == rarity and not used[h.key] and (P.data.lv[h.key] or rarity == 4 and h.from <= P.data.map) then
			local w = 1
			local lv = P.data.lv[h.key]
			if not lv then w = 1.6 + 1.2 * math.min(1, crew.cards(h.key) / E.UNLOCK[rarity])
			elseif lv == H.MAX_LEVEL then w = 0.25
			else for _, q in ipairs(P.data.crew) do if q[1] == h.key then w = 1.5 end end end
			l[#l + 1] = { h.key, w }
			sum = sum + w
		end
	end
	return l, sum
end
local function pick(rarity, arena, used)
	local l, sum = pool(rarity, arena, used)
	if #l == 0 then return nil end
	local x = P.dice() * sum
	for _, q in ipairs(l) do x = x - q[2] if x <= 0 then return q[1] end end
	return l[#l][1]
end

--- What a chest may hold, for the card with its contents: gold from..to, cards of the common ones in a stack, chances.
function M.about(n, arena)
	local c = E.CHESTS[n]
	local any = {}
	for r = 1, 4 do local l = pool(r, arena, {}) any[r] = #l > 0 end
	local odds, sum = {}, 0
	for r = 1, 4 do odds[r] = any[r] and c.odds[r] or 0 sum = sum + odds[r] end
	for r = 1, 4 do odds[r] = odds[r] / sum * 100 end
	local up = c.gold_a * (arena - 1)
	return { gold = { c.gold[1] + up, c.gold[2] + up }, gems = c.gems, stacks = c.stacks, cards = math.floor(c.cards + c.cards_a * (arena - 1) + 0.5), odds = odds, sure = c.sure and any[c.sure] and c.sure or c.sure and c.sure > 1 and any[c.sure - 1] and c.sure - 1 or nil }
end

--- Opens a chest: gold, gems, stacks of cards, the best at the end.
function M.chest(n, arena)
	local c = E.CHESTS[n]
	local out, used, stacks = {}, {}, {}
	local about = M.about(n, arena)
	out[1] = { "gold", between(c.gold, arena, c.gold_a) }
	P.data.gold = P.data.gold + out[1][2]
	if c.gems then
		local g = math.floor(c.gems[1] + (c.gems[2] - c.gems[1]) * P.dice() + 0.5)
		out[2] = { "gems", g }
		P.data.gems = P.data.gems + g
	end
	local top = 0
	for i = 1, c.stacks do
		local x, r = P.dice() * 100, 1
		for q = 4, 1, -1 do if x < about.odds[q] then r = q break end x = x - about.odds[q] end
		if i == c.stacks and about.sure and top < about.sure then r = about.sure end
		if i == c.stacks and n >= 3 and top < 4 then
			if about.odds[4] > 0 and P.data.pity >= E.PITY then r = 4 end
		end
		local key = pick(r, arena, used)
		while not key and r > 1 do r = r - 1 key = pick(r, arena, used) end
		if key then
			used[key] = true
			top = math.max(top, r)
			stacks[#stacks + 1] = { key, r, math.max(1, math.floor(about.cards * E.CARD_K[r] * (0.85 + 0.3 * P.dice()) + 0.5)) }
		end
	end
	if n >= 3 and about.odds[4] > 0 then P.data.pity = top == 4 and 0 or P.data.pity + 1 end
	table.sort(stacks, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
	for _, s in ipairs(stacks) do
		local was = crew.cards(s[1])
		local q = crew.give(s[1], s[3])
		out[#out + 1] = { "cards", s[1], s[3], new = q.new, gold = q.gold, was = was }
	end
	P.count("chest")
	return out
end

--- One thing or a list of them. what = { { "gold", 5 }, ... }
function M.give(what, arena)
	local out = {}
	arena = arena or P.sky()
	local d = P.data
	for i = 1, table.maxn and table.maxn(what) or #what do
		local q = what[i]
		if q then
			local k = q[1]
			if k == "gold" then d.gold = d.gold + q[2] out[#out + 1] = { k, q[2] }
			elseif k == "gems" then d.gems = d.gems + q[2] out[#out + 1] = { k, q[2] }
			elseif k == "chest" then out[#out + 1] = { k, q[2], M.chest(q[2], arena) }
			elseif k == "wild" then d.wild[q[2]] = d.wild[q[2]] + q[3] out[#out + 1] = { k, q[2], q[3] }
			elseif k == "cards" then
				local was = crew.cards(q[2])
				local r = crew.give(q[2], q[3])
				out[#out + 1] = { k, q[2], q[3], new = r.new, gold = r.gold, was = was }
			elseif k == "hero" then
				local r = crew.join(q[2])
				out[#out + 1] = r.new and { k, q[2], new = true } or { "cards", q[2], r.cards, gold = r.gold }
			elseif k == "look" then
				P.data.looks = P.data.looks or {} d.looks[q[2]] = true
				out[#out + 1] = { k, q[2] }
			elseif k == "noads" then d.noads = true out[#out + 1] = { k }
			elseif k == "block" then d.own[q[2]] = (d.own[q[2]] or 0) + q[3] out[#out + 1] = { k, q[2], q[3] } end
		end
	end
	return out
end
return M
