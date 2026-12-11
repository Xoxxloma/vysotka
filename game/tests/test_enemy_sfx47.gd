## Task 47.7 (QA's list docs/tasks/47_sounds.md; rules §13.4, §13.8 by the lead): the
## enemies' sounds ready for their files - an id with no file is silent (no ERROR),
## a stand-in where the list names one; the shock worker dies with the creep's
## death; an elite's shield breaks aloud; a loop ends with its enemy; the voices by
## group (the spawns' marks never take a boss's); a fist, the strong strike too, on
## armour that holds rings the steel alone. Headless the players keep their books.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOCK_SCENE := preload("res://enemies/shock.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func cleanup() -> void:
	super.cleanup()
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


func _director() -> AudioDirector:
	var audio := AudioDirector.new()
	add_node(audio)
	return audio


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


## An enemy's id with no file yet and no stand-in (&"" when every one has its files).
func _missing(files: SfxPlayer) -> StringName:
	for id: StringName in SfxPlayer.ENEMY.SOUNDS:
		if files.streams_of(id).is_empty() and not SfxPlayer.ENEMY.STAND_INS.has(id):
			return id
	return &""


func test_an_id_with_no_file_is_silent() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	var missing := _missing(files)
	if missing != &"":
		check(not files.play(missing, Vector3.ZERO), "47.7 %s, no file: silent" % missing)
		check_eq(files.play_count(missing), 0, "nothing played")
		Events.sfx.emit(missing, Vector3(1.0, 0.0, 0.0))
		check_eq(files.play_count(missing), 0, "by the event either (no ERROR line: the runner fails on one)")
	check(not files.play(&"no_such_sound", Vector3.ZERO), "an unknown id: silent")
	check_eq(SfxPlayer.paths_of(&"brute_death").size(), SfxPlayer.VARIANTS_MAX, "47.7 its files looked for up to _%02d" % SfxPlayer.VARIANTS_MAX)
	check(SfxPlayer.paths_of(&"brute_death")[0].ends_with("/enemies/brute_death_01.wav"), "in game/audio/sfx/enemies")
	return true


func test_the_shock_worker_dies_with_the_creep_s_death() -> bool:
	var audio := _director()
	var shock := _enemy(SHOCK_SCENE, Vector3(3.0, 0.0, 0.0))
	await frames(1)
	check_eq(shock.role, Tiers.SHOCK, "control: a shock worker")
	var deaths := audio.files.play_count(&"creep_death")
	Events.enemy_died.emit(shock, HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_eq(audio.files.play_count(&"creep_death"), deaths + 1, "47.7 No. 20: the creep's death")
	check(audio.files.last_played()["positional"], "where it fell")
	return true


func test_an_elite_s_shield_breaks_aloud() -> bool:
	var audio := _director()
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await frames(1)
	var own := not audio.files.streams_of(&"elite_shield_break").is_empty()
	var heard := &"elite_shield_break" if own else &"brute_armor_break"
	var breaks := audio.files.play_count(heard)
	Events.guard_broken.emit(creep, Guards.SHIELD, &"shot")
	check_eq(audio.files.play_count(heard), breaks + 1, "47.7 No. 82: the shield's break (its own, else the armour's)")
	# A body thrown into a wall: its own, else the fist's hit where it struck, on the enemies' bus.
	Events.wall_slammed.emit(creep, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	var last := audio.files.last_played()
	check_eq(last["id"], &"wall_slam" if not audio.files.streams_of(&"wall_slam").is_empty() else &"copy_hit", "47.7 No. 6: its sound, positional")
	check(last["positional"], "where it hit")
	check_eq(String((audio.files.voice(last["voice"]) as AudioStreamPlayer3D).bus), String(AudioBuses.ENEMIES), "on the enemies' bus, not the hero's")
	return true


func test_a_loop_ends_with_its_enemy() -> bool:
	var audio := _director()
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await frames(1)
	var files := audio.files
	# Any sound with a file loops the same way; the welder's sizzle has one.
	Events.sfx_loop.emit(&"welder_sizzle", creep, true)
	check_eq(files.looping(&"welder_sizzle"), 1, "47.7 a loop on its enemy")
	check(creep.get_node_or_null(^"Loop_welder_sizzle") != null, "it follows the enemy")
	Events.sfx_loop.emit(&"welder_sizzle", creep, true)
	check_eq(files.looping(&"welder_sizzle"), 1, "once on one enemy")
	Events.sfx_loop.emit(&"welder_sizzle", creep, false)
	await frames(1)
	check_eq(files.looping(&"welder_sizzle"), 0, "stopped by its event")
	check(files.start_loop(&"welder_sizzle", creep), "on again")
	Events.enemy_died.emit(creep, HitInfo.make(10.0, HitInfo.KIND_MELEE))
	await frames(1)
	check_eq(files.looping(&"welder_sizzle"), 0, "47.7 the enemy dead: its loop ends")
	var other := _enemy(CREEP_SCENE, Vector3(-2.0, 0.0, 0.0))
	await frames(1)
	check(files.start_loop(&"welder_sizzle", other), "on another")
	other.queue_free()
	await frames(2)
	check_eq(files.looping(&"welder_sizzle"), 0, "gone with its enemy")
	check(not files.start_loop(&"no_such_sound", creep), "no file: no loop")
	return true


func test_the_marks_never_take_a_boss_s_voice() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	# The copy's blow (the bosses' group; the fist's files till its own).
	check(files.play(&"copy_hit", Vector3(5.0, 0.0, 0.0)), "control: a boss's sound")
	var boss_voice: int = files.last_played()["voice"]
	var marks := 0
	for i in 12:
		if files.play(&"spawn_mark", Vector3(float(i), 0.0, -3.0)):
			marks += 1
	check_eq(marks, 12, "the marks keep coming (their own group's oldest give way)")
	check_eq(files.playing(&"copy_hit"), 1, "47.7 §13.4: the boss's sound sounds on")
	check_eq(files.playing(&"spawn_mark"), SfxPlayer.GROUPS[&"marks"], "the marks within their own voices")
	check(files.last_played()["voice"] != boss_voice, "control: never its voice")
	# §13.4's per-sound limits stay inside the groups.
	var deaths := 0
	for i in 6:
		if files.play(&"creep_death", Vector3(float(i), 0.0, 4.0)):
			deaths += 1
	check_eq(deaths, 4, "§13.4 the creeps' deaths: 4 at once, as before")
	return true


func test_any_fist_on_intact_armour_rings_the_steel_alone() -> bool:
	# The loop's drum: its brutes wear armour (as test_sound's).
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	var audio := _director()
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_node(player)
	var brute := _enemy(BRUTE_SCENE, Vector3(-4.0, 0.0, 0.0))
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0))
	await frames(2)
	var armour := brute.guard_of(BruteArmor) as BruteArmor
	check(armour != null and armour.is_intact(), "control: the loop's brute is armoured")
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	check(strike != null, "control: the hero's strike")
	if strike == null:
		return true
	await frames(1)
	var files := audio.files
	var counts := func() -> Array: return [files.play_count(&"brute_armor_hit"), files.play_count(&"fist_hit"), files.play_count(&"strike_uncharged")]
	# The strong strike, uncharged, on the armour alone.
	var before: Array = counts.call()
	Events.enemy_hit.emit(brute, HitInfo.make(20.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 16.0, Strike.TAG))
	strike.struck.emit(1, 0, false, false)
	await frames(1)
	var after: Array = counts.call()
	check_eq([after[0] - before[0], after[1] - before[1], after[2] - before[2]], [1, 0, 0], "47.7 §13.8 uncharged on intact armour: the steel alone")
	# Charged, on the armour alone.
	await frames(2)
	before = counts.call()
	Events.enemy_hit.emit(brute, HitInfo.make(20.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 16.0, Strike.TAG))
	strike.struck.emit(1, 0, true, false)
	await frames(1)
	after = counts.call()
	check_eq([after[0] - before[0], after[1] - before[1]], [1, 0], "charged on intact armour: the steel alone")
	# Charged, on the creep: its fist's hit once.
	await frames(2)
	before = counts.call()
	Events.enemy_hit.emit(creep, HitInfo.make(20.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 16.0, Strike.TAG))
	strike.struck.emit(1, 0, true, false)
	await frames(1)
	after = counts.call()
	check_eq([after[0] - before[0], after[1] - before[1]], [0, 1], "no armour: the fist's hit, once")
	# A plain fist on the armour, and a machine's body knocks under a fist.
	await frames(2)
	before = counts.call()
	Events.enemy_hit.emit(brute, HitInfo.make(2.5, HitInfo.KIND_MELEE, player))
	await frames(1)
	after = counts.call()
	check_eq([after[0] - before[0], after[1] - before[1]], [1, 0], "a fist on the armour: the steel")
	return true


## §13.1 (the lead, for QA): the rising sounds named in one list - each a known id,
## every mark among them.
func test_the_rising_sounds_listed() -> bool:
	for id: StringName in SfxPlayer.ENEMY.RISING:
		check(not SfxPlayer.entry(id).is_empty(), "`%s`: a sound of the tables" % id)
	for id: StringName in SfxPlayer.ENEMY.SOUNDS:
		if SfxPlayer.ENEMY.SOUNDS[id][3] == SfxPlayer.ENEMY.MARKS:
			check(SfxPlayer.ENEMY.RISING.has(id), "the mark `%s` among the rising" % id)
	for id: StringName in [&"synth_shot", &"psy_breakdown", &"whistle", &"keys_flight"]:
		check(SfxPlayer.ENEMY.RISING.has(id), "`%s` rises" % id)
	return true
