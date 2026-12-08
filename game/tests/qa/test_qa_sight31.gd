## Acceptance, rules 8yal.1 (task 31, the author on build task-30: «я встал за станок, и оба просто стояли,
## ждали, пока я выйду; они должны быть агрессивнее»): an enemy that needs a straight line to the hero to
## attack (the welder, the inspector, tier 1's shooter), without it longer than ai/no_sight_sec 1 s, goes
## to the nearest point the hero is seen from within its band of distance; with no such point, round the
## cover toward him. Standing and waiting behind cover - never. The plan (31.3): «герой за станком - враг
## за 3 с получает видимость или подходит».
## In the game (main.tscn), a room laid by hand: a machine 4 x 1.2 m, 2.2 m high, across the middle; the
## hero standing still right behind it (no key held); the enemy hunting him straight across it, in its
## band - the welder 5.5 m off (his beam 7 m), the inspector 5.5 m (8yal.3: 5-6 m), the shooter 9 m
## (7-11 m) - no line between them. The line is read as the enemies' own (a ray at eye height 1 m
## against the world's bodies). Each:
##   - within 3 s of it on its feet: the hero seen, or it 1 m nearer him than it stood;
##   - never longer than 1 s (and a reaction's 0.4 s) blind and standing (within 0.2 m) once on its feet.
## Switched on by game-developer's knob (its marker); its default 1 s checked.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"ai/no_sight_sec\":"
const KNOB := &"ai/no_sight_sec"
const NO_SIGHT := 1.0
const REACTION := 0.4
const WITHIN := 3.0
const NEARER := 1.0
const STILL := 0.2
const EYE := 1.0
## The machine across the room's middle; the hero behind it on its south.
const MACHINE := Rect2(-2.0, -0.6, 4.0, 1.2)
const HERO := Vector3(0.0, 0.0, 1.2)
const KNOBS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
}
## [role, its scene, its distance from the hero across the machine].
const CASES: Array = [
	[&"welder", "res://enemies/welder.tscn", 5.5],
	[&"inspector", "res://enemies/inspector.tscn", 5.5],
	[&"shooter", "res://enemies/shooter.tscn", 9.0],
]


func test_no_enemy_waits_behind_a_machine() -> bool:
	if not awaits_text(MARK, "rules 8ял.1: ai/no_sight_sec"):
		return true
	await start_main(31101, KNOBS)
	no_hit_stop()
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(5)
	for case: Array in CASES:
		await _case(StringName(case[0]), String(case[1]), float(case[2]))
	# Its default as the game has it, the enemies having read it by now.
	check_near(game_knob(KNOB), NO_SIGHT, "§8ял.1 ai/no_sight_sec's default 1 s", 0.001)
	await finish()
	return true


func _case(role: StringName, path: String, distance: float) -> void:
	await _lay()
	var start := arena.to_global(HERO + Vector3(0.0, 0.0, -distance))
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(player, arena.nav)
	enemy.position = start
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	await physics_frames(2)
	check(not _sees(enemy), "control: %s %.1f m off across the machine does not see the hero" % [role, distance])
	# On its feet (a spawn's rise, if any) - its clock from then.
	var until := clock.now + 3.0
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	var from := clock.now
	var first := flat_distance(enemy.global_position, player.global_position)
	var seen_at := -1.0
	var nearest := first
	var still_from := clock.now
	var still_at := enemy.global_position
	var longest := 0.0
	while clock.now < from + WITHIN + 1.5 and is_instance_valid(enemy):
		await physics_frames(1)
		var sees := _sees(enemy)
		if sees and seen_at < 0.0:
			seen_at = clock.now - from
		if clock.now - from <= WITHIN:
			nearest = minf(nearest, flat_distance(enemy.global_position, player.global_position))
		# Blind and standing: how long it stayed within 0.2 m of where it stood, not seeing him.
		if sees or flat_distance(enemy.global_position, still_at) > STILL:
			longest = maxf(longest, clock.now - still_from)
			still_from = clock.now
			still_at = enemy.global_position
	longest = maxf(longest, clock.now - still_from) if not _sees(enemy) else longest
	print("NOTE §8ял.1 %s: seen at %s, %.1f -> %.1f m within 3 s, the longest blind stand %.2f s" % [role, "%.2f s" % seen_at if seen_at >= 0.0 else "never", first, nearest, longest])
	var got_there := (seen_at >= 0.0 and seen_at <= WITHIN) or first - nearest >= NEARER
	check(got_there, "§8ял.1 %s behind the machine: within 3 s it sees the hero or comes 1 m nearer: seen at %s, %.1f -> %.1f m" % [role, "%.2f s" % seen_at if seen_at >= 0.0 else "never", first, nearest])
	check(longest <= NO_SIGHT + REACTION, "§8ял.1 %s never waits blind: standing without the line at most 1 s (+0.4): %.2f s" % [role, longest])
	if is_instance_valid(enemy):
		kill(enemy)
	await physics_frames(5)


## The enemy's line to the hero as the enemies read it: a ray at eye height against the world.
func _sees(enemy: Enemy) -> bool:
	var a := Vector3(enemy.global_position.x, EYE, enemy.global_position.z)
	var b := Vector3(player.global_position.x, EYE, player.global_position.z)
	var query := PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## The room: 28 x 20 m, the machine across its middle (a bearing block, 2.2 m high); the hero behind it.
func _lay() -> void:
	var layout := RoomLayout.new()
	layout.id = &"qa_no_sight"
	layout.size = Vector2(28.0, 20.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	var rects: Array[Rect2] = [MACHINE]
	var kinds: Array[StringName] = [&""]
	var breaks: Array[StringName] = [RoomLayout.BREAK_BEARING]
	layout.obstacles = rects
	layout.obstacle_kinds = kinds
	layout.obstacle_breaks = breaks
	place_player(arena.to_global(HERO))
	await physics_frames(1)
	arena.build(layout)
	await physics_frames(3)
	place_player(arena.to_global(HERO))
	aim(Vector3.FORWARD)
	await physics_frames(3)
