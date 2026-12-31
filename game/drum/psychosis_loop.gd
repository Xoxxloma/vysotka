## Psychosis in the drum's loop (rules §8в.12; only while DrumController.is_loop): phantoms (phantom_scenes), the
## screen's glitches, the breakdown at 100 and the floor up after it (§8яа.4), the scrap's scale (scrap_scale_of).
## Its child: the ladder (psychosis_ladder.gd, §8яу.38). The rest's and the boss's drops are DrumController's.
class_name PsychosisLoop
extends PsychosisLive

## The breakdown begins (psychosis 100) and ends (`psychosis/breakdown_sec` on).
signal breakdown_started
signal breakdown_ended
## The screen's glitch shakes the HUD by `by` px; ZERO - back in place (the run's overlay moves it).
signal hud_shaken(by: Vector2)

const TUNING: Dictionary[StringName, float] = {
	&"psychosis/phantoms_40_min": 1.0,
	&"psychosis/phantoms_40_max": 2.0,
	&"psychosis/breakdown_sec": 5.0,
	## Rules §8яу.4, §8яу.7: an overclocked chamber's shot (a passive one's misfire too)
	## adds this; a plain one's nothing. The cards that speed the recharge bring it down to `overclock_least`
	## (DrumController.overclock_price).
	&"psychosis/overclock_shot": 10.0,
	&"psychosis/overclock_least": 4.0,
	## A shot of the drum adds this for each flashed taking in it (flash_price).
	&"psychosis/flash_shot": 0.5,
	## §8яу.8: the breakdown's and the ampoule's rise of the floor never over this.
	&"psychosis/floor_max": 60.0,
	## §8яу.9: 1 - the drum silent in a breakdown, neither charged nor fired
	## (DrumController.is_silenced); 0 - it charges and fires.
	&"psychosis/break_silent": 1.0,
	## §8яа.3: a phantom killed takes this off (not under the floor).
	&"psychosis/phantom_kill": 0.0,
	## §8яа.4: the breakdown over - psychosis to the floor, the floor up this.
	&"psychosis/breakdown_floor": 10.0,
	## What a rest (the one before the boss too), the stairs between the tiers and a boss down
	## take off, never under the floor (Psychosis.MAX: down to it).
	&"psychosis/rest_relief": 10.0,
	&"psychosis/stairs_relief": 0.0,
	&"psychosis/boss_relief": 0.0,
	## §8яа.5: the tiers' floors (raised to as a tier begins) and the roof's.
	&"psychosis/floor_t1": 0.0,
	&"psychosis/floor_t2": 0.0,
	&"psychosis/floor_t3": 0.0,
	&"psychosis/floor_t4": 0.0,
	&"psychosis/floor_t5": 0.0,
	&"psychosis/floor_roof": 0.0,
	## §8яа.3: the ampoules a run (the doctor's «Сброс» as many again), the floor's rise by one
	## (his «Стабилизатор» -1 a step), the hero's prick.
	&"psychosis/ampoules": 0.0,
	&"psychosis/ampoule_floor": 5.0,
	&"psychosis/ampoule_sec": 0.5,
	## §8яу.10: the scrap's multipliers at 40+ and 70+.
	&"scrap/psychosis_40": 1.25,
	&"scrap/psychosis_70": 1.5,
}
## §8яу.41: the old rules' phantoms at 70+ (`psychosis/ladder` 0 only): 3-4, one a
## shooter at a half.
const OLD_PHANTOMS_70 := Vector2i(3, 4)
const OLD_SHOOTER := 0.5
const LADDER := preload("res://drum/psychosis_ladder.gd")
## The old rules' thresholds are psychosis' own (Psychosis.DEFAULTS); the levels - Psychosis.level_of.
const MID_KEY := &"psychosis/glitch_mid"
const HIGH_KEY := &"psychosis/glitch_high"

## Under the run's overlay (layer 50): the fill and the stripes over the world, the HUD over them.
const SCREEN_LAYER := 49
const FILL_ALPHA := 0.5
## The glitches of the screen by level (1: 40-69, 2: 70+): how often a burst
## comes, how long it lasts, how many stripes, how high, how opaque, how far
## the HUD trembles (px).
const BURST_EVERY: Array[Vector2] = [Vector2.ZERO, Vector2(2.5, 4.5), Vector2(1.0, 2.2)]
const BURST_SEC: Array[Vector2] = [Vector2.ZERO, Vector2(0.12, 0.2), Vector2(0.2, 0.35)]
const BURST_STRIPES: Array[Vector2i] = [Vector2i.ZERO, Vector2i(2, 3), Vector2i(4, 6)]
## Rules §8в.16г: the stripes' height by level; in the boss's room the glitches at
## BOSS_ROOM_SCALE - they ran across her.
const STRIPE_HEIGHT: Array[float] = [0.0, 10.0, 13.0]
const BOSS_ROOM_SCALE := 0.5
const STRIPE_ALPHA: Array[float] = [0.0, 0.35, 0.5]
const JITTER_PX: Array[float] = [0.0, 3.0, 8.0]
const STRIPES_MAX := 8
## Rules §8н.15б: with the screen's glitches off (`psychosis/screen_glitch` 0) the breakdown
## is a still frame of static's steady white round the screen's edge instead of the fill (no
## grain, no flicker); weak (0.5) - the fill half as strong. The stripes of a burst are static
## too (the HUD's).
const FRAME_WIDTH := 10
const FRAME_ALPHA := 0.85
## Rules §8яб.3, §8яб.8: a discharge over the whole screen (ModuleEffects.discharge_screen)
## tears the screen this long - a burst of the strong glitch's torn stripes; with the screen's
## glitches off, the still white frame as long instead (no flicker).
const TEAR_SEC := 0.35
## The breakdown's caption as it begins stays this long.
const BREAK_CAPTION_SEC := 2.0
const STATIC := preload("res://art/static_look.gd")

var _controller: DrumController
var _rng := RandomNumberGenerator.new()
var _look_rng := RandomNumberGenerator.new()
var _breakdown_left: float = 0.0
var _breakdowns: int = 0
var _layer: CanvasLayer
var _fill: ColorRect
var _frame: Panel
var _stripes: Array[ColorRect] = []
var _burst_wait: float = 0.0
## The room's enemies, kept for the tick's reads (§11.2); made at the first.
var _enemies: GroupList
var _burst_left: float = 0.0
var _burst_level: int = 0
## The HUD's shake asked last (hud_shaken).
var _hud_shift: Vector2 = Vector2.ZERO
var _tear_left: float = 0.0
## §8яу.38: the waves with phantoms of the room in progress (the ladder's 1, 2, 1, 2).
var _phantom_waves: int = 0
var _ladder: LADDER


func _ready() -> void:
	name = "PsychosisLoop"
	add_to_group(GROUP)
	# Rules §8яа.3: a phantom killed takes psychosis off.
	Events.enemy_died.connect(_on_enemy_died)
	for key: StringName in TUNING:
		tune(key)
	_layer = CanvasLayer.new()
	_layer.name = "PsychosisScreen"
	_layer.layer = SCREEN_LAYER
	add_child(_layer)
	_fill = ColorRect.new()
	_fill.name = "Breakdown"
	_fill.color = Color(STATIC.KEY, FILL_ALPHA)
	_fill.material = STATIC.breakdown_material()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fill.visible = false
	_layer.add_child(_fill)
	_frame = Panel.new()
	_frame.name = "BreakdownFrame"
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	edge.border_color = Color(Palette.GLITCH, FRAME_ALPHA)
	edge.set_border_width_all(FRAME_WIDTH)
	_frame.add_theme_stylebox_override(&"panel", edge)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.visible = false
	_layer.add_child(_frame)
	for i in STRIPES_MAX:
		var stripe := ColorRect.new()
		stripe.name = "Stripe%d" % i
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.visible = false
		stripe.material = STATIC.ui_material()
		_layer.add_child(stripe)
		_stripes.append(stripe)
	_look_rng.randomize()
	# Rules §8яу.36: the ladder of the loop's psychosis.
	_ladder = LADDER.new()
	_ladder.setup(_controller, self)
	add_child(_ladder)
	Events.tier_room_started.connect(_on_room_started)


## Whose psychosis this is.
func setup(controller: DrumController) -> void:
	_controller = controller
	if controller != null and not controller.started.is_connected(_on_started):
		controller.started.connect(_on_started)
	if is_instance_valid(_ladder):
		_ladder.setup(controller, self)
	if not Events.psychosis_changed.is_connected(_on_psychosis_changed):
		Events.psychosis_changed.connect(_on_psychosis_changed)


func _exit_tree() -> void:
	_tremble(Vector2.ZERO)


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	_glitch_screen(delta)


## The loop's psychosis is on: the loop's drum, started.
func is_on() -> bool:
	return is_instance_valid(_controller) and _controller.is_enabled() and _controller.psychosis_shown()


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## What `takings` flashed ones add to a shot's psychosis.
static func flash_price(takings: int) -> float:
	return maxf(tuned(&"psychosis/flash_shot"), 0.0) * takings


## A run gives ampoules at all: with none the drum's key is deaf, the help and the doctor's shop say nothing of them.
static func gives_ampoules() -> bool:
	return roundi(tuned(&"psychosis/ampoules")) > 0


## The node of the loop's psychosis in `tree`; null without one. Below the systems: PsychosisLive's
## glitch_level_in, breaking, phantoms_now.
static func of(tree: SceneTree) -> PsychosisLoop:
	return tree.get_first_node_in_group(GROUP) as PsychosisLoop if tree != null else null


## How many phantoms psychosis `total` brings: [min, max] (0, 0 below 40; the
## ladder's: from «Двоение» `phantoms_40_min` and `_max` by turns).
static func phantom_range(total: float) -> Vector2i:
	if Psychosis.ladder_on():
		var on := total >= Psychosis.threshold(Psychosis.DOUBLE) - 0.001
		return Vector2i(roundi(tuned(&"psychosis/phantoms_40_min")), roundi(tuned(&"psychosis/phantoms_40_max"))) if on else Vector2i.ZERO
	if total >= Tuning.f(HIGH_KEY, Psychosis.DEFAULTS[HIGH_KEY]):
		return OLD_PHANTOMS_70
	if total >= Tuning.f(MID_KEY, Psychosis.DEFAULTS[MID_KEY]):
		return Vector2i(roundi(tuned(&"psychosis/phantoms_40_min")), roundi(tuned(&"psychosis/phantoms_40_max")))
	return Vector2i.ZERO


## The scrap of a room cleared at psychosis `total` is multiplied by this.
static func scrap_scale_of(total: float) -> float:
	return [1.0, tuned(&"scrap/psychosis_40"), tuned(&"scrap/psychosis_70")][Psychosis.level_of(total)]


## The phantoms of a wave coming now (rules §8в.12): their number by psychosis
## now, one of 70+ a shooter at OLD_SHOOTER; the ladder's (§8яу.38) by turns, no
## chance, no shooter. None out of the loop.
func phantom_scenes() -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	if not is_on():
		return out
	var total := _controller.psychosis_total()
	var span := phantom_range(total)
	if Psychosis.ladder_on():
		if span.y > 0:
			_phantom_waves += 1
			for i in (span.x if _phantom_waves % 2 == 1 else span.y):
				out.append(Phantom.scene(false))
		return out
	var count := _rng.randi_range(mini(span.x, span.y), maxi(span.x, span.y))
	var shooter := count > 0 and total >= Tuning.f(HIGH_KEY, Psychosis.DEFAULTS[HIGH_KEY]) \
			and _rng.randf() < OLD_SHOOTER
	for i in count:
		out.append(Phantom.scene(shooter and i == 0))
	return out


## §8яу.38: a room's phantoms 1, 2, 1, 2 from its first wave.
func _on_room_started(_info: RoomInfo) -> void:
	_phantom_waves = 0


## The seed of the run's phantoms (the ladder's false zones by it).
func run_seed() -> int:
	return _rng.seed


## Moves the breakdown by `delta` seconds of the game.
func advance(delta: float) -> void:
	if _breakdown_left <= 0.0 or delta <= 0.0:
		return
	_breakdown_left = maxf(_breakdown_left - delta, 0.0)
	if _breakdown_left <= 0.0:
		_show_breakdown(false)
		if is_instance_valid(_controller):
			# §8яа.4: to the floor, the floor up `psychosis/breakdown_floor`.
			if _controller.floor_on():
				var raised := _controller.after_breakdown()
				Events.caption_requested.emit(_controller.floor_words(&"PSY_BREAKDOWN_FLOOR", &"PSY_BREAKDOWN_FLOOR_MAX", raised), Drum.OUT_GLITCH)
		breakdown_ended.emit()


func is_breaking() -> bool:
	return _breakdown_left > 0.0


## Breakdowns of this run.
func breakdowns() -> int:
	return _breakdowns


## The breakdown's fill of static over the world.
func get_fill() -> ColorRect:
	return _fill


## The still frame of the breakdown with the screen's glitches off.
func get_frame() -> Panel:
	return _frame


## The breakdown's screen on or off: the fill at FILL_ALPHA times the glitches'
## knob (up to 1), or the frame when the knob is 0.
func _show_breakdown(on: bool) -> void:
	var knob := Psychosis.screen_glitch()
	_fill.color = Color(STATIC.KEY, FILL_ALPHA * minf(knob, 1.0))
	_fill.visible = on and knob > 0.0
	_frame.visible = on and knob <= 0.0


## Its drum's psychosis while its scale is shown (DrumController.psychosis_shown), else 0.
func shown_total() -> float:
	return _controller.psychosis_total() if is_instance_valid(_controller) and _controller.psychosis_shown() else 0.0


## The screen's glitch level now (Psychosis.level_of; 0 out of the loop).
func glitch_level() -> int:
	return Psychosis.level_of(_controller.psychosis_total()) if is_on() else 0


## A burst of the screen's glitch is on: its level, its stripes shown, how far
## the HUD trembles.
func is_bursting() -> bool:
	return _burst_left > 0.0


func burst_level() -> int:
	return _burst_level if is_bursting() else 0


func stripes_shown() -> int:
	return _stripes.filter(func(stripe: ColorRect) -> bool: return stripe.visible).size()


## Starts a burst of level `level` now (the tests; the screen does it by itself).
func burst(level: int) -> void:
	_start_burst(clampi(level, 0, 2))


## §8яа.3: a phantom killed - `psychosis/phantom_kill` off, not under the floor.
func _on_enemy_died(enemy: Actor, _hit: HitInfo) -> void:
	if Phantom.is_phantom(enemy) and is_instance_valid(_controller) and _controller.floor_on():
		_controller.relieve(tune(&"psychosis/phantom_kill"))


## Rules §8яб.3: a discharge's tear of the screen (ModuleEffects.discharge_screen),
## `seconds` long - the strong burst's torn stripes at the glitches' strength; with them off
## (`psychosis/screen_glitch` 0), the still white frame round the edge.
func tear(seconds: float = TEAR_SEC) -> void:
	if strength() > 0.0:
		_start_burst(2)
		_burst_left = maxf(_burst_left, seconds)
		return
	_tear_left = maxf(_tear_left, seconds)
	_frame.visible = true


## The frame of a tear with the glitches off is shown (tests).
func is_tear_framed() -> bool:
	return _tear_left > 0.0 and _frame.visible


func _on_started() -> void:
	# The phantoms of a run come by its seed (the drum's generator, in the loop only).
	if is_instance_valid(_controller) and _controller.is_enabled():
		_rng.seed = _controller.loop_seed()
	_breakdowns = 0
	_phantom_waves = 0
	if _breakdown_left > 0.0:
		_breakdown_left = 0.0
		_show_breakdown(false)
		breakdown_ended.emit()


func _on_psychosis_changed(total: float, _base: float, _accumulated: float) -> void:
	if _breakdown_left > 0.0 or not is_on() or total < Psychosis.MAX - 0.001:
		return
	_breakdown_left = maxf(tune(&"psychosis/breakdown_sec"), 0.01)
	_breakdowns += 1
	_show_breakdown(true)
	breakdown_started.emit()
	# What the breakdown does, as it begins - the drum silent so long, or «СРЫВ».
	var silent := is_instance_valid(_controller) and _controller.is_silenced()
	Events.caption_requested_for.emit(Strings.of(&"PSY_BREAKDOWN_START") % roundi(_breakdown_left) if silent else Strings.of(&"PSY_BREAKDOWN_START_LOUD"), Drum.OUT_GLITCH, BREAK_CAPTION_SEC)


## The glitches' strength now: `psychosis/screen_glitch`, times BOSS_ROOM_SCALE
## while the boss is in the room (§8в.16г).
func strength() -> float:
	var knob := Psychosis.screen_glitch()
	return knob * BOSS_ROOM_SCALE if _boss_here() else knob


func _boss_here() -> bool:
	if not is_inside_tree():
		return false
	if _enemies == null:
		_enemies = GroupList.new(get_tree(), Groups.ENEMIES)
	for node in _enemies.nodes():
		if node is Boss and not node.is_queued_for_deletion():
			return true
	return false


func _glitch_screen(delta: float) -> void:
	if _breakdown_left > 0.0:
		# The settings may change under a breakdown (the pause's settings).
		_show_breakdown(true)
	if _tear_left > 0.0:
		_tear_left -= delta
		# The breakdown's own frame stays while it lasts.
		_frame.visible = _tear_left > 0.0 or (_breakdown_left > 0.0 and Psychosis.screen_glitch() <= 0.0)
	var level := glitch_level()
	var power := strength()
	if _burst_left > 0.0:
		_burst_left -= delta
		if _burst_left <= 0.0:
			_end_burst()
		else:
			_tremble(Vector2(_look_rng.randf_range(-1.0, 1.0), _look_rng.randf_range(-1.0, 1.0)) * JITTER_PX[_burst_level] * power)
		return
	if level <= 0 or power <= 0.0:
		_burst_wait = 0.0
		return
	if _burst_wait <= 0.0:
		_burst_wait = _look_rng.randf_range(BURST_EVERY[level].x, BURST_EVERY[level].y) / power
	_burst_wait -= delta
	if _burst_wait <= 0.0:
		_start_burst(level)


func _start_burst(level: int) -> void:
	_burst_wait = 0.0
	if level <= 0:
		_end_burst()
		return
	var power := strength()
	_burst_level = level
	_burst_left = _look_rng.randf_range(BURST_SEC[level].x, BURST_SEC[level].y)
	var screen := _layer.get_viewport().get_visible_rect().size if _layer.get_viewport() != null else Vector2(1600.0, 900.0)
	var count := mini(_look_rng.randi_range(BURST_STRIPES[level].x, BURST_STRIPES[level].y), _stripes.size())
	for i in _stripes.size():
		var stripe := _stripes[i]
		stripe.visible = i < count
		if not stripe.visible:
			continue
		var height := _look_rng.randf_range(2.0, STRIPE_HEIGHT[level])
		var shift := _look_rng.randf_range(-0.1, 0.1) * screen.x * float(level - 1)
		stripe.position = Vector2(shift, _look_rng.randf_range(0.0, screen.y - height))
		stripe.size = Vector2(screen.x, height)
		# A stripe of static, dimmer or brighter.
		var light := 1.0 if _look_rng.randf() < 0.6 else 0.7
		stripe.color = Color(STATIC.KEY * light, clampf(STRIPE_ALPHA[level] * power, 0.0, 1.0))


func _end_burst() -> void:
	_burst_left = 0.0
	_burst_level = 0
	for stripe in _stripes:
		stripe.visible = false
	_tremble(Vector2.ZERO)


## The HUD shaken by `by` (back where it was at zero): told, the interface moves it.
func _tremble(by: Vector2) -> void:
	_hud_shift = by
	hud_shaken.emit(by)


## The HUD's shake now (the tests).
func hud_shift() -> Vector2:
	return _hud_shift
