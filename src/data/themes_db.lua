-- The six skies: light, colours of the air, clouds, what flies in it, music.
-- sky_a, sky_b, sky_c: the top, the horizon and the depth under the islands; sun_disc[4]: its size; sun_at: where it is on the screen and how strong its rays are;
-- amb_sky[4]: a lamp by the camera; cloud_lit, cloud_dim: the bright and the dark side of the clouds.
local function c(h, k) k = k or 1 return { tonumber(h:sub(1, 2), 16) / 255 * k, tonumber(h:sub(3, 4), 16) / 255 * k, tonumber(h:sub(5, 6), 16) / 255 * k, 1 } end
local function w(v, q) v[4] = q return v end
local M = { list = {} }
local function add(id, t)
	M[id] = { id = id, sun_dir = t.sun or { -0.42, 0.66, 0.62 }, sun_color = t.light or { 1, 0.95, 0.84 }, back = c(t.b), sky_top = c(t.top or t.a), sky_mid = c(t.mid or t.b), amb_sky = w(c(t.amb or "b8d0ff"), t.lamp or 0.24), amb_ground = c(t.ground or "a89880"),
		sky_a = c(t.a), sky_b = c(t.b), sky_c = c(t.c), sun_disc = w(c(t.disc or "fff0b8", t.shine or 1), t.size or 0.055), sun_at = { t.at and t.at[1] or 0.25, t.at and t.at[2] or 0.80, t.rays or 1, 0 },
		cloud_lit = c(t.lit), cloud_dim = c(t.dim), stars = t.stars or 0, aurora = t.aurora or 0, horizon = t.horizon or 0.40, storm = t.storm, air = t.air, music = t.music, isle = t.isle, far = t.far, bird = c(t.bird or "ffffff") }
	M.list[#M.list + 1] = id
end
add("meadow", { a = "1a63d8", b = "a9e0ff", c = "e4f5ff", isle = "i_meadow", disc = "fff2c4", lit = "fffaf0", dim = "8fb0ec", air = "air_leaf", music = "battle", far = { "f_meadow", "i_meadow" } })
add("dunes", { a = "d8582e", b = "ffd18a", c = "fff0c8", isle = "i_dunes", light = { 1, 0.88, 0.68 }, disc = "ffe48a", size = 0.095, at = { 0.27, 0.60 }, lit = "fff0cc", dim = "dc8a78", ground = "c89a68", air = "air_sand", music = "battle", far = { "f_dunes", "i_dunes" } })
add("frost", { a = "2a46b4", b = "b4dcff", c = "eef7ff", isle = "i_frost", light = { 1, 0.95, 0.94 }, disc = "ffffff", size = 0.045, at = { 0.30, 0.74 }, rays = 0.6, lit = "ffffff", dim = "8aa6e8", aurora = 0.42, amb = "c0d4ff", ground = "8ab0e0", air = "air_snow", music = "dark", far = { "f_frost", "i_frost" } })
add("ember", { a = "2c1238", b = "f0683a", c = "ffb050", isle = "i_ember", light = { 1, 0.82, 0.64 }, disc = "ffb45a", size = 0.13, at = { 0.32, 0.47 }, lit = "ff9a62", dim = "5a2848", amb = "d8a0a0", lamp = 0.30, ground = "d0703a", bird = "5a3040", air = "air_ember", music = "dark", stars = 0.5, far = { "f_ember", "i_ember" } })
add("glow", { a = "0c0a3c", b = "5846c0", c = "a666dc", isle = "i_glow", light = { 0.84, 0.86, 1 }, disc = "dfe6ff", shine = 0.85, size = 0.085, at = { 0.24, 0.78 }, rays = 0.35, lit = "b9a4ff", dim = "33267e", aurora = 0.34, amb = "a0a0ff", lamp = 0.36, ground = "6a58b8", bird = "a8b0ff", air = "air_soul", music = "neon", stars = 1, far = { "f_glow", "i_glow" } })
add("storm", { a = "141d44", b = "6d88c2", c = "a6bbe2", isle = "i_storm", light = { 0.94, 0.96, 1 }, disc = "cfdcff", shine = 0.55, size = 0.035, at = { 0.28, 0.80 }, rays = 1.4, lit = "b4c2e6", dim = "35426e", storm = true, amb = "a8b8f0", lamp = 0.32, ground = "68789c", bird = "3a4468", air = "air_rain", music = "neon", far = { "f_storm", "i_storm" } })
return M
