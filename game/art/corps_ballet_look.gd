## Task 105.2: Кордебалет (tier 4's creep; docs/tasks/84_tier4_palace.md 84.1: a lunge,
## a spring back; rehearsal clothes, a number on the back - from above it tells him from
## the Ballerina) on his model (assets/characters/corps_ballet, the author's v6: a live
## dancer in make-up, the steel jaw brace, springs on the shins). He runs on the
## creep's fast run; his attack is Mixamo's lunge forward («Lunging Forward To Bite»:
## the body thrown at the hero, the blow where his hands are furthest ahead).
##
## His number (the model lost it): a little screen on his back riding the chest's bone
## - a dark plate, its number a cold white (the palace's screens: no amber, no red),
## one of NUMBERS by the look's own dice.
extends Tier4Look

const LUNGE := "corps_lunge"
const NUMBERS := Vector2i(3, 48)
## The plate (m): its size, how far off the back, its height on the chest's bone.
const PLATE := Vector2(0.24, 0.18)
const PLATE_OFF := 0.025
const NUMBER_COLOUR := Color(0.9, 0.92, 0.93)
const PLATE_COLOUR := Color(0.07, 0.07, 0.08)

## The number on his back.
var number: int = 0
var plate: Node3D


func _run_path() -> String:
	return RUN_FAST


func _attack_path() -> String:
	return _own_anim(LUNGE)


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model():
		return
	number = NUMBERS.x + int(get_instance_id() % (NUMBERS.y - NUMBERS.x + 1))
	var chest := bone_rest_in_model("Spine2")
	var depth := body_depth_at(chest.y, 0.1)
	var back := depth.x if depth != Vector2.ZERO else chest.z - 0.12
	# Facing back (-Z of the model): turned round the up axis.
	plate = ride_bone("Spine2", Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, chest.y, back - PLATE_OFF)), "Number")
	if plate == null:
		return
	box(plate, Vector3(PLATE.x, PLATE.y, 0.02), Vector3.ZERO, paint(PLATE_COLOUR), "Plate")
	dress_things([plate])
	var label := Label3D.new()
	label.name = "Digits"
	label.text = str(number)
	label.font_size = 64
	label.pixel_size = 0.0022
	label.modulate = NUMBER_COLOUR
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.position = Vector3(0.0, 0.0, 0.012)
	label.layers = 1 << (CHARACTER_LAYER - 1)
	plate.add_child(label)
