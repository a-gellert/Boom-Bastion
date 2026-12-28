-- Effects: bursts of particles, waves, beams, ribbons. All coordinates are those of the world: x, y at the plane of the battle.
local models = require("src.view.models")
local trails = require("src.view.trails")
local cam = require("src.view.cam")
local emitters = require("src.data.gen.fx_emitters")
local M = {}
local v3, v4 = vmath.vector3, vmath.vector4
local sin, cos, max, min, sqrt, pi = math.sin, math.cos, math.max, math.min, math.sqrt, math.pi
local rot_z = vmath.quat_rotation_z
local TINT = hash("tint")
local pool, at, N = {}, 0, 26
local flat, waits, coins = {}, {}, {}
local Z = 0.75 -- in front of the blocks

function M.init()
	for i = 1, N do pool[i] = factory.create("/fx#once") end
	trails.init(factory.create("/fx#trail"))
end
function M.clear()
	for _, q in ipairs(flat) do models.give(q.o) end
	for _, q in ipairs(coins) do models.give(q.o) end
	flat, waits, coins = {}, {}, {}
	trails.clear()
	trails.update(0)
end

--- A burst turned to the camera.
function M.play(name, x, y, scale, tint, z)
	at = at % N + 1
	local id = pool[at]
	go.set_position(v3(x, y, z or Z), id)
	go.set_rotation(cam.state.rot or vmath.quat(), id)
	go.set_scale(scale or 1, id)
	local url = msg.url(nil, id, name)
	particlefx.play(url)
	if tint and emitters[name] then for _, e in ipairs(emitters[name]) do particlefx.set_constant(url, e, TINT, tint) end end
end

--- Something flat that lives for a while. o: { kind, x, y, r0, r1, sy, life, c, a, w, p, len, turn, z }: kinds are in art/materials/disc.fp
function M.flat(o)
	local m = models.take("light")
	o.o, o.t = m, 0
	o.r1 = o.r1 or o.r0
	go.set_position(v3(o.x, o.y, o.z or Z + 0.1), m.id)
	go.set_rotation(o.turn or vmath.quat(), m.id)
	models.anim(m, v4(o.kind, o.p or 0, o.len or 1, o.w or 0))
	models.tint(m, v4(o.c.x, o.c.y, o.c.z, 0))
	flat[#flat + 1] = o
	return o
end
function M.wave(x, y, r, c, life, w) M.flat({ kind = 11, x = x, y = y, r0 = r * 0.15, r1 = r, life = life or 0.4, c = c, a = 1, w = w or 0.35 }) end
function M.glow(x, y, r, c, life) M.flat({ kind = 12, x = x, y = y, r0 = r, r1 = r * 1.15, life = life or 0.3, c = c, a = 0.95 }) end
function M.hole(x, y, r, life) M.flat({ kind = 4, x = x, y = y, r0 = r * 0.4, r1 = r, life = life, c = v4(1, 1, 1, 1), a = 1, hold = true }) end

--- A ray between two points.
function M.beam(x1, y1, x2, y2, c, life, w, wild)
	local dx, dy = x2 - x1, y2 - y1
	local d = sqrt(dx * dx + dy * dy)
	if d < 0.01 then return end
	M.flat({ kind = 16, x = (x1 + x2) / 2, y = (y1 + y2) / 2, r0 = d / 2, sy = w or 0.4, life = life or 0.3, c = c, a = 1, len = d, w = wild or 1, p = x1 * 3 + y2, turn = rot_z(math.atan2(dy, dx)), beam = true })
end
--- Lightning from the sky.
function M.bolt(x, y)
	M.beam(x + 0.6, y + 16, x, y, v4(0.45, 0.65, 1, 1), 0.38, 1.1, 2.6)
	M.beam(x + 0.2, y + 16, x, y, v4(0.92, 0.96, 1, 1), 0.28, 0.6, 2.2)
	M.glow(x, y, 3.2, v4(0.6, 0.75, 1, 1), 0.35)
end

--- fn() in t seconds of the picture.
function M.wait(t, fn) waits[#waits + 1] = { t = t, fn = fn } end

--- An effect that goes on: hangs on an object. Returns a handle for unloop.
function M.loop(name, parent, scale)
	local id = factory.create("/fx#loop")
	go.set_parent(id, parent, false)
	go.set_position(v3(0, 0, 0.5), id)
	go.set_scale(scale or 1, id)
	particlefx.play(msg.url(nil, id, name))
	return { id = id, name = name }
end
function M.unloop(h)
	if not h then return end
	particlefx.stop(msg.url(nil, h.id, h.name))
	go.set_parent(h.id, nil, true)
	local id = h.id
	timer.delay(1.2, false, function() pcall(go.delete, id) end)
end

--- Coins fly out of a point.
function M.coins(x, y, n)
	for i = 1, n do
		local o = models.take("coin")
		go.set_scale(v3(0.9), o.id)
		coins[#coins + 1] = { o = o, x = x, y = y, vx = (i - (n + 1) / 2) * 1.6 + math.random() - 0.5, vy = 6 + math.random() * 3, t = 0 }
	end
end

local air
function M.air(name)
	if air then go.delete(air) air = nil end
	if not name then return end
	air = factory.create("/fx#air", v3(0, 4, 3))
	go.set_scale(1.3, air)
	particlefx.play(msg.url(nil, air, name))
end

function M.update(dt, t)
	for i = #waits, 1, -1 do
		local w = waits[i]
		w.t = w.t - dt
		if w.t <= 0 then table.remove(waits, i) w.fn() end
	end
	for i = #flat, 1, -1 do
		local q = flat[i]
		q.t = q.t + dt
		local f = q.t / q.life
		if f >= 1 then models.give(q.o) table.remove(flat, i)
		else
			local e = 1 - (1 - f) ^ 3
			local r = q.r0 + (q.r1 - q.r0) * e
			local a
			if q.hold then a = min(1, f * 12) * min(1, (1 - f) * 5) elseif q.beam then a = min(1, (1 - f) * 2.2) else a = (1 - f) ^ 1.3 end
			go.set_scale(v3(r, q.sy and q.sy * (q.beam and (1 - f * 0.6) or 1) or r, 1), q.o.id)
			models.tint(q.o, v4(q.c.x, q.c.y, q.c.z, q.a * a))
		end
	end
	for i = #coins, 1, -1 do
		local q = coins[i]
		q.t = q.t + dt
		q.vy = q.vy - 16 * dt
		q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
		go.set_position(v3(q.x, q.y, 1), q.o.id)
		go.set_rotation(vmath.quat_rotation_y(q.t * 9 + i), q.o.id)
		if q.t > 1.6 then models.give(q.o) table.remove(coins, i) end
	end
	trails.update(t, 0.36)
end

--- The ribbon behind something that flies: its direction, half of the width, colour (nil: it fades out).
function M.ribbon(key, x, y, vx, vy, w, c, t)
	local d = sqrt(vx * vx + vy * vy) + 1e-6
	trails.feed(key, x, y, 0.1, -vy / d * w, vx / d * w, c, t)
end
return M
