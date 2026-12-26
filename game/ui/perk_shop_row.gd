## A row of the shelter screen (§8л.5, §8м.1): its name, its next step's effect, its steps, its price,
## its state - a line over the screen's button the size of the row (a container lays both on one rect, so the row is
## as tall as its tallest cell: an effect may take two lines).
extends RefCounted

const KIT := preload("res://ui/perk_shop_kit.gd")
const MARKS := preload("res://ui/perk_shop_marks.gd")
const PRICE_TEXT := &"SHOP_PRICE_TEXT"
## The space above and below a row's words, inside its height (§8л.15: none - the label's own leading).
const ROW_INSET := 0
## The columns of a row: its name, its next step's effect, its steps, its price,
## its state. §8м.1: the effect a line wide for «Шлейф»'s and «Пневмоудар»'s,
## «Допуск»'s next step's, the state for «откроется после победы над Трёхликой» with its lock.
const COLUMNS: Array[float] = [234.0, 608.0, 96.0, 104.0, 408.0]
const COLUMN_GAP := 12
## A row's mark, before its state in the state's column.
const MARK_WIDTH := 250.0
const STATUS_GAP := 8
const LOCK_WIDTH := 14.0
## The price in one line: a longer word of a language in smaller letters.
const PRICE_FONT_MIN := 12


## The row `id` of the owner's `info` (MetaPerks.rows) laid over `button`, the screen's own; `said` its state's
## words as the screen writes them.
static func build(id: StringName, info: Dictionary, button: Button, said: String) -> MarginContainer:
	var box := UiStyle.margin(0)
	box.name = "RowBox_%s" % id
	box.add_child(button)
	var inset := UiStyle.margin(ROW_INSET)
	inset.add_theme_constant_override(&"margin_left", KIT.ROW_MARGIN)
	inset.add_theme_constant_override(&"margin_right", KIT.ROW_MARGIN)
	box.add_child(inset)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", COLUMN_GAP)
	inset.add_child(line)
	_add_cells(line, info)
	_add_status(line, info, said)
	return box


## Its name, its effect, its steps and its price.
static func _add_cells(line: HBoxContainer, info: Dictionary) -> void:
	var state: StringName = info.get("state", &"")
	var locked := state == KIT.STATE_LOCKED
	var dim := KIT.COLOR_LOCKED
	var title := KIT.cell(str(info.get("title", "")), UiStyle.FONT_SMALL, dim if locked else UiStyle.COLOR_TEXT, COLUMNS[0])
	title.name = "Title"
	line.add_child(title)
	var effect := KIT.cell(CardChoiceScreen.typeset(str(info.get("line", ""))), UiStyle.FONT_SMALL, dim if locked else UiStyle.COLOR_TEXT_DIM, COLUMNS[1])
	effect.name = "Effect"
	line.add_child(effect)
	var bought: int = info.get("bought", 0)
	var steps: int = info.get("steps", 0)
	var pips := MARKS.Pips.new()
	pips.name = "Pips"
	pips.bought = bought
	pips.steps = steps
	pips.locked = locked
	pips.custom_minimum_size = Vector2(COLUMNS[2], 0.0)
	pips.size_flags_vertical = Control.SIZE_FILL
	line.add_child(pips)
	var cost: int = info.get("price", 0)
	var price_text := ""
	if state != KIT.STATE_DONE and state != KIT.STATE_SOON and cost > 0:
		price_text = Strings.of(PRICE_TEXT) % cost
	var price := KIT.cell(price_text, UiStyle.FONT_SMALL, dim if locked or state == KIT.STATE_SHORT else UiStyle.COLOR_TEXT, COLUMNS[3])
	price.name = "Price"
	price.autowrap_mode = TextServer.AUTOWRAP_OFF
	UiStyle.fit_line(price, COLUMNS[3], UiStyle.FONT_SMALL, PRICE_FONT_MIN)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(price)


## Its state's words `words` on the right, a padlock before them on a locked one, its mark on one open.
static func _add_status(line: HBoxContainer, info: Dictionary, words: String) -> void:
	var state: StringName = info.get("state", &"")
	var locked := state == KIT.STATE_LOCKED
	var status := HBoxContainer.new()
	status.name = "Status"
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.alignment = BoxContainer.ALIGNMENT_END
	status.add_theme_constant_override(&"separation", STATUS_GAP)
	status.custom_minimum_size.x = COLUMNS[4]
	line.add_child(status)
	var room := COLUMNS[4]
	if locked:
		var lock := MARKS.Lock.new()
		lock.name = "Lock"
		lock.custom_minimum_size = Vector2(LOCK_WIDTH, 18.0)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status.add_child(lock)
		room -= LOCK_WIDTH + STATUS_GAP
	var mark: String = info.get("mark", "")
	if not locked and mark != "":
		var marked := KIT.cell(mark, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM, MARK_WIDTH)
		marked.name = "Mark"
		marked.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status.add_child(marked)
		room -= MARK_WIDTH + STATUS_GAP
	var said := KIT.cell(words, UiStyle.FONT_SMALL, _state_color(state), room)
	said.name = "State"
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_child(said)


static func _state_color(state: StringName) -> Color:
	match state:
		KIT.STATE_BUY:
			return KIT.COLOR_OURS
		KIT.STATE_LOCKED:
			return KIT.COLOR_LOCKED
	return UiStyle.COLOR_TEXT_DIM
