## An elite's shield in front (rules §8в.14, task 10; only in the drum's loop,
## Guards; `elite/shield_share` of the elites, WaveDirector draws them): the arc
## `elite/shield_arc_deg` in front of its facing. A blow of the fists (the
## punches and the strong strike) from within the arc deals no damage and no
## push. It breaks, never to come back:
## - by a shot of the drum that touched the elite (CAUSE_SHOT);
## - by a blow of the fists from outside the arc (CAUSE_BEHIND; that blow lands);
## - by an enemy knocked into the elite faster than `elite/shield_break_speed`
##   (CAUSE_KNOCKED), as the concierge's (§7а.4).
## §8яц.3 (task 59, the foreman's «Норма»): with `regrow_sec` set it stands again
## that long after it broke, as it first stood.
##
## Seen as the concierge's shield (amber, see-through), but a band in front only.
class_name EliteShield
extends Node3D

## The band: this far out of the body, this high, in this many pieces.
const OUT := 0.45
## To the chest: a band as tall as the body hid it whole (the probe at 1600 x 900).
const HEIGHT := 1.6
const SEGMENTS := 12
## An enemy this near beyond the two bodies hits it (as at the concierge's).
const KNOCK_REACH := 0.3
const FADE_SEC := 0.3
## A fist on the band: it flashes this opaque for Guards.FLASH_SEC.
const CLANK_ALPHA := 0.6

var _enemy: Enemy
var _intact: bool = true
var _band: MeshInstance3D
var _material: StandardMaterial3D
var _fade_left: float = 0.0
var _clank_left: float = 0.0
var _word: Label3D
var _word_left: float = 0.0
## §8яц.3: seconds after a break it stands again (0 or less: never) and those left.
var regrow_sec: float = -1.0
var _regrow_left: float = -1.0


## Rules §8в.14: the spawner's draw - a shield in front of `enemy`, given before add_child (asked
## before its own guards, as an elite's always was) or after; none on one that takes none
## (Enemy.takes_shield: the piano). The shield, null then.
static func give(enemy: Enemy) -> EliteShield:
	if enemy == null or not enemy.takes_shield():
		return null
	return attach(enemy)


## Puts a shield on `enemy`, whatever it takes (a foreman's rival, §8ш).
static func attach(enemy: Enemy) -> EliteShield:
	var shield := EliteShield.new()
	shield.name = "Shield"
	shield._enemy = enemy
	# Under the body that turns to its facing: the band stays in front.
	(enemy.visual if enemy.visual != null else enemy).add_child(shield)
	enemy.add_guard(shield.guard_hit)
	return shield


func _ready() -> void:
	Guards.register()
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = Color(Boss.COLOR_AMBER, Boss.SHIELD_ALPHA)
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_band = MeshInstance3D.new()
	_band.name = "Band"
	_band.mesh = _band_mesh()
	_band.material_override = _material
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)


func is_intact() -> bool:
	return _intact


## The band is seen (tests, the probe).
func is_shown() -> bool:
	return is_instance_valid(_band) and _band.visible


## True when a blow from `from` (a world point) comes within the arc in front.
func covers(from: Vector3) -> bool:
	var to := Flat.of(from - _enemy.global_position)
	if to.length_squared() < 0.0001:
		return true
	return rad_to_deg(_enemy.facing.angle_to(to.normalized())) <= Guards.tuned(&"elite/shield_arc_deg") * 0.5


## Health.pre_hit of its elite: a shot breaks it (its damage whole); a blow of
## the fists from the front is taken whole; from behind it breaks it and lands.
func guard_hit(hit: HitInfo) -> bool:
	if not _intact:
		return true
	if Guards.is_shot(hit):
		break_now(Guards.shot_cause(hit))
		return true
	if not Guards.is_fist(hit):
		return true
	if covers(_from(hit)):
		_clank()
		return false
	break_now(Guards.CAUSE_BEHIND)
	return true


## A blow of the fists taken: the band flashes, «ЩИТ» over it (the eye pass of task 10).
func _clank() -> void:
	Events.sfx.emit(&"shield_block", global_position)  # Task 47.7, No. 81.
	_clank_left = Guards.FLASH_SEC
	_material.albedo_color.a = CLANK_ALPHA
	if not is_instance_valid(_word) and is_instance_valid(_enemy):
		_word = Guards.make_word(_enemy, Strings.of(Guards.SHIELD_WORD))
	if is_instance_valid(_word):
		_word.text = Guards.word_for(Guards.SHIELD)
		_word.visible = true
	_word_left = Guards.WORD_SEC


## True while «ЩИТ» stands over it.
func is_word_shown() -> bool:
	return is_instance_valid(_word) and _word.visible


## The word over it now ("" when none stands).
func word_text() -> String:
	return _word.text if is_word_shown() else ""


## Breaks it by `cause`: the band fades, Events.guard_broken.
func break_now(cause: StringName) -> void:
	if not _intact:
		return
	_intact = false
	_fade_left = FADE_SEC
	_regrow_left = regrow_sec
	if is_instance_valid(_word):
		_word.visible = false
	_word_left = 0.0
	Events.guard_broken.emit(_enemy, Guards.SHIELD, cause)


func _physics_process(delta: float) -> void:
	if not _intact and _regrow_left > 0.0:
		_regrow_left -= WorldTime.delta(self, delta)
		if _regrow_left <= 0.0:
			_stand_again()
	if _intact and is_instance_valid(_enemy) and _enemy.is_active() and _knocked_into():
		break_now(Guards.CAUSE_KNOCKED)


func _process(delta: float) -> void:
	if _word_left > 0.0:
		_word_left = maxf(_word_left - delta, 0.0)
		if (_word_left <= 0.0 or not _intact) and is_instance_valid(_word):
			_word.visible = false
	if _clank_left > 0.0 and _intact:
		_clank_left = maxf(_clank_left - delta, 0.0)
		if _clank_left <= 0.0:
			_material.albedo_color.a = Boss.SHIELD_ALPHA
	if _fade_left <= 0.0:
		return
	_fade_left = maxf(_fade_left - delta, 0.0)
	_material.albedo_color.a = Boss.SHIELD_ALPHA * _fade_left / FADE_SEC
	if _fade_left <= 0.0:
		_band.visible = false


## §8яц.3: it stands again as it first stood (the band, no word).
func _stand_again() -> void:
	_intact = true
	_fade_left = 0.0
	_regrow_left = -1.0
	_material.albedo_color.a = Boss.SHIELD_ALPHA
	_band.visible = true


## Where a blow comes from: its source, or against its way.
func _from(hit: HitInfo) -> Vector3:
	var source := hit.source as Node3D
	if is_instance_valid(source) and source != _enemy:
		return source.global_position
	return _enemy.global_position - hit.direction


## Another enemy knocked into it faster than `elite/shield_break_speed`.
func _knocked_into() -> bool:
	var here := Flat.of(_enemy.global_position)
	var speed := Guards.tuned(&"elite/shield_break_speed")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other == _enemy:
			continue
		var push := other.knockback_velocity()
		if push.length() < speed:
			continue
		var to_it := here - Flat.of(other.global_position)
		if to_it.length() <= _enemy.body_radius + other.body_radius + KNOCK_REACH and push.dot(to_it) > 0.0:
			return true
	return false


## A curved band round the front (-Z, the way Enemy.face turns the body).
func _band_mesh() -> ArrayMesh:
	var radius := _enemy.body_radius + OUT if is_instance_valid(_enemy) else 0.85
	var half := deg_to_rad(Guards.tuned(&"elite/shield_arc_deg")) * 0.5
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in SEGMENTS + 1:
		var angle := lerpf(-half, half, float(i) / SEGMENTS)
		var out := Vector3(sin(angle), 0.0, -cos(angle))
		vertices.append(out * radius)
		vertices.append(out * radius + Vector3.UP * HEIGHT)
		normals.append(out)
		normals.append(out)
	var indices := PackedInt32Array()
	for i in SEGMENTS:
		var a := i * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
