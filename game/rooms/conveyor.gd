## Rules §8с.5 with §8с.12 (task 21, idea 3): the belt of the workshops - a
## strip of the floor `rect` (the room's XZ) that carries along `along`
## whatever stands on it at t2/belt_speed (4 m/s): the hero, the enemies, a
## creep thrown down on it. It hurts nobody. The hero's dash over it is a dash
## as on the floor (not carried); a body in the air (thrown) or held is not
## carried; the things lying in a room never lie on it (RoomLayout.on_machine).
## Of primitives: a flat box, rollers at its ends and slats that run along it,
## rails along its sides - the house's grey, no signal colour; §8яв.6а (task 24,
## the author's art bible): its rails yellow and black in stripes, muted, never
## glowing (the workshops' markings, ShaftLook.MARKINGS_GROUP).
## Task 28 (the lead after batch A, the author: «конвейер — опасность, лента тащит
## героя; детали — отдельные пропы, которые едут по ней»): when their files are
## there, its look the assembly line's sections laid on the floor (art/props/
## conveyor_floor, conveyor_floor_end: tools/models/props/conveyor_floor.py - the
## legs cut, the belt's top FLOOR_TOP over the floor, apart as Belt) - straight
## ones as many as its length takes, the end with its drive where it carries to;
## across as wide as it is; ribs running over its belt at its speed (RIB_SHADER);
## the parts K1 and K2 (conveyor_part_housing, conveyor_part_tote) riding it at
## its speed, sinking into the drive at its end and coming up again at its start.
## Its body (none: it is walked over) and its carrying as before.
class_name Conveyor
extends Node3D

const GROUP := &"conveyors"
## Its top over the floor (a body on it stands on the floor: the belt is drawn,
## not climbed), its slats' step and size, its rails.
const TOP := 0.05
const SLAT_STEP := 0.5
const SLAT_DEPTH := 0.12
const RAIL := 0.1
const ROLLER := 0.22
const COLOR_BELT := Color(0.16, 0.16, 0.17)
const COLOR_SLAT := Color(0.42, 0.42, 0.44)
const COLOR_RAIL := Color(0.34, 0.35, 0.37)
const RAIL_STRIPE := 0.5
const LINE_MODEL := "conveyor_floor"
const END_MODEL := "conveyor_floor_end"
## The sections' belt width (their files, metres); a straight one's belt behind
## its origin (its belt's end at it), the end's from its origin (its belt's start)
## to its drive's far side; their joint's overlap.
const MODEL_BELT := 0.85
const LINE_BACK := 2.627
const END_FRONT := 2.003
const OVERLAP := 0.03
## The riding parts: their props, one about every PART_EVERY metres of its belt,
## PART_SIZE big; into the drive DRIVE_IN before its end, sinking over PART_SINK.
const PARTS: Array[String] = ["conveyor_part_housing", "conveyor_part_tote"]
const PART_EVERY := 2.4
const PART_SIZE := 0.5
const DRIVE_IN := 0.55
const PART_SINK := 0.35
const RIB_SHADER := """
shader_type spatial;
uniform vec3 belt_color : source_color = vec3(0.1, 0.1, 0.11);
uniform vec3 rib_color : source_color = vec3(0.32, 0.32, 0.34);
uniform vec2 way = vec2(1.0, 0.0);
uniform float shift = 0.0;
uniform float rib_step = 0.5;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float f = fract((dot(world.xz, way) - shift) / rib_step);
	float rib = smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.2, 0.25, f));
	ALBEDO = mix(belt_color, rib_color, rib);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
"""

## The strip in the room's XZ and the way it runs (a unit along x or z).
var rect: Rect2 = Rect2()
var along: Vector2 = Vector2.RIGHT

var _slats: Array[MeshInstance3D] = []
var _shift: float = 0.0
## On its models: its belt's ribs, its riding parts (each its start along its
## run), how far it has carried, its run (from, to: along it, its middle 0).
var _rib_material: ShaderMaterial
var _parts: Array[Node3D] = []
var _part_from: PackedFloat32Array = PackedFloat32Array()
var _travel: float = 0.0
var _run := Vector2.ZERO


func setup(p_rect: Rect2, p_along: Vector2) -> Conveyor:
	rect = p_rect
	along = p_along.normalized() if p_along.length_squared() > 0.0001 else Vector2.RIGHT
	return self


static func speed() -> float:
	return Tiers.tuned(&"t2/belt_speed")


func _ready() -> void:
	add_to_group(GROUP)
	name = "Conveyor%d" % get_index()
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	_build()


## The length of the strip along its way, its width across.
func length() -> float:
	return absf(rect.size.x) if absf(along.x) > 0.5 else absf(rect.size.y)


func width() -> float:
	return absf(rect.size.y) if absf(along.x) > 0.5 else absf(rect.size.x)


## True when `world_point` stands on the strip.
func carries_at(world_point: Vector3) -> bool:
	var parent := get_parent() as Node3D
	var local := parent.to_local(world_point) if parent != null else world_point
	return rect.has_point(Vector2(local.x, local.z))


## The way it carries, in the world.
func direction() -> Vector3:
	var parent := get_parent() as Node3D
	var way := Vector3(along.x, 0.0, along.y)
	return (parent.global_basis * way).normalized() if parent != null else way


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_shift = fposmod(_shift + speed() * delta, SLAT_STEP)
	_move_slats()
	_travel += speed() * delta
	if _rib_material != null:
		_rib_material.set_shader_parameter(&"shift", _shift)
	_move_parts()
	if not is_inside_tree():
		return
	var step := direction() * speed() * delta
	for node in get_tree().get_nodes_in_group(&"player"):
		_carry(node as CharacterBody3D, step)
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		_carry(node as CharacterBody3D, step)


## `body` on the strip goes `step` along, by its own collisions: the hero not
## while he dashes (§8с.5: a dash over it is as over the floor), an enemy not
## while thrown or held, nobody dead.
func _carry(body: CharacterBody3D, step: Vector3) -> void:
	if body == null or not body.is_inside_tree() or not carries_at(body.global_position):
		return
	if body.has_method(&"is_dashing") and body.call(&"is_dashing"):
		return
	var enemy := body as Enemy
	if enemy != null and (enemy.is_thrown() or enemy.is_held() or enemy.health == null or enemy.health.is_dead()):
		return
	var health := body.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return
	body.move_and_collide(step)


func _build() -> void:
	if _build_model():
		return
	var size := Vector3(absf(rect.size.x), TOP, absf(rect.size.y))
	add_child(_box("Belt", size, Vector3(0.0, TOP * 0.5, 0.0), COLOR_BELT))
	var across := Vector3(-along.y, 0.0, along.x)
	var way := Vector3(along.x, 0.0, along.y)
	var half_length := length() * 0.5
	var half_width := width() * 0.5
	# The rails along both sides: yellow and black stripes (§8яв.6а).
	var stripes := maxi(roundi(length() / RAIL_STRIPE), 2)
	var piece := length() / stripes
	for side: float in [-1.0, 1.0]:
		for index in stripes:
			var rail_size := way.abs() * piece + across.abs() * RAIL + Vector3(0.0, TOP + 0.06, 0.0)
			var at := way * (-half_length + (float(index) + 0.5) * piece) + across * side * (half_width - RAIL * 0.5) + Vector3(0.0, (TOP + 0.06) * 0.5, 0.0)
			var rail := _box("Rail", rail_size, at, ShaftLook.MARK_YELLOW if index % 2 == 0 else ShaftLook.MARK_BLACK)
			rail.add_to_group(ShaftLook.MARKINGS_GROUP)
			add_child(rail)
	# The rollers at its two ends, across it.
	for end: float in [-1.0, 1.0]:
		var roller := MeshInstance3D.new()
		roller.name = "Roller"
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = ROLLER * 0.5
		cylinder.bottom_radius = ROLLER * 0.5
		cylinder.height = width()
		cylinder.material = _material(COLOR_RAIL)
		roller.mesh = cylinder
		roller.position = way * end * (half_length - ROLLER * 0.5) + Vector3(0.0, ROLLER * 0.5 - 0.04, 0.0)
		# A cylinder stands along y: laid across the strip (along z for a strip
		# along x - turned about x; along x for one along z - about z).
		roller.basis = Basis(Vector3.RIGHT if absf(along.x) > 0.5 else Vector3.FORWARD, PI * 0.5)
		roller.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(roller)
	# The slats that run along it, its way told by their moving.
	var count := maxi(floori(length() / SLAT_STEP), 1)
	for index in count:
		var slat := _box("Slat", across.abs() * (width() - RAIL * 2.0 - 0.04) + way.abs() * SLAT_DEPTH + Vector3(0.0, 0.012, 0.0), Vector3.ZERO, COLOR_SLAT)
		add_child(slat)
		_slats.append(slat)
	_move_slats()


## Task 28: its look of the sections on the floor (LINE_MODEL, END_MODEL), its
## belts' ribs running (RIB_SHADER), its riding parts; false without their files.
func _build_model() -> bool:
	var line := ObstacleLook.scene_of(LINE_MODEL)
	var end := ObstacleLook.scene_of(END_MODEL)
	if line == null or end == null:
		return false
	var way := Vector3(along.x, 0.0, along.y)
	var look := Node3D.new()
	look.name = "Look"
	# Its +x along the way it carries.
	look.rotation.y = atan2(-way.z, way.x)
	add_child(look)
	var half := length() * 0.5
	var across := width() / MODEL_BELT
	var shader := Shader.new()
	shader.code = RIB_SHADER
	_rib_material = ShaderMaterial.new()
	_rib_material.shader = shader
	_rib_material.set_shader_parameter(&"way", along)
	_rib_material.set_shader_parameter(&"rib_step", SLAT_STEP)
	_rib_material.set_shader_parameter(&"shift", _shift)
	# The end with its drive at the far end (squeezed when it is short).
	var end_along := minf(1.0, length() / END_FRONT)
	var end_at := half - END_FRONT * end_along
	_section(look, end, Vector3(end_at, 0.0, 0.0), Vector3(end_along, 1.0, across))
	# The straight ones behind it, as many as the rest takes, each stretched alike.
	var rest := end_at + half + OVERLAP
	if rest > 0.3:
		var count := maxi(roundi(rest / LINE_BACK), 1)
		var stretch := rest / (count * LINE_BACK)
		for index in count:
			_section(look, line, Vector3(end_at + OVERLAP - index * LINE_BACK * stretch, 0.0, 0.0), Vector3(stretch, 1.0, across))
	_run = Vector2(-half + 0.2, half - DRIVE_IN)
	_add_parts(look)
	return true


## A section of `scene` at `at` scaled `scale` in `look`: its frame lifted as a
## prop's, its belt the running ribs.
func _section(look: Node3D, scene: PackedScene, at: Vector3, scale: Vector3) -> void:
	var piece := scene.instantiate() as Node3D
	piece.position = at
	piece.scale = scale
	look.add_child(piece)
	PropLight.lift(piece)
	for node in piece.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(mesh.name).begins_with("Belt"):
			mesh.material_override = _rib_material
		else:
			# Its frame's rails yellow and black in its picture: the workshops' markings.
			mesh.add_to_group(ShaftLook.MARKINGS_GROUP)


## K1 and K2 on its belt (their files there), about one every PART_EVERY metres,
## by its rect's hash.
func _add_parts(look: Node3D) -> void:
	var scenes: Array[PackedScene] = []
	for name in PARTS:
		var scene := ObstacleLook.scene_of(name)
		if scene != null:
			scenes.append(scene)
	if scenes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rect, along])
	var run := _run.y - _run.x
	var count := maxi(floori(run / PART_EVERY), 1)
	for index in count:
		var name: String = PARTS[index % PARTS.size()] if scenes.size() == PARTS.size() else PARTS[0]
		var scene := ObstacleLook.scene_of(name)
		if scene == null:
			scene = scenes[0]
			name = PARTS[0]
		var box := ObstacleLook.bounds_of(name)
		var size := PART_SIZE / maxf(maxf(box.size.x, box.size.z), 0.001)
		var holder := Node3D.new()
		holder.name = "Part%d" % index
		var part := scene.instantiate() as Node3D
		part.scale = Vector3.ONE * size
		part.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * size
		part.rotation.y = rng.randf_range(-0.3, 0.3)
		PropLight.lift(part)
		holder.add_child(part)
		var side := maxf(width() * 0.5 - 0.35, 0.0)
		holder.position.z = rng.randf_range(-side, side)
		look.add_child(holder)
		_parts.append(holder)
		_part_from.append(float(index) * run / count + rng.randf_range(0.0, run / count * 0.4))
	_move_parts()


## Its parts along its run, as far as it has carried: each sinks into the drive at
## its end and comes up at its start.
func _move_parts() -> void:
	var run := _run.y - _run.x
	if _parts.is_empty() or run <= 0.0:
		return
	for index in _parts.size():
		var along_run := fposmod(_part_from[index] + _travel, run)
		var holder := _parts[index]
		holder.position.x = _run.x + along_run
		var sink := clampf((along_run - (run - PART_SINK)) / PART_SINK, 0.0, 1.0)
		var rise := clampf(1.0 - along_run / PART_SINK, 0.0, 1.0)
		var down := maxf(sink, rise)
		holder.position.y = TOP - down * PART_SIZE * 0.8
		holder.scale = Vector3.ONE * (1.0 - down * 0.4)


func _move_slats() -> void:
	var way := Vector3(along.x, 0.0, along.y)
	var half_length := length() * 0.5
	for index in _slats.size():
		var at := fposmod(float(index) * SLAT_STEP + _shift, length() - SLAT_DEPTH) - half_length + SLAT_DEPTH * 0.5
		_slats[index].position = way * at + Vector3(0.0, TOP + 0.006, 0.0)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material


static func _box(box_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var box := MeshInstance3D.new()
	box.name = box_name
	box.mesh = mesh
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box
