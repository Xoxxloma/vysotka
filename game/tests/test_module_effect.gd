## The drum modules' effects and their port (docs/engineering.md §14 П5): a module's row names its effect's script, the
## hero's effects cast it through a Shot; the shot's blow carries its scales, its metres the reach's; the house's
## guard answers a blow as the module's row says (rules §8ц.3).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player


func _hero() -> Player:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	return _player


func _dummy(at: Vector3, guard: StringName = &"") -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 1000.0
	dummy.health.reset()
	dummy.house_guard = guard
	return dummy


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


func test_a_row_s_effect_is_its_script_made_for_its_module() -> bool:
	for id in ModuleDb.module_ids():
		var def := ModuleDb.get_def(id)
		var effect := ModuleEffect.of(id)
		check(not def.effect.is_empty(), "`%s` names its effect's script" % id)
		check(effect != null, "`%s`'s row names a ModuleEffect (%s)" % [id, def.effect])
		if effect != null:
			check_eq(effect.id, id, "and it is made for its module")
	return true


func test_the_effects_knobs_are_known_from_the_start() -> bool:
	ModuleEffect.register_all()
	for id in ModuleDb.module_ids():
		var effect := ModuleEffect.of(id)
		if effect == null:
			continue
		for key: StringName in effect.tuning:
			check(Tuning.has_key(key), "`%s`'s knob `%s` registered" % [id, key])
			check(not is_nan(ModuleEffect.default_of(key)), "its default found where the effect keeps it")
	return true


func test_a_shot_s_metres_are_lengthened_its_angles_not() -> bool:
	var shot := Shot.new(&"rail")
	shot.far = 1.5
	shot.reach = 1.25
	shot.metres = {&"module/rail/length": true}
	var base := Tuning.f(&"module/rail/length", 18.0)
	check_near(shot.tune(&"module/rail/length", 18.0), base * 1.75, "§8яс.11, §8яу.3, §8яяг.18 a metre knob longer by both, added up")
	check_near(shot.tune(&"module/rail/length", 18.0, 0.3), base * 1.75, "and by a passive's share: no more than three quarters in all")
	var other := Tuning.f(&"module/rail/damage", 40.0)
	check_near(shot.tune(&"module/rail/damage", 40.0), other, "any other as it is")
	return true


func test_a_shot_s_blow_carries_its_scale_and_its_damage() -> bool:
	var hero := _hero()
	var plain := _dummy(Vector3(0.0, 0.0, -3.0))
	var strong := _dummy(Vector3(3.0, 0.0, -3.0))
	await physics_frames(2)
	var shot := Shot.new(&"rail", hero, hero)
	shot.strike(plain, 10.0, AHEAD, 0.0)
	shot.scale = 2.0
	shot.damage = 1.5
	shot.strike(strong, 10.0, AHEAD, 0.0)
	check(_lost(plain) > 0.0, "a blow went through")
	check_near(_lost(strong), _lost(plain) * 3.0, "×scale ×damage (2 × 1.5)")
	return true


func test_the_house_s_guard_answers_as_the_module_s_row_says() -> bool:
	var hero := _hero()
	var free := _dummy(Vector3(0.0, 0.0, -3.0))
	var stopped := _dummy(Vector3(2.0, 0.0, -3.0), &"chain")
	var halved := _dummy(Vector3(-2.0, 0.0, -3.0), &"lunge")
	var stun_proof := _dummy(Vector3(4.0, 0.0, -3.0), &"stun")
	var other_guard := _dummy(Vector3(-4.0, 0.0, -3.0), &"rail")
	await physics_frames(2)
	check(not Shot.land_blow(stopped, PlayerDamage.hit(20.0, HitInfo.KIND_DRUM, hero, AHEAD, 5.0, &"chain")), "§8ц.3 the chain's guard: no blow")
	check_near(_lost(stopped), 0.0, "nothing lost")
	Shot.land_blow(free, PlayerDamage.hit(20.0, HitInfo.KIND_DRUM, hero, AHEAD, 0.0, &"lunge"))
	Shot.land_blow(halved, PlayerDamage.hit(20.0, HitInfo.KIND_DRUM, hero, AHEAD, 0.0, &"lunge"))
	check_near(_lost(halved), _lost(free) * 0.5, "the lunge's guard: half")
	Shot.stun_body(stun_proof, 1.0)
	check(not stun_proof.is_stunned(), "the stun's guard keeps stuns off")
	Shot.stun_body(other_guard, 1.0)
	check(other_guard.is_stunned(), "another module's guard does not")
	return true
