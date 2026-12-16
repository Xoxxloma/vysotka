## Task 28, §1 (the lead): the foreman's board - the House's amber text on its
## panel (BoardFace on Spine2, by game-developer-3's model: its +Z the panel's
## normal, its +Y up the board; the panel PANEL of its file's metres, the model's
## scale on it). «ПЛАН N %» always, the whole panel, the boss bar's (HUD_PLAN, the
## Brigade's plan, told as it moves); an event's slogan in its place a moment
## (MOMENT_SEC; the scriptwriter's, docs/tasks/t2_boards_texts.md, in turn by kind
## while the strings have them - each in its one line, <key>_SHORT, when they have
## it, else its two): a formation's start (BOARD_BRIGADE_LINE, RING, STAR, PENDULUM, SCISSORS), a break
## but the first (BOARD_BRIGADE_BREAK), the plan cut by its hurt (BOARD_FAIL_PLAN),
## a worker stunned (BOARD_FAIL_LINK_1, its %d the share still standing), the
## formation torn (BOARD_FAIL_LINK_2), the foreman stunned (BOARD_FAIL_FOREMAN);
## the arena's wall board the same event in full (Brigade.show_on_wall: its two
## lines joined by « · », the lead); «ПЛАН ВЫПОЛНЕН ДОСРОЧНО» blinking when the plan is done (the wall's board's
## PLAN_DONE_SHOWN); at its fall the wall's LED_PLAN_FAILED, held. Its text sized to
## the panel by the font itself.
class_name BrigadeBoard
extends Node3D

## The panel (its file's metres: width, height) and the share of it the text takes.
const PANEL := Vector2(0.74, 0.24)
const FILL := Vector2(0.92, 0.84)
## Off the panel, along its normal (its file's metres).
const LIFT := 0.006
## The House's amber (its boards' and neon's: hue 0.08, not the allies' ochre), as it is
## (brighter clipped it to yellow on the screen).
const COLOUR := NeonLook.AMBER
const GLOW := 1.0
const FONT_SIZE := 64
const PLAN_KEY := &"HUD_PLAN"
## The slogans' keys by event (each numbered from 1).
const FORM_SLOGANS: Dictionary = {Brigade.Form.LINE: "BOARD_BRIGADE_LINE_%d", Brigade.Form.RING: "BOARD_BRIGADE_RING_%d", Brigade.Form.STAR: "BOARD_BRIGADE_STAR_%d", Brigade.Form.PENDULUM: "BOARD_BRIGADE_PENDULUM_%d", Brigade.Form.SCISSORS: "BOARD_BRIGADE_SCISSORS_%d"}
const BREAK_SLOGANS := "BOARD_BRIGADE_BREAK_%d"
const PLAN_CUT := "BOARD_FAIL_PLAN_%d"
## A worker stunned (a link lost: its %d the share standing); the formation torn.
const LINK_LOST := &"BOARD_FAIL_LINK_1"
const LINE_TORN := &"BOARD_FAIL_LINK_2"
## A key's one-line form (the scriptwriter's, up to 12 letters).
const SHORT := "_SHORT"
## The wall board's join of an event's two lines (the scriptwriter's).
const WALL_JOIN := " · "
const FOREMAN_DOWN := "BOARD_FAIL_FOREMAN_%d"
const DONE_TEXT := &"LED_PLAN_DONE"
const FAIL_TEXT := &"LED_PLAN_FAILED"
## A slogan's time in the plan's place, and how «досрочно» blinks.
const MOMENT_SEC := 3.5
const BLINK_HZ := 3.0
## Which moment gives way to which: a higher one is never cut by a lower one.
enum Weight { SLOGAN, FAIL, DONE }
## Where the text is: on the panel, as the model has it (in its stance the panel
## looks 30° down: from the game's camera nearly edge on, 7 px high - unread); the
## panel's size facing the camera on its place; over the board, OVER_SCALE larger,
## facing the camera, under the foreman's white line - the lead's choice (the
## author left it to him) by the three's frame.
enum Place { PANEL, FACING, OVER }
const PLACE := Place.OVER
const OVER_LIFT := 0.45
const OVER_SCALE := 2.2

var brigade: Brigade
var label: Label3D
var _moment := ""
var _moment_left := 0.0
var _weight: Weight = Weight.SLOGAN
var _blink := false
var _failed := false
var _last_plan := 0.0
var _breaks := 0
## Each pattern's next one (in turn).
var _next: Dictionary = {}


## Its board on `face` (the foreman's BoardFace), telling `of`.
static func dress(face: Node3D, of: Brigade) -> BrigadeBoard:
	var board := BrigadeBoard.new()
	board.name = "BoardText"
	board.brigade = of
	board.position = Vector3(0.0, 0.0, LIFT)
	face.add_child(board)
	return board


func _ready() -> void:
	label = Label3D.new()
	label.name = "Text"
	label.font_size = FONT_SIZE
	label.outline_size = 0
	label.modulate = Color(COLOUR.r * GLOW, COLOUR.g * GLOW, COLOUR.b * GLOW)
	label.shaded = false
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if PLACE != Place.PANEL:
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if PLACE == Place.OVER:
		label.position = Vector3(0.0, OVER_LIFT, 0.0)
		label.scale = Vector3.ONE * OVER_SCALE
	add_child(label)
	if brigade != null:
		_last_plan = brigade.plan
		brigade.plan_changed.connect(_on_plan)
		brigade.plan_done.connect(func() -> void: _say_text(Strings.of(DONE_TEXT), Weight.DONE, Brigade.PLAN_DONE_SHOWN, true))
		brigade.formation_started.connect(func(form: Brigade.Form) -> void: _say(FORM_SLOGANS.get(form, ""), Weight.SLOGAN))
		brigade.break_started.connect(_on_break)
		brigade.formation_torn.connect(func() -> void: _say_key(LINE_TORN, Weight.FAIL))
		brigade.worker_stunned.connect(func(worker: BrigadeWorker) -> void:
			if worker.foreman:
				_say(FOREMAN_DOWN, Weight.FAIL)
			else:
				_say_key(LINK_LOST, Weight.FAIL))
		if brigade.health != null:
			brigade.health.died.connect(func(_hit: HitInfo) -> void:
				_failed = true
				_show())
	_show()


## The plan's text as the boss bar has it.
func plan_text() -> String:
	var percent := brigade.plan if brigade != null else 0.0
	return Strings.of(PLAN_KEY) % roundi(clampf(percent, 0.0, 100.0))


## What it shows now.
func text() -> String:
	return label.text if label != null else ""


## A moment's slogan of `pattern` (the next in turn) when the strings have one.
func _say(pattern: String, weight: Weight) -> void:
	if pattern.is_empty():
		return
	var keys := LedBoard.numbered(pattern)
	if keys.is_empty():
		return
	var at: int = _next.get(pattern, 0)
	_next[pattern] = at + 1
	_say_key(keys[at % keys.size()], weight)


## `key`'s text a moment, when the strings have it.
func _say_key(key: StringName, weight: Weight) -> void:
	var said := line_of(key)
	if said.is_empty():
		return
	var share := _standing_share()
	if said.contains("%d"):
		said = said % share
	if _say_text(said, weight, MOMENT_SEC, false) and brigade != null:
		brigade.show_on_wall(wall_of(key, share), MOMENT_SEC, weight >= Weight.FAIL)


## `key`'s text on the arena's wall board (the lead): its full form, its lines
## joined by WALL_JOIN, its %d the share standing.
static func wall_of(key: StringName, share: int = 100) -> String:
	var text := Strings.of(key)
	if text == String(key):
		return ""
	text = text.replace("\\n", WALL_JOIN).replace("\n", WALL_JOIN)
	return text % share if text.contains("%d") else text


## `key`'s text on the board: its one line (<key>_SHORT, the lead: the size of
## «ПЛАН N %») when the strings have it, else its own two (its literal \n a line
## break); "" when they have neither.
static func line_of(key: StringName) -> String:
	for each: StringName in [StringName(String(key) + SHORT), key]:
		var text := Strings.of(each)
		if text != String(each):
			return text.replace("\\n", "\n")
	return ""


func _say_text(said: String, weight: Weight, seconds: float, blink: bool) -> bool:
	if _moment_left > 0.0 and weight < _weight:
		return false
	_moment = said
	_moment_left = seconds
	_weight = weight
	_blink = blink
	_show()
	return true


## The share of its workers standing (not stunned), in per cent.
func _standing_share() -> int:
	if brigade == null or brigade.workers.is_empty():
		return 100
	var standing := brigade.workers.filter(func(w: BrigadeWorker) -> bool: return not w.is_stunned()).size()
	return roundi(100.0 * standing / brigade.workers.size())


## A break's slogan - not the first's, as it comes in (the Brigade says nothing then too).
func _on_break(_seconds: float) -> void:
	_breaks += 1
	if _breaks > 1:
		_say(BREAK_SLOGANS, Weight.SLOGAN)


func _on_plan(percent: float) -> void:
	var cut := percent < _last_plan - 0.5 and _weight != Weight.DONE
	_last_plan = percent
	if cut:
		_say(PLAN_CUT, Weight.FAIL)
	_show()


func _process(delta: float) -> void:
	if _moment_left <= 0.0:
		return
	_moment_left -= delta
	label.visible = _failed or not _blink or fmod(_moment_left * BLINK_HZ, 1.0) > 0.3
	if _moment_left <= 0.0:
		_moment = ""
		_show()


func _show() -> void:
	if label == null:
		return
	label.visible = true
	if _failed:
		_put(Strings.of(FAIL_TEXT))
	elif _moment_left > 0.0 and not _moment.is_empty():
		_put(_moment)
	else:
		_put(plan_text())


## The text, as large as fits the panel (its own line breaks kept).
func _put(said: String) -> void:
	if label.text != said:
		label.text = said
	var font: Font = label.font if label.font != null else ThemeDB.fallback_font
	var lines := said.split("\n")
	var wide := 1.0
	for line in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	var high := font.get_height(FONT_SIZE) * lines.size()
	label.pixel_size = minf(PANEL.x * FILL.x / wide, PANEL.y * FILL.y / high)
