## Acceptance, rules §8л: the armour bought from the three - its steps full at the door, the order of
## damage, true damage, heals, a tier walked and the vents task (the shop's rows in test_qa_meta18).
extends "res://tests/qa/qa_meta.gd"

const VENT := "§8м-vent"
const KAMIKAZE := preload("res://enemies/kamikaze.tscn")
## «Защита» at three (§8л), «Демпфер» (§8б.16).
const GUARD_3 := 0.84
const DAMPER := 0.85
## True damage: the fall (§2.13); the kamikaze's blast (§7), a blow (the glitch's shock gone, §8яу.1).
const FALL := 25.0
const SOFT_FALL := 10.0
const BLAST := 30.0
## «Кулаки» 3 (§8л), «Карепин» a take.
const FISTS_3 := 0.20
const KAREPIN := 0.15
const SHELTER := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}

## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0})


## The record of the room now (RunLog).
func _room_record() -> Dictionary:
	var rooms: Array = (main.get(&"run_log") as RunLog).snapshot()["rooms"]
	return rooms[-1] if not rooms.is_empty() else {}


# --- 1, 6: the rows, the prices ------------------------------------------------------------

## 2: «Броня» 8 / 12 / 16 / 20 (§8яц.5); bought in the shelter it is full through the door; no
## armour with meta/enabled 0 or after the reset.
func test_the_armour_s_steps_full_at_the_door() -> bool:
	_fresh(2000)
	await start_shelter(18001, SHELTER)
	await physics_frames(10)
	check(director.in_basement(), "control: the run opens in the shelter")
	check_near(_max_armor(), 0.0, "§8м.2 nothing bought: no armour")
	check(_buy(&"armor"), "control: «Броня» bought in the shelter")
	check(await _out(), "control: through the door to room 1")
	check_near(_max_armor(), ARMOR_1, "§8м.2 with §8яц.5 «Броня» 1: 8")
	check_near(_armor(), ARMOR_1, "§8м.2 full at the shelter's door")
	for step in range(2, 5):
		await _bought(&"armor")
		await _refill()
		check_near(_max_armor(), _armor_total(step), "§8м.2 «Броня» %d: %.0f" % [step, _armor_total(step)])
	check(not _buy(&"armor"), "§8м.2 four steps, no fifth")
	MetaPerks.reset()
	await _lay()
	check_near(_max_armor(), 0.0, "§8м the reset: no armour")
	await finish()
	_fresh(0, {&"armor": 4})
	await _setup(18002, {&"meta/enabled": 0.0})
	check_near(_max_armor(), 0.0, "§8м meta/enabled 0: no armour though bought")
	await finish()
	_gone()
	return true


func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## E by the shelter's door: true when the tier's room 1 came within 3 s.
func _out() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	RunSteps.pick_chamber(director)
	var until := clock.now + 3.0
	while director.in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not director.in_basement() and int(director.run.room) == 1


## 2 (the armour before the scales): a blow - «Заслон» and «Панцирь» take it whole, then «Защита» and «Демпфер»,
## then the armour, then the health. «Броня» 1 (8, §8яц.5) and «Защита» 3: 8 -> 6.72 in the armour (1.28 left),
## 20 -> 16.8: 1.28 the armour, 15.52 the health; with «Демпфер» 10 -> 7.14; the kamikaze's blast a blow: the
## casing takes it, else 25.2 - 8, 17.2.
func test_the_order_of_damage() -> bool:
	_fresh(0, {&"armor": 1, &"guard": 3})
	await _setup(18010)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	check_near(_max_armor(), ARMOR_1, "control: «Броня» 1 laid")
	await _blow(8.0, source)
	check_near(_armor(), ARMOR_1 - 8.0 * GUARD_3, "§8м.2 «Защита» 3 before the armour: 8 x 0.84 = 6.72 in it, 1.28 left (not 0)", 0.01)
	check_near(player.health.hp, max_hp, "§8м.2 the health untouched while the armour holds")
	await _blow(20.0, source)
	check_near(_armor(), 0.0, "§8м.2 20 x 0.84 = 16.8: the armour's 1.28 gone", 0.01)
	check_near(player.health.hp, max_hp - (20.0 * GUARD_3 - (ARMOR_1 - 8.0 * GUARD_3)), "§8м.2 the rest 15.52 into the health (not 20 - 1.28 then x 0.84 = 15.72)", 0.01)
	player.health.hp = max_hp
	await _refill()
	Upgrades.apply({&"damper": 1})
	await _blow(10.0, source)
	check_near(_armor(), ARMOR_1 - 10.0 * GUARD_3 * DAMPER, "§8м.2 «Защита» 3 x «Демпфер» before the armour: 10 x 0.84 x 0.85 = 7.14", 0.01)
	Upgrades.clear()
	await _refill()
	player.set_casing(1)
	await _blow(8.0, source)
	check_eq(player.get_casing(), 0, "control: the casing's charge spent")
	check_near(_armor(), ARMOR_1, "§8м.2 «Панцирь» takes the blow whole: the armour untouched")
	check_near(player.health.hp, max_hp, "§8м.2 and the health")
	await game_seconds(0.8)
	player.set_screen(true)
	await _blow(8.0, source)
	check(not player.has_screen(), "control: «Заслон» spent")
	check_near(_armor(), ARMOR_1, "§8м.2 «Заслон» takes the blow whole: the armour untouched")
	await game_seconds(0.8)
	# The kamikaze's blast: a blow.
	player.set_casing(1)
	await _blast()
	check_eq(player.get_casing(), 0, "§8м.2 (7d3e70d) the kamikaze's blast a blow: «Панцирь» takes it")
	check_near(_armor(), ARMOR_1, "§8м.2 the armour untouched by it")
	await game_seconds(0.8)
	place_player(_centre)
	await physics_frames(2)
	await _blast()
	check_near(_armor(), 0.0, "§8м.2 the blast 30 x 0.84 = 25.2: the armour's 8", 0.01)
	check_near(player.health.hp, max_hp - (BLAST * GUARD_3 - ARMOR_1), "§8м.2 the rest 17.2 into the health («Защита» cuts the blast)", 0.01)
	kill(source)
	await finish()
	_gone()
	return true


## A kamikaze 2 m from the hero blows.
func _blast() -> void:
	var at := player.global_position + Vector3.RIGHT * 2.0
	var kamikaze := _placed(KAMIKAZE, at) as Kamikaze
	var until := clock.now + 1.5
	while not kamikaze.is_active() and clock.now < until:
		await physics_frames(1)
	kamikaze.global_position = at
	await physics_frames(1)
	kamikaze.blow()
	await physics_frames(2)


## 2: true damage - the fall (25) - into the armour, then the health, past «Защита» and
## «Панцирь»: «Броня» 1 (8), «Защита» 3: the fall 8 the armour, 17 the health (not 25 x 0.84 = 21: 13); the casing kept.
func test_true_damage_into_the_armour_past_the_scales() -> bool:
	_fresh(0, {&"armor": 1, &"guard": 3})
	await _setup(18020)
	await _refill()
	var max_hp := player.health.max_hp
	# §2.13 a fall 25; §8ят.2 10 in a soft room of tier 1 (the run's first rooms, this scene's).
	var fall := SOFT_FALL if director.room_info().soft else FALL
	player.call(&"_fall", arena)
	await physics_frames(2)
	check_near(_armor(), 0.0, "§8м.2 the fall into the armour: 8", 0.01)
	check_near(player.health.hp, max_hp - (fall - ARMOR_1), "§8м.2 the rest of the fall into the health: past «Защита» (x 0.84 would leave less)", 0.01)
	player.health.hp = max_hp
	await game_seconds(1.0)
	await _refill()
	player.set_casing(1)
	place_player(_centre)
	await physics_frames(2)
	player.call(&"_fall", arena)
	await physics_frames(2)
	check_eq(player.get_casing(), 1, "§8м.2 «Панцирь» does not take true damage")
	check_near(_armor(), 0.0, "§8м.2 the fall into the armour past the casing", 0.01)
	await finish()
	_gone()
	return true


## 2: a blow all in the armour is a blow - Events.player_hit, the i-frames after it
## (player/hurt_invuln 0.5 here), its push, the strong strike's windup broken off (§8в.1).
func test_a_blow_all_in_the_armour_is_a_blow() -> bool:
	_fresh(0, {&"armor": 2})
	await _setup(18030, {&"player/hurt_invuln": 0.5}, LOOP)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	var strike := _strike_node()
	check(strike != null, "control: the strong strike")
	await game_seconds(1.5)
	Input.action_press(&"grab")
	await physics_frames(2)
	Input.action_release(&"grab")
	check(strike != null and strike.is_winding_up(), "control: the strong strike winds up")
	var hits := player_hits.size()
	var at := player.global_position
	await _blow(5.0, source, Vector3.RIGHT, 6.0)
	check_near(_armor(), _armor_total(2) - 5.0, "control: the blow of 5 all in the armour of 12")
	check_near(player.health.hp, max_hp, "control: the health untouched")
	check_eq(player_hits.size() - hits, 1, "§8м.2 Events.player_hit for a blow all in the armour")
	check(strike != null and not strike.is_winding_up(), "§8м.2 it breaks the strike's windup off (§8в.1)")
	check(player.health.invulnerable, "§8м.2 the i-frames after it")
	await _blow(5.0, source)
	check_near(_armor(), _armor_total(2) - 5.0, "§8м.2 a second blow in the i-frames does nothing")
	await game_seconds(0.3)
	check(flat_distance(player.global_position, at) > 0.2, "§8м.2 its push: %.2f m" % flat_distance(player.global_position, at))
	kill(source)
	await finish()
	_gone()
	return true


## 2: any heal goes to the health only - the armour does not grow in the room either; the
## record of the room writes the armour's damage apart (armor_damage), damage_taken the
## health's, hits_taken both.
func test_heals_go_to_the_health_and_the_record_writes_the_armour_apart() -> bool:
	_fresh(0, {&"armor": 1})
	await _setup(18040)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	var record := _room_record()
	var armor_before := float(record.get("armor_damage", 0.0))
	var health_before := float(record.get("damage_taken", 0.0))
	var hits_before := int(record.get("hits_taken", 0))
	await _blow(10.0, source)
	await _blow(10.0, source)
	check_near(_armor(), 0.0, "control: the armour's 8 gone")
	check_near(player.health.hp, max_hp - (20.0 - ARMOR_1), "control: 12 into the health")
	record = _room_record()
	check(record.has("armor_damage"), "§8м.2 the room's record has armor_damage: %s" % [record.keys()])
	check_near(float(record.get("armor_damage", 0.0)) - armor_before, ARMOR_1, "§8м.2 the armour's damage 8 apart", 0.01)
	check_near(float(record.get("damage_taken", 0.0)) - health_before, 20.0 - ARMOR_1, "§8м.2 damage_taken the health's 12 only", 0.01)
	check_eq(int(record.get("hits_taken", 0)) - hits_before, 2, "§8м.2 hits_taken both blows")
	await _refill()
	await _blow(5.0, source)
	check_near(_armor(), ARMOR_1 - 5.0, "control: the armour 3")
	player.health.heal(4.0)
	check_near(player.health.hp, max_hp - (20.0 - ARMOR_1) + 4.0, "§8м.2 a heal: the health +4")
	check_near(_armor(), ARMOR_1 - 5.0, "§8м.2 the armour not healed")
	director.services.rooms.heal(10.0)
	await physics_frames(2)
	check_near(player.health.hp, max_hp, "§8м.2 the director's heal: the health to its most")
	check_near(_armor(), ARMOR_1 - 5.0, "§8м.2 the armour not healed, though the health is full")
	await game_seconds(3.0)
	check_near(_armor(), ARMOR_1 - 5.0, "§8м.2 nor grows in the room by itself: 3 s on")
	kill(source)
	await finish()
	_gone()
	return true


# --- «Сервопривод», «Пневмоудар», «Серия» -------------------------------------------------

## The open door on to the next room: at a fork `prefer`'s path when it is offered.
func _next_door(prefer: StringName = &"") -> Door:
	RunSteps.answer_finds(director)
	var ways: Array[Door] = []
	for door in arena.get_doors():
		if door.is_open() and [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS].has(door.kind):
			ways.append(door)
	for door in ways:
		if door.kind == prefer:
			return door
	if not ways.is_empty():
		return ways[0]
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST]:
		var door := door_of(kind)
		if door != null:
			return door
	return null


## 2, 5, 8: a tier walked to the boss with «Броня» 1, «Подпитка», «Кулаки» 3, «Сервопривод» 3,
## «Карепин» and «Палов» twice in the run: in every room the armour dented; full again only as a rest starts (§8яц.9);
## «Подпитка» counts every enemy down through the rooms; the boss's door writes the run's
## multiplier (1.30, 1.44, 1.87), the meta's (1.20, 1.18, 1.42) and all (1.50, 1.70, 2.55).
func test_a_tier_walked_the_armour_full_in_every_room_and_the_boss_s_door() -> bool:
	_fresh(0, {&"armor": 1, &"feed": 1, &"fists": 3, &"servo": 3})
	await start_main(18100, WALK)
	no_hit_stop()
	await physics_frames(3)
	for id: StringName in [&"karepin", &"karepin", &"reflex", &"reflex"]:
		director.grant_upgrade(id)
	var types: Array[String] = []
	var down := 0
	# §8яц.9: the armour restored in rest rooms only - as he left the room before.
	var left := _max_armor()
	for step in 30:
		var type := String(director.room_type())
		types.append(type)
		var full := step == 0 or type == "rest" or type == "rest_boss"
		check_near(_armor(), _max_armor() if full else left, "§8м.2 with §8яц.9 room %s (%s): %s" % [room_label(), type, "full at its start (the shelter's door, a rest)" if full else "not refilled, as he left the room before"])
		if type == "boss":
			break
		if director.state == RunDirector.State.FIGHT:
			var before := deaths.size()
			await clear_room(120.0)
			down += deaths.size() - before
			await physics_frames(5)
		check_eq(director.feed_kills(), down, "§8м.5 «Подпитка» counts through the rooms: %d down by %s" % [down, room_label()])
		var armor_before := _armor()
		await _blow(5.0)
		check_near(_armor(), maxf(armor_before - 5.0, 0.0), "control: the armour dented in %s" % room_label())
		left = _armor()
		await game_seconds(0.3)
		var door := _next_door()
		if door == null or not await walk_through(door.kind, 3.0):
			break
		await physics_frames(3)
	check(types.has("rest"), "control: the walk met a rest: %s" % [types])
	check(types.size() >= 2 and types[-1] == "boss" and types[-2] == "rest_boss", "control: the walk ended at the boss through the rest before her: %s" % [types])
	var tier: Dictionary = (main.get(&"run_log") as RunLog).snapshot().get("tier", {})
	var run_factors: Dictionary = tier.get("fists_at_boss", {})
	var meta_factors: Dictionary = tier.get("fists_at_boss_meta", {})
	var all: Dictionary = tier.get("fists_at_boss_all", {})
	var run_damage := 1.0 + 2.0 * KAREPIN
	var run_tempo := PALOV_2
	var meta_damage := 1.0 + FISTS_3
	var meta_tempo := 1.0 + 3.0 * SERVO
	_factors(run_factors, run_damage, run_tempo, "§8м.8 the run's: «Карепин» ур. 2 1.30, «Палов» ур. 2 1.37")
	_factors(meta_factors, meta_damage, meta_tempo, "§8м.8 the meta's: «Кулаки» 3 1.20, «Сервопривод» 3 1.18")
	_factors(all, 1.0 + FISTS_3 + 2.0 * KAREPIN, meta_tempo * run_tempo, "§8м.8 all: 1.50 x 1.61 = 2.42 (task 67: «Палов» ур. 2)")
	await finish()
	_gone()
	return true


func _factors(got: Dictionary, damage: float, tempo: float, label: String) -> void:
	check(not got.is_empty(), "%s: written" % label)
	check_near(float(got.get("damage", 0.0)), damage, "%s - damage %.2f" % [label, damage], 0.011)
	check_near(float(got.get("tempo", 0.0)), tempo, "%s - tempo %.3f" % [label, tempo], 0.011)
	check_near(float(got.get("product", 0.0)), damage * tempo, "%s - product %.3f" % [label, damage * tempo], 0.011)


## 2 (§8л.12): the vents' task «Пройди вентиляцию без урона» - damage to the armour is damage:
## a blow all in the armour in the run's first segment of the vents and the task stays
## undone; the next segment clean of it, done (a task once done is done for good, hence
## the blow in the first).
func test_the_vents_task_failed_by_the_armour() -> bool:
	_fresh(0, {&"armor": 1, &"notebook": 2})
	for id: StringName in [&"lesson_armor", &"lesson_cursed", &"lesson_psy40"]:
		MetaStore.add_task_done(id)
	var done: Array[StringName] = []
	var on_done := func(id: StringName, _text: String) -> void: done.append(id)
	Events.connect(&"teacher_task_done", on_done)
	await start_main(18110, WALK)
	no_hit_stop()
	await physics_frames(3)
	var active: Array = TeacherTasks.active_ids()
	check(active.has(&"drill_vent"), "control: the vents' task active: %s" % [active])
	# Each segment of the vents walked: [dented in it, the task done when it ended]. The run
	# may open on the vents' path (seed 18110 does): the first segment is judged too.
	var judged: Array = []
	var in_vent: bool = director.run.path == Tiers.VENT
	var dented := false
	var paths := [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS]
	for step in 40:
		var type := String(director.room_type())
		if type == "boss":
			break
		var fight := director.state == RunDirector.State.FIGHT
		if in_vent and judged.is_empty() and not dented and fight:
			await _blow(5.0)
			check_near(_armor(), ARMOR_1 - 5.0, "control: a blow all in the armour in the vents (%s)" % room_label())
			check_near(player.health.hp, player.health.max_hp, "control: the health untouched by it")
			dented = true
		if fight:
			await clear_room(120.0)
			await physics_frames(5)
		var door := _next_door(Door.KIND_VENT)
		if door == null:
			break
		var fork := paths.has(door.kind)
		if fork or type == "rest_boss":
			# A segment ends here: the vents' one is judged.
			if in_vent:
				judged.append([dented and judged.is_empty(), done.has(&"drill_vent")])
			in_vent = fork and door.kind == Door.KIND_VENT
		if not await walk_through(door.kind, 3.0):
			break
		await physics_frames(3)
	check(not judged.is_empty() and bool(judged[0][0]), "control: a segment of the vents walked with a blow in the armour: %s" % [judged])
	if not judged.is_empty():
		check(not bool(judged[0][1]), "§8м.2 a blow all in the armour in the vents: the task undone, the armour's damage is damage")
	if judged.size() >= 2:
		check(bool(judged[1][1]), "control: the next segment of the vents clean - the task done")
	else:
		pending("control: no second segment of the vents on seed 18110 (%s)" % [judged])
	Events.disconnect(&"teacher_task_done", on_done)
	await finish()
	_gone()
	return true


# --- 4: «Шлейф» ----------------------------------------------------------------------------
