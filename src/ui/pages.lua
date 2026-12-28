-- The menu: a line with the wealth, the tabs and the pages. Everything is drawn anew when something changes (app.redraw()).
local K = require("src.ui.kit")
local V = require("src.ui.view")
local X = require("src.ui.parts")
local app = require("src.app")
local i18n = require("src.platform.i18n")
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local levels = require("src.data.levels_db")
local themes = require("src.data.themes_db")
local P = require("src.meta.profile")
local crew = require("src.meta.crew")
local isle = require("src.meta.island")
local pr = require("src.meta.progress")
local war = require("src.meta.war")
local shop = require("src.meta.shop")
local clock = require("src.meta.clock")
local work = require("src.game.workshop")
local home = require("src.view.home")
local M = {}
local C, t, num = K.C, i18n.t, i18n.num
local v3 = vmath.vector3
local min, max, floor, ceil = math.min, math.max, math.floor, math.ceil
local ticks = {}
local NAV = 176
local FULL = { build = true }
local SUB = { map = "home", trip = "home", build = "home" }
local go_to = function(page) return function() app.send("page", page) end end
local open = function(name, arg) return function() app.send("popup", name, arg) end end

local function area() return { l = NAV + 26, r = V.w - 26, t = V.h - 112, b = 22 } end
--- Shares of the screen for the island of the player.
function M.free()
	if app.page == "build" then return { 150 / V.w, 1 - 430 / V.w, 236 / V.h, 1 - 110 / V.h } end
	return { 350 / V.w, 1 - 560 / V.w, 0.03, 1 - 110 / V.h }
end

-- a text that is counted every second
local function live(node, fn, size, w) ticks[#ticks + 1] = { n = node, fn = fn, size = size, w = w } end

-- =============================================================== FRAME OF THE MENU
local function pill(x, y, w, icon, n, on, id)
	K.box(x - w / 2, y, w, 72, "plate")
	K.icon(x - w + 34, y + 2, 76, icon, nil, { l = "m" })
	K.text(x - w / 2 + (on and 14 or 32), y + 1, num(n), 38, C.white, { w = w - (on and 150 or 100) })
	if on then K.button({ id = id, x = x - 34, y = y, w = 64, h = 62, kind = "green", icon = "s_plus", isize = 40, on = on }) end
	return x - w - 30
end
local function top()
	local y, d = V.h - 60, P.data
	local x = V.w - 26
	K.button({ id = "settings", x = x - 46, y = y, w = 92, h = 88, kind = "violet", icon = "s_gear", on = open("settings") })
	x = pill(x - 112, y, 250, "i_gem", d.gems, open("jump", "gems"), "add_gems")
	pill(x, y, 280, "i_gold", d.gold, open("jump", "gold"), "add_gold")
	if SUB[app.page] then K.button({ id = "back", x = NAV + 74, y = y, w = 96, h = 88, kind = "violet", icon = "s_back", on = go_to("home") }) end
end

local TABS = { { "shop", "i_bag" }, { "crew", "i_cards" }, { "home", "i_isle" }, { "raids", "i_trophy" }, { "tasks", "i_scroll" } }
local function nav()
	local b = app.badges or {}
	local on = SUB[app.page] or app.page
	local w = NAV
	K.box(w / 2, V.h / 2, V.h + 20, w, "nav", nil, { rot = -90 })
	local h = V.h / 5
	for i, q in ipairs(TABS) do
		local y = V.h - h * (i - 0.5)
		local sel = on == q[1]
		if sel then K.box(w / 2 + 2, y, w + 4, h, "nav_on") end
		local n = K.icon(w / 2, y + 18, sel and 116 or 96, q[2], nil, { l = "m" })
		K.text(w / 2, y - h / 2 + 34, t("tab_" .. q[1]), 28, sel and C.white or C.dim, { w = w - 16 })
		K.button({ id = "tab_" .. q[1], x = w / 2, y = y, w = w, h = h, kind = "none", on = go_to(q[1]), nodes = { n } })
		if b[q[1]] and b[q[1]] > 0 then K.badge(w - 36, y + h / 2 - 40, b[q[1]]) end
	end
end
local function title(a, s, sub)
	K.text(a.l + 160, V.h - 46, s, 48, C.white, { pivot = "w", w = V.w - 1000 })
	if sub then K.text(a.l + 160, V.h - 88, sub, 28, C.dim, { pivot = "w", w = V.w - 1000 }) end
end
local function empty_back(a) K.box(V.w / 2, V.h / 2, V.w + 8, V.h + 8, "white", K.hex("0a2546", a or 0.86)) end
local function locked(icon, head, text)
	local x = (NAV + V.w) / 2
	K.box(x, V.h / 2, 900, 520, "panel_dark")
	K.icon(x, V.h / 2 + 90, 230, icon, K.hex("6a7ea4"), { l = "m" })
	K.icon(x, V.h / 2 + 80, 100, "s_lock", nil, { l = "t" })
	K.text(x, V.h / 2 - 70, head, 48, C.gold, { w = 800 })
	K.text(x, V.h / 2 - 150, text, 34, C.white, { w = 780, wrap = true, h = 100 })
end

-- ==================================================================== THE MAIN PAGE
local function side(x, y, icon, label, o)
	o = o or {}
	local s = o.s or 138
	local n = K.box(x, y, s, s, "card")
	local q = K.icon(x, y + 14, s * 0.76, icon, o.dark and K.hex("6a7ea4") or nil, { l = "m" })
	K.text(x, y - s / 2 + 22, label, 25, o.color or C.white, { w = s - 6 })
	K.button({ id = o.id, x = x, y = y, w = s, h = s, kind = "none", on = o.on, nodes = { n, q } })
	if o.dark then K.icon(x + s * 0.3, y + s * 0.3, 40, "s_lock", nil, { l = "t" }) end
	if o.badge then K.badge(x + s / 2 - 12, y + s / 2 - 12, o.badge) end
	if o.shine then gui.animate(q, "euler.z", 7, gui.EASING_INOUTSINE, 0.5, 0, nil, gui.PLAYBACK_LOOP_PINGPONG) end
	return n
end

function M.home()
	local a = area()
	local d = P.data
	local b = app.badges or {}
	-- the left column
	local x, y, step = a.l + 78, V.h - 96, 152
	side(x, y, "i_gift", t("login"), { id = "login", badge = b.login, shine = b.login, on = open("login") })
	local free = pr.free_left()
	side(x, y - step, free > 0 and "i_chest1" or "i_open1", free > 0 and "" or t("free"), { id = "free_chest", badge = free <= 0 and true or nil, shine = free <= 0, on = function() app.send("free_chest") end })
	if free > 0 then live(K.text(x, y - step - 47, X.time(free), 25, C.dim, { w = 130 }), function() local l = pr.free_left() if l <= 0 then app.redraw() end return X.time(l) end, 25, 130) end
	local trip = d.map >= E.TRIP_FROM
	side(x, y - step * 2, "i_ship", t("trip"), { id = "trip", dark = not trip, badge = b.trip, on = trip and go_to("trip") or function() app.note(t("opens_level", E.TRIP_FROM), "s_lock") end })
	side(x, y - step * 3, "i_swords", t("duel"), { id = "duel", on = function() app.send("duel") end })
	if app.offer then side(x, y - step * 4, app.offer == "starter" and "i_gem3" or "i_star", t("p_" .. app.offer), { id = "offer", color = C.gold, shine = true, on = open("offer", app.offer) }) end
	-- the right side: the island, the way, the battle
	local w = 500
	local px = a.r - w / 2
	local n = min(60, d.map + 1)
	local sky = ceil(n / 10)
	K.box(px, 262, w, 480, "panel_dark", nil, { a = 0.94 })
	local sx = px - w / 2 + 90
	local card = K.box(px, 400, w - 44, 164, "card")
	K.icon(sx, 404, 140, "i_i_" .. levels.SKIES[sky], nil, { l = "m" })
	K.text(sx + 84, 440, t("sky_" .. levels.SKIES[sky]), 34, C.white, { pivot = "w", w = w - 210 })
	local st = war.sky_stars(sky)
	K.icon(sx + 104, 390, 44, "i_star", nil, { l = "m" })
	K.text(sx + 134, 390, st .. " / 30", 32, C.gold, { pivot = "w", w = 140 })
	K.text(sx + 84, 346, t("map_open"), 26, C.dim, { pivot = "w", w = w - 210 })
	K.button({ id = "map", x = px, y = 400, w = w - 44, h = 164, kind = "none", on = go_to("map"), nodes = { card } })
	if b.stars and b.stars > 0 then K.badge(px + w / 2 - 34, 474, b.stars) end
	local all = d.map >= 60
	local q = K.button({ id = "battle", x = px, y = 224, w = w - 44, h = 164, kind = "main", text = t("battle"), sub = all and t("map_done") or t("level_n", n), size = 66, on = open("level", n) })
	gui.animate(q.bg, "scale", v3(1.02, 1.02, 1), gui.EASING_INOUTSINE, 0.8, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
	local bw = (w - 56) / 2
	K.button({ id = "build", x = px - bw / 2 - 6, y = 86, w = bw, h = 108, kind = "blue", icon = "s_hammer", text = t("build"), size = 34, on = go_to("build"), badge = b.build })
	K.button({ id = "crystal", x = px + bw / 2 + 6, y = 86, w = bw, h = 108, kind = "violet", icon = "b_heart", isize = 58, text = t("crystal"), sub = t("lv", d.crystal), size = 32, on = open("crystal"), badge = b.crystal })
	-- what the shelter is worth
	local s = isle.load()
	local cx = (350 + V.w - 560) / 2 + 0
	K.box(cx, V.h - 60, 330, 66, "plate")
	K.icon(cx - 128, V.h - 60, 50, "s_sword", C.gold, { l = "m" })
	local power = 0
	for _, z in ipairs(s.crew) do power = power + crew.power(z[1]) end
	K.text(cx + 20, V.h - 59, t("power_n", num(power + isle.power(s))), 34, C.white, { w = 240 })
end

-- ============================================================================ THE MAP
local SW, NODE = 2060, 112
local function node_x(n) local sky, i = ceil(n / 10), (n - 1) % 10 return (sky - 1) * SW + 560 + i * 152 end
local function node_y(n, h) return -h * 0.52 + math.sin(n * 1.15) * h * 0.17 end
local veil
--- The sky behind the map: k is 1 at the border of two skies, 0 further in.
local function map_sky()
	local f = max(0, min(5.999, (veil.s.pos + veil.s.w * 0.5) / SW))
	local i, q = floor(f), f % 1
	local j = q < 0.5 and max(0, i - 1) or min(5, i + 1)
	local d = min(q, 1 - q)
	local k = i == j and 0 or max(0, min(1, (0.17 - d) / 0.12))
	if k == veil.k and i == veil.i then return end
	veil.k = k
	if i ~= veil.i then veil.i = i app.send("map_sky", levels.SKIES[i + 1]) end
	local a, b = themes[levels.SKIES[i + 1]], themes[levels.SKIES[j + 1]]
	local m = 0.5 * max(0, 1 - d / 0.05)
	for n, key in ipairs({ "sky_a", "sky_b", "cloud_lit" }) do
		local x, y = a[key], b[key]
		gui.set_color(veil[n], vmath.vector4(x[1] + (y[1] - x[1]) * m, x[2] + (y[2] - x[2]) * m, x[3] + (y[3] - x[3]) * m, k * (n == 3 and 0.75 or 1)))
	end
end
function M.map()
	local d = P.data
	local h = V.h
	local now = min(60, d.map + 1)
	K.keep = K.keep or {}
	if app.map_fresh ~= false then app.map_fresh = false K.keep.map = node_x(now) - (V.w - NAV) * 0.55 end
	-- the real sky is behind the map; at the border of two skies their colours close it and the scene changes
	local cx, cw = NAV + (V.w - NAV) / 2, V.w - NAV
	veil = { K.box(cx, h / 2, cw, h, "white", C.white), K.box(cx, h * 0.45, cw, h * 0.92, "fade_b", C.white), K.box(cx, h * 0.14, cw, h * 0.30, "fade_b", C.white) }
	K.box(cx, h / 2, cw, h, "white", K.hex("0c2a50", 0.16))
	veil.s = K.hscroll("map", NAV, V.h, V.w - NAV, h, SW * 6, function()
		for sky = 1, 6 do
			local id = levels.SKIES[sky]
			local x0 = (sky - 1) * SW
			local op = d.map >= sky * 10 - 10
			K.icon(x0 + 240, -h * 0.40, 420, "i_i_" .. id, op and C.white or K.hex("5a6c90"), { l = "m" })
			K.box(x0 + 240, -h * 0.63, 440, 104, "ribbon_blue", nil, { l = "m", slice = 0 })
			K.text(x0 + 240, -h * 0.63 + 10, t("sky_" .. id), 38, C.white, { w = 300 })
			-- the stars of the sky and what they bring
			local st = war.sky_stars(sky)
			K.icon(x0 + 180, -h * 0.72, 54, "i_star", nil, { l = "m" })
			K.text(x0 + 216, -h * 0.72, st .. " / 30", 38, C.gold, { pivot = "w", w = 170 })
			for i, q in ipairs(E.STARS) do
				local x, y = x0 + 240 + (i - 2) * 140, -h * 0.84
				local state = pr.star_state(sky, i, st)
				local n = K.box(x, y, 126, 138, state == "ready" and "card_on" or "card")
				X.tile(x, y + 12, 104, q[2])
				K.text(x, y - 54, q[1], 28, state == "far" and C.dim or C.gold)
				if state == "taken" then K.box(x, y, 126, 138, "soft", C.shade, { l = "m" }) K.icon(x, y, 78, "s_check", C.green, { l = "t" })
				elseif state == "ready" then K.button({ id = "stars" .. sky .. "_" .. i, x = x, y = y, w = 126, h = 138, kind = "none", nodes = { n }, on = function() app.send("star", sky, i) end }) end
			end
		end
		for n = 1, 60 do
			local x, y = node_x(n), node_y(n, h)
			local passed, cur = n <= d.map, n == d.map + 1
			if n % 10 ~= 0 then
				local x2, y2 = node_x(n + 1), node_y(n + 1, h)
				for i = 1, 3 do local k = i / 4 K.box(x + (x2 - x) * k, y + (y2 - y) * k, 18, 18, "round", n <= d.map and C.gold or K.hex("ffffff", 0.45)) end
			end
			local boss = n % 10 == 0 and levels.raw[n].boss
			local s = boss and 160 or NODE
			if cur then X.glow(x, y, s * 2.3, C.gold, { a = 0.8 }) end
			local nodes = { K.box(x, y - 5, s + 12, s + 12, "round", K.hex("0c2a50")), K.box(x, y, s, s, "round", passed and K.hex("3fb950") or cur and K.hex("ffb01e") or K.hex("4f6f9e")) }
			if boss then
				nodes[#nodes + 1] = K.box(x, y, s * 0.74, s * 0.84, "h_" .. boss, passed and C.white or cur and C.white or K.hex("5a6c90"), { l = "m" })
				K.text(x, y - s * 0.40, n, 34, C.white)
			else nodes[#nodes + 1] = K.text(x, y + (passed and 6 or 2), n, 46, (passed or cur) and C.white or K.hex("b8c8e0")) end
			if passed then X.stars(x, y - s / 2 - 8, 34, war.stars(n)) end
			-- what waits there
			local g = levels.gives[n]
			if not passed and g[1] then
				local img = X.prize(g[1])
				local py = y + s / 2 + 44
				K.box(x, py, 80, 80, "round", K.hex("0c2a50", 0.8), { l = "m" })
				if g[1][1] == "hero" then K.box(x, py, 54, 64, img, nil, { l = "m" }) else K.icon(x, py, 62, img, nil, { l = "m" }) end
			end
			if passed or cur then K.button({ id = "node" .. n, x = x, y = y, w = s + 20, h = s + 20, kind = "none", nodes = nodes, on = open("level", n) }) end
		end
	end)
	local a = area()
	K.box(a.l + 330, V.h - 58, 500, 76, "plate", nil, { l = "m" })
	K.text(a.l + 330, V.h - 56, t("map"), 42, C.white, { w = 420 })
end

-- ======================================================================== THE WORKSHOP
local TOOL = 104
local grid
--- The cells stay on the island while the camera moves.
local function lay_grid()
	local x, y, k = home.at(1, 1)
	if x == grid.x and y == grid.y and k == grid.k then return end
	grid.x, grid.y, grid.k = x, y, k
	x, y = V.px(x, y)
	gui.set_position(grid.node, v3(x, y, 0))
	gui.set_scale(grid.node, v3(k / V.s / 100, k / V.s / 100, 1))
end
function M.build()
	if not work.on then return end
	local s = work.s
	local d = P.data
	-- the cells: brighter where a piece will hold
	grid = { node = K.holder(K.cur.b) } -- a cell is 100 units there
	local function cell(c, r, size, img, color) local n = K.box((c - 1) * 100, (r - 1) * 100, size, size, img, color) gui.set_parent(n, grid.node, false) return n end
	lay_grid()
	for r = 1, E.ROWS do
		for c = 1, s.w do
			if not isle.at(s, c, r) and not isle.who(s, c, r) then
				local ok = r == 1 or isle.at(s, c, r - 1) or isle.at(s, c - 1, r) or isle.at(s, c + 1, r)
				if ok then cell(c, r, 94, "soft", K.hex("0f4a9a", 0.42)) cell(c, r, 82, "soft", K.hex("dff4ff", 0.34)) elseif r <= 4 then cell(c, r, 82, "soft", K.hex("0f4a9a", 0.16)) end
			end
		end
	end
	if work.who then
		for c = 1, s.w do for r = 1, E.ROWS + 1 do
			if isle.stand(s, c, r) and not isle.who(s, c, r) then
				local n = cell(c, r, 56, "ring", C.gold)
				gui.animate(n, "scale", v3(0.8, 0.8, 1), gui.EASING_INOUTSINE, 0.5, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
			end
		end end
	end
	-- the head: back, weight, gold, done
	local y = V.h - 60
	K.button({ id = "back", x = 74, y = y, w = 96, h = 88, kind = "violet", icon = "s_back", on = function() app.send("build_exit") end })
	local full = work.weight > work.lift
	local mw = min(620, V.w - 1130)
	K.icon(176, y, 66, "s_weight", full and C.red or C.white, { l = "m" })
	X.meter(222 + mw / 2, y, mw, 52, work.weight / work.lift, full and C.red or work.weight > work.lift * 0.92 and C.orange or C.green, t("weight", work.weight, work.lift))
	K.button({ id = "done", x = V.w - 156, y = y, w = 260, h = 92, kind = "green", icon = "s_check", text = t("done"), size = 38, on = function() app.send("build_done") end })
	pill(V.w - 312, y, 280, "i_gold", d.gold, open("jump", "gold"), "add_gold")
	-- the tools
	for i, q in ipairs({ { "undo", "s_undo", "violet", #work.undo == 0 }, { "wizard", "s_wand", "main" }, { "clear", "s_trash", "red" } }) do
		K.button({ id = q[1], x = 74, y = V.h - 190 - (i - 1) * (TOOL + 34), w = TOOL, h = TOOL, kind = q[3], icon = q[2], off = q[4], on = function() app.send("build_tool", q[1]) end })
		K.text(74, V.h - 190 - (i - 1) * (TOOL + 34) - TOOL / 2 - 12, t("tool_" .. q[1]), 22, C.white, { w = 136 })
	end
	-- the pieces
	K.box(V.w / 2, 104, V.w + 20, 216, "panel_dark")
	local list = {}
	for _, b in ipairs(B.list) do if b.kind ~= "heart" then list[#list + 1] = b end end
	local w = max(142, (V.w - 60) / #list - 8)
	K.hscroll("pieces", 24, 208, V.w - 48, 206, #list * (w + 8), function()
		for i, b in ipairs(list) do
			local x, yy = (i - 1) * (w + 8) + w / 2, -106
			local op = isle.open(b)
			local on = work.sel == b.key and not work.who
			local left = isle.left(s, b.key)
			local n = K.box(x, yy, w, 180, on and "card_on" or "card")
			local ic = K.icon(x, yy + 24, 104, "b_" .. b.key, not op and K.hex("4a5c80") or left <= 0 and K.hex("a8b4cc") or nil, { l = "m" })
			if op then
				K.text(x, yy - 60, "x" .. left, 38, left > 0 and C.white or C.red)
				K.box(x - w / 2 + 30, yy + 64, 48, 50, "level", nil, { l = "m" })
				K.text(x - w / 2 + 30, yy + 65, isle.block_level(b.key), 27, C.white, { flat = true })
				if not d.seen_b[b.key] and b.from > 0 then K.badge(x + w / 2 - 22, yy + 72, true) end
			else
				K.icon(x, yy + 24, 58, "s_lock", nil, { l = "t" })
				K.text(x, yy - 60, t("level_short", b.from), 27, C.dim, { w = w - 12 })
			end
			K.button({ id = "piece_" .. b.key, x = x, y = yy, w = w, h = 180, kind = "none", quiet = true, nodes = { n, ic }, on = function() if op then app.send("piece", b.key) else app.note(t("opens_level", b.from), "s_lock") end end })
		end
	end)
	-- what is in the hand
	local pw = 392
	local px, pt = V.w - pw / 2 - 20, V.h - 122
	if work.who then
		local k = work.who
		K.box(px, pt - 260, pw, 520, "panel")
		X.hero(px, pt - 150, 180, k, { lv = d.lv[k] })
		K.text(px, pt - 296, t("h_" .. k), 38, C.gold, { w = pw - 50 })
		K.text(px, pt - 396, t("a_" .. k), 28, C.white, { w = pw - 56, wrap = true, h = 130 })
		K.text(px, pt - 490, t("put_beast"), 24, C.dim, { w = pw - 50 })
		return
	end
	local b = B.by_key[work.sel]
	local lv = isle.block_level(b.key)
	local up = isle.block_price(b.key)
	K.box(px, pt - 346, pw, 692, "panel")
	K.icon(px - pw / 2 + 84, pt - 84, 124, "b_" .. b.key, nil, { l = "m" })
	K.text(px - pw / 2 + 156, pt - 56, t("b_" .. b.key), 38, C.white, { pivot = "w", w = pw - 186 })
	K.text(px - pw / 2 + 156, pt - 104, t("lv", lv), 30, C.gold, { pivot = "w", w = pw - 186 })
	local function line(yy, icon, c, s1, s2)
		K.icon(px - pw / 2 + 52, yy, 46, icon, c, { l = "m" })
		K.text(px - pw / 2 + 86, yy, s1, 32, C.white, { pivot = "w", w = 150 })
		if s2 then K.text(px - pw / 2 + 96 + min(150, K.text_w(s1, 32)), yy, s2, 27, C.green, { pivot = "w", w = 120 }) end
	end
	line(pt - 180, "s_shield", C.blue, num(B.hp(b.key, lv)), up and "+" .. num(B.hp(b.key, lv + 1) - B.hp(b.key, lv)))
	K.icon(px + 74, pt - 180, 46, "s_weight", C.white, { l = "m" })
	K.text(px + 106, pt - 180, b.w, 32, C.white, { pivot = "w" })
	K.text(px, pt - 290, t("bd_" .. b.key), 28, C.white, { w = pw - 56, wrap = true, h = 150 })
	local bw = pw - 48
	if isle.can_buy(b.key) then
		X.price({ id = "buy_piece", x = px, y = pt - 462, w = bw, h = 104, size = 40, kind = "main", price = { "gold", isle.piece_price(b.key) }, on = function() app.send("buy_piece", b.key) end })
		K.text(px, pt - 398, t("one_more"), 26, C.dim, { w = bw })
	else K.text(px, pt - 450, t("all_bought"), 28, C.dim, { w = bw }) end
	if up then
		K.text(px, pt - 540, t("raise_piece"), 26, C.dim, { w = bw })
		X.price({ id = "raise_piece", x = px, y = pt - 604, w = bw, h = 104, size = 40, kind = "blue", price = { "gold", up }, on = function() app.send("raise_piece", b.key) end })
	else K.text(px, pt - 590, t("max_level"), 32, C.gold, { w = bw }) end
end

-- ========================================================================== THE CREW
function M.sorted()
	local own, closed = {}, {}
	for _, h in ipairs(H.list) do local l = crew.has(h.key) and own or closed l[#l + 1] = h end
	table.sort(own, function(x, y)
		local a, b = crew.ready(x.key), crew.ready(y.key)
		if a ~= b then return a end
		local p, q = crew.power(x.key), crew.power(y.key)
		if p ~= q then return p > q end
		return x.n < y.n
	end)
	return own, closed
end

function M.crew()
	empty_back()
	local a = area()
	local pick = app.pick
	local places = isle.places()
	local d = P.data
	local w = 164
	local pw = 420
	local cx = a.l + pw / 2
	K.box(cx, (a.t + a.b) / 2, pw, a.t - a.b, "panel_dark")
	K.text(cx, a.t - 40, pick and t("pick_who") or t("on_isle"), 38, pick and C.gold or C.white, { w = pw - 40 })
	for i = 1, places do
		local q = d.crew[i]
		local col, row = (i - 1) % 2, floor((i - 1) / 2)
		local x, y = cx + (col - 0.5) * (w + 18), a.t - 176 - row * (w * 1.25 + 14)
		if i == places and places % 2 == 1 then x = cx end
		if q then
			if pick then X.glow(x, y, w * 1.9, C.gold, { a = 0.7 }) end
			X.hero(x, y, w, q[1], { id = "place" .. i, lv = d.lv[q[1]], on = function() if pick then app.send("swap", q[1]) else app.send("popup", "hero", q[1]) end end })
		else K.box(x, y, w, w * 1.25, "hole") K.icon(x, y, 60, "s_person", C.dim, { l = "m" }) end
	end
	if pick then K.button({ id = "cancel", x = cx, y = a.b + 62, w = pw - 60, h = 98, kind = "violet", text = t("cancel"), on = function() app.send("cancel") end })
	else K.button({ id = "best", x = cx, y = a.b + 62, w = pw - 60, h = 98, kind = "blue", icon = "s_star", text = t("best_crew"), size = 34, on = function() app.send("best") end }) end
	if places < 5 then K.text(cx, a.b + 134, t("more_places"), 24, C.dim, { w = pw - 40, wrap = true, h = 54 }) end
	-- all of them
	local gl, gw = a.l + pw + 26, a.r - a.l - pw - 50
	local own, closed = M.sorted()
	local n = max(5, floor(gw / 196))
	local gap = 14
	w = (gw - gap * (n - 1)) / n
	local rh = w * 1.25 + w * 0.30 + 16
	local function rows(l) return ceil(#l / n) end
	K.scroll("crew", gl, a.t, gw, a.t - a.b, rows(own) * rh + 132 + rows(closed) * rh + 20, function()
		local y = -32
		K.text(4, y, t("crew_own", #own, #H.list), 34, C.white, { pivot = "w", w = gw - 10 })
		y = y - 30
		for i, h in ipairs(own) do
			local x, yy = ((i - 1) % n) * (w + gap) + w / 2, y - floor((i - 1) / n) * rh - w * 0.625
			X.hero(x, yy, w, h.key, { id = "hero_" .. h.key, lv = d.lv[h.key], bar = true, new = not d.seen[h.key], on = open("hero", h.key) })
			if isle.in_crew(h.key) then K.box(x - w * 0.36, yy + w * 0.50, 44, 44, "round", C.ink, { l = "t" }) K.icon(x - w * 0.36, yy + w * 0.50, 32, "s_check", C.green, { l = "t" }) end
		end
		y = y - rows(own) * rh - 32
		if #closed > 0 then
			K.text(4, y, t("crew_closed"), 34, C.dim, { pivot = "w", w = gw - 10 })
			y = y - 30
			for i, h in ipairs(closed) do
				local x, yy = ((i - 1) % n) * (w + gap) + w / 2, y - floor((i - 1) / n) * rh - w * 0.625
				X.hero(x, yy, w, h.key, { id = "hero_" .. h.key, dark = true, bar = h.rarity == 4, on = open("hero", h.key) })
				if h.rarity < 4 or h.from > d.map then K.text(x, yy - w * 0.625 - w * 0.13, t("level_short", h.from), w * 0.13, C.dim, { w = w }) end
			end
		end
	end)
end

-- ============================================================================ RAIDS
function M.raids()
	empty_back()
	local d = P.data
	if d.map < E.RAID_FROM then locked("i_trophy", t("raids"), t("raids_text") .. "\n" .. t("opens_level", E.RAID_FROM)) return end
	local a = area()
	pr.week_turn()
	local board = app.board_on
	local W = board and (a.r - a.l) * 0.66 or a.r - a.l
	local cx = a.l + W / 2
	-- the league
	local lg, nx = E.LEAGUES[d.league], E.LEAGUES[d.league + 1]
	K.box(cx, a.t - 66, W, 132, "panel")
	K.icon(a.l + 84, a.t - 64, 142, "i_" .. lg.id, nil, { l = "m" })
	K.text(a.l + 170, a.t - 38, t("league_" .. d.league), 38, C.gold, { pivot = "w", w = W * 0.36 })
	K.text(a.l + W - 28, a.t - 38, nx and t("next_league", nx.gold, nx.gems) or t("league_top"), 26, C.dim, { pivot = "e", w = W * 0.42 })
	local mw = W - 210
	X.meter(a.l + 172 + mw / 2, a.t - 90, mw, 44, nx and (d.cups - lg.at) / (nx.at - lg.at) or 1, C.gold, num(d.cups) .. (nx and " / " .. num(nx.at) or ""))
	-- the three islands
	local y1, y2 = a.t - 148, a.b + 244
	local gap = 14
	local w, h = (W - gap * 2) / 3, y1 - y2
	local cy = (y1 + y2) / 2
	for i, q in ipairs(war.raids()) do
		local x = a.l + w / 2 + (i - 1) * (w + gap)
		K.box(x, cy, w, h, "card")
		K.text(x, cy + h / 2 - 34, t("name_" .. q.name), 32, C.white, { w = w - 30 })
		K.text(x, cy + h / 2 - 70, t("raid_" .. i), 26, ({ C.green, C.gold, C.red })[i], { w = w - 30 })
		local rows = q.side.rows
		local s = min((w - 60) / (q.side.w + 1.6), (h - 260) / (#rows + 0.7))
		X.plan(x, cy - h / 2 + 156, s, q.side.w, rows, q.crew, { flip = true, foe = true, place = q.place })
		K.button({ id = "raid" .. i, x = x, y = cy - h / 2 + 60, w = w - 30, h = 96, kind = i == 3 and "red" or i == 2 and "main" or "green", icon = "i_trophy", text = "+" .. q.cups, size = 42, on = function() app.send("raid", i) end })
	end
	-- the week
	local r = d.raid
	local left = r.day == clock.day() and max(0, E.RAID_CHESTS - r.n) or E.RAID_CHESTS
	K.text(a.l + 6, a.b + 220, t("week", num(d.week.points)), 32, C.white, { pivot = "w", w = W * 0.4 })
	live(K.text(a.l + W * 0.44, a.b + 220, t("ends_in", X.time(clock.to_league())), 26, C.dim, { pivot = "w", w = W * 0.26 }), function() return t("ends_in", X.time(clock.to_league())) end, 26, W * 0.26)
	K.icon(a.l + W - 40, a.b + 220, 54, "i_chest1", nil, { l = "m" })
	K.text(a.l + W - 74, a.b + 220, t("raid_chests", left), 26, left > 0 and C.gold or C.dim, { pivot = "e", w = W * 0.27 })
	local steps = pr.week_steps()
	local s = max(150, (W - 6 * 10) / 7)
	K.hscroll("week", a.l, a.b + 196, W, 196, 7 * (s + 10), function()
		for i, z in ipairs(steps) do
			local x = (i - 1) * (s + 10) + s / 2
			local n = K.box(x, -76, s, 150, z.state == "ready" and "card_on" or "card")
			X.tile(x, -76, 132, z.what)
			if z.state == "taken" then K.box(x, -76, s, 150, "soft", C.shade, { l = "m" }) K.icon(x, -76, 84, "s_check", C.green, { l = "t" }) end
			K.text(x, -174, num(z.at), 30, z.state == "far" and C.dim or C.gold)
			if z.state == "ready" then K.button({ id = "week" .. i, x = x, y = -76, w = s, h = 150, kind = "none", nodes = { n }, on = function() app.send("week_take", i) end }) end
		end
	end)
	if board then M.board({ l = a.l + W + 18, r = a.r, t = a.t, b = a.b }) end
end

function M.board(r)
	local W, cx = r.r - r.l, (r.l + r.r) / 2
	K.box(cx, (r.t + r.b) / 2, W, r.t - r.b, "panel_dark")
	K.text(cx, r.t - 42, t("board"), 34, C.white, { w = W - 60 })
	local list = app.board
	local function note(s, id, text, cmd)
		K.text(cx, (r.t + r.b) / 2 + 50, s, 32, C.dim, { w = W - 70, wrap = true, h = 260 })
		if id then K.button({ id = id, x = cx, y = (r.t + r.b) / 2 - 130, w = W - 60, h = 104, kind = "blue", text = text, size = 34, on = function() app.send(cmd) end }) end
	end
	if app.board_native then note(t("board_native_text"), "native", t("board_open"), "board_native")
	elseif list == nil then note(t("loading"))
	elseif list == false then note(t("board_error"))
	elseif #list == 0 then note(app.can_sign and t("board_sign") or t("board_empty"), app.can_sign and "sign_in", t("sign_in"), "sign_in")
	else
		local bottom = r.b + (app.can_sign and 116 or 14)
		if app.can_sign then K.button({ id = "sign_in", x = cx, y = r.b + 62, w = W - 60, h = 90, kind = "blue", text = t("sign_in"), size = 32, on = function() app.send("sign_in") end }) end
		K.scroll("board", r.l + 14, r.t - 76, W - 46, r.t - 76 - bottom, #list * 78, function()
			for i, z in ipairs(list) do
				local yy = -(i - 0.5) * 78
				K.box((W - 46) / 2, yy, W - 50, 70, z.me and "card_on" or "card")
				if i <= 3 then K.icon(42, yy, 58, "i_lg" .. (7 - i), nil, { l = "m" }) else K.text(42, yy, i, 30, C.dim, { w = 60 }) end
				K.text(80, yy, z.me and (z.name ~= "" and z.name or t("you")) or z.name ~= "" and z.name or t("player"), 30, C.white, { pivot = "w", w = W - 250 })
				K.text(W - 70, yy, num(z.points), 32, C.gold, { pivot = "e", w = 110 })
			end
		end)
	end
end

-- ====================================================================== THE EXPEDITION
function M.trip()
	empty_back()
	local a = area()
	local T = P.data.trip
	title(a, t("trip"), t("trip_text"))
	local W = a.r - a.l
	local cx = (a.l + a.r) / 2
	local fresh = war.trip_free()
	local on = T.on
	local n = on and T.n + 1 or 1
	-- the way
	local s = min(170, (W - 80) / 7 - 12)
	local y = a.t - 118
	K.box(cx, y - 6, W, 226, "panel_dark")
	for i, q in ipairs(E.TRIP_PRIZES) do
		local x = cx + (i - 4) * (s + 14)
		local got = (on or not fresh) and i <= T.n
		if i < 7 then K.icon(x + s / 2 + 7, y + 10, 30, "chevron", i <= T.n and C.gold or C.dim, { l = "m" }) end
		K.box(x, y, s, s, on and i == n and "card_on" or "card")
		X.tile(x, y + 8, s * 0.86, q)
		K.text(x, y - s / 2 - 16, t("fight_n", i), 25, on and i == n and C.gold or C.dim, { w = s })
		if got then K.box(x, y, s, s, "soft", C.shade, { l = "m" }) K.icon(x, y, 84, "s_check", C.green, { l = "t" }) end
	end
	local y1 = y - 130
	local h = y1 - a.b
	if not on and not fresh then
		K.icon(cx, y1 - h * 0.36, 260, "i_ship", nil, { l = "m" })
		live(K.text(cx, y1 - h * 0.70, t("trip_later", X.time(clock.to_day())), 38, C.white, { w = W - 100 }), function() return t("trip_later", X.time(clock.to_day())) end, 38, W - 100)
		X.price({ id = "trip_again", x = cx, y = a.b + 74, w = 480, h = 116, size = 42, price = { "gems", E.TRIP_GEMS }, on = function() app.send("trip_again") end })
		return
	end
	if not on then
		K.icon(cx, y1 - h * 0.36, 280, "i_ship", nil, { l = "m" })
		K.text(cx, y1 - h * 0.68, t("trip_rules"), 32, C.white, { w = min(W - 100, 1100), wrap = true, h = 120 })
		K.button({ id = "trip_go", x = cx, y = a.b + 76, w = 560, h = 132, kind = "main", text = t("trip_start"), size = 48, on = function() app.send("trip_go") end })
		return
	end
	local c = war.trip()
	local lw = W * 0.56
	K.box(a.l + lw / 2, a.b + h / 2, lw, h, "panel")
	K.text(a.l + lw / 2, y1 - 40, t("fight_n", n) .. " · " .. t("sky_" .. c.place), 34, C.white, { w = lw - 60 })
	local rows = c.sides[2].rows
	local cell = min((lw - 90) / (c.sides[2].w + 1.6), (h - 250) / (#rows + 0.7))
	X.plan(a.l + lw / 2, a.b + 176, cell, c.sides[2].w, rows, c.crews[2], { flip = true, foe = true, place = c.place })
	K.button({ id = "trip_go", x = a.l + lw / 2, y = a.b + 76, w = min(560, lw - 60), h = 120, kind = "main", text = t("fight"), size = 48, on = function() app.send("trip_go") end })
	local rx, rw = a.l + lw + 16 + (W - lw - 16) / 2, W - lw - 16
	K.box(rx, a.b + h / 2, rw, h, "panel_dark")
	K.text(rx, y1 - 40, t("trip_perks"), 32, C.gold, { w = rw - 50 })
	local yy = y1 - 104
	local any = false
	for _, p in ipairs(E.PERKS) do
		local k = T.perks[p.key]
		if k then
			any = true
			K.icon(rx - rw / 2 + 52, yy, 54, p.icon, p.icon:sub(1, 2) == "s_" and C.gold or nil, { l = "m" })
			K.text(rx - rw / 2 + 92, yy, t("perk_" .. p.key, (p.v or 0) * k), 28, C.white, { pivot = "w", w = rw - 120 })
			yy = yy - 64
		end
	end
	if not any then K.text(rx, a.b + h / 2, t("trip_none"), 30, C.dim, { w = rw - 70, wrap = true, h = 200 }) end
end

-- ============================================================================ SHOP
local function product(id, x, y, w, h)
	local q = E.iap_by[id]
	local price = app.price and app.price(id)
	local big = q.items[1][1] == "hero"
	K.box(x, y, w, h, id == "legend" and "card_on" or "card")
	local left = x - w / 2
	if big then X.hero(left + 110, y, min(168, h * 0.68), q.items[1][2]) else K.icon(left + 110, y, min(170, h * 0.74), "s_noads", nil, { l = "m" }) end
	local tx, bw = left + 214, w - 240
	K.text(tx, y + h / 2 - 44, t("p_" .. id), 40, C.white, { pivot = "w", w = bw })
	local lines = {}
	for _, it in ipairs(q.items) do lines[#lines + 1] = it[1] == "noads" and t("p_noads_text") or X.prize_name(it) end
	K.text(tx, y + h / 2 - 76, table.concat(lines, "\n"), 30, C.white, { pivot = "nw", w = bw, wrap = true, h = h - 190 })
	X.price({ id = "buy_" .. id, x = tx + bw / 2, y = y - h / 2 + 62, w = bw, h = 90, size = 38, kind = id == "legend" and "green" or "main", price = { "yan", price or "" }, on = function() app.send("iap", id) end })
end

function M.shop()
	empty_back()
	local a = area()
	local W = min(a.r - a.l - 24, 1560)
	local x0 = (a.l + a.r) / 2 - W / 2 - 6
	local gap = 18
	local list, y = {}, 0
	local anchors = {}
	local function head(key, s, sub, live_fn)
		anchors[key] = y
		local yy = y
		list[#list + 1] = function()
			K.text(6, yy - 38, s, 42, C.white, { pivot = "w", w = W * 0.6 })
			if sub then
				local n = K.text(W - 6, yy - 38, sub, 30, C.dim, { pivot = "e", w = W * 0.38 })
				if live_fn then live(n, live_fn, 30, W * 0.38) end
			end
		end
		y = y - 76
	end
	local function row(n, h, items, draw)
		local w = (W - gap * (n - 1)) / n
		for i, q in ipairs(items) do
			local cx, cy = ((i - 1) % n) * (w + gap) + w / 2, y - floor((i - 1) / n) * (h + gap) - h / 2
			list[#list + 1] = function() draw(q, cx, cy, w, h, i) end
		end
		y = y - ceil(#items / n) * (h + gap) - 14
	end
	if app.price then
		local l = {}
		for _, id in ipairs({ "starter", "legend", "noads" }) do if app.price(id) and shop.offered(id) then l[#l + 1] = id end end
		if #l > 0 then head("packs", t("shop_packs")) row(min(3, max(2, #l)), 310, l, function(id, cx, cy, w, h) product(id, cx, cy, w, h) end) end
	end
	head("cards", t("shop_cards"), t("resets", X.time(clock.to_day())), function() return t("resets", X.time(clock.to_day())) end)
	row(4, 372, shop.offers(), function(q, cx, cy, w, h, i)
		K.box(cx, cy, w, h, "card")
		local cw = min(w - 40, 176)
		X.hero(cx, cy + h / 2 - 18 - cw * 0.625, cw, q.key, { count = q.n, on = open("hero", q.key) })
		local by = cy - h / 2 + 52
		if q.sold then K.text(cx, by, t("sold"), 30, C.dim, { w = w - 20 })
		elseif q.free then X.price({ id = "offer1", x = cx, y = by, w = w - 22, h = 84, size = 32, kind = "green", price = q.video and { "ad" } or { "yan", t("free") }, on = function() app.send("offer", 1) end })
		else X.price({ id = "offer" .. i, x = cx, y = by, w = w - 22, h = 84, size = 34, price = { "gold", q.price }, on = function() app.send("offer", i) end }) end
	end)
	head("chests", t("chests"))
	row(3, 330, E.GEM_CHEST, function(q, cx, cy, w, h, i)
		K.box(cx, cy, w, h, "card")
		K.icon(cx, cy + 46, 186, "i_chest" .. q[1], nil, { l = "m" })
		K.text(cx, cy + h / 2 - 30, t("chest_" .. E.CHESTS[q[1]].id), 30, C.white, { w = w - 24 })
		K.button({ id = "about" .. q[1], x = cx, y = cy + 40, w = w, h = 200, kind = "none", on = open("about", q[1]), nodes = {} })
		K.icon(cx + w / 2 - 34, cy + h / 2 - 70, 46, "s_info", nil, { l = "m" })
		X.price({ id = "gemchest" .. i, x = cx, y = cy - h / 2 + 54, w = w - 24, h = 86, size = 36, price = { "gems", q[2] }, on = function() app.send("gem_chest", i) end })
	end)
	if app.price and app.price("gems_s") then
		head("gems", t("gems"))
		row(3, 330, { "gems_s", "gems_m", "gems_l" }, function(id, cx, cy, w, h, i)
			K.box(cx, cy, w, h, i == 3 and "card_on" or "card")
			K.icon(cx, cy + 40, 180, "i_gem" .. (i == 1 and "" or i), nil, { l = "m" })
			K.text(cx, cy + h / 2 - 34, num(E.iap_by[id].items[1][2]), 42, C.white, { w = w - 24 })
			X.price({ id = "buy_" .. id, x = cx, y = cy - h / 2 + 54, w = w - 24, h = 86, size = 34, kind = "green", price = { "yan", app.price(id) }, on = function() app.send("iap", id) end })
		end)
	end
	head("gold", t("gold"))
	row(3, 330, E.GEM_GOLD, function(q, cx, cy, w, h, i)
		K.box(cx, cy, w, h, "card")
		K.icon(cx, cy + 40, 180, "i_gold" .. (i == 1 and "" or i), nil, { l = "m" })
		K.text(cx, cy + h / 2 - 34, num(q[2]), 42, C.gold, { w = w - 24 })
		X.price({ id = "gemgold" .. i, x = cx, y = cy - h / 2 + 54, w = w - 24, h = 86, size = 36, price = { "gems", q[1] }, on = function() app.send("gem_gold", i) end })
	end)
	if app.anchor then K.keep = K.keep or {} K.keep.shop = -(anchors[app.anchor] or anchors.chests) app.anchor = nil end
	K.scroll("shop", x0, a.t, W, a.t - a.b, -y + 20, function() for _, f in ipairs(list) do f() end end)
end

-- =========================================================================== TASKS
local function task_row(x, y, w, icon, text, have, need, state, prize, id, on)
	K.box(x, y, w, 126, state == "ready" and "card_on" or "card")
	K.icon(x - w / 2 + 66, y, 88, icon, icon:sub(1, 2) == "s_" and C.gold or nil, { l = "m" })
	K.text(x - w / 2 + 124, y + 24, text, 32, state == "taken" and C.dim or C.white, { pivot = "w", w = w - 360 })
	X.meter(x - w / 2 + 124 + (w - 370) / 2, y - 26, w - 370, 34, have / need, state == "ready" and C.green or C.blue, num(have) .. " / " .. num(need))
	local bx = x + w / 2 - 114
	if state == "taken" then K.icon(bx, y, 80, "s_check", C.green, { l = "m" })
	elseif state == "ready" then K.button({ id = id, x = bx, y = y, w = 200, h = 96, kind = "green", text = t("take"), size = 34, on = on })
	elseif prize[1] == "chest" then K.icon(bx, y, 112, (X.prize(prize)), nil, { l = "m" })
	else local img, s, c = X.prize(prize) K.icon(bx - 36, y, 76, img, nil, { l = "m" }) K.text(bx + 8, y, s, 34, c, { pivot = "w", w = 92 }) end
end

local TASK = { battle = "i_swords", win = "i_trophy", ko = "s_star", salvo = "i_cannon", trick = "s_bolt", blocks = "b_wood", sink = "b_heart", upgrade = "s_up", raid = "i_trophy", build = "s_hammer", stars = "i_star" }
local function tab_tasks(a, W, cx)
	pr.tasks_turn()
	local T = P.data.tasks
	local w = (W - 16) / 2
	local rows, y = {}, 0
	local function head(s, left)
		local yy = y
		rows[#rows + 1] = function()
			K.text(6, yy - 30, s, 38, C.white, { pivot = "w", w = W * 0.5 })
			live(K.text(W - 6, yy - 30, t("resets", X.time(left())), 28, C.dim, { pivot = "e", w = W * 0.45 }), function() return t("resets", X.time(left())) end, 28, W * 0.45)
		end
		y = y - 64
	end
	local function put(i, f) local x, yy = w / 2 + ((i - 1) % 2) * (w + 16), y - floor((i - 1) / 2) * 138 - 63 rows[#rows + 1] = function() f(x, yy) end end
	local function block(l, week)
		for i, q in ipairs(l) do
			put(i, function(x, yy) task_row(x, yy, w, TASK[q.key], t("q_" .. q.key), q.have, q.n, pr.task_state(q), { "gems", week and E.WEEKLY_GEMS or E.DAILY_GEMS }, (week and "wtask" or "task") .. i, function() app.send("task", i, week) end) end)
		end
	end
	head(t("daily"), clock.to_day)
	local st, done = pr.day_all()
	block(T.daily, false)
	put(4, function(x, yy) task_row(x, yy, w, "i_gift", t("q_all"), done, 3, st, E.DAILY_ALL, "task_all", function() app.send("task_all") end) end)
	y = y - 290
	head(t("weekly"), clock.to_week)
	block(T.weekly, true)
	y = y - 276
	K.scroll("tasks", cx - W / 2, a.t - 100, W, a.t - 100 - a.b, -y + 10, function() for _, f in ipairs(rows) do f() end end)
end

local function tab_awards(a, W, cx)
	local l = pr.achievements()
	table.sort(l, function(x, y)
		local o = { ready = 1, far = 2, taken = 3 }
		if o[x.state] ~= o[y.state] then return o[x.state] < o[y.state] end
		if x.have / x.n ~= y.have / y.n then return x.have / x.n > y.have / y.n end
		return x.id < y.id
	end)
	local w = (W - 16) / 2
	K.scroll("awards", cx - W / 2, a.t - 100, W, a.t - 100 - a.b, ceil(#l / 2) * 138, function()
		for i, q in ipairs(l) do
			local x, y = w / 2 + ((i - 1) % 2) * (w + 16), -floor((i - 1) / 2) * 138 - 63
			task_row(x, y, w, "i_star", t("ach_" .. q.id), q.have, q.n, q.state, { "gems", q.gems }, "ach_" .. q.id, function() app.send("ach", q.id) end)
		end
	end)
end

function M.tasks()
	empty_back()
	local a = area()
	local W = min(a.r - a.l - 20, 1560)
	local cx = (a.l + a.r) / 2 - 6
	app.tab = app.tab or "daily"
	local b = app.badges or {}
	local tabs = { { "daily", t("tab_tasks"), b.daily }, { "awards", t("awards"), b.ach } }
	local tw = (W - 10) / 2
	for i, q in ipairs(tabs) do
		K.button({ id = "sub_" .. q[1], x = cx - W / 2 + tw / 2 + (i - 1) * (tw + 10), y = a.t - 44, w = tw, h = 84, img = app.tab == q[1] and "tab_on" or "tab", text = q[2], size = 34, on = function() app.tab = q[1] app.redraw() end, badge = q[3] and q[3] > 0 and q[3] or nil })
	end
	if app.tab == "awards" then tab_awards(a, W, cx) else tab_tasks(a, W, cx) end
end

-- =============================================================================== all
function M.build_page(page)
	ticks, veil, grid = {}, nil, nil
	K.open("menu")
	M[page]()
	if not FULL[page] then top() nav() end
	M.tt = 0
end

function M.tick(dt)
	if app.page == "map" and veil then map_sky() elseif app.page == "build" and work.on and grid then lay_grid() end
	M.tt = (M.tt or 0) + dt
	if M.tt < 0.5 then return end
	M.tt = 0
	for _, q in ipairs(ticks) do
		local s = q.fn()
		if s ~= q.s then q.s = s K.retext(q.n, s, q.size, q.w) end
	end
end
return M
