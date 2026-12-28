## Acceptance, rules §8яяг: one chamber a run and its own passives in the played scene - the chamber is not
## given for anything of a choice; a new room, the pause, his death, a boss's new phase and the run's end with a shot of
## each chamber under way; the draws of 200 runs a chamber.
extends "res://tests/qa/qa_base.gd"

## Nobody hurts the hero: he stands where the case puts him. The enemies take all a case deals and live.
const CALM := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
const HERO := Vector3(-3.0, 0.0, 0.75)
const NUMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
## §8яяг.1, §8яяг.6.
const CHAMBERS: Array[StringName] = [&"wave", &"lunge", &"harpoon", &"rail", &"chain", &"arson"]
const COMMONS: Array[StringName] = [&"nozzle", &"counter", &"screen"]
const SHELVED: Array[StringName] = [&"vent", &"whisper", &"thorns", &"neverov_break"]
## All six of a chamber's own passives do not fit beside it: the five a case holds, by the chamber.
const HELD := 5
const RUNS := 200
## The choices after the first one a run of three tiers brings (the task's count: about six in all).
const LATER_CHOICES := 5
## The most of a chamber's own passives the choices bring (§8яяг.3).
const OWN_MOST := 3


## The run with `chamber` and `own` in its drum, in the grey room, one creep of great health `ahead` m before him.
func _run_with(run_seed: int, chamber: StringName, own: Array[StringName], ahead: float = 4.0, knobs: Dictionary = {}) -> Enemy:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await open_room()
	_put(chamber, own)
	place_player(HERO)
	var bag := await _bag(HERO + Vector3(ahead, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	return bag


func _put(chamber: StringName, own: Array[StringName]) -> void:
	if not drum.drum.module_ids().has(chamber):
		check(drum.drum.replace_start(maxi(drum.drum.shot_chamber(), 0), chamber), "control: «%s» in the drum" % chamber)
	for id in own:
		drum.install(drum.drum.module_ids().size(), id)
	Events.drum_changed.emit()


func _bag(at: Vector3) -> Enemy:
	var bag := spawn(&"creep", at)
	bag.health.max_hp = 100000.0
	bag.health.reset()
	var until := clock.now + 1.5
	while not bag.is_active() and clock.now < until:
		await physics_frames(1)
	return bag


static func _first(chamber: StringName, count: int = HELD) -> Array[StringName]:
	return ModuleDb.own_passives(chamber).slice(0, count)


# --- the chamber stays --------------------------------------------------------------------

## §8яяг.2, .4: after the first fight three of the chamber's own lie beside the reward; a full drum gives a passive for
## the taken one, never the chamber. The choice is once a run.
func test_a_full_drum_never_gives_the_chamber() -> bool:
	await start_main(12501, CALM)
	no_hit_stop()
	_put(&"rail", [&"nozzle", &"counter", &"screen", &"thorns", &"vent"] as Array[StringName])
	check_eq(drum.drum.module_ids().size(), 6, "control: the drum is full")
	await clear_room()
	var pick := _own_pick()
	check(pick != null, "§8яяг.4 the choice of the chamber's own lies after the first fight")
	if pick == null:
		await finish()
		return true
	place_player(pick.global_position + Vector3(0.0, 0.0, 0.6))
	await physics_frames(3)
	await tap(&"interact")
	await frames(20)
	var cards := overlay.screen(&"cards") as CardChoiceScreen
	check(cards.is_open(), "control: its cards are up")
	if cards.is_open():
		var ids := cards.cards().map(func(card: Dictionary) -> StringName: return StringName(str(card["id"])))
		check_eq(ids.size(), 3, "§8яяг.4 three cards")
		check(ids.all(func(id: StringName) -> bool: return String(id).begins_with("rail_")), "§8яяг.4 all three the chamber's own: %s" % [ids])
		await press_key(KEY_1)
		await frames(20)
		var circle := overlay.screen(&"chamber") as ChamberChoiceScreen
		check(circle.is_open(), "control: a full drum asks for a chamber")
		var allowed := circle.allowed() if circle.is_open() else ([] as Array[int])
		check(not allowed.has(drum.drum.module_ids().find(&"rail")), "§8яяг.2 the chamber itself is not among those to give: %s" % [allowed])
		check_eq(allowed.size(), 5, "every passive may go")
		if not allowed.is_empty():
			await press_key(NUMBER_KEYS[allowed[0]])
			await frames(20)
		check(drum.drum.module_ids().has(&"rail") and drum.drum.module_ids().has(ids[0]), "the chamber stays, the new one is in: %s" % [drum.drum.module_ids()])
	await finish()
	return true


func _own_pick() -> AugmentPickup:
	for pickup in director.services.rewards.get_augment_pickups():
		if pickup.own_of != ModuleDb.NONE:
			return pickup
	return null


# --- a shot under way ----------------------------------------------------------------------

## §8яяг with the pause: nothing of a shot goes on while the menu stands, and after it the shot ends as it would have.
func test_the_pause_holds_every_chamber_s_shot() -> bool:
	for chamber in CHAMBERS:
		var bag := await _run_with(12510, chamber, _first(chamber))
		await tap(&"drum_fire")
		await game_seconds(0.15)
		await press_key(KEY_ESCAPE)
		check(tree.paused, "control: %s: the pause" % chamber)
		var health := bag.health.hp
		var hero_at := player.global_position
		var left := drum.cooldown_left()
		var bag_at := bag.global_position
		await frames(150)
		check_near(bag.health.hp, health, "%s: nobody is hurt in the pause" % chamber, 0.001)
		check(player.global_position.distance_to(hero_at) < 0.001 and bag.global_position.distance_to(bag_at) < 0.001, "%s: nobody moves in the pause" % chamber)
		check_near(drum.cooldown_left(), left, "%s: the drum does not charge in the pause" % chamber, 0.001)
		await press_key(KEY_ESCAPE)
		check(not tree.paused, "control: %s: on again" % chamber)
		await game_seconds(6.0)
		check(bag.health.hp < bag.health.max_hp, "%s: the shot went through after the pause" % chamber)
		check(player.global_position.is_finite() and not player.is_launching(), "%s: the hero stands on the floor" % chamber)
		check(not player.health.invulnerable, "%s: he can be hurt again" % chamber)
		await finish()
	return true


## The hero falls 0.1 s into the shot: it does nothing more, and the next run begins with nothing of it.
func test_his_death_in_the_middle_of_a_shot() -> bool:
	for chamber in CHAMBERS:
		var bag := await _run_with(12520, chamber, _first(chamber))
		await tap(&"drum_fire")
		await game_seconds(0.1)
		var last := HitInfo.make(100000.0, HitInfo.KIND_MELEE, bag)
		last.true_damage = true
		player.health.invulnerable = false
		player.health.apply_hit(last)
		await physics_frames(2)
		check(player.health.is_dead(), "control: %s: he is dead" % chamber)
		var from := enemy_hits.size()
		await frames(120)
		var after := enemy_hits.slice(from).filter(func(hit: Dictionary) -> bool: return hit["kind"] == HitInfo.KIND_DRUM)
		check(after.is_empty(), "%s: the shot of the dead strikes nobody: %s" % [chamber, after])
		await reload(12521)
		check_eq(drum.drum.module_ids().size(), 1, "§8яяг.4 the new run after %s begins with one chamber: %s" % [chamber, drum.drum.module_ids()])
		check(not player.health.invulnerable, "%s: the new run's hero can be hurt" % chamber)
		check(not Tuning.has_modifiers(&"fists/damage_scale"), "%s: nothing left on his fists" % chamber)
		await finish()
	return true


## The door taken with a shot under way (its times made long, so that what is left would be seen): in the new room no
## pool, no beam, nobody struck by it, and F does not fly him back.
func test_a_new_room_ends_every_shot() -> bool:
	var long := {
		&"module/arson/sec": 30.0, &"lunge_ticket/sec": 30.0, &"wave_ring/after": 6.0,
		&"lunge_fists/sec": 30.0, &"arson_fists/sec": 30.0, &"chain_fists/sec": 30.0, &"lunge_guard/sec": 30.0,
	}
	for chamber in CHAMBERS:
		await start_main(12530, CALM.merged(long, true))
		no_hit_stop()
		_put(chamber, _first(chamber))
		await game_seconds(1.5)
		_aim_at_the_nearest()
		await tap(&"drum_fire")
		check(fired.size() == 1, "control: %s: the shot went off" % chamber)
		await game_seconds(0.8)
		await clear_room()
		check(chamber != &"arson" or not main.find_children("FirePool*", "", true, false).is_empty(), "control: the pool burns on in the cleared room")
		check(await walk_through(next_door()), "control: %s: the next room" % chamber)
		check(main.find_children("FirePool*", "", true, false).is_empty() and main.find_children("RailStanding*", "", true, false).is_empty(), "%s: no pool, no beam in the new room" % chamber)
		drum.start_cooldown(20.0)
		var from := enemy_hits.size()
		var at := player.global_position
		await tap(&"drum_fire")
		await game_seconds(0.1)
		check(not player.is_launching() and player.global_position.distance_to(at) < 1.0, "%s: F does not take him back to the last room" % chamber)
		await game_seconds(3.0)
		var old := enemy_hits.slice(from).filter(func(hit: Dictionary) -> bool: return hit["kind"] == HitInfo.KIND_DRUM)
		check(old.is_empty(), "%s: nobody is struck in the new room by the old shot: %s" % [chamber, old])
		await finish()
	return true


func _aim_at_the_nearest() -> void:
	var nearest := Vector3.INF
	for enemy in waves.get_enemies():
		var at := (enemy as Node3D).global_position
		if at.distance_to(player.global_position) < nearest.distance_to(player.global_position):
			nearest = at
	aim_at(nearest if nearest.is_finite() else Vector3.ZERO)


# --- a boss --------------------------------------------------------------------------------

## §7а with §8яяг: Трёхликая crosses into her next phase under a shot of each chamber: one phase at a time, a stun of the
## chamber's own never holds her, and she fights on.
func test_a_boss_changes_her_phase_under_a_shot() -> bool:
	for chamber in CHAMBERS:
		await start_main(12540, CALM.merged({&"player/max_hp": 100000.0}, true))
		no_hit_stop()
		await stage()
		_put(chamber, _first(chamber))
		place_player(HERO)
		var boss: Boss = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
		boss.setup(player, arena.nav)
		boss.position = HERO + Vector3(5.0, 0.0, 0.0)
		waves.add_child(boss)
		waves.track(boss)
		var phases: Array[int] = []
		boss.phase_changed.connect(func(phase: int) -> void: phases.append(phase))
		var until := clock.now + 5.0
		while clock.now < until and (not boss.is_active() or boss.is_glitching()):
			await physics_frames(1)
		var edge := boss.health.max_hp * 0.75
		boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - edge - 5.0, HitInfo.KIND_MELEE, player))
		await physics_frames(2)
		aim_at(boss.global_position)
		var before := boss.health.hp
		await tap(&"drum_fire")
		await game_seconds(6.0)
		check(is_instance_valid(boss) and not boss.health.is_dead(), "%s: she stands" % chamber)
		check(boss.health.hp < before, "%s: the shot hurt her (%.0f of %.0f)" % [chamber, boss.health.hp, before])
		check(before - boss.health.hp < boss.health.max_hp * 0.2, "%s: one shot takes less than a fifth of her: %.0f" % [chamber, before - boss.health.hp])
		check(phases.size() <= 1, "%s: one phase at a time: %s" % [chamber, phases])
		check(not boss.is_stunned(), "%s: she is not held" % chamber)
		await finish()
	return true


# --- the choices -----------------------------------------------------------------------------

## §8яяг.2-6 over 200 runs a chamber: the first choice all own, one own place after - its level or a common passive with
## three of its own held (`aug/own_most`) -, nothing that fires, none of the shelved, no «Дублёр» with «Стриж», no
## other chamber's passive.
func test_the_choices_of_two_hundred_runs() -> bool:
	# The levels open: a run of a new game's first stage has no card of a level.
	knob(&"meta/unlock_stage", 4.0)
	for chamber in CHAMBERS:
		var wrong := PackedStringArray()
		for run_index in RUNS:
			wrong.append_array(_choices_of_a_run(chamber, run_index))
		check(wrong.is_empty(), "§8яяг «%s»: %d wrong choices, the first: %s" % [chamber, wrong.size(), ", ".join(wrong.slice(0, 3))])
	unknob(&"meta/unlock_stage")
	return true


func _choices_of_a_run(chamber: StringName, run_index: int) -> PackedStringArray:
	var out := PackedStringArray()
	var run := RunState.start(run_index + 1)
	var rng := run.rng(RunState.STREAM_AUGMENT)
	var held := Drum.new()
	var layout: Array[StringName] = [chamber]
	while layout.size() < Drum.CHAMBERS:
		layout.append(Drum.EMPTY)
	held.setup_augments(layout)
	var mine := String(chamber) + "_"
	var first := AugmentDraw.own(held, rng)
	if first.size() != 3 or not first.all(func(id: StringName) -> bool: return String(id).begins_with(mine)):
		out.append("run %d first %s" % [run_index, first])
	if first.is_empty():
		return out
	held.install(1, first[rng.randi_range(0, first.size() - 1)])
	for turn in LATER_CHOICES:
		var ids := AugmentDraw.offer(held, rng)
		var full := held.module_ids().filter(func(id: StringName) -> bool: return String(id).begins_with(mine)).size() >= OWN_MOST
		var places := 0 if full and held.level_of(chamber) >= 3 else 1
		# The common ones are few: a place of theirs with none left is the chamber's own too.
		var common := COMMONS.filter(func(id: StringName) -> bool: return held.level_of(id) < 3).size()
		places = maxi(places, 3 - common)
		var own := ids.filter(func(id: StringName) -> bool: return id == chamber or String(id).begins_with(mine))
		var rest := ids.filter(func(id: StringName) -> bool: return not own.has(id))
		if ids.size() != 3 or own.size() != places or (full and own.any(func(id: StringName) -> bool: return id != chamber)) or not rest.all(COMMONS.has):
			out.append("run %d turn %d %s" % [run_index, turn, ids])
		var taken := ids[rng.randi_range(0, ids.size() - 1)]
		if held.module_ids().has(taken):
			held.raise_level(taken, 3)
		elif held.has_empty():
			held.install(held.module_ids().size(), taken)
	return out
