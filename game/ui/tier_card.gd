## Rules §8яю.2: the tier's card - «Ярус 2», «Цеха», «Тревога ●○», the levels of its alarm as marks (level_pips.gd) - in
## the tier's first room for SHOW_SEC. Not before the first win over the first tier's boss, not on the roof: it is no
## tier. At the top right: in the same seconds the house's plate and the decree's are at the top's middle, the
## first runs' hints at the left. So it is narrow. Hears the live run itself (bind). No class_name: preload("res://ui/tier_card.gd").
extends PanelContainer

const RUN_LIVE := preload("res://run/run_live.gd")
const ALARM := preload("res://run/alarm.gd")
const PIPS := preload("res://ui/level_pips.gd")
const TIER_KEY := &"ALARM_CARD_TIER"
const ALARM_KEY := &"ALARM_CARD"
const SHOW_SEC := 6.0
const FADE_SEC := 0.4
const RIGHT := 24.0
const TOP := 58.0
const PIP_RADIUS := 11.0

var _live: RUN_LIVE
var _tier: Label
## «Цеха»; hidden on a tier with no name.
var _name: Label
var _pips: PIPS
var _left: float = 0.0


func _init() -> void:
	name = "TierCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := StyleBoxFlat.new()
	band.bg_color = UiStyle.COLOR_DIM
	band.border_color = GameHud.HOUSE_COLOR
	band.border_width_right = 4
	band.content_margin_left = 24.0
	band.content_margin_right = 20.0
	band.content_margin_top = 8.0
	band.content_margin_bottom = 10.0
	add_theme_stylebox_override(&"panel", band)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_theme_constant_override(&"separation", 0)
	_tier = UiStyle.label("", UiStyle.FONT_TITLE)
	_tier.name = "Tier"
	_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_tier)
	_name = UiStyle.label("", UiStyle.FONT_HEADING)
	_name.name = "Name"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_name)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 14)
	column.add_child(row)
	var word := UiStyle.label(Strings.of(ALARM_KEY), UiStyle.FONT_HEADING, GameHud.HOUSE_COLOR)
	word.name = "Alarm"
	row.add_child(word)
	_pips = PIPS.new()
	_pips.name = "Pips"
	_pips.radius = PIP_RADIUS
	_pips.ink = GameHud.HOUSE_COLOR
	row.add_child(_pips)
	visible = false


func _ready() -> void:
	add_to_group(Groups.KEEP_CLEAR)


func bind(live: RUN_LIVE) -> void:
	_live = live
	live.room_started.connect(_on_room_started)


func _on_room_started(info: RoomInfo) -> void:
	_left = 0.0
	visible = false
	if info.room != 1 or info.type == &"" or info.place != &"" or Tiers.is_roof(info.level) or not ALARM.known():
		return
	_show_tier(info.level, _live.tier_alarm(Tiers.def(info.level).alarm_tier))


func _show_tier(tier: int, alarm: TierAlarm) -> void:
	if alarm.cap <= 0:
		return
	_tier.text = Strings.of(TIER_KEY) % tier
	_name.text = Tiers.name_of(tier)
	_name.visible = _name.text != ""
	_pips.held = alarm.level
	_pips.level = alarm.level
	_pips.cap = alarm.cap
	_pips.top = alarm.cap
	_left = SHOW_SEC
	modulate.a = 1.0
	visible = true
	# A label never shrinks below its old text: sized and placed again.
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	offset_left -= RIGHT
	offset_right -= RIGHT
	offset_top += TOP
	offset_bottom += TOP


## The words shown, a line each, the marks as signs («Ярус 2», «Цеха», «Тревога ●○»); "" hidden.
func text() -> String:
	if not visible:
		return ""
	var lines := PackedStringArray([_tier.text])
	if _name.visible:
		lines.append(_name.text)
	lines.append("%s %s" % [Strings.of(ALARM_KEY), PIPS.glyphs(_pips.marks())])
	return "\n".join(lines)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
	visible = _left > 0.0
