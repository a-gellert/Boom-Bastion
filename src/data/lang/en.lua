-- %s is a number or a name, %% is a percent sign in strings that have %s. Short, plain, to one player.
return {
	-- time
	time_hm = "%sh %sm", time_dh = "%sd %sh", time_m = "%sm", time_h = "%sh",

	-- common
	battle = "Battle", take = "Claim", next = "Next", again = "Try again", free = "Free", no = "No", cancel = "Cancel", on = "On", off = "Off", loading = "Loading…", done = "Done", fight = "Battle",
	lv = "Lv. %s", max_level = "Max level", rar_1 = "Common", rar_2 = "Rare", rar_3 = "Epic", rar_4 = "Legendary",
	gold = "Gold", gems = "Crystals", gold_n = "%s gold", gems_n = "Crystals: %s", wild_name = "%s: cards of your choice, %s", look_n = "Island: %s", prizes = "Rewards", power_n = "Power %s",
	tab_shop = "Shop", tab_crew = "Crew", tab_home = "Island", tab_raids = "Raids", tab_tasks = "Tasks",
	level_n = "Level %s", level_short = "Map lv. %s", opens_level = "Opens after level %s", look_there = "Take a look",

	-- skies and looks
	sky_meadow = "Green Sky", sky_dunes = "Sandy Sky", sky_frost = "Frozen Sky", sky_ember = "Fiery Sky", sky_glow = "Mushroom Sky", sky_storm = "Stormy Sky",
	i_meadow = "Meadow", i_dunes = "Oasis", i_frost = "Ice Floe", i_ember = "Volcano", i_glow = "Mushrooms", i_storm = "Lighthouse",

	-- the island
	login = "Gifts", trip = "Expedition", duel = "2 players", map = "Map", map_open = "Open the map", map_done = "Map complete", build = "Build", crystal = "Crystal", free_later = "A free chest comes every 4 hours",
	chest_wood = "Wooden Chest", chest_silver = "Silver Chest", chest_gold = "Golden Chest", chest_mythic = "Mythic Chest", chests = "Chests",
	stacks = "Cards of different fighters: %s", odds = "Card chance", odds_later = "further on the map", odds_sure = "At least one stack guaranteed: %s",
	tap_open = "Tap to open", new_hero = "New fighter", card_gold = "This fighter is at max level, so the cards became gold",
	day_n = "Day %s", login_text = "Come back every day. If you miss one, your progress stays. Every full week the gifts grow by 25%, up to double.", login_done = "The next gift comes tomorrow",

	-- a level of the map
	boss = "captain", goals = "Stars", goal_win = "Win", goal_alive = "Lose nobody", goal_sink = "Break the crystal", goal_crew = "Knock out the whole crew", goal_heart = "Keep 60% of your crystal", goal_ring = "Shoot through a ring", goal_fast = "Win within %s rounds",
	first_prize = "First win", level_passed = "Level complete. New stars bring gold.", weaker = "The enemy got weaker after your defeats",
	wind_n = "wind up to %s", sky_t_ring = "ring", sky_t_gift = "gift", sky_t_rock = "boulder", sky_t_vent = "updraft", sky_t_cloud = "storm cloud", sky_t_gate = "portals",

	-- the crystal
	crystal_text = "It keeps the island in the sky. If it breaks, the island falls.", c_lift = "Lift", c_width = "Shelter width", c_crew = "Crew places", c_heart = "Crystal strength", looks = "Island look",

	-- the workshop
	weight = "Weight %s of %s", tool_undo = "Undo", tool_wizard = "Auto-build", tool_clear = "Clear", one_more = "One more", raise_piece = "Strengthen all of these", raised = "%s: now lv. %s", all_bought = "You have enough", put_beast = "Tap a cell with a floor",
	no_piece = "%s: all are in use", too_heavy = "The crystal can't lift that. Upgrade it or remove something.",
	red_head = "It won't hold", red_text = "Nothing supports the red blocks. Put them back in stock?", red_yes = "Put back", leave_head = "Leave?", leave_text = "The shelter stays as it was, your changes will be lost.", leave_yes = "Leave",
	b_wood = "Wood", b_stone = "Stone", b_steel = "Steel", b_rubber = "Rubber", b_heart = "Crystal", b_medbay = "Medbay", b_turret = "Cannon", b_workshop = "Repair Bench", b_dome = "Dome", b_banner = "Banner", b_powder = "Powder", b_magnet = "Magnet",
	bd_wood = "Light and cheap. Burns.", bd_stone = "Twice as strong as wood and twice as heavy. Doesn't burn.", bd_steel = "The strongest block. Holds long overhangs.", bd_rubber = "The first shot bounces back.",
	bd_medbay = "Heals fighters nearby every turn.", bd_turret = "Shoots at the enemy by itself every turn.", bd_workshop = "Repairs the two most damaged blocks every turn.", bd_dome = "Catches shots until it pops. Comes back after three turns.", bd_banner = "The salvo charges faster.", bd_powder = "All fighters hit 15% harder. Explodes when broken.", bd_magnet = "Pulls enemy shots towards itself.",

	-- the crew
	on_isle = "On the island", pick_who = "Who goes ashore?", best_crew = "Strongest", more_places = "A bigger crystal gives more places", crew_own = "Crew: %s of %s", crew_closed = "Not with us yet",
	st_hp = "Health", st_dmg = "Damage", shell = "Shot", trick = "Trick in flight", perk_5 = "Blast 15% wider", perk_8 = "Shoots without rest once per battle", in_crew = "On the island", to_crew = "To the island", upgrade = "Upgrade", unlock_wild = "Unlock with cards of your choice: %s",
	get_map = "Joins after level %s", get_later = "Cards appear after level %s", get_chest = "Cards come from chests",
	no_gold = "Not enough gold", no_cards = "Not enough cards", no_gems = "Not enough crystals",

	h_walrus = "Walrus", h_hedgehog = "Hedgehog", h_owl = "Owl", h_mole = "Mole", h_hen = "Hen", h_frog = "Frog", h_fox = "Fox", h_bear = "Bear", h_penguin = "Penguin", h_beaver = "Beaver", h_raccoon = "Raccoon",
	h_ram = "Ram", h_rabbit = "Rabbit", h_turtle = "Turtle", h_bat = "Bat", h_cat = "Cat", h_octopus = "Octopus", h_dragon = "Dragon",
	a_walrus = "A bomb with a wide blast", a_hedgehog = "Three needles in a fan", a_owl = "A precise dart. Hits fighters 1.6 times harder", a_mole = "A drill that goes through three walls", a_hen = "An egg that explodes on impact", a_frog = "A bubble that hops and bursts with every hop",
	a_fox = "A bottle that sets wood and fighters on fire", a_bear = "A barrel that rolls and explodes. The bear itself takes 25% less damage", a_penguin = "A snowball that freezes fighters and makes walls brittle", a_beaver = "A log that pushes a block. The beaver repairs two walls every turn", a_raccoon = "A sticky bomb that waits for the enemy's turn and explodes",
	a_ram = "Lightning that strikes four blocks from above", a_rabbit = "A rocket that flies almost straight", a_turtle = "A shell that breaks through two obstacles. The turtle heals the crew every turn", a_bat = "A sound that passes through walls and heals friends", a_cat = "A flare that calls five cannonballs from the sky", a_octopus = "A vortex that pulls everyone in and explodes", a_dragon = "A meteor that sets everything around on fire",
	k_walrus = "Explodes in the air, a quarter wider", k_hedgehog = "The needles drop straight down", k_owl = "The dart speeds up and flies straight", k_mole = "The drill dives straight down", k_hen = "Four chicks fly out of the egg", k_frog = "The bubble hops once more",
	k_fox = "The bottle splits into three", k_bear = "The barrel drops straight down", k_penguin = "The snowball breaks into four icicles", k_beaver = "The log speeds up and breaks through a block", k_raccoon = "The bomb drops straight down", k_ram = "Lightning strikes right below the shot", k_rabbit = "The rocket flies where you tap",
	k_turtle = "The shell comes back and hits from behind", k_bat = "The sound spreads in a ring", k_cat = "The cannonballs fall right below the flare", k_octopus = "The vortex opens in the air", k_dragon = "The meteor drops fire on its way",

	-- a battle
	begin = "Fire!", your_turn = "Your turn", round = "Round %s", calm = "calm", foe = "Rival", salvo = "Salvo!", salvo_on = "Ready", frozen_all = "Everyone is frozen: turn skipped", squad = "Cannonballs from the sky!", heart_foe = "The enemy island is falling!", heart_own = "Our island is falling!", dome_down = "The dome popped", storm = "The storm is breaking the crystals",
	is_frozen = "%s: frozen", is_tired = "%s: resting this turn", player_1 = "Blue", player_2 = "Red",
	w_miss = "Missed", w_timber = "Timber!", w_splash = "Overboard!", w_ring_x2 = "×2", w_ring_x3 = "×3", w_ring_fire = "Fire", w_ring_giant = "Giant", w_ring_fast = "Faster", w_gift_heal = "Healing", w_gift_coins = "Coins", w_gift_rage = "Salvo closer", w_gift_fix = "Repair",
	pause = "Pause", resume = "Resume", give_up = "Give up", give_up_raid = "A defeat costs %s cups", give_up_trip = "The expedition will end here", give_up_free = "You can play the level again",
	chance = "Second chance", chance_text = "The crystal is whole again, two fighters return and the salvo is ready.", chance_yes = "Get up",
	win = "Victory", lose = "Defeat", player_1_won = "Blue wins", player_2_won = "Red wins", st_kos = "Knocked out", st_blocks = "Blocks broken", st_tricks = "Tricks", gold_x3 = "Gold ×3", get_better = "Get stronger", to_home = "To the island",
	hint_1 = "Hit the lower blocks: the top will fall by itself.", hint_2 = "Tap while the shot is flying and it will do its trick.", hint_3 = "A fighter thrown off the island never comes back.", hint_4 = "Can't see the crystal? The mole and the bat reach through walls.",
	hint_5 = "Damage charges the salvo, both dealt and taken.", hint_6 = "Wood burns. Build with stone against the fox.", hint_7 = "Cover the crystal with two layers of walls, steel is best.", hint_8 = "The wind changes every turn. The aiming line takes it into account.",
	ad_none = "The video didn't load or was closed early, so there is no reward",

	-- the first battles
	lesson_pull = "Pull back and let go", lesson_let = "The further you pull, the further it flies", lesson_power = "The line shows the start of the path. Adjust and shoot again",
	lesson_who = "A fighter rests after a shot. Tap another one to let it shoot", lesson_trick = "Tap now: the shot will do its trick", lesson_heart = "This is the crystal. Break it and the island falls",
	lesson_salvo = "The bar is full. Tap it: the whole crew will shoot", lesson_salvo_go = "Now aim and let go", lesson_build_put = "Pick a block below and tap a cell", lesson_build_red = "The red one will fall. Put something under it", lesson_build_done = "Solid! Tap Done",

	-- raids
	raids = "Raids", raids_text = "Attack other islands, collect cups and climb the leagues.", raid_1 = "Weaker than you", raid_2 = "Your equal", raid_3 = "Stronger than you", raid_chests = "Chests for wins today: %s", week = "Points this week: %s",
	league_1 = "Wooden League", league_2 = "Bronze League", league_3 = "Silver League", league_4 = "Golden League", league_5 = "Crystal League", league_6 = "Captains' League", next_league = "Next: %s gold and %s crystals", league_top = "There is no higher league", league_new = "New league", league_keep = "You can't drop below this league any more.",
	ends_in = "Ends in %s", board = "Weekly leaderboard", board_native_text = "The platform shows the leaderboard", board_open = "Open the leaderboard", board_error = "The leaderboard didn't load. Come back a little later.", board_sign = "Sign in to enter the leaderboard and keep your progress", board_empty = "Nobody yet. Win a raid and be the first.", sign_in = "Sign in", you = "You", player = "Player", sign_fail = "Couldn't sign in, your progress stays on this device",
	news_raids = "Now you can attack other islands. The first wins of the day bring chests.", news_trip = "Seven battles in a row. Choose a boost after every win.", news_end = "All six skies are yours. Collect stars and climb the raid leagues.",

	-- the expedition
	trip_text = "Seven battles in a row, once a day", trip_rules = "After every win you choose one boost that lasts to the end. If you lose, the expedition is over, but the rewards stay.", trip_start = "Set off", trip_later = "Next one in %s", trip_perks = "Boosts", trip_none = "Nothing yet. You choose the first one after a win.", trip_choose = "Choose a boost", fight_n = "Battle %s",
	perk_atk = "Damage +%s%%", perk_hp = "Health +%s%%", perk_wall = "Walls %s%% stronger", perk_core = "Crystal %s%% stronger", perk_rage = "Salvo %s%% charged", perk_line = "Aiming line %s%% longer", perk_calm = "No wind", perk_sky = "Gifts in the sky", perk_gold = "Gold +%s%%", perk_weak = "Enemies %s%% weaker",

	-- the shop
	shop_packs = "Packs", shop_cards = "Cards of the day", resets = "New in %s", sold = "Bought",
	p_starter = "Starter Pack", p_noads = "No Ads", p_legend = "Captain's Pack", p_gems_s = "Handful of Crystals", p_gems_m = "Bag of Crystals", p_gems_l = "Chest of Crystals",
	p_noads_text = "No more ads between battles. Videos for rewards stay.", p_hero = "Fighter: %s", p_once = "Can be bought once", noads_short = "No ads",
	buy_cancel = "Purchase cancelled, you were not charged", buy_none = "The platform's store isn't responding. Try again later.",

	-- tasks
	daily = "Today", weekly = "This week", awards = "Achievements", ach_done = "Achievement: %s",
	q_battle = "Play battles", q_win = "Win", q_ko = "Knock out enemies", q_salvo = "Fire a salvo", q_trick = "Do tricks in flight", q_blocks = "Break blocks", q_sink = "Break crystals", q_upgrade = "Upgrade anything", q_raid = "Go on a raid", q_build = "Rebuild your shelter", q_stars = "Earn new stars", q_all = "Complete all three tasks",
	ach_win_1 = "First win", ach_win_25 = "25 wins", ach_win_100 = "100 wins", ach_ko_50 = "Knock out 50 enemies", ach_ko_500 = "Knock out 500 enemies", ach_blocks_100 = "Break 100 blocks", ach_blocks_2000 = "Break 2000 blocks", ach_sink_5 = "Break 5 crystals", ach_sink_50 = "Break 50 crystals", ach_trick_100 = "100 tricks in flight", ach_fallen_20 = "Throw 20 enemies overboard",
	ach_crew_8 = "8 fighters in the crew", ach_crew_18 = "All 18 fighters", ach_level_5 = "A fighter at level 5", ach_level_10 = "A fighter at level 10", ach_map_20 = "Complete 20 levels", ach_map_60 = "Complete the whole map", ach_stars_60 = "60 stars", ach_stars_180 = "All 180 stars", ach_trip_7 = "Finish an expedition", ach_league_4 = "Golden League", ach_crystal_10 = "Crystal at level 10",

	-- settings
	settings = "Settings", set_sound = "Sounds", set_music = "Music", set_shake = "Screen shake", aim_way = "Aiming", aim_pull = "Pull back", aim_push = "Drag forward", aim_note = "Keys: arrows aim and set power, space shoots and does the trick, E is the salvo",
	rate = "Rate the game", add_home = "Add to home screen", favorite = "Add to favorites", share = "Share", invite = "Invite a friend", community = "Community", games = "More games",
	remind_head = "Boom Bastion", remind_text = "Today's gift is ready",

	-- rivals
	name_1 = "Captain Cupcake", name_2 = "Granny Thunder", name_3 = "Quiet Moose", name_4 = "Redbeard", name_5 = "Master Dumpling", name_6 = "Cat in a Barrel", name_7 = "Angry Yogurt", name_8 = "Moon Badger", name_9 = "Uncle Brick", name_10 = "Mister Pickle",
	name_11 = "Blue Soup", name_12 = "Sir Sofa", name_13 = "Speedy Snail", name_14 = "Raccoon Lawyer", name_15 = "Sir Pancake", name_16 = "Grumbler", name_17 = "Gus the Goose", name_18 = "Iron Hamster", name_19 = "Madame Cactus", name_20 = "Midnight Slipper",
	name_21 = "Count Compote", name_22 = "Tough Nut", name_23 = "Dragon Next Door", name_24 = "Brave Donut", name_25 = "Retired Pirate", name_26 = "Kettle of Fate", name_27 = "Ginger Whirl", name_28 = "Professor Boom", name_29 = "Sleepy Bear", name_30 = "Snow Goat",
	name_31 = "Baron Baguette", name_32 = "Spark", name_33 = "Old Compass", name_34 = "Prickle", name_35 = "Mister Froggy", name_36 = "Teapot Shadow", name_37 = "Merry Hammer", name_38 = "Bee Queen", name_39 = "Terror of the Pier", name_40 = "Last Biscuit",
}
