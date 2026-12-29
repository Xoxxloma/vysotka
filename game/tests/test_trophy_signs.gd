## Rules §8щ.1, §8б.19: a boss's trophy laid by an open door keeps its case and its key off the
## door's painted sign and the door's line on the screen, wherever the boss fell - before the door too - and wherever
## the hero stands; each tier's boss, in its hall and in the hall's mirror. §8щ.1: it lies where the boss fell, on
## free floor - out in the hall, by a wall, on the podium's edge.
extends "res://tests/qa/qa_base.gd"

const STENCIL := preload("res://rooms/door_stencil.gd")
const DOORS := preload("res://run/director/doors.gd")
const RUN_SEED := 1180
const WAIT_SEC := 12.0
## The falls tried by the open door: this far out of its doorway and to its side, every STEP m.
const OUT := 6.5
const ASIDE := 3.0
const STEP := 1.0


## Tier `tier`'s boss at its place in its room, the fight on; `mirrored`: its hall turned left-right.
func _at_boss(tier: int, mirrored: bool) -> Actor:
	await start_main(RUN_SEED, {&"run/start_tier": float(tier), &"run/start_at_boss": 1.0, &"run/basement": 0.0, &"story/intro": 0.0})
	await past_the_entrance()
	player.health.invulnerable = true
	no_hit_stop()
	if mirrored:
		arena.build(RoomTemplates.make(arena.layout.id, true))
	for _i: int in 300:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Actor and (enemy as Actor).has_trait(Traits.BOSS_BODY):
				return enemy as Actor
		await physics_frames(1)
	return null


## Before the first door, on the way in.
func _before_the_door() -> Vector3:
	return arena.get_doors()[0].get_entry_point() + arena.get_doors()[0].global_basis.z * 1.5


## The boss down at `at` (the Kadrovik - at his desk); its trophy as it lies (null: none came).
func _trophy_of(boss: Actor, at: Vector3) -> AugmentPickup:
	var him := boss as Kadrovik
	if him == null:
		boss.global_position = at
		kill(boss, HitInfo.KIND_AREA)
	else:
		for _i: int in 400:
			if him.health.hp <= 0.02:
				break
			if him.glass_up:
				him.open_window(Kadrovik.PAD, 1.0)
			kill(him, HitInfo.KIND_AREA)
			await physics_frames(3)
	var from := clock.now
	while clock.now - from < WAIT_SEC and director.trophy_pickup() == null:
		await physics_frames(1)
	return director.trophy_pickup()


## `points` of the world as the screen shows them.
func _on_screen(points: Array[Vector3]) -> Rect2:
	var camera := main.get_viewport().get_camera_3d()
	var out := Rect2(camera.unproject_position(points[0]), Vector2.ZERO)
	for point: Vector3 in points:
		out = out.expand(camera.unproject_position(point))
	return out


## A line turned to the camera: its letters' box.
func _line_on_screen(label: Label3D) -> Rect2:
	var camera := main.get_viewport().get_camera_3d()
	var box := label.get_aabb()
	var points: Array[Vector3] = []
	for x: float in [box.position.x, box.end.x]:
		for y: float in [box.position.y, box.end.y]:
			points.append(label.global_position + camera.global_basis.x * x + camera.global_basis.y * y)
	return _on_screen(points)


## A thing's meshes in one box (a glow or a ring of light, that has no edge, not counted).
func _meshes_on_screen(node: Node3D) -> Rect2:
	var points: Array[Vector3] = []
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		if mesh.mesh == null:
			continue
		for corner: int in 8:
			points.append(mesh.global_transform * mesh.get_aabb().get_endpoint(corner))
	return _on_screen(points)


## What of the trophy and what of the open doors lies over one another on the screen now.
func _over(trophy: AugmentPickup) -> PackedStringArray:
	var mine: Dictionary[String, Rect2] = {
		"case": _meshes_on_screen(trophy.find_child("Model", true, false) as Node3D),
	}
	if trophy.is_hint_visible():
		mine["key"] = _line_on_screen(trophy.find_child("Hint", true, false) as Label3D)
	var out := PackedStringArray()
	for door: Door in open_doors():
		var signs: Dictionary[String, Rect2] = {}
		var painted := door.get_node(NodePath(STENCIL.NAME))
		for part: String in ["Icon", "Word"]:
			signs[part] = _meshes_on_screen(painted.get_node(part) as Node3D)
		if door.is_hint_shown():
			signs["line"] = _line_on_screen(door.get_node(^"Label") as Label3D)
		for what: String in mine:
			for sign_part: String in signs:
				if mine[what].intersects(signs[sign_part]):
					out.append("%s over %s" % [what, sign_part])
	return out


## The trophy at the place the room gives a fall at `at`: read with the hero far off, by the case, on his way to the door.
func _check_place(trophy: AugmentPickup, door: Door, at: Vector3, label: String, seen: Dictionary[String, int]) -> void:
	trophy.global_position = director.services.bosses.room().port.floor_spot(at)
	var rig := main.get(&"camera_rig") as CameraRig
	var way := door.get_entry_point() - trophy.global_position
	for hero: Vector3 in [arena.get_player_spawn(), trophy.global_position + way.normalized() * 1.2, trophy.global_position + Vector3(0.0, 0.0, 1.2)]:
		player.teleport(hero)
		rig.snap_to_target()
		await physics_frames(1)
		await frames(1)
		rig.snap_to_target()
		for what: String in _over(trophy):
			seen["%s: %s" % [label, what]] = seen.get("%s: %s" % [label, what], 0) + 1


func _reads(tier: int, mirrored: bool) -> void:
	var label := "tier %d%s" % [tier, ", mirrored" if mirrored else ""]
	var boss := await _at_boss(tier, mirrored)
	check(boss != null, "control: %s: its boss in" % label)
	if boss == null:
		await finish()
		return
	var trophy := await _trophy_of(boss, _before_the_door())
	check(trophy != null and open_doors().is_empty(), "§8б.13а %s: its trophy lies, the way on shut" % label)
	if trophy == null:
		await finish()
		return
	# The doors wait for it: opened here by hand - its place by them holds with no wait too.
	for door in arena.get_doors():
		door.open(Door.KIND_NEXT, Strings.of(DOORS.LABEL_NEXT), director.services.doors.sign_of(Door.KIND_NEXT), Strings.world(DOORS.LABEL_NEXT))
	check_eq(_over(trophy), PackedStringArray(), "§8щ.1 %s, fallen before the door: the trophy reads apart from the door's sign" % label)
	var seen: Dictionary[String, int] = {}
	for door: Door in open_doors():
		var out := 0.5
		while out <= OUT:
			var aside := -ASIDE
			while aside <= ASIDE:
				await _check_place(trophy, door, door.global_position + door.global_basis.z * out + door.global_basis.x * aside, label, seen)
				aside += STEP
			out += STEP
	check(seen.is_empty(), "§8щ.1 %s, wherever by the door the boss fell: %s" % [label, seen])
	await finish()


func test_the_trio_s_trophy_reads_apart_from_the_way_on() -> bool:
	for mirrored: bool in [false, true]:
		await _reads(1, mirrored)
	return true


func test_the_brigade_s_trophy_reads_apart_from_the_way_on() -> bool:
	for mirrored: bool in [false, true]:
		await _reads(2, mirrored)
	return true


func test_the_kadrovik_s_trophy_reads_apart_from_the_way_on() -> bool:
	for mirrored: bool in [false, true]:
		await _reads(3, mirrored)
	return true


func test_the_conductor_s_trophy_reads_apart_from_the_way_on() -> bool:
	for mirrored: bool in [false, true]:
		await _reads(4, mirrored)
	return true


## Where `boss` stands: the Brigade - its foreman.
func _stands_at(boss: Actor) -> Vector3:
	var brigade := boss as Brigade
	return Flat.of(brigade.foreman().global_position if brigade != null else boss.global_position)


## Tier `tier`'s boss felled at each of `places` (the arena's; none - where it stands): its trophy within `near` m of
## where it was as it died, on free floor, off the stage's podium.
func _falls(tier: int, places: Array[Vector2], near: float) -> void:
	for place: Vector2 in places:
		var boss := await _at_boss(tier, false)
		var label := "tier %d, felled at %s" % [tier, place]
		check(boss != null, "control: %s: its boss in" % label)
		if boss == null:
			await finish()
			continue
		var fell_at: Array[Vector3] = []
		boss.health.died.connect(func(_hit: HitInfo) -> void: fell_at.append(_stands_at(boss)))
		var trophy := await _trophy_of(boss, arena.to_global(Vector3(place.x, 0.0, place.y)))
		check(trophy != null and fell_at.size() == 1, "control: %s: down, its trophy lies" % label)
		if trophy != null and fell_at.size() == 1:
			var at := Flat.of(trophy.global_position)
			check(Flat.distance(at, fell_at[0]) <= near, "§8щ.1 %s: it lies where the boss fell (%s, the boss at %s)" % [label, at, fell_at[0]])
			var local := arena.to_local(at)
			var spot := Vector2(local.x, local.z)
			check(arena.layout.is_free(spot, 0.4), "§8щ.1 %s: on free floor (%s)" % [label, spot])
			var off := spot.distance_to(PalaceRooms.PODIUM) - PalaceRooms.PODIUM_RADIUS
			check(tier != 4 or off >= 0.3, "§8щ.1 %s: off the podium (%.2f m from its edge)" % [label, off])
		await finish()


func test_the_trio_s_trophy_lies_where_she_fell() -> bool:
	await _falls(1, [Vector2(-5.0, 2.0)], 4.5)
	return true


func test_the_brigade_s_trophy_lies_where_its_foreman_fell() -> bool:
	await _falls(2, [Vector2(-5.0, 2.0), Vector2(5.0, 3.0)], 2.5)
	return true


func test_the_kadrovik_s_trophy_lies_before_his_desk() -> bool:
	await _falls(3, [Vector2.ZERO], 5.0)
	return true


func test_the_conductor_s_trophy_lies_where_he_fell() -> bool:
	await _falls(4, [Vector2(-6.0, 3.0), Vector2(7.0, 5.0), PalaceRooms.PODIUM], 2.5)
	return true
