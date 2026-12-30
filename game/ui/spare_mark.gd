## «Конденсатор»'s mark on the drum widget (§8яс.11): a small «×2» («×3» with two) in its top right
## corner while the spare charge is ready; none without one. The widget's own text colour, no signal colour.
extends Label

const NAME := "SpareMark"
const TEXT := "×%d"

## The drum the widget shows.
var controller: DrumLive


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


func _process(_delta: float) -> void:
	refresh()


## Shows the spare charges of the drum's stock now (none: hidden).
func refresh() -> void:
	var spare := 0
	if is_instance_valid(controller):
		spare = controller.stock().ready - (1 if controller.is_ready() else 0)
	visible = spare > 0
	if visible:
		text = TEXT % (spare + 1)
