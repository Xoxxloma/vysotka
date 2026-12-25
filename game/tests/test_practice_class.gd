## The class of civil defence (rules §8яяв): a new game's first run goes through its three rooms before the hall. The
## hero plays it with the player's own actions; no order of them leaves him shut in, hurt or richer.
extends TestCase

const MAIN := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const LESSON := preload("res://run/lessons/lesson.gd")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"punch", &"grab", &"dash", &"drum_fire", &"interact"]
const RUN_SEED := 1142
const LIMIT := 12.0

var _main: MAIN
var _opened: Array[StringName] = []


func cleanup() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	if is_instance_valid(_main) and _main.player != null:
		_main.player.set_aim_override(Vector3.ZERO)
	tree.paused = false
	super()


func _director() -> RunDirector:
	return _main.director


func _lesson() -> LESSON:
	return _main.director.services.lessons.lesson


## A run from the shelter's door on; `returned`: he has been back in the shelter before.
func _out_of_the_shelter(returned: bool = false) -> void:
	if returned:
		MetaStore.add_story_return()
	_opened.clear()
	MAIN.pending_seed = RUN_SEED
	_main = MAIN_SCENE.instantiate() as MAIN
	add_node(_main)
	await physics_frames(3)
	_director().services.lessons.room_opened.connect(func(lesson: LESSON) -> void: _opened.append(lesson.room()))
	await RunSteps.past_the_intro(_director())
	_director().services.talks.on_exit_asked()
	await RunSteps.room_built(_director())


func _until(done: Callable, limit: float = LIMIT) -> bool:
	var left := limit
	while left > 0.0:
		if done.call():
			return true
		await physics_frames(1)
		left -= 1.0 / 60.0
	return false


func _tap(action: StringName, held: int = 3) -> void:
	Input.action_press(action)
	await physics_frames(held)
	Input.action_release(action)


## One dash along `way`, landed.
func _dash(way: StringName) -> void:
	Input.action_press(way)
	await physics_frames(2)
	await _tap(&"dash")
	await physics_frames(12)
	Input.action_release(way)
	await seconds(0.7)


func _stand(x: float, z: float) -> void:
	_main.player.teleport(Vector3(x, 0.0, z))
	await physics_frames(3)


func _aim(way: Vector3) -> void:
	_main.player.set_aim_override(way)


## Into the open way on: walked, not told.
func _walk_on() -> void:
	var door := _main.arena.get_doors()[0]
	check(door.is_open(), "%s done: its way on open" % _main.arena.layout.id)
	var was := _lesson().get_instance_id()
	await _stand(door.global_position.x, door.global_position.z + 1.6)
	Input.action_press(&"move_up")
	await _until(func() -> bool: return _lesson() == null or _lesson().get_instance_id() != was, 4.0)
	Input.action_release(&"move_up")
	await RunSteps.room_built(_director())


func _hold_skip(sec: float) -> void:
	Input.action_press(&"interact")
	await seconds(sec)
	Input.action_release(&"interact")
	await RunSteps.room_built(_director())


func _check_nothing_left(before: Array) -> void:
	check_eq(_director().state, RunDirector.State.HALL, "past the class the hall")
	check_eq(_purse(), before, "his health, scrap, kills, psychosis, notes and cards as before the class")
	check(_main.drum.is_ready(), "the drum charged for room 1")
	check_eq(_main.waves.alive_count(), 0, "nobody of the class stands")
	for key: StringName in _director().services.lessons.RULES:
		check(not Tuning.has_modifiers(key), "%s: the class's rule off" % key)


func _purse() -> Array:
	return [_main.player.health.hp, _main.player.health.max_hp, _director().run.scrap, _director().run.kills,
		_main.drum.psychosis_total(), Archive.notes_found(), Archive.cards_open(), MetaStore.scrap()]


func _to_the_dummies() -> void:
	await _stand(0.0, 0.1)
	await _dash(&"move_up")
	await _walk_on()


func test_the_class_played_as_it_teaches() -> bool:
	await _out_of_the_shelter()
	check_eq(_director().state, RunDirector.State.LESSON, "a new game's door leads into the class")
	check(_director().is_mid_run(), "the class is a part of the run")
	var before := _purse()
	# The junk by plain punches.
	await _stand(0.75, 2.5)
	_aim(Vector3.FORWARD)
	check_eq(_lesson().hint, &"CLASS_HINT_PUNCH", "the store asks for a punch first")
	for punch in 8:
		await _tap(&"punch")
		await seconds(0.25)
	check_eq(_lesson().hint, &"CLASS_HINT_DASH", "the junk broken: a dash next")
	check(not _main.arena.get_doors()[0].is_open(), "its way on shut till he is over the pit")
	# A step does not cross it: he falls and stands at its edge, whole.
	await _stand(0.0, 0.2)
	Input.action_press(&"move_up")
	await seconds(1.0)
	Input.action_release(&"move_up")
	await seconds(1.0)
	check(_main.player.global_position.z > ClassRooms.STORE_PIT.position.y, "a step does not cross the pit")
	check_eq(_purse(), before, "the fall costs nothing")
	await _to_the_dummies()
	check_eq(_lesson().room(), ClassRooms.DUMMIES, "the dummies next")
	await _stand(-2.4, 1.75)
	var dummies := _lesson().find_children("*", "Mannequin", false, false)
	var stood: Vector3 = (dummies[1] as Mannequin).global_position
	_aim(Vector3.LEFT)
	await _tap(&"grab")
	await seconds(0.8)
	check(not is_instance_valid(dummies[1]) or (dummies[1] as Mannequin).global_position.distance_to(stood) > 0.5, "the strong strike throws a dummy")
	_aim(Vector3.FORWARD)
	for strike in 4:
		if _lesson().is_passed:
			break
		await _stand(0.0, 0.2)
		await _tap(&"grab")
		await seconds(0.9)
	await _walk_on()
	check_eq(_lesson().room(), ClassRooms.ALARM, "the drill last")
	check(await _until(func() -> bool: return _main.waves.alive_count() >= 8), "a ring of mannequins")
	check(not _main.drum.is_ready() and _lesson().hint == &"CLASS_HINT_CHARGE", "the drum is to be charged")
	var charged := await _punched_till_charged()
	check(charged, "the punches charge it, the felled are replaced")
	check_eq(_lesson().hint, &"CLASS_HINT_FIRE", "charged: the shot asked")
	await _tap(&"drum_fire")
	check(await _until(func() -> bool: return _lesson().is_passed, 3.0), "one shot and the class is over")
	await _walk_on()
	_check_nothing_left(before)
	check_eq(_opened, ClassRooms.IDS, "its rooms in their order")
	return true


func _punched_till_charged() -> bool:
	var spent := 0.0
	while not _main.drum.is_ready() and spent < LIMIT:
		_aim(Vector3.RIGHT.rotated(Vector3.UP, spent * 3.0))
		await _tap(&"punch")
		await seconds(0.2)
		spent += 0.25
	return _main.drum.is_ready()


## The other ways about: no punch at the junk, the pit twice, the partition by a plain series from behind it, a shot
## past everybody, everybody felled at once. Every room still opens.
func test_no_order_of_his_doings_shuts_him_in() -> bool:
	await _out_of_the_shelter()
	var before := _purse()
	await _stand(0.0, 0.1)
	await _dash(&"move_up")
	check(_lesson().is_passed, "over the pit with the junk whole: done")
	await _dash(&"move_down")
	await _stand(0.0, 0.1)
	await _to_the_dummies()
	check_eq(_lesson().room(), ClassRooms.DUMMIES, "back over the pit and on: the way stays open")
	await _stand(0.0, ClassRooms.PARTITION.position.y - 0.6)
	_aim(Vector3.BACK)
	for punch in 24:
		if _lesson().is_passed:
			break
		await _tap(&"punch")
		await seconds(0.22)
	await _walk_on()
	check_eq(_lesson().room(), ClassRooms.ALARM, "the partition broken from behind by plain series")
	check(await _until(func() -> bool: return _main.waves.alive_count() >= 8), "the ring stands")
	for body in _main.waves.get_enemies():
		(body as Mannequin).health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE, _main.player, Vector3.RIGHT))
	check(await _until(func() -> bool: return _main.waves.alive_count() >= 8), "all felled at once: all replaced")
	check(await _until(_main.drum.is_ready), "standing by, he has the drum charged all the same")
	# Everybody out of the shot's reach.
	await _stand(-5.2, 3.6)
	for body in _main.waves.get_enemies():
		(body as Mannequin).global_position = Vector3(5.2, 0.0, -3.6)
	await _tap(&"drum_fire", 2)
	await physics_frames(3)
	check(not _lesson().is_passed and not _main.drum.is_ready(), "a shot past everybody does not pass")
	check(await _until(_main.drum.is_ready, 20.0), "the drum charges anew")
	await seconds(1.0)
	await _tap(&"drum_fire")
	check(await _until(func() -> bool: return _lesson().is_passed, 3.0), "the next one does")
	await _walk_on()
	_check_nothing_left(before)
	return true


func test_a_hold_of_e_leads_from_each_room_to_the_hall() -> bool:
	for at in ClassRooms.IDS.size():
		await _out_of_the_shelter()
		var before := _purse()
		for room in at:
			_lesson().pass_on()
			await _walk_on()
		var id := ClassRooms.IDS[at]
		check_eq(_lesson().room(), id, "control: in %s" % id)
		await _hold_skip(HoldSkip.HOLD_SEC * 0.5)
		check_eq(_director().state, RunDirector.State.LESSON, "%s: a short hold leaves him in the class" % id)
		await _hold_skip(HoldSkip.HOLD_SEC * 1.3)
		_check_nothing_left(before)
		check_eq(_opened.size(), at + 1, "%s: no other room on the way" % id)
		_main.queue_free()
		await physics_frames(2)
	return true


## Held as the way on already takes him to the next room: the hall all the same.
func test_a_skip_in_the_door_s_dark() -> bool:
	await _out_of_the_shelter()
	_lesson().pass_on()
	_main.arena.get_doors()[0].entered.emit(Door.KIND_NEXT)
	_director().services.lessons.skip()
	await RunSteps.room_built(_director())
	check_eq(_director().state, RunDirector.State.HALL, "the hall next")
	check_eq(_opened.size(), 1, "no second room")
	return true


func test_no_class_after_a_return() -> bool:
	await _out_of_the_shelter(true)
	check_eq([_director().state, _director().run.room], [RunDirector.State.FIGHT, 1], "he has been back: the door leads to room 1")
	check(_opened.is_empty(), "no room of the class")
	return true


func test_left_for_the_menu_in_the_middle() -> bool:
	await _out_of_the_shelter()
	check(Tuning.has_modifiers(&"hero/fall_damage"), "control: the class's rules on")
	check(_director().quit_run(), "the class is left as a run is")
	await physics_frames(3)
	for key: StringName in _director().services.lessons.RULES:
		check(not Tuning.has_modifiers(key), "%s: the class's rule off" % key)
	return true


## A mannequin is no danger: no red bar over it, no card, no force's.
func test_a_mannequin_is_no_enemy_of_a_tier() -> bool:
	await _out_of_the_shelter()
	_lesson().pass_on()
	await _walk_on()
	var body := _lesson().find_children("*", "Mannequin", false, false)[0] as Mannequin
	check(EnemyHealthBar.of(body) == null, "no bar over it")
	for tier in range(1, Tiers.count() + 1):
		check(not Roles.of_tier(tier).has(Roles.MANNEQUIN), "tier %d's force has it not" % tier)
	check(not Archive.cards().has(Roles.MANNEQUIN), "the card index neither")
	return true


## Every line of the class has its words, a hint of at most 60 signs with either device's keys.
func test_the_words_of_the_class() -> bool:
	for key: StringName in [&"CLASS_HINT_PUNCH", &"CLASS_HINT_DASH", &"CLASS_HINT_STRIKE", &"CLASS_HINT_CHARGE", &"CLASS_HINT_FIRE", &"CLASS_SKIP"]:
		for gamepad: bool in [false, true]:
			var line := Settings.hint(Strings.of(key), gamepad)
			check(line != String(key) and not line.contains("{") and line.length() <= 60, "%s: «%s»" % [key, line])
	for place: StringName in [&"CLASS_PLACE_STORE", &"CLASS_PLACE_DUMMIES", &"CLASS_PLACE_ALARM"]:
		check(Strings.of(place) != String(place), "%s has its words" % place)
	for board: StringName in [&"CLASS_STORE", &"CLASS_DUMMIES", &"CLASS_ALARM"]:
		check(not LedBoard.set_text(board).is_empty(), "%s: the board has its lines" % board)
	return true
