-- lua_modules/perks_db.lua
-- Twelve run modifiers, one picked from three cards after every won battle.

local i18n = require("lua_modules.i18n")

local M = {}

local function perk(id, icon, name, desc, apply)
	return {
		id = id,
		icon = icon,
		name = name,
		desc = desc,
		apply = apply,
	}
end

M.LIST = {
	perk("radius", "fx_burst",
		{ en = "WIDE BLAST", ru = "ШИРОКИЙ ВЗРЫВ", pt = "EXPLOSÃO AMPLA", tr = "GENİŞ PATLAMA" },
		{ en = "+25% blast radius", ru = "+25% радиус взрыва", pt = "+25% de raio da explosão", tr = "+%25 patlama yarıçapı" },
		function(run) run.radius = run.radius * 1.25 end),
	perk("wall", "brick_stone_1",
		{ en = "SIEGE POWER", ru = "ОСАДНАЯ МОЩЬ", pt = "PODER DE CERCO", tr = "KUŞATMA GÜCÜ" },
		{ en = "+30% damage to walls", ru = "+30% урон по стенам", pt = "+30% de dano em muros", tr = "Duvarlara +%30 hasar" },
		function(run) run.wall = run.wall * 1.30 end),
	perk("unit", "portrait_sniper",
		{ en = "HUNTER", ru = "ОХОТНИК", pt = "CAÇADOR", tr = "AVCİ" },
		{ en = "+30% damage to units", ru = "+30% урон по юнитам", pt = "+30% de dano em unidades", tr = "Birimlere +%30 hasar" },
		function(run) run.unit = run.unit * 1.30 end),
	perk("crit", "fx_star",
		{ en = "LUCKY SHOT", ru = "УДАЧНЫЙ ВЫСТРЕЛ", pt = "TIRO DE SORTE", tr = "ŞANSLI ATIŞ" },
		{ en = "25% chance of x1.8 damage", ru = "25% шанс урона x1.8", pt = "25% de chance de dano x1.8", tr = "%25 şansla x1.8 hasar" },
		function(run) run.crit = run.crit + 0.25 end),
	perk("crush", "brick_stone_0",
		{ en = "DEMOLISHER", ru = "РАЗРУШИТЕЛЬ", pt = "DEMOLIDOR", tr = "YIKICI" },
		{ en = "Double crush damage", ru = "Двойной урон обрушения", pt = "Dano de esmagamento em dobro", tr = "Ezme hasarı iki kat" },
		function(run) run.crush = run.crush * 2 end),
	perk("pierce", "proj_drill",
		{ en = "ARMOR PIERCER", ru = "БРОНЕБОЙ", pt = "PERFURADOR", tr = "ZIRH DELEN" },
		{ en = "Shots pierce one brick", ru = "Снаряды пробивают кирпич", pt = "Tiros atravessam um tijolo", tr = "Mermiler bir tuğlayı deler" },
		function(run) run.pierce = (run.pierce or 0) + 1 end),
	perk("x2x3", "gate_x2",
		{ en = "GOLDEN MATH", ru = "ЗОЛОТАЯ МАТЕМАТИКА", pt = "MATEMÁTICA DOURADA", tr = "ALTIN MATEMATİK" },
		{ en = "x2 gates split into three", ru = "Ворота x2 делят на три", pt = "Portais x2 dividem em três", tr = "x2 kapılar üçe bölünür" },
		function(run) run.x2x3 = true end),
	perk("extra", "proj_pellet",
		{ en = "EXTRA AMMO", ru = "ДОБАВОЧНЫЙ ЗАЛП", pt = "MUNIÇÃO EXTRA", tr = "EKSTRA CEPHANE" },
		{ en = "+1 projectile to every shot", ru = "+1 снаряд к каждому выстрелу", pt = "+1 projétil em cada tiro", tr = "Her atışa +1 mermi" },
		function(run) run.extra = (run.extra or 0) + 1 end),
	perk("wallhp", "shield_blue",
		{ en = "FORTIFY", ru = "УКРЕПЛЕНИЕ", pt = "FORTALECER", tr = "GÜÇLENDİR" },
		{ en = "+35% HP of your walls", ru = "+35% HP твоих стен", pt = "+35% de HP dos seus muros", tr = "Duvarlarınıza +%35 HP" },
		function(run) run.wall_hp = run.wall_hp * 1.35 end),
	perk("unithp", "ui_heart",
		{ en = "VETERANS", ru = "ВЕТЕРАНЫ", pt = "VETERANOS", tr = "GAZİLER" },
		{ en = "+25 max HP to your units", ru = "+25 макс. HP твоим юнитам", pt = "+25 de HP máximo às suas unidades", tr = "Birimlerinize +25 maks. HP" },
		function(run) run.unit_hp = (run.unit_hp or 0) + 25 end),
	perk("nocd", "ui_check",
		{ en = "RELENTLESS", ru = "БЕЗУСТАЛЬ", pt = "INCANSÁVEL", tr = "DURMAKSIZ" },
		{ en = "Units never need to rest", ru = "Юниты не уходят на кулдаун", pt = "Unidades nunca precisam descansar", tr = "Birimler asla dinlenmez" },
		function(run) run.zero_cd = true end),
	perk("gold", "ui_coin",
		{ en = "MERCENARY", ru = "НАЁМНИК", pt = "MERCENÁRIO", tr = "PARALI ASKER" },
		{ en = "+40% gold from battles", ru = "+40% золота за бои", pt = "+40% de ouro nas batalhas", tr = "Savaşlardan +%40 altın" },
		function(run) run.gold = run.gold * 1.40 end),
}

M.BY_ID = {}
for _, p in ipairs(M.LIST) do
	M.BY_ID[p.id] = p
end

function M.new_run()
	return {
		radius = 1.0,
		wall = 1.0,
		unit = 1.0,
		crit = 0.0,
		crush = 1.0,
		pierce = 0,
		x2x3 = false,
		extra = 0,
		wall_hp = 1.0,
		unit_hp = 0,
		zero_cd = false,
		gold = 1.0,
		perks = {},
	}
end

-- Rebuild a run from its saved perk ids. Used when a player resumes the campaign.
function M.from_ids(ids)
	local run = M.new_run()
	for _, id in ipairs(ids or {}) do
		local p = M.BY_ID[id]
		if p then
			p.apply(run)
			table.insert(run.perks, id)
		end
	end
	return run
end

local function localized(tbl)
	return i18n.pick(tbl) or tbl.en or ""
end

function M.name(p)
	return localized(p.name)
end

function M.desc(p)
	return localized(p.desc)
end

function M.icon(p)
	return p.icon or "ui_star"
end

function M.random_three(run)
	local pool = {}
	for _, p in ipairs(M.LIST) do
		local skip = run and ((p.id == "x2x3" and run.x2x3) or (p.id == "nocd" and run.zero_cd))
		if not skip then
			pool[p] = true
		end
	end
	local out = {}
	while #out < 3 and next(pool) do
		local keys = {}
		for p in pairs(pool) do table.insert(keys, p) end
		local chosen = keys[math.random(#keys)]
		pool[chosen] = nil
		table.insert(out, chosen)
	end
	return out
end

return M
