## Task 35.7 (slice 2; tasks/35-neighbours.md): the granny's fat cat in her arms
## (assets/characters/granny_cat: Meshy's model, no rig) - its breath and its
## tail by code: its mesh skinned here once a game onto two bones, the body and
## the tail (the tail's vertices by where the model has them: low, round the
## back and the left side), the tail swinging over the floor of her arms, the
## body rising and sinking. Lifted and warm as the neighbours (NeighbourLook lifts it).
## No class_name: preload("res://art/granny_cat.gd").
extends RefCounted

const MODEL_PATH := "res://art/characters/granny_cat/model.glb"
## Its height sitting, metres.
const HIGH := 0.42
## The model's units: its feet at FEET_Y, its tail low and back (below TAIL_Y,
## behind TAIL_Z or left of TAIL_X), its base at TAIL_BASE.
const FEET_Y := -0.476
const TAIL_Y := -0.28
const TAIL_Z := -0.28
const TAIL_X := -0.19
const TAIL_BASE := Vector3(0.06, -0.42, -0.34)
## How far along it the tail's turn is all its own (model units from its base).
const TAIL_REACH := 0.3
## Its breath (the body's height, times) and pace; its tail's swing and pace.
const BREATH := 0.035
const BREATH_HZ := 0.35
const SWING := 0.35
const SWING_HZ := 0.55

static var _mesh: ArrayMesh
static var _skin: Skin


## The cat, its seat (the bottom of its middle) at its origin, its head -Z; null without its model.
static func make() -> Node3D:
	if not _build():
		return null
	var cat := Node3D.new()
	cat.name = "Held_cat"
	var body := Node3D.new()
	body.name = "Body"
	var units := HIGH / (absf(FEET_Y) * 2.0)
	body.scale = Vector3.ONE * units
	body.position = Vector3(0.0, -FEET_Y * units, 0.0)
	# The model looks along +Z, the game along -Z.
	body.rotation.y = PI
	cat.add_child(body)
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton"
	skeleton.add_bone("body")
	skeleton.add_bone("tail")
	skeleton.set_bone_parent(1, 0)
	skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, TAIL_BASE))
	skeleton.reset_bone_poses()
	body.add_child(skeleton)
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = _mesh
	mesh.skin = _skin
	skeleton.add_child(mesh)
	mesh.skeleton = mesh.get_path_to(skeleton)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cat


## Its breath and its tail at `time` (seconds).
static func animate(cat: Node3D, time: float) -> void:
	var body := cat.get_node_or_null(^"Body") as Node3D
	var skeleton := cat.get_node_or_null(^"Body/Skeleton") as Skeleton3D
	if body == null or skeleton == null:
		return
	var units := HIGH / (absf(FEET_Y) * 2.0)
	body.scale = Vector3(units, units * (1.0 + BREATH * sin(TAU * BREATH_HZ * time)), units)
	skeleton.set_bone_pose_rotation(1, Quaternion(Vector3.UP, SWING * sin(TAU * SWING_HZ * time)))


## Its skinned mesh and skin, once a game: false without its model.
static func _build() -> bool:
	if _mesh != null:
		return true
	if not ResourceLoader.exists(MODEL_PATH):
		return false
	var scene := (load(MODEL_PATH) as PackedScene).instantiate()
	var source: MeshInstance3D = null
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		source = node as MeshInstance3D
		break
	if source == null or source.mesh == null:
		scene.free()
		return false
	var skinned := ArrayMesh.new()
	for surface in source.mesh.get_surface_count():
		var arrays := source.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(points.size() * 4)
		weights.resize(points.size() * 4)
		for k in points.size():
			var tail := _tail_share(points[k])
			bones[k * 4] = 0
			bones[k * 4 + 1] = 1
			weights[k * 4] = 1.0 - tail
			weights[k * 4 + 1] = tail
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material := source.get_active_material(surface)
		skinned.surface_set_material(surface, material)
	scene.free()
	_skin = Skin.new()
	_skin.add_bind(0, Transform3D.IDENTITY)
	_skin.add_bind(1, Transform3D(Basis.IDENTITY, TAIL_BASE).affine_inverse())
	_mesh = skinned
	return true


## How much of vertex `at` the tail turns: 0 off it, rising along it from its base.
static func _tail_share(at: Vector3) -> float:
	if at.y > TAIL_Y or (at.z > TAIL_Z and at.x > TAIL_X):
		return 0.0
	return clampf(at.distance_to(TAIL_BASE) / TAIL_REACH, 0.0, 1.0)
