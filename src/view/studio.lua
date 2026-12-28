-- A place of its own far from the islands: a beast on a pedestal or a chest, for the windows of the menu.
local models = require("src.view.models")
local cam = require("src.view.cam")
local fx = require("src.view.fx")
local crewv = require("src.view.crewv")
local isle = require("src.view.isle")
local heroes = require("src.data.crew_db")
local audio = require("src.platform.audio")
local photos = require("src.view.photos")
local M = { on = false }
local v3, v4 = vmath.vector3, vmath.vector4
local rot_x, rot_y = vmath.quat_rotation_x, vmath.quat_rotation_y
local sin, cos, tan, min, max, exp, pi = math.sin, math.cos, math.tan, math.min, math.max, math.exp, math.pi
local X0 = 300
local FOV, TILT = 0.46, 0.26
local all, s = {}, {}
local RAR = { v4(0.75, 0.86, 1, 0.16), v4(0.35, 0.72, 1, 0.34), v4(0.76, 0.48, 1, 0.42), v4(1, 0.78, 0.25, 0.46) }

local function put(name, pos, scale, rot)
	local o = models.new(name, pos, rot, v3(scale or 1))
	all[#all + 1] = o
	return o
end
local function drop() for _, o in ipairs(all) do models.delete(o) end all = {} s = {} end

--- A sea of clouds behind: the shape, where on the screen (-1..1), how far, width in shares of the screen, haze, speed.
local PUFFS = { { 0, -0.55, -0.30, 34, 0.62, 0.42, 0.012 }, { 2, 0.62, -0.26, 32, 0.66, 0.38, 0.010 }, { 3, 0.05, -0.62, 26, 0.80, 0.18, 0.018 }, { 6, -0.85, -0.80, 22, 0.86, 0.06, 0.026 }, { 4, 0.80, -0.84, 21, 0.90, 0.04, 0.030 }, { 5, 0.55, 0.62, 30, 0.26, 0.16, 0.014 } }
local function clouds(cx, cy, cz, ty, asp)
	if not s.puffs then
		s.puffs = {}
		for i, q in ipairs(PUFFS) do
			local o = put("puff")
			go.set(o.url, "texture0", photos.clouds())
			models.tint(o, v4(q[1], q[6], 1, 0.55))
			s.puffs[i] = { o = o, x = q[2] }
		end
	end
	for i, q in ipairs(PUFFS) do
		local o, d = s.puffs[i], q[4]
		local w = q[5] * ty * asp * d
		local u, v = o.x * ty * asp * d, q[3] * ty * d
		go.set_position(v3(cx + u, cy - sin(TILT) * d + v * cos(TILT), cz - cos(TILT) * d - v * sin(TILT)), o.o.id)
		go.set_rotation(rot_x(-TILT), o.o.id)
		go.set_scale(v3(w, w * 0.5, 1), o.o.id)
	end
	s.eye = { cx, cy, cz, ty, asp }
end

--- free: the part of the screen for the thing, tall: its height in units of the world.
local function aim(free, tall, low)
	local asp = cam.w / max(1, cam.h)
	local ty = tan(FOV / 2)
	local fw, fh = free[2] - free[1], free[4] - free[3]
	local d = max(tall / (2 * ty * fh), tall * 0.98 / (2 * ty * asp * fw))
	local ox, oy = free[1] + free[2] - 1, free[3] + free[4] - 1
	local dx, dy = -ox * d * ty * asp, -oy * d * ty
	local mid = low + tall / 2
	local cx, cy, cz = X0 + dx, mid + d * sin(TILT) + dy * cos(TILT), d * cos(TILT) - dy * -sin(TILT)
	cam.look(cx, cy, cz, cx, cy - sin(TILT) * d, cz - cos(TILT) * d, FOV)
	clouds(cx, cy, cz, ty, asp)
	-- a big soft light behind the thing, across the look
	local n = v3(0, sin(TILT), cos(TILT))
	local o = s.back or put("light")
	s.back = o
	go.set_position(v3(X0, mid, 0) - n * 5, o.id)
	go.set_rotation(rot_x(-TILT), o.id)
	go.set_scale(v3(tall * 1.5), o.id)
	models.anim(o, v4(12, 0, 1, 0))
end

local function start()
	drop()
	M.on = true
	cam.relax()
end
local function here() return X0, 0.6 end

function M.hero(key, free)
	local same = M.on and s.key == key
	if same then aim(free, 3.5, -0.35) cam.snap() return end
	start()
	s.key = key
	local h = heroes.by_key[key]
	aim(free, 3.5, -0.35)
	models.tint(s.back, RAR[h.rarity])
	models.tint(put("podium", v3(X0, -0.55, 0), 1.25), v4(0.66, 0.74, 0.62, 0))
	s.o = put(key, v3(X0, 0, 0))
	models.paint(s.o, isle.TEAM[1], v4(1, 0.85, 0.3, 1))
	s.t, s.k, s.vk, s.yaw, s.spin, s.swing = 0, 0.6, 6, 0.25, 0, 0
	cam.snap()
end
--- The hero is glad: raised to a new level or just opened.
function M.cheer(big)
	if not s.key then return end
	local x, y = here()
	local c = crewv.color[s.key]
	s.vk, s.swing = 7, 1
	fx.play("burst", x, y + 0.6, 1.5, c)
	fx.play("sparkle", x, y + 0.6, 1.4)
	fx.wave(x, y, 4, c, 0.6, 0.4)
	fx.glow(x, y, 5, c, 0.5)
	cam.punch(0.8)
	if big then fx.play("confetti", x, y + 2.4, 1.3) cam.shake(0.35) end
end
function M.poke() if s.key then s.vk = s.vk + 5 s.swing = 1 end end
function M.spin(v) if s.key then s.spin = (s.spin or 0) + v end end

function M.chest(n, free)
	if M.on and s.chest == n then aim(free, 3.2, -0.5) cam.snap() return end
	start()
	s.chest = n
	aim(free, 3.2, -0.5)
	models.tint(s.back, ({ v4(1, 0.9, 0.75, 0.16), v4(0.7, 0.88, 1, 0.26), v4(1, 0.82, 0.35, 0.40), v4(0.80, 0.5, 1, 0.42) })[n])
	models.tint(put("podium", v3(X0, -0.55, 0), 1.35), v4(0.66, 0.74, 0.62, 0))
	s.o = put("chest" .. n, v3(X0, 7, 0))
	s.light = put("light", v3(X0, 0.9, 0.2), 0.01)
	s.t, s.h, s.vh, s.k, s.vk, s.lid, s.vl = 0, 6, 0, 1, 0, 0, 0
	cam.snap()
end
function M.open()
	if not s.chest or s.opened then return end
	s.opened = true
	s.vl = 9
	s.vk = 8
	local x, y = here()
	fx.play("chest", x, y + 0.4, 1.4)
	fx.glow(x, y, 6, v4(1, 0.85, 0.4, 1), 0.7)
	fx.wave(x, y, 5, v4(1, 0.85, 0.4, 1), 0.6, 0.4)
	cam.shake(0.55) cam.punch(1)
	audio.play("chest", 1, 1)
end
--- The next thing flies out. q: see src/meta/rewards.lua
function M.give(q)
	if not s.chest then return end
	s.vk = s.vk + 6
	local x, y = here()
	local k = q[1]
	local r = (k == "cards" or k == "hero") and heroes.by_key[q[2]].rarity or 0
	local c = r > 0 and RAR[r] or v4(1, 0.85, 0.3, 1)
	fx.play("burst", x, y + 0.8, 1.0 + 0.2 * r, v4(min(1, c.x + 0.3), min(1, c.y + 0.3), min(1, c.z + 0.3), 1))
	if k == "gold" then fx.play("coins", x, y + 0.7, 1.6) audio.play("coins")
	elseif k == "gems" then fx.play("sparkle", x, y + 0.8, 1.5) audio.play("gems")
	else audio.play(({ "card1", "card2", "card3", "card4" })[r] or "card1") end
	if r > 0 then models.tint(s.back, RAR[r]) end
	if r >= 3 or q.new or k == "hero" then
		fx.wait(0.25, function()
			if not M.on then return end
			fx.play("confetti", x, y + 2.8, 1.4)
			cam.shake(0.4)
			if q.new or k == "hero" then audio.play("new_hero") end
		end)
	end
end
function M.hide()
	if not M.on then return end
	M.on = false
	drop()
	fx.clear()
end

function M.update(dt)
	if not M.on then return end
	s.t = s.t + dt
	local t = s.t
	if s.puffs then
		for i, q in ipairs(PUFFS) do local o = s.puffs[i] o.x = o.x + q[7] * dt if o.x > 1 + q[5] then o.x = -1 - q[5] end end
		local e = s.eye clouds(e[1], e[2], e[3], e[4], e[5])
	end
	local n = math.ceil(dt / 0.017)
	for _ = 1, n do
		s.vk = s.vk + ((1 - s.k) * 190 - s.vk * 11) * dt / n
		s.k = max(0.3, min(1.8, s.k + s.vk * dt / n))
	end
	if s.key then
		s.spin = s.spin * exp(-dt * 3)
		s.yaw = s.yaw + s.spin * dt * 8
		local rest = 0.30 * sin(t * 0.7)
		if math.abs(s.spin) < 0.2 then
			local d = (rest - s.yaw + pi) % (2 * pi) - pi
			s.yaw = s.yaw + d * min(1, dt * 2)
		end
		s.swing = max(0, s.swing - dt * 1.8)
		if t % 4 < dt then s.swing = 1 end
		go.set_rotation(rot_y(s.yaw), s.o.id)
		go.set_scale(v3(2 - s.k, s.k, 2 - s.k), s.o.id)
		models.anim(s.o, v4(0.03 * sin(t * 1.6), 0.05 * sin(t * 1.1), sin(s.swing * pi) * 0.9, 0.03 * sin(t * 2.4)))
	elseif s.chest then
		if s.h > 0 or s.vh ~= 0 then
			s.vh = s.vh - 46 * dt
			s.h = s.h + s.vh * dt
			if s.h <= 0 then
				s.h = 0
				if s.vh < -5 then
					s.vk = -7
					cam.shake(0.3)
					audio.play("land", 0.8, 0.8)
					local x, y = here()
					fx.play("dust", x, y - 0.5, 1.2, v4(0.9, 0.95, 1, 1))
				end
				s.vh = s.vh < -9 and -s.vh * 0.28 or 0
			end
		end
		local shake = 0
		if not s.opened and s.h == 0 then
			local q = t % 1.6
			if q < 0.45 then shake = sin(q * 46) * 0.07 * (1 - q / 0.45) if q < dt then s.vk = s.vk + 3 end end
		end
		if s.opened then
			s.vl = s.vl + ((1.75 - s.lid) * 120 - s.vl * 10) * dt
			s.lid = max(0, min(2.2, s.lid + s.vl * dt))
		end
		go.set_position(v3(X0, s.h, 0), s.o.id)
		go.set_rotation(rot_y(-0.35 + shake) * vmath.quat_rotation_z(shake), s.o.id)
		go.set_scale(v3(1.25 * (2 - s.k), 1.25 * s.k, 1.25 * (2 - s.k)), s.o.id)
		models.anim(s.o, v4(0, 0, -s.lid, 0))
		local g = s.opened and (2.6 + 0.2 * sin(t * 6)) or 0.01
		go.set_scale(v3(g), s.light.id)
		go.set_rotation(rot_x(-TILT), s.light.id)
		models.anim(s.light, v4(12, 0, 1, 0))
		models.tint(s.light, v4(1, 0.82, 0.35, s.opened and 0.9 or 0))
	end
end
return M
