-- The camera looks at the islands from the side, a little from above. A picture is a middle (x, y) and a height H in units of the world at the plane z = 0.
local M = {}
local v3 = vmath.vector3
local rot_x, rot_y, rot_z = vmath.quat_rotation_x, vmath.quat_rotation_y, vmath.quat_rotation_z
local sin, cos, tan, exp, min, max = math.sin, math.cos, math.tan, math.exp, math.min, math.max
local CAM, URL = "/camera", "/camera#camera"
local FOV, TILT = 0.44, 0.11

local s = { x = 0, y = 2, h = 18, trauma = 0, kick = 0, t = 0, zx = 0, zy = 0, zh = 0, zk = 0, zt = 0, speed = 4 }
local base = { x = 0, y = 2, h = 18 }
M.state, M.base = s, base
M.shake_on = true
M.w, M.h = 1920, 1080

--- The picture that shows the rectangle in the part of the screen that is free: free = { left, right, bottom, top } shares 0..1.
function M.frame(x0, x1, y0, y1, free, snap)
	free = free or { 0, 1, 0, 1 }
	local asp = M.w / max(1, M.h)
	local fw, fh = free[2] - free[1], free[4] - free[3]
	local h = max((y1 - y0) / fh, (x1 - x0) / (asp * fw))
	base.h = h
	base.x = (x0 + x1) / 2 - ((free[1] + free[2]) / 2 - 0.5) * h * asp
	base.y = (y0 + y1) / 2 - ((free[3] + free[4]) / 2 - 0.5) * h
	M.still = nil
	if snap then M.snap() end
end
--- A place of its own (the window of a beast, a chest): the eye, where it looks, the angle.
function M.look(x, y, z, tx, ty, tz, fov) M.still = { x = x, y = y, z = z, tx = tx, ty = ty, tz = tz, fov = fov or FOV } end

function M.snap() s.x, s.y, s.h, s.zk, s.zt, s.trauma, s.kick = base.x, base.y, base.h, 0, 0, 0, 0 end
function M.glide(v) s.speed = v or 4 end
function M.shake(v) s.trauma = min(1, s.trauma + v) end
function M.punch(v) s.kick = max(s.kick, v) end
--- Comes closer to a point: k 0..1, h: the height of the picture there.
function M.focus(x, y, h, k, speed) s.zx, s.zy, s.zh, s.zt, s.zs = x, y, h, k or 1, speed or 5 if s.zk < 0.01 then s.fx, s.fy, s.fh = x, y, h end end
function M.relax(speed) s.zt, s.zs = 0, speed or 2.6 end

local function place(px, py, pz, rot, fov)
	s.px, s.py, s.pz, s.rot, s.pf = px, py, pz, rot, fov
	s.inv = vmath.conj(rot)
	go.set_position(v3(px, py, pz), CAM)
	go.set_rotation(rot, CAM)
	go.set(URL, "fov", fov)
	go.set(URL, "aspect_ratio", M.w / max(1, M.h))
end

function M.update(dt)
	s.t = s.t + dt
	local q = 1 - exp(-dt * s.speed)
	s.x, s.y, s.h = s.x + (base.x - s.x) * q, s.y + (base.y - s.y) * q, s.h + (base.h - s.h) * q
	local z = 1 - exp(-dt * (s.zs or 5))
	s.zk = s.zk + (s.zt - s.zk) * z
	if s.zt > 0 then local f = 1 - exp(-dt * 7) s.fx, s.fy, s.fh = s.fx + (s.zx - s.fx) * f, s.fy + (s.zy - s.fy) * f, s.fh + (s.zh - s.fh) * f end
	s.trauma, s.kick = max(0, s.trauma - dt * 1.9), max(0, s.kick - dt * 3.2)
	local tr = M.shake_on and s.trauma ^ 2 or 0
	local wob = rot_z(sin(s.t * 60 + 1) * 0.018 * tr)
	local a = M.still
	if a then
		local dx, dy, dz = a.tx - a.x, a.ty - a.y, a.tz - a.z
		local d = math.sqrt(dx * dx + dy * dy + dz * dz) * 0.012 * tr
		place(a.x + sin(s.t * 71) * d, a.y + sin(s.t * 83 + 2) * d, a.z, rot_y(math.atan2(-dx, -dz)) * rot_x(math.atan2(dy, math.sqrt(dx * dx + dz * dz))) * wob, a.fov * (1 - 0.05 * s.kick))
		return
	end
	local x, y, h = s.x, s.y, s.h
	if s.zk > 0.001 then x, y, h = x + (s.fx - x) * s.zk, y + (s.fy - y) * s.zk, h + (s.fh - h) * s.zk end
	h = h * (1 - 0.045 * s.kick)
	x = x + (sin(s.t * 71) + sin(s.t * 43 + 1)) * 0.013 * tr * h
	y = y + sin(s.t * 83 + 2) * 0.018 * tr * h
	local d = h / 2 / tan(FOV / 2)
	place(x, y + sin(TILT) * d, cos(TILT) * d, rot_x(-TILT) * wob, FOV)
end

--- A point of the world -> pixels of the window; the third number: how large one unit is there, in pixels.
function M.project(x, y, z)
	if not s.inv then return 0, 0, 1 end
	local v = vmath.rotate(s.inv, v3(x - s.px, y - s.py, (z or 0) - s.pz))
	local f = max(0.1, -v.z)
	local k = M.h / 2 / (f * tan(s.pf / 2))
	return M.w / 2 + v.x * k, M.h / 2 + v.y * k, k
end
--- Pixels of the window -> a point of the plane z.
function M.plane(px, py, z)
	local ty = tan(s.pf / 2)
	local d = vmath.rotate(s.rot, v3((px / M.w * 2 - 1) * ty * M.w / M.h, (py / M.h * 2 - 1) * ty, -1))
	local t = ((z or 0) - s.pz) / min(-0.05, d.z)
	return s.px + d.x * t, s.py + d.y * t
end
function M.size(w, h) M.w, M.h = w, h end
return M
