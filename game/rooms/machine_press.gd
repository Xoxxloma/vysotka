## Rules §8с.5 with §8с.12 (task 21, idea 3): the hydraulic press of the
## workshops over a plate of the floor `rect` (2 x 2 m, the room's XZ). On its
## own timer only: every t2/press_period (4 s) it strikes - t2/press_damage (40,
## not scaled by t2/enemy_dmg) to everyone in its zone, the hero and the
## enemies alike, as a barrel does; a brute's armour breaks under it (Guards,
## as other hazards). t2/press_warn (0.8 s) before the blow its telegraph: the
## plate's red outline (danger is red, §10.8) and a hiss. An enemy thrown or
## knocked into the zone while the outline is lit lies there till the blow - a
## window for a throw (§8с.12), its slide stopped on the plate (§8с.13). Paired
## with a belt its plate is centred on the belt's end (Workshops). Of primitives
## and valve_manifold: the plate, the head on its ram, the hydraulic block on the head.
## Task 28 (batch A, No. 6; the lead's variant A): on its model when its file is
## there (art/props/hydraulic_press: tools/models/props/press.py - its frame on
## two sides of the plate, the plate seen whole between its posts, no bodies;
## its head the die; its ram stretched from the head to the crown) - the plate,
## its band and its outline the game's as ever; and on its crown the warning
## beacon (No. 55, art/props/warning_beacon: its dome clear glass, red and its
## light turning only while the outline is lit - one signal: no amber lamp).
class_name MachinePress
extends Node3D

const GROUP := &"machine_presses"
## The tag of its blows (EnvTarget.TAGS[KIND_PRESS]: a hazard's kill).
const TAG := &"env_press"
## The head over the plate at rest, its fall, how long it stays down, its rise.
## (3 m: the camera's 55° sees the plate's far edge under its front, not hidden by it.)
const HEAD_REST := 3.0
const HEAD_DOWN := 0.12
const FALL_SEC := 0.08
const DOWN_SEC := 0.2
const RISE_SEC := 0.7
const HEAD_THICK := 0.45
const RAM_RADIUS := 0.16
const RAM_TOP := 1.2
## The plate's zone (Telegraph.show_polygon: its red outline and see-through
## fill, as every telegraph's) lifted this far over the floor Telegraph draws
## on - over a belt's rails (a press at a belt's end stands on it).
const OUTLINE := 0.1
const OUTLINE_LIFT := 0.2
const MAX_VICTIMS := 32
## The lead's look pass (slice C): the frame's posts at the plate's corners
## (no bodies: the plate is walked over) up past the head, and an amber lamp
## on the head blinking while the outline is lit (amber is the tech's).
const POST := 0.1
## Task 27, §4: the width of the striped band round its plate.
const BAND := 0.18
const POST_TOP := HEAD_REST + HEAD_THICK + 0.5
const LAMP_RADIUS := 0.09
const BLINK_HZ := 6.0
const COLOR_LAMP_OFF := Color(0.22, 0.2, 0.18)
const COLOR_LAMP_ON := Color(1.0, 0.62, 0.3)
const COLOR_PLATE := Color(0.27, 0.28, 0.3)
const COLOR_HEAD := Color(0.36, 0.37, 0.4)
const COLOR_RAM := Color(0.5, 0.52, 0.55)
## Task 28: its model and the beacon's (art/props/<name>/model.glb), the beacon's
## height and its light's turns a second; its dome's glass idle and lit (red:
## danger, §10.8 - only while the outline is lit).
const MODEL := "hydraulic_press"
const BEACON := "warning_beacon"
const BEACON_HEIGHT := 0.5
const BEAM_TURNS := 1.5
const COLOR_GLASS := Color(0.78, 0.8, 0.84, 0.35)
const COLOR_BEACON := Color(1.0, 0.1, 0.06)

## The zone in the room's XZ.
var rect: Rect2 = Rect2()
## Seconds into its period: the blow at the period's end.
var clock: float = 0.0
## Blows struck so far (the tests, the record).
var strikes: int = 0

var _head: Node3D
var _mark: Telegraph
var _audio: Node
## Instance id -> true: an enemy held for the blow; a thrown one seen over the zone.
var _held: Dictionary[int, bool] = {}
var _flying: Dictionary[int, bool] = {}
## Seconds since the last blow (the head's fall and rise).
var _since_blow: float = 99.0
var _hissed: bool = false
var _lamp: MeshInstance3D
var _lamp_material: StandardMaterial3D
var _lamp_light: OmniLight3D
## On its model: the ram (stretched from the head's top to the crown), the head's
## height, the crown's underside; the beacon's dome's glass and its turning light.
var _ram: Node3D
var _head_top: float = 0.0
var _crown_at: float = 0.0
var _cap_glass: StandardMaterial3D
var _beam: SpotLight3D


func setup(p_rect: Rect2, phase: float = 0.0) -> MachinePress:
	rect = p_rect
	clock = phase
	return self


static func period() -> float:
	return maxf(Tiers.tuned(&"t2/press_period"), 0.2)


static func warn_sec() -> float:
	return clampf(Tiers.tuned(&"t2/press_warn"), 0.0, period())


static func damage() -> float:
	return Tiers.tuned(&"t2/press_damage")


func _ready() -> void:
	add_to_group(GROUP)
	name = "Press%d" % get_index()
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	_build()


## True while its outline is lit: the blow comes next.
func is_warning() -> bool:
	return clock >= period() - warn_sec()


## Seconds to its next blow.
func time_to_blow() -> float:
	return maxf(period() - clock, 0.0)


## True when `world_point` is in its zone.
func covers(world_point: Vector3) -> bool:
	var parent := get_parent() as Node3D
	var local := parent.to_local(world_point) if parent != null else world_point
	return rect.has_point(Vector2(local.x, local.z))


## The zone's corners in the world (Telegraph.show_polygon).
func zone() -> PackedVector3Array:
	var parent := get_parent() as Node3D
	var out := PackedVector3Array()
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var local := Vector3(corner.x, Telegraph.FLOOR_Y, corner.y)
		out.append(parent.to_global(local) if parent != null else local)
	return out


## The outline of the zone in the world, as strips for Telegraph.show_lines
## ([starts, ends]): its four sides, their outer edges on the zone's border.
func outline() -> Array[PackedVector3Array]:
	var parent := get_parent() as Node3D
	var corners: Array[Vector3] = []
	var inset := OUTLINE * 0.5
	for corner: Vector2 in [rect.position + Vector2(inset, inset), Vector2(rect.end.x - inset, rect.position.y + inset), rect.end - Vector2(inset, inset), Vector2(rect.position.x + inset, rect.end.y - inset)]:
		var local := Vector3(corner.x, Telegraph.FLOOR_Y, corner.y)
		corners.append(parent.to_global(local) if parent != null else local)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for index in 4:
		var from := corners[index]
		var to := corners[(index + 1) % 4]
		var way := (to - from).normalized() * inset
		starts.append(from - way)
		ends.append(to + way)
	return [starts, ends]


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	clock += delta
	_since_blow += delta
	if is_warning():
		if not _hissed:
			_hissed = true
			_sound(&"hiss", &"press_hiss")
		_hold_the_thrown()
		_mark.show_polygon(zone(), Telegraph.ALPHA_ZONE)
	if clock >= period():
		clock -= period()
		_blow()
	if not is_warning():
		_mark.clear()
	_move_head()
	_blink()


## §8с.12: an enemy thrown or knocked into the zone while the outline is lit
## lies there till the blow (stunned to it).
func _hold_the_thrown() -> void:
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead():
			continue
		var id := enemy.get_instance_id()
		var inside := covers(enemy.global_position)
		if not inside:
			_flying.erase(id)
			continue
		if enemy.is_thrown():
			_flying[id] = true
			continue
		var landed := _flying.has(id)
		_flying.erase(id)
		if _held.has(id):
			continue
		# Rules §8яа.8а (task 22): knocked in by the strong strike (a series' blow, a shove - no).
		if landed or enemy.is_knocked():
			_held[id] = true
			# §8с.13: its slide stops here - a shove of 16 m/s would carry it across
			# the 2 m plate (a free stun instead of the kill).
			enemy.clear_knockback()
			enemy.stun(time_to_blow() + DOWN_SEC)


## The blow: everyone in the zone t2/press_damage, the hero none (task 44, §2.17);
## a brute's armour broken.
func _blow() -> void:
	strikes += 1
	_since_blow = 0.0
	_hissed = false
	_held.clear()
	_flying.clear()
	_sound(&"throw_hit", &"press_slam")
	for box in _hurtboxes():
		var owner := box.get_parent() as Node3D
		if owner is Player:
			continue
		var enemy := owner as Enemy
		if enemy != null:
			var armor: Variant = enemy.call(&"armor") if enemy.has_method(&"armor") else null
			if armor is BruteArmor and (armor as BruteArmor).is_intact():
				(armor as BruteArmor).break_now(Guards.CAUSE_HAZARD)
		box.take_hit(HitInfo.make(damage(), HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, TAG))


## The hurtboxes whose owners stand in the zone.
func _hurtboxes() -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if not is_inside_tree():
		return out
	var shape := BoxShape3D.new()
	shape.size = Vector3(absf(rect.size.x) + 2.0, 4.0, absf(rect.size.y) + 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(global_basis, global_position + Vector3(0.0, 1.0, 0.0))
	query.collision_mask = Layers.PLAYER_HURTBOX | Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_VICTIMS):
		var box := result.get("collider") as Hurtbox
		if box == null or out.has(box):
			continue
		var owner := box.get_parent() as Node3D
		if owner == null:
			continue
		var enemy := owner as Enemy
		if enemy != null and not enemy.is_active():
			continue
		if covers(owner.global_position):
			out.append(box)
	return out


func _move_head() -> void:
	if _head == null:
		return
	var height := HEAD_REST
	if _since_blow < FALL_SEC:
		height = lerpf(HEAD_REST, HEAD_DOWN, _since_blow / FALL_SEC)
	elif _since_blow < FALL_SEC + DOWN_SEC:
		height = HEAD_DOWN
	elif _since_blow < FALL_SEC + DOWN_SEC + RISE_SEC:
		height = lerpf(HEAD_DOWN, HEAD_REST, (_since_blow - FALL_SEC - DOWN_SEC) / RISE_SEC)
	_head.position.y = height
	# On its model the ram from the head's top up to the crown's underside.
	if _ram != null:
		_ram.position.y = height + _head_top
		_ram.scale.y = maxf(_crown_at - height - _head_top, 0.01)


## The head's amber lamp: blinking while the outline is lit, dark otherwise. On
## its model the beacon instead: its dome red and its light turning while the
## outline is lit, clear glass and dark otherwise.
func _blink() -> void:
	if _cap_glass != null:
		var lit := is_warning()
		_cap_glass.albedo_color = Color(COLOR_BEACON, 0.6) if lit else COLOR_GLASS
		_cap_glass.emission_enabled = lit
		# No red on it but while its danger is on (its emission black otherwise).
		_cap_glass.emission = COLOR_BEACON if lit else Color.BLACK
		if _beam != null:
			_beam.visible = lit
			_beam.rotation.y = fposmod(clock * BEAM_TURNS, 1.0) * TAU
	if _lamp_material == null:
		return
	var on := is_warning() and fposmod(clock * BLINK_HZ, 1.0) < 0.5
	_lamp_material.emission_enabled = on
	_lamp_material.albedo_color = COLOR_LAMP_ON if on else COLOR_LAMP_OFF
	if _lamp_light != null:
		_lamp_light.visible = on


## Task 47.7b (No. 63): `file`, the press's recorded sound with it, where it stands.
func _sound(sound: StringName, file: StringName = &"") -> void:
	if file != &"" and is_inside_tree():
		Events.sfx.emit(file, global_position)
	if _audio == null or not is_instance_valid(_audio):
		_audio = null
		for node in get_tree().root.find_children("*", "Node", true, false):
			if node is AudioDirector:
				_audio = node
				break
	if _audio != null:
		(_audio as AudioDirector).play(sound)


func _build() -> void:
	var size := Vector2(absf(rect.size.x), absf(rect.size.y))
	add_child(_box("Plate", Vector3(size.x, 0.03, size.y), Vector3(0.0, 0.015, 0.0), COLOR_PLATE))
	_head = Node3D.new()
	_head.name = "Head"
	_head.position.y = HEAD_REST
	add_child(_head)
	if not _build_model(size):
		_build_primitives(size)
	_build_band(size)
	_mark = Telegraph.new()
	_mark.name = "Outline"
	add_child(_mark)
	# Telegraph draws on the floor (its own FLOOR_Y): it is top_level, so its own
	# height lifts it over the belt.
	_mark.position = Vector3(0.0, OUTLINE_LIFT, 0.0)


## Task 28: its model - the frame still, the die its head, the ram stretched
## (_move_head), the beacon on its crown; false without its file.
func _build_model(size: Vector2) -> bool:
	var scene := ObstacleLook.scene_of(MODEL)
	if scene == null:
		return false
	var model := scene.instantiate() as Node3D
	model.name = "Model"
	# Made for a plate of 2 x 2 m.
	model.scale = Vector3.ONE * minf(size.x, size.y) * 0.5
	PropLight.lift(model)
	add_child(model)
	var die := model.find_child("Head", true, false) as Node3D
	var ram := model.find_child("Ram", true, false) as Node3D
	var crown := model.find_child("Crown", true, false) as Node3D
	var beacon_at := model.find_child("Beacon", true, false) as Node3D
	if die == null or ram == null or crown == null:
		model.queue_free()
		return false
	_crown_at = crown.position.y * model.scale.y
	var head_box := AABB()
	for mesh in [die] + die.find_children("*", "MeshInstance3D", true, false):
		if mesh is MeshInstance3D:
			head_box = head_box.merge((mesh as MeshInstance3D).get_aabb())
	_head_top = head_box.end.y * model.scale.y
	die.reparent(_head, false)
	die.position = Vector3.ZERO
	die.scale = model.scale
	_ram = Node3D.new()
	_ram.name = "Ram"
	add_child(_ram)
	ram.reparent(_ram, false)
	ram.position = Vector3.ZERO
	ram.scale = Vector3(model.scale.x, 1.0, model.scale.z)
	if beacon_at != null:
		_build_beacon(beacon_at.position * model.scale)
	_move_head()
	# Tier 2's overlays (the lead): its servo and module on its frame - the head
	# and the ram have left the model node by now.
	Overlays.dress_press(self, model)
	return true


## No. 55: the warning beacon at `at` - its dome clear glass (Cap), lit red and
## its light turning while the outline is lit (_blink).
func _build_beacon(at: Vector3) -> void:
	var scene := ObstacleLook.scene_of(BEACON)
	if scene == null:
		return
	var box := ObstacleLook.bounds_of(BEACON)
	var beacon := scene.instantiate() as Node3D
	beacon.name = "Beacon"
	var scale := BEACON_HEIGHT / maxf(box.size.y, 0.001)
	beacon.scale = Vector3.ONE * scale
	beacon.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * scale
	PropLight.lift(beacon)
	add_child(beacon)
	_cap_glass = StandardMaterial3D.new()
	_cap_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cap_glass.albedo_color = COLOR_GLASS
	_cap_glass.roughness = 0.1
	_cap_glass.emission = Color.BLACK
	_cap_glass.emission_energy_multiplier = 3.0
	var cap := beacon.find_child("Cap", true, false) as MeshInstance3D
	if cap != null:
		cap.material_override = _cap_glass
	var lamp := beacon.find_child("Lamp", true, false) as Node3D
	_beam = SpotLight3D.new()
	_beam.name = "Beam"
	_beam.light_color = COLOR_BEACON
	_beam.light_energy = 4.0
	_beam.spot_range = 6.0
	_beam.spot_angle = 25.0
	_beam.shadow_enabled = false
	_beam.visible = false
	# Level, turning about the vertical (_blink).
	if lamp != null:
		lamp.add_child(_beam)
	else:
		beacon.add_child(_beam)


func _build_primitives(size: Vector2) -> void:
	_head.add_child(_box("Die", Vector3(size.x - 0.1, HEAD_THICK, size.y - 0.1), Vector3(0.0, HEAD_THICK * 0.5, 0.0), COLOR_HEAD))
	var ram := MeshInstance3D.new()
	ram.name = "Ram"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = RAM_RADIUS
	cylinder.bottom_radius = RAM_RADIUS
	cylinder.height = RAM_TOP
	cylinder.material = Conveyor._material(COLOR_RAM)
	ram.mesh = cylinder
	ram.position.y = HEAD_THICK + RAM_TOP * 0.5
	ram.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(ram)
	var block := EnvTarget._model("valve_manifold", Vector3(0.9, 0.6, 0.5))
	if block != null:
		block.name = "Hydraulics"
		block.position = Vector3(size.x * 0.25, HEAD_THICK, 0.0)
		_head.add_child(block)
	# The frame: a post at each corner of the plate, up past the head.
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		var at := Vector2(corner.x * (size.x * 0.5 - POST * 0.5), corner.y * (size.y * 0.5 - POST * 0.5))
		add_child(_box("Post", Vector3(POST, POST_TOP, POST), Vector3(at.x, POST_TOP * 0.5, at.y), COLOR_RAM))
	# The amber lamp on the head's front.
	_lamp_material = StandardMaterial3D.new()
	_lamp_material.albedo_color = COLOR_LAMP_OFF
	_lamp_material.emission = COLOR_LAMP_ON
	_lamp_material.emission_energy_multiplier = 3.0
	var bulb := SphereMesh.new()
	bulb.radius = LAMP_RADIUS
	bulb.height = LAMP_RADIUS * 2.0
	bulb.material = _lamp_material
	_lamp = MeshInstance3D.new()
	_lamp.name = "Lamp"
	_lamp.mesh = bulb
	_lamp.position = Vector3(-size.x * 0.25, HEAD_THICK + LAMP_RADIUS, size.y * 0.3)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(_lamp)
	_lamp_light = OmniLight3D.new()
	_lamp_light.name = "LampLight"
	_lamp_light.light_color = COLOR_LAMP_ON
	_lamp_light.light_energy = 1.2
	_lamp_light.omni_range = 2.5
	_lamp_light.visible = false
	_lamp.add_child(_lamp_light)


func _build_band(size: Vector2) -> void:
	# Task 27, §4: the yellow-black band round the plate on the floor - the
	# workshops' markings (muted, ShaftLook.MARKINGS_GROUP): what moves is striped.
	var band := Node3D.new()
	band.name = "Band"
	band.add_to_group(ShaftLook.MARKINGS_GROUP)
	add_child(band)
	var outer := Rect2(-size * 0.5 - Vector2.ONE * BAND, size + Vector2.ONE * BAND * 2.0)
	for strip: Rect2 in [
		Rect2(outer.position.x, outer.position.y, outer.size.x, BAND),
		Rect2(outer.position.x, outer.end.y - BAND, outer.size.x, BAND),
		Rect2(outer.position.x, outer.position.y + BAND, BAND, outer.size.y - BAND * 2.0),
		Rect2(outer.end.x - BAND, outer.position.y + BAND, BAND, outer.size.y - BAND * 2.0),
	]:
		var box := BoxMesh.new()
		box.size = Vector3(strip.size.x, 0.02, strip.size.y)
		box.material = T2Materials.stripe()
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = Vector3(strip.get_center().x, 0.01, strip.get_center().y)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_to_group(ShaftLook.MARKINGS_GROUP)
		band.add_child(piece)


static func _box(box_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	return Conveyor._box(box_name, size, at, color)
