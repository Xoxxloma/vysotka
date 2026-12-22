## Hangs a thing by its handle from a closed fist (the case, the string bag): a modifier after the clip, on the
## <Side>Grip bone tools/models/rig/fist.py adds in the fist's hole (+Y to the little finger's side, +X out of the palm).
## No class_name: preload("res://art/fist_grip.gd").
extends SkeletonModifier3D

var hand: int = -1
var grip: int = -1
var thing: Node3D
## The thing hangs upright under the fist, its handle along the hole, its top this far over the hole's middle.
var depth: float = 0.0
## The hand's turn about its own length, at most, till the hole runs along `front`'s way (the case along his leg:
## some clips hold the hand 60 degrees off).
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
