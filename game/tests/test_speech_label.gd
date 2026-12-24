## A boss's line is read whole wherever he stands (rules §8ц.9): over his head as long as it lies in the view, by the far
## wall and by the side ones moved in just enough.
extends TestCase

const SPEECH := preload("res://art/speech_label.gd")
const TEXT := "Опять без вызова? Прошлый отказ ещё не высох."

var _camera: Camera3D


## `text`'s line at `at` under the game's kind of camera: its spot on the screen, in shares of the view.
func _spot(at: Vector3) -> Vector2:
	if _camera == null:
		_camera = Camera3D.new()
		add_node(_camera)
		_camera.look_at_from_position(Vector3(0.0, 16.0, 12.0), Vector3.ZERO)
		_camera.make_current()
		await frames(2)
	var line := SPEECH.make(0.0)
	add_node(line)
	line.text = TEXT
	SPEECH.place(line, at)
	return _camera.unproject_position(line.global_position) / line.get_viewport().get_visible_rect().size


func test_a_line_in_the_view_stays_over_him() -> bool:
	var at := Vector3(1.0, 3.0, 0.0)
	var spot := await _spot(at)
	var home := _camera.unproject_position(at) / _camera.get_viewport().get_visible_rect().size
	check(spot.is_equal_approx(home), "where he stands: %s, %s" % [spot, home])
	return true


## Rows of any number: over the head while there is room, else under the feet - across him never.
func test_a_line_never_lies_across_him() -> bool:
	await _spot(Vector3.ZERO)
	var high := _camera.get_viewport().get_visible_rect().size.y
	for feet: Vector3 in [Vector3.ZERO, Vector3(0.0, 0.0, -6.0), Vector3(0.0, 0.0, -9.0)]:
		for text: String in [TEXT, TEXT + "\n" + TEXT]:
			for tall: float in [2.0, 3.2, 4.5]:
				var line := SPEECH.make(0.0)
				add_node(line)
				line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				line.text = text
				var head := feet + Vector3.UP * tall
				SPEECH.place_clear(line, head, 1.7, feet)
				# The rows end at the line's spot and grow up off it.
				var end := _camera.unproject_position(line.global_position).y
				var over := end <= _camera.unproject_position(head).y
				var under := end - _camera.unproject_position(feet).y > 0.0
				check(over or under, "%s, %.1f m tall: clear of him" % [feet, tall])
				check(end < high and end > high * SPEECH.TOP, "%s, %.1f m tall: in the view" % [feet, tall])
	return true


func test_a_line_past_the_view_s_edge_comes_in() -> bool:
	var far := await _spot(Vector3(0.0, 4.0, -14.0))
	check(far.y > SPEECH.TOP and far.y < 0.3, "by the far wall: under the room's row, near its top (%.2f)" % far.y)
	check_near(far.x, 0.5, "not moved aside", 0.01)
	var right := await _spot(Vector3(13.0, 1.0, 0.0))
	check(right.x < 1.0 - SPEECH.SIDE - 0.05 and right.x > 0.5, "by the right wall: in by its half (%.2f)" % right.x)
	var left := await _spot(Vector3(-13.0, 1.0, 0.0))
	check_near(left.x, 1.0 - right.x, "by the left one the same", 0.01)
	return true
