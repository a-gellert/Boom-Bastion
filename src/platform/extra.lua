-- The rest of Playgama Bridge: friends and posts, the home screen, reminders, tasks and daily presents of the portal, other games,
-- settings from the server, analytics. Every call is safe where the portal does not have it; buttons are hidden there (M.can).
local portal = require("src.platform.portal")
local M = { can = {}, config = {} }
local call, is = portal.call, portal.is
local nothing = function() end

--- What this portal can do. Asked again after signing in.
function M.look()
	local c = M.can
	c.share = is("social", "is_share_supported")
	c.invite = is("social", "is_invite_friends_supported")
	c.community = is("social", "is_join_community_supported")
	c.post = is("social", "is_create_post_supported")
	c.fav = is("social", "is_add_to_favorites_supported")
	c.home = is("social", "is_add_to_home_screen_supported")
	c.rate = is("social", "is_rate_supported")
	c.post_reward = is("social", "is_post_reward_supported")
	c.remind = is("notifications", "is_supported")
	c.net = is("multiplayer", "is_supported")
	c.config = is("remote_config", "is_supported")
	return c
end

local function ask(module, fn, done, ...)
	done = portal.once(done or nothing)
	local a = { ... }
	a[#a + 1] = function(_, data) done(true, data) end
	a[#a + 1] = function() done(false) end
	if not call(module, fn, unpack(a)) then done(false) end
end

-- ================================================================= friends
function M.share(done) ask("social", "share", done, "share") end
function M.invite(done) ask("social", "invite_friends", done, "invite") end
function M.community(done) ask("social", "join_community", done) end
function M.favorite(done) ask("social", "add_to_favorites", done) end
function M.home(done) ask("social", "add_to_home_screen", done) end
--- Rules of the portals: no reward for a mark.
function M.rate(done) ask("social", "rate", done) end
function M.post(id, data, done) ask("social", "create_post", done, id, data) end
--- Opened from a post with a present: done(true) once.
function M.post_reward(done)
	if not M.can.post_reward then return end
	ask("social", "get_post_reward", function(ok, data) if ok and data then done(data) end end)
end
function M.links() local ok, v = call("platform", "is_external_links_allowed") return not ok or v ~= false end

-- =============================================================== reminders
--- Two reminders: a chest is ready, tomorrow's present. list = { { id, title, text, seconds } }
function M.remind(list)
	if not M.can.remind then return end
	ask("notifications", "cancel_all", function()
		for _, q in ipairs(list) do ask("notifications", "schedule", nil, { id = q[1], title = q[2], description = q[3], delaySeconds = math.max(60, math.floor(q[4])) }) end
	end)
end
function M.forget(id) if M.can.remind then ask("notifications", "cancel", nil, id) end end

-- ===================================================== settings from the server
--- done(table of strings). Asked once at the start: numbers of ads and events can be changed without a new version.
function M.load_config(context, done)
	if not M.can.config then done(M.config) return end
	call("remote_config", "set_context", context)
	ask("remote_config", "get", function(ok, data)
		if ok and type(data) == "table" then M.config = data end
		done(M.config)
	end)
	if timer then timer.delay(5, false, function() done(M.config) end) end
end
function M.number(key, default) return tonumber(M.config[key]) or default end

-- ============================================================== achievements
function M.achievement(id)
	ask("achievements", "unlock", nil, id)
	portal.happy()
end
--- On portals that keep the list themselves: what is open there but not here, and the other way round.
function M.achievements(done) ask("achievements", "get_achievements", function(ok, list) done(ok and type(list) == "table" and list or {}) end) end

-- ============================================= tasks and presents of the portal
--- The same counters go to the tasks that the portal has set for the game in its console.
function M.progress(metric, n) ask("tasks", "add_progress", nil, metric, n) end
--- Presents for finished tasks: give(reward) for each.
function M.collect_tasks(give)
	ask("tasks", "get_tasks", function(ok, list)
		if not ok or type(list) ~= "table" then return end
		for _, q in ipairs(list) do
			if q.completed and not q.claimed and q.id then ask("tasks", "claim_reward", function(done, r) if done and r ~= false and r ~= "false" then give(q.rewards or {}) end end, q.id) end
		end
	end)
end
--- The day of presents by the portal (counted from zero), nil when it does not have them: the game counts itself.
function M.portal_day(done) ask("daily_rewards", "get_current_day", function(ok, d) done(ok and tonumber(d) or nil) end) end
function M.portal_rewards(done) ask("daily_rewards", "get_rewards", function(ok, l) done(ok and l or nil) end) end
--- The reward of today as the portal knows it, and taking it there together with the present of the game.
function M.claim_day(done)
	done = portal.once(done)
	if timer then timer.delay(1.2, false, function() done(nil) end) end
	ask("daily_rewards", "get_current_reward", function(ok, r)
		if not ok or not r then done(nil) return end
		ask("daily_rewards", "claim_current_reward", function(ok2, got) done(ok2 and got ~= false and got ~= "false" and r or nil) end)
	end)
end

-- ============================================================== other games
function M.games(done) ask("cross_promo", "get_games", function(ok, l) M.list = ok and type(l) == "table" and #l > 0 and l or nil done(M.list ~= nil) end) end
function M.show_games() if is("cross_promo", "is_visible") then call("cross_promo", "hide") else call("cross_promo", "show") end end
function M.hide_games() if is("cross_promo", "is_visible") then call("cross_promo", "hide") end end

-- ============================================================ analytics, start
function M.event(name, data) call("analytics", "send", name, data or {}) end
--- A number of our own for the portal: the best result.
function M.message(id, options) call("platform", "send_custom_message", id, options) end
function M.payload() local ok, v = call("platform", "payload") return ok and v or nil end
function M.source() local ok, v = call("platform", "launch_source") return ok and v or nil end
function M.device() local ok, v = call("device", "type") return ok and type(v) == "string" and v or nil end
return M
