## The drum's modules by ear (rules §8яб.8, §13.4): each with a shot of its own, no stage of one far under the
## others; «Синтез Корчатова» thrown, drawing and blasting, each louder than the last; «Керогаз»'s pool burning aloud.
extends TestCase

const SOURCE := &"test_module_sounds"
const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const HEARTBURST := preload("res://drum/effects/heartburst.gd")
const THROW := &"synth_throw"
const POOL_FIRE := &"arson_fire"
## White noise's shot is the screen's discharge, told by its own signal.
const BY_ITS_DISCHARGE := &"white_noise"
## A stage this many dB under the module's shot is lost in a fight.
const LOST_DB := 6.0

var _rig: Stage.DrumRig
var _files: SfxPlayer
var _audio: AudioDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _stage() -> void:
	# The drum on whatever a test before left.
	Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 1.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, player)
	_audio = add_node(AudioDirector.new()) as AudioDirector
	_files = _audio.files
	await frames(3)


## A sound's loudest 400 ms as the game plays it (its class's target, the fight's shift), before the buses.
func _heard(id: StringName) -> float:
	return float(SfxPlayer.LEVEL_TABLE.TARGET[id])


## The loudness (RMS, dB) of `id`'s first file between `from` and `to` of its length.
func _part_db(id: StringName, from: float, to: float) -> float:
	var wav := AudioStreamWAV.load_from_file((_files.streams_of(id)[0] as AudioStream).resource_path)
	var count := wav.data.size() >> 1
	var first := int(count * from)
	var last := int(count * to)
	var sum := 0.0
	for index in range(first, last):
		sum += pow(wav.data.decode_s16(index * 2) / 32768.0, 2.0)
	return 10.0 * log(maxf(sum / maxi(last - first, 1), 1e-12)) / log(10.0)


func test_every_module_shoots_with_a_sound_of_its_own() -> bool:
	await _stage()
	var whose: Dictionary[StringName, StringName] = {}
	for id in ModuleDb.augment_actives():
		if id == BY_ITS_DISCHARGE:
			continue
		var sound := _audio.shot_sound(id)
		check(not _files.streams_of(sound).is_empty(), "`%s`'s shot `%s` has its files" % [id, sound])
		check(not whose.has(sound), "§8яб.8 `%s` shoots with `%s`'s sound `%s`" % [id, whose.get(sound, &""), sound])
		whose[sound] = id
	check(whose.size() >= 10, "control: the modules' shots (%d)" % whose.size())
	return true


func test_no_stage_of_a_module_lost_under_the_shots() -> bool:
	await _stage()
	var shot := _heard(&"shot_wave")
	for id: StringName in [HEARTBURST.PULL_SOUND, HEARTBURST.BLAST_SOUND, POOL_FIRE, &"harpoon_pull", &"kinetic_wave", &"decoy_end", &"slowtime_end"]:
		check(not _files.streams_of(id).is_empty(), "control: `%s`'s files" % id)
		check(_heard(id) > shot - LOST_DB, "§13.4 `%s` %.0f dB, the shots %.0f" % [id, _heard(id), shot])
	return true


func test_the_synthesis_thrown_draws_and_blasts_each_louder() -> bool:
	await _stage()
	var throws := _files.play_count(THROW)
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"heartburst"}))
	check_eq(_files.play_count(THROW), throws + 1, "§8яб.2 the core's throw heard")
	check(_heard(THROW) < _heard(HEARTBURST.PULL_SOUND) and _heard(HEARTBURST.PULL_SOUND) < _heard(HEARTBURST.BLAST_SOUND),
			"§13.4 throw %.1f, pull %.1f, blast %.1f" % [_heard(THROW), _heard(HEARTBURST.PULL_SOUND), _heard(HEARTBURST.BLAST_SOUND)])
	var parts: Array[float] = []
	for third in 3:
		parts.append(_part_db(HEARTBURST.PULL_SOUND, third / 3.0, (third + 1) / 3.0))
	check(parts[0] < parts[1] and parts[1] < parts[2], "the pull rises: %s dB by thirds" % [parts])
	check(parts[0] > parts[2] - 12.0, "and is there from its start: %s dB" % [parts])
	return true


func test_the_canister_s_pool_burns_aloud_while_it_lies() -> bool:
	Tuning.add_modifier(SOURCE, &"module/arson/sec", Tuning.Op.SET, 0.5)
	await _stage()
	_rig.effects.cast(&"arson")
	check_eq(_files.looping(POOL_FIRE), 0, "control: in the air no fire yet")
	await seconds(0.7)
	check_eq(_files.looping(POOL_FIRE), 1, "§8яб.4 its pool burns aloud")
	await seconds(0.8)
	check_eq(_files.looping(POOL_FIRE), 0, "gone with the pool")
	return true
