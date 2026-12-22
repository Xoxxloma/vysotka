## Task 105.3 (docs/levels/tier4.md §1.0 «Рампа»): the footlights - a row of
## lamps at the stage's edge, 0.4 m high, in sections of 2 m; set by the room
## from `from` to `to` (the room's XZ, along an axis of it), `inward` towards the
## hall. A low wall for the hero and the enemies (a body of the world, a block of
## the room's layout): an enemy knocked into it is stunned as by any wall (§2.15).
## Only two of its sections are live (they spark): one knocked or thrown into
## such is out, the enemies within 2 m stunned, the section dark for
## `env/recharge` - a switchboard (EnvTarget, bare, along the section); never the
## brute (§2.17). Two, not all: a row of switchboards would give 10-14 places to
## kill and the hall would be won by one push north. The lamps are dim amber
## facing the curtain - no light of theirs on the floor (art bible §2.7). The
## model is tier 4's «footlights» (art/props/palace_footlights) - a stand-in
## of Godot's till it comes.
## No class_name: preload("res://rooms/palace/footlights.gd").
extends Node3D

const GROUP := &"palace_footlights"
const SECTION := 2.0
const HIGH := 0.4
const DEEP := 0.5
const LIVE := 2
## A body touches a live section this far past its face.
const SHOCK_REACH := 0.15
const MODEL := "palace_footlights"
const LAMPS := 4
const SPARKS := 4
const COLOR_LAMP_OFF := Color(0.2, 0.18, 0.16)
const COLOR_SPARK := Color(1.0, 0.96, 0.78)
const PF := preload("res://rooms/palace/palace_floor.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")

var from: Vector2 = Vector2(-4.0, 0.0)
var to: Vector2 = Vector2(4.0, 0.0)
var inward: Vector2 = Vector2(0.0, 1.0)
## The live sections' indices; empty: LIVE of them, a quarter and three quarters along.
var live: PackedInt32Array = PackedInt32Array()

var _sections: int = 1
var _panels: Dictionary[int, EnvTarget] = {}
var _lamps: Dictionary[int, Array] = {}
var _sparks: Dictionary[int, Array] = {}
var _clock: float = 0.0
var _arena: Arena
var _blocked: RoomLayout
var _rect: Rect2 = Rect2()


func setup(p_from: Vector2, p_to: Vector2, p_inward: Vector2, p_live: PackedInt32Array = PackedInt32Array()) -> Node3D:
	from = p_from
	to = p_to
	inward = p_inward.normalized() if p_inward.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	live = p_live
	return self


## Its length and its sections' count (each about SECTION long).
func length() -> float:
	return from.distance_to(to)


func sections() -> int:
	return _sections


## The live sections (their indices along it, from `from`).
func live_sections() -> PackedInt32Array:
	var out := PackedInt32Array()
	for index: int in _panels:
		out.append(index)
	out.sort()
	return out


## The shock of the section `index` (null for a dead one).
func panel(index: int) -> EnvTarget:
	return _panels.get(index, null)


func _ready() -> void:
	add_to_group(GROUP)
	name = "Footlights%d" % get_index()
	var middle := (from + to) * 0.5
	position = Vector3(middle.x, 0.0, middle.y)
	var along := (to - from).normalized()
	# Its +Z to the hall, its +X along it (a right-handed turn: the sections
	# counted along +X).
	var side := Vector2(along.y, -along.x)
	if side.dot(inward) < 0.0:
		side = -side
	var z := Vector3(side.x, 0.0, side.y)
	basis = Basis(Vector3.UP.cross(z), Vector3.UP, z)
	_sections = maxi(roundi(length() / SECTION), 1)
	if live.is_empty():
		for share: float in [0.25, 0.75]:
			var index := clampi(floori(_sections * share), 0, _sections - 1)
			if not live.has(index) and live.size() < LIVE:
				live.append(index)
	_build()
	_arena = PF.arena_of(self)
	_rect = _footprint(_arena)
	_blocked = _arena.layout if _arena != null else null
	PF.block(_arena, _rect)


func _exit_tree() -> void:
	if _blocked != null and _rect.has_area():
		PF.unblock(_arena, _rect, _blocked)
		_blocked = null


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_clock += delta
	for index: int in _panels:
		var target := _panels[index]
		var ready := is_instance_valid(target) and target.is_ready()
		for lamp: MeshInstance3D in _lamps.get(index, []):
			lamp.material_override = STAND_INS.glow(STAND_INS.COLOR_AMBER) if ready else STAND_INS.material(COLOR_LAMP_OFF)
		var dots: Array = _sparks.get(index, [])
		for spark_index in dots.size():
			var spark: MeshInstance3D = dots[spark_index]
			spark.visible = ready and fposmod(_clock * 9.0 + spark_index * 0.29, 1.0) < 0.35


## Its box in the room's XZ (along an axis: its rect).
func _footprint(arena: Arena) -> Rect2:
	var p := PF.local(arena, global_transform * Vector3(-length() * 0.5, 0.0, -DEEP * 0.5))
	var q := PF.local(arena, global_transform * Vector3(length() * 0.5, 0.0, DEEP * 0.5))
	var lo := Vector2(minf(p.x, q.x), minf(p.y, q.y))
	var hi := Vector2(maxf(p.x, q.x), maxf(p.y, q.y))
	return Rect2(lo, hi - lo)


func _build() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(length(), HIGH, DEEP)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, HIGH * 0.5, 0.0)
	body.add_child(collision)
	add_child(body)
	var each := length() / _sections
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.07
	lamp_mesh.height = 0.1
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.035
	spark_mesh.height = 0.07
	spark_mesh.material = STAND_INS.glow(COLOR_SPARK)
	for index in _sections:
		var x := -length() * 0.5 + each * (index + 0.5)
		var section := EnvTarget._model(MODEL, Vector3(each, HIGH, DEEP))
		if section == null:
			section = _stand_in(each)
		section.name = "Section%d" % index
		section.position = Vector3(x, 0.0, 0.0)
		add_child(section)
		var lamps: Array[MeshInstance3D] = []
		for lamp_index in LAMPS:
			var lamp := MeshInstance3D.new()
			lamp.name = "Lamp%d_%d" % [index, lamp_index]
			lamp.mesh = lamp_mesh
			lamp.material_override = STAND_INS.glow(STAND_INS.COLOR_AMBER)
			lamp.position = Vector3(x + each * ((lamp_index + 0.5) / LAMPS - 0.5), HIGH + 0.02, -DEEP * 0.15)
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(lamp)
			lamps.append(lamp)
		_lamps[index] = lamps
		if not live.has(index):
			continue
		var target := EnvTarget.new().setup(EnvTarget.KIND_PANEL, Vector2(x, 0.0), Vector2(0.0, 1.0))
		target.bare = true
		target.span = each
		target.reach = DEEP * 0.5 + SHOCK_REACH
		add_child(target)
		target.name = "Live%d" % index
		_panels[index] = target
		var dots: Array[MeshInstance3D] = []
		for spark_index in SPARKS:
			var spark := MeshInstance3D.new()
			spark.name = "Spark%d_%d" % [index, spark_index]
			spark.mesh = spark_mesh
			spark.position = Vector3(x + each * (0.4 * sin(spark_index * 2.3)), HIGH * (0.5 + 0.4 * cos(spark_index * 1.7)), DEEP * 0.5 + 0.03)
			spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spark.visible = false
			add_child(spark)
			dots.append(spark)
		_sparks[index] = dots


## A trough of dark wood and steel, a muted gilt edge on its hall side.
func _stand_in(each: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = STAND_INS.NAME
	holder.add_child(STAND_INS.box("Trough", Vector3(each - 0.02, HIGH, DEEP), Vector3(0.0, HIGH * 0.5, 0.0), STAND_INS.COLOR_WOOD))
	holder.add_child(STAND_INS.box("Edge", Vector3(each - 0.02, 0.05, 0.04), Vector3(0.0, HIGH - 0.03, DEEP * 0.5), STAND_INS.COLOR_GILT))
	holder.add_child(STAND_INS.box("Hoods", Vector3(each - 0.1, 0.06, DEEP * 0.5), Vector3(0.0, HIGH + 0.03, -DEEP * 0.1), STAND_INS.COLOR_GRAPHITE))
	return holder
