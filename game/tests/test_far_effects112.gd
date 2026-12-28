## The long-range ones and the screen (rules §8яу.19, §8яу.32, §8яб.3) as module effects (docs/engineering.md §14 П5):
## «Белый шум» is its row's script and strikes every enemy on screen through its shot; a screen's discharge sounds once
## and does nothing with its hero gone; the look the long-range two share is a property of their rows (П4).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const KEY := &"mod/white_noise_damage"

var _player: Player
var _effects: ModuleEffects


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(null, _player)


func _dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 1000.0
	dummy.health.reset()
	return dummy


func _camera() -> void:
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_node(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 10.0), Vector3.ZERO)
	camera.current = true


func test_white_noise_is_its_row_s_effect_its_knob_kept_there() -> bool:
	var def := ModuleDb.get_def(&"white_noise")
	check(def != null and not def.effect.is_empty(), "§8яу.19 «Белый шум»'s row names its effect's script")
	var effect := ModuleEffect.of(&"white_noise")
	check(effect != null and effect.tuning.has(KEY), "its discharge's damage is its effect's knob")
	check(not ModuleEffects.TUNING.has(KEY), "and no longer the hero's effects' (one default, one place)")
	check(not is_nan(ModuleEffect.default_of(KEY)), "its default found where the effect keeps it")
	return true


func test_white_noise_strikes_everyone_in_the_frame_with_no_push_and_sounds_once() -> bool:
	_stage()
	_camera()
	var seen := _dummy(Vector3(3.0, 0.0, -2.0))
	var seen_far := _dummy(Vector3(-6.0, 0.0, 2.0))
	var off := _dummy(Vector3(0.0, 0.0, 60.0))
	var tags: Array[StringName] = []
	var on_hit := func(_enemy: Node3D, hit: HitInfo) -> void: tags.append(hit.tag)
	Events.enemy_hit.connect(on_hit)
	await physics_frames(3)
	var sounded := [0]
	_effects.screen_discharged.connect(func() -> void: sounded[0] += 1)
	_effects.cast(&"white_noise")
	await physics_frames(1)
	Events.enemy_hit.disconnect(on_hit)
	var damage := Tuning.f(KEY, ModuleEffect.default_of(KEY))
	for enemy: Dummy in [seen, seen_far]:
		check_near(enemy.health.max_hp - enemy.health.hp, damage, "§8яу.19 every enemy on screen: its damage", 0.01)
		check(enemy.knockback_velocity().length() < 0.01, "§8яб.3 no push")
	check_near(off.health.hp, off.health.max_hp, "§8яб.3 none off the frame")
	check_eq(tags, [&"white_noise", &"white_noise"] as Array[StringName], "its blows tagged by its module")
	check_eq(sounded[0], 1, "§8яу.19 its discharge sounded once (the cursed shot's)")
	return true


func test_a_discharge_with_its_hero_dead_does_nothing() -> bool:
	_stage()
	var enemy := _dummy(Vector3(1.0, 0.0, -2.0))
	await physics_frames(3)
	var sounded := [0]
	_effects.screen_discharged.connect(func() -> void: sounded[0] += 1)
	_player.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	check(_player.health.is_dead(), "control: the hero is dead")
	_effects.discharge_screen(40.0, &"discharge")
	await physics_frames(1)
	check_near(enemy.health.hp, enemy.health.max_hp, "no blow from a dead hero's discharge")
	check_eq(sounded[0], 0, "and no sound")
	return true


func test_the_long_range_look_is_a_property_of_their_rows() -> bool:
	var with_look: Array[StringName] = []
	for id in ModuleDb.module_ids():
		if ModuleDb.get_def(id).reach_look:
			with_look.append(id)
	# By their letters: a StringName sorts by its place in memory.
	with_look.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	check_eq(with_look, [&"harpoon", &"rail"] as Array[StringName], "§8яу.32 the long-range two share the amber look")
	return true
