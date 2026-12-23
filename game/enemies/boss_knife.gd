## A knife of the Triple-Faced's cook (§7а.4: a fan of 7, 18 m/s): flies as a rivet does - stopped by walls and
## the hero, through standing enemies - and hurts as a knife (KNIFE_TAG). Looks like one of the model's three
## knives in turn; a rivet's head without the model.
class_name BossKnife
extends Rivet

const KNIFE_GROUP := &"boss_knives"
const KNIFE_TAG := &"knife"
const MODEL := "boss_knives"
## A knife this long in the world, m.
const LENGTH := 0.6

static var _knives: Array[ArrayMesh] = []
static var _cut: bool = false
static var _next: int = 0


func _ready() -> void:
	super._ready()
	name = "Knife"
	add_to_group(KNIFE_GROUP)
	Events.boss_fell.connect(_on_boss_fell)
	var knives := knife_meshes()
	if knives.is_empty():
		return
	var head := get_node_or_null(^"Head") as Node3D
	if head != null:
		head.visible = false
	var knife := MeshInstance3D.new()
	knife.name = "Blade"
	knife.mesh = knives[_next % knives.size()]
	_next += 1
	add_child(knife)


## Her fall ends her fight: her knives still in the air go with her, so none thrown before hurts him after.
func _on_boss_fell(boss: Node3D) -> void:
	if boss == source:
		queue_free()


## The three knives of the model, each its own mesh: the blade along -Z (ahead
## of the flying node), flat (its face up), LENGTH long. Empty without the model.
static func knife_meshes() -> Array[ArrayMesh]:
	if _cut:
		return _knives
	_cut = true
	var scene := PropModels.scene_of(MODEL)
	if scene == null:
		return _knives
	var node := scene.instantiate()
	var found := node.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		node.free()
		return _knives
	var source := found[0] as MeshInstance3D
	var material := source.get_active_material(0)
	var arrays := source.mesh.surface_get_arrays(0)
	node.free()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for piece in _pieces(verts, index):
		var knife := _knife_of(piece, verts, normals, uvs, index)
		if knife != null:
			if material != null:
				knife.surface_set_material(0, material)
			_knives.append(knife)
	return _knives


## The model's connected pieces of more than a few triangles: lists of the
## triangles (their first index) of each.
static func _pieces(verts: PackedVector3Array, index: PackedInt32Array) -> Array[PackedInt32Array]:
	# An Array, not a packed one: the joins below change it through calls.
	var root: Array[int] = []
	root.resize(verts.size())
	for i in verts.size():
		root[i] = i
	var by_place := {}
	for i in verts.size():
		var key := verts[i].snappedf(0.0001)
		if by_place.has(key):
			_join(root, i, by_place[key])
		else:
			by_place[key] = i
	for t in index.size() / 3:
		_join(root, index[t * 3], index[t * 3 + 1])
		_join(root, index[t * 3], index[t * 3 + 2])
	var groups := {}
	for t in index.size() / 3:
		var r := _find(root, index[t * 3])
		# Written back: a packed array out of a dictionary is a copy.
		var list: PackedInt32Array = groups.get(r, PackedInt32Array())
		list.append(t)
		groups[r] = list
	var out: Array[PackedInt32Array] = []
	for r in groups:
		if (groups[r] as PackedInt32Array).size() >= 20:
			out.append(groups[r])
	return out


static func _find(root: Array[int], x: int) -> int:
	while root[x] != x:
		root[x] = root[root[x]]
		x = root[x]
	return x


static func _join(root: Array[int], a: int, b: int) -> void:
	var ra := _find(root, a)
	var rb := _find(root, b)
	if ra != rb:
		root[rb] = ra


## One knife's triangles as a mesh: centred, its length (the main axis of its
## points) along -Z with the narrow end - the tip - ahead, its flat face up
## (the file lays the knives in its X-Y plane), LENGTH long.
static func _knife_of(triangles: PackedInt32Array, verts: PackedVector3Array, normals: PackedVector3Array,
		uvs: PackedVector2Array, index: PackedInt32Array) -> ArrayMesh:
	var used := _used_points(triangles, index)
	var centre := Vector3.ZERO
	for v: int in used:
		centre += verts[v]
	centre /= maxf(float(used.size()), 1.0)
	var along := _main_axis(used, verts, centre)
	var low := INF
	var high := -INF
	for v: int in used:
		var t := (verts[v] - centre).dot(along)
		low = minf(low, t)
		high = maxf(high, t)
	var tip := _tip_of(used, verts, centre, along, low, high)
	var scale := LENGTH / maxf(high - low, 0.001)
	# The file's tip -> -Z, the file's +Z (the knives' face) -> +Y.
	var z_axis := -tip
	var y_axis := Vector3(0.0, 0.0, 1.0)
	var x_axis := y_axis.cross(z_axis).normalized()
	var to_file := Basis(x_axis, y_axis, z_axis)
	return _laid(triangles, verts, normals, uvs, index, to_file.inverse(), centre, scale)


## The points (indices) the triangles use, as a set.
static func _used_points(triangles: PackedInt32Array, index: PackedInt32Array) -> Dictionary:
	var used := {}
	for t in triangles:
		for k in 3:
			used[index[t * 3 + k]] = true
	return used


## The main axis in the file's plane of the knives (X-Y), by the spread of the points.
static func _main_axis(used: Dictionary, verts: PackedVector3Array, centre: Vector3) -> Vector3:
	var xx := 0.0
	var xy := 0.0
	var yy := 0.0
	for v: int in used:
		var d := verts[v] - centre
		xx += d.x * d.x
		xy += d.x * d.y
		yy += d.y * d.y
	var angle := 0.5 * atan2(2.0 * xy, xx - yy)
	return Vector3(cos(angle), sin(angle), 0.0)


## The tip is the narrow end: the points near each end, how far off the axis.
static func _tip_of(used: Dictionary, verts: PackedVector3Array, centre: Vector3, along: Vector3, low: float, high: float) -> Vector3:
	var width_low := 0.0
	var width_high := 0.0
	for v: int in used:
		var d := verts[v] - centre
		var t := d.dot(along)
		var off := (d - along * t).length()
		if t < low + (high - low) * 0.15:
			width_low = maxf(width_low, off)
		elif t > high - (high - low) * 0.15:
			width_high = maxf(width_high, off)
	return along if width_high < width_low else -along


## The triangles' points turned by `into` about `centre`, times `size`, as one surface.
static func _laid(triangles: PackedInt32Array, verts: PackedVector3Array, normals: PackedVector3Array,
		uvs: PackedVector2Array, index: PackedInt32Array, into: Basis, centre: Vector3, size: float) -> ArrayMesh:
	var out_verts := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_uvs := PackedVector2Array()
	var out_index := PackedInt32Array()
	var remap := {}
	for t in triangles:
		for k in 3:
			var v := index[t * 3 + k]
			if not remap.has(v):
				remap[v] = out_verts.size()
				out_verts.append(into * (verts[v] - centre) * size)
				out_normals.append((into * normals[v]).normalized() if v < normals.size() else Vector3.UP)
				out_uvs.append(uvs[v] if v < uvs.size() else Vector2.ZERO)
			out_index.append(remap[v])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_verts
	arrays[Mesh.ARRAY_NORMAL] = out_normals
	arrays[Mesh.ARRAY_TEX_UV] = out_uvs
	arrays[Mesh.ARRAY_INDEX] = out_index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A knife's hit, not a rivet's.
func _hit_sound() -> StringName:
	return &"knife_hit"


func _strike(box: Hurtbox) -> void:
	var by: Node = source if is_instance_valid(source) else null
	box.take_hit(HitInfo.make(damage, HitInfo.KIND_CONTACT, by, direction, 0.0, KNIFE_TAG).afar())
