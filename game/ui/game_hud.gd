## In-fight HUD. Rules §8як.8 (task 27, the author's pick hud_B4): one panel in
## the bottom-left corner - a dial (HudDial) with the drum in its middle, the
## health an arc on the left, the armour's steel plates outside its start (§8м.2,
## with the armour bought), the dashes three arcs top right, the psychosis an arc
## bottom right (PsychosisArc) - and a plate of numbers under it (the health, the
## armour, the dashes, the psychosis, the ampoules); the casing's marks and the
## other marks right of the plate. The room line at the top centre, the controls
## hint, the dark of the blindness glitch over all of it and the shot caption over
## the dark. It shows what it is told through its methods (RunOverlay feeds it
## from game events); only the charging dash's share is read each frame.
## Rules §8к.8 (task 16): in the shelter none of the game's interface - no
## health, dash, psychosis, drum or controls hint (set_shelter); the room line
## says «Убежище». In a talk to the engineer or the doctor the drum and the
## psychosis come back (set_shelter_drum), hidden again as it ends.
class_name GameHud
extends Control

const EDGE_MARGIN := 28
const GRAB_BAR_SIZE := Vector2(58.0, 14.0)
## Health at or below this share of the maximum is shown in the alarm colour.
const HEALTH_LOW_SHARE := 0.25
## Rules §8як.8: the plate's fonts, the column right of it, its cells' widths.
## The author on the panel in the game (7 December): «цифры слишком большие» -
## one size for every value, the captions over them smaller, the maxima («/100»,
## «/3») smaller still beside their values.
## The plate's sizes, the mock-up's (hud_B4, its values_row): the health 22, its
## maximum 12; the armour 12; the dashes and the psychosis 15, the dashes'
## maximum 11; the captions 7.
const PLATE_HEALTH_FONT := 22
const PLATE_MAX_FONT := 12
const PLATE_ARMOR_FONT := 12
const PLATE_VALUE_FONT := 15
const PLATE_DASH_MAX_FONT := 11
const PLATE_CAPTION_FONT := 7
const PANEL_MARGIN := 14.0
const SIDE_COLUMN := 150.0
const CASING_PIP_SIZE := Vector2(12.0, 26.0)
const COLOR_CASING := Color(0.8, 0.9, 1.0)
## «Заслон» (task 8, rules §8б.11): its mark by the health while it is armed.
const SCREEN_TEXT := &"HUD_SCREEN"
## §8яв.3а with §8яд.5б: the inspector's mark at the health bar - «БРАК +25 %»
## (its word there only), the frame's width.
const DEFECT_TEXT := "%s +%d %%"
const DEFECT_BORDER := 3
## Room left under the drum block for the two lines of the controls hint.
const HINT_LINE := 72
## The controls hint (rules, section 9): the fight on the first line, the drum on
## the second. The drum keys are named only when there is a drum, Q and R only
## in the revolver mode. Rules §8н.15б (task 19): each "{action}" the key that
## action has now (Settings.hint), a gamepad's once the last device touched is
## one (device_of()); at the defaults the text is the one it always was.
const HINT_FIGHT := &"HINT_FIGHT"
const HINT_DRUM := &"HINT_DRUM"
## Task 8 (the lead): with the rewards' drum E takes an upgrade or an augment.
const HINT_DRUM_REWARDS := &"HINT_DRUM_REWARDS"
const HINT_REVOLVER := &"HINT_REVOLVER"
## Rules §8в.6, 9 (task 10, the drum's loop): no F, no R; the shot is the strong
## strike's. Rules §8д.20 (task 13): Q turns the chamber on.
const HINT_LOOP := &"HINT_LOOP"
const HINT_PAUSE := &"HINT_PAUSE"
const HINT_SEPARATOR := "  ·  "
## What device_of() says of an input event.
const DEVICE_NONE := -1
const DEVICE_KEYBOARD := 0
const DEVICE_GAMEPAD := 1
## A stick moved less than this is no touch of the gamepad (drift).
const STICK_TOUCH := 0.5
## The room line (rules, section 10.6): "Ярус 1 · комната 3/6 · волна 2/2"; a
## rest room says so instead of a wave.
const ROOM_TEXT := &"HUD_ROOM"
## Rules §8с.8 (task 21): a tier with a name - «Ярус 2 · Цеха · комната 3/9».
const ROOM_NAMED_TEXT := &"HUD_ROOM_NAMED"
## Rules §8ф.9 (task 21): «волна N», no total.
const WAVE_N_TEXT := &"HUD_WAVE_N"
## Rules §8ф.9: a shield's bar - grey.
const COLOR_BOSS_SHIELD := Color(0.55, 0.57, 0.6)
## Rules §8к.8 (task 16): the shelter's name on the room line (was «Подвал», §8з).
const SHELTER_TEXT := &"HUD_SHELTER"
const WAVE_TEXT := &"HUD_WAVE"
const REST_TEXT := &"HUD_REST"
## Task 6 (rules §8а.16): the type of the room in a tier, and of the next one.
const TYPE_TEXT := " · %s"
const NEXT_TEXT := &"HUD_NEXT"
## Rules §8а.18: the modules carried, in the top right corner till they are put in.
const CARRIED_TITLE := &"HUD_CARRIED"

var drum_widget: DrumWidget
var psychosis_bar: PsychosisBar
var shot_caption: ShotCaption
var blind_overlay: BlindOverlay

var _health_bar: ProgressBar
## Rules §8як.8 (task 27, hud_B4): the dial, its dash arcs, the plate's cells.
var _dial: HudDial
var _dash_arcs: HudDial.DashArcs
var _plate: Panel
var _health_max_label: Label
var _health_text: String = ""
var _armor_number: String = ""
var _armor_seam: Control
var _dash_label: Label
var _dash_max_label: Label
## The dial's charging dash: the player's share of it (RunOverlay.bind_player).
var dash_recharge := Callable()
## §8м.2: the armour's row (its caption, its bar, its number); hidden with none bought.
var _armor_row: Control
var _armor_bar: ProgressBar
var _armor_label: Label
var _armor: float = 0.0
var _max_armor: float = 0.0
var _max_hp: float = 0.0
var _casing_row: HBoxContainer
var _casing: int = 0
var _screen_mark: Label
var _health_label: Label
var _health_fill: StyleBoxFlat
## The grab's readiness (shown only with `grab/cooldown` on).
var _grab_row: Control
var _grab_bar: ProgressBar
var _dash_charges: int = 0
## The room line's next room (rules §8а.16) and the corner of the modules carried (§8а.18).
var _next_text: String = ""
var _carried_box: MarginContainer
var _carried_list: VBoxContainer
var _dash_maximum: int = 0
var _room_label: Label
## Rules §8ц.8 (task 21): the house's summary - its plate and its lines.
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
## Rules §8яв.1 with §8яв.3а: the inspector's mark «БРАК» on the hero - a red
## frame round the health bar and «+25 %» by it while it lasts.
var _health_back: StyleBoxFlat
var _defect_chip: Label
var _defect_on: bool = false
## The controls hint as RunOverlay wants it (shown in the first rooms).
var _hint_wanted: bool = false
## Rules §8у.13 (task 21): a boss's bar under the room line (the Brigade's).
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
## §8яд (task 25, section 10): the enemies' health bars' keeper.
var enemy_bars: EnemyBars


## Rules §8у.13: the HUD a boss tells its bar (Brigade).
const GROUP := &"game_hud"
const BOSS_BAR_SIZE := Vector2(520.0, 18.0)
## Rules §8яд (task 25, section 10; §8яд.5а): a boss's bar at the bottom in the
## middle, over the controls hint's lines - between the health's corner and the
## drum's; its name over it, the marks of its phases' thresholds on it.
const BOSS_BAR_BOTTOM := EDGE_MARGIN + HINT_LINE
## A phase's mark: this wide, standing this far over and under the bar; light,
## no signal colour.
const BOSS_MARK_WIDTH := 3.0
const BOSS_MARK_OUT := 4.0
const BOSS_MARK_COLOR := Color(0.92, 0.93, 0.95, 0.95)
const PLAN_TEXT := &"HUD_PLAN"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(GROUP)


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
	# §8м.2: game-developer's Health tells the armour (the room's start, a hit, the maximum).
	Events.armor_changed.connect(set_armor)
	# Rules §8н.4: a key bound anew is named at once.
	Settings.controls_changed.connect(_refresh_controls)


## §8яв.3а: the mark «БРАК» seen at the health bar while the hero wears it.
func _process(_delta: float) -> void:
	if _dash_arcs != null:
		var share := float(dash_recharge.call()) if dash_recharge.is_valid() else 0.0
		_dash_arcs.show_charges(_dash_charges, _dash_maximum, share)
	var on := false
	for node in get_tree().get_nodes_in_group(Inspector.Mark.GROUP):
		var mark := node as Inspector.Mark
		if mark != null and mark.left > 0.0 and not mark.is_queued_for_deletion():
			on = true
	if on != _defect_on:
		_show_defect(on)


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
	_health_label.text = "%d" % shown
	_health_max_label.text = "/%d" % shown_max
	HudDial.after(_health_max_label, _health_label, 3.0)
	(_armor_bar as HudDial.ArmorArc).health_max = max_hp
	_armor_bar.queue_redraw()
	# The number stays a number: the colour only repeats what it says.
	var low := max_hp > 0.0 and hp <= max_hp * HEALTH_LOW_SHARE
	_health_fill.bg_color = UiStyle.COLOR_HEALTH_LOW if low else HudDial.COLOR_HEALTH
	_health_label.add_theme_color_override(&"font_color", _health_fill.bg_color)
	_health_bar.queue_redraw()
	if not is_equal_approx(max_hp, _max_hp):
		_max_hp = max_hp
		_refresh_armor()


func get_health_text() -> String:
	return _health_text


func get_health_bar() -> ProgressBar:
	return _health_bar


## Rules §8м.2: the armour now and its maximum; none bought (`max_armor` 0) - no bar.
func set_armor(armor: float, max_armor: float) -> void:
	_max_armor = maxf(max_armor, 0.0)
	_armor = clampf(armor, 0.0, _max_armor)
	_refresh_armor()


## The armour's number as shown («15»; the plate writes «+15»), "" without a bar.
func get_armor_text() -> String:
	return _armor_number if _armor_row.visible else ""


func get_armor_bar() -> ProgressBar:
	return _armor_bar


## Rules §8як.8: the armour's steel plates outside the health arc's start, lit by
## the share left; its number on the plate («+15»). None bought: neither.
func _refresh_armor() -> void:
	if _armor_bar == null:
		return
	var on := _max_armor > 0.0
	_armor_row.visible = on
	_armor_bar.visible = on
	if not on:
		return
	_armor_bar.max_value = _max_armor
	_armor_bar.value = _armor
	_armor_number = "%d" % ceili(_armor - 0.001)
	_armor_label.text = "+%s" % _armor_number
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


## «Заслон» armed (rules §8б.11): its mark by the health.
func set_screen(ready: bool) -> void:
	if _screen_mark != null:
		_screen_mark.visible = ready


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
	_dash_label.text = "%d" % current
	_dash_max_label.text = "/%d" % maximum
	HudDial.after(_dash_max_label, _dash_label, 2.0)


## Dash charges shown as ready and the charges there are places for.
func get_dash_charges() -> Vector2i:
	return Vector2i(_dash_charges, _dash_maximum)


## How ready the grab is (0..1); the row shows only when `shown`.
func set_grab_readiness(share: float, shown: bool) -> void:
	_grab_row.visible = shown
	_grab_bar.value = clampf(share, 0.0, 1.0)


func get_grab_readiness() -> float:
	return _grab_bar.value if _grab_row.visible else -1.0


## `level` and `room` count from 1; `rooms` is how many rooms the level has;
## `rest`: a rest room, with no waves; `tier_name`: the tier's name (rules §8с.8,
## «Ярус 2 · Цеха · комната 3/9»), "" for none.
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


## Rules §8з (task 15): the basement, no room of the tier - its name alone,
## «Убежище» (§8к.8).
func set_basement() -> void:
	set_place(tr(SHELTER_TEXT))


## A place with no fight (the basement, the hall of §8н.7): its name alone on
## the room's line, no wave, no way on.
func set_place(title: String) -> void:
	_room_text = title
	_wave_text = ""
	_next_text = ""
	_refresh_room_line()


## Rules §8к.8: in the shelter (true) no health, dash, psychosis, drum or
## controls hint; out of it (false) all as it was.
func set_shelter(on: bool) -> void:
	_shelter = on
	if not on:
		_shelter_drum = false
	_apply_shelter()


func is_shelter() -> bool:
	return _shelter


## Rules §8к.8: the drum and the psychosis in the shelter while the hero talks to
## the engineer or the doctor (true); hidden again (false).
func set_shelter_drum(on: bool) -> void:
	_shelter_drum = on
	_apply_shelter()


## The lead (the integration look, after task 22): a talk's window open in a
## room (a resident, the Brigadier's, the Housekeeper's, the Trio's entrance) -
## no health, dash, drum, psychosis or controls hint under it (their ends peeked
## out from under the window and read as broken); all back as it shuts. The
## shelter keeps §8к.8 (the drum by the engineer's and the doctor's talks).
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


## Rules §8яд.7 (the critic's check of task 25): a boss's bar - the one it told
## (set_boss_bar) - hides with the bottom HUD while a talk's window is open (the
## Brigade's entrance, the Trio's short one: its red showed under the window).
func _show_boss_bar() -> void:
	if _boss_box != null:
		_boss_box.visible = _boss_wanted and not _talk_open


## A room of the tier (rules §8а.16): its type after its number, the next
## room's at the end ("" for none: the boss's room).
func set_tier_types(type_title: String, next_title: String) -> void:
	if not type_title.is_empty() and not _room_text.ends_with(TYPE_TEXT % type_title) and not _room_text.ends_with(tr(REST_TEXT)):
		_room_text += TYPE_TEXT % type_title
	_next_text = tr(NEXT_TEXT) % next_title if not next_title.is_empty() else ""
	_refresh_room_line()


## The modules carried (rules §8а.18): their titles in their categories'
## colours in the top right corner; hidden with none.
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
	# Rules §8ф.9 (task 21): a total below 0 - the waves counted, no «из» (the roof's core calls them).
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


## The hint as the drum stands now: no drum keys without a drum, Q and R only
## for the revolver; the gamepad's buttons for a gamepad.
static func controls_text(has_drum: bool, revolver: bool, gamepad: bool = false, rewards: bool = false, loop: bool = false) -> String:
	var second := PackedStringArray()
	if has_drum and loop:
		second.append(Strings.of(HINT_LOOP))
	elif has_drum and rewards:
		second.append(Strings.of(HINT_DRUM_REWARDS))
	elif has_drum:
		second.append(Strings.of(HINT_DRUM))
		if revolver:
			second.append(Strings.of(HINT_REVOLVER))
	second.append(Strings.of(HINT_PAUSE))
	# Rules §8в.1: «сильный удар» on the grab's button with the grab off.
	return Settings.hint("%s\n%s" % [Strike.controls(Strings.of(HINT_FIGHT)), HINT_SEPARATOR.join(second)], gamepad)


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
	var revolver := has_drum and _controller.mode() == Drum.MODE_REVOLVER
	# The drum's loop (§8в, game-developer2's DrumController.is_loop): no F, no R.
	var loop := has_drum and _controller.is_loop()
	_controls_label.text = controls_text(has_drum, revolver, _gamepad, has_drum and _controller.rewards(), loop)


func _refresh_room_line() -> void:
	_room_label.text = _room_text + _wave_text + _next_text


## Rules §8як.8 (task 27, the author's pick hud_B4): the bottom-left corner as
## the approved mock-up has it (HudDial's numbers, its pixels the UI's) - the dial
## (its disc, the health arc, the armour's plates, the dash arcs) and the plate of
## numbers over its foot; right of the plate the casing's marks, the screen's and
## the inspector's marks and the grab's line. The drum and the psychosis arc lie
## over the same dial in the corner of their own (_build_drum): the shelter shows
## them without the rest (§8к.8).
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

	_build_plate(corner)
	_build_side(corner)


## The plate over the dial's foot, the mock-up's: «76 /100», «БРОНЯ +20» |
## «РЫВОК 2 /3» | the psychosis's and the ampoules' (PsychosisArc's, over it).
func _build_plate(corner: Control) -> void:
	_plate = PlatePanel.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.position = HudDial.PLATE_AT
	_plate.size = HudDial.PLATE_SIZE
	var box := StyleBoxFlat.new()
	box.bg_color = HudDial.COLOR_DISC
	box.border_color = HudDial.COLOR_EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(HudDial.PLATE_RADIUS)
	_plate.add_theme_stylebox_override(&"panel", box)
	corner.add_child(_plate)
	# The mock-up's x of each (from the values' left) and its line's baseline.
	var left := HudDial.VALUES_LEFT - HudDial.PLATE_AT.x
	var base := HudDial.VALUES_BASELINE - HudDial.PLATE_AT.y
	_health_label = _plate_text("Number", PLATE_HEALTH_FONT, HudDial.COLOR_HEALTH, true, Vector2(left, base))
	_health_max_label = _plate_text("Max", PLATE_MAX_FONT, HudDial.COLOR_WORD, false, Vector2(left + 28.0, base))
	var armor_cell := Control.new()
	armor_cell.name = "ArmorCell"
	armor_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(armor_cell)
	_plate_text("Caption", PLATE_CAPTION_FONT, HudDial.COLOR_WORD, false, Vector2(left + 62.0, base - 13.0), tr(&"HUD_ARMOR").to_upper(), armor_cell)
	_armor_label = _plate_text("ArmorNumber", PLATE_ARMOR_FONT, HudDial.COLOR_ARMOR, true, Vector2(left + 62.0, base), "", armor_cell)
	_armor_row = armor_cell
	_armor_row.visible = false
	_armor_seam = _plate_seam(left + 100.0, base)
	_plate_seam(left + 156.0, base)
	_plate_text("DashCaption", PLATE_CAPTION_FONT, HudDial.COLOR_WORD, false, Vector2(left + 112.0, base - 13.0), tr(&"HUD_DASH").to_upper())
	_dash_label = _plate_text("DashNumber", PLATE_VALUE_FONT, HudDial.COLOR_DASH, true, Vector2(left + 112.0, base))
	_dash_max_label = _plate_text("DashMax", PLATE_DASH_MAX_FONT, HudDial.COLOR_WORD, false, Vector2(left + 124.0, base))


## A word or a number of the plate, its baseline at `at` (the mock-up's).
func _plate_text(node_name: String, font_size: int, color: Color, bold: bool, at: Vector2, text: String = "", parent: Node = null) -> Label:
	var label := UiStyle.label(text, font_size, color)
	label.name = node_name
	label.add_theme_constant_override(&"outline_size", 0)
	label.add_theme_font_override(&"font", HudDial.plate_font(bold, font_size <= PLATE_CAPTION_FONT))
	(parent if parent != null else _plate).add_child(label)
	HudDial.on_baseline(label, at)
	return label


## A seam between two cells: the mock-up's steel line from 18 over the baseline to 4 under.
func _plate_seam(x: float, base: float) -> Control:
	var seam := ColorRect.new()
	seam.name = "Seam"
	seam.color = HudDial.COLOR_EDGE
	seam.position = Vector2(x - 0.75, base - 18.0)
	seam.size = Vector2(1.5, 22.0)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(seam)
	return seam


## The plate's back and its two rivets (the mock-up's).
class PlatePanel:
	extends Panel

	func _draw() -> void:
		for rivet: Vector2 in HudDial.RIVETS:
			draw_circle(rivet, HudDial.RIVET_RADIUS, HudDial.COLOR_RIVET)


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

	_grab_bar = ProgressBar.new()
	_grab_bar.name = "Grab"
	_grab_bar.custom_minimum_size = GRAB_BAR_SIZE
	_grab_bar.show_percentage = false
	_grab_bar.max_value = 1.0
	_grab_bar.step = 0.0
	_grab_bar.value = 1.0
	_grab_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grab_fill := StyleBoxFlat.new()
	grab_fill.bg_color = UiStyle.COLOR_DASH
	_grab_bar.add_theme_stylebox_override(&"fill", grab_fill)
	var grab_back := StyleBoxFlat.new()
	grab_back.bg_color = UiStyle.COLOR_PIP_EMPTY
	_grab_bar.add_theme_stylebox_override(&"background", grab_back)
	var grab_row := VBoxContainer.new()
	grab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grab_row.add_child(UiStyle.label(tr(&"HUD_GRAB"), UiStyle.FONT_SMALL - 6, UiStyle.COLOR_TEXT_DIM))
	grab_row.add_child(_grab_bar)
	side.add_child(grab_row)
	_grab_row = grab_row
	_grab_row.visible = false

	_casing_row = HBoxContainer.new()
	_casing_row.name = "Casing"
	_casing_row.add_theme_constant_override(&"separation", 4)
	_casing_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_casing_row)
	# Task 8: the player tells it through Events, as he tells the casing's charges.
	_screen_mark = UiStyle.chip(tr(SCREEN_TEXT), Palette.HERO)
	_screen_mark.name = "Screen"
	_screen_mark.visible = false
	_screen_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(_screen_mark)
	Events.screen_changed.connect(set_screen)
	# §8яв.3а: the inspector's mark - its share by the health, red (a danger).
	_defect_chip = UiStyle.chip(DEFECT_TEXT % [Strings.of(Inspector.STAMP_KEY), roundi(Inspector.boost_share() * 100.0)], Palette.DANGER)
	_defect_chip.name = "Defect"
	_defect_chip.visible = false
	_defect_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_defect_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(_defect_chip)


## Pins `node` of `node_size` to the bottom-left corner (the mock-up's margin).
static func _pin_bottom_left(node: Control, node_size: Vector2) -> void:
	node.anchor_left = 0.0
	node.anchor_right = 0.0
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = PANEL_MARGIN
	node.offset_right = PANEL_MARGIN + node_size.x
	node.offset_bottom = -PANEL_MARGIN
	node.offset_top = node.offset_bottom - node_size.y


## Rules §8як.8: the drum in the dial's middle and the psychosis arc over the
## dial, a corner of their own over the same square as the dial.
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
	# §8як.8: its chambers and middle as the approved mock-up's.
	drum_widget.dial_look = true
	var side := HudDial.SIDE * HudDial.DRUM_SHARE
	drum_widget.custom_minimum_size = Vector2(side, side)
	drum_widget.size = Vector2(side, side)
	drum_widget.position = Vector2.ONE * (HudDial.SIDE - side) * 0.5
	rows.add_child(drum_widget)


## Last children, so they draw over the rest: the dark hides the HUD too, and
## the caption stays readable in the dark (a glitch always says that it is one).
func _build_glitch_layers() -> void:
	blind_overlay = BlindOverlay.new()
	blind_overlay.name = "BlindOverlay"
	add_child(blind_overlay)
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


## Rules §8у.13 (task 21): a boss's bar - `title` over it, `share` of it filled
## (red: an enemy's); hidden with a share below 0.
## Rules §8ф.9 (task 21): `shield` - the bar grey, a shield's (the roof's antennas).
## Rules §8яд (task 25, section 10): `marks` - the shares where its phases
## change, a light mark on the bar at each (none: none).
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


## Rules §8ц.8: the house's summary - an amber plate at the top under the room's
## line, ~30 px, a dark band, its lines wrapped; no caption puts it out (its own
## node, the director's house_plate signal shows and hides it).
const HOUSE_FONT := 30
const HOUSE_COLOR := Color(1.0, 0.74, 0.5)
const HOUSE_WIDTH := 1000.0
const HOUSE_TOP := 58.0
## §8ц.8 (the critic's re-check): in the shelter below the middle of the screen.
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


## Rules §8яд (task 25, section 10): the keeper that puts a health bar on every
## enemy coming into the tree (EnemyBars, EnemyHealthBar).
func _build_enemy_bars() -> void:
	enemy_bars = EnemyBars.new()
	enemy_bars.name = EnemyBars.NODE_NAME
	add_child(enemy_bars)
