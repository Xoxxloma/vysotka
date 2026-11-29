## Builds the game's sound effects from maths: there are no audio files. Every
## effect is a few layers of tone and filtered noise with a decay envelope,
## rendered once into an AudioStreamWAV.
##
## Deterministic: the noise comes from a fixed seed, so a sound is the same on
## every run. Pitch variation is added at playback by AudioDirector.
class_name SfxSynth
extends RefCounted

const MIX_RATE := 22050
const PEAK := 0.85
enum Wave { SINE, SQUARE, SAW }

const SOUNDS: Array[StringName] = [
	&"swing", &"melee_hit", &"bullet_hit", &"shot", &"dry", &"dash",
	&"player_hit", &"enemy_death", &"player_death", &"room_cleared", &"implant",
	&"hunt_beep", &"hunt_interrupt", &"hunt_arrive", &"hall_alert",
	&"hunt_runner",
	&"lift_call", &"lift_tick", &"lift_open", &"lift_cargo", &"lift_depart", &"hole_fall",
	&"slab_crack", &"slab_break", &"carrier_death", &"case_drop", &"case_take",
]


static func make_all() -> Dictionary[StringName, AudioStreamWAV]:
	var streams: Dictionary[StringName, AudioStreamWAV] = {}
	for sound in SOUNDS:
		streams[sound] = to_stream(render(sound))
	return streams


## Samples in -1..1 for one effect; empty for an unknown name.
static func render(sound: StringName) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(sound))
	var buffer := PackedFloat32Array()
	match sound:
		&"swing":
			buffer = _buffer(0.14)
			_add_noise(buffer, rng, 0.0, 0.14, 1.0, 0.0, 0.12, 0.5, true)
		&"melee_hit":
			buffer = _buffer(0.15)
			_add_tone(buffer, 0.0, 0.15, 150.0, 55.0, 1.0, 6.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.05, 0.7, 8.0, 0.6, 0.6, false)
		&"bullet_hit":
			buffer = _buffer(0.08)
			_add_noise(buffer, rng, 0.0, 0.05, 0.8, 9.0, 0.9, 0.9, false)
			_add_tone(buffer, 0.0, 0.08, 1200.0, 500.0, 0.5, 8.0, Wave.SINE)
		&"shot":
			buffer = _buffer(0.24)
			_add_noise(buffer, rng, 0.0, 0.24, 1.0, 9.0, 0.7, 0.15, false)
			_add_tone(buffer, 0.0, 0.16, 210.0, 60.0, 0.9, 7.0, Wave.SINE)
		&"dry":
			buffer = _buffer(0.07)
			_add_tone(buffer, 0.0, 0.014, 1800.0, 1500.0, 0.8, 3.0, Wave.SQUARE)
			_add_tone(buffer, 0.035, 0.014, 1300.0, 1100.0, 0.6, 3.0, Wave.SQUARE)
		&"dash":
			buffer = _buffer(0.2)
			_add_noise(buffer, rng, 0.0, 0.2, 1.0, 0.0, 0.05, 0.6, true)
			_add_tone(buffer, 0.0, 0.2, 250.0, 700.0, 0.22, 2.0, Wave.SINE)
		&"player_hit":
			buffer = _buffer(0.3)
			_add_tone(buffer, 0.0, 0.3, 190.0, 80.0, 0.9, 5.0, Wave.SAW)
			_add_noise(buffer, rng, 0.0, 0.12, 0.5, 9.0, 0.5, 0.5, false)
		&"enemy_death":
			buffer = _buffer(0.32)
			_add_tone(buffer, 0.0, 0.32, 420.0, 70.0, 0.6, 4.0, Wave.SQUARE)
			_add_noise(buffer, rng, 0.0, 0.2, 0.6, 6.0, 0.4, 0.4, false)
		&"player_death":
			buffer = _buffer(0.9)
			_add_tone(buffer, 0.0, 0.9, 300.0, 40.0, 0.8, 3.0, Wave.SAW)
			_add_tone(buffer, 0.0, 0.9, 150.0, 25.0, 0.6, 2.5, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.5, 0.3, 4.0, 0.3, 0.3, false)
		&"room_cleared":
			buffer = _buffer(0.5)
			_add_tone(buffer, 0.0, 0.26, 660.0, 660.0, 0.7, 4.0, Wave.SINE)
			_add_tone(buffer, 0.13, 0.37, 990.0, 990.0, 0.7, 4.0, Wave.SINE)
		&"implant":
			buffer = _buffer(0.55)
			var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
			for i in notes.size():
				_add_tone(buffer, 0.09 * i, 0.24, notes[i], notes[i], 0.55, 4.0, Wave.SINE)
		&"hunt_beep":
			# One blip of the loudspeaker's call: flat and harsh, repeated by AudioDirector.
			buffer = _buffer(0.13)
			_add_tone(buffer, 0.0, 0.13, 620.0, 620.0, 0.8, 1.0, Wave.SQUARE)
			_add_tone(buffer, 0.0, 0.13, 930.0, 930.0, 0.4, 1.0, Wave.SAW)
		&"hunt_interrupt":
			# The speaker is shot: a crackle and a tone falling apart.
			buffer = _buffer(0.35)
			_add_noise(buffer, rng, 0.0, 0.12, 0.9, 7.0, 0.9, 0.5, false)
			_add_tone(buffer, 0.0, 0.35, 900.0, 90.0, 0.7, 4.0, Wave.SQUARE)
		&"hunt_arrive":
			# The call got through: two low horn blasts.
			buffer = _buffer(0.7)
			_add_tone(buffer, 0.0, 0.3, 233.0, 220.0, 0.8, 1.5, Wave.SAW)
			_add_tone(buffer, 0.3, 0.4, 175.0, 165.0, 0.8, 2.0, Wave.SAW)
			_add_tone(buffer, 0.0, 0.7, 110.0, 82.0, 0.5, 2.0, Wave.SINE)
		&"hall_alert":
			# A hall has noticed the player: two quick rising blips and a tick.
			buffer = _buffer(0.28)
			_add_tone(buffer, 0.0, 0.09, 520.0, 780.0, 0.7, 2.0, Wave.SQUARE)
			_add_tone(buffer, 0.1, 0.18, 780.0, 1170.0, 0.7, 3.0, Wave.SQUARE)
			_add_noise(buffer, rng, 0.0, 0.03, 0.4, 6.0, 0.9, 0.9, false)
		&"hunt_runner":
			# A snitch breaks away: a short yelp, up and down again, with some breath in it.
			buffer = _buffer(0.26)
			_add_tone(buffer, 0.0, 0.12, 480.0, 1150.0, 0.8, 1.0, Wave.SAW)
			_add_tone(buffer, 0.11, 0.15, 1150.0, 720.0, 0.7, 2.5, Wave.SAW)
			_add_noise(buffer, rng, 0.0, 0.26, 0.25, 0.0, 0.4, 0.8, true)
		&"lift_call":
			# The call button: a bell struck once, with its octave ringing on.
			buffer = _buffer(0.6)
			_add_tone(buffer, 0.0, 0.6, 1318.5, 1318.5, 0.8, 5.0, Wave.SINE)
			_add_tone(buffer, 0.0, 0.5, 2637.0, 2637.0, 0.3, 7.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.012, 0.4, 3.0, 0.9, 0.9, false)
		&"lift_tick":
			# One second of the wait: a dry relay click.
			buffer = _buffer(0.06)
			_add_tone(buffer, 0.0, 0.02, 2100.0, 1700.0, 0.8, 4.0, Wave.SQUARE)
			_add_noise(buffer, rng, 0.0, 0.03, 0.5, 9.0, 0.9, 0.6, false)
		&"lift_open":
			# The lift is here: two bell notes going down, and the doors sliding.
			buffer = _buffer(0.8)
			_add_tone(buffer, 0.0, 0.4, 1046.5, 1046.5, 0.75, 4.0, Wave.SINE)
			_add_tone(buffer, 0.22, 0.5, 784.0, 784.0, 0.75, 4.0, Wave.SINE)
			_add_noise(buffer, rng, 0.3, 0.5, 0.35, 0.0, 0.15, 0.5, true)
		&"lift_cargo":
			# Somebody steps out of the cabin: boots on metal under a low growl.
			buffer = _buffer(0.6)
			_add_tone(buffer, 0.0, 0.6, 98.0, 73.0, 0.8, 2.0, Wave.SAW)
			_add_tone(buffer, 0.0, 0.1, 160.0, 60.0, 0.9, 6.0, Wave.SINE)
			_add_tone(buffer, 0.2, 0.1, 150.0, 55.0, 0.9, 6.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.3, 0.4, 5.0, 0.5, 0.3, false)
		&"lift_depart":
			# The doors shut and the cabin goes down: a thud and a hum sinking away.
			buffer = _buffer(0.8)
			_add_tone(buffer, 0.0, 0.12, 140.0, 50.0, 1.0, 6.0, Wave.SINE)
			_add_tone(buffer, 0.1, 0.7, 220.0, 70.0, 0.6, 2.0, Wave.SAW)
			_add_noise(buffer, rng, 0.0, 0.06, 0.5, 8.0, 0.7, 0.4, false)
		&"hole_fall":
			# Down the hole: air rushing past, then the landing.
			buffer = _buffer(0.7)
			_add_noise(buffer, rng, 0.0, 0.5, 0.8, 0.0, 0.6, 0.08, true)
			_add_tone(buffer, 0.0, 0.5, 700.0, 160.0, 0.3, 1.5, Wave.SINE)
			_add_tone(buffer, 0.48, 0.22, 120.0, 45.0, 1.0, 5.0, Wave.SINE)
		&"slab_crack":
			# A bullet in the weak slab: concrete giving a little.
			buffer = _buffer(0.2)
			_add_noise(buffer, rng, 0.0, 0.07, 1.0, 9.0, 1.0, 0.5, false)
			_add_noise(buffer, rng, 0.06, 0.14, 0.5, 6.0, 0.5, 0.15, false)
			_add_tone(buffer, 0.0, 0.12, 320.0, 140.0, 0.4, 7.0, Wave.SQUARE)
		&"slab_break":
			# The slab gives way: a crash and rubble falling a floor down.
			buffer = _buffer(0.85)
			_add_noise(buffer, rng, 0.0, 0.3, 1.0, 5.0, 0.9, 0.25, false)
			_add_tone(buffer, 0.0, 0.5, 110.0, 38.0, 0.9, 3.0, Wave.SINE)
			_add_noise(buffer, rng, 0.25, 0.6, 0.45, 3.0, 0.4, 0.1, false)
		&"carrier_death":
			# A carrier goes down: the drive winds out and something metal drops.
			buffer = _buffer(0.6)
			_add_tone(buffer, 0.0, 0.5, 880.0, 110.0, 0.6, 3.0, Wave.SAW)
			_add_tone(buffer, 0.0, 0.6, 440.0, 55.0, 0.5, 2.5, Wave.SQUARE)
			_add_noise(buffer, rng, 0.0, 0.15, 0.5, 7.0, 0.7, 0.4, false)
		&"case_drop":
			# The case hits the floor: a clank and a clean high note saying "take me".
			buffer = _buffer(0.45)
			_add_noise(buffer, rng, 0.0, 0.05, 0.6, 9.0, 0.9, 0.7, false)
			_add_tone(buffer, 0.0, 0.1, 500.0, 300.0, 0.5, 8.0, Wave.SQUARE)
			_add_tone(buffer, 0.08, 0.37, 1568.0, 1568.0, 0.7, 4.0, Wave.SINE)
		&"case_take":
			# The case opens: a latch and two notes up.
			buffer = _buffer(0.4)
			_add_noise(buffer, rng, 0.0, 0.03, 0.5, 6.0, 0.9, 0.9, false)
			_add_tone(buffer, 0.03, 0.2, 783.99, 783.99, 0.7, 4.0, Wave.SINE)
			_add_tone(buffer, 0.15, 0.25, 1174.66, 1174.66, 0.7, 4.0, Wave.SINE)
		_:
			return buffer
	_normalize(buffer, PEAK)
	return buffer


static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, roundi(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


static func duration_of(samples: PackedFloat32Array) -> float:
	return float(samples.size()) / MIX_RATE


static func peak_of(samples: PackedFloat32Array) -> float:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	return peak


static func _buffer(duration: float) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	buffer.resize(int(duration * MIX_RATE))
	return buffer


## A tone gliding from `from_hz` to `to_hz` with an exponential decay and a 2 ms attack.
static func _add_tone(
	buffer: PackedFloat32Array, start: float, duration: float,
	from_hz: float, to_hz: float, amplitude: float, decay: float, wave: Wave
) -> void:
	var first := int(start * MIX_RATE)
	var count := mini(int(duration * MIX_RATE), buffer.size() - first)
	var attack := maxi(int(0.002 * MIX_RATE), 1)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var hz := from_hz * pow(to_hz / from_hz, t)
		phase += hz / MIX_RATE
		var value := 0.0
		match wave:
			Wave.SINE:
				value = sin(phase * TAU)
			Wave.SQUARE:
				value = 0.6 if fposmod(phase, 1.0) < 0.5 else -0.6
			Wave.SAW:
				value = (fposmod(phase, 1.0) * 2.0 - 1.0) * 0.7
		# Fades to zero at the end so the layer never stops on a click.
		var envelope := exp(-decay * t) * minf(float(i) / attack, 1.0) * minf((1.0 - t) * 20.0, 1.0)
		buffer[first + i] += value * amplitude * envelope


## White noise through a one-pole low-pass whose openness slides from `open_from`
## to `open_to` (0 = muffled, 1 = raw). `hump` swells and fades instead of decaying.
static func _add_noise(
	buffer: PackedFloat32Array, rng: RandomNumberGenerator, start: float, duration: float,
	amplitude: float, decay: float, open_from: float, open_to: float, hump: bool
) -> void:
	var first := int(start * MIX_RATE)
	var count := mini(int(duration * MIX_RATE), buffer.size() - first)
	var filtered := 0.0
	for i in count:
		var t := float(i) / float(count)
		var openness := clampf(lerpf(open_from, open_to, t), 0.01, 1.0)
		filtered += (rng.randf_range(-1.0, 1.0) - filtered) * openness
		var envelope := sin(t * PI) if hump else exp(-decay * t) * minf((1.0 - t) * 20.0, 1.0)
		buffer[first + i] += filtered * amplitude * envelope


static func _normalize(buffer: PackedFloat32Array, peak: float) -> void:
	var current := peak_of(buffer)
	if current <= 0.00001:
		return
	var gain := peak / current
	for i in buffer.size():
		buffer[i] *= gain
