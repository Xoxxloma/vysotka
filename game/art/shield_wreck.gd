## A shield's glass broken (ShieldGlass): for CRACK_SEC it stands cracked where it broke, then its shards fall out of it,
## lie flat and shrink away. The room's own, not the enemy's: the glass breaks though that very shot killed him, and it
## goes with the room. No class_name: preload("res://art/shield_wreck.gd").
extends Node3D

const FALLEN := preload("res://art/fallen_piece.gd")
const SHARD := preload("res://art/shield_shard.tres")
const CRACK_SEC := 0.09
const GONE_SEC := 2.2
## A shard, m; out of the pane and up, m/s.
const SMALL := 0.12
const LARGE := 0.34
const OUT_SPEED := 1.4
const UP_SPEED := 3.0
## Lying a hair over the floor, each a little higher than the last: they never fight over it.
const LIES := 0.02
const LIES_STEP := 0.0008
## Over a pit it falls this deep past the floor.
const PIT_DEPTH := 3.0
const BRIGHT := Color(0.93, 0.95, 0.98, 0.62)
const DIM := Color(0.78, 0.81, 0.86, 0.45)
const SEED := 137

var _cracked: Array[MeshInstance3D] = []
var _pieces: Array[FALLEN] = []
var _shards: MultiMeshInstance3D
var _age: float = 0.0


func _init() -> void:
	name = "ShieldWreck"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The glass broken: its `parts` as they stand, a shard out of each of `spots` (the world's; -Z out of the pane), on the
## floor at `floor_y`, in `arena` (null: a floor all over). This node is in the tree.
func burst(parts: Array[MeshInstance3D], spots: Array[Transform3D], floor_y: float, arena: Arena) -> void:
	for part in parts:
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = part.material_override
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.set_instance_shader_parameter(&"crack", 1.0)
		add_child(copy)
		copy.global_transform = part.global_transform
		_cracked.append(copy)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for spot in spots:
		_pieces.append(_shard(spot, rng, floor_y, arena))
	_draw_shards()


func _shard(spot: Transform3D, rng: RandomNumberGenerator, floor_y: float, arena: Arena) -> FALLEN:
	var piece := FALLEN.new()
	var tilt := Basis(Vector3.BACK, rng.randf_range(-PI, PI)) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9))
	piece.from = Transform3D(spot.basis.orthonormalized() * tilt, spot.origin)
	piece.size = Vector3(rng.randf_range(SMALL, LARGE), rng.randf_range(SMALL, LARGE), 1.0)
	piece.gone = GONE_SEC
	piece.lay(Vector3.BACK)
	piece.way = -Flat.of(spot.basis.z).normalized() * rng.randf_range(0.0, OUT_SPEED)
	var up := rng.randf_range(0.0, UP_SPEED)
	piece.fall(up, floor_y + LIES + LIES_STEP * _pieces.size())
	if arena != null and arena.drop_at(spot.origin + piece.way * piece.air):
		piece.fall(up, floor_y - PIT_DEPTH)
	return piece


func _draw_shards() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = SHARD
	many.instance_count = _pieces.size()
	for i in _pieces.size():
		many.set_instance_color(i, BRIGHT if i % 2 == 0 else DIM)
	_shards = MultiMeshInstance3D.new()
	_shards.multimesh = many
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shards.visible = false
	add_child(_shards)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step
	_age += delta
	if _age < CRACK_SEC:
		return
	if not _shards.visible:
		for part in _cracked:
			part.visible = false
		_shards.visible = true
	# Placed in the world, wherever the room stands.
	var home := _shards.global_transform.affine_inverse()
	for i in _pieces.size():
		_pieces[i].age += delta
		_shards.multimesh.set_instance_transform(i, home * _pieces[i].pose())
	if _pieces.is_empty() or _pieces[0].is_gone():
		queue_free()
