## The thrower (rules §7, D-038): it keeps its distance, throws a bottle every
## 3 s at the spot where the player stood, the bottle lands 1.0 s later with 10
## for everyone in its 1.5 m circle and leaves a puddle of fire for 2 s, 4 every
## 0.5 s to everyone in it, enemies too; a tick of fire goes past the i-frames
## and the casing, starts none and makes no hit-stop or shake. Numbers are the
## rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const THROWER_SCENE := preload("res://enemies/thrower.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FEEL_SCRIPT := preload("res://feel/feel_director.gd")
## Rules §7 and the Numbers.
const RULES: Dictionary[StringName, float] = {
	&"thrower/hp": 40.0,
	&"thrower/speed": 4.5,
	&"thrower/keep_min": 6.0,
	&"thrower/keep_max": 10.0,
	&"thrower/flee_range": 5.0,
	&"thrower/interval": 3.0,
	&"thrower/mark_radius": 1.5,
	&"thrower/flight": 1.0,
	&"thrower/damage": 10.0,
	&"thrower/puddle_sec": 2.0,
	&"thrower/puddle_damage": 4.0,
	&"thrower/puddle_tick": 0.5,
}
const THROW_DAMAGE := 25.0

var _arena: Arena
var _player: Player
var _player_hits: Array[HitInfo] = []
var _stops: Array[float] = []
var _shakes: Array[float] = []


func _begin(size: Vector2 = Vector2(30.0, 20.0)) -> void:
	Tuning.remove_modifiers(&"test")
	var layout := RoomLayout.new()
	layout.id = &"thrower_room"
	layout.size = size
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)
	_player_hits = []
	_stops = []
	_shakes = []
	Events.player_hit.connect(_on_player_hit)
	Events.hit_stop_requested.connect(_on_stop)
	Events.camera_shake_requested.connect(_on_shake)


func _end() -> void:
	Events.player_hit.disconnect(_on_player_hit)
	Events.hit_stop_requested.disconnect(_on_stop)
	Events.camera_shake_requested.disconnect(_on_shake)
	Tuning.remove_modifiers(&"test")


func _on_player_hit(hit: HitInfo) -> void:
	_player_hits.append(hit)


func _on_stop(seconds_asked: float) -> void:
	_stops.append(seconds_asked)


func _on_shake(trauma: float) -> void:
	_shakes.append(trauma)


func _thrower(at: Vector3, with_target: bool = true) -> Thrower:
	var thrower := THROWER_SCENE.instantiate() as Thrower
	thrower.setup(_player if with_target else null, _arena.nav)
	thrower.position = at
	add_node(thrower)
	return thrower


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	return creep


func _puddles() -> Array[Node]:
	return tree.root.find_children("FirePuddle*", "FirePuddle", true, false)


func _bottles() -> Array[Node]:
	return tree.root.find_children("FireBottle*", "FireBottle", true, false)


## Keeps the player still at `at`, away from the hits' pushes.
func _hold_player(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO


func test_the_numbers_are_the_rules() -> bool:
	_begin()
	var thrower := _thrower(Vector3(0.0, 0.0, -2.0), false)
	await physics_frames(1)
	for key: StringName in RULES:
		check_near(thrower.tune(key), RULES[key], String(key))
	check_near(thrower.health.max_hp, 40.0, "40 hp")
	check_eq(thrower.role, &"thrower", "its role")
	check(thrower.can_be_grabbed(), "§7 it can be grabbed")
	check(thrower.get_node_or_null(^"Visual/Crate") != null, "a crate on its back: not a creep's outline")
	_end()
	return true


func test_it_keeps_six_to_ten_metres() -> bool:
	_begin()
	# 3 m from the player: under 5, it backs away to 6.
	var near := _thrower(Vector3(0.0, 0.0, 6.0 - 3.0))
	# 14 m away: over 10, it comes to 8 and stops.
	var far := _thrower(Vector3(8.0, 0.0, 6.0 - 14.0 + 0.5))
	await seconds(0.3)
	check_eq(near.move_state, Thrower.Move.FLEE, "§7 nearer than 5 m: it backs away")
	check_eq(far.move_state, Thrower.Move.APPROACH, "farther than 10 m: it comes closer")
	await seconds(2.5)
	var near_distance := Enemy.flat_distance(near.global_position, _player.global_position)
	check(near_distance >= 5.9 and near_distance <= 7.0, "backed away to about 6 m: %.2f" % near_distance)
	var far_distance := Enemy.flat_distance(far.global_position, _player.global_position)
	check(far_distance >= 7.0 and far_distance <= 8.6, "came to about 8 m: %.2f" % far_distance)
	check_eq(near.move_state, Thrower.Move.STAND, "and stands")
	check_eq(far.move_state, Thrower.Move.STAND, "both")
	_end()
	return true


func test_a_bottle_every_three_seconds_at_where_the_player_stood() -> bool:
	_begin()
	var thrower := _thrower(Vector3(0.0, 0.0, -2.0))
	var stood := Vector3(0.0, 0.0, 6.0)
	await physics_frames(2)
	check_near(thrower.throw_in(), 3.0, "the first bottle 3 s after the spawn mark", 0.05)
	await seconds(2.9)
	check(_bottles().is_empty(), "none before 3 s")
	await seconds(0.2)
	var bottles := _bottles()
	check_eq(bottles.size(), 1, "§7 a bottle at 3 s")
	if bottles.size() != 1:
		_end()
		return true
	var bottle := bottles[0] as FireBottle
	check_near(Enemy.flat_distance(bottle.landing, stood), 0.0, "aimed at where the player stood", 0.05)
	check_near(bottle.radius, 1.5, "a circle of 1.5 m")
	var mark := bottle.get_node(^"Mark") as Telegraph
	check(mark.visible, "§7 the circle shows on the floor at once")
	# The player steps aside: the bottle does not follow.
	_hold_player(stood + Vector3(4.0, 0.0, 0.0))
	await seconds(1.1)
	check_eq(_bottles().size(), 0, "it landed after 1.0 s")
	check_eq(_puddles().size(), 1, "and left a puddle")
	if not _puddles().is_empty():
		check_near(Enemy.flat_distance((_puddles()[0] as FirePuddle).centre, stood), 0.0, "where it was aimed", 0.05)
	check(_player_hits.is_empty(), "the player who stepped aside is untouched")
	await seconds(2.0)
	check_eq(_bottles().size(), 1, "the next bottle 3 s after the first")
	_end()
	return true


func test_the_bottle_and_the_puddle_on_the_player() -> bool:
	_begin()
	var thrower := _thrower(Vector3(0.0, 0.0, -2.0), false)
	await physics_frames(2)
	thrower.target = _player
	var bottle := thrower.throw_bottle()
	thrower.target = null
	check(bottle != null, "control: a bottle")
	await seconds(0.9)
	check(_player_hits.is_empty(), "nothing before it lands")
	await seconds(0.2)
	check_eq(_player_hits.size(), 1, "§7 it lands on the player")
	if _player_hits.size() == 1:
		check_near(_player_hits[0].amount, 10.0, "for 10")
		check(not _player_hits[0].lasting, "a blow like any other")
	var hp := _player.health.hp
	check(_player.is_hurt_invulnerable(), "control: the bottle's blow gave i-frames")
	_player_hits.clear()
	_stops.clear()
	_shakes.clear()
	# Ticks at 0.5, 1.0, 1.5, 2.0 s of the puddle; the first comes while the
	# i-frames of the bottle (0.6 s) still last: they do not stop it.
	await seconds(2.1)
	check_eq(_player_hits.size(), 4, "§7 four ticks in 2 s")
	for hit in _player_hits:
		check_near(hit.amount, 4.0, "of 4")
		check(hit.lasting and hit.tag == FirePuddle.FIRE_TAG, "ticks of fire")
	check_near(_player.health.hp, hp - 16.0, "16 in all")
	check(not _player.is_hurt_invulnerable(), "§7 a tick starts no i-frames")
	check(_stops.is_empty() and _shakes.is_empty(), "the puddle asks for no hit-stop or shake (no feel director here)")
	check(_puddles().is_empty(), "the puddle is out after 2 s")
	_end()
	return true


func test_the_fire_goes_past_the_casing_and_the_dash() -> bool:
	_begin()
	_player.set_casing(2)
	var puddle := FirePuddle.new().setup(null, _player.global_position, _circle(_player.global_position, 1.5), 1.5, null)
	add_node(puddle)
	await physics_frames(1)
	var hp := _player.health.hp
	puddle.burn()
	check_near(_player.health.hp, hp - 4.0, "the casing does not stop a tick")
	check_eq(_player.get_casing(), 2, "§7 and it is not spent")
	_player.health.invulnerable = true
	puddle.burn()
	check_near(_player.health.hp, hp - 8.0, "§7 invulnerable or not, it burns")
	_player.health.invulnerable = false
	Tuning.add_modifier(&"test", &"player/damage_taken_scale", Tuning.Op.MUL, 0.5)
	puddle.burn()
	check_near(_player.health.hp, hp - 10.0, "what the player takes is divided by the psychosis bonus: 2")
	_end()
	return true


func test_no_hit_stop_or_shake_for_a_tick() -> bool:
	_begin()
	var feel: Node = FEEL_SCRIPT.new()
	add_node(feel)
	await physics_frames(1)
	var tick := HitInfo.make(4.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, FirePuddle.FIRE_TAG)
	tick.lasting = true
	Events.player_hit.emit(tick)
	check(_shakes.is_empty(), "§7 no shake for a tick of fire")
	check_near(feel.call(&"hit_stop_left"), 0.0, "no hit-stop")
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA))
	check(not _shakes.is_empty(), "control: a blow shakes")
	_end()
	return true


func test_the_fire_burns_enemies_too() -> bool:
	_begin()
	var centre := Vector3(5.0, 0.0, 0.0)
	var inside := _creep(centre + Vector3(0.8, 0.0, 0.0))
	var outside := _creep(centre + Vector3(2.5, 0.0, 0.0))
	var thrower := _thrower(Vector3(-6.0, 0.0, -2.0), false)
	await physics_frames(2)
	_hold_player(Vector3(-10.0, 0.0, 8.0))
	thrower.target = inside
	thrower.throw_bottle()
	thrower.target = null
	await seconds(1.05)
	check_near(inside.health.hp, 30.0 - 10.0, "§7 the bottle hits an enemy for 10")
	check_near(outside.health.hp, 30.0, "one outside the circle is untouched")
	await seconds(2.0)
	check_near(inside.health.hp, 30.0 - 10.0 - 16.0, "and the puddle burns it, 4 times 4")
	# With friendly fire off the fire spares the enemies.
	Tuning.add_modifier(&"test", &"enemy/friendly_fire", Tuning.Op.SET, 0.0)
	var spared := _creep(Vector3(-5.0, 0.0, 4.0))
	await physics_frames(2)
	var puddle := FirePuddle.new().setup(thrower, spared.global_position, _circle(spared.global_position, 1.5), 1.5, null)
	add_node(puddle)
	puddle.burn()
	check_near(spared.health.hp, 30.0, "enemy/friendly_fire 0: the fire spares enemies")
	_end()
	return true


func test_the_bottle_lands_after_its_thrower_is_gone() -> bool:
	_begin()
	var thrower := _thrower(Vector3(0.0, 0.0, -2.0), false)
	await physics_frames(2)
	thrower.target = _player
	thrower.throw_bottle()
	thrower.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await seconds(1.1)
	check(not is_instance_valid(thrower), "control: the thrower is gone")
	check_eq(_player_hits.size(), 1, "§7 its bottle still lands")
	if _player_hits.size() == 1:
		check_eq(RunLog.attack_of(_player_hits[0]), "thrower_bottle", "Q-7: the run log files it as the thrower's bottle")
	check_eq(_puddles().size(), 1, "and burns")
	_end()
	return true


func test_thrown_it_drops_its_crate_where_it_lands() -> bool:
	_begin()
	var thrower := _thrower(Vector3(-3.0, 0.0, 0.0), false)
	await physics_frames(2)
	thrower.throw_along(Vector3.RIGHT)
	await seconds(0.45)
	var puddles := _puddles()
	check_eq(puddles.size(), 1, "§7 a puddle where it landed")
	if puddles.size() == 1:
		check_near(Enemy.flat_distance((puddles[0] as FirePuddle).centre, thrower.global_position), 0.0, "under it", 0.1)
	check_near(thrower.health.hp, 40.0 - THROW_DAMAGE, "its landing: 25")
	await seconds(1.0)
	check_near(thrower.health.hp, 40.0 - THROW_DAMAGE, "§7 Q-6: lying in its own fire, it does not burn")
	_end()
	return true


func test_another_throwers_fire_burns_it() -> bool:
	_begin()
	var burning := _thrower(Vector3(4.0, 0.0, 0.0), false)
	var other := _thrower(Vector3(-6.0, 0.0, -4.0), false)
	await physics_frames(2)
	var puddle := FirePuddle.new().setup(other, burning.global_position, _circle(burning.global_position, 1.5), 1.5, null)
	add_node(puddle)
	puddle.burn()
	check_near(burning.health.hp, 40.0 - 4.0, "the fire of another thrower burns it")
	var own := FirePuddle.new().setup(burning, burning.global_position, _circle(burning.global_position, 1.5), 1.5, null)
	add_node(own)
	own.burn()
	check_near(burning.health.hp, 40.0 - 4.0, "its own does not")
	_end()
	return true


func test_the_fire_goes_out_with_the_room() -> bool:
	_begin()
	var thrower := _thrower(Vector3(0.0, 0.0, -2.0), false)
	await physics_frames(2)
	thrower.target = _player
	thrower.throw_bottle()
	thrower.target = null
	await seconds(1.1)
	check_eq(_puddles().size(), 1, "control: a puddle")
	thrower.queue_free()
	var layout := RoomLayout.new()
	layout.size = Vector2(16.0, 12.0)
	_arena.build(layout)
	await physics_frames(3)
	check(_puddles().is_empty(), "a new room: the fire of the old one is out")
	_end()
	return true


static func _circle(centre: Vector3, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 48:
		var angle := TAU * float(i) / 48.0
		out.append(Vector3(centre.x + cos(angle) * radius, 0.0, centre.z + sin(angle) * radius))
	return out
