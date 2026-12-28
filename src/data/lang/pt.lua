-- %s is a number or a name, %% is a percent sign in strings that have %s. Short, plain, to one player.
return {
	-- time
	time_hm = "%sh %smin", time_dh = "%sd %sh", time_m = "%smin", time_h = "%sh",

	-- common
	battle = "Batalhar", take = "Coletar", next = "Avançar", again = "De novo", free = "Grátis", no = "Não", cancel = "Cancelar", on = "Lig.", off = "Desl.", loading = "Carregando…", done = "Pronto", fight = "Batalhar",
	lv = "Nv. %s", max_level = "Nível máximo", rar_1 = "Comum", rar_2 = "Raro", rar_3 = "Épico", rar_4 = "Lendário",
	gold = "Ouro", gems = "Gemas", gold_n = "%s de ouro", gems_n = "Gemas: %s", wild_name = "%s: cartas à escolha, %s", look_n = "Ilha: %s", prizes = "Prêmios", power_n = "Força %s",
	tab_shop = "Loja", tab_crew = "Tripulação", tab_home = "Ilha", tab_raids = "Ataques", tab_tasks = "Missões",
	level_n = "Fase %s", level_short = "Fase %s", opens_level = "Abre depois da fase %s", look_there = "Dar uma olhada",

	-- skies and looks
	sky_meadow = "Céu Verde", sky_dunes = "Céu de Areia", sky_frost = "Céu Gelado", sky_ember = "Céu de Fogo", sky_glow = "Céu de Cogumelos", sky_storm = "Céu de Tormenta",
	i_meadow = "Campina", i_dunes = "Oásis", i_frost = "Geleira", i_ember = "Vulcão", i_glow = "Cogumelos", i_storm = "Farol",

	-- the island
	login = "Presentes", trip = "Expedição", duel = "2 jogadores", map = "Mapa", map_open = "Abrir o mapa", map_done = "Mapa concluído", build = "Construir", crystal = "Cristal", free_later = "Um baú grátis chega a cada 4 horas",
	chest_wood = "Baú de Madeira", chest_silver = "Baú de Prata", chest_gold = "Baú de Ouro", chest_mythic = "Baú Mítico", chests = "Baús",
	stacks = "Cartas de lutadores diferentes: %s", odds = "Chance de carta", odds_later = "mais adiante no mapa", odds_sure = "Pelo menos um monte garantido: %s",
	tap_open = "Toque para abrir", new_hero = "Novo lutador", card_gold = "Este lutador já está no nível máximo, então as cartas viraram ouro",
	day_n = "Dia %s", login_text = "Volte todos os dias. Se faltar um, você não perde o progresso. A cada semana completa os presentes crescem 25%, até dobrar.", login_done = "O próximo presente chega amanhã",

	-- a level of the map
	boss = "capitão", goals = "Estrelas", goal_win = "Vença", goal_alive = "Não perca ninguém", goal_sink = "Quebre o cristal", goal_crew = "Nocauteie toda a tripulação", goal_heart = "Preserve 60% do seu cristal", goal_ring = "Atire através de um anel", goal_fast = "Vença em até %s rodadas",
	first_prize = "Primeira vitória", level_passed = "Fase concluída. Estrelas novas dão ouro.", weaker = "O inimigo enfraqueceu após suas derrotas",
	wind_n = "vento até %s", sky_t_ring = "anel", sky_t_gift = "presente", sky_t_rock = "rochedo", sky_t_vent = "corrente de ar", sky_t_cloud = "nuvem negra", sky_t_gate = "portais",

	-- the crystal
	crystal_text = "Ele mantém a ilha no céu. Se quebrar, a ilha cai.", c_lift = "Sustentação", c_width = "Largura do abrigo", c_crew = "Vagas na tripulação", c_heart = "Força do cristal", looks = "Visual da ilha",

	-- the workshop
	weight = "Peso %s de %s", tool_undo = "Desfazer", tool_wizard = "Auto-montar", tool_clear = "Limpar", one_more = "Mais um", raise_piece = "Reforçar todos deste tipo", raised = "%s: agora nv. %s", all_bought = "Você já tem o bastante", put_beast = "Toque num quadrado com piso",
	no_piece = "%s: tudo já está em uso", too_heavy = "O cristal não aguenta tanto peso. Melhore-o ou tire algo.",
	red_head = "Vai desabar", red_text = "Nada sustenta os blocos vermelhos. Devolver ao estoque?", red_yes = "Devolver", leave_head = "Sair?", leave_text = "O abrigo fica como antes e suas mudanças serão perdidas.", leave_yes = "Sair",
	b_wood = "Madeira", b_stone = "Pedra", b_steel = "Aço", b_rubber = "Borracha", b_heart = "Cristal", b_medbay = "Enfermaria", b_turret = "Canhão", b_workshop = "Oficina", b_dome = "Cúpula", b_banner = "Bandeira", b_powder = "Pólvora", b_magnet = "Ímã",
	bd_wood = "Leve e barata. Pega fogo.", bd_stone = "Duas vezes mais forte e mais pesada que a madeira. Não queima.", bd_steel = "O bloco mais forte. Aguenta longos beirais.", bd_rubber = "O primeiro tiro ricocheteia.",
	bd_medbay = "Cura lutadores próximos a cada turno.", bd_turret = "Atira sozinho no inimigo a cada turno.", bd_workshop = "Conserta os dois blocos mais danificados a cada turno.", bd_dome = "Segura tiros até estourar. Volta após três turnos.", bd_banner = "A saraivada carrega mais rápido.", bd_powder = "Todos os lutadores batem 15% mais forte. Explode se quebrar.", bd_magnet = "Puxa os tiros inimigos para si.",

	-- the crew
	on_isle = "Na ilha", pick_who = "Quem você vai trocar?", best_crew = "Mais fortes", more_places = "Um cristal maior dá mais vagas", crew_own = "Tripulação: %s de %s", crew_closed = "Ainda não está com a gente",
	st_hp = "Vida", st_dmg = "Dano", shell = "Tiro", trick = "Truque no ar", perk_5 = "Explosão 15% maior", perk_8 = "Uma vez por batalha, atira sem descansar", in_crew = "Na ilha", to_crew = "Para a ilha", upgrade = "Melhorar", unlock_wild = "Liberar com cartas à escolha: %s",
	get_map = "Chega depois da fase %s", get_later = "Cartas surgem depois da fase %s", get_chest = "As cartas vêm dos baús",
	no_gold = "Falta ouro", no_cards = "Faltam cartas", no_gems = "Faltam gemas",

	h_walrus = "Morsa", h_hedgehog = "Ouriço", h_owl = "Coruja", h_mole = "Toupeira", h_hen = "Galinha", h_frog = "Sapo", h_fox = "Raposa", h_bear = "Urso", h_penguin = "Pinguim", h_beaver = "Castor", h_raccoon = "Guaxinim",
	h_ram = "Carneiro", h_rabbit = "Coelho", h_turtle = "Tartaruga", h_bat = "Morcego", h_cat = "Gato", h_octopus = "Polvo", h_dragon = "Dragão",
	a_walrus = "Uma bomba de explosão ampla", a_hedgehog = "Três espinhos em leque", a_owl = "Dardo certeiro. Causa 1,6x mais dano em lutadores", a_mole = "Uma broca que atravessa três paredes", a_hen = "Um ovo que explode no impacto", a_frog = "Uma bolha que quica e estoura a cada pulo",
	a_fox = "Uma garrafa que incendeia madeira e lutadores", a_bear = "Um barril que rola e explode. O próprio Urso leva 25% menos dano", a_penguin = "Bola de neve que congela lutadores e fragiliza paredes", a_beaver = "Um tronco que empurra um bloco. O Castor conserta duas paredes por turno", a_raccoon = "Bomba grudenta que espera o turno inimigo e explode",
	a_ram = "Um raio que atinge quatro blocos de cima", a_rabbit = "Um foguete que voa quase reto", a_turtle = "Um casco que rompe dois obstáculos. A Tartaruga cura a tripulação a cada turno", a_bat = "Um som que atravessa paredes e cura aliados", a_cat = "Um sinalizador que chama cinco balas de canhão do céu", a_octopus = "Um redemoinho que puxa todos e explode", a_dragon = "Um meteoro que incendeia tudo ao redor",
	k_walrus = "Explode no ar, um quarto maior", k_hedgehog = "Os espinhos caem direto para baixo", k_owl = "O dardo acelera e voa reto", k_mole = "A broca mergulha direto para baixo", k_hen = "Quatro pintinhos saem do ovo", k_frog = "A bolha quica mais uma vez",
	k_fox = "A garrafa se divide em três", k_bear = "O barril cai direto para baixo", k_penguin = "A bola de neve vira quatro pingentes de gelo", k_beaver = "O tronco acelera e atravessa um bloco", k_raccoon = "A bomba cai direto para baixo", k_ram = "O raio cai bem embaixo do tiro", k_rabbit = "O foguete voa até onde você tocar",
	k_turtle = "O casco volta e acerta por trás", k_bat = "O som se espalha em anel", k_cat = "As balas caem bem embaixo do sinalizador", k_octopus = "O redemoinho se abre no ar", k_dragon = "O meteoro solta fogo pelo caminho",

	-- a battle
	begin = "Fogo!", your_turn = "Sua vez", round = "Rodada %s", calm = "sem vento", foe = "Rival", salvo = "Saraivada!", salvo_on = "Pronta", frozen_all = "Todos congelaram: turno pulado", squad = "Balas de canhão do céu!", heart_foe = "A ilha inimiga está caindo!", heart_own = "Nossa ilha está caindo!", dome_down = "A cúpula estourou", storm = "A tempestade está quebrando os cristais",
	is_frozen = "%s: no gelo", is_tired = "%s: descansa neste turno", player_1 = "Azul", player_2 = "Vermelho",
	w_miss = "Errou", w_timber = "Desabou!", w_splash = "Já era!", w_ring_x2 = "×2", w_ring_x3 = "×3", w_ring_fire = "Fogo", w_ring_giant = "Gigante", w_ring_fast = "Veloz", w_gift_heal = "Cura", w_gift_coins = "Moedas", w_gift_rage = "Saraivada+", w_gift_fix = "Reparo",
	pause = "Pausa", resume = "Continuar", give_up = "Desistir", give_up_raid = "Uma derrota custa %s troféus", give_up_trip = "A expedição termina aqui", give_up_free = "Você pode jogar a fase de novo",
	chance = "Segunda chance", chance_text = "O cristal está inteiro de novo, dois lutadores voltam e a saraivada está pronta.", chance_yes = "Levantar",
	win = "Vitória", lose = "Derrota", player_1_won = "Azul venceu", player_2_won = "Vermelho venceu", st_kos = "Nocautes", st_blocks = "Blocos quebrados", st_tricks = "Truques", gold_x3 = "Ouro ×3", get_better = "Ficar forte", to_home = "Para a ilha",
	hint_1 = "Acerte os blocos de baixo: o topo cai sozinho.", hint_2 = "Toque com o tiro no ar e ele fará o truque.", hint_3 = "Lutador jogado para fora da ilha não volta mais.", hint_4 = "Não vê o cristal? A Toupeira e o Morcego passam por paredes.",
	hint_5 = "Dano causado ou sofrido carrega a saraivada.", hint_6 = "Madeira queima. Use pedra contra a Raposa.", hint_7 = "Cubra o cristal com duas camadas de parede, de preferência aço.", hint_8 = "O vento muda a cada turno. A linha de mira já conta com ele.",
	ad_none = "O vídeo não carregou ou foi fechado antes do fim, então não há prêmio",

	-- the first battles
	lesson_pull = "Puxe para trás e solte", lesson_let = "Quanto mais puxar, mais longe vai", lesson_power = "A linha mostra o começo do trajeto. Ajuste e atire de novo",
	lesson_who = "O lutador descansa após atirar. Toque em outro para ele atirar", lesson_trick = "Toque agora: o tiro fará o truque", lesson_heart = "Este é o cristal. Quebre-o e a ilha cai",
	lesson_salvo = "A barra encheu. Toque nela: toda a tripulação vai atirar", lesson_salvo_go = "Agora mire e solte", lesson_build_put = "Escolha um bloco abaixo e toque num quadrado", lesson_build_red = "O vermelho vai cair. Ponha algo embaixo", lesson_build_done = "Firme! Toque em Pronto",

	-- raids
	raids = "Ataques", raids_text = "Ataque outras ilhas, junte troféus e suba de liga.", raid_1 = "Mais fraco que você", raid_2 = "Do seu nível", raid_3 = "Mais forte que você", raid_chests = "Baús por vitórias hoje: %s", week = "Pontos na semana: %s",
	league_1 = "Liga de Madeira", league_2 = "Liga de Bronze", league_3 = "Liga de Prata", league_4 = "Liga de Ouro", league_5 = "Liga de Cristal", league_6 = "Liga dos Capitães", next_league = "Próxima: %s de ouro e %s gemas", league_top = "Não há liga maior", league_new = "Nova liga", league_keep = "Você não cai mais abaixo desta liga.",
	ends_in = "Acaba em %s", board = "Ranking semanal", board_native_text = "A plataforma mostra o ranking", board_open = "Abrir o ranking", board_error = "O ranking não carregou. Volte daqui a pouco.", board_sign = "Entre na conta para aparecer no ranking e salvar seu progresso", board_empty = "Ninguém ainda. Vença um ataque e seja o primeiro.", sign_in = "Entrar", you = "Você", player = "Jogador", sign_fail = "Não deu para entrar; o progresso fica neste aparelho",
	news_raids = "Agora você pode atacar outras ilhas. As primeiras vitórias do dia dão baús.", news_trip = "Sete batalhas seguidas. Escolha um reforço após cada vitória.", news_end = "Os seis céus são seus. Junte estrelas e suba nas ligas de ataque.",

	-- the expedition
	trip_text = "Sete batalhas seguidas, uma vez por dia", trip_rules = "Após cada vitória você escolhe um reforço que dura até o fim. Se perder, a expedição acaba, mas os prêmios ficam.", trip_start = "Partir", trip_later = "Próxima em %s", trip_perks = "Reforços", trip_none = "Nada ainda. Você escolhe o primeiro após uma vitória.", trip_choose = "Escolha um reforço", fight_n = "Batalha %s",
	perk_atk = "Dano +%s%%", perk_hp = "Vida +%s%%", perk_wall = "Paredes %s%% mais fortes", perk_core = "Cristal %s%% mais forte", perk_rage = "Saraivada %s%% carregada", perk_line = "Linha de mira %s%% maior", perk_calm = "Sem vento", perk_sky = "Presentes no céu", perk_gold = "Ouro +%s%%", perk_weak = "Inimigos %s%% mais fracos",

	-- the shop
	shop_packs = "Pacotes", shop_cards = "Cartas do dia", resets = "Novidades em %s", sold = "Comprado",
	p_starter = "Pacote Inicial", p_noads = "Sem Anúncios", p_legend = "Pacote do Capitão", p_gems_s = "Punhado de Gemas", p_gems_m = "Saco de Gemas", p_gems_l = "Baú de Gemas",
	p_noads_text = "Sem anúncios entre as batalhas. Vídeos com prêmio continuam.", p_hero = "Lutador: %s", p_once = "Só pode ser comprado uma vez", noads_short = "Sem anúncios",
	buy_cancel = "Compra cancelada, nada foi cobrado", buy_none = "A loja da plataforma não responde. Tente mais tarde.",

	-- tasks
	daily = "Hoje", weekly = "Na semana", awards = "Conquistas", ach_done = "Conquista: %s",
	q_battle = "Jogue batalhas", q_win = "Vença", q_ko = "Nocauteie inimigos", q_salvo = "Dispare uma saraivada", q_trick = "Faça truques no ar", q_blocks = "Quebre blocos", q_sink = "Quebre cristais", q_upgrade = "Melhore qualquer coisa", q_raid = "Faça um ataque", q_build = "Refaça seu abrigo", q_stars = "Ganhe novas estrelas", q_all = "Complete as três missões",
	ach_win_1 = "Primeira vitória", ach_win_25 = "25 vitórias", ach_win_100 = "100 vitórias", ach_ko_50 = "Nocauteie 50 inimigos", ach_ko_500 = "Nocauteie 500 inimigos", ach_blocks_100 = "Quebre 100 blocos", ach_blocks_2000 = "Quebre 2000 blocos", ach_sink_5 = "Quebre 5 cristais", ach_sink_50 = "Quebre 50 cristais", ach_trick_100 = "100 truques no ar", ach_fallen_20 = "Jogue 20 inimigos da ilha",
	ach_crew_8 = "8 lutadores na tripulação", ach_crew_18 = "Todos os 18 lutadores", ach_level_5 = "Um lutador no nível 5", ach_level_10 = "Um lutador no nível 10", ach_map_20 = "Complete 20 fases", ach_map_60 = "Complete o mapa todo", ach_stars_60 = "60 estrelas", ach_stars_180 = "Todas as 180 estrelas", ach_trip_7 = "Termine uma expedição", ach_league_4 = "Liga de Ouro", ach_crystal_10 = "Cristal no nível 10",

	-- settings
	settings = "Ajustes", set_sound = "Sons", set_music = "Música", set_shake = "Tremor da tela", aim_way = "Mira", aim_pull = "Puxar para trás", aim_push = "Arrastar à frente", aim_note = "Teclas: setas miram e ajustam a força, espaço atira e faz o truque, E é a saraivada",
	rate = "Avaliar o jogo", add_home = "Adicionar à tela inicial", favorite = "Favoritar", share = "Compartilhar", invite = "Convidar amigo", community = "Comunidade", games = "Mais jogos",
	remind_head = "Boom Bastion", remind_text = "O presente de hoje está pronto",

	-- rivals
	name_1 = "Capitão Brigadeiro", name_2 = "Vovó Trovão", name_3 = "Alce Caladão", name_4 = "Barba Ruiva", name_5 = "Mestre Coxinha", name_6 = "Gato no Barril", name_7 = "Iogurte Bravo", name_8 = "Texugo Lunar", name_9 = "Tio Tijolo", name_10 = "Seu Picles",
	name_11 = "Feijão Azul", name_12 = "Dom Sofá", name_13 = "Caracol Turbo", name_14 = "Dr. Guaxinim", name_15 = "Lorde Panqueca", name_16 = "Resmungão", name_17 = "Ganso Geraldo", name_18 = "Hamster de Ferro", name_19 = "Madame Cacto", name_20 = "Chinelo Noturno",
	name_21 = "Conde Goiabada", name_22 = "Osso Duro", name_23 = "Dragão Vizinho", name_24 = "Rosquinha Valente", name_25 = "Pirata Aposentado", name_26 = "Chaleira do Destino", name_27 = "Furacão Ruivo", name_28 = "Professor Cabum", name_29 = "Urso Dorminhoco", name_30 = "Cabra das Neves",
	name_31 = "Barão Baguete", name_32 = "Faísca", name_33 = "Velha Bússola", name_34 = "Espinhento", name_35 = "Seu Sapão", name_36 = "Sombra do Bule", name_37 = "Martelo Alegre", name_38 = "Abelha Rainha", name_39 = "Terror do Cais", name_40 = "Último Biscoito",
}
