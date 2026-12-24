## The Conductor's supporting foot on the floor in every clip: his clips are other bodies' (the lunge is the corps
## dancer's), each with its hips at a height of its own. After the clip is drawn his lowest sole, toe or knee (his back,
## his head as he lies) is found by a few points of each and the whole figure is moved by it - no height kept by hand, any height of his.
extends SkeletonModifier3D

const BONES: Array[String] = [
	"LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase", "LeftLeg", "RightLeg", "Spine2", "Head",
]
## The points kept of a bone's skin: the farthest one each of these ways.
const WAYS: Array[Vector3] = [
	Vector3.DOWN, Vector3(0.0, -1.0, 1.0), Vector3(0.0, -1.0, -1.0), Vector3(1.0, -1.0, 0.0), Vector3(-1.0, -1.0, 0.0),
	Vector3.FORWARD, Vector3.BACK,
]

## In a stride he rides this high over his lowest step and no higher (m): past it both feet are in the air, a run's
## flight, and pulling them down would throw his whole body up and down.
const RIDE := 0.05
## The moments of the stride's clip looked at for its lowest step.
const SAMPLES := 30
## He comes down to the floor no quicker than this (m/s).
const FALL := 5.0

## He runs or walks: his feet leave the floor between the steps.
var striding: bool = false
## Moved so that the lowest point lies on the floor (y 0 of its parent).
var stand: Node3D
## The lowest step of his stride (m).
var _step: float = INF
var _told: float = 0.0
## Bone -> the points of its skin, in the bone's space.
var _points: Dictionary[int, PackedVector3Array] = {}


## The points of the skinned one of `meshes` his feet and shins lead; false without them.
func build(meshes: Array[MeshInstance3D], p_stand: Node3D) -> bool:
	stand = p_stand
	var skeleton := get_skeleton()
	for mesh in meshes:
		if mesh.skin == null:
			continue
		for bone_name in BONES:
			var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
			var found := _led_by(mesh, bone, skeleton)
			if not found.is_empty():
				_points[bone] = found
	return not _points.is_empty()


## The clip he runs on: its lowest step.
func learn_stride(clip: Animation) -> void:
	_step = INF
	for index in SAMPLES:
		var poses := MixamoClip.pose_at(clip, get_skeleton(), clip.length * index / SAMPLES)
		_step = minf(_step, _lowest(func(bone: int) -> Transform3D: return poses[bone]) - stand.position.y)


## One frame of his look's own time.
func advance(delta: float) -> void:
	_told += delta


## How high his lowest point is over the floor (m, in `stand`'s parent's space), `pose_of` telling a bone's pose.
func _lowest(pose_of: Callable) -> float:
	var to_floor := (stand.get_parent() as Node3D).global_transform.affine_inverse() * get_skeleton().global_transform
	var lowest := INF
	for bone in _points:
		var at := to_floor * (pose_of.call(bone) as Transform3D)
		for point in _points[bone]:
			lowest = minf(lowest, (at * point).y)
	return lowest


func _process_modification() -> void:
	if stand == null or _points.is_empty():
		return
	var low := _lowest(get_skeleton().get_bone_global_pose) - stand.position.y
	var wanted := -minf(low, _step + RIDE) if striding else -low
	# Out of the floor at once, down to it as he falls.
	stand.position.y = maxf(wanted, stand.position.y - FALL * _told)
	_told = 0.0


static func _led_by(mesh: MeshInstance3D, bone: int, skeleton: Skeleton3D) -> PackedVector3Array:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := floori(float(weights.size()) / maxi(vertices.size(), 1))
	var bind := -1
	for index in mesh.skin.get_bind_count():
		if mesh.skin.get_bind_bone(index) == bone or mesh.skin.get_bind_name(index) == skeleton.get_bone_name(bone):
			bind = index
	var out := PackedVector3Array()
	if bind < 0:
		return out
	var own := PackedVector3Array()
	for index in vertices.size():
		for step in each:
			if bones[index * each + step] == bind and weights[index * each + step] > 0.5:
				own.append(vertices[index])
	var to_bone := mesh.skin.get_bind_pose(bind)
	for way in WAYS:
		var best := Vector3.ZERO
		var far := -INF
		for point in own:
			# The file stands as it is drawn: y up, his front +z.
			if point.dot(way) > far:
				far = point.dot(way)
				best = point
		if far > -INF:
			out.append(to_bone * best)
	return out
