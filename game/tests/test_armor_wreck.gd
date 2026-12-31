## Rules §8в.13, §8г.7: a brute's broken armour comes off as wreckage of the room - down on the floor in about 0.4 s,
## lying still where it fell though the brute is dead, gone in 3-4 s or with the room; the cracks' sparks no longer than 0.55 s.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
## In the air no longer, with the frame it lands on; the wreckage looked at to its last half second (it shrinks then).
const AIR_SEC := 0.5
const LYING_TILL := 2.9
const GONE_SEC := 4.0
const SPARK_SEC := 0.55
## A plate lying flat: its lowest point this near the floor, no higher than it is thick, by this.
const NEAR := 0.03

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


func _room(layout: RoomLayout = null) -> Arena:
	if layout == null:
		layout = RoomLayout.new()
		layout.size = Vector2(30.0, 30.0)
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _enemy(scene: PackedScene, arena: Arena, at: Vector3) -> Brute:
	var enemy := scene.instantiate() as Brute
	enemy.setup(null, null)
	enemy.position = at
	arena.add_child(enemy)
	await seconds(0.5)
	check(enemy.armor() != null and enemy.armor().is_intact() and enemy.armor().on_bones(), "control: armoured")
	return enemy


func _shoot(enemy: Enemy, amount: float) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"wave"))


## The thinnest side of `plate`, m.
func _thickness(plate: Node3D) -> float:
	var mesh := plate.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return mesh.mesh.get_aabb().get_shortest_axis_size() * mesh.global_basis.get_scale().x


## The lowest and the highest point of `plate`.
func _span(plate: Node3D) -> Vector2:
	var span := Vector2(INF, -INF)
	for mesh: MeshInstance3D in plate.find_children("*", "MeshInstance3D", true, false):
		for corner in mesh.mesh.get_faces():
			var y := (mesh.global_transform * corner).y
			span = Vector2(minf(span.x, y), maxf(span.y, y))
	return span


## `plates`, their armour broken this frame, by the rule: down in AIR_SEC, still from then on, on the floor, gone.
func _falls_and_lies(plates: Array[Node3D], label: String) -> void:
	check_eq(plates.size(), 5, "%s: control: five plates" % label)
	await seconds(AIR_SEC)
	if not _there(plates, label):
		return
	var lay: Array[Transform3D] = []
	for plate in plates:
		lay.append(plate.global_transform)
		var span := _span(plate)
		check(absf(span.x) <= NEAR, "%s: %s on the floor, its lowest point at %.2f" % [label, plate.name, span.x])
		check(span.y <= _thickness(plate) + NEAR, "%s: %s lies flat, its highest point at %.2f" % [label, plate.name, span.y])
	for step in 4:
		await seconds((LYING_TILL - AIR_SEC) / 4.0)
		if not _there(plates, label):
			return
		for i in plates.size():
			check(plates[i].global_transform.is_equal_approx(lay[i]), "%s: %s lies still" % [label, plates[i].name])
	await seconds(GONE_SEC - LYING_TILL)
	check(plates.all(func(plate: Variant) -> bool: return not is_instance_valid(plate)), "%s: gone in 3-4 s" % label)


func _there(plates: Array[Node3D], label: String) -> bool:
	var there := plates.all(func(plate: Variant) -> bool: return is_instance_valid(plate) and (plate as Node3D).is_visible_in_tree())
	check(there, "%s: every plate there, seen" % label)
	return there


func test_off_a_living_brute_and_a_loader() -> bool:
	var arena := _room()
	var brute := await _enemy(BRUTE, arena, Vector3(-4.0, 0.0, 0.0))
	var plates := brute.armor().plates()
	_shoot(brute, 10.0)
	await _falls_and_lies(plates, "the brute")
	var loader := await _enemy(LOADER, arena, Vector3(4.0, 0.0, 0.0))
	plates = loader.armor().plates()
	loader.machine_blow.emit()
	await _falls_and_lies(plates, "the loader")
	return true


func test_off_one_the_shot_killed() -> bool:
	var brute := await _enemy(BRUTE, _room(), Vector3.ZERO)
	var plates := brute.armor().plates()
	_shoot(brute, brute.health.max_hp * 2.0)
	check(brute.health.is_dead(), "control: dead of the shot that broke it")
	await _falls_and_lies(plates, "killed")
	return true


## «Стриж» flown through him, the hero's real shot.
func test_off_one_flown_through() -> bool:
	_rig = Rig.new(self, &"lunge", [])
	var brute := await _enemy(BRUTE, _room(), Vector3(0.3, 0.0, -5.0))
	brute.global_position = Vector3(0.3, 0.0, -5.0)
	var armor := brute.armor()
	var plates := armor.plates()
	check(_rig.rig.drum.fire(), "control: F")
	for step in 60:
		if not armor.is_intact():
			break
		await physics_frames(1)
	check(not armor.is_intact(), "control: the flight broke it")
	await _falls_and_lies(plates, "«Стриж»")
	return true


## Beside a wall and a pit: none in the wall, none lying over the pit; the rest of the rule as ever.
func test_none_in_a_wall_or_over_a_pit() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(12.0, 12.0)
	layout.drops = [Rect2(-4.0, -1.0, 2.5, 2.0)]
	var arena := _room(layout)
	for at: Vector3 in [Vector3(5.2, 0.0, 0.0), Vector3(-0.9, 0.0, 0.0)]:
		var brute := await _enemy(BRUTE, arena, at)
		brute.global_position = at
		var plates := brute.armor().plates()
		_shoot(brute, 10.0)
		await seconds(AIR_SEC)
		if not _there(plates, "at %s" % at):
			return true
		for plate in plates:
			check(layout.is_free(Vector2(plate.global_position.x, plate.global_position.z), 0.0), "%s on the room's floor: %s" % [plate.name, plate.global_position])
		brute.queue_free()
	return true


func test_the_room_left_takes_them() -> bool:
	var arena := _room()
	var brute := await _enemy(BRUTE, arena, Vector3.ZERO)
	var plates := brute.armor().plates()
	_shoot(brute, 10.0)
	await seconds(0.1)
	arena.build(arena.layout)
	await frames(2)
	check(plates.all(func(plate: Variant) -> bool: return not is_instance_valid(plate)), "gone with the room they fell in")
	return true


## The cracks' sparks: short whatever the stage, none more once he is dead or the armour broken.
func test_the_sparks_are_short_and_end_with_the_armour() -> bool:
	var arena := _room()
	for killed: bool in [true, false]:
		var brute := await _enemy(BRUTE, arena, Vector3.ZERO)
		for blow in 5:
			brute.hurtbox.take_hit(HitInfo.make(4.0, HitInfo.KIND_MELEE))
		check_eq(brute.armor().crack_stage(), 1, "control: cracked")
		check(brute.armor().is_sparking(), "control: it sparks")
		check(await _popped(arena, 2.0) >= 2, "control: a burst and pops after it")
		for sparks: CPUParticles3D in arena.find_children("*Crack*", "CPUParticles3D", true, false):
			check(sparks.lifetime <= SPARK_SEC, "%s: a spark lives %.2f s" % [sparks.name, sparks.lifetime])
		if killed:
			brute.hurtbox.take_hit(HitInfo.make(brute.health.max_hp * 2.0, HitInfo.KIND_THROW))
			check(brute.health.is_dead() and brute.armor().is_intact(), "control: dead with it whole")
		else:
			_shoot(brute, 10.0)
		await seconds(SPARK_SEC + 0.1)
		check_eq(await _popped(arena, 1.5), 0, "no more sparks: %s" % ("dead" if killed else "broken"))
	return true


## How many times sparks began in `sec` seconds: a system emitting that was not a frame before.
func _popped(arena: Arena, sec: float) -> int:
	var count := 0
	var lit: Dictionary[int, bool] = {}
	for frame in roundi(sec * Engine.physics_ticks_per_second):
		var now: Dictionary[int, bool] = {}
		for sparks: CPUParticles3D in arena.find_children("*Crack*", "CPUParticles3D", true, false):
			if sparks.emitting:
				now[sparks.get_instance_id()] = true
		for id in now:
			count += 0 if lit.has(id) else 1
		lit = now
		await physics_frames(1)
	return count
