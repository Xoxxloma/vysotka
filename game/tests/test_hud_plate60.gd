## Task 60.5 (the author on build task-59, 15 December 2026: «броня в менюшке слева
## наползает на здоровье и выглядит некрасиво плюс знак + перед числом убрать, он
## бессмысленный»). The HUD's plate of numbers (rules §8як.8, hud_plate.gd):
## - the armour's number never runs into the health's («120 /120») - nor any of the
##   plate's words and numbers into another or across a seam - at any health, its
##   maximum and any armour, on every window of the settings (§8н, 1280x720 to
##   2560x1440, and the author's 3440x1442);
## - the armour a bare number, no «+»;
## - the cells keep their places as the numbers change (one to three figures).
## Red on the old plate (game_hud.gd before task 60.5: the armour at the values'
## left + 62, «120 /120» 68 wide; «+20»).
extends TestCase

const PLATE := preload("res://ui/hud_plate.gd")
const HEALTHS: Array[Vector2] = [
	Vector2(1, 100), Vector2(9, 120), Vector2(30, 120), Vector2(99, 120), Vector2(100, 100),
	Vector2(120, 120), Vector2(88, 250), Vector2(250, 250), Vector2(999, 999),
]
const ARMOURS: Array[Vector2] = [Vector2(0, 8), Vector2(8, 8), Vector2(3, 20), Vector2(20, 20), Vector2(99, 100), Vector2(100, 100)]
const WINDOWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1442)]
## Clear space (px of the 1600 x 900 screen) kept between two words or a word and a seam.
const CLEAR := 2.0

var _root_size := Vector2i.ZERO


func cleanup() -> void:
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
		_root_size = Vector2i.ZERO
	super.cleanup()


func _window(at: Vector2i) -> void:
	if _root_size == Vector2i.ZERO:
		_root_size = tree.root.size
	tree.root.size = at


func _hud() -> GameHud:
	var hud := add_node(GameHud.new()) as GameHud
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return hud


func _plate(hud: GameHud) -> Panel:
	return hud.find_child("Plate", true, false) as Panel


## The plate's words and numbers shown: [name, from x, to x, top y, bottom y] in
## the plate's space - their glyphs, not their boxes (a caption over its number
## shares its x).
func _texts(plate: Panel) -> Array[Array]:
	var out: Array[Array] = []
	for label: Label in plate.find_children("*", "Label", true, false):
		if not label.is_visible_in_tree() or label.text.is_empty():
			continue
		var font := label.get_theme_font(&"font")
		var font_size := label.get_theme_font_size(&"font_size")
		var at := plate.get_global_transform().affine_inverse() * label.get_global_position()
		var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		# Its glyphs' height: digits and capitals (the plate's words are in capitals),
		# a cap height of 0.72 of the size over the baseline, a slash's 0.1 under it.
		var baseline := at.y + font.get_ascent(font_size)
		out.append([label.name, at.x, at.x + width, baseline - 0.72 * font_size, baseline + 0.1 * font_size])
	return out


func _seams(plate: Panel) -> Array[float]:
	var out: Array[float] = []
	for child in plate.get_children():
		if child is ColorRect and (child as ColorRect).visible:
			out.append((child as ColorRect).position.x + (child as ColorRect).size.x * 0.5)
	return out


## Nothing on the plate runs into anything else, crosses a seam or leaves the plate.
func _check_clear(plate: Panel, what: String) -> void:
	var texts := _texts(plate)
	for i in texts.size():
		var a: Array = texts[i]
		check(float(a[1]) >= 4.0 and float(a[2]) <= plate.size.x - 4.0, "%s: «%s» on the plate (%.1f..%.1f of %.0f)" % [what, a[0], a[1], a[2], plate.size.x])
		for seam: float in _seams(plate):
			check(float(a[2]) + CLEAR <= seam or float(a[1]) - CLEAR >= seam, "%s: «%s» (%.1f..%.1f) clear of the seam at %.1f" % [what, a[0], a[1], a[2], seam])
		for j in range(i + 1, texts.size()):
			var b: Array = texts[j]
			var rows := float(a[3]) < float(b[4]) and float(b[3]) < float(a[4])
			var apart := float(a[2]) + CLEAR <= float(b[1]) or float(b[2]) + CLEAR <= float(a[1])
			check(not rows or apart, "%s: «%s» (%.1f..%.1f) and «%s» (%.1f..%.1f) apart" % [what, a[0], a[1], a[2], b[0], b[1], b[2]])


func test_the_armour_never_runs_into_the_health() -> bool:
	_window(Vector2i(1600, 900))
	var hud := _hud()
	await frames(2)
	hud.set_dash_charges(2, 3)
	var plate := _plate(hud)
	for health: Vector2 in HEALTHS:
		for armour: Vector2 in ARMOURS:
			hud.set_health(health.x, health.y)
			hud.set_armor(armour.x, armour.y)
			_check_clear(plate, "health %d/%d, armour %d/%d" % [health.x, health.y, armour.x, armour.y])
	# No armour bought: the health and the dashes as they are.
	hud.set_armor(0.0, 0.0)
	hud.set_health(120.0, 120.0)
	_check_clear(plate, "120/120, no armour")
	# Past three figures (no run reaches it): the health's numbers fit, nothing runs on.
	hud.set_health(1500.0, 1500.0)
	hud.set_armor(150.0, 150.0)
	_check_clear(plate, "1500/1500, armour 150")
	return true


func test_the_armour_a_bare_number() -> bool:
	var hud := _hud()
	await frames(2)
	hud.set_health(100.0, 120.0)
	for armour: Vector2 in ARMOURS:
		hud.set_armor(armour.x, armour.y)
		var number := hud.find_child("ArmorNumber", true, false) as Label
		check_eq(number.text, "%d" % armour.x, "the plate's armour «%d», no sign" % armour.x)
		check(not number.text.contains("+"), "no «+» before it: «%s»" % number.text)
		check_eq(hud.get_armor_text(), number.text, "get_armor_text() what the plate shows")
	return true


func test_the_cells_keep_their_places() -> bool:
	var hud := _hud()
	await frames(2)
	hud.set_dash_charges(1, 3)
	var plate := _plate(hud)
	var armour := hud.find_child("ArmorNumber", true, false) as Label
	var dash := hud.find_child("DashNumber", true, false) as Label
	hud.set_armor(20.0, 20.0)
	var places := {}
	for health: Vector2 in HEALTHS:
		hud.set_health(health.x, health.y)
		places[Vector2(armour.position.x, dash.position.x)] = true
	check_eq(places.size(), 1, "the armour and the dashes stand still while the health runs 1..999: %s" % [places.keys()])
	hud.set_armor(0.0, 0.0)
	check_near(dash.position.x, (places.keys()[0] as Vector2).y, "and the dashes stay put with no armour bought")
	check(plate.size == HudDial.PLATE_SIZE, "the plate the mock-up's size")
	return true


func test_the_plate_on_every_window() -> bool:
	var hud := _hud()
	await frames(2)
	hud.set_dash_charges(3, 3)
	hud.set_health(120.0, 120.0)
	hud.set_armor(20.0, 20.0)
	var plate := _plate(hud)
	for at: Vector2i in WINDOWS:
		_window(at)
		await frames(2)
		var screen := hud.get_viewport().get_visible_rect()
		check(screen.grow(0.5).encloses(plate.get_global_rect()), "%dx%d: the plate on the screen (%s in %s)" % [at.x, at.y, plate.get_global_rect(), screen])
		check_near(screen.size.y, 900.0, "%dx%d: the HUD laid in the 1600 x 900 screen's px (canvas_items)" % [at.x, at.y], 0.5)
		_check_clear(plate, "%dx%d, 120/120, armour 20" % [at.x, at.y])
	return true
