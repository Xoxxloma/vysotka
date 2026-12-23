## Runs the drum in a fight: the Drum and Psychosis models, the cooldown and the keys `drum_fire` / `drum_click` /
## `drum_spin`; a fired module goes out as `module_cast` for ModuleEffects. Rules §3, §5, the loop §8в (§8д.21: the
## only drum), the rewards §8б, the overclock §8яу (no cursed chamber); the wheel's probe: drum/drum_wheel.gd.
class_name DrumController
extends Node

## Rules §8яа.3: the ampoule pricked - the hero still for `seconds`.
signal injected(seconds: float)
signal ampoule_used
## Rules §8яд: a press of the ampoule that pricked nothing - `reason` AMPOULE_AT_FLOOR (not spent) or
## AMPOULE_NONE (none left).
signal ampoule_refused(reason: StringName)
## A module fired. ModuleEffects performs it (casting_overclocked says how).
signal module_cast(id: StringName)
## The loop's Q: the hero is busy with the drum for `seconds` (ModuleEffects holds him).
signal skip_locked(seconds: float)
## setup() laid the drum of a new run (Augments starts over).
signal started
## Rules §8в.5: the fists cut `seconds` off the loop's cooldown.
signal charged(seconds: float)
## The wheel's probe (`drum/wheel`): the hammer clicked on - DrumWheel.click's {from, to, module, stood,
## shots, q}; `settled` true when it only left a chamber the wheel never stops on (no click: no sound,
## no record).
signal wheel_clicked(click: Dictionary)

## The wheel's probe (drum/drum_wheel.gd).
const WHEEL := preload("res://drum/drum_wheel.gd")
## The wheel's knobs listed among the drum's (DebugHud.KNOB_TABLES and tuning.cfg read the classes'
## tables); their defaults stay drum_wheel.gd's.
const TUNING_OWN := WHEEL.TUNING

## Keys this script owns. `drum/misfire_per_strong` has its default in
## Drum.DEFAULTS, the psychosis keys in Psychosis.DEFAULTS.
const TUNING: Dictionary[StringName, float] = {
	## §3.3 with §3а.1: the recharge, × `drum/cooldown_scale` (_tune).
	&"drum/cooldown": 6.0,
	## Rules §8ян.7: `drum/cooldown` × this as each recharge begins - the shot, Q, a jammed misfire;
	## outside the cap of §8б.15, as the fists' charge. Never under COOLDOWN_SCALE_LEAST.
	&"drum/cooldown_scale": 0.75,
	&"drum/enabled": 1.0,
	## The loop's Q: the hero is busy with the drum this long.
	&"drum/skip_lock": 0.35,
	## Rules §8яб.7а: after a setup chamber (SETUP_MODULES) the recharge its shot starts is this share of
	## the cooldown.
	&"drum/setup_cooldown": 0.5,
	## Rules §8в.5: the loop - a swing of the fists that hit someone cuts the
	## cooldown by this much (a swing, not an enemy).
	&"drum/charge_per_hit": 0.4,
	## Rules §8яу.16: «Храповик» (`drum/ratchet` 1 while bought, MetaPerks) - a misfire through Q costs
	## this share of the charge.
	&"drum/q_misfire_cost": 0.5,
	&"drum/ratchet": 0.0,
	## §8яу.20 («Шунт»: the crossing sets it): in a breakdown the drum fires, charging at half the pace
	## (time, fists).
	&"drum/overheat": 0.0,
}

## What loop_shot() says happened (rules §8в.6-8, §8ящ): a module fired, a
## passive's misfire (the charge spent), no charge (nothing).
const LOOP_SHOT := &"shot"
const LOOP_MISFIRE := &"misfire"
const LOOP_EMPTY := &"empty"
## Rules §8яу.33: which key fired a shot (its record's `via`). §8ящ: F's and Q's only, never the strong
## strike.
const VIA_Q := &"q"
const VIA_F := &"f"
## Rules §8яб.7а: the setups - they lay a thing for the next shot to use.
const SETUP_MODULES: Array[StringName] = [&"stun", &"arson"]
## `drum/cooldown_scale` is never under this.
const COOLDOWN_SCALE_LEAST := 0.05

## The rewards' switch (TierRewards registers it; rules §8б).
const REWARDS_KEY := &"run/rewards"

## Captions of a shot (rules, section 10.5): a misfire says why.
const CAPTION_MISFIRE := &"SHOT_MISFIRE"
## Rules §8т.8: the misfire's reason in a fixer's field («помехи»).
const CAPTION_JAMMED := &"SHOT_JAMMED"
const CAPTION_EMPTY := &"SHOT_EMPTY"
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
## Rules §8ям.10 («Русская рулетка»): while set, each shot's chamber is drawn by
## it - (drum: Drum, rng) -> the chamber - and the hammer put there just before
## the shot (F and Q alike); the next chamber is not known before (ChamberMark: «?»). Set and cleared by the
## decree (run/decrees/roulette.gd) and «Пулемётная лента» (ShooterEffects).
var draw: Callable = Callable()
## Rules §8яу.3: the module module_cast is casting now comes from an overclocked
## chamber (ModuleEffects scales it); false outside a cast.
var casting_overclocked: bool = false
## Rules §8яф.6: the trophies' say on a slot's info - (info: Dictionary) -> void, it fills the info's
## plan, count and count_most (Trophies sets it as it takes the drum).
var slot_say: Callable = Callable()

var _rng: RandomNumberGenerator
var _started: bool = false
## The drum of the rewards in this run (rules §8б), fixed at setup().
var _rewards: bool = false
## Rules §8яа.3: the ampoules used this run, the hold of the action, its deaf time after a screen, a
## press let go since. §8яд: the ampoule pricks on a press - no hold.
const AMPOULE_HOLD := 0.0
## Why a press pricked nothing (ampoule_refused; the hero's caption says it).
const AMPOULE_AT_FLOOR := &"at_floor"
const AMPOULE_NONE := &"none"
const AMPOULE_DEAF := 0.2
## «КОБАЛЬТ В КРОВИ: N» as a tier or the roof raises the floor stays this long.
const FLOOR_CAPTION_SEC := 2.0
var _ampoules_used: int = 0
var _ampoule_hold: float = 0.0
var _ampoule_deaf: float = 0.0
var _ampoule_fresh: bool = true
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0
## total, base, accumulated as last sent in Events.psychosis_changed.
var _sent_psychosis: Array[float] = []


func _ready() -> void:
	add_to_group(Groups.DRUM_CONTROLLER)
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in TUNING:
		_tune(key)
	for key: StringName in Drum.DEFAULTS:
		_drum_tune(key)
	Psychosis.register_tuning()
	WHEEL.register()


func _enter_tree() -> void:
	if not Tuning.value_changed.is_connected(_on_tuning_changed):
		Tuning.value_changed.connect(_on_tuning_changed)
	_refresh_psychosis()


func _exit_tree() -> void:
	if Tuning.value_changed.is_connected(_on_tuning_changed):
		Tuning.value_changed.disconnect(_on_tuning_changed)


func _physics_process(delta: float) -> void:
	advance(delta)
	_tick_ampoule(delta)
	if not input_enabled:
		return
	if Input.is_action_just_pressed(&"drum_fire"):
		fire()
	if Input.is_action_just_pressed(&"drum_click"):
		dry_click()


## Starts a run: the starting drum, starting psychosis, the drum ready. All drum randomness comes from `rng`.
## `run/rewards` 1: the wave alone (Drum.setup_augments), empty chambers skipped, a passive's chamber misfires, the
## next chamber always lit (§8б.5); 0: six modules (Drum.PLAIN_CHAMBERS).
func setup(rng: RandomNumberGenerator) -> void:
	_rng = rng
	_rewards = rewards_on()
	if _rewards:
		drum.setup_augments(Drum.REWARDS_CHAMBERS)
	else:
		drum.setup_chambers(Drum.PLAIN_CHAMBERS)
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


## The rewards work in this run (rules §8б): `run/rewards` 1. The same as TierRewards.rewards_on.
static func rewards_on() -> bool:
	return Tuning.f(REWARDS_KEY, 1.0) >= 0.5


## The drum of this run is the rewards' one (rules §8б).
func rewards() -> bool:
	return _started and _rewards


## Rules §8в.6-8 with §8ящ: the loop's shot - F (`drum_fire`, the pad's RB), never the strong strike.
## Charged, the chamber under the hammer fires (empty ones skipped) - a module (module_cast; an aim
## chamber at the cursor, as Q's) or a passive's misfire, which spends the charge too («ОСЕЧКА · «Имя»»);
## the drum turns on and the cooldown begins. Uncharged (or no live enemies, or a breakdown's silence,
## §8яу.9) nothing: `outcome` LOOP_EMPTY. No drum (not set up, `drum/enabled` 0): `charged` false,
## `outcome` empty. Returns {charged, outcome, module}.
func loop_shot() -> Dictionary:
	var out := {"charged": false, "outcome": &"", "module": ModuleDb.NONE}
	if not _started or not is_enabled():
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
	# The wheel holds the hammer: F fires the current chamber, no draw, and the hammer stays on it
	# (always a firing chamber: the wheel stops on no other).
	var held := _wheel_settled()
	var at := drum.hammer
	if not held:
		_draw_hammer()
	var result := drum.fire_chamber(_rng)
	if held:
		drum.hammer = at
		if result["outcome"] == Drum.OUT_MODULE:
			wheel.shots += 1
	result["via"] = VIA_F
	start_cooldown(_tune(&"drum/cooldown") * setup_share(result))
	var module: StringName = result["module"]
	out["module"] = module
	if result["outcome"] == Drum.OUT_MODULE:
		out["charged"] = true
		out["outcome"] = LOOP_SHOT
	else:
		out["outcome"] = LOOP_MISFIRE
	_resolve_shot(result)
	# The stand's last shot (`drum/wheel_shots_per_stand`) - the click at once.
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


## Rules §8яб.7, §8ящ: what F's shot would fire now (loop_shot()) - the module's id, ModuleDb.NONE for
## nothing (no drum, not ready, no live enemies, a fixer's field, an empty or a passive chamber).
func shot_under_hammer() -> StringName:
	# §8ям.10: a roulette's draw is not known before the shot (the wheel's chamber is).
	if not _started or not can_act() or is_jammed() or (is_drawn() and not wheel_holds()):
		return ModuleDb.NONE
	var chamber := drum.shot_chamber()
	if drum.is_empty_chamber(chamber) or drum.is_passive_chamber(chamber):
		return ModuleDb.NONE
	return drum.module_at(chamber)


## Rules §8в.5: a swing of the fists (a strike out of a dash too) that hit
## someone charges the loop's drum - `drum/charge_per_hit` off the cooldown.
## Not with the drum off, not a swing that missed. Returns how much was cut.
func charge_by_fists(hits: int) -> float:
	if hits <= 0 or not is_enabled():
		return 0.0
	var cut := cut_cooldown(_tune(&"drum/charge_per_hit"))
	if cut > 0.0:
		charged.emit(cut)
	return cut


## Rules §8яу.12-16: Q of the loop - charged, the drum spins (Events.drum_spun: 2-3 turns on the arm and
## the circle) and fires a loaded chamber drawn with equal chance (the decree's or «Лента»'s draw while one
## is set: only the firing ones): an active one its shot, no strong blow; a passive one its misfire; an
## overclocked one +psychosis. The hammer past it. The charge spent as by the strike - a misfire's
## `drum/q_misfire_cost` of it with «Храповик» (`drum/ratchet`); the hero held `drum/skip_lock`.
## Uncharged, no live enemies, in a breakdown's silence (§8яу.9): nothing, no pause. A fixer's field: the
## drawn one misfires.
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
		start_cooldown(_tune(&"drum/cooldown") * share)
		_resolve_shot(result)
	Events.drum_spun.emit()
	skip_locked.emit(_tune(&"drum/skip_lock"))
	return true


## The wheel's probe («Пробник вертушки»): the wheel holds the hammer - `drum/wheel` 1, the loop, a
## firing chamber in the drum (none: F as without the wheel).
func wheel_holds() -> bool:
	return _started and is_enabled() and WHEEL.is_on() and not WHEEL.firing(drum).is_empty()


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
	start_cooldown(_tune(&"drum/cooldown"))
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
## a run's phantoms come by its seed. The drum draws nothing that changes a shot
## (no tax, no random chamber).
func loop_seed() -> int:
	return _rng.randi() if _rng != null else 0


## Psychosis put at `total` (base + accumulated), the base kept, not under the floor
## (the tests' and the hosts' way to a level). Returns the psychosis now.
func set_psychosis_total(total: float) -> float:
	if not _psychosis_on():
		return 0.0
	var base := Psychosis.base(drum.module_ids())
	psychosis.accumulated = clampf(total - base, 0.0, Psychosis.accumulated_cap(drum.module_ids()))
	_refresh_psychosis()
	return psychosis_total()


## Rules §8в.12 with §8яа.5: the boss dead, psychosis to the floor. With no drum nothing. Returns what
## was taken.
func clear_psychosis() -> float:
	if not _psychosis_on():
		return 0.0
	var taken := psychosis.to_floor()
	_refresh_psychosis()
	return taken


## Rules §8в.12: the scrap of a room cleared now is multiplied by this - 1, or at psychosis 40+
## `scrap/psychosis_40`, at 70+ `scrap/psychosis_70`; with the rewards of §8б only.
func scrap_scale() -> float:
	if not is_enabled() or not rewards():
		return 1.0
	return PsychosisLoop.scrap_scale_of(psychosis_total())


## Rules §8т.8: the hero in a fixer's field (FixerZone, after its warning) - the drum jammed: no
## recharge, neither by the time nor by the fists; a shot a misfire, its charge spent. Out of the field
## the recharge goes on where it stood. Nothing else touches the drum so.
func is_jammed() -> bool:
	return FixerZone.holds_hero()


## Rules §8яу.9: in a breakdown the loop's drum is silent while `psychosis/break_silent` is 1 - it
## neither charges nor fires (the strike uncharged, Q nothing); 0 - it works as usual.
func is_silenced() -> bool:
	return is_enabled() and is_inside_tree() and PsychosisLoop.tuned(&"psychosis/break_silent") >= 0.5 \
			and PsychosisLoop.breaking(get_tree()) and not _overheat()


## «Шунт» (§8яу.20): its half pace now - a breakdown with drum/overheat on.
func _overheat() -> bool:
	return _tune(&"drum/overheat") >= 0.5 and is_inside_tree() and PsychosisLoop.breaking(get_tree())


## Moves the cooldown by `delta` seconds. Time moves only here, so the drum stands while the tree is paused.
## Does nothing without live enemies, with the drum switched off or silenced, jammed, or before setup().
func advance(delta: float) -> void:
	if delta <= 0.0 or not _started or not combat_active or not is_enabled():
		return
	if is_jammed() or is_silenced():
		return
	_tick_wheel(delta)
	if _overheat():
		delta *= 0.5
	if _cooldown_left > 0.0:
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
	# §8яэ.4: the Kadrovik's «Опечатать» - F silent (KadrSeal).
	if KadrSeal.sealed():
		return _deny()
	# §8ящ: F fires the chamber under the hammer (loop_shot).
	if not can_act():
		return _deny()
	loop_shot()
	return true


## A shot of the drum went off (`result` Drum's, its `via` set): §8яу.4 - an overclocked chamber's shot
## +`psychosis/overclock_shot` (§8яу.4а: a misfire never - a passive one is never overclocked); then
## said and done - Events.drum_fired, the caption, module_cast for a module (casting_overclocked set
## through it).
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


## Q (§8яу.12): spin_shot; under the wheel (`drum/wheel` 1) wheel_q. §8в.6: no R.
func dry_click() -> bool:
	if WHEEL.is_on() and is_enabled():
		return wheel_q()
	return spin_shot()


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


## Rules §8яф.2: the bosses' trophies - four slots outside the chambers, one a boss of tiers 1-4; &"" an
## empty one (Drum.trophy_slots).
func trophy_slots() -> Array[StringName]:
	return drum.trophy_slots()


## Rules §8яф.6, §8яф.17: slot `index` for the widget - {id (&"" an empty one), boss (whose slot: &"trio",
## &"brigade"; &"" none yet), locked (the game has no boss of that tier yet), ready (1: no trophy has a pause
## of its own now), plan (0 and up, no top, «Встречный план»'s; else -1), count and count_most (§8яф.22:
## «Личное дело»'s sheets and the most it holds now; else -1)} - the last three said by the trophies
## (slot_say). An index outside the slots: an empty locked one.
func trophy_slot(index: int) -> Dictionary:
	var slots := trophy_slots()
	var id: StringName = slots[index] if index >= 0 and index < slots.size() else ModuleDb.NONE
	var boss := ModuleDb.slot_boss(index) if index >= 0 and index < slots.size() else &""
	var out := {"id": id, "boss": boss, "locked": boss == &"", "ready": 1.0, "plan": -1.0, "count": -1, "count_most": -1}
	if slot_say.is_valid() and is_inside_tree():
		slot_say.call(out)
	return out


## §8яф.2: trophy `id` into its boss's slot (no chamber, nothing replaced). The slot, -1 when it may not.
func take_trophy(id: StringName) -> int:
	var slot := drum.take_trophy(id)
	if slot >= 0:
		Events.trophy_slots_changed.emit()
		Events.drum_changed.emit()
	return slot


## «Перестановка» (rules §8м.3): `a` and `b` trade what they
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
	if not _started:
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


## Cuts the running cooldown by `seconds` (the fists, «Рекуператор», the cards).
## Returns how much was cut. §8в.5: no floor in the loop - the drum may be ready
## at once (§8б.15's hold binds the cards' offer only, TierRewards.drum_floor).
func cut_cooldown(seconds: float) -> float:
	# §8т.8: jammed - nothing charges it (the fists, the teacher's «Отличник»);
	# §8яу.9: neither in a breakdown's silence.
	if _cooldown_left <= 0.0 or seconds <= 0.0 or is_jammed() or is_silenced():
		return 0.0
	if _overheat():
		seconds *= 0.5
	var left := clampf(_cooldown_left - seconds, 0.0, _cooldown_left)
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


## A rest room and the stairs (rules §8яа.3, §8яа.5): psychosis to the floor, free -
## the rest before the boss too. Returns what was taken.
func relieve_rest() -> float:
	if not _psychosis_on():
		return 0.0
	var before := psychosis_total()
	var taken := psychosis.to_floor()
	# §8яд: seen and heard - the bar drains, a sigh, the caption.
	if taken > 0.001:
		Events.psychosis_drained.emit(before, psychosis_total())
	_refresh_psychosis()
	return taken


## `drum/enabled`: 0 switches the whole drum off (a test's way to silence it).
func is_enabled() -> bool:
	return _tune(&"drum/enabled") > 0.5


## Psychosis (its scale) lives in this run: the drum set up and on.
func psychosis_shown() -> bool:
	return _psychosis_on()


## The cooldown (or the lock after a spin) is over. Says nothing about enemies.
func is_ready() -> bool:
	return _started and is_enabled() and _cooldown_left <= 0.0


## A press of F would act now: ready, there are live enemies, not silenced (§8яу.9).
func can_act() -> bool:
	return is_ready() and combat_active and not is_silenced()


func cooldown_left() -> float:
	return _cooldown_left


## The length of the running cooldown as it was when it started; 0 when none has
## run yet.
func cooldown_total() -> float:
	return _cooldown_total


## The widget shows the hammer (§8в.7, §8б.5): always, but under a roulette's draw
## (§8ям.10: no chamber is under the hammer before the shot).
func hammer_visible() -> bool:
	return not is_drawn()


## The misfire number for the widget: Drum.forecast_shown().
func forecast() -> Dictionary:
	return drum.forecast_shown(hammer_visible())


## Psychosis on the 0..100 scale; 0 with the drum switched off.
func psychosis_total() -> float:
	return psychosis.total(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_base() -> float:
	return Psychosis.base(drum.module_ids()) if _psychosis_on() else 0.0


func psychosis_accumulated() -> float:
	return psychosis.accumulated if _psychosis_on() else 0.0


## Rules §8яу.18: psychosis over the floor - psychosis less the floor (0 after a rest and a breakdown);
## what the Psych's cards and the bar read.
func psychosis_over_floor() -> float:
	return maxf(psychosis_total() - psychosis_floor(), 0.0)


## Rules §8яа: psychosis has a floor whenever it lives (the drum set up and on).
func floor_on() -> bool:
	return _psychosis_on()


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
	# A rise the player sees (a tier's, the roof's) - «КОБАЛЬТ В КРОВИ: N».
	if psychosis.floor_level > before + 0.001:
		Events.caption_requested_for.emit(Strings.of(&"PSY_FLOOR_RAISED") % roundi(psychosis.floor_level), Drum.OUT_GLITCH, FLOOR_CAPTION_SEC)
	return psychosis.floor_level


## The caption of the floor's rise `raised` (a prick's, a breakdown's):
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


## Rules §8яу.8: the floor raised to `value`, the breakdown's and the ampoule's rise never over
## `psychosis/floor_max` (a floor already over it stays). The rise it made.
func _floor_to(value: float) -> float:
	var before := psychosis.floor_level
	psychosis.raise_floor_to(minf(value, maxf(PsychosisLoop.tuned(&"psychosis/floor_max"), before)))
	return psychosis.floor_level - before


# --- the ampoule (rules §8яа.3 with §8яа.8а) ------------------------------------

## The ampoules this run has (`psychosis/ampoules`, read as they are needed: the
## doctor's «Сброс» lands at the shelter's door) less those used.
func ampoules_left() -> int:
	return maxi(roundi(PsychosisLoop.tuned(&"psychosis/ampoules")) - _ampoules_used, 0)


## §8яа.3: an ampoule may be pricked now - one left, psychosis over the floor
## (at the floor it is not spent: the counter grey).
func can_use_ampoule() -> bool:
	return floor_on() and ampoules_left() > 0 and psychosis_total() > psychosis_floor() + 0.001


## §8яд: the ring by the ampoule's row - full while one may be pricked now, empty otherwise.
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


## §8яд: one press, one prick. At the floor it is not spent and says «Психоз на дне», with none left
## «Ампул нет» (ampoule_refused: the hero's caption). §8яа.8а: the first AMPOULE_DEAF s after a screen (the
## drum's input off, the tree paused) it is not read - B closing the pause or the cards never pricks -
## and a press held from then counts only once let go.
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
	return _started and is_enabled()


## §8т.8: a shot in a fixer's field (by `via`) - a misfire as a passive one's:
## the drum turns one chamber past (no psychosis, an overclocked one's neither:
## nothing fired), the cooldown begins, «ОСЕЧКА · помехи». The result.
func _jam_misfire(via: StringName) -> Dictionary:
	var at := drum.hammer
	var result := drum.step()
	if wheel_holds():
		# The wheel's hammer stays put after a shot, a jammed one too.
		drum.hammer = at
	result["outcome"] = Drum.OUT_MISFIRE
	result["misfire_reason"] = Drum.REASON_JAMMED
	result["via"] = via
	start_cooldown(_tune(&"drum/cooldown"))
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


## The charge spent: a recharge of `seconds` begins (a shot's, Q's, a jam's misfire's - `drum/cooldown` times
## its share). The drum stays uncharged until advance() or the fists (cut_cooldown) run it down.
func start_cooldown(seconds: float) -> void:
	_cooldown_total = maxf(seconds, 0.0)
	_cooldown_left = _cooldown_total


## Reports a change of psychosis (Events.psychosis_changed). Rules §8в.12: no bonus
## of damage and defence by psychosis.
func _refresh_psychosis() -> void:
	if not is_inside_tree() or not _started:
		return
	var now: Array[float] = [psychosis_total(), psychosis_base(), psychosis_accumulated()]
	var changed := _sent_psychosis.size() != now.size()
	for i in now.size():
		changed = changed or not is_equal_approx(now[i], _sent_psychosis[i])
	if changed:
		_sent_psychosis = now
		Events.psychosis_changed.emit(now[0], now[1], now[2])


func _on_tuning_changed(key: StringName, _value: float) -> void:
	if TUNING.has(key) or Drum.DEFAULTS.has(key):
		# A drum knob (the switch, the recharge) changed what the widget shows.
		Events.drum_changed.emit()
		_refresh_psychosis()
	elif Psychosis.DEFAULTS.has(key):
		if _started:
			psychosis.fit(drum.module_ids())
		_refresh_psychosis()


func _tune(key: StringName) -> float:
	var value := Tuning.f(key, TUNING[key])
	if key == &"drum/cooldown":
		value *= maxf(Tuning.f(&"drum/cooldown_scale", TUNING[&"drum/cooldown_scale"]), COOLDOWN_SCALE_LEAST)
	return value


func _drum_tune(key: StringName) -> float:
	return Tuning.f(key, Drum.DEFAULTS[key])
