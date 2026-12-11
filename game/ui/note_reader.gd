## Task 48.6 (the author: «если находишь записку — её можно сразу читать»; changes
## design.md §8ч.1 «Читать — в убежище»): a note picked up opens at once - «Записка:
## <title>» (NOTE_PICKED) and its text on the pause's plate (PauseOverlay.panel_box:
## cream words, our ochre's heading, no white, no signal colour), «{interact} —
## дальше» under it. The world stands still while it is open (the tree paused, as
## the pause does; a tree already paused stays so). E, Esc or A close it after
## LOCK_SEC (the E that picked it up never does); the note is read then
## (Archive.read_note: in the teacher's notebook, no dot). No key reaches the game
## or the pause menu while it is open; the world goes on HOLD_FRAMES after it
## closes, so the E that closed it is no longer «just pressed» for whatever polls it.
extends CanvasLayer

signal closed

const LAYER := 85
const LOCK_SEC := 0.3
## Frames the tree stays paused after it closes (the closing key's press is spent).
const HOLD_FRAMES := 2
const WIDTH := 720.0
const TITLE_KEY := Archive.NOTE_PICKED
const CLOSE_KEY := &"STATS_CLOSE"
## Its keys: E, Esc (and the pause's Start), A.
const CLOSE_ACTIONS: Array[StringName] = [&"interact", &"pause", &"ui_cancel", &"ui_accept", &"confirm"]

var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _text: Label
var _hint: Label
var _note: int = -1
var _age: float = 0.0
var _frozen_before: bool = false
## Frames left before the tree goes on after closing (-1: not closing).
var _hold: int = -1


func _ready() -> void:
	layer = LAYER
	name = "NoteReader"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.0, 0.0, 0.02, 0.6)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.visible = false
	add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.add_child(centre)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := PauseOverlay.panel_box()
	box.content_margin_left = 34.0
	box.content_margin_right = 34.0
	box.content_margin_top = 24.0
	box.content_margin_bottom = 20.0
	_panel.add_theme_stylebox_override(&"panel", box)
	centre.add_child(_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 14)
	_panel.add_child(column)
	_title = PauseOverlay.ink_label("", UiStyle.FONT_HEADING, PauseOverlay.INK_HEAD, true)
	_title.name = "Title"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = WIDTH
	column.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color(PauseOverlay.INK_HEAD, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	_text = PauseOverlay.ink_label("", UiStyle.FONT_BODY + 2, PauseOverlay.PAPER)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH
	column.add_child(_text)
	_hint = PauseOverlay.ink_label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_hint.name = "Close"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint)


## Note `note` open: its title and text, the world paused.
func open(note: int) -> void:
	if not is_inside_tree():
		return
	_note = note
	_title.text = Strings.of(TITLE_KEY) % Archive.note_title(note)
	_text.text = Archive.note_text(note)
	_hint.text = Strings.hint(CLOSE_KEY, Settings.is_gamepad())
	_age = 0.0
	if _hold < 0:
		_frozen_before = get_tree().paused
	_hold = -1
	_dim.visible = true
	get_tree().paused = true


func is_open() -> bool:
	return _dim.visible


## The note shown (-1 none).
func note() -> int:
	return _note if is_open() else -1


## Its words: the title and the text (tests).
func get_text() -> String:
	return "%s\n%s" % [_title.text, _text.text] if is_open() else ""


## Shut: the note read; the world goes on HOLD_FRAMES later.
func close() -> void:
	if not is_open():
		return
	_dim.visible = false
	Archive.read_note(_note)
	_hold = HOLD_FRAMES
	closed.emit()


func _process(delta: float) -> void:
	if is_open():
		_age += delta
		return
	if _hold < 0:
		return
	_hold -= 1
	if _hold < 0:
		get_tree().paused = _frozen_before


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	# Every key is its own while it is open (keys, buttons, sticks, actions): none
	# reaches the game or the pause.
	if event.is_action_type():
		get_viewport().set_input_as_handled()
	if _age < LOCK_SEC:
		return
	for action in CLOSE_ACTIONS:
		if event.is_action_pressed(action):
			close()
			return


func _exit_tree() -> void:
	# Freed while open or holding (a scene change): the next scene is not left frozen.
	if is_open() or _hold >= 0:
		get_tree().paused = _frozen_before
