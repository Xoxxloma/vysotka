## Tier 4's sounds (rules §13.4, §13.8, docs/sound-bible.md §2): each enemy of the palace and each of its things sounds
## as itself - its windup, its blow, its death - and none of the lower tiers'; the runs', the dome's and the footlights'
## loops end with their fact, their owner and their room, and hold their breath in a pause.
extends TestCase

const FightRoom := preload("res://tests/stubs/fight_room.gd")
const CHANDELIER := preload("res://rooms/palace/chandelier.gd")
const FOOTLIGHTS := preload("res://rooms/palace/footlights.gd")
const BATTEN := preload("res://rooms/palace/fly_batten.gd")
const TRAP := preload("res://rooms/palace/stage_trap.gd")
const SOURCE := &"test_palace_sounds"
const HERO_AT := Vector3(0.0, 0.0, 6.0)
const ROOM := Vector2(24.0, 24.0)
## The lower tiers' sounds its enemies and things once borrowed.
const STRANGERS: Array[StringName] = [
	&"creep_windup", &"creep_lunge", &"creep_hit", &"shooter_aim", &"shooter_burst", &"shooter_reload", &"rivet_hit",
	&"creep_feint", &"brute_slam_windup", &"brute_slam", &"brute_step", &"press_hiss", &"press_slam", &"pipe_hiss", &"panel_shock",
]

var _room: FightRoom
var _files: SfxPlayer


func cleanup() -> void:
	tree.paused = false
	if _room != null:
		_room.close()
	_room = null
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	BellTrio.clear()
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	_files = (add_node(AudioDirector.new()) as AudioDirector).files
	_room = FightRoom.new(self, HERO_AT, ROOM)


func _scene(role: StringName) -> PackedScene:
	return load(Roles.of(role).scene) as PackedScene


## `role` meets the hero from `far` m: all of `ids` heard, no stranger's.
func _says(role: StringName, far: float, ids: Array[StringName], limit: float = 12.0) -> Enemy:
	_begin()
	var body := _room.enemy(_scene(role), HERO_AT - Vector3(0.0, 0.0, far))
	_only(ids, await _room.missing_after(ids, limit))
	return body


func _only(ids: Array[StringName], missing: Array[StringName]) -> void:
	check(missing.is_empty(), "heard %s (not: %s)" % [ids, missing])
	var strange := _room.heard.filter(func(id: StringName) -> bool: return STRANGERS.has(id))
	check(strange.is_empty(), "nothing of the lower tiers' (%s)" % [strange])


func _singers(at: Vector3) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in BellTrio.SIZE:
		out.append(_room.enemy(_scene(Roles.BELL), at + Vector3(0.0, 0.0, 0.8).rotated(Vector3.UP, TAU * i / BellTrio.SIZE)))
	return out


func _kill(enemy: Enemy) -> void:
	enemy.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_THROW))


func test_every_role_of_the_palace_dies_aloud() -> bool:
	_begin()
	for role: StringName in Roles.of_tier(PalaceForce.TIER):
		var death := Roles.of(role).death
		check(death != &"" and not _files.streams_of(death).is_empty(), "%s: its death has a sound (%s)" % [role, death])
	return true


func test_the_corps_de_ballet() -> bool:
	await _says(Roles.CORPS, 5.0, [&"corps_windup", &"corps_lunge", &"corps_hit"])
	return true


func test_the_violinist_and_his_broken_phrase() -> bool:
	var body := await _says(Roles.VIOLIN, 7.0, [&"violin_aim", &"violin_stroke", &"violin_hit"]) as Violinist
	for step in 600:
		if body.is_playing():
			break
		await physics_frames(1)
	check(body.is_playing(), "control: a phrase")
	check(not _room.heard.has(&"violin_break"), "control: not broken yet")
	body.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _room.hero))
	check(_room.heard.has(&"violin_break"), "a blow in his phrase: the string snaps")
	return true


func test_the_piano() -> bool:
	await _says(Roles.PIANO, 9.0, [&"piano_step", &"piano_windup", &"piano_bite"], 20.0)
	return true


func test_the_trumpeter() -> bool:
	await _says(Roles.TRUMPET, 7.0, [&"trumpet_windup", &"trumpet_blast"], 20.0)
	return true


func test_the_ballerina_s_run_hums_while_she_runs() -> bool:
	_knob(&"ballerina/speed", 0.0)  # She aims from where she stands, not from her ring.
	var body := await _says(Roles.BALLERINA, 6.0, [&"ballerina_aim", &"ballerina_cut"]) as Ballerina
	check_eq(body.state, Ballerina.State.RUN, "control: she cuts in her run")
	check(_files.looping_on(&"ballerina_run_loop", body), "her run hums")
	for step in 300:
		if body.state != Ballerina.State.RUN:
			break
		await physics_frames(1)
	check(not _files.looping_on(&"ballerina_run_loop", body), "her run over: silent")
	check(_room.heard.has(&"ballerina_crash"), "the wall at her strip's end rings")
	return true


func test_a_run_cut_by_her_death_is_silent() -> bool:
	_knob(&"ballerina/speed", 0.0)
	_begin()
	var body := _room.enemy(_scene(Roles.BALLERINA), HERO_AT - Vector3(0.0, 0.0, 6.0)) as Ballerina
	for step in 600:
		if body.state == Ballerina.State.RUN:
			break
		await physics_frames(1)
	check_eq(_files.looping(&"ballerina_run_loop"), 1, "control: she runs")
	_kill(body)
	await frames(2)
	check_eq(_files.looping(&"ballerina_run_loop"), 0, "dead in her run: silent")
	return true


func test_the_bell_warns_strikes_and_hums_till_the_last() -> bool:
	_begin()
	var singers := _singers(HERO_AT - Vector3(0.0, 0.0, 6.0))
	var ids: Array[StringName] = [&"bell_piano_windup", &"bell_piano", &"bell_forte_windup", &"bell_forte"]
	_only(ids, await _room.missing_after(ids, 10.0))
	for i: int in [0, 2]:
		check(_room.heard.find(ids[i]) < _room.heard.find(ids[i + 1]), "%s before %s" % [ids[i], ids[i + 1]])
	check_eq(_files.looping(&"bell_dome_loop"), 1, "one hum for the three")
	_kill(singers[0])
	_kill(singers[1])
	await physics_frames(3)
	check_eq(_files.looping(&"bell_dome_loop"), 1, "one left: she sings on")
	singers[2].stun(0.5)
	await physics_frames(3)
	check_eq(_files.looping(&"bell_dome_loop"), 0, "nobody sings: silent")
	await seconds(0.7)
	check_eq(_files.looping(&"bell_dome_loop"), 1, "on her feet: again")
	_kill(singers[2])
	await physics_frames(3)
	check_eq(_files.looping(&"bell_dome_loop"), 0, "the last dead: silent")
	return true


func test_the_footlights_hum_and_shock() -> bool:
	_begin()
	var lights := FOOTLIGHTS.new().setup(Vector2(-6.0, -4.0), Vector2(6.0, -4.0), Vector2(0.0, 1.0)) as FOOTLIGHTS
	_room.arena.add_child(lights)
	await physics_frames(2)
	check_eq(_files.looping(&"footlights_loop"), 1, "they hum")
	var hum := lights.get_node(^"Loop_footlights_loop")
	tree.paused = true
	check(not hum.can_process(), "the game paused: the hum with it")
	tree.paused = false
	check(hum.can_process(), "... and on again")
	_knob(&"creep/hp", 500.0)
	_knob(&"creep/speed", 0.0)  # It only flies: no steps of its own back to the hero.
	var live_x := -5.0 + 2.0 * lights.live_sections()[0]
	var flung := _room.enemy(_scene(Roles.CREEP), Vector3(live_x, 0.0, -1.0))
	await physics_frames(2)
	flung.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _room.hero, Vector3.FORWARD, 14.0))
	var missing: Array[StringName] = await _room.missing_after([&"footlights_shock"], 1.0)
	_only([&"footlights_shock"], missing)
	_room.arena.queue_free()
	await frames(2)
	check_eq(_files.looping(&"footlights_loop"), 0, "the room gone: silent")
	return true


func test_the_stage_s_things_warn_and_fall_as_themselves() -> bool:
	_begin()
	_knob(&"t4/chandelier_first", 0.2)
	_room.arena.add_child(CHANDELIER.new().setup(Vector2(-5.0, 0.0), 0) as Node)
	_room.arena.add_child(BATTEN.new().setup(Vector2(0.0, -6.0), Vector2.RIGHT, 0.0) as Node)
	_room.arena.add_child(TRAP.new().setup(Rect2(5.0, -3.0, 2.0, 2.0)) as Node)
	await physics_frames(2)
	Events.wave_started.emit(0, 1)
	var ids: Array[StringName] = [
		&"chandelier_warn", &"chandelier_fall", &"batten_warn", &"batten_fall", &"trap_warn", &"trap_open",
	]
	_only(ids, await _room.missing_after(ids, 30.0))
	for i: int in [0, 2, 4]:
		check(_room.heard.find(ids[i]) < _room.heard.find(ids[i + 1]), "%s before %s" % [ids[i], ids[i + 1]])
	return true
