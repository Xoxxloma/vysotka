## The lift through a shaft: background, no body, no mechanics. A warning (hum, trembling cables, amber lamp, a
## growing light), then the pass up or down with a load; over `lift/cut_from` it dissolves (lift_cut.gdshader).
## The house's is a freight one; a tier's own (LiftLook) has its cabin, its landing's sign in the lamp's place, its
## light, no cargo. High psychosis: now and then a real thing.
class_name FreightLift
extends Node3D

const SHUFFLE := preload("res://core/shuffle.gd")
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
	&"lift/glow_energy": 6.0,
	&"lift/band": 0.6,
	&"lift/empty_chance": 0.2,
	&"lift/meat_chance": 0.1,
	&"lift/cargo_max": 3.0,
	&"lift/reality_from": 70.0,
	&"lift/reality_chance": 0.2,
	&"lift/headlights": 6.0,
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
## The lamp's halo on the well's wall round it, this wide; the band of light on
## the well's walls this high, this far off them.
const HALO_SIZE := 0.9
const BAND_HEIGHT := 1.8
const BAND_OFF := 0.03
## The loads by tier - [prop, its size (as the kits lay it)].
const CARGO_FLATS: Array = [
	["chair", Vector3(0.45, 0.9, 0.5)],
	["stool", Vector3(0.31, 0.45, 0.31)],
	["table_communal", Vector3(1.2, 0.75, 0.8)],
	["wardrobe", Vector3(1.02, 2.0, 0.7)],
	["sack", Vector3(0.48, 0.5, 0.35)],
	["barrel", Vector3(0.6, 0.9, 0.6)],
	["cardboard_stack", Vector3(0.6, 0.5, 0.45)],
	["hand_cart", Vector3(0.94, 1.0, 1.06)],
]
const CARGO_WORKSHOPS: Array = [
	["ingot_pallet", Vector3(0.9, 0.6, 0.9)],
	["overall_rack", Vector3(1.66, 1.66, 0.59)],
	["conveyor_part_tote", Vector3(0.6, 0.35, 0.4)],
	["parts_bin", Vector3(1.0, 0.78, 1.0)],
	["conveyor_part_housing", Vector3(0.6, 0.45, 0.45)],
]
## Where loads stand on the platform: fractions of its half inside.
const SLOTS: Array[Vector2] = [Vector2(-0.45, -0.4), Vector2(0.45, -0.4), Vector2(0.1, 0.45)]
const LOAD_NAME := "Load"
const MEAT := "meat_proxy"
## The cabin's platform's top, a share of its height (its model's floor).
const PLATFORM := 0.08
## A meat proxy in it hides once its cabin's floor is this far under the cut.
const FIGURE_UNDER := 1.0
## The things of the real world - [what, its prop, its size]; "headlights" no prop: two warm beams
## out of the cabin. Reality's palette: warm light, no glow, no words; it explains nothing.
const REALITY: Array = [
	["car_seat", "car_seat_bench", Vector3(1.149, 0.95, 0.58)],
	["drip_stand", "drip_stand", Vector3(0.7, 1.8, 0.7)],
	["headlights", "", Vector3.ZERO],
]
## Reality's warm light (h ~0.08, pale: a lamp's, never the allies' ochre).
const REALITY_WARM := Color(1.0, 0.84, 0.64)
const HEADLIGHT_ANGLE := 22.0
const HEADLIGHT_RANGE := 9.0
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
var _seed_base: int = 0
var _cables: Array[Node3D] = []
var _cable_turns: Array[float] = []
var _lens: MeshInstance3D
var _lens_off: Material
var _lens_on: StandardMaterial3D
var _lamp_light: OmniLight3D
var _glow: OmniLight3D
var _clanged: bool = false
var _cut_key: Vector2 = Vector2(-1.0, -1.0)
## The workshops' loads (its place's tier's: TierDress.lift_works), else the flats'.
var works: bool = false
## Its tier's own look (TierDress.lift_look), null the freight lift's; what tells of it by the shaft (its landing()).
var look: LiftLook
var landing: Node3D
## What the cabin carries this pass (the props' names; empty: nothing).
var loaded: Array[String] = []
## The cabin's load (LOAD_NAME), made by load_cabin only: kept, not looked for in the tick (§11.2).
var _load: Node3D
var _halo: MeshInstance3D
var _band: Node3D
var _band_paint: StandardMaterial3D
var _figure: MeatProxyLook.Figure
var _figure_cable: MeshInstance3D
## This pass carries a thing of the real world; one has gone by in this room already.
var reality: bool = false
var _reality_done: bool = false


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


## A lift for the shaft `shaft` of `layout` whose floor is at `floor_top`; `shaft_landing` what tells of it there.
static func make(layout: RoomLayout, shaft: Rect2, floor_top: float, shaft_landing: Node3D = null) -> FreightLift:
	var lift := FreightLift.new()
	lift.name = NAME
	lift.hole = shaft
	lift.top = floor_top
	# Its draws by the room (its dress seed), each pass's by its number (_warn), never by the clock:
	# a test and a bot's seed see the same lift.
	lift._seed_base = hash([layout.dress_seed, String(layout.id), shaft])
	lift._rng.seed = lift._seed_base
	var dress := TierDress.of(layout)
	lift.works = dress.lift_works()
	lift.look = dress.lift_look()
	lift.landing = shaft_landing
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
		if DisplayServer.get_name() != "headless":
			_warm()


## Its cabin built with the room and each load once made in the room's dark, not at its first pass: their models read
## and painted, the meat proxy's clips, took 25 and 115 ms of a fight. Draws nothing of the lift's chance.
func _warm() -> void:
	_make_cabin()
	cabin.visible = false
	if look != null:
		return
	for kind: Array in CARGO_WORKSHOPS if works else CARGO_FLATS:
		var prop: String = kind[0]
		var size: Vector3 = kind[1]
		var thing := cargo_thing(prop, size)
		if thing != null:
			thing.free()
	if not works or MeatProxyLook.stance_cache != null:
		return
	var figure := MeatProxyLook.Figure.new()
	figure.position = Vector3(hole.get_center().x, top + LOW, hole.get_center().y)
	add_child(figure)
	get_tree().create_timer(0.2, true, false, true).timeout.connect(figure.queue_free)


func _make_cabin() -> void:
	cabin = look.cabin(hole.size) if look != null else build_cabin(hole)
	add_child(cabin)
	cut(cabin)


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
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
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
			_tell(_left)
			_tremble(t)
			if _glow != null:
				var from := GLOW_DEEP if up else GLOW_HIGH
				_glow.position = Vector3(hole.get_center().x, top + lerpf(from, from * 0.25, t), hole.get_center().y)
				_glow.light_energy = tuned(&"lift/glow_energy") * t
			# The band on the well's walls: from below it rises to the floor, from
			# above it lights the walls' top.
			_band_at(lerpf(-ShaftLook.PIT_DEPTH + BAND_HEIGHT * 0.5, -BAND_HEIGHT * 0.5, t) if up else -BAND_HEIGHT * 0.5, t)
			_hang_figure()
			if _left <= 0.0:
				_pass()
		Phase.PASS:
			var t := 1.0 - clampf(_left / maxf(tuned(&"lift/pass"), 0.01), 0.0, 1.0)
			var y := lerpf(LOW, HIGH, t) if up else lerpf(HIGH, LOW, t)
			cabin.position = Vector3(hole.get_center().x, top + y, hole.get_center().y)
			if _glow != null:
				_glow.position = cabin.position + Vector3(0.0, 1.2, 0.0)
				_glow.light_energy = tuned(&"lift/glow_energy") * (1.0 - t * t)
			_band_at(clampf(y + 0.6, -ShaftLook.PIT_DEPTH + BAND_HEIGHT * 0.5, -BAND_HEIGHT * 0.5), 1.0 - t * t)
			_hang_figure()
			if _figure != null:
				_figure.visible = y < tuned(&"lift/cut_from") - FIGURE_UNDER
			if not _clanged and (y >= 0.0 if up else y <= 0.0):
				_clanged = true
				Events.lift_clanged.emit(floor_point())
			_blink()
			_tell(_left)
			_tremble(1.0 - t)
			if _left <= 0.0:
				_end()


## The shaft's middle at the room's floor, in the world.
func floor_point() -> Vector3:
	return to_global(Vector3(hole.get_center().x, top, hole.get_center().y))


func _warn() -> void:
	phase = Phase.WARN
	_rng.seed = hash([_seed_base, passes])
	up = choose_up()
	_left = tuned(&"lift/warn")
	_lamp(true)
	# Its cabin and load first: a thing of the real world brings warm light.
	if cabin == null:
		_make_cabin()
	cabin.visible = false
	load_cabin()
	_glow = OmniLight3D.new()
	_glow.name = "LiftGlow"
	_glow.light_color = _light_color()
	_glow.light_energy = 0.0
	_glow.omni_range = GLOW_REACH
	_glow.shadow_enabled = false
	add_child(_glow)
	Events.lift_warned.emit(floor_point(), up)


func _pass() -> void:
	phase = Phase.PASS
	_left = tuned(&"lift/pass")
	if Vector2(tuned(&"lift/cut_from"), tuned(&"lift/cut_band")) != _cut_key:
		cut(cabin)
	if Vector2(tuned(&"lift/cut_from"), tuned(&"lift/cut_band")) != _cut_key:
		_cut_cables()
	cabin.position = Vector3(hole.get_center().x, top + (LOW if up else HIGH), hole.get_center().y)
	cabin.visible = true
	if _figure != null:
		_figure.visible = up
	_clanged = false
	Events.lift_passed.emit(floor_point(), up)


func _end() -> void:
	phase = Phase.IDLE
	if cabin != null:
		cabin.visible = false
	_lamp(false)
	if look != null:
		look.calm(landing)
	if _glow != null:
		_glow.queue_free()
		_glow = null
	if _band != null:
		_band.visible = false
	for index in _cables.size():
		_cables[index].rotation.z = _cable_turns[index]
	passes += 1
	_left = next_wait()


## The landing's sign of its tier's own lift, `left` seconds before the end of this phase: half its way till the
## cabin's floor passes this one (the middle of the pass), half after.
func _tell(left: float) -> void:
	if look == null:
		return
	var half := maxf(tuned(&"lift/pass"), 0.01) * 0.5
	var ahead := left + (half if phase == Phase.WARN else -half)
	var before := maxf(tuned(&"lift/warn"), 0.01) + half
	var along := 0.5 - 0.5 * (ahead / before if ahead > 0.0 else ahead / half)
	look.tell(landing, clampf(along, 0.0, 1.0), up)


## The light of this pass: reality's warm one, the tier's own lift's, the freight lift's cold one.
func _light_color() -> Color:
	if reality:
		return REALITY_WARM
	return look.light() if look != null else GLOW_COLOR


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
		if _halo == null:
			_halo = _glow_quad(Vector2(HALO_SIZE, HALO_SIZE), LAMP_COLOR, true)
			_halo.name = "LampHalo"
			# On the well's wall behind the lens (the housing's back).
			_halo.position = Vector3(_lens.position.x, _lens.position.y, -signf(_lens.position.z) * (ShaftLook.LAMP_SIZE.z * 0.5 - 0.005))
			_lens.get_parent().add_child(_halo)
		_halo.visible = true
	else:
		_lens.material_override = _lens_off
		if _lamp_light != null:
			_lamp_light.queue_free()
			_lamp_light = null
		if _halo != null:
			_halo.visible = false


## The lamp on and off `lift/blink` times a second.
func _blink() -> void:
	if _lens == null or _lamp_light == null:
		return
	var on := fposmod(_clock * tuned(&"lift/blink"), 1.0) < 0.5
	_lamp_light.visible = on
	_lens.material_override = _lens_on if on else _lens_off
	if _halo != null:
		_halo.visible = on


## The shaft's cables tremble, `amount` 0..1.
func _tremble(amount: float) -> void:
	for index in _cables.size():
		_cables[index].rotation.z = _cable_turns[index] + sin(_clock * 37.0 + float(index) * 1.7) * TREMBLE * amount


## The cabin for the shaft `shaft`: the model (lift_cabin) fitted
## inside it, or a stand-in of geometry; its cables up; the amber panel on its
## post. No body: nothing it meets is stopped. Its owner cuts it (cut()) once
## it is in the tree, so that all of it dissolves over the cut.
static func build_cabin(shaft: Rect2) -> Node3D:
	var root := Node3D.new()
	root.name = CABIN_NAME
	var inner := shaft.size - Vector2(MARGIN, MARGIN) * 2.0
	var height := STAND_IN_HEIGHT
	var scene := PropModels.scene_of(CABIN_PROP)
	if scene != null:
		var box := PropModels.bounds_of(CABIN_PROP)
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
	var panel_scene := PropModels.scene_of(PANEL_PROP)
	if panel_scene != null:
		var box := PropModels.bounds_of(PANEL_PROP)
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
		# A figure's see-through copies (SeeThrough: its silhouette behind a thing) keep their own.
		if mesh.mesh == null or SeeThrough.is_copy(mesh):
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


## `source` as lift_cut.gdshader, cut at `from` over `band` (world metres); a
## character's toon (the meat proxy's) its own copy with toon.gdshader's cut on,
## its ink line's too - its look kept.
static func cut_material(source: Material, from: float, band: float) -> ShaderMaterial:
	var toon := source as ShaderMaterial
	if toon != null and toon.shader == ArtToon.TOON_SHADER:
		var own := toon.duplicate() as ShaderMaterial
		own.set_shader_parameter(&"cut_from", from)
		own.set_shader_parameter(&"cut_band", band)
		var ink := own.next_pass as ShaderMaterial
		if ink != null and ink.shader == ArtToon.INK_SHADER:
			ink = ink.duplicate() as ShaderMaterial
			ink.set_shader_parameter(&"cut_from", from)
			ink.set_shader_parameter(&"cut_band", band)
			own.next_pass = ink
		# As every toon: it follows the knobs of its light (ArtToon._on_tuning).
		ArtToon.adopt(own)
		return own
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


## The cabin's load for this pass - nothing (`lift/empty_chance`),
## on tier 2 a still meat proxy (`lift/meat_chance`), else 1 to
## `lift/cargo_max` of its tier's props in the platform's slots.
func load_cabin() -> void:
	var old: Node3D = _load if is_instance_valid(_load) and _load.get_parent() == cabin else null
	if old != null:
		cabin.remove_child(old)
		old.queue_free()
	_figure = null
	_figure_cable = null
	loaded.clear()
	reality = false
	var load := Node3D.new()
	load.name = LOAD_NAME
	load.position = Vector3(0.0, look.cabin_floor(cabin) if look != null else cabin_height(cabin) * PLATFORM, 0.0)
	cabin.add_child(load)
	_load = load
	if _reality_due():
		_load_reality(load)
		return
	# A lift for people carries no cargo.
	if look != null:
		return
	if _rng.randf() < tuned(&"lift/empty_chance"):
		return
	var inner := hole.size * 0.5 - Vector2(MARGIN, MARGIN)
	if works and _rng.randf() < tuned(&"lift/meat_chance"):
		_figure = MeatProxyLook.Figure.new()
		_figure.name = "Figure"
		_figure.phase = _rng.randf()
		_figure.twitch = _rng.randf_range(6.0, 10.0)
		_figure.cable_to = Vector2(0.3, 0.3)
		_figure.rotation.y = _rng.randf_range(-PI, PI)
		load.add_child(_figure)
		loaded.append(MEAT)
		return
	var kinds: Array = CARGO_WORKSHOPS if works else CARGO_FLATS
	var slots: Array[Vector2] = SLOTS.duplicate()
	SHUFFLE.in_place(slots, _rng)
	var count := _rng.randi_range(1, clampi(int(tuned(&"lift/cargo_max")), 1, SLOTS.size()))
	for i in count:
		var kind: Array = kinds[_rng.randi_range(0, kinds.size() - 1)]
		var thing := cargo_thing(String(kind[0]), kind[1] as Vector3)
		if thing == null:
			continue
		thing.position = Vector3(slots[i].x * inner.x, 0.0, slots[i].y * inner.y)
		thing.rotation.y = deg_to_rad(90.0 * _rng.randi_range(0, 3) + _rng.randf_range(-12.0, 12.0))
		load.add_child(thing)
		loaded.append(String(kind[0]))
	cut(load)


## A prop `name` brought to `size` as a kit's thing (by its height, by its
## footprint when lying wider - KitItem's rule), its middle on the holder's.
static func cargo_thing(name: String, size: Vector3) -> Node3D:
	var scene := PropModels.scene_of(name)
	if scene == null:
		return null
	var box := PropModels.bounds_of(name)
	var scale := size.y / maxf(box.size.y, 0.001)
	var footprint := maxf(box.size.x * scale / maxf(size.x, 0.001), box.size.z * scale / maxf(size.z, 0.001))
	if footprint > KitItem.FOOTPRINT_SLACK:
		scale /= footprint
	var model := scene.instantiate() as Node3D
	PropLight.lift(model)
	model.scale = Vector3.ONE * scale
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	var holder := Node3D.new()
	holder.name = name
	holder.add_child(model)
	return holder


## The height of a cabin built by build_cabin (its model's or the stand-in's).
static func cabin_height(built: Node3D) -> float:
	var model := built.get_node_or_null(^"Model") as Node3D
	if model != null:
		return PropModels.bounds_of(CABIN_PROP).size.y * model.scale.y
	return STAND_IN_HEIGHT


## A meat proxy's cable up the shaft instead of down to the floor, once its
## figure has laid its own (MeatProxyLook.Figure: a couple of frames in).
func _hang_figure() -> void:
	if _figure == null or _figure_cable != null or _figure.cable == null:
		return
	var socket := _figure.port()
	if socket == null:
		return
	_figure.cable.visible = false
	var load := _figure.get_parent() as Node3D
	var from := load.to_local(socket.global_position)
	var points := PackedVector3Array([from, from + Vector3(0.0, 0.5, -0.15), from + Vector3(0.0, CABLE_RISE, -0.2)])
	_figure_cable = MeshInstance3D.new()
	_figure_cable.name = "FigureCable"
	_figure_cable.mesh = MeatProxyLook.tube(points, 0.035)
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.08, 0.08, 0.09)
	rubber.roughness = 0.6
	_figure_cable.material_override = rubber
	load.add_child(_figure_cable)
	# Its figure (built by now: its port), the port's bits and this cable: all of the load
	# dissolves over the cut, so the meat proxy never rises whole over it.
	cut(load)


## The band of light on the well's four walls, its middle at `y` (the floor's
## 0), `strength` 0..1.
func _band_at(y: float, strength: float) -> void:
	if _band == null:
		_band = Node3D.new()
		_band.name = "WellLight"
		add_child(_band)
		# (A spot, not a strip: a strip lit the whole wall's width read as a steel pipe.)
		var paint_quad := _glow_quad(Vector2(hole.size.x, BAND_HEIGHT), GLOW_COLOR, true)
		_band_paint = paint_quad.material_override as StandardMaterial3D
		paint_quad.free()
		var centre := hole.get_center()
		for side: Vector2 in ShaftLook.SIDES:
			var along_x := side.y != 0.0
			var wall := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(hole.size.x if along_x else hole.size.y, BAND_HEIGHT)
			wall.mesh = quad
			wall.material_override = _band_paint
			wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var at := centre + side * (hole.size * 0.5 - Vector2(BAND_OFF, BAND_OFF))
			wall.position = Vector3(at.x, 0.0, at.y)
			wall.rotation.y = 0.0 if along_x else PI * 0.5
			_band.add_child(wall)
	_band.visible = strength > 0.01
	_band.position = Vector3(0.0, top + y, 0.0)
	var c := _light_color() * clampf(strength, 0.0, 1.0) * tuned(&"lift/band")
	_band_paint.albedo_color = Color(c.r, c.g, c.b, 1.0)


## An unshaded, added-on quad of `colour` faded to its edges - round (`radial`)
## or across its height: a light's spot on a dark wall.
static func _glow_quad(size: Vector2, colour: Color, radial: bool) -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(0.0, 0.0, 0.0, 1.0))
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.width = 64
	fade.height = 64
	if radial:
		# Soft to the rim: an ellipse on a wider quad.
		gradient.add_point(0.45, Color(0.32, 0.32, 0.32, 1.0))
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(0.5, 0.0)
	else:
		# Bright in the middle of its height, dark at its edges.
		gradient.set_color(0, Color(0.0, 0.0, 0.0, 1.0))
		gradient.set_color(1, Color(0.0, 0.0, 0.0, 1.0))
		gradient.add_point(0.5, Color(1.0, 1.0, 1.0, 1.0))
		fade.fill_from = Vector2(0.0, 0.0)
		fade.fill_to = Vector2(0.0, 1.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = fade
	paint.albedo_color = colour
	var quad := QuadMesh.new()
	quad.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.material_override = paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


## The psychosis now (the run's, as the HUD shows it; 0 while it is hidden).
func psychosis() -> float:
	return PsychosisLive.shown_total_in(get_tree()) if is_inside_tree() else 0.0


## A thing of the real world this pass - at `lift/reality_from` and
## over, `lift/reality_chance` of the passes, once a room.
func _reality_due() -> bool:
	if _reality_done or psychosis() < tuned(&"lift/reality_from"):
		return false
	return _rng.randf() < tuned(&"lift/reality_chance")


func _load_reality(load: Node3D) -> void:
	reality = true
	_reality_done = true
	var kind: Array = REALITY[_rng.randi_range(0, REALITY.size() - 1)]
	loaded.append(String(kind[0]))
	if String(kind[1]) != "":
		var thing := cargo_thing(String(kind[1]), kind[2] as Vector3)
		if thing != null:
			thing.rotation.y = _rng.randf_range(-0.4, 0.4)
			load.add_child(thing)
			cut(load)
		return
	# Headlights: two warm beams out of an empty cabin - no lamps drawn, the light only.
	var inner := hole.size * 0.5 - Vector2(MARGIN, MARGIN)
	for x: float in [-0.45, 0.45]:
		var beam := SpotLight3D.new()
		beam.name = "Headlight"
		beam.light_color = REALITY_WARM
		beam.light_energy = tuned(&"lift/headlights")
		beam.spot_angle = HEADLIGHT_ANGLE
		beam.spot_range = HEADLIGHT_RANGE
		beam.shadow_enabled = false
		beam.position = Vector3(x * inner.x, 0.8, inner.y * 0.8)
		# Out of its open side towards the room, a little down: -Z of a light is
		# where it shines.
		beam.rotation = Vector3(deg_to_rad(-12.0), PI, 0.0)
		load.add_child(beam)
