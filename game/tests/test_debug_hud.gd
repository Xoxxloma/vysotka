extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
## Scripts whose tables the panel does not list from the start, and why: the player's settings (not knobs);
## the root's scripts (KNOB_SKIP's reason); the decrees, built from their id; «Неваляшка», put under the hero
## by its card.
const UNLISTED: Array[String] = [
	"res://autoload/settings.gd", "res://playground.gd", "res://range.gd", "res://run/decrees/", "res://player/tumbler.gd",
]


func _make_hud() -> DebugHud:
	var hud := DebugHud.new()
	add_node(hud)
	return hud


func test_lists_registered_keys_and_new_ones() -> bool:
	Tuning.f(&"hudtest/first", 1.5)
	var hud := _make_hud()
	check(hud.get_spin_box(&"hudtest/first") != null, "key registered before the HUD has a row")
	Tuning.f(&"hudtest/late", 3.0)
	await frames(2)
	var late := hud.get_spin_box(&"hudtest/late")
	check(late != null, "key registered after the HUD gets a row")
	if late != null:
		check_near(late.value, 3.0, "row shows the current value")
	return true


## «Все ручки» lists the knobs of later tiers from the start (KNOB_TABLES): every knob table of a game script
## reaches the panel, however far from a class - a preload (the typists' cap of tier 3, waves/typist_gate.gd
## under WaveDirector), a bus's table (AudioDirector.PSYCHOSIS_TUNING), a registry's row by path (ModuleDb's
## effects, TierDef's dress and the palace's hazards behind it), the run's services behind the director (the
## easter rooms, the Zone's field). Read off the tables: registering them would leave the keys to the next tests.
func test_every_knob_table_of_the_game_reaches_the_panel() -> bool:
	var keys := _keys_of(DebugHud.knob_tables())
	var cap := keys.has(&"t3/typist_alive_max") and keys.has(&"t3/typist_alive_room")
	check(cap, "the typists' cap through WaveDirector's preload")
	check(keys.has(&"wave/timeout"), "WaveDirector's own table still in")
	check(keys.has(&"audio/psy_reverb_wet") and keys.has(&"audio/psy_lowpass_hz"), "the psychosis knobs of the buses")
	check(keys.has(&"aug/kinetic/damage"), "the augments' knobs")
	check(keys.has(&"mod/ram_damage"), "the ram's knobs through ModuleDb's row")
	check(keys.has(&"module/harpoon/damage"), "the harpoon's knobs through ModuleDb's row")
	check(keys.has(&"t4/chandelier_damage"), "the palace's hazards through its dress")
	check(keys.has(&"easter/chance") and keys.has(&"zone/damage"), "the easter rooms behind the run's services")
	var missed: Array[String] = []
	for file in _game_scripts("res://"):
		if UNLISTED.any(func(skip: String) -> bool: return file.begins_with(skip)):
			continue
		var constants := (load(file) as Script).get_script_constant_map()
		for table_name in DebugHud.KNOB_TABLES:
			var table: Variant = constants.get(table_name)
			if table is Dictionary:
				for key: Variant in table:
					if not keys.has(StringName(key)):
						missed.append("%s %s" % [file, key])
	check(missed.is_empty(), "every knob table reaches the panel, missed: %s" % ", ".join(missed))
	return true


func _game_scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	if DebugHud.KNOB_SKIP.has(dir) or dir == "res://addons/" or dir == "res://.godot/":
		return out
	var access := DirAccess.open(dir)
	if access == null:
		return out
	for sub in access.get_directories():
		out.append_array(_game_scripts(dir.path_join(sub) + "/"))
	for file in access.get_files():
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	return out


func _keys_of(tables: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for table in tables:
		for key: Variant in table:
			out.append(StringName(key))
	return out


func test_spin_box_and_tuning_stay_in_sync() -> bool:
	Tuning.f(&"hudtest/sync", 2.0)
	var hud := _make_hud()
	var spin := hud.get_spin_box(&"hudtest/sync")
	check(spin != null, "row exists")
	if spin == null:
		return true
	spin.value = 4.25
	check_near(Tuning.f(&"hudtest/sync", 2.0), 4.25, "editing the spin box writes Tuning")
	Tuning.set_value(&"hudtest/sync", 0.5)
	check_near(spin.value, 0.5, "Tuning changes update the spin box")
	check(hud.changed_values_text().contains("hudtest/sync = 0.5"), "changed values are reported")
	Tuning.reset_all()
	check_near(spin.value, 2.0, "reset_all restores the spin box")
	return true


func test_toggle_hides_panel_and_pointer_check() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	check(not hud.is_panel_visible(), "panel is closed at start so it does not cover the arena")
	check(not hud.is_pointer_over(), "a hidden panel never captures the pointer")
	hud.toggle()
	check(hud.is_panel_visible(), "toggle opens the panel")
	hud.toggle()
	check(not hud.is_panel_visible(), "toggle closes it again")
	return true


func test_panel_state_survives_a_new_hud() -> bool:
	DebugHud.panel_open = false
	var first := _make_hud()
	first.toggle()
	var second := _make_hud()
	check(second.is_panel_visible(), "a HUD created after a reload opens in the state the last one had")
	second.toggle()
	check(not DebugHud.panel_open, "closing is remembered too")
	return true


func test_status_shows_fps_and_no_ammo() -> bool:
	var hud := _make_hud()
	hud.set_panel_open(true)
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(status.text.contains("FPS"), "status line shows fps, got `%s`" % status.text)
	check(status.text.contains("HP"), "status line shows hp, got `%s`" % status.text)
	check(not status.text.contains("AMMO"), "there is no ammo in the game any more, got `%s`" % status.text)
	hud.set_panel_open(false)
	return true


func test_nothing_of_the_host_shows_while_the_panel_is_closed() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(not status.visible, "closed: no fps / hp line on the player's screen")
	for node in hud.get_children():
		if node is Label:
			check(not (node as Label).visible, "closed: no `%s` on the screen" % (node as Label).text)
	check(hud.find_child("Hint", true, false) == null, "and no «F1 — настройка» hint")
	hud.set_panel_open(true)
	await frames(2)
	check(status.visible and status.text.contains("FPS"), "open: the fps / hp line is there")
	check(hud.session_line_text() == RunOverlay.session_text(), "and the session line on top: %s" % hud.session_line_text())
	hud.set_panel_open(false)
	check(not status.visible, "closed again: gone")
	return true


func test_the_session_line_of_the_host() -> bool:
	add_node(DrumController.new())
	RunLog.player_label = "P3-1203"
	var since := RunOverlay.session_started_msec
	# The session began 12 min 31 s ago by the wall clock.
	RunOverlay.session_started_msec = Time.get_ticks_msec() - 751000
	var line := "P3-1203 · 12:31"
	check_eq(RunOverlay.session_text(), line, "label, time of the session")
	var hud := _make_hud()
	hud.set_panel_open(true)
	await frames(1)
	check(hud.session_line_text().begins_with(line.left(-1)), "the panel shows it on top: %s" % hud.session_line_text())
	hud.set_panel_open(false)
	RunLog.player_label = ""
	check(RunOverlay.session_text().begins_with("без метки · "), "no label yet: %s" % RunOverlay.session_text())
	RunOverlay.session_started_msec = since
	return true


func test_closed_panel_builds_no_rows_until_it_is_opened() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	var rows := hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "a closed panel has built nothing")
	for index in 30:
		Tuning.f(StringName("hudtest/lazy_%d" % index), float(index))
	await frames(2)
	rows = hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "new keys cost nothing while it is closed")
	hud.toggle()
	check(hud.get_spin_box(&"hudtest/lazy_29") != null, "opening the panel builds every row")
	hud.toggle()
	return true


# --- the playtest host's part of the panel (rules, sections 9 and 12.6) ---------

func test_player_label_goes_to_the_run_log() -> bool:
	RunLog.player_label = ""
	var hud := _make_hud()
	var field := hud.get_label_field()
	check(field != null, "the panel has a field for the label of the player")
	check_eq(field.placeholder_text, "метка игрока", "and says what it is for")
	field.text = "  Игрок 7 "
	field.text_changed.emit(field.text)
	check_eq(RunLog.player_label, "Игрок 7", "what is typed is the label of the run log, without the spaces around")
	var after_reload := _make_hud()
	check_eq(after_reload.get_label_field().text, "Игрок 7", "the label is still there after the scene is reloaded")
	after_reload.set_player_label("")
	check_eq(RunLog.player_label, "", "and can be cleared")
	return true


func test_typing_the_label_stops_the_game() -> bool:
	var hud := _make_hud()
	hud.set_panel_open(true)
	var field := hud.get_label_field()
	# The game reads its keys from Input, which a focused field does not stop.
	field.grab_focus()
	check(tree.paused, "while the label is typed the game stands still")
	check(hud.is_paused_for_label(), "the panel did it")
	field.text_submitted.emit("Вася")
	check(not field.has_focus(), "Enter gives the keyboard back")
	check(not tree.paused, "and the game goes on")
	# Another screen froze the game: the field leaves it frozen.
	tree.paused = true
	field.grab_focus()
	field.release_focus()
	check(tree.paused, "a game frozen by somebody else stays frozen")
	tree.paused = false
	hud.set_panel_open(false)
	return true


func test_the_label_is_kept_for_the_next_launch() -> bool:
	var path := OS.get_temp_dir().path_join("vysotka_host_%d.cfg" % Time.get_ticks_usec())
	var kept := RunLog.label_path
	RunLog.label_path = path
	var hud := _make_hud()
	var field := hud.get_label_field()
	field.text = " P5-1203 "
	field.text_changed.emit(field.text)
	check(FileAccess.file_exists(path), "the label is written down")
	# The next launch reads it back.
	RunLog.player_label = ""
	check_eq(RunLog.read_player_label(path), "P5-1203", "as it was typed, without the spaces")
	RunLog.label_path = kept
	RunLog.player_label = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return true


func test_save_and_reset_buttons() -> bool:
	var key := StringName("hudtest/saved_%d" % Time.get_ticks_usec())
	Tuning.f(key, 2.0)
	var hud := _make_hud()
	var panel := hud.find_child("Panel", true, false)
	var save := panel.find_child("Save", true, false) as Button
	var reset := panel.find_child("Reset", true, false) as Button
	check(save != null and save.text == "Сохранить", "the panel has `Сохранить`")
	check(reset != null and reset.text == "Сбросить", "and `Сбросить`")
	if save == null or reset == null:
		return true
	# A headless run has no settings file: saving says so and writes nothing.
	Tuning.config_path = ""
	save.pressed.emit()
	check(hud.note_text().contains("не задан"), "without a file the panel says so: %s" % hud.note_text())
	var path := OS.get_temp_dir().path_join("vysotka_hud_%d.cfg" % Time.get_ticks_usec())
	Tuning.config_path = path
	Tuning.set_value(key, 3.5)
	save.pressed.emit()
	check(FileAccess.file_exists(path), "`Сохранить` writes the settings file")
	var file := ConfigFile.new()
	file.load(path)
	check_near(file.get_value(Tuning.CONFIG_SECTION, String(key), 0.0), 3.5, "with the changed value in it")
	check(hud.note_text().contains(path), "the panel says where: %s" % hud.note_text())
	reset.pressed.emit()
	check_near(Tuning.f(key, 2.0), 2.0, "`Сбросить` returns the default")
	check(not FileAccess.file_exists(path), "and removes the file")
	var spin := hud.get_spin_box(key)
	check(spin != null and is_equal_approx(spin.value, 2.0), "the row of the panel shows the default again")
	Tuning.config_path = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return true


func test_panel_buttons_leave_the_keyboard_to_the_game() -> bool:
	var hud := _make_hud()
	for node in hud.find_child("Panel", true, false).find_children("*", "Button", true, false):
		var button := node as Button
		if button.get_parent() is SpinBox:
			continue
		check_eq(button.focus_mode, Control.FOCUS_NONE, "`%s` never takes the keyboard focus" % button.text)
	return true


# --- «ГЛАВНОЕ», «Все ручки», presets --------------------------------------------------

class NewRunSpy:
	extends Node

	var runs: int = 0

	func _ready() -> void:
		add_to_group(Groups.RUN_OVERLAY)

	func start_new_run() -> void:
		runs += 1


func _presets_in_scratch() -> String:
	var folder := "user://test_debug_hud_presets"
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
	DebugHud.presets_dir = folder
	return folder


func _main_keys_in_order() -> Array[StringName]:
	var out: Array[StringName] = []
	for group: Array in DebugHud.MAIN_KEYS:
		for entry: Array in group[1]:
			out.append(entry[0])
	return out


## «ГЛАВНОЕ» shows the registered keys of MAIN_KEYS in their order; one not
## registered yet has no row, and gets one when it comes.
func test_the_main_knobs_by_group_and_the_rest_folded() -> bool:
	Tuning.f(&"creep/hp", 30.0)
	Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"])
	DebugHud.panel_open = true
	DebugHud.all_open = false
	var hud := _make_hud()
	check(hud.main_keys == DebugHud.MAIN_KEYS, "the panel shows MAIN_KEYS")
	var shown := hud.main_keys_shown()
	var expected: Array[StringName] = []
	for key in _main_keys_in_order():
		if Tuning.has_key(key):
			expected.append(key)
	check_eq(shown, expected, "the registered main keys, in the order of MAIN_KEYS")
	check(shown.has(&"creep/hp") and shown.has(&"player/max_hp"), "the creep's and the hero's health among them")
	# A key no part of the game registers: the rows of a list given for the test.
	var late := StringName("test_debug_hud/late_%d" % Time.get_ticks_usec())
	hud.main_keys = DebugHud.MAIN_KEYS + [["Тест", [[late, "поздняя ручка"]]]]
	hud.set_panel_open(false)
	hud.set_panel_open(true)
	check(not Tuning.has_key(late), "control: the late key is not registered")
	check(hud.get_main_spin_box(late) == null, "a key not registered: no row")
	check(not hud.is_all_open(), "«Все ручки» folded at first")
	hud.set_all_open(true)
	check(hud.is_all_open() and DebugHud.all_open, "unfolded by its button, and it stays so for the next panel")
	hud.set_all_open(false)
	Tuning.f(late, 0.25)
	await frames(2)
	check(hud.get_main_spin_box(late) != null, "the key comes: its row with it")
	# One value, two rows: both follow it.
	hud.get_main_spin_box(&"creep/hp").value = 45.0
	check_near(Tuning.base(&"creep/hp", 0.0), 45.0, "a main row sets the value live")
	check_near(hud.get_spin_box(&"creep/hp").value, 45.0, "and the row under «Все ручки» shows it")
	Tuning.set_value(&"creep/hp", 30.0)
	check_near(hud.get_main_spin_box(&"creep/hp").value, 30.0, "a value set elsewhere shows in the main row")
	Tuning.reset_all()
	DebugHud.panel_open = false
	return true


## A preset keeps the values that differ from their defaults; loading it puts the
## rest back to the defaults, applies it and starts a new run.
func test_presets_save_the_changed_values_and_load_into_a_new_run() -> bool:
	# Every base at its default first: a knob another test left changed would be
	# saved too.
	Tuning.reset_all()
	var folder := _presets_in_scratch()
	Tuning.f(&"creep/hp", 30.0)
	Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"])
	Tuning.f(&"strike/solo_cooldown", Strike.TUNING[&"strike/solo_cooldown"])
	DebugHud.panel_open = true
	var hud := _make_hud()
	var spy := NewRunSpy.new()
	add_node(spy)
	Tuning.set_value(&"creep/hp", 50.0)
	Tuning.set_value(&"player/max_hp", 140.0)
	check_eq(hud.save_preset("  тяжёлый крип  "), OK, "saved")
	check(FileAccess.file_exists(folder.path_join("тяжёлый крип.cfg")), "in the folder of presets, by its name")
	var file := ConfigFile.new()
	file.load(folder.path_join("тяжёлый крип.cfg"))
	var saved := file.get_section_keys(Tuning.CONFIG_SECTION)
	check(saved.has("creep/hp") and saved.has("player/max_hp"), "the changed values in it")
	check(not saved.has("strike/solo_cooldown"), "a value at its default is not")
	check_eq(DebugHud.preset_names(), PackedStringArray(["тяжёлый крип"]), "listed")
	check_eq(hud.save_preset("   "), ERR_INVALID_PARAMETER, "no name: nothing saved")
	# Another set of values, then the preset back.
	Tuning.set_value(&"creep/hp", 80.0)
	Tuning.set_value(&"strike/solo_cooldown", Strike.TUNING[&"strike/solo_cooldown"] + 2.0)
	Tuning.set_value(&"player/max_hp", 100.0)
	check_eq(hud.load_preset("тяжёлый крип"), 2, "two values taken")
	check_near(Tuning.base(&"creep/hp", 0.0), 50.0, "the preset's creep")
	check_near(Tuning.base(&"player/max_hp", 0.0), 140.0, "the preset's hero")
	check_near(Tuning.base(&"strike/solo_cooldown", 0.0), Strike.TUNING[&"strike/solo_cooldown"], "a value the preset does not name back to its default")
	check_eq(spy.runs, 1, "and a new run")
	check_eq(hud.load_preset("нет такого"), -1, "a preset that is not there: nothing")
	check_eq(spy.runs, 1, "and no new run")
	Tuning.reset_all()
	DebugHud.panel_open = false
	DebugHud.presets_dir = "user://presets"
	return true


## Typing a preset's name stops the game, as the label does.
func test_typing_a_preset_name_stops_the_game() -> bool:
	_presets_in_scratch()
	DebugHud.panel_open = true
	var hud := _make_hud()
	hud.set_panel_open(true)
	var field := hud.get_preset_field()
	field.grab_focus()
	check(tree.paused and hud.is_paused_for_label(), "the game stands while the name is typed")
	field.text_submitted.emit("")
	check(not field.has_focus() and not tree.paused, "Enter gives the keyboard back, the game goes on")
	hud.set_panel_open(false)
	DebugHud.panel_open = false
	DebugHud.presets_dir = "user://presets"
	return true


## F1's «выдать карту» (rules §8б.13): a card of the cards' registry given to the run now, a level up each press, laid
## on its knobs as a choice's card is; no card's switch knob (*/on) is left to turn - the run holds its cards.
func test_f1_gives_a_card_of_the_registry() -> bool:
	Tuning.add_modifier(&"test_debug_hud", &"run/rewards", Tuning.Op.SET, 1.0)
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	director.begin(2712)
	await physics_frames(2)
	var hud := _make_hud()
	hud.set_panel_open(true)
	var list := hud.find_child("CardList", true, false) as OptionButton
	var give := hud.find_child("GiveCard", true, false) as Button
	check(list != null and give != null, "F1: the cards' list and «выдать карту»")
	if list == null or give == null:
		return true
	check_eq(list.item_count, StyleCards.all_ids().size(), "every card of the registry, no list of its own")
	var at := StyleCards.all_ids().find(&"serum")
	list.select(at)
	var before := Tuning.f(&"player/max_hp", 0.0)
	give.pressed.emit()
	check_eq(director.run.card_level(&"serum"), 1, "given: the run holds it at level 1")
	check(Tuning.f(&"player/max_hp", 0.0) > before, "its modifier on its knob")
	give.pressed.emit()
	check_eq(director.run.card_level(&"serum"), 2, "again: a level up")
	for key: StringName in [&"chronotrail/on", &"hard_landing/on", &"belt/on", &"bolt/on", &"recoil/on", &"cover/on"]:
		check(not Tuning.has_key(key), "no switch knob %s" % key)
	hud.set_panel_open(false)
	Upgrades.clear()
	Tuning.remove_modifiers(&"test_debug_hud")
	return true

func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
