## Shows where to go when the fight has moved out of sight: while the floor is
## not cleared and no living enemy is in the frame, an arrow at the screen edge
## points at the living enemy nearest to the player, asleep or not. On a floor
## of several halls the player would otherwise have to search for the last one.
##
## The arrow points straight at the enemy, through walls: it is a compass, not a route.
##
## It gives way to the arrows of the hunt: while it is suppressed (a snitch is
## running, a loudspeaker is calling) it shows nothing, so two arrows never lie
## on one spot and the player is not sent two ways at once.
##
## On a floor the player leaves instead of clearing nobody has to be found:
## with `awake_only` set, sleeping enemies are not pointed at and do not count
## as "an enemy in the frame" either.
##
## Works only while it is active (a floor is being fought): _process is off the
## rest of the time.
class_name EnemyPointer
extends EdgePointer

const LABEL_TEXT := "ВРАГИ"
## Seconds with no enemy in the frame before the arrow comes up, so it does not
## flash in the middle of a fight when an enemy steps out of the frame for a moment.
const SHOW_DELAY := 0.6

## True: only enemies that are awake are looked at.
var awake_only: bool = false

var _waves: WaveDirector
var _player: Node3D
var _active: bool = false
var _suppressed: bool = false
var _unseen_for: float = 0.0


func _ready() -> void:
	super._ready()
	set_label_text(LABEL_TEXT)
	set_color(UiStyle.COLOR_ENEMY)
	set_process(_active)


## `waves` gives the living enemies; "nearest" is measured from `player`.
func bind(waves: WaveDirector, player: Node3D) -> void:
	_waves = waves
	_player = player


## On for the time a floor is being fought. Switching it off removes the arrow.
func set_active(active: bool) -> void:
	_active = active and _waves != null
	_unseen_for = 0.0
	set_process(_active)
	if not _active:
		point_at(null)


func is_active() -> bool:
	return _active


## While suppressed the arrow is not shown; afterwards it waits its usual delay again.
func set_suppressed(suppressed: bool) -> void:
	if suppressed == _suppressed:
		return
	_suppressed = suppressed
	_unseen_for = 0.0
	if suppressed:
		point_at(null)


func is_suppressed() -> bool:
	return _suppressed


func _update(delta: float) -> void:
	if _suppressed:
		return
	var nearest := _nearest_when_none_in_frame()
	if nearest == null:
		_unseen_for = 0.0
		point_at(null)
		return
	_unseen_for += delta
	point_at(nearest if _unseen_for >= SHOW_DELAY else null)


## The living enemy nearest to the player, or null when some enemy is in sight
## (feet and body in the frame and not under a HUD block), nobody lives, or
## there is no camera to judge by.
func _nearest_when_none_in_frame() -> Node3D:
	if not is_instance_valid(_waves) or not is_inside_tree():
		return null
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var from := _player.global_position if is_instance_valid(_player) else camera.global_position
	var nearest: Node3D = null
	var nearest_distance := INF
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		if awake_only and enemy.has_method(&"is_dormant") and enemy.call(&"is_dormant"):
			continue
		var world := enemy.global_position
		if is_in_sight(enemy):
			return null
		var distance := Vector2(world.x - from.x, world.z - from.z).length_squared()
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest
