-- lua_modules/chunk_lab.lua
-- Isolated playground for the two-level chunk destruction: a solid island,
-- one room module, one monolith module and a breakable crystal gadget.
-- Enabled with `bastion.lab = 1` (see game.project / tools/web_smoke.js --cfg).

local chunks = require("lua_modules.chunk_destruction")
local art_sizes = require("lua_modules.art_sizes")
local camera = require("lua_modules.camera_controller")

local M = {}

local Z = {
	island = -0.72,
	crystal = -0.71,
	module = -0.70,
	unit = -0.69,
	debris = -0.68,
	fx = -0.60,
}

local WHITE = vmath.vector4(1, 1, 1, 1)
local BLUE = vmath.vector4(0.36, 0.62, 1.0, 1)
local CYAN = vmath.vector4(0.35, 0.92, 1.0, 1)

local function url_of(id)
	return msg.url(nil, id, "sprite")
end

local function add_sprite(self, anim, x, y, z, w, h, tint, rot)
	local id = factory.create("#sprite_factory", vmath.vector3(x, y, z))
	local url = url_of(id)
	sprite.play_flipbook(url, hash(anim))
	local s = art_sizes[anim] or { w, h }
	go.set_scale(vmath.vector3(w / s[1], h / s[2], 1), id)
	if tint then go.set(url, "tint", tint) end
	if rot and rot ~= 0 then go.set_rotation(vmath.quat_rotation_z(math.rad(rot)), id) end
	table.insert(self.battle.ids, id)
	return id, url
end

local function disable(id)
	msg.post(id, "disable")
end

local function set_chunk_visual(c, mod)
	local anim = c.chipped and ("chunk_" .. mod.material .. "_chipped") or ("chunk_" .. mod.material .. "_intact")
	sprite.play_flipbook(c.url, hash(anim))
	go.set_rotation(vmath.quat_rotation_z(math.rad(c.rot or 0)), c.id)
	local pct = c.hp / math.max(1, c.max_hp)
	go.set(c.url, "tint", pct < 0.35 and vmath.vector4(0.78, 0.78, 0.84, 1) or WHITE)
end

local function spawn_debris(self, anim, x, y, dx, dy, is_crystal)
	local st = self.battle.lab_state
	local w, h = is_crystal and 24 or 16, is_crystal and 30 or 16
	local id, url = add_sprite(self, anim, x, y, Z.debris, w, h, WHITE, 0)
	local d = math.sqrt(dx * dx + dy * dy)
	if d < 0.01 then dx, dy, d = 0, 1, 1 end
	local speed = 130 + math.random() * 170
	table.insert(st.debris, {
		id = id, url = url, x = x, y = y,
		vx = dx / d * speed,
		vy = math.abs(dy / d) * speed * 0.6 + 120,
		rot = math.random() * 360,
		spin = (math.random() - 0.5) * 700,
		life = 1.25 + math.random() * 0.4,
	})
end

local function spawn_fx(self, anim, x, y, size, tint, life)
	local st = self.battle.lab_state
	local id, url = add_sprite(self, anim, x, y, Z.fx, size, size, tint, 0)
	local s = go.get_scale(id)
	table.insert(st.fx, {
		id = id, url = url, x = x, y = y,
		age = 0, life = life or 0.3,
		sx = s.x, sy = s.y, grow = 1.8,
		tint = tint or WHITE,
	})
end

local function start_unit_fall(self)
	local u = self.battle.lab_state.unit
	if not u or u.falling or u.gone then return end
	u.falling = true
	u.vy = 40
end

function M.start(self)
	local b = self.battle
	b.lab = M
	b.state = "lab"
	b.lab_state = { modules = {}, debris = {}, fx = {}, crystal_dead = false }
	local st = b.lab_state

	st.island = add_sprite(self, "chunk_island", 640, 300, Z.island, 560, 280, WHITE)
	st.crystal_mod = chunks.new_module({ kind = "gadget", material = "crystal", wx = 640, wy = 150, hp = 100 })
	st.crystal_id, st.crystal_url = add_sprite(self, "chunk_crystal", 640, 150, Z.crystal, 40, 60, WHITE)
	st.crystal_glow = add_sprite(self, "fx_glow", 640, 150, Z.crystal - 0.001, 110, 110, vmath.vector4(0.35, 0.92, 1.0, 0.35))

	local room = chunks.new_module({ kind = "room", material = "stone", wx = 560, wy = 438 })
	local mono = chunks.new_module({ kind = "monolith", material = "stone", wx = 720, wy = 438 })
	st.room = room
	st.mono = mono
	st.modules = { room, mono }

	for _, mod in ipairs(st.modules) do
		for sy = 1, chunks.SUB_N do
			for sx = 1, chunks.SUB_N do
				local c = mod.chunks[sy][sx]
				if c then
					c.id, c.url = add_sprite(self, "chunk_" .. mod.material .. "_intact",
						c.wx, c.wy, Z.module + sy * 0.0002, 16, 16, WHITE, 0)
				end
			end
		end
	end

	st.unit = { x = room.wx, y = room.wy - 3, vy = 0, falling = false, rot = 0, gone = false }
	local u = st.unit
	u.body = add_sprite(self, "unit_body", u.x, u.y, Z.unit, 58, 58, BLUE, 0)
	u.gear = add_sprite(self, "gear_bombardier", u.x, u.y, Z.unit + 0.001, 58, 58, WHITE, 0)
	u.eyes = add_sprite(self, "eyes_idle", u.x, u.y + 3, Z.unit + 0.002, 40, 20, WHITE, 0)
end

local function refresh_module(mod)
	for sy = 1, chunks.SUB_N do
		for sx = 1, chunks.SUB_N do
			local c = mod.chunks[sy][sx]
			if c and c.alive then
				if c.damage > 0 and c.hp / math.max(1, c.max_hp) < 0.35 then
					c.chipped = true
				end
				set_chunk_visual(c, mod)
			end
		end
	end
end

local function apply_result(self, mod, res, ex, ey, budget)
	local st = self.battle.lab_state
	for _, c in ipairs(res.destroyed) do
		disable(c.id)
		if budget > 0 then
			spawn_debris(self, "chunk_" .. mod.material .. "_broken", c.wx, c.wy, c.wx - ex, c.wy - ey)
			budget = budget - 1
		end
	end
	if res.collapsed then
		spawn_fx(self, "fx_burst", mod.wx, mod.wy, 120, WHITE, 0.35)
		spawn_fx(self, "fx_smoke", mod.wx, mod.wy - 20, 100, vmath.vector4(1, 1, 1, 0.7), 0.5)
		if mod.kind == "room" then start_unit_fall(self) end
	else
		refresh_module(mod)
	end
	return budget
end

function M.on_crystal_hit(self, mod, res)
	local st = self.battle.lab_state
	if res.collapsed then
		st.crystal_dead = true
		disable(st.crystal_id)
		disable(st.crystal_glow)
		for i = 1, 5 do
			local a = math.random() * math.pi * 2
			spawn_debris(self, "chunk_crystal_broken", mod.wx, mod.wy,
				math.cos(a), math.sin(a), true)
		end
		spawn_fx(self, "fx_burst", mod.wx, mod.wy, 120, CYAN, 0.4)
		camera.shake(12, 0.3)
	else
		local p = mod.hp / math.max(1, mod.max_hp)
		go.set(st.crystal_url, "tint", vmath.vector4(1, 1, 1, 0.35 + 0.65 * p))
	end
end

function M.blast(self, x, y, radius, damage)
	local st = self.battle.lab_state
	spawn_fx(self, "fx_burst", x, y, radius * 2.2, WHITE, 0.25)
	spawn_fx(self, "fx_smoke", x, y, radius * 2.6, vmath.vector4(1, 1, 1, 0.65), 0.45)

	local budget = 10
	for _, mod in ipairs(st.modules) do
		local res = chunks.blast(mod, x, y, radius, damage)
		if res.damaged then
			budget = apply_result(self, mod, res, x, y, budget)
		end
	end

	local cm = st.crystal_mod
	if cm.alive and math.abs(x - cm.wx) < radius + 32 and math.abs(y - cm.wy) < radius + 42 then
		local res = chunks.blast(cm, x, y, radius, damage)
		if res.damaged then M.on_crystal_hit(self, cm, res) end
	end

	if budget < 10 then camera.shake(7, 0.2) end
end

function M.on_input(self, action_id, action)
	if action_id == hash("touch") and action.pressed then
		M.blast(self, action.x, action.y, 34, 80)
		return true
	end
	return false
end

function M.update(self, dt)
	local st = self.battle.lab_state
	if not st then return end

	for i = #st.debris, 1, -1 do
		local d = st.debris[i]
		d.life = d.life - dt
		d.vy = d.vy - 1300 * dt
		d.x = d.x + d.vx * dt
		d.y = d.y + d.vy * dt
		d.rot = d.rot + d.spin * dt
		go.set_position(vmath.vector3(d.x, d.y, Z.debris), d.id)
		go.set_rotation(vmath.quat_rotation_z(math.rad(d.rot)), d.id)
		if d.life <= 0 or d.y < 40 then
			disable(d.id)
			table.remove(st.debris, i)
		end
	end

	for i = #st.fx, 1, -1 do
		local f = st.fx[i]
		f.age = f.age + dt
		local k = math.min(1, f.age / f.life)
		local s = 1 + (f.grow - 1) * k
		go.set_scale(vmath.vector3(f.sx * s, f.sy * s, 1), f.id)
		go.set(f.url, "tint", vmath.vector4(f.tint.x, f.tint.y, f.tint.z, f.tint.w * (1 - k)))
		if k >= 1 then
			disable(f.id)
			table.remove(st.fx, i)
		end
	end

	local u = st.unit
	if u and not u.gone then
		if not u.falling and chunks.floor_broken(st.room) then
			start_unit_fall(self)
		end
		if u.falling then
			u.vy = u.vy - 1300 * dt
			u.y = u.y + u.vy * dt
			u.rot = u.rot + 300 * dt
			local q = vmath.quat_rotation_z(math.rad(u.rot))
			go.set_position(vmath.vector3(u.x, u.y, Z.unit), u.body)
			go.set_position(vmath.vector3(u.x + 2, u.y, Z.unit + 0.001), u.gear)
			go.set_position(vmath.vector3(u.x + 2, u.y + 3, Z.unit + 0.002), u.eyes)
			go.set_rotation(q, u.body)
			go.set_rotation(q, u.gear)
			go.set_rotation(q, u.eyes)
			if u.y < 30 then
				u.gone = true
				disable(u.body)
				disable(u.gear)
				disable(u.eyes)
			end
		end
	end
end

return M
