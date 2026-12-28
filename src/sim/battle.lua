-- A battle of two flying islands, without the engine: src/game/fight.lua shows it, tools/sky/test_battle.lua plays it in LuaJIT.
--   local B = Battle.new({ seed = 7, gap = 12, sides = { side, side }, crews = { { { key = "walrus", level = 1, c = 6, r = 1 }, ... }, { ... } }, sky = {}, wind = 2, first = 1 })
--   B:begin()  B:shoot(u, angle, power 0..1, salvo)  B:tap(x, y)  B:update(dt)  B:drain() -> what has happened
-- An island falls when its heart is broken; a side without a crew has lost too.
local Side = require("src.sim.side")
local Shots = require("src.sim.shots")
local R = require("src.sim.rng")
local crew = require("src.data.crew_db")
local M = {}
M.__index = M
local sqrt, abs, max, min, floor, cos, sin, exp, pi, huge = math.sqrt, math.abs, math.max, math.min, math.floor, math.cos, math.sin, math.exp, math.pi, math.huge

local DT = 1 / 120
local G = 15              -- gravity
local SPEED = 23.5        -- a full shot
local STORM = 11          -- from this round on the sky breaks both hearts: no endless battles
local QUIET = 0.30        -- so long nothing moves before the next thing happens
local LONG = 14           -- seconds: after that everything that still moves is put down
M.DT, M.G, M.SPEED, M.STORM, M.UR = DT, G, SPEED, STORM, 0.40

-- ================================================================== SET UP
function M.new(cfg)
	local gap = cfg.gap or 12
	local self = setmetatable({ cfg = cfg, gap = gap, rng = R.new(cfg.seed or 1), ev = {}, time = 0, clock = 0, phase = "new", team = cfg.first or 1, first = cfg.first or 1, turn = 0, round = 1,
		sides = {}, units = {}, shots = {}, falls = {}, loose = {}, stuck = {}, q = {}, rage = { cfg.rage or 0, cfg.rage2 or 0 }, dmg = { 0, 0 }, wind = 0, coins = { 0, 0 }, sky = {}, still = 0, stats = { best = 0, blocks = 0, falls = 0 } }, M)
	for t = 1, 2 do
		local c = cfg.sides[t]
		local s = Side.new(t, c, gap)
		if c.heart_k and s.heart then s.heart.max = floor(s.heart.max * c.heart_k + 0.5) s.heart.hp = s.heart.max end
		self.sides[t] = s
		for i, h in ipairs(cfg.crews[t]) do self:add_unit(t, h, i) end
	end
	for i, o in ipairs(cfg.sky or {}) do
		local q = {}
		for k, v in pairs(o) do q[k] = v end
		q.n, q.x0, q.y0 = i, q.x, q.y
		self.sky[i] = q
	end
	return self
end

--- h: { key, level, c, r } the cell it stands in; k: health (bosses), size, boss
function M:add_unit(t, h, slot)
	local s, d = self.sides[t], crew.by_key[h.key]
	local st = crew.stats(h.key, h.level)
	local lv = h.level or 1
	local u = { n = #self.units + 1, team = t, key = h.key, d = d, level = lv, slot = slot, x = s:cx(h.c), y = s.y + h.r - 1, vx = 0, vy = 0, hp = floor(st.hp * (h.k or 1) + 0.5), dmg = floor(st.dmg * (h.katk or 1) + 0.5),
		alive = true, rest = 0, ice = 0, burn = 0, burn_d = 0, r = M.UR * (h.size or 1), size = h.size or 1, boss = h.boss, skin = h.skin, fly = false, armor = d.armor or 0, twice = lv >= 8 and 1 or 0 }
	u.max = u.hp
	self.units[u.n] = u
	return u
end

--- Thousands of copies are made while the computer thinks.
function M:clone()
	local c = setmetatable({}, M)
	for k, v in pairs(self) do c[k] = v end
	c.quiet, c.ev, c.q, c.shots, c.falls, c.loose = true, {}, {}, {}, {}, {}
	c.rng = R.at(self.rng.s)
	c.sides = { self.sides[1]:clone(), self.sides[2]:clone() }
	c.units, c.stuck, c.sky = {}, {}, {}
	for i, u in ipairs(self.units) do local v = {} for k, w in pairs(u) do v[k] = w end c.units[i] = v end
	for i, o in ipairs(self.stuck) do local v = {} for k, w in pairs(o) do v[k] = w end v.u = c.units[o.u.n] v.b = nil c.stuck[i] = v end
	for i, o in ipairs(self.sky) do local v = {} for k, w in pairs(o) do v[k] = w end c.sky[i] = v end
	c.rage, c.dmg, c.coins, c.stats = { self.rage[1], self.rage[2] }, { self.dmg[1], self.dmg[2] }, { self.coins[1], self.coins[2] }, { best = 0, blocks = 0, falls = 0 }
	return c
end

-- ================================================================= HELPERS
function M:emit(e) if not self.quiet then e.at = self.time self.ev[#self.ev + 1] = e end end
function M:drain() local e = self.ev self.ev = {} return e end
--- fn(B, a, b, c) in t seconds; the turn is not over before that.
function M:after(t, fn, a, b, c) self.q[#self.q + 1] = { t = self.time + t, fn = fn, a = a, b = b, c = c } end
function M:alive(t) local n = 0 for _, u in ipairs(self.units) do if u.alive and u.team == t then n = n + 1 end end return n end
function M:foe(t) return self.sides[3 - t] end
--- Who may shoot now: not frozen; the tired ones only when there is nobody else.
function M:ready(u)
	if not u or not u.alive or u.team ~= self.team or u.ice > 0 then return false end
	if u.rest <= 0 or u.twice > 0 then return true end
	for _, v in ipairs(self.units) do if v.alive and v.team == u.team and v ~= u and v.ice <= 0 and v.rest <= 0 then return false end end
	return true
end
function M:crew_ready() local l = {} for _, u in ipairs(self.units) do if self:ready(u) then l[#l + 1] = u end end return l end
function M:side_at(x) return x < 0 and self.sides[1] or self.sides[2] end
function M:power(t) local n = #self.sides[t]:find("powder") return 1 + n * 0.15 end
function M:add_rage(t, v)
	local was = self.rage[t]
	if #self.sides[t]:find("banner") > 0 then v = v * 1.35 end
	self.rage[t] = min(100, was + v)
	if was < 100 and self.rage[t] >= 100 then self:emit({ e = "rage", team = t }) end
end

-- ============================================================ HARM AND CURE
function M:hurt(u, v, kind, src, nx, ny)
	if not u.alive then return 0 end
	v = floor(v * (1 - (kind ~= "fall" and u.armor or 0)) + 0.5)
	if v <= 0 then return 0 end
	u.hp = u.hp - v
	self:emit({ e = "hurt", u = u.n, v = v, k = kind, src = src and src.n, x = u.x, y = u.y })
	self.dmg[3 - u.team] = self.dmg[3 - u.team] + v
	self:add_rage(u.team, v / u.max * 22)
	if src and src.team ~= u.team then self:add_rage(src.team, v / u.max * 16) end
	if src and src.d.drain and src.alive and src.team ~= u.team then
		local low
		for _, w in ipairs(self.units) do if w.alive and w.team == src.team and (not low or w.hp / w.max < low.hp / low.max) then low = w end end
		if low then self:heal(low, v * src.d.drain, "drain") end
	end
	if u.hp <= 0 then self:kill(u, kind, src) end
	return v
end
function M:kill(u, kind, src)
	if not u.alive then return end
	u.alive, u.hp = false, 0
	self:emit({ e = "ko", u = u.n, k = kind, src = src and src.n, x = u.x, y = u.y, last = self:alive(u.team) == 0 })
	self:add_rage(3 - u.team, 12)
end
function M:heal(u, v, kind)
	if not u.alive then return end
	v = min(u.max - u.hp, floor(v + 0.5))
	if v <= 0 then return end
	u.hp = u.hp + v
	self:emit({ e = "heal", u = u.n, v = v, k = kind, x = u.x, y = u.y })
end

--- The block loses health; the broken one is gone at once, what it held falls when the dust settles.
function M:harm(s, b, v, kind, src)
	if b.hp <= 0 then return 0 end
	if b.brittle > 0 then v = v * 1.5 end
	if kind == "fire" and not b.d.burns then return 0 end
	v = floor(v + 0.5)
	if v <= 0 then return 0 end
	b.hp = b.hp - v
	self:emit({ e = "crack", t = s.t, c = b.c, r = b.r, key = b.key, v = v, hp = b.hp, max = b.max, k = kind, x = s:cx(b.c), y = s:cy(b.r) })
	if b.d.kind == "heart" and src and src.team ~= s.t then self:add_rage(s.t, v / b.max * 30) end
	if b.hp <= 0 then self:smash(s, b, kind) end
	return v
end
function M:smash(s, b, kind)
	if s:at(b.c, b.r) == b then s:take(b) end
	b.hp = 0
	self.dirty = true
	if s.t ~= self.team then self.stats.blocks = self.stats.blocks + 1 end
	self:emit({ e = "smash", t = s.t, c = b.c, r = b.r, key = b.key, k = kind, x = s:cx(b.c), y = s:cy(b.r) })
	if b.key == "powder" then
		local x, y = s:cx(b.c), s:cy(b.r)
		self:after(0.12, function(B) B:blast(x, y, b.d.r, b.d.blast * s.k, { kind = "powder", knock = 9, fire = 2 }) end)
	elseif b.d.kind == "heart" then
		s.fallen = true
		self:emit({ e = "heart", t = s.t, x = s:cx(b.c), y = s:cy(b.r) })
	elseif b.key == "dome" then s.shield = 0 end
end

local function walls_between(s, x1, y1, x2, y2, own)
	local dx, dy = x2 - x1, y2 - y1
	local d = sqrt(dx * dx + dy * dy)
	local n = floor(d / 0.34)
	local count, last = 0, nil
	for i = 1, n - 1 do
		local b = s:hit(x1 + dx * i / n, y1 + dy * i / n)
		if b and b ~= last and b ~= own then
			count = count + (b.key == "steel" and 1.7 or b.key == "stone" and 1.25 or 1)
			last = b
		end
	end
	return count
end

--- An explosion: walls in between keep a part of it off. o: { kind, unit, wall, knock, src, fire, ice, brittle, crew = only the crew, hit = the block that was struck }
function M:blast(x, y, r, dmg, o)
	o = o or {}
	local src = o.src
	self:emit({ e = "boom", x = x, y = y, r = r, k = o.kind or "bomb", big = dmg > 110 })
	for t = 1, 2 do
		local s = self.sides[t]
		if x > s.x0 - r - 1 and x < s.x1 + r + 1 and not o.crew then
			local mine = src and src.team == t and 0.5 or 1
			local ca, cb = s:col(x - r - 0.5), s:col(x + r + 0.5)
			if ca > cb then ca, cb = cb, ca end
			local list = {}
			for q = max(1, s:row(y - r - 0.5)), min(s.H, s:row(y + r + 0.5)) do
				for c = max(1, ca), min(s.W, cb) do
					local b = s:at(c, q)
					if b then
						local bx, by = s:cx(c), s:cy(q)
						local nx, ny = max(bx - 0.5, min(x, bx + 0.5)), max(by - 0.5, min(y, by + 0.5))
						local d = sqrt((x - nx) ^ 2 + (y - ny) ^ 2)
						if d < r then
							local f = 0.35 + 0.65 * (1 - d / r)
							if b ~= o.hit then f = f * 0.52 ^ walls_between(s, x, y, bx, by, b) end
							list[#list + 1] = { b, f }
						end
					end
				end
			end
			for _, q in ipairs(list) do
				local b, f = q[1], q[2]
				if b.hp > 0 then
					if o.brittle and f > 0.3 then b.brittle = 2 end
					self:harm(s, b, dmg * (o.wall or 1) * f * mine, o.kind, src)
					if o.fire and b.hp > 0 and b.d.burns and f > 0.35 and b.burn < o.fire then
						b.burn = o.fire
						self:emit({ e = "fire", t = t, c = b.c, r = b.r, x = s:cx(b.c), y = s:cy(b.r) })
					end
				end
			end
		end
	end
	for _, u in ipairs(self.units) do
		if u.alive then
			local ux, uy = u.x, u.y + 0.45
			local dx, dy = ux - x, uy - y
			local d = sqrt(dx * dx + dy * dy)
			local reach = r + u.r * 0.6
			if d < reach then
				local s = self.sides[u.team]
				local f = (0.40 + 0.60 * (1 - d / reach)) * 0.55 ^ walls_between(s, x, y, ux, uy, nil)
				if src and src.team == u.team then f = f * 0.5 end
				if o.direct == u then f = max(f, 1) end
				self:hurt(u, dmg * (o.unit or 1) * f, o.kind or "bomb", src)
				if u.alive then
					if o.ice and f > 0.3 and u.ice < o.ice then u.ice = o.ice self:emit({ e = "ice", u = u.n, x = u.x, y = u.y }) end
					if o.fire and f > 0.3 then u.burn, u.burn_d = max(u.burn, 2), max(u.burn_d, dmg * 0.16) self:emit({ e = "alight", u = u.n, x = u.x, y = u.y }) end
				end
				local k = (o.knock or 5) * f / (u.boss and 2.4 or 1) / (1 + u.armor)
				if abs(k) > 1.2 then
					local q = d > 0.05 and 1 / d or 0
					self:throw(u, dx * q * k, abs(k) * 0.55 + max(0, dy * q * k) * 0.6)
				end
			end
		end
	end
	for _, p in ipairs(self.loose) do
		local dx, dy = p.x - x, p.y - y
		local d = sqrt(dx * dx + dy * dy) + 0.05
		if d < r + 0.5 then local k = (o.knock or 5) * 0.8 / d p.vx, p.vy = p.vx + dx * k, p.vy + dy * k + 2 end
	end
	self.dirty = true
end

function M:throw(u, vx, vy)
	u.vx, u.vy = u.vx + vx, max(u.vy, 0) + vy
	if not u.fly then u.fly, u.fy = true, u.y self:emit({ e = "fly", u = u.n }) end
	u.fy = max(u.fy, u.y)
end

-- ================================================================= FALLING
-- a piece that has lost its support goes straight down and stands on what is below, if both hold out
function M:drop(s, list)
	local f = { s = s, dy = 0, v = 0, blocks = {} }
	for _, i in ipairs(list) do local b = s.g[i] s.g[i] = nil f.blocks[#f.blocks + 1] = b b.fall = f end
	self.falls[#self.falls + 1] = f
	self:emit({ e = "drop", t = s.t, n = #f.blocks })
	self.stats.falls = self.stats.falls + #f.blocks
end
-- a piece that leans over the edge turns about it and comes apart
function M:topple(s, q)
	local dir = s.flip and -q.dir or q.dir
	local f = { s = s, turn = dir, a = 0, w = 0.25, px = s.flip and s.x1 - q.c or s.x0 + q.c, py = s.y + q.r, blocks = {} }
	for _, i in ipairs(q.list) do
		local b = s.g[i]
		s.g[i] = nil
		b.lx, b.ly = s:cx(b.c) - f.px, s:cy(b.r) - f.py
		b.fall = f
		f.blocks[#f.blocks + 1] = b
	end
	self.falls[#self.falls + 1] = f
	self:emit({ e = "lean", t = s.t, n = #f.blocks, x = f.px, y = f.py })
	self.stats.falls = self.stats.falls + #f.blocks
	for _, u in ipairs(self.units) do
		if u.alive and u.team == s.t and not u.fly then
			for _, b in ipairs(f.blocks) do if abs(s:cx(b.c) - u.x) < 0.6 and abs(s.y + b.r - u.y) < 0.2 then u.on = f u.ox, u.oy = u.x - f.px, u.y - f.py break end end
		end
	end
end

function M:settle()
	local any = false
	for t = 1, 2 do
		local s = self.sides[t]
		if not s.fallen then
			for _ = 1, 6 do
				local cost = s:hold()
				local free = s:pieces(function(i) return not cost[i] end)
				for _, l in ipairs(free) do self:drop(s, l) any = true end
				local q = s:leaning()
				if q then self:topple(s, q) any = true elseif #free == 0 then break end
			end
		end
	end
	for _, u in ipairs(self.units) do
		if u.alive and not u.fly and not u.on and not self:floor_under(u) then u.fly, u.fy = true, u.y self:emit({ e = "fly", u = u.n, slip = true }) any = true end
	end
	return any
end

function M:floor_under(u)
	local s = self.sides[u.team]
	if abs(u.y - s.y) < 0.06 and s:ground(u.x) then return true end
	local r = floor(u.y - s.y + 0.5)
	if r < 1 then return false end
	for _, dx in ipairs({ 0, -0.24, 0.24 }) do if u.x + dx >= s.x0 and u.x + dx < s.x1 and s:at(s:col(u.x + dx), r) then return abs(u.y - s.y - r) < 0.12 end end
	return false
end

--- Something heavy comes down on what is below.
local function crash(B, s, f, land)
	local n = #f.blocks
	local e = f.v * f.v * 0.85 * (0.62 + 0.38 * min(6, n))
	for _, b in ipairs(f.blocks) do b.r = b.r - land b.fall = nil end
	B:emit({ e = "land", t = s.t, v = f.v, n = n, x = s:cx(f.blocks[1].c), y = s.y + f.blocks[1].r })
	local hits = {}
	for _, b in ipairs(f.blocks) do
		-- whoever sits in the cell is squashed and thrown out
		for _, u in ipairs(B.units) do
			if u.alive and u.team == s.t and abs(u.x - s:cx(b.c)) < 0.62 and u.y + 0.8 > s.y + b.r - 1 and u.y < s.y + b.r - 0.1 then
				B:hurt(u, e * 0.55 + 6, "crush")
				if u.alive then
					local side = 0
					for k = 1, s.W do
						if not s:at(b.c + k, max(1, s:row(u.y + 0.1))) then side = 1 break end
						if not s:at(b.c - k, max(1, s:row(u.y + 0.1))) then side = -1 break end
					end
					if side == 0 then side = 1 end
					u.ghost = 0.35
					B:throw(u, (s.flip and -side or side) * 6, 4)
				end
			end
		end
		local q = s:at(b.c, b.r - 1)
		if q then hits[#hits + 1] = { b, q } elseif b.r == 1 then hits[#hits + 1] = { b } end
		s:back(b)
	end
	for _, h in ipairs(hits) do
		if e > 9 then
			if h[2] and h[2].hp > 0 then B:harm(s, h[2], e, "crush") end
			if h[1].hp > 0 then B:harm(s, h[1], e * 0.8, "crush") end
		end
	end
	B.dirty = true
end

--- The turning piece falls apart into single blocks.
function M:shatter(f)
	local s = f.s
	local ca, sa = cos(f.a), sin(f.a)
	for _, b in ipairs(f.blocks) do
		b.fall = nil
		local x, y = f.px + b.lx * ca - b.ly * sa, f.py + b.lx * sa + b.ly * ca
		self:fling(s, b, x, y, (y - f.py) * f.w * f.turn, -(x - f.px) * f.w * f.turn, f.a)
	end
	for _, u in ipairs(self.units) do if u.on == f then u.on = nil self:throw(u, f.turn * 4 * f.w, 1.5) end end
end
function M:fling(s, b, x, y, vx, vy, a)
	self.loose[#self.loose + 1] = { b = b, s = s, x = x, y = y, vx = vx, vy = vy, a = a or 0, w = self.rng:range(-4, 4), hits = 0, t = 0 }
	self:emit({ e = "loose", key = b.key, x = x, y = y })
	if b.d.kind == "heart" then b.loose = true end
end

local function solid(B, x, y) for t = 1, 2 do local s = B.sides[t] if not s.fallen then local b = s:hit(x, y) if b then return b, s end end end end
local function ground(B, x, y) for t = 1, 2 do local s = B.sides[t] if not s.fallen and y <= s.y and y > s.y - 1.2 and s:ground(x) then return s end end end

function M:move_falls(dt)
	for i = #self.falls, 1, -1 do
		local f = self.falls[i]
		local s = f.s
		if f.turn then
			f.w = f.w + dt * (1.4 + 7.5 * sin(min(1.4, abs(f.a))))
			f.a = f.a - f.turn * f.w * dt
			local ca, sa = cos(f.a), sin(f.a)
			local stop = abs(f.a) > 1.05
			for _, b in ipairs(f.blocks) do
				local x, y = f.px + b.lx * ca - b.ly * sa, f.py + b.lx * sa + b.ly * ca
				if abs(f.a) > 0.12 and (solid(self, x + f.turn * 0.36, y - 0.36) or ground(self, x, y - 0.42)) then stop = true end
			end
			for _, u in ipairs(self.units) do
				if u.on == f then u.x, u.y = f.px + u.ox * ca - u.oy * sa, f.py + u.ox * sa + u.oy * ca end
			end
			if stop then table.remove(self.falls, i) self:shatter(f) end
		else
			f.v = f.v + G * dt
			f.dy = f.dy + f.v * dt
			local room = 99
			for _, b in ipairs(f.blocks) do room = min(room, b.r - 1 - s:below(b.c, b.r)) end
			-- another falling piece right below is waited for
			if f.dy >= room then
				table.remove(self.falls, i)
				crash(self, s, f, room)
			end
		end
	end
end

function M:move_loose(dt)
	for i = #self.loose, 1, -1 do
		local p = self.loose[i]
		p.t = p.t + dt
		p.vy = p.vy - G * dt
		p.a = p.a + p.w * dt
		local nx, ny = p.x + p.vx * dt, p.y + p.vy * dt
		local v = sqrt(p.vx * p.vx + p.vy * p.vy)
		local gone = false
		local function touch(b, s)
			local e = v * v * 0.42 * (0.6 + 0.3 * p.b.d.w)
			if v > 3.5 then
				if b then self:harm(s, b, e, "crush") end
				p.b.hp = p.b.hp - e
				p.hits = p.hits + 1
				self:emit({ e = "clack", x = p.x, y = p.y, v = v, key = p.b.key })
			end
			if p.b.hp <= 0 or p.hits > 3 or v < 2 then gone = true end
		end
		local b, s = solid(self, nx + (p.vx > 0 and 0.34 or -0.34), p.y)
		if b then touch(b, s) p.vx = -p.vx * 0.3 p.w = -p.w nx = p.x end
		if not gone then
			b, s = solid(self, nx, ny + (p.vy > 0 and 0.34 or -0.34))
			if b then touch(b, s) p.vy = -p.vy * 0.28 p.vx = p.vx * 0.7 ny = p.y
			else
				local d = p.vy < 0 and ground(self, nx, ny - 0.34)
				if d then touch(nil, d) p.vy = -p.vy * 0.28 p.vx = p.vx * 0.7 ny = d.y + 0.34 end
			end
		end
		p.x, p.y = nx, ny
		for _, u in ipairs(self.units) do
			if u.alive and v > 5 and (u.x - p.x) ^ 2 + (u.y + 0.45 - p.y) ^ 2 < 0.6 and p.hit ~= u then
				p.hit = u
				self:hurt(u, v * 1.9 * (0.6 + 0.3 * p.b.d.w), "crush")
				if u.alive then self:throw(u, p.vx * 0.5, 2.5) end
				p.vx = p.vx * 0.5
			end
		end
		if p.y < -9 or p.t > 6 then gone = true end
		if gone then
			table.remove(self.loose, i)
			self:emit({ e = p.y < -8 and "lost" or "crumble", key = p.b.key, x = p.x, y = p.y })
			if p.b.d.kind == "heart" and not p.s.fallen then self:smash(p.s, p.b, "fall") end
		end
	end
end

function M:move_units(dt)
	for _, u in ipairs(self.units) do
		if u.alive and u.fly then
			local s = self.sides[u.team]
			if u.ghost then u.ghost = u.ghost - dt if u.ghost <= 0 then u.ghost = nil end end
			u.vy = u.vy - G * dt
			local nx, ny = u.x + u.vx * dt, u.y + u.vy * dt
			if not u.ghost then
				local side = u.vx > 0 and 0.34 or -0.34
				if u.vx ~= 0 and (solid(self, nx + side, u.y + 0.2) or solid(self, nx + side, u.y + 0.75)) then
					if abs(u.vx) > 6 then self:hurt(u, abs(u.vx) * 1.2, "bump") end
					u.vx = -u.vx * 0.25
					nx = u.x
				end
				if u.vy > 0 and solid(self, nx, ny + 0.9) then u.vy = -u.vy * 0.2 ny = u.y end
			end
			u.x, u.y = nx, ny
			if u.vy <= 0 then
				local top
				local b, q = solid(self, nx, ny)
				if not b then b, q = solid(self, nx - 0.22, ny) end
				if not b then b, q = solid(self, nx + 0.22, ny) end
				if b and not u.ghost then local y = q.y + b.r if y - ny < 0.55 then top = y end end
				if not top then local g = ground(self, nx, ny) if g then top = g.y s = g end end
				if top then
					u.y = top
					local h = (u.fy or top) - top
					if h > 2.4 then self:hurt(u, (h - 1.6) * 11, "fall") end
					u.fy = top
					if u.alive then
						if u.vy < -5 then u.vy, u.vx = -u.vy * 0.22, u.vx * 0.55
						else
							u.vx = u.vx * max(0, 1 - dt * 14)
							u.vy = 0
							if abs(u.vx) < 0.7 then
								u.vx, u.fly, u.ghost = 0, false, nil
								self:emit({ e = "stand", u = u.n, h = h })
								if not self:floor_under(u) then u.fly = true u.vx = u.x > 0 and -0.8 or 0.8 end
							end
						end
					end
				end
			end
			u.fy = max(u.fy or u.y, u.y)
			if u.y < -8 then
				self:emit({ e = "gone", u = u.n, x = u.x, y = u.y })
				self.dmg[3 - u.team] = self.dmg[3 - u.team] + u.hp
				self:kill(u, "sky")
			end
		end
	end
end

-- ==================================================================== TIME
local function busy(B)
	if #B.shots > 0 or #B.falls > 0 or #B.loose > 0 or #B.q > 0 then return true end
	for _, u in ipairs(B.units) do if u.alive and (u.fly or u.on) then return true end end
	return false
end

function M:step(dt)
	self.time = self.time + dt
	self.long = (self.long or 0) + dt
	for i = #self.q, 1, -1 do
		local q = self.q[i]
		if q.t <= self.time then table.remove(self.q, i) q.fn(self, q.a, q.b, q.c) end
	end
	Shots.move(self, dt)
	self:move_falls(dt)
	self:move_loose(dt)
	self:move_units(dt)
	if self.dirty and #self.falls == 0 then
		self.dirty_t = (self.dirty_t or 0) + dt
		if self.dirty_t > 0.09 then self.dirty, self.dirty_t = false, 0 self:settle() end
	end
	if self.long > LONG then -- whatever still moves is put down
		self.shots, self.loose = {}, {}
		for _, u in ipairs(self.units) do if u.alive and u.fly then if u.y > self.sides[u.team].y - 0.5 then u.fly, u.vx, u.vy = false, 0, 0 else self:kill(u, "sky") end end end
	end
	if busy(self) or self.dirty then self.still = 0 return end
	self.still = self.still + dt
	if self.still < QUIET then return end
	self.still = 0
	if self:check_over() then return end
	local f = table.remove(self.stages, 1)
	if f then f(self) else self:next_turn() end
end
function M:frame() self:step(self.h or DT) end
function M:update(dt)
	if self.phase ~= "fly" then return end
	self.clock = self.clock + dt
	local h = self.h or DT
	local n = 0
	while self.clock >= h and self.phase == "fly" and n < 24 do self.clock = self.clock - h n = n + 1 self:step(h) end
	if n == 24 then self.clock = 0 end
end
function M:finish() local n = 0 while self.phase == "fly" and n < 12000 do n = n + 1 self:frame() end end

function M:check_over()
	local a = not self.sides[1].fallen and self:alive(1) > 0
	local b = not self.sides[2].fallen and self:alive(2) > 0
	if a and b then return false end
	self.phase = "over"
	self.winner = a and 1 or b and 2 or self.team
	self:emit({ e = "over", winner = self.winner, how = self.sides[3 - self.winner].fallen and "heart" or "crew" })
	return true
end

-- =================================================================== TURNS
function M:begin()
	for t = 1, 2 do local s = self.sides[t] if #s:find("dome") > 0 then s.shield = self:dome_max(s) end end
	self.turn, self.round = 1, 1
	self:weather()
	self.phase = "aim"
	self:emit({ e = "turn", team = self.team, round = 1, turn = 1 })
end
function M:dome_max(s) local v = 0 for _, b in ipairs(s:find("dome")) do v = v + b.d.v * (b.max / b.d.hp) end return floor(v) end

function M:weather()
	local w = self.cfg.wind or 0
	self.wind = w > 0 and floor(self.rng:range(-w, w) * 10 + 0.5) / 10 or 0
	for _, o in ipairs(self.sky) do
		if o.move and not o.gone then
			o.a = (o.a or 0) + (o.step or 1.2)
			o.x, o.y = o.x0 + o.move[1] * sin(o.a), o.y0 + o.move[2] * cos(o.a * 1.3)
		end
	end
	self:emit({ e = "wind", v = self.wind })
end

--- The side has shot, now the other one: its island works first, then it aims.
function M:next_turn()
	if self.phase == "over" then return end
	if not self.waking then
		self.waking = true
		self.team = 3 - self.team
		self.turn = self.turn + 1
		if self.team == self.first then self.round = self.round + 1 end
		self.stages = { M.work_fire, M.work_gears, M.work_guns, M.work_storm }
		self.phase = "fly"
		return
	end
	self.waking = false
	for _, u in ipairs(self.units) do if u.team == self.team then u.rest = max(0, u.rest - 1) end end
	self:weather()
	if #self:crew_ready() == 0 then
		-- everybody is frozen: the ice melts, the other side goes on
		for _, u in ipairs(self.units) do if u.team == self.team and u.alive and u.ice > 0 then u.ice = u.ice - 1 self:emit({ e = "thaw", u = u.n }) end end
		self:emit({ e = "skip", team = self.team })
		self.stages = {}
		return
	end
	self.phase, self.long = "aim", 0
	self:emit({ e = "turn", team = self.team, round = self.round, turn = self.turn })
end

function M:work_fire()
	local t = self.team
	local s = self.sides[t]
	for i = #self.stuck, 1, -1 do
		local o = self.stuck[i]
		if o.team == t then table.remove(self.stuck, i) Shots.pop(self, o) end
	end
	local lit = {}
	s:each(function(b) if b.burn > 0 then lit[#lit + 1] = b end if b.brittle > 0 then b.brittle = b.brittle - 1 end end)
	for _, b in ipairs(lit) do
		b.burn = b.burn - 1
		self:harm(s, b, b.max * 0.22, "fire")
		for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			local q = s:at(b.c + d[1], b.r + d[2])
			if q and q.d.burns and q.burn == 0 and q.hp > 0 and self.rng:chance(0.30) then q.burn = 2 self:emit({ e = "fire", t = t, c = q.c, r = q.r, x = s:cx(q.c), y = s:cy(q.r) }) end
		end
	end
	for _, u in ipairs(self.units) do
		if u.alive and u.team == t then
			if u.burn > 0 then u.burn = u.burn - 1 self:hurt(u, u.burn_d, "fire") if u.burn == 0 then u.burn_d = 0 end end
			if u.ice > 0 and u.thaw then u.ice, u.thaw = u.ice - 1, nil self:emit({ e = "thaw", u = u.n }) elseif u.ice > 0 then u.thaw = true end
		end
	end
	if #lit > 0 then self.dirty = true end
end

function M:work_gears()
	local t = self.team
	local s = self.sides[t]
	for _, b in ipairs(s:find("medbay")) do
		local x, y = s:cx(b.c), s:cy(b.r)
		for _, u in ipairs(self.units) do if u.alive and u.team == t and u.hp < u.max and (u.x - x) ^ 2 + (u.y + 0.4 - y) ^ 2 < b.d.r ^ 2 then self:heal(u, u.max * b.d.v, "medbay") end end
	end
	local fix = 0
	for _, b in ipairs(s:find("workshop")) do fix = fix + b.d.n end
	local part = 0.30
	for _, u in ipairs(self.units) do
		if u.alive and u.team == t then
			if u.d.fix then fix, part = fix + 2, max(part, u.d.fix) end
			if u.d.cure then for _, v in ipairs(self.units) do if v.alive and v.team == t then self:heal(v, v.max * u.d.cure * 0.5, "cure") end end end
		end
	end
	if fix > 0 then
		local l = {}
		s:each(function(b) if b.hp < b.max and b.burn == 0 then l[#l + 1] = b end end)
		table.sort(l, function(a, b) local x, y = a.hp / a.max, b.hp / b.max if x ~= y then return x < y end return a.c * 100 + a.r < b.c * 100 + b.r end)
		for i = 1, min(fix, #l) do
			local b = l[i]
			local v = min(b.max - b.hp, floor(b.max * part + 0.5))
			b.hp = b.hp + v
			self:emit({ e = "fix", t = t, c = b.c, r = b.r, v = v, hp = b.hp, max = b.max, x = s:cx(b.c), y = s:cy(b.r) })
		end
	end
	if #s:find("dome") > 0 and s.shield <= 0 then
		s.shield_wait = s.shield_wait + 1
		if s.shield_wait >= 3 then s.shield, s.shield_wait = self:dome_max(s), 0 self:emit({ e = "dome", t = t, on = true }) end
	end
end

function M:work_guns()
	local t = self.team
	local s = self.sides[t]
	for i, b in ipairs(s:find("turret")) do
		self:after(0.18 * i, function(B)
			if s:at(b.c, b.r) ~= b then return end
			Shots.turret(B, s, b)
		end)
	end
end

function M:work_storm()
	if self.round < STORM then return end
	self:emit({ e = "storm" })
	local s = self.sides[self.team]
	if s.heart then self:harm(s, s.heart, s.heart.max * 0.12 * (self.round - STORM + 1), "storm") end
end

--- angle: 0 towards the enemy, pi/2 up; power 0..1. salvo: the whole crew shoots at once, needs full rage.
function M:shoot(u, angle, power, salvo)
	if self.phase ~= "aim" or not self:ready(u) then return false end
	salvo = salvo and self.rage[self.team] >= 100
	self.phase, self.still, self.long, self.stages, self.tapped, self.hits = "fly", 0, 0, {}, nil, 0
	if salvo then
		self.rage[self.team] = 0
		self:emit({ e = "salvo", team = self.team })
		local i = 0
		for _, v in ipairs(self.units) do
			if v.alive and v.team == self.team and v.ice <= 0 then
				self:after(0.05 + 0.24 * i, function(B) if v.alive then Shots.fire(B, v, angle + B.rng:range(-0.03, 0.03), power, 0.8) end end)
				i = i + 1
			end
		end
	else
		if u.rest > 0 and u.twice > 0 then u.twice = u.twice - 1 end
		u.rest = 2
		Shots.fire(self, u, angle, power, 1)
	end
	return true
end
--- A touch while the shells fly: every one of them does its trick, once.
function M:tap(x, y)
	if self.phase ~= "fly" then return false end
	return Shots.tap(self, x, y)
end

--- After the defeat, once: the heart is whole again, two of the crew are back.
function M:revive(t)
	local s = self.sides[t]
	s.fallen = nil
	if s.heart then
		local b = s.heart
		b.loose = nil
		if s:at(b.c, b.r) ~= b then
			b.r = s:below(b.c, s.H) + 1
			s:back(b)
		end
		b.hp = max(b.hp, floor(b.max * 0.6))
		self:emit({ e = "reheart", t = t, c = b.c, r = b.r, x = s:cx(b.c), y = s:cy(b.r) })
	end
	local n = 0
	for _, u in ipairs(self.units) do
		if u.team == t and not u.alive and n < 2 then
			n = n + 1
			local c = 1 + (n - 1) * 2
			local r = s:below(c, s.H) + 1
			u.alive, u.hp, u.x, u.y, u.vx, u.vy, u.fly, u.on, u.burn, u.ice, u.rest = true, floor(u.max * 0.6), s:cx(c), s.y + r - 1, 0, 0, false, nil, 0, 0, 0
			self:emit({ e = "back", u = u.n, x = u.x, y = u.y })
		end
	end
	self.rage[t], self.winner = 100, nil
	self.team, self.waking, self.long = t, false, 0
	self.phase = "aim"
	self:settle()
	self:emit({ e = "turn", team = t, round = self.round, turn = self.turn })
end

M.solid, M.ground, M.walls = solid, ground, walls_between
return M
