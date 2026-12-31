## Rules §8яо.4-5, the dash upgrades: «Хронослед» strip hurts who stands in it (with «Шлейф» it
## slows too), «Жёсткая посадка» a blow and push at the end, «Кинетик» both ends. §8яо's numbers
## are at upgrade/power's default 1.5: pinned() lays it over the old files' pin 1 and puts back what a test turns.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const DashUps := preload("res://run/dash_upgrades.gd")
const SOURCE := &"test_dash_upgrades34"
const HP := 1000.0
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _rig: Stage.DrumRig
## The run whose cards the dash's two ask about (RunState.has_card).
var _run := RunState.new()


## §8яо.4-5's numbers are at the game's power 1.5 (the catalog's are at 1); test_at_power_1 turns it.
## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
func pinned() -> Dictionary:
	return {CardMarks.POWER: 1.5, &"meta/unlock_stage": 4.0}


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)


## A floor, the hero at the origin, the rewards' drum with `ids` in chambers 2, 3 ...
func _stage(ids: Array[StringName] = []) -> void:
	_run = RunState.new()
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player, func() -> RunState: return _run)
	_controller = _rig.drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = HP
	enemy.health.reset()
	return enemy


## A dash east, to its end: where it began and ended.
func _dash() -> Array[Vector3]:
	var from := _player.global_position
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	var frames := 0
	while _player.is_dashing() and frames < 60:
		await physics_frames(1)
		frames += 1
	return [from, _player.global_position]


func _ups() -> DashUps:
	return _rig.dash_ups


## The run holds `taken` (id -> level), laid on the knobs as a choice's cards are.
func _take(taken: Dictionary) -> void:
	_run.upgrades.assign(taken)
	Upgrades.apply(taken)


func test_chronotrail_hurts_who_stands_in_its_strip_3_s() -> bool:
	_stage()
	_take({&"chronotrail": 1})
	check(_ups().trail_on(), "§8яо.4 taken: on")
	var inside := _creep(Vector3(1.4, 0.0, 0.5))
	var beside := _creep(Vector3(1.4, 0.0, 3.0))
	await physics_frames(3)
	var way := await _dash()
	var strips: Array = _ups().strips()
	check_eq(strips.size(), 1, "§8яо.4 its strip along the dash")
	if strips.is_empty():
		return true
	var strip = strips[0]
	check(Vector2(strip.from.x, strip.from.z).distance_to(Vector2(way[0].x, way[0].z)) < 0.05 and Vector2(strip.to.x, strip.to.z).distance_to(Vector2(way[1].x, way[1].z)) < 0.05, "§8яо.4 over its whole way")
	await seconds(3.2)
	var dps := DashUps.trail_dps()
	check_near(dps, 10.0, "§8яо.4 at upgrade/power 1.5: 10 a second")
	check_near(HP - inside.health.hp, dps * 3.0, "§8яо.4 one in it: chronotrail/dps %.0f a second for 3 s" % dps, dps * DashUps.TICK + 0.01)
	check_near(beside.health.hp, HP, "§8яо.4 one beside it: nothing")
	check(_ups().strips().is_empty(), "§8яо.4 gone after 3 s")
	var after := inside.health.hp
	await seconds(1.0)
	check_near(inside.health.hp, after, "and it hurts no more")
	return true


func test_without_it_a_dash_leaves_no_strip_and_no_blow() -> bool:
	_stage()
	var near := _creep(Vector3(3.8, 0.0, 1.0))
	await physics_frames(3)
	await _dash()
	await seconds(0.5)
	check(_ups().strips().is_empty(), "not taken: no strip")
	check_near(near.health.hp, HP, "not taken: no blow at its end")
	return true


func test_with_the_trail_its_strip_slows_and_hurts() -> bool:
	MetaPerks.open_tier(2)
	MetaPerks.add_scrap(1000)
	MetaPerks.buy(&"trail")
	check(MetaTrail.acting(), "control: «Шлейф» bought")
	_stage()
	var trail := add_node(MetaTrail.new()) as MetaTrail
	trail.setup(_player)
	_take({&"chronotrail": 1})
	var inside := _creep(Vector3(1.4, 0.0, 0.5))
	await physics_frames(3)
	await _dash()
	await seconds(0.6)
	check(inside.is_slowed(), "§8яо.4 with «Шлейф»: slowed")
	check(inside.health.hp < HP, "§8яо.4 and hurt: %.1f" % (HP - inside.health.hp))
	return true


func test_hard_landing_strikes_where_the_dash_ends() -> bool:
	_stage()
	_take({&"hard_landing": 1})
	check(_ups().landing_on(), "§8яо.5 taken: on")
	var near := _creep(Vector3(3.8, 0.0, 1.2))
	var far := _creep(Vector3(3.8, 0.0, 5.0))
	var at_start := _creep(Vector3(-0.6, 0.0, 1.2))
	await physics_frames(3)
	var way := await _dash()
	await physics_frames(1)
	var fist := Fists.TUNING[&"fists/damage"]
	check_near(HP - near.health.hp, fist, "within 3 m of its end: level 1 a fist's blow (%.1f)" % fist, 0.01)
	var push := near.knockback_velocity()
	var away := Vector3(near.global_position.x - way[1].x, 0.0, near.global_position.z - way[1].z).normalized()
	check(push.length() > 1.0 and push.normalized().dot(away) > 0.8, "§8яо.5 a push away from its end: %s" % push)
	check_near(far.health.hp, HP, "§8яо.5 beyond 3 m: nothing")
	check_near(at_start.health.hp, HP, "§8яо.5 at its start: nothing (without «Кинетик»)")
	return true


## §8б.11: a wave from where the dash starts - by the card's level; without the card none.
func test_kinetic_a_wave_where_the_dash_starts() -> bool:
	_stage()
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	var far := _creep(Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	Events.player_dashed.emit()
	check_near(near.health.hp, HP, "without the card: no wave")
	_take({&"kinetic": 1})
	Events.player_dashed.emit()
	check_near(HP - near.health.hp, 10.0, "§8б.11 level 1: a wave of 10 within 2.5 m of the start", 0.01)
	check_near(far.health.hp, HP, "not beyond 2.5 m")
	var push := near.knockback_velocity()
	check(push.length() > 5.0 and push.normalized().dot(near.global_position.normalized()) > 0.9, "pushed away from the start: %s" % push)
	_take({&"kinetic": 3})
	check_near(DashUps.tuned(&"aug/kinetic/damage"), 20.0, "§8б level 3: 20")
	check_near(DashUps.tuned(&"aug/kinetic/radius"), 3.5, "3.5 m")
	return true


func test_with_kinetic_the_dash_strikes_at_both_ends() -> bool:
	_stage()
	_take({&"hard_landing": 1, &"kinetic": 1})
	var at_start := _creep(Vector3(-0.6, 0.0, 1.2))
	var at_end := _creep(Vector3(3.8, 0.0, 1.2))
	await physics_frames(3)
	await _dash()
	await physics_frames(1)
	check(at_start.health.hp < HP, "§8яо.5 with «Кинетик»: its wave at the start (%.0f)" % (HP - at_start.health.hp))
	check(at_end.health.hp < HP, "§8яо.5 and the landing's blow at the end (%.0f)" % (HP - at_end.health.hp))
	return true


func test_at_power_1_two_thirds_of_them() -> bool:
	_stage()
	Tuning.set_value(CardMarks.POWER, 1.0)
	_take({&"chronotrail": 1, &"hard_landing": 1})
	check_near(DashUps.trail_dps(), 10.0 * 2.0 / 3.0, "the lead: power 1 - its dps 10 / 1.5")
	check_near(DashUps.landing_share(), 2.0 / 3.0, "and its share (level 1: a fist) / 1.5")
	var near := _creep(Vector3(3.8, 0.0, 1.2))
	await physics_frames(3)
	await _dash()
	await physics_frames(1)
	check_near(HP - near.health.hp, Fists.TUNING[&"fists/damage"] * 2.0 / 3.0, "the landing's blow two thirds of a fist at power 1 (level 1)", 0.01)
	Tuning.set_value(CardMarks.POWER, 2.0)
	check_near(DashUps.trail_dps(), 10.0 * 2.0 / 1.5, "power 2: more, as the rest")
	return true


## 100 / 140 / 180 % of a fist within 3 / 3 / 3.5 m of the dash's end.
func test_hard_landing_by_its_levels() -> bool:
	_stage()
	for level: int in [1, 2, 3]:
		_take({&"hard_landing": level})
		check_near(DashUps.landing_share(), [1.0, 1.4, 1.8][level - 1], "level %d: its share of a fist" % level)
		check_near(DashUps.tuned(&"hard_landing/radius"), [3.0, 3.0, 3.5][level - 1], "level %d: its radius" % level)
	return true


## Each a card of three levels, offered till its top.
func test_each_taken_to_its_top_level() -> bool:
	for id: StringName in [&"chronotrail", &"hard_landing"]:
		check(Upgrades.candidates({}).has(id), "§8яо %s offered" % id)
		check(Upgrades.candidates({id: 1}).has(id) and Upgrades.candidates({id: 2}).has(id), "task 67 %s at 1 and 2: offered a level up" % id)
		check(not Upgrades.candidates({id: 3}).has(id), "task 67 %s at its top: no more" % id)
	_stage()
	_take({})
	check(not _ups().trail_on() and not _ups().landing_on(), "not taken: both off")
	return true
