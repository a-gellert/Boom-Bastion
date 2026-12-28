-- The dotted line of the shot, the ring under the one who shoots.
local models = require("src.view.models")
local M = {}
local v3, v4 = vmath.vector3, vmath.vector4
local dots, ring, N = {}, nil, 34
local min, max, sin = math.min, math.max, math.sin

--- pts: { x, y, x, y, ... } of the way; c: colour; t: time, the dots run along the line.
function M.draw(pts, c, t, k)
	local n = #pts / 2
	local run = (t * 3.2) % 1
	for i = 1, N do
		local o = dots[i]
		local at = (i - 1 + run) * 1.0 + 1
		local a = math.floor(at)
		if a + 1 <= n then
			local f = at - a
			local x = pts[a * 2 - 1] + (pts[a * 2 + 1] - pts[a * 2 - 1]) * f
			local y = pts[a * 2] + (pts[a * 2 + 2] - pts[a * 2]) * f
			if not o then o = models.take("light") dots[i] = o models.anim(o, v4(13, 0, 1, 0)) end
			local q = 1 - at / n
			local s = 0.075 + 0.085 * q
			go.set_position(v3(x, y, 0.85), o.id)
			go.set_scale(v3(s), o.id)
			models.tint(o, v4(c.x, c.y, c.z, min(1, 0.35 + q) * min(1, at * 0.8) * (k or 1)))
			o.off = false
		elseif o and not o.off then o.off = true go.set_scale(v3(0.0001), o.id) end
	end
end
function M.hide() for i, o in pairs(dots) do models.give(o) dots[i] = nil end end

function M.ring(x, y, t, c, on)
	if not on then if ring then models.give(ring) ring = nil end return end
	if not ring then ring = models.take("light") models.anim(ring, v4(9, 0, 1, 0)) end
	go.set_position(v3(x, y, 0.80), ring.id)
	go.set_scale(v3(0.80 + 0.05 * sin(t * 5)), ring.id)
	models.tint(ring, v4(c.x, c.y, c.z, 0.95))
end
return M
