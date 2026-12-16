## Task 71, S9 (the lead's decision on the copy's look): a copier's copy - the
## same model of its enemy, translucent grey, with the stamp «КОПИЯ» over it; no
## static (static is psychosis's alone), no teal, no new red. Its own overlay over
## every mesh of its look (one material for all copies, kept: engineering §7).
class_name CopyStamp
extends RefCounted

const STAMP := "КОПИЯ"
const STAMP_NAME := "CopyStamp"
const GREY := Color(0.62, 0.64, 0.66, 0.55)
const STAMP_COLOR := Color(0.85, 0.86, 0.88)
const STAMP_HEIGHT := 2.5
static var _grey: StandardMaterial3D


## Greys `copy`'s look and puts the stamp over it.
static func put(copy: Enemy) -> void:
	if copy == null or copy.visual == null:
		return
	if _grey == null:
		_grey = StandardMaterial3D.new()
		_grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grey.albedo_color = GREY
	for node in copy.visual.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_overlay = _grey
	var stamp := Label3D.new()
	stamp.name = STAMP_NAME
	stamp.text = STAMP
	stamp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stamp.no_depth_test = true
	stamp.font_size = 44
	stamp.outline_size = 10
	stamp.pixel_size = 0.01
	stamp.modulate = STAMP_COLOR
	stamp.position = Vector3(0.0, STAMP_HEIGHT, 0.0)
	copy.visual.add_child(stamp)


## The stamp over `copy`, null for none.
static func stamp_of(copy: Enemy) -> Label3D:
	return copy.visual.get_node_or_null(STAMP_NAME) as Label3D if copy != null and copy.visual != null else null
