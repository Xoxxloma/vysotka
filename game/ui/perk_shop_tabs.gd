## The teacher's notebook tabs (PerkShopScreen, §8ч.3): «Задания · Записки · Картотека», a click one too; the one
## shown in our ochre, underlined, the others dim; a dot on one while something of it is unread.
extends HBoxContainer

const MARKS := preload("res://ui/perk_shop_marks.gd")
## A tab's own margins: its dot in the right one.
const TAB_MARGIN := 10.0
const TAB_MARGIN_RIGHT := 28.0


## `pick` is called with the tab's id (PerkShopScreen.TAB_*) on a click.
func _init(pick: Callable) -> void:
	name = "Tabs"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 6)
	visible = false
	for tab_id: StringName in PerkShopScreen.TABS:
		if tab_id != PerkShopScreen.TABS[0]:
			var between := UiStyle.label("·", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT_DIM)
			between.name = "Between_%s" % tab_id
			between.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			add_child(between)
		var button := Button.new()
		button.name = "Tab_%s" % tab_id
		button.text = Strings.of(PerkShopScreen.TAB_TITLES[tab_id])
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", UiStyle.FONT_HEADING)
		button.pressed.connect(pick.bind(tab_id))
		var dot := MARKS.Dot.new()
		dot.name = "Dot"
		dot.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		dot.offset_left = -TAB_MARGIN_RIGHT * 0.5 - PerkShopScreen.DOT_RADIUS
		dot.offset_right = -TAB_MARGIN_RIGHT * 0.5 + PerkShopScreen.DOT_RADIUS
		dot.offset_top = -PerkShopScreen.DOT_RADIUS
		dot.offset_bottom = PerkShopScreen.DOT_RADIUS
		dot.visible = false
		button.add_child(dot)
		add_child(button)


## The tabs drawn for `page` (PerkShopScreen.open's): `shown` ours, a dot on one with something unread (`dots`:
## the teacher's screen).
func refresh(page: Dictionary, shown: StringName, dots: bool) -> void:
	for tab_id: StringName in PerkShopScreen.TABS:
		var unread := false
		for item: Dictionary in page.get(String(tab_id), []) if tab_id != PerkShopScreen.TAB_TASKS else []:
			var read: bool = item.get("read", false)
			unread = unread or not read
		var button := get_node(NodePath("Tab_%s" % tab_id)) as Button
		(button.get_node(^"Dot") as Control).visible = dots and unread
		_style_tab(button, tab_id == shown, unread)


## True while tab `tab_id`'s strip shows a dot (something unread in it).
func has_new(tab_id: StringName) -> bool:
	var button := get_node_or_null(NodePath("Tab_%s" % tab_id)) as Button
	var dot := button.get_node_or_null(^"Dot") as Control if button != null else null
	return dot != null and dot.visible


## §8ч.3: a tab of the strip - the one shown in our ochre, underlined; the
## others dim; no box round either; room on the right for its dot when it has one.
static func _style_tab(button: Button, active: bool, dot: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	box.border_color = PerkShopScreen.COLOR_OURS
	box.border_width_bottom = 3 if active else 0
	box.content_margin_left = TAB_MARGIN
	box.content_margin_right = TAB_MARGIN_RIGHT if dot else TAB_MARGIN
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		button.add_theme_stylebox_override(state, box)
	var color := PerkShopScreen.COLOR_OURS if active else UiStyle.COLOR_TEXT_DIM
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(state, color)
