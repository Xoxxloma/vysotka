## Rules §8ял.1 (the author after task 30: «я встал за станок, и оба просто
## стояли, ждали, пока я выйду; они должны быть агрессивнее»): an enemy whose
## attack needs a clear line to the hero - the welder, the inspector, tier 1's
## shooter - without one longer than ai/no_sight_sec 1 s goes to the nearest
## point it sees him from within its band, else round the cover at him; it
## never stands blind behind a cover. The hero behind a machine (a block of
## the room's, the nav knows it): within 3 s the enemy sees him or has come
## nearer, and blind it never stands longer than 1 s and a tick.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const ROLES: Dictionary[StringName, String] = {
	&"welder": "res://enemies/welder.tscn",
	&"inspector": "res://enemies/inspector.tscn",
	&"shooter": "res://enemies/shooter.tscn",
}
## Where each comes from: straight across the machine, in its band.
const ACROSS: Dictionary[StringName, float] = {&"welder": 5.5, &"inspector": 5.5, &"shooter": 9.0}
const SOURCE := &"test_sight31"
const TICK := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A room 30 x 30 with a machine (`machine`: its rect) - the hero right behind
## it, on its north side.
func _begin(machine: Rect2) -> void:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 5000.0)
	var layout := RoomLayout.new()
	layout.id = &"sight_room"
	layout.size = Vector2(30.0, 30.0)
	layout.obstacles = [machine] as Array[Rect2]
	layout.player_spawn = Vector2.ZERO
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3.ZERO
	add_node(_player)
	# §8яз: a creep far off is its company - the room's last keeps no distance.
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(-13.0, 0.0, -13.0)
	add_node(creep)


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := (load(ROLES[role]) as PackedScene).instantiate() as Enemy
	enemy.setup(_player, _arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


## Its own line to the hero: the gun's (held at him) for the shooter and the
## welder, the body's for the inspector.
func _sees(enemy: Enemy) -> bool:
	var gun := enemy as Shooter
	if gun != null:
		return gun.line_is_clear(gun.muzzle_towards_target(), _player.global_position)
	return enemy.has_clear_line(_player.global_position)


func _route_length(enemy: Enemy) -> float:
	var here := Enemy.flat(enemy.global_position)
	var length := 0.0
	for point in _arena.nav.find_path(here, Enemy.flat(_player.global_position)):
		length += here.distance_to(Enemy.flat(point))
		here = Enemy.flat(point)
	return length


func test_the_knob() -> bool:
	# A knob is registered by its first read (the steering's AttackTokens.tune): read here, so the test
	# does not lean on the test before it.
	AttackTokens.tune(&"ai/no_sight_sec")
	check(Tuning.has_key(&"ai/no_sight_sec"), "`ai/no_sight_sec` registered")
	check_near(AttackTokens.TUNING[&"ai/no_sight_sec"], 1.0, "§8ял.1 1 s")
	return true


## Each across a machine 6 m long, 1.2 m deep, the hero 0.4 m behind it.
func test_behind_a_machine_none_waits() -> bool:
	for role: StringName in ROLES:
		await _behind(role, Rect2(-3.0, 0.4, 6.0, 1.2))
	return true


## A long one (14 m): no point of the band sees past its ends from straight
## across - round it at him.
func test_behind_a_long_machine_round_it() -> bool:
	for role: StringName in ROLES:
		await _behind(role, Rect2(-7.0, 0.4, 14.0, 1.2))
	return true


func _behind(role: StringName, machine: Rect2) -> void:
	_begin(machine)
	var enemy := _enemy(role, Vector3(0.0, 0.0, machine.end.y + ACROSS[role] - 0.4))
	await physics_frames(2)
	check(not _sees(enemy), "%s: control - the machine between them" % role)
	var route := _route_length(enemy)
	var saw_at := -1.0
	var blind_still := 0.0
	var most_still := 0.0
	var clock := 0.0
	var was := Enemy.flat(enemy.global_position)
	while clock < 3.0:
		await physics_frames(1)
		clock += TICK
		var here := Enemy.flat(enemy.global_position)
		var sees := _sees(enemy)
		if sees and saw_at < 0.0:
			saw_at = clock
		if not sees and here.distance_to(was) < 0.1 * TICK:
			blind_still += TICK
			most_still = maxf(most_still, blind_still)
		else:
			blind_still = 0.0
		was = here
	var nearer := route - _route_length(enemy)
	check(saw_at >= 0.0 or nearer > 1.0, "§8ял.1 %s: within 3 s it sees him (at %.2f s) or comes nearer (%.2f m of its way)" % [role, saw_at, nearer])
	check(most_still <= 1.0 + 2.0 * TICK, "§8ял.1 %s: blind it never stands longer than 1 s: %.2f s" % [role, most_still])
	_clear()
	await physics_frames(2)


## This role's room gone before the next one's.
func _clear() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
