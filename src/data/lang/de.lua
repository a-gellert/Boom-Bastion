-- %s is a number or a name, %% is a percent sign in strings that have %s. Short, plain, to one player.
return {
	-- time
	time_hm = "%s Std %s Min", time_dh = "%s T %s Std", time_m = "%s Min", time_h = "%s Std",

	-- common
	battle = "Kampf", take = "Holen", next = "Weiter", again = "Nochmal", free = "Gratis", no = "Nein", cancel = "Abbrechen", on = "An", off = "Aus", loading = "Lädt…", done = "Fertig", fight = "Kampf",
	lv = "Lv. %s", max_level = "Max. Stufe", rar_1 = "Gewöhnlich", rar_2 = "Selten", rar_3 = "Episch", rar_4 = "Legendär",
	gold = "Gold", gems = "Juwelen", gold_n = "%s Gold", gems_n = "Juwelen: %s", wild_name = "%s: Karten nach Wahl, %s", look_n = "Insel: %s", prizes = "Belohnung", power_n = "Stärke %s",
	tab_shop = "Laden", tab_crew = "Crew", tab_home = "Insel", tab_raids = "Raubzüge", tab_tasks = "Aufgaben",
	level_n = "Level %s", level_short = "Karten-Lv. %s", opens_level = "Öffnet nach Level %s", look_there = "Ansehen",

	-- skies and looks
	sky_meadow = "Grüner Himmel", sky_dunes = "Sandhimmel", sky_frost = "Eishimmel", sky_ember = "Feuerhimmel", sky_glow = "Pilzhimmel", sky_storm = "Sturmhimmel",
	i_meadow = "Wiese", i_dunes = "Oase", i_frost = "Eisscholle", i_ember = "Vulkan", i_glow = "Pilzwald", i_storm = "Leuchtturm",

	-- the island
	login = "Geschenke", trip = "Expedition", duel = "2 Spieler", map = "Karte", map_open = "Karte öffnen", map_done = "Karte geschafft", build = "Bauen", crystal = "Kristall", free_later = "Alle 4 Stunden gibt es eine Gratis-Truhe",
	chest_wood = "Holztruhe", chest_silver = "Silbertruhe", chest_gold = "Goldtruhe", chest_mythic = "Mythische Truhe", chests = "Truhen",
	stacks = "Karten verschiedener Kämpfer: %s", odds = "Kartenchance", odds_later = "weiter auf der Karte", odds_sure = "Mindestens ein Stapel sicher: %s",
	tap_open = "Tippe zum Öffnen", new_hero = "Neuer Kämpfer", card_gold = "Kämpfer hat schon Max. Stufe, Karten wurden zu Gold",
	day_n = "Tag %s", login_text = "Komm jeden Tag. Verpasst du einen, bleibt dein Fortschritt. Jede volle Woche wachsen die Geschenke um 25%, bis aufs Doppelte.", login_done = "Das nächste Geschenk gibt es morgen",

	-- a level of the map
	boss = "Kapitän", goals = "Sterne", goal_win = "Gewinne", goal_alive = "Verliere niemanden", goal_sink = "Zerbrich den Kristall", goal_crew = "Schalte die ganze Crew aus", goal_heart = "Rette 60% deines Kristalls", goal_ring = "Schieß durch einen Ring", goal_fast = "Siege in max. %s Runden",
	first_prize = "Erster Sieg", level_passed = "Level geschafft. Neue Sterne bringen Gold.", weaker = "Der Gegner ist nach deinen Niederlagen schwächer",
	wind_n = "Wind bis %s", sky_t_ring = "Ring", sky_t_gift = "Geschenk", sky_t_rock = "Fels", sky_t_vent = "Aufwind", sky_t_cloud = "Gewitterwolke", sky_t_gate = "Portale",

	-- the crystal
	crystal_text = "Er hält die Insel in der Luft. Zerbricht er, stürzt die Insel ab.", c_lift = "Auftrieb", c_width = "Unterschlupfbreite", c_crew = "Crew-Plätze", c_heart = "Kristallstärke", looks = "Insel-Design",

	-- the workshop
	weight = "Gewicht %s von %s", tool_undo = "Rückgängig", tool_wizard = "Auto-Bau", tool_clear = "Abbauen", one_more = "Noch eins", raise_piece = "Alle davon verstärken", raised = "%s: jetzt Stufe %s", all_bought = "Du hast genug", put_beast = "Tippe auf ein Feld mit Boden",
	no_piece = "%s: alle schon verbaut", too_heavy = "Zu schwer für den Kristall. Verbessere ihn oder entferne etwas.",
	red_head = "Das hält nicht", red_text = "Die roten Blöcke hängen in der Luft. Zurück ins Lager?", red_yes = "Ins Lager", leave_head = "Verlassen?", leave_text = "Der Unterschlupf bleibt wie er war, Änderungen gehen verloren.", leave_yes = "Verlassen",
	b_wood = "Holz", b_stone = "Stein", b_steel = "Stahl", b_rubber = "Gummi", b_heart = "Kristall", b_medbay = "Lazarett", b_turret = "Kanone", b_workshop = "Werkbank", b_dome = "Kuppel", b_banner = "Banner", b_powder = "Pulver", b_magnet = "Magnet",
	bd_wood = "Leicht und billig. Brennt.", bd_stone = "Doppelt so stark und so schwer wie Holz. Brennt nicht.", bd_steel = "Der stärkste Block. Trägt lange Überhänge.", bd_rubber = "Der erste Schuss prallt zurück.",
	bd_medbay = "Heilt jeden Zug Kämpfer in der Nähe.", bd_turret = "Schießt jeden Zug selbst auf den Gegner.", bd_workshop = "Repariert jeden Zug die zwei kaputtesten Blöcke.", bd_dome = "Fängt Schüsse ab, bis sie platzt. Nach drei Zügen wieder da.", bd_banner = "Die Salve lädt schneller.", bd_powder = "Alle Kämpfer treffen 15% härter. Explodiert, wenn es zerbricht.", bd_magnet = "Zieht gegnerische Schüsse an.",

	-- the crew
	on_isle = "Auf der Insel", pick_who = "Wer geht an Land?", best_crew = "Stärkste", more_places = "Ein größerer Kristall gibt mehr Plätze", crew_own = "Crew: %s von %s", crew_closed = "Noch nicht dabei",
	st_hp = "Leben", st_dmg = "Schaden", shell = "Schuss", trick = "Trick im Flug", perk_5 = "Explosion 15% größer", perk_8 = "Schießt einmal pro Kampf ohne Pause", in_crew = "Auf der Insel", to_crew = "Auf die Insel", upgrade = "Verbessern", unlock_wild = "Mit Karten nach Wahl freischalten: %s",
	get_map = "Kommt nach Level %s", get_later = "Karten gibt es nach Level %s", get_chest = "Karten gibt es in Truhen",
	no_gold = "Nicht genug Gold", no_cards = "Nicht genug Karten", no_gems = "Nicht genug Juwelen",

	h_walrus = "Walross", h_hedgehog = "Igel", h_owl = "Eule", h_mole = "Maulwurf", h_hen = "Huhn", h_frog = "Frosch", h_fox = "Fuchs", h_bear = "Bär", h_penguin = "Pinguin", h_beaver = "Biber", h_raccoon = "Waschbär",
	h_ram = "Widder", h_rabbit = "Hase", h_turtle = "Schildkröte", h_bat = "Fledermaus", h_cat = "Katze", h_octopus = "Krake", h_dragon = "Drache",
	a_walrus = "Eine Bombe mit großer Explosion", a_hedgehog = "Drei Nadeln im Fächer", a_owl = "Präziser Pfeil. Trifft Kämpfer 1,6-mal härter", a_mole = "Ein Bohrer, der durch drei Wände geht", a_hen = "Ein Ei, das beim Aufprall explodiert", a_frog = "Eine Blase, die hüpft und bei jedem Sprung platzt",
	a_fox = "Eine Flasche, die Holz und Kämpfer anzündet", a_bear = "Ein Fass, das rollt und explodiert. Der Bär nimmt 25% weniger Schaden", a_penguin = "Ein Schneeball, der Kämpfer einfriert und Wände spröde macht", a_beaver = "Ein Stamm schiebt einen Block. Der Biber repariert jeden Zug zwei Wände", a_raccoon = "Eine Haftbombe, die den Zug des Gegners abwartet und explodiert",
	a_ram = "Ein Blitz trifft von oben vier Blöcke", a_rabbit = "Eine Rakete, die fast gerade fliegt", a_turtle = "Ein Panzer durchbricht zwei Hindernisse. Die Schildkröte heilt jeden Zug die Crew", a_bat = "Ein Schall, der durch Wände geht und Freunde heilt", a_cat = "Eine Leuchtkugel ruft fünf Kanonenkugeln vom Himmel", a_octopus = "Ein Strudel zieht alle an und explodiert", a_dragon = "Ein Meteor, der alles ringsum anzündet",
	k_walrus = "Explodiert in der Luft, ein Viertel größer", k_hedgehog = "Die Nadeln fallen senkrecht runter", k_owl = "Der Pfeil wird schneller und fliegt gerade", k_mole = "Der Bohrer taucht senkrecht ab", k_hen = "Vier Küken schlüpfen aus dem Ei", k_frog = "Die Blase hüpft noch einmal",
	k_fox = "Die Flasche teilt sich in drei", k_bear = "Das Fass fällt senkrecht runter", k_penguin = "Der Schneeball zerfällt in vier Eiszapfen", k_beaver = "Der Stamm wird schneller und durchbricht einen Block", k_raccoon = "Die Bombe fällt senkrecht runter", k_ram = "Der Blitz schlägt direkt unter dem Schuss ein", k_rabbit = "Die Rakete fliegt dahin, wo du tippst",
	k_turtle = "Der Panzer kehrt um und trifft von hinten", k_bat = "Der Schall breitet sich als Ring aus", k_cat = "Die Kugeln fallen direkt unter der Leuchtkugel", k_octopus = "Der Strudel öffnet sich in der Luft", k_dragon = "Der Meteor wirft unterwegs Feuer ab",

	-- a battle
	begin = "Feuer!", your_turn = "Du bist dran", round = "Runde %s", calm = "windstill", foe = "Gegner", salvo = "Salve!", salvo_on = "Bereit", frozen_all = "Alle eingefroren: Zug entfällt", squad = "Kugeln vom Himmel!", heart_foe = "Die Feindinsel stürzt ab!", heart_own = "Unsere Insel stürzt ab!", dome_down = "Die Kuppel ist geplatzt", storm = "Der Sturm zerbricht die Kristalle",
	is_frozen = "%s: eingefroren", is_tired = "%s: ruht diesen Zug", player_1 = "Blau", player_2 = "Rot",
	w_miss = "Daneben", w_timber = "Es kippt!", w_splash = "Über Bord!", w_ring_x2 = "×2", w_ring_x3 = "×3", w_ring_fire = "Feuer", w_ring_giant = "Riese", w_ring_fast = "Schneller", w_gift_heal = "Heilung", w_gift_coins = "Münzen", w_gift_rage = "Salve näher", w_gift_fix = "Reparatur",
	pause = "Pause", resume = "Weiter", give_up = "Aufgeben", give_up_raid = "Eine Niederlage kostet %s Pokale", give_up_trip = "Die Expedition endet dann hier", give_up_free = "Du kannst das Level nochmal spielen",
	chance = "Zweite Chance", chance_text = "Der Kristall ist wieder heil, zwei Kämpfer kehren zurück und die Salve ist bereit.", chance_yes = "Aufstehen",
	win = "Sieg", lose = "Niederlage", player_1_won = "Blau gewinnt", player_2_won = "Rot gewinnt", st_kos = "Ausgeschaltet", st_blocks = "Blöcke zerstört", st_tricks = "Tricks", gold_x3 = "Gold ×3", get_better = "Stärker werden", to_home = "Zur Insel",
	hint_1 = "Triff die unteren Blöcke: Das Obere fällt von selbst.", hint_2 = "Tippe im Flug, und der Schuss macht seinen Trick.", hint_3 = "Wer von der Insel fliegt, kommt nie zurück.", hint_4 = "Kristall versteckt? Maulwurf und Fledermaus kommen durch Wände.",
	hint_5 = "Schaden lädt die Salve, ausgeteilt wie eingesteckt.", hint_6 = "Holz brennt. Bau gegen den Fuchs mit Stein.", hint_7 = "Schütz den Kristall mit zwei Schichten Wand, am besten Stahl.", hint_8 = "Der Wind dreht jeden Zug. Die Ziellinie rechnet ihn ein.",
	ad_none = "Video nicht geladen oder zu früh geschlossen, keine Belohnung",

	-- the first battles
	lesson_pull = "Zieh zurück und lass los", lesson_let = "Je weiter du ziehst, desto weiter fliegt es", lesson_power = "Die Linie zeigt den Anfang der Flugbahn. Korrigiere und schieß nochmal",
	lesson_who = "Nach dem Schuss ruht ein Kämpfer. Tippe einen anderen an, damit er schießt", lesson_trick = "Tippe jetzt: Der Schuss macht seinen Trick", lesson_heart = "Das ist der Kristall. Zerbrich ihn und die Insel fällt",
	lesson_salvo = "Die Leiste ist voll. Tippe sie an: Die ganze Crew schießt", lesson_salvo_go = "Jetzt zielen und loslassen", lesson_build_put = "Wähle unten einen Block und tippe auf ein Feld", lesson_build_red = "Der rote fällt gleich. Stütze ihn von unten", lesson_build_done = "Stabil! Tippe auf Fertig",

	-- raids
	raids = "Raubzüge", raids_text = "Greif andere Inseln an, sammle Pokale und steig in den Ligen auf.", raid_1 = "Schwächer als du", raid_2 = "Ebenbürtig", raid_3 = "Stärker als du", raid_chests = "Truhen für Siege heute: %s", week = "Punkte diese Woche: %s",
	league_1 = "Holzliga", league_2 = "Bronzeliga", league_3 = "Silberliga", league_4 = "Goldliga", league_5 = "Kristallliga", league_6 = "Kapitänsliga", next_league = "Nächste: %s Gold und %s Juwelen", league_top = "Es gibt keine höhere Liga", league_new = "Neue Liga", league_keep = "Unter diese Liga fällst du nicht mehr.",
	ends_in = "Endet in %s", board = "Wochenrangliste", board_native_text = "Die Plattform zeigt die Rangliste", board_open = "Rangliste öffnen", board_error = "Rangliste nicht geladen. Schau später nochmal rein.", board_sign = "Melde dich an für die Rangliste und sichere deinen Fortschritt", board_empty = "Noch niemand. Gewinne einen Raubzug und sei Erster.", sign_in = "Anmelden", you = "Du", player = "Spieler", sign_fail = "Anmeldung fehlgeschlagen, dein Fortschritt bleibt auf diesem Gerät",
	news_raids = "Jetzt kannst du andere Inseln angreifen. Die ersten Siege des Tages bringen Truhen.", news_trip = "Sieben Kämpfe in Folge. Wähle nach jedem Sieg einen Boost.", news_end = "Alle sechs Himmel gehören dir. Sammle Sterne und steig bei den Raubzügen auf.",

	-- the expedition
	trip_text = "Sieben Kämpfe in Folge, einmal am Tag", trip_rules = "Nach jedem Sieg wählst du einen Boost, der bis zum Ende hält. Verlierst du, endet die Expedition, aber die Belohnungen bleiben.", trip_start = "Aufbrechen", trip_later = "Nächste in %s", trip_perks = "Boosts", trip_none = "Noch nichts. Den ersten wählst du nach einem Sieg.", trip_choose = "Wähle einen Boost", fight_n = "Kampf %s",
	perk_atk = "Schaden +%s%%", perk_hp = "Leben +%s%%", perk_wall = "Wände %s%% stärker", perk_core = "Kristall %s%% stärker", perk_rage = "Salve %s%% geladen", perk_line = "Ziellinie %s%% länger", perk_calm = "Kein Wind", perk_sky = "Geschenke am Himmel", perk_gold = "Gold +%s%%", perk_weak = "Gegner %s%% schwächer",

	-- the shop
	shop_packs = "Pakete", shop_cards = "Karten des Tages", resets = "Neu in %s", sold = "Gekauft",
	p_starter = "Starterpaket", p_noads = "Ohne Werbung", p_legend = "Kapitänspaket", p_gems_s = "Handvoll Juwelen", p_gems_m = "Beutel Juwelen", p_gems_l = "Truhe voll Juwelen",
	p_noads_text = "Keine Werbung mehr zwischen Kämpfen. Videos für Belohnungen bleiben.", p_hero = "Kämpfer: %s", p_once = "Nur einmal kaufbar", noads_short = "Ohne Werbung",
	buy_cancel = "Kauf abgebrochen, nichts wurde abgebucht", buy_none = "Der Shop der Plattform antwortet nicht. Versuch es später.",

	-- tasks
	daily = "Heute", weekly = "Diese Woche", awards = "Erfolge", ach_done = "Erfolg: %s",
	q_battle = "Spiele Kämpfe", q_win = "Gewinne", q_ko = "Schalte Gegner aus", q_salvo = "Feuere eine Salve", q_trick = "Mach Tricks im Flug", q_blocks = "Zerstöre Blöcke", q_sink = "Zerbrich Kristalle", q_upgrade = "Verbessere etwas", q_raid = "Geh auf Raubzug", q_build = "Bau deinen Unterschlupf um", q_stars = "Hol neue Sterne", q_all = "Erfülle alle drei Aufgaben",
	ach_win_1 = "Erster Sieg", ach_win_25 = "25 Siege", ach_win_100 = "100 Siege", ach_ko_50 = "Schalte 50 Gegner aus", ach_ko_500 = "Schalte 500 Gegner aus", ach_blocks_100 = "Zerstöre 100 Blöcke", ach_blocks_2000 = "Zerstöre 2000 Blöcke", ach_sink_5 = "Zerbrich 5 Kristalle", ach_sink_50 = "Zerbrich 50 Kristalle", ach_trick_100 = "100 Tricks im Flug", ach_fallen_20 = "Wirf 20 Gegner über Bord",
	ach_crew_8 = "8 Kämpfer in der Crew", ach_crew_18 = "Alle 18 Kämpfer", ach_level_5 = "Ein Kämpfer auf Stufe 5", ach_level_10 = "Ein Kämpfer auf Stufe 10", ach_map_20 = "Schaffe 20 Level", ach_map_60 = "Schaffe die ganze Karte", ach_stars_60 = "60 Sterne", ach_stars_180 = "Alle 180 Sterne", ach_trip_7 = "Beende eine Expedition", ach_league_4 = "Goldliga", ach_crystal_10 = "Kristall auf Stufe 10",

	-- settings
	settings = "Einstellungen", set_sound = "Töne", set_music = "Musik", set_shake = "Bildschirmwackeln", aim_way = "Zielen", aim_pull = "Zurückziehen", aim_push = "Vorwärtsziehen", aim_note = "Tasten: Pfeile für Ziel und Kraft, Leertaste für Schuss und Trick, E für die Salve",
	rate = "Spiel bewerten", add_home = "Zum Startbildschirm", favorite = "Zu Favoriten", share = "Teilen", invite = "Freund einladen", community = "Community", games = "Mehr Spiele",
	remind_head = "Boom Bastion", remind_text = "Das heutige Geschenk wartet",

	-- rivals
	name_1 = "Käpt'n Krümel", name_2 = "Oma Donner", name_3 = "Stiller Elch", name_4 = "Rotbart", name_5 = "Meister Knödel", name_6 = "Kater im Fass", name_7 = "Zorniger Joghurt", name_8 = "Monddachs", name_9 = "Onkel Ziegel", name_10 = "Herr Gurke",
	name_11 = "Blaue Suppe", name_12 = "Ritter Sofa", name_13 = "Flinke Schnecke", name_14 = "Anwalt Waschbär", name_15 = "Sir Pfannkuchen", name_16 = "Miesepeter", name_17 = "Ganter Günther", name_18 = "Eisenhamster", name_19 = "Madame Kaktus", name_20 = "Nachtlatschen",
	name_21 = "Graf Kompott", name_22 = "Harte Nuss", name_23 = "Nachbarsdrache", name_24 = "Kühner Krapfen", name_25 = "Rentner-Pirat", name_26 = "Schicksalskessel", name_27 = "Roter Wirbel", name_28 = "Professor Bumm", name_29 = "Schlafbär", name_30 = "Schneeziege",
	name_31 = "Baron Baguette", name_32 = "Funke", name_33 = "Alter Kompass", name_34 = "Stachel", name_35 = "Monsieur Quak", name_36 = "Kannenschatten", name_37 = "Froher Hammer", name_38 = "Bienenkönigin", name_39 = "Stegschreck", name_40 = "Letzter Keks",
}
