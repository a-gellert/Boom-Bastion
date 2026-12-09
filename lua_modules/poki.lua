-- lua_modules/poki.lua
-- Thin wrapper around the official Defold Poki SDK extension (extension-poki-sdk).
-- The extension ships the HTML5 template that loads and initialises PokiSDK and
-- fires gameLoadingFinished; this module only owns the gameplay events and ads.
--
-- poki_sdk exists only in HTML5 builds, so every call is a no-op in the editor
-- and on native targets (guard with `html5` as the extension docs recommend).
--
-- Event order is the one Poki expects:
--   gameLoadingFinished (HTML5 template) -> first input gameplay_start
--   pause/level end -> gameplay_stop -> commercial_break -> gameplay_start
-- Never send SDK events while an ad is playing.

local M = {}

local available = false
local started = false
local in_ad = false
local ad_finished = false

local function sdk()
	if html5 and poki_sdk then return poki_sdk end
	return nil
end

local function js(code)
	if not (html5 and html5.run) then return nil end
	local ok, res = pcall(html5.run, code)
	if ok then return res end
	return nil
end

function M.init()
	available = sdk() ~= nil
end

function M.available()
	return available
end

function M.get_language()
	local res = js("(function(){try{var l=(window.PokiSDK&&PokiSDK.getLanguage)?PokiSDK.getLanguage():'';if(!l&&navigator&&navigator.language)l=navigator.language;return String(l||'');}catch(e){return '';}})()")
	if type(res) == "string" and #res >= 2 then
		return string.lower(string.sub(res, 1, 2))
	end
	return ""
end

function M.gameplay_start()
	if not available or started or in_ad then return end
	started = true
	sdk().gameplay_start()
end

function M.gameplay_stop()
	if not available or not started then return end
	started = false
	sdk().gameplay_stop()
end

function M.happy_time()
	if not available or in_ad then return end
	js("window.PokiSDK && PokiSDK.happyTime && PokiSDK.happyTime()")
end

-- Requests an interstitial at a natural stop. Returns true when a break was
-- requested; update() then returns "ad_end" once Poki resolves it. The caller
-- has already stopped gameplay (and must not send SDK events while the ad runs).
function M.commercial_break()
	if not available or in_ad then return false end
	local p = sdk()
	M.gameplay_stop()
	in_ad = true
	local ok = pcall(p.commercial_break, function(a, b)
		local status = (type(b) == "number") and b or a
		if status == p.COMMERCIAL_BREAK_SUCCESS then
			in_ad = false
			ad_finished = true
		end
	end)
	if not ok then
		in_ad = false
		return false
	end
	return true
end

function M.ad_active()
	return in_ad
end

function M.update(dt)
	if ad_finished then
		ad_finished = false
		return "ad_end"
	end
	return nil
end

return M
