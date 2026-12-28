-- Windows over the menu and the battle. A window is a function without arguments: what it shows is in app.arg.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local X = require("src.ui.parts")
local app = require("src.app")
local i18n = require("src.platform.i18n")
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local levels = require("src.data.levels_db")
local P = require("src.meta.profile")
local crew = require("src.meta.crew")
local isle = require("src.meta.island")
local rewards = require("src.meta.rewards")
local pr = require("src.meta.progress")
local war = require("src.meta.war")
local audio = require("src.platform.audio")
local fight = require("src.game.fight")
local M = {}
local C, t, num = K.C, i18n.t, i18n.num
local v3 = vmath.vector3
local min, max, floor, ceil = math.min, math.max, math.floor, math.ceil
local close = function() app.send("popup") end

local function shade(a)
	local g = K.open("popup")
	g.modal = true
	local n = K.box(V.w / 2, V.h / 2, V.w + 8, V.h + 8, "white", K.hex("06182e", a or 0.80))
	if not app.quiet then K.fade_in(n, 0.15) end
	return g
end
--- A window in the middle; returns x, y of the middle, width, height.
local function window(w, h, head, o)
	o = o or {}
	shade(o.a)
	w, h = min(w, V.w - 40), min(h, V.h - 60)
	local x, y = V.w / 2, V.h / 2 + (o.dy or 0)
	local n = K.box(x, y, w, h, o.img or "panel")
	if head then
		local rw = min(w * 0.94, max(420, K.text_w(head, 50) * 1.6))
		K.box(x, y + h / 2 + 4, rw, 112, o.blue and "ribbon_blue" or "ribbon", nil, { l = "m" })
		K.text(x, y + h / 2 + 16, head, 50, C.white, { w = rw * 0.66 })
	end
	if o.close ~= false then K.button({ id = "close", x = x + w / 2 - 34, y = y + h / 2 - 26, w = 90, h = 86, kind = "red", icon = "s_close", l = "m", on = o.on_close or close }) end
	if not app.quiet then K.pop(K.cur.node, 0.94, 0.16) local p = v3(V.w / 2 * 0.06, V.h / 2 * 0.06, 0) gui.set_position(K.cur.node, p) gui.animate(K.cur.node, "position", v3(), gui.EASING_OUTBACK, 0.16) end
	return x, y, w, h
end

-- ====================================================================== SETTINGS
local function toggle(x, y, w, icon, label, on, id, fn)
	K.box(x, y, w, 96, "card")
	K.icon(x - w / 2 + 54, y, 58, icon, nil, { l = "m" })
	K.text(x - w / 2 + 100, y, label, 34, C.white, { pivot = "w", w = w - 270 })
	K.button({ id = id, x = x + w / 2 - 82, y = y, w = 136, h = 76, kind = on and "green" or "off", text = on and t("on") or t("off"), size = 32, on = fn })
end
function M.settings()
	local s = P.data.settings
	local extra = app.extra or {}
	local more = {}
	if extra.rate then more[#more + 1] = { "rate", t("rate"), "i_star" } end
	if extra.home then more[#more + 1] = { "add_home", t("add_home"), "i_flag" } end
	if extra.fav then more[#more + 1] = { "favorite", t("favorite"), "i_heart" } end
	if extra.share then more[#more + 1] = { "share", t("share"), "s_world" } end
	if extra.invite then more[#more + 1] = { "invite", t("invite"), "s_person" } end
	if extra.community then more[#more + 1] = { "community", t("community"), "s_world" } end
	if app.can_sign then more[#more + 1] = { "sign_in", t("sign_in"), "s_person" } end
	if extra.games then more[#more + 1] = { "games", t("games"), "i_gift" } end
	local rows = ceil(#more / 2)
	local h = (app.touch and 610 or 670) + rows * 116
	local x, y, w = window(820, h, t("settings"))
	local yy = y + h / 2 - 130
	for _, q in ipairs({ { "sound", "s_sound" }, { "music", "s_music" }, { "shake", "s_shake" }, { "direct", "s_drag" } }) do
		local on = s[q[1]]
		if q[1] == "direct" then
			K.box(x, yy, w - 60, 96, "card")
			K.icon(x - w / 2 + 84, yy, 58, q[2], nil, { l = "m" })
			K.text(x - w / 2 + 130, yy, t("aim_way"), 34, C.white, { pivot = "w", w = 230 })
			K.button({ id = "direct", x = x + w / 2 - 210, y = yy, w = 330, h = 76, kind = "blue", text = on and t("aim_push") or t("aim_pull"), size = 30, on = function() app.send("set", "direct") end })
		else toggle(x, yy, w - 60, q[2], t("set_" .. q[1]), on, "set_" .. q[1], function() app.send("set", q[1]) end) end
		yy = yy - 108
	end
	for i, q in ipairs(more) do
		local bw = (w - 76) / 2
		K.button({ id = q[1], x = x - w / 2 + 30 + bw / 2 + ((i - 1) % 2) * (bw + 16), y = yy - floor((i - 1) / 2) * 116 - 4, w = bw, h = 104, kind = "blue", icon = q[3], text = q[2], size = 30, on = function() app.send(q[1]) end })
	end
	yy = yy - rows * 116
	if not app.touch then K.text(x, yy - 4, t("aim_note"), 26, C.dim, { w = w - 70, wrap = true, h = 60 }) end
	K.text(x, y - h / 2 + 34, "Boom Bastion " .. (app.version or "") .. (app.uid and (" · " .. app.uid) or ""), 22, C.dim, { w = w - 60 })
end

-- ========================================================================= PAUSE
function M.pause()
	local s = P.data.settings
	local x, y, w, h = window(720, 640, t("pause"), { close = false })
	K.button({ id = "resume", x = x, y = y + 150, w = 540, h = 130, kind = "main", icon = "s_play", text = t("resume"), size = 48, on = function() app.send("resume") end })
	K.button({ id = "set_sound", x = x - 140, y = y + 10, w = 260, h = 110, kind = s.sound and "blue" or "off", icon = "s_sound", text = s.sound and t("on") or t("off"), size = 36, on = function() app.send("set", "sound") end })
	K.button({ id = "set_music", x = x + 140, y = y + 10, w = 260, h = 110, kind = s.music and "blue" or "off", icon = "s_music", text = s.music and t("on") or t("off"), size = 36, on = function() app.send("set", "music") end })
	K.button({ id = "leave", x = x, y = y - 126, w = 540, h = 116, kind = "red", text = t("give_up"), size = 42, on = function() app.send("leave") end })
	local c = fight.cfg or {}
	K.text(x, y - 226, c.mode == "raid" and t("give_up_raid", -c.lose) or c.mode == "trip" and t("give_up_trip") or t("give_up_free"), 28, C.dim, { w = w - 80, wrap = true, h = 70 })
end

-- ================================================================= A SECOND CHANCE
function M.chance()
	local x, y, w, h = window(800, 620, t("chance"), { close = false })
	X.glow(x, y + 100, 420, C.gold, { l = "m" })
	K.icon(x, y + 104, 230, "b_heart", nil, { l = "m" })
	K.text(x, y - 56, t("chance_text"), 34, C.white, { w = w - 90, wrap = true, h = 120 })
	X.price({ id = "chance_yes", x = x + 150, y = y - 200, w = 420, h = 128, size = 40, text = t("chance_yes"), kind = "green", price = { "ad" }, on = function() app.send("chance", true) end })
	K.button({ id = "chance_no", x = x - 220, y = y - 200, w = 270, h = 110, kind = "violet", text = t("no"), size = 38, on = function() app.send("chance", false) end })
end

-- =================================================================== THE RESULT
local GOAL = { alive = "s_shield", sink = "b_heart", crew = "i_swords", heart = "s_heart", ring = "s_wind" }
function M.goal(g)
	local n = g:match("^fast(%d+)")
	if n then return t("goal_fast", tonumber(n)), "s_clock" end
	return t("goal_" .. g), GOAL[g]
end
local function goals(x, y, w, list, got, step)
	for i = 1, 3 do
		local text = i == 1 and t("goal_win") or M.goal(list[i - 1])
		local yy = y - (i - 1) * step
		K.box(x, yy, w, step - 10, "hole")
		local n = K.icon(x - w / 2 + 42, yy, 50, got[i] and "i_star" or "s_star", not got[i] and K.hex("5a7ab0", 0.9) or nil, { l = "m" })
		if got.pop and got[i] then K.pop(n, 0.1, 0.35, 0.2 + i * 0.22) end
		K.text(x - w / 2 + 80, yy, text, 32, got[i] and C.white or C.dim, { pivot = "w", w = w - 100 })
	end
end

function M.result()
	shade(0.60)
	local r = app.result
	local x, won = V.w / 2, r.won
	local map, two = r.mode == "map", r.mode == "duel"
	local s = r.stats
	local w, h = min(V.w - 60, 1080), two and 520 or 760
	local y = V.h / 2 - 24
	K.box(x, y, w, h, "panel")
	local head = two and t(won and "player_1_won" or "player_2_won") or won and t("win") or t("lose")
	if won or two then X.glow(x, y + h / 2 + 10, 760, C.gold, { a = 0.5 }) end
	local n = K.box(x, y + h / 2 + 12, 860, 128, (won or two) and "ribbon" or "ribbon_blue", nil, { l = "m" })
	local tn = K.text(x, y + h / 2 + 26, head, 66, C.white, { w = 560 })
	if not app.quiet then K.pop(n, 0.3, 0.35) K.pop(tn, 0.3, 0.4, 0.05) end
	local yy = y + h / 2 - 118
	-- the marks of the battle
	local marks = { { "i_swords", t("st_kos"), s.kos }, { "b_wood", t("st_blocks"), s.blocks }, { "s_bolt", t("st_tricks"), s.tricks } }
	for i, q in ipairs(marks) do
		local cx = x + (i - 2) * (w / 3 - 20)
		K.icon(cx - 90, yy, 66, q[1], q[1]:sub(1, 2) == "s_" and C.gold or nil, { l = "m" })
		K.text(cx - 46, yy + 16, q[3], 42, C.white, { pivot = "w", w = w / 3 - 120 })
		K.text(cx - 46, yy - 24, q[2], 25, C.dim, { pivot = "w", w = w / 3 - 120 })
	end
	yy = yy - 86
	local by = y - h / 2 + 88
	if not two then
		local lw = map and won and w * 0.50 or 0
		if lw > 0 then
			local got = { r.goals[1], r.goals[2], r.goals[3], pop = not app.quiet }
			goals(x - w / 2 + 30 + lw / 2, yy - 34, lw, levels.get(r.n).goals, got, 84)
		end
		-- what was won
		local items = { { "gold", r.gold } }
		if r.mode == "raid" then table.insert(items, 1, { "cups", r.cups }) items[#items + 1] = { "points", r.points } end
		for _, q in ipairs(r.prize or {}) do items[#items + 1] = q end
		local rx, rw = x + lw / 2 + (lw > 0 and 10 or 0), w - lw - (lw > 0 and 80 or 60)
		if won or r.mode == "raid" then
			local cw = min(170, rw / min(#items, 4) - 10)
			local per = max(1, floor(rw / (cw + 10)))
			for i, q in ipairs(items) do
				local rows = ceil(#items / per)
				local row = floor((i - 1) / per)
				local cnt = min(per, #items - row * per)
				local cx, cy = rx + ((i - 1) % per - (cnt - 1) / 2) * (cw + 10), yy - 116 - (row - (rows - 1) / 2) * (cw * 0.95)
				local ch = min(cw, rows > 1 and 150 or 170)
				local b = K.box(cx, cy, cw, ch, "card")
				if q[1] == "cups" then K.icon(cx, cy + 16, 86, "i_trophy", nil, { l = "m" }) K.text(cx, cy - ch * 0.34, (q[2] >= 0 and "+" or "") .. q[2], 34, q[2] >= 0 and C.gold or C.red, { w = cw - 16 })
				elseif q[1] == "points" then K.icon(cx, cy + 16, 86, "i_" .. E.LEAGUES[P.data.league].id, nil, { l = "m" }) K.text(cx, cy - ch * 0.34, "+" .. q[2], 34, C.blue, { w = cw - 16 })
				else X.tile(cx, cy + 4, min(cw, ch) * 0.94, q) end
				if not app.quiet then K.pop(b, 0.2, 0.28, 0.2 + i * 0.08) end
			end
		end
		if not won then
			local lost_y = r.mode == "raid" and yy - 246 or yy - 96
			K.text(x, lost_y, app.hint, 34, C.white, { w = w - 110, wrap = true, h = 120 })
			if r.mode ~= "raid" then K.icon(x - 70, yy - 214, 70, "i_gold", nil, { l = "m" }) K.text(x - 24, yy - 214, "+" .. num(r.gold), 44, C.gold, { pivot = "w", w = 260 }) end
		end
	end
	-- the buttons
	local list = {}
	if not two and not r.doubled and app.ads and r.gold > 0 then list[#list + 1] = { id = "double", kind = "violet", icon = "s_video", text = t("gold_x3"), cmd = "double" } end
	if two or map and not won then list[#list + 1] = { id = "again", kind = two and "blue" or "main", icon = "s_retry", text = t("again"), cmd = "again" } end
	if not won and not two and r.better then list[#list + 1] = { id = "better", kind = "green", icon = "s_up", text = t("get_better"), cmd = "better" } end
	list[#list + 1] = { id = "ok", kind = (won or two or r.mode ~= "map") and "main" or "blue", text = won and map and t("next") or two and t("to_home") or t("next"), cmd = "to_menu" }
	local bw = min(460, (w - 60) / #list - 14)
	for i, q in ipairs(list) do
		K.button({ id = q.id, x = x + (i - (#list + 1) / 2) * (bw + 14), y = by, w = bw, h = 126, kind = q.kind, icon = q.icon, text = q.text, size = 40, on = function() app.send(q.cmd) end })
	end
	app.quiet = true
end

-- ============================================================ A LEVEL OF THE MAP
function M.level()
	local n = min(60, app.arg)
	local q = levels.get(n)
	local passed = n <= P.data.map
	local x, y, w, h = window(1300, 860, t("level_n", n) .. (q.boss and " · " .. t("boss") or ""))
	-- the island of the enemy
	local lw = w * 0.52
	local lx = x - w / 2 + 34 + lw / 2
	K.box(lx, y - 10, lw, h - 130, "panel_dark")
	K.text(lx, y + h / 2 - 104, t("sky_" .. q.place), 32, C.dim, { w = lw - 60 })
	local cell = min((lw - 80) / (q.w + 1.6), (h - 330) / (#q.rows + 0.7))
	X.plan(lx, y - h / 2 + 170, cell, q.w, q.rows, q.crew, { flip = true, foe = true, place = q.place })
	-- what is special
	local tags = {}
	if q.wind > 0 then tags[#tags + 1] = { "s_wind", t("wind_n", i18n.dec(q.wind)) } end
	local seen = {}
	for _, o in ipairs(q.things) do if not seen[o.t] and #tags < 3 then seen[o.t] = true tags[#tags + 1] = { ({ ring = "ring", gift = "i_gift", rock = "b_stone", vent = "s_wind", cloud = "s_world", gate = "ring" })[o.t], t("sky_t_" .. o.t) } end end
	local tw = (lw - 40) / max(1, #tags)
	for i, z in ipairs(tags) do
		local tx = lx - lw / 2 + 20 + (i - 0.5) * tw
		local text_w = min(tw - 60, K.text_w(z[2], 26))
		K.icon(tx - text_w / 2 - 6, y - h / 2 + 92, 40, z[1], z[1]:sub(1, 2) == "s_" and C.blue or nil, { l = "m" })
		K.text(tx + 20, y - h / 2 + 92, z[2], 26, C.white, { w = tw - 60 })
	end
	-- goals, prizes, the button
	local rw = w - lw - 100
	local rx = x + w / 2 - 34 - rw / 2
	local bits = P.data.stars[tostring(n)] or 0
	K.text(rx, y + h / 2 - 104, t("goals"), 34, C.gold, { w = rw - 40 })
	goals(rx, y + h / 2 - 176, rw, q.goals, { bits % 2 >= 1, floor(bits / 2) % 2 == 1, floor(bits / 4) % 2 == 1 }, 88)
	local py = y - 92
	local g = levels.gives[n]
	if passed then K.text(rx, py + 20, t("level_passed"), 30, C.dim, { w = rw - 40, wrap = true, h = 120 })
	else
		K.text(rx, py + 86, t("first_prize"), 30, C.white, { w = rw - 40 })
		local items = { { "gold", floor(E.battle_gold(n, true) * E.FIRST) } }
		for _, z in ipairs(g) do items[#items + 1] = z end
		local cw = min(142, (rw - 10) / #items - 10)
		for i, z in ipairs(items) do
			local cx = rx + (i - (#items + 1) / 2) * (cw + 10)
			K.box(cx, py - 14, cw, 146, "card")
			X.tile(cx, py - 8, cw * 0.92, z)
		end
	end
	local b = K.button({ id = "start", x = rx, y = y - h / 2 + 116, w = rw, h = 150, kind = "main", text = t("fight"), size = 58, on = function() app.send("level", n) end })
	if P.data.lost_at == n and P.data.bad >= 2 then K.text(rx, y - h / 2 + 216, t("weaker"), 25, C.green, { w = rw }) end
end

-- ================================================================== THE CRYSTAL
function M.crystal()
	local d = P.data
	local lv = d.crystal
	local now, nx = E.CRYSTAL[lv], E.CRYSTAL[lv + 1]
	local x, y, w, h = window(1160, 880, t("crystal"), { blue = true })
	local lx = x - w / 2 + 200
	X.glow(lx, y + 170, 420, C.blue, { a = 0.6, l = "m" })
	K.icon(lx, y + 170, 270, "b_heart", nil, { l = "m" })
	K.text(lx, y + 8, t("lv", lv), 44, C.gold)
	local hp = B.hp("heart", 1)
	local function hearts(l) return floor(hp * (1 + E.HEART_K * (l - 1)) + 0.5) end
	local rows = {
		{ "s_weight", t("c_lift"), now.lift, nx and nx.lift }, { "s_hammer", t("c_width"), now.w, nx and nx.w },
		{ "s_person", t("c_crew"), now.crew, nx and nx.crew }, { "s_heart", t("c_heart"), hearts(lv), nx and hearts(lv + 1) },
	}
	local rx, rw = x + 170, w - 440
	for i, q in ipairs(rows) do
		local yy = y + h / 2 - 130 - (i - 1) * 88
		K.box(rx, yy, rw, 78, "card")
		K.icon(rx - rw / 2 + 46, yy, 52, q[1], C.blue, { l = "m" })
		K.text(rx - rw / 2 + 84, yy, q[2], 30, C.white, { pivot = "w", w = rw - 330 })
		local more = q[4] and q[4] > q[3]
		K.text(rx + rw / 2 - (more and 150 or 30), yy, num(q[3]), 38, C.white, { pivot = "e", w = 110 })
		if more then K.icon(rx + rw / 2 - 122, yy, 34, "chevron", C.green, { l = "m" }) K.text(rx + rw / 2 - 30, yy, num(q[4]), 38, C.green, { pivot = "e", w = 90 }) end
	end
	local by = y - 60
	if nx then X.price({ id = "raise_crystal", x = rx, y = by, w = rw, h = 118, size = 48, kind = "green", price = { "gold", nx.gold }, on = function() app.send("raise_crystal") end })
	else K.text(rx, by, t("max_level"), 40, C.gold, { w = rw }) end
	K.text(lx, by, t("crystal_text"), 26, C.dim, { w = 320, wrap = true, h = 130 })
	-- how the island looks
	K.text(x, y - 164, t("looks"), 32, C.white, { w = w - 80 })
	local s = (w - 60) / 6 - 10
	for i, k in ipairs(levels.SKIES) do
		local id = "i_" .. k
		local cx, cy = x + (i - 3.5) * (s + 10), y - 288
		local has, on = d.looks[id], d.look == id
		local n = K.box(cx, cy, s, 196, on and "card_on" or "card")
		local ic = K.icon(cx, cy + 22, 124, "i_" .. id, not has and K.hex("4a5c80") or nil, { l = "m" })
		K.text(cx, cy - 72, has and t(id) or t("level_short", (i - 1) * 10), 25, has and C.white or C.dim, { w = s - 14 })
		if not has then K.icon(cx, cy + 22, 54, "s_lock", nil, { l = "t" }) end
		K.button({ id = id, x = cx, y = cy, w = s, h = 196, kind = "none", nodes = { n, ic }, on = function() if has then app.send("look", id) else app.note(t("opens_level", (i - 1) * 10), "s_lock") end end })
	end
end

-- ================================================================ THE EXPEDITION
--- Three gifts after a victory, one may be taken.
function M.perk()
	local x, y, w, h = window(1180, 640, t("trip_choose"), { close = false })
	local s = (w - 80) / 3 - 14
	for i, k in ipairs(war.trip_offer()) do
		local p = E.by_perk[k]
		local cx = x + (i - 2) * (s + 14)
		local n = K.box(cx, y - 20, s, h - 170, "card_on")
		local ic = K.icon(cx, y + 74, 170, p.icon, p.icon:sub(1, 2) == "s_" and C.gold or nil, { l = "m" })
		K.text(cx, y - 100, t("perk_" .. k, p.v or 0), 34, C.white, { w = s - 40, wrap = true, h = 140 })
		K.button({ id = "perk" .. i, x = cx, y = y - 20, w = s, h = h - 170, kind = "none", nodes = { n, ic }, on = function() app.send("perk", k) end })
	end
end

--- Something new is open: app.arg = { icon, head, text, page }
function M.news()
	local q = app.arg
	local x, y, w, h = window(820, 700, q.head)
	X.glow(x, y + 110, 460, C.gold, { l = "m" })
	K.icon(x, y + 110, 240, q.icon, nil, { l = "m" })
	K.text(x, y - 86, q.text, 34, C.white, { w = w - 100, wrap = true, h = 130 })
	K.button({ id = "go", x = x, y = y - h / 2 + 92, w = 460, h = 122, kind = "main", text = t("look_there"), size = 42, on = function() app.send("popup") app.send("page", q.page) end })
end

-- ========================================================================== A BEAST
--- Where the 3D beast stands: shares of the screen, for src/view/studio.lua
function M.hero_free() return { 0.02, 0.47, 0.06, 0.94 } end
function M.hero()
	local key = app.arg
	local h = H.by_key[key]
	local g = K.open("popup")
	g.modal = true
	local lv = P.data.lv[key]
	local l, r, tp, bt = V.w * 0.48, V.w - 40, V.h - 40, 30
	local W, x = r - l, (l + r) / 2
	K.box(x, (tp + bt) / 2, W, tp - bt, "panel_dark")
	K.button({ id = "close", x = V.w - 80, y = V.h - 76, w = 100, h = 96, kind = "red", icon = "s_close", l = "m", on = close })
	local own, closed = require("src.ui.pages").sorted()
	local all, at = {}, 1
	for _, q in ipairs(own) do all[#all + 1] = q.key end
	for _, q in ipairs(closed) do all[#all + 1] = q.key end
	for i, k in ipairs(all) do if k == key then at = i end end
	local ax, ay, aw = V.w * 0.24, V.h * 0.42, V.w * 0.19
	K.button({ id = "prev", x = ax - aw, y = ay, w = 90, h = 110, kind = "violet", icon = "s_back", on = function() app.send("popup", "hero", all[(at - 2) % #all + 1]) end })
	K.button({ id = "following", x = ax + aw, y = ay, w = 90, h = 110, kind = "violet", icon = "s_next", on = function() app.send("popup", "hero", all[at % #all + 1]) end })
	K.text(ax, V.h - 66, t("h_" .. key), 62, C.white, { w = V.w * 0.40 })
	K.text(ax, V.h - 122, X.rarity(h.rarity) .. (lv and " · " .. t("lv", lv) or ""), 34, C.rar[h.rarity], { w = V.w * 0.40 })
	-- numbers
	local y = tp - 80
	local st, nx = H.stats(key, lv or 1), lv and lv < H.MAX_LEVEL and H.stats(key, lv + 1)
	local cw = (W - 160) / 2
	for i, q in ipairs({ { "s_heart", C.red, st.hp, nx and nx.hp - st.hp, t("st_hp") }, { "s_sword", C.gold, st.dmg, nx and nx.dmg - st.dmg, t("st_dmg") } }) do
		local cx = l + 30 + cw * (i - 0.5)
		K.box(cx, y, cw - 10, 108, "card")
		K.icon(cx - cw / 2 + 50, y, 62, q[1], q[2], { l = "m" })
		local s = num(q[3]) .. (h.shot.n and i == 2 and " x" .. h.shot.n or "")
		K.text(cx - cw / 2 + 92, y + 17, s, 40, C.white, { pivot = "w", w = cw - 200 })
		if q[4] then K.text(cx - cw / 2 + 102 + min(cw - 200, K.text_w(s, 40)), y + 17, "+" .. q[4], 28, C.green, { pivot = "w" }) end
		K.text(cx - cw / 2 + 92, y - 27, q[5], 26, C.dim, { pivot = "w", w = cw - 110 })
	end
	-- the shell and the trick
	y = y - 76
	for i, q in ipairs({ { "s_drag", t("shell"), t("a_" .. key) }, { "s_bolt", t("trick"), t("k_" .. key) } }) do
		local hh = 132
		local cy = y - hh / 2 - (i - 1) * (hh + 10)
		K.box(x, cy, W - 60, hh, "hole")
		K.icon(l + 78, cy, 62, q[1], i == 2 and C.gold or C.blue, { l = "m" })
		K.text(l + 124, cy + hh / 2 - 24, q[2], 26, i == 2 and C.gold or C.blue, { pivot = "w", w = W - 180 })
		K.text(l + 124, cy + hh / 2 - 42, q[3], 30, C.white, { pivot = "nw", w = W - 184, wrap = true, h = hh - 50, lead = 0.95 })
	end
	y = y - 296
	for i, q in ipairs(H.PERKS) do
		local got = lv and lv >= q.level
		local cy = y - 36 - (i - 1) * 74
		K.box(x, cy, W - 60, 66, got and "card_on" or "hole")
		K.icon(l + 70, cy, 40, got and "s_check" or "s_lock", got and C.green or C.dim, { l = "m" })
		K.text(l + 104, cy, t("lv", q.level), 28, got and C.gold or C.dim, { pivot = "w", w = 110 })
		K.text(l + 214, cy, t(q.key), 29, got and C.white or C.dim, { pivot = "w", w = W - 290 })
	end
	-- cards, price, buttons
	local by = bt + 80
	local need, gold = crew.need(key)
	local can, why, _, _, wild = crew.can(key)
	local known = lv or h.rarity == 4 and h.from <= P.data.map
	if need and known then
		local have, my = crew.cards(key), by + 122
		X.meter(x - 40, my, W - 230, 48, have / need, have >= need and C.green or C.blue, have .. " / " .. need)
		K.icon(l + 66, my, 74, "i_cards", nil, { l = "m" })
		if P.data.wild[h.rarity] > 0 then K.icon(r - 104, my, 56, "i_wild" .. h.rarity, nil, { l = "m" }) K.text(r - 72, my, P.data.wild[h.rarity], 32, C.rar[h.rarity], { pivot = "w", w = 60 }) end
	end
	if lv then
		local bw = (W - 76) / 2
		if isle.in_crew(key) then K.text(l + 30 + bw / 2, by, t("in_crew"), 34, C.green, { w = bw })
		else K.button({ id = "to_crew", x = l + 30 + bw / 2, y = by, w = bw, h = 122, kind = "blue", text = t("to_crew"), size = 38, on = function() app.send("pick", key) end }) end
		if need then K.button({ id = "upgrade", x = r - 30 - bw / 2, y = by, w = bw, h = 122, kind = can and "green" or "off", text = t("upgrade"), sub = num(gold), subicon = "i_gold", size = 38, subcolor = P.data.gold < gold and K.hex("ff9a9a") or C.gold, on = function() app.send("upgrade", key) end })
		else K.text(r - 30 - bw / 2, by, t("max_level"), 38, C.gold, { w = bw }) end
	elseif can then K.button({ id = "upgrade", x = x, y = by, w = W - 60, h = 122, kind = "green", text = t("unlock_wild", wild), size = 38, on = function() app.send("upgrade", key) end })
	else K.text(x, by, h.from > P.data.map and (h.rarity < 4 and t("get_map", h.from) or t("get_later", h.from)) or t("get_chest"), 32, C.white, { w = W - 80, wrap = true, h = 110 }) end
end

-- ================================================================ A CHEST AND PRIZES
-- app.loot = { chest = 2 or nil, items = { ... } }: the chest stands in the studio (src/view/studio.lua), a touch brings the next thing.
local L
function M.loot_free() return { 0.2, 0.8, 0.02, 0.62 } end

local function grid(items, y, h)
	local n = #items
	local per = min(6, n)
	local rows = ceil(n / per)
	local s = min(250, (V.w - 80) / per - 16, h / rows / 1.35)
	for i, q in ipairs(items) do
		local r = floor((i - 1) / per)
		local cnt = min(per, n - r * per)
		local x = V.w / 2 + ((i - 1) % per - (cnt - 1) / 2) * (s + 16)
		local yy = y + ((rows - 1) / 2 - r) * (s * 1.34)
		local hero = q[1] == "cards" or q[1] == "hero"
		local nodes = {}
		if hero then
			nodes = X.hero(x, yy + 10, s * 0.84, q[2], { count = q[1] == "cards" and not q.gold and q[3] or nil })
			K.text(x, yy - s * 0.60, q.new and t("new_hero") or q.gold and ("+" .. num(q.gold)) or t("h_" .. q[2]), 28, q.new and C.gold or q.gold and C.gold or C.white, { w = s })
		else
			K.box(x, yy, s * 0.92, s * 1.02, "card")
			local img, text, c = X.prize(q)
			nodes[1] = K.icon(x, yy + s * 0.12, s * 0.62, img, nil, { l = "m" })
			nodes[2] = K.text(x, yy - s * 0.34, text, s * 0.17, c, { w = s * 0.86 })
		end
		if not app.quiet then for _, z in ipairs(nodes) do K.pop(z, 0.2, 0.25, 0.05 * i) end end
	end
end

local function summary()
	K.close("popup")
	local g = shade(app.loot.chest and 0.55 or 0.80)
	local items = app.loot.items
	K.text(V.w / 2, V.h - 90, app.loot.title or t("prizes"), 64, C.gold, { w = V.w - 100 })
	grid(items, V.h / 2 + 30, V.h * 0.58)
	K.button({ id = "ok", x = V.w / 2, y = 90, w = 460, h = 130, kind = "main", text = t("take"), size = 50, on = function() app.send("loot_next") end })
	app.quiet = true
end

local function step()
	L.i = L.i + 1
	local q = app.loot.items[L.i]
	if not q then
		L.done = true
		app.send("studio", "calm")
		summary()
		K.report()
		return
	end
	app.send("studio", "give", q)
	K.close("popup")
	local g = K.open("popup")
	g.modal = true
	K.button({ id = "tap", x = V.w / 2, y = V.h / 2, w = V.w, h = V.h, kind = "none", quiet = true, on = step })
	local y = V.h * 0.66
	local x = V.w / 2
	local from = V.h * 0.30
	local left = #app.loot.items - L.i
	if left > 0 then
		K.box(V.w - 80, 90, 104, 104, "round", C.ink)
		K.text(V.w - 80, 92, left, 50, C.white)
	end
	local nodes, size = {}, 250
	if q[1] == "cards" or q[1] == "hero" then
		local h = H.by_key[q[2]]
		local c = C.rar[h.rarity]
		local ray = X.glow(x, y, size * 3, c, { a = 0.75 })
		K.pop(ray, 0.1, 0.4, 0.15)
		nodes = X.hero(x, y, size, q[2], {})
		-- the card turns over on the way
		local rar = K.text(x, y + size * 0.625 + 92, X.rarity(h.rarity), 34, c)
		local name = K.text(x, y + size * 0.625 + 44, t("h_" .. q[2]), 54, C.white, { w = V.w - 80 })
		local by = y - size * 0.625 - 46
		if q[1] == "hero" or q.new then
			local a = K.text(x, by, t("new_hero"), 58, C.gold, { w = V.w - 80 })
			K.pop(a, 0.2, 0.35, 0.35)
			K.text(x, by - 84, t("a_" .. q[2]), 34, C.white, { w = min(V.w - 90, 900), wrap = true, h = 90 })
		else
			K.text(x, by, q.gold and ("+" .. num(q.gold)) or ("x" .. q[3]), 58, q.gold and C.gold or C.white)
			local need = crew.need(q[2])
			if need and not q.gold then
				local have = crew.cards(q[2])
				local bw = size * 1.2
				K.box(x, by - 60, bw, 44, "bar_bg", nil, { l = "m" })
				local bar = K.box(x - bw / 2 + 3, by - 60, 8, 38, "bar", have >= need and C.green or C.blue, { pivot = "w", l = "m" })
				local k0, k1 = min(1, (q.was or 0) / need), min(1, have / need)
				gui.set_size(bar, v3(max(8, (bw - 6) * k0), 38, 0))
				gui.animate(bar, "size.x", max(8, (bw - 6) * k1), gui.EASING_INOUTQUAD, 0.45, 0.35)
				K.text(x, by - 59, have .. " / " .. need, 28)
				if have >= need then K.pop(K.icon(x + bw / 2 + 30, by - 58, 58, "s_up", C.green, { l = "m" }), 0.2, 0.3, 0.8) end
			end
			if q.gold then K.text(x, by - 58, t("card_gold"), 28, C.dim, { w = V.w - 100 }) end
		end
		for _, z in ipairs(nodes) do
			local p, s = gui.get_position(z), gui.get_scale(z)
			local off = p.x - x
			gui.set_position(z, v3(x, from + (p.y - y) * 0.3, 0))
			gui.set_scale(z, v3(0.05, s.y * 0.3, 1))
			gui.animate(z, "position", p, gui.EASING_OUTBACK, 0.42)
			gui.animate(z, "scale.y", s.y, gui.EASING_OUTBACK, 0.42)
			gui.animate(z, "scale.x", s.x, gui.EASING_OUTBACK, 0.30, 0.14)
		end
		K.fade_in(name, 0.2, 0.25) K.fade_in(rar, 0.2, 0.3)
		-- light runs over the card
		local sh = K.box(x - size * 0.2, y, size * 0.35, size * 1.1, "shine", C.white, { l = "m", a = 0, add = true })
		gui.animate(sh, "color.w", 0.8, gui.EASING_OUTQUAD, 0.12, 0.45, function() gui.animate(sh, "color.w", 0, gui.EASING_INQUAD, 0.25) end)
		gui.animate(sh, "position.x", x + size * 0.28, gui.EASING_INOUTQUAD, 0.40, 0.45)
	else
		local img, text, c = X.prize(q)
		local ray = X.glow(x, y, size * 2.4, c, { a = 0.6 })
		local ic = K.icon(x, y, size * 0.95, q[1] == "gold" and "i_gold2" or img, nil, { l = "m" })
		local tn = K.text(x, y - size * 0.62, "+" .. text, 84, c)
		for _, z in ipairs({ ic, tn }) do
			local p = gui.get_position(z)
			gui.set_position(z, v3(x, from, 0))
			gui.animate(z, "position", p, gui.EASING_OUTBACK, 0.40)
			K.pop(z, 0.1, 0.40)
		end
	end
	K.report()
end

function M.loot()
	if app.loot.chest then
		if app.quiet and L and L.done then summary() return end
		L = { i = 0 }
		local g = K.open("popup")
		g.modal = true
		K.text(V.w / 2, V.h - 110, t("chest_" .. E.CHESTS[app.loot.chest].id), 66, C.gold, { w = V.w - 100 })
		local n = K.text(V.w / 2, 80, t("tap_open"), 42, C.white, { w = V.w - 100 })
		gui.animate(n, "color.w", 0.45, gui.EASING_INOUTSINE, 0.7, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		K.button({ id = "tap", x = V.w / 2, y = V.h / 2, w = V.w, h = V.h, kind = "none", quiet = true, on = function() app.send("studio", "open") step() end })
	else summary() end
end

-- ===================================================================== SMALL WINDOWS
function M.login()
	local x, y, w, h = window(1300, 660, t("login"))
	local day = pr.login_day()
	local ready = pr.login_ready()
	local per = 7
	local s = (w - 60) / per - 12
	for i = 1, 7 do
		local r = floor((i - 1) / per)
		local cnt = 7
		local cx = x + ((i - 1) % per - (cnt - 1) / 2) * (s + 12)
		local cy = y + 60 - r * (s + 72)
		local got = i < day
		local now = i == day and ready
		local n = K.box(cx, cy, s, s + 56, now and "card_on" or "card")
		K.text(cx, cy + s / 2 + 2, t("day_n", i), 26, now and C.white or C.dim, { w = s - 16 })
		X.tile(cx, cy - 12, s * 0.86, pr.login_prize(i))
		if got then K.box(cx, cy, s, s + 56, "soft", C.shade, { l = "m" }) K.icon(cx, cy, 90, "s_check", C.green, { l = "t" }) end
	end
	K.text(x, y - h / 2 + 196, t("login_text"), 28, C.dim, { w = w - 80, wrap = true, h = 70 })
	if ready then K.button({ id = "ok", x = x, y = y - h / 2 + 92, w = 460, h = 124, kind = "green", text = t("take"), size = 48, on = function() app.send("login") end })
	else K.text(x, y - h / 2 + 92, t("login_done"), 34, C.white, { w = w - 80 }) end
end

--- What may be in a chest, with the chances.
function M.about()
	local n = app.arg
	local q = rewards.about(n, P.sky())
	local x, y, w, h = window(780, 800, t("chest_" .. E.CHESTS[n].id))
	K.icon(x - w / 2 + 170, y + 200, 240, "i_chest" .. n, nil, { l = "m" })
	local tx = x - w / 2 + 310
	local yy = y + 280
	local function row(icon, s) K.icon(tx + 30, yy, 62, icon, nil, { l = "m" }) K.text(tx + 74, yy, s, 34, C.white, { pivot = "w", w = w - 410 }) yy = yy - 74 end
	row("i_gold", num(q.gold[1]) .. " – " .. num(q.gold[2]))
	if q.gems then row("i_gem", q.gems[1] .. " – " .. q.gems[2]) end
	row("i_cards", t("stacks", q.stacks))
	yy = y + 20
	K.text(x, yy, t("odds"), 32, C.gold, { w = w - 80 })
	yy = yy - 58
	for r = 1, 4 do
		K.box(x, yy, w - 80, 58, "hole")
		K.text(x - w / 2 + 70, yy, X.rarity(r), 32, C.rar[r], { pivot = "w", w = w - 300 })
		K.text(x + w / 2 - 70, yy, q.odds[r] > 0 and (i18n.dec(q.odds[r]):gsub("[.,]0$", "") .. "%") or t("odds_later"), 32, C.white, { pivot = "e", w = 260 })
		yy = yy - 66
	end
	if q.sure then K.text(x, yy - 6, t("odds_sure", X.rarity(q.sure)), 28, C.white, { w = w - 80, wrap = true, h = 70 }) end
end

function M.league_up()
	local n = app.arg
	local q = E.LEAGUES[n]
	local x, y, w, h = window(820, 720, t("league_new"), { close = false })
	X.glow(x, y + 110, 540, C.gold, { l = "m" })
	K.icon(x, y + 110, 310, "i_" .. q.id, nil, { l = "m" })
	K.text(x, y - 80, t("league_" .. n), 50, C.gold, { w = w - 80 })
	K.text(x, y - 140, t("league_keep"), 28, C.white, { w = w - 100, wrap = true, h = 70 })
	K.button({ id = "ok", x = x, y = y - h / 2 + 88, w = 420, h = 122, kind = "main", text = t("next"), size = 44, on = close })
end

--- A pack for money.
function M.offer()
	local id = app.arg
	local q = E.iap_by[id]
	local x, y, w, h = window(880, 820, t("p_" .. id))
	local hero = q.items[1][1] == "hero" and q.items[1][2]
	if hero then
		X.glow(x, y + 170, 560, C.gold, { a = 0.6 })
		X.hero(x, y + 170, 250, hero)
	else K.icon(x, y + 180, 280, "s_noads", nil, { l = "m" }) end
	local lines = {}
	for _, it in ipairs(q.items) do
		if it[1] == "noads" then lines[#lines + 1] = t("p_noads_text")
		elseif it[1] == "hero" then lines[#lines + 1] = t("p_hero", t("h_" .. it[2])) else lines[#lines + 1] = X.prize_name(it) end
	end
	if q.once and id ~= "noads" then lines[#lines + 1] = t("p_once") end
	K.text(x, y - 130, table.concat(lines, "\n"), 36, C.white, { w = w - 90, wrap = true, h = 220 })
	X.price({ id = "iap", x = x, y = y - h / 2 + 90, w = 520, h = 130, size = 50, price = { "yan", app.price and app.price(id) or "" }, on = function() app.send("iap", id) end })
end

--- A question with two answers: app.arg = { text, yes, cmd, arg }
function M.ask()
	local q = app.arg
	local x, y, w, h = window(760, 460, q.head)
	K.text(x, y + 50, q.text, 36, C.white, { w = w - 90, wrap = true, h = 180 })
	K.button({ id = "no", x = x - 170, y = y - 130, w = 310, h = 116, kind = "violet", text = t("no"), size = 40, on = close })
	K.button({ id = "yes", x = x + 170, y = y - 130, w = 310, h = 116, kind = "main", text = q.yes, size = 40, on = function() app.send(q.cmd, q.arg) end })
end

-- ============================================================================ NOTES
function M.toast(o, again)
	local g = K.open("toast")
	g.passive = true
	local w = min(V.w - 80, K.text_w(o.text, 36) + (o.icon and 150 or 80))
	local x, y = V.w / 2, app.popup == "result" and 76 or app.lesson and V.h - 340 or V.h - 176 -- the ribbon of the victory and the hint stay free
	K.box(x, y, w, 92, "plate", C.white)
	K.box(x, y, w, 92, "plate", C.white)
	if o.icon then K.icon(x - w / 2 + 54, y, 66, o.icon, nil, { l = "m" }) end
	K.text(x + (o.icon and 30 or 0), y + 1, o.text, 36, o.color or C.white, { w = w - (o.icon and 130 or 60) })
	if not again then
		local p = gui.get_position(g.node)
		gui.set_position(g.node, p + v3(0, 90, 0))
		gui.animate(g.node, "position", p, gui.EASING_OUTBACK, 0.25)
	end
end

-- =========================================================================== LESSONS
--- The hand that shows what to do in the first battles: from (x, y) towards (dx, dy).
function M.lesson(o)
	local g = K.open("lesson")
	g.passive = true
	local w = min(V.w - 60, 900)
	local y = app.screen == "menu" and V.h - 186 or V.h - 218
	if o.text then
		local th = K.text_h(o.text, 40, w - 80)
		local n = K.box(V.w / 2, y, w, th + 62, "bubble")
		K.text(V.w / 2, y + 2, o.text, 40, K.hex("14406e"), { w = w - 80, wrap = true, flat = true })
	end
	if o.x then
		local n = K.box(o.x, o.y, 128, 150, "hand", nil, { l = "p", pivot = "nw" }) -- alone in its layer: app/ui.gui_script moves it after the camera
		local a, b = v3(o.x - 40, o.y + 6, 0), v3(o.x - 40 + (o.dx or 0), o.y + 6 + (o.dy or 0), 0)
		if o.dx then
			local function go()
				gui.set_position(n, a) gui.set_alpha(n, 1)
				gui.animate(n, "position", b, gui.EASING_INOUTQUAD, 0.9, 0.3, function()
					gui.animate(n, "color.w", 0, gui.EASING_LINEAR, 0.25, 0.25, go)
				end)
			end
			go()
		else
			gui.set_position(n, a)
			gui.animate(n, "scale", v3(0.86, 0.86, 1), gui.EASING_INOUTSINE, 0.4, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
		end
	end
end
return M
