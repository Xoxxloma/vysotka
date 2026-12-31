## Rules §8н.10: a short scene on the engine played from data steps, black bars,
## the tree paused under it; holding E or Esc skips it (HoldSkip).
class_name Cutscene
extends CanvasLayer

# Steps, each a Dictionary with "kind":
# - "camera": the camera to "at", looking at "look", over "sec";
# - "wait": "sec";
# - "subtitle": the strings' "key" for "sec" (empty key: none);
# - "fade": the screen to dark "to" (0..1) over "sec" in "color" (§8х.5: the wake
#   comes out of white; black without it);
# - "clip": actor "actor" (a name of `actors`) plays "clip";
# - "glitch": DeathNoise's static for "sec" - a plain fade with glitches off (§8н.15б);
# - "call": the set's "call" (a Callable) at once, then "sec" (§8х.2). A skip leaves
#   the rest uncalled.

signal finished(skipped: bool)
## Its camera made current (past a leading glitch): the game's world may go.
signal camera_on

const LAYER := 80
const BAR := 0.11
const SKIP_KEY := &"CUTSCENE_SKIP"
const GROUP := &"cutscenes"
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"pause"]

var steps: Array[Dictionary] = []
## The step playing now (-1: none yet).
var step_index: int = -1
var skipped: bool = false
var camera: Camera3D
var actors: Dictionary[StringName, Node] = {}
var subtitle: Label
var skip_label: HoldSkip
var dark: ColorRect
var noise: DeathNoise
var _running: bool = false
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
	skip_label = HoldSkip.new(SKIP_KEY, SKIP_ACTIONS)
	skip_label.place(Vector2(0.72, 1.0 - BAR * 0.75), Vector2(0.97, 1.0 - BAR * 0.2))
	skip_label.held_out.connect(func() -> void: skipped = true)
	add_child(skip_label)
	noise = DeathNoise.new()
	add_child(noise)


func is_running() -> bool:
	return _running


## Plays `scene_steps` with `eye` as its camera and `cast` its actors; returns
## when done or skipped (finished too).
func play(scene_steps: Array[Dictionary], eye: Camera3D, cast: Dictionary[StringName, Node] = {}) -> void:
	steps = scene_steps
	camera = eye
	actors = cast
	skipped = false
	_running = true
	skip_label.start()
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
	skip_label.stop()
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
