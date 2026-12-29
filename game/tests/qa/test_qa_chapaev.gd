## Acceptance, rules §8б.11 («Чапаев»): in the played run a body the hero sent flying strikes each of those by its way
## once a deed of his by the card's number, itself nothing from those it struck; a group of the orchestra and an antenna
## of the roof, flown by, take the card's number and no ram's.
extends "res://tests/qa/qa_chamber.gd"

const ShoveCards := preload("res://run/shove_cards.gd")
const BLOWS: Dictionary[int, float] = {1: 40.0, 3: 80.0}
const CROWD: Array[Vector3] = [
	Vector3(1.4, 0.0, 0.0), Vector3(2.6, 0.0, 0.0), Vector3(2.0, 0.0, 1.1), Vector3(2.0, 0.0, -1.1), Vector3(3.2, 0.0, 1.1),
]
## A push of the hero's that flies past the card's threshold (m/s), and its flight done (s).
const PUSH := 12.0
const FLOWN := 1.0
## Between the bodies of the flying one and the one it flies by: under the card's metre, no touch.
const BY := 0.6
const AT_THE_CONDUCTOR := {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0}
const ON_THE_ROOF := {&"run/tiers": 2.0, &"run/roof": 1.0, &"run/start_tier": 3.0, &"roof/intro": 0.0}


func _take(level: int) -> void:
	director.run.upgrades[ShoveCards.CHAPAEV] = level
	Upgrades.apply(director.run.upgrades)
	await physics_frames(2)


func _send(enemy: Enemy, way: Vector3) -> void:
	Events.player_swung.emit()
	enemy.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, way, PUSH))


## The wave of the drum by its key sends all five: a blow each, the next wave a blow more.
func test_a_heap_of_five_under_the_wave() -> bool:
	await _run(&"wave")
	for level: int in BLOWS:
		await _anew(&"wave", &"", 0, CROWD)
		await _take(level)
		var from := enemy_hits.size()
		await _fire(FLOWN)
		for i in _stood.size():
			check_eq(_blows(_stood[i], ShoveCards.CHAPAEV, from), [BLOWS[level]] as Array[float], "level %d, body %d: one blow" % [level, i])
	await finish()
	return true


## One sent into the four: a blow each to them, none of the card's to him.
func test_the_one_sent_takes_none_of_them() -> bool:
	await _run(&"wave")
	for level: int in BLOWS:
		await _anew(&"wave", &"", 0, CROWD)
		await _take(level)
		var from := enemy_hits.size()
		_send(_stood[0], Vector3.RIGHT)
		await game_seconds(FLOWN)
		check(_blows(_stood[0], ShoveCards.CHAPAEV, from).is_empty(), "level %d: the one sent - nothing: %s" % [level, _blows(_stood[0], ShoveCards.CHAPAEV, from)])
		for i in range(1, _stood.size()):
			check_eq(_blows(_stood[i], ShoveCards.CHAPAEV, from), [BLOWS[level]] as Array[float], "level %d, body %d: one blow" % [level, i])
	await finish()
	return true


## A creep sent along `way` by `body`, `side` m off its middle: what `body` took of it.
func _fly_by(body: Enemy, way: Vector3, off: Vector3) -> void:
	var from := enemy_hits.size()
	var before := body.health.hp
	var flyer := _bag(spawn(&"creep", body.global_position + off - way * 1.6))
	place_player(flyer.global_position - way * 2.0)
	await physics_frames(3)
	_send(flyer, way)
	await game_seconds(0.5)
	check_eq(_blows(body, ShoveCards.CHAPAEV, from), [BLOWS[1]] as Array[float], "flown by: the card's number once")
	check_near(before - body.health.hp, BLOWS[1], "and nothing of a ram", 0.5)
	flyer.free()


func test_a_group_of_the_orchestra_flown_by() -> bool:
	await start_main(12207, CALM.merged(AT_THE_CONDUCTOR, true))
	no_hit_stop()
	await past_the_entrance()
	player.health.invulnerable = true
	await _take(1)
	var met := false
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		var section := node as OrchestraSection
		if section == null or section.kind != &"strings":
			continue
		met = true
		await _fly_by(section, Vector3.BACK, Vector3(section.size.x * 0.5 + 0.4 + BY, 0.0, 0.0))
	check(met, "control: the strings play")
	await finish()
	return true


func test_an_antenna_of_the_roof_flown_by() -> bool:
	MetaStore.reach_tier(3)
	await start_main(12901, CALM.merged(ON_THE_ROOF, true))
	no_hit_stop()
	await physics_frames(5)
	RunSteps.answer_finds(director)
	var stairs: Node3D = director.basement_exit()
	check(stairs != null, "control: the stairs up")
	if stairs != null:
		var stand := stairs.global_position
		for door in arena.get_doors():
			if door.global_position.distance_to(stand) < 2.5:
				stand = door.get_entry_point() + door.global_basis.z * 0.8
				break
		place_player(Vector3(stand.x, 0.0, stand.z))
		await physics_frames(3)
		await tap(&"interact")
		await game_seconds(1.0)
		await room_built()
	player.health.invulnerable = true
	var until := clock.now + 5.0
	while director.house_core() == null and clock.now < until:
		await physics_frames(1)
	var core := director.house_core() as HouseCore
	check(core != null and not core.standing().is_empty(), "control: the antennas stand")
	if core != null and not core.standing().is_empty():
		await _take(1)
		var antenna := core.standing()[0] as RoofAntenna
		await _fly_by(antenna, Vector3.BACK, Vector3(antenna.body_radius + 0.4 + BY, 0.0, 0.0))
	await finish()
	return true
