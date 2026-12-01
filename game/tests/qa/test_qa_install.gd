## Acceptance, second pass, rules 8.11-8.13: the install screen on the real scene,
## answered with real input: the keys 1-6, X and Esc, the mouse on the buttons,
## the gamepad (focus and confirm).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const FAST := {&"wave/spawn_telegraph": 0.0, &"loot/module_chance": 1.0, &"creep/damage": 0.0, &"brute/damage": 0.0}
## Section 4 of the rules: the category and the effect of each module.
const CATEGORY: Dictionary[StringName, String] = {
	&"wave": "ударный", &"ram": "ударный", &"uppercut": "ударный",
	&"chain": "стихийный", &"arson": "стихийный", &"stim": "телесный", &"casing": "телесный",
	&"heartburst": "безумный", &"rage": "безумный", &"rewind": "редкий",
}
## The first words of the effect column of section 4 (the screen may say more).
const EFFECT: Dictionary[StringName, String] = {
	&"wave": "Ранит и отбрасывает всех вокруг героя",
	&"ram": "Рывок по прицелу",
	&"uppercut": "Подбрасывает врагов в дуге перед героем",
	&"chain": "Бьёт ближайшего врага",
	&"arson": "Огненная зона перед героем",
	&"stim": "Мгновенно лечит",
	&"casing": "Поглощает следующие удары целиком",
	&"heartburst": "Огромный взрыв вокруг героя",
	&"rage": "Удвоенный урон кулаков",
	&"rewind": "Возвращает героя туда, где он был",
}
const LIMIT_LINE := "Установка на ярусе: %d/1. Поставишь — остальные модули этого яруса уйдут в лом"
const ELITES_LINE := "Элит впереди на ярусе: %d"

var screen: InstallScreen


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, FAST.merged(knobs, true))
	no_hit_stop()
	screen = overlay.install_screen


## A fresh elite of `role` dies beside the hero and its module is picked up with E.
## Returns the module offered ("" when no screen opened).
func _drop_and_pick(role: StringName) -> StringName:
	var elite := spawn(role, player.global_position + Vector3(0.0, 0.0, -1.0), false, true)
	await physics_frames(1)
	kill(elite)
	await physics_frames(2)
	await tap(&"interact")
	await frames(2)
	return screen.offered() if screen.is_open() else &""


func _label(node_name: String) -> String:
	var label := screen.find_child(node_name, true, false) as Label
	return label.text if label != null and label.is_visible_in_tree() else ""


func _check_shows(id: StringName, used: int, ahead: int, where: String) -> void:
	check(screen.is_open(), "§8.11 %s: picking a module up opens the screen" % where)
	check(tree.paused, "§8.11 %s: the game stands still" % where)
	check_eq(_label("ModuleName"), TITLES[id], "§8.11 %s: the name" % where)
	check_eq(_label("Category"), CATEGORY[id], "§8.11 %s: the category" % where)
	check(_label("Effect").begins_with(EFFECT[id]), "§8.11 %s: the effect: %s" % [where, _label("Effect")])
	var traits := _label("Traits")
	check_eq(traits.contains("сильный"), STRONG.has(id), "§8.11 %s: strong or not: %s" % [where, traits])
	check_eq(traits.contains("кустарный"), HANDMADE.has(id), "§8.11 %s: handmade or not: %s" % [where, traits])
	var gain := 8 if HANDMADE.has(id) else 3
	check(traits.contains("+%d" % gain), "§8.11/§5.2 %s: the base of psychosis it brings, +%d: %s" % [where, gain, traits])
	check_eq(_label("Limit"), LIMIT_LINE % used, "§8.11 %s: the limit line, word for word" % where)
	check_eq(_label("ElitesAhead"), ELITES_LINE % ahead, "§8.11 %s: the elites ahead of the level by the table of section 8" % where)
	for chamber in 6:
		var text := screen.chamber_button(chamber).text
		var held := drum.drum.module_at(chamber)
		check(text.begins_with(str(chamber + 1)), "§8.11 %s: chamber %d is numbered" % [where, chamber + 1])
		if held != &"":
			check(text.contains(TITLES[held]), "§8.11 %s: the drum is shown: chamber %d holds %s" % [where, chamber + 1, TITLES[held]])
		check(not screen.chamber_button(chamber).disabled, "§8.11 %s: chamber %d can be chosen" % [where, chamber + 1])


func test_elites_ahead_follow_the_table_of_the_level() -> bool:
	# level/elites 3: on level 1 the elites stand in 1·2 (wave 2), 1·5 and 1·3.
	await _setup(2101)
	await clear_room()
	check(await walk_through(Door.KIND_NEXT), "control: into 1·2")
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(2)
	check_eq(waves.wave_index, 1, "control: the second wave of 1·2, with its elite")
	var elite: Enemy = null
	for enemy in waves.get_enemies():
		if (enemy as Enemy).is_elite:
			elite = enemy
	check(elite != null, "control: the elite creep of 1·2 is there")
	if elite != null:
		place_player(elite.global_position + Vector3(0.0, 0.0, 1.0))
		await physics_frames(1)
		kill(elite)
		await physics_frames(2)
		place_player(director.get_pickups()[0].global_position + Vector3(0.0, 0.0, 1.0))
		await physics_frames(1)
		await tap(&"interact")
		await frames(2)
		var id := screen.offered()
		check(id != &"", "control: the elite's module is offered")
		if id != &"":
			# Ahead: the elites of 1·3 and 1·5; the one of 1·2 is dead.
			_check_shows(id, 0, 2, "1·2")
			await press_key(KEY_ESCAPE)
	await finish()
	# level/elites 5: 1·2 has an elite in each wave; killing the first leaves 4 ahead.
	await _setup(2102, {&"level/elites": 5.0})
	await clear_room()
	await walk_through(Door.KIND_NEXT)
	var first: Enemy = null
	for enemy in waves.get_enemies():
		if (enemy as Enemy).is_elite:
			first = enemy
	check(first != null, "control: an elite in the first wave of 1·2 at level/elites 5")
	if first != null:
		place_player(first.global_position + Vector3(0.0, 0.0, 1.0))
		await physics_frames(1)
		kill(first)
		await physics_frames(2)
		place_player(director.get_pickups()[0].global_position + Vector3(0.0, 0.0, 1.0))
		await physics_frames(1)
		await tap(&"interact")
		await frames(2)
		check_eq(_label("ElitesAhead"), ELITES_LINE % 4, "§8.11 level/elites 5, 1·2 wave 1: ahead the elite of wave 2, of 1·3 and two of 1·5")
		await press_key(KEY_ESCAPE)
	await finish()
	return true


func test_key_of_a_chamber_installs_then_the_level_limit_scraps_with_the_name() -> bool:
	await _setup(2103)
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	var id := await _drop_and_pick(&"brute")
	check(id != &"", "control: a brute's module is offered")
	if id == &"":
		await finish()
		return true
	# Staged room 1·1: the three elites of level 1 are all ahead.
	_check_shows(id, 0, 3, "1·1")
	var base := drum.psychosis_base()
	await press_key(KEY_2)
	check(not screen.is_open(), "§8.11 key 2: the screen closes")
	check(not tree.paused, "§8.11 the game goes on")
	check_eq(director.state, RunDirector.State.FIGHT, "§8.11 in the fight it was in")
	check_eq(drum.drum.module_at(1), id, "§8.11 the module is in chamber 2")
	check_near(drum.psychosis_base(), base + (8.0 if HANDMADE.has(id) else 3.0), "§5.2 the base changes at once")
	check(overlay.hud.drum_widget.is_install_used(), "§8.12 the drum widget shows the install is spent")
	check_eq(director.get_pickups().size(), 0, "§8.11 nothing lies on the floor")
	# The next module of the level goes to scrap at once, with its name.
	var scrap := director.run.scrap
	var second := spawn(&"support", player.global_position + Vector3(0.0, 0.0, -1.0), false, true)
	await physics_frames(1)
	kill(second)
	await physics_frames(2)
	var second_id := director.get_pickups()[0].module_id if director.get_pickups().size() == 1 else &"casing"
	await tap(&"interact")
	await frames(2)
	check(not screen.is_open() and not tree.paused, "§8.12 after the install E opens no screen")
	check(has_caption_with(PackedStringArray(["В ЛОМ: %s (лимит яруса)" % TITLES[second_id]])), "§8.12 the caption is «В ЛОМ: %s (лимит яруса)»" % TITLES[second_id])
	check(overlay.hud.shot_caption.shown_text() == "В ЛОМ: %s (лимит яруса)" % TITLES[second_id], "§8.12 and it is on the screen")
	check_eq(director.run.scrap, scrap + 1, "§8.13 +1 scrap")
	await finish()
	return true


func test_x_scraps_esc_leaves_and_a_taken_chamber_is_replaced() -> bool:
	await _setup(2104)
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	var id := await _drop_and_pick(&"creep")
	await press_key(KEY_X)
	check(not screen.is_open() and not tree.paused, "§8.11 X: «В ЛОМ» closes the screen")
	check_eq(director.run.scrap, 1, "§8.13 a scrapped module is +1 scrap")
	check(not director.is_install_used(), "§8.11 scrapping spends no install")
	check(not drum.drum.module_ids().has(id), "§8.11 the module is not in the drum")
	check_eq(director.get_pickups().size(), 0, "§8.11 nor on the floor")
	id = await _drop_and_pick(&"support")
	await press_key(KEY_ESCAPE)
	check(not screen.is_open() and not tree.paused, "§8.11 Esc: «ОСТАВИТЬ» closes the screen")
	check_eq(director.get_pickups().size(), 1, "§8.11 the module stays on the floor")
	check(not PauseOverlay.is_menu_open(tree), "§8.11 Esc on the screen does not open the pause menu")
	await tap(&"interact")
	await frames(2)
	check(screen.is_open() and screen.offered() == id, "§8.11 it can be picked up again")
	# Chamber 1 holds the shock wave: a replacement.
	await press_key(KEY_1)
	check_eq(drum.drum.module_at(0), id, "§8.11 key 1 puts it into the taken chamber 1")
	check(not drum.drum.module_ids().has(&"wave"), "§8.11 the wave is out")
	check_eq(director.run.scrap, 2, "§8.13 the replaced module is +1 scrap")
	await finish()
	return true


func test_the_mouse_on_the_buttons() -> bool:
	await _setup(2105)
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await _drop_and_pick(&"creep")
	await click(screen.get_leave_button())
	check(not screen.is_open() and director.get_pickups().size() == 1, "§8.11 a click on «ОСТАВИТЬ» leaves the module lying")
	await tap(&"interact")
	await frames(2)
	await click(screen.get_scrap_button())
	check(not screen.is_open() and director.run.scrap == 1, "§8.11 a click on «В ЛОМ» scraps it")
	var id := await _drop_and_pick(&"brute")
	await click(screen.chamber_button(3))
	check(not screen.is_open(), "§8.11 a click on a chamber closes the screen")
	check_eq(drum.drum.module_at(3), id, "§8.11 a click on chamber 4 installs there")
	await finish()
	return true


func test_the_gamepad_moves_the_focus_and_confirms() -> bool:
	await _setup(2106)
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	var id := await _drop_and_pick(&"support")
	var focused := screen.get_viewport().gui_get_focus_owner()
	var start := -1
	for chamber in 6:
		if screen.chamber_button(chamber) == focused:
			start = chamber
	check(start >= 0, "§8.11 the gamepad: a chamber has the focus when the screen opens")
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	focused = screen.get_viewport().gui_get_focus_owner()
	var moved := -1
	for chamber in 6:
		if screen.chamber_button(chamber) == focused:
			moved = chamber
	check(moved >= 0 and moved != start, "§8.11 the d-pad moves the focus to another chamber: %d -> %d" % [start + 1, moved + 1])
	await press_pad(JOY_BUTTON_START)
	check(not screen.is_open() and not tree.paused, "§8.11 Start (pause) leaves the screen")
	check_eq(director.get_pickups().size(), 1, "§8.11 the module stays on the floor")
	# Q-3 (fixed): rules 8.11 and 9, the screen is answered from the gamepad too:
	# A confirms the chamber that has the focus.
	await tap(&"interact")
	await frames(2)
	check(screen.is_open(), "control: the module is picked up again")
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	focused = screen.get_viewport().gui_get_focus_owner()
	var chosen := -1
	for chamber in 6:
		if screen.chamber_button(chamber) == focused:
			chosen = chamber
	check(chosen >= 0, "control: a chamber has the focus")
	await press_pad(JOY_BUTTON_A)
	check(not screen.is_open() and not tree.paused, "§8.11 A confirms the focused chamber and closes the screen")
	if chosen >= 0:
		check_eq(drum.drum.module_at(chosen), id, "§8.11 the module went into chamber %d" % (chosen + 1))
	await finish()
	return true


func test_space_installs_nothing_and_a_module_the_drum_has_cannot_be_installed() -> bool:
	await _setup(2107)
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await _drop_and_pick(&"creep")
	await press_key(KEY_SPACE)
	check(screen.is_open(), "§8.11 Space (the dash, pressed by reflex) does not answer the screen")
	await press_key(KEY_ESCAPE)
	# The drum already holds the module offered (a test setup: loot never drops one).
	var pickup := director.get_pickups()[0]
	pickup.module_id = &"chain"
	await tap(&"interact")
	await frames(2)
	check(screen.is_open(), "control: the screen is open for the chain")
	for chamber in 6:
		check(screen.chamber_button(chamber).disabled, "§8.11 a module the drum holds cannot go into chamber %d" % (chamber + 1))
	await press_key(KEY_4)
	check(screen.is_open(), "§8.11 the key of an unavailable chamber does nothing")
	check_eq(drum.drum.module_ids().count(&"chain"), 1, "§3.1 the drum never holds a module twice")
	await press_key(KEY_ESCAPE)
	check(not screen.is_open() and not tree.paused, "control: Esc closes it")
	await finish()
	return true
