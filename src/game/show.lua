-- What a battle looks and sounds like: turns the events of src/sim/battle.lua into movement, light, sound and words on the screen.
local models = require("src.view.models")
local cam = require("src.view.cam")
local fx = require("src.view.fx")
local isle = require("src.view.isle")
local crewv = require("src.view.crewv")
local themes = require("src.data.themes_db")
local app = require("src.app")
local audio = require("src.platform.audio")
local M = { isles = {} }
local v3, v4 = vmath.vector3, vmath.vector4
local rot_y, rot_z = vmath.quat_rotation_y, vmath.quat_rotation_z
local sin, cos, max, min, abs, pi = math.sin, math.cos, math.max, math.min, math.abs, math.pi
local shells, stuck, things = {}, {}, {}
local FIRE, WHITE, ICE, GOLD, DUST = v4(1, 0.66, 0.25, 1), v4(1, 1, 1, 1), v4(0.55, 0.88, 1, 1), v4(1, 0.84, 0.35, 1), v4(0.95, 0.92, 0.86, 1)
local MAT = { wood = v4(0.86, 0.62, 0.38, 1), stone = v4(0.74, 0.78, 0.88, 1), steel = v4(0.70, 0.78, 0.92, 1), rubber = v4(1, 0.55, 0.76, 1) }
local RING = { x2 = v4(1, 0.80, 0.20, 1), x3 = v4(1, 0.45, 0.75, 1), fire = v4(1, 0.42, 0.15, 1), giant = v4(0.55, 0.85, 0.30, 1), fast = v4(0.35, 0.80, 1, 1) }
-- shells: size, how they turn (true: along the way, a number: spins)
local LOOK = { bomb = { 1.05, 5 }, needle = { 1.15, true }, dart = { 1.05, true }, drill = { 1.05, true }, egg = { 1.0, 7 }, chick = { 0.95, 4 }, bubble = { 1.05, 1 }, bottle = { 1.0, 9 }, barrel = { 1.05, 5 }, snow = { 1.05, 6 }, icicle = { 1, true }, log = { 0.95, 9 }, sticky = { 1.05, 5 },
	spark = { 1.0, 9 }, rocket = { 1.0, true }, shell = { 1.1, 0 }, wave = { 1.5, true }, flare = { 1.0, true }, void = { 1.05, 2 }, meteor = { 1.05, true }, shot = { 1.0, 0 }, ember = { 0.8, 0 } }
local LAUNCH = { bomb = "cannon", needle = "bow", dart = "bow", drill = "launch", bottle = "launch", rocket = "fire", spark = "zap", wave = "magic", void = "magnet", meteor = "fire", flare = "launch", bubble = "pop" }
local BLAST = { bomb = "boom", drill = "boom", barrel = "boom", rocket = "boom", sticky = "boom", powder = "boom", meteor = "fire", bottle = "fire", ember = "burn", snow = "freeze", icicle = "ice", void = "quake", wave = "magic", needle = "hit", dart = "hit", egg = "crumbs", chick = "pop", spark = "zap", bubble = "jelly", log = "hit_big", shell = "hit_big", shot = "cannon", flare = "pop" }

-- ================================================================ THE STAGE
--- F: src/game/fight.lua
function M.start(F)
	M.stop()
	local B = F.B
	local th = themes[F.cfg.place or "meadow"]
	M.isles[1] = isle.new(B.sides[1], F.cfg.look1 or "i_meadow", 1)
	M.isles[2] = isle.new(B.sides[2], F.cfg.look2 or th.isle, 2)
	for _, u in ipairs(B.units) do crewv.add(u, M.isles[u.team]) end
	for i, o in ipairs(B.sky) do
		local q = { d = o, x = o.x, y = o.y, k = 1, hit = 0, all = {} }
		local function put(name, x, y, s)
			local m = models.new(name, v3(x, y, 0), nil, v3(s or 1))
			q.all[#q.all + 1] = m
			return m
		end
		if o.t == "ring" then q.o = put("ring_" .. o.kind, o.x, o.y, o.r) models.paint(q.o, RING[o.kind], RING[o.kind]) q.s = o.r
		elseif o.t == "gift" then q.o = put("gift_" .. o.kind, o.x, o.y, 1.05) q.s = 1.05
		elseif o.t == "rock" then q.o = put("boulder", o.x, o.y, o.r * 1.15) q.s = o.r * 1.15
		elseif o.t == "vent" then q.o = put("fan", o.x, -3.6, o.w * 0.55) q.s = o.w * 0.55 q.fan = true models.anim(q.o, v4(9, 0, 0, 1))
		elseif o.t == "cloud" then q.o = put("storm", o.x, o.y, o.r * 0.78) q.s = o.r * 0.78
		elseif o.t == "gate" then
			for n = 1, 2 do
				local m = put("portal", n == 1 and o.x or o.x2, n == 1 and o.y or o.y2, 0.95)
				local c = n == 1 and v4(1, 0.62, 0.2, 1) or v4(0.35, 0.75, 1, 1)
				models.paint(m, c, c) models.anim(m, v4(n == 1 and 2.4 or -2.4, 0, 0, 0))
				if n == 1 then q.o = m else q.o2 = m end
			end
			q.s = 0.95
		end
		things[i] = q
	end
	M.on = true
end

function M.stop()
	if not M.on then return end
	M.on = false
	for _, q in pairs(shells) do models.give(q.o) end
	for _, q in pairs(stuck) do models.give(q.o) end
	for _, q in pairs(things) do for _, m in ipairs(q.all) do models.delete(m) end end
	shells, stuck, things = {}, {}, {}
	crewv.clear()
	for _, s in pairs(M.isles) do s:delete() end
	M.isles = {}
	fx.clear()
	M.dome = nil
end

local function unit(n) return crewv.list[n] end
--- Where a point of an island is on the screen now: the island sways.
local function world(t, x, y) local s = M.isles[t] if s then local a, b = s:world(x, y) return a, b end return x, y end
local function near(x) return x < 0 and 1 or 2 end

-- =============================================================== THE EVENTS
local E = {}
function E.turn(e, F) F.turn(e) app.tell("turn", e.team, e.round) audio.play("turn", e.team == 1 and 1.1 or 0.85) end
function E.skip(e) app.tell("banner", "skip", e.team) end
function E.wind(e) app.tell("wind", e.v) end
function E.rage(e) app.tell("rage", e.team) audio.play("charge") end
function E.salvo(e, F) app.tell("banner", "salvo", e.team) audio.play("luck") cam.punch(1) F.stats_salvo(e.team) end
function E.shoot(e)
	local q = unit(e.u)
	if q then q:shoot() end
	local x, y = world(q.u.team, e.x, e.y)
	audio.play("launch", 0.9 + 0.25 * e.p)
	fx.play("dust", x, y, 0.5, DUST)
	cam.shake(0.10)
end
function E.turret(e)
	local s = M.isles[e.t]
	local q = s.blocks[s.side:at(e.c, e.r)]
	if q then q.vk = q.vk - 6 q.hit = 0.6 end
	fx.play("dust", e.x, e.y + 0.4, 0.5, DUST)
	audio.play("cannon", 1.25, 0.7)
end
function E.shell(e)
	local l = LOOK[e.k] or LOOK.shot
	local o = models.take("s_" .. e.k)
	models.tint(o, WHITE) models.tint(o, v4(1, 1, 1, 0))
	shells[e.n] = { o = o, l = l, t = 0, s = l[1] * (e.scale or 1), k = e.k, c = e.u and crewv.color[unit(e.u).u.key] or (e.team == 1 and isle.TEAM[1] or isle.TEAM[2]), x = e.x, y = e.y, team = e.team }
	go.set_position(v3(e.x, e.y, 0.2), o.id)
	if LAUNCH[e.k] then audio.play(LAUNCH[e.k], 1, 0.7) end
end
function E.done(e) local q = shells[e.n] if q then models.give(q.o) shells[e.n] = nil end end
function E.miss(e) if e.shield then return end app.tell("miss", e.x, max(-3, e.y)) audio.play("fall", 1.2, 0.5) end
function E.trick(e)
	fx.play("sparkle", e.x, e.y, 0.9)
	fx.wave(e.x, e.y, 1.3, GOLD, 0.3)
	audio.play("cast", 1.2)
	app.tell("trick", e.u, e.k)
end
function E.boom(e, F)
	local x, y = world(near(e.x), e.x, e.y)
	local r = e.r
	local k = e.k
	if k == "wave" then fx.wave(x, y, r * 1.5, v4(0.75, 0.45, 1, 1), 0.45, 0.5) fx.play("magic", x, y, 0.8)
	elseif k == "snow" or k == "icicle" then fx.play("ice", x, y, r * 0.75) fx.wave(x, y, r * 1.4, ICE, 0.4) fx.glow(x, y, r * 1.6, ICE)
	elseif k == "void" then fx.play("quake", x, y, r * 0.6, v4(0.8, 0.4, 1, 1)) fx.wave(x, y, r * 1.7, v4(0.9, 0.5, 1, 1), 0.5, 0.5) fx.glow(x, y, r * 2, v4(0.8, 0.5, 1, 1), 0.4)
	elseif k == "needle" or k == "dart" or k == "flare" or k == "ember" then fx.play("hit", x, y, 0.55 + r * 0.25) fx.glow(x, y, r * 1.4, FIRE, 0.2)
	else
		fx.play("boom", x, y, 0.36 + r * 0.30)
		fx.wave(x, y, r * 1.35, FIRE, 0.36)
		fx.glow(x, y, r * 2.1, FIRE, 0.28)
	end
	if k == "bottle" or k == "meteor" then fx.play("flame", x, y, r * 0.6) end
	audio.play(BLAST[k] or "boom", (e.big and 0.85 or 1.0) + 0.1 * (1.6 - min(2.2, r)), 0.6 + 0.25 * r)
	cam.shake(min(0.75, 0.12 + 0.20 * r + (e.big and 0.15 or 0)))
	F.hold(min(0.085, 0.02 + 0.028 * r))
end
function E.pierce(e) fx.play("hit", e.x, e.y, 0.7) audio.play("saw", 1.3) cam.shake(0.12) end
function E.boing(e) local s = M.isles[e.t] local q = s.blocks[s.side:at(e.c, e.r)] if q then q.vk = 9 end fx.wave(e.x, e.y, 1.0, MAT.rubber, 0.3) audio.play("jelly") end
function E.roll(e) audio.play("wall", 0.8) end
function E.stick(e)
	local q = shells[e.n]
	if q then shells[e.n] = nil stuck[e.n] = q q.x, q.y = e.x, e.y q.t = 0 end
	audio.play("jelly", 0.8)
end
function E.hole(e) fx.hole(e.x, e.y, e.r, e.time + 0.1) audio.play("magnet") cam.shake(0.3) end
function E.bolt(e, F) fx.bolt(e.x, e.y + 0.6) audio.play("thunder") cam.shake(0.6) cam.punch(0.8) F.hold(0.05) end
function E.squad(e) audio.play("portal") app.tell("banner", "squad", e.team) end

function E.crack(e)
	local s = M.isles[e.t]
	local b = s.side:at(e.c, e.r)
	if b then s:crack(b, e.v) end
	if e.v >= 12 then app.tell("num", e.x, e.y + 0.25, e.v, e.key == "heart" and "heart" or "block") end
	if e.key == "heart" then app.tell("heart", e.t) audio.play("bump", 1.3) fx.play("shield", e.x, e.y, 0.6)
	elseif e.key == "wood" then audio.play("knock", 1, 0.7) elseif e.key == "steel" then audio.play("block", 1, 0.6) else audio.play("wall", 1, 0.6) end
end
function E.smash(e, F)
	local s = M.isles[e.t]
	local x, y = world(e.t, e.x, e.y)
	local c = MAT[e.key] or GOLD
	for b, q in pairs(s.blocks) do if b.hp <= 0 and not b.fall and b.c == e.c and b.r == e.r and b.key == e.key and not q.free then s:lose(b) end end
	s:walls()
	if e.key == "wood" or e.key == "medbay" or e.key == "workshop" then fx.play("wood", x, y, 0.75) elseif e.key == "steel" then fx.play("block", x, y, 0.8) fx.play("hit", x, y, 0.8) else fx.play("crumbs", x, y, 0.75) end
	fx.play("dust", x, y, 0.75, c)
	audio.play(e.key == "wood" and "crumbs" or e.key == "steel" and "blade" or "ice_break", 0.95, 0.9)
	cam.shake(0.14)
	if e.t == 2 then F.stat("blocks") end
end
function E.heart(e, F)
	local s = M.isles[e.t]
	local x, y = world(e.t, e.x, e.y)
	fx.play("bloom", x, y, 1.5) fx.play("sparkle", x, y, 1.6)
	fx.wave(x, y, 6, v4(0.5, 0.95, 1, 1), 0.7, 0.5) fx.glow(x, y, 7, v4(0.6, 0.95, 1, 1), 0.6)
	cam.shake(1) cam.punch(1)
	audio.play("final") audio.play("shield_break")
	F.slow(0.25, 0.9)
	s:sink()
	app.tell("banner", "heart", e.t)
end
function E.drop(e) audio.play("crumbs", 0.75, 0.6) end
function E.land(e)
	local x, y = world(e.t, e.x, e.y)
	fx.play("dust", x, y, 0.7 + 0.07 * e.n, DUST)
	audio.play("land", 1.1 - 0.03 * e.n, 0.6 + 0.06 * e.n)
	cam.shake(min(0.5, 0.06 * e.n * min(1.5, e.v / 5)))
end
function E.lean(e, F) audio.play("quake", 1.1, 0.8) cam.shake(0.25) if e.n >= 4 then F.slow(0.55, 0.7) app.tell("word", e.x, e.y + 1.5, "timber") end end
function E.loose() end
function E.clack(e) audio.play("knock", 1, min(1, e.v / 12)) fx.play("dust", e.x, e.y, 0.3, MAT[e.key] or DUST) end
function E.crumble(e) fx.play("crumbs", e.x, e.y, 0.55) fx.play("dust", e.x, e.y, 0.5, MAT[e.key] or DUST) end
function E.lost() end
function E.fire(e) local x, y = world(e.t, e.x, e.y) fx.play("flame", x, y, 0.5) audio.play("burn") end
function E.fix(e)
	local s = M.isles[e.t]
	local b = s.side:at(e.c, e.r)
	if b then s:crack(b, 0) local q = s.blocks[b] if q then q.flash, q.vk = 0.5, 3 end end
	local x, y = world(e.t, e.x, e.y)
	fx.play("heal", x, y, 0.45)
	if not e.all then audio.play("block", 1.4, 0.6) app.tell("num", e.x, e.y + 0.3, "+" .. e.v, "heal") else audio.play("heal") end
end
function E.dome(e, F) audio.play(e.on and "shield" or "shield_break") if not e.on then app.tell("banner", "dome", e.t) end end
function E.shield(e)
	local x, y = world(e.t, e.x, e.y)
	fx.play("shield", x, y, 0.9) fx.wave(x, y, 1.6, ICE, 0.35)
	audio.play("block", 0.8) cam.shake(0.15)
	M.dome_hit = 1
end
function E.slide() audio.play("wall", 0.7) end
function E.storm() app.tell("banner", "storm") audio.play("thunder") end

function E.hurt(e)
	local q = unit(e.u)
	if not q then return end
	q:hit(min(1.6, 0.5 + e.v / 60))
	local x, y = q:mid()
	app.tell("num", x, y + 0.6, e.v, e.k == "fire" and "fire" or e.k == "crit" and "crit" or q.u.team == 1 and "mine" or "foe")
	fx.play("hit", x, y, 0.55)
	audio.play("hit", 1.1)
	app.tell("hp", e.u)
end
function E.heal(e) local q = unit(e.u) if q then local x, y = q:mid() fx.play("heal", x, y, 0.55) app.tell("num", x, y + 0.6, "+" .. e.v, "heal") audio.play("heal") app.tell("hp", e.u) end end
function E.ko(e, F)
	local q = unit(e.u)
	local x, y = q:mid()
	q:die(e.k)
	app.tell("hp", e.u)
	if e.k ~= "sky" then fx.play("die", x, y, 0.9, crewv.color[q.u.key]) fx.wave(x, y, 2.2, crewv.color[q.u.key], 0.4) end
	audio.play("ko")
	cam.shake(0.35)
	F.hold(0.07)
	if e.last then F.slow(0.3, 0.8) end
	if q.u.team == 2 then F.stat("kos") end
	app.tell("ko", e.u, e.k)
end
function E.fly() end
function E.gone(e, F) if unit(e.u).u.team == 2 then F.stat("fallen") end audio.play("fall") app.tell("word", e.x, -2.2, "splash") fx.play("dust", e.x, -6, 1.4, WHITE) end
function E.stand(e) local q = unit(e.u) if q then q:squash(min(6, 2 + e.h * 1.5)) if e.h > 0.6 then local x, y = q:mid() fx.play("dust", x, y - 0.45, 0.45, DUST) audio.play("land", 1.2, 0.6) end end end
function E.ice(e) local q = unit(e.u) if q then local x, y = q:mid() fx.play("ice", x, y, 0.7) app.tell("num", x, y + 0.8, "", "ice") end audio.play("freeze") end
function E.thaw(e) local q = unit(e.u) if q then local x, y = q:mid() fx.play("ice", x, y, 0.5) end audio.play("ice") end
function E.alight(e) audio.play("burn") end

function E.ring(e, F)
	if F.B.team == 1 then F.stat("rings") end
	local q = things[e.i]
	if q then q.hit = 1 end
	fx.play("sparkle", e.x, e.y, 1.1) fx.wave(e.x, e.y, 2.0, RING[e.k], 0.35)
	audio.play("combo", 1.1)
	app.tell("word", e.x, e.y + 1.4, "ring_" .. e.k)
end
function E.gift(e)
	local q = things[e.i]
	if q then q.gone = true for _, m in ipairs(q.all) do go.set_position(v3(0, -300, 0), m.id) end end
	fx.play("confetti", e.x, e.y, 0.7) fx.play("burst", e.x, e.y, 0.7, GOLD)
	audio.play("take") audio.play("pop")
	if e.k == "coins" then fx.coins(e.x, e.y, 6) audio.play("coins") end
	app.tell("word", e.x, e.y + 1, "gift_" .. e.k)
end
function E.rock(e)
	local q = things[e.i]
	fx.play("crumbs", e.x, e.y, 1)
	if q then q.hit = 1 if e.gone then q.gone = true go.set_position(v3(0, -300, 0), q.o.id) fx.play("dust", e.x, e.y, 1.4, MAT.stone) audio.play("ice_break") end end
end
function E.gate(e) fx.play("magic", e.x, e.y, 0.8) audio.play("portal") end
function E.over(e, F) F.over(e) end
function E.reheart(e)
	local s = M.isles[e.t]
	s:rise()
	local b = s.side.heart
	b.fall = nil
	if s.blocks[b] then s.blocks[b].free = nil end
	s:sync()
	local x, y = world(e.t, e.x, e.y)
	fx.play("bloom", x, y, 1.4) fx.wave(x, y, 5, ICE, 0.7)
end
function E.back(e) local q = unit(e.u) if q then q:back() fx.play("spawn", e.x, e.y + 0.5, 0.8, isle.TEAM[1]) end audio.play("reborn") app.tell("hp", e.u) end

function M.events(list, F) for _, e in ipairs(list) do local f = E[e.e] if f then f(e, F) end end end

-- ================================================================ EVERY FRAME
--- dt: time of the picture, q: time of the battle (stands still at a blow).
function M.update(dt, q, t, F)
	if not M.on then return end
	local B = F.B
	-- which pieces fly loose
	for _, s in pairs(M.isles) do for _, z in pairs(s.blocks) do z.was_free, z.free = z.free, nil end end
	for _, p in ipairs(B.loose) do
		local s = M.isles[p.s.t]
		local z = s.blocks[p.b]
		if z then z.free = p end
	end
	for _, s in pairs(M.isles) do
		for b, z in pairs(s.blocks) do if z.was_free and not z.free then s:lose(b) end end
		s:update(dt, t, B)
	end
	for n, z in pairs(shells) do z.live = nil end
	for _, p in ipairs(B.shots) do
		local z = shells[p.n]
		if z then
			z.live = true
			z.t = z.t + q
			local l = z.l
			local a = p.roll and p.a or l[2] == true and p.a or -z.t * l[2] * (p.vx > 0 and 1 or -1)
			z.x, z.y = p.x, p.y
			local s = z.s * (p.scale or 1) * min(1, 0.4 + z.t * 6)
			go.set_position(v3(p.x, p.y, 0.25), z.o.id)
			go.set_rotation(rot_z(a), z.o.id)
			go.set_scale(v3(s), z.o.id)
			if not p.roll then
				local c = p.fire and FIRE or z.c
				fx.ribbon("s" .. p.n, p.x, p.y, p.vx, p.vy, 0.13 * s, v4(c.x, c.y, c.z, 0.85), t)
			end
			if p.fire then z.puff = (z.puff or 0) + q if z.puff > 0.07 then z.puff = 0 fx.play("crumbs", p.x, p.y, 0.16, nil, 0) end end
		end
	end
	for n, z in pairs(stuck) do
		local o
		for _, w in ipairs(B.stuck) do if w.n == n then o = w end end
		if not o then models.give(z.o) stuck[n] = nil
		else
			z.t = z.t + dt
			local x, y = o.x, o.y
			if o.hold then local u = B.units[o.hold] x, y = u.x, u.y + 0.5 end
			x, y = world(near(x), x, y)
			go.set_position(v3(x, y, 0.45), z.o.id)
			go.set_scale(v3(z.s * (1.05 + 0.12 * sin(z.t * 8))), z.o.id)
			go.set(z.o.url, "tint.w", 0.25 + 0.25 * sin(z.t * 8))
		end
	end
	for i, z in ipairs(things) do
		if not z.gone then
			local d = z.d
			local k = 1 - math.exp(-dt * 3)
			z.x, z.y = z.x + (d.x - z.x) * k, z.y + (d.y - z.y) * k
			z.hit = max(0, z.hit - dt * 3)
			local s = z.s * (1 + 0.22 * sin(z.hit * 9) * z.hit)
			local y = z.y + (z.fan and -z.y - 3.6 or sin(t * 1.1 + i * 2) * (d.t == "ring" and 0.05 or 0.10))
			go.set_position(v3(z.x, y, d.t == "ring" and -0.1 or 0), z.o.id)
			go.set_scale(v3(s), z.o.id)
			if d.t == "ring" then go.set_rotation(rot_y(0.34 * sin(t * 0.9 + i)), z.o.id) end
			if d.t == "gate" then go.set_position(v3(d.x2, d.y2 + sin(t + 2) * 0.05, 0), z.o2.id) end
			if z.fan then
				z.gust = (z.gust or 0) + dt
				if z.gust > 0.22 then z.gust = 0 local gx = d.x + (math.random() - 0.5) * d.w fx.flat({ kind = 16, x = gx, y = -1.6 + math.random() * 6, r0 = 0.9, sy = 0.07, len = 1.8, w = 0.2, p = gx, turn = rot_z(pi / 2), life = 0.5, c = v4(0.85, 0.95, 1, 1), a = 0.5, beam = true, z = -0.4 }) end
			end
		end
	end
	-- the domes
	M.dome_hit = max(0, (M.dome_hit or 0) - dt * 3)
	for t_ = 1, 2 do
		local s = B.sides[t_]
		for i, b in ipairs(s.shield > 0 and not s.fallen and s:find("dome") or {}) do
			M.pulse = (M.pulse or 0) + dt
			local x, y = world(t_, s:cx(b.c), s:cy(b.r))
			M.shells_of = M.shells_of or {}
			local key = t_ * 10 + i
			local m = M.shells_of[key]
			if not m then m = models.take("light") models.anim(m, v4(10, 0, 1, 0)) M.shells_of[key] = m end
			m.seen = true
			go.set_position(v3(x, y, 0.7), m.id)
			go.set_scale(v3(b.d.r), m.id)
			models.tint(m, v4(0.50, 0.86, 1, 0.55 + 0.45 * M.dome_hit + 0.08 * sin(t * 3)))
		end
	end
	for k, m in pairs(M.shells_of or {}) do if m.seen then m.seen = nil else models.give(m) M.shells_of[k] = nil end end
	-- the crew
	for n, z in pairs(crewv.list) do
		local on = B.phase == "aim" and F.unit and F.unit.n == n
		z:update(dt, t, on, on and F.pull() or nil)
	end
end
--- The dome lives in the pool: give it back with everything else.
function M.clean() for k, m in pairs(M.shells_of or {}) do models.give(m) M.shells_of[k] = nil end end
return M
