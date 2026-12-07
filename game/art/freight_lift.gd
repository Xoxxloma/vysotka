## Task 29, §2 (the author's tasks/29_elevator.md): the freight lift through a
## shaft on tiers 1-2. It is background with no mechanics: no body, it crushes
## no one, nothing about it is explained.
##
## Every `lift/period_min`..`lift/period_max` s (its own RNG, never the run's)
## a warning of `lift/warn` s comes first. The hum sounds (Events.lift_warned),
## the shaft's cables tremble, its amber lamp blinks, and a light grows from the
## side the cabin comes from. Then the pass of `lift/pass` s, up or down at
## random (Events.lift_passed: the cage's clang); as the cabin's floor goes by
## the room's floor, the thud of the joint (Events.lift_clanged).
##
## Everything over `lift/cut_from` m dissolves (lift_cut.gdshader), as the walls
## are cut: the cabin leaves the shaft and goes up without hiding the fight.
## The shaft room's cabin hangs still in its shaft (the lead: its image; the
## lift_cage kit), so no lift runs there. A room has one shaft, so its lifts
## never pass at once. Off in the tests (TestCase pins `lift/on` 0).
class_name FreightLift
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"lift/on": 1.0,
	&"lift/period_min": 20.0,
	&"lift/period_max": 40.0,
	&"lift/warn": 2.5,
	&"lift/pass": 1.75,
	&"lift/cut_from": 2.0,
	&"lift/cut_band": 0.6,
	&"lift/lamp_energy": 1.5,
	&"lift/blink": 3.0,
	&"lift/glow_energy": 3.0,
}
enum Phase { IDLE, WARN, PASS }

const NAME := "FreightLift"
const CABIN_NAME := "Cabin"
const CABIN_PROP := "lift_cabin"
const PANEL_PROP := "ai_module_small"
## The shaft room's cabin hangs still: no lift runs in it.
const PARKED: Array[String] = ["t2_shaft_room"]
## The cabin's floor runs between these heights: from under the well's bottom
## (ShaftLook.PIT_DEPTH) to past the cut, up or the other way.
const LOW := -6.0
const HIGH := 6.0
## The cabin this far inside the shaft's edge on each side.
const MARGIN := 0.15
## Without its model: a stand-in of geometry this high.
const STAND_IN_HEIGHT := 2.6
const CABLES := 3
const CABLE_APART := 0.14
const CABLE_RISE := 8.0
## The amber panel (the overlay H8, ai_module_small) on its post at a front corner.
const PANEL_POST := 1.1
const PANEL_SIZE := 0.34
const COLOR_STEEL := Color(0.3, 0.31, 0.33)
## The lamp's amber (h 0.075: under the allies' ochre 0.10, a hazard's warm).
const LAMP_COLOR := Color(1.0, 0.55, 0.12)
const LAMP_REACH := 2.5
## The light that grows ahead of the cabin and rides with it: cold, as the shaft's.
const GLOW_COLOR := Color(0.78, 0.84, 1.0)
const GLOW_REACH := 5.0
## The warning's light from below starts this deep, from above this high.
const GLOW_DEEP := -4.0
const GLOW_HIGH := 4.5
const TREMBLE := 0.035
const CUT_SHADER := preload("res://art/lift_cut.gdshader")
const META_SOURCES := &"lift_cut_sources"

var hole: Rect2 = Rect2()
## The room's floor in the lift's space.
var top: float = 0.0
var phase: Phase = Phase.IDLE
var up: bool = true
var passes: int = 0
var cabin: Node3D
var _left: float = 0.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()
var _cables: Array[Node3D] = []
var _cable_turns: Array[float] = []
var _lens: MeshInstance3D
var _lens_off: Material
var _lens_on: StandardMaterial3D
var _lamp_light: OmniLight3D
var _glow: OmniLight3D
var _clanged: bool = false
var _cut_key: Vector2 = Vector2(-1.0, -1.0)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## True when a lift runs through the shaft of `layout`: a lift's (not the
## furnace's), with railings (not the ventilation's torn hole), not parked.
static func runs_in(layout: RoomLayout) -> bool:
	if not layout.has_shaft() or not layout.railings or layout.pit_look != RoomLayout.PIT_LIFT:
		return false
	return not PARKED.any(func(id: String) -> bool: return String(layout.id).begins_with(id))


## A lift for the shaft `hole` of `layout` whose floor is at `top`.
static func make(layout: RoomLayout, shaft: Rect2, floor_top: float) -> FreightLift:
	var lift := FreightLift.new()
	lift.name = NAME
	lift.hole = shaft
	lift.top = floor_top
	lift._rng.seed = hash([String(layout.id), shaft, Time.get_ticks_usec()])
	return lift


func _ready() -> void:
	register()
	var edge := get_parent()
	if edge != null:
		for node in edge.get_children():
			if node is MeshInstance3D and String(node.name).begins_with("Cable"):
				_cables.append(node)
				_cable_turns.append((node as Node3D).rotation.z)
		var lamp := edge.get_node_or_null(NodePath(ShaftLook.LAMP_NAME)) as Node3D
		if lamp != null:
			_lens = lamp.get_node_or_null(^"Lens") as MeshInstance3D
	_left = next_wait()
	# The shaft's cables over the cut dissolve too - with the lift on (the
	# tests' rooms keep their plain steel: TestCase pins lift/on 0).
	if tuned(&"lift/on") >= 0.5:
		_cut_cables()


func _cut_cables() -> void:
	_cut_key = Vector2(tuned(&"lift/cut_from"), tuned(&"lift/cut_band"))
	for cable in _cables:
		cut(cable)


## How long till the next warning: `lift/period_min`..`lift/period_max`.
func next_wait() -> float:
	var a := tuned(&"lift/period_min")
	var b := tuned(&"lift/period_max")
	return _rng.randf_range(minf(a, b), maxf(a, b))


## Up or down, at random.
func choose_up() -> bool:
	return _rng.randf() < 0.5


func _process(delta: float) -> void:
	if tuned(&"lift/on") < 0.5:
		if phase != Phase.IDLE:
			_end()
		return
	_clock += delta
	_left -= delta
	match phase:
		Phase.IDLE:
			if _left <= 0.0:
				_warn()
		Phase.WARN:
			var t := 1.0 - clampf(_left / maxf(tuned(&"lift/warn"), 0.01), 0.0, 1.0)
			_blink()
			_tremble(t)
			if _glow != null:
				var from := GLOW_DEEP if up else GLOW_HIGH
				_glow.position = Vector3(hole.get_center().x, top + lerpf(from, from * 0.25, t), hole.get_center().y)
				_glow.light_energy = tuned(&"lift/glow_energy") * t
			if _left <= 0.0:
				_pass()
		Phase.PASS:
			var t := 1.0 - clampf(_left / maxf(tuned(&"lift/pass"), 0.01), 0.0, 1.0)
			var y := lerpf(LOW, HIGH, t) if up else lerpf(HIGH, LOW, t)
			cabin.position = Vector3(hole.get_center().x, top + y, hole.get_center().y)
			if _glow != null:
				_glow.position = cabin.position + Vector3(0.0, 1.2, 0.0)
				_glow.light_energy = tuned(&"lift/glow_energy") * (1.0 - t * t)
			if not _clanged and (y >= 0.0 if up else y <= 0.0):
				_clanged = true
				Events.lift_clanged.emit(floor_point())
			_blink()
			_tremble(1.0 - t)
			if _left <= 0.0:
				_end()


## The shaft's middle at the room's floor, in the world.
func floor_point() -> Vector3:
	return to_global(Vector3(hole.get_center().x, top, hole.get_center().y))


func _warn() -> void:
	phase = Phase.WARN
	up = choose_up()
	_left = tuned(&"lift/warn")
	_lamp(true)
	_glow = OmniLight3D.new()
	_glow.name = "LiftGlow"
	_glow.light_color = GLOW_COLOR
	_glow.light_energy = 0.0
	_glow.omni_range = GLOW_REACH
	_glow.shadow_enabled = false
	add_child(_glow)
	Events.lift_warned.emit(floor_point(), up)


func _pass() -> void:
	phase = Phase.PASS
	_left = tuned(&"lift/pass")
	if cabin == null:
		cabin = build_cabin(hole)
		add_child(cabin)
		cut(cabin)
	elif Vector2(tuned(&"lift/cut_from"), tuned(&"lift/cut_band")) != _cut_key:
		cut(cabin)
	if Vector2(tuned(&"lift/cut_from"), tuned(&"lift/cut_band")) != _cut_key:
		_cut_cables()
	cabin.position = Vector3(hole.get_center().x, top + (LOW if up else HIGH), hole.get_center().y)
	cabin.visible = true
	_clanged = false
	Events.lift_passed.emit(floor_point(), up)


func _end() -> void:
	phase = Phase.IDLE
	if cabin != null:
		cabin.visible = false
	_lamp(false)
	if _glow != null:
		_glow.queue_free()
		_glow = null
	for index in _cables.size():
		_cables[index].rotation.z = _cable_turns[index]
	passes += 1
	_left = next_wait()


## The lamp lit (its lens amber, its light) or dark.
func _lamp(lit: bool) -> void:
	if _lens == null:
		return
	if lit:
		if _lens_on == null:
			_lens_off = _lens.material_override
			_lens_on = StandardMaterial3D.new()
			_lens_on.albedo_color = LAMP_COLOR
			_lens_on.emission_enabled = true
			_lens_on.emission = LAMP_COLOR
			_lens_on.emission_energy_multiplier = 2.0
		if _lamp_light == null:
			_lamp_light = OmniLight3D.new()
			_lamp_light.name = "LampLight"
			_lamp_light.light_color = LAMP_COLOR
			_lamp_light.omni_range = LAMP_REACH
			_lamp_light.shadow_enabled = false
			_lens.get_parent().add_child(_lamp_light)
		_lamp_light.light_energy = tuned(&"lift/lamp_energy")
		_lens.material_override = _lens_on
	else:
		_lens.material_override = _lens_off
		if _lamp_light != null:
			_lamp_light.queue_free()
			_lamp_light = null


## The lamp on and off `lift/blink` times a second.
func _blink() -> void:
	if _lens == null or _lamp_light == null:
		return
	var on := fposmod(_clock * tuned(&"lift/blink"), 1.0) < 0.5
	_lamp_light.visible = on
	_lens.material_override = _lens_on if on else _lens_off


## The shaft's cables tremble, `amount` 0..1.
func _tremble(amount: float) -> void:
	for index in _cables.size():
		_cables[index].rotation.z = _cable_turns[index] + sin(_clock * 37.0 + float(index) * 1.7) * TREMBLE * amount


## The cabin for the shaft `shaft`: the model (lift_cabin, the author's C) fitted
## inside it, or a stand-in of geometry; its cables up; the amber panel on its
## post. No body: nothing it meets is stopped. Its owner cuts it (cut()) once
## it is in the tree, so that all of it dissolves over the cut.
static func build_cabin(shaft: Rect2) -> Node3D:
	var root := Node3D.new()
	root.name = CABIN_NAME
	var inner := shaft.size - Vector2(MARGIN, MARGIN) * 2.0
	var height := STAND_IN_HEIGHT
	var scene := ObstacleLook.scene_of(CABIN_PROP)
	if scene != null:
		var box := ObstacleLook.bounds_of(CABIN_PROP)
		var scale := minf(inner.x / maxf(box.size.x, 0.001), inner.y / maxf(box.size.z, 0.001))
		var model := scene.instantiate() as Node3D
		model.name = "Model"
		PropLight.lift(model)
		model.scale = Vector3.ONE * scale
		model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
		root.add_child(model)
		height = box.size.y * scale
	else:
		root.add_child(_stand_in(inner))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_STEEL
	steel.metallic = 0.6
	steel.roughness = 0.45
	for index in CABLES:
		var rope := CylinderMesh.new()
		rope.top_radius = 0.025
		rope.bottom_radius = 0.025
		rope.height = CABLE_RISE
		rope.radial_segments = 6
		rope.material = steel
		var cable := MeshInstance3D.new()
		cable.name = "Cable%d" % (index + 1)
		cable.mesh = rope
		cable.position = Vector3((float(index) - 1.0) * CABLE_APART, height + CABLE_RISE * 0.5, 0.0)
		root.add_child(cable)
	var post := BoxMesh.new()
	post.size = Vector3(0.06, PANEL_POST, 0.06)
	post.material = steel
	var stand := MeshInstance3D.new()
	stand.name = "PanelPost"
	stand.mesh = post
	var corner := Vector3(-inner.x * 0.5 + 0.3, 0.0, inner.y * 0.5 - 0.3)
	stand.position = corner + Vector3(0.0, PANEL_POST * 0.5, 0.0)
	root.add_child(stand)
	var panel_scene := ObstacleLook.scene_of(PANEL_PROP)
	if panel_scene != null:
		var box := ObstacleLook.bounds_of(PANEL_PROP)
		var scale := PANEL_SIZE / maxf(maxf(box.size.x, box.size.z), 0.001)
		var panel := panel_scene.instantiate() as Node3D
		panel.name = "Panel"
		PropLight.lift(panel)
		panel.scale = Vector3.ONE * scale
		panel.position = corner + Vector3(0.0, PANEL_POST, 0.0) + Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
		root.add_child(panel)
	return root


## Without the cabin's model: a grey platform, four posts and a top frame.
static func _stand_in(inner: Vector2) -> Node3D:
	var frame := Node3D.new()
	frame.name = "StandIn"
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.32, 0.33, 0.35)
	var parts: Array = [[Vector3(inner.x, 0.15, inner.y), Vector3(0.0, 0.075, 0.0)]]
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.append([Vector3(0.1, STAND_IN_HEIGHT, 0.1), Vector3(x * (inner.x * 0.5 - 0.05), STAND_IN_HEIGHT * 0.5, z * (inner.y * 0.5 - 0.05))])
	parts.append([Vector3(inner.x, 0.1, 0.1), Vector3(0.0, STAND_IN_HEIGHT, 0.0)])
	parts.append([Vector3(0.1, 0.1, inner.y), Vector3(0.0, STAND_IN_HEIGHT, 0.0)])
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = part[0]
		box.material = grey
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position = part[1]
		frame.add_child(mesh)
	return frame


## Every surface under `root` (itself included) dissolving over the cut: its
## StandardMaterial3D as lift_cut.gdshader with the same paint; the sources kept
## on the mesh, so a change of the knobs cuts again from them.
static func cut(root: Node) -> void:
	var from := tuned(&"lift/cut_from")
	var band := tuned(&"lift/cut_band")
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		if not mesh.has_meta(META_SOURCES):
			var sources: Array[Material] = []
			for surface in mesh.mesh.get_surface_count():
				sources.append(mesh.get_active_material(surface))
			mesh.set_meta(META_SOURCES, sources)
		var kept: Array = mesh.get_meta(META_SOURCES)
		# One surface (the models', the cables'): its material_override. A surface
		# override on an imported model's mesh printed «material is null» from the
		# renderer as the cabin was freed.
		if mesh.mesh.get_surface_count() == 1:
			mesh.material_override = cut_material(kept[0] if not kept.is_empty() else null, from, band)
			continue
		mesh.material_override = null
		for surface in mesh.mesh.get_surface_count():
			var source: Material = kept[surface] if surface < kept.size() else null
			mesh.set_surface_override_material(surface, cut_material(source, from, band))


## `source` as lift_cut.gdshader, cut at `from` over `band` (world metres).
static func cut_material(source: Material, from: float, band: float) -> ShaderMaterial:
	var copy := ShaderMaterial.new()
	copy.shader = CUT_SHADER
	var paint := source as BaseMaterial3D
	if paint != null:
		copy.set_shader_parameter(&"albedo_color", paint.albedo_color)
		copy.set_shader_parameter(&"use_texture", paint.albedo_texture != null)
		if paint.albedo_texture != null:
			copy.set_shader_parameter(&"albedo_texture", paint.albedo_texture)
		copy.set_shader_parameter(&"roughness", paint.roughness)
		copy.set_shader_parameter(&"metallic", paint.metallic)
		if paint.emission_enabled:
			copy.set_shader_parameter(&"emission_color", Vector3(paint.emission.r, paint.emission.g, paint.emission.b))
			copy.set_shader_parameter(&"emission_energy", paint.emission_energy_multiplier)
	else:
		copy.set_shader_parameter(&"albedo_color", Color(0.32, 0.33, 0.35))
	copy.set_shader_parameter(&"cut_from", from)
	copy.set_shader_parameter(&"cut_band", band)
	return copy
