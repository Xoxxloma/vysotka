## Rules §8д.18, R-67 (task 13): at psychosis 40+ the hologram freezes and its
## drawn face turns to the hero - within 25 degrees half a second on, the hero
## anywhere within 60 degrees of its front - whatever turn its clip gives its
## head; below 40 its face is its clip's.
extends TestCase

var _holo: Hologram
var _hero: Node3D
## The face's miss on the last drawn frame (degrees); -1: none drawn yet.
var _off: float = -1.0


## Measured on the drawn skeleton: off skeleton_updated a bone's pose is its
## clip's, the modifiers' turn not on it.
func _on_drawn() -> void:
	var skeleton := _holo.skeleton
	var head := skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	var pose := skeleton.global_transform * skeleton.get_bone_global_pose(head)
	var face := pose.basis.z
	face.y = 0.0
	var to := _hero.global_position + Vector3(0.0, 1.5, 0.0) - pose.origin
	to.y = 0.0
	_off = rad_to_deg(absf(face.signed_angle_to(to, Vector3.UP)))


func test_at_40_its_face_turns_to_the_hero() -> bool:
	_holo = Hologram.new()
	_holo.seed = 3
	add_node(_holo)
	_hero = Node3D.new()
	_hero.add_to_group(&"player")
	add_node(_hero)
	await frames(3)
	if _holo.skeleton == null:
		check(false, "the hologram has its figure's skeleton")
		return true
	_holo.skeleton.skeleton_updated.connect(_on_drawn)
	_holo.level_override = 1
	for deg: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		var dir := Vector3(sin(deg_to_rad(deg)), 0.0, cos(deg_to_rad(deg)))
		_hero.global_position = _holo.global_position + dir * 5.0
		_off = -1.0
		await seconds(0.6)
		check(_off >= 0.0, "R-67 the hero %d degrees off its front: a frame drawn" % deg)
		check(_off <= 25.0, "R-67 the hero %d degrees off its front: its face %.1f degrees off him" % [deg, _off])
	check(is_zero_approx(_holo.animation_player.speed_scale), "§8д.18 frozen at 40+")
	_holo.level_override = 0
	await seconds(0.6)
	check(absf(_holo.head_turn()) < 0.01 and _holo.animation_player.speed_scale > 0.0, "below 40: its clip's face, moving again")
	_holo.skeleton.skeleton_updated.disconnect(_on_drawn)
	return true
