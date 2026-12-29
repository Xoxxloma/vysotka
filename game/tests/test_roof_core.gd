## §8ф.3 with §8ф.7 the core and its antennas, its beam: nothing hurts the core while an antenna stands (a grey flash,
## «НЕТ УРОНА»); an antenna takes the fists x0.5 and a flung enemy 100; two rise again 25 s after the last fell; the
## beam strikes only after its telegraph, the hero once a sweep, never antennas or enemies (§7.4); the dash goes through.
extends TestCase

const SOURCE := &"test_roof_core"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CORE_SCENE := preload("res://enemies/house_core.tscn")
const ANTENNA_SCENE := preload("res://enemies/roof_antenna.tscn")
const LADDER := preload("res://drum/psychosis_ladder.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SHOVE_CARDS := preload("res://run/shove_cards.gd")

var _arena: Arena
var _player: Player
var _core: HouseCore


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## The roof, the hero at `hero`, the core at its front, antennas at `spots` (room XZ).
func _roof(hero: Vector3, spots: Array[Vector2] = []) -> void:
	_arena = Arena.new()
	_arena.layout = RoomTemplates.make(RoomTemplates.ROOF)
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_core = CORE_SCENE.instantiate() as HouseCore
	_core.setup(_player, _arena.nav)
	_core.position = Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y)
	_core.held = true
	add_node(_core)
	_core.raise_antenna = _raise
	for spot in spots:
		var at := Vector3(spot.x, 0.0, spot.y)
		_core.antenna_spots.append(at)
		_core.add_antenna(_raise(at, 1.0))


func _raise(at: Vector3, share: float) -> RoofAntenna:
	var antenna := ANTENNA_SCENE.instantiate() as RoofAntenna
	antenna.hp_share = share
	antenna.setup(_player, _arena.nav)
	antenna.position = at
	add_node(antenna)
	return antenna


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = at
	add_node(creep)
	return creep


func test_the_numbers_are_the_rules() -> bool:
	var rules := {
		&"roof/antenna_hp": 400.0, &"roof/antenna_fist": 0.5, &"roof/antenna_ram": 100.0,
		&"roof/wave_sec": 20.0, &"roof/alive_max": 12.0, &"roof/beam_sec": 6.0,
		&"roof/beam_warn": 1.0, &"roof/beam_damage": 30.0, &"roof/core_hp": 1200.0,
		&"roof/rebuild_sec": 25.0, &"roof/rebuild_count": 2.0, &"roof/rebuild_share": 0.5,
	}
	for key: StringName in rules:
		check_near(HouseCore.TUNING[key], float(rules[key]), "§8ф.3 %s" % key)
	return true


func test_nothing_hurts_the_core_while_an_antenna_stands() -> bool:
	_roof(Vector3(0.0, 0.0, -4.5), [RoofRoom.ANTENNAS[0], RoofRoom.ANTENNAS[1]] as Array[Vector2])
	await physics_frames(3)
	check_near(_core.health.max_hp, 1200.0, "§8ф.3 its health 1200")
	check(_core.shielded(), "two antennas: shielded")
	_core.hurtbox.take_hit(HitInfo.make(40.0, HitInfo.KIND_MELEE, _player))
	check_near(_core.health.hp, 1200.0, "§8ф.3 no damage")
	check_eq(_core.blocked, 1, "the grey flash «НЕТ УРОНА»")
	var word := _core.find_child("GuardWord", true, false) as Label3D
	check(word != null and word.visible and word.text == Strings.of(HouseCore.NO_DAMAGE_FIRST), "the first time it says why: %s" % (word.text if word != null else "none"))
	_core.hurtbox.take_hit(HitInfo.make(40.0, HitInfo.KIND_MELEE, _player))
	check(word != null and word.text == Strings.of(HouseCore.NO_DAMAGE_WORD), "then «НЕТ УРОНА»: %s" % (word.text if word != null else "none"))
	for key: StringName in [HouseCore.NO_DAMAGE_WORD, HouseCore.NO_DAMAGE_FIRST]:
		check(Strings.of(key) != String(key), "the strings table has %s" % key)
	var first := _core.antennas[0]
	first.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(2)
	check(_core.shielded(), "one left: still shielded")
	_core.hurtbox.take_hit(HitInfo.make(40.0, HitInfo.KIND_DRUM, _player))
	check_near(_core.health.hp, 1200.0, "still nothing")
	_core.antennas[1].hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(2)
	check(not _core.shielded(), "§8ф.3 all down: open")
	_core.hurtbox.take_hit(HitInfo.make(40.0, HitInfo.KIND_MELEE, _player))
	check_near(_core.health.hp, 1160.0, "the blow goes in")
	check(first.broken and is_instance_valid(first), "a broken antenna stays, its wreck")
	return true


func test_an_antenna_takes_half_a_fist_and_a_hundred_from_a_flung_enemy() -> bool:
	_roof(Vector3(-2.0, 0.0, 5.0), [Vector2(0.0, 0.0)] as Array[Vector2])
	await physics_frames(3)
	var antenna := _core.antennas[0]
	check_near(antenna.health.max_hp, 400.0, "§8ф.3 its health 400")
	antenna.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, _player))
	check_near(antenna.health.hp, 390.0, "§8ф.7 a fist x0.5")
	antenna.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_DRUM, _player))
	check_near(antenna.health.hp, 370.0, "the drum as on anyone")
	# A creep flung into it, past the shaft's speed: stunned, it does not walk against its flight.
	var flung := _creep(Vector3(0.0, 0.0, 2.2))
	await physics_frames(3)
	flung.stun(1.0)
	flung.apply_knockback(Vector3(0.0, 0.0, -14.0))
	await seconds(0.5)
	check_near(antenna.health.hp, 270.0, "§8ф.7 a flung enemy: 100, once")
	check(antenna.global_position.distance_to(Vector3.ZERO) < 0.05, "§8ф.3 never moved")
	return true


## «Чапаев»'s blow of a body flying by is no crash: what it says.
func test_a_blow_of_one_flying_by_is_no_ram() -> bool:
	_roof(Vector3(-2.0, 0.0, 5.0), [Vector2(0.0, 0.0)] as Array[Vector2])
	await physics_frames(3)
	var antenna := _core.antennas[0]
	antenna.hurtbox.take_hit(HitInfo.make(40.0, HitInfo.KIND_THROW, _player, Vector3.RIGHT, 8.0, SHOVE_CARDS.CHAPAEV))
	check_near(antenna.health.max_hp - antenna.health.hp, 40.0, "40, not a ram's 100")
	return true


func test_two_antennas_rise_after_the_last_fell() -> bool:
	Tuning.add_modifier(SOURCE, &"roof/rebuild_sec", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"roof/wave_sec", Tuning.Op.SET, 999.0)
	Tuning.add_modifier(SOURCE, &"roof/beam_sec", Tuning.Op.SET, 999.0)
	_roof(Vector3(-7.0, 0.0, -1.5), RoofRoom.ANTENNAS)
	_core.held = false
	await physics_frames(3)
	for antenna in _core.antennas.duplicate():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(2)
	check(not _core.shielded(), "control: all down")
	check(_core.rebuild_left() > 0.0, "the count to the rebuild")
	await seconds(1.3)
	var up := _core.standing()
	check_eq(up.size(), 2, "§8ф.3 two rise again")
	check(_core.shielded(), "shielded again")
	for antenna in up:
		check_near(antenna.health.max_hp, 200.0, "§8ф.3 half their health")
		check(antenna.global_position.distance_to(Vector3(-7.0, 0.0, -3.5)) > 1.0, "not the spot by the hero: %s" % antenna.global_position)
	check_eq(_core.rebuilds, 1, "counted")
	return true


func test_the_beam_strikes_after_its_telegraph_once_a_sweep() -> bool:
	# The hero 5 m south of the core; the beam begins 0.5 rad off him, sweeps over him.
	_roof(Vector3(0.0, 0.0, -1.9))
	await physics_frames(3)
	var hp := _player.health.hp
	var beam := RoofBeam.new()
	beam.setup(_core, _core.global_position, -0.5, PI * 0.5)
	add_node(beam)
	await seconds(0.9)
	check(beam.is_warning(), "§8ф.3 its telegraph 1 s")
	check_near(_player.health.hp, hp, "nothing in the telegraph", 0.01)
	await seconds(3.3)
	check_near(hp - _player.health.hp, 30.0, "§8ф.3 30, once", 0.01)
	check(not is_instance_valid(beam) or beam.is_queued_for_deletion(), "the sweep done: gone")
	return true


func test_the_dash_goes_through_the_beam() -> bool:
	_roof(Vector3(0.0, 0.0, -1.9))
	await physics_frames(3)
	var hp := _player.health.hp
	var beam := RoofBeam.new()
	beam.setup(_core, _core.global_position, -0.7, PI * 0.5)
	add_node(beam)
	var dashed := false
	for frame in 300:
		await physics_frames(1)
		if not is_instance_valid(beam):
			break
		# Just before it reaches him: against its way, through it.
		if not dashed and beam.is_sweeping() and beam.angle() >= -0.22:
			dashed = _player.dash_toward(Vector3(-1.0, 0.0, 0.0))
	check(dashed, "control: he dashed")
	check_near(_player.health.hp, hp, "§8ф.3 the dash through the beam: nothing", 0.01)
	return true


## An enemy's attack spares enemies - the core's beam too (§8ф.7's «лучом можно бить врагов» undone).
func test_the_beam_spares_enemies_and_the_antennas() -> bool:
	_roof(Vector3(-8.0, 0.0, 6.0), [Vector2(1.5, -2.0)] as Array[Vector2])
	await physics_frames(3)
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	var creep := _creep(Vector3(-1.5, 0.0, -1.9))
	await physics_frames(3)
	var antenna := _core.antennas[0]
	var beam := RoofBeam.new()
	beam.setup(_core, _core.global_position, -0.7, PI * 0.5)
	add_node(beam)
	await seconds(4.3)
	check_near(creep.health.hp, creep.health.max_hp, "task 110: the beam hurts no enemy", 0.01)
	check_near(antenna.health.hp, antenna.health.max_hp, "nor its antennas", 0.01)
	return true


## §8яу.39, §8яу.42: «Злые» - the enemies' damage ×ladder/angry, the boss himself too: the
## core's beam among them, as it strikes (the step come in its telegraph counts).
## Was red on 0d75a520: the beam struck its roof/beam_damage as read when it was built.
func test_the_beam_strikes_angry() -> bool:
	# The game's ladder (psychosis/ladder on): this file's legacy pins hold it off.
	Tuning.add_modifier(SOURCE, &"psychosis/ladder", Tuning.Op.SET, 1.0)
	_roof(Vector3(0.0, 0.0, -1.9))
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	LoopDrum.start(rig.drum)
	await physics_frames(3)
	var hp := _player.health.hp
	var beam := RoofBeam.new()
	beam.setup(_core, _core.global_position, -0.5, PI * 0.5)
	add_node(beam)
	await seconds(0.3)
	rig.drum.set_psychosis_total(Psychosis.threshold(Psychosis.SWAP) + 5.0)
	await physics_frames(2)
	check_eq(LADDER.now(), Psychosis.SWAP, "§8яу.39 the ladder on «Злые» in the beam's telegraph")
	await seconds(3.9)
	var expected := Tuning.f(&"roof/beam_damage", HouseCore.TUNING[&"roof/beam_damage"]) * LADDER.tuned(&"ladder/angry")
	check_near(hp - _player.health.hp, expected, "§8яу.42 the beam ×«Злые», once", 0.01)
	return true
