-- The island of the player in the menu and in the workshop: the same blocks and beasts as in a battle, but nobody shoots.
local Side = require("src.sim.side")
local shelter = require("src.meta.island")
local isle = require("src.view.isle")
local crewv = require("src.view.crewv")
local models = require("src.view.models")
local cam = require("src.view.cam")
local fx = require("src.view.fx")
local P = require("src.meta.profile")
local v4 = vmath.vector4
local M = { on = false }
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local units = {}

local function side_of(s)
	local q = Side.new(1, { w = s.w, rows = shelter.rows(s), levels = P.data.bl, y = 0 }, -(s.w + 2 * Side.FRONT)) -- so that the middle is at x = 0
	q.H = 14
	return q
end

--- Shows a shelter: s = shelter.load(). The second time only what has changed.
function M.show(s, look)
	look = look or P.data.look
	if M.on and (M.look ~= look or M.w ~= s.w) then M.hide() end
	if not M.on then
		M.on, M.look, M.w = true, look, s.w
		M.side = side_of(s)
		M.isle = isle.new(M.side, look, 1)
		M.isle.calm = M.calm
	end
	local side = M.side
	for r = 1, 9 do
		for c = 1, s.w do
			local b, key = side:at(c, r), shelter.at(s, c, r)
			if b and b.key ~= key then side:take(b) b = nil end
			if not b and key then side:put(key, c, r) end
		end
	end
	M.isle:sync()
	-- the beasts
	local want = {}
	for i, q in ipairs(s.crew) do
		want[q[1]] = true
		local z = units[q[1]]
		local x, y = side:cx(q[2]), side.y + q[3] - 1
		if not z then
			z = crewv.add({ key = q[1], team = 1, x = x, y = y, n = 100 + i + floor(math.random() * 1e6), size = 1, alive = true }, M.isle)
			z.key = q[1]
			units[q[1]] = z
		elseif z.u.x ~= x or z.u.y ~= y then z.u.x, z.u.y = x, y z:hop(2.4) end
	end
	for k, z in pairs(units) do
		if not want[k] then
			crewv.list[z.u.n] = nil
			models.delete(z.o) models.give(z.shade)
			units[k] = nil
		end
	end
end
function M.hide()
	if not M.on then return end
	M.on = false
	crewv.clear()
	units = {}
	M.isle:delete()
	M.isle, M.side = nil, nil
end
--- Loose blocks are red: { ["c,r"] = true }
function M.mark(bad)
	if not M.on then return end
	for b, q in pairs(M.isle.blocks) do
		local red = bad and bad[b.c .. "," .. b.r]
		if red ~= q.red then q.red = red models.tint(q.o, red and v4(1.25, 0.42, 0.42, 0.12) or v4(1, 1, 1, 0)) end
	end
end
function M.freeze(on) M.calm = on if M.isle then M.isle.calm = on end end
--- The camera: the whole island in the free part of the screen.
function M.view(free, snap)
	if not M.on then return end
	local w = M.w / 2
	if M.calm then -- the workshop: close to the shelter, with one free row above it, for fingers
		local rows = 3
		for b in pairs(M.isle.blocks) do rows = math.max(rows, b.r) end
		cam.frame(-w - 0.8, w + 0.8, -0.7, math.min(9.2, rows + 2.6), free, snap)
	else cam.frame(-w - 1.9, w + 1.9, -4.4, 7.6, free, snap) end
end
--- A cell of the shelter under a point of the window.
function M.cell(px, py)
	if not M.on then return nil end
	local x, y = cam.plane(px, py, 0.45)
	local c, r = floor(x - M.side.x0) + 1, floor(y - M.side.y) + 1
	return c, r, x, y
end
--- The middle of a cell, in pixels of the window; the third number: the size of a cell.
function M.at(c, r) return cam.project(M.side:cx(c), M.side:cy(r), 0.45) end
--- Which beast is under a point of the window.
function M.find(px, py)
	local best, bd
	for k, z in pairs(units) do
		local wx, wy = z:mid()
		local x, y, s = cam.project(wx, wy, 0.1)
		if abs(px - x) < 0.5 * s and abs(py - y) < 0.6 * s then local d = abs(px - x) + abs(py - y) if not bd or d < bd then best, bd = k, d end end
	end
	return best
end
function M.hop(key) local z = units[key] if z then z:hop(3) z.swing = 1 end end
function M.where(key) local z = units[key] if z then return z:mid() end end
function M.cheer() for _, z in pairs(units) do z:hop(2.5 + math.random()) end end

function M.update(dt, t, pick)
	if not M.on then return end
	M.isle:update(dt, t, nil)
	for k, z in pairs(units) do
		if math.random() < dt * 0.10 then z.swing = 1 end
		z:update(dt, t, pick == k, nil)
	end
end
return M
