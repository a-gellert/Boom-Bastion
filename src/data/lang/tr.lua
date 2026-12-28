-- %s is a number or a name, %% is a percent sign in strings that have %s. Short, plain, to one player.
return {
	-- time
	time_hm = "%s sa %s dk", time_dh = "%s g %s sa", time_m = "%s dk", time_h = "%s sa",

	-- common
	battle = "Savaş", take = "Al", next = "İleri", again = "Tekrar dene", free = "Bedava", no = "Hayır", cancel = "Vazgeç", on = "Açık", off = "Kapalı", loading = "Yükleniyor…", done = "Tamam", fight = "Savaş",
	lv = "Sv. %s", max_level = "Son seviye", rar_1 = "Sıradan", rar_2 = "Nadir", rar_3 = "Epik", rar_4 = "Efsanevi",
	gold = "Altın", gems = "Elmas", gold_n = "%s altın", gems_n = "Elmas: %s", wild_name = "%s: seçmeli kart, %s adet", look_n = "Ada: %s", prizes = "Ödüller", power_n = "Güç %s",
	tab_shop = "Market", tab_crew = "Tayfa", tab_home = "Ada", tab_raids = "Akınlar", tab_tasks = "Görevler",
	level_n = "Bölüm %s", level_short = "Bölüm %s", opens_level = "%s. bölümden sonra açılır", look_there = "Göz at",

	-- skies and looks
	sky_meadow = "Yeşil Gök", sky_dunes = "Kumlu Gök", sky_frost = "Buzlu Gök", sky_ember = "Ateşli Gök", sky_glow = "Mantarlı Gök", sky_storm = "Fırtınalı Gök",
	i_meadow = "Çayır", i_dunes = "Vaha", i_frost = "Buz Kütlesi", i_ember = "Yanardağ", i_glow = "Mantarlar", i_storm = "Deniz Feneri",

	-- the island
	login = "Hediyeler", trip = "Sefer", duel = "2 oyuncu", map = "Harita", map_open = "Haritayı aç", map_done = "Harita bitti", build = "İnşa et", crystal = "Kristal", free_later = "4 saatte bir bedava sandık gelir",
	chest_wood = "Ahşap Sandık", chest_silver = "Gümüş Sandık", chest_gold = "Altın Sandık", chest_mythic = "Mitik Sandık", chests = "Sandıklar",
	stacks = "Farklı savaşçıların kartları: %s", odds = "Kart şansı", odds_later = "haritada ileride", odds_sure = "En az bir deste garanti: %s",
	tap_open = "Açmak için dokun", new_hero = "Yeni savaşçı", card_gold = "Bu savaşçı son seviyede, kartlar altın oldu",
	day_n = "%s. gün", login_text = "Her gün uğra. Bir gün kaçırsan da ilerlemen silinmez. Her tam haftada hediyeler %25 büyür, en çok iki katına.", login_done = "Sıradaki hediye yarın",

	-- a level of the map
	boss = "kaptan", goals = "Yıldızlar", goal_win = "Kazan", goal_alive = "Kimseyi kaybetme", goal_sink = "Kristali kır", goal_crew = "Tüm tayfayı devir", goal_heart = "Kristalinin %60'ını koru", goal_ring = "Halkadan atış yap", goal_fast = "%s turda kazan",
	first_prize = "İlk zafer", level_passed = "Bölüm geçildi. Yeni yıldızlar altın getirir.", weaker = "Yenilgilerinden sonra düşman zayıfladı",
	wind_n = "en çok %s rüzgâr", sky_t_ring = "halka", sky_t_gift = "hediye", sky_t_rock = "kaya", sky_t_vent = "hava akımı", sky_t_cloud = "fırtına bulutu", sky_t_gate = "geçitler",

	-- the crystal
	crystal_text = "Adayı gökte tutar. Kırılırsa ada düşer.", c_lift = "Kaldırma", c_width = "Sığınak genişliği", c_crew = "Tayfa yeri", c_heart = "Kristal gücü", looks = "Ada görünümü",

	-- the workshop
	weight = "Ağırlık: %s / %s", tool_undo = "Geri al", tool_wizard = "Oto kur", tool_clear = "Temizle", one_more = "Bir tane daha", raise_piece = "Bunların hepsini güçlendir", raised = "%s: artık sv. %s", all_bought = "Yeterince var", put_beast = "Zemini olan bir kareye dokun",
	no_piece = "%s: hepsi kullanımda", too_heavy = "Kristal bunu kaldıramaz. Onu geliştir ya da bir şey çıkar.",
	red_head = "Bu durmaz", red_text = "Kırmızı blokların desteği yok. Depoya geri konsun mu?", red_yes = "Geri koy", leave_head = "Çıkılsın mı?", leave_text = "Sığınak eski halinde kalır, değişikliklerin kaybolur.", leave_yes = "Çık",
	b_wood = "Ahşap", b_stone = "Taş", b_steel = "Çelik", b_rubber = "Lastik", b_heart = "Kristal", b_medbay = "Revir", b_turret = "Top", b_workshop = "Tamir Tezgâhı", b_dome = "Kubbe", b_banner = "Sancak", b_powder = "Barut", b_magnet = "Mıknatıs",
	bd_wood = "Hafif ve ucuz. Yanar.", bd_stone = "Ahşaptan iki kat sağlam ve iki kat ağır. Yanmaz.", bd_steel = "En sağlam blok. Uzun çıkıntıları taşır.", bd_rubber = "İlk atış geri seker.",
	bd_medbay = "Her tur yakındakileri iyileştirir.", bd_turret = "Her tur düşmana kendisi ateş eder.", bd_workshop = "Her tur en hasarlı iki bloğu onarır.", bd_dome = "Patlayana kadar atışları tutar. Üç tur sonra geri gelir.", bd_banner = "Salvo daha hızlı dolar.", bd_powder = "Tüm savaşçılar %15 sert vurur. Kırılınca patlar.", bd_magnet = "Düşman atışlarını kendine çeker.",

	-- the crew
	on_isle = "Adada", pick_who = "Kim yerini verecek?", best_crew = "En güçlüler", more_places = "Kristal büyüdükçe yer artar", crew_own = "Tayfa: %s / %s", crew_closed = "Henüz bizde değil",
	st_hp = "Can", st_dmg = "Hasar", shell = "Atış", trick = "Uçuş numarası", perk_5 = "Patlama %15 geniş", perk_8 = "Savaşta bir kez dinlenmeden ateş eder", in_crew = "Adada", to_crew = "Adaya al", upgrade = "Geliştir", unlock_wild = "Seçmeli kartla aç: %s",
	get_map = "%s. bölümden sonra katılır", get_later = "Kartlar %s. bölümden sonra çıkar", get_chest = "Kartlar sandıklardan çıkar",
	no_gold = "Yeterli altın yok", no_cards = "Yeterli kart yok", no_gems = "Yeterli elmas yok",

	h_walrus = "Mors", h_hedgehog = "Kirpi", h_owl = "Baykuş", h_mole = "Köstebek", h_hen = "Tavuk", h_frog = "Kurbağa", h_fox = "Tilki", h_bear = "Ayı", h_penguin = "Penguen", h_beaver = "Kunduz", h_raccoon = "Rakun",
	h_ram = "Koç", h_rabbit = "Tavşan", h_turtle = "Kaplumbağa", h_bat = "Yarasa", h_cat = "Kedi", h_octopus = "Ahtapot", h_dragon = "Ejderha",
	a_walrus = "Geniş patlayan bir bomba", a_hedgehog = "Yelpaze gibi üç iğne", a_owl = "İsabetli bir ok. Savaşçılara 1,6 kat sert vurur", a_mole = "Üç duvarı delip geçen matkap", a_hen = "Çarpınca patlayan bir yumurta", a_frog = "Zıplayan ve her zıplayışta patlayan bir balon",
	a_fox = "Ahşabı ve savaşçıları yakan bir şişe", a_bear = "Yuvarlanıp patlayan bir fıçı. Ayı %25 az hasar alır", a_penguin = "Savaşçıları donduran, duvarları gevreten bir kartopu", a_beaver = "Blok iten bir kütük. Kunduz her tur iki duvar onarır", a_raccoon = "Düşmanın sırasını bekleyip patlayan yapışkan bomba",
	a_ram = "Yukarıdan dört bloğa çakan yıldırım", a_rabbit = "Neredeyse dümdüz uçan bir roket", a_turtle = "İki engeli delen bir kabuk. Kaplumbağa her tur tayfayı iyileştirir", a_bat = "Duvarlardan geçen ve dostları iyileştiren bir ses", a_cat = "Gökten beş gülle çağıran bir işaret fişeği", a_octopus = "Herkesi içine çekip patlayan bir girdap", a_dragon = "Etraftaki her şeyi ateşe veren bir meteor",
	k_walrus = "Havada patlar, çeyrek kat daha geniş", k_hedgehog = "İğneler dimdik aşağı düşer", k_owl = "Ok hızlanır ve düz uçar", k_mole = "Matkap dimdik aşağı dalar", k_hen = "Yumurtadan dört civciv çıkar", k_frog = "Balon bir kez daha zıplar",
	k_fox = "Şişe üçe bölünür", k_bear = "Fıçı dimdik aşağı düşer", k_penguin = "Kartopu dört buz sarkıtına ayrılır", k_beaver = "Kütük hızlanıp bir bloğu deler", k_raccoon = "Bomba dimdik aşağı düşer", k_ram = "Yıldırım atışın tam altına çakar", k_rabbit = "Roket dokunduğun yere uçar",
	k_turtle = "Kabuk geri dönüp arkadan vurur", k_bat = "Ses halka halinde yayılır", k_cat = "Gülleler fişeğin tam altına düşer", k_octopus = "Girdap havada açılır", k_dragon = "Meteor yol boyunca ateş bırakır",

	-- a battle
	begin = "Ateş!", your_turn = "Sıra sende", round = "Tur %s", calm = "sakin", foe = "Rakip", salvo = "Salvo!", salvo_on = "Hazır", frozen_all = "Herkes dondu: sıra atlandı", squad = "Gökten gülle yağıyor!", heart_foe = "Düşman adası düşüyor!", heart_own = "Adamız düşüyor!", dome_down = "Kubbe patladı", storm = "Fırtına kristalleri kırıyor",
	is_frozen = "%s: donmuş", is_tired = "%s: bu tur dinleniyor", player_1 = "Mavi", player_2 = "Kırmızı",
	w_miss = "Iska", w_timber = "Devriliyor!", w_splash = "Uçtu gitti!", w_ring_x2 = "×2", w_ring_x3 = "×3", w_ring_fire = "Ateş", w_ring_giant = "Dev", w_ring_fast = "Daha hızlı", w_gift_heal = "İyileşme", w_gift_coins = "Para", w_gift_rage = "Salvo yaklaştı", w_gift_fix = "Onarım",
	pause = "Duraklat", resume = "Devam et", give_up = "Pes et", give_up_raid = "Yenilgi %s kupa kaybettirir", give_up_trip = "Sefer burada biter", give_up_free = "Bölümü yeniden oynayabilirsin",
	chance = "İkinci şans", chance_text = "Kristal yine sağlam, iki savaşçı geri döner ve salvo hazır.", chance_yes = "Ayağa kalk",
	win = "Zafer", lose = "Yenilgi", player_1_won = "Mavi kazandı", player_2_won = "Kırmızı kazandı", st_kos = "Devrilen", st_blocks = "Kırılan blok", st_tricks = "Numara", gold_x3 = "Altın ×3", get_better = "Güçlen", to_home = "Adaya dön",
	hint_1 = "Alttaki bloklara vur: üst taraf kendi düşer.", hint_2 = "Atış uçarken dokun, numarasını yapsın.", hint_3 = "Adadan fırlayan savaşçı bir daha dönmez.", hint_4 = "Kristal görünmüyor mu? Köstebek ve yarasa duvar arkasına ulaşır.",
	hint_5 = "Verilen ve alınan hasar salvoyu doldurur.", hint_6 = "Ahşap yanar. Tilkiye karşı taşla kur.", hint_7 = "Kristali iki kat duvarla ört, en iyisi çelik.", hint_8 = "Rüzgâr her tur değişir. Nişan çizgisi bunu hesaba katar.",
	ad_none = "Video yüklenmedi ya da erken kapatıldı, ödül yok",

	-- the first battles
	lesson_pull = "Geriye çek ve bırak", lesson_let = "Ne kadar çekersen o kadar uzağa gider", lesson_power = "Çizgi yolun başını gösterir. Ayarla ve yine at",
	lesson_who = "Atıştan sonra savaşçı dinlenir. Başkasına dokun, o atsın", lesson_trick = "Şimdi dokun: atış numarasını yapacak", lesson_heart = "Bu kristal. Kırarsan ada düşer",
	lesson_salvo = "Çubuk doldu. Dokun: tüm tayfa ateş edecek", lesson_salvo_go = "Nişan al ve bırak", lesson_build_put = "Aşağıdan bir blok seç, bir kareye dokun", lesson_build_red = "Kırmızı olan düşecek. Altına bir şey koy", lesson_build_done = "Sağlam! Tamam düğmesine bas",

	-- raids
	raids = "Akınlar", raids_text = "Başka adalara saldır, kupa topla ve liglerde yüksel.", raid_1 = "Senden zayıf", raid_2 = "Dengin", raid_3 = "Senden güçlü", raid_chests = "Bugünkü zafer sandıkları: %s", week = "Bu haftaki puan: %s",
	league_1 = "Ahşap Lig", league_2 = "Bronz Lig", league_3 = "Gümüş Lig", league_4 = "Altın Lig", league_5 = "Kristal Lig", league_6 = "Kaptanlar Ligi", next_league = "Sırada: %s altın ve %s elmas", league_top = "Daha yüksek lig yok", league_new = "Yeni lig", league_keep = "Artık bu ligin altına düşmezsin.",
	ends_in = "Bitişe %s", board = "Haftalık sıralama", board_native_text = "Sıralamayı platform gösterir", board_open = "Sıralamayı aç", board_error = "Sıralama yüklenmedi. Biraz sonra yine gel.", board_sign = "Sıralamaya girmek ve ilerlemeni saklamak için giriş yap", board_empty = "Henüz kimse yok. Bir akın kazan, ilk sen ol.", sign_in = "Giriş yap", you = "Sen", player = "Oyuncu", sign_fail = "Giriş yapılamadı, ilerlemen bu cihazda kalır",
	news_raids = "Artık başka adalara saldırabilirsin. Günün ilk zaferleri sandık getirir.", news_trip = "Art arda yedi savaş. Her zaferden sonra bir takviye seç.", news_end = "Altı göğün hepsi senin. Yıldız topla, akın liglerinde yüksel.",

	-- the expedition
	trip_text = "Art arda yedi savaş, günde bir kez", trip_rules = "Her zaferden sonra sona kadar süren bir takviye seçersin. Yenilirsen sefer biter ama ödüller kalır.", trip_start = "Yola çık", trip_later = "Sıradaki sefere %s", trip_perks = "Takviyeler", trip_none = "Henüz yok. İlkini bir zaferden sonra seçersin.", trip_choose = "Bir takviye seç", fight_n = "Savaş %s",
	perk_atk = "Hasar +%%%s", perk_hp = "Can +%%%s", perk_wall = "Duvarlar %%%s sağlam", perk_core = "Kristal %%%s sağlam", perk_rage = "Salvo %%%s dolu", perk_line = "Nişan çizgisi %%%s uzun", perk_calm = "Rüzgâr yok", perk_sky = "Gökte hediyeler", perk_gold = "Altın +%%%s", perk_weak = "Düşmanlar %%%s zayıf",

	-- the shop
	shop_packs = "Paketler", shop_cards = "Günün kartları", resets = "Yenilenmeye %s", sold = "Alındı",
	p_starter = "Başlangıç Paketi", p_noads = "Reklamsız", p_legend = "Kaptan Paketi", p_gems_s = "Bir Avuç Elmas", p_gems_m = "Bir Kese Elmas", p_gems_l = "Bir Sandık Elmas",
	p_noads_text = "Savaş arası reklamlar biter. Ödüllü videolar kalır.", p_hero = "Savaşçı: %s", p_once = "Bir kez alınabilir", noads_short = "Reklamsız",
	buy_cancel = "Satın alma iptal edildi, ücret alınmadı", buy_none = "Platform mağazası yanıt vermiyor. Sonra tekrar dene.",

	-- tasks
	daily = "Bugün", weekly = "Bu hafta", awards = "Başarımlar", ach_done = "Başarım: %s",
	q_battle = "Savaş yap", q_win = "Kazan", q_ko = "Düşman devir", q_salvo = "Salvo ateşle", q_trick = "Uçuşta numara yap", q_blocks = "Blok kır", q_sink = "Kristal kır", q_upgrade = "Bir şey geliştir", q_raid = "Akına çık", q_build = "Sığınağını yeniden kur", q_stars = "Yeni yıldız kazan", q_all = "Üç görevi de bitir",
	ach_win_1 = "İlk zafer", ach_win_25 = "25 zafer", ach_win_100 = "100 zafer", ach_ko_50 = "50 düşman devir", ach_ko_500 = "500 düşman devir", ach_blocks_100 = "100 blok kır", ach_blocks_2000 = "2000 blok kır", ach_sink_5 = "5 kristal kır", ach_sink_50 = "50 kristal kır", ach_trick_100 = "Uçuşta 100 numara", ach_fallen_20 = "20 düşmanı adadan at",
	ach_crew_8 = "Tayfada 8 savaşçı", ach_crew_18 = "18 savaşçının hepsi", ach_level_5 = "5. seviye bir savaşçı", ach_level_10 = "10. seviye bir savaşçı", ach_map_20 = "20 bölüm bitir", ach_map_60 = "Tüm haritayı bitir", ach_stars_60 = "60 yıldız", ach_stars_180 = "180 yıldızın hepsi", ach_trip_7 = "Bir seferi tamamla", ach_league_4 = "Altın Lig", ach_crystal_10 = "10. seviye kristal",

	-- settings
	settings = "Ayarlar", set_sound = "Sesler", set_music = "Müzik", set_shake = "Ekran sarsıntısı", aim_way = "Nişan", aim_pull = "Geriye çek", aim_push = "İleri sürükle", aim_note = "Tuşlar: oklar nişan ve güç, boşluk ateş ve numara, E salvo",
	rate = "Oyunu puanla", add_home = "Ana ekrana ekle", favorite = "Favorilere ekle", share = "Paylaş", invite = "Arkadaş davet et", community = "Topluluk", games = "Diğer oyunlar",
	remind_head = "Boom Bastion", remind_text = "Bugünün hediyesi hazır",

	-- rivals
	name_1 = "Kaptan Kurabiye", name_2 = "Şimşek Nine", name_3 = "Sessiz Geyik", name_4 = "Turuncu Sakal", name_5 = "Mantı Ustası", name_6 = "Fıçıdaki Kedi", name_7 = "Sinirli Ayran", name_8 = "Ay Porsuğu", name_9 = "Tuğla Amca", name_10 = "Turşu Bey",
	name_11 = "Mavi Çorba", name_12 = "Kanepe Paşa", name_13 = "Turbo Salyangoz", name_14 = "Avukat Rakun", name_15 = "Gözleme Bey", name_16 = "Homurdak", name_17 = "Kaz Kazım", name_18 = "Demir Hamster", name_19 = "Madam Kaktüs", name_20 = "Gece Terliği",
	name_21 = "Kont Komposto", name_22 = "Çetin Ceviz", name_23 = "Komşunun Ejderi", name_24 = "Cesur Lokma", name_25 = "Emekli Korsan", name_26 = "Kader Çaydanlığı", name_27 = "Kızıl Hortum", name_28 = "Profesör Güm", name_29 = "Uykucu Ayı", name_30 = "Kar Keçisi",
	name_31 = "Baron Simit", name_32 = "Kıvılcım", name_33 = "Eski Pusula", name_34 = "Dikenli", name_35 = "Bay Vırak", name_36 = "Semaver Gölgesi", name_37 = "Şen Çekiç", name_38 = "Arı Kraliçe", name_39 = "İskele Belası", name_40 = "Son Börek",
}
