## Rules §8як.8 (task 27, the author's pick hud_B4): the plate of numbers over the
## HUD dial's foot, the mock-up's - «76 /100» | «БРОНЯ 20» | «РЫВОК 2 /3» | the
## psychosis' and the ampoules' (PsychosisArc's, laid over it), its back and its
## two rivets. The author on the panel in the game (7 December): «цифры слишком
## большие» - one size for every value, the captions over them smaller, the maxima
## («/100», «/3») smaller still beside their values.
##
## Task 60.5 (the author on build task-59, 15 December 2026: «броня в менюшке слева
## наползает на здоровье и выглядит некрасиво плюс знак + перед числом убрать, он
## бессмысленный»): the armour a bare number in a cell of its own, a seam between it
## and the health (with armour bought); the cells stand where a three-figure health
## and its maximum («120 /120») leave room (SEAM_0_X, SEAM_X - they do not move as
## the numbers change), CELL_GAP between each word and seam, and lay() pushes a
## cell right of its place only when what stands before it would reach it; past
## three figures the health's numbers shrink to HEALTH_ROOM.
## No class_name: preload("res://ui/hud_plate.gd").
extends Panel

## The plate's sizes (the mock-up's values_row): the health 22, its maximum 12; the
## armour 12; the dashes 15, their maximum 11; the captions 7.
const HEALTH_FONT := 22
const MAX_FONT := 12
const ARMOR_FONT := 12
const VALUE_FONT := 15
const DASH_MAX_FONT := 11
const CAPTION_FONT := 7
const SMALLEST_FONT := 9
## The seams' x from the values' left: one after the health (new, «999 /999» is 68
## wide in the plate's font), one after the armour (the mock-up's 100), the last
## the mock-up's 156 (the psychosis at 168 is PsychosisArc's); each cell CELL_GAP
## after its seam: the five gaps between 68 and 156 alike.
const SEAM_0_X := 74.0
const SEAM_X := 114.0
const SEAM_2_X := 156.0
## The room of the health's numbers and the clear space before each cell.
const HEALTH_ROOM := 68.0
const CELL_GAP := 6.0
## The gap between a value and its maximum.
const HEALTH_MAX_GAP := 3.0
const DASH_MAX_GAP := 2.0

var health_label: Label
var health_max_label: Label
var armor_cell: Control
var armor_caption: Label
var armor_label: Label
var dash_caption: Label
var dash_label: Label
var dash_max_label: Label
var seam_0: Control
var seam: Control
var seam_2: Control
## The values' left and their baseline in the plate's space.
var _left: float = 0.0
var _base: float = 0.0


func _init() -> void:
	name = "Plate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = HudDial.PLATE_AT
	size = HudDial.PLATE_SIZE
	var box := StyleBoxFlat.new()
	box.bg_color = HudDial.COLOR_DISC
	box.border_color = HudDial.COLOR_EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(HudDial.PLATE_RADIUS)
	add_theme_stylebox_override(&"panel", box)
	_left = HudDial.VALUES_LEFT - HudDial.PLATE_AT.x
	_base = HudDial.VALUES_BASELINE - HudDial.PLATE_AT.y
	var health_cell := _cell("HealthCell", self)
	health_label = _text("Number", HEALTH_FONT, HudDial.COLOR_HEALTH, true, _left, health_cell)
	health_max_label = _text("Max", MAX_FONT, HudDial.COLOR_WORD, false, _left, health_cell)
	armor_cell = _cell("ArmorCell", self)
	armor_caption = _text("Caption", CAPTION_FONT, HudDial.COLOR_WORD, false, _left + SEAM_0_X + CELL_GAP, armor_cell, -13.0)
	armor_label = _text("ArmorNumber", ARMOR_FONT, HudDial.COLOR_ARMOR, true, _left + SEAM_0_X + CELL_GAP, armor_cell)
	armor_cell.visible = false
	seam_0 = _seam(_left + SEAM_0_X)
	seam = _seam(_left + SEAM_X)
	seam_2 = _seam(_left + SEAM_2_X)
	dash_caption = _text("DashCaption", CAPTION_FONT, HudDial.COLOR_WORD, false, _left + SEAM_X + CELL_GAP, self, -13.0)
	dash_label = _text("DashNumber", VALUE_FONT, HudDial.COLOR_DASH, true, _left + SEAM_X + CELL_GAP, self)
	dash_max_label = _text("DashMax", DASH_MAX_FONT, HudDial.COLOR_WORD, false, _left + SEAM_X + CELL_GAP, self)
	armor_caption.text = tr(&"HUD_ARMOR").to_upper()
	dash_caption.text = tr(&"HUD_DASH").to_upper()
	lay()


## «76 /100»: the health shown and its maximum.
func show_health(shown: int, shown_max: int) -> void:
	health_label.text = "%d" % shown
	health_max_label.text = "/%d" % shown_max
	lay()


## The armour's number with no sign («20»); "" - none bought, no cell.
func show_armor(number: String) -> void:
	armor_cell.visible = number != ""
	armor_label.text = number
	lay()


## «2 /3»: the dashes ready and their places.
func show_dashes(current: int, maximum: int) -> void:
	dash_label.text = "%d" % current
	dash_max_label.text = "/%d" % maximum
	lay()


## The cells left to right: each seam at its place, or CELL_GAP clear of what
## stands before it if that reaches further, each cell CELL_GAP after its seam;
## the health's numbers fitted to HEALTH_ROOM.
func lay() -> void:
	var fit := 1.0
	for i in 2:
		_font_of(health_label, maxi(SMALLEST_FONT, floori(HEALTH_FONT * fit)))
		_font_of(health_max_label, maxi(SMALLEST_FONT, floori(MAX_FONT * fit)))
		HudDial.on_baseline(health_label, Vector2(_left, _base))
		HudDial.after(health_max_label, health_label, HEALTH_MAX_GAP)
		fit = minf(1.0, HEALTH_ROOM / maxf(right_of(health_max_label) - _left, 1.0))
	var right := right_of(health_max_label)
	var seam_0_x := maxf(_left + SEAM_0_X, right + CELL_GAP)
	seam_0.position.x = seam_0_x - seam_0.size.x * 0.5
	seam_0.visible = armor_cell.visible
	HudDial.on_baseline(armor_caption, Vector2(seam_0_x + CELL_GAP, _base - 13.0))
	HudDial.on_baseline(armor_label, Vector2(seam_0_x + CELL_GAP, _base))
	if armor_cell.visible:
		right = maxf(right_of(armor_caption), right_of(armor_label))
	var seam_x := maxf(_left + SEAM_X, right + CELL_GAP)
	seam.position.x = seam_x - seam.size.x * 0.5
	HudDial.on_baseline(dash_caption, Vector2(seam_x + CELL_GAP, _base - 13.0))
	HudDial.on_baseline(dash_label, Vector2(seam_x + CELL_GAP, _base))
	HudDial.after(dash_max_label, dash_label, DASH_MAX_GAP)


## Where `label`'s text ends (its glyphs, not its box), in the plate's space.
static func right_of(label: Label) -> float:
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	return label.position.x + font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _font_of(label: Label, font_size: int) -> void:
	label.add_theme_font_size_override(&"font_size", font_size)


func _cell(cell_name: String, parent: Node) -> Control:
	var cell := Control.new()
	cell.name = cell_name
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cell)
	return cell


## A word or a number of the plate, its baseline `up` over the values' line at `x`.
func _text(node_name: String, font_size: int, color: Color, bold: bool, x: float, parent: Node, up: float = 0.0) -> Label:
	var label := UiStyle.label("", font_size, color)
	label.name = node_name
	label.add_theme_constant_override(&"outline_size", 0)
	label.add_theme_font_override(&"font", HudDial.plate_font(bold, font_size <= CAPTION_FONT))
	parent.add_child(label)
	HudDial.on_baseline(label, Vector2(x, _base + up))
	return label


## A seam between two cells: the mock-up's steel line from 18 over the baseline to 4 under.
func _seam(x: float) -> Control:
	var line := ColorRect.new()
	line.name = "Seam"
	line.color = HudDial.COLOR_EDGE
	line.position = Vector2(x - 0.75, _base - 18.0)
	line.size = Vector2(1.5, 22.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	return line


## The rivets (the mock-up's).
func _draw() -> void:
	for rivet: Vector2 in HudDial.RIVETS:
		draw_circle(rivet, HudDial.RIVET_RADIUS, HudDial.COLOR_RIVET)
