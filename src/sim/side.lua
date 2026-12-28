-- One flying island in a battle: the grid of the shelter, what holds what, what falls.
-- Column 1 is the back of the shelter, the last column looks at the enemy; row 1 stands on the island. One cell is one unit of the world.
local D = require("src.data.blocks_db")
local M = {}
M.__index = M
local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt

M.FRONT, M.BACK = 1.25, 1.5 -- free ground before and behind the shelter

--- cfg: { w, h, rows = { "text", ... } from the top row down, y = height of the island, levels = { wood = 1, ... }, k = health of everything }
function M.new(t, cfg, gap)
	local W = cfg.w
	local s = setmetatable({ t = t, W = W, H = 14, y = cfg.y or 0, g = {}, levels = cfg.levels or {}, k = cfg.k or 1, flip = t == 2 }, M)
	s.x0 = t == 1 and -(gap / 2 + M.FRONT + W) or gap / 2 + M.FRONT
	s.x1 = s.x0 + W
	s.left = s.x0 - (t == 1 and M.BACK or M.FRONT)
	s.right = s.x1 + (t == 1 and M.FRONT or M.BACK)
	s.shield, s.shield_wait = 0, 0
	local n = #cfg.rows
	for i, line in ipairs(cfg.rows) do
		local r = n - i + 1
		for c = 1, W do
			local k = D.letters[line:sub(c, c)]
			if k then s:put(k, c, r) end
		end
	end
	return s
end

function M:block(key)
	local d = D.by_key[key]
	local hp = floor(D.hp(key, self.levels[key] or self.levels.all or 1) * (d.kind == "heart" and (self.heart_k or 1) or 1) * self.k + 0.5)
	return { key = key, d = d, hp = hp, max = hp, burn = 0, brittle = 0 }
end
function M:put(key, c, r)
	local b = self:block(key)
	b.c, b.r = c, r
	self.g[(r - 1) * self.W + c] = b
	if key == "heart" then self.heart = b end
	return b
end
function M:at(c, r) if c >= 1 and c <= self.W and r >= 1 and r <= self.H then return self.g[(r - 1) * self.W + c] end end
function M:cx(c) return self.flip and self.x1 - c + 0.5 or self.x0 + c - 0.5 end
function M:cy(r) return self.y + r - 0.5 end
function M:col(x) if self.flip then return self.W - floor(x - self.x0) end return floor(x - self.x0) + 1 end
function M:row(y) return floor(y - self.y) + 1 end
--- The block at a point of the world.
function M:hit(x, y)
	if x < self.x0 or x >= self.x1 or y < self.y then return nil end
	return self:at(self:col(x), self:row(y))
end
function M:ground(x) return x > self.left and x < self.right end
function M:take(b) self.g[(b.r - 1) * self.W + b.c] = nil end
function M:back(b) self.g[(b.r - 1) * self.W + b.c] = b end
--- The top of what is under the point: the highest block below the row r, or the ground (0).
function M:below(c, r) for q = r - 1, 1, -1 do if self:at(c, q) then return q end end return 0 end

--- How far every block is from its support; nil: nothing holds it. `test` puts one more block in mind for the builder.
function M:hold()
	local W, H, g = self.W, self.H, self.g
	local cost = {}
	local list = {}
	for c = 1, W do if g[c] then cost[c] = 0 list[#list + 1] = c end end
	local at = 1
	while at <= #list do
		local i = list[at]
		at = at + 1
		local q = cost[i]
		local c = (i - 1) % W + 1
		for n = 1, 4 do
			local j, add
			if n == 1 then j, add = i + W, 0 elseif n == 2 then j, add = c < W and i + 1, 1 elseif n == 3 then j, add = c > 1 and i - 1, 1 else j, add = i - W, 1 end
			local b = j and j >= 1 and j <= W * H and g[j]
			if b and (add == 0 or q + add <= b.d.span) and (not cost[j] or cost[j] > q + add) then
				cost[j] = q + add
				list[#list + 1] = j
			end
		end
	end
	return cost
end

--- Pieces of the shelter joined side by side; only those of `ok(i)`.
function M:pieces(ok)
	local W, H, g = self.W, self.H, self.g
	local seen, out = {}, {}
	for i = 1, W * H do
		if g[i] and not seen[i] and ok(i) then
			local list, at = { i }, 1
			seen[i] = true
			while at <= #list do
				local q = list[at]
				at = at + 1
				local c = (q - 1) % W + 1
				for n = 1, 4 do
					local j
					if n == 1 then j = q + W elseif n == 2 then j = c < W and q + 1 elseif n == 3 then j = c > 1 and q - 1 else j = q - W end
					if j and j >= 1 and g[j] and not seen[j] and ok(j) then seen[j] = true list[#list + 1] = j end
				end
			end
			out[#out + 1] = list
		end
	end
	return out
end

--- What stands but leans too far over the edge of its support: { list of indexes, column of the edge, -1 to the back or 1 to the front, row } or nil.
function M:leaning()
	local W, g = self.W, self.g
	for r = 0, self.H - 2 do
		local any = false
		for c = 1, W do if g[r * W + c] then any = true end end
		if not any then return nil end
		for _, list in ipairs(self:pieces(function(i) return i > r * W end)) do
			local lo, hi, m, mx = 99, -99, 0, 0
			for _, i in ipairs(list) do
				local c, q = (i - 1) % W + 1, floor((i - 1) / W) + 1
				local w = max(0.5, g[i].d.w)
				m, mx = m + w, mx + w * c
				if q == r + 1 and (r == 0 or g[(r - 1) * W + c]) then lo, hi = min(lo, c), max(hi, c) end
			end
			if hi > 0 then
				mx = mx / m
				if mx < lo - 0.62 then return { list = list, c = lo - 0.5, dir = -1, r = r } end
				if mx > hi + 0.62 then return { list = list, c = hi + 0.5, dir = 1, r = r } end
			end
		end
	end
end

--- Weight and what is wrong, for the builder: weight, number of loose blocks, leaning or nil.
function M:check()
	local cost, w, loose = self:hold(), 0, {}
	for i, b in pairs(self.g) do
		w = w + b.d.w
		if not cost[i] then loose[#loose + 1] = b end
	end
	return w, loose, #loose == 0 and self:leaning() or nil
end

function M:each(fn) for i = 1, self.W * self.H do local b = self.g[i] if b then fn(b) end end end
function M:find(key) local l = {} self:each(function(b) if b.key == key then l[#l + 1] = b end end) return l end

function M:clone()
	local s = setmetatable({}, M)
	for k, v in pairs(self) do s[k] = v end
	s.g = {}
	for i, b in pairs(self.g) do
		local q = { key = b.key, d = b.d, hp = b.hp, max = b.max, burn = b.burn, brittle = b.brittle, c = b.c, r = b.r }
		s.g[i] = q
		if b == self.heart then s.heart = q end
	end
	return s
end
return M
