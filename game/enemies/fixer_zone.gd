## Rules §8т.1 with the critic's §8т.7 (task 21, idea 4): the fixer's zone of
## interference - a circle of `fixer/zone_radius` 3 m on the floor where the
## hero stood. First its telegraph, `fixer/zone_warn` 0.5 s: the red outline and
## fill of every telegraph (danger is red). Then the field for `fixer/zone_sec`
## 5 s: its red outline and a dark grey haze inside (not violet: violet is the
## psychosis's alone) - the hero in it walks `fixer/slow` 40 % slower (a Tuning
## modifier on player/speed while he is in any field; his dash is the dash's
## own speed, as ever). cancel() takes it away (a blow on its fixer in the warning).
class_name FixerZone
extends Node3D

const GROUP := &"fixer_zones"
## The modifier of the hero's walk while he is in a field (one for all of them).
const SOURCE := &"fixer_zone"
const HAZE_COLOR := Color(0.14, 0.14, 0.15, 0.55)
const HAZE_HEIGHT := 0.35
const RING_ALPHA := 0.85

enum Phase { WARN, FIELD, DONE }

var radius: float = 3.0
var phase: Phase = Phase.WARN
var left: float = 0.0
var _mark: Telegraph
var _haze: MeshInstance3D

## The zones the hero stands in now (instance ids): the slow is on while any.
static var _holding: Dictionary[int, bool] = {}
static var _applied: bool = false


## Rules §8т.8 (task 21, the author): the hero in a field now - the drum jammed
## (DrumController.is_jammed: no recharge, a shot a misfire). The fixer's alone.
static func holds_hero() -> bool:
	return not _holding.is_empty()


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


func _physics_process(delta: float) -> void:
	if phase == Phase.DONE:
		return
	left -= delta
	if phase == Phase.WARN and left <= 0.0:
		phase = Phase.FIELD
		left = tuned(&"fixer/zone_sec")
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
		# The field: its outline, the haze inside.
		_mark.show_circle(centre, radius, 0.0)
		_haze.visible = true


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
