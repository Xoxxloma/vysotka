## Shows where to go when the fight has moved out of sight: while the floor is
## not cleared and no living enemy is in the frame, an arrow at the screen edge
## points at the living enemy nearest to the player, asleep or not. On a floor
## of several halls the player would otherwise have to search for the last one.
##
## The arrow points straight at the enemy, through walls: it is a compass, not a route.
##
## Works only while it is active (a floor is being fought): _process is off the
## rest of the time.
class_name EnemyPointer
extends EdgePointer

const LABEL_TEXT := "ВРАГИ"
## Seconds with no enemy in the frame before the arrow comes up, so it does not
## flash in the middle of a fight when an enemy steps out of the frame for a moment.
const SHOW_DELAY := 0.6

var _waves: WaveDirector
var _player: Node3D
var _active: bool = false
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


func _update(delta: float) -> void:
	var nearest := _nearest_when_none_in_frame()
	if nearest == null:
		_unseen_for = 0.0
		point_at(null)
		return
	_unseen_for += delta
	point_at(nearest if _unseen_for >= SHOW_DELAY else null)


## The living enemy nearest to the player, or null when some enemy is in sight
## (in the frame and not under a HUD block), nobody lives, or there is no camera
## to judge by.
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
		var world := enemy.global_position
		if not camera.is_position_behind(world) and is_point_seen(camera.unproject_position(world)):
			return null
		var distance := Vector2(world.x - from.x, world.z - from.z).length_squared()
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest
