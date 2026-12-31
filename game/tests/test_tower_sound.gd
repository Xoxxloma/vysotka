## The sound of the show between the tiers (docs/tasks/139_tower_between_tiers.md): the rain outside, the wind with
## the camera's way in, his steps up the stair, the static's crackle, each place's lamps as they light - at the picture's
## own moments, a repeat too; dark and silent together, nothing sounding after it; under a fight, by the player's settings.
extends TestCase

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACES := preload("res://story/tower/tower_places.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const MODEL := preload("res://story/tower/tower_model.gd")
const STEP := 1.0 / 60.0
const FULL := 6.2
const LOAD_MSEC := 20000
const RAIN := &"amb_rain_loop"
const RAIN_WALL := &"amb_rain_wall_loop"
const WIND := &"amb_roof_loop"
const STEPS := &"step_concrete"
const CRACKLE := &"phantom_death"
## A sound may come this late after its picture, seconds: a frame and the rounding.
const NEAR := 0.03

var _size_was := Vector2i.ZERO


func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = Vector2i(1600, 900)


func cleanup() -> void:
	tree.root.size = _size_was
	Settings.set_glitches(Settings.GLITCH_FULL)
	super.cleanup()


## A show at its first second, its own clock stopped: the test calls its seconds.
func _show(from: int, repeat: bool = false) -> TowerShow:
	var show := add_node(TowerShow.new()) as TowerShow
	show.play(from, from + 1, repeat)
	var until := Time.get_ticks_msec() + LOAD_MSEC
	while show.dark.color.a >= 1.0 and Time.get_ticks_msec() < until:
		await frames(1)
	check(show.view != null, "%d: the show began" % from)
	show.set_process(false)
	return show


static func _voices(show: TowerShow, id: StringName = &"") -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for node in show.find_children("*", "AudioStreamPlayer", true, false):
		if id == &"" or String(node.name).begins_with(id):
			out.append(node as AudioStreamPlayer)
	return out


static func _id(voice: AudioStreamPlayer) -> StringName:
	return StringName(String(voice.name).get_slice("-", 0))


## How loud `voice` is heard now at its loudest (LUFS), by its sound's level in the tables.
static func _heard(voice: AudioStreamPlayer) -> float:
	var id := _id(voice)
	var target: float = SfxPlayer.LEVEL_TABLE.TARGET[id]
	return target + voice.volume_db - linear_to_db(SfxPlayer.level_of(id))


## The whole of `show`: the second of the show each sound started at, by its id.
func _starts(show: TowerShow, repeat: bool) -> Dictionary[StringName, PackedFloat32Array]:
	var out: Dictionary[StringName, PackedFloat32Array] = {}
	var sounding: Array[AudioStreamPlayer] = []
	var passed := 0.0
	while show.is_running() and passed < FULL * 2.0:
		show.advance(STEP)
		passed += STEP
		for voice in _voices(show):
			if voice.playing and not sounding.has(voice):
				sounding.append(voice)
				var begun: PackedFloat32Array = out.get(_id(voice), PackedFloat32Array())
				begun.append(TowerShow.show_second(passed, repeat))
				out[_id(voice)] = begun
	return out


## The seconds something of `place` lights up at in the picture, those of one frame once.
static func _lit_at(place: PLACE) -> PackedFloat32Array:
	if place.open_air:
		return [MODEL.SKY_LIGHT.x]
	var out: PackedFloat32Array = []
	var dark := place.lights.size()
	for at in ceili(FULL / STEP):
		var left := Array(place.light_levels(at * STEP, true)).count(0.0)
		if left < dark:
			out.append(MODEL.LIGHTS_AT + at * STEP)
		dark = left
	return out


func _check_starts(from: int, repeat: bool) -> void:
	var to := PLACES.of(HOUSE.new())[from + 1]
	var show := await _show(from, repeat)
	var starts := _starts(show, repeat)
	var told := "%d, repeat %s" % [from, repeat]
	check(starts.has(WIND), "%s: the wind blows" % told)
	var steps: PackedFloat32Array = starts.get(STEPS, PackedFloat32Array())
	check(steps.size() >= 4, "%s: his steps up the four flights: %s" % [told, steps])
	for second in steps:
		check(second >= MODEL.CLIMB.x and second <= MODEL.CLIMB.y + NEAR, "%s: a step as his light climbs: %.2f" % [told, second])
	check_near(steps[-1], MODEL.CLIMB.y, "%s: the last as it is up" % told, NEAR)
	var crackle: PackedFloat32Array = starts.get(CRACKLE, PackedFloat32Array())
	check_eq(crackle.size(), 1, "%s: the static crackles once" % told)
	check_near(crackle[0], MODEL.SKY_STATIC.x if to.open_air else MODEL.EAT.x, "%s: with the static on the picture" % told, NEAR)
	var lit := _lit_at(to)
	var lamps: PackedFloat32Array = starts.get(to.lamp, PackedFloat32Array())
	check_eq(lamps.size(), lit.size(), "%s: a sound for each light coming on: %s, lit %s" % [told, lamps, lit])
	for at in mini(lamps.size(), lit.size()):
		check_near(lamps[at], lit[at], "%s: lamp %d sounds as it lights" % [told, at], NEAR)
	show.queue_free()
	await frames(2)


func test_each_sound_at_its_picture_s_moment_on_every_way_up() -> bool:
	for from in PLACES.ROWS.size() - 1:
		await _check_starts(from, false)
	return true


func test_a_repeat_sounds_by_its_own_picture() -> bool:
	for from in PLACES.ROWS.size() - 1:
		await _check_starts(from, true)
	return true


func test_every_place_s_lamps_have_a_sound_of_their_own() -> bool:
	var seen: Array[StringName] = []
	for place: PLACE in PLACES.of(HOUSE.new()).slice(1):
		check(not SfxPlayer.files_of(place.lamp).is_empty(), "%s: its lamps' sound has a recording" % place.name_key)
		check(not seen.has(place.lamp), "%s: no other place's sound" % place.name_key)
		seen.append(place.lamp)
	return true


func test_the_wind_rises_and_falls_with_the_camera() -> bool:
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from)
		var wind := _voices(show, WIND)[0]
		var at: Array[float] = []
		for further: float in [0.5, 1.4, 3.5]:
			show.advance(further)
			at.append(wind.volume_linear)
		check(at[1] > at[0] * 4.0, "%d: it rises on the way in: %s" % [from, at])
		check(at[1] > at[2] * 4.0, "%d: and falls as he stands before the house: %s" % [from, at])
		show.queue_free()
		await frames(2)
	return true


func test_the_rain_is_outside_and_comes_back_only_before_the_roof() -> bool:
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from)
		var open := _voices(show, RAIN)[0]
		var wall := _voices(show, RAIN_WALL)[0]
		show.advance(1.0)
		show.advance(0.0)
		var street := open.volume_linear
		check(open.playing and wall.playing, "%d: both of one rain run from the start" % from)
		check(street > 0.0 and is_zero_approx(wall.volume_linear), "%d: in the open on the street" % from)
		var on_street := _heard(open)
		show.advance(2.2)
		check(is_zero_approx(open.volume_linear) and wall.volume_linear > 0.0, "%d: behind the wall inside" % from)
		check(_heard(wall) < on_street - 10.0, "%d: hardly heard there: %.1f, %.1f on the street" % [from, _heard(wall), on_street])
		show.advance(2.0)
		var roof := PLACES.of(HOUSE.new())[from + 1].open_air
		check_eq(open.volume_linear > street * 0.5, roof, "%d: back in the open air alone" % from)
		check_eq(is_zero_approx(wall.volume_linear), roof, "%d: no wall there" % from)
		show.queue_free()
		await frames(2)
	return true


func test_the_theatre_s_hum_grows_with_its_light() -> bool:
	var show := await _show(3)
	var hum := _voices(show, PLACES.of(HOUSE.new())[4].lamp)[0]
	show.advance(MODEL.LIGHTS_AT + 0.2)
	var dim := hum.volume_linear
	show.advance(0.3)
	var half := hum.volume_linear
	show.advance(0.5)
	check(hum.playing and dim > 0.0 and dim < half and half < hum.volume_linear, "slowly: %.3f, %.3f, %.3f" % [dim, half, hum.volume_linear])
	return true


func test_every_sound_is_quieter_than_a_blow_in_a_fight() -> bool:
	var blow: float = SfxPlayer.LEVEL_TABLE.TARGET[&"fist_hit"] + SfxPlayer.TUNING[&"audio/fight_db"]
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from)
		var passed := 0.0
		while passed < FULL - STEP * 2.0:
			show.advance(STEP)
			passed += STEP
			for voice in _voices(show):
				if voice.playing and _heard(voice) > blow:
					check(false, "%d: %s at %.2f s: %.1f over a blow's %.1f" % [from, voice.name, passed, _heard(voice), blow])
		check(not _voices(show).is_empty(), "%d: control: it sounds" % from)
		show.queue_free()
		await frames(2)
	return true


func test_the_crackle_goes_by_the_glitches_setting() -> bool:
	for from: int in [1, 4]:
		var show := await _show(from)
		var crackle := _voices(show, CRACKLE)[0]
		show.advance(3.7)
		show.advance(0.0)
		var full := crackle.volume_linear
		check(crackle.playing and full > 0.0, "%d: control: it crackles" % from)
		Settings.set_glitches(Settings.GLITCH_WEAK)
		show.advance(0.0)
		check_near(crackle.volume_linear, full * 0.5, "%d: weak: half as loud" % from, full * 0.01)
		Settings.set_glitches(Settings.GLITCH_OFF)
		show.advance(0.0)
		check(not crackle.playing, "%d: off: none" % from)
		Settings.set_glitches(Settings.GLITCH_FULL)
		show.queue_free()
		await frames(2)
	return true


## Settings.set_volume moves the buses: a sound on none of theirs would not hear the player's sliders.
func test_every_sound_is_on_a_bus_of_the_sliders() -> bool:
	var show := await _show(1)
	for voice in _voices(show):
		check([AudioBuses.AMBIENCE, AudioBuses.WORLD].has(voice.bus), "%s on %s" % [voice.name, voice.bus])
	return true


func test_a_skip_takes_the_sound_with_the_picture() -> bool:
	for pressed_at: float in [2.0, 3.8]:
		var show := await _show(1)
		var passed := 0.0
		while passed < pressed_at:
			show.advance(STEP)
			passed += STEP
		var before := _loudest(show)
		check(before > 0.0, "control: it sounds at %.1f s" % pressed_at)
		var press := InputEventKey.new()
		press.physical_keycode = KEY_W
		press.keycode = KEY_W
		press.pressed = true
		tree.root.push_input(press)
		show.advance(STEP)
		show.advance(TowerShow.SKIP_SEC * 0.8)
		show.advance(0.0)
		check(show.is_running() and _loudest(show) < before * 0.25, "it goes out with the dark: %.3f of %.3f" % [_loudest(show), before])
		show.advance(TowerShow.SKIP_SEC)
		check(not show.is_running(), "over")
		await frames(1)
		check(_voices(show).is_empty(), "nothing of it sounds on: %s" % [_voices(show)])
	return true


func test_nothing_sounds_after_its_end() -> bool:
	for from in PLACES.ROWS.size() - 1:
		var show := await _show(from)
		_starts(show, false)
		check(not show.is_running(), "%d: over" % from)
		await frames(1)
		check(_voices(show).is_empty(), "%d: nothing sounds on" % from)
		show.queue_free()
		await frames(1)
	return true


func test_a_long_frame_s_sounds_do_not_come_all_at_once() -> bool:
	var show := await _show(1)
	show.advance(2.5)
	show.advance(1.9)
	var singles := _voices(show).filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing and not [RAIN, RAIN_WALL, WIND].has(_id(voice)))
	check(singles.size() <= 1, "two seconds at once: %s" % [singles])
	return true


static func _loudest(show: TowerShow) -> float:
	var most := 0.0
	for voice in _voices(show):
		if voice.playing:
			most = maxf(most, voice.volume_linear)
	return most
