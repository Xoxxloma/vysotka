## Builds the 8-bit sound effects from maths, no audio files: layers of tone and filtered noise with a decay
## envelope, rendered once into an AudioStreamWAV. Deterministic (a fixed noise seed); AudioDirector adds the pitch
## variation at playback.
class_name SfxSynth
extends RefCounted

const MIX_RATE := 22050
const PEAK := 0.85
enum Wave { SINE, SQUARE, SAW }

const SOUNDS: Array[StringName] = [
	&"swing", &"melee_hit", &"dash", &"player_hit", &"enemy_death", &"player_death",
	&"room_cleared", &"finisher_hit", &"throw_hit",
	&"shaft_fall", &"elite", &"stun", &"drum_module", &"drum_misfire", &"drum_glitch",
	&"drum_skip", &"drum_ready", &"drum_denied", &"drum_spin", &"hiss",
	&"boss_cook", &"boss_cleaner", &"boss_whistle",
	&"lift_hum", &"lift_clang", &"lift_thud",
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
	var buffer := _fight(sound, rng)
	if buffer.is_empty():
		buffer = _drum(sound, rng)
	if buffer.is_empty():
		buffer = _house(sound, rng)
	if buffer.is_empty():
		buffer = _boss(sound, rng)
	if buffer.is_empty():
		return buffer
	_normalize(buffer, PEAK)
	return buffer


## The fight's swings, blows and deaths: the hero's and the enemies'. Empty for another's.
static func _fight(sound: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	match sound:
		&"swing":
			buffer = _buffer(0.14)
			_add_noise(buffer, rng, 0.0, 0.14, 1.0, 0.0, 0.12, 0.5, true)
		&"melee_hit":
			buffer = _buffer(0.15)
			_add_tone(buffer, 0.0, 0.15, 150.0, 55.0, 1.0, 6.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.05, 0.7, 8.0, 0.6, 0.6, false)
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
		&"finisher_hit":
			# The third punch: lower and longer than the first two, with a crack on top.
			buffer = _buffer(0.26)
			_add_tone(buffer, 0.0, 0.26, 120.0, 38.0, 1.0, 5.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.09, 0.9, 7.0, 0.9, 0.4, false)
		&"throw_hit":
			# A body lands on a body: the heaviest hit of the fight.
			buffer = _buffer(0.3)
			_add_tone(buffer, 0.0, 0.3, 100.0, 32.0, 1.0, 4.0, Wave.SINE)
			_add_tone(buffer, 0.0, 0.12, 240.0, 90.0, 0.6, 6.0, Wave.SQUARE)
			_add_noise(buffer, rng, 0.0, 0.12, 0.9, 6.0, 0.8, 0.3, false)
		&"stun":
			# The shock of a glitch: a buzz that sags.
			buffer = _buffer(0.4)
			_add_tone(buffer, 0.0, 0.4, 95.0, 70.0, 0.9, 2.0, Wave.SAW)
			_add_noise(buffer, rng, 0.0, 0.4, 0.6, 3.0, 0.95, 0.6, false)
		&"hiss":
			# A brute's piston lets off steam before its charge (D-040): a bright hiss for 1 s
			# over a low throb.
			buffer = _buffer(1.0)
			_add_noise(buffer, rng, 0.0, 1.0, 0.9, 1.2, 0.95, 0.85, false)
			_add_tone(buffer, 0.0, 1.0, 70.0, 55.0, 0.3, 1.0, Wave.SAW)
	return buffer


## The drum's chambers, its turns and its readiness. Empty for another's.
static func _drum(sound: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	match sound:
		&"drum_module":
			# The hammer falls on a loaded chamber: a click and a deep report.
			buffer = _buffer(0.34)
			_add_tone(buffer, 0.0, 0.015, 1900.0, 1500.0, 0.7, 3.0, Wave.SQUARE)
			_add_tone(buffer, 0.02, 0.3, 180.0, 55.0, 1.0, 5.0, Wave.SINE)
			_add_noise(buffer, rng, 0.02, 0.2, 0.8, 7.0, 0.7, 0.2, false)
		&"drum_misfire":
			# A dry misfire (rules §3а): a short dull click, no ring after it.
			buffer = _buffer(0.06)
			_add_noise(buffer, rng, 0.0, 0.035, 0.9, 9.0, 0.35, 0.15, false)
			_add_tone(buffer, 0.0, 0.03, 320.0, 220.0, 0.6, 9.0, Wave.SINE)
		&"drum_glitch":
			# The black chamber: a click and the machine tearing itself.
			buffer = _buffer(0.5)
			_add_tone(buffer, 0.0, 0.015, 1900.0, 1500.0, 0.7, 3.0, Wave.SQUARE)
			_add_tone(buffer, 0.02, 0.48, 1400.0, 60.0, 0.8, 3.0, Wave.SAW)
			_add_noise(buffer, rng, 0.02, 0.4, 0.9, 3.0, 1.0, 0.7, false)
		&"drum_skip":
			# The drum turns a chamber (Q): the ratchet's click, bright and short.
			buffer = _buffer(0.07)
			_add_tone(buffer, 0.0, 0.012, 2600.0, 2200.0, 0.8, 4.0, Wave.SQUARE)
			_add_tone(buffer, 0.025, 0.02, 1400.0, 1200.0, 0.45, 5.0, Wave.SINE)
		&"drum_ready":
			# The drum is ready again: one clean note.
			buffer = _buffer(0.2)
			_add_tone(buffer, 0.0, 0.2, 880.0, 880.0, 0.7, 5.0, Wave.SINE)
		&"drum_denied":
			# Not ready: a dead thunk.
			buffer = _buffer(0.08)
			_add_tone(buffer, 0.0, 0.08, 130.0, 100.0, 0.8, 5.0, Wave.SQUARE)
		&"drum_spin":
			# The drum spins: a ratchet of quick clicks.
			buffer = _buffer(0.36)
			for i in 9:
				_add_tone(buffer, 0.04 * i, 0.012, 1600.0 - 60.0 * i, 1300.0 - 60.0 * i, 0.7, 3.0, Wave.SQUARE)
	return buffer


## The house round the fight: a room won, an elite in, the shaft and the freight lift. Empty for another's.
static func _house(sound: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	match sound:
		&"room_cleared":
			buffer = _buffer(0.5)
			_add_tone(buffer, 0.0, 0.26, 660.0, 660.0, 0.7, 4.0, Wave.SINE)
			_add_tone(buffer, 0.13, 0.37, 990.0, 990.0, 0.7, 4.0, Wave.SINE)
		&"elite":
			# An elite walks in: three bright notes up.
			buffer = _buffer(0.5)
			var notes: Array[float] = [659.25, 830.61, 1318.5]
			for i in notes.size():
				_add_tone(buffer, 0.11 * i, 0.26, notes[i], notes[i], 0.6, 4.0, Wave.SQUARE)
		&"shaft_fall":
			# Down the lift shaft: a cry falling away, then a far thud.
			buffer = _buffer(0.8)
			_add_tone(buffer, 0.0, 0.6, 620.0, 110.0, 0.7, 2.0, Wave.SAW)
			_add_noise(buffer, rng, 0.0, 0.6, 0.3, 0.0, 0.5, 0.1, true)
			_add_tone(buffer, 0.62, 0.18, 90.0, 40.0, 0.8, 6.0, Wave.SINE)
		&"lift_hum":
			# The freight lift coming - a motor's low drone swelling, its whine over it, the shaft's rumble (a
			# one-second stand-in, as every synth's effect).
			buffer = _buffer(1.0)
			_add_tone(buffer, 0.0, 1.0, 48.0, 58.0, 0.45, 0.0, Wave.SAW)
			_add_tone(buffer, 0.0, 1.0, 190.0, 240.0, 0.08, 0.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 1.0, 0.5, 0.0, 0.03, 0.08, true)
		&"lift_clang":
			# Its cage's clang as it passes: steel on steel, inharmonic and quick.
			buffer = _buffer(0.6)
			for hz: float in [410.0, 655.0, 1020.0, 1530.0]:
				_add_tone(buffer, 0.0, 0.6, hz, hz * 0.98, 0.22, 7.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.08, 0.6, 9.0, 0.7, 0.3, false)
		&"lift_thud":
			# The joint of the floors as its floor goes by: a dull thump.
			buffer = _buffer(0.4)
			_add_tone(buffer, 0.0, 0.4, 95.0, 42.0, 0.9, 6.0, Wave.SINE)
			_add_noise(buffer, rng, 0.0, 0.15, 0.4, 8.0, 0.2, 0.05, false)
	return buffer


## The bosses' own. Empty for another's.
static func _boss(sound: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buffer := PackedFloat32Array()
	match sound:
		&"boss_cook":
			# The boss's cook (rules §7а.2): pots clanging and a hiss.
			buffer = _buffer(0.5)
			_add_tone(buffer, 0.0, 0.3, 2350.0, 2300.0, 0.7, 6.0, Wave.SINE)
			_add_tone(buffer, 0.0, 0.25, 3170.0, 3120.0, 0.5, 7.0, Wave.SINE)
			_add_tone(buffer, 0.08, 0.2, 1810.0, 1790.0, 0.4, 7.0, Wave.SINE)
			_add_noise(buffer, rng, 0.1, 0.4, 0.5, 2.0, 0.95, 0.8, false)
		&"boss_cleaner":
			# The boss's cleaner: a splash of water and a crash.
			buffer = _buffer(0.55)
			_add_noise(buffer, rng, 0.0, 0.35, 0.9, 5.0, 0.8, 0.25, false)
			_add_tone(buffer, 0.05, 0.45, 75.0, 45.0, 1.0, 4.0, Wave.SINE)
			_add_noise(buffer, rng, 0.05, 0.3, 0.7, 6.0, 0.4, 0.1, false)
		&"boss_whistle":
			# The boss's concierge: two blasts of her whistle.
			buffer = _buffer(0.6)
			_add_tone(buffer, 0.0, 0.22, 2750.0, 2900.0, 0.8, 0.8, Wave.SINE)
			_add_tone(buffer, 0.3, 0.28, 2900.0, 2700.0, 0.8, 0.8, Wave.SINE)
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
