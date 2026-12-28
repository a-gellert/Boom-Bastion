-- Everything the player has: saved on the device and in the cloud of the portal. No engine calls outside load and save.
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local themes = require("src.data.themes_db")
local M = {}
local VERSION = 1
local FILE = "boom"
local LEVELS = 60
local storage -- the portal, set by M.sync

function M.defaults()
	local d = {
		version = VERSION, saves = 0, born = 0, seed = 1,
		gold = 80, gems = 20,
		map = 0, stars = {},                 -- the last level passed; stars["12"] = 7: bits of the three goals
		sky = {},                            -- sky["1:10"] = true: the prize for the stars of a sky was taken
		lv = {}, cards = {}, wild = { 0, 0, 0, 0 },
		seen = {}, seen_b = {},
		crystal = 1,
		own = {}, bl = {},                   -- pieces and levels of the materials
		rows = {}, crew = {},                -- the shelter: rows from the roof down; crew = { { key, c, r }, ... }
		look = "i_meadow", looks = { i_meadow = true },
		cups = 0, best = 0,
		raid = { day = 0, n = 0 }, week = { week = 0, points = 0, steps = {} }, league = 1,
		trip = { day = 0, on = false, n = 0, perks = {}, seed = 1 },
		tasks = { day = 0, week = 0, daily = {}, weekly = {}, all = false },
		login = { day = 0, n = 0 }, free_at = 0,
		shop = { day = 0, got = {}, card = 0 },
		ach = {}, count = {}, pity = 0,
		battles = 0, wins = 0, bad = 0, lost_at = 0,
		tips = {}, bought = {}, noads = false,
		settings = { sound = true, music = true, shake = true, fast = false, direct = false, auto = false },
	}
	for i, k in ipairs(E.STARTERS) do d.lv[k] = 1 d.seen[k] = true d.crew[i] = { k, E.START_CREW[i][1], E.START_CREW[i][2] } end
	for k, n in pairs(E.START_BLOCKS) do d.own[k] = n end
	for i, r in ipairs(E.START_ROWS) do d.rows[i] = r end
	return d
end
M.data = M.defaults()

local LISTS = { rows = true, crew = true }
local function merge(dst, src)
	for k, v in pairs(src) do
		if LISTS[k] then if type(v) == "table" then dst[k] = v end
		elseif type(v) == "table" and type(dst[k]) == "table" then merge(dst[k], v)
		elseif dst[k] == nil or type(dst[k]) == type(v) then dst[k] = v end
	end
	return dst
end
local function int(v, a, b) v = tonumber(v) or a if v ~= v then v = a end return math.max(a, math.min(b, math.floor(v))) end

--- A save from a file or the cloud: missing things are taken from the defaults, broken and unknown ones are dropped.
function M.sane(raw)
	if type(raw) ~= "table" or raw.version ~= VERSION then return nil end
	local d = merge(M.defaults(), raw)
	d.gold, d.gems = int(d.gold, 0, 99999999), int(d.gems, 0, 9999999)
	d.map = int(d.map, 0, LEVELS)
	d.crystal = int(d.crystal, 1, #E.CRYSTAL)
	d.cups = int(d.cups, 0, 99999)
	d.best = math.max(int(d.best, 0, 99999), d.cups)
	d.league = int(d.league, 1, #E.LEAGUES)
	for k, v in pairs(d.lv) do d.lv[k] = H.by_key[k] and int(v, 1, H.MAX_LEVEL) or nil end
	for k, v in pairs(d.cards) do d.cards[k] = H.by_key[k] and int(v, 0, 99999) or nil end
	for k, v in pairs(d.own) do d.own[k] = B.by_key[k] and int(v, 0, 999) or nil end
	for k, v in pairs(d.bl) do d.bl[k] = B.by_key[k] and int(v, 1, B.MAX_LEVEL) or nil end
	for k, v in pairs(d.stars) do local n = tonumber(k) d.stars[k] = n and n <= LEVELS and int(v, 0, 7) or nil end
	for i = 1, 4 do d.wild[i] = int(d.wild[i], 0, 99999) end
	if not themes[(tostring(d.look):gsub("^i_", ""))] then d.look = "i_meadow" end
	for i, r in ipairs(d.rows) do if type(r) ~= "string" then d.rows = M.defaults().rows break end end
	local crew = {}
	for _, q in ipairs(d.crew) do if type(q) == "table" and H.by_key[q[1]] and d.lv[q[1]] then crew[#crew + 1] = { q[1], int(q[2], 1, 8), int(q[3], 1, 9) } end end
	d.crew = crew
	return d
end

local function path() return sys.get_save_file("boom_bastion", FILE) end
function M.load(now)
	local ok, raw = pcall(function() return sys.load(path()) end)
	local d = ok and M.sane(raw) or M.defaults()
	if d.born == 0 then d.born = now or os.time() d.seed = d.born % 1000003 end
	M.data = d
	return d
end

-- Which save goes on: the one that is further on the map, then more battles, then the fresher one.
local function ahead(a, b)
	if a.map ~= b.map then return a.map > b.map end
	if a.battles ~= b.battles then return a.battles > b.battles end
	return a.saves > b.saves
end

--- The cloud: the save where more is done wins. Nothing is written there until it has been read.
function M.sync(platform, done)
	storage = platform
	M.cloud_ok = false
	platform.load_cloud(FILE, function(text, status)
		local changed = false
		if status == "ok" then
			local ok, raw = pcall(function() return type(text) == "string" and json.decode(text) or text end)
			local cloud = ok and M.sane(raw)
			if cloud and ahead(cloud, M.data) then
				local mine = M.data
				M.data, changed = cloud, true
				if mine.noads then cloud.noads = true end
				for k in pairs(mine.bought) do cloud.bought[k] = true end
			end
		end
		M.cloud_ok = status == "ok" or status == "empty"
		if done then done(changed) end
	end)
end

--- quiet: only on the device (the cloud has a limit of writes).
function M.save(quiet)
	M.data.saves = M.data.saves + 1
	if not sys then return end
	pcall(function() sys.save(path(), M.data) end)
	if storage and M.cloud_ok and not quiet then storage.save_cloud(FILE, json.encode(M.data)) end
end
function M.reset()
	local d = M.data
	local n = M.defaults()
	n.settings, n.saves, n.noads, n.bought, n.born, n.seed = d.settings, d.saves, d.noads, d.bought, d.born, d.seed
	M.data = n
	M.save()
end

-- ============================================================== small things
--- The next number of the player's own dice: chests are the same after a reload, so there is no sense in reloading.
function M.dice()
	local d = M.data
	d.seed = (d.seed * 48271) % 2147483647
	if d.seed <= 0 then d.seed = 12345 end
	return d.seed / 2147483647
end
function M.count(key, n) local c = M.data.count c[key] = (c[key] or 0) + (n or 1) end
function M.top(key, n) local c = M.data.count c[key] = math.max(c[key] or 0, n) end
--- The sky the player has reached: 1..6
function M.sky() return math.min(6, math.floor(M.data.map / 10) + 1) end
function M.pay(kind, n)
	if M.data[kind] < n then return false end
	M.data[kind] = M.data[kind] - n
	return true
end
return M
