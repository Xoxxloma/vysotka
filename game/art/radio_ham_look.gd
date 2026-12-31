## The radio ham at the table of his room (§8яр.1): he sits on a stool fitted under his hips (as
## OffShiftLook's crate), on the teacher's typing clip so his soles stay on the floor; his set on the
## room's table before him, his hands at work by it. No class_name: preload("res://art/radio_ham_look.gd").
extends "res://art/neighbour_look.gd"

## His stool under his hips: its top this far below them (metres), its size.
const SEAT_BELOW := 0.1
const SEAT := Vector2(0.42, 0.42)
const SEAT_PROP := "stool"
## The room's table: its top, its near edge before him (the room's meta desk_top where it has one).
const DESK_TOP := 0.7
## His set on it this far before his hips, between his hands' work.
const SET_AHEAD := 0.62
const SET_KIND := &"set"

var seat: Node3D
var radio: Node3D
## His table's top under his set (metres).
var desk_top: float = DESK_TOP


## His stool and his set once his stand is on the floor (CharacterVisual's lift).
func _ground() -> void:
	super._ground()
	_seat_me()


func _seat_me() -> void:
	if not has_model() or skeleton == null or seat != null:
		return
	animation_player.advance(0.0)
	var under := Vector3(0.0, 0.5, 0.0)
	var hips := skeleton.find_bone("mixamorig_Hips")
	if hips >= 0:
		under = global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin)
	seat = EnvTarget._model(SEAT_PROP, Vector3(SEAT.x, maxf(under.y - SEAT_BELOW, 0.2), SEAT.y))
	if seat != null:
		seat.name = "Seat"
		seat.position = Vector3(under.x, 0.0, under.z)
		add_child(seat)
	radio = HELD_THINGS.make(SET_KIND)
	if radio != null:
		as_prop(radio)
		add_child(radio)
		# Its bottom on the table's top (made held by its middle: its origin its centre).
		var box := HELD_THINGS._bounds(radio, Transform3D.IDENTITY)
		radio.position = Vector3(under.x, desk_top - box.position.y, under.z - SET_AHEAD)


## His set on the table is a prop of his room, as the scope beside it: its paint lifted (PropLight.lift),
## its shadow on the table, no toon - a held thing's ink line and black top-lit sides would make a dark
## set a black block. Out of ArtToon's group: a mode's switch would ink it anew.
static func as_prop(thing: Node3D) -> void:
	ArtToon.apply(thing, ArtToon.Mode.OFF)
	thing.remove_from_group(ArtToon.GROUP)
	PropLight.lift(thing)
	for node in thing.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
