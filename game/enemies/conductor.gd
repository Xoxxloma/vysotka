## The Conductor, tier 4's boss (docs/tasks/121_conductor_rework.md). Stages 1 and 2 go round: a phrase from his podium,
## the orchestra playing its links without a pause - a group broken cuts it, he falls and is open - then a duel on the
## floor, two series, each ending in a forte a punch may catch. In stage 3 he is alone and plays every part himself.
## His parts: the table of links (conductor_links.gd), who plays it (conductor_score.gd), the orchestra's attacks
## (conductor_orchestra.gd), his own (conductor_duel.gd). At 0 health his finale - his last baton breaks, silence, the
## hall claps. His look is `Visual/Look` (art/conductor_look.gd), called by its commands only.
class_name Conductor
extends Enemy

## Stage 2 or 3 begun.
signal phase_changed(phase: int)
## The rings of sound round his podium: one a group that plays.
signal rings_changed(count: int)
## §8ц.2: the attack the house remembered has begun.
signal recalled
## The hall claps him.
signal applauded

enum State { WAIT, INTRO, TURN, LEAP, PHRASE, DUEL, SOLO, OPEN, RISE, FINAL, DOWN }

const ROLE := &"conductor"
const LOOK := preload("res://art/conductor_look.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const DUEL := preload("res://enemies/conductor_duel.gd")
const SCORE := preload("res://enemies/conductor_score.gd")
const ORCHESTRA := preload("res://enemies/conductor_orchestra.gd")
const LINKS := preload("res://enemies/conductor_links.gd")
const SHUFFLE := preload("res://core/shuffle.gd")
const LINES := preload("res://enemies/conductor_lines.gd")
## His traits (Traits): a boss's whole body, moved by his own steps alone.
const TRAITS: Array[StringName] = [
	Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.NO_PULL, Traits.DECOY_PROOF, Traits.TROPHY_BOSS,
	Traits.MARK_PROOF, Traits.STANDS_FIRM, Traits.FIXED_BODY, Traits.NO_SQUEEZE,
]
## His draws' seed while the run has given him none (seed_with).
const DEFAULT_SEED := 1151
## A phrase is so many links, a duel so many series.
const PHRASE_LINKS := 3
const DUEL_SERIES := 2
const TUNING: Dictionary[StringName, float] = {
	&"conductor/hp": 7500.0,
	## The stages' thresholds (shares of his health); under the last one there is no pause between his steps.
	&"conductor/phase_2": 0.7,
	&"conductor/phase_3": 0.35,
	&"conductor/coda": 0.1,
	## On his podium he takes this share of a blow by the groups that play; on the floor all of it.
	&"conductor/podium_share_3": 0.25,
	&"conductor/podium_share_2": 0.5,
	&"conductor/podium_share_1": 0.75,
	&"conductor/intro_sec": 3.0,
	## A new stage: he taps for silence this long.
	&"conductor/turn_sec": 1.5,
	## The last stage's links go round so many times before his health may go under conductor/coda.
	&"conductor/solo_rounds": 2.0,
	&"conductor/speed": 6.5,
	&"conductor/leap_sec": 1.2,
	## The pauses: between two steps of a link, between two links.
	&"conductor/gap_sec": 0.4,
	&"conductor/link_gap_sec": 0.6,
	## The fall off the podium with a phrase cut; his window after it or a forte caught, then getting up.
	&"conductor/fall_m": 2.2,
	&"conductor/fall_sec": 0.3,
	&"conductor/window_sec": 4.0,
	&"conductor/rise_sec": 0.6,
	&"conductor/line_sec": 2.5,
	## The finale, then his going away.
	&"conductor/final_sec": 3.0,
	&"conductor/vanish_sec": 0.4,
	## The waltz as he fights (MusicLead): above so many Hz it is taken away, and how many dB it is off. On the floor,
	## on the podium, with one, two and three groups broken (three - his window too).
	&"conductor/music_floor_hz": 5000.0,
	&"conductor/music_floor_db": 0.0,
	&"conductor/music_podium_hz": 20000.0,
	&"conductor/music_podium_db": 0.0,
	&"conductor/music_out_1_hz": 3500.0,
	&"conductor/music_out_1_db": -1.0,
	&"conductor/music_out_2_hz": 1200.0,
	&"conductor/music_out_2_db": -2.0,
	&"conductor/music_out_3_hz": 350.0,
	&"conductor/music_out_3_db": -3.0,
	## The last stage begins the waltz's second part (its second in the track).
	&"conductor/music_finale_at": 66.0,
}
const BAR := &"CONDUCTOR_BAR"
const LAST_PHASE := 3
## His line this far over his head (m).
const LINE_OVER := 1.7
## The finale's shares: the false note the waltz ends on, the hall's claps after the silence.
const FALSE_NOTE_AT := 0.12
const CLAPS_AT := 0.6
## How high his leap to the podium goes, how near it he needs none (m).
const LEAP_HIGH := 1.2
const ON_PODIUM := 0.3
## What a blow takes off him while his health is held (and what his finale leaves him).
const HELD_HIT := 0.01
## The shares his health holds at, one after another: a stage's own till its round is gone, then the next stage's.
const HOLDS: Array[StringName] = [&"conductor/phase_2", &"conductor/phase_3", &"conductor/coda"]
## Its last blow's tag.
const TAG_END := &"conductor_end"

var state: State = State.WAIT
var phase: int = 1
var rng := RandomNumberGenerator.new()
## The key of his line about the last fight with the hero (§8ц.9), his room's to give; &"" - his usual greeting.
var greeting: StringName = &""
## His hold on the fight's track: his room's (BossRoom.music).
var music := MusicLead.new()
var _all_tuning: Dictionary[StringName, float] = {}

## §8ц.2: the attack the house remembered: the first link that has it goes first, told as it begins; &"" none.
var remembered: StringName = &""
## The corps de ballet is called out (his room's); none - nobody comes.
var call_corps: Callable
## His parts: where he goes, the blows under way, the orchestra, his own blows, who plays the links, his lines.
var steps: STEPS
var blows: BLOWS
var orchestra: ORCHESTRA
var duel: DUEL
var score: SCORE
var lines: LINES

var _look: LOOK
var _left: float = 0.0
## The links of the phrase (of the last stage's round) still to come; the last one played by its kind.
var _links: Array[StringName] = []
var _last_link: StringName = &""
var _last_series: StringName = &""
## Series of the duel still to come; the group that plays to the series under way.
var _series_left: int = 0
var _accompanist: StringName = &""
## The stage's whole round: a phrase, a duel (the last one's - its rounds). Till then his health holds at its
## threshold.
var _phrased: bool = false
var _rounded: bool = false
var _first_phrase: bool = true
## Rounds of the last stage's links begun.
var _rounds_gone: int = 0
var _pause: float = 0.0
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
	orchestra = ORCHESTRA.new(self, steps, blows, _look)
	duel = DUEL.new(self, steps, blows, _look, orchestra.chandelier, rng)
	score = SCORE.new(self, blows, duel, orchestra)
	lines = LINES.new(self, _head(), LINE_OVER)
	score.begun.connect(_on_begun)
	duel.warned.connect(func(attack: StringName) -> void:
		if attack == LINKS.FORTE:
			_say(LINES.FORTE))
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
	return DUEL.DEALT.has(key) or ORCHESTRA.DEALT.has(key)


## His own knobs and his parts'.
func _tuning() -> Dictionary[StringName, float]:
	if _all_tuning.is_empty():
		for part: Dictionary[StringName, float] in [TUNING, DUEL.TUNING, ORCHESTRA.TUNING]:
			_all_tuning.merge(part)
	return _all_tuning


## His stage's floor and his podium on it (the world), from his room.
func take_stage(stage: Rect2, podium: Vector3) -> void:
	steps.lay(stage, podium)


## A group of his orchestra on its stand (its kind LINKS.GROUPS'), from his room.
func seat(section: OrchestraSection) -> void:
	orchestra.sections[section.kind] = section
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
		State.INTRO, State.TURN, State.RISE:
			face(direction_to_target())
			if _left <= 0.0:
				_go_on()
		State.LEAP:
			visual.position.y = LEAP_HIGH * sin(PI * clampf(1.0 - _left / maxf(tune(&"conductor/leap_sec"), 0.01), 0.0, 1.0))
			if not steps.is_gliding():
				_land()
		State.PHRASE, State.SOLO:
			_tick_links(delta)
		State.DUEL:
			score.tick(delta)
			if score.is_over():
				_end_series()
		State.OPEN:
			if _left <= 0.0:
				_rise()
		State.FINAL:
			_tick_final()


func _enter(next: State, seconds: float = 0.0) -> void:
	state = next
	_left = seconds
	visual.position.y = 0.0


## He taps for silence: his entrance, a new stage.
func _tap(next: State, seconds: float) -> void:
	_enter(next, seconds)
	_look.hear(music, phase)
	_look.rest()
	_look.set_conducting(true)
	Events.sfx.emit(&"conductor_tap", global_position)


## What comes after a part of his fight ended: a new stage, the series left, the podium.
func _go_on() -> void:
	if _check_stage():
		_turn()
	elif phase == LAST_PHASE:
		_begin_solo()
	elif _series_left > 0:
		_begin_series()
	elif orchestra.live().is_empty():
		# Nobody left to conduct till the stage ends: he stays on the floor, his phrase as good as cut.
		_phrased = true
		_series_left = DUEL_SERIES
		_begin_series()
	else:
		_leap()


# --- the round: the phrase, the duel -------------------------------------------------------

func _leap() -> void:
	if Flat.distance(global_position, steps.podium) <= ON_PODIUM:
		_begin_phrase()
		return
	_enter(State.LEAP, tune(&"conductor/leap_sec"))
	_look.rest()
	face(steps.podium - Flat.of(global_position))
	steps.glide(steps.podium, _left)
	Events.sfx.emit(&"conductor_step", global_position)
	_say(LINES.TO_PODIUM)


## Up on his podium; the last group broken as he leapt - down to the hero again.
func _land() -> void:
	if orchestra.live().is_empty():
		_go_on()
	else:
		_begin_phrase()


func _begin_phrase() -> void:
	_enter(State.PHRASE)
	face(Vector3.BACK)
	_look.set_conducting(true)
	_play_groups()
	_links = _draw_phrase()
	_pause = 0.0
	if phase == 2 and call_corps.is_valid():
		call_corps.call()
	_next_link(orchestra.live())


## The first phrase of the fight in the table's order; later at random, no link twice running while there is another.
## The link with the remembered attack goes first.
func _draw_phrase() -> Array[StringName]:
	var live := orchestra.live()
	var ids: Array[StringName] = []
	for id: StringName in LINKS.PHRASE[phase]:
		var groups := LINKS.groups_in(id)
		if groups.any(func(group: StringName) -> bool: return live.has(group)):
			ids.append(id)
	var first := LINKS.link_with(ids, remembered)
	if _first_phrase:
		_first_phrase = false
		if first != &"":
			ids.erase(first)
			ids.push_front(first)
		return ids
	var counts: Dictionary[StringName, int] = {}
	for id in ids:
		counts[id] = ceili(float(PHRASE_LINKS) / ids.size())
	return SHUFFLE.bag_from(first, counts, _last_link, rng).slice(0, PHRASE_LINKS)


func _next_link(groups: Array[StringName]) -> void:
	if _links.is_empty():
		return
	_last_link = _links.pop_front()
	score.play(_last_link, groups, _gap(&"conductor/gap_sec"))


func _on_begun(attack: StringName) -> void:
	if attack == remembered:
		remembered = &""
		recalled.emit()


## A pause of his; none in his coda.
func _gap(key: StringName) -> float:
	return 0.0 if phase == LAST_PHASE and _share() <= tune(&"conductor/coda") else tune(key)


## The phrase's links, or the last stage's, one after another.
func _tick_links(delta: float) -> void:
	score.tick(delta)
	if not score.is_over():
		_pause = _gap(&"conductor/link_gap_sec")
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if state == State.SOLO:
		_next_solo()
	elif _links.is_empty():
		_end_phrase()
	else:
		_next_link(orchestra.live())


## The phrase played to its end: the hall claps, he goes down to the hero with no window.
func _end_phrase() -> void:
	_say(LINES.BOW)
	_claps()
	_phrased = true
	_series_left = DUEL_SERIES
	_look.set_conducting(false)
	_go_on()


func _begin_series() -> void:
	_enter(State.DUEL)
	_look.set_conducting(false)
	_play_groups()
	_series_left -= 1
	var ids: Array = LINKS.SERIES[phase]
	var counts: Dictionary[StringName, int] = {}
	for id: StringName in ids:
		counts[id] = 1
	_last_series = SHUFFLE.bag_from(LINKS.link_with(ids, remembered), counts, _last_series, rng)[0]
	_accompanist = _draw_accompanist(_last_series)
	var groups: Array[StringName] = []
	if _accompanist != &"":
		groups.append(_accompanist)
	score.play(_last_series, groups, tune(&"conductor/gap_sec"))


## One of the groups that play and have a step in series `id`, not the last one's while there is another; &"" none.
func _draw_accompanist(id: StringName) -> StringName:
	var live := orchestra.live()
	var able := LINKS.groups_in(id).filter(func(group: StringName) -> bool: return live.has(group))
	if able.size() > 1:
		able.erase(_accompanist)
	return able[rng.randi_range(0, able.size() - 1)] if not able.is_empty() else &""


func _end_series() -> void:
	if _series_left <= 0:
		_rounded = _phrased
	_go_on()


## He stands on his podium over the orchestra: in his phrase, before the first one, as a stage begins there.
func _conducts() -> bool:
	return state in [State.INTRO, State.TURN, State.PHRASE] and Flat.distance(global_position, steps.podium) <= ON_PODIUM


## A group broken: its light among his batons goes, its attacks with it; while he conducts - he falls off his podium.
func _on_section_broken(section: OrchestraSection) -> void:
	var pair := LINKS.GROUPS.find(section.kind)
	_look.set_pair(pair, false)
	score.forget(section.kind)
	_tell_rings()
	Events.sfx.emit(&"conductor_baton_out", section.global_position)
	_say(LINES.OUT[pair])
	if not _conducts():
		if state == State.DUEL:
			_play_groups()
		return
	score.drop()
	_phrased = true
	_series_left = DUEL_SERIES
	_open()
	Events.sfx.emit(&"conductor_fall", global_position)
	steps.glide(steps.podium + Vector3.BACK * tune(&"conductor/fall_m"), tune(&"conductor/fall_sec"))


# --- the stages -----------------------------------------------------------------------------

func _share() -> float:
	return health.hp / maxf(health.max_hp, 1.0)


## The share his health holds at now: no blow, however hard, takes him past a stage he has not played; 0 - the last
## one's round is gone.
func _floor() -> float:
	var at := phase - 1 + int(_rounded)
	return tune(HOLDS[at]) if at < HOLDS.size() else 0.0


## True when a new stage begins: its round done, his health down to the threshold.
func _check_stage() -> bool:
	if phase == LAST_PHASE or not _rounded or _share() > tune(HOLDS[phase - 1]) + 0.001:
		return false
	phase += 1
	_phrased = false
	_rounded = false
	_series_left = 0
	return true


## Stage 2: the curtain opens, the groups play again. Stage 3: the light goes, the strings snap, the musicians fall.
func _turn() -> void:
	_tap(State.TURN, tune(&"conductor/turn_sec"))
	Events.sfx.emit(&"conductor_crash", global_position)
	orchestra.solo = phase == LAST_PHASE
	for group: StringName in orchestra.sections:
		if orchestra.solo:
			orchestra.sections[group].collapse()
		else:
			orchestra.sections[group].revive()
	_look.set_pairs(LOOK.PAIRS)
	_play(&"floor")
	if orchestra.solo:
		_links.clear()
		# Under the crash: the jump is not heard.
		music.seek(tune(&"conductor/music_finale_at"))
	_say(LINES.PHASE[phase])
	_tell_rings()
	phase_changed.emit(phase)
	_tell_bar()


func _begin_solo() -> void:
	_enter(State.SOLO)
	duel.stage = phase
	_look.set_conducting(false)
	_play(&"podium")
	_pause = 0.0
	if score.is_over():
		_next_solo()


## The last stage's links go round in one order; the rounds done, nothing holds his health.
func _next_solo() -> void:
	if _links.is_empty():
		_rounded = _rounds_gone >= roundi(tune(&"conductor/solo_rounds"))
		_rounds_gone += 1
		_links = LINKS.SOLO.duplicate()
	_next_link(LINKS.GROUPS)


## The hero down: he stops where he stands.
func _stand_over() -> void:
	if _killed or state == State.WAIT:
		return
	_killed = true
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


## The waltz by the groups that play: whole on the podium, a little dull on the floor, duller with each one broken.
func _play_groups() -> void:
	var out := orchestra.sections.size() - orchestra.live().size()
	_play(StringName("out_%d" % out) if out > 0 else (&"podium" if state == State.PHRASE else &"floor"))


func _tell_rings() -> void:
	rings_changed.emit(0 if orchestra.solo else orchestra.live().size())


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
	_light_pairs()
	Events.sfx.emit(&"conductor_rise", global_position)


## His batons burn by the groups that play; alone he lights them all.
func _light_pairs() -> void:
	_look.set_pairs(LOOK.PAIRS)
	if orchestra.solo or orchestra.sections.is_empty():
		return
	var live := orchestra.live()
	for pair in LINKS.GROUPS.size():
		_look.set_pair(pair, live.has(LINKS.GROUPS[pair]))


## The blow that would end him leaves him a breath: his finale ends him. On his podium the orchestra covers him; till
## the stage has gone its round his health holds at its threshold.
func _pre_hit(hit: HitInfo) -> bool:
	if hit == null or state == State.FINAL or state == State.DOWN:
		return false
	if not _guard_hit(hit):
		return false
	if _conducts():
		hit.amount *= _podium_share()
	# Held at the threshold he is hit all the same: a punch still catches a forte.
	hit.amount = clampf(hit.amount, 0.0, maxf(health.hp - health.max_hp * _floor(), HELD_HIT))
	if hit.amount >= health.hp - HELD_HIT:
		hit.amount = maxf(health.hp - HELD_HIT, 0.0)
		_begin_final()
	return hit.amount > 0.0


func _podium_share() -> float:
	var live := orchestra.live().size()
	return tune(StringName("conductor/podium_share_%d" % live)) if live > 0 else 1.0


func _on_hit_taken(hit: HitInfo) -> void:
	if not hit.muffled:
		_look.flash()
	if hit.kind == HitInfo.KIND_MELEE and (state == State.DUEL or state == State.SOLO) and duel.try_catch():
		score.drop()
		if state == State.DUEL and _series_left <= 0:
			_rounded = _phrased
		_open()


# --- the finale -------------------------------------------------------------------------

func _begin_final() -> void:
	_enter(State.FINAL, tune(&"conductor/final_sec"))
	_final_said = 0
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
	applauded.emit()
	Events.sfx.emit(&"conductor_applause", global_position)


## Out of the enemies, the bar gone; he goes away over conductor/vanish_sec, then is freed.
func _die(_hit: HitInfo) -> void:
	if state != State.FINAL:
		# Killed past his finale (true damage): the waltz goes all the same, the hall claps.
		music.stop()
		_claps()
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
