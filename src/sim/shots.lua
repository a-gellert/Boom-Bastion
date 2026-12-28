-- Shells: how each of them flies, what it does when it hits and when the player touches the screen.
-- What a shell can do is written in src/data/crew_db.lua, `shot`.
local M = {}
local sqrt, abs, max, min, floor, cos, sin, pi, atan2 = math.sqrt, math.abs, math.max, math.min, math.floor, math.cos, math.sin, math.pi, math.atan2
local PR = 0.17

local function add(B, p)
	B.shot_n = (B.shot_n or 0) + 1
	p.n = B.shot_n
	p.t, p.a = 0, 0
	p.hits = {}
	B.shots[#B.shots + 1] = p
	B:emit({ e = "shell", n = p.n, k = p.k, u = p.u and p.u.n, team = p.team, x = p.x, y = p.y, scale = p.scale or 1 })
	return p
end

--- Where the shell leaves the hand.
function M.muzzle(u, a) return u.x + cos(a) * (u.team == 1 and 0.35 or -0.35), u.y + 0.62 + sin(a) * 0.2 end
function M.speed(B, u, power) return B.SPEED * (0.24 + 0.76 * power) * (u.d.shot.speed or 1) end

function M.fire(B, u, angle, power, k)
	local s = u.d.shot
	local dir = u.team == 1 and 1 or -1
	local v = M.speed(B, u, power)
	local x, y = M.muzzle(u, angle)
	B:emit({ e = "shoot", u = u.n, a = angle, p = power, x = x, y = y })
	local n = s.n or 1
	for i = 1, n do
		local a = angle + (i - (n + 1) / 2) * math.rad(s.fan or 0)
		add(B, { k = s.ball, s = s, u = u, team = u.team, x = x, y = y, vx = cos(a) * v * dir, vy = sin(a) * v, g = s.g or 1, dmg = u.dmg * k * B:power(u.team), r = s.r * (u.level >= 5 and 1.15 or 1), own = true, pierce = s.pierce or 0, bounces = s.bounces or 0, fire = s.fire, scale = 1 })
	end
end

--- A gun of the shelter: a light ball at the nearest beast, without a miss but not through walls.
function M.turret(B, s, b)
	local x, y = s:cx(b.c), s:cy(b.r) + 0.3
	local best, bd
	for _, u in ipairs(B.units) do if u.alive and u.team ~= s.t then local d = abs(u.x - x) if not bd or d < bd then best, bd = u, d end end end
	if not best then return end
	local dir = s.t == 1 and 1 or -1
	local a = 0.72
	local dx, dy = abs(best.x - x), best.y + 0.4 - y
	local q = dx * math.tan(a) - dy
	if q <= 0.1 then return end
	local v = sqrt(B.G * dx * dx / (2 * cos(a) ^ 2 * q))
	B:emit({ e = "turret", t = s.t, c = b.c, r = b.r, x = x, y = y })
	add(B, { k = "shot", s = { knock = 3, unit = 1, wall = 1 }, team = s.t, x = x, y = y, vx = cos(a) * v * dir - B.wind * 0.9, vy = sin(a) * v, g = 1, dmg = b.d.v * b.max / b.d.hp, r = 0.8, own = true, pierce = 0, bounces = 0, scale = 0.7 })
end

-- ================================================================== THE HIT
local function boom(B, p, o)
	o = o or {}
	local s = p.s
	local q = { kind = o.kind or p.k, unit = o.unit or s.unit, wall = o.wall or s.wall, knock = o.knock or s.knock, src = p.u, fire = p.fire, ice = s.ice, brittle = s.brittle, hit = o.hit, direct = o.direct, crew = s.ghost }
	if not p.u then q.src = nil end
	B:blast(p.x, p.y, o.r or p.r, o.dmg or p.dmg, q)
end
local function kill(p) p.dead = true end

--- Lightning goes down the column: the upper blocks and whoever stands there.
local function lightning(B, p, x, k)
	local s = B:side_at(x)
	B:emit({ e = "bolt", x = x, y = s.y, team = p.team })
	if x < s.x0 or x >= s.x1 then
		for _, u in ipairs(B.units) do if u.alive and u.team ~= p.team and abs(u.x - x) < 0.6 then B:hurt(u, p.dmg * k, "bolt", p.u) end end
		return
	end
	local c = s:col(x)
	local n, part = p.s.column or 3, 1
	local top
	for r = s.H, 1, -1 do
		local b = s:at(c, r)
		if b and n > 0 then
			top = top or r
			B:harm(s, b, p.dmg * k * part, "bolt", p.u)
			part, n = part * 0.78, n - 1
		end
		for _, u in ipairs(B.units) do
			if u.alive and u.team == s.t and u.team ~= p.team and abs(u.x - x) < 0.62 and floor(u.y - s.y + 0.5) == r - 1 and n > 0 then B:hurt(u, p.dmg * k * part, "bolt", p.u) if u.alive then B:throw(u, 0, 3) end end
		end
	end
	B.dirty = true
end

local function squad(B, p, x)
	local dir = p.team == 1 and 1 or -1
	B:emit({ e = "squad", x = x, team = p.team })
	for i = 1, p.s.squad do
		B:after(0.35 + 0.17 * i, function(C)
			add(C, { k = "shot", s = { knock = 6, unit = 0.9, wall = 1 }, u = p.u, team = p.team, x = x + (i - (p.s.squad + 1) / 2) * 0.85 * dir - 1.2 * dir, y = 15, vx = 2.6 * dir, vy = -15, g = 1, dmg = p.dmg, r = 1.15, pierce = 0, bounces = 0, scale = 1 })
		end)
	end
end

local function spread(B, p, n, k, o)
	local v = sqrt(p.vx * p.vx + p.vy * p.vy)
	local a0 = atan2(p.vy, p.vx)
	for i = 1, n do
		local a = a0 + (i - (n + 1) / 2) * (o.fan or 0.22)
		add(B, { k = o.k or p.k, s = o.s or p.s, u = p.u, team = p.team, x = p.x, y = p.y, vx = cos(a) * v * (o.v or 1), vy = sin(a) * v * (o.v or 1) + (o.up or 0), g = o.g or p.g, dmg = p.dmg * k, r = o.r or p.r, own = p.own, pierce = o.pierce or p.pierce, bounces = 0, fire = p.fire, scale = (p.scale or 1) * (o.scale or 0.8), done = o.done })
	end
	kill(p)
end

--- The shell has met something. kind: "wall", "crew", "ground", "rock"; b, s: the block and its side; u: the beast; nx, ny: from the thing outwards.
local function strike(B, p, kind, b, s, u, nx, ny)
	local q = p.s
	if kind == "crew" and q.crit and not p.crit then p.crit = true B:hurt(u, p.dmg * (q.crit - 1), "crit", p.u) end
	if q.ghost then return end
	if q.squad then boom(B, p, { dmg = p.dmg * 0.4 }) squad(B, p, p.x) return kill(p) end
	if kind == "wall" and b.d.bounce and not p.jumped and not (p.pierce > 0) then -- rubber throws it back
		p.jumped = true
		B:harm(s, b, p.dmg * 0.25, "bump", p.u)
		B:emit({ e = "boing", x = p.x, y = p.y, t = s.t, c = b.c, r = b.r })
		local k = p.vx * nx + p.vy * ny
		p.vx, p.vy = (p.vx - 2 * k * nx) * b.d.bounce, (p.vy - 2 * k * ny) * b.d.bounce + 2
		p.x, p.y = p.x + nx * 0.1, p.y + ny * 0.1
		p.own = nil
		return
	end
	if p.pierce > 0 and (kind == "wall" or kind == "crew") then
		local id = b or u
		if p.hits[id] then return end
		p.hits[id] = true
		p.pierce = p.pierce - 1
		if b then
			B:harm(s, b, p.dmg * (q.wall or 1) * (q.inside and 0.55 or 1), "drill", p.u)
			B:emit({ e = "pierce", x = p.x, y = p.y })
		else B:hurt(u, p.dmg * (q.unit or 1), "drill", p.u) if u.alive then B:throw(u, (p.vx > 0 and 1 or -1) * (q.knock or 4) * 0.6, 2.5) end end
		p.vx, p.vy, p.dmg = p.vx * (q.keep or 0.9), p.vy * (q.keep or 0.9), p.dmg * (q.keep or 0.9)
		return
	end
	if b and p.hits[b] or u and p.hits[u] then return end
	if p.bounces > 0 and kind ~= "crew" then
		p.bounces = p.bounces - 1
		boom(B, p, { dmg = p.dmg * 0.75, r = p.r * 0.9, hit = b })
		local k = p.vx * nx + p.vy * ny
		p.vx, p.vy = (p.vx - 1.75 * k * nx) * 0.86, (p.vy - 1.75 * k * ny) * 0.9
		if ny > 0.5 and p.vy < 6.5 then p.vy = 6.5 end
		p.x, p.y = p.x + nx * 0.12, p.y + ny * 0.12
		p.own = nil
		return
	end
	if q.roll and not p.roll and ny > 0.5 then
		p.roll = q.roll
		p.vy, p.vx = 0, (p.vx > 0 and 1 or -1) * max(4.2, min(7, abs(p.vx)))
		p.y = p.y + 0.02
		p.own = nil
		B:emit({ e = "roll", n = p.n, x = p.x, y = p.y })
		return
	end
	if q.stick then
		B.stuck[#B.stuck + 1] = { x = p.x, y = p.y, u = p.u, team = p.team, s = q, dmg = p.dmg, r = p.r, fire = p.fire, b = b, side = s, n = p.n, hold = u and u.n }
		B:emit({ e = "stick", n = p.n, x = p.x, y = p.y })
		return kill(p)
	end
	if q.hole then
		local x, y = p.x, p.y
		B:emit({ e = "hole", x = x, y = y, r = p.r * 1.7, time = 0.9 })
		B.hole = { x = x, y = y, r = p.r * 1.8, t = 0.9 }
		B:after(0.92, function(C) C.hole = nil C:blast(x, y, p.r, p.dmg, { kind = "void", unit = q.unit, wall = q.wall, knock = 4, src = p.u, fire = p.fire }) end)
		return kill(p)
	end
	if q.shove and b and b.hp > 0 then -- a log moves the block one cell inwards
		local c = p.vx * (s.flip and -1 or 1) > 0 and b.c + 1 or b.c - 1
		if abs(nx) > 0.5 and c >= 1 and c <= s.W and not s:at(c, b.r) and b.d.kind ~= "heart" then
			s:take(b) b.c = c s:back(b)
			B:emit({ e = "slide", t = s.t, c = c, r = b.r, from = b.c, key = b.key })
			B.dirty = true
		end
	end
	boom(B, p, { hit = b, direct = u })
	if q.column then lightning(B, p, p.x, 1) end
	kill(p)
end

--- A bomb that waited for its turn.
function M.pop(B, o)
	local u = o.hold and B.units[o.hold]
	if u then if not u.alive then u = nil else o.x, o.y = u.x, u.y + 0.5 end end
	B:blast(o.x, o.y, o.r, o.dmg, { kind = "sticky", unit = o.s.unit, wall = o.s.wall, knock = o.s.knock, src = o.u, fire = o.fire, direct = u })
end

-- ================================================================== TRICKS
local TRICK = {}
function TRICK.burst(B, p) if p.s.hole then strike(B, p, "air", nil, nil, nil, 0, 0) else boom(B, p, { r = p.r * 1.25 }) kill(p) end end
function TRICK.dive(_, p) p.vx, p.vy, p.g = p.vx * 0.10, -21, 1.2 end
function TRICK.dash(_, p) local v = sqrt(p.vx * p.vx + p.vy * p.vy) p.vx, p.vy, p.g, p.dmg = p.vx / v * 34, p.vy / v * 34, 0.05, p.dmg * 1.2 end
function TRICK.chicks(B, p) spread(B, p, p.s.chicks, p.s.share, { k = "chick", v = 0.72, up = 1.5, fan = 0.26, r = 1.0, scale = 0.62, s = { ball = "chick", unit = 0.9, wall = 0.9, knock = 4 } }) end
function TRICK.hop(_, p) p.vy = 10.5 p.vx = p.vx * 0.85 end
function TRICK.rain(B, p) spread(B, p, 3, 0.5, { v = 0.8, up = -2, fan = 0.34, r = 1.1, scale = 0.65 }) end
function TRICK.drop(_, p) p.vx, p.vy, p.g, p.r = p.vx * 0.04, -15, 1.3, p.r * 1.1 end
function TRICK.hail(B, p) spread(B, p, 4, 0.42, { k = "icicle", v = 0.7, up = -5, fan = 0.24, r = 0.95, scale = 0.7, s = { ball = "icicle", unit = 0.8, wall = 0.9, ice = 1, brittle = 1.5, knock = 2 } }) end
function TRICK.spin(_, p) p.vx, p.vy, p.g, p.pierce = p.vx * 1.5, p.vy * 0.4 + 2, 0.7, 1 end
function TRICK.strike(B, p) if p.s.squad then squad(B, p, p.x) else lightning(B, p, p.x, 1.15) end kill(p) end
function TRICK.steer(B, p, x, y)
	if not x then
		local bd
		for _, u in ipairs(B.units) do if u.alive and u.team ~= p.team then local d = (u.x - p.x) ^ 2 + (u.y - p.y) ^ 2 if not bd or d < bd then bd, x, y = d, u.x, u.y + 0.5 end end end
	end
	if not x then return end
	local dx, dy = x - p.x, y - p.y
	local d = sqrt(dx * dx + dy * dy) + 1e-6
	p.vx, p.vy, p.g, p.own = dx / d * 23, dy / d * 23, 0.05, nil
end
function TRICK.turn(_, p) p.vx, p.vy, p.pierce, p.own = -p.vx * 0.95, p.vy + 2, max(p.pierce, 1), nil end
function TRICK.ring(B, p)
	B:blast(p.x, p.y, 2.4, p.dmg * 0.9, { kind = "wave", unit = p.s.unit, wall = 0, knock = 5, src = p.u, crew = true })
	kill(p)
end
function TRICK.napalm(_, p) p.napalm = 0 end

function M.tap(B, x, y)
	local any = false
	for i = #B.shots, 1, -1 do
		local p = B.shots[i]
		if not p.done and not p.dead and p.u and p.s.trick and TRICK[p.s.trick] and p.team == B.team and p.t > 0.10 then
			p.done, any = true, true
			B:emit({ e = "trick", n = p.n, k = p.s.trick, u = p.u.n, x = p.x, y = p.y })
			TRICK[p.s.trick](B, p, x, y)
		end
	end
	return any
end

-- ================================================================ THE FLIGHT
local function through(B, p, o)
	if o.t == "ring" then
		if p.rings and p.rings[o.n] then return end
		p.rings = p.rings or {}
		p.rings[o.n] = true
		B:emit({ e = "ring", i = o.n, k = o.kind, x = o.x, y = o.y, n = p.n })
		if o.kind == "x2" or o.kind == "x3" then
			local n = o.kind == "x2" and 2 or 3
			local v = sqrt(p.vx * p.vx + p.vy * p.vy)
			local a0 = atan2(p.vy, p.vx)
			for i = 1, n do
				local a = a0 + (i - (n + 1) / 2) * 0.13
				local q = {}
				for k, w in pairs(p) do q[k] = w end
				q.vx, q.vy, q.dmg = cos(a) * v, sin(a) * v, p.dmg * (n == 2 and 0.72 or 0.6)
				q.rings = { [o.n] = true }
				for k in pairs(p.rings) do q.rings[k] = true end
				add(B, q)
				q.done = p.done
			end
			kill(p)
		elseif o.kind == "fire" then p.fire = max(p.fire or 0, 3) p.dmg = p.dmg * 1.1
		elseif o.kind == "giant" then p.dmg, p.r, p.scale = p.dmg * 1.4, p.r * 1.3, (p.scale or 1) * 1.5
		elseif o.kind == "fast" then p.vx, p.vy, p.dmg = p.vx * 1.3, p.vy * 1.3, p.dmg * 1.2 end
	elseif o.t == "gift" then
		o.gone = true
		B:emit({ e = "gift", i = o.n, k = o.kind, x = o.x, y = o.y, team = p.team })
		if o.kind == "heal" then for _, u in ipairs(B.units) do if u.team == p.team then B:heal(u, u.max * 0.22, "gift") end end
		elseif o.kind == "rage" then B:add_rage(p.team, 40)
		elseif o.kind == "coins" then B.coins[p.team] = B.coins[p.team] + 1
		elseif o.kind == "fix" then
			local s = B.sides[p.team]
			s:each(function(b) if b.hp < b.max then b.hp = min(b.max, b.hp + floor(b.max * 0.3)) B:emit({ e = "fix", t = s.t, c = b.c, r = b.r, v = 1, hp = b.hp, max = b.max, x = s:cx(b.c), y = s:cy(b.r), all = true }) end end)
		end
	elseif o.t == "rock" then
		o.hp = (o.hp or 3) - 1
		if o.hp <= 0 then o.gone = true end
		B:emit({ e = "rock", i = o.n, x = o.x, y = o.y, gone = o.gone })
		if p.s.ghost then return end
		strike(B, p, "rock", nil, nil, nil, 0, 0)
		if not p.dead then p.vx, p.vy = -p.vx * 0.4, abs(p.vy) * 0.4 + 2 end
	elseif o.t == "gate" then
		if p.gate and p.t - p.gate < 0.4 then return end
		p.gate = p.t
		local far = (p.x - o.x) ^ 2 + (p.y - o.y) ^ 2 < (p.x - o.x2) ^ 2 + (p.y - o.y2) ^ 2
		B:emit({ e = "gate", i = o.n, x = p.x, y = p.y })
		if far then p.x, p.y = o.x2, o.y2 else p.x, p.y = o.x, o.y end
	end
end

--- The dome of an island meets the shells of the enemy.
local function dome(B, p)
	local s = B.sides[3 - p.team]
	if s.shield <= 0 or p.s.ghost or p.y < s.y - 1 then return false end
	for _, b in ipairs(s.domes or s:find("dome")) do
		local x, y = s:cx(b.c), s:cy(b.r)
		if (p.x - x) ^ 2 + (p.y - y) ^ 2 < b.d.r ^ 2 then
			s.shield = max(0, s.shield - p.dmg)
			B:emit({ e = "shield", t = s.t, x = p.x, y = p.y, cx = x, cy = y, r = b.d.r, left = s.shield })
			if s.shield <= 0 then s.shield_wait = 0 B:emit({ e = "dome", t = s.t, on = false }) end
			return true
		end
	end
end

local function fly(B, p, dt)
	p.t = p.t + dt
	local q = p.s
	if p.roll then -- a barrel on the ground or on the roofs
		p.roll = p.roll - dt
		p.vy = p.vy - B.G * dt
		p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
		p.a = p.a - p.vx * dt * 2.6
		if p.roll <= 0 then boom(B, p) return kill(p) end
		local b, s = B.solid(B, p.x + (p.vx > 0 and 0.34 or -0.34), p.y + 0.12)
		if b then boom(B, p, { hit = b }) return kill(p) end
		b, s = B.solid(B, p.x, p.y - 0.30)
		if b then if p.vy < 0 then p.y, p.vy = s.y + b.r + 0.30, 0 end
		else local g = B.ground(B, p.x, p.y - 0.30) if g and p.vy < 0 then p.y, p.vy = g.y + 0.30, 0 end end
	else
		p.vy = p.vy - B.G * p.g * dt
		if not q.ghost then p.vx = p.vx + B.wind * dt end
		for _, o in ipairs(B.sky) do
			if o.t == "vent" and abs(p.x - o.x) < o.w / 2 and p.y < (o.top or 9) then p.vy = p.vy + o.v * dt
			elseif o.t == "cloud" and (p.x - o.x) ^ 2 + (p.y - o.y) ^ 2 < o.r * o.r then local k = 1 - dt * 1.7 p.vx, p.vy = p.vx * k, p.vy * k end
		end
		p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
		p.a = atan2(p.vy, p.vx)
	end
	if p.y < -9 or p.x < -34 or p.x > 34 or p.t > 9 then B:emit({ e = "miss", n = p.n, x = p.x, y = p.y }) return kill(p) end
	if p.napalm then
		p.napalm = p.napalm - dt
		if p.napalm <= 0 then
			p.napalm = 0.11
			add(B, { k = "ember", s = { unit = 0.8, wall = 0.8, knock = 1 }, u = p.u, team = p.team, x = p.x, y = p.y, vx = p.vx * 0.12, vy = -3, g = 1, dmg = p.dmg * 0.26, r = 0.8, fire = 2, pierce = 0, bounces = 0, scale = 0.6, done = true })
		end
	end
	for _, o in ipairs(B.sky) do
		if not o.gone and o.r then
			local d = (p.x - o.x) ^ 2 + (p.y - o.y) ^ 2
			if o.t == "ring" and d < o.r * o.r or (o.t == "gift" or o.t == "rock") and d < (o.r + PR) ^ 2 or o.t == "gate" and (d < 0.75 or (p.x - o.x2) ^ 2 + (p.y - o.y2) ^ 2 < 0.75) then
				through(B, p, o)
				if p.dead then return end
			end
		end
	end
	local s = B.sides[p.team]
	if p.own and (p.x > s.x1 + 0.3 and p.team == 1 or p.x < s.x0 - 0.3 and p.team == 2 or p.y > s.y + 11 or p.x < s.left or p.x > s.right) then p.own = nil end
	if dome(B, p) then B:emit({ e = "miss", n = p.n, x = p.x, y = p.y, shield = true }) return kill(p) end
	local foe = B.sides[3 - p.team]
	if #foe:find("magnet") > 0 and not q.ghost then
		for _, b in ipairs(foe:find("magnet")) do
			local dx, dy = foe:cx(b.c) - p.x, foe:cy(b.r) - p.y
			local d = sqrt(dx * dx + dy * dy)
			if d < b.d.r and d > 0.3 then p.vx, p.vy = p.vx + dx / d * b.d.v * 6 * dt, p.vy + dy / d * b.d.v * 6 * dt end
		end
	end
	for _, u in ipairs(B.units) do
		if u.alive and (u.team ~= p.team or not p.own and p.t > 0.4) and u ~= p.u or u.alive and u == p.u and not p.own and p.t > 0.8 then
			local dx, dy = p.x - u.x, p.y - (u.y + 0.45 * u.size)
			if dx * dx + dy * dy < (u.r + PR) ^ 2 then
				if q.ghost then
					if not p.hits[u] and u.team ~= p.team then p.hits[u] = true B:hurt(u, p.dmg * q.unit, "wave", p.u) if u.alive then B:throw(u, (p.vx > 0 and 1 or -1) * 3, 2) end end
				else
					strike(B, p, "crew", nil, nil, u, dx > 0 and 1 or -1, 0)
					if p.dead then return end
				end
			end
		end
	end
	if p.own then return end
	if not p.roll and not q.ghost then
		local b, side = B.solid(B, p.x, p.y)
		if b then
			-- which face was met: from where it came
			local ox, oy = p.x - p.vx * dt * 1.6, p.y - p.vy * dt * 1.6
			local bx, by = side:cx(b.c), side:cy(b.r)
			local nx, ny = 0, 0
			if abs(ox - bx) > abs(oy - by) then nx = ox > bx and 1 or -1 else ny = oy > by and 1 or -1 end
			strike(B, p, "wall", b, side, nil, nx, ny)
			return
		end
	end
	local g = not p.roll and B.ground(B, p.x, p.y)
	if g then
		if q.ghost then boom(B, p, { dmg = p.dmg * 0.6 }) return kill(p) end
		p.y = g.y + 0.02
		p.pierce = 0
		strike(B, p, "ground", nil, g, nil, 0, 1)
	end
end

function M.move(B, dt)
	if B.hole then
		local h = B.hole
		h.t = h.t - dt
		for _, u in ipairs(B.units) do
			if u.alive then
				local dx, dy = h.x - u.x, h.y - (u.y + 0.4)
				local d = sqrt(dx * dx + dy * dy)
				if d < h.r and d > 0.2 then
					if not u.fly then B:throw(u, 0, 0.5) end
					local k = 26 * (1 - d / h.r * 0.5) / (u.boss and 2.5 or 1)
					u.vx, u.vy = u.vx * (1 - dt * 2) + dx / d * k * dt, u.vy * (1 - dt * 2) + (dy / d * k + B.G * 0.8) * dt
				end
			end
		end
		for _, p in ipairs(B.loose) do local dx, dy = h.x - p.x, h.y - p.y local d = sqrt(dx * dx + dy * dy) + 0.1 if d < h.r then p.vx, p.vy = p.vx + dx / d * 30 * dt, p.vy + dy / d * 30 * dt + B.G * dt end end
	end
	if #B.shots == 0 then return end
	for i = 1, #B.shots do local p = B.shots[i] if p and not p.dead then fly(B, p, dt) end end
	for i = #B.shots, 1, -1 do if B.shots[i].dead then B:emit({ e = "done", n = B.shots[i].n }) table.remove(B.shots, i) end end
end

--- The way of a shot without tricks up to the first thing it meets, or `far` seconds: { x, y, x, y, ... }, what it meets (block, side, unit) and the time.
function M.trace(B, u, angle, power, far, step)
	local s = u.d.shot
	local dir = u.team == 1 and 1 or -1
	local v = M.speed(B, u, power)
	local x, y = M.muzzle(u, angle)
	local vx, vy, g = cos(angle) * v * dir, sin(angle) * v, s.g or 1
	local own, t = true, 0
	local side = B.sides[u.team]
	local out = { x, y }
	local dt = 1 / 60
	local n, every = 0, step or 3
	while t < far do
		t, n = t + dt, n + 1
		vy = vy - B.G * g * dt
		if not s.ghost then vx = vx + B.wind * dt end
		for _, o in ipairs(B.sky) do
			if o.t == "vent" and abs(x - o.x) < o.w / 2 and y < (o.top or 9) then vy = vy + o.v * dt
			elseif o.t == "cloud" and (x - o.x) ^ 2 + (y - o.y) ^ 2 < o.r * o.r then local k = 1 - dt * 1.7 vx, vy = vx * k, vy * k end
		end
		x, y = x + vx * dt, y + vy * dt
		if n % every == 0 then out[#out + 1] = x out[#out + 1] = y end
		if own and (x > side.x1 + 0.3 and dir == 1 or x < side.x0 - 0.3 and dir == -1 or y > side.y + 11 or x < side.left or x > side.right) then own = nil end
		if y < -9 or abs(x) > 34 then return out, nil, nil, nil, t, x, y end
		for _, w in ipairs(B.units) do
			if w.alive and w.team ~= u.team and (x - w.x) ^ 2 + (y - w.y - 0.45 * w.size) ^ 2 < (w.r + PR) ^ 2 then return out, nil, nil, w, t, x, y end
		end
		for _, o in ipairs(B.sky) do if o.t == "rock" and not o.gone and (x - o.x) ^ 2 + (y - o.y) ^ 2 < o.r * o.r then return out, nil, nil, nil, t, x, y end end
		if not own and not s.ghost then
			local b, q = B.solid(B, x, y)
			if b then return out, b, q, nil, t, x, y end
			if B.ground(B, x, y) then return out, nil, B.ground(B, x, y), nil, t, x, y end
		end
	end
	return out, nil, nil, nil, t, x, y
end
return M
