## The in-fight HUD (§8як.8, §8к.8): the bottom-left dial (HudDial) with the drum, health, armour, dashes
## and psychosis plus a plate of numbers, the room line, the controls hint and the shot caption. It shows
## what RunOverlay tells it; in the shelter only the room line (the drum back in the engineer's talks).
class_name GameHud
extends Control

const EDGE_MARGIN := 28
## Health at or below this share of the maximum is shown in the alarm colour.
const HEALTH_LOW_SHARE := 0.25
## §8як.8: the plate of numbers (its fonts and cells hud_plate.gd's), the column right of it.
const PLATE := preload("res://ui/hud_plate.gd")
## «ЖИЗНИ ×N» losing its life before his eyes.
const LIVES_MARK := preload("res://ui/lives_mark.gd")
const PANEL_MARGIN := 14.0
const SIDE_COLUMN := 150.0
const CASING_PIP_SIZE := Vector2(12.0, 26.0)
const COLOR_CASING := Color(0.8, 0.9, 1.0)
## «Заслон» (§8б.11): its mark by the health while it is armed.
const SCREEN_TEXT := &"HUD_SCREEN"
## §8яв.3а with §8яд.5б: the inspector's mark at the health bar - «БРАК +25 %»
## (its word there only), the frame's width.
const DEFECT_TEXT := "%s +%d %%"
const DEFECT_BORDER := 3
## Room left under the drum block for the two lines of the controls hint.
const HINT_LINE := 72
## The controls hint (§9): the fight on the first line, the drum on the second; drum keys only with a drum,
## Q and R only in the revolver mode. §8н.15б: each "{action}" the key it has now (Settings.hint), a
## gamepad's once the last device touched is one (device_of()).
const HINT_FIGHT := &"HINT_FIGHT"
## §8в.6, §9 (the drum's loop): no R; §8ящ: F fires, Q a random shot, E takes an upgrade or an augment.
const HINT_LOOP := &"HINT_LOOP"
## The loop's line under the wheel (`drum/wheel` 1): Q none, or «Q — перещёлкнуть» with `drum/wheel_q_click`.
const HINT_LOOP_WHEEL := &"HINT_LOOP_WHEEL"
const HINT_LOOP_WHEEL_Q := &"HINT_LOOP_WHEEL_Q"
const WHEEL := preload("res://drum/drum_wheel.gd")
const HINT_PAUSE := &"HINT_PAUSE"
const HINT_SEPARATOR := "  ·  "
## What device_of() says of an input event.
const DEVICE_NONE := -1
const DEVICE_KEYBOARD := 0
const DEVICE_GAMEPAD := 1
## A stick moved less than this is no touch of the gamepad (drift).
const STICK_TOUCH := 0.5
## The room line (§10.6): "Ярус 1 · комната 3/6 · волна 2/2"; a rest room says so instead of a wave.
const ROOM_TEXT := &"HUD_ROOM"
## §8с.8: a tier with a name - «Ярус 2 · Цеха · комната 3/9».
const ROOM_NAMED_TEXT := &"HUD_ROOM_NAMED"
## §8ф.9: «волна N», no total.
const WAVE_N_TEXT := &"HUD_WAVE_N"
## §8ф.9: a shield's bar - grey.
const COLOR_BOSS_SHIELD := Color(0.55, 0.57, 0.6)
## §8к.8: the shelter's name on the room line.
const SHELTER_TEXT := &"HUD_SHELTER"
const WAVE_TEXT := &"HUD_WAVE"
const REST_TEXT := &"HUD_REST"
## §8а.16: the type of the room in a tier, and of the next one.
const TYPE_TEXT := " · %s"
const NEXT_TEXT := &"HUD_NEXT"
## §8а.18: the modules carried, in the top right corner till they are put in.
const CARRIED_TITLE := &"HUD_CARRIED"

var drum_widget: DrumWidget
var psychosis_bar: PsychosisBar
var shot_caption: ShotCaption

var _health_bar: ProgressBar
## §8як.8: the dial, its dash arcs, the plate's cells.
var _dial: HudDial
var _dash_arcs: HudDial.DashArcs
var _plate: PLATE
var _health_text: String = ""
var _armor_number: String = ""
## The dial's charging dash: the player's share of it (RunOverlay.bind_player).
var dash_recharge := Callable()
## §8м.2: the armour's plates on the dial (its number on the plate); hidden with none bought.
var _armor_bar: ProgressBar
var _armor: float = 0.0
var _max_armor: float = 0.0
var _max_hp: float = 0.0
var _casing_row: HBoxContainer
var _casing: int = 0
var _screen_mark: Label
## The extra lives left («ЖИЗНИ ×2»); none - hidden.
var _lives_mark: Label
var _health_fill: StyleBoxFlat
var _dash_charges: int = 0
## The room line's next room (§8а.16) and the corner of the modules carried (§8а.18).
var _next_text: String = ""
var _carried_box: MarginContainer
var _carried_list: VBoxContainer
var _dash_maximum: int = 0
var _room_label: Label
## §8ц.8: the house's summary - its plate and its lines.
var _house_plate: PanelContainer
var _house_label: Label
var _controls_label: Label
var _controller: DrumController
var _gamepad: bool = false
var _room_text: String = ""
var _wave_text: String = ""
## §8к.8: the corners of the health and the dash, of the drum and the psychosis.
var _resources_corner: Control
var _drum_corner: Control
var _shelter: bool = false
var _shelter_drum: bool = false
## A talk's window open (set_talk_open).
var _talk_open: bool = false
## §8яв.1, §8яв.3а: the inspector's mark «БРАК» on the hero - a red frame round the health bar and its share
## by it while it lasts.
var _health_back: StyleBoxFlat
var _defect_chip: Label
var _defect_on: bool = false
## The controls hint as RunOverlay wants it (shown in the first rooms).
var _hint_wanted: bool = false
## §8у.13: a boss's bar under the room line (the Brigade's).
var _boss_box: VBoxContainer
var _boss_title: Label
var _boss_bar: ProgressBar
## §8у.13: the boss's plan under its bar («ПЛАН N %»).
var _plan_label: Label
var _plan_bar: ProgressBar
## §8яд: the shares its phases' marks stand at.
var _boss_marks: PackedFloat32Array = PackedFloat32Array()
## §8яд.7: a boss told its bar (a share of 0 or more); shown unless a talk is open.
var _boss_wanted: bool = false
## §8яд: the enemies' health bars' keeper.
var enemy_bars: EnemyBars


const BOSS_BAR_SIZE := Vector2(520.0, 18.0)
## §8яд, §8яд.5а: a boss's bar at the bottom in the middle, over the controls hint's lines; its name over it,
## its phases' thresholds marked on it.
const BOSS_BAR_BOTTOM := EDGE_MARGIN + HINT_LINE
## A phase's mark: this wide, standing this far over and under the bar; light,
## no signal colour.
const BOSS_MARK_WIDTH := 3.0
const BOSS_MARK_OUT := 4.0
const BOSS_MARK_COLOR := Color(0.92, 0.93, 0.95, 0.95)
const PLAN_TEXT := &"HUD_PLAN"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(Groups.GAME_HUD)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_resources()
	_build_drum()
	_build_room_line()
	_build_house_plate()
	_build_carried()
	_build_controls_hint()
	_build_glitch_layers()
	_build_enemy_bars()
	Events.drum_changed.connect(_refresh_controls)
	# §8м.2: Health tells the armour (the room's start, a hit, the maximum).
	Events.armor_changed.connect(set_armor)
	# §8н.4: a key bound anew is named at once.
	Settings.controls_changed.connect(_refresh_controls)
	# §8яд, §8у.13: the boss tells its bar and the Brigade its plan; §8яв.3а: the inspector its mark.
	Events.boss_bar_changed.connect(set_boss_bar)
	Events.boss_plan_changed.connect(set_boss_plan)
	Events.inspector_mark_changed.connect(_on_mark_changed)
	var mark := Inspector.Mark.current
	if mark != null and is_instance_valid(mark) and mark.left > 0.0:
		_show_defect(true)


func _process(_delta: float) -> void:
	if _dash_arcs != null:
		var share := float(dash_recharge.call()) if dash_recharge.is_valid() else 0.0
		_dash_arcs.show_charges(_dash_charges, _dash_maximum, share)


## §8яв.3а: the mark «БРАК» seen at the health bar while the hero wears it.
func _on_mark_changed(marked: bool) -> void:
	if marked != _defect_on:
		_show_defect(marked)


func _show_defect(on: bool) -> void:
	_defect_on = on
	if _defect_chip != null:
		_defect_chip.text = DEFECT_TEXT % [Strings.of(Inspector.STAMP_KEY), roundi(Inspector.boost_share() * 100.0)]
		_defect_chip.visible = on
	if _health_back != null:
		_health_back.border_color = Palette.DANGER if on else Color(0.0, 0.0, 0.0, 0.0)
		_health_back.set_border_width_all(DEFECT_BORDER if on else 2)
		_health_bar.queue_redraw()


## True while the mark's frame and share show at the health bar.
func is_defect_shown() -> bool:
	return _defect_on


func defect_text() -> String:
	return _defect_chip.text if _defect_chip != null and _defect_chip.visible else ""


func set_health(hp: float, max_hp: float) -> void:
	var shown := ceili(hp - 0.001)
	var shown_max := ceili(max_hp - 0.001)
	_health_bar.max_value = maxf(max_hp, 1.0)
	_health_bar.value = clampf(hp, 0.0, _health_bar.max_value)
	_health_text = "%d / %d" % [shown, shown_max]
	# §8як.8: the plate's number big, its maximum small after it.
	_plate.show_health(shown, shown_max)
	(_armor_bar as HudDial.ArmorArc).health_max = max_hp
	_armor_bar.queue_redraw()
	# The number stays a number: the colour only repeats what it says.
	var low := max_hp > 0.0 and hp <= max_hp * HEALTH_LOW_SHARE
	_health_fill.bg_color = UiStyle.COLOR_HEALTH_LOW if low else HudDial.COLOR_HEALTH
	_plate.health_label.add_theme_color_override(&"font_color", _health_fill.bg_color)
	_health_bar.queue_redraw()
	if not is_equal_approx(max_hp, _max_hp):
		_max_hp = max_hp
		_refresh_armor()


func get_health_text() -> String:
	return _health_text


func get_health_bar() -> ProgressBar:
	return _health_bar


## §8м.2: the armour now and its maximum; none bought (`max_armor` 0) - no bar.
func set_armor(armor: float, max_armor: float) -> void:
	_max_armor = maxf(max_armor, 0.0)
	_armor = clampf(armor, 0.0, _max_armor)
	_refresh_armor()


## The armour's number as the plate shows it («15», no sign), "" without a bar.
func get_armor_text() -> String:
	return _armor_number if _plate.armor_cell.visible else ""


func get_armor_bar() -> ProgressBar:
	return _armor_bar


## Rules §8як.8: the armour's steel plates outside the health arc's start, lit by
## the share left; its number on the plate («15»). None bought: neither.
func _refresh_armor() -> void:
	if _armor_bar == null:
		return
	var on := _max_armor > 0.0
	_armor_bar.visible = on
	if not on:
		_plate.show_armor("")
		return
	_armor_bar.max_value = _max_armor
	_armor_bar.value = _armor
	_armor_number = "%d" % ceili(_armor - 0.001)
	_plate.show_armor(_armor_number)
	_armor_bar.queue_redraw()


## Charges of the casing module: one mark per hit it will still absorb.
func set_casing(charges: int) -> void:
	_casing = maxi(charges, 0)
	for child in _casing_row.get_children():
		_casing_row.remove_child(child)
		child.queue_free()
	for i in _casing:
		var pip := ColorRect.new()
		pip.custom_minimum_size = CASING_PIP_SIZE
		pip.color = COLOR_CASING
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_casing_row.add_child(pip)


func get_casing() -> int:
	return _casing


## «Заслон» armed (§8б.11): its mark by the health.
func set_screen(ready: bool) -> void:
	if _screen_mark != null:
		_screen_mark.visible = ready


## The extra lives left, by the health; 0 - no mark.
func set_lives(count: int) -> void:
	if _lives_mark != null:
		_lives_mark.text = tr(&"HUD_LIVES") % maxi(count, 0)
		_lives_mark.visible = count > 0


func get_lives_text() -> String:
	return _lives_mark.text if _lives_mark != null and _lives_mark.visible else ""


func is_screen_shown() -> bool:
	return _screen_mark != null and _screen_mark.visible


## The drum and the psychosis scale show this controller.
func bind_drum(controller: DrumController) -> void:
	_controller = controller
	drum_widget.bind(controller)
	psychosis_bar.bind(controller)
	_refresh_controls()


## The mark on the drum: the install of this level is spent.
func set_install_used(used: bool) -> void:
	drum_widget.set_install_used(used)


func set_dash_charges(current: int, maximum: int) -> void:
	maximum = maxi(maximum, 0)
	current = clampi(current, 0, maximum)
	_dash_charges = current
	_dash_maximum = maximum
	# §8як.8: the dial's arcs (the charging one's share each frame, _process) and the plate's «2 /3».
	var share := float(dash_recharge.call()) if dash_recharge.is_valid() else 0.0
	_dash_arcs.show_charges(current, maximum, share)
	_plate.show_dashes(current, maximum)


## Dash charges shown as ready and the charges there are places for.
func get_dash_charges() -> Vector2i:
	return Vector2i(_dash_charges, _dash_maximum)


## `level` and `room` count from 1; `rooms` is how many rooms the level has; `rest`: a rest room, with no
## waves; `tier_name`: the tier's name (§8с.8), "" for none.
func set_room(level: int, room: int, rooms: int, rest: bool = false, tier_name: String = "") -> void:
	if tier_name.is_empty():
		_room_text = tr(ROOM_TEXT) % [level, room, rooms]
	else:
		_room_text = tr(ROOM_NAMED_TEXT) % [level, tier_name, room, rooms]
	if rest:
		_room_text += tr(REST_TEXT)
	_wave_text = ""
	_next_text = ""
	_refresh_room_line()


## §8з: the basement, no room of the tier - its name alone, «Убежище» (§8к.8).
func set_basement() -> void:
	set_place(tr(SHELTER_TEXT))


## A place with no fight (the basement, the hall of §8н.7): its name alone on
## the room's line, no wave, no way on.
func set_place(title: String) -> void:
	_room_text = title
	_wave_text = ""
	_next_text = ""
	_refresh_room_line()


## §8к.8: in the shelter (true) no health, dash, psychosis, drum or controls hint; out of it (false) all back.
func set_shelter(on: bool) -> void:
	_shelter = on
	if not on:
		_shelter_drum = false
	_apply_shelter()


func is_shelter() -> bool:
	return _shelter


## §8к.8: the drum and the psychosis in the shelter while the hero talks to the engineer or the doctor.
func set_shelter_drum(on: bool) -> void:
	_shelter_drum = on
	_apply_shelter()


## A talk's window open in a room: no health, dash, drum, psychosis or controls hint under it (their ends
## would peek out and read as broken); all back as it shuts. The shelter keeps §8к.8.
func set_talk_open(on: bool) -> void:
	_talk_open = on
	_apply_shelter()


func is_talk_open() -> bool:
	return _talk_open


func _apply_shelter() -> void:
	var talk := _talk_open and not _shelter
	if _resources_corner != null:
		_resources_corner.visible = not _shelter and not talk
	if _drum_corner != null:
		_drum_corner.visible = (not _shelter or _shelter_drum) and not talk
	if _controls_label != null:
		_controls_label.visible = _hint_wanted and not _shelter and not talk
	_show_boss_bar()


## §8яд.7: a boss's bar hides with the bottom HUD while a talk's window is open (its red would show under it).
func _show_boss_bar() -> void:
	if _boss_box != null:
		_boss_box.visible = _boss_wanted and not _talk_open


## A room of the tier (§8а.16): its type after its number, the next room's at the end ("" for the boss's).
func set_tier_types(type_title: String, next_title: String) -> void:
	if not type_title.is_empty() and not _room_text.ends_with(TYPE_TEXT % type_title) and not _room_text.ends_with(tr(REST_TEXT)):
		_room_text += TYPE_TEXT % type_title
	_next_text = tr(NEXT_TEXT) % next_title if not next_title.is_empty() else ""
	_refresh_room_line()


## The modules carried (§8а.18): their titles in their categories' colours in the top right corner.
func set_carried(module_ids: Array[StringName]) -> void:
	for child in _carried_list.get_children():
		child.queue_free()
	for id in module_ids:
		var def := ModuleDb.get_def(id)
		var label := UiStyle.label(def.title if def != null else String(id), UiStyle.FONT_BODY, ModuleDb.color_of(id))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_carried_list.add_child(label)
	_carried_box.visible = not module_ids.is_empty()


## The titles of the modules carried as shown (for tests).
func get_carried() -> PackedStringArray:
	var out := PackedStringArray()
	if not _carried_box.visible:
		return out
	for child in _carried_list.get_children():
		if child is Label and not child.is_queued_for_deletion():
			out.append((child as Label).text)
	return out


## `index` starts at 0. `total` 0 shows no wave (a room of rest).
func set_wave(index: int, total: int) -> void:
	_wave_text = tr(WAVE_TEXT) % [index + 1, total] if total > 0 else ""
	# §8ф.9: a total below 0 - the waves counted, no «из» (the roof's core calls them).
	if total < 0:
		_wave_text = tr(WAVE_N_TEXT) % [index + 1]
	_refresh_room_line()


func get_room_text() -> String:
	return _room_label.text


func set_controls_hint_visible(shown: bool) -> void:
	_hint_wanted = shown
	_apply_shelter()


func is_controls_hint_visible() -> bool:
	return _controls_label.visible


func get_controls_text() -> String:
	return _controls_label.text


## The hint names the buttons of a gamepad (true) or the keys (false).
func set_gamepad(gamepad: bool) -> void:
	if gamepad == _gamepad:
		return
	_gamepad = gamepad
	_refresh_controls()


func is_gamepad() -> bool:
	return _gamepad


## The hint as the drum stands now: no drum keys without a drum; the loop's
## otherwise (§8в); the gamepad's buttons for a gamepad.
static func controls_text(has_drum: bool, gamepad: bool = false) -> String:
	var second := PackedStringArray()
	if has_drum:
		second.append(Strings.of(loop_hint_key()))
	second.append(Strings.of(HINT_PAUSE))
	# §8в.1: «сильный удар» on the grab's button with the grab off.
	return Settings.hint("%s\n%s" % [Strike.controls(Strings.of(HINT_FIGHT)), HINT_SEPARATOR.join(second)], gamepad)


## The loop's line by the wheel: HINT_LOOP (Q a random shot), under the wheel HINT_LOOP_WHEEL (Q nothing)
## or HINT_LOOP_WHEEL_Q (Q clicks it on).
static func loop_hint_key() -> StringName:
	if not WHEEL.is_on():
		return HINT_LOOP
	return HINT_LOOP_WHEEL_Q if WHEEL.q_clicks() else HINT_LOOP_WHEEL


## Which device an input event comes from: DEVICE_GAMEPAD for a button or a
## stick pushed past STICK_TOUCH, DEVICE_KEYBOARD for a key or the mouse,
## DEVICE_NONE for anything else (a stick resting, a touch of the screen).
static func device_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return DEVICE_GAMEPAD
	if event is InputEventJoypadMotion:
		return DEVICE_GAMEPAD if absf((event as InputEventJoypadMotion).axis_value) >= STICK_TOUCH else DEVICE_NONE
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		return DEVICE_KEYBOARD
	return DEVICE_NONE


func _refresh_controls() -> void:
	if _controls_label == null:
		return
	var has_drum := is_instance_valid(_controller) and _controller.is_enabled()
	_controls_label.text = controls_text(has_drum, _gamepad)


func _refresh_room_line() -> void:
	_room_label.text = _room_text + _wave_text + _next_text


## §8як.8: the bottom-left corner - the dial (disc, health arc, armour plates, dash arcs), the plate of
## numbers over its foot and the side marks right of it. The drum and the psychosis arc are a corner of
## their own (_build_drum), so the shelter can show them without the rest (§8к.8).
func _build_resources() -> void:
	var corner := Control.new()
	corner.name = "Resources"
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_bottom_left(corner, HudDial.PANEL + Vector2(SIDE_COLUMN, 0.0))
	add_child(corner)
	_resources_corner = corner

	_dial = HudDial.new()
	_dial.name = "Dial"
	_dial.position = HudDial.DIAL_AT
	_dial.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	corner.add_child(_dial)

	var health := HudDial.HealthArc.new()
	health.name = "Health"
	health.position = HudDial.DIAL_AT
	health.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	corner.add_child(health)
	_health_bar = health
	_health_fill = health.fill_box
	_health_back = health.back_box

	var armor := HudDial.ArmorArc.new()
	armor.name = "Armor"
	armor.position = HudDial.DIAL_AT
	armor.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	armor.visible = false
	corner.add_child(armor)
	_armor_bar = armor

	_dash_arcs = HudDial.DashArcs.new()
	_dash_arcs.name = "Dash"
	_dash_arcs.position = HudDial.DIAL_AT
	_dash_arcs.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	corner.add_child(_dash_arcs)

	# The plate of numbers over the dial's foot (hud_plate.gd).
	_plate = PLATE.new()
	corner.add_child(_plate)
	_build_side(corner)


## Right of the plate, its bottom on the plate's: the casing's marks, «Заслон»'s
## mark, the inspector's mark, the grab's line.
func _build_side(corner: Control) -> void:
	var side := VBoxContainer.new()
	side.name = "Side"
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.alignment = BoxContainer.ALIGNMENT_END
	side.add_theme_constant_override(&"separation", 6)
	side.position = Vector2(HudDial.PANEL.x + 6.0, 0.0)
	side.size = Vector2(SIDE_COLUMN - 6.0, HudDial.PANEL.y)
	corner.add_child(side)

	_casing_row = HBoxContainer.new()
	_casing_row.name = "Casing"
	_casing_row.add_theme_constant_override(&"separation", 4)
	_casing_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_casing_row)
	# The player tells it through Events, as he tells the casing's charges.
	_screen_mark = UiStyle.chip(tr(SCREEN_TEXT), Palette.HERO)
	_screen_mark.name = "Screen"
	_screen_mark.visible = false
	_screen_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(_screen_mark)
	Events.screen_changed.connect(set_screen)
	_lives_mark = UiStyle.chip(tr(&"HUD_LIVES") % 0, Palette.HERO)
	_lives_mark.name = "Lives"
	_lives_mark.visible = false
	_lives_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lives_mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(_lives_mark)
	Events.lives_changed.connect(set_lives)
	_lives_mark.add_child(LIVES_MARK.new())
	# §8яв.3а: the inspector's mark - its share by the health, red (a danger).
	_defect_chip = UiStyle.chip(DEFECT_TEXT % [Strings.of(Inspector.STAMP_KEY), roundi(Inspector.boost_share() * 100.0)], Palette.DANGER)
	_defect_chip.name = "Defect"
	_defect_chip.visible = false
	_defect_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_defect_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(_defect_chip)


## Pins `node` of `node_size` to the bottom-left corner.
static func _pin_bottom_left(node: Control, node_size: Vector2) -> void:
	node.anchor_left = 0.0
	node.anchor_right = 0.0
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = PANEL_MARGIN
	node.offset_right = PANEL_MARGIN + node_size.x
	node.offset_bottom = -PANEL_MARGIN
	node.offset_top = node.offset_bottom - node_size.y


## §8як.8: the drum in the dial's middle and the psychosis arc, a corner of their own over the dial's square.
func _build_drum() -> void:
	var corner := Control.new()
	corner.name = "Drum"
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.anchor_left = 0.0
	corner.anchor_right = 0.0
	corner.anchor_top = 1.0
	corner.anchor_bottom = 1.0
	corner.offset_left = PANEL_MARGIN + HudDial.DIAL_AT.x
	corner.offset_right = corner.offset_left + HudDial.SIDE
	corner.offset_top = -PANEL_MARGIN - HudDial.PANEL.y + HudDial.DIAL_AT.y
	corner.offset_bottom = corner.offset_top + HudDial.SIDE
	add_child(corner)
	_drum_corner = corner

	var rows := Control.new()
	rows.name = "DialDrum"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	corner.add_child(rows)

	psychosis_bar = PsychosisArc.new()
	psychosis_bar.name = "PsychosisBar"
	psychosis_bar.position = Vector2.ZERO
	psychosis_bar.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	rows.add_child(psychosis_bar)
	drum_widget = DrumWidget.new()
	drum_widget.name = "DrumWidget"
	# §8як.8: its chambers and middle in the dial's look.
	drum_widget.dial_look = true
	var side := HudDial.SIDE * HudDial.DRUM_SHARE
	drum_widget.custom_minimum_size = Vector2(side, side)
	drum_widget.size = Vector2(side, side)
	drum_widget.position = Vector2.ONE * (HudDial.SIDE - side) * 0.5
	rows.add_child(drum_widget)


## The last child, so it draws over the rest: the shot's caption.
func _build_glitch_layers() -> void:
	shot_caption = ShotCaption.new()
	shot_caption.name = "ShotCaption"
	add_child(shot_caption)


func _build_carried() -> void:
	_carried_box = UiStyle.margin(EDGE_MARGIN)
	_carried_box.name = "Carried"
	_carried_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_carried_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_carried_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carried_box.visible = false
	add_child(_carried_box)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carried_box.add_child(column)
	var title := UiStyle.label(tr(CARRIED_TITLE), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(title)
	_carried_list = VBoxContainer.new()
	_carried_list.name = "List"
	_carried_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_carried_list)


## §8у.13: a boss's bar - `title` over it, `share` filled (red: an enemy's); hidden below 0. §8ф.9:
## `shield` - the bar grey (the roof's antennas). §8яд: `marks` - the shares where its phases change.
func set_boss_bar(title: String, share: float, shield: bool = false, marks: PackedFloat32Array = PackedFloat32Array()) -> void:
	if _boss_box == null:
		_build_boss_bar()
	_boss_wanted = share >= 0.0
	_show_boss_bar()
	_boss_title.text = title
	_boss_bar.value = clampf(share, 0.0, 1.0) * 100.0
	var fill := _boss_bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	if fill != null:
		fill.bg_color = COLOR_BOSS_SHIELD if shield else Palette.DANGER
	if marks != _boss_marks:
		_set_boss_marks(marks)


## The boss bar's marks now: the shares (tests).
func get_boss_marks() -> PackedFloat32Array:
	return _boss_marks


## The marks on the boss's bar at `marks` (shares of it), the old ones gone.
func _set_boss_marks(marks: PackedFloat32Array) -> void:
	_boss_marks = marks.duplicate()
	for old in _boss_bar.get_children():
		if old.name.begins_with("Mark"):
			_boss_bar.remove_child(old)
			old.queue_free()
	for i in marks.size():
		var mark := ColorRect.new()
		mark.name = "Mark%d" % (i + 1)
		mark.color = BOSS_MARK_COLOR
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var share := clampf(marks[i], 0.0, 1.0)
		mark.anchor_left = share
		mark.anchor_right = share
		mark.anchor_top = 0.0
		mark.anchor_bottom = 1.0
		mark.offset_left = -BOSS_MARK_WIDTH * 0.5
		mark.offset_right = BOSS_MARK_WIDTH * 0.5
		mark.offset_top = -BOSS_MARK_OUT
		mark.offset_bottom = BOSS_MARK_OUT
		_boss_bar.add_child(mark)


## The boss's bar (null before a boss told one).
func get_boss_bar() -> ProgressBar:
	return _boss_bar


## §8у.13: the Brigade's plan under its bar - «ПЛАН N %» and its strip (amber,
## the house's), `percent` 0..100; hidden below 0.
func set_boss_plan(percent: float) -> void:
	if _boss_box == null:
		_build_boss_bar()
	_plan_label.visible = percent >= 0.0
	_plan_bar.visible = percent >= 0.0
	_plan_label.text = Strings.of(PLAN_TEXT) % roundi(clampf(percent, 0.0, 100.0))
	_plan_bar.value = clampf(percent, 0.0, 100.0)


func get_plan_bar() -> ProgressBar:
	return _plan_bar


func get_plan_text() -> String:
	return _plan_label.text if _plan_label != null and _plan_label.visible else ""


func is_boss_bar_shown() -> bool:
	return _boss_box != null and _boss_box.visible


func _build_boss_bar() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.name = "BossBar"
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# §8яд: at the bottom in the middle, over the hint's lines; it grows up.
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_boss_box.offset_bottom = -BOSS_BAR_BOTTOM
	_boss_box.offset_top = -BOSS_BAR_BOTTOM
	_boss_box.add_theme_constant_override(&"separation", 2)
	_boss_title = UiStyle.label("", UiStyle.FONT_BODY)
	_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_title)
	_boss_bar = ProgressBar.new()
	_boss_bar.name = "Bar"
	_boss_bar.custom_minimum_size = BOSS_BAR_SIZE
	_boss_bar.show_percentage = false
	_boss_bar.max_value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.DANGER
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.05, 0.06, 0.85)
	_boss_bar.add_theme_stylebox_override(&"fill", fill)
	_boss_bar.add_theme_stylebox_override(&"background", back)
	_boss_box.add_child(_boss_bar)
	_plan_label = UiStyle.label("", UiStyle.FONT_BODY)
	_plan_label.name = "Plan"
	_plan_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plan_label.visible = false
	_boss_box.add_child(_plan_label)
	_plan_bar = ProgressBar.new()
	_plan_bar.name = "PlanBar"
	_plan_bar.custom_minimum_size = Vector2(BOSS_BAR_SIZE.x, BOSS_BAR_SIZE.y * 0.5)
	_plan_bar.show_percentage = false
	_plan_bar.max_value = 100.0
	_plan_bar.visible = false
	var plan_fill := StyleBoxFlat.new()
	plan_fill.bg_color = NeonLook.AMBER
	var plan_back := StyleBoxFlat.new()
	plan_back.bg_color = Color(0.05, 0.05, 0.06, 0.85)
	_plan_bar.add_theme_stylebox_override(&"fill", plan_fill)
	_plan_bar.add_theme_stylebox_override(&"background", plan_back)
	_boss_box.add_child(_plan_bar)
	add_child(_boss_box)


func _build_room_line() -> void:
	_room_label = UiStyle.label("", UiStyle.FONT_HEADING)
	_room_label.name = "RoomLine"
	_room_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_room_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_room_label.offset_top = 14.0
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_room_label)


## §8ц.8: the house's summary - an amber plate at the top under the room line, its lines wrapped; its own
## node, shown and hidden by the director's house_plate signal, so no caption puts it out.
const HOUSE_FONT := 30
const HOUSE_COLOR := Color(1.0, 0.74, 0.5)
const HOUSE_WIDTH := 1000.0
const HOUSE_TOP := 58.0
## §8ц.8: in the shelter below the middle of the screen.
const HOUSE_LOW := 0.64


func _build_house_plate() -> void:
	_house_plate = PanelContainer.new()
	_house_plate.name = "HousePlate"
	_house_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := StyleBoxFlat.new()
	band.bg_color = UiStyle.COLOR_DIM
	band.content_margin_left = 24.0
	band.content_margin_right = 24.0
	band.content_margin_top = 10.0
	band.content_margin_bottom = 10.0
	_house_plate.add_theme_stylebox_override(&"panel", band)
	_house_label = UiStyle.label("", HOUSE_FONT, HOUSE_COLOR)
	_house_label.name = "Lines"
	_house_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_house_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_house_label.custom_minimum_size.x = HOUSE_WIDTH
	_house_plate.add_child(_house_label)
	_house_plate.visible = false
	add_child(_house_plate)


## §8ц.8: the plate with `lines` (one a row, wrapped; `low` in the shelter);
## none, hidden.
func show_house(lines: Array[String], low: bool = false) -> void:
	_house_label.text = "
".join(lines)
	_house_plate.visible = not lines.is_empty()
	# A label never shrinks below its old text: sized and placed again.
	_house_plate.reset_size()
	_house_plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_house_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if low:
		_house_plate.anchor_top = HOUSE_LOW
		_house_plate.anchor_bottom = HOUSE_LOW
	else:
		_house_plate.offset_top += HOUSE_TOP
		_house_plate.offset_bottom += HOUSE_TOP


## The house's lines on the plate now ("" hidden).
func house_text() -> String:
	return _house_label.text if _house_plate != null and _house_plate.visible else ""


func house_plate() -> PanelContainer:
	return _house_plate


func _build_controls_hint() -> void:
	_controls_label = UiStyle.label(controls_text(false, false), UiStyle.FONT_BODY)
	_controls_label.name = "ControlsHint"
	# Bottom right: the bottom left belongs to health and the dash.
	_controls_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_controls_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_controls_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controls_label.offset_left = -EDGE_MARGIN
	_controls_label.offset_right = -EDGE_MARGIN
	_controls_label.offset_bottom = -EDGE_MARGIN
	_controls_label.offset_top = -EDGE_MARGIN
	_controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_controls_label.visible = false
	add_child(_controls_label)


## §8яд: the keeper that puts a health bar on every enemy coming into the tree (EnemyBars).
func _build_enemy_bars() -> void:
	enemy_bars = EnemyBars.new()
	enemy_bars.name = EnemyBars.NODE_NAME
	add_child(enemy_bars)
