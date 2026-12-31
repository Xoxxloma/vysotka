## The sound of the show between the tiers (docs/tasks/139_tower_between_tiers.md), by the same second and the same data
## its picture is drawn by: the rain on the street, the wind of the camera's way, a step at each turn of the stair his
## light climbs, the static's crackle, the lamps of the place he comes to. All of it under a fight's level.
extends Node

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const EYE := preload("res://story/tower/tower_eye.gd")
const WAY := preload("res://story/tower/tower_way.gd")
const MODEL := preload("res://story/tower/tower_model.gd")

const RAIN_SOUND := &"amb_rain_loop"
const RAIN_WALL_SOUND := &"amb_rain_wall_loop"
const WIND_SOUND := &"amb_roof_loop"
const STEP_SOUND := &"step_concrete"
const STATIC_SOUND := &"phantom_death"
## How loud each kind is heard, all its voices together, in its loudest 400 ms (LUFS): a blow in a fight is at -23.
const TUNING: Dictionary[StringName, float] = {
	## The rain on the street, from behind the wall, in the open air at the top.
	&"tower/rain_lufs": -32.0,
	&"tower/rain_wall_lufs": -45.5,
	&"tower/rain_roof_lufs": -34.0,
	&"tower/wind_lufs": -25.0,
	&"tower/step_lufs": -28.0,
	&"tower/static_lufs": -27.0,
	&"tower/lamp_lufs": -28.0,
}
const LOUD_SEC := 0.4
## A sound later than this (a long frame) is left out: the missed ones never come all at once.
const LATE_SEC := 0.1
## The camera's pace is taken over this long; its fastest - of the marks this far apart.
const PACE_SEC := 1.0 / 60.0
const MARK_SEC := 0.05


## One sound of the show: `gain` - its level when it is heard whole; a single one starts at its second.
class Voice:
	extends AudioStreamPlayer
	var gain: float = 1.0
	var second: float = 0.0


var _from: PLACE
var _to: PLACE
var _eye := EYE.new()
var _fastest: float = 0.0
## One rain in the open and behind the wall; how much of the street's the top has.
var _rain: Voice
var _rain_wall: Voice
var _roof_share: float = 1.0
var _wind: Voice
var _crackle: Voice
## The hum of a light that comes slowly; null - it comes by lamps.
var _hum: Voice
var _singles: Array[Voice] = []
## The second heard last.
var _heard: float = 0.0


func _init() -> void:
	name = "Sound"


func _exit_tree() -> void:
	stop()


## The sounds of the way `from` -> `to`, silent till show_at().
func build(house: HOUSE, from: PLACE, to: PLACE) -> void:
	AudioBuses.ensure()
	_from = from
	_to = to
	_eye.up = house.up
	for mark in ceili(EYE.NEXT.y / MARK_SEC):
		_fastest = maxf(_fastest, _pace(mark * MARK_SEC))
	_rain = _swell(RAIN_SOUND, &"tower/rain_lufs", AudioBuses.AMBIENCE)
	_rain_wall = _swell(RAIN_WALL_SOUND, &"tower/rain_wall_lufs", AudioBuses.AMBIENCE)
	_roof_share = db_to_linear(_tuned(&"tower/rain_roof_lufs") - _tuned(&"tower/rain_lufs"))
	_wind = _swell(WIND_SOUND, &"tower/wind_lufs", AudioBuses.AMBIENCE)
	_crackle = _swell(STATIC_SOUND, &"tower/static_lufs", AudioBuses.WORLD)
	var steps: Array[float] = []
	for turn: float in WAY.turns(WAY.flights(house, from.storey)).slice(1):
		steps.append(_climbed_at(turn))
	_row(STEP_SOUND, &"tower/step_lufs", steps)
	_row(to.lamp, &"tower/lamp_lufs", _lamp_seconds())
	if to.lights.any(_is_slow):
		_hum = _swell(to.lamp, &"tower/lamp_lufs", AudioBuses.WORLD)


## The show at its second `t`: `strength` - the static's (0 none), `loudness` - of the whole (0 in the dark).
func show_at(t: float, strength: float, loudness: float) -> void:
	_fall(t, loudness)
	_follow(_wind, _pace(t) / _fastest * loudness)
	_follow(_crackle, MODEL.static_level(_to, t) * strength * loudness)
	if _hum != null:
		var levels := _to.light_levels(maxf(t - MODEL.LIGHTS_AT, 0.0), true)
		_follow(_hum, Array(levels).max() as float * loudness)
	for voice in _singles:
		voice.volume_linear = voice.gain * loudness
		if voice.second > _heard and voice.second <= t and t - voice.second <= LATE_SEC:
			voice.play()
	_heard = t


## Silence at once.
func stop() -> void:
	for node in get_children():
		(node as Voice).stop()


static func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The seconds the lamps come on at, each once; the open air's searchlights together.
func _lamp_seconds() -> Array[float]:
	var out: Array[float] = []
	if _to.open_air:
		out.append(MODEL.SKY_LIGHT.x)
	for light in _to.lights:
		var second := MODEL.LIGHTS_AT + light.start
		if not _is_slow(light) and not out.has(second):
			out.append(second)
	return out


static func _is_slow(light: PLACE.Light) -> bool:
	return light.how == PLACE.SLOW


## The second his light has climbed `share` of the stair.
static func _climbed_at(share: float) -> float:
	var low := MODEL.CLIMB.x
	var high := MODEL.CLIMB.y
	while high - low > 0.001:
		var middle := (low + high) * 0.5
		if MODEL.way_done(middle) < share:
			low = middle
		else:
			high = middle
	return high


## Metres a second the camera goes at `t`.
func _pace(t: float) -> float:
	_eye.look(_from, _to, t - PACE_SEC * 0.5)
	var before := Vector3(_eye.x, _eye.height, _eye.away)
	_eye.look(_from, _to, t + PACE_SEC * 0.5)
	return before.distance_to(Vector3(_eye.x, _eye.height, _eye.away)) / PACE_SEC


## The rain at `t`: the wall takes it as he goes in, the open air at the top gives it back. Both its voices start
## together, silent or not: they are one rain, apart they would blur it.
func _fall(t: float, loudness: float) -> void:
	var out := MODEL.outside(t)
	var back := MODEL.sky_light(_to, t)
	_rain.volume_linear = _rain.gain * (out + back * _roof_share) * loudness
	_rain_wall.volume_linear = _rain_wall.gain * (1.0 - out) * (1.0 - back) * loudness
	if loudness > 0.0 and not _rain.playing:
		_rain.play()
		_rain_wall.play()


func _follow(voice: Voice, share: float) -> void:
	voice.volume_linear = voice.gain * share
	if voice.playing != (share > 0.0):
		voice.playing = share > 0.0


func _swell(id: StringName, key: StringName, bus: StringName) -> Voice:
	var voice := _voice(id, key, bus)
	voice.stream = SfxPlayer.looped(voice.stream)
	return voice


## `id` at each of `seconds`: the closer they stand the quieter each, as loud together as one alone.
func _row(id: StringName, key: StringName, seconds: Array[float]) -> void:
	var most := 1
	for first in seconds:
		most = maxi(most, seconds.filter(func(second: float) -> bool: return second >= first and second < first + LOUD_SEC).size())
	for second in seconds:
		var voice := _voice(id, key, AudioBuses.WORLD)
		voice.gain /= sqrt(most)
		voice.second = second
		_singles.append(voice)


## A recording of `id` (each time the next one of them) brought to the level `key` names.
func _voice(id: StringName, key: StringName, bus: StringName) -> Voice:
	var files := SfxPlayer.files_of(id)
	var voice := Voice.new()
	voice.name = "%s-%d" % [id, get_child_count()]
	voice.bus = bus
	voice.stream = files[_singles.size() % files.size()] if not files.is_empty() else null
	voice.gain = SfxPlayer.level_of(id) * db_to_linear(_tuned(key) - SfxPlayer.LEVEL_TABLE.TARGET[id])
	add_child(voice)
	return voice
