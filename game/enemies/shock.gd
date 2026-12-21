## Rules §8т.3 with the critic's §8т.7 (task 21, idea 4): the shock-worker
## (стахановец) - haste. A creep of the melee (its windup, its lunge, a punch
## cuts it): its blow `shock/damage` 15, health `shock/hp` 70. Every
## `shock/step_sec` 4 s of its life its damage and the tempo of its attack (the
## recovery shorter; §8яв.3а: never the windup) grow by `shock/step` 10 %, up to
## `shock/cap` +60 %; its speed only up to `shock/speed_cap` +5 % (about 6.9 m/s,
## slower than the hero's 7). The growth is seen: redder (a red overlay on its
## model, red is the enemy's) and bigger (up to `shock/size_cap` x1.25, task 28:
## its look only, its body and radius as they were); the line «ПЛАН N %» over
## an elite one only. Killed early is cheaper.
## Its look: its own model (ShockLook, task 28), the pack a pure yellow.
class_name Shock
extends Creep

const ROLE := &"shock"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"shock/hp": 70.0,
	&"shock/damage": 15.0,
	&"shock/step_sec": 4.0,
	&"shock/step": 0.1,
	&"shock/cap": 0.6,
	&"shock/speed_cap": 0.05,
	&"shock/size_cap": 0.25,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"shock/damage"]
## Its line over an elite one (the strings' SHOCK_PLAN «ПЛАН %d %%»).
const PLAN_KEY := &"SHOCK_PLAN"
const PLAN_HEIGHT := 2.3
## The red overlay's alpha at the cap.
const RED_MAX := 0.45

## Seconds of its life so far (its growth's clock).
var lived: float = 0.0
## §8яц.3 (task 59, the foreman's «Норма»): this one's own step of growth (s);
## 0 or less - `shock/step_sec`'s.
var step_sec: float = -1.0
var _overlay: StandardMaterial3D
var _plan: Label3D
var _base_scale: float = 1.0
var _shown_growth: float = -1.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(Palette.DANGER, 0.0)
	if visual != null:
		_base_scale = visual.scale.x
	if is_elite:
		_plan = Label3D.new()
		_plan.name = "Plan"
		_plan.font_size = 36
		_plan.outline_size = 10
		_plan.pixel_size = 0.008
		_plan.modulate = Palette.DANGER
		_plan.outline_modulate = Color.BLACK
		_plan.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_plan.no_depth_test = true
		_plan.position = Vector3(0.0, PLAN_HEIGHT, 0.0)
		add_child(_plan)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if health != null and not health.is_dead() and not _entering and _spawn_left <= 0.0:
		lived += delta
	super._physics_process(delta)
	_show_growth()


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


## Its own and the creep's keys (the creep's machinery reads the creep's).
func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The creep's keys it has its own of are its own (creep/hp -> shock/hp,
## creep/damage -> shock/damage), then the growth: the damage times it, the
## recovery shorter by it (§8яв.3а: never the windup), the speed by it up to speed_cap.
func tune(key: StringName) -> float:
	var text := String(key)
	if text.begins_with("creep/"):
		var own := StringName("shock/" + text.substr(6))
		if TUNING_OWN.has(own):
			key = own
	var value := super.tune(key)
	var grown := growth()
	match key:
		&"shock/damage":
			value *= 1.0 + grown
		&"creep/recovery":
			# §8яв.3а (the critic): the tempo is the recovery's - the windup never
			# shorter than creep/windup (§7's floor).
			value /= 1.0 + grown
		&"creep/speed":
			value *= 1.0 + minf(grown, Tuning.f(&"shock/speed_cap", TUNING_OWN[&"shock/speed_cap"]))
	return value


## Its growth now: `shock/step` for every `shock/step_sec` of its life, up to `shock/cap`.
func growth() -> float:
	var each := step_sec if step_sec > 0.0 else Tuning.f(&"shock/step_sec", TUNING_OWN[&"shock/step_sec"])
	var steps := floorf(lived / maxf(each, 0.1))
	return minf(steps * Tuning.f(&"shock/step", TUNING_OWN[&"shock/step"]), Tuning.f(&"shock/cap", TUNING_OWN[&"shock/cap"]))


## Its growth as a share of the cap (0..1): how red, how big.
func growth_share() -> float:
	var cap := Tuning.f(&"shock/cap", TUNING_OWN[&"shock/cap"])
	return clampf(growth() / cap, 0.0, 1.0) if cap > 0.0 else 0.0


## «ПЛАН N %» (an elite's line): 100 + its growth.
func plan_text() -> String:
	return Strings.of(PLAN_KEY) % roundi(100.0 + growth() * 100.0)


func _show_growth() -> void:
	var grown := growth()
	if is_equal_approx(grown, _shown_growth):
		return
	_shown_growth = grown
	# Task 47.7 (No. 19): the plan's counter ticks up.
	Events.sfx.emit(&"shock_plan", global_position)
	var share := growth_share()
	_overlay.albedo_color = Color(Palette.DANGER, RED_MAX * share)
	if visual != null:
		for node in visual.find_children("*", "GeometryInstance3D", true, false):
			# Task 30.2: not over its see-through copies (they drew its body red again).
			if not SeeThrough.is_copy(node):
				(node as GeometryInstance3D).material_overlay = _overlay if share > 0.0 else null
		var size := 1.0 + Tuning.f(&"shock/size_cap", TUNING_OWN[&"shock/size_cap"]) * share
		visual.scale = Vector3.ONE * _base_scale * size
	if _plan != null:
		_plan.text = plan_text()
