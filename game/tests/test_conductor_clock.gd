## The beats of the orchestra's fight (docs/tasks/122_orchestra_fight.md): on the waltz's, a bar's first beat on its
## bar's first; by the fight's own time a warning of so many beats is never shorter than they are - slowed, paused; the
## hit-stop of the hero's punches costs the fight no beat; at any tempo of the waltz, changed on the way too, every beat
## is on the waltz's; the same lengths with no track.
extends TestCase

const CLOCK := preload("res://enemies/conductor_clock.gd")
const FIGURES := preload("res://art/conductor_figures.gd")
const FRAME := 1.0 / 60.0
const BAR := CLOCK.BEAT * CLOCK.BEATS
## The waltz's paces the fight goes at: each group broken makes it quicker by a step.
const PACES: Array[float] = [1.0, 1.04, 1.08, 1.12]

## The beats struck: the waltz's second and the fight's own time of each; how far each got before it was struck.
var _heard: Array[float] = []
var _own: Array[float] = []
var _reached: Array[float] = []


## `long` seconds of the fight's music from its second `from`, the fight's time at `speed` (func(second) -> share of
## the world's), the waltz at `pace` (func(second) -> times quicker); `told` - the music owns up to the held frames.
func _run(from: float, long: float, speed: Callable, sounds: bool = true, pace: Callable = _even, told: bool = false) -> CLOCK:
	var clock := CLOCK.new()
	clock.lead = MusicLead.new()
	_heard.clear()
	_own.clear()
	_reached.clear()
	var own := 0.0
	var place := from
	for tick in ceili(long / FRAME):
		var gone := tick * FRAME
		var quick: float = pace.call(gone)
		clock.lead.pace = quick
		if sounds:
			clock.lead.place = place
			clock.lead.pace_heard = quick
		var share: float = speed.call(gone)
		var step := FRAME * share
		if told:
			clock.lead.held += (FRAME - step) * quick
		own += step
		var was := clock.position()
		# The world stands still: no tick of the fight.
		if step > 0.0 and clock.tick(step):
			_heard.append(place)
			_own.append(own)
			_reached.append(was - floorf(was))
		place += FRAME * quick
	return clock


func _even(_at: float) -> float:
	return 1.0


func _off_downbeat(place: float) -> float:
	var off := fposmod(place - FIGURES.FIRST_BAR, BAR)
	return minf(off, BAR - off)


## Every beat struck, each bar's first on a bar's first of the waltz.
func _on_the_waltz(clock: CLOCK, title: String, seconds_heard: float) -> void:
	check(_heard.size() >= floori(seconds_heard / CLOCK.BEAT) - 2, "%s: a beat after a beat, none missed: %d" % [title, _heard.size()])
	for index in range(0, _heard.size(), CLOCK.BEATS):
		check(_off_downbeat(_heard[index]) <= FRAME * 2.0, "%s: beat %d on the first of a bar: %.3f s off" % [title, index, _off_downbeat(_heard[index])])
	check_eq(clock.count, _heard.size() - 1, "%s: counted from 0" % title)


func test_a_bar_begins_on_the_waltz_s_first_beat() -> bool:
	for pace in PACES:
		var clock := _run(17.4, 20.0, _even, true, func(_at: float) -> float: return pace)
		_on_the_waltz(clock, "x%.2f" % pace, 20.0 * pace)
	return true


## A red on the floor goes by position(): it is full as its beat is struck, a warning is the waltz's bar at its tempo.
func test_a_warning_ends_with_its_blow_at_any_tempo() -> bool:
	for pace in PACES:
		_run(17.4, 20.0, _even, true, func(_at: float) -> float: return pace)
		for index in range(CLOCK.BEATS + 1, _own.size()):
			check_near(_own[index] - _own[index - CLOCK.BEATS], BAR / pace, "x%.2f: a bar of warning" % pace, FRAME * 1.5)
			check(_reached[index] >= 1.0 - FRAME * 2.5 * pace / CLOCK.BEAT, "x%.2f: all but a frame gone before its blow: %.2f" % [pace, _reached[index]])
	return true


## The tempo goes up in the middle of a bar, trips as a group breaks, comes back down: no beat is lost or off.
func test_the_tempo_changes_on_the_way() -> bool:
	var trip := func(at: float) -> float:
		if at < 3.3:
			return 1.0
		if at < 3.7:
			return 0.6
		if at < 8.8:
			return 1.04
		return 1.12 if at < 14.0 else maxf(1.12 - (at - 14.0) * 0.15, 1.04)
	var clock := _run(17.4, 20.0, _even, true, trip)
	_on_the_waltz(clock, "on the way", 20.0)
	for index in range(2, _heard.size()):
		check(_heard[index] - _heard[index - 1] < CLOCK.BEAT * 1.2, "beat %d comes in its turn" % index)
	return true


func test_a_warning_is_never_short() -> bool:
	var worlds: Dictionary[String, Callable] = {
		"slowed": func(at: float) -> float: return 0.2 if fposmod(at, 3.0) < 1.1 else 1.0,
		"slow for good": func(_at: float) -> float: return 0.8,
		"paused": func(at: float) -> float: return 0.0 if at > 2.0 and at < 3.7 else 1.0,
	}
	for id: String in worlds:
		_run(9.0, 30.0, worlds[id])
		check(_heard.size() > CLOCK.BEATS * 4, "%s: it goes on: %d beats" % [id, _heard.size()])
		var least := INF
		for index in range(CLOCK.BEATS, _own.size()):
			least = minf(least, _own[index] - _own[index - CLOCK.BEATS])
		check(least >= BAR - CLOCK.SLACK - 0.001, "%s: a bar's warning is whole: %.3f s" % [id, least])
		for index in range(0, _heard.size(), CLOCK.BEATS):
			check(_off_downbeat(_heard[index]) <= FRAME * 1.5, "%s: still on the waltz: %.3f s off" % [id, _off_downbeat(_heard[index])])
	return true


## The hero punches on and on, each blow holds the world for a moment: the orchestra keeps its time all the same.
func test_punches_cost_no_beat() -> bool:
	var punched := func(at: float) -> float: return 0.05 if fposmod(at, 0.3) < 0.05 else 1.0
	var clock := _run(9.0, 20.0, punched, true, _even, true)
	_on_the_waltz(clock, "punched", 20.0)
	return true


func test_with_no_track_the_same_lengths() -> bool:
	for pace in PACES:
		_run(0.0, 20.0, _even, false, func(_at: float) -> float: return pace)
		check_near(_own[30] - _own[0], CLOCK.BEAT * 30.0 / pace, "x%.2f: thirty beats" % pace, FRAME * 1.5)
	return true
