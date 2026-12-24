## The sound's buses (§13.2, §13.6, §8н.4): Master -> Music, SFX (Hero, Enemies, World), UI, Ambience, and
## psychosis' effects on SFX and Music (a reverb, a chorus, a low-pass; AudioDirector.apply_psychosis drives them).
## The buses live in the AudioServer and outlive a scene: ensure() lays what is missing. A core contract: the
## settings' sliders, the players and the films name the buses here, below the game.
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
## The driver of a run without sound (`--audio-driver Dummy`): the sound's players stay silent under it.
const SILENT_DRIVER := "Dummy"
## Each bus and the bus it sends to, parents first.
const LAYOUT: Array[Array] = [
	[MUSIC, MASTER], [SFX, MASTER], [HERO, SFX], [ENEMIES, SFX], [WORLD, SFX], [UI, MASTER], [AMBIENCE, MASTER],
]
## The effects of psychosis on SFX, in this order.
const FX_REVERB := 0
const FX_CHORUS := 1
const FX_LOWPASS := 2

## The reverb's room as ensure() lays it; psychosis floats it (AudioDirector.apply_psychosis).
const REVERB_ROOM := 0.55
## §8яо.2: the slow's low-pass on Master (its name among the bus's effects), its cut.
const SLOWTIME_FX := "slowtime_lowpass"
const SLOWTIME_HZ := 700.0
## A fight's low-pass on Music (MusicLead), clear of psychosis' own there: 24 dB an octave.
const LEAD_FX := "lead_lowpass"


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
	# §13.11: psychosis spoils the music by the same effects (its own copies).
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


## Which of psychosis' effects stand on now: [reverb, chorus, low-pass].
static func psychosis_effects() -> Array[bool]:
	var sfx := AudioServer.get_bus_index(SFX)
	var out: Array[bool] = [false, false, false]
	if sfx == -1 or AudioServer.get_bus_effect_count(sfx) < 3:
		return out
	for index in 3:
		out[index] = AudioServer.is_bus_effect_enabled(sfx, index)
	return out


## §8яо.2: all the sound muffled while the world is slow - a low-pass of its own on Master, clear of
## psychosis' on SFX.
static func slowtime_muffle(on: bool) -> void:
	_muffle(MASTER, SLOWTIME_FX, maxf(Tuning.f(&"slowtime/lowpass_hz", SLOWTIME_HZ), 50.0) if on else INF, AudioEffectFilter.FILTER_6DB)


## The slow's low-pass on Master now (tests).
static func slowtime_muffled() -> bool:
	var master := AudioServer.get_bus_index(MASTER)
	var at := _effect_at(master, SLOWTIME_FX) if master != -1 else -1
	return at != -1 and AudioServer.is_bus_effect_enabled(master, at)


## The music's part above `hz` taken away while a fight leads it; INF lets it go.
static func lead_muffle(hz: float) -> void:
	_muffle(MUSIC, LEAD_FX, hz, AudioEffectFilter.FILTER_24DB)


## The low-pass named `fx` on `bus_name` at `hz`, laid at its first use; INF - off.
static func _muffle(bus_name: StringName, fx: String, hz: float, slope: AudioEffectFilter.FilterDB) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return
	var at := _effect_at(bus, fx)
	if at == -1:
		if not is_finite(hz):
			return
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.resource_name = fx
		lowpass.db = slope
		AudioServer.add_bus_effect(bus, lowpass)
		at = AudioServer.get_bus_effect_count(bus) - 1
	if is_finite(hz):
		(AudioServer.get_bus_effect(bus, at) as AudioEffectLowPassFilter).cutoff_hz = hz
	AudioServer.set_bus_effect_enabled(bus, at, is_finite(hz))


## Where the effect named `fx` stands on `bus`; -1 not there.
static func _effect_at(bus: int, fx: String) -> int:
	for index in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, index).resource_name == fx:
			return index
	return -1

