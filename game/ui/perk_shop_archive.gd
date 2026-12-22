## The notebook's archive tab (PerkShopScreen, §8ч.3): the count and the list of notes or cards in two columns on the
## left (a dot on each unread), the title and text of the one in focus on the right, over a card's picture.
extends HBoxContainer

## Item `id` shown for the first time: marked read in its page, its dot off.
signal item_read(id: String)

const MARKS := preload("res://ui/perk_shop_marks.gd")
## An item's button: Note_<id>, Card_<id>.
const ITEM_PREFIX: Dictionary[StringName, String] = {PerkShopScreen.TAB_NOTES: "Note", PerkShopScreen.TAB_CARDS: "Card"}
const COUNT_TEXT: Dictionary[StringName, StringName] = {
	PerkShopScreen.TAB_NOTES: &"ARCHIVE_NOTES_COUNT", PerkShopScreen.TAB_CARDS: &"ARCHIVE_CARDS_COUNT",
}
const NO_NOTES := &"ARCHIVE_NO_NOTES"
## The list: one column up to this many, two halves past it; an item
## this wide; the text right of the two columns.
const COLUMN_ROWS := 12
const ITEM_WIDTH := 300.0
const COLUMN_GAP := 16
const GAP := 40
const TEXT_WIDTH := PerkShopScreen.WIDTH - PerkShopScreen.PADDING * 2.0 - ITEM_WIDTH * 2.0 - COLUMN_GAP - GAP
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
## The node a card's render is made under (EnemyPortraits.request).
var _host: Node
var _count: Label
var _columns: HBoxContainer
var _title: Label
var _text: Label
var _picture: Panel
var _plate: StyleBoxFlat
var _portrait: TextureRect


func _init(host: Node) -> void:
	_host = host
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
	# Two columns' room always: the text stays where it is however many there are.
	_columns.custom_minimum_size.x = ITEM_WIDTH * 2.0 + COLUMN_GAP
	list_side.add_child(_columns)
	var text_side := VBoxContainer.new()
	text_side.name = "TextSide"
	text_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_side.add_theme_constant_override(&"separation", 12)
	add_child(text_side)
	_build_picture(text_side)
	_title = UiStyle.label("", UiStyle.FONT_HEADING, PerkShopScreen.COLOR_OURS)
	_title.name = "ItemTitle"
	text_side.add_child(_title)
	_text = PerkShopScreen.wrapped("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT, TEXT_WIDTH)
	_text.name = "ItemText"
	text_side.add_child(_text)


## A card's picture over its title, on a dark plate.
func _build_picture(text_side: VBoxContainer) -> void:
	_picture = Panel.new()
	_picture.name = "ItemPicture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.custom_minimum_size = PICTURE_SIZE
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_plate = StyleBoxFlat.new()
	_plate.bg_color = PICTURE_PLATE
	_plate.border_color = PerkShopScreen.PICTURE_EDGE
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
	_count.text = Strings.of(COUNT_TEXT[kind]) % [met, total]
	if items.is_empty():
		_columns.add_child(PerkShopScreen.wrapped(Strings.of(NO_NOTES), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, ITEM_WIDTH * 2.0))
		return
	var per_column := items.size() if items.size() <= COLUMN_ROWS else ceili(items.size() / 2.0)
	var column: VBoxContainer = null
	for index: int in items.size():
		if index % per_column == 0:
			column = VBoxContainer.new()
			@warning_ignore("integer_division")
			column.name = "Column%d" % (index / per_column)
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_theme_constant_override(&"separation", PerkShopScreen.ROW_GAP)
			_columns.add_child(column)
		var item: Dictionary = items[index]
		var read: bool = item.get("read", false)
		column.add_child(_item_button(str(item.get("id", "")), str(item.get("title", "")), not read))


func _item_button(id: String, title: String, unread: bool) -> Button:
	var item := PerkShopScreen.flat_button("%s_%s" % [ITEM_PREFIX[_kind], id], title, UiStyle.FONT_BODY)
	item.custom_minimum_size = Vector2(ITEM_WIDTH, PerkShopScreen.ROW_HEIGHT)
	item.clip_text = true
	var dot := MARKS.Dot.new()
	dot.name = "Dot"
	dot.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	dot.offset_left = -PerkShopScreen.ROW_MARGIN - PerkShopScreen.DOT_RADIUS * 2.0
	dot.offset_right = -PerkShopScreen.ROW_MARGIN
	dot.offset_top = -PerkShopScreen.DOT_RADIUS
	dot.offset_bottom = PerkShopScreen.DOT_RADIUS
	dot.visible = unread
	item.add_child(dot)
	item.focus_entered.connect(_show_item.bind(id))
	_buttons.append(item)
	return item


## The list emptied, nothing shown.
func clear() -> void:
	PerkShopScreen.clear_box(_columns)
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
	_picture.visible = _kind == PerkShopScreen.TAB_CARDS
	_portrait.texture = null
	_portrait.modulate = Color.WHITE if met else SILHOUETTE
	# The elite's plate rimmed red, once met (more red: gold is the allies', art bible §2).
	_plate.border_color = Palette.DANGER if met and EnemyPortraits.red_rim(StringName(id)) else PerkShopScreen.PICTURE_EDGE
	if _kind != PerkShopScreen.TAB_CARDS:
		return
	var shown := func(picture: Texture2D) -> void:
		if _shown == id and is_instance_valid(_portrait):
			_portrait.texture = picture
	EnemyPortraits.request(StringName(id), _host, shown, met)
