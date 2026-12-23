## Rules §8яо.3 («Колючка», `thorns`, passive): a close blow on the hero returns `thorns/share` of the damage
## he took to its striker; a projectile, a beam or a blow from afar return nothing, nor without the augment.
extends TestCase

const SOURCE := &"test_thorns34"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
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
	enemy.health.set_max_hp(1000.0)
	return enemy


## The hero hit by `source` for 10 (`far`: a blow from a distance, as its maker marks it): what the hero lost,
## what the striker lost.
func _blow(source: Enemy, kind: StringName, tag: StringName = &"", far: bool = false) -> Vector2:
	var hero := _player.health.hp
	var its := source.health.hp
	var hit := HitInfo.make(10.0, kind, source, Vector3.FORWARD, 0.0, tag)
	_player.health.apply_hit(hit.afar() if far else hit)
	return Vector2(hero - _player.health.hp, its - source.health.hp)


func test_a_blow_from_close_by_thirty_percent_back() -> bool:
	_stage([&"thorns"])
	var near := _creep(Vector3(1.4, 0.0, 0.0))
	var far := _creep(Vector3(9.0, 0.0, 0.0))
	await physics_frames(2)
	_player.health.set_max_hp(1000.0)
	var lost := _blow(near, HitInfo.KIND_CONTACT)
	check(lost.x > 0.0, "control: the hero hurt: %.2f" % lost.x)
	check_near(lost.y, lost.x * 0.3, "67.3б a blow from close by: 30 %% (level 1) of the hero's %.2f back" % lost.x, 0.01)
	var rivet := _blow(near, HitInfo.KIND_CONTACT, Rivet.TAG, true)
	check(rivet.x > 0.0 and is_zero_approx(rivet.y), "§8яо.3 a rivet (a projectile): nothing back")
	var beam := _blow(near, HitInfo.KIND_AREA, Welder.BEAM_TAG, true)
	check(beam.x > 0.0 and is_zero_approx(beam.y), "§8яо.3 the welder's beam: nothing back")
	var roof := _blow(near, HitInfo.KIND_AREA, RoofBeam.TAG, true)
	check(roof.x > 0.0 and is_zero_approx(roof.y), "§8яо.3 the roof's beam: nothing back")
	var afar := _blow(far, HitInfo.KIND_CONTACT)
	check(afar.x > 0.0 and is_zero_approx(afar.y), "§8яо.3 one 9 m off: no blow from close by")
	return true


func test_without_it_nothing_back() -> bool:
	_stage([&"kinetic"])
	var near := _creep(Vector3(1.4, 0.0, 0.0))
	await physics_frames(2)
	_player.health.set_max_hp(1000.0)
	var lost := _blow(near, HitInfo.KIND_CONTACT)
	check(lost.x > 0.0 and is_zero_approx(lost.y), "§8яо.3 no «Колючка» in the drum: nothing back")
	return true
