-- Days, weeks and months for the rewards: the clock of the portal, the day changes at midnight of the player.
local M = { offset = 0, zone = 10800 }
M.source = os.time -- app/main.script puts the time of the portal here
function M.now() return math.floor(M.source()) end
local function here() return M.now() + M.zone end
function M.day() return math.floor(here() / 86400) end
function M.week() return math.floor((M.day() + 3) / 7) end -- from Monday
--- The league is common for all: its week changes at one moment (Monday, midnight in Moscow).
function M.league() return math.floor((math.floor((M.now() + 10800) / 86400) + 3) / 7) end
function M.month() local t = os.date("!*t", here()) return t.year * 12 + t.month end
function M.to_day() return 86400 - here() % 86400 end
function M.to_week() return (7 - (M.day() + 3) % 7) * 86400 - here() % 86400 end
function M.to_league()
	local t = M.now() + 10800
	return (7 - (math.floor(t / 86400) + 3) % 7) * 86400 - t % 86400
end
function M.to_month()
	local t = os.date("!*t", here())
	local days = ({ 31, t.year % 4 == 0 and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 })[t.month]
	return (days - t.day) * 86400 + 86400 - here() % 86400
end
return M
