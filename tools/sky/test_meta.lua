-- Rules around the battles: cards, chests, the shelter, stars, raids, the expedition, tasks, the shop, saves.
--   luajit tools/sky/test_meta.lua            How a whole campaign goes: tools/sky/balance.py
package.path = "./?.lua;" .. package.path
local H = require("src.data.crew_db")
local B = require("src.data.blocks_db")
local E = require("src.data.economy_db")
local levels = require("src.data.levels_db")
local lay = require("src.data.layouts_db")
local P = require("src.meta.profile")
local clock = require("src.meta.clock")
local crew, isle, war, pr, shop, rewards = require("src.meta.crew"), require("src.meta.island"), require("src.meta.war"), require("src.meta.progress"), require("src.meta.shop"), require("src.meta.rewards")
local Battle = require("src.sim.battle")
local R = require("src.sim.rng")
local bad, n = 0, 0
local function ok(v, name) n = n + 1 if not v then bad = bad + 1 print("FAIL " .. name) end return v end
local T = 1798000000 -- December 2026
clock.source = function() return T end
local function fresh(seed) P.data = P.defaults() P.data.born = T P.data.seed = seed or 77 pr.tasks_turn() pr.week_turn() return P.data end
local WON = { kos = 3, blocks = 9, salvo = 1, tricks = 2, fallen = 1, rings = 1, coins = 2, rounds = 3, lost = 0, heart = 1, how = "heart" }

-- ================================================================ the data
local from = {}
for i = 1, 60 do for _, q in ipairs(levels.gives[i] or {}) do
	if q[1] == "hero" then ok(H.by_key[q[2]] and not from[q[2]], "hero of level " .. i) from[q[2]] = i ok(H.by_key[q[2]].from == i, q[2] .. ": from is " .. H.by_key[q[2]].from .. ", the map gives it at " .. i) end
	if q[1] == "block" then ok(B.by_key[q[2]] ~= nil, "block of level " .. i) end
end end
for _, h in ipairs(H.list) do
	local start = false for _, k in ipairs(E.STARTERS) do if k == h.key then start = true end end
	ok(start or from[h.key] or h.rarity == 4, h.key .. " can be got")
end
for _, c in ipairs(E.CHESTS) do local s = 0 for _, o in ipairs(c.odds) do s = s + o end ok(math.abs(s - 100) < 1e-6, c.id .. " odds") end
for i = 1, 60 do
	local q = levels.get(i)
	ok(#q.crew >= 1 and #q.rows >= 2 and #q.goals == 2, "level " .. i)
	for _, u in ipairs(q.crew) do ok(H.by_key[u.key] and u.c >= 1 and u.c <= q.w, "crew of level " .. i) end
end

-- ================================================================ the crew
local d = fresh()
ok(crew.total() == 3 and #d.crew == 3, "three beasts at the start")
ok(not crew.upgrade("walrus"), "no cards, no upgrade")
d.gold, d.cards.walrus = 1000, 1 d.wild[1] = 1
ok(crew.upgrade("walrus") and crew.level("walrus") == 2 and d.wild[1] == 0 and crew.cards("walrus") == 0 and d.gold == 960, "a card of choice helps")
d.gold, d.cards.walrus = 0, 99 local r, why = crew.upgrade("walrus") ok(not r and why == "gold", "no gold")
d.map = 0 d.cards.dragon = 50 r, why = crew.can("dragon") ok(not r and why == "map", "a beast of a later sky")
d.lv.walrus = H.MAX_LEVEL ok(crew.give("walrus", 2).gold == 24 and d.gold == 24, "cards over the last level are gold")
ok(crew.join("mole").new and crew.join("mole").cards == 10, "joins once, then cards")

-- ================================================================ the shelter
d = fresh()
local s = isle.load()
ok(s.w == 6 and #s.crew == 3 and isle.weight(s) <= isle.lift(), "the first shelter")
local _, loose, lean = isle.wrong(s) ok(loose == 0 and not lean, "stands")
isle.put(s, 1, 6, "wood") _, loose = isle.wrong(s) ok(loose == 1, "a block in the air is seen")
ok(isle.fix(s) == "loose" and select(2, isle.wrong(s)) == 0 and not isle.at(s, 1, 6), "and goes back")
local heart for k, v in pairs(s.g) do if v == "heart" then heart = k end end
s.g[heart] = nil ok(isle.fix(s) == "heart", "a heart is put in")
d.gold = 500 local own = d.own.wood ok(isle.buy("wood") and d.own.wood == own + 1 and d.gold == 460, "one more piece") ok(isle.piece_price("wood") > 40 - 1, "the price")
ok(not isle.buy("dome"), "closed until its level")
ok(isle.raise("wood") and isle.block_level("wood") == 2, "stronger wood")
d.gold = 1e6 for i = 2, #E.CRYSTAL do ok(isle.raise_crystal(), "crystal " .. i) end ok(not isle.raise_crystal() and isle.places() == 5 and isle.width() == 8, "the last crystal")
s = isle.load() ok(s.w == 8 and loose ~= nil and select(2, isle.wrong(s)) == 0, "a wider island keeps the shelter")
-- the wizard never builds what falls, whatever there is in the store
local rng = R.new(5)
for i = 1, 120 do
	d = fresh(i)
	d.map, d.crystal = rng:int(0, 60), rng:int(1, 10)
	for _, b in ipairs(B.list) do if b.kind ~= "heart" and isle.open(b) then d.own[b.key] = rng:int(0, b.max or 30) d.bl[b.key] = rng:int(1, B.MAX_LEVEL) end end
	for _, h in ipairs(H.list) do if rng:chance(0.5) then d.lv[h.key] = rng:int(1, 10) end end
	local q = isle.auto(isle.load(), rng:int(1, 6))
	local _, l, le = isle.wrong(q)
	local hearts = 0 for _, k in pairs(q.g) do if k == "heart" then hearts = hearts + 1 end end
	local where, twice = {}, false for _, u in ipairs(q.crew) do local k = u[2] .. "," .. u[3] if where[k] or q.g[k] then twice = true end where[k] = true end
	ok(l == 0 and not le and hearts == 1 and isle.weight(q) <= isle.lift() and not twice, "wizard " .. i .. ": loose " .. l .. " hearts " .. hearts .. " weight " .. isle.weight(q) .. "/" .. isle.lift())
	for k, v in pairs(isle.used(q)) do if k ~= "heart" then ok(v <= (d.own[k] or 0), "wizard uses what is not there: " .. k) end end
	ok(#q.crew == math.min(isle.places(), crew.total()), "wizard " .. i .. ": crew " .. #q.crew)
	isle.save(q) local z = isle.load() ok(isle.weight(z) == isle.weight(q) and #z.crew == #q.crew, "saved and read again")
	isle.strongest() z = isle.load() ok(#z.crew == math.min(isle.places(), crew.total()), "the strongest")
end
-- anything the hand can do is repaired
for i = 1, 150 do
	d = fresh(i) d.crystal = rng:int(1, 10) d.own.wood, d.own.stone, d.own.steel = 60, 60, 60
	s = isle.load()
	for _ = 1, 25 do local c, r2 = rng:int(1, s.w), rng:int(1, E.ROWS) if s.g[c .. "," .. r2] ~= "heart" then isle.put(s, c, r2, ({ "wood", "stone", "steel" })[rng:int(1, 3)]) end end
	for _ = 1, 12 do s.g[rng:int(1, s.w) .. "," .. rng:int(1, E.ROWS)] = nil end
	isle.fix(s)
	local _, l, le = isle.wrong(s)
	ok(l == 0 and not le and isle.weight(s) <= isle.lift() and #s.crew == 3, "repaired " .. i .. ": loose " .. l .. " weight " .. isle.weight(s) .. "/" .. isle.lift() .. " crew " .. #s.crew)
end

-- ================================================================ chests: what is promised is true
for k = 1, 4 do for _, map in ipairs({ 0, 24, 60 }) do
	d = fresh(k * 100 + map) d.map = map
	for _, h in ipairs(H.list) do if h.from <= map and h.rarity < 4 then d.lv[h.key] = 1 end end
	local ar = P.sky()
	local ab = rewards.about(k, ar)
	local cnt, all = { 0, 0, 0, 0 }, 0
	for _ = 1, 500 do
		local best = 0
		for _, q in ipairs(rewards.chest(k, ar)) do
			if q[1] == "gold" then ok(q[2] >= ab.gold[1] and q[2] <= ab.gold[2] + 1, "gold of chest " .. k .. ": " .. q[2]) end
			if q[1] == "cards" then local h = H.by_key[q[2]] best = math.max(best, h.rarity) cnt[h.rarity] = cnt[h.rarity] + 1 all = all + 1 ok(h.from <= map or d.lv[h.key], "a beast of a later sky: " .. h.key) end
		end
		if ab.sure then ok(best >= ab.sure, "sure rarity of chest " .. k) end
	end
	for r2 = 1, 4 do ok(cnt[r2] / all * 100 >= ab.odds[r2] * 0.6 - 1, ("chest %d map %d rarity %d: %.1f%% instead of %.1f%%"):format(k, map, r2, cnt[r2] / all * 100, ab.odds[r2])) end
end end

-- ================================================================ the campaign, stars
d = fresh()
local g = d.gold
local out = war.finish(war.level(1), true, WON)
ok(d.map == 1 and out.first and out.gold > 0 and d.gold == g + out.gold and war.stars(1) == 3, "the first victory: " .. war.stars(1) .. " stars")
local again = war.finish(war.level(1), true, WON) ok(d.map == 1 and not again.first and again.gold < out.gold and again.new_stars == 0, "again brings less")
g = d.gold ok(war.double(again) == again.gold * 2 and war.double(again) == 0 and d.gold == g + again.gold * 2, "a video once")
war.finish(war.level(2), false, WON) ok(d.map == 1 and d.lost_at == 2 and d.bad == 1, "a defeat")
local k1 = war.level(2).sides[2].k war.finish(war.level(2), false, WON) war.finish(war.level(2), false, WON) ok(war.level(2).sides[2].k < k1, "weaker after defeats")
for i = 1, 10 do d.stars[tostring(i)] = 7 end
ok(war.sky_stars(1) == 30 and pr.star_take(1, 3, 30) and not pr.star_take(1, 3, 30), "prizes for the stars once")
for i = 1, 60 do d.map = i - 1 local c = war.level(i) local b = Battle.new(c) ok(#b.units >= 4 and b.sides[2].heart, "battle of level " .. i) end

-- ================================================================ raids and the week
d = fresh() d.map = 20
ok(#war.raids() == 3, "three to choose from")
for k = 0, 60 do
	P.data.map, P.data.raid.all = k, k * 7
	local a = war.raids()
	local f = function(q) return table.concat(q.side.rows, "/") end
	ok(f(a[1]) ~= f(a[2]) and f(a[2]) ~= f(a[3]) and f(a[1]) ~= f(a[3]) and a[1].name ~= a[2].name and a[2].name ~= a[3].name, "three different raids, map " .. k)
end
for i = 1, 3 do ok(Battle.new(war.raid(i)).sides[2].heart ~= nil, "raid " .. i) end
out = war.finish(war.raid(2), true, WON) ok(d.cups == 25 and out.prize and out.points == 13, "cups and points " .. out.points)
for _ = 1, 4 do war.finish(war.raid(1), true, WON) end ok(war.finish(war.raid(1), true, WON).prize == nil, "five chests a day")
d.cups, d.best = 190, 190 out = war.finish(war.raid(3), true, WON) ok(out.league == 2 and d.league == 2, "a league up")
d.cups = 205 war.finish(war.raid(3), false, WON) ok(d.cups == 200, "never under the league")
ok(pr.week_ready() >= 1 and pr.week_take(1) and not pr.week_take(1), "the prize of the week once")
ok(pr.week_points(pr.week_score()) == d.week.points and pr.week_points(pr.week_score() - 100000) == nil, "score of the week")
T = T + 7 * 86400 pr.week_turn() ok(d.week.points == 0 and d.league == 2, "a new week")

-- ================================================================ the expedition
ok(war.trip_free(), "once a day") war.trip_start() ok(not war.trip_free(), "started")
for i = 1, E.TRIP_LEN do
	local c = war.trip()
	ok(c.n == i and Battle.new(c).sides[2].heart, "battle " .. i .. " of the expedition")
	out = war.finish(c, true, WON)
	ok(out.trip == (i == E.TRIP_LEN and "done" or "next"), "step " .. i)
	if i < E.TRIP_LEN then local o = war.trip_offer() ok(#o == 3 and o[1] ~= o[2] and E.by_perk[o[3]], "three gifts") war.trip_pick(o[1]) end
end
ok(not d.trip.on, "the end") T = T + 86400 ok(war.trip_free(), "the next day")
war.trip_start() war.finish(war.trip(), false, WON) ok(not d.trip.on, "a defeat ends it")
for i = 1, 40 do local c = war.duel(i) ok(#c.crews[1] == #c.crews[2] and Battle.new(c), "two players " .. i) end

-- ================================================================ tasks, gifts, achievements
d = fresh()
ok(#d.tasks.daily == 3 and #d.tasks.weekly == 3, "three and three")
for i, q in ipairs(d.tasks.daily) do ok(q.key ~= "raid", "no raids before they open") pr.did(q.key, q.n) ok(pr.task_take(false, i) and not pr.task_take(false, i), "task " .. q.key) end
ok(pr.day_all() == "ready" and pr.day_take() and not pr.day_take(), "all three")
T = T + 86400 pr.tasks_turn() ok(not d.tasks.daily[1].done, "a new day, new tasks")
ok(pr.login_ready() and pr.login_take() and not pr.login_take(), "a gift once a day")
local first = pr.login_prize(1, 0) local later = pr.login_prize(1, 70) ok(later[2] == first[2] * 2, "gifts grow up to twice")
ok(pr.free_left() == 0 and pr.free_take() and not pr.free_take(), "the free chest") T = T + E.FREE_EVERY ok(pr.free_take() ~= nil, "after four hours")
pr.did("win", 1) local got = 0 for _, a in ipairs(pr.ach_new()) do got = got + 1 end ok(got >= 1 and #pr.ach_new() == 0, "an achievement is told once")
g = d.gems ok(pr.ach_take("win_1") and d.gems == g + 5 and not pr.ach_take("win_1"), "its prize once")

-- ================================================================ the shop
d = fresh() ok(#shop.offers() == 3, "three beasts, three offers") d.map = 20 d.lv.fox, d.lv.mole = 1, 1
local of = shop.offers() ok(#of == 4 and of[1].price == 0, "offers of the day")
ok(shop.buy_offer(1) and shop.offers()[1].video and shop.buy_offer(1) and not shop.buy_offer(1), "a free card and one for a video")
d.gold = 1e6 ok(shop.buy_offer(2) and not shop.buy_offer(2), "an offer once")
d.gems = 0 ok(not shop.buy_gold(1) and not shop.buy_chest(1), "no gems") d.gems = 25 ok(shop.buy_chest(1) and d.gems == 0, "a chest for gems")
ok(shop.deliver(E.iap_by.starter) and crew.has("ram") and not shop.deliver(E.iap_by.starter), "a pack once")
ok(shop.deliver(E.iap_by.noads) and d.noads and not shop.offered("noads"), "no ads")
ok(shop.deliver(E.iap_by.gems_s) and shop.deliver(E.iap_by.gems_s), "gems many times")

-- ================================================================ saves
d = fresh() d.lv.nobody = 4 d.gold = -5 d.map = 99 d.crew = { { "walrus", 99, -4 }, { "ghost", 1, 1 }, "x" } d.stars["70"] = 7 d.stars["3"] = 99 d.look = "i_moon" d.own.gold = 5 d.crystal = 40 d.rows = { 1, 2 }
s = P.sane(d)
ok(s and s.lv.nobody == nil and s.gold == 0 and s.map == 60 and #s.crew == 1 and s.stars["70"] == nil and s.stars["3"] == 7 and s.look == "i_meadow" and s.own.gold == nil and s.crystal == #E.CRYSTAL, "a broken save is put right")
P.data = s local z = isle.load() isle.fix(z) ok(select(2, isle.wrong(z)) == 0 and #z.crew == 3, "its shelter stands")
ok(P.sane({ version = 99 }) == nil and P.sane("x") == nil, "someone else's save")
for i = 1, 200 do -- random dirt
	local raw = P.defaults()
	for k in pairs(raw) do if k ~= "version" and rng:chance(0.2) then raw[k] = ({ "x", -1, true, {}, 1e18 })[rng:int(1, 5)] end end
	local fine, q = pcall(P.sane, raw)
	ok(fine and q, "dirt " .. i .. ": " .. tostring(q))
	if fine and q then P.data = q local f2, e = pcall(function() isle.fix(isle.load()) pr.tasks_turn() pr.week_turn() shop.offers() pr.login_ready() war.level(math.min(60, q.map + 1)) end) ok(f2, "dirt " .. i .. " in use: " .. tostring(e)) end
end
print(n .. " checks, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
