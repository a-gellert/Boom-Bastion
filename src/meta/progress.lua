-- What a player goes for besides the map: the week of raids, tasks, presents for coming, stars, achievements, the free chest.
local E = require("src.data.economy_db")
local P = require("src.meta.profile")
local R = require("src.sim.rng")
local clock = require("src.meta.clock")
local rewards = require("src.meta.rewards")
local crew = require("src.meta.crew")
local M = {}

-- ================================================================ the week of raids
function M.week_turn()
	local w = P.data.week
	if w.week ~= clock.league() then w.week, w.points, w.steps = clock.league(), 0, {} end
end
function M.week_add(won, kos)
	M.week_turn()
	local n = (won and E.WEEK_POINTS or E.WEEK_LOSE) + (kos or 0)
	P.data.week.points = P.data.week.points + n
	return n
end
function M.week_steps()
	M.week_turn()
	local w, out = P.data.week, {}
	for i, q in ipairs(E.WEEK_STEPS) do out[i] = { at = q[1], what = { q[2], q[3], q[4] }, state = w.steps[tostring(i)] and "taken" or w.points >= q[1] and "ready" or "far" } end
	return out
end
function M.week_ready() local n = 0 for _, q in ipairs(M.week_steps()) do if q.state == "ready" then n = n + 1 end end return n end
function M.week_take(i)
	local q = M.week_steps()[i]
	if not q or q.state ~= "ready" then return end
	P.data.week.steps[tostring(i)] = true
	return rewards.give({ q.what })
end
--- The number for the table of the portal: it only grows, the week is in front.
function M.week_score() return P.data.week.week * 100000 + math.min(99999, P.data.week.points) end
function M.week_points(score) return math.floor(score / 100000) == clock.league() and score % 100000 or nil end

-- ================================================================ the stars of a sky
function M.star_state(sky, i, have)
	if P.data.sky[sky .. ":" .. i] then return "taken" end
	return have >= E.STARS[i][1] and "ready" or "far"
end
function M.star_take(sky, i, have)
	if M.star_state(sky, i, have) ~= "ready" then return end
	P.data.sky[sky .. ":" .. i] = true
	return rewards.give({ E.STARS[i][2] }, sky)
end

-- ================================================================= the tasks
local function choose(from, n, seed)
	local rng = R.new(seed)
	local l = {}
	for i, q in ipairs(from) do if (q.from or 0) <= P.data.map then l[#l + 1] = i end end
	rng:shuffle(l)
	local out = {}
	for i = 1, n do local q = from[l[i]] out[i] = { key = q.key, n = q.n, have = 0, done = false } end
	return out
end
function M.tasks_turn()
	local t = P.data.tasks
	local day, week = clock.day(), clock.week()
	if t.day ~= day then t.day, t.daily, t.all = day, choose(E.DAILY, 3, P.data.born % 9973 + day * 131), false end
	if t.week ~= week then t.week, t.weekly = week, choose(E.WEEKLY, 3, P.data.born % 9973 + week * 717) end
end
--- Something happened: battle, win, ko, salvo, trick, blocks, sink, upgrade, raid, build, stars, fallen
function M.did(key, n)
	n = n or 1
	if n <= 0 then return end
	M.tasks_turn()
	P.count(key, n)
	for _, l in ipairs({ P.data.tasks.daily, P.data.tasks.weekly }) do for _, q in ipairs(l) do if q.key == key then q.have = math.min(q.n, q.have + n) end end end
end
function M.task_state(q) return q.done and "taken" or q.have >= q.n and "ready" or "far" end
function M.day_all()
	local n = 0
	for _, q in ipairs(P.data.tasks.daily) do if q.done then n = n + 1 end end
	return P.data.tasks.all and "taken" or n == 3 and "ready" or "far", n
end
function M.tasks_ready()
	M.tasks_turn()
	local t, n = P.data.tasks, 0
	for _, l in ipairs({ t.daily, t.weekly }) do for _, q in ipairs(l) do if M.task_state(q) == "ready" then n = n + 1 end end end
	if M.day_all() == "ready" then n = n + 1 end
	return n
end
function M.task_take(week, i)
	local q = P.data.tasks[week and "weekly" or "daily"][i]
	if not q or M.task_state(q) ~= "ready" then return end
	q.done = true
	return rewards.give({ { "gems", week and E.WEEKLY_GEMS or E.DAILY_GEMS } })
end
function M.day_take()
	if M.day_all() ~= "ready" then return end
	P.data.tasks.all = true
	return rewards.give({ E.DAILY_ALL })
end

-- ====================================================== presents for coming
function M.login_ready() return P.data.login.day ~= clock.day() end
--- The present of a day of the week 1..7: a quarter more every full week, up to twice as much.
function M.login_prize(i, n)
	local q = E.LOGIN[i]
	local k = math.min(2, 1 + 0.25 * math.floor((n or P.data.login.n) / 7))
	if q[1] == "gold" or q[1] == "gems" then return { q[1], math.floor(q[2] * k) } elseif q[1] == "wild" then return { q[1], q[2], math.floor(q[3] * k) } end
	return q
end
function M.login_day() return P.data.login.n % 7 + 1 end
function M.login_take()
	if not M.login_ready() then return end
	local l = P.data.login
	local q = M.login_prize(M.login_day())
	l.day, l.n = clock.day(), l.n + 1
	return rewards.give({ q })
end
function M.free_left() return math.max(0, P.data.free_at - clock.now()) end
function M.free_take()
	if M.free_left() > 0 then return end
	P.data.free_at = clock.now() + E.FREE_EVERY
	return rewards.give({ { "chest", 1 } })
end

-- ============================================================== achievements
function M.achievements()
	P.top("crew", crew.total())
	P.top("crystal", P.data.crystal)
	local out = {}
	for i, a in ipairs(E.ACHIEVEMENTS) do
		local have = P.data.count[a.key] or 0
		out[i] = { id = a.id, key = a.key, n = a.n, have = math.min(have, a.n), gems = a.gems, state = P.data.ach[a.id] and "taken" or have >= a.n and "ready" or "far" }
	end
	return out
end
function M.ach_ready() local n = 0 for _, a in ipairs(M.achievements()) do if a.state == "ready" then n = n + 1 end end return n end
function M.ach_take(id)
	for _, a in ipairs(M.achievements()) do if a.id == id and a.state == "ready" then P.data.ach[id] = true return rewards.give({ { "gems", a.gems } }) end end
end
--- What was reached since the last call: for the portal and a note on the screen.
function M.ach_new()
	M.told = M.told or {}
	local out = {}
	for _, a in ipairs(M.achievements()) do
		if a.state ~= "far" and not M.told[a.id] then M.told[a.id] = true if a.state == "ready" then out[#out + 1] = a end end
	end
	return out
end
return M
