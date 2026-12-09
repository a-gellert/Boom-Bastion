-- lua_modules/chunk_destruction.lua
-- Two-level destructible grid for the chunk lab / next castle iteration.
-- Pure Lua: no Defold APIs, no collision objects. A module is a 96x96 px cell
-- split into 6x6 chunks of 16x16 px. Rooms keep only the perimeter (20 chunks),
-- monoliths fill all 36, gadgets stay whole (hp/charges only).

local M = {}

M.SUB_N = 6
M.CHUNK = 16
M.MODULE = M.SUB_N * M.CHUNK

M.MATERIALS = {
	wood = { hp = 25, carve = 1.0, prefix = "chunk_wood_" },
	stone = { hp = 55, carve = 0.65, prefix = "chunk_stone_" },
	steel = { hp = 110, carve = 0.30, prefix = "chunk_steel_" },
}

local function is_border(sx, sy, n)
	return sx == 1 or sx == n or sy == 1 or sy == n
end

function M.new_module(opts)
	local mod = {
		kind = opts.kind or "monolith",
		material = opts.material or "stone",
		wx = opts.wx or 0,
		wy = opts.wy or 0,
		alive = true,
		chunks = {},
		alive_chunks = 0,
		initial_chunks = 0,
		hp = opts.hp or 100,
		max_hp = opts.hp or 100,
	}
	if mod.kind == "gadget" then
		return mod
	end

	local cfg = M.MATERIALS[mod.material] or M.MATERIALS.stone
	local n = M.SUB_N
	local half = n * M.CHUNK * 0.5
	for sy = 1, n do
		mod.chunks[sy] = {}
		for sx = 1, n do
			local fill = (mod.kind == "monolith") or (mod.kind == "room" and is_border(sx, sy, n))
			if fill then
				local c = {
					sx = sx,
					sy = sy,
					lx = (sx - 0.5) * M.CHUNK - half,
					ly = (sy - 0.5) * M.CHUNK - half,
					alive = true,
					hp = cfg.hp,
					max_hp = cfg.hp,
					damage = 0,
					chipped = false,
					rot = 0,
				}
				c.wx = mod.wx + c.lx
				c.wy = mod.wy + c.ly
				mod.chunks[sy][sx] = c
				mod.alive_chunks = mod.alive_chunks + 1
				mod.initial_chunks = mod.initial_chunks + 1
			end
		end
	end
	return mod
end

-- Direction in degrees for the chipped sprite: 0 = bite on top, 90 = right.
local function chip_rotation(ox, oy)
	if oy > 0 then return 0 end
	if oy < 0 then return 180 end
	if ox > 0 then return 90 end
	return 270
end

local function mark_chipped(mod, sx, sy, rot)
	local row = mod.chunks[sy]
	local c = row and row[sx]
	if c and c.alive then
		c.chipped = true
		c.rot = rot
	end
end

-- Carves a module with one explosion. Returns
-- { destroyed = {chunk,...}, damaged = bool, collapsed = bool }.
-- `destroyed` includes every chunk that turned to debris, including chunks
-- removed by a full-module collapse.
function M.blast(mod, ex, ey, radius, damage, is_drill)
	local result = { destroyed = {}, damaged = false, collapsed = false }
	if not mod or not mod.alive then return result end

	if mod.kind == "gadget" then
		mod.hp = math.max(0, mod.hp - damage)
		result.damaged = true
		if mod.hp <= 0 then
			mod.alive = false
			result.collapsed = true
		end
		return result
	end

	local cfg = M.MATERIALS[mod.material] or M.MATERIALS.stone
	local eff_r = radius * (is_drill and 1.0 or cfg.carve)
	if eff_r <= 0 then return result end
	local half = M.SUB_N * M.CHUNK * 0.5
	if math.abs(ex - mod.wx) > half + eff_r or math.abs(ey - mod.wy) > half + eff_r then
		return result
	end

	local damaged = false
	for sy = 1, M.SUB_N do
		for sx = 1, M.SUB_N do
			local c = mod.chunks[sy][sx]
			if c and c.alive then
				local dx, dy = c.wx - ex, c.wy - ey
				local dist = math.sqrt(dx * dx + dy * dy)
				if dist <= eff_r then
					local falloff = 1.0 - (dist / eff_r) * 0.65
					c.hp = c.hp - damage * falloff
					c.damage = c.damage + damage * falloff
					damaged = true
					if c.hp <= 0 then
						c.hp = 0
						c.alive = false
						mod.alive_chunks = mod.alive_chunks - 1
						table.insert(result.destroyed, c)
						for oy = -1, 1 do
							for ox = -1, 1 do
								if ox ~= 0 or oy ~= 0 then
									mark_chipped(mod, sx + ox, sy + oy, chip_rotation(ox, oy))
								end
							end
						end
					end
				end
			end
		end
	end

	result.damaged = damaged
	if damaged and not M.check_integrity(mod) then
		result.collapsed = true
		mod.alive = false
		for sy = 1, M.SUB_N do
			for sx = 1, M.SUB_N do
				local c = mod.chunks[sy][sx]
				if c and c.alive then
					c.alive = false
					mod.alive_chunks = mod.alive_chunks - 1
					table.insert(result.destroyed, c)
				end
			end
		end
	end
	return result
end

function M.check_integrity(mod)
	local ratio = mod.initial_chunks > 0 and (mod.alive_chunks / mod.initial_chunks) or 0
	if mod.kind == "monolith" then
		if ratio < 0.30 then return false end
		local empty_run = 0
		for sy = 1, M.SUB_N do
			local row_alive = false
			for sx = 1, M.SUB_N do
				local c = mod.chunks[sy][sx]
				if c and c.alive then
					row_alive = true
					break
				end
			end
			if row_alive then
				empty_run = 0
			else
				empty_run = empty_run + 1
				if empty_run >= 2 then return false end
			end
		end
		return true
	elseif mod.kind == "room" then
		if ratio < 0.40 then return false end
		local left_intact, right_intact = true, true
		for sy = 1, M.SUB_N do
			local l = mod.chunks[sy][1]
			local r = mod.chunks[sy][M.SUB_N]
			if not (l and l.alive) then left_intact = false end
			if not (r and r.alive) then right_intact = false end
		end
		return left_intact or right_intact
	end
	return true
end

-- The central floor chunks under the unit. Two or more missing means the unit
-- drops into the room below (or into the void in the lab).
function M.floor_broken(mod)
	if mod.kind ~= "room" then return false end
	local missing = 0
	for sx = 2, M.SUB_N - 1 do
		local c = mod.chunks[1][sx]
		if not (c and c.alive) then missing = missing + 1 end
	end
	return missing >= 2
end

return M
