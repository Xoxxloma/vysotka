## A switchboard or a steam pipe on a wall of a room (task 2, A2.2; rules
## §2.16-19): an enemy thrown into it, or knocked back into it faster than
## `shaft/min_speed`, is taken out at once — a shock, a jet of steam — and the
## object is spent for `env/recharge` (it sparks or hisses: its lamp flickers).
## Not the brute: too heavy for the throw, too heavy for this. Harmless to the
## player and in nobody's way. Built by EnvTargets.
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
## Light rim, lamp and the colours of the grey stand-ins: no signal colour (§10.8).
const COLOR_BODY := Color(0.46, 0.48, 0.52)
const COLOR_RIM := Color(0.86, 0.88, 0.9)
## The width of a bar of the rim.
const RIM_BAR := 0.05
const COLOR_LAMP := Color(0.95, 0.95, 0.88)
const FLICKER_HZ := 12.0
const BURST_SEC := 0.35

var kind: StringName = KIND_PANEL
## Its place: a point on the inner face of the wall, and the way into the room.
var point: Vector2 = Vector2.ZERO
var inward: Vector2 = Vector2(0.0, 1.0)

var _spent_left: float = 0.0
var _burst_left: float = 0.0
var _lamp: MeshInstance3D
var _burst: MeshInstance3D
var _lamp_material: StandardMaterial3D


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
	_build()


func _process(delta: float) -> void:
	if _spent_left > 0.0:
		_spent_left = maxf(_spent_left - delta, 0.0)
	if _burst_left > 0.0:
		_burst_left -= delta
		_burst.visible = _burst_left > 0.0
		_burst.scale = Vector3.ONE * (1.0 + (BURST_SEC - _burst_left) * 3.0)
	var on := is_ready() or int(Time.get_ticks_msec() / 1000.0 * FLICKER_HZ) % 3 == 0
	_lamp.visible = on
	_lamp_material.albedo_color = COLOR_LAMP if is_ready() else COLOR_LAMP.darkened(0.3)


## Works now: not spent.
func is_ready() -> bool:
	return _spent_left <= 0.0


## Seconds it stays spent.
func spent_left() -> float:
	return _spent_left


## True when `enemy`'s body touches the object.
func touches(enemy: Enemy) -> bool:
	var at := Vector2(enemy.global_position.x, enemy.global_position.z)
	var place := Vector2(global_position.x, global_position.z)
	return at.distance_to(place) <= enemy.body_radius + REACH


## Takes `enemy` out if it can (ready, not the brute): true when it did.
## `blame`: the kind and the source of whatever sent it flying.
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
	var size := Vector3(0.6, 0.8, 0.2) if kind == KIND_PANEL else Vector3(0.6, 2.6, 0.5)
	var lift := 0.9 if kind == KIND_PANEL else 0.0
	var model_name := "electrical_panel" if kind == KIND_PANEL else "pipe_cluster"
	var body := _model(model_name, size)
	if body == null:
		body = _box(size)
	body.position = Vector3(0.0, lift, size.z * 0.5)
	add_child(body)
	# The light rim it is read by: a thin frame round it on the wall.
	var rim_material := StandardMaterial3D.new()
	rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim_material.albedo_color = COLOR_RIM
	var rim := Node3D.new()
	rim.name = "Rim"
	rim.position = Vector3(0.0, lift + size.y * 0.5, 0.02)
	add_child(rim)
	var outer := Vector2(size.x + 0.16, size.y + 0.16)
	for side: Vector2 in [Vector2(0.0, 1.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0)]:
		var bar := BoxMesh.new()
		bar.size = Vector3(outer.x if side.y != 0.0 else RIM_BAR, RIM_BAR if side.y != 0.0 else outer.y, 0.02)
		bar.material = rim_material
		var piece := MeshInstance3D.new()
		piece.mesh = bar
		piece.position = Vector3(side.x * (outer.x - RIM_BAR) * 0.5, side.y * (outer.y - RIM_BAR) * 0.5, 0.0)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.add_child(piece)
	_lamp_material = StandardMaterial3D.new()
	_lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_material.albedo_color = COLOR_LAMP
	var bulb := SphereMesh.new()
	bulb.radius = 0.07
	bulb.height = 0.14
	bulb.material = _lamp_material
	_lamp = MeshInstance3D.new()
	_lamp.name = "Lamp"
	_lamp.mesh = bulb
	_lamp.position = Vector3(0.0, lift + size.y + 0.15, 0.12)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp)
	var puff := SphereMesh.new()
	puff.radius = 0.35
	puff.height = 0.7
	var puff_material := StandardMaterial3D.new()
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.albedo_color = Color(COLOR_LAMP, 0.7)
	puff.material = puff_material
	_burst = MeshInstance3D.new()
	_burst.name = "Burst"
	_burst.mesh = puff
	_burst.position = Vector3(0.0, lift + size.y * 0.5, 0.6)
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.visible = false
	add_child(_burst)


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
