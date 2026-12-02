-- lua_modules/i18n.lua
-- EN / RU / PT / TR. Add keys here; everything else reads through t().

local M = {}

M.LANGS = { "en", "ru", "pt", "tr" }
M.current_lang = "en"

local supported = {}
for _, code in ipairs(M.LANGS) do supported[code] = true end

local CREDITS = "BASTION BLAST\nMade with Defold 1.14\n\nFont: Rubik by Hubert & Fischer\nSIL Open Font License 1.1\n\nSound and music made for this game.\n\nVersion {version}"

local D = {
	en = {
		app_title = "BASTION BLAST",
		tagline = "Turn-based castle demolition",
		paused = "PAUSED",
		resume = "RESUME",
		resume_hint = "Tap RESUME or press Esc",
		language = "LANGUAGE",
		your_turn = "YOUR TURN",
		enemy_turn = "ENEMY TURN",
		victory = "VICTORY!",
		defeat = "DEFEAT",
		retry = "RETRY",
		next = "NEXT",
		perks_title = "CHOOSE A PERK",
		meta_title = "UPGRADES",
		meta_fortify = "WALL FORTIFY",
		meta_power = "POWER",
		meta_vitality = "VITALITY",
		meta_buy = "BUY",
		meta_close = "CLOSE",
		meta_lv = "LV {n}",
		meta_gold = "GOLD",
		gold = "GOLD",
		level = "LEVEL",
		levels = "LEVELS",
		levels_title = "SELECT LEVEL",
		levels_hint = "Replay any unlocked level to earn gold.",
		locked = "LOCKED",
		sfx_on = "SFX: ON",
		sfx_off = "SFX: OFF",
		music_on = "MUSIC: ON",
		music_off = "MUSIC: OFF",
		new_run = "NEW RUN",
		wave = "WAVE",
		boss = "BOSS",
		endless = "ENDLESS",
		endless_again = "ENDLESS AGAIN",
		run_over = "RUN OVER",
		best_wave = "BEST WAVE {n}",
		p1_turn = "PLAYER 1",
		p2_turn = "PLAYER 2",
		p1_wins = "PLAYER 1 WINS",
		p2_wins = "PLAYER 2 WINS",
		campaign_complete = "CAMPAIGN COMPLETE",
		hint_aim = "Pull back · Release to fire",
		hint_enemy = "Enemy is aiming...",
		wind = "WIND",
		comic_boom = "BOOM!",
		max = "MAX",
		two_players = "2 PLAYERS",
		confirm_2p = "START 2 PLAYER ON THIS LEVEL?",
		yes = "YES",
		no = "NO",
		tap_pick = "TAP TO PICK",
		credits = "CREDITS",
		credits_title = "CREDITS",
		credits_body = CREDITS,
		unit_bombardier = "BOMB",
		unit_triplet = "TRIPLE",
		unit_driller = "DRILL",
		unit_sniper = "SNIPER",
		unit_pyro = "PYRO",
		unit_barrel = "BARREL",
		unit_tank = "TANK",
		unit_engineer = "WRENCH",
	},
	ru = {
		app_title = "BASTION BLAST",
		tagline = "Пошаговое разрушение замков",
		paused = "ПАУЗА",
		resume = "ПРОДОЛЖИТЬ",
		resume_hint = "Нажми ПРОДОЛЖИТЬ или Esc",
		language = "ЯЗЫК",
		your_turn = "ТВОЙ ХОД",
		enemy_turn = "ХОД ВРАГА",
		victory = "ПОБЕДА!",
		defeat = "ПОРАЖЕНИЕ",
		retry = "ЗАНОВО",
		next = "ДАЛЬШЕ",
		perks_title = "ВЫБЕРИ ПЕРК",
		meta_title = "УЛУЧШЕНИЯ",
		meta_fortify = "УКРЕПЛЕНИЕ СТЕН",
		meta_power = "МОЩЬ",
		meta_vitality = "ЖИВУЧЕСТЬ",
		meta_buy = "КУПИТЬ",
		meta_close = "ЗАКРЫТЬ",
		meta_lv = "УР. {n}",
		meta_gold = "ЗОЛОТО",
		gold = "ЗОЛОТО",
		level = "УРОВЕНЬ",
		levels = "УРОВНИ",
		levels_title = "ВЫБОР УРОВНЯ",
		levels_hint = "Переиграй любой открытый уровень, чтобы добрать золото.",
		locked = "ЗАКРЫТО",
		sfx_on = "ЗВУК: ВКЛ",
		sfx_off = "ЗВУК: ВЫКЛ",
		music_on = "МУЗЫКА: ВКЛ",
		music_off = "МУЗЫКА: ВЫКЛ",
		new_run = "НОВЫЙ ЗАБЕГ",
		wave = "ВОЛНА",
		boss = "БОСС",
		endless = "БЕСКОНЕЧНЫЙ РЕЖИМ",
		endless_again = "ЕЩЁ ЗАБЕГ",
		run_over = "ЗАБЕГ ОКОНЧЕН",
		best_wave = "ЛУЧШАЯ ВОЛНА: {n}",
		p1_turn = "ИГРОК 1",
		p2_turn = "ИГРОК 2",
		p1_wins = "ПОБЕДА ИГРОКА 1",
		p2_wins = "ПОБЕДА ИГРОКА 2",
		campaign_complete = "КАМПАНИЯ ПРОЙДЕНА",
		hint_aim = "Оттяни · Отпусти, чтобы выстрелить",
		hint_enemy = "Враг целится...",
		wind = "ВЕТЕР",
		comic_boom = "БАХ!",
		max = "МАКС",
		two_players = "2 ИГРОКА",
		confirm_2p = "НАЧАТЬ ИГРУ НА 2 ИГРОКОВ?",
		yes = "ДА",
		no = "НЕТ",
		tap_pick = "ВЫБЕРИ",
		credits = "ТИТРЫ",
		credits_title = "ТИТРЫ",
		credits_body = "BASTION BLAST\nСделано на Defold 1.14\n\nШрифт: Rubik (Hubert & Fischer)\nSIL Open Font License 1.1\n\nЗвук и музыка созданы для этой игры.\n\nВерсия {version}",
		unit_bombardier = "БОМБА",
		unit_triplet = "ТРОЙКА",
		unit_driller = "БУР",
		unit_sniper = "СНАЙПЕР",
		unit_pyro = "ПИРО",
		unit_barrel = "БОЧКА",
		unit_tank = "ТАНК",
		unit_engineer = "МАСТЕР",
	},
	pt = {
		app_title = "BASTION BLAST",
		tagline = "Demolição de castelos por turnos",
		paused = "PAUSADO",
		resume = "CONTINUAR",
		resume_hint = "Toque em CONTINUAR ou Esc",
		language = "IDIOMA",
		your_turn = "SEU TURNO",
		enemy_turn = "TURNO INIMIGO",
		victory = "VITÓRIA!",
		defeat = "DERROTA",
		retry = "TENTAR DE NOVO",
		next = "PRÓXIMO",
		perks_title = "ESCOLHA UM PERK",
		meta_title = "MELHORIAS",
		meta_fortify = "FORTALECER MUROS",
		meta_power = "PODER",
		meta_vitality = "VITALIDADE",
		meta_buy = "COMPRAR",
		meta_close = "FECHAR",
		meta_lv = "NÍVEL {n}",
		meta_gold = "OURO",
		gold = "OURO",
		level = "NÍVEL",
		levels = "NÍVEIS",
		levels_title = "ESCOLHA O NÍVEL",
		levels_hint = "Rejogue qualquer nível liberado para ganhar ouro.",
		locked = "BLOQUEADO",
		sfx_on = "SFX: SIM",
		sfx_off = "SFX: NÃO",
		music_on = "MÚSICA: SIM",
		music_off = "MÚSICA: NÃO",
		new_run = "NOVA JORNADA",
		wave = "ONDA",
		boss = "CHEFE",
		endless = "MODO INFINITO",
		endless_again = "OUTRA VEZ",
		run_over = "FIM DA JORNADA",
		best_wave = "MELHOR ONDA {n}",
		p1_turn = "JOGADOR 1",
		p2_turn = "JOGADOR 2",
		p1_wins = "JOGADOR 1 VENCE",
		p2_wins = "JOGADOR 2 VENCE",
		campaign_complete = "CAMPANHA CONCLUÍDA",
		hint_aim = "Puxe para trás · Solte para atirar",
		hint_enemy = "O inimigo está mirando...",
		wind = "VENTO",
		comic_boom = "BUM!",
		max = "MÁX",
		two_players = "2 JOGADORES",
		confirm_2p = "INICIAR 2 JOGADORES NESTE NÍVEL?",
		yes = "SIM",
		no = "NÃO",
		tap_pick = "TOQUE PARA ESCOLHER",
		credits = "CRÉDITOS",
		credits_title = "CRÉDITOS",
		credits_body = "BASTION BLAST\nFeito com Defold 1.14\n\nFonte: Rubik por Hubert & Fischer\nSIL Open Font License 1.1\n\nSons e música criados para este jogo.\n\nVersão {version}",
		unit_bombardier = "BOMBA",
		unit_triplet = "TRIO",
		unit_driller = "BROCA",
		unit_sniper = "SNIPER",
		unit_pyro = "PIRO",
		unit_barrel = "BARRIL",
		unit_tank = "TANQUE",
		unit_engineer = "CHAVE",
	},
	tr = {
		app_title = "BASTION BLAST",
		tagline = "Sıra tabanlı kale yıkımı",
		paused = "DURAKLATILDI",
		resume = "DEVAM",
		resume_hint = "DEVAM'a dokun veya Esc",
		language = "DİL",
		your_turn = "SENİN SIRAN",
		enemy_turn = "DÜŞMAN SIRASI",
		victory = "ZAFER!",
		defeat = "YENİLGİ",
		retry = "TEKRAR",
		next = "SONRAKİ",
		perks_title = "BİR PERK SEÇ",
		meta_title = "GELİŞTİRMELER",
		meta_fortify = "DUVAR GÜÇLENDİRME",
		meta_power = "GÜÇ",
		meta_vitality = "DAYANIKLILIK",
		meta_buy = "SATIN AL",
		meta_close = "KAPAT",
		meta_lv = "SV {n}",
		meta_gold = "ALTIN",
		gold = "ALTIN",
		level = "SEVİYE",
		levels = "BÖLÜMLER",
		levels_title = "BÖLÜM SEÇ",
		levels_hint = "Altın için açık bir bölümü tekrar oynayın.",
		locked = "KİLİTLİ",
		sfx_on = "SES: AÇIK",
		sfx_off = "SES: KAPALI",
		music_on = "MÜZİK: AÇIK",
		music_off = "MÜZİK: KAPALI",
		new_run = "YENİ TUR",
		wave = "DALGA",
		boss = "PATRON",
		endless = "SONSUZ MOD",
		endless_again = "TEKRAR",
		run_over = "TUR BİTTİ",
		best_wave = "EN İYİ DALGA {n}",
		p1_turn = "OYUNCU 1",
		p2_turn = "OYUNCU 2",
		p1_wins = "OYUNCU 1 KAZANDI",
		p2_wins = "OYUNCU 2 KAZANDI",
		campaign_complete = "KAMPANYA TAMAMLANDI",
		hint_aim = "Geri çek · Ateş için bırak",
		hint_enemy = "Düşman nişan alıyor...",
		wind = "RÜZGAR",
		comic_boom = "GÜM!",
		max = "MAKS",
		two_players = "2 OYUNCU",
		confirm_2p = "BU BÖLÜMDE 2 OYUNCU BAŞLAT?",
		yes = "EVET",
		no = "HAYIR",
		tap_pick = "SEÇMEK İÇİN DOKUN",
		credits = "KÜNYE",
		credits_title = "KÜNYE",
		credits_body = "BASTION BLAST\nDefold 1.14 ile yapıldı\n\nYazı tipi: Rubik (Hubert & Fischer)\nSIL Open Font License 1.1\n\nSes ve müzik bu oyun için üretildi.\n\nSürüm {version}",
		unit_bombardier = "BOMBA",
		unit_triplet = "ÜÇLÜ",
		unit_driller = "MATKAP",
		unit_sniper = "NİŞANCI",
		unit_pyro = "ATEŞ",
		unit_barrel = "VARİL",
		unit_tank = "TANK",
		unit_engineer = "TAMİR",
	},
}

local function interpolate(s, params)
	if not params then return s end
	return (s:gsub("{([%w_]+)}", function(key)
		local v = params[key]
		return v ~= nil and tostring(v) or ("{" .. key .. "}")
	end))
end

function M.t(key, params)
	local lang = D[M.current_lang] or D.en
	local s = lang[key] or D.en[key] or key
	return interpolate(s, params)
end

-- For ad-hoc localized tables: i18n.pick({ ru = "...", en = "..." })
function M.pick(tbl)
	return (tbl and (tbl[M.current_lang] or tbl.en)) or ""
end

function M.set_language(code)
	code = string.lower(code or "en")
	if not supported[code] then code = "en" end
	M.current_lang = code
	return code
end

function M.next_language()
	for i, code in ipairs(M.LANGS) do
		if code == M.current_lang then
			return M.set_language(M.LANGS[(i % #M.LANGS) + 1])
		end
	end
	return M.set_language("en")
end

function M.detect_language()
	local code = nil
	if html5 and html5.run then
		local ok, res = pcall(html5.run, "(navigator.language || navigator.userLanguage || 'en').slice(0,2)")
		if ok and type(res) == "string" and res ~= "" then
			code = res
		end
	end
	if not code and sys and sys.get_sys_info then
		local ok, info = pcall(sys.get_sys_info)
		if ok and info and info.language then
			code = info.language
		end
	end
	return M.set_language(code or "en")
end

return M
