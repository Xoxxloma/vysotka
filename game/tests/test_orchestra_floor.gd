## Every attack of the orchestra can be got out of (docs/tasks/122_orchestra_fight.md): counted on the stage's grid, its
## stands and the podium in the way (all that lies over one another too: a volley, his sweep, his rap), the hero at his own pace after his reaction, the waltz at its quickest - from any
## place of the floor to where the first blow leaves him free, and on from blow to blow. On foot; a sweep, a quarter and
## the way behind a stand with one dash of a hero nobody has made quicker.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const GRID := preload("res://tests/stubs/stage_grid.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
## He sees the red and goes so long after it (s).
const REACTION := 0.3
## A way counted on the grid is so much longer than the hero's own, and it ends in the middle of a free cell.
const GRID_LONGER := 1.02
const GRID_PAST := GRID.CELL * 0.5
## The spots tried where an attack is laid by the hero's own place (m apart).
const EVERY := 2.0
## How much quicker the waltz goes at the most.
const QUICK := 1.12
## A fist reaches a stand's edge from so far (m).
const FIST := 1.3
## No way behind a stand is wider (m).
const BACK_WAY := 2.0
## Each punch of his that lands holds the world and shortens his warning by so much (s): two of them, in a short one.
const PUNCHES := 0.1

var _stage: STAGE
var _grid: GRID
## The group a volley is of; how many attacks over others were asked for, how many were not laid.
var _beaten: StringName = &""
var _asked: int = 0
var _refused: int = 0
var _farthest: Dictionary[StringName, float] = {}


func cleanup() -> void:
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _lay() -> void:
	_stage = STAGE.new(self)
	_stage.seat()
	_stage.hold()
	await physics_frames(2)
	_stage.him.music.pace = QUICK
	_beat()
	_grid = GRID.new(_stage.arena.layout.bounds(), _stage.him.steps.blocks, _stage.him.global_position, _stage.him.body_radius)


## The next beat is struck: the attacks begin on it, as in the fight.
func _beat() -> void:
	var clock := _stage.him.clock
	var was := clock.count
	for _step in CLOCK.BEATS * 20:
		if clock.count != was:
			return
		clock.tick(CLOCK.BEAT * 0.05 / _stage.him.music.pace)
	check(false, "no beat after %d" % was)


## `attacks` begun with the hero at `at`: the places of `starts` that cannot be got out of; none - all can. `dashes` -
## he may dash once as he sees them; `late` - so much of the warning is lost (s).
func _stuck(attacks: Array[StringName], at: Vector3, starts: PackedInt32Array, quick: float, dashes: bool, late: float = 0.0) -> String:
	var him := _stage.him
	_stage.hero.global_position = at
	for attack in attacks:
		_asked += 1
		if him.orchestra.begin(attack, _beaten if attack == PHRASES.VOLLEY else PHRASES.HERO) == 0:
			_refused += 1
		if attack == PHRASES.THREE or attack == PHRASES.ROLL:
			for _count in 2:
				_beat()
				him.orchestra.tick()
	var blows := him.blows.under_way()
	var speed := Tuning.f(&"player/speed", 7.0)
	var beat := CLOCK.BEAT / quick
	var beats: Array[int] = []
	var shown := blows[0].shows
	for blow in blows:
		for at_beat in blow.beats():
			if not beats.has(at_beat):
				beats.append(at_beat)
		shown = mini(shown, blow.shows)
	beats.sort()
	var free := PackedInt32Array()
	for index in range(beats.size() - 1, -1, -1):
		var areas: Array[BlowArea] = []
		for blow in blows:
			if blow.beats().has(beats[index]):
				areas.append(blow.red_at(beats[index]))
		var walk := (beats[index + 1] - beats[index]) * beat * speed + GRID_PAST if index + 1 < beats.size() else INF
		free = _grid.free_of(areas, free, walk)
	him.orchestra.drop()
	var left := (beats[0] - shown) * beat - REACTION - late
	var most := left * speed * GRID_LONGER + GRID_PAST
	var after := (left - Tuning.f(&"player/dash_duration", 0.2)) * speed * GRID_LONGER + GRID_PAST
	var found := _grid.farthest(free, starts, most, after if dashes else 0.0)
	var key := &"+".join(attacks)
	var before: float = _farthest.get(StringName(key), 0.0)
	_farthest[StringName(key)] = maxf(before, found.x)
	return "" if found.y < 0.0 else "%s laid at %s, from %s, %.2f m" % [key, at, _grid.place(roundi(found.y)), most]


func _check_all(attacks: Array[StringName], spots: Array[Vector3], starts: Callable, quick: float = QUICK, dashes: bool = false) -> void:
	for at in spots:
		var from: PackedInt32Array = starts.call(at)
		var wrong := _stuck(attacks, at, from, quick, dashes)
		if wrong != "":
			check(false, wrong)
			return


func _here(at: Vector3) -> PackedInt32Array:
	return PackedInt32Array([_grid.cell(at)])


func _anywhere(_at: Vector3) -> PackedInt32Array:
	return _grid.where(func(spot: Vector3) -> bool: return not _is_behind(spot))


## Between a stand and the wall at its back.
func _is_behind(spot: Vector3) -> bool:
	for section: OrchestraSection in _stage.sections.values():
		var out := (Flat.of(section.global_position) - section.mouth()).normalized()
		if section.reach_to(spot) < BACK_WAY and (spot - section.mouth()).dot(out) > minf(section.size.x, section.size.y):
			return true
	return false


## A chord: any place of the key it was laid from, several chords a key; between a red key and a stand - a dash.
func test_the_piano() -> bool:
	await _lay()
	var stage := _stage.arena.layout.bounds()
	var spots: Array[Vector3] = []
	for index in 36:
		spots.append(Vector3(stage.position.x + 1.0 + (index % 12) * 2.0, 0.0, 6.0))
	_check_all([PHRASES.CHORD], spots, func(at: Vector3) -> PackedInt32Array:
		return _grid.where(func(spot: Vector3) -> bool: return absf(spot.x - at.x) <= 1.0 and not _is_behind(spot)), QUICK, true)
	_check_all([PHRASES.SCALE], [Vector3(-6.0, 0.0, 6.0), Vector3(6.0, 0.0, 6.0)], func(at: Vector3) -> PackedInt32Array:
		return _grid.where(func(spot: Vector3) -> bool: return spot.x * at.x > 0.0))
	return _told()


func test_the_kettledrums() -> bool:
	await _lay()
	_check_all([PHRASES.ROLL], _grid.spots(EVERY), _here)
	for corner: Vector3 in [Vector3(-6.0, 0.0, -4.5), Vector3(6.0, 0.0, -4.5), Vector3(-6.0, 0.0, 4.5), Vector3(6.0, 0.0, 4.5)]:
		_check_all([PHRASES.QUARTERS], [corner], func(at: Vector3) -> PackedInt32Array:
			return _grid.where(func(spot: Vector3) -> bool: return spot.x * at.x > 0.0 and spot.z * at.z > 0.0), QUICK, true)
	return _told()


func test_the_strings() -> bool:
	await _lay()
	_check_all([PHRASES.LINES], [Vector3(0.0, 0.0, 4.0), Vector3(0.0, 0.0, 6.0)], _anywhere)
	_check_all([PHRASES.SLIDE], [Vector3(0.0, 0.0, 6.0)], _anywhere)
	return _told()


## The hero lands two punches in the shortest warning: it is so much shorter, then a dash is his way out at the worst.
func test_punches_in_a_short_warning() -> bool:
	await _lay()
	var shortest: int = PHRASES.WARN.values().min()
	for attack: StringName in PHRASES.WARN:
		# A volley is a group's, at whoever is by its stand: test_a_volley_is_walked_out_of.
		if PHRASES.WARN[attack] != shortest or attack == PHRASES.VOLLEY:
			continue
		var on_foot := 0
		var spots := _grid.spots(EVERY)
		for at in spots:
			on_foot += 1 if _stuck([attack], at, _here(at), QUICK, false, PUNCHES) == "" else 0
			var wrong := _stuck([attack], at, _here(at), QUICK, true, PUNCHES)
			check(wrong == "", wrong)
		print("NOTE two punches, %s: on foot from %d of %d places" % [attack, on_foot, spots.size()])
	return true


func test_the_brass() -> bool:
	await _lay()
	_check_all([PHRASES.FAN], [Vector3(4.0, 0.0, 5.0), Vector3(1.0, 0.0, 5.0)], _anywhere)
	_check_all([PHRASES.BLAST], _grid.spots(EVERY), _here)
	return _told()


## The three counts on foot, at the waltz's quickest; a sweep on foot at its own pace, from as far as the footlights too.
func test_his_own() -> bool:
	await _lay()
	_check_all([PHRASES.THREE], _grid.spots(EVERY), _here, QUICK)
	_check_all([PHRASES.SWEEP], _grid.spots(EVERY), _here, QUICK, true)
	_check_all([PHRASES.SWEEP], _grid.spots(EVERY) + ([Vector3(0.0, 0.0, 8.4)] as Array[Vector3]), _here, 1.0)
	return _told()


## The strings and the brass at once: each goes over the part its own last one left, whatever the other has played since.
func test_lines_and_fan_each_take_the_other_part() -> bool:
	await _lay()
	for at: Vector3 in [Vector3(4.0, 0.0, 5.0), Vector3(4.0, 0.0, 3.0), Vector3(-4.0, 0.0, 6.0), Vector3(1.0, 0.0, 5.0)]:
		_stage.hero.global_position = at
		var last: Dictionary[StringName, Array] = {
			PHRASES.LINES: _red_of(PHRASES.LINES, PHRASES.HERO), PHRASES.FAN: _red_of(PHRASES.FAN, PHRASES.HERO),
		}
		for step in 3:
			for attack: StringName in last:
				var red := _red_of(attack, PHRASES.OTHER)
				check(not red.is_empty(), "control: %s is laid" % attack)
				check(red != last[attack], "%s, step %d, the hero at %s: the same places again" % [attack, step, at])
				last[attack] = red
	return true


## Where `attack` strikes: each blow's middle and way.
func _red_of(attack: StringName, how: StringName) -> Array:
	_stage.him.orchestra.begin(attack, how)
	var out := _stage.him.blows.under_way().map(func(blow: BLOWS.Blow) -> Array: return [blow.area.centre, blow.area.way])
	_stage.him.orchestra.drop()
	return out


## Behind a stand, by the wall, there is no pocket: every attack gets there, and there is a way out of each, a dash
## through the stand at the worst.
func test_behind_the_stands() -> bool:
	await _lay()
	var behind := _grid.spots(0.5).filter(_is_behind)
	check(behind.size() >= 20, "places behind them: %d" % behind.size())
	for attack: StringName in PHRASES.GROUP_OF.keys() + [PHRASES.THREE, PHRASES.SWEEP, PHRASES.TAP]:
		_check_all([attack], behind, _here, QUICK, true)
	return _told()


## Each group's volley alone: whoever beats it, on whichever side of its stand, walks out of it at the waltz's quickest.
func test_a_volley_is_walked_out_of() -> bool:
	await _lay()
	for group in PHRASES.GROUPS:
		_beaten = group
		_asked = 0
		_refused = 0
		_farthest.clear()
		_check_all([PHRASES.VOLLEY], _by_the_stand(group, 0.5), _here)
		print("NOTE a volley of the %s: %d places, %.2f m at the most" % [group, _asked, _farthest.values().max()])
		check(_asked >= 40, "all round its stand: %d places" % _asked)
		check_eq(_refused, 0, "alone it is always laid")
	return true


## The places within a fist's reach of the stand of `group`, `metres` apart.
func _by_the_stand(group: StringName, metres: float) -> Array[Vector3]:
	return _grid.spots(metres).filter(func(spot: Vector3) -> bool: return _stage.sections[group].reach_to(spot) <= FIST)


## A volley over all that may be played, at any heat: whoever beats the group still has a way out of both.
func test_a_volley_over_each() -> bool:
	await _lay()
	for group in PHRASES.GROUPS:
		_beaten = group
		var near := _by_the_stand(group, 1.0)
		_asked = 0
		_refused = 0
		for attack: StringName in PHRASES.GROUP_OF.keys() + [PHRASES.THREE, PHRASES.SWEEP]:
			if not PHRASES.ALONE.has(attack):
				_check_all([attack, PHRASES.VOLLEY], near, _here, QUICK, true)
		print("NOTE a volley of the %s: %d of %d laid" % [group, _asked - _refused, _asked])
		# One that has to wait is asked again on the next beat.
		check(_refused < _asked * 0.26, "most of them are laid")
	return _told()


## His sweep over the last group's phrase, the same.
func test_his_sweep_over_each() -> bool:
	await _lay()
	for attack: StringName in PHRASES.GROUP_OF.keys():
		_check_all([PHRASES.SWEEP, attack], _grid.spots(EVERY), _here, QUICK, true)
	print("NOTE his sweep: %d of %d laid" % [_asked - _refused, _asked])
	return _told()


## The second stage's pairs, whichever begins: there is a way out of both, a dash at the worst.
func test_the_pairs() -> bool:
	await _lay()
	for both: Array in [
		[PHRASES.CHORD, PHRASES.ROLL], [PHRASES.SCALE, PHRASES.ROLL], [PHRASES.LINES, PHRASES.FAN], [PHRASES.SLIDE, PHRASES.FAN],
		[PHRASES.LINES, PHRASES.TAP], [PHRASES.FAN, PHRASES.TAP], [PHRASES.SLIDE, PHRASES.TAP],
	]:
		var pair := Array(both, TYPE_STRING_NAME, &"", null)
		_check_all(pair, _grid.spots(EVERY), _here, QUICK, true)
		_check_all([pair[1], pair[0]] as Array[StringName], _grid.spots(EVERY), _here, QUICK, true)
	print("NOTE the pairs: %d of %d laid" % [_asked - _refused, _asked])
	check(_refused < _asked * 0.5, "most of them are laid")
	return _told()


## He raps on the stand over any phrase: whoever is by him still has a way out of both.
func test_the_music_stand_over_each() -> bool:
	await _lay()
	var podium := _stage.him.global_position
	var near: Array[Vector3] = []
	for spot in _grid.spots(0.75):
		if spot.distance_to(podium) < _stage.him.tune(&"conductor/stand_m"):
			near.append(spot)
	check(near.size() >= 8, "places by him: %d" % near.size())
	for attack: StringName in PHRASES.GROUP_OF.keys() + [PHRASES.SWEEP]:
		_check_all([PHRASES.STAND, attack], near, _here, QUICK, true)
	return _told()


func _told() -> bool:
	for key: StringName in _farthest:
		print("NOTE %s: %.2f m at the most" % [key, _farthest[key]])
	check(not _farthest.is_empty(), "counted")
	return true
