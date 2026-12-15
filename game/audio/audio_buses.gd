## The buses of the game's sound (task 11, rules §13.2, §13.6): Master ->
## Music, SFX (Hero, Enemies, World), UI, Ambience - the interface its own
## slider beside the effects' (§8н.4, task 19) - and psychosis on SFX:
## at 40+ a reverb whose time floats, at 70+ a chorus that doubles and
## detunes, in the breakdown a low-pass filter. The buses live in the
## AudioServer and outlive a scene: ensure() lays what is missing, once.
class_name AudioBuses
extends RefCounted

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"
const HERO := &"Hero"
const ENEMIES := &"Enemies"
const WORLD := &"World"
const UI := &"UI"
const AMBIENCE := &"Ambience"
## Each bus and the bus it sends to, parents first.
const LAYOUT: Array[Array] = [
	[MUSIC, MASTER], [SFX, MASTER], [HERO, SFX], [ENEMIES, SFX], [WORLD, SFX], [UI, MASTER], [AMBIENCE, MASTER],
]
## The effects of psychosis on SFX, in this order.
const FX_REVERB := 0
const FX_CHORUS := 1
const FX_LOWPASS := 2

## The knobs of psychosis on the buses (F1): the reverb's wet level and how far
## its room floats, the chorus's wet level and its detune (ms of the voices'
## delay swing), the low-pass's cut in the breakdown.
const TUNING: Dictionary[StringName, float] = {
	&"audio/psy_reverb_wet": 0.25,
	&"audio/psy_reverb_float": 0.3,
	&"audio/psy_chorus_wet": 0.35,
	&"audio/psy_detune": 2.5,
	&"audio/psy_lowpass_hz": 650.0,
}
## The reverb's room floats round REVERB_ROOM by `audio/psy_reverb_float`, a
## full swing every REVERB_FLOAT_SEC.
const REVERB_ROOM := 0.55
const REVERB_FLOAT_SEC := 4.0
## §8яо.2: the slow's low-pass on Master (its name among the bus's effects), its cut.
const SLOWTIME_FX := "slowtime_lowpass"
const SLOWTIME_HZ := 700.0


## The buses psychosis' effects stand on: the effects' and the music's (§13.6, §13.11).
const PSYCHOSIS_BUSES: Array[StringName] = [SFX, MUSIC]


## Lays the buses and psychosis' effects that are missing.
static func ensure() -> void:
	for pair: Array in LAYOUT:
		var bus: StringName = pair[0]
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.get_bus_index(bus), pair[1])
	# Rules §13.11 (47.8): psychosis spoils the music by the same effects (its own copies).
	for bus_name: StringName in PSYCHOSIS_BUSES:
		var sfx := AudioServer.get_bus_index(bus_name)
		if AudioServer.get_bus_effect_count(sfx) >= 3:
			continue
		while AudioServer.get_bus_effect_count(sfx) > 0:
			AudioServer.remove_bus_effect(sfx, 0)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = REVERB_ROOM
		reverb.dry = 1.0
		AudioServer.add_bus_effect(sfx, reverb, FX_REVERB)
		var chorus := AudioEffectChorus.new()
		chorus.voice_count = 2
		AudioServer.add_bus_effect(sfx, chorus, FX_CHORUS)
		var lowpass := AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(sfx, lowpass, FX_LOWPASS)
		for index in 3:
			AudioServer.set_bus_effect_enabled(sfx, index, false)


## Puts psychosis `total` (0-100) and the breakdown on SFX's effects; `time`
## (seconds) floats the reverb's room.
static func apply_psychosis(total: float, breakdown: bool, time: float) -> void:
	for bus_name: StringName in PSYCHOSIS_BUSES:
		_apply_psychosis(AudioServer.get_bus_index(bus_name), total, breakdown, time)


static func _apply_psychosis(sfx: int, total: float, breakdown: bool, time: float) -> void:
	if sfx == -1 or AudioServer.get_bus_effect_count(sfx) < 3:
		return
	# Task 58: the levels by 40 and 70, with the ladder by «Двоение» and «Подмена» (§8яу.39).
	var level := PsychosisLoop.level_of(total)
	var reverb := AudioServer.get_bus_effect(sfx, FX_REVERB) as AudioEffectReverb
	var reverb_on := level >= 1
	AudioServer.set_bus_effect_enabled(sfx, FX_REVERB, reverb_on)
	if reverb_on:
		reverb.wet = clampf(tuned(&"audio/psy_reverb_wet"), 0.0, 1.0)
		var swing := clampf(tuned(&"audio/psy_reverb_float"), 0.0, 0.45)
		reverb.room_size = clampf(REVERB_ROOM + swing * sin(TAU * time / REVERB_FLOAT_SEC), 0.0, 1.0)
	var chorus := AudioServer.get_bus_effect(sfx, FX_CHORUS) as AudioEffectChorus
	var chorus_on := level >= 2
	AudioServer.set_bus_effect_enabled(sfx, FX_CHORUS, chorus_on)
	if chorus_on:
		chorus.wet = clampf(tuned(&"audio/psy_chorus_wet"), 0.0, 1.0)
		var detune := maxf(tuned(&"audio/psy_detune"), 0.0)
		for voice in chorus.voice_count:
			chorus.set_voice_delay_ms(voice, 12.0 + detune * float(voice + 1))
			chorus.set_voice_rate_hz(voice, 0.4 + 0.3 * float(voice))
			chorus.set_voice_depth_ms(voice, detune)
	var lowpass := AudioServer.get_bus_effect(sfx, FX_LOWPASS) as AudioEffectLowPassFilter
	AudioServer.set_bus_effect_enabled(sfx, FX_LOWPASS, breakdown)
	if breakdown:
		lowpass.cutoff_hz = maxf(tuned(&"audio/psy_lowpass_hz"), 50.0)


## Which of psychosis' effects stand on now: [reverb, chorus, low-pass].
static func psychosis_effects() -> Array[bool]:
	var sfx := AudioServer.get_bus_index(SFX)
	var out: Array[bool] = [false, false, false]
	if sfx == -1 or AudioServer.get_bus_effect_count(sfx) < 3:
		return out
	for index in 3:
		out[index] = AudioServer.is_bus_effect_enabled(sfx, index)
	return out


## Rules §8яо.2 (task 34.2, «Четвёртое измерение»): all the sound muffled while
## the world is slow - a low-pass of its own on Master (`slowtime/lowpass_hz`),
## clear of psychosis' on SFX.
static func slowtime_muffle(on: bool) -> void:
	var master := AudioServer.get_bus_index(MASTER)
	if master == -1:
		return
	var at := -1
	for index in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, index).resource_name == SLOWTIME_FX:
			at = index
	if at == -1:
		if not on:
			return
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.resource_name = SLOWTIME_FX
		AudioServer.add_bus_effect(master, lowpass)
		at = AudioServer.get_bus_effect_count(master) - 1
	(AudioServer.get_bus_effect(master, at) as AudioEffectLowPassFilter).cutoff_hz = maxf(Tuning.f(&"slowtime/lowpass_hz", SLOWTIME_HZ), 50.0)
	AudioServer.set_bus_effect_enabled(master, at, on)


## The slow's low-pass on Master now (tests).
static func slowtime_muffled() -> bool:
	var master := AudioServer.get_bus_index(MASTER)
	for index in AudioServer.get_bus_effect_count(master) if master != -1 else 0:
		if AudioServer.get_bus_effect(master, index).resource_name == SLOWTIME_FX:
			return AudioServer.is_bus_effect_enabled(master, index)
	return false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])
