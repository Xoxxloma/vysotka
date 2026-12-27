## Rules §8яяг, what the chambers' own passives leave on a body: a wound or a fire that eats so much a second
## (drum/wounds.gd) and a mark that makes it take more of everything (drum/exposed.gd).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const WOUNDS := preload("res://drum/wounds.gd")
const EXPOSED := preload("res://drum/exposed.gd")
const FIST := 10.0

var _player: Player
var _effects: ModuleEffects


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_effects = ModuleEffects.new()
	add_node(_effects)


func _enemy(at: Vector3 = Vector3(0.0, 0.0, -4.0), hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(hp)
	enemy.health.reset()
	return enemy


func _shot(scale: float = 1.0) -> Shot:
	var shot := Shot.new(&"rail", _player, _effects)
	shot.scale = scale
	return shot


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


func _punch(enemy: Enemy) -> float:
	var before := enemy.health.hp
	enemy.hurtbox.take_hit(PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
	return before - enemy.health.hp


func test_a_wound_takes_its_whole_and_no_more() -> bool:
	_stage()
	var enemy := _enemy()
	await physics_frames(2)
	WOUNDS.lay(enemy, &"a", _shot(), 7.0, 4.0, WOUNDS.LOOK.Kind.TORN)
	await seconds(2.0)
	check_near(_lost(enemy), 14.0, "7 a second: 14 in two", 3.6)
	await seconds(2.5)
	check_near(_lost(enemy), 28.0, "28 in its four seconds, and it is over", 0.01)
	check_near(WOUNDS.on(enemy).left(&"a"), 0.0, "nothing left of it")
	return true


func test_a_wound_laid_again_begins_anew_and_does_not_add_up() -> bool:
	_stage()
	var enemy := _enemy()
	await physics_frames(2)
	for turn in 3:
		WOUNDS.lay(enemy, &"a", _shot(), 6.0, 2.0, WOUNDS.LOOK.Kind.TORN)
		await seconds(1.0)
	await seconds(1.5)
	check_near(_lost(enemy), 6.0 * 4.0, "laid a second apart three times: its four seconds, each once", 0.2)
	return true


func test_two_sources_run_side_by_side_with_the_shots_scale() -> bool:
	_stage()
	var enemy := _enemy()
	await physics_frames(2)
	WOUNDS.lay(enemy, &"a", _shot(2.0), 6.0, 2.0, WOUNDS.LOOK.Kind.TORN)
	WOUNDS.lay(enemy, &"b", _shot(), 7.0, 1.0, WOUNDS.LOOK.Kind.FIRE)
	await seconds(2.3)
	check_near(_lost(enemy), 6.0 * 2.0 * 2.0 + 7.0, "a shot twice as strong wounds twice as deep; the other's fire its own", 0.01)
	return true


func test_a_wound_kills_and_goes_with_the_body() -> bool:
	_stage()
	var enemy := _enemy(Vector3(0.0, 0.0, -4.0), 5.0)
	var fell: Array[HitInfo] = []
	enemy.health.died.connect(func(hit: HitInfo) -> void: fell.append(hit))
	await physics_frames(2)
	WOUNDS.lay(enemy, &"a", _shot(), 7.0, 4.0, WOUNDS.LOOK.Kind.TORN)
	await seconds(2.0)
	check_eq(fell.size(), 1, "it dies of its wound, once")
	if fell.size() == 1:
		check(fell[0].source == _player and fell[0].tag == &"a", "the hero's blow, the wound's by its tag")
	return true


func test_a_marked_body_takes_more_of_every_blow_for_its_time() -> bool:
	_stage()
	var enemy := _enemy()
	await physics_frames(2)
	check_near(_punch(enemy), FIST, "unmarked: the punch as it is")
	EXPOSED.mark(enemy, &"hook", 0.25, 1.0, EXPOSED.LOOK.Kind.HOOK)
	check_near(_punch(enemy), FIST * 1.25, "marked: a quarter more")
	var before := enemy.health.hp
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_AREA, null))
	check_near(before - enemy.health.hp, FIST * 1.25, "whoever deals it")
	await seconds(0.7)
	EXPOSED.mark(enemy, &"hook", 0.25, 1.0, EXPOSED.LOOK.Kind.HOOK)
	check_near(_punch(enemy), FIST * 1.25, "the same mark again does not add up")
	await seconds(0.7)
	check_near(_punch(enemy), FIST * 1.25, "but its time began anew")
	await seconds(0.5)
	check_near(_punch(enemy), FIST, "and it is over")
	return true


func test_marks_add_up_to_the_cap() -> bool:
	_stage()
	var enemy := _enemy()
	await physics_frames(2)
	EXPOSED.mark(enemy, &"hook", 0.25, 2.0, EXPOSED.LOOK.Kind.HOOK)
	EXPOSED.mark(enemy, &"seam", 0.2, 2.0, EXPOSED.LOOK.Kind.SEAM)
	check_near(_punch(enemy), FIST * 1.45, "two marks: their shares together")
	EXPOSED.mark(enemy, &"third", 0.4, 2.0, EXPOSED.LOOK.Kind.HOOK)
	check_near(_punch(enemy), FIST * (1.0 + EXPOSED.most()), "never past the cap")
	return true


## «Рассинхрон» adds its quarter as a blow of its own on the next step.
func test_the_marks_and_the_desync_add_up_and_do_not_multiply() -> bool:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	rig.drum.setup(RandomNumberGenerator.new())
	rig.drum.combat_active = true
	check(rig.drum.take_trophy(Trophies.DESYNC) >= 0, "control: the trophy in its slot")
	var trophies := rig.trophies
	var enemy := _enemy()
	await physics_frames(2)
	Events.drum_fired.emit(_overclocked(&"rail"))
	enemy.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, &"rail"))
	check(trophies.desynced_left(enemy) > 0.0, "an overclocked shot puts it out of sync")
	await physics_frames(2)
	for share: float in [0.0, 0.2, 0.4]:
		EXPOSED.mark(enemy, &"seam", share, 2.0, EXPOSED.LOOK.Kind.SEAM)
		var before := enemy.health.hp
		_punch(enemy)
		await physics_frames(2)
		var more := minf(share + Trophies.TUNING[&"trophy/desync/amp"], EXPOSED.most())
		check_near(before - enemy.health.hp, FIST * (1.0 + more), "a mark of %.1f and «Рассинхрон»: +%.2f" % [share, more], 0.01)
	return true


func _overclocked(id: StringName) -> ShotResult:
	var result := ShotResult.new()
	result.outcome = Drum.OUT_MODULE
	result.module = id
	result.overclocked = true
	return result


func test_the_signs_stand_on_their_body_and_go_with_it() -> bool:
	_stage()
	var enemy := _enemy(Vector3(3.0, 0.0, -4.0))
	await physics_frames(2)
	WOUNDS.lay(enemy, &"a", _shot(), 7.0, 4.0, WOUNDS.LOOK.Kind.FIRE)
	EXPOSED.mark(enemy, &"b", 0.2, 4.0, EXPOSED.LOOK.Kind.HOOK)
	enemy.global_position = Vector3(-2.0, 0.0, 5.0)
	await frames(2)
	for signs: Node in [WOUNDS.on(enemy), EXPOSED.on(enemy)]:
		for look: Node in signs.get_children():
			var off := Flat.distance((look as Node3D).global_position, enemy.global_position)
			check_near(off, 0.0, "%s on its body" % signs.name, 0.05)
	return true
