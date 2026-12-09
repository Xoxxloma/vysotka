## Acceptance, rules 8yam.10 (task 31, «Русская рулетка», from tier 2; game-developer's f7ba05f):
##   - the drum reloads twice as fast (decree/roulette_reload 0.5 of the time); the fists' blows (the series and
##     the strong blow) half as strong (decree/roulette_fists 0.5); the throws and the dash's strike as ever;
##   - each shot a chamber drawn at random: the active ones and the cursed one (if open); never an empty or a
##     sealed one; a passive drawn - a misfire as ever; the cursed one's weight decree/roulette_cursed_weight 1
##     (2 - «рулетка на максимум»).
## By F1 (decree/force 5) in tier 2's first fighting room, kept in its fight by a creep standing in its corner.
## The knobs' values against their bases (the decree's modifiers); a punch on a creep by the keys; the draw
## asked 400 times as the drum asks it before a shot (DrumController.draw(drum, rng), game-developer's):
## never empty, the cursed one only open, its share by its weight - 1, then 2.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"decree/roulette_cursed_weight\":"
const HALF := 0.5
const DRAWS := 400
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"decree/force": 5.0, &"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
	&"creep/hp": 100000.0,
}

var _keeper: Enemy


func test_the_roulette_halves_the_fists_and_draws_the_chamber() -> bool:
	if not awaits_text(MARK, "rules 8ям.10: «Русская рулетка»"):
		return true
	var roulette: Object = await _to_the_decree(&"roulette", 31001)
	if roulette == null:
		await finish()
		return true
	# The knobs under it against their bases.
	for row: Array in [[&"drum/cooldown", HALF, "the drum reloads twice as fast"], [&"fists/damage", HALF, "the fists' series half as strong"],
			[&"fists/finisher_damage", HALF, "the series' last blow half as strong"], [&"throw/damage", 1.0, "the throw as ever"]]:
		var key: StringName = row[0]
		if not Tuning.has_key(key):
			check(false, "control: the game has read %s" % key)
			continue
		var base := Tuning.base(key, 0.0)
		check(base > 0.0 and absf(game_knob(key) / base - float(row[1])) <= 0.001, "§8ям.10 %s: %s x%.1f (%.2f of %.2f)" % [row[2], key, float(row[1]), game_knob(key), base])
	# A punch by the keys on a creep in front of him: half of the fists' 10.
	var at := player.global_position + Vector3(0.0, 0.0, -1.2)
	var target := spawn(&"creep", at)
	aim(Vector3.FORWARD)
	await physics_frames(3)
	var before := enemy_hits.size()
	await tap(&"punch")
	await physics_frames(10)
	var dealt := -1.0
	for n in range(before, enemy_hits.size()):
		if enemy_hits[n]["enemy"] == target:
			dealt = float(enemy_hits[n]["amount"])
			break
	check_near(dealt, 10.0 * HALF, "§8ям.10 a punch half as strong: 5 of the fists' 10", 0.01)
	# The draw as the drum asks it.
	check(drum != null and drum.draw.is_valid(), "§8ям.10 a shot's chamber drawn (the drum's draw set)")
	if drum != null and drum.draw.is_valid():
		# As the room found it (the cursed one empty at a run's start: an empty chamber, never drawn), then with
		# a glitch loaded in it (open and charged: drawn by its weight) - the lead after the step-1 red.
		var inner: Drum = drum.drum
		for loaded_glitch: bool in [false, true]:
			if loaded_glitch:
				if inner.sealed:
					check(false, "control: the cursed chamber unsealed for its weight's draws")
					break
				inner.load_glitch()
			check_eq(inner.glitch_loaded, loaded_glitch, "control: the cursed chamber %s" % ("charged" if loaded_glitch else "empty"))
			for weight: float in [1.0, 2.0]:
				knob(&"decree/roulette_cursed_weight", weight)
				_check_draws(weight)
		unknob(&"decree/roulette_cursed_weight")
	await finish()
	return true


## DRAWS draws: never an empty chamber; the cursed one only when it is open (loaded, not sealed); its share
## weight / (the loaded chambers + weight).
func _check_draws(weight: float) -> void:
	var inner: Drum = drum.drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 31010 + int(weight)
	var black := inner.black_chamber()
	var open := inner.glitch_loaded and not inner.sealed
	var loaded := 0
	for chamber in inner.chamber_count():
		if chamber != black and not inner.is_empty_chamber(chamber):
			loaded += 1
	var empties := 0
	var cursed := 0
	for n in DRAWS:
		var chamber := int(drum.draw.call(inner, rng))
		if chamber == black:
			cursed += 1
		elif chamber < 0 or chamber >= inner.chamber_count() or inner.is_empty_chamber(chamber):
			empties += 1
	check(empties == 0, "§8ям.10 (weight %.0f) never an empty chamber: %d of %d" % [weight, empties, DRAWS])
	if not open:
		check(cursed == 0, "§8ям.10 (weight %.0f) the cursed chamber not open - never drawn: %d" % [weight, cursed])
	else:
		var want := weight / (float(loaded) + weight)
		var share := float(cursed) / float(DRAWS)
		check(absf(share - want) <= 0.06, "§8ям.10 the cursed one's weight %.0f: %.2f of the draws (%d loaded: %.2f)" % [weight, share, loaded, want])
	print("NOTE §8ям.10 weight %.0f: %d loaded, cursed open %s, drawn %d of %d" % [weight, loaded, open, cursed, DRAWS])


## Tier 2 with decree/force: up the stairs, to the first room `id` takes, the room quiet but its fight on (a
## creep standing in a far corner, the rest killed, no more waves); the decree, or null.
func _to_the_decree(id: StringName, run_seed: int) -> Object:
	MetaStore.reach_tier(2)
	await start_main(run_seed, KNOBS)
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	_note("started")
	if int(director.run.room) == 0:
		await _up_the_stairs()
	for step in 5:
		_note("step %d" % step)
		if StringName(director.call(&"decree_id")) == id or tree.paused:
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	_note("at the decree")
	check_eq(StringName(director.call(&"decree_id")), id, "control: %s in a fighting room of tier 2 (room %d)" % [id, int(director.run.room)])
	var decree: Object = director.call(&"decree")
	if decree == null:
		return null
	var size: Vector2 = arena.layout.size
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := arena.to_global(Vector3(corner.x * (size.x / 2.0 - 1.5), 0.0, corner.y * (size.y / 2.0 - 1.5)))
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6):
			_keeper = spawn(&"creep", at)
			break
	waves.stop()
	for enemy in waves.get_enemies():
		if enemy != _keeper:
			kill(enemy)
	await physics_frames(5)
	place_player(arena.to_global(Vector3(arena.layout.player_spawn.x, 0.0, arena.layout.player_spawn.y)))
	await physics_frames(3)
	return decree


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until and not tree.paused:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## Where the way to the decree is (the check's log): the room, its type, decree, the director's state, a pause.
func _note(what: String) -> void:
	print("NOTE %s %s: room %s %s, decree %s, state %d, paused %s, t %.1f" % [get_script().resource_path.get_file(), what, room_label(), director.call(&"room_type") if director != null else "?", director.call(&"decree_id") if director != null else "?", int(director.state) if director != null else -1, tree.paused, clock.now if clock != null else -1.0])
