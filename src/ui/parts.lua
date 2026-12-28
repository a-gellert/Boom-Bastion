-- What several screens have in common: cards of beasts, prizes, prices, time.
local K = require("src.ui.kit")
local V = require("src.ui.view")
local i18n = require("src.platform.i18n")
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local P = require("src.meta.profile")
local crew = require("src.meta.crew")
local M = {}
local C, t, num = K.C, i18n.t, i18n.num
local min, max, floor = math.min, math.max, math.floor

--- 95 -> "1:35", 4000 -> "1 h 6 min"
function M.time(sec)
	sec = max(0, math.ceil(sec))
	if sec < 3600 then return ("%d:%02d"):format(floor(sec / 60), sec % 60) end
	if sec < 86400 then return t("time_hm", floor(sec / 3600), floor(sec % 3600 / 60)) end
	return t("time_dh", floor(sec / 86400), floor(sec % 86400 / 3600))
end
function M.dur(sec) return sec < 3600 and t("time_m", floor(sec / 60)) or t("time_h", floor(sec / 3600)) end

local RAR = { "rar_1", "rar_2", "rar_3", "rar_4" }
function M.rarity(r) return t(RAR[r]) end

--- A card of a beast, w wide and 1.25 w high. o: { lv = level, dark = closed, bar = show the cards, name, new, on, id, l = everything over the panels }
function M.hero(x, y, w, key, o)
	o = o or {}
	local h = H.by_key[key]
	local hh = w * 1.25
	local nodes = {}
	local function add(n) nodes[#nodes + 1] = n return n end
	add(K.box(x, y, w - w * 0.10, hh - w * 0.10, "h_" .. key, o.dark and K.hex("6a7ea4") or C.white, { top = o.top }))
	add(K.box(x, y - hh / 2 + w * 0.05 + w * 0.15, w * 0.90, w * 0.30, "fade_b", K.hex("081c38", 0.9), { l = "m", top = o.top }))
	add(K.box(x, y, w, hh, "frame" .. h.rarity, nil, { l = "m", top = o.top, slice = min(32, w * 0.19) }))
	if o.dark then add(K.icon(x, y + hh * 0.06, w * 0.34, "s_lock", nil, { l = "m", top = o.top })) end
	if o.lv then add((K.text(x, y - hh / 2 + w * 0.145, t("lv", o.lv), w * 0.15, C.white, { w = w * 0.8 }))) end
	if o.count then add((K.text(x, y - hh / 2 + w * 0.17, "x" .. num(o.count), w * 0.21, C.white, { w = w * 0.8 }))) end
	if o.new then K.badge(x + w * 0.42, y + hh * 0.44, true) end
	if o.bar then
		local need = crew.need(key)
		local by, bw = y - hh / 2 - w * 0.13, w * 0.94
		if not need then
			add((K.text(x, by, t("max_level"), w * 0.13, C.gold, { w = bw })))
		else
			local have = crew.cards(key)
			local can = crew.ready(key)
			add(K.box(x, by, bw, w * 0.19, "bar_bg", nil, { l = "m" }))
			local k = min(1, have / need)
			if k > 0.02 then add(K.box(x - bw / 2 + 3, by, max(8, (bw - 6) * k), w * 0.19 - 6, "bar", have >= need and C.green or C.blue, { pivot = "w", l = "m" })) end
			add((K.text(x, by + 1, have .. "/" .. need, w * 0.125, C.white, { w = bw * 0.8 })))
			if can then
				local n = add(K.icon(x + bw * 0.44, by + 2, w * 0.27, "s_up", C.green, { l = "m" }))
				local p = gui.get_position(n)
				gui.animate(n, "position.y", p.y + w * 0.04, gui.EASING_INOUTSINE, 0.7, 0, nil, gui.PLAYBACK_LOOP_PINGPONG)
			end
		end
	end
	if o.on then
		local pad = o.bar and w * 0.26 or 0
		K.button({ id = o.id, x = x, y = y - pad / 2, w = w, h = hh + pad, kind = "none", on = o.on, nodes = nodes })
	end
	return nodes, hh
end

--- Picture, short text and colour of a thing that is given: see src/meta/rewards.lua.
function M.prize(q)
	local k = q[1]
	if k == "gold" then return q[2] >= 1000 and "i_gold2" or "i_gold", num(q[2]), C.gold
	elseif k == "gems" then return q[2] >= 100 and "i_gem2" or "i_gem", num(q[2]), C.green
	elseif k == "chest" then return "i_chest" .. q[2], t("chest_" .. E.CHESTS[q[2]].id), C.white
	elseif k == "wild" then return "i_wild" .. q[2], "x" .. q[3], C.rar[q[2]]
	elseif k == "hero" then return "h_" .. q[2], t("h_" .. q[2]), C.rar[H.by_key[q[2]].rarity]
	elseif k == "cards" then return "h_" .. q[2], "x" .. q[3], C.rar[H.by_key[q[2]].rarity]
	elseif k == "look" then return "i_" .. q[2], t(q[2]), C.gold
	elseif k == "block" then return "b_" .. q[2], "x" .. q[3], C.white
	elseif k == "noads" then return "s_noads", t("noads_short"), C.white
	end
end
function M.prize_name(q)
	local k = q[1]
	if k == "wild" then return t("wild_name", M.rarity(q[2]), q[3]) end
	if k == "gold" then return t("gold_n", num(q[2])) elseif k == "gems" then return t("gems_n", num(q[2])) end
	if k == "look" then return t("look_n", t(q[2])) end
	if k == "block" then return t("b_" .. q[2]) .. " x" .. q[3] end
	return (select(2, M.prize(q)))
end

--- A prize in a square of the size s.
function M.tile(x, y, s, q, o)
	o = o or {}
	local img, text, color = M.prize(q)
	local n
	if q[1] == "hero" or q[1] == "cards" then
		local w = s * 0.72
		M.hero(x, y + s * 0.06, w, q[2], { role = false, count = q[1] == "cards" and q[3] or nil })
		if q[1] == "hero" then K.text(x, y - s * 0.46, text, s * 0.15, color, { w = s * 1.02 }) end
		return
	end
	if q[1] == "chest" then return K.icon(x, y, s * 0.88, img, nil, { l = "m" }) end
	n = K.icon(x, y + s * 0.10, s * 0.66, img, nil, { l = "m" })
	K.text(x, y - s * 0.34, text, s * 0.20, color, { w = s * 0.96 })
	return n
end

--- A button with a price: { what = "gold" | "gems" | "ad" | "yan", n }
function M.price(o)
	local q = o.price
	local icon = q[1] == "gold" and "i_gold" or q[1] == "gems" and "i_gem" or q[1] == "ad" and "s_video" or nil
	local short = (q[1] == "gold" and P.data.gold < q[2]) or (q[1] == "gems" and P.data.gems < q[2])
	o.icon = icon
	o.text = q[1] == "ad" and (o.text or t("free")) or q[1] == "yan" and q[2] or num(q[2])
	o.kind = o.kind or (q[1] == "gems" and "green" or q[1] == "ad" and "violet" or q[1] == "yan" and "main" or "main")
	if short then o.tcolor = K.hex("ffb0b0") end
	return K.button(o)
end

--- A line with a bar: text on it.
function M.meter(x, y, w, h, k, color, text, o)
	o = o or {}
	K.box(x, y, w, h, "bar_bg", nil, { l = o.l })
	if k > 0.004 then K.box(x - w / 2 + 3, y, max(min(h - 6, w - 6), (w - 6) * min(1, k)), h - 6, "bar", color, { pivot = "w", l = o.l }) end
	if text then K.text(x, y + 1, text, h * 0.62, C.white, { w = w * 0.92 }) end
end

--- A name on a ribbon.
function M.ribbon(x, y, w, s, blue)
	K.box(x, y - 4, w, w * 0.289 < 150 and 104 or 120, blue and "ribbon_blue" or "ribbon", nil, { slice = 0 })
	return K.text(x, y + 6, s, 50, C.white, { w = w * 0.62 })
end

--- Something small that shines: behind a prize.
function M.glow(x, y, s, color, o)
	o = o or {}
	local n = K.box(x, y, s, s, "rays", color, { a = o.a or 0.55, l = o.l, top = o.top })
	gui.animate(n, "euler.z", -360, gui.EASING_LINEAR, 14, 0, nil, gui.PLAYBACK_LOOP_FORWARD)
	return n
end
--- Stars of a level: 0..3 of them are lit.
function M.stars(x, y, s, n, o)
	o = o or {}
	for i = 1, 3 do
		local k = K.icon(x + (i - 2) * s * 1.04, y + (i == 2 and s * 0.12 or 0), s, i <= n and "i_star" or "s_star", i > n and K.hex("0a2546", 0.75) or nil, { l = o.l or "m", top = o.top })
		if o.pop and i <= n then K.pop(k, 0.1, 0.3, 0.25 + i * 0.16) end
	end
end

--- The drawing of a shelter from the pictures of its pieces: rows from the roof down, x, y: the middle of the ground line, s: a cell. spots: { { c, r }, ... } of the crew.
local GROUND = { meadow = "6fae4a", dunes = "e6b45c", frost = "e4f1ff", ember = "8a4638", glow = "8f62d8", storm = "7488a8" }
function M.plan(x, y, s, w, rows, crew, o)
	o = o or {}
	local n = #rows
	local function px(c) return x + ((o.flip and w - c + 1 or c) - (w + 1) / 2) * s end
	K.box(x, y - s * 0.32, w * s + s * 1.6, s * 0.62, "bar", K.hex(GROUND[o.place] or GROUND.meadow), { l = "m" })
	for i = n, 1, -1 do -- from the ground up: a block covers the top of the one under it
		local line = rows[i]
		for c = 1, w do
			local k = B.letters[line:sub(c, c)]
			if k then K.box(px(c), y + (n - i + 0.5) * s, s * (k == "wood" and 1.22 or 1.18), s * 1.22, "b_" .. k, nil, { l = "m" }) end
		end
	end
	for _, q in ipairs(crew or {}) do
		local cy = y + (q.r - 0.5) * s
		K.box(px(q.c), cy, s * 0.98, s * 0.98, "round", K.hex(o.foe and "ff5a5a" or "46a6ff"), { l = "m" })
		K.box(px(q.c), cy, s * 0.70, s * 0.80, "h_" .. q.key, nil, { l = "m" })
	end
end
return M
