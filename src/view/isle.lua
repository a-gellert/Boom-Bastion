-- An island on the screen: the ground, the blocks of the shelter, the gears, the rooms behind them. Everything hangs on one root, so the island sways and falls as a whole.
local models = require("src.view.models")
local fx = require("src.view.fx")
local M = {}
M.__index = M
local v3, v4 = vmath.vector3, vmath.vector4
local rot_y, rot_z = vmath.quat_rotation_y, vmath.quat_rotation_z
local sin, cos, max, min, abs, exp, pi = math.sin, math.cos, math.max, math.min, math.abs, math.exp, math.pi
M.TEAM = { v4(0.24, 0.62, 1.0, 1), v4(1.0, 0.30, 0.34, 1) }
M.MIRROR = { M.TEAM[1], v4(1.0, 0.30, 0.34, -1) }
local IDENT = vmath.quat()

--- side: src/sim/side.lua; look: model of the ground; team 1 or 2.
function M.new(side, look, team)
	local s = setmetatable({ side = side, team = team, blocks = {}, rooms = {}, t = (team or 1) * 1.7, fall = nil, vy = 0, tilt = 0, dy = 0 }, M)
	s.cx, s.cy = (side.left + side.right) / 2, side.y
	s.root = factory.create("/objects#node", v3(s.cx, s.cy, 0))
	s.ground = models.new(look or "i_meadow")
	s:hang(s.ground, v3(0, 0, 0))
	go.set_scale(v3((side.right - side.left) / 9.55, 1, 0.92), s.ground.id)
	models.paint(s.ground, M.MIRROR[team], M.TEAM[team])
	-- the shelter keeps the light off the grass, the crystals below shine
	s.dark = models.new("shadow")
	s:hang(s.dark, v3(0, 0.03, 0.25), vmath.quat_rotation_x(-pi / 2))
	go.set_scale(v3((side.right - side.left) * 0.60, 1.55, 1), s.dark.id)
	models.tint(s.dark, v4(0.05, 0.08, 0.20, 0.42))
	s.lights = {}
	local kx = (side.right - side.left) / 9.55 * (team == 2 and -1 or 1)
	for _, q in ipairs({ { 0.35, -4.0, 1.5, 0.55 }, { -2.8, -2.5, 1.15, 0.42 }, { 2.95, -2.4, 1.1, 0.42 } }) do
		local o = models.new("light")
		s:hang(o, v3(q[1] * kx, q[2], 1.35))
		go.set_scale(v3(q[3], q[3], 1), o.id)
		models.anim(o, v4(12, 0, 1, 0))
		s.lights[#s.lights + 1] = { o = o, a = q[4] }
	end
	s:sync(true)
	return s
end
--- Parents change with a delay: an object that leaves one keeps its own numbers, or a block used again in the same frame lands in a wrong place.
function M:hang(o, p, rot)
	go.set_parent(o.id, self.root, false)
	if p then go.set_position(p, o.id) end
	if rot then go.set_rotation(rot, o.id) end
	return o
end
--- A point of the battle -> a point under the root.
function M:at(x, y, z) return v3(x - self.cx, y - self.cy, z or 0) end
--- A point of the battle -> where it is on the screen of the world now.
function M:world(x, y, z)
	local a = self.tilt
	local dx, dy = x - self.cx, y - self.cy
	return self.cx + dx * cos(a) - dy * sin(a), self.cy + self.dy + dx * sin(a) + dy * cos(a), z or 0
end

local function state(b) local k = b.hp / b.max return k > 0.66 and 1 or k > 0.33 and 2 or 3 end
local function model_of(b) return b.d.kind == "wall" and b.key .. state(b) or b.key end

function M:make(b, pop)
	local name = model_of(b)
	local q = { b = b, name = name, o = models.take(name), k = pop and 0.01 or 1, vk = 0, hit = 0, flash = 0, x = self.side:cx(b.c), y = self.side:cy(b.r), a = 0 }
	self:hang(q.o, self:at(q.x, q.y))
	-- the same block looks a little different from cell to cell
	local turn = b.d.kind == "wall" and (b.c * 7 + b.r * 13) % 2 == 1 and b.key ~= "rubber"
	q.rot = turn and rot_z(pi) or IDENT
	go.set_rotation(q.rot, q.o.id)
	go.set_scale(v3(q.k), q.o.id)
	models.tint(q.o, v4(1, 1, 1, 0))
	models.paint(q.o, M.MIRROR[self.team], M.TEAM[self.team])
	models.anim(q.o, v4(b.key == "workshop" and 1.6 or 0, b.c, 0, 0))
	self.blocks[b] = q
	-- the cloth of the team or a torch on some of the walls
	if b.d.kind == "wall" and b.key ~= "rubber" and not turn and state(b) < 3 then
		local h = (b.c * 31 + b.r * 17 + self.team * 5) % 9
		if h == 2 or h == 6 then self:trim(q, "deco", h == 2 and "pennant" or "torch") end
	end
	return q
end
--- A small thing that hangs on a block: slot "deco" or "ledge".
function M:trim(q, slot, name)
	local o = models.take(name)
	go.set_parent(o.id, q.o.id, false)
	go.set_position(v3(), o.id)
	go.set_rotation(vmath.conj(q.rot), o.id) -- the block may be turned over
	go.set_scale(v3(1), o.id)
	models.tint(o, v4(1, 1, 1, 0))
	models.paint(o, M.TEAM[self.team], M.TEAM[self.team])
	q[slot] = o
end
local function bare(q, slot)
	if not q[slot] then return end
	go.set_parent(q[slot].id, nil, false)
	models.give(q[slot])
	q[slot] = nil
end
local function drop(self, q)
	bare(q, "deco") bare(q, "ledge")
	go.set_parent(q.o.id, nil, false)
	go.set_rotation(IDENT, q.o.id)
	models.give(q.o)
	self.blocks[q.b] = nil
end

--- Makes the picture agree with the grid. quiet: nothing pops up.
function M:sync(quiet)
	local seen = {}
	self.side:each(function(b)
		seen[b] = true
		if not self.blocks[b] then self:make(b, not quiet) end
	end)
	for b, q in pairs(self.blocks) do if not seen[b] and not b.fall and not q.free then drop(self, q) end end
	self:walls()
	for b, q in pairs(self.blocks) do
		local want = b.d.kind == "wall" and not b.fall and not q.free and not self.side:at(b.c, b.r + 1)
		if want and not q.ledge then self:trim(q, "ledge", "ledge_" .. b.key) elseif not want then bare(q, "ledge") end
	end
end
--- The walls of the rooms: cells without a wall, with something above and on both sides.
function M:walls()
	local s, want = self.side, {}
	for r = 1, s.H do
		local lo, hi
		for c = 1, s.W do if s:at(c, r) then lo = lo or c hi = c end end
		if lo then
			for c = lo + 1, hi - 1 do
				local b = s:at(c, r)
				if not b or b.d.kind ~= "wall" then
					local top = false
					for q = r + 1, min(s.H, r + 4) do if s:at(c, q) then top = true break end end
					if top then want[c .. "," .. r] = { c, r } end
				end
			end
		end
	end
	for k, o in pairs(self.rooms) do if not want[k] then go.set_parent(o.id, nil, false) models.give(o) self.rooms[k] = nil end end
	for k, p in pairs(want) do
		if not self.rooms[k] then
			local h = (p[1] * 5 + p[2] * 11) % 7
			local o = models.take(h == 1 and "inner2" or h == 4 and "inner3" or "inner1")
			self:hang(o, self:at(s:cx(p[1]), s:cy(p[2])))
			go.set_scale(v3(1), o.id)
			models.tint(o, v4(1, 1, 1, 0))
			self.rooms[k] = o
		end
	end
end

--- The block was struck: it shakes, its look may change.
function M:crack(b, v)
	local q = self.blocks[b]
	if not q then return end
	q.hit, q.flash = 1, 1
	local name = model_of(b)
	if name ~= q.name and b.hp > 0 then
		local x, y, top = q.x, q.y, q.ledge
		drop(self, q)
		q = self:make(b)
		if top then self:trim(q, "ledge", "ledge_" .. b.key) end
		q.x, q.y, q.hit, q.flash = x, y, 1, 1
	end
end
function M:lose(b) local q = self.blocks[b] if q then drop(self, q) end end
function M:sink() self.fall = 0 end -- the heart is broken: the island goes down
function M:rise() self.fall, self.vy, self.dy, self.tilt = nil, 0, 0, 0 end

function M:update(dt, t, B)
	self.t = self.t + dt
	if self.fall then
		self.fall = self.fall + dt
		local f = self.fall
		if f < 0.9 then self.shake = 0.05 self.tilt = sin(f * 50) * 0.006
		else
			self.vy = self.vy + dt * 7
			self.dy = self.dy - self.vy * dt
			self.tilt = self.tilt + dt * (self.team == 1 and 0.10 or -0.10) * min(1, f - 0.9)
		end
	else
		local k = self.calm and 0 or 1 -- in the workshop the cells stand still
		self.dy = sin(self.t * 0.85) * 0.065 * k
		self.tilt = sin(self.t * 0.61 + 1) * 0.0045 * k
	end
	for i, q in ipairs(self.lights) do
		local c = M.TEAM[self.team]
		models.tint(q.o, v4(c.x, c.y, c.z, q.a * (0.80 + 0.20 * sin(self.t * 1.6 + i * 2.1)) * (self.fall and max(0, 1 - self.fall) or 1)))
	end
	local jx = self.fall and self.fall < 0.9 and sin(self.fall * 90) * 0.05 or 0
	go.set_position(v3(self.cx + jx, self.cy + self.dy, 0), self.root)
	go.set_rotation(rot_z(self.tilt), self.root)
	for b, q in pairs(self.blocks) do
		local f = b.fall
		local move = q.hit > 0 or q.k ~= 1 or q.flash > 0 or f or q.free or q.was
		if move then
			local x, y, a
			if q.free then x, y, a = q.free.x, q.free.y, q.free.a
			elseif f and f.turn then
				local ca, sa = cos(f.a), sin(f.a)
				x, y, a = f.px + b.lx * ca - b.ly * sa, f.py + b.lx * sa + b.ly * ca, f.a
			elseif f then x, y, a = self.side:cx(b.c), self.side:cy(b.r) - f.dy, 0
			else x, y, a = self.side:cx(b.c), self.side:cy(b.r), 0 end
			q.was = f or q.free
			if not q.was then local k = 1 - exp(-dt * 26) x, y = q.x + (x - q.x) * k, q.y + (y - q.y) * k if abs(x - self.side:cx(b.c)) + abs(y - self.side:cy(b.r)) > 0.004 then q.was = true end end
			q.x, q.y = x, y
			q.hit = max(0, q.hit - dt * 5)
			q.flash = max(0, q.flash - dt * 7)
			q.vk = q.vk + ((1 - q.k) * 320 - q.vk * 17) * dt
			q.k = max(0.01, min(1.4, q.k + q.vk * dt))
			if abs(q.k - 1) < 0.004 and abs(q.vk) < 0.05 then q.k, q.vk = 1, 0 end
			local j = q.hit > 0 and sin(q.hit * 26) * q.hit * 0.06 or 0
			go.set_position(self:at(x + j, y, 0), q.o.id)
			go.set_rotation(a ~= 0 and rot_z(a) * q.rot or q.rot, q.o.id)
			go.set_scale(v3(q.k), q.o.id)
			go.set(q.o.url, "tint.w", q.flash * 0.55)
		end
		if b.burn > 0 and not q.fire then q.fire = fx.loop("l_fire", q.o.id, 0.42) elseif q.fire and (b.burn <= 0 or q.free) then fx.unloop(q.fire) q.fire = nil end
		if b.brittle > 0 ~= (q.cold or false) then q.cold = b.brittle > 0 models.tint(q.o, q.cold and v4(0.62, 0.86, 1.25, 0) or v4(1, 1, 1, 0)) end
	end
	-- a wounded heart blinks
	local h = self.side.heart
	local q = h and self.blocks[h]
	if q and h.hp < h.max * 0.4 and q.flash <= 0 then go.set(q.o.url, "tint.w", 0.22 + 0.22 * sin(t * 9)) end
end

function M:delete()
	for _, q in pairs(self.blocks) do if q.fire then fx.unloop(q.fire) end drop(self, q) end
	for _, o in pairs(self.rooms) do go.set_parent(o.id, nil, false) models.give(o) end
	self.rooms = {}
	models.delete(self.ground)
	models.delete(self.dark)
	for _, q in ipairs(self.lights) do models.delete(q.o) end
	go.delete(self.root)
end
return M
