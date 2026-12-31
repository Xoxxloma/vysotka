## A picked-up note read at once: its title and text on the pause's plate with the world paused; E, Esc or
## A close it after LOCK_SEC (its offer closed: the run marks it read). No key reaches the game while open, and
## the world resumes HOLD_FRAMES after, so the closing E is no longer «just pressed» for whoever polls it.
## The screen of the run's note offer (ui/screens.gd); its plate on its own canvas layer, over the pause's.
extends OfferScreen

## The pause's inks and plates (§8н.3).
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const LAYER := 85
const LOCK_SEC := 0.3
## Frames the tree stays paused after it closes (the closing key's press is spent).
const HOLD_FRAMES := 2
const WIDTH := 720.0
const TITLE_KEY := Archive.NOTE_PICKED
const CLOSE_KEY := &"STATS_CLOSE"
## Its keys: E, Esc (and the pause's Start), A.
const CLOSE_ACTIONS: Array[StringName] = [&"interact", &"pause", &"ui_cancel", &"ui_accept", &"confirm"]

## The plate's own canvas layer (LAYER) and its dim.
var _layer: CanvasLayer
var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _text: Label
var _hint: Label
var _note: int = -1
var _age: float = 0.0
var _frozen_before: bool = false
## Frames left before the tree goes on after closing (-1: not closing).
var _resume_in: int = -1
## The note's offer shown (null while shut).
var _offer: NOTE_OFFER


func _ready() -> void:
	name = "NoteReader"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_layer = CanvasLayer.new()
	_layer.name = "Layer"
	_layer.layer = LAYER
	add_child(_layer)
	_dim = UiStyle.screen_dim(_layer)
	_dim.visible = false
	var centre := UiStyle.screen_centre(_dim)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := PAUSE_KIT.panel_box()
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
	_title = PAUSE_KIT.ink_label("", UiStyle.FONT_HEADING, PAUSE_KIT.INK_HEAD, true)
	_title.name = "Title"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = WIDTH
	column.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color(PAUSE_KIT.INK_HEAD, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	_text = PAUSE_KIT.ink_label("", UiStyle.FONT_BODY + 2, PAUSE_KIT.PAPER)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH
	column.add_child(_text)
	_hint = PAUSE_KIT.ink_label("", UiStyle.FONT_SMALL, PAUSE_KIT.PAPER_DIM)
	_hint.name = "Close"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint)
	Settings.device_changed.connect(_write_close.unbind(1))


## How to shut it, by the device touched last (§8э.3).
func _write_close() -> void:
	_hint.text = Settings.hint(Strings.of(CLOSE_KEY), Settings.is_gamepad())


## The note offer's note open: its title and text, the world paused; another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var picked := offer as NOTE_OFFER
	if picked == null or not is_inside_tree():
		return false
	_offer = picked
	var note := picked.note
	_note = note
	_title.text = Strings.of(TITLE_KEY) % Archive.note_title(note)
	_text.text = Archive.note_text(note)
	_write_close()
	_age = 0.0
	if _resume_in < 0:
		_frozen_before = get_tree().paused
	_resume_in = -1
	_dim.visible = true
	visible = true
	get_tree().paused = true
	return true


func is_open() -> bool:
	return _dim.visible


## The HUD under it stays as it is: the plate's own dim is over it (RunOverlay's cover counts it not).
func covers() -> bool:
	return false


## The note shown (-1 none).
func note() -> int:
	return _note if is_open() else -1


## Its words: the title and the text (tests).
func get_text() -> String:
	return "%s\n%s" % [_title.text, _text.text] if is_open() else ""


## Rules §8ч.1: any of its closing keys (Esc among them) shuts it once its LOCK_SEC are up.
func back() -> void:
	if is_open() and _age >= LOCK_SEC:
		close()


## Shut: its offer closed (the note read); the world goes on HOLD_FRAMES later.
func close() -> void:
	if not is_open():
		return
	_dim.visible = false
	visible = false
	_resume_in = HOLD_FRAMES
	_shut_hold()
	var offer := _offer
	_offer = null
	if offer != null:
		offer.close()


func _process(delta: float) -> void:
	if is_open():
		_age += delta
		return
	if _resume_in < 0:
		return
	_resume_in -= 1
	if _resume_in < 0:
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
			back()
			return


func _exit_tree() -> void:
	# Freed while open or holding (a scene change): the next scene is not left frozen.
	if is_open() or _resume_in >= 0:
		get_tree().paused = _frozen_before
