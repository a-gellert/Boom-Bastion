-- Numbers of the economy in one place: cards, crystal, chests, raids, tasks, the shop.
-- tools/sky/test_meta.lua plays weeks with these numbers and checks that nobody gets stuck.
local M = {}
local floor = math.floor
local function round(v) if v < 100 then return floor(v / 5 + 0.5) * 5 elseif v < 1000 then return floor(v / 10 + 0.5) * 10 end return floor(v / 50 + 0.5) * 50 end

-- the crew --------------------------------------------------------------------------------------------------------------
M.STARTERS = { "walrus", "hedgehog", "owl" }
M.UNLOCK = { 5, 8, 10, 12 }                              -- cards that open a legendary beast (the others join on the map)
M.COPIES = { 2, 4, 8, 14, 22, 34, 50, 72, 100 }          -- cards from level n to n + 1
M.COPY_K = { 1, 0.6, 0.35, 0.15 }
M.GOLD = { 40, 90, 180, 340, 600, 1000, 1600, 2500, 3800 }
M.GOLD_K = { 1, 1.25, 1.6, 2.1 }
function M.copies(rarity, level) local n = M.COPIES[level] return n and math.max(1, floor(n * M.COPY_K[rarity] + 0.5)) end
function M.price(rarity, level) local n = M.GOLD[level] return n and round(n * M.GOLD_K[rarity]) end
M.CARD_GOLD = { 12, 35, 110, 450 }                       -- a card of a beast with the last level turns into gold

-- the crystal: carries the island. Level: lift, columns of the shelter, places of the crew, health of the heart (share)
M.CRYSTAL = {
	{ lift = 30, w = 6, crew = 3, gold = 0 }, { lift = 40, w = 6, crew = 3, gold = 100 }, { lift = 50, w = 6, crew = 4, gold = 280 }, { lift = 62, w = 7, crew = 4, gold = 550 }, { lift = 74, w = 7, crew = 4, gold = 950 },
	{ lift = 86, w = 7, crew = 5, gold = 1500 }, { lift = 98, w = 8, crew = 5, gold = 2600 }, { lift = 112, w = 8, crew = 5, gold = 4500 }, { lift = 126, w = 8, crew = 5, gold = 7500 }, { lift = 142, w = 8, crew = 5, gold = 12000 },
}
M.HEART_K = 0.13                                         -- each level of the crystal: more health of the heart
M.ROWS = 8                                               -- the shelter is not higher
-- materials and gears: gold for a level
M.BLOCK_GOLD = { 60, 130, 260, 480, 850, 1400, 2200, 3400, 5200 }
M.BLOCK_K = { wood = 0.8, stone = 1, steel = 1.3, rubber = 1, medbay = 0.8, turret = 0.9, workshop = 0.8, dome = 1, banner = 0.6, powder = 0.8, magnet = 1 }
function M.block_price(key, level) local n = M.BLOCK_GOLD[level] return n and round(n * (M.BLOCK_K[key] or 1)) end
--- One more piece of a material when `have` are owned already.
function M.piece(b, have) return round(b.price + b.more * math.max(0, have - (M.START_BLOCKS[b.key] or 0))) end
M.START_BLOCKS = { wood = 14, stone = 4 }
M.START_ROWS = { "......", ".wwww.", ".w..w.", "swH.ws" }  -- the first shelter, the crew stands on 1..3
M.START_CREW = { { 5, 4 }, { 4, 1 }, { 2, 4 } }          -- column, row

-- battles --------------------------------------------------------------------------------------------------------------------
function M.battle_gold(n, won) local g = 26 + 5.5 * n return floor(won and g or g * 0.30) end   -- n: the level of the campaign reached
M.AGAIN = 0.35                                           -- a level that was passed before gives this share
M.FIRST = 1.6                                            -- the first victory gives more

-- chests: open at once, no waiting. stacks: different beasts; cards: of a common one in a stack; _a: more with every sky --------
M.CHESTS = {
	{ id = "wood", gold = { 25, 45 }, gold_a = 14, stacks = 2, cards = 2, cards_a = 0.6, odds = { 76, 21, 3, 0 } },
	{ id = "silver", gold = { 60, 100 }, gold_a = 30, stacks = 3, cards = 3, cards_a = 1.0, odds = { 62, 30, 7.5, 0.5 }, sure = 2 },
	{ id = "gold", gold = { 160, 240 }, gold_a = 70, stacks = 4, cards = 6, cards_a = 1.9, odds = { 50, 33, 14, 3 }, sure = 2, gems = { 3, 6 } },
	{ id = "mythic", gold = { 420, 600 }, gold_a = 170, stacks = 5, cards = 11, cards_a = 3.4, odds = { 34, 34, 24, 8 }, sure = 3, gems = { 10, 20 } },
}
M.CARD_K = { 1, 0.5, 0.24, 0.10 }
M.PITY = 7                                               -- a legendary card at least in every eighth golden or mythic chest
M.FREE_EVERY = 4 * 3600
M.by_chest = {}
for i, c in ipairs(M.CHESTS) do M.by_chest[c.id] = i end

-- stars of a sky: at 10, 20 and 30 stars
M.STARS = { { 10, { "chest", 2 } }, { 20, { "gems", 20 } }, { 30, { "chest", 4 } } }

-- raids: trophies and a weekly league ---------------------------------------------------------------------------------------
M.RAID_FROM = 6                                          -- opens after this level
M.RAID_WIN, M.RAID_LOSE = 25, -14
M.RAID_CHESTS = 5                                        -- so many victories a day bring a chest
M.RAID_CYCLE = { 1, 2, 1, 2, 3 }
M.LEAGUES = {
	{ id = "lg1", at = 0 }, { id = "lg2", at = 200, gold = 400, gems = 10 }, { id = "lg3", at = 500, gold = 900, gems = 20 },
	{ id = "lg4", at = 900, gold = 1800, gems = 30 }, { id = "lg5", at = 1400, gold = 3200, gems = 50 }, { id = "lg6", at = 2000, gold = 6000, gems = 100 },
}
M.WEEK_POINTS, M.WEEK_LOSE = 10, 3
M.WEEK_STEPS = { { 20, "gold", 150 }, { 50, "chest", 2 }, { 90, "gems", 10 }, { 140, "chest", 3 }, { 200, "gems", 20 }, { 280, "wild", 3, 3 }, { 380, "chest", 4 } }

-- the expedition: seven battles, a gift to choose after every one -------------------------------------------------------------
M.TRIP_FROM = 14
M.TRIP_LEN = 7
M.TRIP_GEMS = 30                                         -- one more try on the same day
M.TRIP_PRIZES = { { "gold", 60 }, { "gold", 90 }, { "chest", 1 }, { "gold", 140 }, { "chest", 2 }, { "gems", 10 }, { "chest", 3 } }
M.PERKS = {
	{ key = "atk", icon = "s_sword", v = 20 }, { key = "hp", icon = "s_heart", v = 25 }, { key = "wall", icon = "s_shield", v = 30 }, { key = "core", icon = "b_heart", v = 40 }, { key = "rage", icon = "s_fire", v = 50, max = 2 },
	{ key = "line", icon = "s_drag", v = 60, max = 2 }, { key = "calm", icon = "s_wind", max = 1 }, { key = "sky", icon = "i_gift", max = 2 }, { key = "gold", icon = "i_gold", v = 50, max = 2 }, { key = "weak", icon = "s_ice", v = 15 },
}
M.by_perk = {}
for _, p in ipairs(M.PERKS) do M.by_perk[p.key] = p end

-- tasks -------------------------------------------------------------------------------------------------------------------------
M.DAILY = {
	{ key = "battle", n = 4 }, { key = "win", n = 3 }, { key = "ko", n = 8 }, { key = "salvo", n = 2 }, { key = "trick", n = 6 }, { key = "blocks", n = 25 },
	{ key = "sink", n = 2 }, { key = "upgrade", n = 1 }, { key = "raid", n = 2, from = 6 }, { key = "build", n = 1 }, { key = "stars", n = 3 },
}
M.WEEKLY = { { key = "win", n = 15 }, { key = "ko", n = 50 }, { key = "blocks", n = 200 }, { key = "raid", n = 10, from = 6 }, { key = "trick", n = 40 }, { key = "sink", n = 8 } }
M.DAILY_GEMS, M.WEEKLY_GEMS = 5, 20
M.DAILY_ALL = { "chest", 2 }
M.LOGIN = { { "gold", 100 }, { "gems", 10 }, { "chest", 2 }, { "gold", 300 }, { "gems", 20 }, { "wild", 2, 6 }, { "chest", 3 } } -- grows by a quarter every week, up to twice
M.ACHIEVEMENTS = {
	{ id = "win_1", key = "win", n = 1, gems = 5 }, { id = "win_25", key = "win", n = 25, gems = 15 }, { id = "win_100", key = "win", n = 100, gems = 40 },
	{ id = "ko_50", key = "ko", n = 50, gems = 10 }, { id = "ko_500", key = "ko", n = 500, gems = 40 }, { id = "blocks_100", key = "blocks", n = 100, gems = 10 }, { id = "blocks_2000", key = "blocks", n = 2000, gems = 40 },
	{ id = "sink_5", key = "sink", n = 5, gems = 10 }, { id = "sink_50", key = "sink", n = 50, gems = 30 }, { id = "trick_100", key = "trick", n = 100, gems = 20 }, { id = "fallen_20", key = "fallen", n = 20, gems = 20 },
	{ id = "crew_8", key = "crew", n = 8, gems = 15 }, { id = "crew_18", key = "crew", n = 18, gems = 100 }, { id = "level_5", key = "top_level", n = 5, gems = 15 }, { id = "level_10", key = "top_level", n = 10, gems = 60 },
	{ id = "map_20", key = "map", n = 20, gems = 20 }, { id = "map_60", key = "map", n = 60, gems = 100 }, { id = "stars_60", key = "all_stars", n = 60, gems = 30 }, { id = "stars_180", key = "all_stars", n = 180, gems = 120 },
	{ id = "trip_7", key = "trip", n = 1, gems = 30 }, { id = "league_4", key = "league", n = 4, gems = 30 }, { id = "crystal_10", key = "crystal", n = 10, gems = 60 },
}

-- the shop ------------------------------------------------------------------------------------------------------------------------
M.OFFER_K = { 1.6, 1.5, 1.5, 1.6 }
M.OFFER_N = { 8, 5, 3, 1 }
M.GEM_GOLD = { { 30, 600 }, { 100, 2400 }, { 300, 8500 } }
M.GEM_CHEST = { { 2, 25 }, { 3, 60 }, { 4, 150 } }
-- products: once = bought for good. The same ids are in webres/web/playgama-bridge-config.json and in the console of the portal.
M.PRODUCTS = {
	{ id = "starter", yan = 99, once = true, items = { { "hero", "ram" }, { "gems", 150 }, { "gold", 2000 } }, till = 30 },
	{ id = "noads", yan = 199, once = true, items = { { "noads" }, { "gems", 100 } } },
	{ id = "legend", yan = 499, once = true, items = { { "hero", "cat" }, { "wild", 4, 5 }, { "gems", 400 } } },
	{ id = "gems_s", yan = 79, items = { { "gems", 150 } } },
	{ id = "gems_m", yan = 249, items = { { "gems", 550 } } },
	{ id = "gems_l", yan = 749, items = { { "gems", 2000 } } },
}
M.iap_by = {}
for _, p in ipairs(M.PRODUCTS) do M.iap_by[p.id] = p end
return M
