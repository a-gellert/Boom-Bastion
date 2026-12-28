-- Sound. Silent when the player, the portal, an ad or a hidden tab says so: the reasons are counted apart.
local have = require("src.data.gen.sounds")
local M = {}
local reasons = {}
local last, users = {}, { sound = true, music = true }
local packs = require("src.view.packs")
local track, vol = nil, 0
local amb, amb_vol = nil, 0
local MUSIC, AMB = 0.36, 0.16
local ducked = 0

-- name = { loudness, spread of the pitch, the shortest pause }
local SFX = {
	launch = { 0.7, 0.04 }, smash = { 0.9, 0.02 }, hit = { 0.8, 0.07 }, hit_big = { 0.95, 0.05 }, combo = { 0.6, 0 }, burn = { 0.5, 0.08 }, boom = { 0.9, 0.06 }, saw = { 0.6, 0.05 },
	block = { 0.6, 0.06 }, shield_break = { 0.7, 0.05 }, shield = { 0.55, 0.05 }, heal = { 0.55, 0.05 }, wall = { 0.6, 0.08 }, jelly = { 0.6, 0.08 }, bump = { 0.65, 0.02 }, assist = { 0.6, 0 }, ko = { 0.9, 0.05 }, final = { 1, 0 },
	freeze = { 0.55, 0.05 }, magic = { 0.6, 0.05 }, quake = { 0.85, 0.05 }, bloom = { 0.6, 0.04 }, magnet = { 0.6, 0.04 }, bow = { 0.6, 0.05 }, cannon = { 0.8, 0.05 }, shot = { 0.5, 0.06 },
	zap = { 0.6, 0.06 }, ice = { 0.5, 0.08 }, crumbs = { 0.6, 0.06 }, ice_break = { 0.75, 0.05 }, portal = { 0.7, 0.03 }, fall = { 0.7, 0.03 }, fire = { 0.75, 0.05 }, thunder = { 0.9, 0.04 }, blade = { 0.5, 0.06 }, turn = { 0.5, 0 },
	again = { 0.6, 0 }, spawn = { 0.6, 0.05 }, cast = { 0.5, 0.05 }, coin = { 0.5, 0.04, 0.03 }, charge = { 0.55, 0 }, luck = { 0.6, 0 }, pop = { 0.6, 0.06 }, knock = { 0.6, 0.08 }, reborn = { 0.8, 0 }, land = { 0.55, 0.08 }, aim = { 0.35, 0.05 },
	click = { 0.7, 0.03 }, back = { 0.7, 0.03 }, deny = { 0.5, 0.02 }, page = { 0.45, 0.04 }, take = { 0.65, 0.02 }, coins = { 0.65, 0.03 }, gems = { 0.65, 0.03 }, chest = { 0.85, 0 },
	card1 = { 0.6, 0.04 }, card2 = { 0.65, 0.03 }, card3 = { 0.75, 0.02 }, card4 = { 0.85, 0 }, new_hero = { 0.85, 0 }, upgrade = { 0.75, 0.02 }, buy = { 0.7, 0 }, win = { 0.85, 0 }, lose = { 0.65, 0 },
}
local AMBIENT = { meadow = "forest", dunes = "wind", frost = "wind", ember = "fire", glow = "space", storm = "wind" }

local function silent() return next(reasons) ~= nil end
local function apply()
	if not sound then return end
	pcall(sound.set_group_gain, hash("master"), silent() and 0 or 1)
	pcall(sound.set_group_gain, hash("music"), silent() and 0 or 1)
end
local function set(why, on) reasons[why] = on or nil apply() end
function M.set_host_paused(v) set("host", v) end
function M.set_host_muted(v) set("muted", v) end
function M.set_ad_paused(v) set("ad", v) end
function M.set_hidden(v) set("hidden", v) end
function M.configure(s) users.sound, users.music = s.sound ~= false, s.music ~= false end

local urls = {}
-- the music of battles comes in packs of its own
local function url(name)
	local u = urls[name]
	if not u then
		if name:sub(1, 6) == "music_" and not packs.BASE[name] then u = msg.url("p_" .. name, "/a", "s") else u = msg.url("main", "/audio", name) end
		urls[name] = u
	end
	return u
end

--- speed: higher or lower, gain: louder or quieter than usual.
function M.play(name, speed, gain)
	local d = SFX[name]
	if not d or not have[name] or not users.sound or silent() then return end
	local now = socket.gettime()
	if last[name] and now - last[name] < (d[3] or 0.045) then return end
	last[name] = now
	pcall(sound.play, url(name), { gain = d[1] * math.min(1.3, gain or 1), speed = (speed or 1) * (1 + (math.random() * 2 - 1) * d[2]) })
end

--- "menu", "battle", "dark", "neon": the old one fades out, the new one fades in.
function M.music(name) M.want = name end
--- The quiet sound of the place; nil: none.
function M.ambient(sky) M.want_amb = sky and AMBIENT[sky] or nil end
--- The music steps back for some seconds: a jingle is on.
function M.duck(t) ducked = t end

function M.update(dt)
	local want = users.music and M.want and have["music_" .. M.want] and M.want or nil
	if want and want ~= track then
		local pack = "music_" .. want
		if not packs.BASE[pack] and not packs.alive(pack) then
			if not M.asked then M.asked = pack packs.open(pack, function() M.asked = nil end) end
			want = nil
		end
	end
	if track ~= want then
		vol = vol - dt * 1.8
		if vol <= 0 or not track then
			if track then pcall(sound.stop, url("music_" .. track)) end
			track, vol = want, 0
			if track then pcall(sound.play, url("music_" .. track), { gain = 0.001 }) end
		end
	elseif vol < 1 then vol = math.min(1, vol + dt * 0.9) end
	ducked = math.max(0, ducked - dt)
	M.level = (M.level or 1) + ((ducked > 0 and 0.25 or 1) - (M.level or 1)) * math.min(1, dt * 5)
	if track then pcall(sound.set_gain, url("music_" .. track), math.max(0.001, MUSIC * vol * vol * M.level)) end
	local wa = users.sound and M.want_amb and have["amb_" .. M.want_amb] and M.want_amb or nil
	if amb ~= wa then
		amb_vol = amb_vol - dt * 1.5
		if amb_vol <= 0 or not amb then
			if amb then pcall(sound.stop, url("amb_" .. amb)) end
			amb, amb_vol = wa, 0
			if amb then pcall(sound.play, url("amb_" .. amb), { gain = 0.001 }) end
		end
	elseif amb_vol < 1 then amb_vol = math.min(1, amb_vol + dt * 0.6) end
	if amb then pcall(sound.set_gain, url("amb_" .. amb), math.max(0.001, AMB * amb_vol)) end
end
return M
