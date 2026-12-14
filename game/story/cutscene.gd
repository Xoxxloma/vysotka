## Rules §8н.10 (task 19): a short scene on the engine, as data - its steps
## (`steps`, each a Dictionary with "kind"):
## - "camera": the camera to "at", looking at "look", over "sec";
## - "wait": "sec";
## - "subtitle": the strings' "key" for "sec" (one line; empty key: none);
## - "fade": the screen to dark "to" (0..1) over "sec" - "color" its colour
##   (§8х.5: the wake comes out of white; black without it);
## - "clip": actor "actor" (a name of `actors`) plays "clip" (its AnimationPlayer's);
## - "glitch": the break-up into static of DeathNoise for "sec" - a plain fade with the
##   setting «сбои экрана: выкл» (§8н.15б);
## - "call": the set's "call" (a Callable: a light changed, a figure's action)
##   at once, then "sec" (§8х.2, task 21). A skip leaves the rest uncalled.
## Black bars above and below; no game interface, the fight stands (the tree
## paused, the scene's own nodes always on). Skipped by holding E or Esc
## HOLD_SEC with the ring by «удерживай E — пропустить»; shorter skips nothing.
class_name Cutscene
extends CanvasLayer

signal finished(skipped: bool)
## Its camera made current (past a leading glitch): the game's world may go.
signal camera_on

const LAYER := 80
const BAR := 0.11
const HOLD_SEC := 1.0
const SKIP_KEY := "CUTSCENE_SKIP"
const SKIP_TEXT := "удерживай {interact} — пропустить"
const GROUP := &"cutscenes"
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"pause"]

var steps: Array[Dictionary] = []
## The step playing now (-1: none yet).
var step_index: int = -1
var skipped: bool = false
var camera: Camera3D
var actors: Dictionary[StringName, Node] = {}
var subtitle: Label
var skip_label: Label
var ring: Control
var dark: ColorRect
var noise: DeathNoise
var _running: bool = false
var _held: float = 0.0
var _gamepad: bool = false
var _was_paused: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.name = "BarTop" if top else "BarBottom"
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR
		bar.anchor_bottom = BAR if top else 1.0
		add_child(bar)
	dark = ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0.0, 0.0, 0.0, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	subtitle = Label.new()
	subtitle.name = "Subtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.anchor_left = 0.1
	subtitle.anchor_right = 0.9
	subtitle.anchor_top = 1.0 - BAR - 0.08
	subtitle.anchor_bottom = 1.0 - BAR - 0.02
	subtitle.add_theme_font_size_override(&"font_size", 30)
	add_child(subtitle)
	skip_label = Label.new()
	skip_label.name = "Skip"
	skip_label.anchor_left = 0.72
	skip_label.anchor_right = 0.97
	skip_label.anchor_top = 1.0 - BAR * 0.75
	skip_label.anchor_bottom = 1.0 - BAR * 0.2
	skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_label.add_theme_font_size_override(&"font_size", 20)
	skip_label.add_theme_color_override(&"font_color", Color(0.75, 0.77, 0.8))
	add_child(skip_label)
	ring = Control.new()
	ring.name = "Ring"
	ring.custom_minimum_size = Vector2(28, 28)
	ring.anchor_left = 0.975
	ring.anchor_right = 0.975
	ring.anchor_top = 1.0 - BAR * 0.62
	ring.anchor_bottom = 1.0 - BAR * 0.62
	ring.draw.connect(_draw_ring)
	add_child(ring)
	noise = DeathNoise.new()
	add_child(noise)
	_refresh_skip()


func is_running() -> bool:
	return _running


## How far the hold to skip has come (0..1).
func hold_share() -> float:
	return clampf(_held / HOLD_SEC, 0.0, 1.0)


## Plays `scene_steps` with `eye` as its camera and `cast` its actors; returns
## when done or skipped (finished too).
func play(scene_steps: Array[Dictionary], eye: Camera3D, cast: Dictionary[StringName, Node] = {}) -> void:
	steps = scene_steps
	camera = eye
	actors = cast
	skipped = false
	_running = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	for index in steps.size():
		if skipped:
			break
		step_index = index
		# Its camera from its first step past a leading glitch: the glitch breaks up
		# the game's own frame.
		if camera != null and not camera.is_current() and StringName(steps[index].get("kind", &"")) != &"glitch":
			camera.make_current()
			camera_on.emit()
		await _play_step(steps[index])
	if camera != null and not camera.is_current():
		camera.make_current()
		camera_on.emit()
	_running = false
	get_tree().paused = _was_paused
	subtitle.text = ""
	finished.emit(skipped)


func _play_step(step: Dictionary) -> void:
	var sec := float(step.get("sec", 0.0))
	match StringName(step.get("kind", &"")):
		&"camera":
			if camera != null:
				var to: Vector3 = step.get("at", camera.global_position)
				var look: Vector3 = step.get("look", to + Vector3.FORWARD)
				var from := camera.global_transform
				var target := Transform3D(Basis.looking_at(look - to, Vector3.UP), to)
				await _over(sec, func(t: float) -> void: camera.global_transform = from.interpolate_with(target, ease(t, -2.0)))
		&"subtitle":
			var key := String(step.get("key", ""))
			var text: String = String(TranslationServer.translate(key)) if not key.is_empty() else ""
			subtitle.text = text
			await _over(sec, Callable())
			subtitle.text = ""
		&"fade":
			if step.has("color"):
				var tint: Color = step["color"]
				dark.color = Color(tint.r, tint.g, tint.b, dark.color.a)
			var start := dark.color.a
			var end := float(step.get("to", 1.0))
			await _over(sec, func(t: float) -> void: dark.color.a = lerpf(start, end, t))
		&"clip":
			var actor: Node = actors.get(StringName(step.get("actor", &"")))
			var player: AnimationPlayer = null
			if actor != null:
				player = actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if player != null and player.has_animation(StringName(step.get("clip", &""))):
				player.play(StringName(step["clip"]))
			await _over(sec, Callable())
		&"call":
			var call: Callable = step.get("call", Callable())
			if call.is_valid():
				call.call()
			await _over(sec, Callable())
		&"glitch":
			noise.rect.visible = true
			await noise.play()
			# Ends dark: the scene's own dark on, the noise off.
			dark.color.a = 1.0
			noise.rect.visible = false
		_:
			await _over(sec, Callable())


## Waits `sec` (the tree paused: the scene's own time), calling `each` with 0..1.
func _over(sec: float, each: Callable) -> void:
	var t := 0.0
	while t < sec and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()
		if each.is_valid():
			each.call(clampf(t / sec, 0.0, 1.0))
	if each.is_valid() and not skipped:
		each.call(1.0)


func _process(delta: float) -> void:
	if not _running:
		_held = 0.0
		return
	var holding := false
	for action in SKIP_ACTIONS:
		holding = holding or Input.is_action_pressed(action)
	_held = _held + delta if holding else 0.0
	if _held >= HOLD_SEC:
		skipped = true
	ring.queue_redraw()


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad != _gamepad and (pad or event is InputEventKey or event is InputEventMouseButton):
		_gamepad = pad
		_refresh_skip()
	if _running and (event.is_action(&"pause") or event.is_action(&"interact")):
		# The hold is the scene's: no pause, no talk under it.
		get_viewport().set_input_as_handled()


func _refresh_skip() -> void:
	var text := String(TranslationServer.translate(SKIP_KEY))
	if text == SKIP_KEY or text.is_empty():
		text = SKIP_TEXT
	skip_label.text = Settings.hint(text, _gamepad)


func _draw_ring() -> void:
	var centre := ring.size * 0.5
	ring.draw_arc(centre, 11.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	if _held > 0.0:
		ring.draw_arc(centre, 11.0, -PI * 0.5, -PI * 0.5 + TAU * hold_share(), 32, Color(0.9, 0.92, 0.95), 3.0)
