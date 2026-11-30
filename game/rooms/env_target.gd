## A switchboard or a steam pipe on a wall of a room (task 2, A2.2; rules
## §2.16-19): an enemy thrown into it, or knocked back into it faster than
## `shaft/min_speed`, is taken out at once — a shock, a jet of steam — and the
## object is spent for `env/recharge`. Not the brute: too heavy for the throw,
## too heavy for this. Harmless to the player and in nobody's way. Built by
## EnvTargets.
##
## It reads as the shaft does (§2.19, after the author's demo): the shaft's white
## and black edge round it, and an idle effect while it works — the panel
## sparks, the pipe steams; spent, it goes quiet until it works again.
##
## The kill is a lethal hit of the kind and the source of whatever sent the
## enemy flying (as the fall down the shaft), tagged with the object (TAGS); then
## Events.env_took(enemy, what).
class_name EnvTarget
extends Node3D

const GROUP := &"env_targets"
const KIND_PANEL := &"panel"
const KIND_PIPE := &"pipe"
const KIND_HATCH := &"hatch"
## The tag of the lethal hit, by the object.
const TAGS: Dictionary[StringName, StringName] = {
	KIND_PANEL: &"env_panel",
	KIND_PIPE: &"env_pipe",
	KIND_HATCH: &"env_hatch",
}
## A body this near the object's place on the wall (beyond its radius) touches it.
const REACH := 0.7
## The colour of the grey stand-ins and of the effects: no signal colour (§10.8).
const COLOR_BODY := Color(0.46, 0.48, 0.52)
const COLOR_SPARK := Color(1.0, 0.96, 0.78)
const COLOR_STEAM := Color(0.92, 0.94, 0.96)
## The edge round it: bars this wide, standing this far off the wall.
const EDGE_BAR := 0.09
const EDGE_DEPTH := 0.03
## Sparks of the panel: how many, how long each shows.
const SPARKS := 5
const SPARK_SEC := 0.07
## Puffs of the pipe: how many, how long one rises, how high.
const PUFFS := 3
const PUFF_SEC := 1.4
const PUFF_RISE := 1.2
const BURST_SEC := 0.35

var kind: StringName = KIND_PANEL
## Its place: a point on the inner face of the wall, and the way into the room.
var point: Vector2 = Vector2.ZERO
var inward: Vector2 = Vector2(0.0, 1.0)

var _size: Vector3 = Vector3.ONE
var _lift: float = 0.0
var _spent_left: float = 0.0
var _burst_left: float = 0.0
var _clock: float = 0.0
var _burst: MeshInstance3D
var _sparks: Array[MeshInstance3D] = []
var _spark_left: PackedFloat32Array = PackedFloat32Array()
var _puffs: Array[MeshInstance3D] = []
var _puff_materials: Array[StandardMaterial3D] = []
var _rng := RandomNumberGenerator.new()


## True when `tag` is the tag of a kill by the surroundings (a hatch too).
static func is_env_tag(tag: StringName) -> bool:
	return TAGS.values().has(tag)


## The object `kind` at `p_point` on a wall facing `p_inward`. Call before add_child().
func setup(p_kind: StringName, p_point: Vector2, p_inward: Vector2) -> EnvTarget:
	kind = p_kind
	point = p_point
	inward = p_inward.normalized()
	return self


func _ready() -> void:
	name = "%s%d" % [String(kind).capitalize(), get_index()]
	add_to_group(GROUP)
	position = Vector3(point.x, 0.0, point.y)
	# Its +Z looks into the room, as the props' models do.
	rotation.y = atan2(inward.x, inward.y)
	_rng.seed = hash([kind, point])
	_build()


func _process(delta: float) -> void:
	_clock += delta
	if _spent_left > 0.0:
		_spent_left = maxf(_spent_left - delta, 0.0)
	if _burst_left > 0.0:
		_burst_left -= delta
		_burst.visible = _burst_left > 0.0
		_burst.scale = Vector3.ONE * (1.0 + (BURST_SEC - _burst_left) * 3.0)
	var live := is_ready()
	for index in _sparks.size():
		_spark_left[index] -= delta
		if _spark_left[index] <= 0.0:
			_spark_left[index] = _rng.randf_range(SPARK_SEC, SPARK_SEC * 4.0)
			_sparks[index].visible = live and _rng.randf() < 0.5
			_sparks[index].position = Vector3(
				_rng.randf_range(-_size.x, _size.x) * 0.45, _lift + _rng.randf_range(0.05, 0.95) * _size.y, _size.z + 0.04
			)
	for index in _puffs.size():
		var phase := fposmod(_clock / PUFF_SEC + float(index) / PUFFS, 1.0)
		var puff := _puffs[index]
		puff.visible = live
		puff.position = Vector3(0.0, _lift + _size.y * 0.55 + phase * PUFF_RISE, _size.z + 0.15 + phase * 0.35)
		puff.scale = Vector3.ONE * (0.4 + phase * 1.2)
		_puff_materials[index].albedo_color = Color(COLOR_STEAM, 0.45 * (1.0 - phase))


## Works now: not spent.
func is_ready() -> bool:
	return _spent_left <= 0.0


## Seconds it stays spent.
func spent_left() -> float:
	return _spent_left


## True while its idle effect shows: it works.
func is_live() -> bool:
	return is_ready()


## True when `enemy`'s body touches the object.
func touches(enemy: Enemy) -> bool:
	var at := Vector2(enemy.global_position.x, enemy.global_position.z)
	var place := Vector2(global_position.x, global_position.z)
	return at.distance_to(place) <= enemy.body_radius + REACH


## Takes `enemy` out if it can (ready, not the brute): true when it did.
## `blame_kind`, `blame_source`: what sent it flying.
func take(enemy: Enemy, blame_kind: StringName, blame_source: Node) -> bool:
	if not is_ready() or enemy.stops_thrown() or enemy.health == null or enemy.health.is_dead():
		return false
	_spent_left = Tuning.f(&"env/recharge", EnvTargets.DEFAULTS[&"env/recharge"])
	_burst_left = BURST_SEC
	_burst.visible = true
	Events.env_took.emit(enemy, kind)
	var hit := HitInfo.make(enemy.health.hp + enemy.health.max_hp, blame_kind, blame_source, Vector3.ZERO, 0.0, TAGS[kind])
	hit.true_damage = true
	enemy.health.invulnerable = false
	enemy.health.apply_hit(hit)
	return true


func _build() -> void:
	_size = Vector3(0.6, 0.8, 0.2) if kind == KIND_PANEL else Vector3(0.6, 2.6, 0.5)
	_lift = 0.9 if kind == KIND_PANEL else 0.0
	var model_name := "electrical_panel" if kind == KIND_PANEL else "pipe_cluster"
	var body := _model(model_name, _size)
	if body == null:
		body = _box(_size)
	body.position = Vector3(0.0, _lift, _size.z * 0.5)
	add_child(body)
	# The shaft's edge round it, on the wall.
	var edge := EnvTargets.striped_frame(Vector2(_size.x, _size.y), EDGE_BAR, EDGE_DEPTH)
	edge.name = "Edge"
	edge.position = Vector3(0.0, _lift + _size.y * 0.5, EDGE_DEPTH * 0.5)
	add_child(edge)
	if kind == KIND_PANEL:
		var spark_material := _glow(COLOR_SPARK)
		for index in SPARKS:
			var dot := SphereMesh.new()
			dot.radius = 0.035
			dot.height = 0.07
			dot.material = spark_material
			var spark := MeshInstance3D.new()
			spark.name = "Spark%d" % index
			spark.mesh = dot
			spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spark.visible = false
			add_child(spark)
			_sparks.append(spark)
			_spark_left.append(0.0)
	else:
		for index in PUFFS:
			var material := _glow(COLOR_STEAM)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var ball := SphereMesh.new()
			ball.radius = 0.2
			ball.height = 0.4
			ball.material = material
			var puff := MeshInstance3D.new()
			puff.name = "Steam%d" % index
			puff.mesh = ball
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)
			_puffs.append(puff)
			_puff_materials.append(material)
	var flash := _glow(COLOR_SPARK if kind == KIND_PANEL else COLOR_STEAM)
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.albedo_color.a = 0.7
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.35
	puff_mesh.height = 0.7
	puff_mesh.material = flash
	_burst = MeshInstance3D.new()
	_burst.name = "Burst"
	_burst.mesh = puff_mesh
	_burst.position = Vector3(0.0, _lift + _size.y * 0.5, 0.6)
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.visible = false
	add_child(_burst)


static func _glow(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	return material


## The prop's model brought to `size` (its height), its back to the wall; null
## without the model (a clone without Git LFS).
static func _model(model_name: String, size: Vector3) -> Node3D:
	var scene := ObstacleLook.scene_of(model_name)
	if scene == null:
		return null
	var box := ObstacleLook.bounds_of(model_name)
	var scale := minf(size.y / maxf(box.size.y, 0.001), size.x / maxf(box.size.x, 0.001))
	var model := scene.instantiate() as Node3D
	model.scale = Vector3.ONE * scale
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	var holder := Node3D.new()
	holder.name = "Model"
	holder.add_child(model)
	return holder


static func _box(size: Vector3) -> Node3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_BODY
	material.roughness = 0.7
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = Vector3(0.0, size.y * 0.5, 0.0)
	var holder := Node3D.new()
	holder.name = "Stand-in"
	holder.add_child(mesh)
	return holder
