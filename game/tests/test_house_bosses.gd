## Rules §8ц.1-2, §8ц.7: the bosses remember. The Trio's head that killed him last speaks its «помню»
## entrance (BOSS_REMEMBER_<HEAD>_<N>); the Brigade opens with the formation that hurt him most, its
## board «ОПЫТ УЧТЁН», and keeps this fight's worst one.
extends TestCase

const SOURCE := &"test_house_bosses"
const MAIN_SCENE := preload("res://main.tscn")
## §8ц.1: the Brigade's room keeps the formation that hurt most (BrigadeRoom.keep).
const BRIGADE_ROOM := preload("res://run/bosses/brigade_room.gd")

var _scene: Node
var _hero: Node3D


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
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


func test_the_trio_s_remembered_head_speaks_first() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.TRIO).house_key, "cleaner")
	MetaStore.set_boss_met()
	for row: Array in [[&"run/basement", 0.0], [&"run/start_at_boss", 1.0], [&"boss/intro", 1.0], [&"story/intro", 0.0]]:
		_knob(row[0], row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2001)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	var director: RunDirector = _scene.get(&"director")
	check_eq(StringName(director.services.bosses.house_answer(TierDef.TRIO, "head")), &"cleaner", "§8ц.2 the house's answer: the cleaner")
	var intro: BossIntro = null
	for i in 300:
		intro = _boss_intro()
		if intro != null and intro.boss != null:
			break
		await physics_frames(1)
	if intro == null or intro.boss == null:
		check(false, "control: the entrance")
		return true
	check(not intro.full, "control: met before, the short one")
	check_eq(intro.head, &"cleaner", "§8ц.2 the head she fell under speaks")
	var key := String(intro.line_key())
	check(key.begins_with("BOSS_REMEMBER_CLEANER_"), "§8ц.2 a line of its «помню»: %s" % key)
	check(tr(key) != key and not tr(key).is_empty(), "its words in the table: %s" % tr(key))
	var lasted := 0.0
	while intro.is_running() and lasted < 5.0:
		await physics_frames(1)
		lasted += 1.0 / float(Engine.physics_ticks_per_second)
	check_eq(StringName(intro.boss.get(&"persona")), &"cleaner", "§8ц.7 the fight begins with it")
	return true


func test_no_memory_the_random_head_as_it_was() -> bool:
	HouseMemory.wipe()
	_knob(&"house/enabled", 1.0)
	check(_answers(2).filter(func(a: Dictionary) -> bool: return a["kind"] == TierDef.TRIO).is_empty(), "§8ц.2 no flag, no answer")
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.TRIO).house_key, "concierge")
	_knob(&"house/enabled", 0.0)
	check(_answers(2).is_empty(), "the house off: none")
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
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.TRIO).house_key, "cook")
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "star")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "trio"})
	var kinds: Array = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [TierDef.TRIO], "§8ц.8 the last run fell in tier 1: the Trio's alone")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [TierDef.BRIGADE], "§8ц.8 it reached the Brigade's hall: the Brigade's alone")
	HouseMemory.keep_run({"paths": {"1": {"vent": 3}, "2": {"stairs": 3}}, "shots": {"chain": 20}, "boss": "trio"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [HouseMemory.PATH, HouseMemory.GUARD, HouseMemory.PATH], "§8ц.8 the boss last: past the cap of 3")
	_knob(&"house/max_answers", 4.0)
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds.back(), TierDef.TRIO, "the boss's answer last in the order")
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


## The Trio's entrance playing now (the stage's; null outside it).
func _boss_intro() -> BossIntro:
	var shows := STAGE_SHOWS.of(tree)
	return shows.entrance() as BossIntro if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
