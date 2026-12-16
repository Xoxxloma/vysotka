## Acceptance, rules 8b.7-10, 17, 21-22, 24 (task 8, D-044; 33613db, e054673 R-43):
## the augmentations of a tier.
## 7: the first two elites of a tier drop a container glowing turquoise; E in a fight
## - «Аугментация — после боя»; E in a cleared room - the game paused, three cards;
## counted are the containers opened, «В ЛОМ» too; one left in its room is gone and
## spent nothing. 8: three different, none the drum holds, the actives of the pool
## and the eight passives, one active and one passive at least; «Срыв Неверова» («Эффект
## Неверова») as §8яу.19 (task 50) has it - only with an overclocked chamber in the drum,
## «Синтез» or a choice that can give one. 9: the chamber on the circle - an empty one
## while there is one, else any of the six (§8яу.1: no cursed one), the replaced to scrap +5; «В ЛОМ» +5. 10: the third elite on - no augmentation, an
## upgrade more after its room. 17: «Перед подъёмом» - an active of the pool but the
## wave, put in as in 9. 21: a card - its name in «», the catalog's line, «активная»
## or «пассивная — занимает камору, осечка»; Space nothing. 22: the pause lists the
## augmentations. 24: each choice in the record; the chambers active and passive;
## the misfires of a passive (Q's too, §8яу.12), R off a passive (4A).
##
## The code (game-developer2's part E, c683c2d): RunDirector get_augment_pickups(),
## offered_augments(), augment_chambers(), run.augments_taken; AugmentPickup; the
## overlay's cards (CardChoiceScreen) and chambers (ChamberChoiceScreen);
## Augments.draw_offer (by qa_offer.gd: its parameters by name); RunLog.
extends "res://tests/qa/qa_base.gd"

const OFFER := preload("res://tests/qa/qa_offer.gd")

var META_PATH: String = qa_meta_path("augments")
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## With rules 8yao (task 34, from tier 1): «Манекен» (decoy) and «Четвёртое измерение» (slowtime) actives, «Колючка»
## (thorns) a passive.
## §8яу.19, 32 (task 50, slice 2's code): «Гиперболоид» (rail), «Гарпун» (harpoon), «Белый шум» (white_noise) actives,
## «Инжектор» (vent), «Обратная связь» (whisper) passives - in the pool by then (their own acceptance is slice 2's).
const ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst", &"decoy", &"slowtime",
	&"rail", &"harpoon", &"white_noise"]
const PASSIVES: Array[StringName] = [&"kinetic", &"nozzle", &"chapaev", &"utilizer", &"neverov_break", &"counter", &"screen", &"five_year", &"thorns",
	&"vent", &"whisper"]
## §8яу.3: overclocked always - «Синтез Корчатова» and «Белый шум».
const ALWAYS_OVERCLOCKED: Array[StringName] = [&"heartburst", &"white_noise"]
const NOTE_ACTIVE := "активная"
const NOTE_PASSIVE := "пассивная: занимает камору, выстрел из неё — осечка"
const AFTER_FIGHT := "Аугментация — после боя"
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0, &"module/lunge/speed": 1000.0,
}
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const CHAMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _use_test_meta(scrap: int = 0) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	global_script(&"MetaStore").set(&"path", META_PATH)
	if scrap > 0:
		global_script(&"MetaStore").call(&"add_scrap", scrap)


func _drop_test_meta() -> void:
	global_script(&"MetaStore").set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _state(name: String) -> int:
	return int((RunDirector.State as Dictionary).get(name, -100))


func _containers() -> Array:
	return director.call(&"get_augment_pickups")


func _tier_record() -> Dictionary:
	return (main.get(&"run_log") as RunLog).tier_snapshot()


func _room_record() -> Dictionary:
	var rooms: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
	return rooms[-1] if not rooms.is_empty() else {}


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## An elite creep beside the hero, stepped in, killed by the hero: where it died.
func _an_elite_dies() -> Vector3:
	var elite := spawn(&"creep", player.global_position + _inward() * 2.0, false, true)
	var until := clock.now + 1.5
	while not elite.is_active() and clock.now < until:
		await physics_frames(1)
	var at := elite.global_position
	kill(elite)
	await physics_frames(3)
	return at


## E beside `container`.
func _press_e_by(container: Node3D) -> void:
	place_player(container.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)


## The texts of the world's labels (Label3D) shown now.
func _shown_labels() -> Array[String]:
	var out: Array[String] = []
	for node in main.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
			out.append(label.text.replace("\n", " ").left(30))
	return out


## §8б.19 (task 47.4, 79a70d09): a door's line shows only with the hero at its door, so the
## world's labels back means: the hero at the nearest open door, its line comes up (a second
## at most); false with no open door or no line - the door named in the failure.
func _a_door_s_line_back() -> bool:
	var near: Door = null
	for door in arena.get_doors():
		if door.is_open() and not door.is_locked() and (near == null or flat_distance(player.global_position, door.get_entry_point()) < flat_distance(player.global_position, near.get_entry_point())):
			near = door
	if near == null:
		failures.append("§8b.21 no open door in the cleared room")
		return false
	place_player(near.get_entry_point() + near.global_basis.z.normalized() * 0.3)
	var until := clock.now + 1.0
	while clock.now < until and not near.is_hint_shown():
		await physics_frames(1)
	if not near.is_hint_shown():
		failures.append("§8b.21 the hero at the %s door %s: its line hidden (label visible %s, alpha %.2f)" % [near.kind, near.name, (near.get_node(^"Label") as Label3D).visible, (near.get_node(^"Label") as Label3D).modulate.a])
	return near.is_hint_shown() and not _shown_labels().is_empty()


## Rules 8b.21 (the lead): a screen of choice up - no label of the world, no caption
## of the HUD standing under it.
func _world_quiet() -> bool:
	var caption: Control = overlay.hud.shot_caption
	return _shown_labels().is_empty() and not (caption.is_visible_in_tree() and caption.is_showing())


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## The catalog's table under `heading`: «Name» -> its effect (the column `column`).
static func catalog_lines(heading: String, column: int) -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out := {}
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == heading
			continue
		if inside and line.begins_with("| «"):
			var cells := line.split("|")
			var cell := cells[1]
			var name := cell.substr(cell.find("«") + 1, cell.find("»") - cell.find("«") - 1)
			out[name] = cells[column].strip_edges()
	return out


## An effect line as both write it: no bold, no footnote star, no capital first
## letter, no final full stop, no space before «%».
static func plain(line: String) -> String:
	var out := line
	while out.contains("**"):
		var a := out.find("**")
		var b := out.find("**", a + 2)
		if b < 0:
			break
		out = out.substr(0, a) + out.substr(b + 2)
	out = out.replace("*", "").replace("00a0", " ").replace(" %", "%").strip_edges().trim_suffix(".").strip_edges()
	return out.substr(0, 1).to_lower() + out.substr(1)


## 7, 21, 9, 22, 24: an elite's container - turquoise, at the elite's place; E in the
## fight waits; in the cleared room three cards, the game paused, Space nothing; an
## active card - the circle, empty chambers only; the record and the pause.
func test_a_container_opens_three_cards_then_the_circle() -> bool:
	_use_test_meta()
	await start_main(9401, QUIET)
	no_hit_stop()
	await physics_frames(10)
	var died_at := await _an_elite_dies()
	var containers := _containers()
	check_eq(containers.size(), 1, "§8b.7 the first elite of the tier drops a container")
	if containers.size() != 1:
		await finish()
		_drop_test_meta()
		return true
	var box: Node3D = containers[0]
	check(flat_distance(box.global_position, died_at) < 1.0, "§8b.7 it lies where the elite died: %.2f m" % flat_distance(box.global_position, died_at))
	var glow := Color.BLACK
	for node in box.find_children("*", "Light3D", true, false):
		glow = (node as Light3D).light_color
	check(glow.h > 0.40 and glow.h < 0.56 and glow.s > 0.3, "§8b.7/§10.8 it glows turquoise, the hero's colour: hue %.2f, sat %.2f" % [glow.h, glow.s])
	# E in the fight: it waits.
	var said := captions.size()
	await _press_e_by(box)
	check(director.state == _state("FIGHT"), "control: the fight goes on")
	check(has_caption(AFTER_FIGHT, &"", said), "§8b.7 (R-43) E in the fight: «%s»" % AFTER_FIGHT)
	check(is_instance_valid(box) and _containers().size() == 1, "§8b.7 and the container waits")
	await clear_room(120.0)
	await physics_frames(5)
	await _press_e_by(box)
	check(director.state == _state("CHOOSE") and tree.paused, "§8b.7 E in the cleared room: the choice, the game standing still")
	var cards: Array = overlay.cards.cards()
	check_eq(cards.size(), 3, "§8b.7 three cards")
	var text := String(overlay.cards.get_text())
	var actives := catalog_lines("## Активные аугментации — модули барабана", 3)
	var passives := catalog_lines("## Пассивные аугментации", 2)
	var active_index := -1
	for index in cards.size():
		var card: Dictionary = cards[index]
		var id: StringName = card.get("id", &"")
		var title := String(card.get("title", ""))
		check(text.contains("«%s»" % title), "§8b.21 the card of %s: its name in «»" % id)
		var is_passive := PASSIVES.has(id)
		check_eq(card.get("kind"), CardFrame.PASSIVE if is_passive else CardFrame.ACTIVE, "§8b.21 the card of %s: the frame of its kind" % id)
		var line := String(card.get("line", "")).replace("\u00a0", " ")
		var catalog: Dictionary = passives if is_passive else actives
		check(catalog.has(title), "§8b.21 «%s» is a name of the catalog's %s" % [title, "passives" if is_passive else "actives"])
		if catalog.has(title):
			check(plain(line).begins_with(plain(String(catalog[title]))), "§8b.21 (d7e8a95), §8яь.8 «%s»: the catalog's line, then its level's numbers: «%s»" % [title, line])
		elif catalog.has(title):
			# ДЕФЕКТ Q-22 (till game-developer2's fix, the marker AUGMENT_LINES): an active
			# augmentation's card shows the module's description of rules 4/3a
			# (ModuleDef.text), not the catalog's line (rules 8b, the preamble; 8b.21).
			check(plain(line) != plain(String(catalog[title])), "ДЕФЕКТ Q-22 «%s»: the card's line is still the module's description: «%s» (the catalog: «%s»)" % [title, line, catalog[title]])
			check_eq(line, ModuleDb.get_def(id).text, "ДЕФЕКТ Q-22 «%s»: the line is ModuleDef.text" % title)
		if not is_passive and active_index < 0 and not drum.drum.module_ids().has(id):  # 67.3б: a held one's - its level, no circle
			active_index = index
	var spaced := text.replace("\u00a0", " ")
	check(spaced.contains(NOTE_ACTIVE) and spaced.contains(NOTE_PASSIVE), "§8b.21 the notes «%s» and «%s» on the cards" % [NOTE_ACTIVE, NOTE_PASSIVE])
	check(_world_quiet(), "§8b.21 (the lead) the cards open: no label of the world, no caption of the HUD: %s" % [_shown_labels()])
	await press_key(KEY_SPACE)
	check(overlay.cards.is_open() and director.state == _state("CHOOSE"), "§8b.21 Space does nothing")
	if active_index < 0:
		failures.append("§8b.8 no active card among %s" % [cards])
		active_index = 0
	var id: StringName = cards[active_index]["id"]
	var opened_at := Time.get_ticks_usec()
	await press_key(CARD_KEYS[active_index])
	check(overlay.chambers.is_open(), "§8b.21 an augmentation chosen - at once the chamber on the circle")
	check(_world_quiet(), "§8b.21 (the lead) the circle open: no label of the world, no caption of the HUD: %s" % [_shown_labels()])
	check_eq(overlay.chambers.allowed(), [1, 2, 3, 4, 5] as Array[int], "§8b.9 empties left: only into an empty chamber (not the wave's)")
	await press_key(CHAMBER_KEYS[2])
	var wall := (Time.get_ticks_usec() - opened_at) / 1000000.0
	check_eq(drum.drum.module_at(2), id, "§8b.9 %s goes into chamber 3" % id)
	check(director.state == _state("CLEARED") and not tree.paused, "§8b.9 then the game goes on")
	check(_containers().is_empty(), "§8b.7 the container is gone")
	check(await _a_door_s_line_back(), "§8b.21 (the lead) the screens closed: the labels of the world back - the hero at a door, its line (§8б.19): %s" % [_shown_labels()])
	check_eq(int(director.run.augments_taken), 1, "§8b.7 one of the tier's two spent")
	# 24: the record.
	var record: Array = (_tier_record().get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return c.get("kind") == "augment")
	check_eq(record.size(), 1, "§8b.24 the choice is in the record")
	if record.size() == 1:
		var item: Dictionary = record[0]
		var offered: Array = cards.map(func(c: Dictionary) -> String: return String(c["id"]))
		var listed: Array = item.get("offered", [])
		offered.sort()
		listed = listed.duplicate()
		listed.sort()
		check_eq(listed, offered, "§8b.24 what was offered")
		check_eq(String(item.get("taken", "")), String(id), "§8b.24 what was taken")
		check_eq(int(item.get("chamber", -1)), 3, "§8b.24 into chamber 3")
		check_eq(String(item.get("replaced", "?")), "", "§8b.24 nothing replaced")
		check_eq(int(item.get("room", -1)), int(director.run.room), "§8b.24 the room's number")
		check(float(item.get("screen_sec", -1.0)) >= 0.0, "§8b.24 the screen's seconds")
	check_eq(_tier_record().get("chambers", {}), {"active": 2, "passive": 0}, "§8b.24 the chambers: two active, no passive")
	# 22: the pause.
	await press_key(KEY_ESCAPE)
	await frames(3)
	var taken_text := String(main.get_node(^"PauseOverlay").call(&"get_taken_text"))
	check(taken_text.contains("«%s»" % ModuleDb.get_def(id).title), "§8b.22 the pause lists the augmentation: «%s»" % taken_text)
	await press_key(KEY_ESCAPE)
	await frames(3)
	await finish()
	_drop_test_meta()
	return true


## 7, 9, 10, 24: a walk of four fighting rooms with an elite each - the first
## container left (gone, nothing spent), the second «В ЛОМ» (+5), the third a passive
## into an empty chamber; the elites after the two opened drop nothing and add an
## upgrade to their room.
func test_left_scrapped_and_the_elites_after_the_two() -> bool:
	_use_test_meta()
	await start_main(9402, QUIET)
	no_hit_stop()
	var opened := 0
	var fighting := 0
	var plan: Array[String] = ["leave", "scrap", "passive", "after", "after"]
	var step := 0
	var left_behind: Array = []
	var checked_upgrade_screen := false
	for room in 12:
		await physics_frames(10)
		var type: StringName = director.call(&"room_type")
		if type == &"boss" or step >= plan.size():
			break
		if FIGHTING.has(type):
			fighting += 1
			var due_before := opened < 2
			await _an_elite_dies()
			var mine := _containers().size()
			check_eq(mine, 1 if due_before else 0, "§8b.7/10 %s: an elite with %d opened - %s" % [room_label(), opened, "a container" if due_before else "no container"])
			var bonus := 0 if due_before else 1
			# The tier's own elites of this room: each a container while due, else an upgrade.
			var elites_before := elites_spawned.size()
			await clear_room(120.0)
			await physics_frames(5)
			var theirs := elites_spawned.size() - elites_before
			if theirs > 0 and opened >= 2:
				bonus += theirs
			var upgrades: Array = director.call(&"get_upgrade_pickups")
			if not upgrades.is_empty() and not checked_upgrade_screen:
				checked_upgrade_screen = true
				var ring: Node3D = upgrades[0]
				place_player(ring.global_position + Vector3(0.6, 0.0, 0.0))
				await physics_frames(2)
				var before_screen := _shown_labels()
				await tap(&"interact")
				await physics_frames(3)
				check(overlay.cards.is_open(), "control: the upgrade's cards open")
				check(_world_quiet(), "§8b.21 (the lead) the upgrade's cards: no label of the world, no caption of the HUD («ЛОМ +5»): %s" % [_shown_labels()])
				await press_key(KEY_1)
				await physics_frames(5)
				var back := _shown_labels()
				var lost := before_screen.filter(func(t: String) -> bool: return not back.has(t) and not t.begins_with("УЛУЧШЕНИЕ") and t != "E" and t != "Y")
				check(lost.is_empty(), "§8b.21 (the lead) the upgrade taken: the labels of the world back - before %s, after %s" % [before_screen, back])
				upgrades = director.call(&"get_upgrade_pickups")
				upgrades.append(null)
			if not due_before:
				check_eq(upgrades.size(), (1 if fighting % 2 == 0 else 0) + bonus, "§8b.10 %s: no augmentation past the two - an upgrade more" % room_label())
			match plan[step]:
				"leave":
					left_behind = _containers()
				"scrap":
					var box: Node3D = _containers()[0] if not _containers().is_empty() else null
					if box != null:
						var scrap: int = director.run.scrap
						var held := drum.drum.module_ids()
						await _press_e_by(box)
						await press_key(KEY_X)
						opened += 1
						check_eq(director.run.scrap - scrap, 5, "§8b.9 «В ЛОМ»: +5")
						check_eq(drum.drum.module_ids(), held, "§8b.9 «В ЛОМ»: nothing put in")
						check_eq(int(director.run.augments_taken), opened, "§8b.7 «В ЛОМ» counts as opened")
						var record: Array = (_tier_record().get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return c.get("kind") == "augment")
						if not record.is_empty():
							check(String(record[-1].get("taken", "")) == "scrap" and int(record[-1].get("chamber", -1)) == 0, "§8b.24 «В ЛОМ» in the record: %s" % [record[-1]])
				"passive":
					var box: Node3D = _containers()[0] if not _containers().is_empty() else null
					if box != null:
						await _press_e_by(box)
						var cards: Array = overlay.cards.cards()
						var index := -1
						for i in cards.size():
							if PASSIVES.has(cards[i]["id"]) and index < 0:
								index = i
						check(index >= 0, "§8b.8 a passive card among %s" % [cards])
						var id: StringName = cards[maxi(index, 0)]["id"]
						await press_key(CARD_KEYS[maxi(index, 0)])
						var allowed: Array[int] = overlay.chambers.allowed()
						await press_key(CHAMBER_KEYS[allowed[0]])
						opened += 1
						check(drum.drum.module_ids().has(id), "§8b.9 the passive %s is in the drum" % id)
						check_eq(int(director.run.augments_taken), opened, "§8b.7 two opened")
						check_eq(int((_tier_record().get("chambers", {}) as Dictionary).get("passive", -1)), 1, "§8b.24 one passive chamber")
			step += 1
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
		if not left_behind.is_empty():
			await physics_frames(3)
			check(left_behind.all(func(b: Variant) -> bool: return not is_instance_valid(b)), "§8b.7 the container left is gone with its room")
			check_eq(int(director.run.augments_taken), 0, "§8b.7 a container left spends nothing")
			left_behind = []
	check(step >= 4, "control: %d rooms of the plan walked" % step)
	check(checked_upgrade_screen, "control: an upgrade's screen was opened")
	await finish()
	_drop_test_meta()
	return true


## 8: 300 draws a drum - three different, none held, actives of the pool, the eight
## passives, an active and a passive at least; «Срыв Неверова» as §8яу.19 has it - with an
## overclocked chamber, «Синтез» (overclocked always), or a choice that can give one (its chance
## of an overclocked card above 0); never otherwise.
func test_a_choice_of_augmentations() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9403
	# [what the drum holds after the wave, the overclocked among them, the choice's chance, Neverov may come]
	var cases: Array = [
		[[], [], 0.0, false],
		[[&"lunge"], [], 0.0, false],
		[[&"lunge", &"kinetic"], [&"lunge"], 0.0, true],
		[[&"lunge", &"heartburst"], [], 0.0, true],
		[[&"lunge", &"stun", &"chain", &"arson", &"casing"], [], 0.2, true],
		# Task 64.5 (§8яу.4а): a passive one is never overclocked - the overclocked one here a firing one.
		[[&"lunge", &"stun", &"chain", &"kinetic", &"nozzle"], [&"stun"], 0.0, true],
		[[&"lunge", &"kinetic"], [&"kinetic"], 0.0, false],
	]
	for row: Array in cases:
		var held: Drum = Drum.new()
		held.setup_augments(DrumPresets.REWARDS_CHAMBERS)
		var chamber := 1
		for id: StringName in row[0]:
			held.install(chamber, id, (row[1] as Array).has(id))
			chamber += 1
		var has := held.module_ids()
		var wrong: Array[String] = []
		var neverov := 0
		# Neverov with nothing overclocked about it: the drum none, the choice none (no card drawn so, no «Синтез»).
		var bare := 0
		for i in 300:
			var hot: Array[StringName] = []
			var offer: Array = OFFER.draw({"drum": held, "rng": rng, "count": 3, "active_pool": [] as Array[StringName],
				"leading": &"", "slots": 1, "overclock_chance": float(row[2]), "overclocked": hot})
			var distinct := {}
			for id in offer:
				distinct[id] = true
			var actives := offer.filter(func(id: StringName) -> bool: return ACTIVES.has(id))
			var passives := offer.filter(func(id: StringName) -> bool: return PASSIVES.has(id))
			if offer.size() != 3 or distinct.size() != 3 or offer.any(func(id: StringName) -> bool: return has.has(id)) \
					or actives.size() + passives.size() != 3 or actives.is_empty() or passives.is_empty():
				wrong.append(str(offer))
			if offer.has(&"neverov_break"):
				neverov += 1
				var always := ALWAYS_OVERCLOCKED.any(func(id: StringName) -> bool: return has.has(id) or offer.has(id))
				if (row[1] as Array).is_empty() and not always and hot.is_empty():
					bare += 1
		var label := "§8b.8, §8яу.19 a drum of %s (overclocked %s, the choice's chance %.1f)" % [has, row[1], row[2]]
		check(wrong.is_empty(), label + ": three different, none held, an active and a passive: %s" % [wrong.slice(0, 3)])
		if row[3]:
			check(neverov > 0, label + ": «Эффект Неверова» may come (%d of 300)" % neverov)
		else:
			check_eq(neverov, 0, label + ": «Эффект Неверова» never")
		# §8яу.19: «этот выбор её даёт» - with nothing overclocked in the drum it comes only with an overclocked card
		# (or «Синтез», «Белый шум») in the same choice.
		check_eq(bare, 0, label + ": «Эффект Неверова» never in a choice with nothing overclocked (%d with it)" % neverov)
	return true


## 9: a full drum - the circle offers any of the six chambers (§8яу.1: no cursed one); the
## replaced module goes to scrap +5.
func test_a_full_drum_replaces_for_scrap() -> bool:
	_use_test_meta()
	await start_main(9404, QUIET)
	no_hit_stop()
	await physics_frames(10)
	for row: Array in [[1, &"lunge"], [2, &"stun"], [3, &"chain"], [4, &"arson"], [5, &"casing"]]:
		drum.install(int(row[0]), row[1])
	await _an_elite_dies()
	await clear_room(120.0)
	await physics_frames(5)
	var box: Node3D = _containers()[0] if not _containers().is_empty() else null
	check(box != null, "control: a container")
	if box != null:
		await _press_e_by(box)
		await press_key(CARD_KEYS[0])
		check_eq(overlay.chambers.allowed(), [0, 1, 2, 3, 4, 5] as Array[int], "§8b.9 no empties: any of the six chambers")
		var id: StringName = overlay.chambers.augment()
		var scrap: int = director.run.scrap
		await press_key(CHAMBER_KEYS[0])
		check_eq(drum.drum.module_at(0), id, "§8b.9 %s replaces the wave" % id)
		check_eq(director.run.scrap - scrap, 5, "§8b.9 the replaced wave: scrap +5")
	await finish()
	_drop_test_meta()
	return true


## 17: «Перед подъёмом» - the starting module is an active of the pool but the wave,
## put in on the circle into an empty chamber; 24 seeds bring every one of the six.
func test_the_module_before_the_climb_is_an_active_but_the_wave() -> bool:
	var seen := {}
	for run_seed in 24:
		_use_test_meta(100)
		await start_main(9500 + run_seed, QUIET.merged({&"meta/shop": 1.0}, true))
		no_hit_stop()
		await physics_frames(3)
		check(director.state == _state("PREPARE"), "control: «Перед подъёмом» is open")
		var bought: bool = director.call(&"buy_module")
		await physics_frames(3)
		check(bought, "control: bought for 40 of 100")
		if overlay.chambers.is_open():
			var id: StringName = overlay.chambers.augment()
			seen[id] = int(seen.get(id, 0)) + 1
			check_eq(overlay.chambers.allowed(), [1, 2, 3, 4, 5] as Array[int], "§8b.17/9 into an empty chamber")
			await press_key(CHAMBER_KEYS[1])
			check_eq(drum.drum.module_ids(), [&"wave", id] as Array[StringName], "§8b.17 the wave and %s" % id)
		else:
			failures.append("§8b.17 seed %d: no circle for the bought module" % (9500 + run_seed))
		await finish()
		_drop_test_meta()
	check(not seen.has(&"wave"), "§8b.17 never the wave: %s" % [seen])
	# The pool grew with §8яу.32 (eleven actives but the wave): 24 runs bring many of them, not each one for sure.
	check(seen.size() >= 6, "§8b.17 24 runs bring six different actives at least: %s" % [seen])
	for id in seen:
		check(ACTIVES.has(id), "§8b.17 %s is an active of the pool" % id)
	return true


## 24: in a room's record - a passive's misfires (by F and, §8яу.12, by Q's random shot: no step
## off it any more, q_off_passive 0) in step 3; R off a passive (4A). §8яу.33: each shot says its
## key (via f / q).
func test_the_room_records_the_passive_misfires_and_steps() -> bool:
	_use_test_meta()
	await start_main(9406, QUIET)
	no_hit_stop()
	await stage()
	spawn(&"creep", player.global_position + _inward() * 10.0)
	await physics_frames(3)
	drum.install(1, &"kinetic")
	drum.install(2, &"lunge")
	# F: wave - kinetic (a misfire) - lunge - wave - kinetic (a misfire); then Q three times, drawn.
	for i in 5:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await game_seconds(0.5)
	var by_q := 0
	var from := fired.size()
	for i in 3:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_click")
		await game_seconds(0.5)
	for shot in fired.slice(from):
		if shot.get("module") == &"kinetic":
			by_q += 1
	check_eq(fired.size() - from, 3, "control: three Q's shots")
	var room := _room_record()
	check_eq(int(room.get("passive_misfires", -1)), 2 + by_q, "§8b.24 the passive's misfires counted: two by F, %d by Q" % by_q)
	check_eq(int(room.get("q_off_passive", -1)), 0, "§8яу.14 no step of Q off the passive: none counted")
	var vias: Array = (room.get("shots", []) as Array).map(func(s: Dictionary) -> String: return String(s.get("via", "")))
	check_eq(vias, ["f", "f", "f", "f", "f", "q", "q", "q"], "§8яу.33 each shot's key in the record")
	await finish()
	# 4A: the hammer onto the passive (a shot of the wave turns it there); R. R-45
	# (d7e8a95): «увела» - the hammer on another chamber after it; one landing back on
	# the same passive is not counted. Seeds till both cases are seen.
	var left := false
	var back := false
	for run_seed in range(9407, 9425):
		if left and back:
			break
		await start_main(run_seed, QUIET.merged({&"drum/preset": 4.0}, true))
		no_hit_stop()
		await stage()
		spawn(&"creep", player.global_position + _inward() * 10.0)
		await physics_frames(3)
		drum.install(1, &"kinetic")
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await game_seconds(0.3)
		check_eq(drum.drum.shot_chamber(true), 1, "control: the passive under the hammer")
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_spin")
		await game_seconds(0.3)
		var counted := int(_room_record().get("r_off_passive", -1))
		if drum.drum.shot_chamber(true) != 1 and not left:
			left = true
			check_eq(counted, 1, "§8b.24 R that took the hammer off the passive counted")
		elif drum.drum.shot_chamber(true) == 1 and not back:
			back = true
			check_eq(counted, 0, "§8b.24 (R-45, d7e8a95) R landing back on the same passive did not take the hammer off it")
		await finish()
	check(left and back, "control: spins seen off the passive (%s) and back on it (%s)" % [left, back])
	await finish()
	_drop_test_meta()
	return true


## A room built of `template` (mirrored or not) whose layout has a hole of `kind`
## ("drops", "hatches"); its first such rect (local) or an empty rect.
func _room_with_hole(kind: String) -> Rect2:
	for id: StringName in PlaceRooms.IDS:
		for mirrored: bool in [false, true]:
			arena.build(RoomTemplates.make(id, mirrored))
			await physics_frames(3)
			var holes: Array = arena.layout.get(kind)
			if not holes.is_empty():
				return holes[0]
	return Rect2()


## 8b.7 (7ea37d3, 99ff712): an elite knocked into a drop or a chute hatch - its
## container at the nearest open point by the rim, not over the hole, on open floor,
## the hero with a way to it (the bot pressed into the rim for one over a hole).
func test_an_elite_down_a_hole_leaves_its_container_by_the_rim() -> bool:
	for kind: String in ["drops", "hatches"]:
		_use_test_meta()
		# The chute's hatches are hazards of the room: on for this test.
		await start_main(9420, QUIET.merged({&"env/count_min": 4.0, &"env/count_max": 4.0, &"env/pipe_period": 1000.0}, true))
		no_hit_stop()
		await stage()
		var hole := await _room_with_hole(kind)
		check(hole.size != Vector2.ZERO, "control: a room with %s" % kind)
		if hole.size == Vector2.ZERO:
			await finish()
			_drop_test_meta()
			continue
		# A free point 0.9 m out of the hole's rim, the elite there knocked into it.
		var centre := hole.get_center()
		var out_at := Vector2.INF
		for side: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			var edge := centre + side * (absf(side.x) * hole.size.x + absf(side.y) * hole.size.y) * 0.5
			var at := edge + side * 0.9
			if arena.layout.is_free(at, 0.5):
				out_at = at
				break
		check(out_at.is_finite(), "control: a free point by the %s" % kind)
		if not out_at.is_finite():
			await finish()
			_drop_test_meta()
			continue
		var start := arena.to_global(Vector3(out_at.x, 0.0, out_at.y))
		var into := (arena.to_global(Vector3(centre.x, 0.0, centre.y)) - start)
		into.y = 0.0
		place_player(start - into.normalized() * 3.0)
		await physics_frames(2)
		var elite := spawn(&"creep", start, false, true)
		var until := clock.now + 1.5
		while not elite.is_active() and clock.now < until:
			await physics_frames(1)
		elite.global_position = start
		elite.clear_knockback()
		await physics_frames(1)
		elite.apply_knockback(into.normalized() * 12.0)
		await game_seconds(1.5)
		check(not is_instance_valid(elite) or elite.health.is_dead(), "control: the elite went down the %s" % kind)
		var containers := _containers()
		check_eq(containers.size(), 1, "§8b.7 the elite down the %s still leaves its container" % kind)
		if containers.is_empty():
			await finish()
			_drop_test_meta()
			continue
		var box: Node3D = containers[0]
		var local := arena.to_local(box.global_position)
		check(not hole.grow(0.2).has_point(Vector2(local.x, local.z)), "§8b.7 (7ea37d3) not over the %s: %s" % [kind, local])
		check(arena.layout.is_free(Vector2(local.x, local.z), 0.3) and not arena.over_pit(box.global_position) and not arena.drop_at(box.global_position), "§8b.7 on open floor: %s" % local)
		var by_rim := hole.grow(2.5).has_point(Vector2(local.x, local.z))
		check(by_rim, "§8b.7 by the rim (within 2.5 m of the %s): %s" % [kind, local])
		var path: PackedVector3Array = arena.nav.find_path(player.global_position, box.global_position)
		check(not path.is_empty(), "§8b.7 the hero has a way to it")
		# Taken as any container (the cards after the fight: test_a_container_opens_three_cards_then_the_circle).
		await game_seconds(1.0)
		check(is_instance_valid(box), "§8b.7 the container waits by the rim")
		await finish()
		_drop_test_meta()
	return true


## Rules 8yao (task 34): its new chambers in a list once the game has them (its module rows or its augments'
## actives) - «Четвёртое измерение» comes in its own commit; the older ones always.
const TASK_34: Array[StringName] = [&"decoy", &"slowtime", &"thorns"]


static func _have(ids: Array[StringName]) -> Array[StringName]:
	var known: Array = ModuleDb.ids() + Array(ModuleDb.AUGMENT_ACTIVES)
	var out: Array[StringName] = []
	for id in ids:
		if not TASK_34.has(id) or known.has(id):
			out.append(id)
	return out
