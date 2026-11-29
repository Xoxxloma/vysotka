## Runs the drum in a fight: holds the Drum and Psychosis models, the cooldown,
## the black chamber recharge and the keys `drum_fire` / `drum_click` / `drum_spin`.
## It does not perform effects: a fired module goes out as `module_cast`, a glitch
## as `glitch_cast`, and ModuleEffects and Glitches take it from there.
##
## Time moves only through advance(), which _physics_process calls, so the node
## stands still while the tree is paused. Timers also stand while `combat_active`
## is false: the drum works only with live enemies in the room.
## Rules: docs/features/drum-brawl/design.md, sections 3, 5 and 6.
class_name DrumController
extends Node

## A module fired. ModuleEffects performs it.
signal module_cast(id: StringName)
## A glitch fired. `tier` (0, 1, 2) was taken before the glitch added psychosis.
signal glitch_cast(tier: int)
## A drum key was pressed (or its method called): `action` is ACTION_FIRE,
## ACTION_CLICK or ACTION_SPIN, `acted` tells whether the drum did it. Sent before
## the drum acts. A key pressed while the keys are not read (`input_enabled`
## false: a cleared room, a stunned hero) is sent too, with `acted` false.
## Not sent while the drum is switched off or before setup(). For the run log.
signal attempted(action: StringName, acted: bool)

const ACTION_FIRE := &"fire"
const ACTION_CLICK := &"click"
const ACTION_SPIN := &"spin"
## The input action of each drum key.
const KEY_ACTIONS: Dictionary[StringName, StringName] = {
	ACTION_FIRE: &"drum_fire",
	ACTION_CLICK: &"drum_click",
	ACTION_SPIN: &"drum_spin",
}

## Source id of the psychosis modifiers in Tuning.
const PSYCHOSIS_SOURCE := &"psychosis"
const DAMAGE_KEY := &"player/damage_scale"
const DAMAGE_TAKEN_KEY := &"player/damage_taken_scale"

## Keys this script owns. `drum/start_modules` and `drum/misfire_per_strong`
## have their defaults in Drum.DEFAULTS, the psychosis keys in Psychosis.DEFAULTS.
const TUNING: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/spin_cooldown": 3.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
}

const CAPTION_MISFIRE := "ОСЕЧКА"
const CAPTION_GLITCH := "СБОЙ"
const CAPTION_SKIP := "ПРОПУСК"

var drum: Drum = Drum.new()
var psychosis: Psychosis = Psychosis.new()
## There are live enemies in the room (set by the run director). While false the
## keys do nothing and the cooldown and the black chamber recharge stand.
var combat_active: bool = false:
	set(value):
		if combat_active == value:
			return
		combat_active = value
		Events.drum_changed.emit()
## False: the keys do nothing (the room is cleared, the hero is stunned or
## dead, a screen is open); a press is only reported by `attempted`. Calls of
## fire(), dry_click() and spin() still work.
var input_enabled: bool = true
## What the last spin left under the hammer: {chamber, content, module}. Set
## before Events.drum_spun goes out; empty until the first spin of a run.
var last_spin: Dictionary = {}

var _rng: RandomNumberGenerator
var _started: bool = false
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0
var _recharge_left: float = 0.0
var _recharge_total: float = 0.0
var _modifiers_on: bool = false
var _applied_dealt: float = 1.0
var _applied_taken: float = 1.0
## total, base, accumulated as last sent in Events.psychosis_changed.
var _sent_psychosis: Array[float] = []


func _ready() -> void:
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in TUNING:
		_tune(key)
	for key: StringName in Drum.DEFAULTS:
		_drum_tune(key)
	Psychosis.register_tuning()


func _enter_tree() -> void:
	if not Tuning.value_changed.is_connected(_on_tuning_changed):
		Tuning.value_changed.connect(_on_tuning_changed)
	_refresh_psychosis()


func _exit_tree() -> void:
	if Tuning.value_changed.is_connected(_on_tuning_changed):
		Tuning.value_changed.disconnect(_on_tuning_changed)
	_clear_modifiers()


func _physics_process(delta: float) -> void:
	advance(delta)
	if not input_enabled:
		_report_ignored_keys()
		return
	if Input.is_action_just_pressed(KEY_ACTIONS[ACTION_FIRE]):
		fire()
	if Input.is_action_just_pressed(KEY_ACTIONS[ACTION_CLICK]):
		dry_click()
	if Input.is_action_just_pressed(KEY_ACTIONS[ACTION_SPIN]):
		spin()


## A key pressed while the keys are not read does nothing and makes no sound;
## the run log still counts it (rules, section 12.3: Q and R without enemies).
func _report_ignored_keys() -> void:
	if not _started or not is_enabled():
		return
	for action: StringName in KEY_ACTIONS:
		if Input.is_action_just_pressed(KEY_ACTIONS[action]):
			attempted.emit(action, false)


## Starts a run: the starting drum, starting psychosis, an empty black chamber
## whose recharge begins now, the drum ready. All drum randomness comes from `rng`.
func setup(rng: RandomNumberGenerator) -> void:
	_rng = rng
	drum.setup(roundi(_drum_tune(&"drum/start_modules")))
	psychosis.setup(drum.module_ids())
	_cooldown_left = 0.0
	_cooldown_total = 0.0
	last_spin = {}
	_started = true
	_start_recharge()
	_sent_psychosis = []
	_refresh_psychosis()
	Events.drum_changed.emit()


## Moves the cooldown and the black chamber recharge by `delta` seconds. Does
## nothing without live enemies, with the drum switched off or before setup().
func advance(delta: float) -> void:
	if delta <= 0.0 or not _started or not combat_active or not is_enabled():
		return
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()
	if _recharge_left > 0.0:
		_recharge_left = maxf(_recharge_left - delta, 0.0)
		if _recharge_left <= 0.0:
			_load_glitch()


## The shot. True when the drum acted (a misfire is an act too); false, with
## Events.drum_denied, when it could not.
func fire() -> bool:
	if not can_act():
		return _deny(ACTION_FIRE)
	attempted.emit(ACTION_FIRE, true)
	var result := drum.fire(mode(), _rng, _drum_tune(&"drum/misfire_per_strong"))
	_start_cooldown(_tune(&"drum/cooldown"))
	var outcome: StringName = result["outcome"]
	var module: StringName = result["module"]
	var caption := CAPTION_MISFIRE
	var tier := 0
	if outcome == Drum.OUT_MODULE:
		caption = ModuleDb.get_def(module).title
	elif outcome == Drum.OUT_GLITCH:
		# Severity goes by psychosis at the moment of the shot; the glitch adds after.
		tier = psychosis.tier(drum.module_ids())
		result["tier"] = tier
		psychosis.add_glitch(drum.module_ids())
		_start_recharge()
		caption = CAPTION_GLITCH
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(caption, outcome)
	Events.drum_changed.emit()
	_refresh_psychosis()
	if outcome == Drum.OUT_MODULE:
		module_cast.emit(module)
	elif outcome == Drum.OUT_GLITCH:
		glitch_cast.emit(tier)
	return true


## The dry click of the revolver: skips the chamber under the hammer for a full
## cooldown. Only in the revolver mode and only with the drum ready.
func dry_click() -> bool:
	if mode() != Drum.MODE_REVOLVER or not can_act():
		return _deny(ACTION_CLICK)
	attempted.emit(ACTION_CLICK, true)
	var result := drum.dry_click()
	_start_cooldown(_tune(&"drum/cooldown"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(CAPTION_SKIP, Drum.OUT_SKIP)
	Events.drum_changed.emit()
	return true


## The spin of the revolver: the hammer lands on a random chamber and the drum is
## locked for `drum/spin_cooldown`. Only in the revolver mode, only when ready.
func spin() -> bool:
	if mode() != Drum.MODE_REVOLVER or not can_act():
		return _deny(ACTION_SPIN)
	attempted.emit(ACTION_SPIN, true)
	last_spin = drum.spin(_rng)
	_start_cooldown(_tune(&"drum/spin_cooldown"))
	Events.drum_spun.emit()
	Events.drum_changed.emit()
	return true


func can_install(chamber: int, id: StringName) -> bool:
	return drum.can_install(chamber, id)


## Puts a module into a chamber (0..5) and refits psychosis to the new base.
## Returns the module pushed out, ModuleDb.NONE for an empty chamber.
func install(chamber: int, id: StringName) -> StringName:
	var replaced := drum.install(chamber, id)
	psychosis.fit(drum.module_ids())
	Events.drum_changed.emit()
	_refresh_psychosis()
	return replaced


## Accumulated psychosis from a mad module. Returns how much was really added.
func add_psychosis(amount: float) -> float:
	if not _psychosis_on():
		return 0.0
	var added := psychosis.add(amount, drum.module_ids())
	_refresh_psychosis()
	return added


## The player entered a rest room. Returns how much psychosis was taken away.
func relieve_rest() -> float:
	if not _psychosis_on():
		return 0.0
	var taken := psychosis.relieve_rest()
	_refresh_psychosis()
	return taken


## `drum/enabled`: 0 switches the whole drum off.
func is_enabled() -> bool:
	return _tune(&"drum/enabled") > 0.5


## Drum.MODE_ROULETTE or Drum.MODE_REVOLVER, from `drum/mode`.
func mode() -> int:
	return Drum.MODE_REVOLVER if _tune(&"drum/mode") > 0.5 else Drum.MODE_ROULETTE


## `drum/peek`.
func peek() -> bool:
	return _tune(&"drum/peek") > 0.5


## The cooldown (or the lock after a spin) is over. Says nothing about enemies.
func is_ready() -> bool:
	return _started and is_enabled() and _cooldown_left <= 0.0


## A press of F would act now: ready and there are live enemies.
func can_act() -> bool:
	return is_ready() and combat_active


func cooldown_left() -> float:
	return _cooldown_left


## The length of the running cooldown: `drum/cooldown` or `drum/spin_cooldown`
## as it was when the cooldown started; 0 when none has run yet.
func cooldown_total() -> float:
	return _cooldown_total


## Seconds of fight until a glitch appears in the black chamber; 0 when it is there.
func recharge_left() -> float:
	return _recharge_left


func recharge_total() -> float:
	return _recharge_total


## The widget shows the hammer: revolver, peeking on, no spin since the last shot.
func hammer_visible() -> bool:
	return drum.hammer_visible(mode(), peek())


## The misfire number for the widget: Drum.forecast() under the current knobs.
func forecast() -> Dictionary:
	return drum.forecast(mode(), peek(), _drum_tune(&"drum/misfire_per_strong"))


## Psychosis on the 0..100 scale; 0 with the drum switched off.
func psychosis_total() -> float:
	return psychosis.total(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_base() -> float:
	return Psychosis.base(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_accumulated() -> float:
	return psychosis.accumulated if _psychosis_on() else 0.0


## The bonus as a fraction (0.5 is +50 %).
func psychosis_bonus() -> float:
	return psychosis.bonus(drum.module_ids()) if _psychosis_on() else 0.0


func _psychosis_on() -> bool:
	return _started and is_enabled()


func _deny(action: StringName) -> bool:
	# A switched-off drum is silent: F simply does not exist.
	if _started and is_enabled():
		attempted.emit(action, false)
		Events.drum_denied.emit()
	return false


func _start_cooldown(seconds: float) -> void:
	_cooldown_total = maxf(seconds, 0.0)
	_cooldown_left = _cooldown_total


## The time is taken by psychosis now and does not follow it afterwards.
func _start_recharge() -> void:
	_recharge_total = maxf(psychosis.recharge_time(drum.module_ids()), 0.0)
	_recharge_left = _recharge_total
	if _recharge_left <= 0.0:
		_load_glitch()


func _load_glitch() -> void:
	if drum.load_glitch():
		Events.drum_changed.emit()


## Puts the psychosis bonus on the player's damage keys and reports a change.
func _refresh_psychosis() -> void:
	if not is_inside_tree():
		return
	if _psychosis_on():
		var ids := drum.module_ids()
		var dealt := psychosis.damage_scale(ids)
		var taken := psychosis.damage_taken_scale(ids)
		var same := is_equal_approx(dealt, _applied_dealt) and is_equal_approx(taken, _applied_taken)
		if not _modifiers_on or not same:
			_clear_modifiers()
			Tuning.add_modifier(PSYCHOSIS_SOURCE, DAMAGE_KEY, Tuning.Op.MUL, dealt)
			Tuning.add_modifier(PSYCHOSIS_SOURCE, DAMAGE_TAKEN_KEY, Tuning.Op.MUL, taken)
			_modifiers_on = true
			_applied_dealt = dealt
			_applied_taken = taken
	else:
		_clear_modifiers()
	if not _started:
		return
	var now: Array[float] = [psychosis_total(), psychosis_base(), psychosis_accumulated()]
	var changed := _sent_psychosis.size() != now.size()
	for i in now.size():
		changed = changed or not is_equal_approx(now[i], _sent_psychosis[i])
	if changed:
		_sent_psychosis = now
		Events.psychosis_changed.emit(now[0], now[1], now[2])


func _clear_modifiers() -> void:
	if _modifiers_on:
		_modifiers_on = false
		Tuning.remove_modifiers(PSYCHOSIS_SOURCE)


func _on_tuning_changed(key: StringName, _value: float) -> void:
	if key == DAMAGE_KEY or key == DAMAGE_TAKEN_KEY:
		return
	if TUNING.has(key) or Drum.DEFAULTS.has(key):
		# The mode, peeking or the switch changed what the widget shows.
		Events.drum_changed.emit()
		_refresh_psychosis()
	elif Psychosis.DEFAULTS.has(key):
		if _started:
			psychosis.fit(drum.module_ids())
		_refresh_psychosis()


func _tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _drum_tune(key: StringName) -> float:
	return Tuning.f(key, Drum.DEFAULTS[key])
