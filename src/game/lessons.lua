-- The first battles teach by doing: a shot, a trick, the heart, later the salvo and the workshop. A line of text and a hand, nothing is locked.
local P = require("src.meta.profile")
local app = require("src.app")
local fight = require("src.game.fight")
local shop = require("src.game.workshop")
local i18n = require("src.platform.i18n")
local M = { step = 0 }

function M.start(cfg)
	M.stop()
	M.on, M.n = true, cfg.lesson or 0
	M.two = cfg.two
end
function M.stop()
	M.on, M.shown, app.lesson, app.lesson_rev = nil, nil, nil, (app.lesson_rev or 0) + 1
end

local function say(want)
	if want == M.shown then return end
	M.shown = want
	app.lesson = want and { key = want, text = i18n.t("lesson_" .. want) } or nil
	app.lesson_rev = (app.lesson_rev or 0) + 1
end

--- Which hint is on the screen now: decided anew every frame.
function M.update()
	if app.screen == "menu" then
		if app.page == "build" and shop.on and (P.data.tips.build or 0) < 1 and not app.popup then
			say(shop.wrong() and "build_red" or shop.wish == 0 and "build_put" or "build_done")
		elseif M.shown then say(nil) end
		return
	end
	if not M.on or not fight.on or M.two then return end
	local B, S = fight.B, fight.S
	local want
	if app.popup or S.state ~= "play" then want = nil
	elseif fight.mine() then
		if M.n == 1 then
			if S.drag then want = S.n == 0 and "let" or nil else want = S.n == 0 and "pull" or S.n < 3 and "power" or nil end
		elseif M.n == 2 then want = not S.drag and S.n < 2 and "who" or nil
		elseif M.n == 3 then want = not S.drag and S.n < 2 and "heart" or nil
		elseif M.n == 0 and not P.data.tips.salvo and fight.can_salvo() and not S.drag then want = S.salvo and "salvo_go" or "salvo" end
	elseif M.n == 2 and B.phase == "fly" and B.team == 1 and not B.waking and #B.shots > 0 and S.stats.tricks == 0 then want = "trick" end
	if S.stats.salvo > 0 then P.data.tips.salvo = true end
	say(want)
end
return M
