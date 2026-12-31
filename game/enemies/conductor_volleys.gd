## A group's answer to the hero who beats it (docs/tasks/122_orchestra_fight.md), each group's in a shape of its own: a
## row of VOLLEYS and the function that lays its blows. The strings - bows out of the stand in a fan, every other one,
## then the rest; the brass - a bell towards him that throws him off; the drums - a wave out of the stand that dies
## away. Whoever keeps within a fist of the stand is struck, on whichever side: the first blow of each takes the stand's
## root too. When it comes is conductor_answers.gd's, whether there is a way out - conductor_dodge.gd's.
## No class_name: preload("res://enemies/conductor_volleys.gd").
extends RefCounted

const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const TUNING: Dictionary[StringName, float] = {
	&"conductor/volley_damage": 18.0,
	## The root: so far round the stand (m), a little past a fist's reach.
	&"conductor/volley_root_m": 1.4,
	## A bow: its width, how far it goes past the stand (m); the angle from one to the next.
	&"conductor/bow_wide": 1.0,
	&"conductor/bow_m": 6.0,
	&"conductor/bow_deg": 24.0,
	## The bell: its angle from the stand's middle, how far it goes past the stand (m), its push (m/s).
	&"conductor/bell_deg": 80.0,
	&"conductor/bell_m": 4.0,
	&"conductor/bell_push": 20.0,
	## The wave: how far it goes and how deep it is (m), what of it the blow itself strikes, so many beats from there to
	## its farthest - slower than the hero, he goes away from it from behind the stand too; its push (m/s).
	&"conductor/wave_m": 3.6,
	&"conductor/wave_band": 1.4,
	&"conductor/wave_from_m": 0.8,
	&"conductor/wave_beats": 2.0,
	&"conductor/wave_push": 8.0,
}
## A volley's sounds: at its red, at each of its blows a beat after a beat.
const RED_SOUNDS: Dictionary[StringName, StringName] = {
	PHRASES.STRINGS: &"conductor_wave_windup", PHRASES.BRASS: &"conductor_brass_windup", PHRASES.DRUMS: &"conductor_timpani_roll",
}
const BLOW_SOUNDS: Dictionary[StringName, Array] = {
	PHRASES.STRINGS: [&"conductor_wave", &"conductor_cadence"],
	PHRASES.BRASS: [&"conductor_brass"],
	PHRASES.DRUMS: [&"conductor_timpani_in"],
}
## What a group's look shows it by (art/orchestra_section_look.gd): one after another, all at once, every mallet and the lid.
const LOOKS: Dictionary[StringName, StringName] = {
	PHRASES.STRINGS: &"glissando", PHRASES.BRASS: &"fanfare", PHRASES.DRUMS: &"volley",
}
## The bows of a fan from the one at the hero, in turns of a bow's angle to the side of the stage's middle: the first
## stroke's, then the rest, so many beats later.
const BOWS: Array[Array] = [[0, 2, -2], [1, -1, 3]]
const BOWS_LATER := 1

var _body: Enemy
var _clock: CLOCK
## A group -> the function that lays its volley (its stand, the hero) -> its blows.
var _lays: Dictionary[StringName, Callable] = {}


func _init(body: Enemy, clock: CLOCK) -> void:
	_body = body
	_clock = clock
	_lays = {PHRASES.STRINGS: _bows, PHRASES.BRASS: _bell, PHRASES.DRUMS: _wave}


## The volley of the group on `section` at `hero`: its blows, the first of them struck a warning from now. One mistake
## of his is one blow.
func blows_of(section: OrchestraSection, hero: Vector3) -> Array[BLOWS.Blow]:
	var stand := Rect2(Vector2(section.global_position.x, section.global_position.z) - section.size * 0.5, section.size)
	var out: Array[BLOWS.Blow] = _lays[section.kind].call(stand, hero)
	var series := BLOWS.Series.new()
	var first := out[0].shows
	var heard: Array[int] = []
	for blow in out:
		blow.group = section.kind
		blow.series = series
		if not heard.has(blow.shows):
			heard.append(blow.shows)
			blow.sound = BLOW_SOUNDS[section.kind][blow.shows - first]
	return out


## One blow of a volley over `area`, its red `later` beats from now.
func _blow(area: BlowArea, later: int = 0) -> BLOWS.Blow:
	var warn: int = PHRASES.WARN[PHRASES.VOLLEY]
	var blow := BLOWS.Blow.new(PHRASES.VOLLEY, area, _body.tune(&"conductor/volley_damage"))
	return blow.on_beats(_clock.count + later, _clock.count + later + warn)


func _root(stand: Rect2) -> BLOWS.Blow:
	return _blow(BlowArea.round_block(stand, _body.tune(&"conductor/volley_root_m")))


func _way_to(stand: Rect2, hero: Vector3) -> Vector3:
	var middle := stand.get_center()
	return (Flat.of(hero) - Vector3(middle.x, 0.0, middle.y)).normalized()


## Bows across the stand in a fan round the hero: one can stand between them, not by the stand.
func _bows(stand: Rect2, hero: Vector3) -> Array[BLOWS.Blow]:
	var root := _root(stand)
	var out: Array[BLOWS.Blow] = [root]
	var way := _way_to(stand, hero)
	var side := signf(way.signed_angle_to(-root.area.centre, Vector3.UP))
	for stroke in BOWS.size():
		for bow: int in BOWS[stroke]:
			var along := way.rotated(Vector3.UP, deg_to_rad(_body.tune(&"conductor/bow_deg")) * bow * side)
			var long := root.area.block_reach(along, _body.tune(&"conductor/bow_m"))
			out.append(_blow(BlowArea.strip(root.area.centre, along, long, _body.tune(&"conductor/bow_wide")), stroke * BOWS_LATER))
	return out


## A bell out of the stand at the hero: past its edges or past its end, and he is thrown off.
func _bell(stand: Rect2, hero: Vector3) -> Array[BLOWS.Blow]:
	var bell := _blow(BlowArea.block_sector(stand, _body.tune(&"conductor/bell_m"), _way_to(stand, hero), _body.tune(&"conductor/bell_deg")))
	var out: Array[BLOWS.Blow] = [bell, _root(stand)]
	for blow in out:
		blow.push = _body.tune(&"conductor/bell_push")
	return out


## A wave out of the stand on every side: away from it, or through it in a dash.
func _wave(stand: Rect2, _hero: Vector3) -> Array[BLOWS.Blow]:
	var from := _body.tune(&"conductor/wave_from_m")
	var wave := _blow(BlowArea.round_block(stand, from))
	wave.reach = _body.tune(&"conductor/wave_m")
	wave.band = _body.tune(&"conductor/wave_band")
	wave.roll = (wave.reach - from) / _body.tune(&"conductor/wave_beats")
	wave.push = _body.tune(&"conductor/wave_push")
	return [wave]
