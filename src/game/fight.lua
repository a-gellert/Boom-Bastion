-- A battle from the first look to the last blow: time, turns, the computer, the hand of the player, the camera. What it looks like is in show.lua.
local Battle = require("src.sim.battle")
local Shots = require("src.sim.shots")
local AI = require("src.sim.ai")
local cam = require("src.view.cam")
local aimv = require("src.view.aim")
local crewv = require("src.view.crewv")
local isle = require("src.view.isle")
local scene = require("src.view.scene")
local fx = require("src.view.fx")
local show = require("src.game.show")
local app = require("src.app")
local audio = require("src.platform.audio")
local portal = require("src.platform.portal")
local M = { speed = 1, auto = false, direct = false }
local v4 = vmath.vector4
local sqrt, min, max, exp, abs, sin, cos, pi, atan2 = math.sqrt, math.min, math.max, math.exp, math.abs, math.sin, math.cos, math.pi, math.atan2
local now = function() return socket and socket.gettime() or os.clock() end
local FULL, DEAD = 0.30, 0.035 -- how far the finger goes for a full shot, in heights of the screen
local S = {}
M.S = S

--- cfg: what src/sim/battle.lua needs and { mode, place, look1, look2, skill, two, far, name }
function M.start(cfg)
	M.stop()
	M.cfg = cfg
	M.B = Battle.new(cfg)
	M.on, M.paused = true, false
	S.t, S.state, S.wait, S.stop, S.slow, S.slow_t, S.salvo, S.aim, S.ai, S.end_t, S.told = 0, "intro", 0, 0, 1, 0, false, nil, nil, nil, nil
	S.n, S.revived, S.stats = 0, nil, { kos = 0, blocks = 0, salvo = 0, tricks = 0, rings = 0, fallen = 0 }
	M.unit = nil
	scene.show(cfg.place or "meadow")
	show.start(M)
	M.B:drain()
	M.view(true)
	-- first the island of the enemy, then both
	local s = M.B.sides[2]
	cam.focus((s.left + s.right) / 2, s.y + 2.2, 10.5, 1, 50)
	cam.state.zk = 1
end
function M.stop()
	if not M.on then return end
	M.on = false
	aimv.hide() aimv.ring(0, 0, 0, nil, false)
	show.clean()
	show.stop()
	M.B, M.unit = nil, nil
	cam.relax()
end

--- Both islands in the free part of the screen.
function M.view(snap)
	local B = M.B
	if not B then return end
	local a, b = B.sides[1], B.sides[2]
	local top = 7.4
	for t = 1, 2 do local s = B.sides[t] for r = 14, 1, -1 do local any = false for c = 1, s.W do if s:at(c, r) then any = true end end if any then top = max(top, s.y + r + 1.6) break end end end
	cam.frame(a.left - 0.7, b.right + 0.7, min(a.y, b.y) - 2.4, top, M.free and M.free() or { 0, 1, 0.16, 0.90 }, snap)
end

--- 1: the player on the left, 2: the enemy
function M.mine() local B = M.B return B and B.phase == "aim" and S.state == "play" and (B.team == 1 or M.cfg.two) and not (M.auto and B.team == 1 and not M.cfg.two) end
function M.can_salvo() return M.B and M.B.rage[M.B.team] >= 100 end
function M.toggle_salvo()
	if not M.mine() or not M.can_salvo() then return false end
	S.salvo = not S.salvo
	audio.play(S.salvo and "charge" or "back")
	return true
end
function M.pick(u)
	if not M.mine() or not M.B:ready(u) then return false end
	if M.unit ~= u then M.unit = u S.trace = nil local q = crewv.list[u.n] if q then q:hop(2.6) end audio.play("pop", 1.1, 0.6) app.tell("pick", u.n) end
	return true
end
--- How far the shot is drawn, for the one who shoots.
function M.pull() return S.aim and S.aim.p or 0 end

-- calls of show.lua
function M.hold(v) S.stop = max(S.stop, v) end
function M.slow(k, t) S.slow, S.slow_t = k, t end
function M.stat(k) S.stats[k] = (S.stats[k] or 0) + 1 end
function M.stats_salvo(t) if t == 1 then S.stats.salvo = S.stats.salvo + 1 end end
function M.turn(e)
	S.wait, S.ai, S.ready, S.choice, S.aim, S.trace, S.salvo = 0.45, nil, nil, nil, nil, nil, false
	local l = M.B:crew_ready()
	-- the one who has not shot for the longest time
	table.sort(l, function(a, b) if (a.last or 0) ~= (b.last or 0) then return (a.last or 0) < (b.last or 0) end return a.n < b.n end)
	M.unit = l[1]
	if M.unit then app.tell("pick", M.unit.n) end
	cam.relax(3)
	M.view()
end
function M.over(e)
	S.state, S.end_t, S.how = "end", 0, e.how
	audio.play("final")
	for _, q in pairs(crewv.list) do if q.u.alive and q.u.team == e.winner then q:cheer() end end
end

-- ================================================================== THE HAND
local function drag(px, py)
	local dx, dy = (S.sx - px) / cam.h, (S.sy - py) / cam.h
	if M.direct then dx, dy = -dx, -dy end
	local d = sqrt(dx * dx + dy * dy)
	if d < DEAD then S.aim = { a = S.aim and S.aim.a or 0.7, p = 0 } return end
	local dir = M.B.team == 1 and 1 or -1
	local a = atan2(dy, dx * dir)
	if a < -1.35 then a = a < -pi / 2 - 0.4 and 1.5 or -1.35 elseif a > 1.52 then a = 1.52 end
	S.aim = { a = a, p = min(1, (d - DEAD * 0.5) / (FULL - DEAD * 0.5)) }
	S.trace = nil
end
--- The press: true when it was taken.
function M.down(px, py)
	local B = M.B
	if M.paused or not B then return false end
	if B.phase == "fly" and (B.team == 1 or M.cfg.two) and #B.shots > 0 and not B.waking then
		local x, y = cam.plane(px, py)
		if B:tap(x, y) then S.stats.tricks = S.stats.tricks + 1 fx.wave(x, y, 0.8, v4(1, 1, 1, 1), 0.25) end
		return false
	end
	if not M.mine() then return false end
	S.sx, S.sy, S.drag = px, py, true
	S.aim = nil
	-- a touch of a beast of the crew takes it
	for _, u in ipairs(B.units) do
		if u.alive and u.team == B.team then
			local q = crewv.list[u.n]
			local wx, wy = q:mid()
			local x, y, k = cam.project(wx, wy, 0)
			if abs(px - x) < 0.62 * k and abs(py - y) < 0.75 * k then M.pick(u) break end
		end
	end
	audio.play("aim")
	return true
end
function M.move(px, py) if S.drag and M.mine() then drag(px, py) end end
function M.up(px, py, lost)
	if not S.drag then return end
	S.drag = false
	if lost or not M.mine() then S.aim = nil return end
	drag(px, py)
	if S.aim and S.aim.p > 0.03 then M.fire(S.aim.a, S.aim.p) else S.aim = nil end
end
--- Keys: turn the line, strength, shot.
function M.key(turn, more, shoot)
	if M.paused then return end
	if shoot and M.B and M.B.phase == "fly" then if M.B.team == 1 or M.cfg.two then if M.B:tap() then S.stats.tricks = S.stats.tricks + 1 end end return end
	if not M.mine() then return end
	local a = S.aim
	if not a or a.p == 0 then a = { a = 0.7, p = 0.8 } S.aim = a end
	if turn ~= 0 then a.a = max(-1.2, min(1.5, a.a + turn * (M.B.team == 1 and 1 or -1))) S.trace = nil end
	if more ~= 0 then a.p = max(0.1, min(1, a.p + more)) S.trace = nil end
	if shoot then M.fire(a.a, a.p) end
end

function M.fire(a, p)
	local B, u = M.B, M.unit
	if not u then return end
	if not B:shoot(u, a, p, S.salvo and M.can_salvo()) then return end
	u.last = B.turn
	S.aim, S.trace, S.drag, S.salvo = nil, nil, false, false
	S.n = S.n + 1
	aimv.hide()
	if S.n == 1 then portal.gameplay_start() end
	app.tell("shot", B.team)
end

-- ============================================================== THE COMPUTER
local function think(dt)
	local B = M.B
	if not S.ai then S.ai = AI.new(B, B.team == 1 and 0.8 or M.cfg.skill or 0.4, (M.cfg.seed or 1) + B.turn) S.ai_t = 0 end
	S.ai_t = S.ai_t + dt * M.speed
	if not S.ready then
		local t0 = now()
		repeat S.ready = S.ai:think(60) until S.ready or now() - t0 > 0.007
		return
	end
	if S.ai_t < 0.5 then return end
	if not S.choice then
		local u, a, p, salvo, tap = S.ai:choice()
		S.choice = { u = u, a = a, p = p, tap = tap, t = 0 }
		S.salvo = salvo and M.can_salvo()
		if M.unit ~= B.units[u] then M.unit = B.units[u] local q = crewv.list[u] if q then q:hop(2.2) end app.tell("pick", u) end
	end
	local q = S.choice
	q.t = q.t + dt * M.speed
	local k = min(1, q.t / 0.55)
	k = k * k * (3 - 2 * k)
	S.aim = { a = q.a + (1 - k) * 0.5 * (B.turn % 2 == 0 and 1 or -1), p = q.p * (0.2 + 0.8 * k) }
	S.trace = nil
	if k >= 1 and q.t > 0.8 then
		S.tap = q.tap
		M.fire(q.a, q.p)
	end
end
local function trick()
	local B = M.B
	local p = B.shots[1]
	if S.tap and p and p.t > 0.12 and (p.team == 1 and p.x >= S.tap or p.team == 2 and p.x <= S.tap) then S.tap = nil B:tap() end
end

-- the camera goes with the shell and stays where it has struck
local function follow()
	local B = M.B
	if B.phase ~= "fly" or S.state ~= "play" then return end
	local n, x, y = 0, 0, 0
	for _, p in ipairs(B.shots) do n, x, y = n + 1, x + p.x, y + p.y end
	if n > 0 and not B.waking then
		x, y = x / n, y / n
		local H = cam.base.h
		cam.focus(x + (B.team == 1 and 1 or -1) * H * 0.10, max(1.6, y * 0.8 + 0.6), H * 0.74, 0.85, 3.2)
		S.last = { x = x, y = y }
	elseif S.last and (#B.falls > 0 or #B.loose > 0) then
		cam.focus(S.last.x, max(2, S.last.y * 0.6 + 1), cam.base.h * 0.62, 0.8, 3)
	end
end

-- ==================================================================== FRAME
local LINE = { v4(1, 1, 1, 1), v4(1, 0.52, 0.45, 1) }
local HOT = v4(1, 0.70, 0.20, 1)
function M.update(dt)
	if not M.on then return end
	local B = M.B
	if M.paused then dt = 0 end
	S.t = S.t + dt
	local t = S.t
	-- time: stands still for a moment at every blow, goes slowly at the last one
	local q = dt * M.speed
	if S.stop > 0 then S.stop = S.stop - dt q = 0 end
	if S.slow_t > 0 then S.slow_t = S.slow_t - dt q = q * S.slow if S.slow_t <= 0 then S.slow = 1 end end
	if S.state == "intro" then
		for _, z in pairs(crewv.list) do if z.k < 0.9 then z.vk = z.vk + dt * 40 end end
		if t > 1.25 and not S.back then S.back = true cam.relax(2.4) end
		if t > 2.0 then
			S.state, S.back = "play", nil
			B:begin()
			app.tell("begin")
		end
	elseif S.state == "play" then
		if B.phase == "aim" and dt > 0 then
			if not M.mine() and S.stop <= 0 then if S.wait > 0 then S.wait = S.wait - dt else think(dt) end end
		elseif B.phase == "fly" then
			B:update(q)
			trick()
			follow()
		end
	elseif S.state == "end" then
		S.end_t = S.end_t + dt
		if S.end_t > 2.6 and not S.told then S.told = true app.send("battle_over", B.winner) end
	end
	show.events(B:drain(), M)
	local u, a = M.unit, S.aim
	if B.phase == "aim" and u and S.state == "play" then
		local z = crewv.list[u.n]
		local wx, wy = z:mid()
		aimv.ring(wx, wy, t, S.salvo and HOT or isle.TEAM[B.team], true)
		if a and a.p > 0 then
			if not S.trace then
				local far = B.team == 1 and (M.cfg.far or 0.85) or M.cfg.two and 0.85 or 0.35
				S.trace = Shots.trace(B, u, a.a, a.p, far, 2)
			end
			aimv.draw(S.trace, S.salvo and HOT or LINE[B.team], t, 1)
		else aimv.hide() end
	else aimv.hide() aimv.ring(0, 0, t, nil, false) end
	show.update(dt, q, t, M)
end

--- Once a battle: the heart is whole again, two of the crew are back.
function M.revive()
	M.B:revive(1)
	S.state, S.end_t, S.told, S.revived = "play", nil, nil, true
	show.events(M.B:drain(), M)
	for _, q in pairs(crewv.list) do q.glad = nil end
end
return M
