-- The size of the screen in units of the interface: 1080 high and at least 1440 wide; the game is played with the phone on its side.
local M = { w = 1920, h = 1080, s = 1, win_w = 0, win_h = 0, rev = 0, wide = true }

function M.fit(win_w, win_h)
	if win_w <= 0 or win_h <= 0 then return 1920, 1080, 1, true end
	local s = math.min(win_h / 1080, win_w / 1440)
	return win_w / s, win_h / s, s, true
end

function M.update(win_w, win_h)
	if win_w == M.win_w and win_h == M.win_h then return false end
	M.win_w, M.win_h = win_w, win_h
	M.w, M.h, M.s, M.wide = M.fit(win_w, win_h)
	M.rev = M.rev + 1
	return true
end

--- Input (the engine stretches it to the size in game.project) -> units.
function M.point(ax, ay) return ax / 1280 * M.w, ay / 720 * M.h end
--- Pixels of the window -> units.
function M.px(x, y) return x / M.s, y / M.s end
return M
