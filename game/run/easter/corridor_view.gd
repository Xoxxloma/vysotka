## Task 83.3 (rules §8яяа.3): the Corridor seen from the side - a nod to «Олдбой»'s
## corridor: the camera south of the corridor, nearly level (`corridor/cam_pitch`), far
## and narrow (`corridor/cam_distance`, `corridor/cam_fov`: all but orthogonal), on the
## hero's x (`corridor/cam_height` over his line), never past the corridor's ends.
## Over the north wall's top the wall goes on up into the dark, under the floor's near
## edge its cut goes down: no void in the frame.
## It moves the game's camera after its rig each frame (process_priority): the rig's
## shake stays (its h/v offsets), its place and lens are this one's while it lives; the
## rig has them back the frame after. Headless (no camera) it does nothing.
## No class_name: preload("res://run/easter/corridor_view.gd").
extends Node3D

## After CameraRig (priority 0) in the frame.
const PRIORITY := 100
## The wall over the north wall: its height, its tint of the wall's.
const UPPER_HEIGHT := 6.0
const UPPER_SHADE := 0.55
## Under the floor's near edge, down out of the frame: the floor's cut, darker.
const LOWER_DEPTH := 4.0
const LOWER_THICKNESS := 0.2
const LOWER_SHADE := 0.7
const FOLLOW := 8.0
const TUNING: Dictionary[StringName, float] = {
	## How far the camera stands off the hero (m), its tilt down (degrees), its lens
	## (vertical degrees), the height over the floor it looks at (m).
	&"corridor/cam_distance": 24.0,
	&"corridor/cam_pitch": 12.0,
	&"corridor/cam_fov": 14.0,
	&"corridor/cam_height": 1.4,
}

var target: Node3D
## The corridor's ends (x) the frame keeps within, its line (z).
var x_min: float = -20.0
var x_max: float = 20.0
var line_z: float = 0.0
var _x: float = 0.0
var _placed: bool = false


func _ready() -> void:
	process_priority = PRIORITY


## Follows `who` in a corridor `size` (centred on the arena) along line `line`; the
## wall over its north wall built.
func setup(who: Node3D, size: Vector2, line: float) -> void:
	target = who
	x_min = -size.x * 0.5
	x_max = size.x * 0.5
	line_z = line
	var width := size.x + Arena.WALL_THICKNESS * 2.0
	_slab("UpperWall", Vector3(width, UPPER_HEIGHT, Arena.WALL_THICKNESS),
		Vector3(0.0, Arena.WALL_HEIGHT + UPPER_HEIGHT * 0.5, -size.y * 0.5 - Arena.WALL_THICKNESS * 0.5), Palette.WALL.darkened(UPPER_SHADE))
	_slab("FloorEdge", Vector3(width, LOWER_DEPTH, LOWER_THICKNESS),
		Vector3(0.0, -LOWER_DEPTH * 0.5, size.y * 0.5 + Arena.WALL_THICKNESS + LOWER_THICKNESS * 0.5), Palette.FLOOR.darkened(LOWER_SHADE))


## A flat box of `tint` (lit, rough), no body.
func _slab(slab_name: String, extent: Vector3, at: Vector3, tint: Color) -> void:
	var slab := MeshInstance3D.new()
	slab.name = slab_name
	var box := BoxMesh.new()
	box.size = extent
	slab.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	slab.material_override = material
	slab.position = at
	add_child(slab)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or not is_instance_valid(target):
		return
	var distance := maxf(tuned(&"corridor/cam_distance"), 1.0)
	var pitch := deg_to_rad(clampf(tuned(&"corridor/cam_pitch"), 0.0, 60.0))
	var fov := clampf(tuned(&"corridor/cam_fov"), 5.0, 90.0)
	# Half the frame's width at the hero's line: the frame's middle that far off the ends at most.
	var aspect := get_viewport().get_visible_rect().size.aspect() if get_viewport() != null else 16.0 / 9.0
	var half := tan(deg_to_rad(fov) * 0.5) * distance * aspect
	var wanted := clampf(target.global_position.x, x_min + half, x_max - half) if x_max - x_min > half * 2.0 else (x_min + x_max) * 0.5
	_x = wanted if not _placed else lerpf(_x, wanted, 1.0 - exp(-FOLLOW * delta))
	_placed = true
	var focus := Vector3(_x, tuned(&"corridor/cam_height"), line_z)
	var basis := Basis.from_euler(Vector3(-pitch, 0.0, 0.0))
	camera.global_transform = Transform3D(basis, focus + basis.z * distance)
	camera.fov = fov
