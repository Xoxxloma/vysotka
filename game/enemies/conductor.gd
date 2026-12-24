## The Conductor, tier 4's boss (docs/tasks/115_conductor_fight.md): he stands on his podium as the hero comes in,
## fences on the floor (conductor_duel.gd) and stands open a while after a forte caught. Three phases by his health; at
## 0 his finale - his last baton breaks, silence, the hall claps.
## His look is `Visual/Look` (art/conductor_look.gd), called by its commands only.
class_name Conductor
extends Enemy

## Phase 2 or 3 begun.
signal phase_changed(phase: int)

enum State { WAIT, INTRO, TURN, DUEL, OPEN, RISE, FINAL, DOWN }

const ROLE := &"conductor"
const LOOK := preload("res://art/conductor_look.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const DUEL := preload("res://enemies/conductor_duel.gd")
## His traits (Traits): a boss's whole body, moved by his own steps alone.
const TRAITS: Array[StringName] = [
	Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.NO_PULL, Traits.DECOY_PROOF, Traits.TROPHY_BOSS,
	Traits.MARK_PROOF, Traits.STANDS_FIRM, Traits.FIXED_BODY, Traits.NO_SQUEEZE,
]
## His draws' seed while the run has given him none (seed_with).
const DEFAULT_SEED := 1151
const PHASES := 3
const TUNING: Dictionary[StringName, float] = {
	&"conductor/hp": 6000.0,
	## The phases' thresholds (shares of his health).
	&"conductor/phase_2": 0.65,
	&"conductor/phase_3": 0.3,
	&"conductor/intro_sec": 3.0,
	## A new phase: he taps for silence this long.
	&"conductor/turn_sec": 1.5,
	&"conductor/speed": 6.5,
	## Down on the floor: the blows of a series before its forte, by the phase.
	&"conductor/series_min_1": 2.0,
	&"conductor/series_max_1": 3.0,
	&"conductor/series_min_2": 3.0,
	&"conductor/series_max_2": 4.0,
	&"conductor/series_min_3": 2.0,
	&"conductor/series_max_3": 3.0,
	## How long he comes up to the hero before a blow, from how far each starts; the breath after it.
	&"conductor/come_sec": 1.2,
	&"conductor/lunge_from": 4.5,
	&"conductor/close_from": 1.8,
	&"conductor/rest_sec": 0.4,
	&"conductor/lunge_warn": 0.6,
	&"conductor/lunge_m": 6.0,
	&"conductor/lunge_width": 1.4,
	&"conductor/lunge_sec": 0.22,
	&"conductor/lunge_damage": 22.0,
	&"conductor/hop_m": 4.0,
	&"conductor/hop_sec": 0.3,
	&"conductor/cadence_warn": 0.6,
	&"conductor/cadence_gap": 0.2,
	&"conductor/cadence_m": 3.0,
	&"conductor/cadence_damage": 18.0,
	## The forte: a punch in its first forte_catch catches it.
	&"conductor/forte_warn": 1.4,
	&"conductor/forte_catch": 1.0,
	&"conductor/forte_m": 4.5,
	&"conductor/forte_damage": 32.0,
	## His window after a forte caught, then getting up.
	&"conductor/window_sec": 4.0,
	&"conductor/rise_sec": 0.6,
	## The finale, then his going away.
	&"conductor/final_sec": 3.0,
	&"conductor/vanish_sec": 0.4,
}
## His blows (Enemy.tune scales them by «Злые»).
const DEALT: Array[StringName] = [
	&"conductor/lunge_damage", &"conductor/cadence_damage", &"conductor/forte_damage",
]
const BAR := &"CONDUCTOR_BAR"
## The finale's shares: the false note the waltz ends on, the hall's claps after the silence.
const FALSE_NOTE_AT := 0.12
const CLAPS_AT := 0.6
## Its last blow's tag.
const TAG_END := &"conductor_end"

var state: State = State.WAIT
var phase: int = 1
var rng := RandomNumberGenerator.new()
## His parts: where he goes, his blows under way, his series on the floor.
var steps: STEPS
var blows: BLOWS
var duel: DUEL

var _look: LOOK
var _left: float = 0.0
var _final_said: int = 0
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false


func _init() -> void:
	role = ROLE
	traits.assign(TRAITS)


func _ready() -> void:
	super._ready()
	rng.seed = DEFAULT_SEED
	separation_enabled = false
	knockback_scale = 0.0
	_look = get_node(^"Visual/Look") as LOOK
	steps = STEPS.new(self)
	blows = BLOWS.new(self)
	duel = DUEL.new(self, steps, blows, _look, rng)
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	_bar_told = is_inside_tree() and not EnemyWarmup.is_warmup(self)
	face(Vector3.BACK)
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


## His stage's floor and his podium on it (the world), from his room.
func take_stage(stage: Rect2, podium: Vector3) -> void:
	steps.lay(stage, podium)


## His draws by the run's seed (the director's bosses part): the same seed, the same fight.
func seed_with(value: int) -> void:
	rng.seed = value


func _max_hp() -> float:
	return tune(&"conductor/hp")


# --- never pushed, grabbed, stunned, made elite ---------------------------------------

func push_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


func strike_push(_impulse: Vector3, _source: Node) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func freeze(_seconds: float, _away: Vector3) -> void:
	pass


func make_elite() -> void:
	pass


func stops_thrown() -> bool:
	return true


func is_fallen() -> bool:
	return state == State.DOWN


# --- the fight ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DOWN:
		_left -= WorldTime.delta(self, delta)
		visual.scale = Vector3.ONE * clampf(_left / maxf(tune(&"conductor/vanish_sec"), 0.01), 0.01, 1.0)
		if _left <= 0.0:
			queue_free()
		return
	super._physics_process(delta)


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	_left -= delta
	blows.tick(delta)
	if not has_live_target() and state != State.FINAL:
		blows.cancel()
		return
	match state:
		State.WAIT:
			steps.lay_if_bare()
			_tap(State.INTRO, tune(&"conductor/intro_sec"))
		State.INTRO, State.TURN:
			face(direction_to_target())
			if _left <= 0.0:
				_begin_duel()
		State.DUEL:
			duel.tick(delta)
			if duel.is_over():
				_end_duel()
		State.OPEN:
			if _left <= 0.0:
				_rise()
		State.RISE:
			if _left <= 0.0:
				_end_duel()
		State.FINAL:
			_tick_final()


func _enter(next: State, seconds: float = 0.0) -> void:
	state = next
	_left = seconds


## He taps for silence: his entrance, a new phase.
func _tap(next: State, seconds: float) -> void:
	_enter(next, seconds)
	_look.rest()
	_look.set_conducting(true)
	Events.sfx.emit(&"conductor_tap", global_position)


func _begin_duel() -> void:
	_enter(State.DUEL)
	_look.set_conducting(false)
	_look.set_pairs(LOOK.PAIRS)
	duel.begin(_count(&"conductor/series"))


func _end_duel() -> void:
	if _check_phase():
		_tap(State.TURN, tune(&"conductor/turn_sec"))
	else:
		_begin_duel()


## How many of `what` this phase: drawn from its `_min_N` to its `_max_N`.
func _count(what: StringName) -> int:
	return rng.randi_range(roundi(tune(StringName("%s_min_%d" % [what, phase]))), roundi(tune(StringName("%s_max_%d" % [what, phase]))))


## Every baton out, on his knees: the hero's window.
func _open(seconds: float) -> void:
	blows.cancel()
	_enter(State.OPEN, seconds)
	_look.set_conducting(false)
	_look.set_batons(0)
	_look.pose(LOOK.Pose.OPEN, seconds)
	Events.sfx.emit(&"conductor_break", global_position)


func _rise() -> void:
	_enter(State.RISE, tune(&"conductor/rise_sec"))
	_look.rest()
	_look.set_pairs(LOOK.PAIRS)
	Events.sfx.emit(&"conductor_rise", global_position)


## His phase by his health now; true when a new one began.
func _check_phase() -> bool:
	var share := health.hp / maxf(health.max_hp, 1.0)
	var now := 3 if share <= tune(&"conductor/phase_3") else (2 if share <= tune(&"conductor/phase_2") else 1)
	if now <= phase:
		return false
	phase = now
	phase_changed.emit(phase)
	_tell_bar()
	return true


## The blow that would end him leaves him a breath: his finale ends him.
func _pre_hit(hit: HitInfo) -> bool:
	if hit == null or state == State.FINAL or state == State.DOWN:
		return false
	if not _guard_hit(hit):
		return false
	if hit.amount >= health.hp - 0.01:
		hit.amount = maxf(health.hp - 0.01, 0.0)
		_begin_final()
	return hit.amount > 0.0


func _on_hit_taken(hit: HitInfo) -> void:
	if not hit.muffled:
		_look.flash()
	if hit.kind == HitInfo.KIND_MELEE and state == State.DUEL and duel.try_catch():
		_open(tune(&"conductor/window_sec"))


# --- the finale -------------------------------------------------------------------------

func _begin_final() -> void:
	_enter(State.FINAL, tune(&"conductor/final_sec"))
	_final_said = 0
	duel.drop()
	_look.set_conducting(false)
	_look.break_last(tune(&"conductor/final_sec") * FALSE_NOTE_AT)
	Events.sfx.emit(&"conductor_last_baton", global_position)


func _tick_final() -> void:
	var gone := 1.0 - _left / maxf(tune(&"conductor/final_sec"), 0.01)
	if _final_said == 0 and gone >= FALSE_NOTE_AT:
		_final_said = 1
		Events.sfx.emit(&"conductor_false_note", global_position)
	if _final_said == 1 and gone >= CLAPS_AT:
		_final_said = 2
		_claps()
	if _left <= 0.0:
		var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, target, Vector3.ZERO, 0.0, TAG_END)
		last.true_damage = true
		health.apply_hit(last)


func _claps() -> void:
	HoloAudience.clap_all(get_tree())
	Events.sfx.emit(&"conductor_applause", global_position)


## Out of the enemies, the bar gone; he goes away over conductor/vanish_sec, then is freed.
func _die(_hit: HitInfo) -> void:
	duel.drop()
	_enter(State.DOWN, tune(&"conductor/vanish_sec"))
	remove_from_group(Groups.ENEMIES)
	collision_layer = 0
	collision_mask = 0
	hurtbox.collision_layer = 0
	_tell_bar()


## The HUD's bar: «Дирижёр · <phase>», the thresholds marked.
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if state == State.DOWN:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	var title := "%s · %s" % [Strings.of(BAR), Strings.of(StringName("CONDUCTOR_PHASE_%d" % phase))]
	var marks := PackedFloat32Array([tune(&"conductor/phase_2"), tune(&"conductor/phase_3")])
	Events.boss_bar_changed.emit(title, health.hp / maxf(health.max_hp, 1.0), false, marks)
