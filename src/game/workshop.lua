-- The workshop: the shelter in work. A piece in the hand, painting with a finger, beasts that are carried, undo.
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local P = require("src.meta.profile")
local isle = require("src.meta.island")
local home = require("src.view.home")
local audio = require("src.platform.audio")
local app = require("src.app")
local i18n = require("src.platform.i18n")
local M = { on = false, sel = "wood" }
local UNDO = 40

function M.open()
	M.on = true
	M.s = isle.load()
	M.undo, M.who, M.mode, M.changed, M.wish = {}, nil, nil, false, 0
	if not B.by_key[M.sel] then M.sel = "wood" end
	home.freeze(true)
	M.look()
end
function M.close()
	M.on, M.mode, M.who, M.held = false, nil, nil, nil
	home.mark(nil)
	home.freeze(false)
end

--- After every change: the picture, what hangs, the weight.
function M.look()
	home.show(M.s)
	M.bad, M.loose, _, M.lean = isle.wrong(M.s)
	if M.lean then
		for _, i in ipairs(M.lean.list) do M.bad[((i - 1) % M.s.w + 1) .. "," .. (math.floor((i - 1) / M.s.w) + 1)] = true end
	end
	home.mark(M.bad)
	M.weight, M.lift = isle.weight(M.s), isle.lift()
	if not M.held and M.frame then M.frame() end -- never under a finger that is drawing a wall: the cells would run away
	app.redraw()
end
function M.wrong() return next(M.bad) ~= nil end

local function keep()
	M.undo[#M.undo + 1] = isle.copy(M.s)
	if #M.undo > UNDO then table.remove(M.undo, 1) end
	M.changed = true
end
local function deny(text, icon) if text then app.note(text, icon) end audio.play("deny") end

function M.pick(key)
	M.sel, M.who = key, nil
	audio.play("pop", 1.1, 0.6)
	app.redraw()
end

-- ============================================================ blocks
local function heavy(key, old)
	local w = isle.weight(M.s) + B.by_key[key].w - (old and B.by_key[old].w or 0)
	return w > isle.lift()
end
--- Puts what is in the hand. True when it was put.
local function put(c, r, replace)
	local s, key = M.s, M.sel
	local old = isle.at(s, c, r)
	if old == key or old == "heart" or old and not replace then return false end
	if isle.left(s, key) <= 0 then deny(i18n.t("no_piece", i18n.t("b_" .. key)), "b_" .. key) return false, true end
	if heavy(key, old) then deny(i18n.t("too_heavy"), "s_weight") return false, true end
	keep()
	isle.put(s, c, r, key)
	isle.mend(s)
	M.wish = M.wish + 1
	audio.play(key == "steel" and "block" or key == "stone" and "wall" or "knock", 1.1)
	M.look()
	return true
end
local function take(c, r)
	if isle.at(M.s, c, r) ~= M.sel then return end
	keep()
	isle.put(M.s, c, r, nil)
	isle.mend(M.s)
	audio.play("pop", 0.85, 0.7)
	M.look()
end

-- ============================================================ the finger
local function inside(c, r) return c and c >= 1 and c <= M.s.w and r >= 1 and r <= E.ROWS end
function M.down(px, py)
	local s = M.s
	local c, r = home.cell(px, py)
	local key = home.find(px, py)
	M.mode, M.last = nil, nil
	M.held, M.px, M.py = true, px, py
	if key then
		M.mode, M.hold, M.from, M.moved = "beast", key, c .. "," .. r, false
		M.who = key
		home.hop(key)
		audio.play("pop", 1.2, 0.6)
		app.redraw()
		return
	end
	if M.who and c and c >= 1 and c <= s.w and isle.stand(s, c, r) then M.carry(M.who, c, r) return end
	M.who = nil
	if not inside(c, r) then app.redraw() return end
	local old = isle.at(s, c, r)
	M.last = c .. "," .. r
	if old == "heart" then M.mode = "heart" audio.play("pop", 1, 0.6)
	elseif old == M.sel then M.mode = "take" take(c, r)
	else
		local ok, stop = put(c, r, true)
		M.mode = not stop and "put" or nil
	end
end
--- A beast goes to another cell; the one that stands there changes places with it.
function M.carry(key, c, r)
	local s = M.s
	if c < 1 or c > s.w or not isle.stand(s, c, r) then return false end
	local i for n, q in ipairs(s.crew) do if q[1] == key then i = n end end
	if not i then return false end
	local q = s.crew[i]
	if q[2] == c and q[3] == r then return false end
	keep()
	local j = isle.who(s, c, r)
	if j then s.crew[j][2], s.crew[j][3] = q[2], q[3] end
	q[2], q[3] = c, r
	audio.play("land", 1.2, 0.6)
	M.look()
	return true
end
function M.move(px, py)
	if not M.mode then return end
	if M.px then -- a tap: the camera may still be on its way, the finger is not
		if math.abs(px - M.px) + math.abs(py - M.py) < app.win_h * 0.02 then return end
		M.px = nil
	end
	local c, r = home.cell(px, py)
	local at = c .. "," .. r
	if M.mode == "beast" then
		if at ~= M.from and M.carry(M.hold, c, r) then M.from, M.moved = at, true end
		return
	end
	if at == M.last or not inside(c, r) then return end
	M.last = at
	local old = isle.at(M.s, c, r)
	if M.mode == "heart" then
		if not old and not isle.who(M.s, c, r) then
			keep()
			for k, v in pairs(M.s.g) do if v == "heart" then M.s.g[k] = nil break end end
			isle.put(M.s, c, r, "heart")
			isle.mend(M.s)
			audio.play("knock", 1.3, 0.6)
			M.look()
		end
	elseif M.mode == "take" then take(c, r)
	elseif M.mode == "put" and not old and not isle.who(M.s, c, r) then
		local _, stop = put(c, r, false)
		if stop then M.mode = nil end
	end
end
function M.up()
	if M.mode == "beast" and M.moved then M.who = nil app.redraw() end
	M.mode, M.held = nil, nil
	if M.frame then M.frame() end
end

-- ============================================================ tools
function M.back()
	local q = table.remove(M.undo)
	if not q then deny() return end
	M.s, M.who = q, nil
	audio.play("back")
	M.look()
end
function M.clear()
	keep()
	for k, v in pairs(M.s.g) do if v ~= "heart" then M.s.g[k] = nil end end
	-- the heart comes down to the ground
	for k, v in pairs(M.s.g) do
		local c, r = k:match("(%d+),(%d+)")
		if tonumber(r) > 1 then M.s.g[k] = nil isle.put(M.s, tonumber(c), 1, v) end
		break
	end
	isle.mend(M.s)
	audio.play("crumbs")
	M.look()
end
--- The wizard builds by itself, every time another shelter.
function M.wizard()
	keep()
	M.auto = (M.auto or 0) + 1
	M.s = isle.auto(M.s, M.auto)
	M.who = nil
	M.wish = M.wish + 1
	audio.play("cast")
	M.look()
	home.cheer()
end
--- Takes away what hangs in the air.
function M.fix()
	keep()
	isle.fix(M.s)
	M.look()
end
function M.save()
	isle.save(M.s)
	if M.wish > 0 then P.count("built") end
	return M.wish > 0
end
return M
