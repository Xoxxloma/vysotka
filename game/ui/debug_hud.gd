## Debug overlay (F1): every value registered in `Tuning` is editable live,
## plus a status line with fps and player hp.
##
## For the playtest host (rules, sections 9 and 12.6): the session line on top
## (label · session · time since the session began, RunOverlay.session_text()),
## the label of the player (it goes into the run log and is kept between
## launches), four session buttons that set the drum knobs and start a new run,
## "Сохранить" (the changed values go to tuning.cfg, the session knobs never) and
## "Сбросить" (defaults except the session, the file removed, a new run).
## The fps / hp line shows only with the panel open: the player sees nothing.
##
## The knobs (autonomous run 1, item 1): on top «ГЛАВНОЕ», the ones a host turns
## most, by group (MAIN_KEYS; a key not registered yet has no row — some come
## later with their owners), below them every knob, folded under «Все ручки».
## Presets of values: a name and «Сохранить пресет» write every value that differs
## from its default to presets_dir/<name>.cfg; the list and «Загрузить» put every
## value back to its default, apply the preset's and start a new run.
## «Автотест рывка» (rules §8г.10): DashCheck in the room the hero is in, the
## report in the note under the buttons.
## Rules §8н.3 (task 19): the host's tools that left the pause - «Заново (тот же
## сид)», «Новый забег» and «Выйти из игры» (at once: the player leaves the game
## from the main menu) - under the session's line.
class_name DebugHud
extends CanvasLayer

## «Выйти из игры» pressed; the game quits right after unless `quits_game` is false.
signal quit_confirmed

const PANEL_WIDTH := 330.0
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
## The session buttons, in the order of the rules: preset of RunOverlay -> caption.
const SESSION_BUTTONS: Dictionary[StringName, String] = {
	RunOverlay.SESSION_NO_DRUM: "Без барабана",
	RunOverlay.SESSION_ROULETTE: "Рулетка",
	RunOverlay.SESSION_REVOLVER: "Наган",
	RunOverlay.SESSION_REVOLVER_PEEK: "Наган + подсматривание",
}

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
## Task 27 §3: F1 «Разговоры» - a condition of the run that ended
## (ShelterTalks.pose) and into the shelter with it (a new run begins there: as
## he comes in, the three speak by it); what the three have said forgotten.
const TALK_TITLE := "Разговоры"
const TALK_ENTER_TEXT := "в убежище с условием"
const TALK_RESET_TEXT := "сбросить услышанное (трое и соседи)"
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
const MAIN_KEYS: Array = [
	["Разговоры", [[&"talk/hero_answers", "Рыжий отвечает (1 да, 0 нет)"],
		[&"event/meeting_talks", "соседи: разговор при первой встрече (0 — сразу приветствие)"],
		[&"event/tour", "обход соседей: только их комнаты по кругу, без врагов (1 — с нового забега)"]]],
	["Громила", [
		[&"brute/speed", "скорость"], [&"brute/slam_close", "круг вблизи (0 выкл.)"],
		[&"brute/telegraph", "круг: замах"], [&"brute/recovery", "круг: пауза"],
		[&"brute/piston_windup", "поршень: замах"], [&"brute/piston_stuck", "поршень: застрял"],
		[&"brute/charge_windup", "рывок: подготовка"], [&"brute/charge_cooldown", "рывок: перезарядка"],
		[&"brute/charge_speed", "рывок: скорость"],
		[&"brute/grab_windup", "захват героя: подготовка"], [&"brute/grab_range", "захват героя: дальность"],
		[&"brute/grab_hold", "захват героя: держит"], [&"brute/grab_damage_frac", "захват героя: доля урона"],
	]],
	["Волны", [
		[&"level/waves_set", "набор волн"], [&"level/rooms", "комнат на ярус"], [&"wave/count_scale", "множитель врагов"],
	]],
	["Крип", [[&"creep/hp", "здоровье"]]],
	["Герой", [
		[&"player/max_hp", "здоровье"], [&"grab/cooldown", "перезарядка захвата"],
		[&"player/dash_cooldown", "перезарядка рывка"],
	]],
	["Барабан", [
		[&"drum/preset", "пресет"], [&"drum/cooldown", "перезарядка"], [&"drum/empty_mode", "пустая камора"],
		[&"drum/skip_lock", "пропуск: пауза героя"], [&"drum/spin_cooldown", "прокрутка: перезарядка"],
		[&"drum/peek", "подсматривание"], [&"drum/misfire_per_strong", "осечка за сильный модуль"],
		[&"drum/arm_scale", "барабан на руке: размер"], [&"drum/arm_glow", "барабан на руке: свет камор"],
		[&"psychosis/overclock_shot", "разгон: психоз за выстрел"], [&"psychosis/floor_max", "потолок кобальта"], [&"psychosis/break_silent", "в срыве барабан молчит"], [&"overclock/damage", "разгон: урон"],
		[&"overclock/area", "разгон: площадь"], [&"aug/overclock_t1", "разгон: шанс ярус 1"], [&"aug/overclock_t2", "разгон: шанс ярус 2"], [&"drum/q_misfire_cost", "храповик: осечка через Q"],
	]],
	["Телеграфы", [
		[&"telegraph/fill_alpha", "заливка зон атак"], [&"fx/stun_mark", "отметка оглушения: 0 нет, 1 искры, 2 кольцо"],
	]],
	["Ярус", [
		[&"run/structure", "структура: 1 ярус, 0 два уровня"], [&"run/max_minutes", "ярус не дольше, мин"],
		[&"tier/skirmishes", "стычек"], [&"tier/fights", "боёв"], [&"tier/hordes", "накатов"],
		[&"tier/elites", "элиток"], [&"tier/forks", "развилок"], [&"tier/rest_heal", "отдых: лечение"],
		[&"tier/count_scale", "крипов ×"], [&"path/stairs_enemies", "лестница: крипов ×"],
		[&"path/vent_enemies", "вентиляция: крипов ×"], [&"run/start_tier", "старт: ярус"], [&"run/start_draws", "старт: карт сразу"], [&"run/start_augments", "старт: модулей сразу"],
		[&"reward/heal", "награда: лечение"], [&"reward/scrap", "награда: лом"],
		[&"reward/max_hp", "награда: +здоровье"], [&"reward/punch", "награда: +кулаки (доля)"],
		[&"reward/psychosis", "награда: −психоз"], [&"reward/drum_cooldown", "награда: −перезарядка (доля)"],
		# §8ян.7: the caps at upgrade/power 1 - in the run × and ÷ the power.
		[&"reward/punch_max", "кулаки: потолок при силе 1"],
		[&"reward/drum_cooldown_min", "перезарядка: не меньше при силе 1, с"],
		[&"reward/psychosis_from", "−психоз в выборе от"], [&"reward/module_scrap", "лом за лишний модуль"],
		[&"path/stairs_scrap", "лестница: лом ×"], [&"path/vent_rewards", "вентиляция: награды ×"],
	]],
	["Разрушаемость", [
		[&"break/cover_hits", "укрытие: тяжёлых ударов"], [&"break/throw_bonus", "бросок в укрытие: урон ×"],
		[&"break/throw_stun", "бросок в укрытие: оглушение"], [&"break/debris_sec", "обломки: секунд"],
		[&"break/debris_max", "обломки: не больше"],
	]],
	# Rules §8л.8 (task 17): the lasting purchases - the switches and the effects.
	["Мета", [
		[&"meta/perks", "постоянные покупки (0 — прежние)"], [&"meta/enabled", "купленное действует"],
		[&"meta/unlock_stage", "этап карт и дома (−1 — по сохранению)"], [&"level/risk_step", "риск и лестница: карта выше на"],
		[&"meta/health/hp", "здоровье: + за ступень"], [&"meta/rest/heal", "отдых: + за ступень"],
		[&"meta/guard/cut_1", "защита: ступень 1"], [&"meta/guard/cut_2", "защита: ступень 2"],
		[&"meta/guard/cut_3", "защита: ступень 3"], [&"meta/stabilizer/cut", "стабилизатор: доля за ступень"],
		[&"meta/purge/share", "сброс: доля психоза"], [&"meta/threshold/shift", "порог: + за ступень"],
		[&"meta/profit/add40_1", "навар 1: + к ×40+"], [&"meta/profit/add70_1", "навар 1: + к ×70+"], [&"meta/profit/add40_2", "навар 2: + к ×40+"], [&"meta/profit/add70_2", "навар 2: + к ×70+"],
		[&"meta/fists/damage_1", "кулаки: ступень 1"], [&"meta/fists/damage_2", "кулаки: ступень 2"],
		[&"meta/fists/damage_3", "кулаки: ступень 3"],
		[&"meta/drive/speed_1", "привод: ступень 1"], [&"meta/drive/speed_2", "привод: ступень 2"],
		[&"meta/drive/speed_3", "привод: ступень 3"],
		[&"meta/cock/cut_1", "взвод: ступень 1, с"], [&"meta/cock/cut_2", "взвод: ступень 2, с"],
		[&"meta/cock/cut_3", "взвод: ступень 3, с"], [&"meta/long_dash/length", "длинный рывок: доля"],
		[&"meta/dash_charge/charges", "второй заряд: зарядов"],
		# Rules §8м (task 18).
		[&"meta/price_scale", "цены: множитель"],
		[&"meta/armor/points_1", "броня: ступень 1"], [&"meta/armor/points_2", "броня: ступень 2"],
		[&"meta/armor/points_3", "броня: ступень 3"], [&"meta/armor/points_4", "броня: ступень 4"],
		[&"meta/servo/speed", "сервопривод: доля за ступень"],
		[&"meta/pneumo/pause", "пневмоудар: пауза − за ступень, с"], [&"meta/pneumo/damage", "пневмоудар: урон + за ступень"],
		[&"meta/series/arc", "серия: дуга третьего удара, °"],
		[&"meta/trail/sec", "шлейф: замедление, с"], [&"meta/trail/slow", "шлейф: скорость ×"],
		[&"meta/trail/immune", "шлейф: без новой полосы после, с"],
		[&"meta/trail/life", "шлейф: живёт, с"], [&"meta/trail/width", "шлейф: ширина, м"],
		[&"meta/feed/kills", "подпитка: каждый N-й враг"], [&"meta/feed/heal", "подпитка: здоровья за ступень"],
		[&"notebook/active", "тетрадь: заданий активно"],
		[&"perk/teacher/konspekt_sec", "конспект: секунд"], [&"perk/teacher/konspekt_slow", "конспект: скорость ×"],
		[&"perk/teacher/shpargalka_charges", "техника безопасности: зарядов"],
		[&"perk/teacher/dezhurny_sec", "разминка: секунд"], [&"perk/teacher/dezhurny_cut", "разминка: доля урона"],
	]],
	["Мета: цены", [
		[&"meta/health/price_1", "здоровье 1"], [&"meta/health/price_2", "здоровье 2"], [&"meta/health/price_3", "здоровье 3"],
		[&"meta/health/price_4", "здоровье 4"], [&"meta/health/price_5", "здоровье 5"],
		[&"meta/rest/price_1", "отдых 1"], [&"meta/rest/price_2", "отдых 2"], [&"meta/rest/price_3", "отдых 3"],
		[&"meta/guard/price_1", "защита 1"], [&"meta/guard/price_2", "защита 2"], [&"meta/guard/price_3", "защита 3"],
		[&"meta/stabilizer/price_1", "стабилизатор 1"], [&"meta/stabilizer/price_2", "стабилизатор 2"],
		[&"meta/stabilizer/price_3", "стабилизатор 3"], [&"meta/purge/price_1", "сброс"],
		[&"meta/threshold/price_1", "порог 1"], [&"meta/threshold/price_2", "порог 2"],
		[&"meta/profit/price_1", "навар 1"], [&"meta/profit/price_2", "навар 2"],
		[&"meta/fists/price_1", "кулаки 1"], [&"meta/fists/price_2", "кулаки 2"], [&"meta/fists/price_3", "кулаки 3"],
		[&"meta/drive/price_1", "привод 1"], [&"meta/drive/price_2", "привод 2"], [&"meta/drive/price_3", "привод 3"],
		[&"meta/cock/price_1", "взвод 1"], [&"meta/cock/price_2", "взвод 2"], [&"meta/cock/price_3", "взвод 3"],
		[&"meta/mod_arson/price_1", "модуль «Керогаз»"], [&"meta/long_dash/price_1", "длинный рывок 1"],
		[&"meta/long_dash/price_2", "длинный рывок 2"], [&"meta/mod_casing/price_1", "модуль «Панцирь»"],
		[&"meta/ratchet/price_1", "храповик"],
		[&"meta/mod_chain/price_1", "модуль «Разрядник»"], [&"meta/dash_charge/price_1", "второй заряд рывка"],
		[&"meta/notebook/price_1", "тетрадь 1"], [&"meta/notebook/price_2", "тетрадь 2"],
		[&"meta/scouting/price_1", "разведка путей"], [&"meta/reroll/price_1", "переброс 1"],
		[&"meta/reroll/price_2", "переброс 2"], [&"meta/head_start/price_1", "фора 1"], [&"meta/head_start/price_2", "фора 2"],
		[&"meta/feed/price_1", "подпитка 1"], [&"meta/feed/price_2", "подпитка 2"],
		[&"meta/armor/price_1", "броня 1"], [&"meta/armor/price_2", "броня 2"], [&"meta/armor/price_3", "броня 3"],
		[&"meta/armor/price_4", "броня 4"],
		[&"meta/servo/price_1", "сервопривод 1"], [&"meta/servo/price_2", "сервопривод 2"], [&"meta/servo/price_3", "сервопривод 3"],
		[&"meta/pneumo/price_1", "пневмоудар 1"], [&"meta/pneumo/price_2", "пневмоудар 2"],
		[&"meta/reorder/price_1", "перестановка"], [&"meta/series/price_1", "серия"], [&"meta/trail/price_1", "шлейф"],
	]],
]
## Rules §8л.8: the actions of F1 «Мета».
const META_SCRAP := 500
const META_ADD_TEXT := "лом +500"
const META_ZERO_TEXT := "лом → 0"
const META_TIER_TEXT := "открыть ярус 2"
## The final build's check (the lead): the top tier for a try of it (105.4: tier 4, tiers below with it).
const META_TIER3_TEXT := "открыть ярус 4"
const META_WIPE_TEXT := "сбросить мету"
## Rules §8х.7 (task 21, idea 7): the passes without a run.
const META_PASS_TEXT := "засчитать прохождение"
const META_STAY_TEXT := "выбор: остаться"
const META_WAKE_TEXT := "выбор: очнуться"
const META_BREAKS_TEXT := "прорывы +1 (0–4)"
const META_ENDING_TEXT := "сбросить концовку"
## Rules §8ц.5 (task 21): the house's memory wiped.
const META_HOUSE_TEXT := "сбросить память дома"
## Plan 26, А9: the first meeting's hints new again.
const META_HINTS_TEXT := "сбросить подсказки"
const NOTE_META := "мета: лом %d · ярус %d · прорывы %d · концовка %s · покупки: %s"
## Task 36.1а (the author's tasks/36.md): the shelter's purchases at a preset (no
## scrap paid; from the shelter's door on) and back to what was saved before.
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
## The final build's check (the lead): «Все ручки» lists a knob once code has
## read it, so the knobs of what has not come yet (tier 2's fixer, the fused,
## the Brigade, the roof...) were missing from F1 on tier 1. As the panel first
## opens every table of knobs of the game's classes (KNOB_TABLES; their keys
## with a "/", their defaults the ones the code reads them with - no key has two)
## is registered. Not headless: the tests keep their keys unread.
const KNOB_TABLES: Array[String] = ["TUNING", "DEFAULTS", "TUNING_DEFAULTS", "PRESET_TUNING", "TUNING_OWN", "BASE_TUNING"]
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
## Task 27 §3: the condition F1's «в убежище с условием» poses; how it goes into
## the shelter (a new run; a test's own).
var _talk_condition: OptionButton
var shelter_restart: Callable = Callable()
var _rebuild_queued: bool = false
## Keys registered while the panel was closed: the rows are built when it opens.
## A new enemy brings a dozen keys with it, and building their rows in the
## middle of a fight costs a visible hitch.
var _rows_stale: bool = false
var _player_health: Health
## False: «Выйти из игры» only sends quit_confirmed (tests).
var quits_game: bool = true
var _label_field: LineEdit
var _note: Label
var _session_buttons: Dictionary[StringName, Button] = {}
var _preset_buttons: Dictionary[int, Button] = {}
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
	_build_ui()
	Tuning.registered.connect(_on_tuning_registered)
	Tuning.value_changed.connect(_on_tuning_value_changed)
	_rows_stale = true
	if panel_open:
		_rebuild_rows()


func _exit_tree() -> void:
	# A session button reloads the scene while the label is being typed.
	if _paused_for_label:
		_paused_for_label = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		toggle()


func _process(_delta: float) -> void:
	if not panel_open:
		return
	# Rules §8н.6 (task 19): the frames and a frame's time by the clock, smoothed.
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
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path := String(entry.get("path", ""))
		if path.is_empty() or path.get_base_dir() == "res://" or KNOB_SKIP.any(func(skip: String) -> bool: return path.begins_with(skip)):
			continue
		var script := load(path) as Script
		if script == null:
			continue
		var constants := script.get_script_constant_map()
		for table_name in KNOB_TABLES:
			var table: Variant = constants.get(table_name)
			if not table is Dictionary:
				continue
			for key: Variant in table:
				var value: Variant = table[key]
				if (key is StringName or key is String) and String(key).contains("/") and (value is float or value is int):
					Tuning.f(StringName(key), float(value))
	return Tuning.keys().size() - before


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


## The button of a session preset (RunOverlay.SESSION_*).
func get_session_button(preset: StringName) -> Button:
	return _session_buttons.get(preset)


## Task 36.1а: «мета 0 / 50 / 100 %» and «вернуть свою» (F1 «Мета»), [text, action] each.
func _meta_preset_actions() -> Array:
	var out: Array = []
	for percent: int in META_PRESETS.PRESETS:
		out.append([META_PRESET_TEXT % percent, func() -> void: META_PRESETS.apply(percent)])
	out.append([META_RESTORE_TEXT, func() -> void: META_PRESETS.restore()])
	return out


## Rules §8х.7: `method` of the run's StoryDirector (none without a run).
func _story_call(method: StringName) -> void:
	var director := get_tree().get_first_node_in_group(&"run_director")
	var story: Variant = director.call(&"story") if director != null and director.has_method(&"story") else null
	if story is StoryDirector:
		(story as StoryDirector).call(method)


## Task 27 §3: F1 «в убежище с условием» - the last run's facts posed as `cond`
## (ShelterTalks.pose), a return counted if there was none (the three there),
## and a new run (it begins in the shelter: they speak by it).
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
	var director := get_tree().get_first_node_in_group(&"run_director")
	if director != null and director.has_method(&"request_restart"):
		director.call(&"request_restart", not same_seed)
	else:
		get_tree().reload_current_scene()


## Rules §8яе.0 (plan 26, step 11): «Арена Ведущего» - run/start_at_host on, a new
## run (the studio); the knob off in «Все ручки» takes the runs back to the house.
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


## Sets the drum knobs of `preset` and starts a new run: RunOverlay does both.
func start_session(preset: StringName) -> void:
	get_tree().call_group(RunOverlay.GROUP, &"apply_session", preset)


## Rules §8г.10: DashCheck.COUNT random dashes in the hero's room with a crowd;
## the note shows how far it went, then the report. Returns the report
## ({"dashes", "stuck", ...}, empty when it could not run).
func run_dash_check(count: int = DashCheck.COUNT) -> Dictionary:
	if _dash_check != null:
		_note.text = NOTE_DASH_CHECK_BUSY
		return {}
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or get_tree().get_first_node_in_group(Arena.GROUP) == null:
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


## The button of a drum preset (rules §3а, DrumPresets).
func get_preset_button(preset: int) -> Button:
	return _preset_buttons.get(preset)


## Sets the drum preset and starts a new run: RunOverlay does both.
func start_preset(preset: int) -> void:
	get_tree().call_group(RunOverlay.GROUP, &"apply_preset", preset)


## Writes the values that differ from their defaults to the settings file. The
## session knobs are left out: a session is chosen by its button, not by the file.
func save_settings() -> Error:
	if Tuning.config_path.is_empty():
		_note.text = NOTE_NO_FILE
		return ERR_UNCONFIGURED
	var error := Tuning.save_config("", RunOverlay.SESSION_KEYS)
	if error == OK:
		_note.text = NOTE_SAVED % Tuning.config_path
	else:
		_note.text = NOTE_NOT_SAVED % error_string(error)
	return error


## Every value back to its default except the session knobs; the settings file
## is removed and a new run of the same session begins (a run must not mix two
## sets of numbers).
func reset_settings() -> void:
	Tuning.reset_config("", RunOverlay.SESSION_KEYS)
	_note.text = NOTE_RESET
	get_tree().call_group(RunOverlay.GROUP, &"start_new_run")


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
	var drum_preset := Tuning.base(RunOverlay.PRESET_KEY, DrumController.TUNING[RunOverlay.PRESET_KEY])
	Tuning.reset_all()
	var taken := Tuning.load_config(path)
	# Its numbers are the host's: the drum preset in it puts none of its own over them.
	DrumController.numbers_of = DrumPresets.of(Tuning.base(RunOverlay.PRESET_KEY, DrumController.TUNING[RunOverlay.PRESET_KEY]))
	_note.text = NOTE_PRESET_LOADED % [preset_name.strip_edges().validate_filename(), taken]
	# A new drum preset has started its new run already (RunOverlay): one run, not two.
	if is_equal_approx(drum_preset, Tuning.base(RunOverlay.PRESET_KEY, DrumController.TUNING[RunOverlay.PRESET_KEY])):
		get_tree().call_group(RunOverlay.GROUP, &"start_new_run")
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

	# Rules §8н.3: the restarts and the way out, from the pause.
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

	# Rules §3а: the drum presets in place of the sessions; the old sessions below them.
	var presets := GridContainer.new()
	presets.name = "DrumPresets"
	presets.columns = 2
	column.add_child(presets)
	for preset in range(DrumPresets.FIRST, DrumPresets.LAST + 1):
		var button := _plain_button(DrumPresets.title(preset))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(start_preset.bind(preset))
		presets.add_child(button)
		_preset_buttons[preset] = button
	var old := Label.new()
	old.text = "барабан как раньше:"
	old.modulate = Color(1.0, 1.0, 1.0, 0.6)
	column.add_child(old)
	var sessions := GridContainer.new()
	sessions.name = "Sessions"
	sessions.columns = 2
	column.add_child(sessions)
	for preset: StringName in SESSION_BUTTONS:
		var session := _plain_button(SESSION_BUTTONS[preset])
		session.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		session.pressed.connect(start_session.bind(preset))
		sessions.add_child(session)
		_session_buttons[preset] = session

	var buttons := HBoxContainer.new()
	buttons.name = "Settings"
	column.add_child(buttons)
	var save := _plain_button(SAVE_TEXT)
	save.name = "Save"
	save.pressed.connect(save_settings)
	buttons.add_child(save)
	var reset := _plain_button(RESET_TEXT)
	reset.name = "Reset"
	reset.pressed.connect(reset_settings)
	buttons.add_child(reset)
	var copy := _plain_button("Скопировать")
	copy.tooltip_text = "Изменённые значения — в буфер обмена"
	copy.pressed.connect(_copy_changed_values)
	buttons.add_child(copy)
	var dash_check := _plain_button(DASH_CHECK_TEXT)
	dash_check.name = "DashCheck"
	dash_check.tooltip_text = "%d случайных рывков в этой комнате с толпой, отчёт о застреваниях" % DashCheck.COUNT
	dash_check.pressed.connect(func() -> void: run_dash_check())
	column.add_child(dash_check)
	# Rules §8л.8: «Мета» - the scrap and the tier for a try of the purchases.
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
		[META_PASS_TEXT, func() -> void: _story_call(&"count_pass_now")],
		[META_STAY_TEXT, func() -> void: _story_call(&"choose_stay_now")],
		[META_WAKE_TEXT, func() -> void: _story_call(&"choose_wake_now")],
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
	# Task 27 §3: «Разговоры» - a condition and into the shelter with it.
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
	var save_preset_button := _plain_button(PRESET_SAVE_TEXT)
	save_preset_button.name = "SavePreset"
	save_preset_button.pressed.connect(_save_typed_preset)
	save_preset_row.add_child(save_preset_button)
	var load_preset_row := HBoxContainer.new()
	load_preset_row.name = "PresetLoad"
	column.add_child(load_preset_row)
	_preset_list = OptionButton.new()
	_preset_list.name = "Presets"
	_preset_list.focus_mode = Control.FOCUS_NONE
	_preset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_preset_row.add_child(_preset_list)
	var load_preset_button := _plain_button(PRESET_LOAD_TEXT)
	load_preset_button.name = "LoadPreset"
	load_preset_button.pressed.connect(_load_chosen_preset)
	load_preset_row.add_child(load_preset_button)

	_note = Label.new()
	_note.name = "Note"
	_note.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_note.modulate = Color(1.0, 1.0, 1.0, 0.7)
	column.add_child(_note)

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
		var player := get_tree().get_first_node_in_group(&"player")
		if player != null:
			_player_health = player.get_node_or_null(^"Health") as Health
	if _player_health == null:
		return "-"
	return "%s/%s" % [snappedf(_player_health.hp, 0.1), snappedf(_player_health.max_hp, 0.1)]


func _copy_changed_values() -> void:
	var text := changed_values_text()
	print("--- tuning ---\n", text)
	DisplayServer.clipboard_set(text)
