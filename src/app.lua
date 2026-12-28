-- What is on the screen now. The interface reads it and asks for things with send(), app/main.script does them.
local M = {
	screen = "boot",  -- boot, menu, battle, result
	page = "home",    -- home, heroes, shop, road, league, tasks, tower, arenas
	popup = nil,      -- pause, settings, hero, chest, ...
	busy = false,     -- an arena is loading: the curtain is down
	touch = false,
	cmds = {}, feed = {},
}
function M.send(name, a, b) M.cmds[#M.cmds + 1] = { name, a, b } end
function M.take()
	local q = M.cmds
	M.cmds = {}
	return q
end
--- Something for the screen of the battle: { id = ..., ... }
function M.tell(id, a, b, c) M.feed[#M.feed + 1] = { id = id, a = a, b = b, c = c } end
function M.note(text, icon) M.toast = { text = text, icon = icon } end
function M.redraw() M.dirty = true end
return M
