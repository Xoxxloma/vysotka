## Pause (Esc): freezes the tree and shows the controls. Q quits while paused,
## F11 toggles fullscreen at any time.
##
## The tree may already stand still when the menu opens: an implant is being
## chosen in the middle of a floor. Closing the menu then leaves the tree as it
## was found, so Esc never unfreezes the game under the choice. A restart or a
## new run always lets the tree run.
##
## R and N also work while the tree stands still with the menu closed (on the
## choice in the middle of a floor): the scene that restarts gets no input then.
## While the tree runs they are that scene's own business.
class_name PauseOverlay
extends CanvasLayer

## R or N pressed on the pause screen. The scene that owns the overlay restarts;
## while the tree is paused that scene gets no input of its own.
signal restart_requested
signal new_run_requested

## The pause menu is in this group: other screens ask it whether it is open.
const GROUP := &"pause_menu"
const CONTROLS := (
	"WASD — движение        мышь — прицел\n"
	+ "ЛКМ — удар        ПКМ — выстрел        пробел — рывок\n"
	+ "1 / 2 / 3 — выбор импланта        Tab — план этажа\n"
	+ "R — заново с тем же сидом        N — новый забег\n"
	+ "F1 — настройка чисел        F11 — полный экран"
)

var _dim: ColorRect
var _text: Label
## The tree was already paused by somebody else when the menu opened.
var _frozen_before: bool = false


func _ready() -> void:
	layer = 90
	add_to_group(GROUP)
	# Keeps running while the tree is paused, otherwise it could never unpause.
	process_mode = Node.PROCESS_MODE_ALWAYS

	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.0, 0.0, 0.02, 0.75)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	add_child(_dim)

	_text = Label.new()
	_text.name = "Text"
	_text.text = "ПАУЗА\n\n%s\n\n[Esc] продолжить        [Q] выйти из игры" % CONTROLS
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override(&"font_size", 24)
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(_text)


func _exit_tree() -> void:
	# A scene reload while paused must not leave the next scene frozen.
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		toggle_fullscreen()
	elif event.is_action_pressed(&"pause"):
		set_paused(not is_paused())
		get_viewport().set_input_as_handled()
	elif not is_paused() and not get_tree().paused:
		return
	elif event.is_action_pressed(&"quit_game"):
		# Only from the menu: Q on the choice of an implant must not end the game.
		if is_paused():
			get_tree().quit()
	elif event.is_action_pressed(&"restart"):
		_close_and_run()
		get_viewport().set_input_as_handled()
		restart_requested.emit()
	elif event.is_action_pressed(&"new_run"):
		_close_and_run()
		get_viewport().set_input_as_handled()
		new_run_requested.emit()


func is_paused() -> bool:
	return _dim.visible


## Opens or closes the menu. Opening freezes the tree; closing puts it back the
## way the menu found it.
func set_paused(paused: bool) -> void:
	if paused == is_paused():
		return
	if paused:
		_frozen_before = get_tree().paused
	_dim.visible = paused
	get_tree().paused = paused or _frozen_before
	if not paused:
		_frozen_before = false


## True when some pause menu in `tree` is open.
static func is_menu_open(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var menu := node as PauseOverlay
		if menu != null and menu.is_paused():
			return true
	return false


## Leaving the run from the menu: whatever froze the tree belongs to the old run.
func _close_and_run() -> void:
	_frozen_before = false
	_dim.visible = false
	get_tree().paused = false


static func toggle_fullscreen() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN
	)
