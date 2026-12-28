-- The computer: looks for good shots by the way of the shell, plays the best of them on copies of the battle and takes one.
-- A weak opponent looks at fewer shots, sees them less clearly and has a shaky hand. think() is called every frame with a budget.
local R = require("src.sim.rng")
local Shots = require("src.sim.shots")
local M = {}
M.__index = M
local pi, min, max, abs, floor, sqrt, atan2 = math.pi, math.min, math.max, math.abs, math.floor, math.sqrt, math.atan2

--- What a point of the enemy island is worth.
local function targets(B, team)
	local out = {}
	local s = B.sides[3 - team]
	for _, u in ipairs(B.units) do if u.alive and u.team ~= team then out[#out + 1] = { x = u.x, y = u.y + 0.45, w = 1.0 + 0.6 * (1 - u.hp / u.max), r = u.y - s.y } end end
	if s.heart and s.heart.hp > 0 and not s.fallen then out[#out + 1] = { x = s:cx(s.heart.c), y = s:cy(s.heart.r), w = 1.1 + 1.2 * (1 - s.heart.hp / s.heart.max) } end
	s:each(function(b) if b.d.kind == "gear" then out[#out + 1] = { x = s:cx(b.c), y = s:cy(b.r), w = b.key == "powder" and 1.1 or 0.5 } end end)
	-- the feet of the shelter: without them everything above comes down
	for c = 1, s.W do local b, n = s:at(c, 1), 0 for r = 2, s.H do if s:at(c, r) then n = n + 1 end end if b and n >= 2 then out[#out + 1] = { x = s:cx(c), y = s:cy(1), w = 0.25 + 0.10 * n } end end
	return out
end

--- skill 0..1
function M.new(B, skill, seed)
	local self = setmetatable({ B = B, skill = max(0, min(1, skill)), rng = R.new((seed or 1) * 31 + B.turn * 7919 + 17), list = {}, best = nil, n = 0, at = 0, stage = 1 }, M)
	self.crew = B:crew_ready()
	self.targets = targets(B, B.team)
	self.tries = floor(10 + 38 * self.skill)
	self.keep = floor(2 + 5 * self.skill)
	self.salvo = B.rage[B.team] >= 100 and self.rng:chance(0.35 + 0.6 * self.skill)
	return self
end

--- The angle that brings a shell of the speed v to the point: low or high arc; nil: too far.
local function solve(B, u, x, y, v, high)
	local dir = u.team == 1 and 1 or -1
	local dx, dy = (x - u.x) * dir, y - (u.y + 0.62)
	local g = B.G * (u.d.shot.g or 1)
	local w = B.wind * dir
	-- the wind as a push that grows with the time of the flight
	for _ = 1, 2 do
		local t = dx / max(4, v * 0.75)
		dx = (x - u.x) * dir - 0.5 * w * t * t
	end
	local q = v ^ 4 - g * (g * dx * dx + 2 * dy * v * v)
	if q < 0 or dx <= 0 then return nil end
	return atan2(v * v + (high and 1 or -1) * sqrt(q), g * dx)
end

function M:propose()
	local B, rng = self.B, self.rng
	local u = self.crew[rng:int(1, #self.crew)]
	local tot = 0
	for _, t in ipairs(self.targets) do tot = tot + t.w end
	local x = rng:range(0, tot)
	local goal = self.targets[1]
	for _, t in ipairs(self.targets) do x = x - t.w if x <= 0 then goal = t break end end
	if not goal then return nil end
	for _ = 1, 4 do
		local p = rng:range(0.62, 1)
		local v = Shots.speed(B, u, p)
		local a = solve(B, u, goal.x + rng:range(-0.3, 0.3), goal.y + rng:range(-0.2, 0.3), v, rng:chance(0.45))
		if a and a > -0.6 and a < 1.45 then return { u = u.n, a = a, p = p, goal = goal } end
	end
	local a = rng:range(0.35, 0.95)
	return { u = u.n, a = a, p = rng:range(0.75, 1), goal = goal }
end

--- Good for the side `team`: what has changed between two states.
local function value(C, B, team)
	local v = 0
	for i, u in ipairs(B.units) do
		if u.alive then
			local w = C.units[i]
			local lost = (u.hp - (w.alive and w.hp or 0)) / u.max
			local k = u.team == team and -1.1 or 1
			v = v + lost * k * 1.0
			if not w.alive then v = v + 0.75 * k end
			if w.alive and w.ice > u.ice then v = v + 0.35 * k end
			if w.alive and w.burn > u.burn then v = v + 0.10 * k end
		end
	end
	for t = 1, 2 do
		local a, b = B.sides[t], C.sides[t]
		local k = t == team and -1.1 or 1
		if a.heart and not a.fallen then
			v = v + (a.heart.hp - (b.fallen and 0 or b.heart.hp)) / a.heart.max * 1.5 * k
			if b.fallen then v = v + 6 * k end
		end
		local was, now, gears = 0, 0, 0
		a:each(function(q) was = was + q.hp if q.d.kind == "gear" then gears = gears + 1 end end)
		b:each(function(q) now = now + q.hp if q.d.kind == "gear" then gears = gears - 1 end end)
		v = v + ((was - now) / max(200, was) * 1.5 + gears * 0.25) * k
	end
	for _, o in ipairs(C.stuck) do if o.team == team then v = v + 0.45 end end
	return v
end

--- Up to `budget` pieces of work; true when the choice is made.
function M:think(budget)
	budget = budget or 1e9
	if #self.crew == 0 then return true end
	local B = self.B
	while budget > 0 do
		if self.stage == 1 then
			self.n = self.n + 1
			budget = budget - 4
			local q = self:propose()
			if q then
				local u = B.units[q.u]
				local _, b, s, w, _, x, y = Shots.trace(B, u, q.a, q.p, 5, 1000)
				local d = sqrt((x - q.goal.x) ^ 2 + (y - q.goal.y) ^ 2)
				q.v = q.goal.w * max(0, 1.6 - d / 1.6)
				if w and w.team ~= u.team then q.v = q.v + 0.6 end
				if s and s.t == u.team then q.v = q.v - 2 end
				if b and s.t ~= u.team then q.v = q.v + 0.25 end
				q.x = x
				-- a trick at the right moment
				local k = u.d.shot.trick
				if self.rng:chance(0.25 + 0.6 * self.skill) then
					if k == "steer" then q.tap = q.goal.x - (u.team == 1 and 5 or -5) q.v = q.v + 0.8
					elseif k == "dive" or k == "drop" or k == "strike" or k == "chicks" or k == "hail" or k == "rain" then if self.rng:chance(0.5) then q.tap = q.goal.x - (u.team == 1 and 1 or -1) * ((k == "chicks" or k == "hail" or k == "rain") and 2.2 or 0.1) end
					elseif k == "napalm" then q.tap = (u.team == 1 and B.sides[2].x0 - 1 or B.sides[1].x1 + 1)
					elseif k == "turn" and self.rng:chance(0.4) then q.tap = u.team == 1 and B.sides[2].x1 + 1.5 or B.sides[1].x0 - 1.5 end
				end
				self.list[#self.list + 1] = q
			end
			if self.n >= self.tries then
				table.sort(self.list, function(a, b2) return a.v > b2.v end)
				self.stage, self.at = 2, 0
			end
		else
			local c = self.copy
			if not c then
				self.at = self.at + 1
				local q = self.list[self.at]
				if not q or self.at > self.keep then return true end
				c = B:clone()
				c.h = 1 / 60
				c:shoot(c.units[q.u], q.a, q.p, self.salvo)
				self.copy, self.q, self.steps, self.tapped = c, q, 0, false
				budget = budget - 6
			end
			local q = self.q
			while budget > 0 and c.phase == "fly" and self.steps < 420 and not c.waking do
				c:frame()
				if q.tap and not self.tapped then
					local p = c.shots[1]
					if p and p.t > 0.12 and (p.team == 1 and p.x >= q.tap or p.team == 2 and p.x <= q.tap) then self.tapped = true c:tap() end
				end
				self.steps, budget = self.steps + 1, budget - 1
			end
			if c.phase == "fly" and self.steps < 420 and not c.waking then return false end
			local v = value(c, B, B.team) + self.rng:range(-1, 1) * 0.5 * (1 - self.skill)
			if not self.best or v > self.best.score then q.score = v self.best = q end
			self.copy = nil
		end
	end
	return false
end

--- The shot: number of the unit, angle, power, salvo, where to touch (x) or nil.
function M:choice()
	local b = self.best or self.list[1] or { u = self.crew[1] and self.crew[1].n, a = 0.7, p = 0.85 }
	local shake = 0.10 * (1 - self.skill) ^ 1.4
	return b.u, b.a + self.rng:range(-shake, shake), max(0.2, min(1, b.p + self.rng:range(-0.07, 0.07) * (1 - self.skill))), self.salvo, b.tap
end
return M
