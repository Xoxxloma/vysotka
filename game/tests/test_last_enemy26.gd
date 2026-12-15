## Rules §8яз (the author's plan 26, A3: the night bot's seed 50 - the inspector
## kept 8-10 m from the hero 60 s): the last live enemy of a room keeps no
## distance - the healer's rule of §7 for every ranged role (the healer, the
## inspector, the shooter, the welder, the fixer). Each one alone, the hero well
## inside its band: it stands where it is facing him and attacks as ever (the
## healer's beam on a wounded support, the stamp, the shot, the beam, the zone).
## Support is no company (a healer and an inspector both stand); any other live
## enemy is (control: with a creep in the room it backs away). Task 42 (the
## author's run 253900): the last healer comes up to the hero instead - it never
## attacks, and four of them stood by their way in, the wave unending.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_last_enemy26"
## Where each stands from the hero (well inside the band it would keep, inside
## the flee range of the shooters) and how long its first attack takes at most.
const ROLES := {
	&"support": ["res://enemies/support.tscn", 3.0, 3.0],
	&"inspector": ["res://enemies/inspector.tscn", 3.0, 5.0],
	&"shooter": ["res://enemies/shooter.tscn", 3.0, 5.0],
	&"welder": ["res://enemies/welder.tscn", 2.0, 5.0],
	&"fixer": ["res://enemies/fixer.tscn", 3.0, 5.0],
}
## It stands: no further than this from where it began.
const STOOD := 0.3

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	var layout := RoomLayout.new()
	layout.id = &"last_enemy_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2.ZERO
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3.ZERO
	add_node(_player)


func _enemy(path: String, at: Vector3, target: Node3D) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(target, _arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


## True once `enemy` has attacked: its stamp, beam, shot (its aim or its bottle's
## windup), zone; the healer its beam.
static func _attacked(enemy: Enemy) -> bool:
	if enemy is Inspector:
		return (enemy as Inspector).stamps > 0
	if enemy is Welder:
		return (enemy as Welder).beams > 0
	if enemy is Shooter:
		var state := (enemy as Shooter).state
		return state == Shooter.State.AIM or state == Shooter.State.BURST or state == Shooter.State.WINDUP
	if enemy is Fixer:
		return (enemy as Fixer).zones_set > 0
	if enemy is Support:
		# §8як.18: its aura holds somebody (the healer's «attack»).
		return (enemy as Support).aura_count() > 0
	return false


func test_the_last_of_each_ranged_role_stands_and_attacks() -> bool:
	for role: StringName in ROLES:
		_begin()
		var path: String = ROLES[role][0]
		var start := Vector3(0.0, 0.0, -float(ROLES[role][1]))
		var enemy := _enemy(path, start, _player)
		var wounded: Enemy = null
		if role == &"support":
			# The healer heals: a wounded inspector by it - a support, no company.
			wounded = _enemy("res://enemies/inspector.tscn", Vector3(1.5, 0.0, -5.0), null)
		await physics_frames(3)
		if wounded != null:
			wounded.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_AREA))
		check(enemy.is_last_in_room(), "§8яз control: the %s is the room's last (support no company)" % role)
		var attacked := false
		var most := 0.0
		var waited := 0.0
		var limit: float = ROLES[role][2]
		while waited < limit:
			await physics_frames(1)
			waited += 1.0 / 60.0
			most = maxf(most, Enemy.flat(enemy.global_position).distance_to(Enemy.flat(start)))
			attacked = attacked or _attacked(enemy)
		if role == &"support":
			# §8яз (task 42): the last healer comes up to the hero (as an enraged one).
			var near := Enemy.flat(enemy.global_position).distance_to(Enemy.flat(_player.global_position))
			check(near <= Support.CLOSE_UP + 0.2, "§8яз (task 42) the last healer comes up to the hero: %.2f m" % near)
		else:
			check(most <= STOOD, "§8яз the last %s stands: it went %.2f m from where it began (at most %.1f)" % [role, most, STOOD])
		check(enemy.facing.dot(enemy.direction_to_target()) > 0.9, "§8яз the last %s faces the hero" % role)
		check(attacked, "§8яз the last %s attacks as ever within %.0f s" % [role, limit])
		_arena.queue_free()
		_player.queue_free()
		enemy.queue_free()
		if wounded != null:
			wounded.queue_free()
		await physics_frames(2)
	return true


func test_with_a_creep_in_the_room_each_keeps_its_distance() -> bool:
	for role: StringName in ROLES:
		_begin()
		var path: String = ROLES[role][0]
		var start := Vector3(0.0, 0.0, -float(ROLES[role][1]))
		var enemy := _enemy(path, start, _player)
		# §8ял.3: on its side of the hero - the inspector's spot behind it (its
		# shield) is no way past him (inside 2.2 m it would swing its stamp).
		var creep := _enemy("res://enemies/creep.tscn", Vector3(8.0, 0.0, -10.0), null)
		await physics_frames(3)
		check(not enemy.is_last_in_room(), "§8яз control: a creep is company for the %s" % role)
		await seconds(1.5)
		var away := Enemy.flat(enemy.global_position).distance_to(Enemy.flat(_player.global_position))
		check(away > float(ROLES[role][1]) + 1.0, "§8яз control: with company the %s backs away (%.2f m from the hero)" % [role, away])
		# The creep dies: it is the last now and stands where it is.
		creep.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(3)
		var at := Enemy.flat(enemy.global_position)
		await seconds(1.0)
		if role == &"support":
			# §8яз (task 42): the creep dead, the healer comes up to the hero.
			await seconds(1.5)
			var near := Enemy.flat(enemy.global_position).distance_to(Enemy.flat(_player.global_position))
			check(near <= Support.CLOSE_UP + 0.2, "§8яз (task 42) the creep dead, the healer comes up to the hero: %.2f m" % near)
		else:
			check(Enemy.flat(enemy.global_position).distance_to(at) <= STOOD, "§8яз the creep dead, the %s stands (%.2f m)" % [role, Enemy.flat(enemy.global_position).distance_to(at)])
		_arena.queue_free()
		_player.queue_free()
		enemy.queue_free()
		if is_instance_valid(creep):
			creep.queue_free()
		await physics_frames(2)
	return true


func test_two_supports_are_no_company_for_each_other() -> bool:
	_begin()
	var healer := _enemy("res://enemies/support.tscn", Vector3(0.0, 0.0, -3.0), _player)
	var inspector := _enemy("res://enemies/inspector.tscn", Vector3(3.0, 0.0, -3.0), _player)
	await physics_frames(3)
	check(healer.is_last_in_room() and inspector.is_last_in_room(), "§8яз a healer and an inspector: each the last (no company)")
	check(not (healer as Support).has_company() and not (inspector as Support).has_company(), "has_company says so too")
	# A phantom (the psychosis's, Phantom.META) is no company either.
	var phantom := _enemy("res://enemies/creep.tscn", Vector3(-6.0, 0.0, 6.0), null)
	phantom.set_meta(Phantom.META, true)
	await physics_frames(3)
	check(Phantom.is_phantom(phantom), "control: the creep is a phantom")
	check(healer.is_last_in_room(), "§8яз a phantom is no company")
	return true
