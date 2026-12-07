## Rules §8як.11 (the author, on the critic's proposal): what is behind a column
## shows through it, the column itself unchanged. The tests run headless (no
## frame drawn): here the build of it - a column's and a scaffold's mark, every
## telegraph's second pass, the living enemies' copies and none on a corpse, the
## stencil's order. With a window (the pixels of the game's camera, pitch 55, fov
## 38, over a room of two columns; .logs/game-developer/a1/column_pixels_probe.gd
## the same by a probe):
## - an enemy's zone behind the south column: its face redder than with none;
## - an enemy standing behind it: its face redder still (its red silhouette);
## - the hero in front of it: not one pixel of his redder;
## - the north column with nothing behind it: not one pixel changed.
## And the stencil's order: the column's mark < the hero's mask < the red < his line.
extends TestCase

const SOUTH := Rect2(-0.6, 1.4, 1.2, 1.2)
const NORTH := Rect2(-0.6, -5.0, 1.2, 1.2)
const HERO_AT := Vector3(0.45, 0.0, 3.3)
const FOCUS := Vector3(0.0, 0.0, 1.4)

var _camera: Camera3D


func _room() -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"see_through_room"
	layout.size = Vector2(16.0, 14.0)
	layout.player_spawn = Vector2(HERO_AT.x, HERO_AT.z)
	layout.obstacles = [SOUTH, NORTH] as Array[Rect2]
	layout.obstacle_kinds = [RoomTemplates.PILLAR, RoomTemplates.PILLAR] as Array[StringName]
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	add_node(sun)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	add_node(_camera)
	var pitch := deg_to_rad(55.0)
	_camera.position = FOCUS + Vector3(0.0, sin(pitch), cos(pitch)) * 13.0
	_camera.look_at(FOCUS, Vector3.UP)
	_camera.make_current()
	return arena


## A body standing still at `at` (its mind off, its look on).
func _still(path: String, at: Vector3) -> Node3D:
	var body := (load(path) as PackedScene).instantiate() as Node3D
	body.position = at
	add_node(body)
	return body


func _freeze(body: Node3D) -> void:
	for node in [body] + body.find_children("*", "", true, false):
		if node is CharacterVisual or node is AnimationPlayer or node is Skeleton3D:
			continue
		node.set_physics_process(false)


func _shot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	return image.duplicate() as Image


## The screen rect of a column's face toward the camera (its south side), floor to 2.4 m.
func _face(rect: Rect2) -> Rect2:
	var corners: Array[Vector2] = []
	for x: float in [rect.position.x, rect.end.x]:
		for y: float in [0.3, 2.4]:
			corners.append(_camera.unproject_position(Vector3(x, y, rect.end.y)))
	var out := Rect2(corners[0], Vector2.ZERO)
	for point in corners:
		out = out.expand(point)
	return out.grow(-4.0)


## Pixels of `a` redder than `b` in `area` (red up by 0.08 and green not up).
static func _redder(a: Image, b: Image, area: Rect2) -> int:
	var count := 0
	var box := Rect2i(area).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var was := b.get_pixel(x, y)
			var now := a.get_pixel(x, y)
			if now.r - was.r > 0.08 and now.g <= was.g + 0.01:
				count += 1
	return count


func test_behind_a_column_seen_through_it() -> bool:
	if not ArtModel.models_on() or DisplayServer.get_name() == "headless":
		check(true, "headless: no frame drawn - the pixels by .logs/game-developer/a1/column_pixels_probe.gd")
		return true
	tree.root.size = Vector2i(1600, 900)
	var arena := _room()
	var hero := _still("res://player/player.tscn", HERO_AT)
	var brute := _still("res://enemies/brute.tscn", Vector3(0.25, 0.0, 0.4))
	var zone := Telegraph.new()
	add_node(zone)
	await frames(10)
	for body: Node3D in [hero, brute]:
		_freeze(body)
	check(not arena.find_children("Column", "", true, false).is_empty(), "control: the columns built")
	brute.visible = false
	zone.visible = false
	var none := await _shot()
	zone.show_path(Vector3(-0.3, 0.0, -1.6), Vector3(-0.3, 0.0, 2.6), Vector3(-0.3, 0.0, 0.8), 1.0)
	zone.visible = true
	var with_zone := await _shot()
	brute.visible = true
	var with_both := await _shot()
	var south := _face(SOUTH)
	var area := south.get_area()
	var zone_red := _redder(with_zone, none, south)
	check(zone_red > area * 0.05, "§8як.11 a zone behind the south column: its face redder (%d of %d)" % [zone_red, int(area)])
	var body_red := _redder(with_both, with_zone, south)
	check(body_red > 30, "§8як.11 an enemy behind it: its red silhouette on the face (%d)" % body_red)
	var head := _camera.unproject_position(HERO_AT + Vector3(0.0, 1.3, 0.0))
	var chest := Rect2(head - Vector2(14.0, 0.0), Vector2(28.0, 40.0))
	check_eq(_redder(with_both, none, chest), 0, "§8як.11 the hero in front of it: none of his pixels redder")
	check_eq(_redder(with_both, none, _face(NORTH)), 0, "§8як.11 the north column, nothing behind it: unchanged")
	return true


func test_the_stencil_s_order() -> bool:
	check(SeeThrough.COLUMN_MASK_PRIORITY < HeroLook.MASK_PRIORITY, "the column's mark before the hero's mask")
	check(HeroLook.MASK_PRIORITY < SeeThrough.RED_PRIORITY, "his mask before the red: none on him")
	check(SeeThrough.RED_PRIORITY < HeroLook.OUTLINE_PRIORITY and HeroLook.OUTLINE_PRIORITY < HeroLook.XRAY_PRIORITY, "the red under his line and his x-ray")
	check_eq(SeeThrough.COLUMN_REF, 4, "the column's value (his is %d)" % HeroLook.MASK_REF)
	var zone := Telegraph.new()
	add_node(zone)
	check((zone.material_override as Material).next_pass == SeeThrough.zone_pass(), "§8як.11 every telegraph's second pass")
	return true


## §8як.11: an enemy's red silhouette copies while it lives; its corpse has none.
func test_the_dead_have_no_silhouette() -> bool:
	if not ArtModel.models_on():
		return true
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	add_node(creep)
	await frames(3)
	check(not creep.find_children("*" + SeeThrough.COPY_SUFFIX, "MeshInstance3D", true, false).is_empty(), "§8як.11 the living: their copies")
	var model := creep.find_child("Model", true, false) as Node3D
	creep.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	await frames(3)
	if model != null and is_instance_valid(model):
		check(model.find_children("*" + SeeThrough.COPY_SUFFIX, "MeshInstance3D", true, false).is_empty(), "§8як.11 the dead: none")
	return true


## §8як.11 built: the south column's and a scaffold's meshes marked, an enemy's
## copies on its skeleton drawn by the red pass, a telegraph's second pass.
func test_its_parts_in_place() -> bool:
	if not ArtModel.models_on():
		return true
	var arena := _room()
	await frames(3)
	var columns := arena.find_children("Column", "", true, false)
	check(columns.size() == 2, "control: two columns built")
	for column: Node in columns:
		for mesh in column.find_children("*", "MeshInstance3D", true, false):
			check((mesh as MeshInstance3D).material_overlay == SeeThrough.column_mask(), "§8як.11 %s marked" % mesh.name)
	var holder := Node3D.new()
	add_node(holder)
	ScaffoldLook.build(holder, Rect2(-1.5, -0.6, 3.0, 1.2), 0)
	var frame := holder.find_child("Frame", true, false) as MeshInstance3D
	check(frame != null and frame.material_overlay == SeeThrough.column_mask(), "§8як.11 the critic: a scaffold's tubes and decks marked")
	var brute := _still("res://enemies/brute.tscn", Vector3(0.25, 0.0, 0.4))
	await frames(3)
	var copies := brute.find_children("*" + SeeThrough.COPY_SUFFIX, "MeshInstance3D", true, false)
	check(not copies.is_empty(), "§8як.11 an enemy's copies")
	for copy: Node in copies:
		check((copy as MeshInstance3D).material_override == SeeThrough.body_pass(), "drawn by the red pass behind a column only")
	return true
