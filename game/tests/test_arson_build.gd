## Rules §8яяг.17-18, 24: what «Керогаз»'s own passives take from the rest of a build - the trail, the poker, the ember, the
## fire that goes over - each alone in the drum with it, on the game's defaults.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CHAMBER := &"arson"
const LANDED := 0.6
const AIM := Vector3(0.0, 0.0, -5.0)
## 1 and 3: the levels a number of the rules is checked at.
const LEVELS: Array[int] = [1, 2, 3]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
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


## The strips and the puddles burning now.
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


# --- «Кочерга» --------------------------------------------------------------------------

func test_the_strike_on_a_burning_one_splashes_the_fire() -> bool:
	for level in LEVELS:
		var damage := Rig.at_level(level, 14.0, 20.0, 26.0)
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
		var damage := Rig.at_level(level, 20.0, 27.0, 34.0)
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
	check_eq(_rig.blows(thrown, &"arson_ember"), [20.0] as Array[float], "the one thrown")
	check_eq(_rig.blows(met, &"arson_ember"), [20.0] as Array[float], "the one he met, once")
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
	check_eq(_rig.blows(thrown, &"arson_ember"), [20.0] as Array[float], "the one thrown")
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
	check_eq(_rig.blows(boss, &"arson_ember"), [20.0] as Array[float], "a burning boss")
	check(_rig.blows(plain, &"arson_ember").is_empty(), "one that flies: at a wall alone")
	return true


# --- «Перекинулось» ---------------------------------------------------------------------

func test_one_dead_burning_leaves_a_puddle() -> bool:
	for level in LEVELS:
		var sec := Rig.at_level(level, 2.0, 2.5, 3.0)
		await _stage(&"arson_spread", level)
		await _shot_gone()
		var whole := _rig.dummy(Vector3(5.0, 0.0, -4.0))
		var burning := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var near := _rig.dummy(Vector3(1.0, 0.0, -4.0))
		await physics_frames(2)
		_kill(whole)
		check(_spots().is_empty(), "level %d: not burning, nothing" % level)
		_light(burning)
		_kill(burning)
		check_eq(_spots().size(), 1, "level %d: a puddle" % level)
		await _rig.wait(0.1)
		check(ARSON.burns(near, CHAMBER), "level %d: one 1 m off burns" % level)
		_kill(near)
		check_eq(_spots().size(), 1, "level %d: lit by the puddle, he leaves none" % level)
		await _rig.wait(sec - 0.3)
		check_eq(_spots().size(), 1, "level %d: it lies" % level)
		await _rig.wait(0.4)
		check(_spots().is_empty(), "level %d: %.0f s" % [level, sec])
	return true


## Lit by a puddle, then by another fire of the chamber's: the last one says - while he burns still, and once he has
## burnt out.
func test_one_lit_anew_after_a_puddle_leaves_his_own() -> bool:
	for burnt_out: bool in [false, true]:
		await _stage(&"arson_spread")
		await _shot_gone()
		var dead := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var near := _rig.dummy(Vector3(1.0, 0.0, -4.0))
		await physics_frames(2)
		_light(dead)
		_kill(dead)
		await _rig.wait(0.2)
		check(ARSON.burns(near, CHAMBER), "control: the puddle lit him")
		if burnt_out:
			await _rig.wait(12.0)
			check(not ARSON.burns(near, CHAMBER), "control: he is out")
		near.global_position = Vector3(5.0, 0.0, -4.0)
		await physics_frames(2)
		_light(near)
		var spots := _spots().size()
		_kill(near)
		check_eq(_spots().size(), spots + 1, "a puddle under him, burnt out before: %s" % burnt_out)
	return true


func test_three_puddles_at_once() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	for index in 5:
		var foe := _rig.dummy(Vector3(-8.0 + 4.0 * index, 0.0, -4.0))
		await physics_frames(1)
		_light(foe)
		_kill(foe)
	check_eq(_spots().size(), 3, "three, no more")
	return true


## The fire itself kills him: burning on, or the pool's own tick.
func test_one_dead_of_the_fire_leaves_a_puddle() -> bool:
	await _stage(&"arson_spread")
	await _shot_gone()
	var frail := _rig.dummy(Vector3(0.0, 0.0, -4.0), 6.0)
	await physics_frames(2)
	_light(frail)
	await _rig.wait(1.2)
	check(not is_instance_valid(frail) or frail.health.is_dead(), "control: he burnt out")
	check_eq(_spots().size(), 1, "a puddle under him")
	return true
