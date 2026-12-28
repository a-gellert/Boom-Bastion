-- The languages: same keys, same %s, every key used in the code exists.   luajit tools/sky/check_lang.lua
package.path = "./?.lua;" .. package.path
local ru = dofile("src/data/lang/ru.lua")
local bad = 0
local function err(s) bad = bad + 1 print(s) end
-- the order is free: "10%%" is "%%10" in Turkish
local function marks(s) local t = {} for m in s:gmatch("%%.") do t[#t + 1] = m end table.sort(t) return (table.concat(t):gsub("%%[^s%%]", "")) end
for _, c in ipairs({ "en", "tr", "es", "pt", "de" }) do
	local d = dofile("src/data/lang/" .. c .. ".lua")
	local miss = 0
	for k, v in pairs(ru) do
		if not d[k] then miss = miss + 1 if miss <= 5 then err(c .. ": no " .. k) end
		elseif marks(v) ~= marks(d[k]) then err(c .. ": marks of " .. k) end
	end
	if miss > 5 then err(c .. ": " .. miss .. " keys are missing") end
	for k in pairs(d) do if not ru[k] then err(c .. ": extra " .. k) end end
end
local need = {}
local function use(k, f) need[k] = f end
local all = ""
for _, f in ipairs({ "app/main.script", "src/ui/hud.lua", "src/ui/pages.lua", "src/ui/popups.lua", "src/ui/parts.lua", "src/game/lessons.lua", "src/game/workshop.lua" }) do
	local s = io.open(f):read("*a")
	all = all .. s
	for k in s:gmatch('[^%w_]t%("([%w_]+)"[%),]') do use(k, f) end
end
local E = require("src.data.economy_db")
for _, h in ipairs(require("src.data.crew_db").list) do use("h_" .. h.key, "crew") use("a_" .. h.key, "crew") use("k_" .. h.key, "crew") end
for _, b in ipairs(require("src.data.blocks_db").list) do use("b_" .. b.key, "block") if b.kind ~= "heart" then use("bd_" .. b.key, "block") end end
for _, s in ipairs(require("src.data.levels_db").SKIES) do use("sky_" .. s, "sky") use("i_" .. s, "look") end
for _, p in ipairs(E.PRODUCTS) do use("p_" .. p.id, "product") end
for _, c in ipairs(E.CHESTS) do use("chest_" .. c.id, "chest") end
for _, p in ipairs(E.PERKS) do use("perk_" .. p.key, "perk") end
for _, p in ipairs(require("src.data.crew_db").PERKS) do use(p.key, "perk") end
for i = 1, 6 do use("league_" .. i, "league") end
for i = 1, 4 do use("rar_" .. i, "rarity") end
for i = 1, 3 do use("raid_" .. i, "raid") end
for i = 1, 40 do use("name_" .. i, "name") end
for i = 1, 8 do use("hint_" .. i, "hint") end
for _, l in ipairs({ E.DAILY, E.WEEKLY }) do for _, q in ipairs(l) do use("q_" .. q.key, "task") end end
for _, a in ipairs(E.ACHIEVEMENTS) do use("ach_" .. a.id, "achievement") end
for _, k in ipairs({ "pull", "let", "power", "who", "trick", "heart", "salvo", "salvo_go", "build_put", "build_red", "build_done" }) do use("lesson_" .. k, "lesson") end
for _, k in ipairs({ "timber", "splash", "miss", "ring_x2", "ring_x3", "ring_fire", "ring_giant", "ring_fast", "gift_heal", "gift_coins", "gift_rage", "gift_fix" }) do use("w_" .. k, "word") end
for _, k in ipairs({ "win", "alive", "sink", "crew", "heart", "ring", "fast" }) do use("goal_" .. k, "goal") end
for _, k in ipairs({ "ring", "gift", "rock", "vent", "cloud", "gate" }) do use("sky_t_" .. k, "sky") end
for _, k in ipairs({ "shop", "crew", "home", "raids", "tasks" }) do use("tab_" .. k, "tab") end
for _, k in ipairs({ "undo", "wizard", "clear" }) do use("tool_" .. k, "tool") end
for _, k in ipairs({ "sound", "music", "shake" }) do use("set_" .. k, "settings") end
for _, k in ipairs({ "news_raids", "news_trip", "is_frozen", "is_tired", "player_1", "player_2", "player_1_won", "player_2_won", "no_gold", "no_cards", "buy_cancel", "buy_none", "heart_foe", "heart_own" }) do use(k, "code") end
for k, f in pairs(need) do if not ru[k] then err(f .. ": unknown key " .. k) end end
local n = 0
for k in pairs(ru) do n = n + 1 if not need[k] and not all:find('"' .. k .. '"', 1, true) then err("not used: " .. k) end end
print(n .. " keys, " .. bad .. " errors")
os.exit(bad == 0 and 0 or 1)
