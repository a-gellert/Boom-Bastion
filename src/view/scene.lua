-- Everything around the islands: the sky, layers of clouds from the horizon to the mist in front, islands in the haze, birds and airships.
local models = require("src.view.models")
local themes = require("src.data.themes_db")
local cam = require("src.view.cam")
local photos = require("src.view.photos")
local fx = require("src.view.fx")
local M = {}
local v3, v4 = vmath.vector3, vmath.vector4
local rot_y = vmath.quat_rotation_y
local sin, cos, tan, pi = math.sin, math.cos, math.tan, math.pi
local list, sky = {}, nil
local rnd = 7
local function r(a, b) rnd = (rnd * 16807) % 2147483647 return a + (b - a) * (rnd / 2147483647) end

-- The usual picture of a battle: a place in it is given by shares of the screen, the depth and the width come after.
local FOV, TILT, H, Y, ASP = 0.44, 0.11, 18, 3, 16 / 9
local D = H / 2 / tan(FOV / 2)
local EY, EZ = Y + sin(TILT) * D, cos(TILT) * D
local function at(fx_, fy, z)
	local t = tan(FOV / 2)
	local dy, dz = t * (2 * fy - 1), -1
	local y, q = dy * cos(TILT) + dz * sin(TILT), -dy * sin(TILT) + dz * cos(TILT)
	local k = (z - EZ) / q
	return t * ASP * (2 * fx_ - 1) * k, EY + y * k, 2 * t * ASP * k -- x, y, the width of the whole screen there
end

local function drop() for _, q in ipairs(list) do models.delete(q.o) end list = {} end
local function put(name, q)
	q.o = models.new(name, v3(q.x, q.y, q.z), q.rot, type(q.s) == "number" and v3(q.s) or q.s)
	list[#list + 1] = q
	return q
end
--- A row of clouds: n pieces of the shapes at the height fy, the width in shares of the screen, haze, how solid, speed.
local function row(n, shapes, z, fy0, fy1, w0, w1, haze, solid, v)
	local _, _, W = at(0.5, 0.5, z)
	local span = 1.75
	for i = 1, n do
		local x, y = at(0.5 + ((i - 0.5) / n - 0.5) * span + r(-0.25, 0.25) * span / n, r(fy0, fy1), z)
		local w = r(w0, w1) * W
		local q = put("puff", { x = x, y = y, z = z + r(-1.2, 1.2), s = v3(w / 2, w / 4 * r(0.9, 1.12), 1), v = v * r(0.8, 1.2) * W / 32, w = W * span / 2, puff = true })
		go.set(q.o.url, "texture0", photos.clouds())
		models.tint(q.o, v4(shapes[1 + math.floor(r(0, #shapes - 0.001))], haze, solid, r(0.45, 0.70)))
	end
end
local TOWERS, BANKS, SMALL, WISP = { 0, 1, 2 }, { 3, 4, 6 }, { 5, 5, 4 }, { 7 }

function M.show(id)
	if M.id == id then return end
	M.id = id
	local t = themes[id]
	msg.post("@render:", "theme", { id = id })
	if not sky then sky = models.new("sky") end
	drop()
	rnd = 7 + #id * 131 + id:byte(1)
	row(3, WISP, -110, 0.84, 0.97, 0.34, 0.55, 0.30, 0.55, 0.10)
	row(5, TOWERS, -95, 0.45, 0.52, 0.30, 0.46, 0.50, 0.95, 0.05)
	row(6, BANKS, -78, 0.37, 0.42, 0.34, 0.50, 0.40, 1, 0.08)
	row(5, TOWERS, -60, 0.25, 0.32, 0.36, 0.52, 0.28, 1, 0.12)
	if t.storm then row(7, BANKS, -70, 0.90, 1.0, 0.45, 0.65, 0.0, 1, 0.25) row(5, TOWERS, -84, 0.80, 0.92, 0.45, 0.6, 0.12, 0.9, 0.18) end
	row(3, SMALL, -48, 0.66, 0.90, 0.15, 0.24, 0.20, 0.92, 0.25)
	row(6, BANKS, -34, 0.12, 0.18, 0.44, 0.60, 0.16, 1, 0.20)
	row(6, TOWERS, -20, 0.00, 0.05, 0.46, 0.62, 0.08, 1, 0.30)
	row(5, BANKS, -7, -0.06, -0.02, 0.50, 0.70, 0.0, 1, 0.42)
	row(4, BANKS, 5, -0.13, -0.09, 0.50, 0.70, 0.0, 0.82, 0.60)
	-- islands in the haze: a landmark of this sky and plain ones
	local FAR = { { 1, 0.13, 0.62, -52, 1.0, 0.40 }, { 1, 0.90, 0.56, -66, 0.8, 0.52 }, { 2, 0.66, 0.70, -74, 0.62, 0.60 }, { 2, 0.40, 0.50, -88, 0.55, 0.68 } }
	for i, f in ipairs(FAR) do
		local x, y = at(f[2], f[3], f[4])
		local q = put(t.far[f[1]], { x = x, y = y, z = f[4], s = f[5], bob = i * 1.7, rot = rot_y((f[2] < 0.5 and 1 or -1) * 0.35) })
		models.tint(q.o, v4(1, 1, 1, -f[6]))
		models.paint(q.o, v4(0.7, 0.9, 1, 1), v4(1))
	end
	for i = 1, 4 do
		local q = put("bird", { x = r(-20, 20), y = r(7, 11), z = r(-22, -8), s = r(0.6, 0.9), v = r(1.2, 1.9), w = 26, bob = i * 2, bird = true })
		models.tint(q.o, v4(t.bird[1], t.bird[2], t.bird[3], -0.12))
		models.anim(q.o, v4(0, i * 1.7, 0, 2))
	end
	local x, y = at(0.75, 0.80, -38)
	local a = put("ship" .. (id:byte(2) % 2 + 1), { x = x, y = y, z = -38, s = 1.5, v = 0.6, w = 38, bob = 1 })
	models.tint(a.o, v4(1, 1, 1, -0.28))
	fx.air(t.air)
end

--- wind: the wind of the battle, nil in the menu. The clouds go where it blows, the stronger the faster.
local gust = 1
function M.update(dt, t, wind)
	if not M.id then return end
	local want = wind and wind * 2 + (wind < 0 and -0.6 or 0.6) or 1
	gust = gust + (want - gust) * math.min(1, dt * 0.9)
	local th = themes[M.id]
	models.tint(sky, v4(cam.w / math.max(1, cam.h), th.horizon, th.stars, th.aurora))
	for _, q in ipairs(list) do
		if q.v then
			q.x = q.x + q.v * (q.puff and gust or 1) * dt
			if q.x > q.w then q.x = -q.w elseif q.x < -q.w then q.x = q.w end
		end
		if q.v or q.bob then
			local y = q.y + (q.bob and sin(t * 0.6 + q.bob) * (q.bird and 0.5 or 0.25) or 0)
			go.set_position(v3(q.x, y, q.z), q.o.id)
			if q.bird then go.set_rotation(rot_y(q.v < 0 and pi or 0), q.o.id) end
		end
	end
end
return M
