## Acceptance, task 63 (rules §8яс.17-24, §12.7; 81b2f11f, 675edff7, faed259b; the author: «мне нужно
## сделать по 2-3 забега каждым типом (для этого тебе видимо нужно будет мне как то генерить карточки так
## чтобы я собирал один тип)»; «с какой то средней прокачки чтобы не умирать сразу»):
## - §8яс.17: «Стиль забега» in the pause - each press the next style, kept in the player's settings; a
##   choice mid-run says «(со следующего забега)»;
## - §8яс.18-21: a run of one style (the setting fixed before its first room) - every choice of upgrades
##   after a room holds only that style's cards and the neutral ones; with step 2 of the styles the
##   crossings only with it in their pair; the record's header says `run_style`;
## - §8яс.24: in such a run the meta is the preset «средняя» whatever the save holds, the save's purchases
##   untouched; «любой» - the save's;
## - §12.7: the events' file beside the record - every line valid JSON, no indent, its head (format, seed,
##   the streams' columns), a line a closed room {level, room, codes, rows}; the room's counters add up to
##   its sums: `by_tag` damage = `damage_dealt`, `attacks` hits = `hits_taken_by`.
## The real game: main.tscn, the drum's loop with its rewards, an upgrade after every room, the cards
## taken by their keys, the room left through its door.
extends "res://tests/qa/qa_base.gd"

const RUN := {
	&"run/rewards": 1.0, &"reward/upgrade_every": 1.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"brute/leap_damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0,
	&"env/count_max": 0.0,
}
const SETTINGS_PATH := "user://qa_style63_settings.cfg"
var META_PATH: String = qa_meta_path("style63")
## §8яс.24: «средняя» - the rule's list (by the shop's ids), «Вторая попытка» 1 among them.
const MID: Dictionary = {
	&"health": 4, &"rest": 2, &"guard": 2, &"stabilizer": 2, &"armor": 2, &"fists": 2, &"drive": 2, &"cock": 2,
	&"long_dash": 1, &"booster": 2, &"aim": 2, &"calibration": 2, &"clock": 2, &"servo": 2, &"pneumo": 1,
	&"mod_arson": 1, &"mod_decoy": 1, &"mod_chain": 1, &"mod_white_noise": 1, &"second_wind": 1,
}
## §8яс.24: 3590 of scrap («Здоровье» at its new prices, a life).
const MID_SCRAP := 3590
## §12.7: the streams of the events' file.
const STREAMS: Array[String] = ["fist", "swing", "dash", "strike", "hit_in", "shot", "psy", "heal", "breakdown", "try"]

var _dir := ""


func _settings(style: StringName) -> void:
	Settings.path = SETTINGS_PATH
	Settings.reload()
	Settings.set_run_style(style)


func _settings_back() -> void:
	Settings.set_run_style(&"")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	Settings.path = ""
	Settings.reload()


func _meta(steps: Dictionary) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))


func _meta_back() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, RUN.merged(knobs, true))
	no_hit_stop()
	keyboard_device()
	_dir = OS.get_user_data_dir().path_join("qa_style63_%d" % OS.get_process_id())
	(main.get(&"run_log") as RunLog).directory = _dir
	await physics_frames(3)


func _cleanup_dir() -> void:
	if _dir.is_empty() or not DirAccess.dir_exists_absolute(_dir):
		return
	for file in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)


func _read_log() -> Dictionary:
	var log := main.get(&"run_log") as RunLog
	log.flush()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(log.file_path())) if FileAccess.file_exists(log.file_path()) else null
	return data if data is Dictionary else {}


## What is wrong with card `id` in a run of `style` ("" nothing).
static func _foreign(id: StringName, style: StringName) -> String:
	if StyleCards.crossings().has(id):
		return "" if StyleCards.pair(id).has(style) else "the crossing «%s» of %s" % [id, StyleCards.pair(id)]
	var own := Styles.style_of(id)
	return "" if own == &"" or own == style else "«%s» of %s" % [id, own]


## E by `pickup`: true when its choice opened.
func _open(pickup: Node3D) -> bool:
	place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	return director.state == RunDirector.State.CHOOSE


## Rooms fought and left until `wanted` choices of upgrades were seen (a card of `style` taken from each,
## else the first): every card offered.
func _choices(style: StringName, wanted: int) -> Array[StringName]:
	var offered: Array[StringName] = []
	var choices := 0
	for step in 12:
		if choices >= wanted:
			break
		await clear_room(120.0)
		await physics_frames(5)
		for pickup: Node3D in director.call(&"get_upgrade_pickups"):
			if choices >= wanted or not is_instance_valid(pickup) or not await _open(pickup):
				continue
			var cards: Array[Dictionary] = overlay.cards.cards()
			var index := 0
			for i in cards.size():
				var id := StringName(cards[i].get("id", &""))
				offered.append(id)
				if Styles.style_of(id) == style and index == 0:
					index = i
			await press_key([KEY_1, KEY_2, KEY_3, KEY_4][mini(index, 3)])
			await physics_frames(3)
			choices += 1
		if choices >= wanted:
			break
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	check(choices >= wanted, "control: %d choices of upgrades seen (%d wanted)" % [choices, wanted])
	return offered


## §8яс.17: the pause's button - each press the next style, kept in the settings; mid-run another than
## the run's «(со следующего забега)».
func test_the_pause_s_button_chooses_the_next_run_s_style() -> bool:
	_settings(&"")
	await _start(63201)
	await press_key(KEY_ESCAPE)
	await frames(2)
	var pause := main.get_node(^"PauseOverlay") as PauseOverlay
	var button := pause.run_style_button() if pause != null else null
	check(button != null and button.is_visible_in_tree(), "§8яс.17 «Стиль забега» on the pause")
	if button != null:
		check_eq(button.text, "Стиль забега: любой", "§8яс.17 «любой» to begin with")
		await click(button)
		await frames(2)
		check_eq(button.text, "Стиль забега: Тяжеловес (со следующего забега)", "§8яс.17 a press: the next, from the next run")
		check_eq(Styles.chosen(), Styles.HEAVY, "§8яс.17 kept in the settings")
		Settings.reload()
		check_eq(Styles.chosen(), Styles.HEAVY, "§8яс.17 the settings' file read again: still the heavy")
		check_eq(director.run.style_only, &"", "§8яс.17 the run going on keeps its own («любой»)")
	await press_key(KEY_ESCAPE)
	await finish()
	_settings_back()
	_cleanup_dir()
	return true


## §8яс.18-21: each style - two choices of upgrades, none of another style; its header.
func test_a_run_of_one_style_offers_only_its_cards() -> bool:
	for style: StringName in Styles.ORDER:
		_settings(style)
		await _start(63202 + Styles.ORDER.find(style))
		check_eq(director.run.style_only, style, "§8яс.17 the run of %s fixed before its first room" % style)
		var offered := await _choices(style, 2)
		var wrong := offered.map(func(id: StringName) -> String: return _foreign(id, style)).filter(func(s: String) -> bool: return not s.is_empty())
		check(wrong.is_empty(), "§8яс.18 %s: no card of another style in %d offered: %s" % [style, offered.size(), wrong])
		check(offered.any(func(id: StringName) -> bool: return Styles.style_of(id) == style), "§8яс.19 %s: its own cards offered: %s" % [style, offered])
		check_eq(String(_read_log().get("header", {}).get("run_style", "?")), String(style), "§8яс.21 the record's header: run_style")
		await finish()
		_cleanup_dir()
	_settings_back()
	return true


## §8яс.20: with step 2 of the styles the crossings come - only with the run's style in their pair.
func test_its_crossings_only_with_it() -> bool:
	_settings(Styles.AGILE)
	await _start(63206, {CardMarks.STEP_KEY: 2.0})
	var offered := await _choices(Styles.AGILE, 5)
	var crossings := offered.filter(func(id: StringName) -> bool: return StyleCards.crossings().has(id))
	var wrong := offered.map(func(id: StringName) -> String: return _foreign(id, Styles.AGILE)).filter(func(s: String) -> bool: return not s.is_empty())
	check(wrong.is_empty(), "§8яс.18, 20: no card or crossing without the agile: %s" % [wrong])
	check(not crossings.is_empty(), "§8яс.20 its crossings come (two of its own open them): %s" % [offered])
	await finish()
	_cleanup_dir()
	_settings_back()
	return true


## §8яс.24: a run of one style on «средняя» whatever the save (none, and rich); the save's purchases as
## they were; «любой» - the save's own. The record's header: meta_preset «средняя».
func test_a_style_run_buys_the_mid_meta_whatever_the_save() -> bool:
	var total := 0
	for id: StringName in MID:
		for step in int(MID[id]):
			var prices: Array = MetaPerks.PRICES.get(id, [])
			total += int(prices[step]) if step < prices.size() else 0
	check_eq(total, MID_SCRAP, "§8яс.24 «средняя» is 3590 of scrap by the shop's prices")
	var rich := {&"health": 5, &"armor": 4, &"fists": 3, &"notebook": 1}
	for row: Array in [[Styles.SHOOTER, {}], [Styles.SHOOTER, rich], [&"", rich]]:
		var style: StringName = row[0]
		var save: Dictionary = row[1]
		_meta(save)
		_settings(style)
		await _start(63210)
		var now := MetaStore.all_steps()
		var bought := {}
		for id: StringName in now:
			if int(now[id]) > 0:
				bought[id] = int(now[id])
		var label := "%s on a save of %s" % [style if style != &"" else &"любой", save]
		if style != &"":
			check_eq(bought, MID, "§8яс.24 %s: the purchases are «средняя»" % label)
			check_eq(String(_read_log().get("header", {}).get("meta_preset", "?")), "средняя", "§8яс.24 the header: meta_preset «средняя»")
		else:
			check_eq(bought, save, "§8яс.24 %s: the save's own" % label)
		await clear_room(120.0)
		await finish()
		_cleanup_dir()
		# The save after the run: its purchases as they were.
		MetaStore.lay_preset(null, {})
		var after := {}
		for id: StringName in MetaStore.all_steps():
			if int(MetaStore.all_steps()[id]) > 0:
				after[id] = int(MetaStore.all_steps()[id])
		check_eq(after, save, "§8яс.24 %s: the save's purchases untouched after the run" % label)
		_meta_back()
	_settings_back()
	return true


## §12.7: a room fought (punches land, creeps hit the hero) and left - the events' file.
func test_the_events_file_and_the_room_s_counters_add_up() -> bool:
	_settings(&"")
	await _start(63301, {&"creep/damage": 8.0, &"creep/hp": 15.0})
	# The room's own waves: they come and hit the hero 4 s, then he punches the nearest every 0.45 s for 8 s;
	# then the rest is killed and the room clears.
	var hp := player.health.hp
	var waited := clock.now + 6.0
	while clock.now < waited and player.health.hp >= hp:
		await physics_frames(1)
	var until := clock.now + 8.0
	while clock.now < until and director.state == RunDirector.State.FIGHT:
		var nearest: Node3D = null
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).is_active() and (nearest == null or flat_distance(enemy.global_position, player.global_position) < flat_distance(nearest.global_position, player.global_position)):
				nearest = enemy
		if nearest != null:
			aim_at(nearest.global_position)
			if flat_distance(nearest.global_position, player.global_position) > 1.8:
				place_player(nearest.global_position + flat(player.global_position - nearest.global_position).normalized() * 1.6)
			await tap(&"punch")
		await game_seconds(0.45)
	check(player.health.hp < player.health.max_hp, "control: the creeps hit the hero")
	await clear_room(60.0)
	await physics_frames(5)
	var room: Dictionary = (_read_log().get("rooms", []) as Array)[0] if not (_read_log().get("rooms", []) as Array).is_empty() else {}
	# The counters against the room's sums.
	var by_tag: Dictionary = room.get("by_tag", {})
	var dealt := 0.0
	for tag: String in by_tag:
		dealt += float((by_tag[tag] as Array)[1])
	check(not by_tag.is_empty(), "§12.7 by_tag in the room: %s" % [by_tag])
	var sums := 0.0
	var by_source: Dictionary = room.get("damage_dealt", {})
	for source: String in by_source:
		sums += float(by_source[source])
	check_near(dealt, sums, "§12.7 by_tag's damage adds up to damage_dealt (%s)" % [by_source], 0.05)
	var attacks: Dictionary = room.get("attacks", {})
	var taken: Dictionary = room.get("hits_taken_by", {})
	for attack: String in taken:
		check_eq(int((attacks.get(attack, [0, 0]) as Array)[1]), int(taken[attack]), "§12.7 attacks.%s's hits = hits_taken_by" % attack)
	check(int(taken.get("creep_lunge", 0)) > 0, "control: the creeps' lunges hit him: %s" % [taken])
	check(int((attacks.get("creep_lunge", [0, 0]) as Array)[0]) >= int((attacks.get("creep_lunge", [0, 0]) as Array)[1]), "§12.7 no more hits than tries: %s" % [attacks])
	await _check_events_file(taken)
	await finish()
	_cleanup_dir()
	_settings_back()
	return true


## §12.7, out of the room by its door: its line in the events' file - valid JSON lines, no indent, the head,
## the room's {level, room, codes, rows}; `hit_in` a row a hit the room took (`taken`), `fist` with damage.
func _check_events_file(taken: Dictionary) -> void:
	# Out of the room: its line in the events' file.
	var kind := &""
	for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
		if kind == &"" and door_of(k) != null:
			kind = k
	check(kind != &"" and await walk_through(kind), "control: out of the room by its door")
	var log := main.get(&"run_log") as RunLog
	log.flush()
	var path := log.file_path().get_basename() + "_ev.jsonl"
	check(FileAccess.file_exists(path), "§12.7 the events' file beside the record: %s" % path.get_file())
	var lines := FileAccess.get_file_as_string(path).split("\n", false) if FileAccess.file_exists(path) else PackedStringArray()
	check(lines.size() >= 2, "§12.7 its head and a line of the room: %d lines" % lines.size())
	var parsed: Array[Dictionary] = []
	for line in lines:
		var data: Variant = JSON.parse_string(line)
		check(data is Dictionary, "§12.7 every line valid JSON: «%s»" % line.left(80))
		check(not line.contains("\t") and not line.begins_with(" ") and not line.contains("\n  "), "§12.7 no indent")
		if data is Dictionary:
			parsed.append(data)
	if parsed.size() >= 2:
		var head := parsed[0]
		check(head.has("seed") and int(head["seed"]) == 63301, "§12.7 the head: the seed: %s" % [head.get("seed")])
		var cols: Dictionary = head.get("cols", {})
		check(STREAMS.all(func(s: String) -> bool: return cols.has(s)), "§12.7 the head: every stream's columns: %s" % [cols.keys()])
		var line := parsed[1]
		check(line.has("level") and line.has("room") and line.has("codes") and line.has("rows"), "§12.7 a room's line {level, room, codes, rows}: %s" % [line.keys()])
		var rows: Dictionary = line.get("rows", {})
		var hit_in: Array = rows.get("hit_in", [])
		var hits := 0
		for attack: String in taken:
			hits += int(taken[attack])
		check_eq(hit_in.size(), hits, "§12.7 hit_in: a row each hit the room took")
		var fist: Array = rows.get("fist", [])
		var fist_damage := 0.0
		for r: Array in fist:
			fist_damage += float(r[2])
		check(not fist.is_empty() and fist_damage > 0.0, "§12.7 fist: the punches' rows with their damage: %d rows, %.1f" % [fist.size(), fist_damage])
