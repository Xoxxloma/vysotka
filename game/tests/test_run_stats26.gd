## Rules §8яж (A6, the author's plan 26: «урон по герою — по каждому врагу и
## атаке, выстрелы по каморам, осечки, сорванные удары, пик психоза и дно; игроку
## — понятно, отчего умер; те же данные — в лог») with the critic's §8яж.6: one sum
## of RunLog's records (RunLog.end_stats) in RunDirector.summary()["stats"] and the
## log's result["stats"]; «Добил: враг — атака», the last 10 s by who; the room's
## hazards, the fall, the Brigade's chain and the glitch as their own rows; every
## attack's word a key of the strings table; EndScreen with them in full, the
## shelter's plate short and held till E / a punch / Esc.
extends TestCase

const SOURCE := &"test_run_stats26"
const BRUTE_SCENE := preload("res://enemies/brute.tscn")

var _scene: Node
var _sources: Array[Node] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	for source in _sources:
		if is_instance_valid(source):
			source.free()
	_sources.clear()
	Input.action_release(&"interact")
	super()


func _main(end_screen: float) -> void:
	Tuning.remove_modifiers(SOURCE)
	for row: Array in [[&"run/basement", 0.0], [&"story/intro", 0.0], [&"run/end_screen", end_screen], [&"room/fade", 0.0],
			[&"wave/spawn_telegraph", 0.0], [&"creep/damage", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2026)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	await physics_frames(5)


## An enemy of the game's own scene as a hit's source, out of the tree.
func _brute() -> Enemy:
	var brute := BRUTE_SCENE.instantiate() as Enemy
	_sources.append(brute)
	return brute


func _creep() -> Enemy:
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	_sources.append(creep)
	return creep


## The hits of a fight: a creep's lunges, a brute's piston and charge, a pipe's jet,
## a fall, the Brigade's chain, a glitch's shock (the log hears them as the hero's).
func _blows(brute: Enemy, creep: Enemy) -> void:
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.ZERO, 0.0, Brute.PISTON_TAG))
	Events.player_hit.emit(HitInfo.make(30.0, HitInfo.KIND_AREA, brute, Vector3.ZERO, 0.0, Brute.CHARGE_TAG))
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, EnvTarget.TAGS[EnvTarget.KIND_PIPE]))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Player.FALL_TAG))
	Events.player_hit.emit(HitInfo.make(12.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, BrigadeChain.TAG))


func _who(stats: Dictionary, who: String) -> Dictionary:
	for entry: Dictionary in stats.get("who", []):
		if entry["who"] == who:
			return entry
	return {}


## The run's results in the game: summed from the log's rooms, in the summary and
## the log's result; «Добил» the blow that took the last of his health.
func test_the_results_are_the_log_s_sum_and_name_the_last_blow() -> bool:
	await _main(1.0)
	var director: RunDirector = _scene.get(&"director")
	var player: Player = _scene.get(&"player")
	var run_log: RunLog = _scene.get(&"run_log")
	var brute := _brute()
	var creep := _creep()
	_blows(brute, creep)
	var ended: Array[Dictionary] = []
	director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	# Task 48.5: two cards taken - one twice, a style card's once (task 53: its poster too).
	director.run.upgrades[&"serum"] = 2
	director.run.upgrades[&"keen_eye"] = 1
	# The last blow: the brute's piston through his health (Player -> Events.player_hit).
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA, brute, Vector3.ZERO, 0.0, Brute.PISTON_TAG))
	for i in 120:
		if not ended.is_empty():
			break
		await physics_frames(1)
	check_eq(ended.size(), 1, "control: the run ended")
	if ended.is_empty():
		return true
	# Task 48.5: the run's cards in its summary, as taken (set before the death below).
	check_eq(ended[0].get("cards", {}), {&"serum": 2, &"keen_eye": 1}, "48.5 the summary's cards: the run's, with their times")
	var stats: Dictionary = ended[0].get("stats", {})
	check(not stats.is_empty(), "§8яж.1 the summary has the results")
	var health_damage := 8.0 + 8.0 + 20.0 + 30.0 + 10.0 + 25.0 + 12.0 + 1000.0
	# The log's own numbers: the rooms' damage_taken.
	var rooms: Array = run_log.snapshot().get("rooms", [])
	var logged := 0.0
	for room: Dictionary in rooms:
		logged += float(room.get("damage_taken", 0.0))
	check_near(float(stats.get("damage_total", -1.0)), logged, "§8яж.1 all of it is the log's own sum", 0.05)
	check(float(stats.get("damage_total", 0.0)) >= health_damage, "control: every blow counted: %s" % stats.get("damage_total"))
	var hurt: Dictionary = _who(stats, "brute")
	check_eq(String(hurt.get("name", "")), "Громила", "§8яж.1 the enemy by its own name")
	check_eq((stats.get("who", [{}]) as Array)[0].get("who"), "brute", "§8яж.2 the worst first")
	var attacks: Array = hurt.get("attacks", [])
	check(attacks.size() == 2 and attacks[0]["how"] == "piston" and attacks[1]["how"] == "charge", "§8яж.1 its attacks, worst first, none of 0: %s" % [attacks])
	for entry: Dictionary in stats.get("who", []):
		check(float(entry["damage"]) > 0.0 or int(entry["hits"]) > 0, "no row of nothing: %s" % [entry])
	var lunges: Dictionary = _who(stats, "creep")
	check(not lunges.is_empty() and int(lunges["hits"]) == 2 and is_equal_approx(float(lunges["damage"]), 16.0), "§8яж.1 the creep: 2 lunges, 16: %s" % [lunges])
	# §8яж.6: the hazards, the fall, the chain - rows of their own (§8яу.1: no glitch's).
	for thing: String in ["pipe_jet", "fall", RunLog.WHO_BRIGADE]:
		check(not _who(stats, thing).is_empty(), "§8яж.6 «%s» a row of its own" % thing)
	check_eq(stats.get("last_blow", {}), {"who": "brute", "name": "Громила", "how": "piston"}, "§8яж.6 «Добил»: the brute's piston")
	var recent: Array = stats.get("recent", [])
	check(not recent.is_empty() and recent[0]["who"] == "brute", "§8яж.6 the last 10 s, worst first: %s" % [recent])
	check_near(float(stats.get("recent_total", 0.0)), float(stats.get("damage_total", 0.0)), "§8яж.6 all of it within the last 10 s here", 0.05)
	# The same in the log's result.
	var result: Dictionary = run_log.snapshot().get("result", {})
	var logged_stats: Dictionary = result.get("stats", {})
	check_near(float(logged_stats.get("damage_total", -1.0)), float(stats["damage_total"]), "§8яж.1 the log's result has them too", 0.05)
	check_eq(logged_stats.get("last_blow", {}), stats["last_blow"], "the same last blow")
	# EndScreen (run/end_screen 1): «Убил» who and how, the results under it.
	var overlay := _scene.get(&"overlay") as RunOverlay
	await seconds(1.6)
	check(overlay.end_screen.is_open(), "control: the end screen")
	var text := overlay.end_screen.get_text()
	check(text.contains("Громила — поршень"), "§8яж.6 «Убил»: who and how: %s" % text.replace("\n", " | "))
	check(text.contains(Strings.of(RunStatsView.DAMAGE_TITLE)), "§8яж.2 «Кто бил»")
	check(text.contains(RunStatsView.who_name({"who": "pipe_jet"})) and not text.contains("pipe_jet"), "§8яж.6 the pipe by its word")
	check(text.contains(RunStatsView.who_name({"who": RunLog.WHO_BRIGADE})) and text.contains(RunStatsView.how_name("brigade_chain") + RunStatsView.NB + "12"), "§8яж.6 «Бригада — цепь 12»")
	check_eq(overlay.end_screen.cards_view().ids(), [&"serum", &"keen_eye"] as Array[StringName], "48.5 the run's cards on the end screen")
	check(text.contains(Upgrades.title_of(&"serum")), "48.5 a card's name on it")
	return true


## The shelter's plate: short (WHO_SHORT worst, «Добил», the shots with the
## misfires, the psychosis), no more by itself after SHOW_SEC; E after its first
## second shuts it; its text() the line as before.
func test_the_shelter_plate_short_and_held_till_e() -> bool:
	var plate := SummaryPlate.new()
	add_node(plate)
	await frames(1)
	var summary := {
		"victory": false, "level": 1, "rooms_done": 3, "scrap": 40, "psychosis": 55.0, "tier": 1,
		"stats": {
			"last_blow": {"who": "brute", "name": "Громила", "how": "piston"},
			"recent": [{"who": "brute", "name": "Громила", "damage": 50.0, "hits": 2}],
			"damage_total": 120.0, "hits_total": 7,
			"who": [
				{"who": "brute", "name": "Громила", "damage": 50.0, "hits": 2, "attacks": [{"how": "piston", "damage": 20.0, "hits": 1}, {"how": "charge", "damage": 30.0, "hits": 1}]},
				{"who": "press_blow", "name": "", "damage": 30.0, "hits": 1, "attacks": []},
				{"who": "creep", "name": "Крип", "damage": 24.0, "hits": 3, "attacks": [{"how": "lunge", "damage": 24.0, "hits": 3}]},
				{"who": "fall", "name": "", "damage": 16.0, "hits": 1, "attacks": []},
			],
			"shots": {"wave": 5, "chain": 1}, "shots_total": 6, "misfires": {"empty": 2}, "misfires_total": 2,
			"broken": {"hit": 1}, "broken_total": 1, "psychosis_peak": 86.0, "psychosis_floor": 20.0,
		},
	}
	plate.show_summary(summary)
	check_eq(plate.text(), SummaryPlate.line_of(summary), "§8н.8 its line as before")
	var text := plate.stats_text()
	check(text.begins_with(Strings.of(RunStatsView.KILLED_BY)), "§8яж.6 «Добил» first: %s" % text.replace("\n", " | "))
	check(text.contains("Громила — поршень"), "§8яж.6 who and how")
	check(text.contains(RunStatsView.who_name({"who": "press_blow"}) + ": 30"), "§8яж.6 the press a row of its own: %s" % text.replace("\n", " | "))
	check(not text.contains(RunStatsView.who_name({"who": "fall"}) + ":"), "§8яж.6 only the three worst on the plate")
	check(text.contains(RunStatsView.module_name("wave") + RunStatsView.NB + "×5") and text.contains(RunStatsView.module_name("chain") + RunStatsView.NB + "×1"), "§8яж.6 the shots by chamber")
	check(text.contains(RunStatsView.misfires_inline(2)), "§8яж.6 the misfires in the shots' line")
	check(text.contains(Strings.of(RunStatsView.PSYCHOSIS_PEAK) + ": 86") and text.contains(Strings.of(RunStatsView.PSYCHOSIS_FLOOR) + ": 20"), "§8яж the psychosis' peak and floor")
	check(not text.contains(Strings.of(RunStatsView.BROKEN)), "§8яж.6 the broken strikes in the full list only")
	check(not text.to_lower().contains("смерт"), "story.md: no «смерть» on it")
	check(plate.is_held() and plate.close_hint.visible, "§8яж.4 «{interact} — дальше» under it")
	await seconds(SummaryPlate.SHOW_SEC + 0.5)
	check(plate.is_open(), "§8яж.4 held past %.0f s" % SummaryPlate.SHOW_SEC)
	Input.action_press(&"interact")
	await frames(2)
	Input.action_release(&"interact")
	await frames(1)
	check(not plate.is_open(), "§8яж.4 E shuts it")
	# No results (an old summary): as before - gone by itself.
	plate.show_summary({"level": 1, "rooms_done": 1, "scrap": 0, "psychosis": 0.0})
	check(not plate.is_held() and plate.stats_text().is_empty() and not plate.close_hint.visible, "§8н.8 no results: the line alone")
	return true


## The longest results a run of two tiers gives (the frame check's, a6_frames.gd).
static func long_summary() -> Dictionary:
	return {
		"victory": false, "level": 2, "tier": 2, "tier_name": "Цеха", "room": 5, "rooms": 7, "rooms_done": 11, "scrap": 140,
		"psychosis": 72.0, "time_sec": 1234.0, "kills": 87, "seed": 123456, "killer": "Громила",
		# Task 48.5: more cards than shown, long names (task 53: every card its poster).
		"cards": {&"serum": 2, &"karepin": 1, &"servo": 1, &"keen_eye": 1, &"synapse": 1, &"tsiatim": 1, &"recuperator": 1,
			&"dodge": 1, &"nanorem": 2, &"otlichnik": 1, &"execute": 1, &"damper": 1, &"second_wind": 1, &"chronotrail": 1,
			&"tupolin": 1, &"hydraulics": 1},
		"stats": {
			"last_blow": {"who": "brute", "name": "Громила", "how": "piston"},
			"recent": [{"who": "brute", "name": "Громила", "damage": 64.0, "hits": 3}, {"who": "press_blow", "name": "", "damage": 40.0, "hits": 1},
				{"who": "shock", "name": "Стахановец", "damage": 18.0, "hits": 2}],
			"recent_total": 122.0, "recent_sec": 10.0, "damage_total": 1268.0, "hits_total": 74,
			"who": [
				{"who": "brute", "name": "Громила", "damage": 420.0, "hits": 14, "attacks": [{"how": "circle", "damage": 200.0, "hits": 8}, {"how": "piston", "damage": 160.0, "hits": 4}, {"how": "charge", "damage": 60.0, "hits": 2}]},
				{"who": "boss", "name": "Трёхликая", "damage": 310.0, "hits": 12, "attacks": [{"how": "boil_puddle", "damage": 120.0, "hits": 5}, {"how": "keys", "damage": 100.0, "hits": 4}, {"how": "slam", "damage": 90.0, "hits": 3}]},
				{"who": "shock", "name": "Стахановец", "damage": 220.0, "hits": 22, "attacks": [{"how": "lunge", "damage": 220.0, "hits": 22}]},
				{"who": "press_blow", "name": "", "damage": 120.0, "hits": 3, "attacks": []},
				{"who": "brigade", "name": "", "damage": 98.0, "hits": 7, "attacks": [{"how": "brigade_chain", "damage": 98.0, "hits": 7}]},
				{"who": "shooter", "name": "Стрелок", "damage": 60.0, "hits": 12, "attacks": [{"how": "rivet", "damage": 40.0, "hits": 10}, {"how": "fire", "damage": 20.0, "hits": 2}]},
				{"who": "glitch", "name": "", "damage": 40.0, "hits": 0, "attacks": []},
			],
			"shots": {"wave": 14, "heartburst": 6, "chain": 5, "arson": 3, "stun": 3, "": 2}, "shots_total": 33,
			"misfires": {"empty": 4, "tax": 2, "jammed": 1}, "misfires_total": 7,
			"broken": {"hit": 3, "stun": 1}, "broken_total": 4, "psychosis_peak": 96.0, "psychosis_floor": 30.0,
		},
	}


## §8яж.6: the plate with the longest results ends over the house's plate in the
## shelter (GameHud.HOUSE_LOW); the end screen's full list stays on the screen.
func test_the_plate_over_the_house_s_the_end_screen_on_the_screen() -> bool:
	var plate := SummaryPlate.new()
	add_node(plate)
	plate.show_summary(long_summary())
	await frames(3)
	var screen := plate.panel.get_viewport_rect().size
	var rect := plate.panel.get_global_rect()
	check(rect.end.y < screen.y * GameHud.HOUSE_LOW, "§8яж.6 the plate over the house's: ends %.0f, the house's from %.0f" % [rect.end.y, screen.y * GameHud.HOUSE_LOW])
	check(absf(rect.get_center().x - screen.x * 0.5) < 2.0 and rect.position.x >= 0.0 and rect.end.x <= screen.x, "centred, on the screen: %s of %s" % [rect, screen])
	var end_screen := EndScreen.new()
	add_node(end_screen)
	end_screen.show_summary(long_summary())
	await frames(3)
	var panel := end_screen.get_panel().get_global_rect()
	check(panel.position.y >= 0.0 and panel.end.y <= screen.y and panel.position.x >= 0.0 and panel.end.x <= screen.x, "§8яж the end screen's list on the screen: %s of %s" % [panel, screen])
	return true


## §8яж.6 (the critic's): every attack the log can name has its word - the tags of
## the enemies that hit him, the roles' untagged blows, the kinds, the hazards, the
## fall, the chain - so no «env_press» or «piston» shows raw.
func test_every_attack_has_its_word() -> bool:
	var hows: Array[String] = []
	# The tags of everything that hits the hero (their scripts' *TAG constants).
	var hitters: Array[GDScript] = [Boss, Brute, BossChunk, BossKeysThrow, BossKnife, FireBottle, FirePuddle, Fused, HouseCore,
		Kamikaze, Loader, Rivet, RoofAntenna, RoofBeam, Welder]
	# Tags that never land on him: the shaft's and the wall's (on enemies), the brute's grab is his own row.
	var not_on_him: Array[String] = ["shaft", "wall"]
	for script in hitters:
		var constants := script.get_script_constant_map()
		for name: String in constants:
			if name.ends_with("TAG") and constants[name] is StringName and not not_on_him.has(String(constants[name])):
				hows.append(String(RunLog.ATTACK_BY_TAG.get(constants[name], String(constants[name]))))
	for how: String in RunLog.ATTACK_BY_ROLE.values():
		hows.append(how)
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_AREA, HitInfo.KIND_CONTACT, HitInfo.KIND_THROW]:
		hows.append(String(kind))
	for attack: String in RunLog.ATTACK_BY_SHOOTER_TAG.values():
		hows.append(RunLog.attack_parts(attack)[1])
	check_eq(RunLog.attack_parts("brigade_chain"), [RunLog.WHO_BRIGADE, "brigade_chain"] as Array[String], "§8яж.6 the chain the Brigade's")
	check(not RunStatsView.word_of(RunStatsView.WHO_BRIGADE).is_empty() and not RunStatsView.how_name("brigade_chain").is_empty(), "«Бригада — цепь» has its words")
	for thing: String in RunLog.ATTACK_BY_HAZARD.values() + ["fall"]:
		check_eq(RunLog.attack_parts(thing), [thing, ""] as Array[String], "§8яж.6 «%s» a who of its own" % thing)
		check(not RunStatsView.how_name(thing).is_empty(), "§8яж.6 «%s» has its word" % thing)
	var missing: Array[String] = []
	for how in hows:
		if RunStatsView.how_name(how).is_empty() and not missing.has(how):
			missing.append(how)
	check_eq(missing, [] as Array[String], "§8яж.6 every attack's word in strings.csv (STATS_HIT_*)")
	check(hows.size() > 20, "control: the attacks found: %d" % hows.size())
	# The roles with "_" in them cut right; a word-less attack shows its who alone.
	check_eq(RunLog.attack_parts("house_core_core_fall"), ["house_core", "core_fall"] as Array[String], "the core's fall")
	check_eq(RunLog.attack_parts("kamikaze_kamikaze_blast"), ["kamikaze", "kamikaze_blast"] as Array[String], "the kamikaze's blast")
	check_eq(RunStatsView.blow_text({"who": "creep", "name": "Крип", "how": "no_such_attack"}), "Крип", "no word: the enemy alone")
	return true


## The reasons and the substitutions never break: a text without its %d gets the number after it.
func test_the_words_never_break() -> bool:
	check_eq(RunStatsView.word_of(&"STATS_NO_SUCH_KEY"), "", "no key: no word")
	var text := RunStatsView.fmt(&"STATS_NO_SUCH_KEY", [3])
	check(text.ends_with("3"), "a text with no slot: the number after it: %s" % text)
	var stats := {"misfires": {"empty": 2, "jammed": 1, "unknown_reason": 4}, "misfires_total": 7}
	var view := RunStatsView.new()
	add_node(view)
	view.show_stats({"victory": true, "stats": stats.merged({"who": [], "shots": {}})})
	var shown := view.get_text()
	check(not shown.contains(Strings.of(RunStatsView.KILLED_BY)), "a victory: no «Добил»")
	check(shown.contains("7: "), "the misfires' count: %s" % shown.replace("\n", " | "))
	check(not shown.contains("unknown_reason"), "a reason with no word left out")
	return true


## Task 48.5 (the author: «карточка, которая после игры отображается, её бы тоже в
## общем дизайне отрисовать»): the plate and the end screen in the pause's design -
## its plate (dark, our ochre's rim), its inks alone on every word (cream, its dim,
## UI_HEAD; no white, no signal colour); the line's place a heading and its numbers
## tiles; the run's cards as «Прокачка» shows them - a poster's top, a frame with a
## letter for one without, «×N» on one taken again, the most shown and «и ещё N»;
## no cards, no «Улучшения».
func test_the_end_in_the_pause_s_design_with_the_run_s_cards() -> bool:
	var plate := SummaryPlate.new()
	add_node(plate)
	var summary := long_summary()
	plate.show_summary(summary)
	await frames(2)
	_check_design(plate.panel, "the plate")
	check_eq(plate.label.text, "Ярус 2 · Цеха", "48.5 the line's place its heading")
	var tiles := PackedStringArray()
	for tile in plate.tiles.get_children():
		tiles.append("%s %s" % [(tile.get_node(^"Word") as Label).text, (tile.get_node(^"Number") as Label).text])
	check_eq(", ".join(tiles), "комнат 11, лом +140, психоз 72", "48.5 its numbers, a tile each")
	check_eq(plate.text(), SummaryPlate.line_of(summary), "§8н.8 text() the line as before")
	check_eq(plate.cards.ids().size(), 16, "48.5 all the run's cards counted")
	check_eq(plate.cards.views().size(), SummaryPlate.CARDS_MOST, "48.5 the most shown")
	check(plate.cards_text().ends_with(RunStatsView.fmt(RunStatsView.DAMAGE_MORE, [16 - SummaryPlate.CARDS_MOST])), "48.5 «и ещё N» for the rest: %s" % plate.cards_text())
	var serum := plate.cards.views()[0] as Control
	var art := serum.find_child("Art", true, false) as TextureRect
	check(art != null and art.texture is AtlasTexture and (art.texture as AtlasTexture).atlas == CardChoiceScreen.poster_of(&"serum"), "48.5 a card with a poster: its top, as «Прокачка»")
	# Task 67: the copies are levels - the one taken twice its marks ●●○, no «×2».
	var level := serum.find_child("Pips", true, false)
	check(level != null and preload("res://ui/level_pips.gd").glyphs(level.call(&"marks")) == "●●○", "67 the one taken twice: level 2, ●●○")
	check(serum.find_child("Times", true, false) == null, "67 no «×2»")
	# Task 53: a style's card has its poster now («Глазомер») - its top as well; the
	# frame is a card's with no picture (none in the catalog: an id outside it).
	var eye := (plate.cards.views()[3] as Control).find_child("Art", true, false) as TextureRect
	check(eye != null and eye.texture is AtlasTexture and (eye.texture as AtlasTexture).atlas == CardChoiceScreen.poster_of(&"keen_eye"), "task 53: a style's card («Глазомер») its poster's top")
	check((plate.cards.views()[3] as Control).find_child("Frame", true, false) == null, "task 53: and no frame on it")
	check(CardChoiceScreen.poster_of(&"no_poster_card") == null, "control: a card outside the posters")
	var bare := (plate.cards.get_script() as GDScript).call(&"card_view", &"no_poster_card", 1) as Control
	add_node(bare)
	check(bare.find_child("Frame", true, false) is CardFrame and bare.find_child("Art", true, false) == null, "48.5 a card with no poster: its frame")
	for view in plate.cards.views():
		var name_label := view.find_child("Name", true, false) as Label
		var font := name_label.get_theme_font(&"font")
		var px := name_label.get_theme_font_size(&"font_size")
		for word in name_label.text.split(" ", false):
			check(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= name_label.size.x, "48.5 «%s» whole in its box" % word)
	var end_screen := EndScreen.new()
	add_node(end_screen)
	end_screen.show_summary(summary)
	await frames(2)
	_check_design(end_screen.get_panel(), "the end screen")
	check_eq(end_screen.cards_view().views().size(), EndScreen.CARDS_MOST, "48.5 the end screen's cards, the most shown")
	# No cards: no «Улучшения».
	summary["cards"] = {}
	plate.show_summary(summary)
	end_screen.show_summary(summary)
	await frames(1)
	check(not plate.cards.visible and plate.cards_text().is_empty() and not end_screen.cards_view().visible, "48.5 no cards, no «Улучшения»")
	return true


## The pause's plate and its inks on every visible word of `panel`.
func _check_design(panel: PanelContainer, what: String) -> void:
	var box := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	var pause := PauseOverlay.panel_box()
	check(box != null and box.border_color.is_equal_approx(pause.border_color) and box.bg_color.is_equal_approx(pause.bg_color), "48.5 %s: the pause's plate" % what)
	var inks: Array[Color] = [PauseOverlay.PAPER, PauseOverlay.PAPER_DIM, PauseOverlay.INK_HEAD]
	var words := 0
	for node in panel.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.is_empty():
			continue
		words += 1
		var ink := label.get_theme_color(&"font_color")
		check(inks.any(func(c: Color) -> bool: return c.is_equal_approx(ink)), "48.5 %s: «%s» in the pause's inks, not %s" % [what, label.text, ink])
	check(words > 10, "control: %s has its words (%d)" % [what, words])
