## Extension probe «what makes the strong strike harder» (docs/engineering.md §14 П4): a thing of the run gives the
## strike a share more of its damage by Strike.give/take, with no file of the game edited - asked as each blow comes out,
## the shares of two together, none of it in «Молот»'s ring.
extends TestCase

const SOURCE := &"probe_strike_source"
const OTHER := &"probe_strike_other"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

var _strike: Strike
## The amounts of the strike's blows and of its ring's, as they landed.
var _blows: Array[float] = []
var _rings: Array[float] = []
## Where each stands as a strike begins: the last one threw them.
var _spots: Dictionary[Dummy, Vector3] = {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_spots.clear()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	super()


func _on_enemy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	if hit.tag == HitInfo.TAG_STRIKE:
		_blows.append(hit.amount)
	elif hit.part_of == HitInfo.TAG_STRIKE:
		_rings.append(hit.amount)


func _stage() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	_strike = player.get_node(^"WeaponMount/Strike") as Strike
	_dummy(Vector3(0.0, 0.0, -1.5))
	_dummy(Vector3(0.0, 0.0, 2.0))
	Events.enemy_hit.connect(_on_enemy_hit)
	await physics_frames(2)


func _dummy(at: Vector3) -> void:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_spots[dummy] = at


## One strike to the end of its pause: the damage of its blow.
func _blow() -> float:
	for dummy in _spots:
		dummy.velocity = Vector3.ZERO
		dummy.global_position = _spots[dummy]
	await physics_frames(2)
	_blows.clear()
	_rings.clear()
	check(_strike.try_strike(), "control: the strike starts")
	await seconds(Strike.every() + 0.1)
	check_eq(_blows.size(), 1, "control: the arc takes the one ahead")
	return _blows[0] if not _blows.is_empty() else 0.0


func test_a_source_of_its_damage() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"strike/hammer", Tuning.Op.SET, 0.5)
	var plain := await _blow()
	check_eq(_rings.size(), 1, "control: «Молот»'s ring takes the one behind")
	var ring := _rings[0] if not _rings.is_empty() else 0.0
	var now: Array[float] = [0.5]
	_strike.give(SOURCE, func() -> float: return now[0])
	check_near(await _blow(), plain * 1.5, "its share more", 0.01)
	check_near(_rings[0] if not _rings.is_empty() else 0.0, ring, "the ring's blow as it was", 0.01)
	now[0] = 0.1
	check_near(await _blow(), plain * 1.1, "asked anew at each blow", 0.01)
	_strike.give(OTHER, func() -> float: return 0.2)
	check_near(await _blow(), plain * 1.3, "two sources add up", 0.01)
	now[0] = -1.0
	check_near(await _blow(), plain * 1.2, "a source never takes from it", 0.01)
	_strike.take(SOURCE)
	_strike.take(OTHER)
	check_near(await _blow(), plain, "taken out: the strike's own blow", 0.01)
	return true
