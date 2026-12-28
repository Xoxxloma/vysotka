## Rules §8яяг.17-20: what «Гиперболоид»'s own passives give and take - the lens, the cross, the welding, the reflector, the
## wedge - each alone in the drum with it, on the game's defaults.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const RAIL := &"rail"
const BEAM := 40.0
const SURE := &"test_sure"
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 2, 3]

var _rig: Rig


func cleanup() -> void:
	Tuning.remove_modifiers(SURE)
	if _rig != null:
		_rig.close()
		_rig = null
	super()


func _stage(id: StringName, level: int = 1) -> void:
	if _rig == null:
		_rig = Rig.new(self, RAIL, [])
	_rig.hold(RAIL, [])
	_rig.hold(RAIL, [id], level)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hero.set_aim_override(Rig.AHEAD)
	await physics_frames(3)


## The blow of one beam on `enemy` (the first of `tag`'s), the burn left out.
func _beam_on(enemy: Enemy) -> float:
	_rig.hits.clear()
	_rig.fire(RAIL)
	var blows := _rig.blows(enemy, RAIL)
	return blows[0] if not blows.is_empty() else 0.0


## A crit of the fists as the game tells it.
func _fist_crit(enemy: Enemy) -> void:
	var hit := HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero)
	hit.crit = true
	Events.enemy_hit.emit(enemy, hit)


# --- «Линза» ----------------------------------------------------------------------------

func test_the_fists_crits_gather_for_the_beam() -> bool:
	for level in LEVELS:
		var share := Rig.at_level(level, 0.22, 0.27, 0.32)
		await _stage(&"rail_focus", level)
		var enemy := _rig.dummy(Vector3(0.0, 0.0, -5.0))
		await physics_frames(2)
		_fist_crit(enemy)
		check_near(_beam_on(enemy), BEAM * (1.0 + share), "level %d: one crit" % level, 0.01)
		check_near(_beam_on(enemy), BEAM, "level %d: spent" % level, 0.01)
		for crit in 5:
			_fist_crit(enemy)
		check_near(_beam_on(enemy), BEAM * (1.0 + share * 3.0), "level %d: three at most" % level, 0.01)
		enemy.queue_free()
	return true


## The word CRIT from the real fists, not from the shot's own crit; oftener by 10 %.
func test_the_lens_takes_the_fists_crit_alone() -> bool:
	var before := Crit.chance()
	await _stage(&"rail_focus")
	check_near(Crit.chance() - before, 0.1, "the fists crit oftener by 10 %")
	var enemy := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	Tuning.add_modifier(SURE, &"shot_crit/chance", Tuning.Op.ADD, 1.0)
	_beam_on(enemy)
	Tuning.remove_modifiers(SURE)
	check_near(_beam_on(enemy), BEAM, "the shot's crit gathers nothing", 0.01)
	Tuning.add_modifier(SURE, &"crit/chance", Tuning.Op.ADD, 1.0)
	Tuning.add_modifier(SURE, &"crit/chance_max", Tuning.Op.ADD, 1.0)
	await _rig.punch()
	Tuning.remove_modifiers(SURE)
	enemy.global_position = Vector3(0.0, 0.0, -3.0)
	await physics_frames(2)
	check_near(_beam_on(enemy), BEAM * 1.22, "a real punch's does", 0.01)
	_fist_crit(enemy)
	Events.tier_room_started.emit(RoomInfo.new())
	check_near(_beam_on(enemy), BEAM, "a new room takes it", 0.01)
	_rig.hold(RAIL, [])
	check_near(Crit.chance(), before, "given up: the chance as it was")
	return true


# --- «Перекрестие» ----------------------------------------------------------------------

func test_the_cross_strikes_the_weakened_harder() -> bool:
	for level in LEVELS:
		var weak := Rig.at_level(level, 0.4, 0.55, 0.7)
		await _stage(&"rail_prey", level)
		var whole := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var slowed := _rig.dummy(Vector3(0.0, 0.0, -7.0))
		slowed.slow(1.0, 0.5)
		await physics_frames(2)
		check_near(_beam_on(whole), BEAM * 1.15, "level %d: on a whole one, its own burn does not count" % level, 0.01)
		check_near(_rig.blows(slowed, RAIL)[0], BEAM * (1.0 + weak), "level %d: on one slowed before the shot" % level, 0.01)
		check_near(_beam_on(whole), BEAM * (1.0 + weak), "level %d: the next beam finds it burning" % level, 0.01)
		whole.queue_free()
		slowed.queue_free()
	return true


## Rules §8яяг.18: the passive's share lies over the shot's own scale.
func test_the_cross_lies_over_the_shots_scale() -> bool:
	await _stage(&"rail_prey", 3)
	var slowed := _rig.dummy(Vector3(0.0, 0.0, -7.0))
	slowed.slow(5.0, 0.5)
	await physics_frames(2)
	_rig.rig.effects.next_scale = 2.5
	check_near(_beam_on(slowed), BEAM * 2.5 * 1.7, "×2.5 and 70 % over it", 0.01)
	return true


# --- «Сварка» ---------------------------------------------------------------------------

func _strong_strike() -> void:
	(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
	await _rig.wait(1.2)


func test_the_strong_strike_lets_off_a_short_beam() -> bool:
	for level in LEVELS:
		var blow := BEAM * Rig.at_level(level, 0.55, 0.7, 0.85)
		await _stage(&"rail_strike", level)
		var near := _rig.dummy(Vector3(0.0, 0.0, -1.5))
		var within := _rig.dummy(Vector3(0.0, 0.0, -5.5))
		var past := _rig.dummy(Vector3(0.0, 0.0, -9.0))
		await physics_frames(2)
		await _strong_strike()
		check(_rig.blows(within, &"rail_strike").is_empty(), "control: no beam before, no charge")
		_rig.hero.set_aim_override(Vector3.RIGHT)
		_rig.fire(RAIL)
		_rig.fire(RAIL)
		_rig.hero.set_aim_override(Rig.AHEAD)
		near.global_position = Vector3(0.0, 0.0, -1.5)
		await _rig.wait(1.0)
		await _strong_strike()
		check_eq(_rig.blows(within, &"rail_strike").size(), 1, "level %d: a beam with the strike" % level)
		check_near(_rig.blows(within, &"rail_strike")[0], blow, "level %d: its share of the chamber's" % level, 0.01)
		check(_rig.blows(past, &"rail_strike").is_empty(), "6 m long")
		check(_rig.blows(within, RAIL).is_empty(), "it leaves no burn")
		near.global_position = Vector3(0.0, 0.0, -1.5)
		await _strong_strike()
		check_eq(_rig.blows(within, &"rail_strike").size(), 1, "two beams, one charge: spent")
		for enemy: Enemy in [near, within, past]:
			enemy.queue_free()
	return true


# --- «Отражатель» -----------------------------------------------------------------------

func _dash() -> void:
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
	await _rig.wait(1.0)
	_rig.hero.teleport(Vector3.ZERO)
	await physics_frames(2)


func test_a_dash_turns_the_beam_backward_too() -> bool:
	for level in LEVELS:
		await _stage(&"rail_back", level)
		var ahead := _rig.dummy(Vector3(0.0, 0.0, -5.0))
		var behind := _rig.dummy(Vector3(0.0, 0.0, 5.0))
		await _dash()
		check_near(_beam_on(ahead), BEAM, "level %d: ahead as ever" % level, 0.01)
		check_eq(_rig.blows(behind, RAIL), [Rig.at_level(level, 40.0, 50.0, 60.0)] as Array[float], "level %d: and backward" % level)
		_beam_on(ahead)
		check(_rig.blows(behind, RAIL).is_empty(), "one charge")
		behind.queue_free()
		await _dash()
		check_near(_beam_on(ahead), BEAM * 1.3, "level %d: nobody behind, ahead stronger" % level, 0.01)
		ahead.queue_free()
	return true


func test_a_chamber_s_flight_charges_nothing() -> bool:
	await _stage(&"rail_back")
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	_rig.hero.launch(Vector3.RIGHT, 1.0, 0.1, Hero.Flight.AS_DASH)
	await _rig.wait(0.4)
	_rig.hero.teleport(Vector3.ZERO)
	await physics_frames(2)
	check_near(_beam_on(ahead), BEAM, "the beam as ever", 0.01)
	return true


# --- «Клин» -----------------------------------------------------------------------------

func _enemy(at: Vector3, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(Rig.TOUGH)
	enemy.health.reset()
	return enemy


## Two on either side of the line's middle, thrown apart into a third each: what the bump took of the thrown one.
func test_the_wedge_makes_the_bump_harder() -> bool:
	for level in LEVELS:
		var speed := Rig.at_level(level, 14.0, 16.0, 18.0)
		var harder := Rig.at_level(level, 1.5, 1.75, 2.0)
		await _stage(&"rail_push", level)
		var thrown := _enemy(Vector3(0.2, 0.0, -5.0))
		var beside := _enemy(Vector3(1.3, 0.0, -5.0))
		_rig.fire(RAIL)
		await _rig.wait(0.5)
		var bumped := _rig.blows(thrown, &"bump")
		check_eq(bumped.size(), 1, "level %d: it flew into the one beside" % level)
		if not bumped.is_empty():
			var plain := 30.0
			check(bumped[0] >= plain * harder and bumped[0] <= plain * harder * (speed / 8.0), "level %d: ×%.2f of a wall's blow: %.1f" % [level, harder, bumped[0]])
		thrown.queue_free()
		beside.queue_free()
	return true


func test_the_wedge_strikes_a_boss_more() -> bool:
	for level in LEVELS:
		await _stage(&"rail_push", level)
		var boss := _enemy(Vector3(0.0, 0.0, -6.0), BOSS_SCENE)
		await physics_frames(2)
		_rig.hits.clear()
		_rig.fire(RAIL)
		check_eq(_rig.blows(boss, &"rail_push"), [Rig.at_level(level, 12.0, 17.0, 22.0)] as Array[float], "level %d: what throws no boss strikes it" % level)
		boss.queue_free()
	return true
