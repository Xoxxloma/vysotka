## The attacks of the orchestra and of the Conductor (docs/tasks/122_orchestra_fight.md), each laid as its blows
## (conductor_blows.gd) on the beats of the fight's clock: all of them go from his podium or across the whole stage. A
## group shows its own, his batons show where it lands, the floor is ruled for the phrase (conductor_floor_look.gd).
## No class_name: preload("res://enemies/conductor_attacks.gd").
extends RefCounted

const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const WAYS := preload("res://enemies/conductor_ways.gd")
const DODGE := preload("res://enemies/conductor_dodge.gd")
const FLOOR_LOOK := preload("res://enemies/conductor_floor_look.gd")
const LOOK := preload("res://art/conductor_look.gd")
const BAR := CLOCK.BEATS
const TUNING: Dictionary[StringName, float] = {
	&"conductor/chord_damage": 18.0,
	&"conductor/scale_damage": 18.0,
	&"conductor/roll_damage": 16.0,
	&"conductor/scatter_damage": 16.0,
	&"conductor/quarters_damage": 20.0,
	&"conductor/lines_damage": 18.0,
	&"conductor/slide_damage": 18.0,
	&"conductor/fan_damage": 20.0,
	&"conductor/blast_damage": 20.0,
	&"conductor/three_damage": 16.0,
	&"conductor/sweep_damage": 18.0,
	&"conductor/tap_damage": 16.0,
	## The kettledrums: a circle of the roll and of the scatter.
	&"conductor/roll_m": 2.0,
	## A strip of the three counts (m); a sweep's angle and how far its near edge is from the hero (m).
	&"conductor/three_wide": 1.6,
	&"conductor/sweep_deg": 45.0,
	&"conductor/sweep_out": 3.2,
	## A group's volley: so far round its stand (m), its push (m/s).
	&"conductor/volley_damage": 18.0,
	&"conductor/volley_m": 3.2,
	&"conductor/volley_push": 14.0,
	## The music stand: its circle (m), its blow, its push (m/s).
	&"conductor/stand_m": 2.6,
	&"conductor/stand_damage": 14.0,
	&"conductor/stand_push": 14.0,
}
## Its blows (Enemy.tune scales them for the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"conductor/chord_damage", &"conductor/scale_damage", &"conductor/roll_damage", &"conductor/scatter_damage",
	&"conductor/quarters_damage", &"conductor/lines_damage", &"conductor/slide_damage", &"conductor/fan_damage",
	&"conductor/blast_damage", &"conductor/three_damage", &"conductor/sweep_damage", &"conductor/tap_damage",
	&"conductor/volley_damage", &"conductor/stand_damage",
]
## The piano's keys along the stage, its strings' strips across it, the brass's lanes round the podium.
const KEYS := 12
const STRIPS := 8
const LANES := 24
const LANE := TAU / LANES
## A chord: so many red keys, no more than so many side by side, one of them by a wall.
const CHORD_RED := Vector2i(7, 8)
const CHORD_RUN := 2
const CHORD_TRIES := 6
## No wall of the stage is farther than this (m).
const TO_THE_WALLS := 30.0
## A strip begins this far off its wall: from inside the wall nothing is in sight (m).
const OFF_WALL := 0.2
## A roll's circles.
const TAPS := 3
## A scatter: so many circles at once, so many times over; their middles in a circle's radii - this far from each other,
## from the last time's, from a wall; so many places drawn for them.
const SCATTERED := 6
const SCATTERS := 3
const SCATTER_APART := 2.5
const SCATTER_OFF_LAST := 1.25
const SCATTER_OFF_WALL := 0.6
const SCATTER_DRAWS := 300
const SCATTER_TRIES := 4
## A sweep's near edge is looked for in so many steps, from the farthest one in.
## Where the stands leave him no way to a sweep's edge at its whole distance, it is nearer.
const SWEEP_NEARER: Array[float] = [1.0, 0.75, 0.5]
const EDGE_STEPS := 12
## A group's instruments go up so many beats after its red: its last blow is seen first.
const CUE_LATE := 1
## Each attack's sound at its first red (&"" none).
const WARN_SOUNDS: Dictionary[StringName, StringName] = {
	PHRASES.CHORD: &"", PHRASES.SCALE: &"piano_windup", PHRASES.ROLL: &"", PHRASES.SCATTER: &"",
	PHRASES.QUARTERS: &"conductor_timpani_roll", PHRASES.LINES: &"", PHRASES.SLIDE: &"conductor_wave_windup",
	PHRASES.FAN: &"", PHRASES.BLAST: &"conductor_brass_windup", PHRASES.THREE: &"conductor_baton_lit",
	PHRASES.SWEEP: &"conductor_lunge_windup", PHRASES.TAP: &"", PHRASES.VOLLEY: &"",
	PHRASES.STAND: &"conductor_lunge_windup",
}
## At its blow: of places struck at once the first ones take one each, those struck a beat after a beat take turns -
## the same sound again within half a second is played down (SfxPlayer, `audio/repeat_sec`).
const SOUNDS: Dictionary[StringName, Array] = {
	PHRASES.CHORD: [&"piano_bite", &"conductor_timpani_out"],
	PHRASES.SCALE: [&"conductor_timpani_in", &"conductor_timpani_out"],
	PHRASES.ROLL: [&"conductor_timpani_in", &"conductor_timpani_out"],
	PHRASES.SCATTER: [&"conductor_timpani_in", &"conductor_timpani_out"],
	PHRASES.QUARTERS: [&"conductor_timpani_in"],
	PHRASES.LINES: [&"conductor_wave", &"conductor_cadence"],
	PHRASES.SLIDE: [&"conductor_lunge", &"conductor_cadence"],
	PHRASES.FAN: [&"conductor_brass", &"trumpet_blast"],
	PHRASES.BLAST: [&"conductor_brass", &"trumpet_blast"],
	PHRASES.THREE: [&"conductor_lunge", &"conductor_forte_hit"],
	PHRASES.SWEEP: [&"conductor_lunge", &"conductor_forte_hit"],
	PHRASES.TAP: [&"conductor_lunge", &"conductor_forte_hit"],
	PHRASES.STAND: [&"conductor_tap"],
}
## A group's volley: at its red, at its blow.
const VOLLEY_SOUNDS: Dictionary[StringName, Array] = {
	PHRASES.STRINGS: [&"conductor_wave_windup", &"conductor_wave"],
	PHRASES.BRASS: [&"conductor_brass_windup", &"conductor_brass"],
	PHRASES.DRUMS: [&"conductor_timpani_roll", &"conductor_timpani_in"],
}
const SCALE_KEYS := &"piano_bite"
## What a group's look calls its attack (orchestra_section_look.gd).
const LOOK_WORDS: Dictionary[StringName, StringName] = {
	PHRASES.CHORD: &"keyboard", PHRASES.SCALE: &"keyboard", PHRASES.ROLL: &"timpani", PHRASES.SCATTER: &"timpani",
	PHRASES.QUARTERS: &"timpani", PHRASES.LINES: &"legato", PHRASES.SLIDE: &"glissando", PHRASES.FAN: &"tush",
	PHRASES.BLAST: &"fanfare", PHRASES.VOLLEY: &"volley",
}


## Something to do at a beat to come.
class Later:
	var beat: int
	var group: StringName
	## A method of this script's or of a look's, bound: a lambda that names a member would hold this script, and it
	## holds the list - a fight left in the middle would never be freed.
	var what: Callable

	func _init(p_beat: int, p_group: StringName, p_what: Callable) -> void:
		beat = p_beat
		group = p_group
		what = p_what


## The groups on the stage (conductor_phrases.gd's names).
var sections: Dictionary[StringName, OrchestraSection] = {}

## Where he turns: the hall, or the hero his own baton goes at.
var looks_to: Vector3 = Vector3.BACK

var _body: Enemy
var _steps: STEPS
var _blows: BLOWS
var _clock: CLOCK
var _look: LOOK
var _ways: WAYS
var _dodge: DODGE
var _floor: FLOOR_LOOK
var _rng: RandomNumberGenerator
var _plays: Dictionary[StringName, Callable] = {}
var _later: Array[Later] = []
## The chord's red keys now, a bit a key, and all the sets it may take; the part the last lines or fan went over.
var _chord: int = 0
var _chords: Array[int] = _all_chords()
var _part: int = 0
## The middles of the last scatter's circles.
var _scattered: Array[Vector3] = []


func _init(body: Enemy, steps: STEPS, blows: BLOWS, clock: CLOCK, look: LOOK, rng: RandomNumberGenerator) -> void:
	_body = body
	_steps = steps
	_blows = blows
	_clock = clock
	_look = look
	_rng = rng
	_ways = WAYS.new(steps)
	_dodge = DODGE.new(steps, _ways, blows, clock)
	_floor = FLOOR_LOOK.new()
	body.add_child(_floor)
	_plays = {
		PHRASES.CHORD: _play_chord, PHRASES.SCALE: _play_scale, PHRASES.ROLL: _play_roll.bind(PHRASES.ROLL), PHRASES.SCATTER: _play_scatter,
		PHRASES.QUARTERS: _play_quarters, PHRASES.LINES: _play_lines, PHRASES.SLIDE: _play_slide, PHRASES.FAN: _play_fan,
		PHRASES.BLAST: _play_blast, PHRASES.THREE: _play_three, PHRASES.SWEEP: _play_sweep,
		PHRASES.TAP: _play_roll.bind(PHRASES.TAP), PHRASES.VOLLEY: _play_volley, PHRASES.STAND: _play_stand,
	}
	_blows.landed.connect(_on_landed)


## The groups that still play.
func live() -> Array[StringName]:
	var out: Array[StringName] = []
	for group in PHRASES.GROUPS:
		if sections.has(group) and not sections[group].is_broken():
			out.append(group)
	return out


## `attack` begins on this beat, `how` as its phrase has it: the beats till the next step may; 0 - it does not, there
## would be no way out of it now.
func begin(attack: StringName, how: StringName) -> int:
	var beats: int = _plays[attack].call(how)
	if beats > 0 and WARN_SOUNDS[attack] != &"":
		Events.sfx.emit(WARN_SOUNDS[attack], _from(attack))
	return beats


## The floor ruled for the `attacks` to come: the keys, the strips, the lanes, the quarters; nothing for the rest.
func rule(attacks: Array) -> void:
	var stage := _steps.stage
	_floor.clear()
	if attacks.has(PHRASES.CHORD):
		_floor.rule_keys(stage, KEYS)
	if attacks.has(PHRASES.LINES):
		_floor.rule_strips(stage, STRIPS)
	if attacks.has(PHRASES.FAN):
		_floor.rule_lanes(stage, _steps.podium, LANES)
	if attacks.has(PHRASES.QUARTERS):
		_floor.rule_quarters(stage)


## What is due by the beat struck now.
func tick() -> void:
	for each: Later in _later.duplicate():
		if each.beat <= _clock.count and _later.has(each):
			_later.erase(each)
			each.what.call()


## A group plays no more: its red goes, what it had to come too.
func forget(group: StringName) -> void:
	_blows.cancel_of(group)
	_later = _later.filter(func(each: Later) -> bool: return each.group != group)


## All that is under way goes.
func drop() -> void:
	_later.clear()
	_blows.cancel()
	_floor.clear()


func _hero() -> Vector3:
	return Flat.of(_body.target.global_position)


func _from(attack: StringName) -> Vector3:
	var group: StringName = PHRASES.GROUP_OF.get(attack, &"")
	return sections[group].mouth() if sections.has(group) else _steps.podium


func _at(beats: int, attack: StringName, what: Callable) -> void:
	var group: StringName = PHRASES.GROUP_OF.get(attack, &"")
	_later.append(Later.new(_clock.count + beats, group, what))


## A blow of `attack` over `area`: its red `shows` beats from now, it strikes its warning later (or `beats`).
func _blow(attack: StringName, area: BlowArea, series: BLOWS.Series = null, shows: int = 0, beats: int = PHRASES.WARN[attack]) -> BLOWS.Blow:
	var damage := _body.tune(StringName("conductor/%s_damage" % String(attack).trim_prefix("conductor_")))
	var blow := BLOWS.Blow.new(attack, area, damage)
	blow.on_beats(_clock.count + shows, _clock.count + shows + beats)
	blow.group = PHRASES.GROUP_OF.get(attack, &"")
	blow.series = series
	return blow


## `blows` go over all that is under way if the hero has a way out of it all: false - none of them does.
func _lay(blows: Array[BLOWS.Blow]) -> bool:
	if not _dodge.open(_body.target as Hero, blows):
		return false
	for blow in blows:
		_blows.add(blow)
	return true


## Several places struck at once by one attack: the first of them sound for all.
func _lay_all(attack: StringName, areas: Array[BlowArea]) -> bool:
	var series := BLOWS.Series.new()
	var blows: Array[BLOWS.Blow] = []
	for index in areas.size():
		blows.append(_blow(attack, areas[index], series))
		if index < SOUNDS[attack].size():
			blows[index].sound = SOUNDS[attack][index]
	return _lay(blows)


## `blow` as one of a run, a beat after a beat.
func _in_turn(blow: BLOWS.Blow) -> BLOWS.Blow:
	var sounds := SOUNDS[blow.tag]
	blow.sound = sounds[blow.strikes % sounds.size()]
	return blow


## The group plays `attack` so that it lands at `place`: his pair of batons shows it, its musicians get ready.
func _cue(attack: StringName, place: Vector3) -> void:
	var beats: int = PHRASES.WARN[attack]
	var group: StringName = PHRASES.GROUP_OF[attack]
	_look.conduct(PHRASES.GROUPS.find(group), place, beats * CLOCK.BEAT)
	_at(CUE_LATE, attack, _warn_group.bind(attack))


func _warn_group(attack: StringName) -> void:
	var group: StringName = PHRASES.GROUP_OF[attack]
	if sections.has(group):
		sections[group].warn(LOOK_WORDS[attack], (PHRASES.WARN[attack] - CUE_LATE) * CLOCK.BEAT)


func _on_landed(blow: BLOWS.Blow) -> void:
	if blow.strikes < 0:
		return
	_floor.flash(blow.edge)
	if blow.sound != &"" and sections.has(blow.group):
		sections[blow.group].strike(LOOK_WORDS[blow.tag])


# --- the piano: keys along the stage ---------------------------------------------------------

func _key_wide() -> float:
	return _steps.stage.size.x / KEYS


func _key_at(at: Vector3) -> int:
	return clampi(floori((at.x - _steps.stage.position.x) / _key_wide()), 0, KEYS - 1)


## Key `index` from the far wall to the footlights.
func key_area(index: int) -> BlowArea:
	var stage := _steps.stage
	return _rect_area(Rect2(stage.position.x + _key_wide() * index, stage.position.y, _key_wide(), stage.size.y))


## `rect` of the stage's floor, from its far side to its near one.
func _rect_area(rect: Rect2) -> BlowArea:
	var stage := _steps.stage
	var from := maxf(rect.position.y, stage.position.y + OFF_WALL)
	var to := minf(rect.end.y, stage.end.y - OFF_WALL)
	return BlowArea.strip(Vector3(rect.get_center().x, 0.0, from), Vector3.BACK, to - from, rect.size.x)


## The sets of keys a chord may take, a bit a key.
static func _all_chords() -> Array[int]:
	var out: Array[int] = []
	for keys in 1 << KEYS:
		var red := 0
		var run := 0
		var most := 0
		for index in KEYS:
			run = run + 1 if keys & (1 << index) else 0
			red += signi(run)
			most = maxi(most, run)
		var by_wall := keys & 3 == 3 or (keys >> (KEYS - 2)) & 3 == 3
		if red >= CHORD_RED.x and red <= CHORD_RED.y and most <= CHORD_RUN and not by_wall:
			out.append(keys)
	return out


## A new chord every time, a red key under the hero: of a few drawn the first he gets out of.
func _play_chord(_how: StringName) -> int:
	var under := _key_at(_hero())
	var last := _chord
	var able := _chords.filter(func(keys: int) -> bool: return keys & (1 << under) != 0 and keys != last)
	for _try in CHORD_TRIES:
		_chord = able[_rng.randi_range(0, able.size() - 1)]
		var areas: Array[BlowArea] = [key_area(under)]
		for index in KEYS:
			if index != under and _chord & (1 << index):
				areas.append(key_area(index))
		if _lay_all(PHRASES.CHORD, areas):
			_cue(PHRASES.CHORD, _hero())
			return PHRASES.WARN[PHRASES.CHORD]
	return 0


## Two keys side by side run through the stage from the wall farther from the hero, a key a beat. A key under the
## second of them stays red till the first has struck it as well.
func _play_scale(_how: StringName) -> int:
	var west := _hero().x > _steps.stage.get_center().x
	var series := BLOWS.Series.new()
	var last := KEYS - 2
	var blows: Array[BLOWS.Blow] = []
	for order in KEYS:
		var area := key_area(order if west else KEYS - 1 - order)
		if order > 0:
			blows.append(_in_turn(_blow(PHRASES.SCALE, area, series, order - 1)))
		if order <= last:
			blows.append(_blow(PHRASES.SCALE, area, series, order if order == 0 else order - 1 + BAR, BAR if order == 0 else 1))
			blows.back().sound = SCALE_KEYS
	if not _lay(blows):
		return 0
	_show_run(PHRASES.SCALE, blows)
	_cue(PHRASES.SCALE, _middle_of(key_area(0 if west else KEYS - 1)))
	return floori(float(BAR + last) / BAR) * BAR


## The group's pair of batons goes along with a run of its `blows`.
func _show_run(attack: StringName, blows: Array[BLOWS.Blow]) -> void:
	var pair := PHRASES.GROUPS.find(PHRASES.GROUP_OF[attack])
	for blow in blows:
		_at(blow.shows - _clock.count, attack, _look.conduct.bind(pair, _middle_of(blow.area), BAR * CLOCK.BEAT))


func _middle_of(strip: BlowArea) -> Vector3:
	return strip.centre + strip.way * strip.outer * 0.5


## The part of two an attack goes over: `mine` - where the hero stands, or the one the last left.
func _next_part(how: StringName, mine: int) -> int:
	_part = 1 - _part if how == PHRASES.OTHER else mine
	return _part


# --- the kettledrums: circles under him and all over the stage, its quarters ----------------------

## Circles a beat after a beat, each where the hero is as its red comes: `attack` the kettledrums' or his own.
func _play_roll(_how: StringName, attack: StringName) -> int:
	if not _tap(attack, 0):
		return 0
	for index in range(1, TAPS):
		_at(index, attack, _tap.bind(attack, index))
	return TAPS


func _tap(attack: StringName, index: int) -> bool:
	if not _lay([_in_turn(_blow(attack, BlowArea.circle(_hero(), _body.tune(&"conductor/roll_m"))))]):
		return false
	if PHRASES.GROUP_OF.has(attack):
		_cue(attack, _hero())
	else:
		_look.conduct(index, _hero(), PHRASES.WARN[attack] * CLOCK.BEAT)
	return true


## Circles all over the stage at once, one of them under the hero; as they strike, the next ones over the gaps they left.
func _play_scatter(_how: StringName) -> int:
	_scattered.clear()
	if not _scatter():
		return 0
	var every: int = PHRASES.WARN[PHRASES.SCATTER]
	for index in range(1, SCATTERS):
		_at(every * index, PHRASES.SCATTER, _scatter)
	return every * SCATTERS


## One time of a scatter: of a few drawn the first he gets out of.
func _scatter() -> bool:
	for _try in SCATTER_TRIES:
		var middles := _scatter_middles()
		var areas: Array[BlowArea] = []
		for middle in middles:
			areas.append(BlowArea.circle(middle, _body.tune(&"conductor/roll_m")))
		if _lay_all(PHRASES.SCATTER, areas):
			_scattered = middles
			_cue(PHRASES.SCATTER, _hero())
			return true
	return false


## The hero's place, then the others: apart from each other - he walks out between them - and off the last time's.
func _scatter_middles() -> Array[Vector3]:
	var wide := _body.tune(&"conductor/roll_m")
	var floor_rect := _steps.stage.grow(-wide * SCATTER_OFF_WALL)
	var out: Array[Vector3] = [_hero()]
	for _draw in SCATTER_DRAWS:
		var at := Vector3(_rng.randf_range(floor_rect.position.x, floor_rect.end.x), 0.0, _rng.randf_range(floor_rect.position.y, floor_rect.end.y))
		if _is_off(at, out, wide * SCATTER_APART) and _is_off(at, _scattered, wide * SCATTER_OFF_LAST) and _ways.is_floor(at):
			out.append(at)
			if out.size() == SCATTERED:
				break
	return out


func _is_off(at: Vector3, others: Array[Vector3], metres: float) -> bool:
	return others.all(func(other: Vector3) -> bool: return Flat.distance(at, other) >= metres)


## The quarter of the stage the hero is in, or the nearest to him of those not red yet; the next one's red comes a bar
## later, before this one is struck.
func _play_quarters(_how: StringName) -> int:
	var half := _steps.stage.size * 0.5
	var hero := Vector2(_hero().x, _hero().z)
	var red := _blows.under_way().filter(func(blow: BLOWS.Blow) -> bool: return blow.tag == PHRASES.QUARTERS)
	var best: BlowArea = null
	var least := INF
	for index in 4:
		var rect := Rect2(_steps.stage.position + half * Vector2(index % 2, floori(index * 0.5)), half)
		var middle := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		var far := hero.distance_to(hero.clamp(rect.position, rect.end))
		if far < least and not red.any(func(blow: BLOWS.Blow) -> bool: return blow.area.has(middle)):
			best = _rect_area(rect)
			least = far
	if not _lay_all(PHRASES.QUARTERS, [best]):
		return 0
	_cue(PHRASES.QUARTERS, _middle_of(best))
	return BAR


# --- the strings: strips across the stage ----------------------------------------------------

func _strip_deep() -> float:
	return _steps.stage.size.y / STRIPS


## Strip `index` from wall to wall, counted from the far wall.
func strip_area(index: int) -> BlowArea:
	var stage := _steps.stage
	var from := Vector3(stage.position.x + OFF_WALL, 0.0, stage.position.y + _strip_deep() * (index + 0.5))
	return BlowArea.strip(from, Vector3.RIGHT, stage.size.x - OFF_WALL * 2.0, _strip_deep())


func _play_lines(how: StringName) -> int:
	var mine := clampi(floori((_hero().z - _steps.stage.position.y) / _strip_deep()), 0, STRIPS - 1)
	var part := _next_part(how, mine % 2)
	var areas: Array[BlowArea] = []
	for index in STRIPS:
		if index % 2 == part:
			areas.append(strip_area(index))
	if not _lay_all(PHRASES.LINES, areas):
		return 0
	_cue(PHRASES.LINES, _hero())
	return PHRASES.WARN[PHRASES.LINES]


## The strips burst one after another from the podium to the footlights, a strip a beat.
func _play_slide(_how: StringName) -> int:
	var series := BLOWS.Series.new()
	var blows: Array[BLOWS.Blow] = []
	for index in STRIPS:
		blows.append(_in_turn(_blow(PHRASES.SLIDE, strip_area(index), series, index)))
	if not _lay(blows):
		return 0
	_show_run(PHRASES.SLIDE, blows)
	_cue(PHRASES.SLIDE, _middle_of(strip_area(0)))
	return floori(float(BAR + STRIPS - 1) / BAR) * BAR


# --- the brass: lanes round the podium ---------------------------------------------------------

func _lane_at(at: Vector3) -> int:
	return posmod(floori(_angle_of(at - _steps.podium) / LANE), LANES)


func lane_area(index: int) -> BlowArea:
	return _sector((index + 0.5) * LANE, LANE)


## The sector `wide` rad round `middle` from the podium to the farthest wall it reaches, red whole at once.
func _sector(middle: float, wide: float) -> BlowArea:
	var from := _steps.podium
	var stage := _steps.stage
	var far := 0.0
	for share: float in [-0.5, 0.0, 0.5]:
		far = maxf(far, _on_stage(from, _way_of(middle + wide * share), TO_THE_WALLS))
	for corner: Vector2 in [stage.position, stage.end, Vector2(stage.position.x, stage.end.y), Vector2(stage.end.x, stage.position.y)]:
		var off := Vector3(corner.x, 0.0, corner.y) - from
		if absf(angle_difference(middle, _angle_of(off))) <= wide * 0.5:
			far = maxf(far, off.length())
	var out := BlowArea.sector(from, _way_of(middle), rad_to_deg(wide), far)
	out.red_at_once = true
	return out


func _angle_of(way: Vector3) -> float:
	return atan2(way.z, way.x)


func _way_of(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


## So much of `metres` from `at` along `way` as lies on the stage.
func _on_stage(at: Vector3, way: Vector3, metres: float) -> float:
	var floor_rect := _steps.stage
	var out := metres
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var flat := 0 if axis == Vector3.AXIS_X else 1
		if not is_zero_approx(way[axis]):
			var edge := floor_rect.end[flat] if way[axis] > 0.0 else floor_rect.position[flat]
			out = minf(out, maxf((edge - at[axis]) / way[axis], 0.0))
	return out


func _play_lanes(attack: StringName, takes: Callable) -> int:
	var areas: Array[BlowArea] = []
	for index in LANES:
		if takes.call(index):
			areas.append(lane_area(index))
	if not _lay_all(attack, areas):
		return 0
	_cue(attack, _hero())
	return PHRASES.WARN[attack]


func _play_fan(how: StringName) -> int:
	var part := _next_part(how, _lane_at(_hero()) % 2)
	return _play_lanes(PHRASES.FAN, func(index: int) -> bool: return index % 2 == part)


## Every lane but one beside the hero's.
func _play_blast(_how: StringName) -> int:
	var free := free_lane()
	return _play_lanes(PHRASES.BLAST, func(index: int) -> bool: return index != free)


## The lane next to the hero's he comes into soonest, with floor to stand on as far out as he is.
func free_lane() -> int:
	var off := _hero() - _steps.podium
	var mine := _lane_at(_hero())
	var through := fposmod(_angle_of(off) / LANE, 1.0)
	var near := 1 if through >= 0.5 else -1
	for side: int in [near, -near]:
		var way := _way_of((mine + side + 0.5) * LANE)
		if _ways.is_floor(_steps.podium + way * off.length()):
			return posmod(mine + side, LANES)
	return posmod(mine + near, LANES)


# --- a group's answer to the hero who beats it ---------------------------------------------------------

## All round the stand of `group`; it lands after all that has to be dodged alone.
func _play_volley(group: StringName) -> int:
	var lands := _clock.count + PHRASES.WARN[PHRASES.VOLLEY]
	if _blows.under_way().any(func(on: BLOWS.Blow) -> bool: return PHRASES.ALONE.has(on.tag) and on.strikes >= lands):
		return 0
	var section := sections[group]
	var stand := Rect2(Vector2(section.global_position.x, section.global_position.z) - section.size * 0.5, section.size)
	var blow := _blow(PHRASES.VOLLEY, BlowArea.round_block(stand, _body.tune(&"conductor/volley_m")))
	blow.group = group
	blow.push = _body.tune(&"conductor/volley_push")
	blow.sound = VOLLEY_SOUNDS[group][1]
	if not _lay([blow]):
		return 0
	Events.sfx.emit(VOLLEY_SOUNDS[group][0], section.mouth())
	section.warn(LOOK_WORDS[PHRASES.VOLLEY], BAR * CLOCK.BEAT)
	return BAR


# --- his own, with his batons --------------------------------------------------------------------

## A strip from the podium through the hero to the wall.
func _through_hero() -> BlowArea:
	var way := _hero() - _steps.podium
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	return BlowArea.strip(_steps.podium, way, _on_stage(_steps.podium, way, TO_THE_WALLS), _body.tune(&"conductor/three_wide"))


func _across_hero(way: Vector3) -> BlowArea:
	var floor_rect := _steps.stage.grow(-OFF_WALL)
	var hero := _hero()
	var from := Vector3(floor_rect.position.x, 0.0, hero.z) if way == Vector3.RIGHT else Vector3(hero.x, 0.0, floor_rect.position.y)
	var long := floor_rect.size.x if way == Vector3.RIGHT else floor_rect.size.y
	return BlowArea.strip(from, way, long, _body.tune(&"conductor/three_wide"))


## One, two, three: from the podium, across the stage, along it - each through the hero as its count comes.
func _play_three(_how: StringName) -> int:
	if not _count(0, _through_hero):
		return 0
	looks_to = _hero() - _steps.podium
	_at(1, PHRASES.THREE, _count.bind(1, _across_hero.bind(Vector3.RIGHT)))
	_at(2, PHRASES.THREE, _count.bind(2, _across_hero.bind(Vector3.BACK)))
	return BAR + 1


func _count(index: int, where: Callable) -> bool:
	var area: BlowArea = where.call()
	if not _lay([_in_turn(_blow(PHRASES.THREE, area))]):
		return false
	if index > 0:
		Events.sfx.emit(WARN_SOUNDS[PHRASES.THREE], _steps.podium)
	_look.conduct(index, _hero(), BAR * CLOCK.BEAT)
	return true


## A sector from the podium to the walls with the hero in it, its near edge a dash away on a side drawn; as it strikes,
## the next one - over the side he went to.
func _play_sweep(_how: StringName) -> int:
	var wide := deg_to_rad(_body.tune(&"conductor/sweep_deg"))
	var first := 1.0 if _rng.randf() < 0.5 else -1.0
	for share in SWEEP_NEARER:
		for out: float in [first, -first]:
			var middle := _edge_near(out, _body.tune(&"conductor/sweep_out") * share) - out * wide * 0.5
			if not is_nan(middle) and _sweep(middle, out):
				_at(PHRASES.WARN[PHRASES.SWEEP], PHRASES.SWEEP, _sweep_back.bind(middle, out))
				return BAR
	return 0


## The angle of a sweep's edge on the `out` side of the hero: no farther from him than `metres`, floor behind it; NAN -
## there is none.
func _edge_near(out: float, metres: float) -> float:
	var off := _hero() - _steps.podium
	var most := minf(asin(minf(metres / maxf(off.length(), 0.01), 1.0)), deg_to_rad(_body.tune(&"conductor/sweep_deg")) * 0.5)
	for step in range(EDGE_STEPS, 0, -1):
		var edge := _angle_of(off) + out * most * step / EDGE_STEPS
		if _ways.ray_near(_hero(), _way_of(edge), metres):
			return edge
	return NAN


## The hero still in the first sector: over its near side, `out`.
func _sweep_back(middle: float, out: float) -> void:
	var wide := deg_to_rad(_body.tune(&"conductor/sweep_deg"))
	var off := angle_difference(middle, _angle_of(_hero() - _steps.podium))
	var way := out if absf(off) <= wide * 0.5 else signf(off)
	if _sweep(middle + way * wide, -way):
		Events.sfx.emit(WARN_SOUNDS[PHRASES.SWEEP], _steps.podium)


func _sweep(middle: float, out: float) -> bool:
	if not _lay([_in_turn(_blow(PHRASES.SWEEP, _sector(middle, deg_to_rad(_body.tune(&"conductor/sweep_deg")))))]):
		return false
	looks_to = _way_of(middle)
	_show_blow(LOOK.Pose.SWEEP, PHRASES.SWEEP, int(out))
	return true


## He raps on his music stand: whoever has stood by him too long is thrown off.
func _play_stand(_how: StringName) -> int:
	var blow := _blow(PHRASES.STAND, BlowArea.circle(_steps.podium, _body.tune(&"conductor/stand_m")))
	blow.sound = SOUNDS[PHRASES.STAND][0]
	blow.push = _body.tune(&"conductor/stand_push")
	return BAR if _lay([blow]) else 0


## His arms go up a beat after the red (the last blow is seen first), down with the blow, back a beat after.
func _show_blow(pose: LOOK.Pose, attack: StringName, side: int) -> void:
	var beats: int = PHRASES.WARN[attack]
	_at(CUE_LATE, attack, _look.pose.bind(pose, (beats - CUE_LATE) * CLOCK.BEAT, side))
	_at(beats, attack, _look.strike.bind(CLOCK.BEAT))
	_at(beats + 1, attack, _rest_after.bind(attack))


func _rest_after(attack: StringName) -> void:
	if not _blows.shown().has(attack):
		_look.rest()
