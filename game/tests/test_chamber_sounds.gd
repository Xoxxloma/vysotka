## The hero's six chambers by ear (rules §13.4, §8яяг): a shot is the loudest thing he does, no louder than a warning or his
## hurt; its body lies where a small speaker plays; what a chamber does later than its shot is heard when it comes.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const WAVE := preload("res://drum/effects/wave.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const HARPOON := preload("res://drum/effects/harpoon.gd")
const LUNGE := preload("res://drum/effects/lunge.gd")
const RAIL := preload("res://drum/effects/rail.gd")
const AFTER := preload("res://drum/passives/lunge/lunge_after.gd")
const CABLES := preload("res://drum/passives/harpoon/cable_sweep.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
## §13.4: a shot stands over the hero's other blows by this at least, dB.
const OVER_BLOWS := 2.0
## The middle a laptop's speaker plays, Hz, and the least share of a shot's energy in it.
const MIDS := Vector2(200.0, 2000.0)
const LEAST_SHARE := 0.25
## The chambers' sounds whose bodies are asked besides the shots.
const PARTS: Array[StringName] = [WAVE.SECOND_SOUND, LUNGE.LANDING_SOUND, HARPOON.PULL_SOUND, HARPOON.TUG_SOUND, ARSON.BURST_SOUND, RAIL.HUM_SOUND]

var _rig: Rig
var _audio: AudioDirector


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


func _stage(chamber: StringName, passives: Array[StringName] = []) -> void:
	_audio = add_node(AudioDirector.new()) as AudioDirector
	_rig = Rig.new(self, chamber, passives)
	await physics_frames(2)


func _count(id: StringName) -> int:
	return _audio.files.play_count(id)


## A sound's loudest 400 ms as the game plays it, before the buses.
func _heard(id: StringName) -> float:
	return float(SfxPlayer.LEVEL_TABLE.TARGET[id]) + _audio.files.fight_db(id)


func _shots() -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in ModuleDb.start_chambers():
		out.append(_audio.shot_sound(chamber))
	return out


## A creep no shot kills, stunned.
func _enemy(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	creep.health.set_max_hp(Rig.TOUGH)
	creep.health.reset()
	creep.stun(5.0)
	return creep


func test_a_shot_is_the_loudest_thing_he_does_and_no_louder_than_a_warning() -> bool:
	await _stage(&"wave")
	var quietest_warning := INF
	for id: StringName in SfxPlayer.LEVEL_TABLE.WARNINGS:
		if SfxPlayer.LEVEL_TABLE.TARGET.has(id):
			quietest_warning = minf(quietest_warning, _heard(id))
	for id in _shots():
		for blow: StringName in [&"fist_hit", &"strike_uncharged", &"finisher_hit"]:
			check(_heard(id) >= _heard(blow) + OVER_BLOWS - 0.01, "§13.4 `%s` %.0f dB, `%s` %.0f" % [id, _heard(id), blow, _heard(blow)])
		check(_heard(id) < _heard(&"hurt"), "§13.4 `%s` %.0f dB under his hurt %.0f" % [id, _heard(id), _heard(&"hurt")])
	var common := float(SfxPlayer.LEVEL_TABLE.TARGET[&"brute_slam_windup"])
	check(quietest_warning <= common, "control: the warnings (%.0f)" % quietest_warning)
	for id in _shots():
		check(_heard(id) <= common + 0.01, "§13.4 `%s` %.0f dB, a dangerous blow's windup %.0f" % [id, _heard(id), common])
	return true


## The share of a file's energy between MIDS (two poles a side).
func _mids(stream: AudioStream) -> float:
	var wav := AudioStreamWAV.load_from_file(stream.resource_path)
	var bytes := wav.data
	var low := 1.0 - exp(-TAU * MIDS.x / wav.mix_rate)
	var high := 1.0 - exp(-TAU * MIDS.y / wav.mix_rate)
	var under := Vector2.ZERO
	var over := Vector2.ZERO
	var kept := 0.0
	var whole := 0.0
	for index in bytes.size() >> 1:
		var sample := bytes.decode_s16(index * 2) / 32768.0
		under.x += (sample - under.x) * low
		under.y += (sample - under.x - under.y) * low
		var without := sample - under.x - under.y
		over.x += (without - over.x) * high
		over.y += (over.x - over.y) * high
		kept += over.y * over.y
		whole += sample * sample
	return kept / maxf(whole, 1e-9)


func test_every_chamber_has_its_body_where_a_laptop_plays() -> bool:
	await _stage(&"wave")
	var ids := _shots()
	ids.append_array(PARTS)
	for id in ids:
		var streams := _audio.files.streams_of(id)
		check(not streams.is_empty(), "`%s` has its files" % id)
		for stream: AudioStream in streams:
			var share := _mids(stream)
			check(share >= LEAST_SHARE, "%s: %.0f %% of it in %.0f-%.0f Hz" % [stream.resource_path.get_file(), share * 100.0, MIDS.x, MIDS.y])
	return true


func test_the_echo_and_the_drawn_in_blow_are_heard_as_they_come() -> bool:
	await _stage(&"wave", [&"wave_ring"])
	_rig.dummy(Vector3(0.0, 0.0, -2.0))
	_rig.fire(&"wave")
	await _rig.wait(0.4)
	check_eq(_count(WAVE.SECOND_SOUND), 0, "§8яяг not yet: 0.6 s after")
	await _rig.wait(0.3)
	check_eq(_count(WAVE.SECOND_SOUND), 1, "§8яяг the echo heard")
	_rig.hold(&"wave", [&"wave_pull"])
	_rig.fire(&"wave")
	check_eq(_count(WAVE.SECOND_SOUND), 1, "drawing in: no blow yet")
	await _rig.wait(0.5)
	check_eq(_count(WAVE.SECOND_SOUND), 2, "§8яяг the blow of the wave drawn in")
	check(_heard(WAVE.SECOND_SOUND) < _heard(&"shot_wave"), "the second wave under the first")
	return true


func test_the_canister_bursts_where_it_lands() -> bool:
	await _stage(&"arson")
	_rig.fire(&"arson")
	check_eq(_count(ARSON.BURST_SOUND), 0, "in the air: no burst yet")
	await _rig.wait(0.7)
	check_eq(_count(ARSON.BURST_SOUND), 1, "§8яб.4 it bursts aloud as it lands")
	return true


func test_the_standing_beam_hums_while_it_stands() -> bool:
	await _stage(&"rail", [&"rail_hold"])
	_rig.fire(&"rail")
	await _rig.wait(0.5)
	check_eq(_audio.files.looping(RAIL.HUM_SOUND), 1, "§8яяг the beam hums")
	await _rig.wait(1.2)
	check_eq(_audio.files.looping(RAIL.HUM_SOUND), 0, "gone with it")
	return true


func test_the_brought_one_slams_down_and_the_swept_are_heard() -> bool:
	await _stage(&"harpoon", [&"harpoon_drag"])
	_enemy(Vector3(0.0, 0.0, -6.0))
	var aside := _rig.dummy(Vector3(0.6, 0.0, -3.0))
	await physics_frames(2)
	_rig.fire(&"harpoon")
	await _rig.wait(1.2)
	check(Rig.lost(aside) > 0.0, "control: the drag knocked the one by its way")
	check_eq(_count(HARPOON.SLAM_SOUND), 1, "§8яу.32 the brought one down before him")
	check(_count(CABLES.KNOCK_SOUND) >= 1, "§8яяг the one swept aside")
	return true


func test_the_cable_once_more_higher_and_the_swept_by_it_are_heard() -> bool:
	await _stage(&"harpoon", [&"harpoon_sling"])
	var hooked := _enemy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "control: the shot")
	await _rig.wait(0.7)
	hooked.global_position = Vector3(0.0, 0.0, -6.0)
	var aside := _rig.dummy(Vector3(0.5, 0.0, -3.0))
	await physics_frames(2)
	var pulls := _count(HARPOON.PULL_SOUND)
	check(_rig.rig.drum.fire(), "control: F again")
	await _rig.wait(0.6)
	check_eq(_count(HARPOON.TUG_SOUND), 1, "§8яяг.17 the second pull has its sound")
	check_eq(_count(HARPOON.PULL_SOUND), pulls, "not the first one's")
	check(Rig.lost(aside) > 0.0 and _count(CABLES.KNOCK_SOUND) >= 1, "§8яяг.19 the one knocked by it")
	return true


func test_the_hero_drawn_to_one_no_pull_moves_slams_into_it() -> bool:
	await _stage(&"harpoon")
	var fused := FUSED_SCENE.instantiate() as Enemy
	fused.setup(null, null)
	fused.position = Vector3(0.0, 0.0, -7.0)
	add_node(fused)
	await physics_frames(2)
	_rig.fire(&"harpoon")
	await _rig.wait(1.2)
	check_eq(_count(HARPOON.SLAM_SOUND), 1, "§8яу.32 he slams into it")
	return true


func test_a_dash_after_the_landing_cuts_aloud_once() -> bool:
	await _stage(&"lunge", [&"lunge_after"])
	_rig.rig.drum.fire()
	await _rig.wait(0.8)
	check_eq(_count(AFTER.SOUND), 0, "the flight's own lane has its own sound")
	for _dash in 2:
		_rig.hero.give_dash_charges(1)
		check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
		await _rig.wait(0.5)
		check_eq(_count(AFTER.SOUND), 1, "§8яяг the first dash alone")
	return true
