-- lua_modules/poki.lua
-- Optional Poki SDK bridge. The web bundle ships tools/web/poki.js, which loads the
-- official SDK only on Poki hosts; everywhere else every call is a no-op.
-- Keep this module dependency-free: it must also run in the native editor.
--
-- Event order is the one Poki expects:
--   gameLoadingFinished -> (first input) gameplayStart
--   pause/level end -> gameplayStop -> commercialBreak -> gameplayStart
-- Never send SDK events while an ad is playing.

local M = {}

local available = false
local checked = false
local loading_sent = false
local loading_requested = false
local gameplay_wanted = false
local gameplay_active = false
local in_ad = false
local ad_poll = 0
local check_timer = 0
local recheck_left = 20

local function js(code)
	if not (html5 and html5.run) then return nil end
	local ok, res = pcall(html5.run, code)
	if ok then return res end
	return nil
end

local function sdk_available()
	local res = js("(window.BastionPoki && window.BastionPoki.available && window.BastionPoki.available()) ? 1 : 0")
	return res == "1" or res == "true"
end

local function send_loading()
	if loading_sent then return end
	loading_sent = true
	js("window.BastionPoki.gameLoadingFinished && window.BastionPoki.gameLoadingFinished()")
end

local function send_start()
	if gameplay_active or in_ad then return end
	gameplay_active = true
	js("window.BastionPoki.gameplayStart && window.BastionPoki.gameplayStart()")
end

local function send_stop()
	if not gameplay_active then return end
	gameplay_active = false
	js("window.BastionPoki.gameplayStop && window.BastionPoki.gameplayStop()")
end

local function detect()
	available = sdk_available()
	checked = true
	if not available then return end
	if loading_requested then send_loading() end
	if gameplay_wanted then send_start() end
end

function M.init()
	detect()
end

function M.available()
	return available
end

function M.get_language()
	local res = js("window.BastionPoki && window.BastionPoki.getLanguage ? window.BastionPoki.getLanguage() : ''")
	if type(res) == "string" and #res >= 2 then
		return string.lower(string.sub(res, 1, 2))
	end
	return ""
end

function M.game_loading_finished()
	loading_requested = true
	if available then send_loading() end
end

function M.gameplay_start()
	gameplay_wanted = true
	if available then send_start() end
end

function M.gameplay_stop()
	gameplay_wanted = false
	if available and not in_ad then send_stop() end
end

function M.happy_time()
	if available and not in_ad then
		js("window.BastionPoki.happyTime && window.BastionPoki.happyTime()")
	end
end

-- Starts an interstitial break. Returns true when the SDK accepted it; the caller
-- must wait for update() to return "ad_end" before resuming.
function M.commercial_break()
	if not available or in_ad then return false end
	send_stop()
	local res = js("window.BastionPoki.commercialBreak ? (window.BastionPoki.commercialBreak() ? 1 : 0) : 0")
	if res == "1" or res == "true" then
		in_ad = true
		ad_poll = 0
		-- Poki wants gameplayStop before a break; the caller has already sent it.
		return true
	end
	return false
end

function M.ad_active()
	return in_ad
end

function M.update(dt)
	if not checked or (not available and recheck_left > 0) then
		check_timer = check_timer + dt
		if check_timer >= 1 then
			check_timer = 0
			recheck_left = recheck_left - 1
			detect()
		end
	end
	if in_ad then
		ad_poll = ad_poll + dt
		if ad_poll >= 0.25 then
			ad_poll = 0
			local res = js("(window.BastionPoki && window.BastionPoki.adActive && window.BastionPoki.adActive()) ? 1 : 0")
			if res ~= "1" then
				in_ad = false
				return "ad_end"
			end
		end
	end
	return nil
end

return M
