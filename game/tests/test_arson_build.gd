## Rules §8яяг.17-18, 24: what «Керогаз»'s own passives take from the rest of a build - the trail, the poker, the ember, the
## fire that goes over - each alone in the drum with it, on the game's defaults.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const ALARM := preload("res://run/alarm.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CHAMBER := &"arson"
const SOURCE := &"test_arson_build"
const LANDED := 0.6
## A blow of his fists.
const FIST := 10.0
const AIM := Vector3(0.0, 0.0, -5.0)
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 2, 3]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


## The drum anew with `id` alone at `level`, the fires and the bodies of before gone, the hero at the origin.
func _stage(id: StringName, level: int = 1) -> void:
	if _rig == null:
		_rig = Rig.new(self, CHAMBER, [])
	_rig.rig.effects.reset_history()
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(CHAMBER, [])
	_rig.hold(CHAMBER, [id], level)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(3)


## A shot landed at the aim, its pool out at once (the passives have their shot).
func _shot_gone() -> void:
	_rig.fire(CHAMBER)
	await _rig.wait(LANDED)
	_rig.rig.effects.reset_history()
	await physics_frames(2)


func _boss(at: Vector3) -> Dummy:
	var out := _rig.dummy(at)
	out.traits.append(Traits.DAZE_PROOF)
	return out


## A creep of the game no blow of a test kills, asleep.
func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(Rig.TOUGH)
	enemy.health.reset()
	return enemy


func _light(enemy: Enemy) -> void:
	ARSON.ignite(enemy, _rig.rig.effects.shot_of(CHAMBER))


func _strike(enemy: Enemy) -> void:
	Events.enemy_hit.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, HitInfo.TAG_STRIKE))


func _wall(enemy: Enemy, tag: StringName = Enemy.WALL_TAG) -> void:
	Events.wall_slammed.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, tag))


func _kill(enemy: Enemy) -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(5000.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))


## The strips burning now.
func _spots() -> Array[SPOT]:
	var out: Array[SPOT] = []
	for node in tree.root.find_children("*", "Node3D", true, false):
		if node is SPOT and not node.is_queued_for_deletion():
			out.append(node as SPOT)
	return out


# --- «Дорожка» --------------------------------------------------------------------------

func test_a_dash_through_the_pool_leaves_a_strip() -> bool:
	for level in LEVELS:
		var sec := Rig.at_level(level, 3.0, 3.6, 4.2)
		await _stage(&"arson_trail", level)
		_rig.fire(CHAMBER)
		await _rig.wait(LANDED)
		_rig.hero.teleport(AIM)
		await physics_frames(2)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
		await _rig.wait(0.5)
		var spots := _spots()
		check_eq(spots.size(), 1, "level %d: one strip" % level)
		var end := _rig.hero.global_position
		check(end.x > 2.5, "control: he is out of the pool: %.1f" % end.x)
		check(spots[0].covers(end) and spots[0].covers(AIM), "level %d: from the pool to him" % level)
		check(not spots[0].covers(end + Vector3(0.0, 0.0, 0.7)), "level %d: a metre wide" % level)
		var foe := _rig.dummy(end)
		await _rig.wait(0.3)
		check(ARSON.burns(foe, CHAMBER), "level %d: one in it burns" % level)
		await _rig.wait(sec - 0.9)
		check_eq(_spots().size(), 1, "level %d: it lies" % level)
		await _rig.wait(0.5)
		check(_spots().is_empty(), "level %d: %.1f s" % [level, sec])
		await _rig.wait(1.0)
	return true


func test_a_strip_draws_no_strip() -> bool:
	await _stage(&"arson_trail", 3)
	_rig.fire(CHAMBER)
	await _rig.wait(LANDED)
	_rig.hero.teleport(AIM)
	await physics_frames(2)
	_rig.hero.dash_toward(Vector3.RIGHT)
	await _rig.wait(0.5)
	var first := _spots()[0]
	_rig.rig.effects.reset_history()  # The pool is out, the strip lies.
	await _rig.wait(1.2)
	check(_rig.hero.dash_toward(Vector3.BACK), "control: he dashes off the strip")
	await _rig.wait(0.5)
	check_eq(_spots(), [first] as Array[SPOT], "the same strip alone")
	Events.tier_room_started.emit(RoomInfo.new())
	check(_spots().is_empty(), "gone with its room")
	return true


## The hero at the origin with a pool of the chamber's burning ahead, off his way to the right.
func _pool_ahead() -> void:
	_rig.fire(CHAMBER)
	await _rig.wait(LANDED)


## His own dash to the right from the origin, over.
func _dash_right() -> void:
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(2)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
	await _rig.wait(0.4)


func _trail_blows(enemy: Enemy) -> Array[float]:
	return _rig.blows(enemy, &"arson_trail")


func test_a_dash_through_them_strikes_and_lights_each_once() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 6.0, 10.0, 13.0)
		await _stage(&"arson_trail", level)
		await _pool_ahead()
		var passed: Array[Dummy] = [_rig.dummy(Vector3(1.0, 0.0, 0.0)), _rig.dummy(Vector3(2.0, 0.0, 0.3)), _boss(Vector3(2.9, 0.0, 0.0))]
		var aside := _rig.dummy(Vector3(1.5, 0.0, 1.3))
		await _dash_right()
		for foe in passed:
			check_eq(_trail_blows(foe), [damage] as Array[float], "level %d: one blow" % level)
			check(ARSON.burns(foe, CHAMBER), "level %d: and he burns" % level)
		check(_trail_blows(aside).is_empty() and not ARSON.burns(aside, CHAMBER), "level %d: one off his way neither" % level)
		check(_spots().is_empty(), "level %d: off the pool no strip" % level)
		await _rig.wait(0.7)
		await _dash_right()
		check_eq(_trail_blows(passed[0]), [damage] as Array[float], "level %d: the next dash strikes anew" % level)
	return true


func test_no_pool_no_blow() -> bool:
	await _stage(&"arson_trail")
	var foe := _rig.dummy(Vector3(1.5, 0.0, 0.0))
	await _dash_right()
	check(_trail_blows(foe).is_empty() and not ARSON.burns(foe, CHAMBER), "before the shot")
	await _pool_ahead()
	await _rig.wait(2.5)
	# A strip laid late lies on after its pool.
	_rig.hero.teleport(AIM)
	await physics_frames(2)
	_rig.hero.dash_toward(Vector3.RIGHT)
	await _rig.wait(2.0)
	check_eq(_spots().size(), 1, "control: the pool is out, its strip lies")
	await _dash_right()
	check(_trail_blows(foe).is_empty(), "the pool is out: nothing, though a strip burns")
	return true


func test_a_new_room_ends_the_dash_s_fire() -> bool:
	await _stage(&"arson_trail")
	await _pool_ahead()
	_rig.rig.effects.reset_history()  # The fire itself goes out with its room (main.gd).
	Events.tier_room_started.emit(RoomInfo.new())
	var foe := _rig.dummy(Vector3(1.5, 0.0, 0.0))
	await _dash_right()
	check(_trail_blows(foe).is_empty(), "the last room's pool is no fire here")
	return true


## As strong as the shot whose pool burns, not the next one's, with no crit of it; a repeat's weaker pool takes nothing off.
func test_the_dash_s_blow_is_as_strong_as_the_pool_s_shot() -> bool:
	await _stage(&"arson_trail")
	for key: StringName in [&"shot_crit/chance", &"crit/chance_max"]:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, 1.0)
	var aimed := _rig.dummy(AIM)
	var shots: Array[Shot] = []
	var on_cast := func(shot: Shot) -> void: shots.append(shot)
	_rig.rig.effects.shot_cast.connect(on_cast)
	_rig.rig.effects.next_scale = 1.5
	await _pool_ahead()
	_rig.rig.effects.shot_cast.disconnect(on_cast)
	var hit := (_rig.hits[0] as Array)[1] as HitInfo
	check(hit.shot_crit > 1.0, "control: the shot is a crit")
	_rig.rig.effects.repeat(shots[0], 0.5)
	await _rig.wait(LANDED)
	var foe := _rig.dummy(Vector3(1.5, 0.0, 0.0))
	await _dash_right()
	check_eq(_trail_blows(foe), [9.0] as Array[float], "6 of a shot half as strong again")
	check(is_instance_valid(aimed), "control: the pool had whom to burn")
	return true


func test_only_his_own_dash_strikes_and_only_on_its_way() -> bool:
	await _stage(&"arson_trail")
	await _pool_ahead()
	var ahead := _rig.dummy(Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	_rig.hero.launch(Vector3.RIGHT, 3.5, 0.2, Hero.Flight.AS_DASH)
	await _rig.wait(0.4)
	check(_rig.hero.global_position.x > 3.0, "control: he flew through him")
	check(_trail_blows(ahead).is_empty(), "a chamber's flight strikes nobody")
	var behind := _rig.dummy(Vector3(-(ahead.body_radius + Hero.BODY_RADIUS), 0.0, 0.0))
	await _dash_right()
	check(_trail_blows(behind).is_empty(), "one he dashes off from is not on his way")
	check_eq(_trail_blows(ahead).size(), 1, "control: one on it is")
	return true


## One sound a dash, however many it lit, the strip of it too; none of a dash that lit nothing.
func test_a_dash_that_lights_is_heard_once() -> bool:
	await _stage(&"arson_trail")
	var heard: Array[StringName] = []
	var on_sound := func(id: StringName, _at: Vector3) -> void:
		if id == &"arson_fire":
			heard.append(id)
	Events.sfx.connect(on_sound)
	await _dash_right()
	check(heard.is_empty(), "no pool, no sound")
	await _pool_ahead()
	for x: float in [1.2, 2.2]:
		_rig.dummy(AIM + Vector3(x, 0.0, 0.0))
	_rig.hero.teleport(AIM)
	await physics_frames(2)
	_rig.hero.dash_toward(Vector3.RIGHT)
	await _rig.wait(0.4)
	Events.sfx.disconnect(on_sound)
	check_eq(_spots().size(), 1, "control: a strip")
	check_eq(heard.size(), 1, "two struck and a strip: one sound")
	return true


## Nobody dies in the middle of the dash: each death stops time.
func test_the_dash_s_dead_fall_together_as_it_ends() -> bool:
	await _stage(&"arson_trail")
	await _pool_ahead()
	for index in 3:
		_rig.dummy(Vector3(0.9 + 0.8 * index, 0.0, 0.0), 6.0)
	var dashing: Array[bool] = []
	var on_death := func(_enemy: Actor, _hit: HitInfo) -> void: dashing.append(_rig.hero.is_dashing())
	Events.enemy_died.connect(on_death)
	await _dash_right()
	Events.enemy_died.disconnect(on_death)
	check_eq(dashing, [false, false, false] as Array[bool], "all three, the dash over")
	return true


## One dash at level 1, its fire burnt out: a creep at his whole health is left for one blow of the fists, tier 4's own
## mass role for more of them.
func test_one_dash_leaves_a_creep_to_one_blow_and_a_dancer_to_more() -> bool:
	await _stage(&"arson_trail")
	await _pool_ahead()
	var creep := _whole(Roles.CREEP, Vector3(1.0, 0.0, 0.0))
	var dancer := _whole(Roles.CORPS, Vector3(2.4, 0.0, 0.0))
	await _dash_right()
	check(_trail_blows(creep).size() == 1 and _trail_blows(dancer).size() == 1, "control: through both")
	await _rig.wait(4.0)
	check(creep.health.hp > 0.0 and creep.health.hp <= FIST, "the creep: %.1f left" % creep.health.hp)
	check(dancer.health.hp > FIST, "the dancer: %.1f left" % dancer.health.hp)
	return true


## An enemy of `role` as the game makes him, asleep, at his whole health.
func _whole(role: StringName, at: Vector3) -> Enemy:
	var enemy := Roles.packed_scene_of(role).instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


# --- «Кочерга» --------------------------------------------------------------------------

func test_the_strike_on_a_burning_one_splashes_the_fire() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 11.0, 16.0, 21.0)
		await _stage(&"arson_poke", level)
		await _shot_gone()
		var struck := _boss(Vector3(0.0, 0.0, -1.5))
		var past := _rig.dummy(Vector3(0.5, 0.0, -4.2))
		var beside := _rig.dummy(Vector3(2.0, 0.0, -1.5))
		var far := _rig.dummy(Vector3(0.0, 0.0, -5.0))
		await physics_frames(2)
		_strike(struck)
		check_near(Rig.lost(past), 0.0, "level %d: not burning, nothing" % level)
		_light(struck)
		_strike(struck)
		_strike(struck)
		check_eq(_rig.blows(struck, &"arson_poke"), [damage] as Array[float], "level %d: a boss himself, once in a second" % level)
		check_eq(_rig.blows(past, &"arson_poke"), [damage] as Array[float], "level %d: one behind him" % level)
		check(ARSON.burns(past, CHAMBER), "level %d: he burns now" % level)
		check_near(Rig.lost(beside) + Rig.lost(far), 0.0, "level %d: not one aside, not one past 3 m" % level)
		await _rig.wait(1.1)
		_strike(struck)
		check_eq(_rig.blows(struck, &"arson_poke").size(), 2, "level %d: and again" % level)
	return true


# --- «Головешка» ------------------------------------------------------------------------

func test_a_burning_one_flares_at_a_wall() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 16.0, 22.0, 27.0)
		await _stage(&"arson_ember", level)
		await _shot_gone()
		var thrown := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var by_him := _rig.dummy(Vector3(1.2, 0.0, -4.0))
		var far := _rig.dummy(Vector3(-3.0, 0.0, -4.0))
		await physics_frames(2)
		_wall(thrown)
		check(_rig.blows(thrown, &"arson_ember").is_empty(), "level %d: not burning, nothing" % level)
		_light(thrown)
		_wall(thrown)
		_wall(thrown)
		check_eq(_rig.blows(thrown, &"arson_ember"), [damage] as Array[float], "level %d: himself, once in half a second" % level)
		check(_rig.blows(by_him, &"arson_ember").is_empty(), "level %d: a wall: his neighbour no blow" % level)
		check(ARSON.burns(by_him, CHAMBER) and not ARSON.burns(far, CHAMBER), "level %d: he catches fire, one 3 m off not" % level)
	return true


func test_sent_into_another_both_flare() -> bool:
	await _stage(&"arson_ember")
	await _shot_gone()
	var thrown := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	var met := _rig.dummy(Vector3(1.0, 0.0, -4.0))
	await physics_frames(2)
	_light(thrown)
	# As EnemyFlight.bump tells of the two.
	_wall(thrown, &"bump")
	_wall(met, &"bumped")
	check_eq(_rig.blows(thrown, &"arson_ember"), [16.0] as Array[float], "the one thrown")
	check_eq(_rig.blows(met, &"arson_ember"), [16.0] as Array[float], "the one he met, once")
	return true


## One burning thrown into two at once, their bodies the game's own: he and the nearest, the third catches fire alone.
func test_of_one_flight_two_flare() -> bool:
	await _stage(&"arson_ember")
	await _shot_gone()
	var thrown := _creep(Vector3(0.0, 0.0, -4.0))
	var met := _creep(Vector3(0.6, 0.0, -5.6))
	var third := _creep(Vector3(-0.65, 0.0, -5.6))
	await physics_frames(2)
	_light(thrown)
	thrown.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 14.0))
	await _rig.wait(0.4)
	for body: Enemy in [met, third]:
		check_eq(_rig.blows(body, &"bumped").size(), 1, "control: he flew into both")
	check_eq(_rig.blows(thrown, &"arson_ember"), [16.0] as Array[float], "the one thrown")
	var others: Array[int] = [_rig.blows(met, &"arson_ember").size(), _rig.blows(third, &"arson_ember").size()]
	check_eq(others.min(), 0, "one of the two takes no flare")
	check_eq(others.max(), 1, "the other takes one")
	check(ARSON.burns(met, CHAMBER) and ARSON.burns(third, CHAMBER), "both burn")
	return true


func test_a_boss_flares_under_the_strong_strike() -> bool:
	await _stage(&"arson_ember")
	await _shot_gone()
	var boss := _boss(Vector3(0.0, 0.0, -3.0))
	var plain := _rig.dummy(Vector3(6.0, 0.0, -3.0))
	await physics_frames(2)
	for foe: Dummy in [boss, plain]:
		_light(foe)
		_strike(foe)
	check_eq(_rig.blows(boss, &"arson_ember"), [16.0] as Array[float], "a burning boss")
	check(_rig.blows(plain, &"arson_ember").is_empty(), "one that flies: at a wall alone")
	return true


# --- «Перекинулось» ---------------------------------------------------------------------

## The leaps' blows on `enemy`.
func _leapt(enemy: Enemy) -> Array[float]:
	return _rig.blows(enemy, &"arson_spread")


## The fire that has leapt is on them all: the next step, and one more.
func _leap() -> void:
	await physics_frames(2)


func test_the_fire_of_one_dead_burning_leaps_to_the_two_nearest() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 5.0, 7.0, 10.0)
		await _stage(&"arson_spread", level)
		await _shot_gone()
		var whole := _rig.dummy(Vector3(0.0, 0.0, -7.0))
		var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var third := _rig.dummy(Vector3(0.0, 0.0, -0.8))
		var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
		var second := _rig.dummy(Vector3(-2.5, 0.0, -4.0))
		await physics_frames(2)
		_kill(whole)
		await _leap()
		check_eq(_leaps_in_all(), 0, "level %d: not burning, nothing" % level)
		_light(burning)
		_kill(burning)
		check_eq(_leaps_in_all(), 0, "level %d: not in the blow that killed him" % level)
		var sounds: Array[StringName] = []
		var heard := func(event: StringName, _at: Vector3) -> void: sounds.append(event)
		Events.sfx.connect(heard)
		await _leap()
		Events.sfx.disconnect(heard)
		check_eq(sounds.count(&"arson_fire"), 1, "level %d: one sound for both" % level)
		for heir: Dummy in [near, second]:
			check_eq(_leapt(heir), [damage] as Array[float], "level %d: each of the two the whole of it, once" % level)
			check(ARSON.burns(heir, CHAMBER), "level %d: and burns" % level)
		check(_leapt(third).is_empty() and not ARSON.burns(third, CHAMBER), "level %d: no one else" % level)
		check(_spots().is_empty(), "level %d: nothing on the floor" % level)
	return true


func test_the_fire_leaps_four_metres_and_through_no_wall() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	var far := _rig.dummy(Vector3(4.2, 0.0, -4.0))
	await physics_frames(2)
	_light(burning)
	_kill(burning)
	await _leap()
	check(_leapt(far).is_empty(), "past 4 m nothing")
	burning = _rig.dummy(Vector3(0.4, 0.0, -4.0))
	await physics_frames(2)
	_light(burning)
	_kill(burning)
	await _leap()
	check_eq(_leapt(far).size(), 1, "within 4 m he is reached")
	_rig.wall(Vector3(0.0, 1.0, -12.0), Vector3(0.3, 2.0, 3.0))
	burning = _rig.dummy(Vector3(-1.0, 0.0, -12.0))
	var behind := _rig.dummy(Vector3(1.0, 0.0, -12.0))
	var open := _rig.dummy(Vector3(-4.0, 0.0, -12.0))
	await physics_frames(2)
	_light(burning)
	_kill(burning)
	await _leap()
	check(_leapt(behind).is_empty(), "a wall between: nothing")
	check_eq(_leapt(open).size(), 1, "one farther off in the open")
	return true


## Those who do not burn come before the nearer ones who do, within the 4 m; too few of them - the nearest who burn
## make up the two, nobody struck twice.
func test_the_fire_leaps_to_those_not_burning_first() -> bool:
	# Where the cold ones stand from the dead; how many leaps the nearest lit one takes, how many the farther.
	for row: Array in [[[2.0, 3.8], 0, 0], [[3.8, 4.4], 1, 0], [[4.4], 1, 1]]:
		await _stage(&"arson_spread")
		await _shot_gone()
		var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var lit := _rig.dummy(Vector3(1.5, 0.0, -4.0))
		var lit_too := _rig.dummy(Vector3(3.0, 0.0, -4.0))
		var cold: Dictionary[float, Dummy] = {}
		for far: float in row[0]:
			cold[far] = _rig.dummy(Vector3(-far, 0.0, -4.0))
		await physics_frames(2)
		for foe: Dummy in [burning, lit, lit_too]:
			_light(foe)
		_kill(burning)
		await _leap()
		for far in cold:
			check_eq(_leapt(cold[far]).size(), 1 if far <= 4.0 else 0, "%s: one not burning %.1f m off" % [row[0], far])
		check_eq(_leapt(lit).size(), row[1], "%s: the nearest who burns" % [row[0]])
		check_eq(_leapt(lit_too).size(), row[2], "%s: the farther who burns" % [row[0]])
	return true


## The only one near takes one leap.
func test_the_only_one_near_is_leapt_to_once() -> bool:
	for burns: bool in [false, true]:
		await _stage(&"arson_spread")
		await _shot_gone()
		var dead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
		await physics_frames(2)
		_light(dead)
		if burns:
			_light(near)
		_kill(dead)
		await _leap()
		check_eq(_leapt(near), [5.0] as Array[float], "one blow, burning before: %s" % burns)
	return true


## The leap has the strength of the shot that lit the dead one, its crit not.
func test_the_leap_is_as_strong_as_the_fire_it_came_by() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.ADD, 1.0)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.ADD, 1.0)
	var rng := RandomNumberGenerator.new()
	for scale: float in [0.5, 2.0]:
		var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
		await physics_frames(2)
		var shot := _rig.rig.effects.shot_of(CHAMBER)
		shot.scale = scale
		shot.crit = ShotCrit.new(rng)
		check_near(shot.crit.factor(near), ShotCrit.tuned(&"shot_crit/mult"), "control: a crit on him")
		ARSON.ignite(burning, shot)
		_kill(burning)
		await _leap()
		check_eq(_leapt(near), [5.0 * scale] as Array[float], "×%.1f, no crit" % scale)
		_rig.hits.clear()
		await _rig.wait(0.6)
		var bite := Tuning.f(&"module/arson/afterburn_dps", ModuleDb.PRESET_TUNING[&"module/arson/afterburn_dps"]) * 0.5
		check_eq(_rig.blows(near, CHAMBER), [bite * scale] as Array[float], "×%.1f: his fire too" % scale)
		near.free()
	return true


func test_one_lit_by_a_leap_alone_hands_nothing_on() -> bool:
	for anew: bool in [false, true]:
		await _stage(&"arson_spread")
		await _shot_gone()
		var dead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
		var third := _rig.dummy(Vector3(5.0, 0.0, -4.0))
		await physics_frames(2)
		_light(dead)
		_kill(dead)
		await _leap()
		check(ARSON.burns(near, CHAMBER), "control: the leap lit him")
		if anew:
			_light(near)
		_kill(near)
		await _leap()
		check_eq(_leapt(third).size(), 1 if anew else 0, "lit by another fire since: %s" % anew)
	return true


## The pool itself lights him after the leap; one it lit before the leap is no less its own.
func test_one_the_pool_lit_hands_it_on() -> bool:
	for pool_first: bool in [false, true]:
		await _stage(&"arson_spread")
		var dead := _rig.dummy(AIM + Vector3(1.4, 0.0, 0.0))
		var near := _rig.dummy(AIM + Vector3(-1.4, 0.0, 0.0))
		var third := _rig.dummy(AIM + Vector3(-4.4, 0.0, 0.0))
		await physics_frames(2)
		if pool_first:
			_rig.fire(CHAMBER)
			await _rig.wait(LANDED)
			_kill(dead)
			await _leap()
		else:
			_light(dead)
			_kill(dead)
			await _leap()
			_rig.fire(CHAMBER)
			await _rig.wait(LANDED + 0.6)
		check_eq(_leapt(near).size(), 1, "control: the leap reached him")
		_rig.rig.effects.reset_history()
		_kill(near)
		await _leap()
		check_eq(_leapt(third).size(), 1, "on from him, the pool before the leap: %s" % pool_first)
	return true


## A body killed by the leap's blow hands nothing on, burnt he before or not.
func test_a_crowd_does_not_burn_down_by_itself() -> bool:
	for all_lit: bool in [false, true]:
		await _stage(&"arson_spread")
		await _shot_gone()
		var crowd: Array[Dummy] = []
		for index in 16:
			crowd.append(_rig.dummy(Vector3(-1.5 + (index % 4), 0.0, -3.0 - floori(index / 4.0)), 5.0))
		await physics_frames(2)
		if all_lit:
			for foe in crowd:
				_light(foe)
		else:
			_light(crowd[5])
		_kill(crowd[5])
		await physics_frames(12)
		check_eq(_leaps_in_all(), 2, "one death, two leaps, all of them lit: %s" % all_lit)
		var left := crowd.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and not (foe as Dummy).health.is_dead())
		check_eq(left.size(), crowd.size() - 3, "he and the two its blows killed, all of them lit: %s" % all_lit)
	return true


## One death in a crowd too tough for the leaps' blows: the two burn out, the rest stand untouched.
func test_a_leaps_own_fire_goes_no_farther() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	var crowd: Array[Dummy] = []
	for index in 9:
		crowd.append(_rig.dummy(Vector3(-1.0 + (index % 3), 0.0, -3.0 - floori(index / 3.0)), 9.0))
	await physics_frames(2)
	_light(crowd[4])
	_kill(crowd[4])
	await _rig.wait(3.0)
	check_eq(_leaps_in_all(), 2, "one death, two leaps")
	var whole := crowd.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and Rig.lost(foe as Dummy) <= 0.0)
	check_eq(whole.size(), crowd.size() - 3, "but the dead and the two he lit, burnt out of it, none is hurt")
	return true


func _leaps_in_all() -> int:
	return _rig.hits.filter(func(row: Array) -> bool: return (row[1] as HitInfo).tag == &"arson_spread").size()


func test_a_new_room_and_the_last_one_dead() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	var last := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_light(last)
	_kill(last)
	await _leap()
	check_eq(_leaps_in_all(), 0, "the last one of a room: nobody to leap to")
	var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
	await physics_frames(2)
	_light(burning)
	_kill(burning)
	Events.tier_room_started.emit(RoomInfo.new())
	await _leap()
	check(_leapt(near).is_empty() and not ARSON.burns(near, CHAMBER), "a new room began first: nothing")
	burning = _rig.dummy(Vector3(1.0, 0.0, -4.0))
	await physics_frames(2)
	_light(burning)
	_kill(burning)
	await _leap()
	check_eq(_leapt(near).size(), 1, "in it the fire leaps as before")
	return true


## The fire itself kills him: burning on, or the pool's first bite, no fire on him yet.
func test_one_dead_of_the_fire_hands_it_on() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	var frail := _rig.dummy(Vector3(0.0, 0.0, -4.0), 6.0)
	var near := _rig.dummy(Vector3(2.0, 0.0, -4.0))
	await physics_frames(2)
	_light(frail)
	await _rig.wait(1.2)
	check(not is_instance_valid(frail) or frail.health.is_dead(), "control: he burnt out")
	check_eq(_leapt(near).size(), 1, "the one by him")
	await _stage(&"arson_spread")
	var _under := _rig.dummy(AIM)
	var edge := _rig.dummy(AIM + Vector3(1.3, 0.0, 0.0), 1.0)
	var past := _rig.dummy(AIM + Vector3(2.9, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(CHAMBER)
	await _rig.wait(LANDED)
	check(not is_instance_valid(edge) or edge.health.is_dead(), "control: the pool's first bite kills him")
	check_eq(_leapt(past).size(), 1, "the one by him")
	return true


## The chamber at its strongest, the passive at its third level: no plain role of tier 4, whole on the rungs the tier
## stands on, dies of one leap - its blow and all of its fire.
func test_no_plain_one_of_tier_four_dies_of_a_leap() -> bool:
	Tiers.apply_numbers(4)
	for role: StringName in Roles.TABLE:
		var row: Array = Roles.TABLE[role]
		if row[2] != 4 or row[3] == Roles.KIND_BOSS:
			continue
		await _stage(&"arson_spread", 3)
		_rig.raise_chamber(CHAMBER)
		await _shot_gone()
		var foe := (load(row[0] as String) as PackedScene).instantiate() as Enemy
		foe.setup(null, null)
		foe.position = Vector3(2.0, 0.0, -4.0)
		add_node(foe)
		var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		await _until_active(foe)
		var whole := foe.health.max_hp * ALARM.hp_scale(Tiers.def(4).alarm_base)
		foe.health.set_max_hp(whole)
		foe.health.reset()
		_light(burning)
		_kill(burning)
		await _leap()
		check_eq(_leapt(foe).size(), 1, "control: %s is struck" % role)
		await _rig.wait(3.5)
		check(is_instance_valid(foe) and not foe.health.is_dead(), "%s of %.0f stands, the fire out" % [role, whole])
	return true


func _until_active(foe: Enemy) -> void:
	for _frame in 240:
		if foe.is_active():
			return
		await physics_frames(1)
