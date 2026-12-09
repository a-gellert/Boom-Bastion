-- lua_modules/battle.lua
-- M2 battle controller: arena, castles, Pull & Release, gates, damage, collapse, AI.
-- One generic sprite entity drives every visual; no per-brick update scripts.

local constants = require("lua_modules.constants")
local camera = require("lua_modules.camera_controller")
local audio = require("lua_modules.audio")
local i18n = require("lua_modules.i18n")
local units_db = require("lua_modules.units_db")
local levels_db = require("lua_modules.levels_db")
local biomes_db = require("lua_modules.biomes_db")
local perks_db = require("lua_modules.perks_db")
local progress = require("lua_modules.progress")
local poki = require("lua_modules.poki")
local Castle = require("lua_modules.castle")
local wall = require("lua_modules.segmented_wall")
local ballistics = require("lua_modules.ballistics")
local ai = require("lua_modules.ai")
local art_sizes = require("lua_modules.art_sizes")

local IS_DEBUG = false
if sys and sys.get_engine_info then
	local ok, info = pcall(sys.get_engine_info)
	IS_DEBUG = ok and info and info.is_debug or false
end

-- Simplified web build: castles are static bases. Bricks still break in place,
-- but rooms do not fall, crush or drop detached chunks.
local STATIC_CASTLES = true

local M = {}

local WHITE = vmath.vector4(1, 1, 1, 1)
local TEAM_TINT = {
	player = vmath.vector4(0.24, 0.56, 0.98, 1),
	enemy = vmath.vector4(0.96, 0.28, 0.24, 1),
}
local DEAD_TINT = vmath.vector4(0.35, 0.35, 0.42, 0.7)

local Z = {
	brick = -0.75,
	backwall = -0.756,
	opening = -0.749,
	beam = -0.74,
	door = -0.742,
	platform = -0.73,
	wheel = -0.735,
	decor = -0.736,
	roof = -0.734,
	flag = -0.733,
	unit_shadow = -0.708,
	unit_body = -0.705,
	unit_gear = -0.704,
	unit_eyes = -0.703,
	balcony = -0.699,
	unit_hp = -0.695,
	selection = -0.56,
	projectile = -0.55,
	gate = -0.54,
	balloon = -0.53,
	fx = -0.50,
	dots = -0.40,
}

local PLAYER_UNITS = {
	{ role = "bombardier", cc = 0, rr = 0 },
	{ role = "triplet", cc = 2, rr = 0 },
	{ role = "driller", cc = 1, rr = 1 },
	{ role = "sniper", cc = 0, rr = 2 },
}
local ENEMY_UNITS = {
	{ role = "pyro", cc = 2, rr = 0 },
	{ role = "barrel", cc = 0, rr = 0 },
	{ role = "tank", cc = 1, rr = 1 },
	{ role = "driller", cc = 2, rr = 2 },
}

local function url_of(id)
	return msg.url(nil, id, "sprite")
end

local function base_size(anim, w, h)
	local s = art_sizes[anim] or { w, h }
	return s[1], s[2]
end

local function add_sprite(self, anim, x, y, z, w, h, tint, rot, to_arena)
	local id = factory.create("#sprite_factory", vmath.vector3(x, y, z))
	local url = url_of(id)
	sprite.play_flipbook(url, hash(anim))
	local bw, bh = base_size(anim, w, h)
	go.set_scale(vmath.vector3(w / bw, h / bh, 1), id)
	if tint then
		go.set(url, "tint", tint)
	end
	if rot and rot ~= 0 then
		go.set_rotation(vmath.quat_rotation_z(math.rad(rot)), id)
	end
	if to_arena then
		table.insert(self.battle.arena_ids, id)
	else
		table.insert(self.battle.ids, id)
	end
	return id, url
end

local function set_anim(self, slot, anim, w, h, tint)
	local bw, bh = base_size(anim, w, h)
	sprite.play_flipbook(slot.url, hash(anim))
	if w and h then
		go.set_scale(vmath.vector3(w / bw, h / bh, 1), slot.id)
	end
	if tint then
		go.set(slot.url, "tint", tint)
	end
end

local function enable_go(id)
	msg.post(id, "enable")
end

local function disable_go(id)
	msg.post(id, "disable")
end

-- ------------------------------------------------------------------ arena
-- ------------------------------------------------------------------ arena (floating islands in bright sky, New Reference)
local function island_surface_y(b, x)
	if not b then return nil end
	for _, castle in ipairs({ b.player, b.enemy }) do
		if castle and math.abs(x - castle.ax) <= 205 then
			return 192
		end
	end
	return nil
end

function M.build_arena(self)
	local b = self.battle
	b.arena_ids = {}
	b.arena_refs = {}
	b.arena_refs.tufts = {}
	b.arena_refs.islands = {}
	b.arena_refs.bg_islands = {}

	local function arena(anim, x, y, z, w, h, tint, rot)
		return add_sprite(self, anim, x, y, z, w, h, tint, rot, true)
	end

	local function ref(key, id, url)
		b.arena_refs[key] = { id = id, url = url }
	end

	local SKY_BOTTOM = vmath.vector4(0.86, 0.95, 1.0, 1)
	local SUN = vmath.vector4(1.0, 0.94, 0.72, 1)
	local SUN_GLOW = vmath.vector4(1.0, 0.88, 0.56, 0.42)
	local HAZE = vmath.vector4(0.95, 0.98, 1.0, 0.30)
	local CLOUD = vmath.vector4(1, 1, 1, 0.92)

	local id, url
	id, url = arena("bg_gradient", 640, 360, -0.98, 1800, 950, SKY_BOTTOM)
	ref("gradient", id, url)
	id, url = arena("fx_glow", 1010, 560, -0.975, 280, 280, SUN_GLOW)
	ref("sun_glow", id, url)
	id, url = arena("circle", 1010, 560, -0.972, 92, 92, SUN)
	ref("sun", id, url)
	id, url = arena("fx_glow", 640, 260, -0.97, 1300, 360, HAZE)
	ref("haze", id, url)

	-- Soft distant clouds (Nano Banana)
	arena("fx_cloud", 230, 590, -0.966, 260, 120, CLOUD)
	arena("fx_cloud", 540, 520, -0.966, 210, 98, CLOUD)
	arena("fx_cloud", 860, 625, -0.966, 230, 106, CLOUD)
	arena("fx_cloud", 1120, 505, -0.966, 175, 82, CLOUD)

	-- Distant misty floating islands for depth (Nano Banana)
	for _, bg in ipairs({
		{ x = 44, y = 590, w = 180, h = 104, a = 0.65 },
		{ x = 485, y = 585, w = 160, h = 92, a = 0.58 },
		{ x = 835, y = 600, w = 140, h = 82, a = 0.54 },
		{ x = 1235, y = 575, w = 185, h = 106, a = 0.65 },
	}) do
		local bid, burl = arena("bg_island", bg.x, bg.y, -0.962, bg.w, bg.h, vmath.vector4(1, 1, 1, bg.a))
		table.insert(b.arena_refs.bg_islands, { id = bid, url = burl, a = bg.a })
	end

	-- Two main hand-inked Nano Banana floating islands under player & enemy castles
	for _, ix in ipairs({ 176, 1104 }) do
		local iid, iurl = arena("island_main", ix, 116, -0.955, 472, 382, WHITE)
		table.insert(b.arena_refs.islands, { id = iid, url = iurl })
	end

	-- Full-arena colour grade, drawn over the world but below the GUI.
	id, url = arena("white_pixel", 640, 360, -0.1, 1720, 1040, vmath.vector4(1, 1, 1, 0))
	ref("grade", id, url)
end

local ISLAND_BIOME_TINT = {
	meadow = vmath.vector4(1, 1, 1, 1),
	desert = vmath.vector4(1.0, 0.88, 0.72, 1),
	frost = vmath.vector4(0.78, 0.90, 1.0, 1),
	volcano = vmath.vector4(0.86, 0.56, 0.48, 1),
	sky = vmath.vector4(0.88, 0.95, 1.0, 1),
	night = vmath.vector4(0.52, 0.60, 0.82, 1),
}

function M.apply_biome(self, biome_id)
	local b = self.battle
	local p = biomes_db.get(biome_id)
	b.biome = p
	if not b.arena_refs then return end
	local function tint(key, color)
		local r = b.arena_refs[key]
		if r then go.set(r.url, "tint", color) end
	end
	msg.post("@render:", "set_clear_color", { color = p.sky_top })
	tint("gradient", p.sky_bottom)
	tint("sun_glow", vmath.vector4(p.sun.x, p.sun.y, p.sun.z, 0.45))
	tint("sun", p.sun)
	tint("haze", p.haze)
	tint("grade", p.grade or vmath.vector4(1, 1, 1, 0))
	local itint = ISLAND_BIOME_TINT[biome_id] or WHITE
	for _, isl in ipairs(b.arena_refs.islands or {}) do
		go.set(isl.url, "tint", itint)
	end
	for _, bg in ipairs(b.arena_refs.bg_islands or {}) do
		go.set(bg.url, "tint", vmath.vector4(itint.x, itint.y, itint.z, bg.a))
	end
end

-- Small per-biome ambient layer: petals, dust, snow, embers, cloud wisps, fireflies.
-- Twenty sprites at most, one controller update, deleted with the rest of b.ids.
local AMBIENT = {
	meadow = { anim = "fx_dot", n = 10, w = 3, h = 3, tint = { 1.0, 0.92, 0.55, 0.55 }, vx = 12, vy = -7, s = 1.0 },
	desert = { anim = "fx_dust", n = 12, w = 36, h = 18, tint = { 1.0, 0.82, 0.55, 0.16 }, vx = 34, vy = -3, s = 1.0 },
	frost = { anim = "fx_dot", n = 20, w = 3, h = 3, tint = { 0.92, 0.97, 1.0, 0.75 }, vx = 8, vy = -24, s = 1.0 },
	volcano = { anim = "fx_spark", n = 16, w = 3, h = 3, tint = { 1.0, 0.55, 0.18, 0.85 }, vx = 5, vy = 26, s = 1.0 },
	sky = { anim = "fx_cloud", n = 7, w = 90, h = 34, tint = { 1.0, 1.0, 1.0, 0.12 }, vx = 14, vy = 1, s = 1.0 },
	night = { anim = "fx_glow", n = 14, w = 5, h = 5, tint = { 1.0, 0.92, 0.55, 0.7 }, vx = 5, vy = 3, s = 1.0 },
}

function M.spawn_ambient(self, biome_id)
	local b = self.battle
	local cfg = AMBIENT[biome_id] or AMBIENT.meadow
	for i = 1, cfg.n do
		local s = 0.65 + math.random() * 0.8
		local x = -40 + math.random() * 1360
		local y = 80 + math.random() * 640
		local tint = vmath.vector4(cfg.tint[1], cfg.tint[2], cfg.tint[3], cfg.tint[4])
		local id, url = add_sprite(self, cfg.anim, x, y, -0.58, cfg.w * s, cfg.h * s, tint, math.random() * 360, false)
		local bw, bh = base_size(cfg.anim, cfg.w, cfg.h)
		table.insert(b.ambient, {
			id = id, url = url, x = x, y = y,
			vx = cfg.vx * (0.55 + math.random() * 0.9),
			vy = cfg.vy * (0.55 + math.random() * 0.9),
			sx = (cfg.w * s) / bw, sy = (cfg.h * s) / bh,
			phase = math.random() * 6.28,
			tint = tint,
			flicker = (biome_id == "volcano" or biome_id == "night"),
		})
	end
end

function M.update_ambient(self, dt)
	local b = self.battle
	for _, p in ipairs(b.ambient or {}) do
		p.phase = p.phase + dt
		p.x = p.x + (p.vx + math.sin(p.phase * 1.7) * 6) * dt
		p.y = p.y + p.vy * dt
		if p.x < -60 then p.x = 1340 elseif p.x > 1340 then p.x = -60 end
		if p.y < -60 then p.y = 780 elseif p.y > 780 then p.y = -60 end
		local k = 0.85 + 0.15 * math.sin(p.phase * 2.3)
		go.set_position(vmath.vector3(p.x, p.y, -0.58), p.id)
		go.set_scale(vmath.vector3(p.sx * k, p.sy * k, 1), p.id)
		if p.flicker then
			local a = p.tint.w * (0.7 + 0.3 * math.sin(p.phase * 5.1))
			go.set(p.url, "tint", vmath.vector4(p.tint.x, p.tint.y, p.tint.z, a))
		end
	end
end

-- ------------------------------------------------------------------ pools
function M.build_pools(self)
	local b = self.battle
	b.proj_slots = {}
	b.fx = {}
	b.dots = {}
	for i = 1, 36 do
		local id = factory.create("#sprite_factory", vmath.vector3(0, 0, Z.projectile))
		local url = url_of(id)
		sprite.play_flipbook(url, hash("proj_bomb"))
		go.set_scale(vmath.vector3(0.1, 0.1, 1), id)
		disable_go(id)
		b.proj_slots[i] = { id = id, url = url, active = false }
	end
	for i = 1, 180 do
		local id = factory.create("#sprite_factory", vmath.vector3(0, 0, Z.fx))
		local url = url_of(id)
		sprite.play_flipbook(url, hash("fx_smoke"))
		go.set_scale(vmath.vector3(0.1, 0.1, 1), id)
		disable_go(id)
		b.fx[i] = { id = id, url = url, active = false }
	end
	for i = 1, 20 do
		local id = factory.create("#sprite_factory", vmath.vector3(0, 0, Z.dots))
		local url = url_of(id)
		sprite.play_flipbook(url, hash("fx_dot"))
		go.set_scale(vmath.vector3(1, 1, 1), id)
		disable_go(id)
		b.dots[i] = { id = id, url = url, active = false }
	end
	-- aim rubber band + knob
	local lid = factory.create("#sprite_factory", vmath.vector3(0, 0, -0.42))
	local lurl = url_of(lid)
	sprite.play_flipbook(lurl, hash("white_pixel"))
	go.set_scale(vmath.vector3(0.01, 0.01, 1), lid)
	go.set(lurl, "tint", vmath.vector4(1, 1, 1, 0.65))
	disable_go(lid)
	b.aim_line = { id = lid, url = lurl, active = false }
	local kid = factory.create("#sprite_factory", vmath.vector3(0, 0, -0.41))
	local kurl = url_of(kid)
	sprite.play_flipbook(kurl, hash("circle"))
	go.set_scale(vmath.vector3(0.9, 0.9, 1), kid)
	go.set(kurl, "tint", vmath.vector4(1.0, 0.8, 0.25, 0.85))
	disable_go(kid)
	b.aim_knob = { id = kid, url = kurl, active = false }

	-- selection ring
	local id = factory.create("#sprite_factory", vmath.vector3(0, 0, Z.selection))
	local url = url_of(id)
	sprite.play_flipbook(url, hash("fx_ring"))
	go.set_scale(vmath.vector3(0.84, 0.84, 1), id)
	go.set(url, "tint", vmath.vector4(1.0, 0.8, 0.25, 0.65))
	disable_go(id)
	b.sel_ring = { id = id, url = url, active = false }
end

-- ------------------------------------------------------------------ battle start
local P_SPOTS = { { cc = 0, rr = 0 }, { cc = 2, rr = 0 }, { cc = 1, rr = 1 }, { cc = 0, rr = 2 } }
local E_SPOTS = { { cc = 2, rr = 0 }, { cc = 0, rr = 0 }, { cc = 1, rr = 1 }, { cc = 2, rr = 2 } }

local function roster(roles, spots)
	local out = {}
	for i, role in ipairs(roles) do
		local s = spots[i] or spots[#spots]
		out[i] = { role = role, cc = s.cc, rr = s.rr }
	end
	return out
end

-- Early campaign/endless battles get softer enemies: less HP, less damage and a
-- wider AI aim error. By level/wave 11 the values reach the full 1.0 baseline.
local function enemy_difficulty(level, endless, wave)
	local d = endless and (wave or 1) or ((level and level.id) or 1)
	return {
		hp = math.min(1.0, 0.60 + 0.04 * (d - 1)),
		damage = math.min(1.0, 0.55 + 0.045 * (d - 1)),
		ai_bonus = math.max(0, 5.0 - 0.5 * (d - 1)),
	}
end

function M.start_battle(self, level_index, endless)
	local b = self.battle
	b.endless_mode = endless and true or false
	local level
	if b.endless_mode then
		b.wave = math.max(1, math.floor(level_index or b.wave or 1))
		level = levels_db.endless(b.wave)
	else
		b.wave = 0
		level = levels_db.get(level_index or b.level_index or 1)
	end
	b.level = level
	b.level_index = b.endless_mode and b.wave or level.id
	b.wind = level.wind or 0
	b.hill = nil
	b.hazards = {}
	b.wind_fx = {}
	b.ambient = {}
	b.ad_pending = false
	b.ad_action = nil
	b.gameplay_started = false
	b.ever_played = false
	b.run = b.run or perks_db.new_run()

	for _, id in ipairs(b.ids) do
		go.delete(id)
	end
	b.ids = {}
	for _, p in ipairs(b.proj_slots) do
		p.active = false
		disable_go(p.id)
	end
	for _, f in ipairs(b.fx) do
		f.active = false
		disable_go(f.id)
	end
	for _, d in ipairs(b.dots) do
		d.active = false
		disable_go(d.id)
	end
	if b.sel_ring.active then
		b.sel_ring.active = false
		disable_go(b.sel_ring.id)
	end

	b.projectiles = {}
	b.pending = {}
	b.gates = {}
	b.falls = {}
	b.state = "intro"
	b.timer = 1.25
	b.turn = "player"
	b.active_side = "player"
	b.selected = 1
	b.selected_enemy = 1
	b.winner = nil
	b.player_turns = 0
	b.last_stars = 0
	b.last_gain = 0
	b.campaign_complete = false
	b.paused = false
	b.hitstop = 0
	b.aiming = false
	b.aim = nil
	b.time = 0
	b.resolve_timer = 0
	b.slowmo = 0
	camera.set_zoom(1.0)
	M.hide_aim_line(self)
	M.hide_preview(self)

	b.player = Castle.new({
		team = "player", x0 = constants.PLAYER_X0, tilt = constants.PLAYER_TILT,
		units = roster(level.player, P_SPOTS),
	})
	b.enemy = Castle.new({
		team = "enemy", x0 = constants.ENEMY_X0, tilt = constants.ENEMY_TILT,
		units = roster(level.enemy, E_SPOTS), steel = level.steel,
	})
	local diff = enemy_difficulty(level, b.endless_mode, b.wave)
	b.enemy_damage = 1
	b.ai_error = level.ai_error or 5.5
	if not b.hotseat_mode then
		b.enemy_damage = diff.damage
		b.ai_error = (level.ai_error or 5.5) + diff.ai_bonus
		for _, u in ipairs(b.enemy.units) do
			u.max_hp = math.max(30, math.floor(100 * diff.hp + 0.5))
			u.hp = u.max_hp
		end
	end
	M.build_castle(self, b.player)
	M.build_castle(self, b.enemy)
	for _, g in ipairs(level.gates or {}) do
		M.spawn_gate(self, g.type, g.x, g.y)
	end
	M.apply_biome(self, level.biome)
	M.spawn_ambient(self, level.biome)
	M.spawn_hazards(self, level)
	M.apply_run(self)
	if not b.endless_mode and not b.hotseat_mode then
		progress.set_current_level(level.id)
		progress.set_best_level(level.id)
	end

	M.select_unit(self, 1, true)
	M.update_hud(self)
	msg.post("/gui_hud#gui", "battle_restart")
	msg.post("/gui_hud#gui", "hud_gold", { gold = progress.gold() })
	if b.endless_mode then
		local text = i18n.t("wave") .. " " .. tostring(b.wave)
		if level.boss then text = text .. " · " .. i18n.t("boss") end
		M.banner(self, text)
	else
		M.banner(self, i18n.t("level") .. " " .. tostring(level.id))
	end
	audio.music("music_battle")
end

function M.apply_run(self)
	local b = self.battle
	local run = b.run
	if not run or b.hotseat_mode then return end
	local wall_hp = run.wall_hp * progress.wall_mult()
	local unit_hp = 100 + (run.unit_hp or 0) + progress.hp_bonus()
	for _, br in ipairs(b.player.bricks) do
		br.max_hp = br.max_hp * wall_hp
		br.hp = br.max_hp
	end
	for _, u in ipairs(b.player.units) do
		u.max_hp = unit_hp
		u.hp = unit_hp
		M.update_unit_hp_bar(u)
	end
end

function M.build_castle(self, castle)
	local b = self.battle
	local tilt_deg = math.deg(castle.tilt)
	local half_w = constants.CASTLE_COLS * constants.CELL_W * 0.5

	local function off(ox, oy)
		return Castle.world_pos(castle, ox, oy)
	end

	local function decor(anim, ox, oy, z, w, h, tint, rot)
		local x, y = off(ox, oy)
		return add_sprite(self, anim, x, y, z, w, h, tint, tilt_deg + (rot or 0))
	end

	-- dark back wall so breaches show an interior, not the sky
	local bx, by = off(0, (constants.CASTLE_ROWS * constants.CELL_H) * 0.5 + 20)
	decor("white_pixel", 0, (constants.CASTLE_ROWS * constants.CELL_H) * 0.5 + 20, Z.backwall,
		constants.CASTLE_COLS * constants.CELL_W - 2,
		constants.CASTLE_ROWS * constants.CELL_H + 34,
		(castle.team == "player") and vmath.vector4(0.10, 0.14, 0.26, 1) or vmath.vector4(0.26, 0.10, 0.10, 1), 0)

	-- bricks
	for _, brick in ipairs(castle.bricks) do
		local anim = Castle.brick_anim(brick.kind, wall.state(brick))
		local z = Z.brick + brick.row * 0.0002
		local id, url = add_sprite(self, anim, brick.wx, brick.wy, z,
			constants.CELL_W + 1, constants.CELL_H + 1, WHITE, tilt_deg)
		brick.id = id
		brick.url = url
		brick.z = z
	end

	-- room openings and balconies
	for rr = 0, 2 do
		for cc = 0, 2 do
			local room = castle.rooms[rr][cc]
			local ux, uy = room.ux, room.uy
			room.decor = room.decor or {}
			local oid = add_sprite(self, "room_open", ux, uy, Z.opening, 78, 44, WHITE, tilt_deg)
			room.decor.opening = oid
			local bxp, byp = off(room.open_center_c * constants.CELL_W - half_w,
				room.open_r0 * constants.CELL_H + 4)
			local bid = add_sprite(self, "balcony", bxp, byp, Z.balcony, 104, 12, WHITE, tilt_deg)
			room.decor.balcony = bid
			room.decor.balcony_y = byp
			room.decor.extra = {}
		end
	end

	-- beams, posts and door (tucked cleanly inside castle walls, New Reference)
	local timber_tint = (castle.team == "player") and vmath.vector4(0.68, 0.62, 0.58, 1) or WHITE
	for floor = 0, 3 do
		for i = -1, 1 do
			decor("beam_wood_0", i * 100, floor * constants.ROOM_CELLS * constants.CELL_H,
				Z.beam, 100, 11, timber_tint, 0)
		end
	end
	decor("post_wood", -52, 126, Z.door, 12, 252, timber_tint, 0)
	decor("post_wood", 52, 126, Z.door, 12, 252, timber_tint, 0)
	decor("door", 0, 36, Z.door, 54, 70, WHITE, 0)

	-- units (Nano Banana full-character sprites)
	for _, u in ipairs(castle.units) do
		local unit_anim = "unit_" .. ((u.team == "player") and "blue_" or "red_") .. u.role
		u.shadow_id, u.shadow_url = add_sprite(self, "fx_shadow", u.x, u.y - constants.UNIT_SIZE * 0.5, Z.unit_shadow, 60, 14, WHITE, tilt_deg)
		u.body_id, u.body_url = add_sprite(self, unit_anim, u.x, u.y + 4, Z.unit_body, 66, 66, WHITE, tilt_deg)
		u.gear_id, u.gear_url = nil, nil
		u.eyes_id, u.eyes_url = nil, nil
		if u.team == "enemy" then
			sprite.set_hflip(u.body_url, true)
		end
		u.hp_bg_id, u.hp_bg_url = add_sprite(self, "ui_bar_bg", u.x, u.y + 34, Z.unit_hp, 44, 6, vmath.vector4(0.08, 0.10, 0.16, 0.88), 0)
		u.hp_fill_id, u.hp_fill_url = add_sprite(self, "ui_bar_fill", u.x, u.y + 34, Z.unit_hp + 0.001, 40, 4, WHITE, 0)
		u.flash = 0
		u.eyes_timer = 0
		u.burn_turns = 0
		u.burn_dmg = 0
		u.displaced = false
		M.update_unit_hp_bar(u)
	end
end

function M.spawn_gate(self, gate_type, x, y)
	local b = self.battle
	local ring_id, ring_url = add_sprite(self, "gate_" .. gate_type, x, y, Z.gate, 104, 160, WHITE)
	local balloon_id, balloon_url = add_sprite(self, "balloon_" .. gate_type, x, y, Z.balloon, 72, 72, WHITE)
	local gate = {
		id = gate_type .. "_" .. tostring(#b.gates + 1),
		type = gate_type,
		x = x,
		y = y,
		base_y = y,
		phase = math.random() * 6.28,
		amp = 16,
		speed = 1.2,
		r = 58,
		ring_id = ring_id,
		ring_url = ring_url,
		balloon_id = balloon_id,
		balloon_url = balloon_url,
	}
	table.insert(b.gates, gate)
	return gate
end

-- ------------------------------------------------------------------ hazards
function M.spawn_hazards(self, level)
	local b = self.battle
	if level.hazard == "hill" then
		local tint = (b.biome and b.biome.hills_near) or vmath.vector4(0.42, 0.66, 0.34, 1)
		add_sprite(self, "island_main", 640, 130, -0.588, 340, 220, WHITE, 0)
		local id = add_sprite(self, "hazard_hill", 640, 200, -0.585, 340, 120, tint, 0)
		b.hill = { x = 640, top = 218, half = 175, id = id }
	elseif level.hazard == "barrels" then
		for i, dx in ipairs({ -170, 150 }) do
			local x = b.enemy.ax + dx
			local y = (i == 1) and 520 or 545
			local id = add_sprite(self, "barrel_0", x, y, -0.545, 34, 42, WHITE, 0)
			local rope = add_sprite(self, "white_pixel", x, (y + 700) * 0.5, -0.546,
				4, 700 - y, vmath.vector4(0.25, 0.18, 0.12, 0.9), 0)
			table.insert(b.hazards, {
				kind = "barrel", x = x, y = y, r = 26, alive = true, id = id, rope_id = rope,
			})
		end
	end
	if (level.wind or 0) ~= 0 then
		local tint = (b.biome and b.biome.hills_near) or WHITE
		for i = 1, 4 do
			local x = 180 + i * 230
			local y = 260 + (i % 3) * 80
			local id = add_sprite(self, "grass_tuft", x, y, -0.575, 26, 16, tint, 0)
			table.insert(b.wind_fx, { id = id, x = x, y = y })
		end
	end
end

function M.barrel_explode(self, hz)
	if not hz.alive then return end
	hz.alive = false
	disable_go(hz.id)
	if hz.rope_id then disable_go(hz.rope_id) end
	audio.play_explosion(90)
	camera.shake(20, 0.4)
	self.battle.hitstop = math.max(self.battle.hitstop, 0.06)
	M.spawn_fx(self, "fx_burst", hz.x, hz.y, Z.fx, 150, 150, WHITE, 0, 0, 0, 0.36, 0, 1.7, 0)
	M.spawn_fx(self, "fx_ring", hz.x, hz.y, Z.fx + 0.001, 140, 140,
		vmath.vector4(1, 0.9, 0.7, 0.8), 0, 0, 0, 0.35, 0, 2.6, 0)
	M.spawn_fx(self, "barrel_0", hz.x, hz.y, Z.fx + 0.002, 34, 42, WHITE,
		(math.random() - 0.5) * 140, 120, 1.0, 1.8, 300, 1, 0.2, true)
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		local destroyed = wall.blast(castle, hz.x, hz.y, 90, 85, false)
		for _, br in ipairs(destroyed) do M.destroy_brick(self, br) end
		for _, br in ipairs(castle.bricks) do
			if br.alive then M.update_brick_visual(br) end
		end
		for _, u in ipairs(castle.units) do
			if u.alive then
				local dx, dy = u.x - hz.x, u.y - hz.y
				if dx * dx + dy * dy < 120 * 120 then
					M.damage_unit(self, u, 50, u.x, u.y, hz.x, hz.y)
				end
			end
		end
	end
	M.apply_hit_flash(self, hz.x, hz.y, 90)
	M.apply_structural_falls(self)
	msg.post("/gui_hud#gui", "show_word", { x = hz.x, y = hz.y + 30, word = i18n.t("comic_boom") })
	M.update_hud(self)
end

-- ------------------------------------------------------------------ HUD glue
function M.banner(self, text)
	msg.post("/gui_hud#gui", "show_banner", { text = text })
end

local function castle_pct(castle)
	local total, alive = 0, 0
	for _, br in ipairs(castle.bricks) do
		total = total + 1
		if br.alive then alive = alive + 1 end
	end
	if total == 0 then return 0 end
	return alive / total * 100
end

function M.update_hud(self)
	local b = self.battle
	local side = b.active_side or "player"
	local list = (side == "enemy") and b.enemy.units or b.player.units
	local selected = (side == "enemy") and b.selected_enemy or b.selected
	local rows = {}
	for _, u in ipairs(list) do
		table.insert(rows, {
			role = u.role,
			label = i18n.t("unit_" .. tostring(u.role)),
			alive = u.alive,
			hp = u.hp,
			max_hp = u.max_hp,
			cooldown = u.cooldown,
			selected = (list[selected] == u),
		})
	end
	local level_id = b.level and b.level.id or 1
	if b.endless_mode then
		level_id = 0
	end
	msg.post("/gui_hud#gui", "hud_state", {
		turn = b.turn,
		side = side,
		hotseat = b.hotseat_mode and true or false,
		endless = b.endless_mode and true or false,
		wave = b.wave or 0,
		wind = b.wind or 0,
		selected = selected,
		units = rows,
		state = b.state,
		level_id = level_id,
		player_pct = castle_pct(b.player),
		enemy_pct = castle_pct(b.enemy),
	})
end

function M.show_damage(self, x, y, amount)
	msg.post("/gui_hud#gui", "show_damage", { x = x, y = y, amount = amount })
end

-- ------------------------------------------------------------------ units
function M.active_units(self)
	local b = self.battle
	return (b.active_side == "enemy") and b.enemy.units or b.player.units
end

function M.current_unit(self)
	local b = self.battle
	local list = M.active_units(self)
	local idx = (b.active_side == "enemy") and b.selected_enemy or b.selected
	return list[idx]
end

function M.select_unit(self, index, silent)
	local b = self.battle
	local side = b.active_side or "player"
	local list = (side == "enemy") and b.enemy.units or b.player.units
	local u = list[index]
	if not u or not u.alive or u.cooldown > 0 then
		if silent then
			for i, cand in ipairs(list) do
				if cand.alive and cand.cooldown == 0 then
					return M.select_unit(self, i)
				end
			end
		end
		return false
	end
	if side == "enemy" then b.selected_enemy = index else b.selected = index end
	local ring = b.sel_ring
	ring.active = true
	enable_go(ring.id)
	go.set_position(vmath.vector3(u.x, u.y, Z.selection), ring.id)
	ring.x, ring.y = u.x, u.y
	M.update_hud(self)
	return true
end

function M.update_unit_hp_bar(u)
	if not u or not u.hp_bg_id or not u.hp_fill_id then return end
	if not u.alive or u.flying or u.returning then
		disable_go(u.hp_bg_id)
		disable_go(u.hp_fill_id)
		return
	end
	enable_go(u.hp_bg_id)
	enable_go(u.hp_fill_id)
	local max_hp = math.max(1, u.max_hp or 100)
	local ratio = math.max(0, math.min(1, (u.hp or 0) / max_hp))
	local full_w = 40
	local bw, bh = base_size("ui_bar_fill", 16, 16)
	local w = math.max(1, full_w * ratio)
	go.set_scale(vmath.vector3(w / bw, 4 / bh, 1), u.hp_fill_id)
	go.set_position(vmath.vector3(u.x - (full_w - w) * 0.5, u.y + 34, Z.unit_hp + 0.001), u.hp_fill_id)
	go.set_position(vmath.vector3(u.x, u.y + 34, Z.unit_hp), u.hp_bg_id)
	local color
	if ratio > 0.5 then
		color = (u.team == "player") and vmath.vector4(0.25, 0.85, 0.45, 1) or vmath.vector4(0.96, 0.32, 0.25, 1)
	elseif ratio > 0.25 then
		color = vmath.vector4(0.98, 0.76, 0.22, 1)
	else
		color = vmath.vector4(1.0, 0.22, 0.20, 1)
	end
	go.set(u.hp_fill_url, "tint", color)
end

function M.heal_unit(self, unit, amount)
	if not unit or not unit.alive then return end
	amount = math.max(1, math.floor(amount))
	local before = unit.hp
	unit.hp = math.min(unit.max_hp or 100, unit.hp + amount)
	local healed = unit.hp - before
	if healed > 0 then
		M.update_unit_hp_bar(unit)
		M.spawn_fx(self, "fx_glow", unit.x, unit.y, Z.fx, 68, 68, vmath.vector4(0.35, 1.0, 0.55, 0.65), 0, 16, -0.05, 0.5, 0, 1.4, 0)
		msg.post("/gui_hud#gui", "show_damage", { x = unit.x, y = unit.y + 34, amount = "+" .. tostring(healed), heal = true })
		M.update_hud(self)
	end
end

function M.engineer_repair(self, unit)
	local b = self.battle
	local castle = (unit.team == "enemy") and b.enemy or b.player
	local lowest, lowest_ratio = nil, 1
	for _, ally in ipairs(castle.units) do
		if ally.alive and ally.hp < ally.max_hp then
			local r = ally.hp / math.max(1, ally.max_hp)
			if r < lowest_ratio then
				lowest, lowest_ratio = ally, r
			end
		end
	end
	if lowest then
		M.heal_unit(self, lowest, constants.ENGINEER_HEAL)
	end
	local damaged = {}
	for _, br in ipairs(castle.bricks) do
		if br.alive and br.hp < br.max_hp then
			table.insert(damaged, br)
		end
	end
	table.sort(damaged, function(a, c) return (a.hp / a.max_hp) < (c.hp / c.max_hp) end)
	local repaired = 0
	for i = 1, math.min(constants.ENGINEER_REPAIR_COUNT, #damaged) do
		local br = damaged[i]
		br.hp = math.min(br.max_hp, br.hp + br.max_hp * constants.ENGINEER_REPAIR_PCT)
		M.update_brick_visual(br)
		M.spawn_fx(self, "fx_star", br.wx, br.wy, Z.fx, 20, 20, vmath.vector4(0.45, 1.0, 0.55, 0.9), 0, 15, 0, 0.4, 0, 1.2, 0)
		repaired = repaired + 1
	end
	if lowest or repaired > 0 then
		audio.play("heal", { vary = 0.1, gain = 0.7 })
	end
end

function M.set_unit_pose(unit, y)
	go.set_position(vmath.vector3(unit.x, y + 4, Z.unit_body), unit.body_id)
	if unit.gear_id then go.set_position(vmath.vector3(unit.x, y, Z.unit_gear), unit.gear_id) end
	if unit.eyes_id then go.set_position(vmath.vector3(unit.x, y + 3, Z.unit_eyes), unit.eyes_id) end
	go.set_position(vmath.vector3(unit.x, y - constants.UNIT_SIZE * 0.5, Z.unit_shadow), unit.shadow_id)
	M.update_unit_hp_bar(unit)
end

function M.damage_unit(self, unit, amount, x, y, bx, by, ignore_armor)
	if not unit.alive then return end
	if unit.role == "tank" and not ignore_armor then
		amount = amount * constants.TANK_ARMOR
	end
	amount = math.max(1, math.floor(amount))
	unit.hp = math.max(0, unit.hp - amount)
	M.show_damage(self, x or unit.x, (y or unit.y) + 30, amount)
	audio.play("hurt", { vary = 0.12, gain = 0.8 })
	unit.flash = 0.12
	go.set(unit.body_url, "tint", vmath.vector4(1.8, 1.35, 1.35, 1))
	unit.eyes_timer = 0.35
	if unit.eyes_url then sprite.play_flipbook(unit.eyes_url, hash("eyes_scared")) end
	M.update_unit_hp_bar(unit)
	if unit.hp <= 0 then
		M.kill_unit(self, unit)
		if Castle.all_units_dead(self.battle.enemy) or Castle.all_units_dead(self.battle.player) then
			self.battle.slowmo = 0.65
		end
	else
		M.update_hud(self)
		if bx and by and amount > 8 then
			M.knock_unit(self, unit, bx, by, amount)
		end
	end
end

function M.knock_unit(self, unit, bx, by, amount)
	if unit.flying or unit.returning or not unit.alive then return end
	-- A knockback takes over the pose from any room-fall tween in progress.
	for _, f in ipairs(self.battle.falls) do
		if f.unit and f.unit.unit == unit then f.unit = nil end
	end
	local dx, dy = unit.x - bx, unit.y - by
	local d = math.sqrt(dx * dx + dy * dy) + 0.01
	local power = math.min(560, 180 + amount * 4)
	unit.flying = true
	unit.displaced = true
	unit.fvx = (dx / d) * power * 0.75
	unit.fvy = math.abs(dy / d) * power * 0.45 + 220
	unit.fspin = ((dx >= 0) and 1 or -1) * (220 + math.random() * 180)
	unit.frot = 0
	disable_go(unit.shadow_id)
	M.update_unit_hp_bar(unit)
	M.spawn_fx(self, "fx_dust", unit.x, unit.y, Z.fx, 46, 32,
		vmath.vector4(1, 1, 1, 0.55), 0, 30, -0.1, 0.55, 0, 2, 0.3)
	audio.play("whoosh", { vary = 0.15, gain = 0.6 })
end

function M.kill_unit(self, unit)
	if not unit.alive then return end
	unit.alive = false
	unit.cooldown = 0
	unit.burn_turns = 0
	-- A unit that dies mid-knockback settles in its room instead of freezing in
	-- mid-air (or in the landing spot outside the keep).
	if unit.flying or unit.returning then
		unit.flying = false
		unit.returning = false
		unit.displaced = false
		unit.fvx, unit.fvy, unit.fspin, unit.frot = 0, 0, 0, 0
		local room = unit.room
		if room then
			unit.x, unit.y = room.ux, room.uy
			room.unit.y = unit.y
			M.place_unit_at(unit, unit.y)
		end
	end
	if unit.eyes_url then sprite.play_flipbook(unit.eyes_url, hash("eyes_dead")) end
	go.set(unit.body_url, "tint", DEAD_TINT)
	go.set_rotation(vmath.quat_rotation_z(math.rad((unit.team == "player") and 22 or -22)), unit.body_id)
	if unit.gear_url then go.set(unit.gear_url, "tint", DEAD_TINT) end
	disable_go(unit.shadow_id)
	M.update_unit_hp_bar(unit)
	M.poof(self, unit.x, unit.y + 10, 60)
	audio.play("hurt", { gain = 0.9, speed = 0.8 })
	local b = self.battle
	local is_selected = (b.active_side == "enemy") and (b.enemy.units[b.selected_enemy] == unit)
		or (b.active_side ~= "enemy" and b.player.units[b.selected] == unit)
	if is_selected then
		M.select_unit(self, 1, true)
	end
	M.update_hud(self)
end

function M.poof(self, x, y, size)
	M.spawn_fx(self, "fx_smoke", x, y, Z.fx, size, size, vmath.vector4(1, 1, 1, 0.7), 0, 30, -0.2, 0.7, 0, 2.0, 0.1)
end

-- ------------------------------------------------------------------ gates
function M.update_gates(self, dt)
	for _, g in ipairs(self.battle.gates) do
		g.phase = g.phase + dt * g.speed
		g.y = g.base_y + math.sin(g.phase) * g.amp
		go.set_position(vmath.vector3(g.x, g.y, Z.gate), g.ring_id)
		go.set_position(vmath.vector3(g.x, g.y, Z.balloon), g.balloon_id)
	end
end

function M.apply_gate(self, p, g)
	p.gate_hit[g.id] = true
	if g.type == "x2" or g.type == "x3" then
		local x2x3 = p.team == "player" and self.battle.run and self.battle.run.x2x3
		local n = (g.type == "x3" or (g.type == "x2" and x2x3)) and 3 or 2
		local base = math.atan2(p.vy, p.vx)
		local speed = ballistics.speed(p.vx, p.vy)
		local spread = math.rad(5)
		for i = 1, n - 1 do
			local angle = base + (i - (n - 1) * 0.5) * spread
			M.spawn_projectile(self, {
				x = g.x, y = g.y,
				vx = math.cos(angle) * speed, vy = math.sin(angle) * speed,
				gravity = p.gravity, blast = p.blast, wall = p.wall, unit = p.unit_damage,
				pierce = p.pierce, anim = p.anim, team = p.team, owner = p.owner,
				gate_hit = p.gate_hit, radius = p.radius, heavy = p.heavy, scale = p.scale,
				fire = p.fire,
			})
		end
	elseif g.type == "fire" then
		p.fire = true
		go.set(p.slot.url, "tint", vmath.vector4(1, 0.55, 0.2, 1))
	elseif g.type == "giant" then
		p.radius = p.radius * 1.6
		p.scale = p.scale * 1.6
		p.blast = p.blast * 1.6
		p.wall = p.wall * 1.6
		p.unit_damage = p.unit_damage * 1.2
		go.set_scale(vmath.vector3(p.scale * 0.5, p.scale * 0.5, 1), p.slot.id)
	elseif g.type == "pierce" then
		p.pierce = p.pierce + 1
	elseif g.type == "speed" then
		p.vx = p.vx * 1.4
		p.vy = p.vy * 1.4
	end
	M.spawn_fx(self, "fx_star", g.x, g.y, Z.fx, 34, 34, WHITE, 0, 0, 0, 0.35, 0, 1, 0)
	audio.play("pop", { speed = 1.4, vary = 0.1 })
end

-- ------------------------------------------------------------------ projectiles
function M.spawn_projectile(self, opts)
	local b = self.battle
	local slot = nil
	for _, s in ipairs(b.proj_slots) do
		if not s.active then slot = s break end
	end
	if not slot then return nil end
	slot.active = true
	enable_go(slot.id)
	local anim = opts.anim or "proj_bomb"
	set_anim(self, slot, anim, nil, nil, WHITE)
	local p_scale = opts.scale or constants.PROJECTILE_SCALE
	if opts.crit then
		p_scale = p_scale * 1.15
		go.set(slot.url, "tint", vmath.vector4(1.25, 1.0, 0.55, 1))
	elseif opts.fire then
		go.set(slot.url, "tint", vmath.vector4(1, 0.55, 0.2, 1))
	end
	go.set_scale(vmath.vector3(p_scale * 0.5, p_scale * 0.5, 1), slot.id)
	go.set_position(vmath.vector3(opts.x, opts.y, Z.projectile), slot.id)
	local gate_hit = {}
	if opts.gate_hit then
		for k, v in pairs(opts.gate_hit) do gate_hit[k] = v end
	end
	local p = {
		slot = slot,
		x = opts.x, y = opts.y,
		vx = opts.vx, vy = opts.vy,
		gravity = opts.gravity,
		blast = opts.blast,
		wall = opts.wall,
		unit_damage = opts.unit,
		pierce = opts.pierce or 0,
		radius = opts.radius or constants.PROJECTILE_RADIUS,
		scale = p_scale,
		anim = anim,
		team = opts.team,
		owner = opts.owner,
		gate_hit = gate_hit,
		ignore = {},
		age = 0,
		spin = (anim == "proj_bomb" or anim == "proj_barrel") and 6 or 0,
		rot = 0,
		heavy = opts.heavy,
		fire = opts.fire,
		trail = 0,
		self_time = 0.45,
	}
	table.insert(b.projectiles, p)
	return p
end

function M.fire_projectiles(self, unit, vx, vy)
	local b = self.battle
	local is_player = unit.team == "player"
	local run = is_player and (b.run or perks_db.new_run()) or perks_db.new_run()
	local role = units_db.get(unit.role)
	local count = (role.count or 1) + (run.extra or 0)
	local base = math.atan2(vy, vx)
	local speed = ballistics.speed(vx, vy)
	local spread = math.rad(role.spread or 0)
	local crit = math.random() < (run.crit or 0)
	local meta_dmg = (is_player and not b.hotseat_mode) and progress.damage_mult() or 1
	local blast = role.blast * (run.radius or 1) * (crit and 1.25 or 1)
	local wall_dmg = role.wall * (run.wall or 1) * meta_dmg * (crit and 1.8 or 1)
	local unit_dmg = role.unit * (run.unit or 1) * meta_dmg * (crit and 1.8 or 1)
	-- Early enemy squads hit softer (see enemy_difficulty in start_battle).
	local enemy_mult = (not is_player) and (b.enemy_damage or 1) or 1
	blast = blast * enemy_mult
	wall_dmg = wall_dmg * enemy_mult
	unit_dmg = unit_dmg * enemy_mult
	local pierce = (role.pierce or 0) + (run.pierce or 0)
	local radius = constants.PROJECTILE_RADIUS
	for i = 1, count do
		local angle = base
		if count > 1 then
			angle = base + (i - (count + 1) * 0.5) * spread
		end
		M.spawn_projectile(self, {
			x = unit.x, y = unit.y + 6,
			vx = math.cos(angle) * speed,
			vy = math.sin(angle) * speed,
			gravity = constants.GRAVITY * (role.gravity or 1),
			blast = blast,
			wall = wall_dmg,
			unit = unit_dmg,
			pierce = pierce,
			anim = role.proj,
			team = unit.team,
			owner = unit,
			heavy = role.heavy,
			fire = role.fire,
			radius = radius,
			crit = crit,
		})
	end
	if unit.role == "engineer" then
		M.engineer_repair(self, unit)
	end
	audio.play("whoosh", { vary = 0.08 })
end

function M.brick_at(self, x, y, r, ignore, skip_castle)
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		if castle ~= skip_castle then
		for _, brick in ipairs(castle.bricks) do
			if brick.alive and not ignore[brick] then
				if math.abs(x - brick.wx) <= brick.half_w + r
					and math.abs(y - brick.wy) <= brick.half_h + r then
					return brick, castle
				end
			end
		end
		end
	end
	return nil
end

function M.unit_at(self, x, y, r, team)
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		for _, u in ipairs(castle.units) do
			if u.alive and u.team ~= team then
				local dx, dy = x - u.x, y - (u.y + 2)
				if dx * dx + dy * dy <= (constants.UNIT_HIT_R + r) * (constants.UNIT_HIT_R + r) then
					return u
				end
			end
		end
	end
	return nil
end

function M.update_projectiles(self, dt)
	local b = self.battle
	local steps = 4
	local sub = dt / steps
	for i = #b.projectiles, 1, -1 do
		local p = b.projectiles[i]
		local exploded = false
		if p.slot.active then
			for _ = 1, steps do
				if b.wind and b.wind ~= 0 then p.vx = p.vx + b.wind * sub end
				ballistics.integrate(p, sub)
				-- gates
				for _, g in ipairs(b.gates) do
					if not p.gate_hit[g.id] then
						local dx, dy = p.x - g.x, p.y - g.y
						if dx * dx + dy * dy < g.r * g.r then
							M.apply_gate(self, p, g)
						end
					end
				end
				-- central hill
				if b.hill and p.y <= b.hill.top and math.abs(p.x - b.hill.x) < b.hill.half then
					M.detonate(self, p, p.x, b.hill.top, nil)
					exploded = true
					break
				end
				-- hanging explosive barrels
				for _, hz in ipairs(b.hazards or {}) do
					if hz.kind == "barrel" and hz.alive then
						local hx, hy = p.x - hz.x, p.y - hz.y
						if hx * hx + hy * hy < (hz.r + p.radius) * (hz.r + p.radius) then
							M.barrel_explode(self, hz)
							p.slot.active = false
							disable_go(p.slot.id)
							exploded = true
							break
						end
					end
				end
				if exploded then break end
				-- bricks (the shot passes through its own castle while leaving the keep)
				local skip = nil
				if p.self_time > 0 then
					skip = (p.team == "player") and b.player or b.enemy
				end
				local brick = M.brick_at(self, p.x, p.y, p.radius, p.ignore, skip)
				if brick then
					if p.pierce > 0 then
						p.pierce = p.pierce - 1
						p.ignore[brick] = true
					else
						M.detonate(self, p, p.x, p.y, brick)
						exploded = true
						break
					end
				end
				-- units
				local u = M.unit_at(self, p.x, p.y, p.radius, p.team)
				if u then
					M.detonate(self, p, p.x, p.y, nil, u)
					exploded = true
					break
				end
				-- floating island ground
				local surf = island_surface_y(b, p.x)
				if surf and p.y <= surf + p.radius then
					M.detonate(self, p, p.x, surf, nil)
					exploded = true
					break
				end
				-- bounds (miss falls into sky abyss)
				if p.x < -80 or p.x > 1360 or p.y < -80 or p.y > 900 then
					p.slot.active = false
					disable_go(p.slot.id)
					break
				end
			end
		end
		if p.self_time and p.self_time > 0 then p.self_time = math.max(0, p.self_time - dt) end
		if exploded then
			table.remove(b.projectiles, i)
		elseif not p.slot.active then
			table.remove(b.projectiles, i)
		else
			p.age = p.age + dt
			p.rot = p.rot + p.spin * dt * 60
			go.set_position(vmath.vector3(p.x, p.y, Z.projectile), p.slot.id)
			local angle = (p.spin ~= 0) and math.rad(p.rot) or math.atan2(p.vy, p.vx)
			go.set_rotation(vmath.quat_rotation_z(angle), p.slot.id)
			-- trail
			if p.heavy or p.fire then
				p.trail = p.trail + dt
				if p.trail > 0.045 then
					p.trail = 0
					local spd = math.max(1, math.sqrt(p.vx * p.vx + p.vy * p.vy))
					local tx, ty = p.x - (p.vx / spd) * 14, p.y - (p.vy / spd) * 14
					M.spawn_fx(self, "fx_smoke", tx, ty, Z.fx, 20, 20,
						vmath.vector4(1, 1, 1, 0.55), -p.vx * 0.04, 10, -0.08, 0.45, 0, 1.8, 0)
					M.spawn_fx(self, "fx_spark", tx, ty, Z.fx + 0.001, 11, 11,
						vmath.vector4(1, 0.65, 0.2, 0.9), -p.vx * 0.06 + (math.random() - 0.5) * 40, -p.vy * 0.06 + (math.random() - 0.5) * 40,
						0.15, 0.25, 0, 0.8, 0)
				end
			end
		end
	end
end

function M.detonate(self, p, x, y, brick, unit)
	p.slot.active = false
	disable_go(p.slot.id)
	audio.play_explosion(p.blast)
	camera.shake(math.min(22, p.blast * 0.32), 0.4)
	camera.punch_zoom(0.035)
	self.battle.hitstop = math.max(self.battle.hitstop, 0.07)
	M.spawn_fx(self, "fx_burst", x, y, Z.fx, p.blast * 1.9, p.blast * 1.9,
		p.fire and vmath.vector4(1, 0.55, 0.2, 1) or WHITE, 0, 0, 0, 0.34, 0, 1.7, 0)
	M.spawn_fx(self, "fx_ring", x, y, Z.fx + 0.001, p.blast * 1.5, p.blast * 1.5,
		p.fire and vmath.vector4(1, 0.45, 0.15, 0.9) or vmath.vector4(1, 0.9, 0.7, 0.85), 0, 0, 0, 0.32, 0, 2.4, 0)
	M.spawn_fx(self, "fx_ring", x, y, Z.fx + 0.002, p.blast * 2.2, p.blast * 2.2, vmath.vector4(1, 1, 1, 0.55), 0, 0, 0, 0.45, 0, 3.8, 0)
	M.spawn_fx(self, "fx_glow", x, y, Z.fx + 0.003, p.blast * 2.6, p.blast * 2.6,
		p.fire and vmath.vector4(1, 0.5, 0.15, 0.7) or vmath.vector4(1, 0.95, 0.75, 0.55), 0, 0, 0, 0.24, 0, 2.2, 0)
	for i = 1, 5 do
		M.spawn_fx(self, "fx_smoke", x + (math.random() - 0.5) * 46, y + (math.random() - 0.5) * 34,
			Z.fx, 40 + math.random() * 30, 40 + math.random() * 30,
			vmath.vector4(1, 1, 1, 0.65), (math.random() - 0.5) * 70, 24 + math.random() * 45,
			-0.15, 0.8 + math.random() * 0.4, 0, 2.2, 0)
	end
	if y < 280 then
		M.spawn_fx(self, "fx_dust", x, constants.GROUND_Y + 8, Z.fx, 120, 46,
			vmath.vector4(1, 1, 1, 0.6), 0, 40, -0.1, 0.9, 0, 2.4, 0.4)
	end
	local spark_count = p.fire and 10 or 6
	local spark_tint = p.fire and vmath.vector4(1, 0.5, 0.15, 1) or WHITE
	for i = 1, spark_count do
		M.spawn_fx(self, "fx_spark", x, y, Z.fx, 12 + math.random() * 8, 12 + math.random() * 8, spark_tint,
			(math.random() - 0.5) * 420, (math.random() - 0.5) * 380, 0.9, 0.4, 0, 1, 0)
	end

	-- brick damage on both castles (self-damage included)
	local wood_mult = p.fire and constants.FIRE_WOOD_MULT or 1
	local destroyed = {}
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		local list = wall.blast(castle, x, y, p.blast, p.wall, p.pierce > 0, wood_mult)
		for _, b in ipairs(list) do table.insert(destroyed, b) end
	end
	for _, b in ipairs(destroyed) do
		M.destroy_brick(self, b)
	end
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		for _, b in ipairs(castle.bricks) do
			if b.alive then M.update_brick_visual(b) end
		end
	end
	-- shockwave: cracked and close bricks are blown off the wall
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		local blown = 0
		for _, br in ipairs(castle.bricks) do
			if br.alive and blown < 8 then
				local dx, dy = br.wx - x, br.wy - y
				local dist = math.sqrt(dx * dx + dy * dy)
				local reach = p.blast * 0.95
				if dist < reach then
					local ratio = br.hp / br.max_hp
					if ratio < 0.6 or dist < p.blast * 0.5 then
						local d = dist + 0.01
						local speed = 180 + (1 - dist / reach) * 240
						M.drop_brick(self, br, (dx / d) * speed, math.abs(dy / d) * speed * 0.6 + 90)
						blown = blown + 1
					end
				end
			end
		end
	end
	M.apply_hit_flash(self, x, y, p.blast)
	M.apply_structural_falls(self)
	if p.blast >= 48 then
		msg.post("/gui_hud#gui", "show_word", { x = x, y = y + 42, word = i18n.t("comic_boom") })
	end

	-- unit damage
	if unit then
		M.damage_unit(self, unit, p.unit_damage, x, y, x, y)
		if p.fire and unit.alive then
			unit.burn_turns = constants.BURN_TURNS
			unit.burn_dmg = constants.BURN_DAMAGE
		end
	end
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		for _, u in ipairs(castle.units) do
			if u.alive and u ~= unit then
				local dx, dy = u.x - x, (u.y + 2) - y
				local dist = math.sqrt(dx * dx + dy * dy)
				local reach = p.blast + constants.UNIT_HIT_R
				if dist < reach then
					local dmg = p.unit_damage * wall.falloff(dist, reach)
					if dmg > 2 then
						M.damage_unit(self, u, dmg, u.x, u.y, x, y)
						if p.fire and u.alive then
							u.burn_turns = constants.BURN_TURNS
							u.burn_dmg = constants.BURN_DAMAGE
						end
					end
				end
			end
		end
	end
	M.update_hud(self)
end

function M.destroy_brick(self, brick)
	if not brick.alive then return end
	brick.alive = false
	if brick.id then
		disable_go(brick.id)
	end
	-- the brick itself flies off as a big chunk
	local chunk_anim = Castle.brick_anim(brick.kind, 1)
	M.spawn_fx(self, chunk_anim, brick.wx, brick.wy, Z.fx + 0.002,
		constants.CELL_W + 1, constants.CELL_H + 1, WHITE,
		(math.random() - 0.5) * 180, 40 + math.random() * 90,
		1.0, 1.8, (math.random() - 0.5) * 320, 1, 0.2, true)
	local shard = "fx_shard_" .. (brick.kind or "stone")
	for i = 1, 2 do
		local size = 11 + math.random() * 7
		M.spawn_fx(self, shard,
			brick.wx + (math.random() - 0.5) * 16,
			brick.wy + (math.random() - 0.5) * 12,
			Z.fx + 0.001,
			size, size, WHITE,
			(math.random() - 0.5) * 220,
			50 + math.random() * 120,
			1.0, 0.9 + math.random() * 0.6,
			(math.random() - 0.5) * 900, 1, 0.6, true)
	end
	M.spawn_fx(self, "fx_smoke", brick.wx, brick.wy, Z.fx, 30, 28,
		vmath.vector4(1, 1, 1, 0.6), 0, 34, -0.05, 0.65, 0, 2.2, 0.2)
end

-- A brick that lost its path to the foundation falls as a physical chunk.
function M.drop_brick(self, brick, vx, vy)
	if not brick.alive then return end
	brick.alive = false
	if brick.id then disable_go(brick.id) end
	local anim = Castle.brick_anim(brick.kind, wall.state(brick))
	M.spawn_fx(self, anim, brick.wx, brick.wy, Z.fx + 0.002,
		constants.CELL_W + 1, constants.CELL_H + 1, WHITE,
		vx or (math.random() - 0.5) * 140,
		vy or (20 + math.random() * 70),
		1.0, 2.4,
		(math.random() - 0.5) * 260,
		1, 0.1, true)
end

function M.cleanup_empty_rooms(self)
	local b = self.battle
	for _, castle in ipairs({ b.player, b.enemy }) do
		for rr = 0, 2 do
			for cc = 0, 2 do
				local room = castle.rooms[rr] and castle.rooms[rr][cc]
				if room and room.decor and not room.decor.cleared and Castle.alive_count(room) == 0 then
					room.decor.cleared = true
					if room.decor.opening then disable_go(room.decor.opening) end
					if room.decor.balcony then disable_go(room.decor.balcony) end
					for _, ex in ipairs(room.decor.extra or {}) do
						disable_go(ex.id)
					end
				end
			end
		end
	end
end

function M.apply_structural_falls(self)
	if STATIC_CASTLES then
		M.cleanup_empty_rooms(self)
		return
	end
	local b = self.battle
	local total = 0
	for _, castle in ipairs({ b.player, b.enemy }) do
		local detached = Castle.detached_bricks(castle)
		for _, br in ipairs(detached) do
			M.drop_brick(self, br)
			total = total + 1
		end
	end
	M.cleanup_empty_rooms(self)
	if total > 0 then
		camera.shake(math.min(16, 6 + total), 0.32)
		b.hitstop = math.max(b.hitstop, 0.02)
		audio.play("bounce", { speed = 1.1, gain = 0.8, vary = 0.1 })
	end
end

function M.apply_hit_flash(self, x, y, radius)
	for _, castle in ipairs({ self.battle.player, self.battle.enemy }) do
		for _, br in ipairs(castle.bricks) do
			if br.alive and br.url then
				local dx, dy = br.wx - x, br.wy - y
				if dx * dx + dy * dy < (radius + 20) * (radius + 20) then
					br.flash = 0.07
					go.set(br.url, "tint", vmath.vector4(1.8, 1.8, 1.8, 1))
				end
			end
		end
	end
end

function M.update_brick_visual(brick)
	if not brick.alive or not brick.url then return end
	sprite.play_flipbook(brick.url, hash(Castle.brick_anim(brick.kind, wall.state(brick))))
end

-- ------------------------------------------------------------------ FX
function M.spawn_fx(self, anim, x, y, z, w, h, tint, vx, vy, grav, life, spin, grow, drag, bounce)
	local slot = nil
	for _, s in ipairs(self.battle.fx) do
		if not s.active then slot = s break end
	end
	if not slot then return end
	slot.active = true
	enable_go(slot.id)
	set_anim(self, slot, anim, w, h, tint)
	go.set_position(vmath.vector3(x, y, z), slot.id)
	go.set_rotation(vmath.quat_rotation_z(0), slot.id)
	slot.x, slot.y, slot.z = x, y, z
	slot.vx, slot.vy = vx or 0, vy or 0
	slot.grav = grav or 0
	slot.life = life or 0.6
	slot.age = 0
	slot.spin = spin or 0
	slot.rot = 0
	slot.grow = grow or 1
	slot.drag = drag or 0
	slot.tint = tint or WHITE
	slot.w, slot.h = w or 30, h or 30
	slot.bounce = bounce or false
	slot.bounces = 0
	slot.resting = false
end

function M.update_fx(self, dt)
	for _, f in ipairs(self.battle.fx) do
		if f.active then
			f.age = f.age + dt
			if f.age >= f.life then
				f.active = false
				disable_go(f.id)
			else
				if not f.resting then
					f.vy = f.vy - f.grav * constants.GRAVITY * dt
					if f.drag > 0 then
						local k = math.max(0, 1 - f.drag * dt)
						f.vx, f.vy = f.vx * k, f.vy * k
					end
					f.x = f.x + f.vx * dt
					f.y = f.y + f.vy * dt
					if f.bounce then
						local surf = island_surface_y(self.battle, f.x)
						local ground = surf and (surf + (f.h or 20) * 0.28) or nil
						if ground and f.y <= ground and f.vy < 0 then
							f.y = ground
							f.bounces = (f.bounces or 0) + 1
							f.vy = -f.vy * 0.42
							f.vx = f.vx * 0.65
							f.spin = f.spin * 0.55
							if f.bounces >= 3 or math.abs(f.vy) < 45 then
								f.resting = true
								f.vx, f.vy, f.spin = 0, 0, 0
							end
						end
					end
				end
				f.rot = f.rot + f.spin * dt
				go.set_position(vmath.vector3(f.x, f.y, f.z), f.id)
				go.set_rotation(vmath.quat_rotation_z(math.rad(f.rot)), f.id)
				local t = f.age / f.life
				local s = 1 + (f.grow - 1) * t
				local bw, bh = base_size(f.anim or "fx_smoke", f.w, f.h)
				go.set_scale(vmath.vector3(s * f.w / bw, s * f.h / bh, 1), f.id)
				if t > 0.55 then
					local a = (1 - t) / 0.45
					go.set(f.url, "tint", vmath.vector4(f.tint.x, f.tint.y, f.tint.z, f.tint.w * a))
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ aim
function M.collide_preview(self, x, y)
	local b = self.battle
	local my_team = (b.active_side == "enemy") and "enemy" or "player"
	local my_castle = (my_team == "enemy") and b.enemy or b.player
	local surf = island_surface_y(b, x)
	if surf and y <= surf + 2 then return true end
	if y < -60 then return true end
	if b.hill and y <= b.hill.top and math.abs(x - b.hill.x) < b.hill.half then return true end
	for _, hz in ipairs(b.hazards or {}) do
		if hz.kind == "barrel" and hz.alive then
			local dx, dy = x - hz.x, y - hz.y
			if dx * dx + dy * dy < (hz.r + 3) * (hz.r + 3) then return true end
		end
	end
	if M.brick_at(self, x, y, 3, {}, my_castle) then return true end
	if M.unit_at(self, x, y, 3, my_team) then return true end
	return false
end

function M.compute_aim(self, sx, sy)
	local b = self.battle
	local u = M.current_unit(self)
	if not u or not u.alive then return nil end
	local dx = sx - b.aim_sx
	local dy = sy - b.aim_sy
	local len = math.sqrt(dx * dx + dy * dy)
	if len < constants.DEAD_ZONE then
		return nil
	end
	local power = math.min(len, constants.MAX_PULL)
	local role = units_db.get(u.role)
	local t = (power / constants.MAX_PULL) ^ constants.POWER_CURVE
	local speed = (constants.MIN_SPEED + t * (constants.MAX_SPEED - constants.MIN_SPEED)) * role.speed
	local nx, ny = -dx / len, -dy / len
	local vx, vy = nx * speed, ny * speed
	local gravity = constants.GRAVITY * (role.gravity or 1)
	local points = ballistics.preview(u.x, u.y + 6, vx, vy, gravity, 70, 0.025,
		function(px, py) return M.collide_preview(self, px, py) end, self.battle.wind)
	local shown = math.max(4, math.floor(#points * constants.PREVIEW_FRACTION))
	local dots = {}
	for i = 1, 18 do
		local idx = math.floor(1 + (shown - 1) * (i - 1) / 17)
		local pt = points[math.min(idx, #points)]
		table.insert(dots, pt)
	end
	return { vx = vx, vy = vy, dots = dots, power = power / constants.MAX_PULL }
end

function M.show_preview(self, dots)
	local b = self.battle
	for i, d in ipairs(b.dots) do
		local pt = dots[i]
		if pt then
			d.active = true
			enable_go(d.id)
			go.set_position(vmath.vector3(pt.x, pt.y, Z.dots), d.id)
			local a = 1.0 - i * 0.028
			go.set(d.url, "tint", vmath.vector4(1, 1, 1, a))
			go.set_scale(vmath.vector3(0.72, 0.72, 1), d.id)
		elseif d.active then
			d.active = false
			disable_go(d.id)
		end
	end
end

function M.hide_preview(self)
	for _, d in ipairs(self.battle.dots) do
		if d.active then
			d.active = false
			disable_go(d.id)
		end
	end
end

function M.update_aim_line(self, sx, sy, power)
	local b = self.battle
	local u = M.current_unit(self)
	if not u or not u.alive then
		M.hide_aim_line(self)
		return
	end
	local wx, wy = camera.screen_to_world(sx, sy)
	local x0, y0 = u.x, u.y + 6
	local dx, dy = wx - x0, wy - y0
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 10 then
		M.hide_aim_line(self)
		return
	end
	local line = b.aim_line
	if not line.active then
		line.active = true
		enable_go(line.id)
	end
	local knob = b.aim_knob
	if not knob.active then
		knob.active = true
		enable_go(knob.id)
	end
	go.set_position(vmath.vector3((x0 + wx) * 0.5, (y0 + wy) * 0.5, -0.42), line.id)
	go.set_rotation(vmath.quat_rotation_z(math.atan2(dy, dx)), line.id)
	local t = math.max(0, math.min(1, power or len / constants.MAX_PULL))
	go.set_scale(vmath.vector3(len / 16, 0.2 + 0.28 * t, 1), line.id)
	go.set(line.url, "tint", vmath.vector4(1, 0.95 - 0.55 * t, 0.75 - 0.65 * t, 0.75))
	go.set_position(vmath.vector3(wx, wy, -0.41), knob.id)
	local ks = 0.8 + 0.6 * t
	go.set_scale(vmath.vector3(ks, ks, 1), knob.id)
	go.set(knob.url, "tint", vmath.vector4(1, 0.85 - 0.3 * t, 0.25, 0.92))
end

function M.hide_aim_line(self)
	local b = self.battle
	if b.aim_line and b.aim_line.active then
		b.aim_line.active = false
		disable_go(b.aim_line.id)
	end
	if b.aim_knob and b.aim_knob.active then
		b.aim_knob.active = false
		disable_go(b.aim_knob.id)
	end
end

function M.cancel_aim(self)
	self.battle.aiming = false
	self.battle.aim = nil
	camera.set_zoom(1.0)
	M.hide_aim_line(self)
	M.hide_preview(self)
end

function M.release_aim(self)
	local b = self.battle
	local aim = b.aim
	b.aiming = false
	b.aim = nil
	camera.set_zoom(1.0)
	M.hide_aim_line(self)
	M.hide_preview(self)
	if not aim then return end
	local u = M.current_unit(self)
	if not u or not u.alive then return end
	M.fire_projectiles(self, u, aim.vx, aim.vy)
	u.cooldown = (u.team == "player" and b.run and b.run.zero_cd) and 0 or 2
	b.state = "flying"
	M.update_hud(self)
end

-- ------------------------------------------------------------------ input
local function begin_gameplay(self)
	local b = self.battle
	b.ever_played = true
	if not b.gameplay_started then
		b.gameplay_started = true
		poki.gameplay_start()
	end
end

-- Runs `action` (return to gameplay) after an interstitial when the SDK takes one.
-- When there is no SDK/ad the action runs immediately. The caller must already have
-- stopped gameplay before asking for a break.
function M.run_with_ad(self, action)
	local b = self.battle
	if b.ad_pending then return false end
	poki.gameplay_stop()
	if not b.ever_played then
		action()
		b.ever_played = true
		b.gameplay_started = true
		poki.gameplay_start()
		return false
	end
	if poki.commercial_break() then
		b.ad_pending = true
		b.ad_action = action
		audio.set_ad_mute(true)
		return true
	end
	action()
	b.ever_played = true
	b.gameplay_started = true
	poki.gameplay_start()
	return false
end

function M.on_focus(self, focused)
	local b = self.battle
	if focused then return end
	if b.paused or b.ad_pending or b.state == "over" or b.state == "perk" then return end
	M.toggle_pause(self)
end

function M.on_input(self, action_id, action)
	local b = self.battle
	if b.lab then return b.lab.on_input(self, action_id, action) end
	if poki.ad_active() or b.ad_pending then return true end
	if IS_DEBUG and action_id == hash("debug_ad") and action.pressed then
		poki.gameplay_stop()
		if poki.commercial_break() then audio.set_ad_mute(true) end
		return true
	end
	if IS_DEBUG and action_id == hash("debug_reset") and action.pressed then
		progress.reset()
		b.run = perks_db.new_run()
		b.hotseat_mode = false
		b.endless_mode = false
		M.start_battle(self, 1)
		return true
	end
	if IS_DEBUG and action_id == hash("debug_hotseat") and action.pressed then
		if not b.hotseat_mode then
			M.on_message(self, hash("toggle_hotseat"), {}, nil)
		end
		return true
	end
	if IS_DEBUG and action_id == hash("debug_lose") and action.pressed then
		for _, u in ipairs(b.player.units) do M.kill_unit(self, u) end
		M.finish(self, false)
		return true
	end
	if IS_DEBUG and action_id == hash("debug_endless") and action.pressed then
		b.run = perks_db.new_run()
		b.hotseat_mode = false
		M.start_battle(self, 1, true)
		return true
	end
	if IS_DEBUG and action_id == hash("debug_hud") and action.pressed then
		b.hud_hidden = not b.hud_hidden
		msg.post("/gui_hud#gui", b.hud_hidden and "disable" or "enable")
		return true
	end
	if b.paused or b.state == "over" or b.state == "perk" then return false end
	if b.state == "aim" then
		if action_id == hash("unit_1") and action.pressed then begin_gameplay(self) M.select_unit(self, 1) return true end
		if action_id == hash("unit_2") and action.pressed then begin_gameplay(self) M.select_unit(self, 2) return true end
		if action_id == hash("unit_3") and action.pressed then begin_gameplay(self) M.select_unit(self, 3) return true end
		if action_id == hash("unit_4") and action.pressed then begin_gameplay(self) M.select_unit(self, 4) return true end
	end
	if IS_DEBUG and action_id == hash("debug_b") and action.pressed then
		for _, u in ipairs(b.enemy.units) do M.kill_unit(self, u) end
		M.finish(self, true)
		return true
	end
	if IS_DEBUG and action_id == hash("debug_a") and action.pressed then
		M.debug_blast(self, b.enemy.ax - 104, constants.CASTLE_BOTTOM + 4 * constants.CELL_H, 42, 130)
		return true
	end
	if IS_DEBUG and action_id == hash("debug_jump") and action.pressed then
		if b.endless_mode then
			M.start_battle(self, (b.wave or 1) + 1, true)
		else
			M.start_battle(self, (b.level_index % levels_db.count()) + 1)
		end
		return true
	end
	if action_id == hash("touch") then
		if action.pressed and b.state == "aim" then
			local u = M.current_unit(self)
			if u and u.alive then
				begin_gameplay(self)
				b.aiming = true
				b.aim_sx, b.aim_sy = action.x, action.y
				b.aim_cx, b.aim_cy = action.x, action.y
				b.aim = nil
				camera.set_zoom(constants.AIM_ZOOM)
				M.hide_preview(self)
				M.hide_aim_line(self)
				return true
			end
		elseif b.aiming then
			if action.released then
				M.release_aim(self)
				return true
			end
			b.aim_cx, b.aim_cy = action.x, action.y
			b.aim = M.compute_aim(self, action.x, action.y)
			if b.aim then
				M.update_aim_line(self, action.x, action.y, b.aim.power)
				M.show_preview(self, b.aim.dots)
			else
				M.hide_aim_line(self)
				M.hide_preview(self)
			end
			return true
		end
	end
	if action_id == hash("touch_alt") and action.pressed and b.aiming then
		M.cancel_aim(self)
		return true
	end
	return false
end

-- ------------------------------------------------------------------ collapse
function M.start_room_fall(self, room, dy)
	local fall = { room = room, t = 0, dur = 0.34, dy = dy, bricks = {}, unit = nil, extra = {} }
	for _, brick in ipairs(room.bricks) do
		if brick.alive then
			table.insert(fall.bricks, { brick = brick, from_y = brick.wy - dy })
		end
	end
	if room.unit and not room.unit.flying and not room.unit.displaced then
		fall.unit = { unit = room.unit, from_y = room.unit.y - dy }
	end
	for _, ex in ipairs((room.decor and room.decor.extra) or {}) do
		local from_y = ex.y
		ex.y = ex.y + dy
		table.insert(fall.extra, { item = ex, from_y = from_y, to_y = ex.y })
	end
	fall.opening_from = room.uy - dy
	fall.balcony_from = (room.decor.balcony_y or room.uy) - dy
	room.fall = fall
	table.insert(self.battle.falls, fall)
end

function M.update_falls(self, dt)
	local b = self.battle
	for i = #b.falls, 1, -1 do
		local f = b.falls[i]
		f.t = f.t + dt
		local k = math.min(1, f.t / f.dur)
		local e = 1 - (1 - k) * (1 - k)
		for _, item in ipairs(f.bricks) do
			local br = item.brick
			local y = item.from_y + (br.wy - item.from_y) * e
			go.set_position(vmath.vector3(br.wx, y, br.z or Z.brick), br.id)
		end
		if f.unit then
			M.place_unit_at(f.unit.unit, f.unit.from_y + (f.unit.unit.y - f.unit.from_y) * e)
		end
		for _, ex in ipairs(f.extra or {}) do
			local y = ex.from_y + (ex.to_y - ex.from_y) * e
			go.set_position(vmath.vector3(ex.item.x, y, ex.item.z), ex.item.id)
		end
		local room = f.room
		go.set_position(vmath.vector3(room.ux, f.opening_from + (room.uy - f.opening_from) * e, Z.opening), room.decor.opening)
		go.set_position(vmath.vector3(room.ux, f.balcony_from + ((room.decor.balcony_y or room.uy) - f.balcony_from) * e, Z.balcony), room.decor.balcony)
		if k >= 1 then
			for _, item in ipairs(f.bricks) do
				go.set_position(vmath.vector3(item.brick.wx, item.brick.wy, item.brick.z or Z.brick), item.brick.id)
			end
			if f.unit then M.place_unit_at(f.unit.unit, f.unit.unit.y) end
			for _, ex in ipairs(f.extra or {}) do
				go.set_position(vmath.vector3(ex.item.x, ex.to_y, ex.item.z), ex.item.id)
			end
			-- landing impact: dust, shards, shake
			M.spawn_fx(self, "fx_dust", room.ux, room.uy - 40, Z.fx, 120, 48,
				vmath.vector4(1, 1, 1, 0.7), 0, 44, -0.1, 0.9, 0, 2.4, 0.5)
			for j = 1, 5 do
				M.spawn_fx(self, "fx_shard_stone",
					room.ux + (math.random() - 0.5) * 100,
					room.uy - 30,
					Z.fx + 0.001,
					10 + math.random() * 8, 10 + math.random() * 8, WHITE,
					(math.random() - 0.5) * 200, 70 + math.random() * 120,
					1.0, 1.1, (math.random() - 0.5) * 700, 1, 0.5, true)
			end
			camera.shake(9, 0.28)
			audio.play("bounce", { speed = 0.7, gain = 0.9, vary = 0.1 })
			room.fall = nil
			table.remove(b.falls, i)
		end
	end
end

function M.place_unit_at(unit, y)
	go.set_position(vmath.vector3(unit.x, y + 4, Z.unit_body), unit.body_id)
	if unit.gear_id then go.set_position(vmath.vector3(unit.x, y, Z.unit_gear), unit.gear_id) end
	if unit.eyes_id then go.set_position(vmath.vector3(unit.x, y + 3, Z.unit_eyes), unit.eyes_id) end
	go.set_position(vmath.vector3(unit.x, y - constants.UNIT_SIZE * 0.5, Z.unit_shadow), unit.shadow_id)
	M.update_unit_hp_bar(unit)
end

local function place_unit_pose(u)
	go.set_position(vmath.vector3(u.x, u.y + 4, Z.unit_body), u.body_id)
	if u.gear_id then go.set_position(vmath.vector3(u.x, u.y, Z.unit_gear), u.gear_id) end
	if u.eyes_id then go.set_position(vmath.vector3(u.x, u.y + 3, Z.unit_eyes), u.eyes_id) end
	go.set_position(vmath.vector3(u.x, u.y - constants.UNIT_SIZE * 0.5, Z.unit_shadow), u.shadow_id)
end

local function set_unit_upright(u)
	local upright = vmath.quat_rotation_z(0)
	go.set_rotation(upright, u.body_id)
	if u.gear_id then go.set_rotation(upright, u.gear_id) end
	if u.eyes_id then go.set_rotation(upright, u.eyes_id) end
end

function M.update_flying_units(self, dt)
	local b = self.battle
	for _, castle in ipairs({ b.player, b.enemy }) do
		for _, u in ipairs(castle.units) do
			if u.alive and u.flying then
				u.fvy = u.fvy - constants.GRAVITY * dt
				u.x = math.max(30, math.min(1250, u.x + u.fvx * dt))
				u.y = u.y + u.fvy * dt
				u.frot = u.frot + u.fspin * dt
				-- Land back in the unit's own room. The arena ground sits below the
				-- castle bumper, and a unit resting there is hidden under the truck
				-- and shielded from shots by the bumper collider, which can make a
				-- round impossible to finish.
				local room = u.room
				local land_y = (room and room.uy) or (constants.GROUND_Y + 27)
				local landed = false
				if u.y <= land_y then
					u.y = land_y
					landed = true
				end
				place_unit_pose(u)
				local q = vmath.quat_rotation_z(math.rad(u.frot))
				go.set_rotation(q, u.body_id)
				if u.gear_id then go.set_rotation(q, u.gear_id) end
				if u.eyes_id then go.set_rotation(q, u.eyes_id) end
				if landed then
					u.flying = false
					u.fvx, u.fvy, u.fspin = 0, 0, 0
					u.frot = 0
					set_unit_upright(u)
					u.returning = true
					u.return_t = 0
					u.return_from_x = u.x
					u.return_from_y = u.y
					local tx = (room and room.ux) or u.x
					local ty = (room and room.uy) or u.y
					local dx, dy = tx - u.x, ty - u.y
					u.return_dur = math.min(0.45, 0.16 + math.sqrt(dx * dx + dy * dy) / 1400)
					M.spawn_fx(self, "fx_dust", u.x, u.y - 20, Z.fx, 44, 26,
						vmath.vector4(1, 1, 1, 0.45), 0, 30, -0.1, 0.5, 0, 2, 0.3)
					audio.play("bounce", { speed = 0.9, gain = 0.5, vary = 0.1 })
					M.damage_unit(self, u, 28, u.x, u.y)
				end
			elseif u.alive and u.returning then
				local room = u.room
				local tx = (room and room.ux) or u.x
				local ty = (room and room.uy) or u.y
				u.return_t = u.return_t + dt
				local k = math.min(1, u.return_t / (u.return_dur or 0.2))
				local e = 1 - (1 - k) * (1 - k)
				u.x = u.return_from_x + (tx - u.return_from_x) * e
				u.y = u.return_from_y + (ty - u.return_from_y) * e
				place_unit_pose(u)
				if k >= 1 then
					u.returning = false
					u.displaced = false
					u.x, u.y = tx, ty
					if room then room.unit.y = u.y end
					M.place_unit_at(u, u.y)
					enable_go(u.shadow_id)
					M.update_unit_hp_bar(u)
					M.spawn_fx(self, "fx_dust", u.x, u.y - 20, Z.fx, 34, 22,
						vmath.vector4(1, 1, 1, 0.4), 0, 24, -0.1, 0.35, 0, 1.6, 0.2)
				end
			end
		end
	end
end

function M.collapse(self)
	if STATIC_CASTLES then
		M.cleanup_empty_rooms(self)
		return
	end
	local b = self.battle
	for pass = 1, 4 do
		Castle.update_support(b.player)
		Castle.update_support(b.enemy)
		local any = false
		for _, castle in ipairs({ b.player, b.enemy }) do
			local falls = Castle.plan_falls(castle)
			for _, f in ipairs(falls) do
				local room = f.room
				local drop = f.drop
				local dy = -drop * constants.ROOM_CELLS * constants.CELL_H
				any = true

				-- a floor that lost its own bottom row crushes the room below
				if f.below then
					for _, br in ipairs(f.below.bricks) do
						if br.alive then M.destroy_brick(self, br) end
					end
					if f.below.decor then
						if f.below.decor.opening then disable_go(f.below.decor.opening) end
						if f.below.decor.balcony then disable_go(f.below.decor.balcony) end
						for _, ex in ipairs(f.below.decor.extra or {}) do
							disable_go(ex.id)
						end
					end
					if f.below.unit and f.below.unit.alive then
						M.damage_unit(self, f.below.unit, 999, f.below.ux, f.below.uy, nil, nil, true)
					end
				end

				-- crush damage on the falling room
				if room.unit and room.unit.alive and not room.unit.displaced then
					local crush = ((castle.team == "enemy") and b.run and b.run.crush) or 1
					M.damage_unit(self, room.unit, constants.CRUSH_DAMAGE * drop * crush, room.ux, room.uy, nil, nil, true)
				end
				for _, brick in ipairs(room.bricks) do
					if brick.alive then
						if wall.apply_damage(brick, 16 * drop) then
							M.destroy_brick(self, brick)
						else
							M.update_brick_visual(brick)
						end
					end
				end
				-- and on the room it lands on
				for rr2 = 0, 2 do
					for cc2 = 0, 2 do
						local other = castle.rooms[rr2][cc2]
						if other ~= room and other.cc == room.cc and other.level < room.level then
							for _, brick in ipairs(other.bricks) do
								if brick.alive and wall.apply_damage(brick, 22 * drop) then
									M.destroy_brick(self, brick)
								elseif brick.alive then
									M.update_brick_visual(brick)
								end
							end
						end
					end
				end
				Castle.shift_room(room, dy, drop)
				if room.decor.balcony_y then room.decor.balcony_y = room.decor.balcony_y + dy end
				M.start_room_fall(self, room, dy)
				M.spawn_fx(self, "fx_dust", room.ux, room.uy - 30, Z.fx, 100, 46,
					vmath.vector4(1, 1, 1, 0.65), 0, 34, -0.1, 0.9, 0, 2.3, 0.5)
				camera.shake(16, 0.4)
				b.hitstop = math.max(b.hitstop, 0.05)
				audio.play("bounce", { speed = 0.55, gain = 1.0 })
			end
		end
		if not any then break end
	end
	M.apply_structural_falls(self)
end

-- ------------------------------------------------------------------ state
function M.debug_blast(self, x, y, radius, damage)
	local b = self.battle
	local destroyed = wall.blast(b.enemy, x, y, radius, damage, false)
	for _, br in ipairs(destroyed) do M.destroy_brick(self, br) end
	for _, br in ipairs(b.enemy.bricks) do
		if br.alive then M.update_brick_visual(br) end
	end
	M.spawn_fx(self, "fx_burst", x, y, Z.fx, radius * 1.4, radius * 1.4, WHITE, 0, 0, 0, 0.35, 0, 1.6, 0)
	M.spawn_fx(self, "fx_smoke", x, y - 20, Z.fx, 80, 50, vmath.vector4(1, 1, 1, 0.7), 0, 30, -0.1, 0.8, 0, 2, 0.4)
	camera.shake(16, 0.4)
	audio.play_explosion(radius)
	msg.post("/gui_hud#gui", "show_word", { x = x, y = y + 60, word = i18n.t("comic_boom") })
	M.apply_hit_flash(self, x, y, radius)
	M.apply_structural_falls(self)
	for _, u in ipairs(b.enemy.units) do
		if u.alive then
			local dx, dy = u.x - x, u.y - y
			if dx * dx + dy * dy < (radius + 30) * (radius + 30) then
				M.damage_unit(self, u, 35, u.x, u.y, x, y)
			end
		end
	end
	M.collapse(self)
	M.update_hud(self)
end

function M.first_ready_for(units)
	for i, u in ipairs(units) do
		if u.alive and u.cooldown == 0 then return i end
	end
	for i, u in ipairs(units) do
		if u.alive then
			u.cooldown = 0
			return i
		end
	end
	return nil
end

function M.first_ready(self)
	return M.first_ready_for(self.battle.player.units)
end

local function tick_burn(self, castle)
	for _, u in ipairs(castle.units) do
		if u.alive and (u.burn_turns or 0) > 0 then
			u.burn_turns = u.burn_turns - 1
			M.spawn_fx(self, "fx_burst", u.x, u.y + 6, Z.fx, 44, 44,
				vmath.vector4(1, 0.5, 0.15, 0.9), 0, 20, 0, 0.3, 0, 1.3, 0)
			M.damage_unit(self, u, u.burn_dmg or constants.BURN_DAMAGE, u.x, u.y, nil, nil, true)
		end
	end
end

function M.start_player_turn(self)
	local b = self.battle
	b.player_turns = (b.player_turns or 0) + 1
	for _, u in ipairs(b.player.units) do
		if u.cooldown > 0 then u.cooldown = u.cooldown - 1 end
	end
	tick_burn(self, b.player)
	if M.check_win(self) then return end
	b.state = "aim"
	b.turn = "player"
	b.active_side = "player"
	local idx = M.first_ready_for(b.player.units)
	if not idx then
		M.finish(self, false)
		return
	end
	M.select_unit(self, idx, true)
	M.banner(self, i18n.t(b.hotseat_mode and "p1_turn" or "your_turn"))
	M.update_hud(self)
end

function M.start_enemy_turn(self)
	local b = self.battle
	camera.set_zoom(1.0)
	M.hide_aim_line(self)
	tick_burn(self, b.enemy)
	if M.check_win(self) then return end
	if b.hotseat_mode then
		for _, u in ipairs(b.enemy.units) do
			if u.cooldown > 0 then u.cooldown = u.cooldown - 1 end
		end
		b.state = "aim"
		b.turn = "enemy"
		b.active_side = "enemy"
		local idx = M.first_ready_for(b.enemy.units)
		if not idx then
			M.finish(self, true)
			return
		end
		b.selected_enemy = idx
		M.select_unit(self, idx, true)
		M.banner(self, i18n.t("p2_turn"))
		M.update_hud(self)
		return
	end
	b.state = "enemy"
	b.turn = "enemy"
	b.active_side = "enemy"
	b.timer = constants.AI_DELAY
	M.banner(self, i18n.t("enemy_turn"))
	M.update_hud(self)
end

function M.enemy_fire(self)
	local b = self.battle
	local shot = ai.pick_shot(b.enemy, b.player, b.ai_error or (b.level and b.level.ai_error) or 5.5)
	if not shot then
		M.finish(self, true)
		return
	end
	M.fire_projectiles(self, shot.unit, shot.vx, shot.vy)
	b.state = "flying"
end

local function par_turns(level)
	if level.par then return level.par end
	if level.boss then return 6 + math.floor((level.id - 5) / 10) end
	return 3 + math.floor((level.id - 1) / 6)
end

local function rate_turns(level, turns)
	local par = par_turns(level)
	if turns <= par then return 3 end
	if turns <= par + 2 then return 2 end
	return 1
end

function M.finish(self, win)
	local b = self.battle
	b.winner = win and "player" or "enemy"
	camera.set_zoom(1.0)
	M.hide_aim_line(self)
	M.hide_preview(self)
	poki.gameplay_stop()
	local level_id = (b.level and b.level.id) or 1
	local score_id = b.endless_mode and (b.wave or 1) or level_id
	local stars = 0
	local gain = 0
	if win then
		audio.play("win")
		poki.happy_time()
		stars = rate_turns(b.level or { id = 1 }, b.player_turns or 0)
		b.last_stars = stars
		if not b.hotseat_mode then
			gain = math.floor((25 + score_id * 4 + ((b.level and b.level.boss) and 50 or 0) + stars * 5) * ((b.run and b.run.gold) or 1))
			progress.add_gold(gain)
			if b.endless_mode then
				progress.set_best_wave(b.wave or 1)
			else
				local next_level = math.min(levels_db.count(), level_id + 1)
				progress.set_current_level(next_level)
				progress.set_best_level(next_level)
				progress.set_stars(level_id, stars)
			end
			msg.post("/gui_hud#gui", "hud_gold", { gold = progress.gold(), gain = gain })
			audio.play("coins")
		end
		b.last_gain = gain
		b.campaign_complete = (not b.hotseat_mode and not b.endless_mode and b.level and level_id >= levels_db.count()) or false
		if b.campaign_complete then
			progress.set_campaign_complete(true)
		end
		if not b.hotseat_mode and (b.endless_mode or (b.level and level_id < levels_db.count())) then
			local offers = perks_db.random_three(b.run)
			b.perk_offers = offers
			b.state = "perk"
			local payload = {}
			for i, p in ipairs(offers) do
				payload[i] = {
					id = p.id,
					icon = perks_db.icon(p),
					name = perks_db.name(p),
					desc = perks_db.desc(p),
				}
			end
			msg.post("/gui_hud#gui", "show_perks", {
				offers = payload,
				stars = stars,
				gain = gain,
				endless = b.endless_mode and true or false,
				wave = b.wave or 0,
			})
			audio.music("music_menu")
			M.update_hud(self)
			return
		end
	else
		audio.play("lose")
	end
	audio.music("music_menu")
	b.state = "over"
	msg.post("/gui_hud#gui", "battle_over", {
		win = win,
		winner = b.winner,
		hotseat = b.hotseat_mode and true or false,
		endless = b.endless_mode and true or false,
		wave = b.wave or 0,
		best_wave = progress.best_wave(),
		complete = b.campaign_complete,
		stars = stars,
		gain = gain,
	})
	M.update_hud(self)
end

function M.check_win(self)
	local b = self.battle
	if Castle.all_units_dead(b.enemy) then
		M.finish(self, true)
		return true
	end
	if Castle.all_units_dead(b.player) then
		M.finish(self, false)
		return true
	end
	return false
end

function M.toggle_pause(self)
	local b = self.battle
	if b.state == "over" or b.state == "perk" or b.ad_pending then return end
	if b.paused then
		local function resume()
			b.paused = false
			b.gameplay_started = false
			msg.post("/gui_hud#gui", "pause_changed", { paused = false })
		end
		if b.ever_played then
			M.run_with_ad(self, resume)
		else
			resume()
		end
	else
		b.paused = true
		poki.gameplay_stop()
		msg.post("/gui_hud#gui", "pause_changed", { paused = true })
	end
end

function M.update_state(self, dt)
	local b = self.battle
	if b.state == "intro" then
		b.timer = b.timer - dt
		if b.timer <= 0 then
			M.start_player_turn(self)
		end
	elseif b.state == "flying" then
		if #b.projectiles == 0 then
			b.state = "resolve"
			b.timer = 0.3
		end
	elseif b.state == "resolve" then
		b.timer = b.timer - dt
		if b.timer <= 0 then
			M.collapse(self)
			if M.check_win(self) then return end
			b.state = "settle"
			b.timer = 0.45
		end
	elseif b.state == "settle" then
		if #b.falls == 0 then
			b.timer = b.timer - dt
			if b.timer <= 0 then
				if M.check_win(self) then return end
				if b.turn == "player" then
					M.start_enemy_turn(self)
				else
					M.start_player_turn(self)
				end
			end
		end
	elseif b.state == "enemy" then
		b.timer = b.timer - dt
		if b.timer <= 0 then
			M.enemy_fire(self)
		end
	end
end

function M.update(self, dt)
	local b = self.battle
	if b.lab then
		b.lab.update(self, dt)
		return
	end
	local ad = poki.update(dt)
	if ad == "ad_end" then
		audio.set_ad_mute(false)
		local action = b.ad_action
		b.ad_action = nil
		b.ad_pending = false
		if action then
			action()
			b.ever_played = true
		end
		if b.ever_played then
			b.gameplay_started = true
			poki.gameplay_start()
		end
	end
	if b.paused or b.ad_pending or poki.ad_active() then return end
	if b.slowmo and b.slowmo > 0 then
		b.slowmo = math.max(0, b.slowmo - dt)
		dt = dt * 0.3
	end
	b.time = b.time + dt
	if b.hitstop > 0 then
		b.hitstop = math.max(0, b.hitstop - dt)
		M.update_fx(self, dt)
		return
	end
	M.update_gates(self, dt)
	M.update_ambient(self, dt)
	for _, w in ipairs(b.wind_fx or {}) do
		w.x = w.x + (b.wind or 0) * dt * 0.55
		if w.x > 1340 then w.x = -60 elseif w.x < -60 then w.x = 1340 end
		go.set_position(vmath.vector3(w.x, w.y, -0.575), w.id)
	end
	M.update_projectiles(self, dt)
	M.update_fx(self, dt)
	M.update_flying_units(self, dt)
	M.update_falls(self, dt)
	M.update_state(self, dt)

	-- unit flashes / eyes
	for _, castle in ipairs({ b.player, b.enemy }) do
		for _, u in ipairs(castle.units) do
			if u.alive then
				if u.flash > 0 then
					u.flash = u.flash - dt
					if u.flash <= 0 then
						go.set(u.body_url, "tint", WHITE)
					end
				end
				if u.eyes_timer > 0 then
					u.eyes_timer = u.eyes_timer - dt
					if u.eyes_timer <= 0 and u.alive then
						if u.eyes_url then sprite.play_flipbook(u.eyes_url, hash("eyes_idle")) end
					end
				end
			end
		end
	end

	-- brick hit flashes
	for _, castle in ipairs({ b.player, b.enemy }) do
		for _, br in ipairs(castle.bricks) do
			if br.flash and br.flash > 0 then
				br.flash = br.flash - dt
				if br.flash <= 0 then
					br.flash = nil
					if br.url and br.alive then
						go.set(br.url, "tint", WHITE)
					end
				end
			end
		end
	end

	if b.sel_ring.active then
		local u = M.current_unit(self)
		if u and u.alive then
			go.set_position(vmath.vector3(u.x, u.y, Z.selection), b.sel_ring.id)
			local s = 0.84 + math.sin(b.time * 4) * 0.05
			go.set_scale(vmath.vector3(s, s, 1), b.sel_ring.id)
		end
	end
end

-- ------------------------------------------------------------------ lifecycle
function M.init(self)
	self.battle = {
		ids = {},
		arena_ids = {},
		projectiles = {},
		fx = {},
		dots = {},
		gates = {},
		falls = {},
		pending = {},
		state = "boot",
		timer = 0,
		paused = false,
		turn = "player",
		active_side = "player",
		selected = 1,
		selected_enemy = 1,
		hotseat_mode = false,
		endless_mode = false,
		wave = 0,
		run = perks_db.new_run(),
		hitstop = 0,
		slowmo = 0,
		time = 0,
	}
	local saved_perks = progress.run_perks()
	if #saved_perks > 0 then
		self.battle.run = perks_db.from_ids(saved_perks)
	end
	M.build_arena(self)
	M.build_pools(self)
	local lab_mode = 0
	if sys and sys.get_config_int then
		lab_mode = sys.get_config_int("bastion.lab", 0)
	end
	if lab_mode == 1 then
		require("lua_modules.chunk_lab").start(self)
		msg.post("/gui_hud#gui", "disable")
		return
	end
	M.start_battle(self, progress.current_level())
end

function M.on_message(self, message_id, message, sender)
	local b = self.battle
	if b.lab then return end
	if message_id == hash("select_unit") then
		begin_gameplay(self)
		M.select_unit(self, message.index or 1)
	elseif message_id == hash("toggle_pause") then
		M.toggle_pause(self)
	elseif message_id == hash("restart_battle") then
		local target = b.endless_mode and 1 or (b.campaign_complete and 1 or (b.level_index or 1))
		if b.endless_mode or b.campaign_complete then
			b.run = perks_db.new_run()
			progress.set_run_perks({})
			if b.campaign_complete then progress.begin_new_run() end
			b.campaign_complete = false
		end
		M.run_with_ad(self, function() M.start_battle(self, target, b.endless_mode) end)
	elseif message_id == hash("next_battle") then
		local target = (b.level_index % levels_db.count()) + 1
		M.run_with_ad(self, function() M.start_battle(self, target) end)
	elseif message_id == hash("start_level") then
		local target = math.max(1, math.min(levels_db.count(), tonumber(message.level) or 1))
		if b.endless_mode or b.hotseat_mode then
			b.run = b.campaign_run or perks_db.from_ids(progress.run_perks())
			b.campaign_run = nil
		end
		b.endless_mode = false
		b.hotseat_mode = false
		b.wave = 0
		b.paused = false
		b.campaign_complete = false
		M.run_with_ad(self, function() M.start_battle(self, target) end)
	elseif message_id == hash("start_endless") then
		b.run = perks_db.new_run()
		b.hotseat_mode = false
		b.paused = false
		b.endless_mode = true
		M.run_with_ad(self, function() M.start_battle(self, 1, true) end)
	elseif message_id == hash("toggle_music") then
		local on = progress.setting("music") == 0
		progress.set_setting("music", on)
		audio.set_volume("music", on and 1.0 or 0.0)
	elseif message_id == hash("toggle_sfx") then
		local on = progress.setting("sfx") == 0
		progress.set_setting("sfx", on)
		audio.set_volume("sfx", on and 1.0 or 0.0)
	elseif message_id == hash("pick_perk") then
		if b.state == "perk" and b.perk_offers then
			local p = b.perk_offers[message.index or 1]
			if p then
				p.apply(b.run)
				table.insert(b.run.perks, p.id)
				if not b.endless_mode and not b.hotseat_mode then
					progress.set_run_perks(b.run.perks)
				end
			end
			b.perk_offers = nil
			if b.endless_mode then
				local target = (b.wave or 1) + 1
				M.run_with_ad(self, function() M.start_battle(self, target, true) end)
			else
				local target = (b.level_index % levels_db.count()) + 1
				M.run_with_ad(self, function() M.start_battle(self, target) end)
			end
		end
	elseif message_id == hash("toggle_hotseat") then
		local target = b.endless_mode and 1 or (b.level_index or 1)
		if not b.hotseat_mode then
			b.campaign_run = b.endless_mode and nil or b.run
			b.hotseat_mode = true
			b.run = perks_db.new_run()
		else
			b.hotseat_mode = false
			b.run = b.campaign_run or perks_db.new_run()
			b.campaign_run = nil
		end
		b.endless_mode = false
		b.wave = 0
		b.paused = false
		M.run_with_ad(self, function() M.start_battle(self, target) end)
	elseif message_id == hash("hud_ready") then
		M.update_hud(self)
	end
end

return M










