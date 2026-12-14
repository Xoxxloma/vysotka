## Rules §8т.1 with the critic's §8т.7 (task 21, idea 4): the fixer's zone of
## interference - a circle of `fixer/zone_radius` 3 m on the floor where the
## hero stood. First its telegraph, `fixer/zone_warn` 0.5 s: the red outline and
## fill of every telegraph (danger is red). Then the field for `fixer/zone_sec`
## 5 s: its red outline and a dark grey haze inside (not violet: violet is the
## psychosis's alone) - the hero in it walks `fixer/slow` 30 % slower (a Tuning
## modifier on player/speed while he is in any field; his dash is the dash's
## own speed, as ever). cancel() takes it away (a blow on its fixer in the warning).
## §8т.8 (the critic's play review, game-developer2's): the field reads unlike a
## blow's outline - a dense grey haze (light enough on tier 2's dark floor) with
## the ripple of interference over it: RIPPLES thin grey rings running from the
## middle out, out of step, flickering (plain materials: no shader of its own).
class_name FixerZone
extends Node3D

const GROUP := &"fixer_zones"
## The modifier of the hero's walk while he is in a field (one for all of them).
const SOURCE := &"fixer_zone"
const HAZE_COLOR := Color(0.46, 0.47, 0.5, 0.62)
const HAZE_HEIGHT := 0.35
const RING_ALPHA := 0.85
## The ripple: rings, each across the circle in RIPPLE_SEC, this wide, this grey.
const RIPPLES := 3
const RIPPLE_SEC := 1.1
const RIPPLE_WIDTH := 0.07
const RIPPLE_COLOR := Color(0.86, 0.87, 0.9, 0.8)
const FLICKER_HZ := 11.0
## The field's outline this far over the haze's top.
const OUTLINE_OVER := 0.03

enum Phase { WARN, FIELD, DONE }

var radius: float = 3.0
var phase: Phase = Phase.WARN
var left: float = 0.0
var _mark: Telegraph
var _haze: MeshInstance3D
var _ripples: Array[MeshInstance3D] = []
var _time: float = 0.0

## The zones the hero stands in now (instance ids): the slow is on while any.
static var _holding: Dictionary[int, bool] = {}
static var _applied: bool = false


## Rules §8т.8 (task 21, the author): the hero in a field now - the drum jammed
## (DrumController.is_jammed: no recharge, a shot a misfire). The fixer's alone.
static func holds_hero() -> bool:
	return not _holding.is_empty() or jammed_by_copy()


## Rules §8яе.3 (the Host's copies): a copy's «Помеха» jams the hero's drum
## `seconds` as a field does («ПОМЕХИ») - no field, no slow. Its end, by its
## source (instance id), in physics frames: a pause or a hit-stop do not eat it.
static var _jams: Dictionary[int, int] = {}


static func jam_hero(source: int, seconds: float) -> void:
	_jams[source] = Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)


static func jammed_by_copy() -> bool:
	var now := Engine.get_physics_frames()
	for source: int in _jams.keys():
		if _jams[source] <= now:
			_jams.erase(source)
	return not _jams.is_empty()


static func tuned(key: StringName) -> float:
	return Tuning.f(key, Fixer.TUNING[key])


## A zone at `at` (the world's floor), its telegraph first.
static func make(at: Vector3) -> FixerZone:
	var zone := FixerZone.new()
	zone.name = "FixerZone"
	zone.radius = tuned(&"fixer/zone_radius")
	zone.left = tuned(&"fixer/zone_warn")
	zone.top_level = true
	zone.position = Vector3(at.x, 0.0, at.z)
	return zone


func _ready() -> void:
	add_to_group(GROUP)
	_mark = Telegraph.new()
	_mark.name = "Mark"
	add_child(_mark)
	_haze = MeshInstance3D.new()
	_haze.name = "Haze"
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = HAZE_HEIGHT
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = HAZE_COLOR
	disc.material = material
	_haze.mesh = disc
	_haze.position = Vector3(0.0, HAZE_HEIGHT * 0.5, 0.0)
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.visible = false
	add_child(_haze)
	for index in RIPPLES:
		var ring := TorusMesh.new()
		ring.inner_radius = maxf(radius - RIPPLE_WIDTH, 0.01)
		ring.outer_radius = radius
		ring.rings = 48
		ring.ring_segments = 4
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		light.albedo_color = RIPPLE_COLOR
		var ripple := MeshInstance3D.new()
		ripple.name = "Ripple%d" % index
		ripple.mesh = ring
		ripple.material_override = light
		ripple.position.y = HAZE_HEIGHT + 0.01
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ripple.visible = false
		add_child(ripple)
		_ripples.append(ripple)
	_show()


func _exit_tree() -> void:
	_holding.erase(get_instance_id())
	_apply_slow()


func is_warning() -> bool:
	return phase == Phase.WARN


func is_field() -> bool:
	return phase == Phase.FIELD


## True when `world_point` is inside the circle.
func covers(world_point: Vector3) -> bool:
	return Vector2(world_point.x - global_position.x, world_point.z - global_position.z).length() <= radius


## Away before it is a field (its fixer hit in the warning) - or at any time.
func cancel() -> void:
	phase = Phase.DONE
	_holding.erase(get_instance_id())
	_apply_slow()
	queue_free()


## §8т.8: the ripple runs out from the middle, the rings out of step, a flicker.
func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if phase != Phase.FIELD:
		return
	_time += delta
	for index in _ripples.size():
		var share := fposmod(_time / RIPPLE_SEC + float(index) / float(_ripples.size()), 1.0)
		var grown := lerpf(0.12, 1.0, share)
		var ripple := _ripples[index]
		ripple.scale = Vector3(grown, 1.0, grown)
		var flicker := 0.75 + 0.25 * sin(_time * TAU * FLICKER_HZ + float(index) * 2.1)
		(ripple.material_override as StandardMaterial3D).albedo_color = Color(RIPPLE_COLOR, RIPPLE_COLOR.a * (1.0 - share * 0.7) * flicker)


## The rings of the ripple (tests).
func ripples() -> Array[MeshInstance3D]:
	return _ripples


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if phase == Phase.DONE:
		return
	left -= delta
	if phase == Phase.WARN and left <= 0.0:
		phase = Phase.FIELD
		left = tuned(&"fixer/zone_sec")
		# Task 47.7 (No. 72): its interference's hum while it stands (gone with it).
		Events.sfx_loop.emit(&"fixer_zone_loop", self, true)
		_show()
	elif phase == Phase.FIELD and left <= 0.0:
		cancel()
		return
	var id := get_instance_id()
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D
	if phase == Phase.FIELD and hero != null and covers(hero.global_position):
		_holding[id] = true
	else:
		_holding.erase(id)
	_apply_slow()


func _show() -> void:
	var centre := Vector3(global_position.x, 0.0, global_position.z)
	if phase == Phase.WARN:
		_mark.show_circle(centre, radius, Telegraph.fill_alpha())
		_haze.visible = false
	else:
		# The field: its outline, the haze inside, the ripple over it.
		_mark.show_circle(centre, radius, 0.0)
		_haze.visible = true
	# §8т.8 (the lead): the field's red outline over its haze - red (danger), not
	# pink under the grey. The telegraph is top_level: its node lifts all of it.
	_mark.global_position = Vector3(0.0, HAZE_HEIGHT + OUTLINE_OVER if phase == Phase.FIELD else 0.0, 0.0)
	for ripple in _ripples:
		ripple.visible = phase == Phase.FIELD


## The hero's walk slowed while any field holds him: the modifier set or taken
## off only as that changes (no knob's signal every frame).
static func _apply_slow() -> void:
	var want := not _holding.is_empty()
	if want == _applied:
		return
	_applied = want
	Tuning.remove_modifiers(SOURCE)
	if want:
		Tuning.add_modifier(SOURCE, &"player/speed", Tuning.Op.MUL, 1.0 - tuned(&"fixer/slow"))


## Every zone gone (a run's end, a test's cleanup): no slow left behind.
static func reset() -> void:
	_holding.clear()
	_applied = false
	Tuning.remove_modifiers(SOURCE)


## The hero is slowed by a field now.
static func slowing() -> bool:
	return not _holding.is_empty()
