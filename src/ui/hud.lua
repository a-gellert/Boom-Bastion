-- The screen of a battle: hearts of both islands, the crew, wind, numbers and words, the button of the salvo.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local X = require("src.ui.parts")
local app = require("src.app")
local cam = require("src.view.cam")
local crewv = require("src.view.crewv")
local fight = require("src.game.fight")
local i18n = require("src.platform.i18n")
local H = require("src.data.crew_db")
local L = {}
local M = { on = false }
local C, t = K.C, i18n.t
local v3 = vmath.vector3
local min, max, floor, sin, abs = math.min, math.max, math.floor, math.sin, math.abs
local TEAM = { K.hex("46a6ff"), K.hex("ff5a5a") }
local CARD = 112

--- Shares of the screen that are left to the islands, for src/view/cam.lua.
function M.free() return { 0.005, 0.995, 176 / V.h, 1 - 104 / V.h } end

local function portrait(u, x, y, w, team)
	local q = { u = u, x = x, y = y, w = w, nodes = {} }
	local hh = w * 1.18
	q.glow = K.box(x, y, w * 1.6, w * 1.8, "glow", team == 1 and C.gold or C.red, { a = 0 })
	q.nodes[1] = K.box(x, y, w * 0.9, hh - w * 0.1, "h_" .. u.key)
	q.nodes[2] = K.box(x, y, w, hh, "frame" .. H.by_key[u.key].rarity, nil, { l = "m", slice = 22 })
	q.bar = K.bar(x - w * 0.5, y - hh * 0.5 - 11, w * 0.96, 14, team == 1 and C.green or C.red, { l = "m", late = true })
	q.mark = K.icon(x + w * 0.30, y + hh * 0.30, w * 0.42, "s_sleep", C.white, { l = "m" })
	q.dead = K.icon(x, y, w * 0.62, "s_close", C.red, { l = "m" })
	gui.set_enabled(q.dead, false) gui.set_enabled(q.mark, false)
	K.box(x - w * 0.36, y + hh * 0.38, w * 0.34, w * 0.36, team == 1 and "level" or "level_foe", nil, { l = "m" })
	K.text(x - w * 0.36, y + hh * 0.385, u.level or 1, w * 0.20, C.white, { flat = true })
	K.button({ id = (team == 1 and "own" or "foe") .. u.slot, x = x, y = y, w = w, h = hh, kind = "none", quiet = true, nodes = q.nodes, on = function()
		if fight.mine() and fight.B.team == team and u.alive then if not fight.pick(u) then M.why(u) end else M.tip(u) end
	end })
	return q
end

function M.build()
	M.close()
	K.open("hud")
	M.on = true
	local B, cfg = fight.B, fight.cfg
	L = { t = 0, cards = {}, bars = {}, hearts = {}, rage = -1, words = {} }
	local W, Hh = V.w, V.h
	local list = { {}, {} }
	for _, u in ipairs(B.units) do local l = list[u.team] l[#l + 1] = u end
	for team = 1, 2 do
		local w = (team == 1 or cfg.two) and CARD or 92
		for i, u in ipairs(list[team]) do
			local x = 30 + w / 2 + (i - 1) * (w + 12)
			L.cards[u.n] = portrait(u, team == 1 and x or W - x, 96, w, team)
		end
	end
	-- the hearts
	for team = 1, 2 do
		local dir = team == 1 and 1 or -1
		local bw = min(400, W * 0.21)
		local x0 = team == 1 and 134 or W - 220
		local q = { }
		q.icon = K.icon(x0 + dir * 26, Hh - 52, 84, "b_heart", nil, { l = "m" })
		q.bar = K.bar(team == 1 and x0 + 66 or x0 - 66 - bw - 8, Hh - 44, bw, 30, TEAM[team], { l = "m", late = true })
		local name = team == 1 and (cfg.two and t("player_1") or t("you")) or cfg.two and t("player_2") or cfg.name and t("name_" .. cfg.name) or cfg.boss and t("h_" .. cfg.boss) or t("foe")
		K.text(team == 1 and x0 + 74 or x0 - 74, Hh - 82, name, 27, C.white, { pivot = team == 1 and "w" or "e", w = bw })
		q.num = K.text(x0 + dir * (70 + bw / 2), Hh - 43, "", 25, C.white)
		L.hearts[team] = q
	end
	-- the wind and the round
	K.box(W / 2, Hh - 50, 236, 76, "plate")
	L.arrow = K.icon(W / 2 + 60, Hh - 50, 50, "chevron")
	L.arrow2 = K.icon(W / 2 + 88, Hh - 50, 50, "chevron")
	K.icon(W / 2 - 86, Hh - 50, 50, "s_wind", C.blue, { l = "m" })
	L.windn = K.text(W / 2 + 4, Hh - 49, "0", 36, C.white)
	L.round = K.text(W / 2, Hh - 108, "", 26, C.white)
	L.pause = K.button({ id = "pause", x = 62, y = Hh - 56, w = 92, h = 86, kind = "violet", icon = "s_pause", on = function() app.send("pause") end })
	-- what the beast can do
	L.name = K.text(30, 208, "", 32, C.gold, { pivot = "w" })
	L.what = K.text(30, 208, "", 28, C.white, { pivot = "w" })
	-- the salvo
	if not cfg.lesson or cfg.lesson > 3 then
		local s = { x = W / 2, y = 96, s = 168 }
		L.salvo = s
		s.glow = K.box(s.x, s.y, s.s * 2.0, s.s * 2.0, "rays", C.gold, { a = 0 })
		gui.animate(s.glow, "euler.z", -360, gui.EASING_LINEAR, 9, 0, nil, gui.PLAYBACK_LOOP_FORWARD)
		s.off = K.box(s.x, s.y, s.s, s.s, "smash_off", nil, { l = "m" })
		s.on = K.box(s.x, s.y, s.s, s.s, "smash_on", nil, { l = "m" })
		s.pie = gui.new_pie_node(v3(s.x, s.y + s.s * 0.015, 0), v3(s.s * 0.925, s.s * 0.925, 0))
		gui.set_perimeter_vertices(s.pie, 40)
		gui.set_inner_radius(s.pie, s.s * 0.395)
		gui.set_color(s.pie, C.orange)
		gui.set_fill_angle(s.pie, 0)
		gui.set_euler(s.pie, v3(0, 0, 90))
		gui.set_scale(s.pie, v3(1, -1, 1))
		gui.set_parent(s.pie, K.cur.m, false)
		s.text = K.text(s.x, s.y - s.s * 0.44, "", s.s * 0.18, C.white)
		K.button({ id = "salvo", x = s.x, y = s.y, w = s.s, h = s.s, kind = "none", quiet = true, on = function() app.send("salvo") end, nodes = { s.off, s.on } })
	end
	M.speed()
	K.use("hud") -- the buttons have a layer of their own
	L.over = K.box(W / 2, Hh / 2, W + 8, Hh + 8, "white", C.white, { a = 0, top = true })
	for _, u in ipairs(B.units) do
		local w = u.boss and 120 or 66
		local b = K.bar(0, 0, w, u.boss and 14 or 10, u.team == 1 and C.green or C.red, { late = true })
		b.w0, b.u = w, u
		b.show(false)
		L.bars[u.n] = b
	end
	if fight.unit then M.pick(fight.unit.n) end
	M.wind(B.wind)
end

function M.close()
	if not M.on then return end
	M.on = false
	K.close("hud") K.close("side") K.close("tip")
	L = {}
end

--- Buttons "faster" and "by itself": drawn again when they change.
function M.speed()
	K.open("side")
	local cfg = fight.cfg
	if cfg.lesson then return end
	K.button({ id = "fast", x = V.w - 62, y = V.h - 56, w = 88, h = 84, kind = fight.speed > 1 and "main" or "violet", icon = "s_fast", on = function() app.send("fast") end })
	if not cfg.two then K.button({ id = "auto", x = V.w - 156, y = V.h - 56, w = 88, h = 84, kind = fight.auto and "main" or "violet", icon = "s_robot", on = function() app.send("auto") end }) end
end

function M.wind(v)
	if not L.arrow then return end
	local k = min(1, abs(v) / 3)
	K.retext(L.windn, abs(v) < 0.15 and t("calm") or i18n.dec(abs(v)), 34, 100)
	for i, n in ipairs({ L.arrow, L.arrow2 }) do
		gui.set_enabled(n, abs(v) >= 0.15 and (i == 1 or k > 0.45))
		gui.set_euler(n, v3(0, 0, v < 0 and 180 or 0))
		gui.set_color(n, k > 0.75 and C.red or k > 0.4 and C.gold or C.white)
	end
end

-- numbers and words ---------------------------------------------------------
local STYLE = {
	foe = { 46, "ffffff" }, mine = { 44, "ff9a9a" }, crit = { 72, "ffd43a" }, fire = { 40, "ff9a3a" }, heal = { 44, "7cf08a" }, block = { 30, "ffe6b8" }, heart = { 56, "7ff0ff" }, ice = { 40, "a8ecff" },
}
local seq = 0
local function number(x, y, v, kind)
	if v == "" then return end
	local s = STYLE[kind] or STYLE.foe
	x, y = V.px(cam.project(x, y, 0.6))
	seq = seq + 1
	local dx = (seq * 37 % 60) - 30
	K.use("hud")
	local node, k = K.text(x + dx * 0.4, y, type(v) == "number" and floor(v + 0.5) or v, s[1], K.hex(s[2]))
	gui.set_scale(node, v3(k * 0.3))
	gui.animate(node, "scale", v3(k * 1.12), gui.EASING_OUTBACK, 0.16, 0, function() gui.animate(node, "scale", v3(k), gui.EASING_OUTQUAD, 0.1) end)
	gui.animate(node, "position", v3(x + dx, y + 74 + (seq * 13 % 26), 0), gui.EASING_OUTCUBIC, 0.75)
	gui.animate(node, "color.w", 0, gui.EASING_INCUBIC, 0.28, 0.62, function() gui.delete_node(node) end)
	gui.animate(node, "outline.w", 0, gui.EASING_INCUBIC, 0.28, 0.62)
end
local function word(x, y, key, size, color)
	x, y = V.px(cam.project(x, y, 0.6))
	y = max(230, min(V.h - 130, y))
	for _, w in ipairs(L.words) do if L.t - w[2] < 0.6 and abs(w[1] - y) < 40 then y = y + 48 end end
	table.insert(L.words, 1, { y, L.t })
	L.words[6] = nil
	K.use("hud")
	local node, s = K.text(min(max(x, 200), V.w - 200), y, t(key), size or 44, color or C.gold, { w = 460 })
	gui.set_scale(node, v3(s * 0.4))
	gui.animate(node, "scale", v3(s), gui.EASING_OUTBACK, 0.22)
	gui.animate(node, "position.y", y + 46, gui.EASING_OUTCUBIC, 1.1)
	gui.animate(node, "color.w", 0, gui.EASING_INCUBIC, 0.3, 0.9, function() gui.delete_node(node) end)
	gui.animate(node, "outline.w", 0, gui.EASING_INCUBIC, 0.3, 0.9)
end

--- Big letters over the islands for a moment.
function M.shout(s, color, size, y, time)
	K.use("hud")
	local node, k = K.text(V.w / 2, y or V.h * 0.68, s, size or 96, color or C.gold, { w = V.w * 0.6 })
	gui.set_scale(node, v3(k * 2.0))
	gui.set_alpha(node, 0)
	gui.animate(node, "color.w", 1, gui.EASING_OUTQUAD, 0.10)
	gui.animate(node, "scale", v3(k), gui.EASING_OUTBACK, 0.26)
	gui.animate(node, "color.w", 0, gui.EASING_INCUBIC, 0.22, (time or 0.7) + 0.2, function() gui.delete_node(node) end)
	gui.animate(node, "outline.w", 0, gui.EASING_INCUBIC, 0.22, (time or 0.7) + 0.2)
end

--- Who shoots: its name and its trick.
function M.pick(n)
	local u = fight.B.units[n]
	if not u or not L.name then return end
	L.active = n
	local own = u.team == 1 or fight.cfg.two
	K.retext(L.name, own and t("h_" .. u.key) .. ":" or "", 32)
	K.retext(L.what, own and t("a_" .. u.key) or "", 28, V.w * 0.72)
	local x = u.team == 1 and 30 or V.w - 30 - K.text_w(t("a_" .. u.key), max(28, K.min_text)) - K.text_w(t("h_" .. u.key) .. ":", max(32, K.min_text)) - 14
	gui.set_position(L.name, v3(x, 208, 0))
	gui.set_position(L.what, v3(x + K.text_w(t("h_" .. u.key) .. ":", max(32, K.min_text)) + 14, 207, 0))
	for m, q in pairs(L.cards) do
		gui.cancel_animations(q.glow, "color.w")
		gui.animate(q.glow, "color.w", m == n and 0.95 or 0, gui.EASING_OUTQUAD, 0.2)
	end
end
function M.why(u) app.note(t(u.ice > 0 and "is_frozen" or "is_tired", t("h_" .. u.key)), u.ice > 0 and "s_ice" or "s_sleep") end

--- A window over the battle: what a beast can do.
function M.tip(u)
	if L.tip == u.n then K.close("tip") L.tip = nil return end
	L.tip, L.tip_t = u.n, 5
	K.open("tip").passive = true
	local w = 760
	local text = t("a_" .. u.key)
	local th = K.text_h(text, 32, w - 80)
	local hh = 180 + th
	local x, y = u.team == 1 and w / 2 + 30 or V.w - w / 2 - 30, 240 + hh / 2
	local n = K.box(x, y, w, hh, "panel_dark")
	K.pop(n, 0.9, 0.15)
	K.text(x - w / 2 + 40, y + hh / 2 - 48, t("h_" .. u.key), 42, C.rar[H.by_key[u.key].rarity], { pivot = "w", w = w * 0.7 })
	K.text(x - w / 2 + 40, y + hh / 2 - 86, text, 32, C.white, { pivot = "nw", w = w - 80, wrap = true })
	K.icon(x - w / 2 + 62, y - hh / 2 + 48, 44, "s_heart", C.red)
	K.text(x - w / 2 + 92, y - hh / 2 + 48, i18n.num(max(0, u.hp)) .. " / " .. i18n.num(u.max), 32, C.white, { pivot = "w" })
	K.icon(x + 60, y - hh / 2 + 48, 44, "s_sword", C.gold)
	K.text(x + 92, y - hh / 2 + 48, i18n.num(u.dmg), 32, C.white, { pivot = "w" })
end

local FEED = {
	num = number,
	word = function(x, y, k) word(x, y, "w_" .. k, k == "timber" and 60 or 44, k:find("ring") and C.gold or k:find("gift") and C.green or C.white) end,
	miss = function(x, y) word(max(cam.state.x - 6, min(cam.state.x + 6, x)), y, "w_miss", 40, C.dim) end,
	trick = function(u, k) end,
	banner = function(k, team)
		if k == "salvo" then M.shout(t("salvo"), C.orange, 120, nil, 0.5)
		elseif k == "skip" then M.shout(t("frozen_all"), C.blue, 64)
		elseif k == "squad" then M.shout(t("squad"), C.gold, 72)
		elseif k == "heart" then M.shout(t(team == 2 and "heart_foe" or "heart_own"), team == 2 and C.gold or C.red, 84, V.h * 0.72, 1.6)
		elseif k == "dome" then M.shout(t("dome_down"), C.blue, 60)
		elseif k == "storm" and not L.storm then L.storm = true M.shout(t("storm"), C.red, 64, V.h * 0.7, 1.6) end
	end,
	turn = function(team, round)
		local B = fight.B
		K.retext(L.round, t("round", round), 26)
		if fight.cfg.two then M.shout(t(team == 1 and "player_1" or "player_2"), TEAM[team], 72, V.h * 0.68, 0.5)
		elseif team == 1 then M.shout(t("your_turn"), C.gold, 62, V.h * 0.72, 0.4) end
	end,
	wind = function(v) M.wind(v) end,
	pick = function(n) M.pick(n) end,
	begin = function() if not fight.cfg.lesson then M.shout(t("begin"), C.gold, 120, nil, 0.45) end end,
	heart = function(team) local q = L.hearts[team] gui.set_scale(q.icon, v3(1.4)) gui.animate(q.icon, "scale", v3(1), gui.EASING_OUTBACK, 0.35) end,
	flash = function(k) gui.cancel_animations(L.over, "color.w") gui.set_alpha(L.over, k) gui.animate(L.over, "color.w", 0, gui.EASING_OUTQUAD, 0.25) end,
}

--- feed: what the battle has told since the last frame
function M.tick(dt, feed)
	if not M.on or not fight.B then return end
	L.t = L.t + dt
	local B = fight.B
	for _, q in ipairs(feed) do local f = FEED[q.id] if f then f(q.a, q.b, q.c) end end
	local live = fight.S.state ~= "intro"
	for n, b in pairs(L.bars) do
		local u, q = b.u, crewv.list[n]
		local show = live and u.alive and q and not q.dead and u.hp < u.max or live and u.boss and u.alive or false
		if show ~= b.seen then b.seen = show b.show(show) end
		if show then
			local wx, wy = q:mid()
			local x, y = V.px(cam.project(wx, wy + 0.72 * u.size, 0.3))
			b.move(x - b.w0 / 2 - 4, y)
			b.set(u.hp / u.max, dt)
		end
	end
	for team = 1, 2 do
		local h, q = B.sides[team].heart, L.hearts[team]
		if h then
			q.bar.set(max(0, h.hp) / h.max, dt)
			local s = i18n.num(max(0, h.hp))
			if s ~= q.s then q.s = s K.retext(q.num, s, 25) end
		end
	end
	for n, q in pairs(L.cards) do
		local u = q.u
		q.bar.set(max(0, u.hp) / u.max, dt)
		if u.alive ~= q.alive then
			q.alive = u.alive
			gui.set_enabled(q.dead, not u.alive)
			if not u.alive then K.pop(q.dead, 2.2, 0.25) end
		end
		local mark = u.alive and (u.ice > 0 and "s_ice" or u.burn > 0 and "s_fire" or u.rest > 0 and u.twice <= 0 and not (B.phase == "aim" and B:ready(u)) and "s_sleep") or false
		if mark ~= q.was then
			q.was = mark
			gui.set_enabled(q.mark, mark and true or false)
			if mark then pcall(gui.play_flipbook, q.mark, mark) gui.set_color(q.mark, mark == "s_fire" and C.orange or mark == "s_ice" and C.blue or C.white) end
		end
		local dim = not u.alive and 1 or mark == "s_sleep" and 2 or 3
		if dim ~= q.dim then q.dim = dim gui.set_color(q.nodes[1], dim == 1 and K.hex("3a4a66") or dim == 2 and K.hex("8c9cbc") or C.white) end
		if n == L.active and B.phase == "aim" then local s = 1 + 0.05 * sin(L.t * 6) gui.set_scale(q.glow, v3(s, s, 1)) end
	end
	local s = L.salvo
	if s then
		local r = B.rage[fight.cfg.two and B.team or 1]
		L.rage = L.rage < 0 and r or L.rage + (r - L.rage) * min(1, dt * 8)
		gui.set_fill_angle(s.pie, 360 * L.rage / 100)
		local full = r >= 100
		local armed = fight.S.salvo and fight.mine()
		if full ~= s.full or armed ~= s.armed then
			if full and not s.full then K.pop(s.on, 1.35, 0.35) end
			s.full, s.armed = full, armed
			gui.set_enabled(s.on, full) gui.set_enabled(s.off, not full)
			gui.set_alpha(s.glow, armed and 0.95 or full and 0.4 or 0)
			K.retext(s.text, armed and t("salvo_on") or full and t("salvo") or "", s.s * 0.19, s.s * 1.5)
		end
		if not full then local p = floor(r) .. "%" if p ~= s.p then s.p = p K.retext(s.text, p, s.s * 0.17) end else s.p = nil end
	end
	if L.tip then L.tip_t = L.tip_t - dt if L.tip_t < 0 or fight.S.drag then K.close("tip") L.tip = nil end end
end

function M.salvo_at() if L.salvo then return L.salvo.x + 10, L.salvo.y end return V.w / 2, V.h / 2 end
--- Where a beast stands, in units: for the hand of the lessons and the tests.
function M.place(n)
	local q = crewv.list[n]
	if not q then return V.w / 2, V.h / 2 end
	local x, y = q:mid()
	return V.px(cam.project(x, y, 0))
end
--- A place in the sky between the islands.
function M.sky() return V.w * 0.52, V.h * 0.6 end
return M
