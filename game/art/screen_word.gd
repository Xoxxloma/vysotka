## A word over a character (Guards.make_word: «БРОНЯ: бей выстрелом» and the
## like) that never leaves the screen (the lead, task 12): with the character by
## the screen's edge the word slides along it, MARGIN_PX from the edge, and back
## over the character when there is room. It moves its own `offset` only: where
## it hangs and what it says stay its owner's.
class_name ScreenWord
extends Label3D

## How far from the screen's edge the word keeps, in the screen's pixels.
const MARGIN_PX := 12.0


func _process(_delta: float) -> void:
	keep_on_screen()


## Slides the word inside the screen now; false when there is nothing to keep
## (hidden, no camera, behind it).
func keep_on_screen() -> bool:
	offset = Vector2.ZERO
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d() if viewport != null else null
	if not visible or camera == null or camera.is_position_behind(global_position):
		return false
	var at := camera.unproject_position(global_position)
	# The screen's pixels to a metre along the screen at the word's depth.
	var per_metre := (camera.unproject_position(global_position + camera.global_basis.x) - at).length()
	var units := pixel_size * global_basis.get_scale().x
	if per_metre <= 0.0001 or units <= 0.0:
		return false
	var half := text_size() * 0.5 * units * per_metre
	var rect := viewport.get_visible_rect().grow(-MARGIN_PX)
	var shift := Vector2.ZERO
	if at.x - half.x < rect.position.x:
		shift.x = rect.position.x - (at.x - half.x)
	elif at.x + half.x > rect.end.x:
		shift.x = rect.end.x - (at.x + half.x)
	if at.y - half.y < rect.position.y:
		shift.y = rect.position.y - (at.y - half.y)
	elif at.y + half.y > rect.end.y:
		shift.y = rect.end.y - (at.y + half.y)
	# The screen's y goes down, the word's up.
	offset = Vector2(shift.x, -shift.y) / (units * per_metre)
	return true


## The word's size in its own pixels, its outline round it.
func text_size() -> Vector2:
	var used := font if font != null else ThemeDB.fallback_font
	var size := used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return size + Vector2.ONE * outline_size * 2.0
