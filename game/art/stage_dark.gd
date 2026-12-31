## The last stage of the Conductor's fight: the hall goes dark, one spotlight is left on whom it follows. The figures
## keep their own moon: the hero, the enemy and the red on the floor read as before. Given back as it goes.
## No class_name: preload("res://art/stage_dark.gd").
extends SpotLight3D

const LIGHTS_DOWN := preload("res://art/lights_down.gd")
## The room's lights and the moon at these shares, so long going down.
const LAMPS := 0.12
const MOON := 0.3
## The recorded spectators keep this much of their light: seen, no brighter than the two who fight.
const HALL := 0.4
const DOWN_SEC := 0.8
const HIGH := 9.0
const ENERGY := 26.0
const ANGLE := 15.0
const EDGE := 0.12
## It leans from the hall's side by this much (m), so his own dark falls behind him.
const LEAN := 1.0

## The room's node whose lights go down, and the picture that does with them.
var room: Node3D
var picture: GeometryInstance3D
var _on: bool = false
var _share: float = 0.0
var _down: LIGHTS_DOWN
var _follow: Node3D


func _ready() -> void:
	light_energy = 0.0
	spot_range = HIGH + 2.0
	spot_angle = ANGLE
	spot_angle_attenuation = EDGE
	shadow_enabled = false
	basis = Basis.looking_at(Vector3(0.0, -HIGH, -LEAN), Vector3.FORWARD)
	visible = false


## Dark, the spotlight on `follow` (null - on the floor's middle), or light again.
func fall(on: bool, follow: Node3D = null) -> void:
	_on = on
	_follow = follow
	if not on or _down != null:
		return
	_down = LIGHTS_DOWN.new()
	for light: Light3D in room.find_children("*", "Light3D", true, false):
		if light != self and light.visible:
			_down.add(light, &"light_energy", light.light_energy * LAMPS)
	_down.add_group(get_tree(), RoomLook.MOON_GROUP, MOON)
	_down.add_group(get_tree(), RoomLook.FLOOR_FILL_GROUP, MOON)
	_down.add(picture, &"transparency", 1.0 - MOON)
	for hall: HoloAudience in get_tree().get_nodes_in_group(HoloAudience.GROUP):
		_down.add(hall, &"lit", hall.lit * HALL)


func _process(delta: float) -> void:
	if _down == null:
		return
	var at := _follow.global_position if is_instance_valid(_follow) else Vector3.ZERO
	global_position = Vector3(at.x, HIGH, at.z + LEAN)
	# All the way down it leaves the lights alone: the chandelier's own blinks as it falls.
	if _on and _share >= 1.0:
		return
	_share = move_toward(_share, 1.0 if _on else 0.0, delta * WorldTime.of(self) / DOWN_SEC)
	visible = _share > 0.0
	light_energy = ENERGY * _share
	if _share <= 0.0:
		_give_back()
	else:
		_down.show(_share)


func _exit_tree() -> void:
	_give_back()


func _give_back() -> void:
	if _down != null:
		_down.restore()
		_down = null
