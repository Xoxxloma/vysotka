## The orchestra's attacks and the stage's, each laid as its blows (conductor_blows.gd): the strings' wave and strips,
## the brass's fan and wedge, the drums' circle and passage, the Prima's run, the chandelier. A group plays from its
## stand while it is whole; in the last stage the Conductor plays them all from where he stands.
## No class_name: preload("res://enemies/conductor_orchestra.gd").
extends RefCounted

const BLOWS := preload("res://enemies/conductor_blows.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const LINKS := preload("res://enemies/conductor_links.gd")
const LOOK := preload("res://art/conductor_look.gd")
const CHANDELIER := preload("res://enemies/conductor_chandelier.gd")
const TUNING: Dictionary[StringName, float] = {
	## The strings: the wave's band over half the stage, the other half's so long after it; the strips' bursts.
	&"conductor/legato_warn": 1.0,
	&"conductor/legato_next": 1.2,
	&"conductor/legato_speed": 12.0,
	&"conductor/legato_band": 1.2,
	&"conductor/legato_damage": 18.0,
	&"conductor/glissando_warn": 0.9,
	&"conductor/glissando_gap": 0.2,
	&"conductor/glissando_damage": 18.0,
	## The brass: a lane of the fan, the rest of its lanes so long after the first; the wedge's push (m/s: about 5 m).
	&"conductor/tush_warn": 0.9,
	&"conductor/tush_next": 0.6,
	&"conductor/tush_lane_deg": 20.0,
	&"conductor/tush_damage": 20.0,
	&"conductor/fanfare_warn": 0.8,
	&"conductor/fanfare_deg": 30.0,
	&"conductor/fanfare_damage": 10.0,
	&"conductor/fanfare_push": 24.0,
	## The drums: the circle, then the ring; the two halves, then the passage between them.
	&"conductor/timpani_warn": 0.8,
	&"conductor/timpani_gap": 0.6,
	&"conductor/timpani_in_m": 2.0,
	&"conductor/timpani_out_m": 5.0,
	&"conductor/timpani_damage": 20.0,
	&"conductor/cymbals_warn": 0.9,
	&"conductor/cymbals_gap": 0.5,
	&"conductor/cymbals_m": 5.0,
	&"conductor/cymbals_passage": 1.6,
	&"conductor/cymbals_damage": 22.0,
	## The links' own times, from the red before: the wedge into the wave, the wave into the wedge, his lunge.
	&"conductor/fanfare_in_wave": 0.8,
	&"conductor/legato_in_fanfare": 0.8,
	&"conductor/lunge_in_wave": 0.7,
	## The chandelier: its blow, half the side of what lies in the way.
	&"conductor/chandelier_warn": 1.2,
	&"conductor/chandelier_m": 3.0,
	&"conductor/chandelier_damage": 30.0,
	&"conductor/chandelier_body": 1.3,
}
## Its blows (Enemy.tune scales them for the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"conductor/legato_damage", &"conductor/glissando_damage", &"conductor/tush_damage",
	&"conductor/fanfare_damage", &"conductor/timpani_damage", &"conductor/cymbals_damage",
	&"conductor/chandelier_damage",
]
## No wall of the stage is farther than this (m).
const TO_THE_WALLS := 30.0
const STRIPS := 8
const LANES := 5
## A strip along the stage begins this far off its wall: from inside the wall nothing is in sight (m).
const OFF_WALL := 0.2
## The Prima begins this far off the stage's edge (m).
const WING := 1.0
## Each attack's sounds: at its warning, at its blow.
const SOUNDS: Dictionary[StringName, Array] = {
	LINKS.LEGATO: [&"conductor_wave_windup", &"conductor_wave"],
	LINKS.GLISSANDO: [&"conductor_wave_windup", &"violin_stroke"],
	LINKS.TUSH: [&"conductor_brass_windup", &"trumpet_blast"],
	LINKS.FANFARE: [&"conductor_brass_windup", &"conductor_brass"],
	LINKS.TIMPANI: [&"conductor_timpani_roll", &"conductor_timpani_in"],
	LINKS.CYMBALS: [&"conductor_timpani_roll", &"conductor_crash"],
	LINKS.CHANDELIER: [&"chandelier_warn", &"chandelier_fall"],
}

## The chandelier begins to fall: where to, in how long.
signal chandelier_swung(at: Vector3, seconds: float)

## The groups on the stage (conductor_links.gd's names); none - he plays alone.
var sections: Dictionary[StringName, OrchestraSection] = {}
## The last stage: every part is his.
var solo: bool = false
var chandelier: CHANDELIER
## The room's: func(at: Vector3) -> Prima, the ballerina standing up at `at`; none - her step passes.
var call_prima: Callable

var _body: Enemy
var _steps: STEPS
var _blows: BLOWS
var _look: LOOK
var _plays: Dictionary[StringName, Callable] = {}
## The seconds till the last blow of what is played.
var _left: float = 0.0
## The half the last wave went over: -1 by the podium, +1 by the footlights; 0 none yet.
var _half: int = 0
## Since the glissando's first red; the wave's and the glissando's time over.
var _slid: float = INF
var _dancer: WeakRef = weakref(null)


func _init(body: Enemy, steps: STEPS, blows: BLOWS, look: LOOK) -> void:
	_body = body
	_steps = steps
	_blows = blows
	_look = look
	chandelier = CHANDELIER.new(body, steps)
	_plays = {
		LINKS.LEGATO: _legato, LINKS.GLISSANDO: _glissando, LINKS.TUSH: _tush, LINKS.FANFARE: _fanfare,
		LINKS.TIMPANI: _timpani, LINKS.CYMBALS: _cymbals, LINKS.PRIMA: _prima, LINKS.CHANDELIER: _chandelier,
	}
	_blows.landed.connect(_on_landed)


## The groups that still play.
func live() -> Array[StringName]:
	var out: Array[StringName] = []
	for group in LINKS.GROUPS:
		if sections.has(group) and not sections[group].is_broken():
			out.append(group)
	return out


## `attack` begins, `how` as the link has it.
func begin(attack: StringName, how: StringName) -> void:
	if SOUNDS.has(attack):
		Events.sfx.emit(SOUNDS[attack][0], _from(attack))
	_plays[attack].call(how)


func is_busy() -> bool:
	return _left > 0.0 or _dances()


## True once the glissando's strip under the hero has burst (nothing slides - at once).
func passed() -> bool:
	if _slid == INF:
		return true
	var deep := _steps.stage.size.y / STRIPS
	var strip := clampi(floori((_hero().z - _steps.stage.position.y) / deep), 0, STRIPS - 1)
	return _slid >= _body.tune(&"conductor/glissando_warn") + _body.tune(&"conductor/glissando_gap") * strip


## The spot of the half the wave leaves free nearest the hero; no wave - the hero's own.
func free_spot() -> Vector3:
	var hero := _hero()
	if _half == 0 or not _blows.shown().has(LINKS.LEGATO):
		return hero
	var middle := _steps.stage.get_center().y
	var off := maxf(absf(hero.z - middle), _body.body_radius)
	return Vector3(hero.x, 0.0, middle - _half * off)


func tick(delta: float) -> void:
	_left -= delta
	_slid += delta


## What is warned of goes, and the Prima runs off.
func drop() -> void:
	_left = 0.0
	_slid = INF
	var dancer := _dancer.get_ref() as Prima
	if dancer != null:
		dancer.leave()


func _dances() -> bool:
	var dancer := _dancer.get_ref() as Prima
	return dancer != null and dancer.is_dancing()


func _hero() -> Vector3:
	return Flat.of(_body.target.global_position)


## Where an attack comes from: its group's stand, else the Conductor.
func _from(attack: StringName) -> Vector3:
	var group: StringName = LINKS.GROUP_OF.get(attack, &"")
	return sections[group].mouth() if not solo and sections.has(group) else Flat.of(_body.global_position)


func _way_to_hero(from: Vector3) -> Vector3:
	var way := _hero() - from
	return way.normalized() if way.length() > 0.1 else Vector3.BACK


## A blow of `attack`; `cue` - its first: the group shows its warning and its strike by it.
func _add(attack: StringName, area: BlowArea, knobs: String, series: BLOWS.Series, wait: float = 0.0, warn: float = 0.0) -> BLOWS.Blow:
	var blow := BLOWS.Blow.new(attack, area, warn if warn > 0.0 else _body.tune(StringName(knobs + "_warn")), _body.tune(StringName(knobs + "_damage")))
	blow.group = LINKS.GROUP_OF.get(attack, &"")
	blow.sound = SOUNDS[attack][1]
	blow.series = series
	blow.wait = wait
	_blows.add(blow)
	_left = maxf(_left, wait + blow.warn + blow.roll_sec())
	return blow


## The group plays `attack`, its blow in `seconds` at `place`: its musicians and the pair of his arms that leads them.
func _cue(attack: StringName, seconds: float, place: Vector3) -> void:
	var group: StringName = LINKS.GROUP_OF.get(attack, &"")
	if group == &"":
		return
	_look.conduct(LINKS.GROUPS.find(group), place, seconds)
	if not solo and sections.has(group):
		sections[group].warn(LINKS.look_word(attack), seconds)


func _on_landed(blow: BLOWS.Blow) -> void:
	if not solo and sections.has(blow.group):
		sections[blow.group].strike(LINKS.look_word(blow.tag))
	if blow.tag == LINKS.CHANDELIER:
		chandelier.lay(blow.area.centre, _body.tune(&"conductor/chandelier_body"))


# --- the strings --------------------------------------------------------------------------

## A strip from wall to wall, `deep` m, its middle at `z`.
func _across(z: float, deep: float) -> BlowArea:
	var stage := _steps.stage
	return BlowArea.strip(Vector3(stage.position.x + OFF_WALL, 0.0, z), Vector3.RIGHT, stage.size.x - OFF_WALL * 2.0, deep)


## A band from the west wall to the east one over half the stage: the hero's, or the one the last wave left.
func _legato(how: StringName) -> void:
	var stage := _steps.stage
	var middle := stage.get_center().y
	_half = -_half if how == LINKS.OTHER and _half != 0 else (-1 if _hero().z < middle else 1)
	var deep := stage.size.y * 0.5
	var area := _across(middle + _half * deep * 0.5, deep)
	var blow := _add(LINKS.LEGATO, area, "conductor/legato", BLOWS.Series.new())
	blow.roll = _body.tune(&"conductor/legato_speed")
	blow.band = _body.tune(&"conductor/legato_band")
	_left = maxf(_left, blow.warn + blow.roll_sec())
	_cue(LINKS.LEGATO, blow.warn, area.centre)


## Strips across the stage burst one after another from the podium's wall to the footlights.
func _glissando(_how: StringName) -> void:
	var stage := _steps.stage
	var deep := stage.size.y / STRIPS
	var series := BLOWS.Series.new()
	for index in STRIPS:
		var area := _across(stage.position.y + deep * (index + 0.5), deep)
		_add(LINKS.GLISSANDO, area, "conductor/glissando", series, _body.tune(&"conductor/glissando_gap") * index)
	_slid = 0.0
	_cue(LINKS.GLISSANDO, _body.tune(&"conductor/glissando_warn"), _hero())


# --- the brass ----------------------------------------------------------------------------

## A sector from `from` to the farthest wall it reaches and no farther: its red comes to the wall as it strikes.
func _to_the_walls(from: Vector3, way: Vector3, degrees: float) -> BlowArea:
	var half := deg_to_rad(degrees) * 0.5
	var far := 0.0
	for turn: float in [-half, 0.0, half]:
		far = maxf(far, _on_stage(from, way.rotated(Vector3.UP, turn), TO_THE_WALLS))
	var stage := _steps.stage
	for corner: Vector2 in [stage.position, stage.end, Vector2(stage.position.x, stage.end.y), Vector2(stage.end.x, stage.position.y)]:
		var off := Vector3(corner.x, 0.0, corner.y) - from
		if way.angle_to(off) <= half:
			far = maxf(far, off.length())
	return BlowArea.sector(from, way, degrees, far)


## A fan of lanes, the middle one at the hero: every other one, then the rest.
func _tush(how: StringName) -> void:
	var from := _from(LINKS.TUSH)
	var way := _way_to_hero(from)
	var lane := _body.tune(&"conductor/tush_lane_deg")
	var beats: Array[BLOWS.Series] = [BLOWS.Series.new(), BLOWS.Series.new()]
	for index in LANES:
		# The first, the third and the fifth are the odd ones.
		var second := (index % 2 == 0) != (how != LINKS.EVEN)
		var turn := deg_to_rad(lane * (index - (LANES - 1) * 0.5))
		var area := _to_the_walls(from, way.rotated(Vector3.UP, turn), lane)
		_add(LINKS.TUSH, area, "conductor/tush", beats[int(second)], _body.tune(&"conductor/tush_next") if second else 0.0)
	_cue(LINKS.TUSH, _body.tune(&"conductor/tush_warn"), _hero())


## A wedge to the walls that blows him off: at the hero, or at the half the wave leaves free.
func _fanfare(how: StringName) -> void:
	var from := _from(LINKS.FANFARE)
	var at := free_spot() if how == LINKS.FREE else _hero()
	var way := at - from
	var area := _to_the_walls(from, way.normalized() if way.length() > 0.1 else Vector3.BACK, _body.tune(&"conductor/fanfare_deg"))
	_add(LINKS.FANFARE, area, "conductor/fanfare", BLOWS.Series.new()).push = _body.tune(&"conductor/fanfare_push")
	_cue(LINKS.FANFARE, _body.tune(&"conductor/fanfare_warn"), at)


# --- the drums ----------------------------------------------------------------------------

## Under the hero, then the ring round it: where it has struck is safe.
func _timpani(_how: StringName) -> void:
	var at := _hero()
	var near := _body.tune(&"conductor/timpani_in_m")
	var warn := _body.tune(&"conductor/timpani_warn")
	_add(LINKS.TIMPANI, BlowArea.circle(at, near), "conductor/timpani", null)
	var ring := BlowArea.ring(at, near, _body.tune(&"conductor/timpani_out_m"))
	_add(LINKS.TIMPANI, ring, "conductor/timpani", null, warn, _body.tune(&"conductor/timpani_gap")).sound = &"conductor_timpani_out"
	_cue(LINKS.TIMPANI, warn, at)


## So much of `metres` from `at` along `way` as lies on the stage: a strip begun past its wall sees nobody.
func _on_stage(at: Vector3, way: Vector3, metres: float) -> float:
	var floor_rect := _steps.stage.grow(-OFF_WALL)
	var out := metres
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var flat := 0 if axis == Vector3.AXIS_X else 1
		if not is_zero_approx(way[axis]):
			var edge := floor_rect.end[flat] if way[axis] > 0.0 else floor_rect.position[flat]
			out = minf(out, maxf((edge - at[axis]) / way[axis], 0.0))
	return out


## Both sides of a passage the hero stands in, then the passage. It looks at the drums, or along the brass's lane.
func _cymbals(how: StringName) -> void:
	var at := _hero()
	var along := _way_to_hero(_from(LINKS.TUSH if how == LINKS.LANE else LINKS.CYMBALS))
	var side := along.rotated(Vector3.UP, PI * 0.5)
	var radius := _body.tune(&"conductor/cymbals_m")
	var passage := _body.tune(&"conductor/cymbals_passage")
	var warn := _body.tune(&"conductor/cymbals_warn")
	var halves := BLOWS.Series.new()
	for way: Vector3 in [side, -side]:
		_add(LINKS.CYMBALS, BlowArea.cap(at, way, passage * 0.5, radius), "conductor/cymbals", halves)
	var back := _on_stage(at, -along, radius)
	var strip := BlowArea.strip(at - along * back, along, back + radius, passage)
	_add(LINKS.CYMBALS, strip, "conductor/cymbals", null, warn, _body.tune(&"conductor/cymbals_gap"))
	_cue(LINKS.CYMBALS, warn, at)


# --- the stage ----------------------------------------------------------------------------

## The Prima from the wing farther from the hero, through him to the other one: along the stage, or across it.
func _prima(how: StringName) -> void:
	if not call_prima.is_valid():
		return
	var stage := _steps.stage.grow(-WING)
	var middle := stage.get_center()
	var hero := _hero()
	var way := Vector3.RIGHT if hero.x > middle.x else Vector3.LEFT
	var from := Vector3(stage.position.x if way.x > 0.0 else stage.end.x, 0.0, hero.z)
	if how == LINKS.ACROSS:
		way = Vector3.BACK if hero.z > middle.y else Vector3.FORWARD
		from = Vector3(hero.x, 0.0, stage.position.y if way.z > 0.0 else stage.end.y)
	# A stand in her wing moves her aside: her run is at the hero all the same.
	var spot := _steps.inside(from)
	if not Flat.of(spot - from).is_zero_approx():
		way = _way_to_hero(spot)
	var dancer := call_prima.call(spot) as Prima
	if dancer != null:
		dancer.order(way, _steps.stage.size.length())
	_dancer = weakref(dancer)


func _chandelier(_how: StringName) -> void:
	var at := _steps.inside(_hero())
	chandelier.clear()
	var blow := _add(LINKS.CHANDELIER, BlowArea.circle(at, _body.tune(&"conductor/chandelier_m")), "conductor/chandelier", null)
	chandelier_swung.emit(at, blow.warn)
