## Tier 3's sounds (rules §13.4, §13.8, docs/sound-bible.md §2): every clerk of the institution strikes and dies aloud,
## as itself, its blow heard coming; the pull, the roll and the scan are heard as long as they last.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const TYPIST := preload("res://enemies/typist.tscn")
const CHIEF := preload("res://enemies/chief.tscn")
const TIER := 3
const HERO_AT := Vector3(0.0, 0.0, 6.0)
const ROOM := Vector2(24.0, 24.0)
const SOURCE := &"test_office_sounds"
## The lower tiers' sounds its clerks once borrowed.
const STRANGERS: Array[StringName] = [
	&"creep_windup", &"creep_lunge", &"creep_hit", &"creep_feint", &"brute_slam_windup", &"brute_slam", &"brute_wall_crash",
	&"brute_piston_windup", &"loader_aim", &"loader_ram", &"loader_hit", &"loader_crash", &"loader_skid", &"loader_lift",
	&"loader_drop", &"shooter_aim", &"shooter_reload", &"rivet_hit",
]

var _room: FIGHT
## The loops asked on the bus, in their order: [id, on].
var _loops: Array[Array] = []


func cleanup() -> void:
	if Events.sfx_loop.is_connected(_hear_loop):
		Events.sfx_loop.disconnect(_hear_loop)
	_loops.clear()
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	if _room != null:
		_room.close()
		_room = null
	super()


func _hear_loop(id: StringName, _owner: Node3D, on: bool) -> void:
	_loops.append([id, on])


func _begin() -> void:
	_room = FIGHT.new(self, HERO_AT, ROOM)
	Events.sfx_loop.connect(_hear_loop)


## `role` meets the hero from `far` m: `ids` heard one after another as listed, no stranger's.
func _says(role: StringName, far: float, ids: Array[StringName]) -> Enemy:
	_begin()
	var body := _room.enemy(load(Roles.of(role).scene) as PackedScene, HERO_AT - Vector3(0.0, 0.0, far))
	await _in_turn(ids, 20.0)
	return body


func _in_turn(ids: Array[StringName], limit: float) -> void:
	var missing: Array[StringName] = await _room.missing_after(ids, limit)
	check(missing.is_empty(), "heard %s (not: %s)" % [ids, missing])
	for i in range(1, ids.size()):
		check(_room.heard.find(ids[i - 1]) < _room.heard.find(ids[i]), "%s before %s" % [ids[i - 1], ids[i]])
	var strange := _room.heard.filter(func(id: StringName) -> bool: return STRANGERS.has(id))
	check(strange.is_empty(), "nothing of the lower tiers' (%s)" % [strange])


## `id` begun, and over within `limit` seconds.
func _loop_ends(id: StringName, limit: float) -> void:
	for step in ceili(limit * Engine.physics_ticks_per_second):
		if _loops.has([id, true]) and _loops.rfind([id, false]) > _loops.find([id, true]):
			break
		await physics_frames(1)
	check(_loops.has([id, true]), "%s heard" % id)
	check(_loops.rfind([id, false]) > _loops.find([id, true]), "%s over with its fact" % id)


func test_every_role_of_the_institution_dies_aloud() -> bool:
	var files := (add_node(AudioDirector.new()) as AudioDirector).files
	await frames(1)
	var seen: Array[StringName] = []
	for role: StringName in Roles.of_tier(TIER):
		var death := Roles.of(role).death
		check(death != &"" and not files.streams_of(death).is_empty(), "%s: its death has a sound (%s)" % [role, death])
		check(not seen.has(death), "%s: its own (%s)" % [role, death])
		seen.append(death)
	check(not seen.is_empty(), "control: the tier has its roles")
	return true


func test_the_typist_s_volley_is_paper() -> bool:
	await _says(Roles.TYPIST, 7.0, [&"typist_aim", &"typist_burst", &"letter_hit", &"typist_ribbon"])
	check(not _room.heard.has(&"shooter_burst"), "no rivets (%s)" % [_room.heard])
	var letters := roundi(Typist.TUNING_OWN[&"typist/burst"])
	var till := _room.heard.slice(0, _room.heard.find(&"typist_ribbon"))
	check_eq(till.count(&"typist_key"), letters, "a key struck for each letter of the volley")
	return true


func test_the_clerk_s_blow_is_heard_coming() -> bool:
	await _says(Roles.DEPARTMENT, 6.0, [&"clerk_windup", &"clerk_lunge", &"clerk_hit"])
	return true


func test_the_courier_s_raid_is_heard_coming() -> bool:
	await _says(Roles.COURIER, 5.0, [&"courier_windup", &"courier_run", &"courier_hit"])
	return true


func test_the_shredder_pulls_aloud_then_chews() -> bool:
	await _says(Roles.SHREDDER, 4.0, [&"shredder_pull_windup", &"shredder_chew_windup", &"shredder_chew"])
	await _loop_ends(&"shredder_pull_loop", 1.0)
	return true


func test_the_nomenklatura_man_rolls_aloud() -> bool:
	Tuning.add_modifier(SOURCE, &"nomen/first", Tuning.Op.SET, 0.0)
	await _says(Roles.NOMENKLATURA, 8.0, [&"nomen_spin_windup", &"nomen_hit"])
	await _loop_ends(&"nomen_roll_loop", 8.0)
	return true


func test_the_nomenklatura_man_s_turn_is_heard_coming() -> bool:
	await _says(Roles.NOMENKLATURA, 1.4, [&"nomen_slam_windup", &"nomen_slam"])
	return true


func test_the_copier_s_scan_is_heard_till_the_copy() -> bool:
	_begin()
	_room.enemy(TYPIST, Vector3(0.0, 0.0, -4.0))
	_room.enemy(load(Roles.of(Roles.COPIER).scene) as PackedScene, Vector3(2.0, 0.0, -6.0))
	var missing: Array[StringName] = await _room.missing_after([&"copier_copy"], 20.0)
	check(missing.is_empty(), "her copy heard")
	await _loop_ends(&"copier_scan_loop", 1.0)
	return true


func test_a_hit_cuts_the_scan_aloud() -> bool:
	_begin()
	_room.enemy(TYPIST, Vector3(0.0, 0.0, -4.0))
	var copier := _room.enemy(load(Roles.of(Roles.COPIER).scene) as PackedScene, Vector3(2.0, 0.0, -6.0)) as Copier
	for step in 20 * Engine.physics_ticks_per_second:
		if copier.is_scanning():
			break
		await physics_frames(1)
	check(copier.is_scanning(), "control: she scans")
	copier.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _room.hero, Vector3.FORWARD))
	check(_room.heard.has(&"copier_cut"), "the scan cut aloud")
	await _loop_ends(&"copier_scan_loop", 0.5)
	check(not _room.heard.has(&"copier_copy"), "and no copy")
	return true


## His moves one after another by a chain set by hand: each blow with its own warning, his chair's sounds the
## Nomenklatura's.
func test_the_chief_s_blows_are_heard_coming() -> bool:
	Tuning.add_modifier(SOURCE, &"chief/intro_sec", Tuning.Op.SET, 0.0)
	_begin()
	var chief := _room.enemy(CHIEF, HERO_AT - Vector3(0.0, 0.0, 5.5)) as ChiefOfDepartment
	chief.plan_chain([ChiefOfDepartment.REPRIMAND, ChiefOfDepartment.FOLDERS, ChiefOfDepartment.STACK, ChiefOfDepartment.PINBALL] as Array[StringName])
	await _in_turn([&"chief_reprimand_windup", &"chief_reprimand", &"chief_seize", &"chief_throw"], 8.0)
	await _in_turn([&"chief_folders_windup", &"chief_folders", &"folder_hit"], 8.0)
	await _in_turn([&"files_fall"], 8.0)
	await _in_turn([&"chief_spin_windup"], 12.0)
	await _loop_ends(&"nomen_roll_loop", 12.0)
	chief.plan_chain([ChiefOfDepartment.SLAM] as Array[StringName])
	chief.global_position = _room.hero.global_position - Vector3(0.0, 0.0, 1.5)
	await _in_turn([&"chief_slam_windup", &"chief_slam"], 12.0)
	return true
