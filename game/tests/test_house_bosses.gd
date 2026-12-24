## Rules §8ц.1-2, §8ц.7: the house answers by the last fight with the Brigade: it opens with the formation that hurt
## him most, its board «ОПЫТ УЧТЁН», and keeps this fight's worst one; the Trio's line while he beat her
## last. How a fight ended: test_boss_memory.gd (§8ц.9).
extends TestCase

const SOURCE := &"test_house_bosses"
const MEMORY := preload("res://run/bosses/boss_memory.gd")
## §8ц.1: the Brigade's room keeps the formation that hurt most (BrigadeRoom.keep).
const BRIGADE_ROOM := preload("res://run/bosses/brigade_room.gd")

var _hero: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	HouseMemory.wipe()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _brigade(at_hero: Vector3 = Vector3(6.0, 0.0, 2.0)) -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at_hero
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


## The house's answers to a run of 2 tiers that may reach tier `reach` (the last run's boss within it, as the
## director asks them).
func _answers(reach: int) -> Array[Dictionary]:
	return HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), reach))


func _until(what: Callable, most: float = 12.0) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return what.call()


func test_no_flag_or_the_house_off_no_answer() -> bool:
	HouseMemory.wipe()
	_knob(&"house/enabled", 1.0)
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	check(_answers(2).is_empty(), "§8ц.2 no flag, no answer")
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "ring")
	check_eq(_answers(2).size(), 1, "control: the flag answered")
	_knob(&"house/enabled", 0.0)
	check(_answers(2).is_empty(), "the house off: none")
	return true


func test_the_board_says_the_trio_remembers_while_the_hero_beat_her_last() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	MetaStore.wipe_section(MEMORY.SECTION)
	var trio := TierDef.boss_def(TierDef.TRIO)
	var run := RunState.new()
	run.writes_progress = true
	check(_answers(2).is_empty(), "§8ц.9 no fight with her yet: silence")
	MEMORY.note(run, trio, true, &"cook")
	var lines: Array = _answers(2).map(func(a: Dictionary) -> String: return Strings.of(StringName(a["line"])))
	check_eq(lines, [Strings.of(&"HOUSE_BOSS1")], "he beat her last: the board says it")
	MEMORY.note(run, trio, false, &"cook")
	check(_answers(2).is_empty(), "she beat him last: silence")
	MEMORY.note(run, trio, true, &"")
	check_eq(_answers(2).size(), 1, "beaten again: said again")
	_knob(&"house/enabled", 0.0)
	check(_answers(2).is_empty(), "the house off: none")
	MetaStore.wipe_section(MEMORY.SECTION)
	return true


func test_the_brigade_s_remembered_formation_first_with_its_board() -> bool:
	var board := LedBoard.new()
	board.breakthroughs = 0
	add_node(board)
	var brigade := _brigade()
	brigade.remembered = Brigade.Form.RING
	brigade.end_break()
	check(await _until(func() -> bool: return brigade.form != Brigade.Form.BREAK), "control: a formation")
	check_eq(brigade.form, Brigade.Form.RING, "§8ц.2 the remembered one first (not the line)")
	check_eq(board.shown, Strings.of(Brigade.EXPERIENCE_TEXT), "§8ц.2 «ОПЫТ УЧТЁН» on the wall's board")
	check_eq(brigade.remembered, Brigade.Form.BREAK, "once")
	check_eq(brigade.next_form(), Brigade.Form.LINE, "the order goes on after it: the line")
	return true


func test_the_formation_that_hurt_most_kept() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	var brigade := _brigade(Vector3(1.0, 0.0, 0.5))
	brigade.next_override = Brigade.Form.RING
	brigade.end_break()
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.RING), "control: the ring")
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_CONTACT))
	Events.player_hit.emit(HitInfo.make(15.0, HitInfo.KIND_CONTACT))
	brigade.hurt_by[Brigade.Form.LINE] = 20.0
	check_eq(brigade.worst_form(), "ring", "§8ц.1 the ring hurt most: %s" % [brigade.hurt_by])
	BRIGADE_ROOM.keep(brigade)
	check_eq(HouseMemory.boss_flag(TierDef.boss_def(TierDef.BRIGADE).house_key), "ring", "§8ц.1 kept in the house's memory")
	# §8ц.8: the last run reached the Brigade's hall - its answer.
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	var answers := _answers(2).filter(func(a: Dictionary) -> bool: return a["kind"] == TierDef.BRIGADE)
	check_eq(answers.size(), 1, "§8ц.2 the Brigade's answer")
	if not answers.is_empty():
		check_eq(Brigade.form_of(String(answers[0]["form"])), Brigade.Form.RING, "its formation")
	check(_answers(1).filter(func(a: Dictionary) -> bool: return a["kind"] == TierDef.BRIGADE).is_empty(), "no Brigade in the run: none")
	return true


func test_one_boss_answer_the_one_the_last_run_reached_last_in_order() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "star")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "trio"})
	var kinds: Array = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [], "§8ц.8 the last run fell in tier 1: the Brigade has nothing to answer")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [TierDef.BRIGADE], "§8ц.8 it reached the Brigade's hall: the Brigade's alone")
	HouseMemory.keep_run({"paths": {"1": {"vent": 3}, "2": {"stairs": 3}}, "shots": {"chain": 20}, "boss": "brigade"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [HouseMemory.PATH, HouseMemory.GUARD, HouseMemory.PATH], "§8ц.8 the boss last: past the cap of 3")
	_knob(&"house/max_answers", 4.0)
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds.back(), TierDef.BRIGADE, "the boss's answer last in the order")
	return true


func test_the_foreman_says_the_remembered_formation_s_line() -> bool:
	var brigade := _brigade()
	brigade.remembered = Brigade.Form.LINE
	brigade.end_break()
	check(await _until(func() -> bool: return brigade.form != Brigade.Form.BREAK), "control: a formation")
	var said := brigade.line_text()
	var remember: Array[String] = []
	for key in LedBoard.numbered("BOSS2_REMEMBER_LINE_%d"):
		remember.append(Strings.of(key))
	check(not remember.is_empty(), "control: the foreman's lines in the table")
	check(remember.has(said), "§8ц.8 his own line on the remembered formation: «%s»" % said)
	return true
