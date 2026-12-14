## Task 40.10 (the author on the tour, twice: «ключ не лежит в руке»; with the
## queue, the lead after the frame «до»: their hands open over the handles): a thing
## hung by its handle from a closed fist (the case, the string bag). Meshy's rigs
## have no finger bones; tools/models/rig/fist.py closes the hand in the model
## itself and adds its <Side>Grip bone in the fist's hole (a child of the hand: its
## +Y along the hole to the little finger's side, its +X out of the palm). This
## modifier, after the clip: the hand turned about its own length (at most `bend`)
## till the hole runs along `front`'s way (the case along his leg, 40.9: the clips
## hold some hands turned 60 degrees off it), the thing upright under the fist, its
## handle along the hole, its top `depth` over the hole's middle. Task 59.3: the
## foreman's spanner through his fist gone (the author: «для передовика проще убрать
## ключ из руки») and its wrist's bend with it. No class_name: preload("res://art/fist_grip.gd").
extends SkeletonModifier3D

var hand: int = -1
var grip: int = -1
var thing: Node3D
var depth: float = 0.0
var bend: float = 0.0
## The figure whose front (-Z) a hung thing's hole is turned along.
var front: Node3D


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or hand < 0 or grip < 0:
		return
	var at := skeleton.get_bone_global_pose(hand)
	var rest := skeleton.get_bone_rest(grip)
	var parent := skeleton.get_bone_parent(hand)
	if is_instance_valid(front) and parent >= 0:
		at = _turned_along(skeleton, at, rest, parent)
	if not is_instance_valid(thing):
		return
	var world := skeleton.global_transform * at * rest
	var axes := world.basis.orthonormalized()
	# Upright, its handle (its Z) along the hole laid level.
	var along := Vector3(axes.y.x, 0.0, axes.y.z)
	along = along.normalized() if along.length_squared() > 0.0001 else Vector3.BACK
	thing.global_transform = Transform3D(Basis(Vector3.UP.cross(along), Vector3.UP, along), world.origin + Vector3.UP * depth)


## The hand `at` turned about its length (at most `bend`) till its grip's hole
## (`rest`'s +Y) runs along `front`'s way or against it, whichever is nearer; set on
## the skeleton, returned.
func _turned_along(skeleton: Skeleton3D, at: Transform3D, rest: Transform3D, parent: int) -> Transform3D:
	var length := at.basis.y.normalized()
	var hole := (at.basis * rest.basis.y).normalized()
	var way := (skeleton.global_basis.inverse() * -front.global_basis.z).normalized()
	var hole_across := hole - length * hole.dot(length)
	var way_across := way - length * way.dot(length)
	if hole_across.length_squared() < 0.0001 or way_across.length_squared() < 0.0001:
		return at
	var turn := hole_across.signed_angle_to(way_across, length)
	if absf(turn) > PI * 0.5:
		turn -= signf(turn) * PI
	var turned := Basis(length, clampf(turn, -bend, bend)) * at.basis
	var above := skeleton.get_bone_global_pose(parent)
	skeleton.set_bone_pose_rotation(hand, (above.basis.inverse() * turned).get_rotation_quaternion())
	return Transform3D(turned, at.origin)
