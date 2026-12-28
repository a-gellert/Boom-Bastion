-- The shelter of the player: the grid that is saved in the profile, what may stand where, the wizard that builds by itself.
-- rows: from the roof down, column 1 is the back; crew: { { key, column, row }, ... }, row 1 stands on the island.
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local Side = require("src.sim.side")
local lay = require("src.data.layouts_db")
local P = require("src.meta.profile")
local M = {}
local min, max, floor = math.min, math.max, math.floor

function M.plan() return E.CRYSTAL[P.data.crystal] end
function M.width() return M.plan().w end
function M.lift() return M.plan().lift end
function M.places() return M.plan().crew end
function M.heart_k() return 1 + E.HEART_K * (P.data.crystal - 1) end
function M.open(b) return (b.from or 0) <= P.data.map end

--- The shelter in work: { w, g = { ["c,r"] = key }, crew = { ... } }. The island may have grown since the save: new columns come at the back.
function M.load()
	local d = P.data
	local w = M.width()
	local s = { w = w, g = {}, crew = {} }
	local old = 0
	for _, r in ipairs(d.rows) do old = max(old, #r) end
	local add = max(0, w - old)
	local n = #d.rows
	for i, line in ipairs(d.rows) do
		local r = n - i + 1
		for c = 1, #line do
			local k = B.letters[line:sub(c, c)]
			if k and c + add <= w and r <= E.ROWS then s.g[(c + add) .. "," .. r] = k end
		end
	end
	for _, q in ipairs(d.crew) do s.crew[#s.crew + 1] = { q[1], q[2] + add, q[3] } end
	M.mend(s)
	return s
end
function M.at(s, c, r) return s.g[c .. "," .. r] end
function M.put(s, c, r, key) s.g[c .. "," .. r] = key end
function M.copy(s)
	local q = { w = s.w, g = {}, crew = {} }
	for k, v in pairs(s.g) do q.g[k] = v end
	for i, v in ipairs(s.crew) do q.crew[i] = { v[1], v[2], v[3] } end
	return q
end
function M.rows(s)
	local out = {}
	local top = 1
	for r = 1, E.ROWS do for c = 1, s.w do if M.at(s, c, r) then top = r end end end
	for r = top, 1, -1 do
		local t = {}
		for c = 1, s.w do local k = M.at(s, c, r) t[c] = k and B.letter[k] or "." end
		out[#out + 1] = table.concat(t)
	end
	return out
end
function M.save(s)
	P.data.rows = M.rows(s)
	P.data.crew = {}
	for i, q in ipairs(s.crew) do P.data.crew[i] = { q[1], q[2], q[3] } end
end
function M.used(s) local n = {} for _, k in pairs(s.g) do n[k] = (n[k] or 0) + 1 end return n end
function M.left(s, key) return (P.data.own[key] or 0) - (M.used(s)[key] or 0) end
function M.weight(s) local w = 0 for _, k in pairs(s.g) do w = w + B.by_key[k].w end return w end

--- As the battle sees it.
function M.side(s, t, gap) return Side.new(t or 1, { w = s.w, rows = M.rows(s), levels = P.data.bl }, gap or 12) end
--- Loose blocks { ["c,r"] = true }, how many; the part that leans.
function M.wrong(s)
	local side = M.side(s)
	local _, loose, lean = side:check()
	local out = {}
	for _, b in ipairs(loose) do out[b.c .. "," .. b.r] = true end
	return out, #loose, lean and side, lean
end

-- ============================================================ the crew
function M.who(s, c, r) for i, q in ipairs(s.crew) do if q[2] == c and q[3] == r then return i, q[1] end end end
--- May a beast stand in the cell: empty, with a floor.
function M.stand(s, c, r)
	if c < 1 or c > s.w or r < 1 or r > E.ROWS + 1 or M.at(s, c, r) then return false end
	return r == 1 or M.at(s, c, r - 1) ~= nil
end
local function free_place(s)
	-- the highest places in front first, so that everybody sees the enemy
	local best, bv
	for c = 1, s.w do
		for r = 1, E.ROWS + 1 do
			if M.stand(s, c, r) and not M.who(s, c, r) then
				local open = true
				for q = r + 1, E.ROWS do if M.at(s, c, q) then open = false end end
				local v = (open and 6 or 0) + r * 0.5 + c * 0.1
				for _, q in ipairs(s.crew) do if math.abs(q[2] - c) + math.abs(q[3] - r) <= 1 then v = v - 3 end end
				if not bv or v > bv then best, bv = { c, r }, v end
			end
		end
	end
	return best
end
--- Everybody stands somewhere, nobody twice, not more than there are places; empty places are taken by the strongest.
function M.mend(s)
	local old, seen = s.crew, {}
	s.crew = {}
	for _, q in ipairs(old) do
		if P.data.lv[q[1]] and not seen[q[1]] and #s.crew < M.places() then
			seen[q[1]] = true
			local c, r = q[2], q[3]
			local ok = M.stand(s, c, r) and not M.who(s, c, r)
			for d = 1, E.ROWS do
				if ok then break end
				for _, y in ipairs({ r + d, r - d }) do if not ok and M.stand(s, c, y) and not M.who(s, c, y) then r, ok = y, true end end
			end
			if ok then s.crew[#s.crew + 1] = { q[1], c, r }
			else local f = free_place(s) if f then s.crew[#s.crew + 1] = { q[1], f[1], f[2] } end end
		end
	end
	if #s.crew < M.places() then
		local H = require("src.data.crew_db")
		local l = {}
		for k, lv in pairs(P.data.lv) do if not seen[k] then l[#l + 1] = { k, H.power(k, lv) } end end
		table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
		for _, q in ipairs(l) do
			if #s.crew >= M.places() then break end
			local f = free_place(s)
			if f then s.crew[#s.crew + 1] = { q[1], f[1], f[2] } end
		end
	end
end

--- Ready for a battle: the heart is in, nothing hangs or leans, the weight is right. What is wrong goes back to the store. Returns what was changed.
function M.fix(s)
	local what
	local function cut(key) s.g[key] = nil what = "loose" end
	if not next(s.g) or (function() for _, k in pairs(s.g) do if k == "heart" then return false end end return true end)() then
		local best
		for c = floor(s.w / 2), s.w do if not M.at(s, c, 1) then best = c break end end
		for c = 1, s.w do if not best and not M.at(s, c, 1) then best = c end end
		M.put(s, best or 2, 1, "heart")
		what = "heart"
	end
	for _ = 1, 60 do
		local loose, n, side, lean = M.wrong(s)
		if n > 0 then for k in pairs(loose) do if s.g[k] ~= "heart" then cut(k) else local c = tonumber(k:match("^%d+")) s.g[k] = nil for r = 1, E.ROWS do if not M.at(s, c, r) then M.put(s, c, r, "heart") what = "loose" break end end end end
		elseif lean then
			local top, at = 0, nil
			for _, i in ipairs(lean.list) do local c, r = (i - 1) % side.W + 1, floor((i - 1) / side.W) + 1 if r > top and s.g[c .. "," .. r] ~= "heart" then top, at = r, c .. "," .. r end end
			if not at then break end
			cut(at)
		elseif M.weight(s) > M.lift() then
			local at, top
			for k, b in pairs(s.g) do local r = tonumber(k:match(",(%d+)")) if b ~= "heart" and (not top or r > top or r == top and k < at) then at, top = k, r end end
			if not at then break end
			s.g[at] = nil
			what = "weight"
		else break end
	end
	M.mend(s)
	return what
end

--- Takes a beast into the crew: instead of another one, or to a free place.
function M.enlist(key, out)
	local s = M.load()
	for _, q in ipairs(s.crew) do if q[1] == key then return false end end
	local i
	for n, q in ipairs(s.crew) do if q[1] == out then i = n end end
	if i then s.crew[i][1] = key
	elseif #s.crew < M.places() then local f = free_place(s) if f then s.crew[#s.crew + 1] = { key, f[1], f[2] } end
	else return false end
	M.save(s)
	return true
end
--- The strongest go to the places of the others.
function M.strongest()
	local H = require("src.data.crew_db")
	local s = M.load()
	local l, take = {}, {}
	for k, lv in pairs(P.data.lv) do l[#l + 1] = { k, H.power(k, lv) } end
	table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	for i = 1, min(#s.crew, #l) do take[l[i][1]] = true end
	for _, q in ipairs(s.crew) do if take[q[1]] then take[q[1]] = nil q.stay = true end end
	for _, q in ipairs(s.crew) do if not q.stay then for _, z in ipairs(l) do if take[z[1]] then q[1] = z[1] take[z[1]] = nil break end end end end
	M.save(s)
end
function M.in_crew(key) for i, q in ipairs(P.data.crew) do if q[1] == key then return i end end end

-- ============================================================ the wizard
-- letters of a drawing are built of what there is: stone when there is no steel and so on
local SWAP = { steel = { "steel", "stone", "wood" }, stone = { "stone", "steel", "wood" }, wood = { "wood", "stone" }, rubber = { "rubber", "stone", "wood" } }
local function build(l)
	local rows, spots = lay.read(l)
	local s = { w = M.width(), g = {}, crew = {} }
	local add = s.w - l.w
	if add < 0 then return nil end
	local n = #rows
	if n > E.ROWS then return nil end
	local left = {}
	for k, v in pairs(P.data.own) do left[k] = v end
	local lift, value, gone = M.lift(), 0, 0
	for i = n, 1, -1 do
		for c = 1, l.w do
			local key = B.letters[rows[i]:sub(c, c)]
			if key then
				local at = (c + add) .. "," .. (n - i + 1)
				local d = B.by_key[key]
				if key == "heart" then s.g[at] = key
				elseif d.kind == "gear" then
					if (left[key] or 0) > 0 and lift >= d.w then s.g[at] = key left[key] = left[key] - 1 lift = lift - d.w value = value + 60 end
				else
					local got
					for _, k in ipairs(SWAP[key]) do if (left[k] or 0) > 0 and lift >= B.by_key[k].w then got = k break end end
					if got then s.g[at] = got left[got] = left[got] - 1 lift = lift - B.by_key[got].w value = value + B.hp(got, P.data.bl[got] or 1) else gone = gone + 1 end
				end
			end
		end
	end
	for i, q in ipairs(spots) do s.crew[i] = { false, q[1] + add, q[2] } end
	return s, value, gone
end
--- The n-th best shelter from the pieces that there are.
function M.auto(cur, n)
	local l = {}
	for _, q in ipairs(lay.list) do
		if q.tier then
			local s, v, gone = build(q)
			if s then l[#l + 1] = { s = s, v = v - gone * 45, id = q.id } end
		end
	end
	table.sort(l, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.id < b.id end)
	local q = l[(n - 1) % math.min(6, #l) + 1]
	if not q then return cur end
	local s = q.s
	local spots = s.crew
	s.crew = {}
	for i, k in ipairs(cur.crew) do s.crew[i] = { k[1], spots[i] and spots[i][2] or 1, spots[i] and spots[i][3] or 99 } end
	M.fix(s)
	return s
end

-- ============================================================ buying
function M.piece_price(key) local b = B.by_key[key] return E.piece(b, P.data.own[key] or 0) end
function M.can_buy(key) local b = B.by_key[key] return M.open(b) and not (b.max and (P.data.own[key] or 0) >= b.max) and b.price ~= nil end
function M.buy(key)
	if not M.can_buy(key) then return false, "max" end
	if not P.pay("gold", M.piece_price(key)) then return false, "gold" end
	P.data.own[key] = (P.data.own[key] or 0) + 1
	return true
end
function M.block_level(key) return P.data.bl[key] or 1 end
function M.block_price(key) return E.block_price(key, M.block_level(key)) end
function M.raise(key)
	local p = M.block_price(key)
	if not p then return false, "max" end
	if not P.pay("gold", p) then return false, "gold" end
	P.data.bl[key] = M.block_level(key) + 1
	return true
end
function M.crystal_price() local q = E.CRYSTAL[P.data.crystal + 1] return q and q.gold end
function M.raise_crystal()
	local p = M.crystal_price()
	if not p then return false, "max" end
	if not P.pay("gold", p) then return false, "gold" end
	P.data.crystal = P.data.crystal + 1
	P.top("crystal", P.data.crystal)
	return true
end
--- What the shelter adds to the power of the crew.
function M.power(s)
	local v = 0
	for _, k in pairs(s.g) do v = v + B.hp(k, M.block_level(k)) * (B.by_key[k].kind == "gear" and 0.16 or 0.06) end
	return floor(v + 0.5)
end
function M.stats() -- average level of what is built, weighted by the pieces
	local n, sum = 0, 0
	for _, r in ipairs(P.data.rows) do for c = 1, #r do local k = B.letters[r:sub(c, c)] if k and k ~= "heart" then n = n + 1 sum = sum + M.block_level(k) end end end
	return n, n > 0 and sum / n or 1
end
return M
