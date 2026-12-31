## Whether the hero of the Conductor's fight gets out of all that is under way when one more attack comes over it
## (docs/tasks/122_orchestra_fight.md): from blow to blow on his feet, with a dash only from when he has one ready. An
## attack he would not get out of is not laid. The floor is tried by a lattice, his ways along it; a dash is the ground
## it covers, through a stand and the Conductor - that nothing hurts him in it is his own gain, not counted on.
## No class_name: preload("res://enemies/conductor_dodge.gd").
extends RefCounted

const STEPS := preload("res://enemies/conductor_steps.gd")
const WAYS := preload("res://enemies/conductor_ways.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
## He goes so long after he sees a red (s).
const REACTION := 0.3
## Nobody walks to the inch, nor is he where the lattice has him: each way of his has so much to spare (m).
const SPARE := 0.3
const LATTICE := 0.6
const DIAGONAL := LATTICE * 1.4143
const PODIUM_ROOM := 1.05
## The ways his dash is tried from a place.
const DASH_WAYS := 16
## Such a share of where a dash may take him is most of it.
const MOST_LANDINGS := 0.75
## The blows looked at: so many beats past the first the new attack strikes at.
const PAST := 2
## No beat of the fight's.
const NONE := 1 << 30


## Where he may be at a beat: the least seconds each place of the lattice takes him since the last one (INF - it is
## out of his reach), when his dash is ready there (the clock's beat).
class Reach:
	var sec: PackedFloat32Array
	var ready: PackedFloat32Array
	## The places he may be at; one is as many times in it as he came to it sooner.
	var reached := PackedInt32Array()
	## The beat those seconds go from.
	var beat: float = 0.0

	func _init(places: int) -> void:
		sec.resize(places)
		sec.fill(INF)
		ready.resize(places)

	func put(place: int, at_sec: float, ready_at: float) -> void:
		if at_sec < sec[place]:
			sec[place] = at_sec
			ready[place] = ready_at
			reached.append(place)


var _steps: STEPS
var _ways: WAYS
var _blows: BLOWS
var _clock: CLOCK
var _places: PackedVector3Array
## Each place's neighbours: along the lattice, then across it; where a dash takes him from it, as it is first asked.
var _near: Array[PackedInt32Array] = []
var _across: Array[PackedInt32Array] = []
var _landings: Dictionary[int, PackedInt32Array] = {}
var _index_of: Dictionary[Vector2i, int] = {}


func _init(steps: STEPS, ways: WAYS, blows: BLOWS, clock: CLOCK) -> void:
	_steps = steps
	_ways = ways
	_blows = blows
	_clock = clock


## Whether `coming` may be laid on this beat: `hero` gets out of it and of all that is under way. Nothing comes over what
## he has to dash out of, nor over what he is in now if he would need his dash for the new: till he sees the new red he
## goes by the old ones, and may dash for them.
func open(hero: Hero, coming: Array[BLOWS.Blow]) -> bool:
	if _places.is_empty():
		_lay_lattice()
	var old := _blows.under_way()
	var at := Flat.of(hero.global_position)
	if not _is_open(at, _rest_of(hero), old, coming) or not _is_open_past_a_dash(at, _rest_of(hero), old, coming):
		return false
	# In a dash he is on his way to its end, how near it - the fight cannot tell.
	return not hero.is_dashing() or _is_open(at + Flat.of(hero.velocity) * _dash_sec(), _rest_of(hero), old, coming)


func _is_open(at: Vector3, rest: float, under_way: Array[BLOWS.Blow], coming: Array[BLOWS.Blow]) -> bool:
	var old: Array[BLOWS.Blow] = under_way.filter(func(blow: BLOWS.Blow) -> bool: return not blow.is_past(at))
	var start := _seen_out_of(at, rest, old)
	if start.reached.is_empty() or not old.is_empty() and not _gets_out(start, _beats(old, old), old, false):
		return false
	var beats := _beats(old, coming)
	if _gets_out(start, beats, old + coming, false):
		return true
	return not old.any(_is_over.bind(at)) and _gets_out(start, beats, old + coming, true)


## He is in a red about to strike, his dash ready: he may dash for it before he sees the new one. From most of where that
## takes him he walks out of the new one's first blows.
func _is_open_past_a_dash(at: Vector3, rest: float, old: Array[BLOWS.Blow], coming: Array[BLOWS.Blow]) -> bool:
	var over: Array[BlowArea] = []
	for blow in old:
		if blow.tag != coming[0].tag and _next(blow) <= _clock.count + 1 and _is_over(blow, at):
			over.append(blow.red_at(_next(blow)))
	if over.is_empty() or rest > 0.0:
		return true
	var first: int = coming.map(func(blow: BLOWS.Blow) -> int: return blow.strikes).min()
	var areas: Array[BlowArea] = []
	for blow in coming:
		if blow.strikes == first:
			areas.append(blow.red_at(first))
	var landed := _clock.count + 1 + _dash_sec() / _beat_sec()
	var metres := (first - landed) * _beat_sec() * _speed() - SPARE
	var lands := Array(_landings_of(_nearest(at))).filter(func(place: int) -> bool: return not _is_red(_places[place], over))
	return lands.filter(_is_near_free.bind(metres, areas)).size() >= lands.size() * MOST_LANDINGS


## A place out of `areas` no farther than `metres` from `place`.
func _is_near_free(place: int, metres: float, areas: Array[BlowArea]) -> bool:
	if not _is_red(_places[place], areas):
		return true
	var cell := _cell(_places[place])
	var wide := floori(maxf(metres, 0.0) / LATTICE)
	for across in range(-wide, wide + 1):
		for deep in range(-wide, wide + 1):
			var next: int = _index_of.get(cell + Vector2i(across, deep), -1)
			if next >= 0 and Vector2(across, deep).length() * LATTICE <= metres and not _is_red(_places[next], areas):
				return true
	return false


## `blow` is red and `at` is in what of it strikes next.
func _is_over(blow: BLOWS.Blow, at: Vector3) -> bool:
	var next := _next(blow)
	return _clock.count >= blow.shows and next != NONE and not blow.is_past(at) and blow.red_at(next).has(at)


## The beat `blow` strikes at next: a band on its way - beat after beat; NONE - it is over.
func _next(blow: BLOWS.Blow) -> int:
	if not blow.is_rolling():
		return blow.strikes
	for beat in blow.beats():
		if beat > _clock.count:
			return beat
	return NONE


## Where he is as he sees the new red, his dash ready after `rest` seconds: on his place, or on the nearest one out of
## the first red he was in already, gone to since he saw that; nowhere - he has to dash out of it.
func _seen_out_of(hero: Vector3, rest: float, old: Array[BLOWS.Blow]) -> Reach:
	var beat_sec := _beat_sec()
	var now := _clock.position()
	var here := Reach.new(_places.size())
	here.put(_nearest(hero), 0.0, now + rest / beat_sec)
	here.beat = now + REACTION / beat_sec
	var over := old.filter(_is_over.bind(hero))
	if over.is_empty():
		return here
	var first: int = over.map(_next).min()
	var areas: Array[BlowArea] = []
	var goes := now
	for blow: BLOWS.Blow in over:
		if _next(blow) == first:
			areas.append(blow.red_at(first))
			goes = maxf(goes, blow.shows + REACTION / beat_sec)
	var free := _free_of(areas, _walk(here, (first - goes) * beat_sec - SPARE / _speed()), true)
	var out := Reach.new(_places.size())
	var best := -1
	for place in free.reached:
		if best < 0 or free.sec[place] < free.sec[best]:
			best = place
	if best >= 0:
		out.put(best, 0.0, free.ready[best])
		out.beat = maxf(goes + free.sec[best] / beat_sec, here.beat)
	return out


## Seconds till he has a dash.
func _rest_of(hero: Hero) -> float:
	if hero.get_dash_charges() > 0:
		return 0.0
	return (1.0 - hero.dash_recharge_share()) * _cooldown() + (_dash_sec() if hero.is_dashing() else 0.0)


## The waltz as quick as it goes now.
func _beat_sec() -> float:
	return CLOCK.BEAT / _clock.lead.pace


func _speed() -> float:
	return Tuning.base(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"])


func _dash_sec() -> float:
	return Tuning.base(&"player/dash_duration", Player.TUNING_DEFAULTS[&"player/dash_duration"])


func _cooldown() -> float:
	return Tuning.base(&"player/dash_cooldown", Player.TUNING_DEFAULTS[&"player/dash_cooldown"])


## From `from` out of `blows` beat after beat: on his feet, or (`dashes`) with every dash he has ready by the way.
func _gets_out(from: Reach, beats: Array[int], blows: Array[BLOWS.Blow], dashes: bool) -> bool:
	var beat_sec := _beat_sec()
	var now := from.beat
	for beat in beats:
		if beat < now:
			continue
		var areas: Array[BlowArea] = []
		for blow in blows:
			if blow.beats().has(beat):
				areas.append(blow.red_at(beat))
		var left := maxf((beat - now) * beat_sec - SPARE / _speed(), 0.0)
		var walked := _walk(from, left)
		var out := _free_of(areas, walked)
		if dashes:
			_dash_on(walked, out, areas, now, left)
		if out.reached.is_empty():
			return false
		from = out
		now = beat
	return true


## Adds to `out` the places he dashes to from one of `walked` and goes on from, all in `left` seconds from the beat
## `now`; one he is in on his feet stays as it is.
func _dash_on(walked: Reach, out: Reach, areas: Array[BlowArea], now: float, left: float) -> void:
	var beat_sec := _beat_sec()
	var dash := _dash_sec()
	var again := dash + _cooldown()
	var landed := Reach.new(_places.size())
	for place in walked.reached:
		var goes := maxf(walked.sec[place], (walked.ready[place] - now) * beat_sec)
		if goes + dash > left:
			continue
		for landing in _landings_of(place):
			landed.put(landing, goes + dash, now + (goes + again) / beat_sec)
	if landed.reached.is_empty():
		return
	var gone := _free_of(areas, _walk(landed, left))
	for place in gone.reached:
		out.put(place, 0.0, gone.ready[place])


## The beats he has to be out of the red at: the old blows' and the new attack's first.
func _beats(old: Array[BLOWS.Blow], coming: Array[BLOWS.Blow]) -> Array[int]:
	var first := coming[0].strikes
	for blow in coming:
		first = mini(first, blow.strikes)
	var out: Array[int] = []
	for blow: BLOWS.Blow in old + coming:
		for beat in blow.beats():
			if beat <= first + PAST and not out.has(beat):
				out.append(beat)
	out.sort()
	return out


## The places he walks to in `sec` from those of `from`.
func _walk(from: Reach, sec: float) -> Reach:
	var out := Reach.new(_places.size())
	var queue := PackedInt32Array()
	for place in from.reached:
		if from.sec[place] <= sec and is_inf(out.sec[place]):
			out.put(place, from.sec[place], from.ready[place])
			queue.append(place)
	var along := LATTICE / _speed()
	var across := DIAGONAL / _speed()
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		var gone := out.sec[here]
		if gone + along > sec:
			continue
		for next in _near[here]:
			if gone + along < out.sec[next]:
				out.put(next, gone + along, out.ready[here])
				queue.append(next)
		if gone + across > sec:
			continue
		for next in _across[here]:
			if gone + across < out.sec[next]:
				out.put(next, gone + across, out.ready[here])
				queue.append(next)
	return out


## Those of `from` out of `areas`, each reached by the beat; `keeps` - with the seconds the way took.
func _free_of(areas: Array[BlowArea], from: Reach, keeps: bool = false) -> Reach:
	var out := Reach.new(_places.size())
	for place in from.reached:
		if is_inf(out.sec[place]) and not _is_red(_places[place], areas):
			out.put(place, from.sec[place] if keeps else 0.0, from.ready[place])
	return out


func _is_red(place: Vector3, areas: Array[BlowArea]) -> bool:
	for area in areas:
		if area.has(place):
			return true
	return false


## The places a dash of a hero nobody has made longer takes him to from `place`: the whole of its length, on out of a
## stand or the Conductor (Hero.step_out), to a wall and no farther.
func _landings_of(place: int) -> PackedInt32Array:
	if _landings.has(place):
		return _landings[place]
	var out := PackedInt32Array()
	var whole := Tuning.base(&"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"]) * _dash_sec()
	for turn in DASH_WAYS:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / DASH_WAYS)
		var landing := _lands(_places[place], way, whole)
		if landing >= 0 and not out.has(landing):
			out.append(landing)
	_landings[place] = out
	return out


func _lands(from: Vector3, way: Vector3, metres: float) -> int:
	var inside := _steps.stage.grow(-WAYS.HERO_ROOM)
	var gone := LATTICE
	var last := -1
	while gone <= metres or (last < 0 and gone <= metres + Player.STEP_OUT_AHEAD):
		var at := from + way * gone
		if not inside.has_point(Vector2(at.x, at.z)):
			break
		last = _index_of.get(_cell(at), -1)
		gone += LATTICE * 0.5
	return last


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori((at.x - _steps.stage.position.x) / LATTICE), floori((at.z - _steps.stage.position.y) / LATTICE))


func _nearest(at: Vector3) -> int:
	var here: int = _index_of.get(_cell(at), -1)
	if here >= 0:
		return here
	var least := INF
	for place in _places.size():
		var far := _places[place].distance_squared_to(at)
		if far < least:
			here = place
			least = far
	return here


func _lay_lattice() -> void:
	var stage := _steps.stage
	for across in floori(stage.size.x / LATTICE):
		for deep in floori(stage.size.y / LATTICE):
			var at := Vector3(stage.position.x + (across + 0.5) * LATTICE, 0.0, stage.position.y + (deep + 0.5) * LATTICE)
			if _ways.is_floor(at) and Flat.distance(at, _steps.podium) > PODIUM_ROOM:
				_index_of[Vector2i(across, deep)] = _places.size()
				_places.append(at)
	for cell: Vector2i in _index_of:
		_near.append(_neighbours(cell, [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]))
		_across.append(_neighbours(cell, [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]))


func _neighbours(cell: Vector2i, steps: Array[Vector2i]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for step in steps:
		if _index_of.has(cell + step):
			out.append(_index_of[cell + step])
	return out
