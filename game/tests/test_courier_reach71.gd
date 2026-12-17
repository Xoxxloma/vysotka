## Task 71 (the critic's bot, seed 6, `t2_sewing_hall`: the last courier stood
## circling 5-6 m off the hero among the tables, 180 s, the room never ended).
## Rules §8ях.9 (the courier never stands; «кружит, вбегает, бьёт»): in a tight
## room of things, with a hero who stands still and always looks at him (the bot:
## no back given), the courier still comes and strikes in reasonable time - his
## patience out he raids from any side - and one series ends him, the room with him.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const COURIER_SCENE := preload("res://enemies/courier.tscn")
const SOURCE := &"test_courier_reach71"
## The rooms a courier meets (tier 3's halls; no corridors, §8ях.11а) and the critic's.
const ROOMS: Array[StringName] = [&"t2_sewing_hall", &"t3_dept_hall", &"t3_reception", &"t3_meeting_hall", &"t3_archive"]
## Reasonable: his first raid's 2 s, his patience 5 s, the way round the things.
const WITHIN := 12.0
const STEP := 1.0 / 60.0

var _put: Array[Dictionary] = []


func cleanup() -> void:
	if Events.enemy_unstuck.is_connected(_on_unstuck):
		Events.enemy_unstuck.disconnect(_on_unstuck)
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _on_unstuck(enemy: Node3D, info: Dictionary) -> void:
	if enemy is Courier:
		_put.append(info)


## One hero spot and one courier's way in per room (its farthest enemy spawn):
## the hero still, looking at him every frame; the frame he first strikes, -1 for never.
func _first_strike(layout: RoomLayout, hero_at: Vector2) -> float:
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var hero := arena.nav.nearest_open(hero_at)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(hero.x, 0.0, hero.y)
	add_node(player)
	player.control_enabled = false
	var from := hero
	for spawn in layout.enemy_spawns:
		if spawn.distance_to(hero) > from.distance_to(hero):
			from = spawn
	from = arena.nav.nearest_open(from)
	var courier := COURIER_SCENE.instantiate() as Courier
	courier.setup(player, arena.nav)
	courier.position = Vector3(from.x, 0.0, from.y)
	arena.add_child(courier)
	var waited := 0.0
	var struck := -1.0
	while waited < WITHIN:
		var look := Enemy.flat(courier.global_position) - Enemy.flat(player.global_position)
		if look.length() > 0.05:
			player.set_aim_override(look.normalized())
		await physics_frames(1)
		waited += STEP
		if courier.raids_hit > 0:
			struck = waited
			break
	courier.hurtbox.take_hit(HitInfo.make(35.0, HitInfo.KIND_MELEE, player))
	check(courier.health.is_dead(), "%s: one series ends him" % layout.id)
	player.queue_free()
	arena.queue_free()
	AttackTokens.clear()
	await physics_frames(2)
	return struck


func test_he_comes_and_strikes_in_a_room_of_things_never_given_the_back() -> bool:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for id in ROOMS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), hash([id, mirrored]))
			for hero_at: Vector2 in [layout.player_spawn, Vector2.ZERO]:
				var struck: float = await _first_strike(layout, hero_at)
				check(struck >= 0.0, "%s%s, hero at %s: he strikes within %.0f s (%s)" % [
					id, " mirrored" if mirrored else "", hero_at, WITHIN, "%.1f s" % struck if struck >= 0.0 else "never"])
	return true


## His patience out in a pocket with no route to the hero (things all round him):
## his walk at him gains nothing courier/stuck_sec 3 s - he is put at the room's
## way in nearest to him that has a route, comes and strikes.
func test_cut_off_he_is_put_at_a_way_in_and_comes() -> bool:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"courier_pocket"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(-6.0, 0.0)
	# A box of pillars round (6, 0): 3 m of floor inside, no way out.
	var walls: Array[Rect2] = [Rect2(3.5, -2.5, 5.0, 1.0), Rect2(3.5, 1.5, 5.0, 1.0), Rect2(3.5, -1.5, 1.0, 3.0), Rect2(7.5, -1.5, 1.0, 3.0)]
	layout.obstacles = walls
	for rect in walls:
		layout.obstacle_kinds.append(RoomTemplates.PILLAR)
	layout.entry_points = PackedVector2Array([Vector2(12.0, 6.0), Vector2(-12.0, 6.0)])
	layout.entry_kinds.assign([EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR])
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(-6.0, 0.0, 0.0)
	add_node(player)
	player.control_enabled = false
	var courier := COURIER_SCENE.instantiate() as Courier
	courier.setup(player, arena.nav)
	courier.position = Vector3(6.0, 0.0, 0.0)
	arena.add_child(courier)
	_put = []
	Events.enemy_unstuck.connect(_on_unstuck)
	var put := _put
	var waited := 0.0
	while waited < 16.0 and courier.raids_hit == 0:
		var look := Enemy.flat(courier.global_position) - Enemy.flat(player.global_position)
		if look.length() > 0.05:
			player.set_aim_override(look.normalized())
		await physics_frames(1)
		waited += STEP
		if put.is_empty():
			check(Enemy.flat(courier.global_position).distance_to(Vector3(6.0, 0.0, 0.0)) < 2.0, "in his pocket till put out (%.1f s)" % waited)
	check_eq(put.size(), 1, "put at a way in once")
	if not put.is_empty():
		check_eq(String(put[0].get("why", "")), "stall", "the soak's line says why")
		var to: Array = put[0].get("to", [0.0, 0.0])
		check(Vector2(float(to[0]), float(to[1])).distance_to(Vector2(12.0, 6.0)) < 2.0, "the way in nearest to him: %s" % [to])
	check(courier.raids_hit > 0, "then he comes and strikes (%.1f s)" % waited)
	check(waited < 5.0 + 3.0 + 5.0, "within his patience, his stuck_sec and a raid's way")
	return true
