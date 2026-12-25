## A figure's head turned to the hero while he is near, the rest of it at its own work: a modifier after the clip and its
## lean. No class_name: preload("res://art/head_to_hero.gd").
extends SkeletonModifier3D

## Who looks, a row a model: from how far (metres).
const WATCHERS: Dictionary[String, float] = {"delivery_man": 3.0}
## The bones that turn, each its share of the way.
const SHARES: Dictionary[String, float] = {"Neck": 0.4, "Head": 0.6}
## The most the head turns to a side; past BEHIND he does not look round (degrees).
const MOST := 65.0
const BEHIND := 125.0
## About this long to turn (seconds).
const TURN_SEC := 0.18

var figure: Node3D
var reach: float = 0.0

var _bones: Dictionary[int, float] = {}
var _heroes: GroupList
var _turn: float = 0.0


## `model`'s head on `p_figure`'s `skeleton`, where he is of WATCHERS.
static func watch_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not WATCHERS.has(model):
		return
	var head := new()
	head.name = "HeadToHero"
	head.figure = p_figure
	head.reach = WATCHERS[model]
	head.setup(skeleton)
	skeleton.add_child(head)


func setup(skeleton: Skeleton3D) -> void:
	for bone: String in SHARES:
		var at := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone)
		if at >= 0:
			_bones[at] = SHARES[bone]


func _ready() -> void:
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)


func _process(delta: float) -> void:
	_turn = lerpf(_turn, _wanted(), 1.0 - exp(-delta / TURN_SEC))


## How far to his right the hero is now (degrees); 0 with none near or behind him.
func _wanted() -> float:
	var hero := _heroes.first() as Node3D
	if hero == null or not is_instance_valid(figure):
		return 0.0
	var way := figure.global_transform.affine_inverse() * hero.global_position
	var aside := rad_to_deg(atan2(way.x, -way.z))
	if Vector2(way.x, way.z).length() > reach or absf(aside) > BEHIND:
		return 0.0
	return clampf(aside, -MOST, MOST)


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure) or absf(_turn) < 0.05:
		return
	var up := (skeleton.global_basis.inverse() * figure.global_basis.y).normalized()
	for bone: int in _bones:
		var turned := Basis(up, -deg_to_rad(_turn * _bones[bone])) * skeleton.get_bone_global_pose(bone).basis
		var above := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
		skeleton.set_bone_pose_rotation(bone, (above.inverse() * turned).get_rotation_quaternion())
