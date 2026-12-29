extends TestCase
## «Керогаз» (rules §3а, §8яб.4): its pool burns who stands in it every `module/arson/tick_sec` from the moment it
## lands, each tick the shot's tick damage times the shot's scale (a level's, an overclock's) once - the tick it is
## laid with no harder than the ones after; in several pools at once a body burns from one. The canister itself hits
## the one nearest its landing (§8яяг). The real player at the origin, his effects, training dummies, on the game's
## defaults.

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
## An overclocked shot's scale (§8яу.3: overclock/damage ×1.5; a level 3 shot's too).
const SCALE := 1.5
## Longer than the canister's flight and two of the pool's ticks.
const WAIT_SEC := 3.0
## The canister in the air, landed, and a frame or two.
const LANDED := 0.55

var _player: Player
var _effects: ModuleEffects
## The chamber's blows on the dummy watched, in order: the canister's, then the fire's.
var _burns: Array[float] = []
var _watched: Node = null


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var controller := DrumController.new()
	add_node(controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(controller, _player)
	Events.enemy_hit.connect(_on_enemy_hit)


func _finish() -> void:
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if enemy == _watched and hit.tag == &"arson":
		_burns.append(hit.amount)


## A dummy of many hit points where the canister will land, watched; the first `count` blows on it once they came.
func _blows_at_landing(scale: float, count: int) -> Array[float]:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = _effects.throw_point()
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_watched = dummy
	_burns = []
	await physics_frames(2)
	_effects.next_scale = scale
	_effects.cast(&"arson")
	var frames_left := int(WAIT_SEC * Engine.physics_ticks_per_second)
	while _burns.size() < count and frames_left > 0:
		await physics_frames(1)
		frames_left -= 1
	var out: Array[float] = []
	out.assign(_burns.slice(0, count))
	# Its fire out and the dummy gone: nothing of this cast burns on into the next.
	_effects.reset_history()
	_watched = null
	dummy.queue_free()
	await physics_frames(2)
	return out


func test_the_pool_s_first_tick_takes_the_shot_s_scale_once_as_the_ticks_after() -> bool:
	_stage()
	var plain := await _blows_at_landing(1.0, 2)
	check_eq(plain.size(), 2, "control: a plain canister hits the dummy where it lands, its pool burns it")
	var scaled := await _blows_at_landing(SCALE, 3)
	check_eq(scaled.size(), 3, "control: a scaled one hits it, its pool burns it twice")
	if plain.size() == 2 and scaled.size() == 3:
		check(plain[1] > 0.0, "control: a burn takes health: %.3f" % plain[1])
		check_near(scaled[1], scaled[2], "§3а the tick the pool is laid with is no harder than the next: %.3f vs %.3f" % [scaled[1], scaled[2]], 0.001)
		check_near(scaled[1], plain[1] * SCALE, "§3а its tick ×1.5 once (×1.5 of a plain one's %.3f), not ×2.25: %.3f" % [plain[1], scaled[1]], 0.001)
		check_near(scaled[0], plain[0] * SCALE, "§8яяг the canister's own hit ×1.5 once too: %.3f of %.3f" % [scaled[0], plain[0]], 0.001)
	_finish()
	return true


## What the fire alone (no canister's own hit) took off a dummy in `sec` seconds after `count` canisters landed on it, thrown `apart` frames apart,
## and after it was put out of the pools `out_sec` seconds more.
func _burnt(count: int, apart: int, sec: float, out_sec: float) -> Array[float]:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = _effects.throw_point()
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_watched = dummy
	_burns = []
	await physics_frames(2)
	for index in count:
		_effects.cast(&"arson")
		await physics_frames(apart)
	while _burns.is_empty():
		await physics_frames(1)
	_burns = []
	await seconds(sec)
	var hit := Tuning.f(&"module/arson/hit", 0.0)
	_burns = _burns.filter(func(one: float) -> bool: return not is_equal_approx(one, hit))
	var inside: float = _burns.reduce(func(total: float, one: float) -> float: return total + one, 0.0)
	_burns = []
	dummy.global_position += Vector3(6.0, 0.0, 0.0)
	await seconds(out_sec)
	var after: float = _burns.reduce(func(total: float, one: float) -> float: return total + one, 0.0)
	_effects.reset_history()
	_watched = null
	dummy.queue_free()
	await physics_frames(2)
	return [inside, after]


func test_a_body_in_three_pools_burns_from_one() -> bool:
	_stage()
	var one := await _burnt(1, 1, 2.0, 3.5)
	check(one[0] > 0.0 and one[1] > 0.0, "control: one pool burns it, and it burns on out of it: %s" % [one])
	var three := await _burnt(3, 7, 2.0, 3.5)
	var tick := Tuning.f(&"module/arson/tick_damage", 0.0)
	check_near(three[0], one[0], "§8яб.4 three pools take what one does", tick + 0.001)
	check_near(three[1], one[1], "§3а and out of them it burns on once", tick + 0.001)
	_finish()
	return true


func test_of_two_pools_the_stronger_burns() -> bool:
	_stage()
	_effects.next_scale = 1.0
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = _effects.throw_point()
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_watched = dummy
	await physics_frames(2)
	_effects.cast(&"arson")
	await seconds(1.0)
	var plain := _burns[-1]
	_effects.next_scale = SCALE
	_effects.cast(&"arson")
	await seconds(1.0)
	check_near(_burns[-1], plain * SCALE, "§8яб.4 in a plain pool and a stronger one it burns from the stronger", 0.001)
	_finish()
	return true


## Three in the pool, one past its rim: the canister hits the nearest to its landing alone, the fire burns the three.
func test_the_canister_hits_the_nearest_in_its_pool() -> bool:
	_stage()
	var landing := _effects.throw_point()
	var nearest := _dummy_at(landing + Vector3(0.5, 0.0, 0.0))
	var second := _dummy_at(landing + Vector3(-1.2, 0.0, 0.0))
	var third := _dummy_at(landing + Vector3(0.0, 0.0, 1.4))
	var past := _dummy_at(landing + Vector3(0.0, 0.0, -2.6))
	await physics_frames(2)
	_effects.cast(&"arson")
	await seconds(LANDED)
	var tick := Tuning.f(&"module/arson/tick_damage", 0.0)
	check_near(_lost(nearest), 25.0 + tick, "§8яяг the nearest: 25 of the canister and the fire's tick")
	check_near(_lost(second), tick, "the second the fire's tick alone")
	check_near(_lost(third), tick, "and the third")
	check_near(_lost(past), 0.0, "past the rim nothing")
	_finish()
	return true


## Nobody in the pool as it lands: nobody hit, one who walks in later burns alone.
func test_a_canister_on_a_bare_floor_hits_nobody() -> bool:
	_stage()
	var landing := _effects.throw_point()
	var past := _dummy_at(landing + Vector3(2.4, 0.0, 0.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	await seconds(LANDED)
	check_near(_lost(past), 0.0, "§8яяг past the rim as it lands: nothing")
	past.global_position = landing
	await seconds(0.3)
	var lost := _lost(past)
	check(lost > 0.0 and lost < 25.0, "in the pool later it burns, with no hit of the canister: %.0f" % lost)
	_finish()
	return true


func _dummy_at(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	return dummy


static func _lost(dummy: Dummy) -> float:
	return dummy.health.max_hp - dummy.health.hp
