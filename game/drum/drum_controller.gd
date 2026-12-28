## Runs the drum in a fight: the Drum and Psychosis models, the cooldown, the wheel (drum/drum_wheel.gd) and the
## keys `drum_fire` / `drum_click`; a fired module goes out as `module_cast` for ModuleEffects. Rules §3, §5, the
## loop §8в (§8д.21: the only drum), the rewards §8б, the overclock §8яу (no cursed chamber), the wheel §8яу.48-55.
## The screens read it as its contract DrumLive (drum/drum_live.gd).
class_name DrumController
extends DrumLive

## Rules §8яа.3: the ampoule pricked - the hero still for `seconds`.
signal injected(seconds: float)
signal ampoule_used
## A module fired. ModuleEffects performs it (casting_overclocked says how).
signal module_cast(id: StringName)
## setup() laid the drum of a new run (Augments starts over).
signal started
## Rules §8в.5: the fists cut `seconds` off the loop's cooldown.
signal charged(seconds: float)

## The wheel (drum/drum_wheel.gd).
const WHEEL := preload("res://drum/drum_wheel.gd")
const INPUT_DEVICE := preload("res://core/input_device.gd")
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
	## What the cards leave of the recharge, multiplied («Циатим-46», «Лента», «Барабанная дробь»): apart from what the
	## house and the shop do to `drum/cooldown`, an overclocked shot's price goes by it (overclock_price).
	CARDS_SHARE: 1.0,
	&"drum/enabled": 1.0,
	## Rules §8яб.7а: after a setup chamber (SETUP_MODULES) the recharge its shot starts is this share of
	## the cooldown.
	&"drum/setup_cooldown": 0.75,
	## The least seconds of the fight between two shots of a chamber, whatever cuts the recharge (the fists, the cards,
	## a spare charge, a free shot).
	&"drum/shot_gap": 1.0,
	## Rules §8в.5: the loop - a swing of the fists that hit someone cuts the
	## cooldown by this much (a swing, not an enemy).
	&"drum/charge_per_hit": 0.4,
	## §8яу.20 («Шунт»: the crossing sets it): in a breakdown the drum fires, charging at half the pace
	## (time, fists).
	&"drum/overheat": 0.0,
}

## What loop_shot() says happened (rules §8в.6-8, §8ящ): a module fired, a
## passive's misfire (the charge spent), no charge (nothing).
const LOOP_SHOT := &"shot"
const LOOP_MISFIRE := &"misfire"
const LOOP_EMPTY := &"empty"
const CARDS_SHARE := &"drum/cards_share"
## Rules §8яб.7а: the setups - they lay a thing for the next shot to use.
const SETUP_MODULES: Array[StringName] = [&"stun", &"arson"]
## `drum/cooldown_scale` is never under this.
const COOLDOWN_SCALE_LEAST := 0.05

## Captions of a shot (rules, section 10.5): a misfire says why.
const CAPTION_MISFIRE := &"SHOT_MISFIRE"
## Rules §8т.8: the misfire's reason in a fixer's field («помехи»).
const CAPTION_JAMMED := &"SHOT_JAMMED"
const CAPTION_EMPTY := &"SHOT_EMPTY"
## Rules §8б.1: a passive augment's misfire names it in «».
const CAPTION_PASSIVE := &"SHOT_PASSIVE"
var psychosis: Psychosis = Psychosis.new()
var wheel: WHEEL = WHEEL.new()
## False: the keys are not read (the room is cleared, the hero is stunned or
## dead, a screen is open). Calls of fire() and dry_click() still work.
var input_enabled: bool = true
## Rules §8ям.10 («Русская рулетка»): while set, each shot's chamber is drawn by
## it - (drum: Drum, rng) -> the chamber - and the hammer put there just before
## the shot (F and Q alike); the next chamber is not known before (ChamberMark: «?»). Set and cleared by the
## decree (run/decrees/roulette.gd) and «Пулемётная лента» (ShooterEffects).
var draw: Callable = Callable()
## Rules §8яъ: (id) -> bool - a shot of module `id` now would go nowhere (ModuleEffect.is_blocked): F is refused as
## uncharged, the charge kept. Set by whoever lays the drum beside its effects (Stage.add_drum); unset - never.
var blocked: Callable = Callable()
## Rules §8яяг: (id) -> bool - the last shot, module `id`'s, goes on by this press of F (ModuleEffect.again): no shot is
## spent, neither the recharge nor `drum/shot_gap` holds it. Set and unset as `blocked`.
var again: Callable = Callable()
## Rules §8яу.3: the module module_cast is casting now comes from an overclocked
## chamber (ModuleEffects scales it); false outside a cast.
var casting_overclocked: bool = false

var _rng: RandomNumberGenerator
var _started: bool = false
## Rules §8яа.3: the ampoules used this run, the hold of the action, its deaf time after a screen, a
## press let go since. §8яд: the ampoule pricks on a press - no hold.
const AMPOULE_HOLD := 0.0
const AMPOULE_DEAF := 0.2
## «КОБАЛЬТ В КРОВИ: N» as a tier or the roof raises the floor stays this long.
const FLOOR_CAPTION_SEC := 2.0
var _ampoules_used: int = 0
var _ampoule_hold: float = 0.0
var _ampoule_deaf: float = 0.0
## The physics frame the tree unpaused on: the press that shut a screen is no shot (§8э.1).
var _unpaused_at: int = -1
var _ampoule_fresh: bool = true
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0
## The module of the run's last shot that was no misfire (ShotResult.same_again); NONE before the first.
var _last_shot: StringName = ModuleDb.NONE
## Seconds till the next shot may go whatever is cut (`drum/shot_gap`): the recharge is never under it.
var _gap_left: float = 0.0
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
	if INPUT_DEVICE.pressed_in_world(&"drum_fire", _unpaused_at):
		fire()
	if INPUT_DEVICE.pressed_in_world(&"drum_click", _unpaused_at):
		dry_click()


## Starts a run: the starting drum, starting psychosis, the drum ready. All drum randomness comes from `rng`.
## The wave alone (Drum.setup_augments), empty chambers skipped, a passive's chamber misfires, the next chamber
## always lit (§8б.5).
func setup(rng: RandomNumberGenerator) -> void:
	_rng = rng
	drum.setup_augments(Drum.REWARDS_CHAMBERS)
	psychosis.setup(drum.module_ids())
	_ampoules_used = 0
	_cooldown_left = 0.0
	_cooldown_total = 0.0
	_gap_left = 0.0
	_last_shot = ModuleDb.NONE
	wheel.reset()
	_started = true
	_sent_psychosis = []
	_refresh_psychosis()
	Events.drum_changed.emit()
	Events.trophy_slots_changed.emit()
	started.emit()


## The drum of this run is set (setup): the rewards' one (rules §8б), its augmentations and trophies.
func rewards() -> bool:
	return _started


## Rules §8в.6-8 with §8ящ: the loop's shot - F (`drum_fire`, the pad's RB), never the strong strike.
## Charged, the chamber under the hammer fires - a module (module_cast; an aim chamber at the cursor) and
## the hammer stays (the wheel holds it, §8яу.49); with no firing chamber in the drum the next loaded one
## fires and the drum turns on - a passive's misfire spends the charge («ОСЕЧКА · «Имя»»). The cooldown
## begins. Uncharged (or no live enemies, or a breakdown's silence,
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
		out["module"] = jam.module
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
		if result.outcome == Drum.OUT_MODULE:
			wheel.shots += 1
	result.via = VIA_F
	if result.outcome == Drum.OUT_MODULE:
		_gap_left = maxf(_tune(&"drum/shot_gap"), 0.0)
	_recharge(_tune(&"drum/cooldown") * _setup_share(result))
	var module: StringName = result.module
	out["module"] = module
	if result.outcome == Drum.OUT_MODULE:
		out["charged"] = true
		out["outcome"] = LOOP_SHOT
	else:
		out["outcome"] = LOOP_MISFIRE
	_resolve_shot(result)
	# The stand's last shot (`drum/wheel_shots_per_stand`) - the click at once.
	if held and wheel.spent() and _wheel_turns():
		_wheel_click(wheel.click(drum, _rng, false))
	return out


## §8ям.10: a roulette's draw on (draw set) - the next chamber is not known; with one that fires it is (§8яяг.15).
func is_drawn() -> bool:
	return draw.is_valid() and WHEEL.firing(drum).size() != 1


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


## The wheel holds the hammer (§8яу.48-55): the drum set up and on, a firing chamber in it (none: F fires
## the next loaded chamber and the drum turns on, loop_shot).
func wheel_holds() -> bool:
	return _started and is_enabled() and not WHEEL.firing(drum).is_empty()


## The wheel has somewhere to click: two firing chambers at least. With one (a run's drum, §8яяг) it stands - no wait, no
## ring, no click.
func _wheel_turns() -> bool:
	return wheel_holds() and WHEEL.firing(drum).size() > 1


## The share of the wheel's wait still left (the widget's ring); -1 while it does not turn.
func wheel_share() -> float:
	return wheel.share_left() if _wheel_turns() else -1.0


## The seconds of the wheel's wait still left (the ring's colour).
func wheel_left() -> float:
	return wheel.left


## Q under the wheel: nothing (no sound, no pause); with `drum/wheel_q_click` 1 the
## click now, F's recharge (`drum/cooldown`, as a shot's) its price - F ready, live
## enemies, no fixer's field, two firing chambers at least (else denied).
func _wheel_q() -> bool:
	if not WHEEL.q_clicks():
		return false
	if not can_act() or is_jammed() or not _wheel_settled() or WHEEL.firing(drum).size() < 2:
		return _deny()
	_recharge(_tune(&"drum/cooldown"))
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
	if not _wheel_settled() or not _wheel_turns():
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


func is_sealed() -> bool:
	return KadrSeal.sealed()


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
	_gap_left = maxf(_gap_left - delta, 0.0)
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()


## Rules §8яб.7а: the share of the cooldown a shot's `result` starts - a setup
## module's `drum/setup_cooldown`, any other 1.
func _setup_share(result: ShotResult) -> float:
	if result.outcome == Drum.OUT_MODULE and SETUP_MODULES.has(result.module):
		return clampf(_tune(&"drum/setup_cooldown"), 0.0, 1.0)
	return 1.0


## The shot. True when the drum acted (a misfire is an act too); false, with
## Events.drum_denied, when it could not.
func fire() -> bool:
	# §8яэ.4: the Kadrovik's «Опечатать» - F silent.
	if is_sealed():
		return _deny()
	if _goes_on():
		return true
	# §8ящ: F fires the chamber under the hammer (loop_shot).
	if not can_act() or _is_blocked():
		return _deny()
	loop_shot()
	return true


## Rules §8яяг: this press goes on with the last shot (again) - in a fight, the drum not silent.
func _goes_on() -> bool:
	return again.is_valid() and _last_shot != ModuleDb.NONE and combat_active and not is_silenced() and again.call(_last_shot) == true


## Rules §8яъ: the chamber F would fire has nowhere to go (blocked).
func _is_blocked() -> bool:
	var id := shot_under_hammer()
	return blocked.is_valid() and id != ModuleDb.NONE and blocked.call(id) == true


## A shot of the drum went off (`result` Drum's, its `via` set): §8яу.4 - an overclocked chamber's shot
## +overclock_price() (§8яу.4а: a misfire never - a passive one is never overclocked); then
## said and done - Events.drum_fired, the caption, module_cast for a module (casting_overclocked set
## through it).
func _resolve_shot(result: ShotResult) -> void:
	var overclocked := result.overclocked
	var outcome := result.outcome
	if overclocked and outcome == Drum.OUT_MODULE:
		add_psychosis(overclock_price())
	if outcome == Drum.OUT_MODULE:
		result.same_again = result.module == _last_shot
		_last_shot = result.module
	Events.drum_fired.emit(result)
	if not result.same_again:
		Events.caption_requested.emit(shot_caption(result), outcome)
	Events.drum_changed.emit()
	_refresh_psychosis()
	if outcome == Drum.OUT_MODULE:
		casting_overclocked = overclocked
		module_cast.emit(result.module)
		casting_overclocked = false


## The psychosis an overclocked shot adds now (rules §8яяд.5): `psychosis/overclock_shot` × the recharge now by the same
## chamber's with no card, `psychosis/overclock_least` at the least. Every chamber begins with the whole of it.
static func overclock_price() -> float:
	var whole := PsychosisLoop.tuned(&"psychosis/overclock_shot")
	return clampf(whole * _cards_share(), minf(PsychosisLoop.tuned(&"psychosis/overclock_least"), whole), whole)


## Q: the wheel's (_wheel_q). §8в.6: no R.
func dry_click() -> bool:
	return _wheel_q()


func can_install(chamber: int, id: StringName) -> bool:
	return drum.can_install(chamber, id)


## Puts a module into a chamber and refits psychosis to the new base. Returns the module pushed out, ModuleDb.NONE for
## an empty chamber.
func install(chamber: int, id: StringName) -> StringName:
	var replaced := drum.install(chamber, id)
	psychosis.fit(drum.module_ids())
	Events.drum_changed.emit()
	_refresh_psychosis()
	return replaced


## Rules §8ш.3: the storekeeper's exchange - `id` (Drum.EMPTY: nothing) into `chamber` in place of the
## one it holds (Drum.exchange), psychosis refit as after an install. Returns
## the one given up; ModuleDb.NONE, nothing changed, when it may not be done.
func exchange(chamber: int, id: StringName) -> StringName:
	if not drum.can_exchange(chamber, id):
		return ModuleDb.NONE
	var given := drum.exchange(chamber, id)
	psychosis.fit(drum.module_ids())
	Events.drum_changed.emit()
	_refresh_psychosis()
	return given


## Rules §8яф.2: the bosses' trophies - four slots outside the chambers, one a boss of tiers 1-4; &"" an
## empty one (Drum.trophy_slots).
func trophy_slots() -> Array[StringName]:
	return drum.trophy_slots()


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
## Returns how much was cut. The one floor of the loop is the gap between two shots
## (`drum/shot_gap`; §8б.15's hold binds the cards' offer only, TierRewards.drum_floor).
func cut_cooldown(seconds: float) -> float:
	# §8т.8: jammed - nothing charges it (the fists, the teacher's «Отличник»);
	# §8яу.9: neither in a breakdown's silence.
	if _cooldown_left <= 0.0 or seconds <= 0.0 or is_jammed() or is_silenced():
		return 0.0
	if _overheat():
		seconds *= 0.5
	var left := clampf(_cooldown_left - seconds, _gap_left, _cooldown_left)
	var cut := _cooldown_left - left
	_cooldown_left = left
	if cut > 0.0:
		if _cooldown_left <= 0.0:
			Events.drum_ready.emit()
		Events.drum_changed.emit()
	return cut


## Takes `amount` of psychosis off, not under the floor (a reward of the tier, §8а.9; a phantom killed, §8яа.3).
## What was really taken.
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


## The cooldown is over. Says nothing about enemies.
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
		_unpaused_at = Engine.get_physics_frames()
		_ampoule_deaf = AMPOULE_DEAF
		_ampoule_hold = 0.0


func _psychosis_on() -> bool:
	return _started and is_enabled()


## §8т.8: a shot in a fixer's field (by `via`) - a misfire as a passive one's:
## the drum turns one chamber past (no psychosis, an overclocked one's neither:
## nothing fired), the cooldown begins, «ОСЕЧКА · помехи». The result.
func _jam_misfire(via: StringName) -> ShotResult:
	var at := drum.hammer
	var result := drum.step()
	if wheel_holds():
		# The wheel's hammer stays put after a shot, a jammed one too.
		drum.hammer = at
	result.outcome = Drum.OUT_MISFIRE
	result.misfire_reason = Drum.REASON_JAMMED
	result.via = via
	_recharge(_tune(&"drum/cooldown"))
	Events.drum_fired.emit(result)
	Events.caption_requested.emit(shot_caption(result), Drum.OUT_MISFIRE)
	Events.drum_changed.emit()
	return result


## The caption of a shot (rules, section 10.5): the module's name; a misfire
## with why ("ОСЕЧКА · пусто" for an empty chamber, the module's name for the
## tax of the strong ones, «the name» of a passive augment, §8б.1, «помехи» in a
## fixer's field). `result` is the shot's (Drum.fire_chamber, a jammed step).
static func shot_caption(result: ShotResult) -> String:
	var module := result.module
	var def: ModuleDef = ModuleDb.get_def(module) if module != ModuleDb.NONE else null
	if result.outcome == Drum.OUT_MODULE:
		return def.title if def != null else String(module)
	if result.misfire_reason == Drum.REASON_JAMMED:
		return Strings.of(CAPTION_MISFIRE) % Strings.of(CAPTION_JAMMED)
	if result.misfire_reason == Drum.REASON_PASSIVE and def != null:
		return Strings.of(CAPTION_PASSIVE) % def.title
	return Strings.of(CAPTION_MISFIRE) % (def.title if def != null else Strings.of(CAPTION_EMPTY))


func _deny() -> bool:
	# A switched-off drum is silent: F simply does not exist.
	if _started and is_enabled():
		Events.drum_denied.emit()
	return false


## The charge spent: a recharge of `seconds` begins (a shot's, Q's, a jam's misfire's - `drum/cooldown` times
## its share), never under what is left of the gap between two shots. The drum stays uncharged until advance() or the
## fists (cut_cooldown) run it down.
func _recharge(seconds: float) -> void:
	_cooldown_total = maxf(seconds, _gap_left)
	_cooldown_left = _cooldown_total


## The drum set to `seconds` of recharge from outside a shot (a lesson), nothing left of the gap between two shots;
## 0 - charged whole.
func start_cooldown(seconds: float) -> void:
	_gap_left = 0.0
	_recharge(seconds)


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
		value *= maxf(Tuning.f(&"drum/cooldown_scale", TUNING[&"drum/cooldown_scale"]), COOLDOWN_SCALE_LEAST) * _cards_share()
	return value


static func _cards_share() -> float:
	return maxf(Tuning.f(CARDS_SHARE, TUNING[CARDS_SHARE]), 0.0)


func _drum_tune(key: StringName) -> float:
	return Tuning.f(key, Drum.DEFAULTS[key])
