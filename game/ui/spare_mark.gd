## Rules §8яс.11 (task 44.5, step 2; the lead): «Конденсатор»'s mark on the drum widget -
## a small «×2» in its top right corner while the spare charge is ready (ShooterEffects:
## one charge and the spare; «×3» with two); none without a spare. Neutral: the
## widget's own words' colour, no signal colour.
extends Label

const NAME := "SpareMark"
const TEXT := "×%d"
## No shooter's effects in the scene (the shelter, a menu): look again this late.
const LOOK_SEC := 0.5

var _shooter: ShooterEffects
var _look_left := 0.0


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
		_shooter = get_tree().get_first_node_in_group(ShooterEffects.GROUP) as ShooterEffects if is_inside_tree() else null
	var spare := _shooter.spare() if is_instance_valid(_shooter) else 0
	visible = spare > 0
	if visible:
		text = TEXT % (spare + 1)
