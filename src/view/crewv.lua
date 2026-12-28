-- The beasts on the screen: they breathe, aim, swing, fly, are frozen, burn, fall from the island.
local models = require("src.view.models")
local fx = require("src.view.fx")
local db = require("src.data.crew_db")
local isle = require("src.view.isle")
local M = { list = {}, color = {} }
local v3, v4 = vmath.vector3, vmath.vector4
local rot_x, rot_y, rot_z = vmath.quat_rotation_x, vmath.quat_rotation_y, vmath.quat_rotation_z
local sin, cos, max, min, abs, exp, pi = math.sin, math.cos, math.max, math.min, math.abs, math.exp, math.pi
for _, h in ipairs(db.list) do
	local c = h.color
	M.color[h.key] = v4(tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255, 1)
end
M.SCALE, M.TALL = 0.43, 0.52 -- under a ceiling and under the open sky
local U = {}
U.__index = U

--- u: a unit of the battle (or { key, team, x, y, size }), home: the island it stands on.
function M.add(u, home)
	local q = setmetatable({ u = u, home = home, o = models.new(u.key), x = u.x, y = u.y, k = 0.01, vk = 0, swing = 0, flash = 0, lean = 0, vl = 0, side = 0, yaw = 1.02, turn = 1.02, t = u.n and u.n * 1.3 or math.random() * 6, dead = nil, power = 0 }, U)
	q.s = M.TALL * (u.size or 1)
	q.dir = u.team == 2 and -1 or 1
	q.shade = models.take("shadow")
	models.tint(q.shade, v4(0.04, 0.06, 0.14, 0.42))
	models.paint(q.o, isle.TEAM[u.team or 1], v4(1, 0.85, 0.3, 1))
	M.list[u.n or #M.list + 1] = q
	return q
end
function U:hit(k) self.flash, self.vk = 1, self.vk - 5 * (k or 1) self.vl = self.vl - self.dir * 3 end
function U:hop(v) self.jump, self.vj = self.jump or 0, v or 3.4 end
function U:shoot() self.swing = 1 self.vk = self.vk + 5 self.power = 0 end
function U:squash(v) self.vk = self.vk - v end
function U:die(kind) self.dead, self.dv, self.dx, self.kind = 0, kind == "sky" and 0 or 7.5, self.dir * -(1 + math.random() * 1.5), kind if self.fire then fx.unloop(self.fire) self.fire = nil end end
function U:back() self.dead, self.k, self.vk, self.gone = nil, 0.05, 6, nil msg.post(self.o.url, "enable") msg.post(self.shade.url, "enable") end
function U:cheer() self.glad = 0 end

function U:update(dt, t, active, aim)
	local u = self.u
	if self.gone then return end
	self.t = self.t + dt
	local x, y = u.x, u.y
	if self.dead then
		self.dead = self.dead + dt
		if self.kind ~= "sky" then
			self.dv = self.dv - 17 * dt
			self.x, self.y = self.x + self.dx * dt, self.y + self.dv * dt
		end
		if self.dead > 2.4 or self.y < -12 then
			self.gone = true
			msg.post(self.o.url, "disable") msg.post(self.shade.url, "disable")
			return
		end
		go.set_position(v3(self.x, self.y, 1.4 + self.dead * 0.6), self.o.id)
		go.set_rotation(rot_z(self.dead * 7 * self.dir) * rot_y(self.dir * 0.9), self.o.id)
		models.anim(self.o, v4(0, 0, sin(self.dead * 20) * 0.5, 0))
		go.set_position(v3(0, -300, 0), self.shade.id)
		return
	end
	local k = 1 - exp(-dt * 30)
	self.x, self.y = self.x + (x - self.x) * k, self.y + (y - self.y) * k
	if abs(x - self.x) + abs(y - self.y) > 3 then self.x, self.y = x, y end
	local n = math.ceil(dt / 0.017) -- small steps: on a slow phone the springs would swing forever
	local h = n > 0 and dt / n or 0
	for _ = 1, n do
		self.vk = self.vk + ((1 - self.k) * 210 - self.vk * 12) * h
		self.k = max(0.05, min(1.5, self.k + self.vk * h))
		self.vl = self.vl + (-self.lean * 120 - self.vl * 9) * h
		self.lean = max(-0.9, min(0.9, self.lean + self.vl * h))
	end
	self.swing = max(0, self.swing - dt * 2.2)
	self.flash = max(0, self.flash - dt * 4)
	local lift = 0
	if self.jump then
		self.vj = self.vj - 17 * dt
		self.jump = self.jump + self.vj * dt
		if self.jump <= 0 then self.jump = nil self.vk = -3 else lift = self.jump end
	end
	if self.glad then self.glad = self.glad + dt if self.glad % 0.62 < dt then self:hop(3.2) end end
	-- looks at the camera, turns to the enemy when it aims or flies
	local want = active and (aim and 1.38 or 1.12) or 0.86 + 0.16 * sin(self.t * 0.6)
	self.yaw = self.yaw + (want - self.yaw) * (1 - exp(-dt * 8))
	local tilt = 0
	if u.fly then tilt = max(-1.2, min(1.2, -(u.vx or 0) * 0.13)) end
	self.roll = (self.roll or 0) + (tilt - (self.roll or 0)) * (1 - exp(-dt * 12))
	local wx, wy = self.x, self.y
	if self.home then wx, wy = self.home:world(self.x, self.y) end
	-- a room is one cell high: there the beast is smaller
	if (self.look_t or 0) <= 0 then
		self.look_t = 0.25
		local side = self.home and self.home.side
		local low = side and not u.fly and side:at(side:col(self.x), side:row(self.y + 0.3) + 1)
		self.want = (low and M.SCALE or M.TALL) * (u.size or 1)
	end
	self.look_t = self.look_t - dt
	self.s = self.s + (self.want - self.s) * (1 - exp(-dt * 7))
	local s = self.s
	go.set_position(v3(wx, wy + lift, 0.10), self.o.id)
	go.set_rotation(rot_z(self.roll) * rot_y(self.yaw * self.dir), self.o.id)
	local w = 2 - self.k
	go.set_scale(v3(s * w, s * self.k, s * w), self.o.id)
	local pull = aim or 0
	local tired = (u.rest or 0) > 0 and not active
	models.anim(self.o, v4(self.lean * self.dir * 0.8 - pull * 0.30 + (tired and 0.10 or 0), 0.05 * sin(self.t * 1.1), sin(self.swing * pi) - pull * 0.55, pull * 0.12))
	local cold = (u.ice or 0) > 0
	local dim = tired and 0.72 or 1
	if cold then models.tint(self.o, v4(0.50, 0.80, 1.30, 0.18 + self.flash * 0.6)) else models.tint(self.o, v4(dim, dim, dim * 1.02, self.flash * 0.7)) end
	if cold ~= (self.cold or false) then self.cold = cold if cold then fx.play("ice", wx, wy + 0.5, 0.6) end end
	if (u.burn or 0) > 0 and not self.fire then self.fire = fx.loop("l_burn", self.o.id, 1.0) elseif self.fire and (u.burn or 0) <= 0 then fx.unloop(self.fire) self.fire = nil end
	go.set_position(v3(wx, wy + 0.02, 0.30), self.shade.id)
	go.set_rotation(rot_x(-1.25), self.shade.id)
	local q = u.fly and 0.001 or max(0.2, 1 - lift)
	go.set_scale(v3(1.10 * s * q, 0.95 * s * q, 1), self.shade.id)
end
--- The middle of the beast on the screen of the world.
function U:mid() if self.home and not self.dead then local x, y = self.home:world(self.x, self.y + 0.5 * (self.u.size or 1)) return x, y end return self.x, self.y + 0.5 end

function M.clear()
	for _, q in pairs(M.list) do if q.fire then fx.unloop(q.fire) end models.delete(q.o) if not q.gone then models.give(q.shade) else msg.post(q.shade.url, "enable") models.give(q.shade) end end
	M.list = {}
end
return M
