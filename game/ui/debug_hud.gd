## Debug overlay (F1) for the playtest host (rules §9, §12.6): every `Tuning` value editable live («ГЛАВНОЕ»
## on top, the rest under «Все ручки»), presets, save/reset to tuning.cfg, the session line, the dash
## autotest (§8г.10) and the restarts (§8н.3). The fps/hp line shows only with the panel open.
class_name DebugHud
extends CanvasLayer

## «Выйти из игры» pressed; the game quits right after unless `quits_game` is false.
signal quit_confirmed

const PANEL_WIDTH := 330.0
## The live run «выдать карту» reads (its RunState); no class_name.
const RUN_LIVE := preload("res://run/run_live.gd")
const SPIN_WIDTH := 100.0
const LABEL_PLACEHOLDER := "метка игрока"
const SAVE_TEXT := "Сохранить"
const RESET_TEXT := "Сбросить"
const RESTART_SAME_TEXT := "Заново (тот же сид)"
const RESTART_NEW_TEXT := "Новый забег"
const QUIT_TEXT := "Выйти из игры"
const NOTE_SAVED := "сохранено: %s"
const NOTE_NOT_SAVED := "не сохранено: %s"
const NOTE_NO_FILE := "файл настроек не задан"
const NOTE_RESET := "значения по умолчанию, файл настроек удалён, новый забег"

const MAIN_TITLE := "ГЛАВНОЕ"
const ALL_TITLE := "Все ручки (%d)"
const PRESET_PLACEHOLDER := "имя пресета"
const PRESET_SAVE_TEXT := "Сохранить пресет"
const PRESET_LOAD_TEXT := "Загрузить"
const NOTE_PRESET_SAVED := "пресет «%s» сохранён: %d значений"
const NOTE_PRESET_NOT_SAVED := "пресет «%s» не сохранён: %s"
const NOTE_PRESET_NO_NAME := "у пресета нет имени"
const NOTE_PRESET_LOADED := "пресет «%s»: %d значений, новый забег"
const NOTE_PRESET_MISSING := "нет пресета «%s»"
const PRESET_EXTENSION := ".cfg"
## Rules §8г.10: the dash's autotest (DashCheck) in the room the hero is in.
const DASH_CHECK_TEXT := "Автотест рывка"
const NOTE_DASH_CHECK_RUNNING := "автотест рывка: %d/%d"
const NOTE_DASH_CHECK_NO_HERO := "автотест рывка: нет героя в комнате"
const NOTE_DASH_CHECK_BUSY := "автотест рывка уже идёт"
## F1 «Разговоры»: a condition of the run that ended (ShelterTalks.pose) and into the shelter with it (a new
## run begins there and the three speak by it); what the three have said is forgotten.
const TALK_TITLE := "Разговоры"
const TALK_ENTER_TEXT := "в убежище с условием"
const TALK_RESET_TEXT := "сбросить услышанное (трое и соседи)"
## Rules §8б.13: a card of the run's given at once (no card has a switch knob: the run holds its cards).
const CARD_GIVE_TEXT := "выдать карту"
const NOTE_CARD := "карта «%s»: ур. %d"
const NOTE_CARD_NO_RUN := "карта: нет забега"
const TALK_CONDITIONS: Array = [
	[&"first", "первая встреча"], [&"after1", "после прорыва 1"], [&"after2", "после прорыва 2"],
	[&"after3", "после прорыва 3"], [&"after4", "после прорыва 4"], [&"record", "рекорд"],
	[&"streak", "смерти подряд на месте"], [&"death_creep", "умер: крип"], [&"death_brute", "умер: громила"],
	[&"death_shooter", "умер: стрелок"], [&"death_trio", "умер: Трёхликая"], [&"death_brigade", "умер: Бригада"],
	[&"death_works", "умер: цеха (ярус 2)"], [&"death_kadrovik", "умер: Кадровик"], [&"death_breakdown", "умер: срыв психоза"], [&"death_fall", "умер: падение"],
	[&"psy_low", "психоз низкий"], [&"psy_high", "психоз высокий"], [&"psy_break", "был срыв"],
	[&"reach_t1", "дошёл: ярус 1"], [&"reach_trio", "дошёл: Трёхликая"], [&"reach_t2", "дошёл: ярус 2"],
	[&"general", "ничего особенного"],
]
## The knobs a host turns most, by group, in this order: [group, [[key, caption], ...]].
const MAIN_KEYS: Array = preload("res://ui/debug_hud_keys.gd").MAIN_KEYS
## Rules §8л.8: the actions of F1 «Мета».
const META_SCRAP := 500
const META_ADD_TEXT := "лом +500"
const META_ZERO_TEXT := "лом → 0"
const META_TIER_TEXT := "открыть ярус 2"
## The top tier for a try of the final build (tiers below with it).
const META_TIER3_TEXT := "открыть ярус 4"
const META_WIPE_TEXT := "сбросить мету"
## §8х.7: the passes without a run.
const META_PASS_TEXT := "засчитать прохождение"
const META_STAY_TEXT := "выбор: остаться"
const META_WAKE_TEXT := "выбор: очнуться"
const META_BREAKS_TEXT := "прорывы +1 (0–4)"
const META_ENDING_TEXT := "сбросить концовку"
## §8ц.5: the house's memory wiped.
const META_HOUSE_TEXT := "сбросить память дома"
## The first meeting's hints new again.
const META_HINTS_TEXT := "сбросить подсказки"
const NOTE_META := "мета: лом %d · ярус %d · прорывы %d · концовка %s · покупки: %s"
## The shelter's purchases at a preset (no scrap paid; from the shelter's door on) and back to what was
## saved before.
const META_PRESETS := preload("res://run/meta_presets.gd")
const META_PRESET_TEXT := "мета %d %%"
const META_RESTORE_TEXT := "мета: вернуть свою"

## Whether the panel is open. Static, so it survives a scene reload: a restart in
## the middle of a tuning session must not close the panel.
static var panel_open: bool = false
## Whether «Все ручки» is unfolded; static for the same reason.
static var all_open: bool = false
## Where the presets live (a test points it elsewhere).
static var presets_dir: String = "user://presets"
## «Все ручки» lists a knob only once code has read it, so knobs of later tiers would be missing early. As
## the panel first opens every knob table of the game's classes (KNOB_TABLES) is registered with the
## default the code reads it with, and those of the scripts a class preloads (no class_name of their own:
## waves/typist_gate.gd, drum/augment_knobs.gd). Not headless: the tests keep their keys unread.
const KNOB_TABLES: Array[String] = [
	"TUNING", "DEFAULTS", "TUNING_DEFAULTS", "PRESET_TUNING", "TUNING_OWN", "BASE_TUNING", "PSYCHOSIS_TUNING",
]
## Not the root's scripts (the playground's, the range's) nor the art tests'.
const KNOB_SKIP: Array[String] = ["res://tests/", "res://art_test/"]
static var _every_knob_registered: bool = false

## The groups «ГЛАВНОЕ» shows: MAIN_KEYS (a test gives a list of its own).
var main_keys: Array = MAIN_KEYS

var _panel: PanelContainer
var _rows: VBoxContainer
var _status: Label
var _spin_boxes: Dictionary[StringName, SpinBox] = {}
var _main_rows: VBoxContainer
var _main_spin_boxes: Dictionary[StringName, SpinBox] = {}
var _all_toggle: Button
var _preset_field: LineEdit
var _preset_list: OptionButton
## The condition F1's «в убежище с условием» poses; how it goes into the shelter (a new run; a test's own).
var _talk_condition: OptionButton
var _card_list: OptionButton
var shelter_restart: Callable = Callable()
var _rebuild_queued: bool = false
## Keys registered while the panel was closed: the rows are built when it opens.
## A new enemy brings a dozen keys with it, and building their rows in the
## middle of a fight costs a visible hitch.
var _rows_stale: bool = false
var _player_health: Health
## The hero's group, kept for the tick's look (engineering §11.2).
var _heroes: GroupList
## False: «Выйти из игры» only sends quit_confirmed (tests).
var quits_game: bool = true
var _label_field: LineEdit
var _note: Label
var _session_line: Label
## The tree was paused by the label field taking the keyboard.
var _paused_for_label: bool = false
## The dash's autotest running now (null: none).
var _dash_check: DashCheck
## §8н.6: the last frame's start (µs) and the frame time shown (ms).
var _last_frame_usec: int = 0
var _frame_ms: float = 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	_build_ui()
	Tuning.registered.connect(_on_tuning_registered)
	Tuning.value_changed.connect(_on_tuning_value_changed)
	_rows_stale = true
	if panel_open:
		_rebuild_rows()


func _exit_tree() -> void:
	# A restart button reloads the scene while the label is being typed.
	if _paused_for_label:
		_paused_for_label = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		toggle()


func _process(_delta: float) -> void:
	if not panel_open:
		return
	# §8н.6: the frames and a frame's time by the clock, smoothed.
	var now := Time.get_ticks_usec()
	if _last_frame_usec > 0:
		_frame_ms = lerpf(_frame_ms, float(now - _last_frame_usec) / 1000.0, 0.1)
	_last_frame_usec = now
	_status.text = "FPS %d   кадр %.1f мс   HP %s" % [Engine.get_frames_per_second(), _frame_ms, _health_text()]
	_session_line.text = RunOverlay.session_text()
	# Give the keyboard back to the game as soon as the pointer leaves the panel.
	if not is_pointer_over():
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _panel.is_ancestor_of(focused):
			focused.release_focus()


func toggle() -> void:
	set_panel_open(not panel_open)


func set_panel_open(open: bool) -> void:
	panel_open = open
	if open and not _every_knob_registered and DisplayServer.get_name() != "headless":
		register_every_knob()
	if open and _rows_stale:
		_rebuild_rows()
	if open:
		refresh_presets()
	_panel.visible = open
	# Nothing of the host's is on the player's screen while the panel is closed.
	_status.visible = open
	if open:
		_session_line.text = RunOverlay.session_text()


func is_panel_visible() -> bool:
	return _panel.visible


## Registers every knob of the game's classes (KNOB_TABLES) with its default;
## returns how many were new.
static func register_every_knob() -> int:
	_every_knob_registered = true
	var before := Tuning.keys().size()
	for table: Dictionary in knob_tables():
		for key: Variant in table:
			var value: Variant = table[key]
			if (key is StringName or key is String) and String(key).contains("/") and (value is float or value is int):
				Tuning.f(StringName(key), float(value))
	return Tuning.keys().size() - before


## The knob tables (KNOB_TABLES) the panel registers: those of every global class but KNOB_SKIP's and the root's,
## and of every script their constants name, however deep - a preload, or a script's path in a registry's row
## (ModuleDb's effects, RoomThings, TierDef's dress, EasterRooms' rooms).
static func knob_tables() -> Array[Dictionary]:
	var roots: Array[Script] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path := String(entry.get("path", ""))
		if path.is_empty() or path.get_base_dir() == "res://" or KNOB_SKIP.any(func(skip: String) -> bool: return path.begins_with(skip)):
			continue
		var script := load(path) as Script
		if script != null:
			roots.append(script)
	return _knob_tables_reached(roots)


## The knob tables of `roots` and of every script they name, each script once.
static func _knob_tables_reached(roots: Array[Script]) -> Array[Dictionary]:
	var seen: Dictionary[Script, bool] = {}
	var scripts: Array[Script] = []
	var next: Array[Script] = roots.duplicate()
	while not next.is_empty():
		var found: Array[Script] = []
		for each: Script in next:
			if seen.has(each):
				continue
			seen[each] = true
			scripts.append(each)
			for value: Variant in each.get_script_constant_map().values():
				_scripts_named(value, found)
		next = found
	var out: Array[Dictionary] = []
	for each: Script in scripts:
		var constants := each.get_script_constant_map()
		for table_name: String in KNOB_TABLES:
			var table: Variant = constants.get(table_name)
			if table is Dictionary:
				out.append(table)
	return out


## The scripts `value` names into `into`: a script, a res:// path of one, or those in an Array's items or a
## Dictionary's values.
static func _scripts_named(value: Variant, into: Array[Script]) -> void:
	if value is Script:
		into.append(value)
	elif value is String or value is StringName:
		var path := str(value)
		if path.begins_with("res://") and path.ends_with(".gd") and ResourceLoader.exists(path):
			var script := load(path) as Script
			if script != null:
				into.append(script)
	elif value is Array:
		for each: Variant in value:
			_scripts_named(each, into)
	elif value is Dictionary:
		for each: Variant in (value as Dictionary).values():
			_scripts_named(each, into)


## True while the mouse is over the open panel.
func is_pointer_over() -> bool:
	if not _panel.visible:
		return false
	return _panel.get_global_rect().has_point(_panel.get_global_mouse_position())


## The label of the player for the run log.
func set_player_label(text: String) -> void:
	RunLog.set_player_label(text)
	if _label_field != null and _label_field.text.strip_edges() != RunLog.player_label:
		_label_field.text = RunLog.player_label


func get_label_field() -> LineEdit:
	return _label_field


## True while the game stands still because the label is being typed.
func is_paused_for_label() -> bool:
	return _paused_for_label


## The game reads its keys from Input, which a focused text field does not
## stop: typing «Вася» would walk (В is the physical D) and fire the drum (а is
## F). So the game stands still while the field has the keyboard.
func _on_label_focus_entered() -> void:
	if not get_tree().paused:
		get_tree().paused = true
		_paused_for_label = true


func _on_label_focus_exited() -> void:
	if _paused_for_label:
		_paused_for_label = false
		get_tree().paused = false


func _on_label_submitted(_text: String) -> void:
	_label_field.release_focus()


## «мета 0 / 50 / 100 %» and «вернуть свою» (F1 «Мета»), [text, action] each.
func _meta_preset_actions() -> Array:
	var out: Array = []
	for percent: int in META_PRESETS.PRESETS:
		out.append([META_PRESET_TEXT % percent, func() -> void: META_PRESETS.apply(percent)])
	out.append([META_RESTORE_TEXT, func() -> void: META_PRESETS.restore()])
	return out


## §8х.7: `act` on the run's StoryDirector (none without a run).
func _story_call(act: Callable) -> void:
	var story := StoryDirector.of(get_tree())
	if story != null:
		act.call(story)


## F1 «в убежище с условием»: the last run's facts posed as `cond` (ShelterTalks.pose), a return counted if
## there was none, and a new run (it begins in the shelter: they speak by it).
func enter_shelter_with(cond: StringName) -> void:
	ShelterTalks.pose(cond)
	if not MetaStore.has_returned():
		MetaStore.add_story_return()
	_note.text = "%s: %s" % [TALK_TITLE, cond]
	if shelter_restart.is_valid():
		shelter_restart.call()
	else:
		restart_run(false)


## The run again (`same_seed`: the same run; else a new seed): the director asks
## its scene; a scene with no director (the range, the playground) reloads.
func restart_run(same_seed: bool) -> void:
	var director := get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR) as RunDirector
	if director != null:
		director.request_restart(not same_seed)
	else:
		get_tree().reload_current_scene()


## §8яе.0: «Арена Ведущего» - run/start_at_host on, a new run (the studio); the knob off in «Все ручки» takes
## the runs back to the house.
const HOST_ARENA_TEXT := "Арена Ведущего"
const HOST_ARENA_KEY := &"run/start_at_host"


func host_arena() -> void:
	Tuning.set_value(HOST_ARENA_KEY, 1.0)
	restart_run(false)


## «Выйти из игры»: the host's way out, no question.
func quit_game() -> void:
	quit_confirmed.emit()
	if quits_game:
		get_tree().quit()


## Rules §8г.10: DashCheck.COUNT random dashes in the hero's room with a crowd;
## the note shows how far it went, then the report. Returns the report
## ({"dashes", "stuck", ...}, empty when it could not run).
func run_dash_check(count: int = DashCheck.COUNT) -> Dictionary:
	if _dash_check != null:
		_note.text = NOTE_DASH_CHECK_BUSY
		return {}
	var player := get_tree().get_first_node_in_group(Groups.PLAYER) as Player
	if player == null or get_tree().get_first_node_in_group(Groups.ARENA) == null:
		_note.text = NOTE_DASH_CHECK_NO_HERO
		return {}
	_dash_check = DashCheck.new()
	_dash_check.progressed.connect(func(done: int, of: int) -> void: _note.text = NOTE_DASH_CHECK_RUNNING % [done, of])
	var report: Dictionary = await _dash_check.run(player, count)
	_dash_check = null
	_note.text = report.get("text", "")
	print(_note.text)
	return report


func is_dash_check_running() -> bool:
	return _dash_check != null


## Writes the values that differ from their defaults to the settings file; never drum/enabled
## (§12.6: the drum is switched off by hand, not by the file).
func save_settings() -> Error:
	if Tuning.config_path.is_empty():
		_note.text = NOTE_NO_FILE
		return ERR_UNCONFIGURED
	var error := Tuning.save_config("", [&"drum/enabled"])
	if error == OK:
		_note.text = NOTE_SAVED % Tuning.config_path
	else:
		_note.text = NOTE_NOT_SAVED % error_string(error)
	return error


## Every value back to its default; the settings file is removed and a new run
## begins (a run must not mix two sets of numbers).
func reset_settings() -> void:
	Tuning.reset_config()
	_note.text = NOTE_RESET
	get_tree().call_group(Groups.RUN_OVERLAY, &"start_new_run")


## The session line on top of the panel.
func session_line_text() -> String:
	return _session_line.text


## What the panel last said about saving.
func note_text() -> String:
	return _note.text


func get_spin_box(key: StringName) -> SpinBox:
	if _rows_stale:
		_rebuild_rows()
	return _spin_boxes.get(key)


## The spin box of `key` in «ГЛАВНОЕ»; null when the key is not there (or not registered yet).
func get_main_spin_box(key: StringName) -> SpinBox:
	if _rows_stale:
		_rebuild_rows()
	return _main_spin_boxes.get(key)


## The keys «ГЛАВНОЕ» shows now, in its order.
func main_keys_shown() -> Array[StringName]:
	if _rows_stale:
		_rebuild_rows()
	var out: Array[StringName] = []
	for group: Array in main_keys:
		for entry: Array in group[1]:
			if _main_spin_boxes.has(entry[0]):
				out.append(entry[0])
	return out


## Folds or unfolds «Все ручки».
func set_all_open(open: bool) -> void:
	all_open = open
	_rows.visible = open
	_update_all_toggle()


func is_all_open() -> bool:
	return _rows.visible


## The file of the preset `preset_name` (cleaned to a file name).
static func preset_path(preset_name: String) -> String:
	return presets_dir.path_join(preset_name.strip_edges().validate_filename() + PRESET_EXTENSION)


## Writes every value that differs from its default to the preset `preset_name`.
func save_preset(preset_name: String) -> Error:
	var clean := preset_name.strip_edges().validate_filename()
	if clean.is_empty():
		_note.text = NOTE_PRESET_NO_NAME
		return ERR_INVALID_PARAMETER
	var error := Tuning.save_config(preset_path(clean))
	if error == OK:
		_note.text = NOTE_PRESET_SAVED % [clean, Tuning.changed_values().size()]
	else:
		_note.text = NOTE_PRESET_NOT_SAVED % [clean, error_string(error)]
	refresh_presets()
	if _preset_list != null:
		var index := preset_names().find(clean)
		if index >= 0:
			_preset_list.select(index)
	return error


## The saved presets, by name.
static func preset_names() -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(presets_dir):
		return out
	for file in DirAccess.get_files_at(presets_dir):
		if file.ends_with(PRESET_EXTENSION):
			out.append(file.trim_suffix(PRESET_EXTENSION))
	out.sort()
	return out


## Every value back to its default, the preset's values on top, and a new run.
## Returns how many values the preset gave; -1: there is no such preset.
func load_preset(preset_name: String) -> int:
	var path := preset_path(preset_name)
	if not FileAccess.file_exists(path):
		_note.text = NOTE_PRESET_MISSING % preset_name
		return -1
	Tuning.reset_all()
	var taken := Tuning.load_config(path)
	_note.text = NOTE_PRESET_LOADED % [preset_name.strip_edges().validate_filename(), taken]
	get_tree().call_group(Groups.RUN_OVERLAY, &"start_new_run")
	return taken


## Fills the list of presets from the folder.
func refresh_presets() -> void:
	if _preset_list == null:
		return
	var chosen := _preset_list.get_item_text(_preset_list.selected) if _preset_list.selected >= 0 else ""
	_preset_list.clear()
	var names := preset_names()
	for preset_name in names:
		_preset_list.add_item(preset_name)
	var index := names.find(chosen)
	if index >= 0:
		_preset_list.select(index)


func get_preset_field() -> LineEdit:
	return _preset_field


func _load_chosen_preset() -> void:
	if _preset_list.selected >= 0:
		load_preset(_preset_list.get_item_text(_preset_list.selected))


func _save_typed_preset() -> void:
	save_preset(_preset_field.text)
	_preset_field.release_focus()


## Values that differ from their defaults, as `key = value` lines (for playtest notes).
func changed_values_text() -> String:
	var lines := PackedStringArray()
	for key in Tuning.keys():
		var value := Tuning.base(key, 0.0)
		if not is_equal_approx(value, Tuning.default_of(key)):
			lines.append("%s = %s (default %s)" % [key, snappedf(value, 0.001), Tuning.default_of(key)])
	if lines.is_empty():
		return "all values are at their defaults"
	return "\n".join(lines)


func _build_ui() -> void:
	_build_status()
	var column := _build_panel()
	_build_header(column)
	_build_host(column)
	_build_settings(column)
	_build_meta(column)
	_build_talks(column)
	_build_cards(column)
	_build_presets(column)
	_note = Label.new()
	_note.name = "Note"
	_note.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_note.modulate = Color(1.0, 1.0, 1.0, 0.7)
	column.add_child(_note)
	_build_knobs(column)


## The fps/hp line in the top right corner.
func _build_status() -> void:
	_status = Label.new()
	_status.name = "Status"
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.offset_left = -12.0
	_status.offset_right = -12.0
	_status.offset_top = 8.0
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = panel_open
	add_child(_status)


## The panel on the left and its column, returned.
func _build_panel() -> VBoxContainer:
	# Closed on the first launch so it does not cover the arena; after that it
	# keeps the state it had before the scene was reloaded.
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.visible = panel_open
	_panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_panel.offset_left = 8.0
	_panel.offset_top = 8.0
	_panel.offset_bottom = -8.0
	_panel.offset_right = 8.0 + PANEL_WIDTH
	_panel.self_modulate = Color(1.0, 1.0, 1.0, 0.9)
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	return column


## The title, the session line and the player's label.
func _build_header(column: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "TUNING  ·  F1 скрыть"
	column.add_child(title)

	_session_line = Label.new()
	_session_line.name = "Session"
	_session_line.text = RunOverlay.session_text()
	_session_line.add_theme_color_override(&"font_color", UiStyle.COLOR_ACCENT)
	column.add_child(_session_line)

	_label_field = LineEdit.new()
	_label_field.name = "PlayerLabel"
	_label_field.placeholder_text = LABEL_PLACEHOLDER
	_label_field.text = RunLog.player_label
	_label_field.text_changed.connect(set_player_label)
	_label_field.text_submitted.connect(_on_label_submitted)
	_label_field.focus_entered.connect(_on_label_focus_entered)
	_label_field.focus_exited.connect(_on_label_focus_exited)
	column.add_child(_label_field)


## §8н.3: the restarts and the way out, from the pause.
func _build_host(column: VBoxContainer) -> void:
	var host := GridContainer.new()
	host.name = "Host"
	host.columns = 2
	column.add_child(host)
	for each: Array in [["RestartSame", RESTART_SAME_TEXT, restart_run.bind(true)], ["RestartNew", RESTART_NEW_TEXT, restart_run.bind(false)], ["QuitGame", QUIT_TEXT, quit_game],
			["HostArena", HOST_ARENA_TEXT, host_arena]]:
		var host_button := _plain_button(each[1])
		host_button.name = each[0]
		host_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host_button.pressed.connect(each[2])
		host.add_child(host_button)


## Save, reset and copy the values; the dash's autotest under them.
func _build_settings(column: VBoxContainer) -> void:
	var buttons := HBoxContainer.new()
	buttons.name = "Settings"
	column.add_child(buttons)
	buttons.add_child(_named_button("Save", SAVE_TEXT, save_settings))
	buttons.add_child(_named_button("Reset", RESET_TEXT, reset_settings))
	var copy := _plain_button("Скопировать")
	copy.tooltip_text = "Изменённые значения — в буфер обмена"
	copy.pressed.connect(_copy_changed_values)
	buttons.add_child(copy)
	var dash_check := _plain_button(DASH_CHECK_TEXT)
	dash_check.name = "DashCheck"
	dash_check.tooltip_text = "%d случайных рывков в этой комнате с толпой, отчёт о застреваниях" % DashCheck.COUNT
	dash_check.pressed.connect(func() -> void: run_dash_check())
	column.add_child(dash_check)


## §8л.8: «Мета» - the scrap and the tier for a try of the purchases.
func _build_meta(column: VBoxContainer) -> void:
	var meta := GridContainer.new()
	meta.name = "Meta"
	meta.columns = 2
	column.add_child(meta)
	for action: Array in [
		[META_ADD_TEXT, func() -> void: MetaPerks.add_scrap(META_SCRAP)],
		[META_ZERO_TEXT, func() -> void: MetaPerks.zero_scrap()],
		[META_TIER_TEXT, func() -> void: MetaPerks.open_tier(2)],
		[META_TIER3_TEXT, func() -> void: MetaPerks.open_tier(4)],
		[META_WIPE_TEXT, func() -> void: MetaPerks.wipe()],
		[META_PASS_TEXT, func() -> void: _story_call(func(story: StoryDirector) -> void: story.count_pass_now())],
		[META_STAY_TEXT, func() -> void: _story_call(func(story: StoryDirector) -> void: story.choose_stay_now())],
		[META_WAKE_TEXT, func() -> void: _story_call(func(story: StoryDirector) -> void: story.choose_wake_now())],
		[META_BREAKS_TEXT, func() -> void: MetaStore.set_breakthroughs((MetaStore.breakthroughs() + 1) % (MetaStore.BREAKTHROUGHS_MAX + 1))],
		[META_ENDING_TEXT, func() -> void: MetaStore.set_ending("")],
		[META_HOUSE_TEXT, func() -> void: HouseMemory.wipe()],
		[META_HINTS_TEXT, func() -> void: FirstHints.reset_seen()],
		[TALK_RESET_TEXT, func() -> void: MetaStore.reset_talks()],
	] + _meta_preset_actions() + [preload("res://run/meta_unlock.gd").f1_action()]:
		var button := _plain_button(action[0])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act: Callable = action[1]
		button.pressed.connect(func() -> void:
			act.call()
			_note.text = NOTE_META % [MetaStore.scrap(), MetaStore.tier_reached(), MetaStore.breakthroughs(), MetaStore.ending() if not MetaStore.ending().is_empty() else "—", META_PRESETS.name_now()])
		meta.add_child(button)


## «Разговоры»: a condition and into the shelter with it.
func _build_talks(column: VBoxContainer) -> void:
	var talks := HBoxContainer.new()
	talks.name = "Talks"
	column.add_child(talks)
	_talk_condition = OptionButton.new()
	_talk_condition.name = "TalkCondition"
	_talk_condition.focus_mode = Control.FOCUS_NONE
	_talk_condition.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair: Array in TALK_CONDITIONS:
		_talk_condition.add_item(pair[1])
	_talk_condition.select(TALK_CONDITIONS.size() - 1)
	talks.add_child(_talk_condition)
	var enter := _plain_button(TALK_ENTER_TEXT)
	enter.name = "EnterShelter"
	enter.pressed.connect(func() -> void: enter_shelter_with(TALK_CONDITIONS[maxi(_talk_condition.selected, 0)][0]))
	talks.add_child(enter)


## «выдать карту»: one of the cards' registry (StyleCards) given to the run, a level up each time.
func _build_cards(column: VBoxContainer) -> void:
	var cards := HBoxContainer.new()
	cards.name = "Cards"
	column.add_child(cards)
	_card_list = OptionButton.new()
	_card_list.name = "CardList"
	_card_list.focus_mode = Control.FOCUS_NONE
	_card_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id: StringName in StyleCards.all_ids():
		_card_list.add_item(Upgrades.title_of(id))
		_card_list.set_item_metadata(_card_list.item_count - 1, id)
	cards.add_child(_card_list)
	var give := _plain_button(CARD_GIVE_TEXT)
	give.name = "GiveCard"
	give.pressed.connect(func() -> void:
		var id: StringName = _card_list.get_item_metadata(maxi(_card_list.selected, 0))
		_give_card(id))
	cards.add_child(give)


## F1 «выдать карту»: card `id` held a level higher by the run now (new at 1, never past its top), laid on the knobs
## as a choice's card is. False with no run (the range, the playground).
func _give_card(id: StringName) -> bool:
	var live := get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR) as RUN_LIVE
	if live == null or live.run == null:
		_note.text = NOTE_CARD_NO_RUN
		return false
	var top := Upgrades.TOP if Upgrades.LEVELS.has_levels(id) else 1
	live.run.upgrades[id] = mini(live.run.card_level(id) + 1, top)
	Upgrades.apply(live.run.upgrades)
	_note.text = NOTE_CARD % [Upgrades.title_of(id), live.run.card_level(id)]
	return true


## A preset saved under a typed name; one chosen from the list loaded.
func _build_presets(column: VBoxContainer) -> void:
	var save_preset_row := HBoxContainer.new()
	save_preset_row.name = "PresetSave"
	column.add_child(save_preset_row)
	_preset_field = LineEdit.new()
	_preset_field.name = "PresetName"
	_preset_field.placeholder_text = PRESET_PLACEHOLDER
	_preset_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preset_field.text_submitted.connect(func(_text: String) -> void: _save_typed_preset())
	# Typing a name must not walk the hero or fire the drum: the game stands still.
	_preset_field.focus_entered.connect(_on_label_focus_entered)
	_preset_field.focus_exited.connect(_on_label_focus_exited)
	save_preset_row.add_child(_preset_field)
	save_preset_row.add_child(_named_button("SavePreset", PRESET_SAVE_TEXT, _save_typed_preset))
	var load_preset_row := HBoxContainer.new()
	load_preset_row.name = "PresetLoad"
	column.add_child(load_preset_row)
	_preset_list = OptionButton.new()
	_preset_list.name = "Presets"
	_preset_list.focus_mode = Control.FOCUS_NONE
	_preset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_preset_row.add_child(_preset_list)
	load_preset_row.add_child(_named_button("LoadPreset", PRESET_LOAD_TEXT, _load_chosen_preset))


## The knobs: «ГЛАВНОЕ» on top, «Все ручки» folded under it, in a scroll.
func _build_knobs(column: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var knobs := VBoxContainer.new()
	knobs.name = "Knobs"
	knobs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(knobs)
	var main_title := Label.new()
	main_title.text = MAIN_TITLE
	main_title.add_theme_color_override(&"font_color", UiStyle.COLOR_ACCENT)
	knobs.add_child(main_title)
	_main_rows = VBoxContainer.new()
	_main_rows.name = "Main"
	_main_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	knobs.add_child(_main_rows)
	_all_toggle = _plain_button(ALL_TITLE % 0)
	_all_toggle.name = "AllToggle"
	_all_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_all_toggle.pressed.connect(func() -> void: set_all_open(not _rows.visible))
	knobs.add_child(_all_toggle)

	_rows = VBoxContainer.new()
	_rows.name = "All"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.visible = all_open
	knobs.add_child(_rows)


## A button that never takes the keyboard from the game.
func _plain_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	return button


## A plain button by its node's name that calls `act` when pressed.
func _named_button(node_name: String, text: String, act: Callable) -> Button:
	var button := _plain_button(text)
	button.name = node_name
	button.pressed.connect(act)
	return button


func _rebuild_rows() -> void:
	_rebuild_queued = false
	_rows_stale = false
	for box: VBoxContainer in [_rows, _main_rows]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_spin_boxes.clear()
	_main_spin_boxes.clear()
	for group: Array in main_keys:
		var header: Label = null
		for entry: Array in group[1]:
			var key: StringName = entry[0]
			if not Tuning.has_key(key):
				continue
			if header == null:
				header = Label.new()
				header.text = String(group[0])
				header.modulate = UiStyle.COLOR_ACCENT
				_main_rows.add_child(header)
			_main_rows.add_child(_make_row(key, entry[1], _main_spin_boxes))
	var group := ""
	var count := 0
	for key in Tuning.keys():
		var key_text := String(key)
		var key_group := key_text.get_slice("/", 0)
		if key_group != group:
			group = key_group
			var header := Label.new()
			header.text = group.to_upper()
			header.modulate = UiStyle.COLOR_ACCENT
			_rows.add_child(header)
		_rows.add_child(_make_row(key, key_text.trim_prefix(group + "/")))
		count += 1
	_all_toggle.set_meta(&"count", count)
	_update_all_toggle()


func _update_all_toggle() -> void:
	var count: int = _all_toggle.get_meta(&"count", 0)
	_all_toggle.text = ("▾ " if _rows.visible else "▸ ") + ALL_TITLE % count


func _make_row(key: StringName, label_text: String, boxes: Dictionary[StringName, SpinBox] = _spin_boxes) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)

	var spin := SpinBox.new()
	spin.min_value = 0.0
	spin.max_value = 1000.0
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.step = 0.01
	spin.custom_arrow_step = _arrow_step(Tuning.default_of(key))
	spin.custom_minimum_size.x = SPIN_WIDTH
	# The HUD edits base values; modifiers apply on top of them.
	spin.set_value_no_signal(Tuning.base(key, 0.0))
	spin.value_changed.connect(func(value: float) -> void: Tuning.set_value(key, value))
	row.add_child(spin)
	boxes[key] = spin
	return row


static func _arrow_step(default_value: float) -> float:
	var magnitude := absf(default_value)
	if magnitude < 1.0:
		return 0.01
	if magnitude < 10.0:
		return 0.1
	return 1.0


func _on_tuning_registered(_key: StringName) -> void:
	if not panel_open:
		_rows_stale = true
		return
	# Many keys register in the same frame at startup: rebuild once.
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild_rows.call_deferred()


func _on_tuning_value_changed(key: StringName, _value: float) -> void:
	for boxes: Dictionary in [_spin_boxes, _main_spin_boxes]:
		var spin: SpinBox = boxes.get(key)
		if spin != null:
			spin.set_value_no_signal(Tuning.base(key, 0.0))


func _health_text() -> String:
	if not is_instance_valid(_player_health):
		_player_health = null
		var player := _heroes.first()
		if player != null:
			_player_health = player.get_node_or_null(^"Health") as Health
	if _player_health == null:
		return "-"
	return "%s/%s" % [snappedf(_player_health.hp, 0.1), snappedf(_player_health.max_hp, 0.1)]


func _copy_changed_values() -> void:
	var text := changed_values_text()
	print("--- tuning ---\n", text)
	DisplayServer.clipboard_set(text)
