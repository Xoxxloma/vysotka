## The player's grab and throw. Stands under Player/WeaponMount beside the Fists.
##
## A press takes the nearest enemy within `grab/range` in the arc in front of
## the aim; a second press throws it along the aim. While an enemy is held the
## owner walks at `grab/move_scale` of its speed and the Fists do not punch.
## The hold breaks (the enemy stands where it is and acts at once) when the
## owner is stunned, launched, teleported or dead, and after `grab/hold_max`.
##
## What the enemy does in the hands, in the air and at the end of the flight is
## the enemy's own business (Enemy.grab / release / throw_along).
##
## The limits of the grab (rules 2.9, D-040, on by default since the author's
## demo; 0 gives back the grab before it): as a hold runs out the enemy breaks
## free and shoves the owner at
## `grab/break_push`, and the owner is open for `grab/break_open` (no dash, no
## punch: Player.open_for); after a throw or a hold run out the next grab waits
## `grab/cooldown` (after a hold run out never less than `grab/break_cooldown`);
## `grab/hold_bar` 1 shows a bar over the held enemy, the hold left.
##
## `grab/enabled` 0 or the drum's loop (rules §8в.1, R-46, task 10): the grab is
## off and its button is the strong strike's (Strike); whoever is held then is let go.
class_name Grab
extends WeaponBase

const TUNING: Dictionary[StringName, float] = {
	## 1: the grab; 0: the strong strike on its button (rules §8в.1). Rules §8д.21
	## (task 13): 0 by default, the drum's loop; the grab in the old presets only.
	&"grab/enabled": 0.0,
	&"grab/range": 2.2,
	&"grab/arc_deg": 160.0,
	## After a grab that took nobody (or was refused) the next one waits this long.
	&"grab/miss_cooldown": 0.4,
	&"grab/move_scale": 0.7,
	&"grab/hold_max": 2.5,
	## After a hold that ran out of time the next grab waits at least this long.
	&"grab/break_cooldown": 1.0,
	&"grab/buffer": 0.1,
	## As a hold runs out: the enemy shoves the owner away at this speed (m/s).
	&"grab/break_push": 6.0,
	## And the owner is open this long: no dash, no punch.
	&"grab/break_open": 0.4,
	## After a throw or a hold that ran out the next grab waits this long.
	&"grab/cooldown": 3.0,
	## 1: a bar over the held enemy shows the hold left.
	&"grab/hold_bar": 1.0,
}
const ENEMY_GROUP := &"enemies"
## Reasons of Events.grab_ended.
const REASON_THROW := &"throw"
const REASON_TIMEOUT := &"timeout"
const REASON_BROKEN := &"broken"
const REASON_DIED := &"died"
## Closer than this the target has no usable direction: it counts as in the arc.
const POINT_BLANK := 0.05
const BAR_SIZE := Vector2(1.0, 0.1)
const BAR_HEIGHT := 2.4
const BAR_BACK := Color(0.04, 0.04, 0.06, 0.85)
## The hold is the hero's: his teal.
const BAR_FILL := Palette.HERO

var _held: Node3D
var _held_health: Health
var _hold_left: float = 0.0
var _cooldown_left: float = 0.0
## How long the cooldown running now was when it began.
var _cooldown_total: float = 0.0
var _bar_back: MeshInstance3D
var _bar_fill: MeshInstance3D


func _ready() -> void:
	super._ready()
	if is_instance_valid(aimer) and aimer.has_signal(&"teleported"):
		aimer.connect(&"teleported", _on_owner_teleported)
	_bar_back = _bar_quad("HoldBack", BAR_BACK, 0)
	_bar_fill = _bar_quad("HoldFill", BAR_FILL, 1)


func _exit_tree() -> void:
	# The scene is going away: the enemy is let go, and nobody is told.
	if is_holding():
		_let_go()
	_forget()


func is_holding() -> bool:
	return is_instance_valid(_held)


## The enemy in the hands; null when there is none.
func held_enemy() -> Node3D:
	return _held if is_holding() else null


## Seconds until a grab is possible again; 0 when it is.
func cooldown_left() -> float:
	return _cooldown_left


## How ready the grab is: 1 ready, 0 just used (the HUD shows it when
## `grab/cooldown` is on).
func readiness() -> float:
	if _cooldown_left <= 0.0 or _cooldown_total <= 0.0:
		return 1.0
	return clampf(1.0 - _cooldown_left / _cooldown_total, 0.0, 1.0)


## Seconds of the hold left; 0 with nobody in the hands.
func hold_left() -> float:
	return _hold_left if is_holding() else 0.0


## Whom a press would reach now: the nearest enemy within `grab/range` in the arc
## in front of the aim that no wall covers, whether it can be grabbed or not (a
## brute is refused). Null when nobody is there.
func target_in_reach() -> Node3D:
	return _nearest_in_reach()


## Lets the held enemy go without a throw: it stands where it is and acts at
## once. `reason` goes to Events.grab_ended (&"broken", &"timeout").
func drop(reason: StringName) -> void:
	if not is_holding():
		return
	var enemy := _held
	_let_go()
	if reason == REASON_TIMEOUT:
		_cool(maxf(tune(&"grab/break_cooldown"), tune(&"grab/cooldown")))
		_break_free(enemy)
	_finish(reason)


## Takes the nearest enemy in reach, or throws the one in the hands. True when
## something happened (a grab, a refusal, a miss or a throw); false while the
## grab is cooling down or the owner is in a dash.
func try_grab() -> bool:
	if not is_on():
		return false
	if owner_is_dashing() and not is_holding():
		return false
	if is_holding():
		_throw()
		return true
	if _cooldown_left > 0.0 or _finisher_locked():
		return false
	_take()
	return true


## The grab is on (rules §8в.1): `grab/enabled` 1 and not the drum's loop
## (preset 7 gives the button to the strong strike whatever the knob, R-46).
func is_on() -> bool:
	return not Strike.is_on()


## The pause after the finisher of the Fists beside it (rules 2.4a): no grab.
func _finisher_locked() -> bool:
	var fists := get_parent().get_node_or_null(^"Fists") as Fists if get_parent() != null else null
	return fists != null and fists.finisher_lock_left() > 0.0


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"grab"


func _buffer_sec() -> float:
	return tune(&"grab/buffer")


func _use() -> bool:
	if not is_on():
		# The button is the strike's: the press is not this weapon's.
		return true
	return try_grab()


## Disabled: whoever is in the hands is let go.
func _cancel() -> void:
	drop(REASON_BROKEN)


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_refresh_bar()
	if _held != null and not is_instance_valid(_held):
		# Removed from the game while held (the room ended): nothing to let go of.
		_forget()
		return
	if not is_holding():
		return
	if _owner_lost_hold() or not is_on():
		drop(REASON_BROKEN)
		return
	_hold_left -= delta
	if _hold_left <= 0.0:
		drop(REASON_TIMEOUT)


## A stun, a flight or death opens the hands; a screen that only takes control away does not.
func _owner_lost_hold() -> bool:
	if owner_is_dead():
		return true
	if not is_instance_valid(aimer):
		return false
	for state: StringName in [&"is_stunned", &"is_launching"]:
		if aimer.has_method(state) and aimer.call(state):
			return true
	return false


func _take() -> void:
	var enemy := _nearest_in_reach()
	if enemy == null:
		_cool(tune(&"grab/miss_cooldown"))
		return
	if not enemy.call(&"can_be_grabbed"):
		_cool(tune(&"grab/miss_cooldown"))
		if enemy.has_method(&"refuse_grab"):
			enemy.call(&"refuse_grab")
		Events.grab_refused.emit(enemy)
		return
	enemy.call(&"grab", self)
	if enemy.has_method(&"is_held") and not enemy.call(&"is_held"):
		_cool(tune(&"grab/miss_cooldown"))
		return
	_held = enemy
	_held_health = enemy.get_node_or_null(^"Health") as Health
	if _held_health != null:
		_held_health.died.connect(_on_held_died)
	_hold_left = tune(&"grab/hold_max")
	_set_owner_speed(tune(&"grab/move_scale"))
	Events.grab_started.emit(enemy)


## The nearest enemy within `grab/range` in the arc in front of the aim that a
## wall does not cover. Enemies under their spawn mark and in the air are not there.
func _nearest_in_reach() -> Node3D:
	var origin := attack_origin()
	var aim := aim_direction()
	var reach := tune(&"grab/range")
	var half_arc := deg_to_rad(tune(&"grab/arc_deg")) * 0.5
	var space := get_world_3d().direct_space_state
	var nearest: Node3D = null
	var nearest_distance := INF
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as Node3D
		if enemy == null or not enemy.has_method(&"can_be_grabbed") or not enemy.has_method(&"grab"):
			continue
		if enemy.has_method(&"is_active") and not enemy.call(&"is_active"):
			continue
		if enemy.has_method(&"is_thrown") and enemy.call(&"is_thrown"):
			continue
		var to := enemy.global_position - origin
		to.y = 0.0
		var distance := to.length()
		if distance > reach or distance >= nearest_distance:
			continue
		if distance > POINT_BLANK and aim.angle_to(to) > half_arc:
			continue
		var query := PhysicsRayQueryParameters3D.create(
			origin, Vector3(enemy.global_position.x, origin.y, enemy.global_position.z), Layers.WORLD
		)
		if not space.intersect_ray(query).is_empty():
			continue
		nearest = enemy
		nearest_distance = distance
	return nearest


func _throw() -> void:
	var enemy := _held
	# The enemy reads who throws it from its holder: thrown first, forgotten after.
	enemy.call(&"throw_along", aim_direction())
	_finish(REASON_THROW)
	_cool(tune(&"grab/cooldown"))
	Events.enemy_thrown.emit(enemy)


func _cool(seconds: float) -> void:
	_cooldown_left = maxf(seconds, 0.0)
	_cooldown_total = _cooldown_left


## The hold ran out: the enemy shoves the owner away and leaves him open.
func _break_free(enemy: Node3D) -> void:
	if not is_instance_valid(aimer):
		return
	var push := tune(&"grab/break_push")
	if push > 0.0 and is_instance_valid(enemy) and aimer.has_method(&"apply_knockback"):
		var owner_at: Vector3 = aimer.global_position
		var away: Vector3 = owner_at - enemy.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else -aim_direction()
		aimer.call(&"apply_knockback", away * push)
	var open := tune(&"grab/break_open")
	if open > 0.0 and aimer.has_method(&"open_for"):
		aimer.call(&"open_for", open)


func _let_go() -> void:
	if is_holding() and _held.has_method(&"release"):
		_held.call(&"release")


func _finish(reason: StringName) -> void:
	var enemy := _held
	_forget()
	Events.grab_ended.emit(enemy, reason)


func _forget() -> void:
	if _held_health != null and is_instance_valid(_held_health) and _held_health.died.is_connected(_on_held_died):
		_held_health.died.disconnect(_on_held_died)
	_held = null
	_held_health = null
	_hold_left = 0.0
	_set_owner_speed(1.0)


func _set_owner_speed(scale: float) -> void:
	if is_instance_valid(aimer) and &"speed_scale" in aimer:
		aimer.set(&"speed_scale", scale)


func _bar_quad(quad_name: String, color: Color, priority: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = priority
	material.albedo_color = color
	var mesh := QuadMesh.new()
	mesh.size = BAR_SIZE
	mesh.material = material
	var quad := MeshInstance3D.new()
	quad.name = quad_name
	quad.mesh = mesh
	quad.top_level = true
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	quad.visible = false
	add_child(quad)
	return quad


## The bar over the held enemy: the hold left, with `grab/hold_bar` on.
func _refresh_bar() -> void:
	if _bar_fill == null:
		return
	var shown := is_holding() and tune(&"grab/hold_bar") >= 0.5
	_bar_back.visible = shown
	_bar_fill.visible = shown
	if not shown:
		return
	var at := _held.global_position + Vector3(0.0, BAR_HEIGHT, 0.0)
	_bar_back.global_position = at
	_bar_fill.global_position = at
	var total := tune(&"grab/hold_max")
	var share := clampf(_hold_left / total, 0.0, 1.0) if total > 0.0 else 0.0
	var mesh := _bar_fill.mesh as QuadMesh
	mesh.size = Vector2(BAR_SIZE.x * share, BAR_SIZE.y)
	mesh.center_offset = Vector3(-BAR_SIZE.x * (1.0 - share) * 0.5, 0.0, 0.0)


## Died in the hands: the hands are free.
func _on_held_died(_hit: HitInfo) -> void:
	_finish(REASON_DIED)


## Moved by something that is not walking (the rewind, a new room): the hold breaks.
func _on_owner_teleported() -> void:
	drop(REASON_BROKEN)
