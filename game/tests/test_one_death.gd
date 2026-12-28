## One body, one death (Health.apply_hit) in the game's own run: an elite finished by a fist whose blow a passive answers
## with one more («Запал», §8яяг) dies once - one container (§8б.7), one kill, of the blow that took the last of it;
## the hero felled and raised falls again.
extends "res://tests/qa/qa_base.gd"

const RUN_SEED := 12901
const KNOBS := {&"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"crit/chance": 0.0}
const LOADOUT: Array[StringName] = [&"arson", &"arson_fists"]
## The canister's flight and a tick of its fire.
const LANDED := 0.8
const PUNCHES := 12


## The hero in the open grey room with the canister and «Запал», his fists lit, out of the fire.
func _lit() -> void:
	await start_main(RUN_SEED, KNOBS)
	await stage()
	for enemy in waves.get_enemies():
		enemy.queue_free()
	await open_room()
	drum.drum.setup_augments(LOADOUT)
	Events.drum_changed.emit()


## His fists lit in his own fire, an elite before them that no fire touched, its shield off.
func _an_elite_at_his_fists() -> Enemy:
	var place := open_spot_near(arena.global_position, 2.0)
	place_player(place)
	aim(Vector3.FORWARD)
	# A body in the fight, or the drum is still.
	var far := spawn(&"creep", open_spot_near(place + Vector3(0.0, 0.0, 9.0), 1.0))
	far.health.set_max_hp(100000.0)
	effects.cast(&"arson")
	await game_seconds(LANDED)
	place_player(open_spot_near(place + Vector3.FORWARD * 5.0, 0.5))
	await physics_frames(20)
	place_player(place)
	var elite := spawn(&"creep", place + Vector3.FORWARD * 1.3, false, true)
	elite.health.set_max_hp(100000.0)
	return elite


## His punches till `elite` has lost anything (its shield takes the first).
func _punch(elite: Enemy) -> void:
	var from := elite.health.hp
	for _blow in PUNCHES:
		(player.get_node(^"WeaponMount/Fists") as Fists).try_swing()
		await game_seconds(0.5)
		if not is_instance_valid(elite) or elite.health.hp < from:
			return


func _deaths_of(id: int) -> Array[Dictionary]:
	return deaths.filter(func(row: Dictionary) -> bool: return row["id"] == id)


func test_an_elite_a_burning_fist_finishes_dies_once() -> bool:
	await _lit()
	var elite := await _an_elite_at_his_fists()
	var id := elite.get_instance_id()
	await _punch(elite)
	var burns := enemy_hits.filter(func(row: Dictionary) -> bool: return row["enemy"] == elite and row["tag"] == &"arson_fists")
	check(not burns.is_empty(), "control: «Запал» answered the fist on it")
	var kills := director.run.kills
	elite.health.hp = 1.0
	await _punch(elite)
	var died := _deaths_of(id)
	check_eq(died.size(), 1, "one death")
	if not died.is_empty():
		check_eq(died[0]["kind"], HitInfo.KIND_MELEE, "the fist's, not of the fire it lit")
	check_eq(director.run.kills - kills, 1, "one kill")
	check_eq(director.get_augment_pickups().size(), 1, "§8б.7 one container")
	await finish()
	return true


func test_the_hero_raised_falls_again() -> bool:
	await start_main(RUN_SEED, KNOBS)
	await stage()
	var falls := [0]
	player.health.died.connect(func(_hit: HitInfo) -> void: falls[0] += 1)
	player.revive.lives = 1
	for fall in 2:
		player.health.invulnerable = false
		player.health.apply_hit(HitInfo.make(100000.0, HitInfo.KIND_MELEE))
		await game_seconds(5.0)
		check_eq(falls[0], fall, "blow %d: %s" % [fall + 1, "his extra life" if fall == 0 else "he falls"])
	await finish()
	return true
