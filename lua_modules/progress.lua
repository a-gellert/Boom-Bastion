-- lua_modules/progress.lua
-- Persistent meta: gold and castle/unit upgrades. sys.save keeps it in LocalStorage on web.

local M = {}

local SAVE_APP = "BastionBlast"
local SAVE_FILE = "save"
local LEGACY_NAME = "bastion_blast_save"

local save_path = nil

local function path()
	if not save_path then
		local ok, p = pcall(sys.get_save_file, SAVE_APP, SAVE_FILE)
		save_path = ok and p or (SAVE_APP .. "_" .. SAVE_FILE)
	end
	return save_path
end

M.KEYS = { "fortify", "power", "vitality" }

local DEFAULTS = {
	version = 2,
	gold = 0,
	fortify = 0,
	power = 0,
	vitality = 0,
	best_level = 1,
	current_level = 1,
	best_wave = 0,
	music = 1,
	sfx = 1,
	campaign_complete = 0,
	tutorial_seen = 0,
	lang = "",
}

M.data = nil

function M.load()
	if M.data then return M.data end
	local ok, saved = pcall(sys.load, path())
	if (not ok or type(saved) ~= "table" or not next(saved)) then
		local old_ok, old = pcall(sys.load, LEGACY_NAME)
		if old_ok and type(old) == "table" and next(old) then
			ok, saved = true, old
		end
	end
	if ok and type(saved) == "table" then
		M.data = {}
		for k, v in pairs(DEFAULTS) do
			M.data[k] = tonumber(saved[k]) or v
		end
		M.data.stars = (type(saved.stars) == "table") and saved.stars or {}
		M.data.run_perks = {}
		if type(saved.run_perks) == "table" then
			for _, id in ipairs(saved.run_perks) do
				if type(id) == "string" and #M.data.run_perks < 64 then
					table.insert(M.data.run_perks, id)
				end
			end
		end
	else
		M.data = {}
		for k, v in pairs(DEFAULTS) do M.data[k] = v end
		M.data.stars = {}
		M.data.run_perks = {}
	end
	M.data.version = 2
	M.data.gold = math.max(0, math.floor(tonumber(M.data.gold) or 0))
	M.data.best_level = math.max(1, math.floor(tonumber(M.data.best_level) or 1))
	M.data.current_level = math.max(1, math.floor(tonumber(M.data.current_level) or M.data.best_level))
	M.data.campaign_complete = (tonumber(M.data.campaign_complete) == 1) and 1 or 0
	M.data.tutorial_seen = (tonumber(M.data.tutorial_seen) == 1) and 1 or 0
	M.data.lang = tostring(M.data.lang or "")
	return M.data
end

function M.save()
	local ok, err = pcall(sys.save, path(), M.data)
	if not ok then
		print("[BASTION] save failed:", err)
	end
end

function M.gold()
	return M.load().gold
end

function M.add_gold(amount)
	M.load().gold = math.max(0, M.data.gold + math.floor(amount))
	M.save()
	return M.data.gold
end

function M.spend(amount)
	if M.gold() < amount then return false end
	M.data.gold = M.data.gold - amount
	M.save()
	return true
end

function M.level(key)
	return M.load()[key] or 0
end

function M.cost(key)
	local lvl = M.level(key)
	if key == "fortify" then return math.floor(100 * 1.35 ^ lvl) end
	if key == "power" then return math.floor(120 * 1.35 ^ lvl) end
	return math.floor(90 * 1.35 ^ lvl)
end

function M.buy(key)
	if not M.data then M.load() end
	if M.level(key) >= 10 then return false end
	local price = M.cost(key)
	if not M.spend(price) then return false end
	M.data[key] = M.level(key) + 1
	M.save()
	return true
end

function M.wall_mult()
	return 1 + 0.10 * M.level("fortify")
end

function M.damage_mult()
	return 1 + 0.08 * M.level("power")
end

function M.hp_bonus()
	return 10 * M.level("vitality")
end

function M.best_level()
	return M.load().best_level
end

function M.set_best_level(n)
	if n > M.best_level() then
		M.data.best_level = n
		M.save()
	end
end

-- Last level the player entered; this is what "Continue" resumes, including replays.
function M.current_level()
	return math.max(1, math.floor(tonumber(M.load().current_level) or M.best_level()))
end

function M.set_current_level(n)
	M.load()
	local v = math.max(1, math.floor(tonumber(n) or 1))
	if M.data.current_level ~= v then
		M.data.current_level = v
		M.save()
	end
end

-- A fresh campaign keeps unlocks/stars but resumes at level 1.
function M.begin_new_run()
	M.load()
	M.data.current_level = 1
	M.data.run_perks = {}
	M.save()
end

-- Sound settings: 1 = on, 0 = off. Persisted with the rest of the save.
function M.setting(key)
	return tonumber(M.load()[key]) or 0
end

function M.set_setting(key, value)
	M.load()[key] = value and 1 or 0
	M.save()
end

function M.stars(level_id)
	local saved = M.load().stars or {}
	return tonumber(saved[tostring(level_id)]) or 0
end

function M.set_stars(level_id, stars)
	M.load()
	local key = tostring(level_id)
	local best = math.max(M.stars(level_id), math.max(0, math.min(3, math.floor(stars or 0))))
	if best ~= M.stars(level_id) then
		M.data.stars[key] = best
		M.save()
	end
	return best
end

function M.total_stars()
	local total = 0
	for _, v in pairs(M.load().stars or {}) do total = total + (tonumber(v) or 0) end
	return total
end

function M.best_wave()
	return tonumber(M.load().best_wave) or 0
end

function M.set_best_wave(wave)
	wave = math.max(0, math.floor(wave or 0))
	if wave > M.best_wave() then
		M.data.best_wave = wave
		M.save()
	end
end

-- Campaign completion and the current roguelite run survive a reload.
function M.campaign_complete()
	return M.load().campaign_complete == 1
end

function M.set_campaign_complete(value)
	M.load()
	local v = value and 1 or 0
	if M.data.campaign_complete ~= v then
		M.data.campaign_complete = v
		M.save()
	end
end

function M.tutorial_seen()
	return M.load().tutorial_seen == 1
end

function M.set_tutorial_seen()
	M.load()
	if M.data.tutorial_seen ~= 1 then
		M.data.tutorial_seen = 1
		M.save()
	end
end

function M.run_perks()
	M.load()
	local out = {}
	for _, id in ipairs(M.data.run_perks or {}) do
		table.insert(out, id)
	end
	return out
end

function M.set_run_perks(list)
	M.load()
	M.data.run_perks = {}
	for _, id in ipairs(list or {}) do
		if type(id) == "string" and #M.data.run_perks < 64 then
			table.insert(M.data.run_perks, id)
		end
	end
	M.save()
end

-- Player language choice; empty means "auto from Poki / browser".
function M.language()
	return tostring(M.load().lang or "")
end

function M.set_language(code)
	M.load()
	M.data.lang = tostring(code or "")
	M.save()
end

-- Debug/QA only: wipe progression and write a clean save.
function M.reset()
	M.data = {}
	for k, v in pairs(DEFAULTS) do M.data[k] = v end
	M.data.version = 2
	M.data.stars = {}
	M.data.run_perks = {}
	M.save()
	return M.data
end

return M
