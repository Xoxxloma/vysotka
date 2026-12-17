## Runs the drum in a fight: holds the Drum and Psychosis models, the cooldown
## and the keys `drum_fire` / `drum_click` / `drum_spin`. It does not perform
## effects: a fired module goes out as `module_cast`, and ModuleEffects takes it
## from there.
##
## Time moves only through advance(), which _physics_process calls, so the node
## stands still while the tree is paused. Timers also stand while `combat_active`
## is false: the drum works only with live enemies in the room.
## Rules: docs/features/drum-brawl/design.md, sections 3 and 5; §8яу (task 50):
## no cursed chamber, its unsealing, its glitch and recharge - psychosis grows by
## the overclocked chambers' shots.
##
## The presets (rules §3а, DrumPresets): `drum/preset` is read at setup() and
## holds for the run (a change starts a new run: RunOverlay). 0 is no drum; 1-6
## lay the preset's chambers; -1 is the drum as it was (`drum/mode`, `drum/peek`).
## In a preset Q is a step (2, 3: the hero is held `drum/skip_lock`, see
## skip_locked) or the revolver's dry click (4А); R spins only in 4А.
##
## The rewards of task 8 (rules §8б, rewards()): with `run/rewards` 1 and the
## preset 3 or 4А the drum starts with the wave alone (Drum.setup_augments), the
## empty chambers skipped, no tax; a passive augment's chamber misfires; the
## next chamber is lit always, after a spin of 4А too (§8б.5).
##
## The loop of task 10 (rules §8в, DrumPresets.LOOP, `drum/preset` 7): no
## R. The fists charge the drum (charge_by_fists, `drum/charge_per_hit` a swing
## that hit; «Рекуператор» through cut_cooldown), F fires the chamber under the
## hammer (loop_shot; §8ящ, 16.12: the strong strike never does): a module or a
## passive's misfire that spends the charge; the drum turns on and the cooldown
## begins. Q (§8яу.12-16, spin_shot): charged, the drum spins and fires a loaded
## chamber drawn at random. An overclocked chamber's shot adds
## `psychosis/overclock_shot` (§8яу.4; a passive one never overclocked, §8яу.4а). In a breakdown the drum is silent
## (§8яу.9, is_silenced). No live enemies: F is denied, the drum untouched.
## The wheel's probe (task 66.10а, `drum/wheel` 1; drum/drum_wheel.gd): the drum clicks
## on by itself, F fires the current chamber with the hammer staying, Q nothing or the
## click now (wheel_holds, wheel_q, wheel_clicked).
class_name DrumController
extends Node

## Rules §8яа.3: the ampoule pricked - the hero still for `seconds`.
signal injected(seconds: float)
signal ampoule_used
## Rules §8яд (task 25, section 4): a press of the ampoule that pricked nothing -
## `reason` AMPOULE_AT_FLOOR (not spent) or AMPOULE_NONE (none left).
signal ampoule_refused(reason: StringName)
## A module fired. ModuleEffects performs it (casting_overclocked says how).
signal module_cast(id: StringName)
## Q of steps 2 and 3, the loop's Q: the hero is busy with the drum for `seconds` (ModuleEffects holds him).
signal skip_locked(seconds: float)
## setup() laid the drum of a new run (Augments starts over).
signal started
## Rules §8в.5, task 11 (§13.8 «зарядка»): the fists cut `seconds` off the loop's cooldown.
signal charged(seconds: float)
## Task 66.10а (the wheel's probe, `drum/wheel`): the hammer clicked on - DrumWheel.click's
## {from, to, module, stood, shots, q}; `settled` true when it only left a chamber the
## wheel never stops on (no click: no sound, no record).
signal wheel_clicked(click: Dictionary)

## The group of the drum's controller: game-developer's Strike finds it there.
const GROUP := &"drum_controller"
## Rules §8яу.2-3 (task 50): the overclock's numbers (drum/overclock.gd).
const OVERCLOCK := preload("res://drum/overclock.gd")
## Task 66.10а: the wheel's probe (drum/drum_wheel.gd).
const WHEEL := preload("res://drum/drum_wheel.gd")
## The wheel's knobs among the drum's (DebugHud.KNOB_TABLES: F1, the build's tuning.cfg
## and test_public49 read the classes' tables); their defaults stay drum_wheel.gd's.
const TUNING_OWN := WHEEL.TUNING

## The preset whose numbers are on the knobs now (Q-15; DrumPresets.apply_numbers):
## a run of another preset puts its own at setup(), a run of the same one leaves
## the knobs as the host left them. Static: it holds over reloads of the scene.
static var numbers_of: int = -99

## Source id of the psychosis modifiers in Tuning.
const PSYCHOSIS_SOURCE := &"psychosis"
const DAMAGE_KEY := &"player/damage_scale"
const DAMAGE_TAKEN_KEY := &"player/damage_taken_scale"

## Keys this script owns. `drum/start_modules` and `drum/misfire_per_strong`
## have their defaults in Drum.DEFAULTS, the psychosis keys in Psychosis.DEFAULTS.
const TUNING: Dictionary[StringName, float] = {
	## §3.3; the presets 1-6 put 6 on it as they begin (rules §3а.1, Q-15).
	&"drum/cooldown": 10.0,
	## §3.11; the presets put 1.5 on it (rules §3а.4, Q-15).
	&"drum/spin_cooldown": 3.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	## Rules §3а: the preset (DrumPresets): 0 none, 1 step 1 ... 6 the concept, 7
	## the loop; -1 as it was. Rules §8д.21 (task 13): the loop (§8в) is the code's
	## default - the game without a config looks as the author's build does.
	&"drum/preset": 7.0,
	## Q of steps 2 and 3 and the loop's: the hero is busy with the drum this long.
	&"drum/skip_lock": 0.35,
	## The concept's empty chambers: 0 a misfire, 1 skipped.
	&"drum/empty_mode": 0.0,
	## Rules §8яб.7а (task 23, the critic's): after a setup chamber (SETUP_MODULES)
	## the recharge its shot starts is this share of the cooldown.
	&"drum/setup_cooldown": 0.5,
	## Rules §8в.5: the loop - a swing of the fists that hit someone cuts the
	## cooldown by this much (a swing, not an enemy).
	&"drum/charge_per_hit": 0.4,
	## Rules §8яу.16 (task 50): «Храповик» (`drum/ratchet` 1 while bought, MetaPerks) -
	## a misfire through Q costs this share of the charge.
	&"drum/q_misfire_cost": 0.5,
	&"drum/ratchet": 0.0,
	## §8яу.20 (task 50, «Шунт»: the crossing sets it): in a breakdown the drum fires,
	## charging at half the pace (time, fists).
	&"drum/overheat": 0.0,
}

## What loop_shot() says happened (rules §8в.6-8, §8ящ): a module fired, a
## passive's misfire (the charge spent), no charge (nothing).
const LOOP_SHOT := &"shot"
const LOOP_MISFIRE := &"misfire"
const LOOP_EMPTY := &"empty"
## Rules §8яу.33: which key fired a shot (its record's `via`). §8ящ: no shot comes
## by the strong strike since 16.12 - F's and Q's only.
const VIA_Q := &"q"
const VIA_F := &"f"
## Rules §8яб.7а: the setups - they lay a thing for the next shot to use.
const SETUP_MODULES: Array[StringName] = [&"stun", &"arson"]

## The knob of task 8 (game-developer's TierRewards registers it; rules §8б).
const REWARDS_KEY := &"run/rewards"

## Captions of a shot (rules, section 10.5): a misfire says why.
const CAPTION_MISFIRE := &"SHOT_MISFIRE"
## Rules §8т.8: the misfire's reason in a fixer's field («помехи»).
const CAPTION_JAMMED := &"SHOT_JAMMED"
const CAPTION_EMPTY := &"SHOT_EMPTY"
const CAPTION_SKIP := &"SHOT_SKIP"
## Rules §8б.1: a passive augment's misfire names it in «».
const CAPTION_PASSIVE := &"SHOT_PASSIVE"
var drum: Drum = Drum.new()
var psychosis: Psychosis = Psychosis.new()
var wheel: WHEEL = WHEEL.new()
## There are live enemies in the room (set by the run director). While false the
## keys do nothing and the cooldown stands.
var combat_active: bool = false:
	set(value):
		if combat_active == value:
			return
		combat_active = value
		Events.drum_changed.emit()
## False: the keys are not read (the room is cleared, the hero is stunned or
## dead, a screen is open). Calls of fire(), dry_click() and spin() still work.
var input_enabled: bool = true
## What the last spin left under the hammer: {chamber, content, module}; Q's
## spin (spin_shot) adds `via` VIA_Q. Set before Events.drum_spun goes out;
## empty until the first spin of a run.
var last_spin: Dictionary = {}
## Rules §8ям.10 («Русская рулетка», task 31.15): while set, each shot's chamber
## is drawn by it - (drum: Drum, rng) -> the chamber - and the hammer put there
## just before the shot (the loop's strong strike, Q and the old F alike); the
## next chamber is not known before (ChamberMark: «?»). Set and cleared by the
## decree (run/decrees/roulette.gd) and «Пулемётная лента» (ShooterEffects).
var draw: Callable = Callable()
## Rules §8яу.3: the module module_cast is casting now comes from an overclocked
## chamber (ModuleEffects scales it); false outside a cast.
var casting_overclocked: bool = false

var _rng: RandomNumberGenerator
var _started: bool = false
## The preset of this run, fixed at setup().
var _run_preset: int = DrumPresets.STEP_1
## The drum of the rewards in this run (rules §8б), fixed at setup().
var _rewards: bool = false
## Rules §8яа.3 (task 22): the ampoules used this run, the hold of the action,
## its deaf time after a screen, a press let go since.
## §8яд (task 25): the ampoule pricks on a press - no hold (was 0.3 s).
const AMPOULE_HOLD := 0.0
## Why a press pricked nothing (ampoule_refused; the hero's caption says it).
const AMPOULE_AT_FLOOR := &"at_floor"
const AMPOULE_NONE := &"none"
const AMPOULE_DEAF := 0.2
## Task 62.3: «КОБАЛЬТ В КРОВИ: N» as a tier or the roof raises the floor stays this long.
const FLOOR_CAPTION_SEC := 2.0
var _ampoules_used: int = 0
var _ampoule_hold: float = 0.0
var _ampoule_deaf: float = 0.0
var _ampoule_fresh: bool = true
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0
## Fight time since the running cooldown began (cut_cooldown's floor).
var _cooldown_gone: float = 0.0
var _modifiers_on: bool = false
var _applied_dealt: float = 1.0
var _applied_taken: float = 1.0
## total, base, accumulated as last sent in Events.psychosis_changed.
var _sent_psychosis: Array[float] = []


func _ready() -> void:
	add_to_group(GROUP)
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in TUNING:
		_tune(key)
	for key: StringName in Drum.DEFAULTS:
		_drum_tune(key)
	Psychosis.register_tuning()
	OVERCLOCK.register()
	WHEEL.register()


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
	_tick_ampoule(delta)
	if not input_enabled:
		return
	if Input.is_action_just_pressed(&"drum_fire"):
		fire()
	if Input.is_action_just_pressed(&"drum_click"):
		dry_click()
	if Input.is_action_just_pressed(&"drum_spin"):
		spin()


## Starts a run: the starting drum, starting psychosis, the drum ready. All drum
## randomness comes from `rng`.
func setup(rng: RandomNumberGenerator) -> void:
	_rng = rng
	_run_preset = DrumPresets.of(_tune(&"drum/preset"))
	if _run_preset != numbers_of:
		numbers_of = _run_preset
		DrumPresets.apply_numbers(_run_preset)
	_rewards = rewards_on(_run_preset)
	if _run_preset == DrumPresets.LEGACY:
		drum.setup(roundi(_drum_tune(&"drum/start_modules")))
	elif _rewards:
		drum.setup_augments(DrumPresets.REWARDS_CHAMBERS)
	else:
		drum.setup_chambers(DrumPresets.chambers(_run_preset))
	psychosis.setup(drum.module_ids())
	_ampoules_used = 0
	_cooldown_left = 0.0
	_cooldown_total = 0.0
	last_spin = {}
	wheel.reset()
	_started = true
	_sent_psychosis = []
	_refresh_psychosis()
	Events.drum_changed.emit()
	Events.trophy_slots_changed.emit()
	started.emit()


## The rewards of task 8 work in a run of `preset` (rules §8б): `run/rewards`
## 1, the tier (`run/structure` 1, R-39) and the preset 3, 4А or the loop (§8в).
## The same as game-developer's TierRewards.rewards_on.
static func rewards_on(preset: int) -> bool:
	return Tuning.f(REWARDS_KEY, 1.0) >= 0.5 and roundi(TierPlan.tuned(&"run/structure")) == 1 \
			and DrumPresets.takes_rewards(preset)


## The drum of this run is the rewards' one (rules §8б).
func rewards() -> bool:
	return _started and _rewards


## The drum of this run is the loop of task 10 (rules §8в).
func is_loop() -> bool:
	return DrumPresets.is_loop(preset()) and is_enabled()


## Rules §8в.6-8 with §8ящ (`[АВТОР]` 16.12: «удар точно должен быть отдельно»):
## the loop's shot - F (`drum_fire`, the pad's RB), never the strong strike.
## Charged, the chamber under the hammer fires (empty ones skipped) - a module
## (module_cast; an aim chamber at the cursor, as Q's) or a passive's misfire,
## which spends the charge too («ОСЕЧКА · «Имя»»); the drum turns on and the
## cooldown begins. Uncharged (or no live enemies, or a breakdown's silence,
## §8яу.9) nothing: `outcome` LOOP_EMPTY. Out of the loop: `charged` false,
## `outcome` empty. Returns {charged, outcome, module}.
func loop_shot() -> Dictionary:
	var out := {"charged": false, "outcome": &"", "module": ModuleDb.NONE}
	if not _started or not is_loop():
		return out
	out["outcome"] = LOOP_EMPTY
	if not can_act():
		return out
	# §8т.8: in a fixer's field a misfire, the charge spent.
	if is_jammed():
		var jam := _jam_misfire(VIA_F)
		out["outcome"] = LOOP_MISFIRE
		out["module"] = jam["module"]
		return out
	# Task 66.10а: the wheel holds the hammer - F fires the current chamber, no draw,
	# and the hammer stays on it. Task 70.3: an empty stand (a passive or an empty
	# chamber under it, WHEEL.stops_all) - its dry click, a misfire with no psychosis.
	var held := _wheel_settled()
	var at := drum.hammer
	if not held:
		_draw_hammer()
	var result := drum.fire_chamber(false, _rng, 0.0, not held)
	if held:
		drum.hammer = at
		if result["outcome"] == Drum.OUT_MODULE:
			wheel.shots += 1
	result["via"] = VIA_F
	_start_cooldown(_tune(&"drum/cooldown") * setup_share(result))
	var module: StringName = result["module"]
	out["module"] = module
	if result["outcome"] == Drum.OUT_MODULE:
		out["charged"] = true
		out["outcome"] = LOOP_SHOT
	else:
		out["outcome"] = LOOP_MISFIRE
	_resolve_shot(result)
	# Task 70.3: the stand's last shot (`drum/wheel_shots_per_stand`) - the click at once.
	if held and wheel.spent():
		_wheel_click(wheel.click(drum, _rng, false))
	return out


## §8ям.10: a roulette's draw on (draw set) - the next chamber is not known.
func is_drawn() -> bool:
	return draw.is_valid()


## §8ям.10: the hammer put on the chamber `draw` picks, before a shot.
func _draw_hammer() -> void:
	if not draw.is_valid():
		return
	var chamber := int(draw.call(drum, _rng))
	if chamber >= 0 and chamber < drum.chamber_count():
		drum.hammer = chamber


## Rules §8яб.7 (task 23, game-developer2's), §8ящ: what F's shot would fire now
## (loop_shot()) - the module's id, ModuleDb.NONE for nothing (out of the loop, not
## ready, no live enemies, a fixer's field, an empty or a passive chamber).
func shot_under_hammer() -> StringName:
	# §8ям.10: a roulette's draw - not known before the shot (the wheel's chamber is, 66.10а).
	if not _started or not is_loop() or not can_act() or is_jammed() or (is_drawn() and not wheel_holds()):
		return ModuleDb.NONE
	var chamber := drum.shot_chamber(skip_empty())
	if drum.is_empty_chamber(chamber) or drum.is_passive_chamber(chamber):
		return ModuleDb.NONE
	return drum.module_at(chamber)


## Rules §8в.5: a swing of the fists (a strike out of a dash too) that hit
## someone charges the loop's drum - `drum/charge_per_hit` off the cooldown.
## Not out of the loop, not a swing that missed. Returns how much was cut.
func charge_by_fists(hits: int) -> float:
	if hits <= 0 or not is_loop():
		return 0.0
	var cut := cut_cooldown(_tune(&"drum/charge_per_hit"), 0.0)
	if cut > 0.0:
		charged.emit(cut)
	return cut


## Rules §8яу.12-16 (task 50): Q of the loop and of step 3's rewards' drum -
## charged, the drum spins (Events.drum_spun: 2-3 turns on the arm and the
## circle) and fires a loaded chamber drawn with equal chance (the decree's or
## «Лента»'s draw while one is set: only the firing ones): an active one its
## shot, no strong blow; a passive one its misfire; an overclocked one
## +psychosis. The hammer past it. The charge spent as by the strike - a
## misfire's `drum/q_misfire_cost` of it with «Храповик» (`drum/ratchet`); the
## hero held `drum/skip_lock`. Uncharged, no live enemies, in a breakdown's
## silence (§8яу.9): nothing, no pause. A fixer's field: the drawn one misfires.
func spin_shot() -> bool:
	var loaded := drum.loaded_chambers()
	if not can_act() or loaded.is_empty():
		return _deny()
	last_spin = drum.under_hammer()
	last_spin["via"] = VIA_Q
	var chamber: int = int(draw.call(drum, _rng)) if draw.is_valid() else loaded[_rng.randi_range(0, loaded.size() - 1)]
	if is_jammed():
		drum.hammer = chamber
		_jam_misfire(VIA_Q)
	else:
		var result := drum.fire_at(chamber, _rng)
		result["via"] = VIA_Q
		var share := setup_share(result)
		if result["outcome"] == Drum.OUT_MISFIRE and _tune(&"drum/ratchet") >= 0.5:
			share = clampf(_tune(&"drum/q_misfire_cost"), 0.0, 1.0)
		_start_cooldown(_tune(&"drum/cooldown") * share)
		_resolve_shot(result)
	Events.drum_spun.emit()
	skip_locked.emit(_tune(&"drum/skip_lock"))
	return true


## Task 66.10а (rules «Пробник вертушки», the author 16.12): the wheel holds the hammer -
## `drum/wheel` 1, the loop, a firing chamber in the drum (none: F as before the wheel).
func wheel_holds() -> bool:
	return _started and is_loop() and WHEEL.is_on() and not WHEEL.firing(drum).is_empty()


## The share of the wheel's wait still left (the widget's ring); -1 while it does not hold.
func wheel_share() -> float:
	return wheel.share_left() if wheel_holds() else -1.0


## Q under the wheel: nothing (no sound, no pause); with `drum/wheel_q_click` 1 the
## click now, F's recharge (`drum/cooldown`, as a shot's) its price - F ready, live
## enemies, no fixer's field, two firing chambers at least (else denied).
func wheel_q() -> bool:
	if not WHEEL.q_clicks():
		return false
	if not can_act() or is_jammed() or not _wheel_settled() or WHEEL.firing(drum).size() < 2:
		return _deny()
	_start_cooldown(_tune(&"drum/cooldown"))
	_wheel_click(wheel.click(drum, _rng, true))
	return true


## wheel_holds(), the hammer first settled off a chamber the wheel never stops on.
func _wheel_settled() -> bool:
	if not wheel_holds():
		return false
	var from := wheel.settle(drum)
	if from >= 0:
		_wheel_click({"from": from, "to": drum.hammer, "settled": true})
	return true


## The fight's `delta` on the wheel (advance(): it stands as the cooldown does).
func _tick_wheel(delta: float) -> void:
	if not _wheel_settled():
		return
	var click := wheel.advance(drum, _rng, delta)
	if not click.is_empty():
		_wheel_click(click)


func _wheel_click(click: Dictionary) -> void:
	wheel_clicked.emit(click)
	Events.drum_changed.emit()


## A seed for the loop's psychosis (its phantoms) out of the drum's generator:
## a run's phantoms come by its seed. In the loop the drum draws nothing that
## changes a shot (no tax, no random chamber).
func loop_seed() -> int:
	return _rng.randi() if _rng != null else 0


## Rules §8в.12: the breakdown leaves psychosis at `total` (base + accumulated),
## the base kept. Returns the psychosis now.
func set_psychosis_total(total: float) -> float:
	if not _psychosis_on():
		return 0.0
	var base := Psychosis.base(drum.module_ids())
	psychosis.accumulated = clampf(total - base, 0.0, Psychosis.accumulated_cap(drum.module_ids()))
	_refresh_psychosis()
	return psychosis_total()


## Rules §8в.12 (R-51): the boss dead, the loop's accumulated psychosis is 0,
## the base of the modules kept. Out of the loop nothing. Returns what was taken.
func clear_psychosis() -> float:
	if not is_loop() or not _psychosis_on():
		return 0.0
	# §8яа.5: a boss down - to the floor (the old rules: nought).
	var taken := psychosis.to_floor() if floor_on() else psychosis.relieve(psychosis.accumulated)
	_refresh_psychosis()
	return taken


## Rules §8в.12: the scrap of a room cleared now is multiplied by this - 1, or
## at psychosis 40+ `scrap/psychosis_40`, at 70+ `scrap/psychosis_70`; in the
## loop with the rewards of §8б only (df8b51d).
func scrap_scale() -> float:
	if not is_loop() or not rewards():
		return 1.0
	return PsychosisLoop.scrap_scale_of(psychosis_total())


## Rules §8т.8 (task 21, the author): the hero in a fixer's field (FixerZone,
## after its warning) - the drum jammed: no recharge, neither by the time nor by
## the fists; a shot a misfire, its charge spent. Out of the field the recharge
## goes on where it stood. Nothing else touches the drum so.
func is_jammed() -> bool:
	return FixerZone.holds_hero()


## Rules §8яу.9 (task 50, the author: «ок»): in a breakdown the loop's drum is
## silent while `psychosis/break_silent` is 1 - it neither charges nor fires
## (the strike uncharged, Q nothing); 0 - as before §8яу.
func is_silenced() -> bool:
	return is_loop() and is_inside_tree() and PsychosisLoop.tuned(&"psychosis/break_silent") >= 0.5 \
			and PsychosisLoop.breaking(get_tree()) and not _overheat()


## «Шунт» (§8яу.20): its half pace now - a breakdown with drum/overheat on.
func _overheat() -> bool:
	return _tune(&"drum/overheat") >= 0.5 and is_inside_tree() and PsychosisLoop.breaking(get_tree())


## Moves the cooldown by `delta` seconds. Does nothing without live enemies,
## with the drum switched off or silenced, jammed, or before setup().
func advance(delta: float) -> void:
	if delta <= 0.0 or not _started or not combat_active or not is_enabled():
		return
	if is_jammed() or is_silenced():
		return
	_tick_wheel(delta)
	if _overheat():
		delta *= 0.5
	if _cooldown_left > 0.0:
		_cooldown_gone += delta
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()


## Rules §8яб.7а: the share of the cooldown a shot's `result` starts - a setup
## module's `drum/setup_cooldown`, any other 1.
func setup_share(result: Dictionary) -> float:
	if result.get("outcome", &"") == Drum.OUT_MODULE and SETUP_MODULES.has(result.get("module", ModuleDb.NONE)):
		return clampf(_tune(&"drum/setup_cooldown"), 0.0, 1.0)
	return 1.0


## The shot. True when the drum acted (a misfire is an act too); false, with
## Events.drum_denied, when it could not.
func fire() -> bool:
	# §8яэ.4 (task 72): the Kadrovik's «Опечатать» - F silent (KadrSeal).
	if KadrSeal.sealed():
		return _deny()
	if is_loop():
		# §8ящ: in the loop F fires the chamber under the hammer (loop_shot).
		if not can_act():
			return _deny()
		loop_shot()
		return true
	if not can_act():
		return _deny()
	# §8т.8: in a fixer's field a misfire.
	if is_jammed():
		_jam_misfire(VIA_F)
		return true
	var result: Dictionary
	_draw_hammer()
	if is_legacy():
		result = drum.fire(mode(), _rng, _drum_tune(&"drum/misfire_per_strong"))
	else:
		# §8б.2: no tax in the rewards' drum.
		var tax := _drum_tune(&"drum/misfire_per_strong") if DrumPresets.misfires(_run_preset) and not _rewards else 0.0
		result = drum.fire_chamber(DrumPresets.is_random(_run_preset), _rng, tax, skip_empty())
	result["via"] = VIA_F
	_start_cooldown(_tune(&"drum/cooldown") * setup_share(result))
	_resolve_shot(result)
	return true


## A shot of the drum went off (`result` Drum's, its `via` set): §8яу.4 - an
## overclocked chamber's shot +`psychosis/overclock_shot` (§8яу.4а, task 64.5: a
## misfire never - a passive one is never overclocked); then said and done -
## Events.drum_fired, the caption, module_cast for a module (casting_overclocked
## set through it).
func _resolve_shot(result: Dictionary) -> void:
	var overclocked := bool(result.get("overclocked", false))
	var outcome: StringName = result["outcome"]
	if overclocked and outcome == Drum.OUT_MODULE:
		add_psychosis(PsychosisLoop.tuned(&"psychosis/overclock_shot"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(shot_caption(result), outcome)
	Events.drum_changed.emit()
	_refresh_psychosis()
	if outcome == Drum.OUT_MODULE:
		casting_overclocked = overclocked
		module_cast.emit(result["module"])
		casting_overclocked = false


## Q. The old drum and 4А: the dry click of the revolver, the chamber under the
## hammer skipped for a full cooldown. Steps 2 and 3: a step one chamber on with
## no cooldown spent, and the hero held `drum/skip_lock` (skip_locked); step 3's
## rewards' drum and the loop (§8яу.12): spin_shot. Only with the drum ready;
## elsewhere Q does nothing.
func dry_click() -> bool:
	if is_loop() and WHEEL.is_on():
		return wheel_q()
	if not is_legacy():
		match DrumPresets.q_mode(_run_preset):
			DrumPresets.Q_STEP:
				return spin_shot() if _rewards else step()
			DrumPresets.Q_LOOP:
				return spin_shot()
			DrumPresets.Q_NONE:
				return _deny()
	elif mode() != Drum.MODE_REVOLVER:
		return _deny()
	if not can_act():
		return _deny()
	var result := drum.dry_click()
	_start_cooldown(_tune(&"drum/cooldown"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(Strings.of(CAPTION_SKIP), Drum.OUT_SKIP)
	Events.drum_changed.emit()
	return true


## Q of steps 2 and 3 without the rewards (rules §3а.3): the drum turns one
## chamber, no cooldown is spent, the hero is busy with it for `drum/skip_lock`.
## Only with the drum ready.
func step() -> bool:
	if not can_act() or DrumPresets.q_mode(_run_preset) != DrumPresets.Q_STEP:
		return _deny()
	var result := drum.step(skip_empty())
	Events.drum_fired.emit(result)
	Events.drum_changed.emit()
	skip_locked.emit(_tune(&"drum/skip_lock"))
	return true


## The spin of the revolver: the hammer lands on a random chamber and the drum is
## locked for `drum/spin_cooldown`. Only in the revolver mode (or 4А), only when ready.
func spin() -> bool:
	if is_loop():
		# §8в.6: no R in the loop.
		return false
	var spins := mode() == Drum.MODE_REVOLVER if is_legacy() else DrumPresets.can_spin(_run_preset)
	if not spins or not can_act():
		return _deny()
	last_spin = drum.spin(_rng)
	_start_cooldown(_tune(&"drum/spin_cooldown"))
	Events.drum_spun.emit()
	Events.drum_changed.emit()
	return true


func can_install(chamber: int, id: StringName) -> bool:
	return drum.can_install(chamber, id)


## Puts a module into a chamber, overclocked with `overclocked` (§8яу.2), and
## refits psychosis to the new base. Returns the module pushed out,
## ModuleDb.NONE for an empty chamber.
func install(chamber: int, id: StringName, overclocked: bool = false) -> StringName:
	var replaced := drum.install(chamber, id, overclocked)
	psychosis.fit(drum.module_ids())
	Events.drum_changed.emit()
	_refresh_psychosis()
	return replaced


## Rules §8ш.3: the storekeeper's exchange - `id` into `chamber` in place of the
## one it holds (Drum.exchange), psychosis refit as after an install. Returns
## the one given up; ModuleDb.NONE, nothing changed, when it may not be done.
func exchange(chamber: int, id: StringName, overclocked: bool = false) -> StringName:
	if not drum.can_exchange(chamber, id):
		return ModuleDb.NONE
	var given := drum.exchange(chamber, id, overclocked)
	psychosis.fit(drum.module_ids())
	Events.drum_changed.emit()
	_refresh_psychosis()
	return given


## Rules §8яф.2 (task 55): the bosses' trophies - four slots outside the chambers,
## one a boss of tiers 1-4; &"" an empty one (Drum.trophy_slots).
func trophy_slots() -> Array[StringName]:
	return drum.trophy_slots()


## §8яф.6: slot `index` for the widget - {id, boss, locked, ready, plan} (Trophies.slot_info).
func trophy_slot(index: int) -> Dictionary:
	return Trophies.slot_info(self, index)


## §8яф.2: trophy `id` into its boss's slot (no chamber, nothing replaced). The slot, -1 when it may not.
func take_trophy(id: StringName) -> int:
	var slot := drum.take_trophy(id)
	if slot >= 0:
		Events.trophy_slots_changed.emit()
		Events.drum_changed.emit()
	return slot


## «Перестановка» (rules §8м.3, game-developer2's): `a` and `b` trade what they
## hold (Drum.swap_chambers: the hammer stays); no cooldown, no psychosis - the
## same modules in the drum. False when it cannot.
func swap_chambers(a: int, b: int) -> bool:
	if not _started or not drum.swap_chambers(a, b):
		return false
	Events.drum_changed.emit()
	return true


## Rules §8м.3: the reorder's screen shut with the hammer on an empty chamber -
## it goes free, with no pause of a turn, onto the next loaded one round the
## circle (the empty ones are skipped, §8б.1). Returns the chamber it left, -1
## when it stayed.
func settle_hammer() -> int:
	if not _started or not skip_empty():
		return -1
	var left := drum.settle_hammer()
	if left >= 0:
		Events.drum_changed.emit()
	return left


## Accumulated psychosis from a mad module or an overclocked shot, times
## `psychosis/gain_scale` (`scaled` false: `amount` as it is). Returns how much
## was really added.
func add_psychosis(amount: float, scaled: bool = true) -> float:
	if not _psychosis_on():
		return 0.0
	var added := psychosis.add(amount, drum.module_ids(), scaled)
	_refresh_psychosis()
	return added


## Cuts the running cooldown by `seconds`, the drum ready no earlier than
## `earliest` seconds after the shot that began it (rules §8б.15, game-developer's
## «Рекуператор»). Returns how much was cut. In the loop (§8в.5) no floor: the
## 4 s hold only for the base cooldown.
func cut_cooldown(seconds: float, earliest: float) -> float:
	# §8т.8: jammed - nothing charges it (the fists, the teacher's «Отличник»);
	# §8яу.9: neither in a breakdown's silence.
	if _cooldown_left <= 0.0 or seconds <= 0.0 or is_jammed() or is_silenced():
		return 0.0
	if _overheat():
		seconds *= 0.5
	if is_loop():
		earliest = 0.0
	var floor_left := maxf(earliest - _cooldown_gone, 0.0)
	var left := clampf(_cooldown_left - seconds, minf(floor_left, _cooldown_left), _cooldown_left)
	var cut := _cooldown_left - left
	_cooldown_left = left
	if cut > 0.0:
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()
		Events.drum_changed.emit()
	return cut


## Takes `amount` of accumulated psychosis off (a reward of the tier, rules
## §8а.9). What was really taken.
func relieve(amount: float) -> float:
	if not _psychosis_on():
		return 0.0
	var taken := psychosis.relieve(amount)
	_refresh_psychosis()
	return taken


## A rest room. Out of the loop `rest/psychosis_relief` (§5.3). In the loop
## (rules §8в.12) the rest in the middle of the tier takes half the accumulated
## (`psychosis/rest_share`, the base kept), the rest before the boss
## (`before_boss`) nothing. Returns what was taken.
func relieve_rest(before_boss: bool = false) -> float:
	if not _psychosis_on():
		return 0.0
	var taken := 0.0
	if floor_on():
		# Rules §8яа.3, §8яа.5 (the lead): any rest (the one before the boss too) and
		# the stairs - psychosis to the floor, free.
		var before := psychosis_total()
		taken = psychosis.to_floor()
		# §8яд (task 25, section 6): seen and heard - the bar drains, a sigh, the caption.
		if taken > 0.001:
			Events.psychosis_drained.emit(before, psychosis_total())
	elif not is_loop():
		taken = psychosis.relieve_rest()
	elif not before_boss:
		taken = psychosis.relieve(psychosis.accumulated * clampf(PsychosisLoop.tuned(&"psychosis/rest_share"), 0.0, 1.0))
	_refresh_psychosis()
	return taken


## `drum/enabled`: 0 switches the whole drum off; so does the preset 0.
func is_enabled() -> bool:
	return _tune(&"drum/enabled") > 0.5 and preset() != DrumPresets.NONE


## The preset of this run (DrumPresets); before setup() the one the knob says.
func preset() -> int:
	return _run_preset if _started else DrumPresets.of(_tune(&"drum/preset"))


## The drum as it was before the presets (`drum/preset` -1).
func is_legacy() -> bool:
	return preset() == DrumPresets.LEGACY


## The empty chambers are skipped (`drum/empty_mode` 1, the concept; always
## in the rewards' drum, §8б.1).
func skip_empty() -> bool:
	# Task 70.3: the wheel stops on the empty ones too - the shot's chamber is the hammer's.
	if wheel_holds() and WHEEL.stops_all(drum):
		return false
	return _rewards or _tune(&"drum/empty_mode") > 0.5


## Psychosis (its scale and bonus) lives in this run: the old drum and the
## presets 3-6 and the loop (rules §3а.9, DrumPresets.has_psychosis).
func psychosis_shown() -> bool:
	return _psychosis_on()


## Drum.MODE_ROULETTE or Drum.MODE_REVOLVER, from `drum/mode`.
func mode() -> int:
	return Drum.MODE_REVOLVER if _tune(&"drum/mode") > 0.5 else Drum.MODE_ROULETTE


## `drum/peek`.
func peek() -> bool:
	return _tune(&"drum/peek") > 0.5


## The cooldown (or the lock after a spin) is over. Says nothing about enemies.
func is_ready() -> bool:
	return _started and is_enabled() and _cooldown_left <= 0.0


## A press of F would act now: ready, there are live enemies, not silenced (§8яу.9).
func can_act() -> bool:
	return is_ready() and combat_active and not is_silenced()


func cooldown_left() -> float:
	return _cooldown_left


## The length of the running cooldown: `drum/cooldown` or `drum/spin_cooldown`
## as it was when the cooldown started; 0 when none has run yet.
func cooldown_total() -> float:
	return _cooldown_total


## The widget shows the hammer: revolver, peeking on, no spin since the last
## shot; in a preset, steps 1-4А, no spin since the last shot or Q.
func hammer_visible() -> bool:
	# §8ям.10: a roulette's draw - no chamber is under the hammer before the shot.
	if is_drawn():
		return false
	if is_legacy():
		return drum.hammer_visible(mode(), peek())
	if _rewards:
		# §8б.5 (the critic's review): always, after a spin of 4А too - §3.13 off.
		return true
	return DrumPresets.highlights(preset()) and not drum.highlight_hidden


## The misfire number for the widget: Drum.forecast() under the current knobs.
func forecast() -> Dictionary:
	if is_legacy():
		return drum.forecast(mode(), peek(), _drum_tune(&"drum/misfire_per_strong"))
	var tax := _drum_tune(&"drum/misfire_per_strong") if DrumPresets.misfires(preset()) else 0.0
	return drum.forecast_shown(hammer_visible(), tax)


## Psychosis on the 0..100 scale; 0 with the drum switched off.
func psychosis_total() -> float:
	return psychosis.total(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_base() -> float:
	return Psychosis.base(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_accumulated() -> float:
	return psychosis.accumulated if _psychosis_on() else 0.0


## Rules §8яу.18 (task 50): psychosis over the floor - psychosis less the floor
## (0 after a rest and a breakdown); what the Psych's cards and the bar read.
func psychosis_over_floor() -> float:
	return maxf(psychosis_total() - psychosis_floor(), 0.0)


## The bonus as a fraction (0.5 is +50 %); none in the loop (rules §8в.12).
func psychosis_bonus() -> float:
	return psychosis.bonus(drum.module_ids()) if _psychosis_on() and not is_loop() else 0.0


## Rules §8яа (task 22): psychosis with a floor - the loop's, `psychosis/floor_mode` 1.
func floor_on() -> bool:
	return is_loop() and _psychosis_on() and PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5


## §8яа.1: the floor now (0 out of floor_on()).
func psychosis_floor() -> float:
	return psychosis.floor_level if floor_on() else 0.0


## §8яа.3: psychosis down by `amount`, not under the floor (a phantom killed).
func relieve_psychosis(amount: float) -> float:
	if not _psychosis_on():
		return 0.0
	var taken := psychosis.relieve(amount)
	_refresh_psychosis()
	return taken


## §8яа: the floor raised to `value` (never down; never over `psychosis/floor_max`,
## §8яу.8), psychosis lifted with it.
func raise_floor_to(value: float) -> float:
	if not floor_on():
		return 0.0
	var before := psychosis.floor_level
	_floor_to(value)
	_refresh_psychosis()
	# Task 62.3: a rise the player sees (a tier's, the roof's) - «КОБАЛЬТ В КРОВИ: N».
	if psychosis.floor_level > before + 0.001:
		Events.caption_requested_for.emit(Strings.of(&"PSY_FLOOR_RAISED") % roundi(psychosis.floor_level), Drum.OUT_GLITCH, FLOOR_CAPTION_SEC)
	return psychosis.floor_level


## Task 62.3: the caption of the floor's rise `raised` (a prick's, a breakdown's):
## `plus` («… · кобальт +N»), or `at_max` («… · кобальт на пределе») when it rose
## nothing because the floor stands at `psychosis/floor_max`.
func floor_words(plus: StringName, at_max: StringName, raised: float) -> String:
	if raised < 0.5 and psychosis.floor_level >= PsychosisLoop.tuned(&"psychosis/floor_max") - 0.001:
		return Strings.of(at_max)
	return Strings.of(plus) % roundi(raised)


## §8яа.4: the breakdown over - psychosis to the floor, then the floor
## +breakdown_floor, never over `psychosis/floor_max` (§8яу.8). The rise it made.
func after_breakdown() -> float:
	psychosis.to_floor()
	var raised := _floor_to(psychosis.floor_level + maxf(PsychosisLoop.tuned(&"psychosis/breakdown_floor"), 0.0))
	_refresh_psychosis()
	return raised


## Rules §8яу.8 (the author: «давай для теста оставим 50»): the floor raised to
## `value`, the breakdown's and the ampoule's rise never over
## `psychosis/floor_max` (a floor already over it stays). The rise it made.
func _floor_to(value: float) -> float:
	var before := psychosis.floor_level
	psychosis.raise_floor_to(minf(value, maxf(PsychosisLoop.tuned(&"psychosis/floor_max"), before)))
	return psychosis.floor_level - before


# --- the ampoule (rules §8яа.3 with §8яа.8а, task 22) ------------------------------------

## The ampoules this run has (`psychosis/ampoules`, read as they are needed: the
## doctor's «Сброс» lands at the shelter's door) less those used.
func ampoules_left() -> int:
	return maxi(roundi(PsychosisLoop.tuned(&"psychosis/ampoules")) - _ampoules_used, 0)


## §8яа.3: an ampoule may be pricked now - one left, psychosis over the floor
## (at the floor it is not spent: the counter grey).
func can_use_ampoule() -> bool:
	return floor_on() and ampoules_left() > 0 and psychosis_total() > psychosis_floor() + 0.001


## §8яд (task 25): the ring by the ampoule's row - full while one may be
## pricked now, empty otherwise (no hold to fill it any more).
func ampoule_hold_share() -> float:
	return 1.0 if can_use_ampoule() else 0.0


## §8яа.3: the prick - psychosis to the floor, the floor +`psychosis/ampoule_floor`
## (the «Стабилизатор»'s -1 a step on the knob; never over `psychosis/floor_max`,
## §8яу.8), the hero still `psychosis/ampoule_sec` (injected: no strikes, no
## dash, no drum; hits land), «УКОЛ · кобальт +N». False when it may not be.
func use_ampoule() -> bool:
	if not can_use_ampoule():
		return false
	_ampoules_used += 1
	psychosis.to_floor()
	var raised := _floor_to(psychosis.floor_level + maxf(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 0.0))
	_refresh_psychosis()
	injected.emit(maxf(PsychosisLoop.tuned(&"psychosis/ampoule_sec"), 0.0))
	Events.caption_requested.emit(floor_words(&"PSY_AMPOULE_USED", &"PSY_AMPOULE_USED_MAX", raised), Drum.OUT_GLITCH)
	ampoule_used.emit()
	return true


## §8яд (task 25, section 4): a press pricks (was a hold of 0.3 s); one press,
## one prick. At the floor it is not spent and says «Психоз на дне», with none
## left «Ампул нет» (ampoule_refused: the hero's caption). §8яа.8а still: the
## first AMPOULE_DEAF s after a screen (the drum's input off, the tree paused)
## it is not read - B closing the pause or the cards never pricks - and a press
## held from then counts only once let go.
func _tick_ampoule(delta: float) -> void:
	if not input_enabled or not floor_on():
		_ampoule_hold = 0.0
		_ampoule_deaf = AMPOULE_DEAF
		return
	var held := Input.is_action_pressed(&"ampoule")
	if _ampoule_deaf > 0.0:
		_ampoule_deaf = maxf(_ampoule_deaf - delta, 0.0)
		if held:
			_ampoule_fresh = false
		return
	if not held:
		_ampoule_fresh = true
		return
	if not _ampoule_fresh:
		return
	_ampoule_fresh = false
	if ampoules_left() <= 0:
		ampoule_refused.emit(AMPOULE_NONE)
	elif not can_use_ampoule():
		ampoule_refused.emit(AMPOULE_AT_FLOOR)
	else:
		use_ampoule()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_ampoule_deaf = AMPOULE_DEAF
		_ampoule_hold = 0.0


func _psychosis_on() -> bool:
	return _started and is_enabled() and (is_legacy() or DrumPresets.has_psychosis(preset()))


## §8т.8: a shot in a fixer's field (by `via`) - a misfire as a passive one's:
## the drum turns one chamber past (no psychosis, an overclocked one's neither:
## nothing fired), the cooldown begins, «ОСЕЧКА · помехи». The result.
func _jam_misfire(via: StringName) -> Dictionary:
	var at := drum.hammer
	var result := drum.step(skip_empty())
	if wheel_holds():
		# Task 66.10а: the wheel's hammer stays put after a shot, a jammed one too.
		drum.hammer = at
	result["outcome"] = Drum.OUT_MISFIRE
	result["misfire_reason"] = Drum.REASON_JAMMED
	result["via"] = via
	_start_cooldown(_tune(&"drum/cooldown"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(shot_caption(result), Drum.OUT_MISFIRE)
	Events.drum_changed.emit()
	return result


## The caption of a shot (rules, section 10.5): the module's name; a misfire
## with why ("ОСЕЧКА · пусто" for an empty chamber, the module's name for the
## tax of the strong ones, «the name» of a passive augment, §8б.1, «помехи» in a
## fixer's field). `result` is what Drum.fire() returned.
static func shot_caption(result: Dictionary) -> String:
	var module: StringName = result.get("module", ModuleDb.NONE)
	var def: ModuleDef = ModuleDb.get_def(module) if module != ModuleDb.NONE else null
	if result.get("outcome", &"") == Drum.OUT_MODULE:
		return def.title if def != null else String(module)
	if result.get("misfire_reason", "") == Drum.REASON_JAMMED:
		return Strings.of(CAPTION_MISFIRE) % Strings.of(CAPTION_JAMMED)
	if result.get("misfire_reason", "") == Drum.REASON_PASSIVE and def != null:
		return Strings.of(CAPTION_PASSIVE) % def.title
	return Strings.of(CAPTION_MISFIRE) % (def.title if def != null else Strings.of(CAPTION_EMPTY))


func _deny() -> bool:
	# A switched-off drum is silent: F simply does not exist.
	if _started and is_enabled():
		Events.drum_denied.emit()
	return false


func _start_cooldown(seconds: float) -> void:
	_cooldown_total = maxf(seconds, 0.0)
	_cooldown_left = _cooldown_total
	_cooldown_gone = 0.0


## Puts the psychosis bonus on the player's damage keys and reports a change.
func _refresh_psychosis() -> void:
	if not is_inside_tree():
		return
	if _psychosis_on():
		var ids := drum.module_ids()
		# Rules §8в.12: no bonus of damage and defence in the loop.
		var dealt := 1.0 if is_loop() else psychosis.damage_scale(ids)
		var taken := 1.0 if is_loop() else psychosis.damage_taken_scale(ids)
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
	return Tuning.f(key, TUNING[key]) * (DrumPresets.cooldown_scale() if key == &"drum/cooldown" and is_loop() else 1.0)  # 33.8: the loop's ×drum/cooldown_scale


func _drum_tune(key: StringName) -> float:
	return Tuning.f(key, Drum.DEFAULTS[key])
