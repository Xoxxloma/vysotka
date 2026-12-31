## The notebook's archive tab (§8ч.3): the count and the list of notes or cards in columns on the
## left (a dot on each unread), the title and text of the one in focus on the right, over a card's picture.
extends HBoxContainer

## Item `id` shown for the first time: marked read in its page, its dot off.
signal item_read(id: String)

const KIT := preload("res://ui/perk_shop_kit.gd")
const MARKS := preload("res://ui/perk_shop_marks.gd")
## An item's button: Note_<id>, Card_<id>.
const ITEM_PREFIX: Dictionary[StringName, String] = {KIT.TAB_NOTES: "Note", KIT.TAB_CARDS: "Card"}
const COUNT_TEXT: Dictionary[StringName, StringName] = {
	KIT.TAB_NOTES: &"ARCHIVE_NOTES_COUNT", KIT.TAB_CARDS: &"ARCHIVE_CARDS_COUNT",
}
const NO_NOTES := &"ARCHIVE_NO_NOTES"
## The list: one column up to this many, two halves past it, three thirds once a half would be longer than HALF_ROWS;
## an item this wide, one of three columns narrower; the text right of them.
const COLUMN_ROWS := 12
const HALF_ROWS := 16
const ITEM_WIDTH := 300.0
const THIRD_WIDTH := 250.0
const COLUMN_GAP := 16
const GAP := 40
## The card's picture - this big (3:4, the concepts' own), on this dark plate; a card not met yet its picture
## darkened to this (a silhouette, no detail).
const PICTURE_SIZE := Vector2(240.0, 320.0)
const PICTURE_PLATE := Color(0.11, 0.12, 0.15, 1.0)
const SILHOUETTE := Color(0.0, 0.0, 0.0)

## The tab shown (TAB_NOTES / TAB_CARDS) and its page's items (the owner's dictionaries: "read" set here).
var _kind: StringName = &""
var _items: Array = []
var _buttons: Array[Control] = []
var _shown: String = ""
## The node a card's render is made under (EnemyPortraits.request), the screen's.
var _render_under: Node
var _count: Label
var _columns: HBoxContainer
var _title: Label
var _text: Label
var _picture: Panel
var _plate: StyleBoxFlat
var _portrait: TextureRect


func _init(render_under: Node) -> void:
	_render_under = render_under
	name = "Archive"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	visible = false
	var list_side := VBoxContainer.new()
	list_side.name = "ListSide"
	list_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_side.add_theme_constant_override(&"separation", 8)
	add_child(list_side)
	_count = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_count.name = "Count"
	list_side.add_child(_count)
	_columns = HBoxContainer.new()
	_columns.name = "Items"
	_columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_columns.add_theme_constant_override(&"separation", COLUMN_GAP)
	list_side.add_child(_columns)
	var text_side := VBoxContainer.new()
	text_side.name = "TextSide"
	text_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_side.add_theme_constant_override(&"separation", 12)
	add_child(text_side)
	_build_picture(text_side)
	_title = UiStyle.label("", UiStyle.FONT_HEADING, KIT.COLOR_OURS)
	_title.name = "ItemTitle"
	text_side.add_child(_title)
	_text = KIT.wrapped("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT, 0.0)
	_text.name = "ItemText"
	text_side.add_child(_text)
	_give_room(2, ITEM_WIDTH)


## The room of `columns` columns of items `item_width` wide, the text's the rest of the panel. Never less than two
## columns': a short list leaves the text where it is.
func _give_room(columns: int, item_width: float) -> void:
	var list_width := item_width * columns + COLUMN_GAP * (columns - 1)
	_columns.custom_minimum_size.x = list_width
	_text.custom_minimum_size.x = KIT.WIDTH - KIT.PADDING * 2.0 - list_width - GAP


## The text's room as high as the tab's longest text needs, whichever item is shown: an item picked by the mouse over it
## must not move the list under that mouse (it would pick the neighbour, and the neighbour the first again).
func _keep_height() -> void:
	var font := _text.get_theme_font(&"font")
	var font_size := _text.get_theme_font_size(&"font_size")
	var spacing := float(_text.get_theme_constant(&"line_spacing"))
	var line := font.get_height(font_size)
	var most := 0.0
	for item: Dictionary in _items:
		var words := font.get_multiline_string_size(str(item.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, _text.custom_minimum_size.x, font_size)
		most = maxf(most, words.y + spacing * roundf(words.y / line))
	_text.custom_minimum_size.y = ceilf(most)


## A card's picture over its title, on a dark plate.
func _build_picture(text_side: VBoxContainer) -> void:
	_picture = Panel.new()
	_picture.name = "ItemPicture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.custom_minimum_size = PICTURE_SIZE
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_plate = StyleBoxFlat.new()
	_plate.bg_color = PICTURE_PLATE
	_plate.border_color = KIT.PICTURE_EDGE
	_plate.set_border_width_all(2)
	_plate.set_corner_radius_all(8)
	_picture.add_theme_stylebox_override(&"panel", _plate)
	_picture.visible = false
	text_side.add_child(_picture)
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.add_child(_portrait)


## Tab `kind`'s `items` (the page's notes or cards, `total` of them in the game) in columns, a dot on each unread,
## the count over them; nothing shown on the right till one is in focus.
func fill(kind: StringName, items: Array, total: int) -> void:
	clear()
	_kind = kind
	_items = items
	_title.text = ""
	_text.text = ""
	_picture.visible = false
	# The cards not met yet are listed too - the count the met ones'.
	var met := items.filter(func(item: Dictionary) -> bool: return item.get("met", true)).size()
	_count.text = Strings.fill(COUNT_TEXT[kind], {"met": met, "all": total})
	var columns := 3 if items.size() > HALF_ROWS * 2 else 2
	var item_width := ITEM_WIDTH if columns == 2 else THIRD_WIDTH
	_give_room(columns, item_width)
	_keep_height()
	if items.is_empty():
		_columns.add_child(KIT.wrapped(Strings.of(NO_NOTES), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, ITEM_WIDTH * 2.0))
		return
	var per_column := items.size() if items.size() <= COLUMN_ROWS else ceili(items.size() / float(columns))
	var column: VBoxContainer = null
	for index: int in items.size():
		if index % per_column == 0:
			column = VBoxContainer.new()
			@warning_ignore("integer_division")
			column.name = "Column%d" % (index / per_column)
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_theme_constant_override(&"separation", KIT.ROW_GAP)
			_columns.add_child(column)
		var item: Dictionary = items[index]
		var read: bool = item.get("read", false)
		column.add_child(_item_button(str(item.get("id", "")), str(item.get("title", "")), not read, item_width))


func _item_button(id: String, title: String, unread: bool, width: float) -> Button:
	var item := KIT.flat_button("%s_%s" % [ITEM_PREFIX[_kind], id], title, UiStyle.FONT_BODY)
	item.custom_minimum_size = Vector2(width, KIT.ROW_HEIGHT)
	item.clip_text = true
	var dot := MARKS.Dot.new()
	dot.name = "Dot"
	dot.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	dot.offset_left = -KIT.ROW_MARGIN - KIT.DOT_RADIUS * 2.0
	dot.offset_right = -KIT.ROW_MARGIN
	dot.offset_top = -KIT.DOT_RADIUS
	dot.offset_bottom = KIT.DOT_RADIUS
	dot.visible = unread
	item.add_child(dot)
	item.focus_entered.connect(_show_item.bind(id))
	_buttons.append(item)
	return item


## The list emptied, nothing shown.
func clear() -> void:
	KIT.clear_box(_columns)
	_buttons.clear()
	_shown = ""


## The items' buttons, in order.
func buttons() -> Array[Control]:
	return _buttons


## The focus on the first unread, else on the first.
func focus_first() -> void:
	for control in _buttons:
		if (control.get_node(^"Dot") as Control).visible:
			control.grab_focus()
			return
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## Item `id`'s button of tab `kind` (Note_<id> / Card_<id>), null if none.
func button(kind: StringName, id: String) -> Button:
	if not ITEM_PREFIX.has(kind):
		return null
	return _columns.find_child("%s_%s" % [ITEM_PREFIX[kind], id], true, false) as Button


## The title and the text shown on the right; "" for none.
func text() -> String:
	if not is_visible_in_tree() or _shown.is_empty():
		return ""
	return "%s\n%s" % [_title.text, _text.text]


## The rim of the shown card's plate.
func picture_rim() -> Color:
	return _plate.border_color


func is_shown_silhouette() -> bool:
	return _picture.visible and _portrait.modulate != Color.WHITE


## Item `id` on the right; read now if it was not (its dot off, item_read).
func _show_item(id: String) -> void:
	for item: Dictionary in _items:
		if str(item.get("id", "")) != id:
			continue
		_shown = id
		_title.text = str(item.get("title", ""))
		_text.text = str(item.get("text", ""))
		var met: bool = item.get("met", true)
		var read: bool = item.get("read", false)
		_show_picture(id, met)
		if not read:
			item["read"] = true
			var marked := button(_kind, id)
			if marked != null:
				(marked.get_node(^"Dot") as Control).visible = false
			item_read.emit(id)
		return


## A card's picture (EnemyPortraits: its concept once met, else rendered the first time), a silhouette for one not
## met; no picture on the notes' tab.
func _show_picture(id: String, met: bool) -> void:
	_picture.visible = _kind == KIT.TAB_CARDS
	_portrait.texture = null
	_portrait.modulate = Color.WHITE if met else SILHOUETTE
	# The elite's plate rimmed red, once met (more red: gold is the allies', art bible §2).
	_plate.border_color = Palette.DANGER if met and EnemyPortraits.red_rim(StringName(id)) else KIT.PICTURE_EDGE
	if _kind != KIT.TAB_CARDS:
		return
	var shown := func(picture: Texture2D) -> void:
		if _shown == id and is_instance_valid(_portrait):
			_portrait.texture = picture
	EnemyPortraits.request(StringName(id), _render_under, shown, met)
