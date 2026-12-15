## Rules §8ц.3 with the critic's §8ц.7 (task 21, idea 8, slice B): the house's
## guards, one test each - «Помеха»: never stunned; «Разрядник»: the discharge
## never jumps to them nor hurts; «Керогаз»: never burn; «Стриж»: the lunge's
## blow x0.5, never knocked; «Синтез Корчатова»: the blast x0.5; «Панцирь»:
## their blow goes through the casing. On house/guard_share of the creeps,
## shooters and shock-workers that come, a mark on the body and a grey ring.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_house_guards"
const AHEAD := Vector3(0.0, 0.0, -1.0)
const TOUGH := 1000.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"psychosis/start_accumulated": 0.0,
}

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _stage() -> void:
	# The game's own numbers: the loop's preset (its stun and lunge are the presets').
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumPresets.apply_numbers(DrumPresets.LOOP)
	DrumController.numbers_of = DrumPresets.LOOP
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_controller = DrumController.new()
	add_node(_controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(_controller, _player)


func _dummy(at: Vector3, guard: StringName = &"") -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	if guard != &"":
		HouseGuard.put(dummy, guard)
	add_node(dummy)
	dummy.health.set_max_hp(TOUGH)
	dummy.health.reset()
	return dummy


func _lost(dummy: Dummy) -> float:
	return dummy.health.max_hp - dummy.health.hp


func test_stun_screened_never_stunned() -> bool:
	_stage()
	var plain := _dummy(Vector3(-0.6, 0.0, -2.5))
	var screened := _dummy(Vector3(0.6, 0.0, -2.5), &"stun")
	_effects.cast(&"stun")
	check(plain.is_stunned(), "control: the plain one stunned")
	check(not screened.is_stunned(), "§8ц.3 screened implants: never stunned")
	return true


func test_chain_grounded_never_jumped_to_nor_hurt() -> bool:
	_stage()
	var line: Array[Dummy] = []
	for i in 4:
		line.append(_dummy(Vector3(0.0, 0.0, -5.0 - 3.0 * i), &"chain" if i == 1 else &""))
	_effects.cast(&"chain")
	check(_lost(line[0]) > 0.0, "control: the first struck")
	check_near(_lost(line[1]), 0.0, "§8ц.3 grounded: no harm")
	check(not line[1].is_stunned(), "nor stunned")
	check(_lost(line[2]) > 0.0, "the discharge goes past it to the next")
	return true


func test_arson_fireproof_never_burn() -> bool:
	_stage()
	# Rules §8яб.4 (task 23): the canister's pool at the aim, 5 m ahead, 4 m across.
	var plain := _dummy(Vector3(-0.4, 0.0, -5.0))
	var fireproof := _dummy(Vector3(0.4, 0.0, -5.0), &"arson")
	_effects.cast(&"arson")
	await seconds(2.0)
	check(_lost(plain) > 0.0, "control: the plain one burns")
	check_near(_lost(fireproof), 0.0, "§8ц.3 fireproof: never burn")
	check(not _effects.is_afterburning(fireproof), "nor burn on")
	return true


func test_lunge_steady_half_and_never_knocked() -> bool:
	_stage()
	var plain := _dummy(Vector3(0.0, 0.0, -5.0))
	_effects.cast(&"lunge")
	await seconds(1.0)
	var full := _lost(plain)
	check(full > 0.0, "control: the lunge's blow")
	plain.queue_free()
	_player.teleport(Vector3.ZERO)
	await physics_frames(3)
	var steady := _dummy(Vector3(0.0, 0.0, -5.0), &"lunge")
	var at := steady.global_position
	_effects.cast(&"lunge")
	await seconds(1.0)
	check_near(_lost(steady), full * 0.5, "§8ц.3 steady: x0.5", 0.5)
	check(Enemy.flat_distance(steady.global_position, at) < 0.3, "never knocked")
	return true


func test_heartburst_helmets_half_the_blast() -> bool:
	_stage()
	# Rules §8яб.2 (task 23): the core at the aim, 5 m ahead; its blast 1.5 s after
	# it lands, within 5 m of it.
	var plain := _dummy(Vector3(-1.0, 0.0, -5.0))
	var helmet := _dummy(Vector3(1.0, 0.0, -5.0), &"heartburst")
	_effects.cast(&"heartburst")
	await seconds(2.2)
	check(_lost(plain) > 0.0, "control: the blast")
	check_near(_lost(helmet), _lost(plain) * 0.5, "§8ц.3 helmets: x0.5", 0.5)
	return true


func test_casing_armour_piercing_goes_through_it() -> bool:
	_stage()
	var plain := _dummy(Vector3(0.0, 0.0, -3.0))
	var piercing := _dummy(Vector3(1.0, 0.0, -3.0), &"casing")
	await physics_frames(2)
	_player.set_casing(2)
	var hp := _player.health.hp
	_player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, plain))
	check_eq(_player.get_casing(), 1, "control: the casing takes a plain blow")
	check_near(_player.health.hp, hp, "and nothing hurts", 0.01)
	await seconds(0.6)
	_player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, piercing))
	check_eq(_player.get_casing(), 1, "§8ц.3 armour-piercing: the casing kept")
	check(_player.health.hp < hp, "its blow goes through: %.1f" % _player.health.hp)
	return true


func test_the_guard_on_a_share_of_the_creeps_with_its_mark_and_ring() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var arena := Arena.new()
	add_node(arena)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"house/guard_share", Tuning.Op.SET, 1.0)
	var waves := WaveDirector.new()
	add_node(waves)
	waves.house_guard = &"chain"
	var spawned: Array[Node3D] = []
	waves.enemy_spawned.connect(func(enemy: Node3D) -> void: spawned.append(enemy))
	var wave := WaveDef.new().add(CREEP_SCENE, 2).add(BRUTE_SCENE, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	waves.start([wave] as Array[WaveDef], arena, player, rng)
	await seconds(1.0)
	var creeps := spawned.filter(func(enemy: Node3D) -> bool: return enemy is Creep)
	var brutes := spawned.filter(func(enemy: Node3D) -> bool: return enemy is Brute)
	check_eq(creeps.size(), 2, "control: two creeps")
	for creep in creeps:
		check_eq(HouseGuard.of(creep), &"chain", "§8ц.3 guard_share 1: every creep")
		check(creep.find_child(HouseGuard.MARK_NAME, true, false) != null, "its mark on the body")
		check(creep.find_child(HouseGuard.RING_NAME, true, false) != null, "§8ц.7 the grey ring")
	for brute in brutes:
		check_eq(HouseGuard.of(brute), &"", "§8ц.3 not on a brute")
	waves.stop()
	Tuning.add_modifier(SOURCE, &"house/guard_share", Tuning.Op.SET, 0.0)
	spawned.clear()
	waves.start([wave] as Array[WaveDef], arena, player, rng)
	await seconds(1.0)
	for enemy in spawned:
		check_eq(HouseGuard.of(enemy), &"", "guard_share 0: none")
	waves.stop()
	return true


class GuardDirector:
	extends Node

	var guard: StringName = &""

	func house_guard() -> StringName:
		return guard


func test_the_guarded_module_s_card_a_grey_line() -> bool:
	var director := GuardDirector.new()
	add_node(director)
	director.guard = &"chain"
	var screen := InstallScreen.new()
	add_node(screen)
	screen.bind(director)
	screen.open(&"chain")
	var line := Strings.of(&"HOUSE_GUARD_CARD_CHAIN") % roundi(HouseMemory.tuned(&"house/guard_share") * 100.0)
	check(screen.get_text().contains(line), "§8ц.8 on the guarded module's card: «%s»" % line)
	check(line.contains("30"), "control: its share, 30 %%: %s" % line)
	screen.open(&"stun")
	check(not screen.get_text().contains(Strings.of(&"HOUSE_GUARD_CARD_CHAIN").get_slice("%", 0)), "not on another module's")
	director.guard = &""
	screen.open(&"chain")
	check(not screen.get_text().contains(line), "none with no guard")
	return true


func test_the_guarded_module_s_augment_card_a_grey_line_too() -> bool:
	Tuning.add_modifier(SOURCE, &"house/enabled", Tuning.Op.SET, 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_run({"paths": {}, "shots": {"chain": 20}})
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2902)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	add_node(scene)
	await physics_frames(4)
	var director: RunDirector = scene.get(&"director")
	check_eq(director.house_guard(), &"chain", "control: the run guards against the chain")
	var overlay: RunOverlay = scene.get(&"overlay")
	overlay.call(&"_on_augment_offered", [&"chain", &"stun"] as Array[StringName])
	var line := Strings.of(&"HOUSE_GUARD_CARD_CHAIN") % roundi(HouseMemory.tuned(&"house/guard_share") * 100.0)
	check(overlay.cards.get_text().contains(line), "§8ц.8 on the augment card of the guarded module: «%s»" % line)
	check_eq(overlay.cards.get_text().count(Strings.of(&"HOUSE_GUARD_CARD_CHAIN").get_slice("%", 0)), 1, "only on its card")
	HouseMemory.wipe()
	return true

