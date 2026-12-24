## The Conductor, tier 4's boss (docs/tasks/115_conductor_fight.md): he stands on his podium as the hero comes in,
## fences on the floor (conductor_duel.gd), then leaps to his podium and conducts (conductor_score.gd): a punch there
## puts a pair of batons out, three - he falls and is open; a phrase played to its end - he bows. Three phases by his
## health; at 0 his finale - his last baton breaks, silence, the hall claps.
## His look is `Visual/Look` (art/conductor_look.gd), called by its commands only.
class_name Conductor
extends Enemy

## Phase 2 or 3 begun.
signal phase_changed(phase: int)

enum State { WAIT, INTRO, TURN, DUEL, LEAP, CONDUCT, BOW, OPEN, RISE, FINAL, DOWN }

const ROLE := &"conductor"
const LOOK := preload("res://art/conductor_look.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const DUEL := preload("res://enemies/conductor_duel.gd")
const SCORE := preload("res://enemies/conductor_score.gd")
const LINES := preload("res://enemies/conductor_lines.gd")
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
	## The last phase's pace: his steps and breaths go by it, his warnings by their own `_final` values.
	&"conductor/tempo_final": 1.15,
	## From phase 2 his lunges come this many running.
	&"conductor/lunges_running": 2.0,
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
	&"conductor/forte_warn_final": 1.2,
	&"conductor/forte_catch_final": 0.8,
	&"conductor/forte_m": 4.5,
	&"conductor/forte_damage": 32.0,
	## To the podium; the attacks of a phrase by the phase, the first one's breath, one's start to the next's.
	&"conductor/leap_sec": 1.2,
	&"conductor/phrase_min_1": 3.0,
	&"conductor/phrase_max_1": 4.0,
	&"conductor/phrase_min_2": 4.0,
	&"conductor/phrase_max_2": 5.0,
	&"conductor/phrase_min_3": 4.0,
	&"conductor/phrase_max_3": 6.0,
	&"conductor/first_sec": 0.5,
	&"conductor/gap_min": 1.6,
	&"conductor/gap_max": 2.3,
	&"conductor/strike_sec": 0.35,
	&"conductor/wave_warn": 1.0,
	&"conductor/wave_warn_final": 0.9,
	&"conductor/wave_m": 10.0,
	&"conductor/wave_speed": 6.0,
	&"conductor/wave_width": 0.8,
	&"conductor/wave_damage": 18.0,
	## The fanfare: to a hero this near the podium; its push (m/s); nothing begins so long after it.
	&"conductor/fanfare_near": 6.0,
	&"conductor/fanfare_warn": 0.9,
	&"conductor/fanfare_deg": 60.0,
	&"conductor/fanfare_m": 7.0,
	&"conductor/fanfare_damage": 8.0,
	&"conductor/fanfare_push": 24.0,
	&"conductor/fanfare_after": 1.2,
	&"conductor/timpani_warn": 0.8,
	&"conductor/timpani_warn_final": 0.7,
	&"conductor/timpani_gap": 0.6,
	&"conductor/timpani_in_m": 2.0,
	&"conductor/timpani_out_m": 5.0,
	&"conductor/timpani_damage": 20.0,
	## From phase 2 this share of the attacks bring a second one, counted from the first's warning (not by the pace:
	## what is left to walk away in).
	&"conductor/double_share": 0.5,
	&"conductor/wave_after_timpani": 1.4,
	&"conductor/wave_after_wave": 1.2,
	&"conductor/timpani_after_wave": 1.0,
	## The bow after a phrase played out; the fall off the podium after one broken.
	&"conductor/bow_sec": 3.0,
	&"conductor/fall_m": 2.2,
	&"conductor/fall_sec": 0.3,
	&"conductor/line_sec": 2.5,
	## His window after a forte caught or a phrase broken, then getting up.
	&"conductor/window_sec": 4.0,
	&"conductor/rise_sec": 0.6,
	## The finale, then his going away.
	&"conductor/final_sec": 3.0,
	&"conductor/vanish_sec": 0.4,
	## The waltz as he fights (MusicLead): above so many Hz it is taken away, and how many dB it is off. On the floor,
	## on the podium, with one, two and three pairs out (three - his window too).
	&"conductor/music_floor_hz": 5000.0,
	&"conductor/music_floor_db": -3.0,
	&"conductor/music_podium_hz": 20000.0,
	&"conductor/music_podium_db": 0.0,
	&"conductor/music_out_1_hz": 3500.0,
	&"conductor/music_out_1_db": -1.0,
	&"conductor/music_out_2_hz": 1200.0,
	&"conductor/music_out_2_db": -2.0,
	&"conductor/music_out_3_hz": 350.0,
	&"conductor/music_out_3_db": -3.0,
	## The last phase begins the waltz's second part (its second in the track).
	&"conductor/music_finale_at": 66.0,
}
## His blows (Enemy.tune scales them by «Злые»).
const DEALT: Array[StringName] = [
	&"conductor/lunge_damage", &"conductor/cadence_damage", &"conductor/forte_damage",
	&"conductor/wave_damage", &"conductor/fanfare_damage", &"conductor/timpani_damage",
]
const BAR := &"CONDUCTOR_BAR"
const LAST_PHASE := 3
## His line this far over his head (m).
const LINE_OVER := 1.7
## The finale's shares: the false note the waltz ends on, the hall's claps after the silence.
const FALSE_NOTE_AT := 0.12
const CLAPS_AT := 0.6
## How high his leap to the podium goes (m).
const LEAP_HIGH := 1.2
## Its last blow's tag.
const TAG_END := &"conductor_end"

var state: State = State.WAIT
var phase: int = 1
var rng := RandomNumberGenerator.new()
## The key of his line about the last fight with the hero (§8ц.9), his room's to give; &"" - his usual greeting.
var greeting: StringName = &""
## His hold on the fight's track: his room's (BossRoom.music).
var music := MusicLead.new()
## His parts: where he goes, his blows under way, his series on the floor, his phrase on the podium, his lines.
var steps: STEPS
var blows: BLOWS
var duel: DUEL
var score: SCORE
var lines: LINES

var _look: LOOK
var _left: float = 0.0
## Where he goes once he is up: DUEL or LEAP.
var _then: State = State.DUEL
var _killed: bool = false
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
	score = SCORE.new(self, steps, blows, _look, rng)
	lines = LINES.new(self, _head() + LINE_OVER)
	duel.forte_warned.connect(func() -> void: _say(LINES.FORTE))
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


## How high his head is (m): the top of his body's shape.
func _head() -> float:
	var shape := get_node(^"CollisionShape3D") as CollisionShape3D
	var capsule := shape.shape as CapsuleShape3D
	return shape.position.y + capsule.height * 0.5 if capsule != null else 2.0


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


func is_final() -> bool:
	return state == State.FINAL or state == State.DOWN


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
	steps.tick(delta)
	blows.tick(delta)
	lines.tick(delta)
	if not has_live_target() and state != State.FINAL:
		_stand_over()
		return
	match state:
		State.WAIT:
			steps.lay_if_bare()
			_tap(State.INTRO, tune(&"conductor/intro_sec"))
			_play(&"floor")
			_greet()
		State.INTRO, State.TURN:
			face(direction_to_target())
			if _left <= 0.0:
				_go_on()
		State.DUEL:
			duel.tick(delta)
			if duel.is_over():
				_then = State.LEAP
				_next_part()
		State.LEAP:
			visual.position.y = LEAP_HIGH * sin(PI * clampf(1.0 - _left / maxf(tune(&"conductor/leap_sec"), 0.01), 0.0, 1.0))
			if not steps.is_gliding():
				_begin_phrase()
		State.CONDUCT:
			score.tick(delta)
			if score.is_over():
				_bow()
		State.BOW:
			if _left <= 0.0:
				_next_part()
		State.OPEN:
			if _left <= 0.0:
				_rise()
		State.RISE:
			if _left <= 0.0:
				_next_part()
		State.FINAL:
			_tick_final()


func _enter(next: State, seconds: float = 0.0) -> void:
	state = next
	_left = seconds
	visual.position.y = 0.0


## He taps for silence: his entrance, a new phase.
func _tap(next: State, seconds: float) -> void:
	_enter(next, seconds)
	_look.hear(music, phase)
	_look.rest()
	_look.set_conducting(true)
	Events.sfx.emit(&"conductor_tap", global_position)


func _begin_duel() -> void:
	_enter(State.DUEL)
	_look.set_conducting(false)
	_look.set_pairs(LOOK.PAIRS)
	_play(&"floor")
	duel.begin(_count(&"conductor/series"), phase)


## On to `_then`; a new phase first taps for silence.
func _next_part() -> void:
	if _check_phase():
		_tap(State.TURN, tune(&"conductor/turn_sec"))
		Events.sfx.emit(&"conductor_crash", global_position)
		_play(&"floor")
		if phase == LAST_PHASE:
			# Under the crash: the jump is not heard.
			music.seek(tune(&"conductor/music_finale_at"))
		_say(LINES.PHASE[phase])
	else:
		_go_on()


func _go_on() -> void:
	if _then == State.LEAP:
		_leap()
	else:
		_begin_duel()


func _leap() -> void:
	_enter(State.LEAP, tune(&"conductor/leap_sec"))
	_look.rest()
	_look.set_pairs(LOOK.PAIRS)
	face(steps.podium - Flat.of(global_position))
	steps.glide(steps.podium, _left)
	Events.sfx.emit(&"conductor_step", global_position)
	_say(LINES.TO_PODIUM)


func _begin_phrase() -> void:
	_enter(State.CONDUCT)
	face(Vector3.BACK)
	_play(&"podium")
	score.begin(_count(&"conductor/phrase"), phase)


## The phrase played out: he bows to the hall, the hall claps.
func _bow() -> void:
	_then = State.DUEL
	_enter(State.BOW, tune(&"conductor/bow_sec"))
	face(Vector3.BACK)
	_look.set_conducting(false)
	_look.set_batons(0)
	_look.pose(LOOK.Pose.BOW, _left)
	Events.sfx.emit(&"conductor_bow", global_position)
	_claps()
	_play(&"floor")
	_say(LINES.BOW)


## A punch on the podium: a pair goes out; the third - he falls off it.
func _put_out() -> void:
	var pair := score.put_out()
	if pair < 0:
		return
	Events.sfx.emit(&"conductor_baton_out", global_position)
	_say(LINES.OUT[pair])
	_play(StringName("out_%d" % (pair + 1)))
	if score.lit > 0:
		return
	score.drop()
	_then = State.DUEL
	_open()
	Events.sfx.emit(&"conductor_fall", global_position)
	steps.glide(steps.podium + Vector3.BACK * tune(&"conductor/fall_m"), tune(&"conductor/fall_sec"))


## The hero down: he stops where he stands.
func _stand_over() -> void:
	if _killed or state == State.WAIT:
		return
	_killed = true
	duel.drop()
	score.drop()
	_look.rest()


func _greet() -> void:
	if greeting != &"":
		lines.say_read(Strings.of(greeting), tune(&"conductor/line_sec"))
	else:
		lines.say_once(LINES.MEET, "meet", tune(&"conductor/line_sec"))


func _say(moment: StringName) -> void:
	lines.say(moment, tune(&"conductor/line_sec"))


## The waltz as it sounds in `part` of the fight (the knobs conductor/music_<part>_hz and _db).
func _play(part: StringName) -> void:
	music.hz = tune(StringName("conductor/music_%s_hz" % part))
	music.gain_db = tune(StringName("conductor/music_%s_db" % part))


## How many of `what` this phase: drawn from its `_min_N` to its `_max_N`.
func _count(what: StringName) -> int:
	return rng.randi_range(roundi(tune(StringName("%s_min_%d" % [what, phase]))), roundi(tune(StringName("%s_max_%d" % [what, phase]))))


## Every baton out, on his knees: the hero's window.
func _open() -> void:
	_enter(State.OPEN, tune(&"conductor/window_sec"))
	_play(&"out_3")
	_look.set_conducting(false)
	_look.set_batons(0)
	_look.pose(LOOK.Pose.OPEN, _left)
	Events.sfx.emit(&"conductor_break", global_position)


func _rise() -> void:
	_enter(State.RISE, tune(&"conductor/rise_sec"))
	_play(&"floor")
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
	if hit.kind != HitInfo.KIND_MELEE:
		return
	if state == State.CONDUCT:
		_put_out()
	elif state == State.DUEL and duel.try_catch():
		_then = State.LEAP
		_open()


# --- the finale -------------------------------------------------------------------------

func _begin_final() -> void:
	_enter(State.FINAL, tune(&"conductor/final_sec"))
	_final_said = 0
	duel.drop()
	score.drop()
	_look.set_conducting(false)
	_look.break_last(tune(&"conductor/final_sec") * FALSE_NOTE_AT)
	music.stop()
	Events.sfx.emit(&"conductor_last_baton", global_position)


func _tick_final() -> void:
	var gone := 1.0 - _left / maxf(tune(&"conductor/final_sec"), 0.01)
	if _final_said == 0 and gone >= FALSE_NOTE_AT:
		_final_said = 1
		Events.sfx.emit(&"conductor_false_note", global_position)
		# Into the silence before the claps, on till he goes.
		lines.say_once(LINES.FALL, "fall", _left)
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
	score.drop()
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
