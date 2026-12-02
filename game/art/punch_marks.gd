## Rules §8г.15 (task 12): the hero's blows seen from the camera over the room -
## a teal trail behind each fist on its swing (the arc of the blow) and a teal
## flash where a blow lands, bigger for a heavy one (the third of a series, the
## strong strike, the strike out of a dash). Teal: his colour (art bible §2).
##
## HeroLook owns it: `recording` is on while a blow plays, flash_at() on a hit.
## The trails and the flashes are top_level: they stay where they were drawn.
class_name PunchMarks
extends Node3D

const HANDS: Array[String] = ["mixamorig_LeftHand", "mixamorig_RightHand"]
## A point of a trail lives this long; the trail is this wide at the fist.
const TRAIL_SEC := 0.13
const TRAIL_WIDTH := 0.14
const TRAIL_GLOW := 2.4
## A hand slower than this leaves nothing (m/s): the windup, the guard.
const TRAIL_MIN_SPEED := 2.0
const TRAIL_MAX_POINTS := 24
## The flash: its time, its size (a heavy blow's), its strength, how many at once.
const FLASH_SEC := 0.11
const FLASH_SIZE := 1.0
const HEAVY_FLASH_SIZE := 1.6
const FLASH_GLOW := 3.2
## Over the arc of the fists (Fists' ArcFlash, the same teal): drawn after it.
const FLASH_PRIORITY := 20
const FLASH_POOL := 6
## Where on the enemy: this high, this far from its middle toward the hero.
const FLASH_Y := 1.15
const FLASH_IN := 0.35
const GROUP := &"punch_marks"

## The look whose skeleton the fists are on.
var look: CharacterVisual
## A blow plays now: the trails take points.
var recording: bool = false

## Per hand: its points, [position, age], oldest first; the last place seen.
var _points: Array[Array] = [[], []]
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _trails: Array[MeshInstance3D] = []
var _trail_meshes: Array[ImmediateMesh] = []
var _flashes: Array[MeshInstance3D] = []
var _flash_left: Array[float] = []
var _flash_size: Array[float] = []
var _next_flash: int = 0


func _ready() -> void:
	for hand in HANDS.size():
		var mesh := ImmediateMesh.new()
		var trail := MeshInstance3D.new()
		trail.name = "FistTrail%d" % hand
		trail.mesh = mesh
		trail.top_level = true
		trail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.material_override = _glow_material(null)
		trail.add_to_group(GROUP)
		add_child(trail)
		trail.global_transform = Transform3D.IDENTITY
		_trails.append(trail)
		_trail_meshes.append(mesh)
	var texture := _flash_texture()
	for i in FLASH_POOL:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var flash := MeshInstance3D.new()
		flash.name = "HitFlash%d" % i
		flash.mesh = quad
		flash.top_level = true
		flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := _glow_material(texture)
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.render_priority = FLASH_PRIORITY
		flash.material_override = material
		flash.visible = false
		flash.add_to_group(GROUP)
		add_child(flash)
		_flashes.append(flash)
		_flash_left.append(0.0)
		_flash_size.append(FLASH_SIZE)


## A blow landed at `point` (the world): the teal flash there.
func flash_at(point: Vector3, heavy: bool) -> void:
	var index := _next_flash % FLASH_POOL
	_next_flash += 1
	var flash := _flashes[index]
	flash.global_position = point
	flash.rotation.z = randf() * TAU
	flash.visible = true
	_flash_left[index] = FLASH_SEC
	_flash_size[index] = HEAVY_FLASH_SIZE if heavy else FLASH_SIZE
	_set_flash(index, 0.0)


## Where on `enemy` a blow from `from` lands: its middle at FLASH_Y, toward the hero.
static func hit_point(enemy: Node3D, from: Vector3) -> Vector3:
	var at := enemy.global_position
	var toward := Vector3(from.x - at.x, 0.0, from.z - at.z)
	var shift := toward.normalized() * FLASH_IN if toward.length() > 0.01 else Vector3.ZERO
	return Vector3(at.x, FLASH_Y, at.z) + shift


## The flashes shown now.
func shown_flashes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for flash in _flashes:
		if flash.visible:
			out.append(flash)
	return out


## How many points each fist's trail has now.
func trail_points() -> Array[int]:
	var out: Array[int] = [_points[0].size(), _points[1].size()]
	return out


func trail_nodes() -> Array[MeshInstance3D]:
	return _trails


func _process(delta: float) -> void:
	_tick_trails(delta)
	for index in FLASH_POOL:
		if _flash_left[index] <= 0.0:
			continue
		_flash_left[index] -= delta
		_set_flash(index, 1.0 - maxf(_flash_left[index], 0.0) / FLASH_SEC)
		if _flash_left[index] <= 0.0:
			_flashes[index].visible = false


func _tick_trails(delta: float) -> void:
	var skeleton := look.skeleton if look != null and look.has_model() else null
	for hand in HANDS.size():
		var points: Array = _points[hand]
		for point: Array in points:
			point[1] = float(point[1]) + delta
		while not points.is_empty() and float(points[0][1]) > TRAIL_SEC:
			points.pop_front()
		var bone := skeleton.find_bone(HANDS[hand]) if skeleton != null else -1
		if bone >= 0 and delta > 0.0:
			var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			var fast := _last[hand].is_finite() and at.distance_to(_last[hand]) / delta >= TRAIL_MIN_SPEED
			if recording and fast:
				if points.is_empty():
					points.append([_last[hand], 0.0])
				points.append([at, 0.0])
				if points.size() > TRAIL_MAX_POINTS:
					points.pop_front()
			_last[hand] = at
		_draw_trail(hand)


## A ribbon through the fist's points, facing the camera, thin and faint at its tail.
func _draw_trail(hand: int) -> void:
	var mesh := _trail_meshes[hand]
	mesh.clear_surfaces()
	var points: Array = _points[hand]
	if points.size() < 2:
		return
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	var view := camera.global_basis.z if camera != null else Vector3.UP
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size():
		var at: Vector3 = points[i][0]
		var next: Vector3 = points[mini(i + 1, points.size() - 1)][0]
		var back: Vector3 = points[maxi(i - 1, 0)][0]
		var along := next - back
		var side := along.cross(view)
		side = side.normalized() if side.length() > 0.0001 else Vector3.RIGHT
		var life := clampf(1.0 - float(points[i][1]) / TRAIL_SEC, 0.0, 1.0)
		var width := TRAIL_WIDTH * life * 0.5
		var color := Color(Palette.HERO * TRAIL_GLOW * life, life)
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(at + side * width)
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(at - side * width)
	mesh.surface_end()


func _set_flash(index: int, done: float) -> void:
	var size := _flash_size[index] * lerpf(0.45, 1.0, ease(done, 0.35))
	_flashes[index].scale = Vector3.ONE * size
	var strength := 1.0 - done
	var material := _flashes[index].material_override as StandardMaterial3D
	material.albedo_color = Color(Palette.HERO * FLASH_GLOW * strength, strength)


static func _glow_material(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	if texture != null:
		material.albedo_texture = texture
	else:
		material.vertex_color_use_as_albedo = true
	return material


## A burst: a bright core and four thin rays, white to be tinted teal.
static func _flash_texture() -> ImageTexture:
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var middle := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - middle, y - middle) / middle
			var r := d.length()
			var core := clampf(1.0 - r * 1.6, 0.0, 1.0)
			var rays := maxf(clampf(1.0 - absf(d.x) * 9.0, 0.0, 1.0), clampf(1.0 - absf(d.y) * 9.0, 0.0, 1.0)) * clampf(1.0 - r, 0.0, 1.0)
			var a := clampf(core * core + rays * 0.8, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(image)
