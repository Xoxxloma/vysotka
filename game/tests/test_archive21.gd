## Rules §8ч (task 21, idea 9), slice A: the teacher's archive. Notes: the
## tier's, no repeat till all of it found; the real ones only after
## breakthrough 2, twice as likely at psychosis 70, the stray thing's touch
## making the next one real; a cleared fight room leaves one by notes/chance, two
## a run at most, none at the boss; picked up - in the archive, «Записка:
## <title>». Cards: a role's at its first switching off (an elite's, a
## phantom's too), the stranger's open at once; «Новая игра» wipes it all.
extends TestCase

const SOURCE := &"test_archive21"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		add_to_group(&"player")
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_next_note_the_tier_s_no_repeat_till_all() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var got: Array[int] = []
	for i in 10:
		var note := Archive.next_note(1, rng)
		check(Archive.NOTES_TIER_1.has(note), "§8ч.1 tier 1's: %d" % note)
		check(not got.has(note), "§8ч.1 no repeat till all are found: %d" % note)
		got.append(note)
		Archive.find_note(note)
	check(Archive.NOTES_TIER_1.has(Archive.next_note(1, rng)), "all of them found: they come again")
	check(Archive.NOTES_TIER_2.has(Archive.next_note(2, rng)), "tier 2's in tier 2")
	return true


func test_the_real_ones_after_breakthrough_two_twice_at_seventy() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	MetaStore.set_breakthroughs(1)
	var real := 0
	for i in 400:
		real += 1 if Archive.is_real(Archive.next_note(1, rng)) else 0
	check_eq(real, 0, "§8ч.1 none real before breakthrough 2")
	MetaStore.set_breakthroughs(2)
	var calm := 0
	var mad := 0
	for i in 2000:
		calm += 1 if Archive.is_real(Archive.next_note(1, rng, false, 10.0)) else 0
		mad += 1 if Archive.is_real(Archive.next_note(1, rng, false, 75.0)) else 0
	# 4 of 14 (0.29) calm; 8 of 18 (0.44) at 70+.
	check(calm > 450 and calm < 700, "§8ч.1 the real ones among them after breakthrough 2: %d of 2000" % calm)
	check(mad > 780 and mad < 1000, "§8ч.1 twice the weight at psychosis 70+: %d of 2000" % mad)
	check(Archive.is_real(Archive.next_note(1, rng, true)), "§8ш the stray thing touched: the next one real")
	return true


func test_a_card_at_the_first_switching_off_the_stranger_s_at_once() -> bool:
	check(Archive.cards_open().has(&"hero"), "§8ч.2 the stranger's card open from the first")
	check_eq(Archive.unread(), 0, "nothing new yet")
	var creep := (StubEnemy.make_scene(&"creep") as PackedScene).instantiate()
	add_node(creep)
	check_eq(Archive.open_for(creep), [&"creep"] as Array[StringName], "§8ч.2 the creep's card at its first switching off")
	check_eq(Archive.open_for(creep), [] as Array[StringName], "once")
	var elite := (StubEnemy.make_scene(&"shooter") as PackedScene).instantiate()
	elite.set(&"is_elite", true)
	add_node(elite)
	check_eq(Archive.open_for(elite), [&"shooter", &"elite"] as Array[StringName], "§8ч.2 an elite: its role's and the elite's")
	var phantom := (StubEnemy.make_scene(&"creep") as PackedScene).instantiate()
	phantom.set_meta(Phantom.META, true)
	add_node(phantom)
	check_eq(Archive.open_for(phantom), [&"phantom"] as Array[StringName], "§8ч.2 a phantom: the phantom's")
	check_eq(Archive.unread(), 4, "§8ч.3 new: the creep's, the shooter's, the elite's, the phantom's")
	Archive.read_card(&"elite")
	check_eq(Archive.unread(), 3, "read: no more new")
	return true


func test_new_game_wipes_the_archive() -> bool:
	Archive.find_note(3)
	Archive.open_card(&"brute")
	MetaStore.new_game()
	check(Archive.notes_found().is_empty(), "§8ч.4 «Новая игра»: no notes")
	check_eq(Archive.cards_open(), [&"hero"] as Array[StringName], "the stranger's card only")
	return true


## A director with stub enemies on tier 1's run (run/structure 1).
func _run(seed: int) -> void:
	_knob(&"run/structure", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"notes/chance", 1.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE, RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_director.begin(seed)
	await physics_frames(3)


func _clear() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			var health := enemy.get_node_or_null(^"Health") as Health
			if health != null:
				health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


## Through the first open door (its kind) into the next room.
func _next_room() -> void:
	for door: Door in _arena.get_doors():
		door.entered.emit(door.kind)
		break
	await physics_frames(4)


func test_a_cleared_room_leaves_a_note_two_a_run_picked_up() -> bool:
	await _run(2109)
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	await _clear()
	check_eq(dropped.size(), 1, "§8ч.1 a cleared fight room leaves a note (notes/chance 1)")
	var notes := get_tree_nodes(NotePickup.GROUP)
	check_eq(notes.size(), 1, "it lies there")
	if notes.is_empty():
		return true
	var pickup := notes[0] as NotePickup
	var bounds := _arena.layout.bounds()
	var at := _arena.to_local(pickup.global_position)
	var by_wall := minf(minf(at.x - bounds.position.x, bounds.end.x - at.x), minf(at.z - bounds.position.y, bounds.end.y - at.z))
	check(by_wall < 1.2, "§8ч.1 by a wall: %.2f m" % by_wall)
	var banner := TaskBanner.new()
	add_node(banner)
	_player.global_position = pickup.global_position
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(2)
	check(Archive.notes_found().has(dropped[0]), "§8ч.1 picked up: in the archive")
	check(not is_instance_valid(pickup) or pickup.is_queued_for_deletion(), "gone from the floor")
	check_eq(banner.text(), "Записка: %s" % Archive.note_title(dropped[0]), "§8ч.1 «Записка: <title>»")
	check(Archive.unread() >= 1, "§8ч.3 new in the notebook")
	# On through the rooms (notes/chance 1): the second note, then no more.
	for room in 5:
		await _next_room()
		await _clear()
	check_eq(dropped.size(), RunDirector.NOTES_MAX, "§8ч.1 two a run at most: %s" % [dropped])
	return true


func test_the_stray_thing_s_touch_the_next_note_real() -> bool:
	MetaStore.set_breakthroughs(2)
	await _run(2110)
	_director.run.reality_note_due = true
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	await _clear()
	check(not dropped.is_empty() and Archive.is_real(dropped[0]), "§8ш/§8ч the touched stray thing: a real note: %s" % [dropped])
	check(not _director.run.reality_note_due, "taken off")
	return true


func test_no_note_at_the_boss() -> bool:
	await _run(2111)
	var dropped: Array[int] = []
	_director.note_dropped.connect(func(note: int) -> void: dropped.append(note))
	_director.call(&"_enter_tier", 1, true)
	await physics_frames(5)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: the boss's room")
	_director.call(&"_on_room_cleared")
	await physics_frames(2)
	check(dropped.is_empty(), "§8ч.1 no note in the boss's room")
	return true


func get_tree_nodes(group: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(group)
