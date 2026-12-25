## Rules §8т.7: the room is cleared - its doors open - only when no enemy of it lives, the fused as any. Every role a
## tier's force brings holds it alone, to the last; the clear comes after its death.
extends TestCase

const SOURCE := &"test_room_holds"
const PLAYER_SCENE := preload("res://player/player.tscn")
## How long each role stands alone in its room, and how long its room may take to clear after it.
const STANDS_SEC := 1.0
const CLEARS_SEC := 3.0

var _arena: Arena
var _player: Player
var _waves: WaveDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _room() -> void:
	# No mark and no pause: the time is the enemy's own.
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.teleport(_arena.get_player_spawn())
	_player.health.invulnerable = true
	_waves = WaveDirector.new()
	add_node(_waves)


## The room's enemies alive now, by their roles.
func _living() -> PackedStringArray:
	var out := PackedStringArray()
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Actor
		if enemy != null and enemy.health != null and not enemy.health.is_dead() and not enemy.is_queued_for_deletion():
			out.append(enemy.role)
	return out


func _kill_the_counted() -> void:
	for body in _waves.get_enemies():
		var enemy := body as Actor
		if enemy != null and enemy.health != null:
			enemy.health.invulnerable = false
			enemy.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))


func test_no_room_clears_with_an_enemy_alive() -> bool:
	_room()
	for tier in range(1, Tiers.MOST + 1):
		for role in Roles.of_tier(tier, true):
			var left_at_clear: Array[PackedStringArray] = []
			var on_clear := func() -> void: left_at_clear.append(_living())
			_waves.cleared.connect(on_clear)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			_waves.start([WaveDef.new().add(Roles.packed_scene_of(role), 1)] as Array[WaveDef], _arena, _player, rng)
			await seconds(STANDS_SEC)
			var stood := _living().has(role)
			# A kamikaze may have blown itself up by now: its own death clears the room.
			check(stood == left_at_clear.is_empty(), "§8т.7 tier %d %s alone: alive %s, the room cleared %s" % [tier, role, stood, not left_at_clear.is_empty()])
			for i in int(CLEARS_SEC / 0.1):
				if not left_at_clear.is_empty():
					break
				_kill_the_counted()
				await seconds(0.1)
			check_eq(left_at_clear.size(), 1, "§8т.7 tier %d %s down: the room clears, once" % [tier, role])
			if not left_at_clear.is_empty():
				check(left_at_clear[0].is_empty(), "§8т.7 tier %d %s: no one alive as the room clears - %s" % [tier, role, ", ".join(left_at_clear[0])])
			_waves.cleared.disconnect(on_clear)
			_waves.stop()
			await physics_frames(2)
	return true
