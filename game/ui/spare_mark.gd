## «Конденсатор»'s mark on the drum widget (§8яс.11): a small «×2» («×3» with two) in its top right
## corner while the spare charge is ready; none without one. The widget's own text colour, no signal colour.
extends Label

const NAME := "SpareMark"
const TEXT := "×%d"
## No shooter's effects in the scene (the shelter, a menu): look again this late.
const LOOK_SEC := 0.5

var _shooter: ShooterEffects
var _look_left := 0.0
## The shooter's effects' group, kept for the tick's look (engineering §11.2); made at the first look in the tree.
var _shooters: GroupList


func _init() -> void:
	name = NAME
	text = ""
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override(&"font_size", UiStyle.FONT_SMALL)
	add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT)
	add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	add_theme_constant_override(&"outline_size", 4)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _process(delta: float) -> void:
	_look_left -= delta
	refresh()


## Shows the spare charges the shooter's effects hold now (none: hidden).
func refresh() -> void:
	if not is_instance_valid(_shooter) and _look_left <= 0.0:
		_look_left = LOOK_SEC
		_shooter = _first_shooter() if is_inside_tree() else null
	var spare := _shooter.spare() if is_instance_valid(_shooter) else 0
	visible = spare > 0
	if visible:
		text = TEXT % (spare + 1)


func _first_shooter() -> ShooterEffects:
	if _shooters == null:
		_shooters = GroupList.new(get_tree(), ShooterEffects.GROUP)
	return _shooters.first() as ShooterEffects
