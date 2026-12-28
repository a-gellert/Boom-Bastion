-- The crew: every beast has its own shell and its own trick, a touch while the shell flies.
-- rarity: 1 common, 2 rare, 3 epic, 4 legendary; hp, dmg: level 1; from: the campaign level from which its cards drop.
-- shot: speed (share of the full strength), g (share of the gravity), n and fan (several at once), r blast radius, unit: harm to the crew as a share of dmg,
--       wall: harm to the blocks as a share of dmg, knock: how hard it throws, and what is special (see src/sim/shots.lua).
local M = {}
M.list = {
	{ key = "walrus", rarity = 1, hp = 150, dmg = 78, from = 0, color = "5aa7ff", shot = { ball = "bomb", r = 1.7, unit = 0.8, wall = 1.0, knock = 7, trick = "burst" } },
	{ key = "hedgehog", rarity = 1, hp = 115, dmg = 34, from = 0, color = "ffb04a", shot = { ball = "needle", n = 3, fan = 6.5, speed = 1.04, r = 0.8, unit = 1.0, wall = 1.0, knock = 3, trick = "dive" } },
	{ key = "owl", rarity = 1, hp = 100, dmg = 74, from = 0, color = "c9a06a", shot = { ball = "dart", speed = 1.45, g = 0.35, r = 0.45, unit = 1.0, wall = 0.75, pierce = 1, keep = 0.8, crit = 1.6, knock = 4, trick = "dash" } },
	{ key = "mole", rarity = 1, hp = 130, dmg = 66, from = 2, color = "8a78c8", shot = { ball = "drill", speed = 1.05, r = 1.25, unit = 0.9, wall = 0.95, pierce = 3, keep = 0.92, inside = true, knock = 5, trick = "dive" } },
	{ key = "hen", rarity = 1, hp = 120, dmg = 62, from = 4, color = "fff0c0", shot = { ball = "egg", r = 1.3, unit = 0.9, wall = 0.9, knock = 5, trick = "chicks", chicks = 4, share = 0.42 } },
	{ key = "frog", rarity = 1, hp = 125, dmg = 46, from = 7, color = "7fe05a", shot = { ball = "bubble", r = 1.25, unit = 0.9, wall = 0.9, bounces = 3, knock = 6, trick = "hop" } },

	{ key = "fox", rarity = 2, hp = 120, dmg = 50, from = 5, color = "ff7a2a", shot = { ball = "bottle", r = 1.5, unit = 0.8, wall = 0.7, fire = 3, knock = 3, trick = "rain" } },
	{ key = "bear", rarity = 2, hp = 230, dmg = 96, from = 8, color = "a8683a", armor = 0.25, shot = { ball = "barrel", speed = 0.92, g = 1.15, r = 1.95, unit = 0.8, wall = 1.0, roll = 2.2, knock = 9, trick = "drop" } },
	{ key = "penguin", rarity = 2, hp = 130, dmg = 48, from = 10, color = "8fe4ff", shot = { ball = "snow", r = 1.6, unit = 0.7, wall = 0.8, ice = 1, brittle = 1.5, knock = 3, trick = "hail" } },
	{ key = "beaver", rarity = 2, hp = 150, dmg = 58, from = 12, color = "c8803a", fix = 0.22, shot = { ball = "log", speed = 0.98, r = 1.2, unit = 0.9, wall = 1.1, shove = 8, knock = 11, trick = "spin" } },
	{ key = "raccoon", rarity = 2, hp = 125, dmg = 128, from = 15, color = "9aa4bc", shot = { ball = "sticky", r = 2.0, unit = 0.8, wall = 1.0, stick = true, knock = 8, trick = "drop" } },

	{ key = "ram", rarity = 3, hp = 145, dmg = 70, from = 20, color = "ffe04a", shot = { ball = "spark", r = 0.9, unit = 1.0, wall = 0.9, column = 4, knock = 4, trick = "strike" } },
	{ key = "rabbit", rarity = 3, hp = 120, dmg = 88, from = 24, color = "ff96b8", shot = { ball = "rocket", speed = 0.95, g = 0.7, r = 1.6, unit = 0.9, wall = 1.0, knock = 7, trick = "steer" } },
	{ key = "turtle", rarity = 3, hp = 200, dmg = 52, from = 28, color = "4fc88a", cure = 0.12, shot = { ball = "shell", speed = 1.0, r = 0.9, unit = 1.1, wall = 0.95, pierce = 2, keep = 0.85, back = true, knock = 6, trick = "turn" } },
	{ key = "bat", rarity = 3, hp = 125, dmg = 62, from = 34, color = "b06aff", drain = 0.5, shot = { ball = "wave", speed = 1.15, g = 0.45, r = 0.8, unit = 1.15, wall = 0, ghost = true, knock = 5, trick = "ring" } },

	{ key = "cat", rarity = 4, hp = 150, dmg = 54, from = 38, color = "ff5a6a", shot = { ball = "flare", r = 0.7, unit = 0.9, wall = 1.0, squad = 5, knock = 6, trick = "strike" } },
	{ key = "octopus", rarity = 4, hp = 160, dmg = 84, from = 44, color = "ff6ad8", shot = { ball = "void", r = 2.4, unit = 0.8, wall = 1.0, hole = 1.0, knock = -9, trick = "burst" } },
	{ key = "dragon", rarity = 4, hp = 170, dmg = 80, from = 50, color = "ff4a2a", shot = { ball = "meteor", speed = 1.0, r = 1.9, unit = 0.9, wall = 1.0, fire = 3, knock = 7, trick = "napalm" } },
}
M.by_key = {}
for i, h in ipairs(M.list) do M.by_key[h.key] = h h.n = i end
M.GROWTH = 1.10
M.MAX_LEVEL = 10
--- What comes with the level: a wider blast (src/sim/shots.lua), a second shot without rest once a battle (src/sim/battle.lua, twice).
M.PERKS = { { level = 5, key = "perk_5" }, { level = 8, key = "perk_8" } }
function M.stats(key, level)
	local h = M.by_key[key]
	local k = M.GROWTH ^ ((level or 1) - 1)
	return { hp = math.floor(h.hp * k + 0.5), dmg = math.floor(h.dmg * k + 0.5) }
end
function M.power(key, level)
	local h = M.by_key[key]
	local s = M.stats(key, level)
	local shot = h.shot
	local worth = s.dmg * (shot.n and shot.n * 0.62 or 1) * (shot.squad and 2.2 or 1)
	return math.floor(s.hp * 0.28 + worth * 0.75 * (1 + 0.08 * (h.rarity - 1)) + 0.5)
end
return M
