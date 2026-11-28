## Pause (Esc): freezes the tree and shows the controls. Q quits while paused,
## F11 toggles fullscreen at any time. Owned by the architect.
class_name PauseOverlay
extends CanvasLayer

## R or N pressed on the pause screen. The scene that owns the overlay restarts;
## while the tree is paused that scene gets no input of its own.
signal restart_requested
signal new_run_requested

const CONTROLS := (
	"WASD — движение        мышь — прицел\n"
	+ "ЛКМ — удар        ПКМ — выстрел        пробел — рывок\n"
	+ "1 / 2 / 3 — выбор импланта\n"
	+ "R — заново с тем же сидом        N — новый забег\n"
	+ "F1 — настройка чисел        F11 — полный экран"
)

var _dim: ColorRect
var _text: Label


func _ready() -> void:
	layer = 90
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
	elif not is_paused():
		return
	elif event.is_action_pressed(&"quit_game"):
		get_tree().quit()
	elif event.is_action_pressed(&"restart"):
		set_paused(false)
		get_viewport().set_input_as_handled()
		restart_requested.emit()
	elif event.is_action_pressed(&"new_run"):
		set_paused(false)
		get_viewport().set_input_as_handled()
		new_run_requested.emit()


func is_paused() -> bool:
	return _dim.visible


func set_paused(paused: bool) -> void:
	_dim.visible = paused
	get_tree().paused = paused


static func toggle_fullscreen() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN
	)
