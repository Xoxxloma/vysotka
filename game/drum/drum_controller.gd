## Runs the drum in a fight: holds the Drum and Psychosis models, the cooldown,
## the black chamber recharge and the keys `drum_fire` / `drum_click` / `drum_spin`.
## It does not perform effects: a fired module goes out as `module_cast`, a glitch
## as `glitch_cast`, and ModuleEffects and Glitches take it from there.
##
## Time moves only through advance(), which _physics_process calls, so the node
## stands still while the tree is paused. Timers also stand while `combat_active`
## is false: the drum works only with live enemies in the room.
## Rules: docs/features/drum-brawl/design.md, sections 3, 5 and 6.
##
## The presets (rules §3а, DrumPresets): `drum/preset` is read at setup() and
## holds for the run (a change starts a new run: RunOverlay). 0 is no drum; 1-6
## lay the preset's chambers; -1 is the drum as it was (`drum/mode`, `drum/peek`).
## In a preset Q is a step (2, 3: the hero is held `drum/skip_lock`, see
## skip_locked) or the revolver's dry click (4А); R spins only in 4А; the cursed
## chamber glitches every time in 3-4Б (`drum/cursed_always`), after its
## recharge in the concept; psychosis lives only where a cursed chamber is.
##
## The rewards of task 8 (rules §8б, rewards()): with `run/rewards` 1 and the
## preset 3 or 4А the drum starts with the wave alone (Drum.setup_augments),
## the empty chambers and the sealed cursed one skipped, no tax; a passive
## augment's chamber misfires; the cursed one is unsealed with
## `drum/cursed_unseal` augments in the drum; in step 3 a step off a passive
## one or the opened cursed one costs `drum/passive_skip_cost` of the
## cooldown, and Q does nothing while the hammer has one chamber to stand on;
## the next chamber is lit always, after a spin of 4А too (§8б.5).
##
## The loop of task 10 (rules §8в, DrumPresets.LOOP, `drum/preset` 7): no F, no
## R. The fists charge the drum (charge_by_fists, `drum/charge_per_hit` a swing
## that hit; «Рекуператор» through cut_cooldown, neither under the 4 s floor),
## the strong strike fires the chamber under the hammer (strike_shot,
## game-developer's Strike): a module, the cursed blast (cursed_cast, +12
## psychosis and the blindness, whatever psychosis is) or a passive's misfire
## that spends the charge; the drum turns on and the cooldown begins. Q turns
## the chamber under the hammer past, unfired, only charged: off a passive for
## `drum/passive_skip_cost` of the cooldown, off a module or the cursed one for
## the cooldown (`drum/q_cost_mode` 0) or a recharge of `drum/q_recharge` the
## fists do not speed (1). No live enemies: the strike is uncharged, the drum
## untouched.
class_name DrumController
extends Node

## A module fired. ModuleEffects performs it.
## Rules §8яа.3: the ampoule pricked - the hero still for `seconds`.
signal injected(seconds: float)
signal ampoule_used
## Rules §8яд (task 25, section 4): a press of the ampoule that pricked nothing -
## `reason` AMPOULE_AT_FLOOR (not spent) or AMPOULE_NONE (none left).
signal ampoule_refused(reason: StringName)
signal module_cast(id: StringName)
## A glitch fired. `tier` (0, 1, 2) was taken before the glitch added psychosis.
signal glitch_cast(tier: int)
## Q of steps 2 and 3: the hero is busy with the drum for `seconds` (ModuleEffects holds him).
signal skip_locked(seconds: float)
## setup() laid the drum of a new run (Augments starts over).
signal started
## The loop's cursed shot (rules §8в.11): ModuleEffects' blast round the hero,
## its damage and push times `power` (`drum/cursed_power`).
signal cursed_cast(power: float)
## Rules §8в.5, task 11 (§13.8 «зарядка»): the fists cut `seconds` off the loop's cooldown.
signal charged(seconds: float)

## The group of the drum's controller: game-developer's Strike finds it there.
const GROUP := &"drum_controller"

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
	## Q of steps 2 and 3: the hero is busy with the drum this long.
	&"drum/skip_lock": 0.35,
	## 1: the cursed chamber of steps 3-4Б fires a glitch every time.
	&"drum/cursed_always": 1.0,
	## The concept's empty chambers: 0 a misfire, 1 skipped.
	&"drum/empty_mode": 0.0,
	## Rules §8б.3: the cursed chamber of the rewards' drum is unsealed with this
	## many augments in the drum.
	&"drum/cursed_unseal": 2.0,
	## Rules §8б.4: in step 3 a step with a passive augment under the hammer
	## costs this share of `drum/cooldown`.
	&"drum/passive_skip_cost": 0.5,
	## Rules §8яб.7а (task 23, the critic's): after a setup chamber (SETUP_MODULES)
	## the recharge its shot starts is this share of the cooldown.
	&"drum/setup_cooldown": 0.5,
	## Rules §8в.5: the loop - a swing of the fists that hit someone cuts the
	## cooldown by this much (a swing, not an enemy).
	&"drum/charge_per_hit": 0.4,
	## Rules §8в.9: the loop's Q off a module or the cursed chamber - 0: the
	## cooldown, which the fists charge; 1: the drum charges by itself for
	## `drum/q_recharge`, the fists do not speed it.
	&"drum/q_cost_mode": 0.0,
	&"drum/q_recharge": 5.0,
	## Rules §8л («Храповик»): the loop's Q costs this share of each of its three
	## prices - the cooldown, the passive's part of it, `drum/q_recharge`.
	&"drum/q_step_scale": 1.0,
	## Rules §8в.11: the cursed blast's damage and push times this.
	&"drum/cursed_power": 1.0,
	## Rules §8в.16в: 1 - the module bought before the climb counts towards
	## `drum/cursed_unseal` (§8б.3); 0 - it does not (task-10.cfg).
	&"drum/unseal_bought": 1.0,
}

## What strike_shot() says happened (rules §8в.6-8): a module fired, the cursed
## chamber fired, a passive's misfire (the charge spent), no charge (nothing).
const STRIKE_SHOT := &"shot"
const STRIKE_CURSED := &"cursed"
const STRIKE_MISFIRE := &"misfire"
const STRIKE_EMPTY := &"empty"
## The modules that carry the hero (rules §8в.6): their own blow on arrival
## stands for the strike's.
const CARRIERS: Array[StringName] = [&"lunge", &"ram"]
## Rules §8яб.7а: the setups - they lay a thing for the next shot to use.
const SETUP_MODULES: Array[StringName] = [&"coupling", &"stun", &"ram_drive", &"arson"]

## The knob of task 8 (game-developer's TierRewards registers it; rules §8б).
const REWARDS_KEY := &"run/rewards"

## Captions of a shot (rules, section 10.5): a misfire says why, a glitch what it does.
const CAPTION_MISFIRE := &"SHOT_MISFIRE"
## Rules §8т.8: the misfire's reason in a fixer's field («помехи»).
const CAPTION_JAMMED := &"SHOT_JAMMED"
const CAPTION_EMPTY := &"SHOT_EMPTY"
const CAPTION_GLITCH := &"SHOT_GLITCH"
## What a glitch does, by tier (rules, section 6).
const GLITCH_NAMES: Array[StringName] = [&"SHOT_GLITCH_BLIND", &"SHOT_GLITCH_SHOCK", &"SHOT_GLITCH_RAGE"]
const CAPTION_SKIP := &"SHOT_SKIP"
## Rules §8б.3: the cursed chamber unsealed, for UNSEALED_SEC.
const CAPTION_UNSEALED := &"SHOT_UNSEALED"
const UNSEALED_SEC := 1.5
## Rules §8б.1: a passive augment's misfire names it in «».
const CAPTION_PASSIVE := &"SHOT_PASSIVE"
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
## False: the keys are not read (the room is cleared, the hero is stunned or
## dead, a screen is open). Calls of fire(), dry_click() and spin() still work.
var input_enabled: bool = true
## What the last spin left under the hammer: {chamber, content, module}. Set
## before Events.drum_spun goes out; empty until the first spin of a run.
var last_spin: Dictionary = {}
## Rules §8ям.10 («Русская рулетка», task 31.15): while set, each shot's chamber
## is drawn by it - (drum: Drum, rng) -> the chamber - and the hammer put there
## just before the shot (the loop's strong strike and the old F alike); the
## next chamber is not known before (ChamberMark: «?»). Set and cleared by the
## decree (run/decrees/roulette.gd).
var draw: Callable = Callable()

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
var _ampoules_used: int = 0
var _ampoule_hold: float = 0.0
var _ampoule_deaf: float = 0.0
var _ampoule_fresh: bool = true
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0
## Fight time since the running cooldown began (cut_cooldown's floor).
var _cooldown_gone: float = 0.0
var _recharge_left: float = 0.0
var _recharge_total: float = 0.0
## The loop's Q (`drum/q_cost_mode` 1): the drum charges by itself now, the
## fists and «Рекуператор» do not cut it.
var _self_charging: bool = false
## The modules of this run bought before the climb (note_bought), in the drum or to be.
var _bought: Array[StringName] = []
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


## Starts a run: the starting drum, starting psychosis, an empty black chamber
## whose recharge begins now, the drum ready. All drum randomness comes from `rng`.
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
	_self_charging = false
	_bought.clear()
	last_spin = {}
	_started = true
	_recharge_left = 0.0
	_recharge_total = 0.0
	if _cursed_always():
		drum.load_glitch()
	elif _uses_recharge():
		_start_recharge()
	_sent_psychosis = []
	_unseal_if_due(false)
	_refresh_psychosis()
	Events.drum_changed.emit()
	started.emit()


## The rewards of task 8 work in a run of `preset` (rules §8б): `run/rewards`
## 1, the tier (`run/structure` 1, R-39) and the preset 3, 4А or the loop (§8в).
## The same as game-developer's TierRewards.rewards_on.
static func rewards_on(preset: int) -> bool:
	return Tuning.f(REWARDS_KEY, 1.0) >= 0.5 and roundi(TierPlan.tuned(&"run/structure")) == 1 			and DrumPresets.takes_rewards(preset)


## The drum of this run is the rewards' one (rules §8б).
func rewards() -> bool:
	return _started and _rewards


## The drum of this run is the loop of task 10 (rules §8в).
func is_loop() -> bool:
	return DrumPresets.is_loop(preset()) and is_enabled()


## Rules §8в.6-8, game-developer's Strike at the moment of its blow: the loop's
## shot. Charged, the chamber under the hammer fires - a module (module_cast;
## `carries` for one that brings the hero, its blow on arrival his), the cursed
## one (cursed_cast, +12 psychosis, the blindness) or a passive's misfire, which
## spends the charge too («ОСЕЧКА · «Имя»», the strike uncharged); the drum
## turns on and the cooldown begins. Uncharged (or no live enemies) nothing:
## `outcome` STRIKE_EMPTY. Out of the loop: `charged` false, `outcome` empty.
## Returns {charged, carries, outcome, module}.
func strike_shot() -> Dictionary:
	var out := {"charged": false, "carries": false, "outcome": &"", "module": ModuleDb.NONE}
	if not _started or not is_loop():
		return out
	out["outcome"] = STRIKE_EMPTY
	if not can_act():
		return out
	# §8т.8: in a fixer's field the strike is uncharged, the charge spent.
	if is_jammed():
		var jam := _jam_misfire()
		out["outcome"] = STRIKE_MISFIRE
		out["module"] = jam["module"]
		return out
	_draw_hammer()
	var result := drum.fire_chamber(false, _rng, 0.0, true)
	_start_cooldown(_tune(&"drum/cooldown") * setup_share(result))
	var outcome: StringName = result["outcome"]
	var module: StringName = result["module"]
	out["module"] = module
	if outcome == Drum.OUT_GLITCH:
		# §8в.11: whatever psychosis is, the glitch is the blindness.
		result["tier"] = Glitches.TIER_BLIND
		psychosis.add_glitch(drum.module_ids())
		if _cursed_always():
			drum.load_glitch()
		else:
			_start_recharge()
		out["charged"] = true
		out["outcome"] = STRIKE_CURSED
	elif outcome == Drum.OUT_MODULE:
		out["charged"] = true
		out["outcome"] = STRIKE_SHOT
		out["carries"] = CARRIERS.has(module)
		# Rules §8яа.2 with §8яа.8а (task 22): a shot +3, a handmade one's +5.
		if floor_on():
			psychosis.add(shot_psychosis(module), drum.module_ids())
	else:
		out["outcome"] = STRIKE_MISFIRE
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(shot_caption(result), outcome)
	Events.drum_changed.emit()
	_refresh_psychosis()
	if outcome == Drum.OUT_MODULE:
		module_cast.emit(module)
	elif outcome == Drum.OUT_GLITCH:
		cursed_cast.emit(maxf(_tune(&"drum/cursed_power"), 0.0))
		glitch_cast.emit(Glitches.TIER_BLIND)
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


## Rules §8яб.7 (task 23, game-developer2's): what the strong strike's blow would
## fire now (strike_shot()) - the module's id, STRIKE_CURSED for the cursed
## chamber, ModuleDb.NONE for nothing (out of the loop, not ready, no live
## enemies, a fixer's field, an empty or a passive chamber): the hero's clip of
## the chamber is chosen as his windup begins (HeroLook).
func shot_under_hammer() -> StringName:
	# §8ям.10: a roulette's draw - not known before the shot.
	if not _started or not is_loop() or not can_act() or is_jammed() or is_drawn():
		return ModuleDb.NONE
	var chamber := drum.shot_chamber(skip_empty())
	if chamber == drum.black_chamber():
		return STRIKE_CURSED if drum.glitch_loaded and not drum.sealed else ModuleDb.NONE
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


## The loop's Q (rules §8в.9): charged, the chamber under the hammer is turned
## past unfired (Events.drum_fired with Drum.OUT_STEP). Off a passive one for
## `drum/passive_skip_cost` of the cooldown, which the fists charge, whatever
## the mode; off a module or the cursed one for the cooldown (`drum/q_cost_mode`
## 0) or for `drum/q_recharge` the fists do not speed (1); the hero busy with
## it `drum/skip_lock` (skip_locked). Not with one chamber to stand on: nothing,
## no pause.
func loop_skip() -> bool:
	if not is_loop() or not can_act() or drum.loaded_chambers().size() <= 1 or ShooterEffects.q_blocked():  # §8яс.12: «Лента» no Q
		return _deny()
	var passive := drum.is_passive_chamber(drum.shot_chamber(true))
	var result := drum.step(true)
	# Rules §8л: «Храповик» cuts each of the three prices.
	var scale := maxf(_tune(&"drum/q_step_scale"), 0.0)
	if passive:
		_start_cooldown(_tune(&"drum/cooldown") * maxf(_tune(&"drum/passive_skip_cost"), 0.0) * scale)
	elif _tune(&"drum/q_cost_mode") >= 0.5:
		_start_cooldown(_tune(&"drum/q_recharge") * scale)
		_self_charging = true
	else:
		_start_cooldown(_tune(&"drum/cooldown") * scale)
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(Strings.of(CAPTION_SKIP), Drum.OUT_SKIP)
	Events.drum_changed.emit()
	# df8b51d: the hero busy with the drum, as Q of step 3 (§3а.3).
	skip_locked.emit(_tune(&"drum/skip_lock"))
	return true


## The loop's drum charges by itself after a Q (`drum/q_cost_mode` 1).
func is_self_charging() -> bool:
	return _self_charging and _cooldown_left > 0.0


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


## Moves the cooldown and the black chamber recharge by `delta` seconds. Does
## nothing without live enemies, with the drum switched off or before setup().
## Rules §8т.8 (task 21, the author): the hero in a fixer's field (FixerZone,
## after its warning) - the drum jammed: no recharge, neither by the time nor by
## the fists; a shot a misfire, its charge spent; Q as ever. Out of the field the
## recharge goes on where it stood. Nothing else touches the drum so.
func is_jammed() -> bool:
	return FixerZone.holds_hero()


func advance(delta: float) -> void:
	if delta <= 0.0 or not _started or not combat_active or not is_enabled():
		return
	# §8т.8: jammed - the cooldown and the cursed chamber's recharge stand.
	if is_jammed():
		return
	if _cooldown_left > 0.0:
		_cooldown_gone += delta
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()
	if _recharge_left > 0.0 and _uses_recharge():
		_recharge_left = maxf(_recharge_left - delta, 0.0)
		if _recharge_left <= 0.0:
			_load_glitch()


## Rules §8яб.7а: the share of the cooldown a shot's `result` starts - a setup
## module's `drum/setup_cooldown`, any other 1.
func setup_share(result: Dictionary) -> float:
	if result.get("outcome", &"") == Drum.OUT_MODULE and SETUP_MODULES.has(result.get("module", ModuleDb.NONE)):
		return clampf(_tune(&"drum/setup_cooldown"), 0.0, 1.0)
	return 1.0


## The shot. True when the drum acted (a misfire is an act too); false, with
## Events.drum_denied, when it could not.
func fire() -> bool:
	if is_loop():
		# §8в.6: no F in the loop - the strong strike fires.
		return false
	if not can_act():
		return _deny()
	# §8т.8: in a fixer's field a misfire.
	if is_jammed():
		_jam_misfire()
		return true
	var result: Dictionary
	_draw_hammer()
	if is_legacy():
		result = drum.fire(mode(), _rng, _drum_tune(&"drum/misfire_per_strong"))
	else:
		# §8б.2: no tax in the rewards' drum.
		var tax := _drum_tune(&"drum/misfire_per_strong") if DrumPresets.misfires(_run_preset) and not _rewards else 0.0
		result = drum.fire_chamber(DrumPresets.is_random(_run_preset), _rng, tax, skip_empty())
	_start_cooldown(_tune(&"drum/cooldown") * setup_share(result))
	var outcome: StringName = result["outcome"]
	var module: StringName = result["module"]
	var tier := 0
	if outcome == Drum.OUT_GLITCH:
		# Severity goes by psychosis at the moment of the shot; the glitch adds after.
		tier = psychosis.tier(drum.module_ids())
		result["tier"] = tier
		psychosis.add_glitch(drum.module_ids())
		if _cursed_always():
			drum.load_glitch()
		else:
			_start_recharge()
	var caption := shot_caption(result)
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(caption, outcome)
	Events.drum_changed.emit()
	_refresh_psychosis()
	if outcome == Drum.OUT_MODULE:
		module_cast.emit(module)
	elif outcome == Drum.OUT_GLITCH:
		glitch_cast.emit(tier)
	return true


## Q. The old drum and 4А: the dry click of the revolver, the chamber under the
## hammer skipped for a full cooldown. Steps 2 and 3: a step one chamber on with
## no cooldown spent, and the hero held `drum/skip_lock` (skip_locked). Only with
## the drum ready; elsewhere Q does nothing.
func dry_click() -> bool:
	if not is_legacy():
		match DrumPresets.q_mode(_run_preset):
			DrumPresets.Q_STEP:
				return step()
			DrumPresets.Q_LOOP:
				return loop_skip()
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


## Q of steps 2 and 3 (rules §3а.3): the drum turns one chamber, no cooldown is
## spent, the hero is busy with it for `drum/skip_lock`. Only with the drum ready.
## In the rewards' drum (§8б.4) a step with a passive augment or the opened
## cursed chamber under the hammer costs `drum/passive_skip_cost` of
## `drum/cooldown`; with one chamber to stand on Q does nothing, no pause.
func step() -> bool:
	if not can_act() or DrumPresets.q_mode(_run_preset) != DrumPresets.Q_STEP:
		return _deny()
	if _rewards and drum.loaded_chambers().size() <= 1:
		return _deny()
	var under := drum.shot_chamber(skip_empty())
	var costly := _rewards and (drum.is_passive_chamber(under) or under == drum.black_chamber())
	var result := drum.step(skip_empty())
	if costly:
		_start_cooldown(_tune(&"drum/cooldown") * maxf(_tune(&"drum/passive_skip_cost"), 0.0))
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


## Puts a module into a chamber (0..5) and refits psychosis to the new base.
## Returns the module pushed out, ModuleDb.NONE for an empty chamber. In the
## rewards' drum the cursed chamber is unsealed when the drum has
## `drum/cursed_unseal` augments now (§8б.3).
func install(chamber: int, id: StringName) -> StringName:
	var replaced := drum.install(chamber, id)
	_bought.erase(replaced)
	psychosis.fit(drum.module_ids())
	_unseal_if_due(true)
	Events.drum_changed.emit()
	_refresh_psychosis()
	return replaced


## Rules §8ш.3: the storekeeper's exchange - `id` into `chamber` in place of the
## one it holds (Drum.exchange), psychosis refit as after an install. Returns
## the one given up; ModuleDb.NONE, nothing changed, when it may not be done.
func exchange(chamber: int, id: StringName) -> StringName:
	if not drum.can_exchange(chamber, id):
		return ModuleDb.NONE
	var given := drum.exchange(chamber, id)
	_bought.erase(given)
	psychosis.fit(drum.module_ids())
	_unseal_if_due(true)
	Events.drum_changed.emit()
	_refresh_psychosis()
	return given


## «Перестановка» (rules §8м.3, game-developer2's): `a` and `b` trade what they
## hold (Drum.swap_chambers: the cursed chamber and the hammer stay); no
## cooldown, no psychosis - the same modules in the drum. False when it cannot.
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


## Accumulated psychosis from a mad module, times `psychosis/gain_scale`
## (`scaled` false: `amount` as it is). Returns how much was really added.
func add_psychosis(amount: float, scaled: bool = true) -> float:
	if not _psychosis_on():
		return 0.0
	var added := psychosis.add(amount, drum.module_ids(), scaled)
	_refresh_psychosis()
	return added


## Cuts the running cooldown by `seconds`, the drum ready no earlier than
## `earliest` seconds after the shot that began it (rules §8б.15, game-developer's
## «Рекуператор»). Returns how much was cut. In the loop (§8в.5) no floor: the
## 4 s hold only for the base cooldown; nothing while the drum charges by itself
## after a Q (§8в.9).
func cut_cooldown(seconds: float, earliest: float) -> float:
	# §8т.8: jammed - nothing charges it (the fists, the teacher's «Отличник»).
	if _cooldown_left <= 0.0 or seconds <= 0.0 or is_jammed():
		return 0.0
	if is_loop():
		if _self_charging:
			return 0.0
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


## The player entered a rest room. Returns how much psychosis was taken away.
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
	return _rewards or _tune(&"drum/empty_mode") > 0.5


## Psychosis (its scale, bonus and glitches) lives in this run: the old drum and
## the presets with a cursed chamber (rules §3а.9).
func psychosis_shown() -> bool:
	return _psychosis_on()


## The cursed chamber of 3-4Б fires a glitch every time: it is loaded again at once.
func _cursed_always() -> bool:
	var run := preset()
	return run != DrumPresets.LEGACY and DrumPresets.has_cursed(run) \
			and not DrumPresets.cursed_by_recharge(run) and _tune(&"drum/cursed_always") > 0.5


## The black chamber loads its glitch after a recharge: the old drum, the concept,
## 3-4Б with `drum/cursed_always` 0.
func _uses_recharge() -> bool:
	var run := preset()
	if run == DrumPresets.LEGACY:
		return true
	return DrumPresets.has_cursed(run) and not _cursed_always()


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


## The bonus as a fraction (0.5 is +50 %); none in the loop (rules §8в.12).
func psychosis_bonus() -> float:
	return psychosis.bonus(drum.module_ids()) if _psychosis_on() and not is_loop() else 0.0


## Rules §8яа (task 22): psychosis with a floor - the loop's, `psychosis/floor_mode` 1.
func floor_on() -> bool:
	return is_loop() and _psychosis_on() and PsychosisLoop.tuned(&"psychosis/floor_mode") >= 0.5


## §8яа.1: the floor now (0 out of floor_on()).
func psychosis_floor() -> float:
	return psychosis.floor_level if floor_on() else 0.0


## §8яа.2: what a shot of `module` adds - a handmade one's `psychosis/shot_handmade`,
## any other's (a trophy's too) `psychosis/shot`.
static func shot_psychosis(module: StringName) -> float:
	var def := ModuleDb.get_def(module)
	return PsychosisLoop.tuned(&"psychosis/shot_handmade" if def != null and def.handmade else &"psychosis/shot")


## §8яа.3: psychosis down by `amount`, not under the floor (a phantom killed).
func relieve_psychosis(amount: float) -> float:
	if not _psychosis_on():
		return 0.0
	var taken := psychosis.relieve(amount)
	_refresh_psychosis()
	return taken


## §8яа: the floor raised to `value` (never down), psychosis lifted with it.
func raise_floor_to(value: float) -> float:
	if not floor_on():
		return 0.0
	var now := psychosis.raise_floor_to(value)
	_refresh_psychosis()
	return now


## §8яа.4: the breakdown over - psychosis to the floor, then the floor +breakdown_floor.
func after_breakdown() -> float:
	psychosis.to_floor()
	var raised := maxf(PsychosisLoop.tuned(&"psychosis/breakdown_floor"), 0.0)
	psychosis.raise_floor_to(psychosis.floor_level + raised)
	_refresh_psychosis()
	return raised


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
## (the «Стабилизатор»'s -1 a step on the knob), the hero still
## `psychosis/ampoule_sec` (injected: no strikes, no dash, no drum; hits land),
## «УКОЛ · дно +N». False when it may not be.
func use_ampoule() -> bool:
	if not can_use_ampoule():
		return false
	_ampoules_used += 1
	psychosis.to_floor()
	var raised := maxf(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 0.0)
	psychosis.raise_floor_to(psychosis.floor_level + raised)
	_refresh_psychosis()
	injected.emit(maxf(PsychosisLoop.tuned(&"psychosis/ampoule_sec"), 0.0))
	Events.caption_requested.emit(Strings.of(&"PSY_AMPOULE_USED") % roundi(raised), Drum.OUT_GLITCH)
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
	return _started and is_enabled() and (is_legacy() or DrumPresets.has_cursed(preset()))


## The caption of a shot (rules, section 10.5): the module's name; a misfire
## with why ("ОСЕЧКА · пусто" for an empty or the empty black chamber, the
## module's name for the tax of the strong ones, «the name» of a passive
## augment, §8б.1); a glitch with what it does.
## `result` is what Drum.fire() returned, with `tier` for a glitch.
## §8т.8: a shot in a fixer's field - a misfire as a passive one's: the drum
## turns one chamber past (the cursed one too: no glitch, no psychosis; its
## glitch stays loaded), the cooldown begins, «ОСЕЧКА · помехи». The result.
func _jam_misfire() -> Dictionary:
	var result := drum.step(skip_empty())
	result["outcome"] = Drum.OUT_MISFIRE
	result["misfire_reason"] = Drum.REASON_JAMMED
	_start_cooldown(_tune(&"drum/cooldown"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(shot_caption(result), Drum.OUT_MISFIRE)
	Events.drum_changed.emit()
	return result


static func shot_caption(result: Dictionary) -> String:
	var module: StringName = result.get("module", ModuleDb.NONE)
	var def: ModuleDef = ModuleDb.get_def(module) if module != ModuleDb.NONE else null
	match result.get("outcome", &""):
		Drum.OUT_MODULE:
			return def.title if def != null else String(module)
		Drum.OUT_GLITCH:
			var tier := clampi(result.get("tier", 0), 0, GLITCH_NAMES.size() - 1)
			return Strings.of(CAPTION_GLITCH) % Strings.of(GLITCH_NAMES[tier])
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


## Rules §8в.16в: `id` was bought before the climb (RunDirector.buy_module) -
## with `drum/unseal_bought` 0 it does not count towards the unsealing.
func note_bought(id: StringName) -> void:
	if not _bought.has(id):
		_bought.append(id)


## The augments that count towards the unsealing (§8б.3): all in the drum, the
## bought one only with `drum/unseal_bought` 1 (§8в.16в).
func unseal_count() -> int:
	var count := 0
	var bought_counts := _tune(&"drum/unseal_bought") >= 0.5
	for id in drum.module_ids():
		if bought_counts or not _bought.has(id):
			count += 1
	return count


## How many modules in the drum open the cursed chamber now (Augments.draw_offer
## «Срыв Неверова»): `drum/cursed_unseal`, more by the bought ones not counted.
func unseal_at() -> int:
	return roundi(_tune(&"drum/cursed_unseal")) + drum.module_ids().size() - unseal_count()


## §8б.3: the sealed cursed chamber opens with `drum/cursed_unseal` augments
## in the drum (all of them: the start's, bought, active and passive; the
## bought one by `drum/unseal_bought`, §8в.16в); `announce`: «КАМОРА ВСКРЫТА»
## for UNSEALED_SEC.
func _unseal_if_due(announce: bool) -> void:
	if not drum.sealed or unseal_count() < roundi(_tune(&"drum/cursed_unseal")):
		return
	drum.sealed = false
	if announce:
		Events.caption_requested_for.emit(Strings.of(CAPTION_UNSEALED), Drum.OUT_GLITCH, UNSEALED_SEC)


func _start_cooldown(seconds: float) -> void:
	_self_charging = false
	_cooldown_total = maxf(seconds, 0.0)
	_cooldown_left = _cooldown_total
	_cooldown_gone = 0.0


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
