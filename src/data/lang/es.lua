-- %s es un número o un nombre, %% es un signo de porcentaje en las cadenas con %s. Corto, sencillo y de tú.
return {
	-- time
	time_hm = "%s h %s min", time_dh = "%s d %s h", time_m = "%s min", time_h = "%s h",

	-- common
	battle = "¡A luchar!", take = "Recoger", next = "Siguiente", again = "Reintentar", free = "Gratis", no = "No", cancel = "Cancelar", on = "Sí", off = "No", loading = "Cargando…", done = "Listo", fight = "¡A luchar!",
	lv = "Niv. %s", max_level = "Nivel máximo", rar_1 = "Común", rar_2 = "Raro", rar_3 = "Épico", rar_4 = "Legendario",
	gold = "Oro", gems = "Gemas", gold_n = "%s de oro", gems_n = "Gemas: %s", wild_name = "%s: cartas a elegir, %s", look_n = "Isla: %s", prizes = "Premios", power_n = "Poder %s",
	tab_shop = "Tienda", tab_crew = "Tripulación", tab_home = "Isla", tab_raids = "Asaltos", tab_tasks = "Misiones",
	level_n = "Nivel %s", level_short = "Mapa niv. %s", opens_level = "Se abre tras el nivel %s", look_there = "Echa un ojo",

	-- skies and looks
	sky_meadow = "Cielo verde", sky_dunes = "Cielo de arena", sky_frost = "Cielo helado", sky_ember = "Cielo ardiente", sky_glow = "Cielo de hongos", sky_storm = "Cielo tormentoso",
	i_meadow = "Pradera", i_dunes = "Oasis", i_frost = "Témpano", i_ember = "Volcán", i_glow = "Hongos", i_storm = "Faro",

	-- the island
	login = "Regalos", trip = "Expedición", duel = "2 jugadores", map = "Mapa", map_open = "Abrir el mapa", map_done = "Mapa completado", build = "Construir", crystal = "Cristal", free_later = "Cada 4 horas llega un cofre gratis",
	chest_wood = "Cofre de madera", chest_silver = "Cofre de plata", chest_gold = "Cofre de oro", chest_mythic = "Cofre mítico", chests = "Cofres",
	stacks = "Cartas de distintos luchadores: %s", odds = "Probabilidad", odds_later = "más adelante en el mapa", odds_sure = "Al menos un montón seguro: %s",
	tap_open = "Toca para abrir", new_hero = "Nuevo luchador", card_gold = "Este luchador ya está al máximo: las cartas se volvieron oro",
	day_n = "Día %s", login_text = "Vuelve cada día. Si fallas uno, no pierdes tu avance. Cada semana completa los regalos crecen un 25%, hasta el doble.", login_done = "El próximo regalo llega mañana",

	-- a level of the map
	boss = "capitán", goals = "Estrellas", goal_win = "Gana", goal_alive = "No pierdas a nadie", goal_sink = "Rompe el cristal", goal_crew = "Noquea a toda la tripulación", goal_heart = "Conserva el 60% del cristal", goal_ring = "Dispara por un aro", goal_fast = "Gana en %s rondas",
	first_prize = "Primera victoria", level_passed = "Nivel superado. Las estrellas nuevas dan oro.", weaker = "Tras tus derrotas, el enemigo se debilitó",
	wind_n = "viento hasta %s", sky_t_ring = "aro", sky_t_gift = "regalo", sky_t_rock = "roca", sky_t_vent = "corriente", sky_t_cloud = "nubarrón", sky_t_gate = "portales",

	-- the crystal
	crystal_text = "Mantiene la isla en el cielo. Si se rompe, la isla cae.", c_lift = "Elevación", c_width = "Ancho del refugio", c_crew = "Tripulantes", c_heart = "Dureza del cristal", looks = "Aspecto de la isla",

	-- the workshop
	weight = "Peso %s de %s", tool_undo = "Deshacer", tool_wizard = "Automático", tool_clear = "Vaciar", one_more = "Uno más", raise_piece = "Reforzar todos estos", raised = "%s: ahora niv. %s", all_bought = "Ya tienes suficientes", put_beast = "Toca una casilla con suelo",
	no_piece = "%s: no quedan libres", too_heavy = "El cristal no puede con tanto peso. Mejóralo o quita algo.",
	red_head = "No aguantará", red_text = "Nada sostiene los bloques rojos. ¿Guardarlos otra vez?", red_yes = "Guardar", leave_head = "¿Salir?", leave_text = "El refugio quedará como estaba y perderás los cambios.", leave_yes = "Salir",
	b_wood = "Madera", b_stone = "Piedra", b_steel = "Acero", b_rubber = "Goma", b_heart = "Cristal", b_medbay = "Botiquín", b_turret = "Cañón", b_workshop = "Taller", b_dome = "Cúpula", b_banner = "Bandera", b_powder = "Pólvora", b_magnet = "Imán",
	bd_wood = "Ligera y barata. Arde.", bd_stone = "El doble de dura y de pesada que la madera. No arde.", bd_steel = "El bloque más fuerte. Aguanta largos voladizos.", bd_rubber = "El primer disparo rebota.",
	bd_medbay = "Cada turno cura a los luchadores cercanos.", bd_turret = "Cada turno dispara solo al enemigo.", bd_workshop = "Cada turno repara los dos bloques más dañados.", bd_dome = "Para disparos hasta reventar. Vuelve tras tres turnos.", bd_banner = "La andanada se carga más rápido.", bd_powder = "Todos pegan un 15% más fuerte. Explota si se rompe.", bd_magnet = "Atrae los disparos enemigos.",

	-- the crew
	on_isle = "En la isla", pick_who = "¿Quién baja a tierra?", best_crew = "Más fuertes", more_places = "Un cristal más grande da más plazas", crew_own = "Tripulación: %s de %s", crew_closed = "Aún no se une",
	st_hp = "Salud", st_dmg = "Daño", shell = "Disparo", trick = "Truco en vuelo", perk_5 = "Explosión +15%", perk_8 = "Una vez por batalla dispara sin descansar", in_crew = "En la isla", to_crew = "A la isla", upgrade = "Mejorar", unlock_wild = "Desbloquear con cartas a elegir: %s",
	get_map = "Se une tras el nivel %s", get_later = "Cartas tras el nivel %s", get_chest = "Cartas en los cofres",
	no_gold = "Te falta oro", no_cards = "Te faltan cartas", no_gems = "Te faltan gemas",

	h_walrus = "Morsa", h_hedgehog = "Erizo", h_owl = "Búho", h_mole = "Topo", h_hen = "Gallina", h_frog = "Rana", h_fox = "Zorro", h_bear = "Oso", h_penguin = "Pingüino", h_beaver = "Castor", h_raccoon = "Mapache",
	h_ram = "Carnero", h_rabbit = "Conejo", h_turtle = "Tortuga", h_bat = "Murciélago", h_cat = "Gato", h_octopus = "Pulpo", h_dragon = "Dragón",
	a_walrus = "Una bomba de explosión amplia", a_hedgehog = "Tres púas en abanico", a_owl = "Un dardo certero. Pega 1,6 veces más a los luchadores", a_mole = "Un taladro que atraviesa tres muros", a_hen = "Un huevo que explota al chocar", a_frog = "Una burbuja que rebota y estalla en cada salto",
	a_fox = "Una botella que incendia madera y luchadores", a_bear = "Un barril que rueda y explota. El oso recibe un 25% menos de daño", a_penguin = "Una bola de nieve que congela luchadores y vuelve frágiles los muros", a_beaver = "Un tronco que empuja un bloque. El castor repara dos muros cada turno", a_raccoon = "Una bomba pegajosa que espera el turno enemigo y explota",
	a_ram = "Un rayo que golpea cuatro bloques desde arriba", a_rabbit = "Un cohete que vuela casi recto", a_turtle = "Un caparazón que rompe dos obstáculos. La tortuga cura a la tripulación cada turno", a_bat = "Un sonido que atraviesa muros y cura a los tuyos", a_cat = "Una bengala que llama cinco balas de cañón del cielo", a_octopus = "Un remolino que atrae a todos y explota", a_dragon = "Un meteorito que incendia todo alrededor",
	k_walrus = "Explota en el aire, un cuarto más amplio", k_hedgehog = "Las púas caen en vertical", k_owl = "El dardo acelera y vuela recto", k_mole = "El taladro baja en picado", k_hen = "Del huevo salen cuatro pollitos", k_frog = "La burbuja salta una vez más",
	k_fox = "La botella se divide en tres", k_bear = "El barril cae en vertical", k_penguin = "La bola se rompe en cuatro carámbanos", k_beaver = "El tronco acelera y rompe un bloque", k_raccoon = "La bomba cae en vertical", k_ram = "El rayo cae justo bajo el disparo", k_rabbit = "El cohete vuela adonde toques",
	k_turtle = "El caparazón vuelve y golpea por detrás", k_bat = "El sonido se expande en anillo", k_cat = "Las balas caen justo bajo la bengala", k_octopus = "El remolino se abre en el aire", k_dragon = "El meteorito suelta fuego a su paso",

	-- a battle
	begin = "¡Fuego!", your_turn = "Tu turno", round = "Ronda %s", calm = "calma", foe = "Rival", salvo = "¡Andanada!", salvo_on = "Lista", frozen_all = "Todos congelados: turno perdido", squad = "¡Cañonazos del cielo!", heart_foe = "¡La isla enemiga se cae!", heart_own = "¡Nuestra isla se cae!", dome_down = "La cúpula reventó", storm = "La tormenta rompe los cristales",
	is_frozen = "%s: en el hielo", is_tired = "%s: descansa este turno", player_1 = "Azul", player_2 = "Rojo",
	w_miss = "Fallo", w_timber = "¡Abajo!", w_splash = "¡Al agua!", w_ring_x2 = "×2", w_ring_x3 = "×3", w_ring_fire = "Fuego", w_ring_giant = "Gigante", w_ring_fast = "Más veloz", w_gift_heal = "Curación", w_gift_coins = "Monedas", w_gift_rage = "Más andanada", w_gift_fix = "Arreglo",
	pause = "Pausa", resume = "Seguir", give_up = "Rendirse", give_up_raid = "Perder te cuesta %s copas", give_up_trip = "La expedición terminará aquí", give_up_free = "Puedes volver a jugar el nivel",
	chance = "Otra oportunidad", chance_text = "El cristal vuelve a estar entero, regresan dos luchadores y la andanada está lista.", chance_yes = "¡Arriba!",
	win = "Victoria", lose = "Derrota", player_1_won = "Gana Azul", player_2_won = "Gana Rojo", st_kos = "Noqueados", st_blocks = "Bloques rotos", st_tricks = "Trucos", gold_x3 = "Oro ×3", get_better = "Hazte fuerte", to_home = "A la isla",
	hint_1 = "Dale a los bloques de abajo: lo de arriba caerá solo.", hint_2 = "Toca con el disparo en el aire y hará su truco.", hint_3 = "Un luchador que cae de la isla ya no vuelve.", hint_4 = "¿No ves el cristal? El topo y el murciélago atraviesan muros.",
	hint_5 = "El daño, hecho o recibido, carga la andanada.", hint_6 = "La madera arde. Contra el zorro, construye con piedra.", hint_7 = "Cubre el cristal con dos capas de muros, mejor de acero.", hint_8 = "El viento cambia cada turno. La línea de tiro ya lo tiene en cuenta.",
	ad_none = "El video no cargó o se cerró antes de tiempo, así que no hay premio",

	-- the first battles
	lesson_pull = "Tira hacia atrás y suelta", lesson_let = "Cuanto más tires, más lejos llega", lesson_power = "La línea muestra el inicio del recorrido. Ajusta y dispara otra vez",
	lesson_who = "Tras disparar, el luchador descansa. Toca a otro para que dispare", lesson_trick = "Toca ya: el disparo hará su truco", lesson_heart = "Este es el cristal. Rómpelo y la isla caerá",
	lesson_salvo = "La barra está llena. Tócala: disparará toda la tripulación", lesson_salvo_go = "Ahora apunta y suelta", lesson_build_put = "Elige un bloque abajo y toca una casilla", lesson_build_red = "El rojo se caerá. Pon algo debajo", lesson_build_done = "¡Bien firme! Toca Listo",

	-- raids
	raids = "Asaltos", raids_text = "Ataca otras islas, gana copas y sube de liga.", raid_1 = "Más débil que tú", raid_2 = "De tu nivel", raid_3 = "Más fuerte que tú", raid_chests = "Cofres por ganar hoy: %s", week = "Puntos de la semana: %s",
	league_1 = "Liga de madera", league_2 = "Liga de bronce", league_3 = "Liga de plata", league_4 = "Liga de oro", league_5 = "Liga de cristal", league_6 = "Liga de capitanes", next_league = "Siguiente: %s de oro y %s gemas", league_top = "No hay liga superior", league_new = "Nueva liga", league_keep = "Ya no puedes bajar de esta liga.",
	ends_in = "Termina en %s", board = "Clasificación semanal", board_native_text = "La plataforma muestra la clasificación", board_open = "Ver clasificación", board_error = "La clasificación no cargó. Vuelve dentro de un rato.", board_sign = "Entra para salir en la clasificación y guardar tu progreso", board_empty = "Aún no hay nadie. Gana un asalto y sé el primero.", sign_in = "Entrar", you = "Tú", player = "Jugador", sign_fail = "No se pudo entrar, tu progreso sigue en este dispositivo",
	news_raids = "Ya puedes atacar otras islas. Las primeras victorias del día dan cofres.", news_trip = "Siete batallas seguidas. Elige una ventaja tras cada victoria.", news_end = "Los seis cielos son tuyos. Junta estrellas y sube de liga con los asaltos.",

	-- the expedition
	trip_text = "Siete batallas seguidas, una vez al día", trip_rules = "Tras cada victoria eliges una ventaja que dura hasta el final. Si pierdes, la expedición acaba, pero conservas los premios.", trip_start = "Partir", trip_later = "La próxima en %s", trip_perks = "Ventajas", trip_none = "Nada aún. Eliges la primera tras una victoria.", trip_choose = "Elige una ventaja", fight_n = "Batalla %s",
	perk_atk = "Daño +%s%%", perk_hp = "Salud +%s%%", perk_wall = "Muros %s%% más duros", perk_core = "Cristal %s%% más duro", perk_rage = "Andanada cargada al %s%%", perk_line = "Línea de tiro %s%% más larga", perk_calm = "Sin viento", perk_sky = "Regalos en el cielo", perk_gold = "Oro +%s%%", perk_weak = "Enemigos %s%% más débiles",

	-- the shop
	shop_packs = "Paquetes", shop_cards = "Cartas del día", resets = "Cambia en %s", sold = "Comprado",
	p_starter = "Paquete inicial", p_noads = "Sin anuncios", p_legend = "Paquete del capitán", p_gems_s = "Puñado de gemas", p_gems_m = "Bolsa de gemas", p_gems_l = "Cofre de gemas",
	p_noads_text = "No más anuncios entre batallas. Los videos con premio siguen.", p_hero = "Luchador: %s", p_once = "Solo una compra", noads_short = "Sin anuncios",
	buy_cancel = "Compra cancelada, no se te cobró nada", buy_none = "La tienda de la plataforma no responde. Prueba más tarde.",

	-- tasks
	daily = "Hoy", weekly = "Esta semana", awards = "Logros", ach_done = "Logro: %s",
	q_battle = "Juega batallas", q_win = "Gana", q_ko = "Noquea enemigos", q_salvo = "Lanza una andanada", q_trick = "Haz trucos en vuelo", q_blocks = "Rompe bloques", q_sink = "Rompe cristales", q_upgrade = "Mejora algo", q_raid = "Haz un asalto", q_build = "Rehaz tu refugio", q_stars = "Gana estrellas nuevas", q_all = "Completa las tres misiones",
	ach_win_1 = "Primera victoria", ach_win_25 = "25 victorias", ach_win_100 = "100 victorias", ach_ko_50 = "Noquea 50 enemigos", ach_ko_500 = "Noquea 500 enemigos", ach_blocks_100 = "Rompe 100 bloques", ach_blocks_2000 = "Rompe 2000 bloques", ach_sink_5 = "Rompe 5 cristales", ach_sink_50 = "Rompe 50 cristales", ach_trick_100 = "100 trucos en vuelo", ach_fallen_20 = "Echa 20 enemigos por la borda",
	ach_crew_8 = "Tripulación de 8", ach_crew_18 = "Los 18 luchadores", ach_level_5 = "Un luchador de nivel 5", ach_level_10 = "Un luchador de nivel 10", ach_map_20 = "Completa 20 niveles", ach_map_60 = "Completa todo el mapa", ach_stars_60 = "60 estrellas", ach_stars_180 = "Las 180 estrellas", ach_trip_7 = "Termina una expedición", ach_league_4 = "Liga de oro", ach_crystal_10 = "Cristal de nivel 10",

	-- settings
	settings = "Ajustes", set_sound = "Sonidos", set_music = "Música", set_shake = "Sacudidas", aim_way = "Puntería", aim_pull = "Tirar atrás", aim_push = "Hacia delante", aim_note = "Teclas: flechas apuntan y dan fuerza, espacio dispara y hace el truco, E: andanada",
	rate = "Valora el juego", add_home = "Añadir a inicio", favorite = "Añadir a favoritos", share = "Compartir", invite = "Invitar a un amigo", community = "Comunidad", games = "Más juegos",
	remind_head = "Boom Bastion", remind_text = "Tu regalo de hoy está listo",

	-- rivals
	name_1 = "Capitán Bizcocho", name_2 = "Abuela Trueno", name_3 = "Alce Callado", name_4 = "Bigote Rojo", name_5 = "Maestro Croqueta", name_6 = "Gato en Barril", name_7 = "Yogur Furioso", name_8 = "Tejón Lunar", name_9 = "Tío Ladrillo", name_10 = "Don Pepinillo",
	name_11 = "Sopa Azul", name_12 = "Sir Sofá", name_13 = "Caracol Veloz", name_14 = "Mapache Abogado", name_15 = "Don Panqueque", name_16 = "Gruñón", name_17 = "Ganso Gaspar", name_18 = "Hámster de Hierro", name_19 = "Madame Cactus", name_20 = "Chancla Nocturna",
	name_21 = "Conde Compota", name_22 = "Hueso Duro", name_23 = "Dragón Vecino", name_24 = "Rosquilla Brava", name_25 = "Pirata Jubilado", name_26 = "Tetera del Destino", name_27 = "Ciclón Canela", name_28 = "Profesor Pum", name_29 = "Oso Dormilón", name_30 = "Cabra Nevada",
	name_31 = "Barón Baguette", name_32 = "Chispa", name_33 = "Vieja Brújula", name_34 = "Pinchitos", name_35 = "Señor Ranita", name_36 = "Sombra del Puchero", name_37 = "Martillo Alegre", name_38 = "Abeja Reina", name_39 = "Terror del Muelle", name_40 = "Última Galleta",
}
