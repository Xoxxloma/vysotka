## The Conductor with his orchestra, tier 4's boss (docs/tasks/122_orchestra_fight.md). He never leaves his podium: the
## groups play their phrases in turn, his own between them, every blow on a beat of the waltz (conductor_clock.gd). One
## health for all (conductor_health.gd): what a group or he loses the bar loses; one shot over several of them hurts one
## whole, the others by a share (shared_bar.gd). While a group plays he is covered and keeps his last point. All broken -
## his batons fall, he is open till half of what he has is out; then he plays alone till the rest is: the stage is over.
## After the last one his finale - his last baton breaks, silence, the hall claps.
## His parts: the table of phrases (conductor_phrases.gd), who plays when (conductor_parts.gd), the attacks
## (conductor_attacks.gd), the answers to a hero who keeps to one place (conductor_answers.gd), the blows under way
## (conductor_blows.gd). His look is `Visual/Look` (art/conductor_look.gd), called by its commands only.
class_name Conductor
extends Enemy

## A new stage begun.
signal phase_changed(phase: int)
## The rings of sound round his podium: one a group that plays.
signal rings_changed(count: int)
## The hall claps him.
signal applauded

enum State { WAIT, INTRO, TURN, PLAY, OPEN, RISE, FINAL, DOWN }

const ROLE := &"conductor"
const LOOK := preload("res://art/conductor_look.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const HEALTH := preload("res://enemies/conductor_health.gd")
const SHARED := preload("res://enemies/shared_bar.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const ORCHESTRA := preload("res://enemies/conductor_attacks.gd")
const VOLLEYS := preload("res://enemies/conductor_volleys.gd")
const PARTS := preload("res://enemies/conductor_parts.gd")
const ANSWERS := preload("res://enemies/conductor_answers.gd")
const LINES := preload("res://enemies/conductor_lines.gd")
## His traits (Traits): a boss's whole body, moved by his own steps alone.
const TRAITS: Array[StringName] = [
	Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.NO_PULL, Traits.DECOY_PROOF, Traits.TROPHY_BOSS,
	Traits.MARK_PROOF, Traits.STANDS_FIRM, Traits.FIXED_BODY, Traits.NO_SQUEEZE,
]
## His draws' seed while the run has given him none (seed_with).
const DEFAULT_SEED := 1151
const TUNING: Dictionary[StringName, float] = {
	## While a group plays he takes this share of a blow.
	&"conductor/covered_share": 0.25,
	&"conductor/intro_sec": 3.0,
	## A new stage: he taps for silence this long.
	&"conductor/turn_sec": 1.5,
	## His window with every group broken, then getting up.
	&"conductor/window_sec": 5.0,
	&"conductor/rise_sec": 0.6,
	&"conductor/line_sec": 2.5,
	## The finale, then his going away.
	&"conductor/final_sec": 3.0,
	&"conductor/vanish_sec": 0.4,
	## His waltz through the whole fight (MusicLead, dB): the blows are heard over it.
	&"conductor/music_db": -2.0,
	## So much quicker the waltz goes, the beats with it, for each group broken and for each stage behind; the most in all.
	&"conductor/tempo_step": 0.04,
	&"conductor/tempo_most": 0.12,
}
const BAR := &"ENEMY_ORCHESTRA"
const LAST_PHASE := 3
## His line this far over his head (m).
const LINE_OVER := 1.7
## The finale's shares: the false note the waltz ends on, the hall's claps after the silence.
const FALSE_NOTE_AT := 0.12
const CLAPS_AT := 0.6
## What he keeps while a group plays; what his finale leaves him.
const LAST_POINT := 1.0
const HELD_HIT := 0.01
## How quickly he turns on his podium (rad/s).
const TURN_RATE := 12.0
## Its last blow's tag.
const TAG_END := &"conductor_end"

var state: State = State.WAIT
var phase: int = 1
var rng := RandomNumberGenerator.new()
## The key of his line about the last fight with the hero (§8ц.9), his room's to give; &"" - his usual greeting.
var greeting: StringName = &""
## His hold on the fight's track: his room's (BossRoom.music).
var music := MusicLead.new():
	set(value):
		music = value
		clock.lead = value
var _all_tuning: Dictionary[StringName, float] = {}

## His parts: his stage and his podium, the beats, the blows under way, the attacks, what plays when, his lines.
var steps: STEPS
var clock := CLOCK.new()
var blows: BLOWS
var orchestra: ORCHESTRA
var parts: PARTS
var answers: ANSWERS
var lines: LINES

var _look: LOOK
var _left: float = 0.0
## His own share of the stage's health left; each group's health as the bar has it.
var _own: float = 0.0
var _groups_hp: Dictionary[StringName, float] = {}
## What one action of the hero's takes from the bar over several bodies.
var _shared := SHARED.new()
## What his window may still take.
var _window: float = 0.0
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
	blows.clock = clock
	clock.lead = music
	orchestra = ORCHESTRA.new(self, steps, blows, clock, _look, rng)
	parts = PARTS.new(self, orchestra, clock)
	answers = ANSWERS.new(self, orchestra, clock)
	lines = LINES.new(self, _head(), LINE_OVER)
	_own = HEALTH.own()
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
	return ORCHESTRA.DEALT.has(key)


## His own knobs and his parts'.
func _tuning() -> Dictionary[StringName, float]:
	if _all_tuning.is_empty():
		for part: Dictionary[StringName, float] in [TUNING, BLOWS.TUNING, ORCHESTRA.TUNING, VOLLEYS.TUNING, PARTS.TUNING, ANSWERS.TUNING]:
			_all_tuning.merge(part)
	return _all_tuning


## His stage's floor and his podium on it (the world), from his room.
func take_stage(stage: Rect2, podium: Vector3) -> void:
	steps.lay(stage, podium)


## A group of his orchestra on its stand (its kind PHRASES.GROUPS'), from his room.
func seat(section: OrchestraSection) -> void:
	orchestra.sections[section.kind] = section
	section.hear(music)
	if daze.together.is_empty():
		daze.together.append(self)
	daze.together.append(section)
	section.daze.together = daze.together
	_groups_hp[section.kind] = section.health.hp
	section.health.add_hit_interceptor(_on_group_blow.bind(section))
	section.health.changed.connect(func(hp: float, _max: float) -> void: _group_lost(section.kind, hp))
	section.broken.connect(_on_section_broken)
	var rect := Rect2(Vector2(section.global_position.x, section.global_position.z) - section.size * 0.5, section.size)
	steps.blocks.append(rect)
	_tell_rings()


## His draws by the run's seed (the director's bosses part): the same seed, the same fight.
func seed_with(value: int) -> void:
	rng.seed = value


## How high his head is (m): the top of his body's shape.
func _head() -> float:
	var shape := get_node(^"CollisionShape3D") as CollisionShape3D
	var capsule := shape.shape as CapsuleShape3D
	return shape.position.y + capsule.height * 0.5 if capsule != null else 2.0


func _max_hp() -> float:
	return HEALTH.whole()


# --- never pushed, grabbed, stunned, made elite ---------------------------------------

func push_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func strike_push(_impulse: Vector3, _source: Node) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func freeze(_seconds: float, _away: Vector3) -> void:
	pass


func make_elite() -> void:
	pass


## A slow on him or on a group is the waltz's: it and its beats go slower, the whole fight with them.
func run_at(share: float) -> void:
	music.drag = share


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
	_left -= delta * music.drag
	_shared.tick(delta)
	var struck := clock.tick(delta)
	blows.tick()
	lines.tick(delta)
	if not has_live_target() and state != State.FINAL:
		_stand_over()
		return
	if state != State.FINAL:
		orchestra.tick()
		_turn_to(orchestra.looks_to, delta * music.drag)
	match state:
		State.WAIT:
			steps.lay_if_bare()
			_tap(State.INTRO, tune(&"conductor/intro_sec"))
			music.gain_db = tune(&"conductor/music_db")
			_set_tempo()
			_greet()
		State.INTRO, State.TURN, State.RISE:
			if _left <= 0.0:
				_begin_play()
		State.PLAY:
			_tick_play(delta, struck)
		State.OPEN:
			if _left <= 0.0:
				_rise()
		State.FINAL:
			_tick_final()


func _turn_to(way: Vector3, delta: float) -> void:
	var off := facing.signed_angle_to(way.normalized(), Vector3.UP)
	face(facing.rotated(Vector3.UP, clampf(off, -TURN_RATE * delta, TURN_RATE * delta)))


func _enter(next: State, seconds: float = 0.0) -> void:
	state = next
	_left = seconds


## He taps for silence: his entrance, a new stage.
func _tap(next: State, seconds: float) -> void:
	_enter(next, seconds)
	_look.hear(music, phase)
	_look.rest()
	_look.set_conducting(true)
	Events.sfx.emit(&"conductor_tap", global_position)


# --- the phrases ------------------------------------------------------------------------------

func _begin_play() -> void:
	_enter(State.PLAY)
	_look.rest()
	_look.set_conducting(true)
	answers.forget()


## The parts go on beat by beat round the answers.
func _tick_play(delta: float, struck: bool) -> void:
	answers.tick(delta * music.drag, Flat.distance(target.global_position, steps.podium) <= tune(&"conductor/stand_m"))
	if struck:
		if not parts.is_opening():
			answers.beat()
		parts.beat()


## Health's interceptor on every group: the blow is its body's part of the hero's action.
func _on_group_blow(hit: HitInfo, section: OrchestraSection) -> bool:
	hit.land_shared(_shared.takes(hit, section, hit.amount, HEALTH.shared_rest(), section.health.hp))
	return hit.amount > 0.0


## `kind`'s health is `hp` now: the common bar loses what it lost.
func _group_lost(kind: StringName, hp: float) -> void:
	var lost := _groups_hp[kind] - hp
	_groups_hp[kind] = hp
	if lost > 0.0:
		answers.struck(kind)
	health.drain(lost)


## A group broken: its light among his batons goes, its red with it; in the middle of its phrase he comes in from the
## next bar. The last one - his batons fall.
func _on_section_broken(section: OrchestraSection) -> void:
	_group_lost(section.kind, 0.0)
	var pair := PHRASES.GROUPS.find(section.kind)
	_look.set_pair(pair, false)
	orchestra.forget(section.kind)
	_tell_rings()
	Events.sfx.emit(&"conductor_baton_out", section.global_position)
	_say(LINES.OUT[pair])
	_set_tempo()
	music.stumble()
	if orchestra.live().is_empty() and not is_final():
		_open()
		return
	if state != State.PLAY:
		return
	parts.group_out(section.kind)


# --- the stages -----------------------------------------------------------------------------

## His own share is out: the stage is over, its groups play again; past the last one - his finale.
func _end_stage() -> void:
	if phase >= HEALTH.stages():
		_begin_final()
	else:
		_enter(State.TURN, INF)
		_turn.call_deferred()


func _turn() -> void:
	phase += 1
	_own = HEALTH.own()
	parts.begin_stage(phase)
	orchestra.drop()
	for group: StringName in orchestra.sections:
		_groups_hp[group] = HEALTH.group()
		orchestra.sections[group].revive()
	_tap(State.TURN, tune(&"conductor/turn_sec"))
	Events.sfx.emit(&"conductor_crash", global_position)
	_look.set_pairs(LOOK.PAIRS)
	_set_tempo()
	_tell_rings()
	phase_changed.emit(phase)
	_tell_bar()


## The hero down: he stops where he stands.
func _stand_over() -> void:
	if _killed or state == State.WAIT:
		return
	_killed = true
	orchestra.drop()
	_look.rest()


func _greet() -> void:
	if greeting != &"":
		lines.say_read(Strings.of(greeting), tune(&"conductor/line_sec"))
	else:
		lines.say_once(LINES.MEET, "meet", tune(&"conductor/line_sec"))


func _say(moment: StringName) -> void:
	lines.say(moment, tune(&"conductor/line_sec"))


## The waltz, and the beats with it, by the groups broken and the stages behind.
func _set_tempo() -> void:
	var broken := orchestra.sections.size() - orchestra.live().size()
	music.pace = 1.0 + minf(tune(&"conductor/tempo_step") * (phase - 1 + broken), tune(&"conductor/tempo_most"))


func _tell_rings() -> void:
	rings_changed.emit(orchestra.live().size())


## Every baton out, on his knees: the hero's window.
func _open() -> void:
	_window = HEALTH.window(_own)
	orchestra.drop()
	parts.stop()
	orchestra.looks_to = Vector3.BACK
	_enter(State.OPEN, tune(&"conductor/window_sec"))
	_look.set_conducting(false)
	_look.set_batons(0)
	_look.pose(LOOK.Pose.OPEN, _left)
	Events.sfx.emit(&"conductor_break", global_position)


## Alone he lights every baton.
func _rise() -> void:
	_enter(State.RISE, tune(&"conductor/rise_sec"))
	_look.rest()
	_look.set_pairs(LOOK.PAIRS)
	Events.sfx.emit(&"conductor_rise", global_position)


## While a group plays the orchestra covers him and he keeps his last point; the blow that takes the last his window
## gives gets him up. The blow that would end his share leaves him a breath: his finale ends him. Its action is over
## with the stage: the groups called back lose nothing of it.
func _pre_hit(hit: HitInfo) -> bool:
	if hit == null or is_final() or not _guard_hit(hit):
		return false
	var covered := not orchestra.live().is_empty()
	if covered and _own <= LAST_POINT:
		return false
	if covered:
		hit.amount *= tune(&"conductor/covered_share")
	hit.land_shared(_shared.takes(hit, self, hit.amount, HEALTH.shared_rest()))
	if covered:
		hit.amount = minf(hit.amount, _own - LAST_POINT)
	elif state == State.OPEN:
		hit.amount = minf(hit.amount, _window)
		_window -= hit.amount
		if _window <= 0.0:
			_rise()
	elif state != State.PLAY:
		hit.amount = minf(hit.amount, _own - LAST_POINT)
	elif hit.amount >= _own - HELD_HIT:
		hit.amount = _own - HELD_HIT
		_shared.spend()
		_end_stage()
	return hit.amount > 0.0


func _on_hit_taken(hit: HitInfo) -> void:
	_own -= hit.amount


# --- the finale -------------------------------------------------------------------------

func _begin_final() -> void:
	_enter(State.FINAL, tune(&"conductor/final_sec"))
	_final_said = 0
	orchestra.drop()
	for group: StringName in orchestra.sections:
		orchestra.sections[group].collapse()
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
	applauded.emit()
	Events.sfx.emit(&"conductor_applause", global_position)


## Out of the enemies, the bar gone; he goes away over conductor/vanish_sec, then is freed.
func _die(_hit: HitInfo) -> void:
	if state != State.FINAL:
		# Killed past his finale (true damage): the waltz goes all the same, the hall claps.
		music.stop()
		_claps()
	orchestra.drop()
	_enter(State.DOWN, tune(&"conductor/vanish_sec"))
	remove_from_group(Groups.ENEMIES)
	collision_layer = 0
	collision_mask = 0
	hurtbox.collision_layer = 0
	_tell_bar()


## The HUD's bar: one for the orchestra and him, a mark at each stage's end.
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if state == State.DOWN:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	var marks := PackedFloat32Array()
	for stage in range(1, HEALTH.stages()):
		marks.append(1.0 - float(stage) / HEALTH.stages())
	Events.boss_bar_changed.emit(Strings.of(BAR), health.hp / maxf(health.max_hp, 1.0), false, marks)
