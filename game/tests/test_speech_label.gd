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


## How the labels lie on the screen: each one's rows (px), top and bottom, in the column's order.
func _rows(column: Array[Label3D]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for line: Label3D in column:
		var at := line.global_position
		var row := _camera.unproject_position(at).distance_to(_camera.unproject_position(at + _camera.global_basis.y * line.font_size * line.pixel_size))
		var middle := _camera.unproject_position(at).y - (row * 0.5 if line.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else 0.0)
		out.append(Vector2(middle - row * 0.5, middle + row * 0.5))
	return out


## `column`'s rows clear of the room's row, of one another and of the body from `head` to `feet`.
func _check_clear(column: Array[Label3D], head: Vector3, feet: Vector3, who: String) -> void:
	var rows := _rows(column)
	var top := _camera.unproject_position(head).y
	var bottom := _camera.unproject_position(feet).y
	for index: int in rows.size():
		var row := rows[index]
		check(row.x >= _camera.get_viewport().get_visible_rect().size.y * SPEECH.TOP, "%s, label %d: under the room's row" % [who, index])
		check(row.y <= top or row.x >= bottom, "%s, label %d: off the body (%s, the body %.0f-%.0f)" % [who, index, row, top, bottom])
		for other: int in index:
			check(row.y <= rows[other].x or row.x >= rows[other].y, "%s, labels %d and %d: off each other" % [who, other, index])


## The word and the line of one boss stay together: both over his head, or by the far wall both under his feet.
func test_a_boss_s_labels_never_lie_on_each_other() -> bool:
	await _spot(Vector3.ZERO)
	for feet: Vector3 in [Vector3.ZERO, Vector3(0.0, 0.0, -5.0), Vector3(0.0, 0.0, -9.0), Vector3(12.0, 0.0, -9.0)]:
		var column: Array[Label3D] = []
		for text: String in ["КУХАРКА · УБОРЩИЦА · ВАХТЁРША", TEXT]:
			var line := SPEECH.make(0.0)
			add_node(line)
			line.text = text
			line.visible = true
			column.append(line)
		var head := feet + Vector3.UP * 2.9
		SPEECH.place_column(column, head, 1.0, feet)
		_check_clear(column, head, feet, "at %s" % feet)
		check(column[1].global_position.y != column[0].global_position.y and _rows(column)[1].x < _rows(column)[0].x, "at %s: the line over the word" % feet)
	return true


## The bosses with a sign of their own over them, by the far wall and in the middle, silent and speaking.
func test_a_boss_s_own_sign_keeps_the_rule() -> bool:
	await _spot(Vector3.ZERO)
	var hero := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(hero)
	hero.control_enabled = false
	for feet: Vector3 in [Vector3.ZERO, Vector3(0.0, 0.0, -9.0)]:
		hero.position = feet + Vector3(0.0, 0.0, 6.0)
		var trio := (load("res://enemies/boss.tscn") as PackedScene).instantiate() as Boss
		var kadr := (load(Kadrovik.SCENE) as PackedScene).instantiate() as Kadrovik
		for enemy: Enemy in [trio, kadr]:
			enemy.setup(hero, null)
			enemy.position = feet
			add_node(enemy)
		await physics_frames(2)
		_camera.make_current()
		for says: bool in [false, true]:
			if says:
				trio.figure.say(TEXT)
				kadr.say(TEXT, 2.0)
			await physics_frames(2)
			var hers: Array[Label3D] = [trio.figure.word]
			var his: Array[Label3D] = [kadr.look.sign_label]
			if says:
				hers.append(trio.figure.line)
				his.append(kadr.look.line)
			_check_clear(hers, trio.global_position + Vector3.UP * 2.9, trio.global_position, "the Trio at %s" % feet)
			check(kadr.look.sign_label.visible, "control: his glass stands")
			_check_clear(his, kadr.global_position + Vector3.UP * 2.7, kadr.global_position, "the Kadrovik at %s" % feet)
		trio.queue_free()
		kadr.queue_free()
		await physics_frames(2)
	return true
