## Rules §8яу.32 (task 50: «Свой звук у каждой»), §13.3-5: the long-range chambers'
## own sounds. «Гиперболоид» (`rail`) shoots `rail_shot`, «Гарпун» (`harpoon`)
## `harpoon_shot` - not the chain's and the lunge's they borrowed; as the hook bites
## and pulls, `harpoon_pull` (its cable taut and reeled in), once a pull and never
## with nobody pulled (a miss; one no core draws). All three are a drum's shots: the
## shots' class (-19, the fight's), the others dip under them, the pull not under
## its own shot.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_reach_sound50"
const OWN: Array[StringName] = [&"rail_shot", &"harpoon_shot", &"harpoon_pull"]

var _player: Player
var _effects: ModuleEffects


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _director() -> AudioDirector:
	return add_node(AudioDirector.new()) as AudioDirector


## The hero with his drum's effects, aiming AHEAD (test_reach50's stage).
func _stage() -> void:
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var controller := DrumController.new()
	add_node(controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(controller, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	controller.setup(rng)
	controller.combat_active = true


func _enemy(at: Vector3, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


func test_each_shoots_its_own_sound() -> bool:
	var audio := _director()
	await frames(2)
	var files := audio.files
	for row: Array in [[&"rail", &"rail_shot", &"bolt_shot"], [&"harpoon", &"harpoon_shot", &"lunge_shot"]]:
		var own := files.play_count(row[1])
		var borrowed := files.play_count(row[2])
		Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": row[0]})
		await frames(1)
		check_eq(files.play_count(row[1]), own + 1, "§8яу.32 `%s` shoots its own `%s`" % [row[0], row[1]])
		check_eq(files.play_count(row[2]), borrowed, "and not `%s` it borrowed" % row[2])
		# «Дублёр»'s or «Рикошет»'s repeat: the same sound again.
		Events.module_echoed.emit(row[0])
		await frames(1)
		check_eq(files.play_count(row[1]), own + 2, "its echo: `%s` again" % row[1])
	return true


func test_their_files_at_the_shots_level() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	var table := SfxPlayer.LEVEL_TABLE
	for id in OWN:
		check(files.streams_of(id).size() >= 2, "§13.3 `%s` has variants (%d files)" % [id, files.streams_of(id).size()])
		check_near(float(table.TARGET.get(id, 0.0)), float(table.TARGET[&"bolt_shot"]), "§13.4 `%s`: a drum's shot's class, as «Разрядник»'s" % id, 0.01)
		check(table.FIGHT.has(id), "§13.4 (49.P1) `%s` a fight's sound" % id)
		check_near(files.level(id), float(table.LEVELS.get(id, -1.0)), "its `sfx/%s` knob's default the table's" % id, 0.0001)
		# levels.py: a file needing more than +6 dB is one to look at, not a level to set.
		check(files.level(id) < db_to_linear(6.0) - 0.01, "§13.4 `%s` not a quiet file brought up to the +6 dB cap (%.3f)" % [id, files.level(id)])
	return true


## §13.5: the others dip under a shot of the drum - under each of these too; the
## hook's pull, a part of its shot, is not dipped by the shot before it.
func test_the_others_dip_under_them_and_the_pull_does_not() -> bool:
	var files := _director().files
	await frames(1)
	for id in OWN:
		check(files.play(id), "`%s` plays" % id)
		check(files.play(&"creep_death", Vector3(2.0, 0.0, 0.0)), "control: an enemy's sound after it")
		var other: Dictionary = files.last_played()
		check_near(float(files.voice(other["voice"]).get(&"volume_db")), float(other["db"]) + files.tune(&"audio/drum_duck_db"), "§13.5 it dips under `%s`" % id, 0.01)
		await seconds(files.tune(&"audio/drum_duck_sec") + 0.1)
	check(files.play(&"harpoon_shot"), "the hook's shot")
	check(files.play(&"harpoon_pull"), "its pull within the shot's dip")
	var pull: Dictionary = files.last_played()
	check_eq(pull["id"], &"harpoon_pull", "control: the pull the last played")
	check_near(float(files.voice(pull["voice"]).get(&"volume_db")), float(pull["db"]), "the pull is not dipped under its own shot", 0.01)
	return true


func test_the_pull_sounds_as_the_hook_bites() -> bool:
	var audio := _director()
	_stage()
	_enemy(Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	var files := audio.files
	var pulls := files.play_count(&"harpoon_pull")
	_effects.cast(&"harpoon")
	await physics_frames(2)
	check_eq(files.play_count(&"harpoon_pull"), pulls, "§8яу.32 the hook still flies: no pull yet")
	await seconds(0.3)
	check_eq(files.play_count(&"harpoon_pull"), pulls + 1, "§8яу.32 the hook bit and pulls: its cable's sound")
	await seconds(0.8)
	check_eq(files.play_count(&"harpoon_pull"), pulls + 1, "once a pull")
	return true


func test_no_pull_sound_with_nobody_pulled() -> bool:
	var audio := _director()
	_stage()
	await physics_frames(2)
	var files := audio.files
	var pulls := files.play_count(&"harpoon_pull")
	_effects.cast(&"harpoon")
	await seconds(0.6)
	check_eq(files.play_count(&"harpoon_pull"), pulls, "§8яу.32 a miss: no pull, no sound of one")
	# One no core draws: the hook's damage, and it stays where it is.
	var fused := _enemy(Vector3(5.0, 0.0, -2.0), FUSED_SCENE)
	_player.set_aim_override(Vector3(5.0, 0.0, -2.0).normalized())
	await physics_frames(2)
	_effects.cast(&"harpoon")
	await seconds(0.4)
	check_near(fused.health.max_hp - fused.health.hp, 30.0, "control: the hook bit the fused")
	check_eq(files.play_count(&"harpoon_pull"), pulls, "§8яу.32 the fused is not pulled: no sound of a pull")
	return true
