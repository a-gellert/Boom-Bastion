-- The shop: cards of the day for gold, gold and chests for gems. Purchases for money: src/platform/iap.lua gives, this decides what.
local H = require("src.data.crew_db")
local E = require("src.data.economy_db")
local R = require("src.sim.rng")
local P = require("src.meta.profile")
local clock = require("src.meta.clock")
local crew = require("src.meta.crew")
local rewards = require("src.meta.rewards")
local M = {}

local function turn()
	local s = P.data.shop
	if s.day ~= clock.day() then s.day, s.got, s.card = clock.day(), {}, 0 end
	return s
end

--- Four offers of the day: { key, n, price, sold }. The first is free, once more for a video.
function M.offers()
	local s = turn()
	local rng = R.new(P.data.born % 7919 + s.day * 977)
	local out, used = {}, {}
	local rar = { 1, 1, rng:chance(0.75) and 2 or 3, rng:chance(0.7) and 3 or 4 }
	for i = 1, 4 do
		local l = {}
		local r = rar[i]
		while #l == 0 and r > 0 do
			for _, h in ipairs(H.list) do if h.rarity == r and not used[h.key] and (P.data.lv[h.key] or r == 4 and h.from <= P.data.map) then l[#l + 1] = h end end
			if #l == 0 then r = r - 1 end
		end
		local h = l[1] and rng:pick(l)
		if h then
			used[h.key] = true
			local n = i == 1 and 3 or E.OFFER_N[h.rarity]
			out[i] = { key = h.key, n = n, price = i > 1 and math.floor(n * E.CARD_GOLD[h.rarity] * E.OFFER_K[h.rarity] / 10 + 0.5) * 10 or 0, sold = s.got[tostring(i)] or false, free = i == 1 }
		end
	end
	out[1].sold = s.card >= 2
	out[1].video = s.card == 1
	return out
end
function M.free_card() return turn().card == 0 end
function M.buy_offer(i)
	local q = M.offers()[i]
	if not q or q.sold then return nil end
	if i == 1 then P.data.shop.card = P.data.shop.card + 1
	else
		if not P.pay("gold", q.price) then return nil, "gold" end
		P.data.shop.got[tostring(i)] = true
	end
	return rewards.give({ { "cards", q.key, q.n } })
end
function M.buy_gold(i)
	local q = E.GEM_GOLD[i]
	if not P.pay("gems", q[1]) then return nil, "gems" end
	return rewards.give({ { "gold", q[2] } })
end
function M.buy_chest(i)
	local q = E.GEM_CHEST[i]
	if not P.pay("gems", q[2]) then return nil, "gems" end
	return rewards.give({ { "chest", q[1] } })
end
-- ============================================================ for real money
--- Should the product be offered now?
function M.offered(id)
	local d = P.data
	local q = E.iap_by[id]
	if q.once and d.bought[id] then return false end
	if id == "noads" then return not d.noads end
	if id == "starter" then return d.battles >= 3 and d.map <= q.till end
	return true
end
--- Paid: gives the things and saves. `q`: the product. Things bought for good are given once.
function M.deliver(q)
	local d = P.data
	if q.once and d.bought[q.id] then
		if q.id == "noads" then d.noads = true end
		return nil
	end
	local out = rewards.give(q.items)
	if q.once then d.bought[q.id] = true end
	d.payer = true
	P.save()
	return out
end
return M
