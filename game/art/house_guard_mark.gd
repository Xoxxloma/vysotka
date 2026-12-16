## Rules §8ц.3 (task 21) with task 64.6: the body's mark of the house's guard - a grey
## asbestos cape, a steel collar, a helmet, shoulder pads, a spike on the fist, a cable
## to the floor. The author on build task-60 (64.6): «на обычных мобах какая то плита
## СЗАДИ … выглядит очень криво / не совсем понимаю что это» - the marks stood at a
## figure's fixed heights under the turning body, the cape a flat slab: on a hunched
## creep it hung in the air behind its back. Now each part rides its bone (a
## BoneAttachment3D on the model's skeleton, placed once by the bones in the pose it
## finds), sized by the shoulders; the cape a curved sheet down the back from Spine2.
## Before the skeleton is there (or with no model: the capsule) the parts stand as they
## always did. No red (the enemy's outline is red already). A look, in art/ (§8яо.2,
## test_world_time_coverage34): its one tick waits for the model's skeleton in real
## time, LOOK_SEC - no step of the world. No class_name:
## preload("res://art/house_guard_mark.gd").
extends Node3D

const COLOR_STEEL := Color(0.52, 0.54, 0.57)
const COLOR_ASBESTOS := Color(0.6, 0.6, 0.58)
const COLOR_CABLE := Color(0.08, 0.08, 0.09)
## The shoulders' span (LeftArm to RightArm) the parts' metres are for.
const SPAN := 0.36
## The skeleton looked for this long, then the parts stay where they stand.
const LOOK_SEC := 3.0
const SPINE := "mixamorig_Spine2"
const NECK := "mixamorig_Neck"
const HEAD := "mixamorig_Head"
const HEAD_TOP := "mixamorig_HeadTop_End"
const HIPS := "mixamorig_Hips"
const SPINE_LOW := "mixamorig_Spine"
const LEFT_ARM := "mixamorig_LeftArm"
const RIGHT_ARM := "mixamorig_RightArm"
const RIGHT_FOREARM := "mixamorig_RightForeArm"
const RIGHT_HAND := "mixamorig_RightHand"
const LEFT_FOOT := "mixamorig_LeftFoot"
const LEFT_TOES := "mixamorig_LeftToeBase"
## The cape: rows down the back, columns round it, its arc, its top and bottom (on the
## spine's axis, metres at SPAN), its radius at the top and at the bottom.
const CAPE_ROWS := 6
const CAPE_COLUMNS := 10
const CAPE_ARC_DEG := 160.0
const CAPE_TOP := 0.2
const CAPE_BOTTOM := -0.42
const CAPE_RADIUS_TOP := 0.22
const CAPE_RADIUS_BOTTOM := 0.3

var module: StringName = &""
## The parts: [{node, bone, toward, at (local, metres at SPAN)}].
var _parts: Array[Dictionary] = []
var _looked: float = 0.0
var _on_bones: bool = false


static func make(p_module: StringName) -> Node3D:
	var mark: Node3D = (load("res://art/house_guard_mark.gd") as GDScript).new()
	mark.set(&"module", p_module)
	return mark if mark.call(&"_build") else null


## The parts of `module` at a figure's heights (the capsule's; the model's: moved onto
## its bones once there). False for a module with no mark.
func _build() -> bool:
	match module:
		&"stun":
			_add(_torus(0.11, 0.17, COLOR_STEEL), Vector3(0.0, 1.45, 0.0), NECK, HEAD, Vector3(0.0, 0.03, 0.0))
		&"chain":
			var cable := _box(Vector3(0.04, 0.95, 0.04), COLOR_CABLE)
			cable.rotation.z = 0.25
			_add(cable, Vector3(0.18, 0.48, 0.12), HIPS, SPINE_LOW, Vector3(0.16, -0.42, 0.06))
		&"arson":
			_add(_cape(), Vector3(0.0, 1.25, 0.0), SPINE, NECK, Vector3(0.0, 0.0, 0.06))
		&"lunge":
			for side: float in [-1.0, 1.0]:
				_add(_box(Vector3(0.18, 0.08, 0.22), COLOR_STEEL), Vector3(0.27 * side, 1.4, 0.0),
					LEFT_ARM if side < 0.0 else RIGHT_ARM, NECK, Vector3(0.03 * side, 0.07, 0.0), SPINE)
		&"heartburst":
			var helmet := MeshInstance3D.new()
			var dome := SphereMesh.new()
			dome.radius = 0.17
			dome.height = 0.17
			dome.is_hemisphere = true
			dome.material = _material(COLOR_STEEL)
			helmet.mesh = dome
			_add(helmet, Vector3(0.0, 1.72, 0.0), HEAD, HEAD_TOP, Vector3(0.0, 0.1, 0.0))
		&"casing":
			var spike := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.05
			cone.height = 0.16
			cone.material = _material(COLOR_STEEL)
			spike.mesh = cone
			spike.rotation.x = -PI * 0.5
			_add(spike, Vector3(0.32, 0.95, -0.18), RIGHT_HAND, RIGHT_HAND, Vector3(0.0, 0.1, 0.0), RIGHT_FOREARM)
		_:
			return false
	return true


## `node` at `stand` under the mark now; on the model on `bone`, its axis up toward
## `toward` (from `from` when given: a limb's own way), at `at` in that frame.
func _add(node: Node3D, stand: Vector3, bone: String, toward: String, at: Vector3, from: String = "") -> void:
	node.position = stand
	add_child(node)
	_parts.append({"node": node, "bone": bone, "toward": toward, "from": from if from != "" else bone, "at": at})


func _process(delta: float) -> void:
	if _on_bones:
		set_process(false)
		return
	_looked += delta
	if _looked > LOOK_SEC:
		set_process(false)
		return
	to_bones()


## The parts onto the model's bones, once its skeleton is there. True when they are on.
func to_bones() -> bool:
	if _on_bones:
		return true
	var holder := get_parent() as Node3D
	if holder == null or not is_inside_tree():
		return false
	var skeletons := holder.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return false
	var skeleton := skeletons[0] as Skeleton3D
	for name_of: String in [LEFT_ARM, RIGHT_ARM]:
		if skeleton.find_bone(name_of) < 0:
			return false
	for part: Dictionary in _parts:
		for key: String in ["bone", "toward", "from"]:
			if skeleton.find_bone(String(part[key])) < 0:
				return false
	# Placed by the bones at rest (the skeleton's own space): the pose the model shows on
	# its first frames is not yet a pose; the attachment carries each part after it.
	var size := maxf(_rest(skeleton, LEFT_ARM).origin.distance_to(_rest(skeleton, RIGHT_ARM).origin), 0.01) / SPAN
	# The body's front in the skeleton's space: from a foot to its toes at rest (the mark
	# may hang under the enemy's root, put before its look turned to its facing).
	var forward := Vector3.ZERO
	if skeleton.find_bone(LEFT_TOES) >= 0 and skeleton.find_bone(LEFT_FOOT) >= 0:
		forward = _rest(skeleton, LEFT_TOES).origin - _rest(skeleton, LEFT_FOOT).origin
	if forward.length_squared() < 0.000001:
		var look := (holder.get(&"visual") as Node3D) if holder is Enemy else holder
		forward = skeleton.global_basis.inverse() * -(look if look != null else holder).global_basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD
	for i in _parts.size():
		var part := _parts[i]
		var rest := _rest(skeleton, String(part["bone"]))
		var up := _rest(skeleton, String(part["toward"])).origin - _rest(skeleton, String(part["from"])).origin
		up = up.normalized() if up.length_squared() > 0.000001 else Vector3.UP
		var back := (-forward - up * up.dot(-forward))
		back = back.normalized() if back.length_squared() > 0.0001 else -forward
		var side := up.cross(back).normalized()
		# -Z the body's front, +Z its back, +Y up its bone: the frame the parts were made in.
		var basis := Basis(side, up, back)
		var place := BoneAttachment3D.new()
		place.name = "GuardOn%d" % (i + 1)
		place.bone_name = String(part["bone"])
		skeleton.add_child(place)
		var node: Node3D = part["node"]
		node.reparent(place, false)
		# Its own turn at the capsule's heights dropped: on a bone it lies along it (the
		# spike out of the fist, the cable down from the belt).
		var want := Transform3D(basis.scaled_local(Vector3.ONE * size), rest.origin + basis * (part["at"] as Vector3) * size)
		node.transform = rest.affine_inverse() * want
	_on_bones = true
	return true


## True when the parts ride the model's bones (tests).
func is_on_bones() -> bool:
	return _on_bones


## The parts (tests, the probe).
func parts() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for part: Dictionary in _parts:
		if is_instance_valid(part["node"]):
			out.append(part["node"] as Node3D)
	return out


## `bone`'s rest in the skeleton's space.
static func _rest(skeleton: Skeleton3D, bone: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone))


## The cape: a sheet curved round the back (+Z), from over the shoulders down past the
## shoulder blades, wider at its hem; both faces drawn.
static func _cape() -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var half := deg_to_rad(CAPE_ARC_DEG) * 0.5
	for row in CAPE_ROWS + 1:
		var share := float(row) / CAPE_ROWS
		var y := lerpf(CAPE_TOP, CAPE_BOTTOM, share)
		var radius := lerpf(CAPE_RADIUS_TOP, CAPE_RADIUS_BOTTOM, share)
		for column in CAPE_COLUMNS + 1:
			var angle := lerpf(-half, half, float(column) / CAPE_COLUMNS)
			var out := Vector3(sin(angle), 0.0, cos(angle))
			vertices.append(out * radius + Vector3(0.0, y, 0.0))
			normals.append(out)
	var width := CAPE_COLUMNS + 1
	for row in CAPE_ROWS:
		for column in CAPE_COLUMNS:
			var a := row * width + column
			indices.append_array([a, a + width, a + 1, a + 1, a + width, a + width + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := _material(COLOR_ASBESTOS)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.name = "Cape"
	node.mesh = mesh
	return node


static func _torus(inner: float, outer: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.material = _material(color)
	node.mesh = torus
	return node


static func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _material(color)
	node.mesh = box
	return node


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	return material
