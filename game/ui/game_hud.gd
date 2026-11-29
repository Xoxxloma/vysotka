## In-fight HUD: health, ammo and dash charges as pips in the bottom-left corner,
## floor, wave (or cleared halls) and the hunt line at the top centre, and arrows
## at the screen edge: towards a running snitch, towards a calling loudspeaker,
## and towards the nearest enemy when none is in the frame and the hunt shows no
## arrow of its own. It only shows what it is told through its
## methods; RunOverlay feeds it from game events, nothing is polled.
##
## On a floor the player leaves instead of clearing it also has the exit line
## and the carriers under the floor number, arrows to the called lift and to the
## case of an implant, the evacuation plan in the top left corner, the line the
## house speaks with at the bottom, and the opening of the floor.
##
## The top block, the pips and the small plan turn see-through while something
## of the fight is drawn under them (BlockFader): a bullet under the text is seen.
class_name GameHud
extends Control

const EDGE_MARGIN := 28
const CAPTION_WIDTH := 110.0
## Keys only. What a hit gives back is for the player to find out.
## The part of a thing that must be in sight for it to need no arrow: the lamp
## of a loudspeaker, the middle of a body.
const SPEAKER_AIM_HEIGHT := 1.45
const BODY_AIM_HEIGHT := 1.0
const LIFT_AIM_HEIGHT := 1.0
const CASE_AIM_HEIGHT := 0.6
const CONTROLS_TEXT := "WASD — движение  ·  ЛКМ — удар  ·  ПКМ — выстрел  ·  пробел — рывок  ·  Esc — пауза"
## Added to the controls on a floor that has a plan.
const PLAN_HINT_TEXT := "  ·  Tab — план"
const LIFT_LABEL_TEXT := "ЛИФТ"
const CASE_LABEL_TEXT := "ИМПЛАНТ"
const CARRIERS_TEXT := "НОСИТЕЛИ: %d из %d"
## How far above the bottom edge the line of the house stands: clear of the controls hint.
const HOUSE_LINE_BOTTOM := 76.0

var _health: PipBar
var _ammo: PipBar
var _dash: PipBar
var _floor_label: Label
var _wave_label: Label
var _controls_label: Label
var _hunt_meter: HuntMeter
var _hunt_pointer: HuntPointer
var _runner_pointer: HuntPointer
var _enemy_pointer: EnemyPointer
var _lift_pointer: MarkPointer
var _case_pointer: MarkPointer
var _exit_meter: ExitMeter
var _carriers_label: Label
var _plan: EvacPlan
var _house_line: HouseLine
var _splash: FloorSplash
var _fader: BlockFader
## What of the hunt is on the screen now; either one silences the enemy arrow.
var _call_shown: bool = false
var _runner_shown: bool = false
## The two things the line under the floor can say; halls win when the floor has any.
var _wave_text: String = ""
var _halls_text: String = ""
## Rounds shown before the latest update; -1 until the first one.
var _last_ammo: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_resources()
	_build_floor_line()
	_build_controls_hint()
	_plan = EvacPlan.new()
	_plan.name = "EvacPlan"
	add_child(_plan)
	_build_house_line()
	_enemy_pointer = EnemyPointer.new()
	_enemy_pointer.name = "EnemyPointer"
	_enemy_pointer.aim_height = BODY_AIM_HEIGHT
	add_child(_enemy_pointer)
	_hunt_pointer = HuntPointer.new()
	_hunt_pointer.name = "HuntPointer"
	_hunt_pointer.aim_height = SPEAKER_AIM_HEIGHT
	add_child(_hunt_pointer)
	_runner_pointer = HuntPointer.new()
	_runner_pointer.name = "RunnerPointer"
	_runner_pointer.label_text = HuntPointer.RUNNER_LABEL_TEXT
	_runner_pointer.aim_height = BODY_AIM_HEIGHT
	add_child(_runner_pointer)
	_lift_pointer = _add_mark_pointer("LiftPointer", LIFT_LABEL_TEXT, UiStyle.COLOR_EXIT, LIFT_AIM_HEIGHT)
	_case_pointer = _add_mark_pointer("CasePointer", CASE_LABEL_TEXT, UiStyle.COLOR_IMPLANT, CASE_AIM_HEIGHT)
	# The arrows step aside from the HUD blocks instead of lying on them.
	for pointer: EdgePointer in [_enemy_pointer, _hunt_pointer, _runner_pointer, _lift_pointer, _case_pointer]:
		pointer.add_keep_out(get_node(^"FloorLine") as Control)
		pointer.add_keep_out(get_node(^"Resources") as Control)
		pointer.add_keep_out(_controls_label)
		pointer.add_keep_out(_house_line)
		pointer.add_keep_out(_plan.get_node(^"Frame") as Control)
	_fader = BlockFader.new()
	_fader.name = "BlockFader"
	add_child(_fader)
	_fader.add_block(get_node(^"FloorLine") as Control)
	_fader.add_block(get_node(^"Resources") as Control)
	# The large plan is opened on purpose and stays solid.
	_fader.add_block(_plan.get_node(^"Frame") as Control, _plan, &"is_big")
	# The opening of a floor lies over everything else of the HUD.
	_splash = FloorSplash.new()
	_splash.name = "FloorSplash"
	add_child(_splash)


func set_health(hp: float, max_hp: float) -> void:
	var pips := ceili(hp - 0.001)
	_health.set_values(pips, ceili(max_hp - 0.001))
	# The last pip changes colour and stays a pip: shape and count carry the meaning.
	_health.set_color(UiStyle.COLOR_HEALTH_LOW if pips <= 1 else UiStyle.COLOR_HEALTH)


## A round that comes back pops its pip: the eye catches it without reading a number.
func set_ammo(current: int, maximum: int) -> void:
	_ammo.set_values(current, maximum)
	if _last_ammo >= 0 and _ammo.current > _last_ammo:
		_ammo.flash_gain(_last_ammo, _ammo.current)
	_last_ammo = _ammo.current


## The trigger was pulled on an empty magazine.
func show_ammo_empty() -> void:
	_ammo.alert()


func set_controls_hint_visible(shown: bool) -> void:
	_controls_label.visible = shown


## True: the controls also name the key of the plan.
func set_plan_hint(shown: bool) -> void:
	_controls_label.text = CONTROLS_TEXT + (PLAN_HINT_TEXT if shown else "")


func is_controls_hint_visible() -> bool:
	return _controls_label.visible


func get_controls_text() -> String:
	return _controls_label.text


func set_dash_charges(current: int, maximum: int) -> void:
	_dash.set_values(current, maximum)


func set_floor(number: int, is_boss: bool) -> void:
	_floor_label.text = "ЭТАЖ %d" % number
	if is_boss:
		_floor_label.text += " · УПРАВДОМ"
	_halls_text = ""
	set_wave(0, 0)


## `index` starts at 0; a floor with a single wave shows no wave line.
func set_wave(index: int, total: int) -> void:
	_wave_text = "волна %d из %d" % [index + 1, total] if total > 1 else ""
	_refresh_wave_line()


## A floor of halls with a garrison in each: `cleared` of `total` have nobody left.
## Shown instead of the wave line; `total` 0 means the floor has no halls.
func set_halls(cleared: int, total: int) -> void:
	_halls_text = "залы %d из %d" % [clampi(cleared, 0, total), total] if total > 0 else ""
	_refresh_wave_line()


func get_enemy_pointer() -> EnemyPointer:
	return _enemy_pointer


## Carriers of implants on this floor: `done` of `total` are dead. `total` 0 hides the line.
func set_carriers(done: int, total: int) -> void:
	_carriers_label.visible = total > 0
	_carriers_label.text = CARRIERS_TEXT % [clampi(done, 0, total), total] if total > 0 else ""


func get_carriers_text() -> String:
	return _carriers_label.text if _carriers_label.visible else ""


## An arrow points at the lift while it is outside the frame; null removes it.
func point_at_lift(lift: Node3D) -> void:
	if lift == null:
		_lift_pointer.clear()
	else:
		_lift_pointer.track(lift)


## An arrow points at the case of an implant while it is outside the frame; null removes it.
func point_at_case(case: Node3D) -> void:
	if case == null:
		_case_pointer.clear()
	else:
		_case_pointer.track(case)


## The house says `text`: one line at the bottom, instead of the one before.
func say(text: String) -> void:
	_house_line.say(text)


func get_exit_meter() -> ExitMeter:
	return _exit_meter


func get_lift_pointer() -> MarkPointer:
	return _lift_pointer


func get_case_pointer() -> MarkPointer:
	return _case_pointer


func get_plan() -> EvacPlan:
	return _plan


func get_house_line() -> HouseLine:
	return _house_line


func get_splash() -> FloorSplash:
	return _splash


func get_fader() -> BlockFader:
	return _fader


## `level` is 0..1: how close the next call for reinforcements is. 0 hides the line.
func set_hunt_level(level: float) -> void:
	_hunt_meter.set_level(level)


## A loudspeaker started calling: the hunt line counts `duration_sec` down and an
## arrow points at the speaker while it is outside the frame.
func start_hunt_call(speaker: Node3D, duration_sec: float) -> void:
	_hunt_meter.start_call(duration_sec)
	_hunt_pointer.track(speaker)
	_call_shown = true
	_refresh_enemy_arrow()


## The call is over, whichever way: the countdown and the arrow go away.
func end_hunt_call() -> void:
	_hunt_meter.end_call()
	_hunt_pointer.clear()
	_call_shown = false
	_refresh_enemy_arrow()


## A snitch runs to a loudspeaker: the hunt line says so and an arrow points at
## the snitch while it is outside the frame.
func start_hunt_runner(runner: Node3D) -> void:
	_hunt_meter.set_runner(true)
	_runner_pointer.track(runner)
	_runner_shown = true
	_refresh_enemy_arrow()


## The snitch no longer runs: it reached its loudspeaker, or it is dead.
func end_hunt_runner() -> void:
	_hunt_meter.set_runner(false)
	_runner_pointer.clear()
	_runner_shown = false
	_refresh_enemy_arrow()


## The hunt on this floor is over: nothing about it stays on the screen.
func clear_hunt() -> void:
	_hunt_meter.reset()
	_hunt_pointer.clear()
	_runner_pointer.clear()
	_call_shown = false
	_runner_shown = false
	_refresh_enemy_arrow()


func get_runner_pointer() -> HuntPointer:
	return _runner_pointer


func get_hunt_meter() -> HuntMeter:
	return _hunt_meter


func get_hunt_pointer() -> HuntPointer:
	return _hunt_pointer


func get_health_bar() -> PipBar:
	return _health


func get_ammo_bar() -> PipBar:
	return _ammo


func get_dash_bar() -> PipBar:
	return _dash


func get_floor_text() -> String:
	return _floor_label.text


func get_wave_text() -> String:
	return _wave_label.text


## The arrow to the nearest enemy gives way to the arrows of the hunt.
func _refresh_enemy_arrow() -> void:
	_enemy_pointer.set_suppressed(_call_shown or _runner_shown)


func _refresh_wave_line() -> void:
	_wave_label.text = _halls_text if not _halls_text.is_empty() else _wave_text
	# An empty line takes no room: the block covers as little of the floor as it can.
	_wave_label.visible = not _wave_label.text.is_empty()


func _build_resources() -> void:
	var corner := UiStyle.margin(EDGE_MARGIN)
	corner.name = "Resources"
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(corner)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 10)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_child(rows)

	_dash = _add_row(rows, "РЫВОК", PipBar.Shape.DIAMOND, Vector2(24.0, 24.0), UiStyle.COLOR_DASH)
	_ammo = _add_row(rows, "ПАТРОНЫ", PipBar.Shape.SLIM, Vector2(11.0, 28.0), UiStyle.COLOR_AMMO)
	_health = _add_row(rows, "ЗДОРОВЬЕ", PipBar.Shape.BLOCK, Vector2(26.0, 30.0), UiStyle.COLOR_HEALTH)


func _add_row(rows: VBoxContainer, caption: String, shape: PipBar.Shape, pip_size: Vector2, color: Color) -> PipBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(row)

	var label := UiStyle.label(caption, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	label.custom_minimum_size.x = CAPTION_WIDTH
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)

	var bar := PipBar.new()
	bar.shape = shape
	bar.pip_size = pip_size
	bar.color_full = color
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	return bar


func _build_floor_line() -> void:
	var column := VBoxContainer.new()
	column.name = "FloorLine"
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.offset_top = 14.0
	column.add_theme_constant_override(&"separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	_floor_label = UiStyle.label("", UiStyle.FONT_HEADING)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_floor_label)
	_wave_label = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_wave_label)
	# The exit and the carriers share one row: every row of the block hides floor.
	var row := HBoxContainer.new()
	row.name = "ExitRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_exit_meter = ExitMeter.new()
	_exit_meter.name = "ExitMeter"
	row.add_child(_exit_meter)
	_carriers_label = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_IMPLANT)
	_carriers_label.name = "Carriers"
	_carriers_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_carriers_label.custom_minimum_size.y = 28.0
	_carriers_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_carriers_label.visible = false
	row.add_child(_carriers_label)
	_hunt_meter = HuntMeter.new()
	_hunt_meter.name = "HuntMeter"
	column.add_child(_hunt_meter)


func _add_mark_pointer(pointer_name: String, text: String, color: Color, aim: float) -> MarkPointer:
	var pointer := MarkPointer.new()
	pointer.name = pointer_name
	pointer.label_text = text
	pointer.color = color
	pointer.aim_height = aim
	add_child(pointer)
	return pointer


func _build_house_line() -> void:
	_house_line = HouseLine.new()
	_house_line.name = "HouseLine"
	_house_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_house_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_house_line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_house_line.offset_top = -HOUSE_LINE_BOTTOM
	_house_line.offset_bottom = -HOUSE_LINE_BOTTOM
	add_child(_house_line)


func _build_controls_hint() -> void:
	_controls_label = UiStyle.label(CONTROLS_TEXT, UiStyle.FONT_BODY)
	_controls_label.name = "ControlsHint"
	# Bottom right: the bottom left belongs to the pips, which grow with implants.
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
