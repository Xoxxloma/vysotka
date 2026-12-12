## Acceptance, rules 8yam.10 (task 31, «Русская рулетка», from tier 2; game-developer's f7ba05f):
##   - the drum reloads twice as fast (decree/roulette_reload 0.5 of the time); the fists' blows (the series and
##     the strong blow) half as strong (decree/roulette_fists 0.5); the throws and the dash's strike as ever;
##   - each shot a chamber drawn at random: the active ones; never an empty one; never a passive one (38.2, the
##     author 10 Dec, question 50: «только стреляющие»); §8яу.1 (task 50): an overclocked one's weight
##     decree/roulette_overclock_weight 1 (2 - «рулетка на максимум»), in place of the cursed one's.
## By F1 (decree/force at the roulette's place in the game's order: 5, 4 since 8yap.1) in tier 2's first fighting room, kept in its fight by a creep standing in its corner.
## The knobs' values against their bases (the decree's modifiers); a punch on a creep by the keys; the draw
## asked 400 times as the drum asks it before a shot (DrumController.draw(drum, rng), game-developer's):
## never empty (no module - the old drum's empty module chambers too), never passive, an overclocked one's share
## among the firing ones by its weight - 1, then 2 (§8яу.1; game-developer's 38.2 patch, r38c).
extends "res://tests/qa/qa_base.gd"

const HALF := 0.5
const DRAWS := 400
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"psychosis/bonus_max": 0.0, &"decree/force": 5.0, &"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
	&"creep/hp": 100000.0,
}

var _keeper: Enemy


func test_the_roulette_halves_the_fists_and_draws_the_chamber() -> bool:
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
		# As the room found it (none overclocked), then with an active overclocked (§8яу.1: drawn by its weight).
		var inner: Drum = drum.drum
		# A passive put into an empty module chamber (38.2: never drawn - the room's drum has none of its own).
		var passive_at := -1
		for chamber in inner.chamber_count():
			if passive_at < 0 and inner.module_at(chamber) == ModuleDb.NONE:
				passive_at = chamber
		if passive_at >= 0 and not ModuleDb.passive_ids().is_empty():
			drum.install(passive_at, ModuleDb.passive_ids()[0])
		check(passive_at >= 0 and inner.is_passive_chamber(passive_at), "control: a passive in an empty chamber for 38.2's draws")
		for hot: bool in [false, true]:
			if hot:
				var active := -1
				for chamber in inner.chamber_count():
					if active < 0 and inner.module_at(chamber) != ModuleDb.NONE and not inner.is_passive_chamber(chamber) \
							and not ModuleDb.is_trophy(inner.module_at(chamber)):
						active = chamber
				check(active >= 0 and inner.overclock(inner.module_at(active)), "control: an active chamber overclocked for its weight's draws")
			for weight: float in [1.0, 2.0]:
				knob(&"decree/roulette_overclock_weight", weight)
				_check_draws(weight)
		check_near(Tuning.default_of(&"decree/roulette_overclock_weight"), 1.0, "§8яу.1 decree/roulette_overclock_weight 1", 0.0001)
		unknob(&"decree/roulette_overclock_weight")
	await finish()
	return true


## DRAWS draws: never an empty chamber, never a passive one; an overclocked one's share weight / (the other
## firing chambers + weight); with none overclocked the weight changes nothing.
## Task 33.9 (docs/tasks/33_playtest_9dec.md, the author on build task-31: «постановление заметнее»): on «Русская
## рулетка» over the hero the decree's drum sign with a big «?», amber and bright all the fight - while the drum
## recharges too (not only at a shot); a shot's drawn chamber shown as before, then the sign again. Read off
## game-developer-3's ChamberMark.shown ({visible, text, sign, color, bright}); PENDING till it carries the sign.
func test_the_roulette_s_sign_over_him_all_the_fight() -> bool:
	# The mark over him is the drum's loop's (ChamberMark: «shown in a fight of the drum's loop only»).
	var roulette: Object = await _to_the_decree(&"roulette", 31002, {&"drum/preset": 7.0})
	if roulette == null:
		await finish()
		return true
	# The drum's loop hangs the mark on him a frame or two after it begins (DrumLoop's _process).
	var mark: ChamberMark = null
	for i in 30:
		mark = player.get_node_or_null(NodePath(ChamberMark.NODE_NAME)) as ChamberMark
		if mark != null:
			break
		await physics_frames(1)
	check(mark != null, "control: the chamber mark over him")
	# The mark shown while the drum is a loop in combat - the room fighting with an enemy alive (the director's
	# combat_active; the keeper went with the waves' stop): one in a corner, far off (up to 2 s); shown then
	# without the sign - the rule before 33.9.
	spawn(&"creep", player.global_position + Vector3(6.0, 0.0, 0.0))
	var until_shown := clock.now + 2.0
	while mark != null and not (director.state == RunDirector.State.FIGHT and bool(mark.shown.get("visible", false))) and clock.now < until_shown:
		await physics_frames(1)
	var drum_now: Object = director.get(&"_drum")
	check(mark != null and bool(mark.shown.get("visible", false)), "control: the mark shown in the fight (combat %s, loop %s, alive %d)" % [drum_now.get(&"combat_active") if drum_now != null else "?", drum_now.call(&"is_loop") if drum_now != null and drum_now.has_method(&"is_loop") else "?", waves.alive_count()])
	if mark == null or not mark.shown.has("sign"):
		pending("33.9 the roulette's sign over him - awaits ChamberMark.shown's sign (game-developer-3)")
		await finish()
		return true
	# 2 s before a shot, every frame the sign.
	var off := await _frames_off_the_sign(mark, 2.0)
	check(off.is_empty(), "33.9 the sign with «?» over him before a shot: %d frames otherwise (first %s)" % [off.size(), off.slice(0, 1)])
	# A shot: its drawn chamber shown (as before), then the sign again while the drum recharges.
	check(await _loop_shot(), "control: a shot fired (the strong strike, the drum's loop)")
	var drawn := false
	var until := clock.now + ChamberMark.NAME_SEC + 0.2
	while clock.now < until and not tree.paused:
		await physics_frames(1)
		drawn = drawn or not _is_the_sign(mark.shown)
	check(drawn, "33.9 a shot's drawn chamber shown over him as before")
	off = await _frames_off_the_sign(mark, 2.0)
	check(off.is_empty(), "33.9 the sign again after the shot, the drum recharging: %d frames otherwise (first %s)" % [off.size(), off.slice(0, 1)])
	await finish()
	return true


## The shown marks of `seconds` that are not the roulette's sign (a frame each).
func _frames_off_the_sign(mark: ChamberMark, seconds: float) -> Array:
	var out: Array = []
	var until := clock.now + seconds
	while clock.now < until and not tree.paused and director.state == RunDirector.State.FIGHT:
		await physics_frames(1)
		if not _is_the_sign(mark.shown):
			out.append(mark.shown.duplicate())
	return out


## 33.9's sign: shown, «?», the roulette's sign, bright, amber (a hue of 20-50 degrees: never a signal's).
static func _is_the_sign(shown: Dictionary) -> bool:
	var colour: Color = shown.get("color", Color.BLACK)
	return bool(shown.get("visible", false)) and String(shown.get("text", "")) == "?" and StringName(shown.get("sign", &"")) == &"roulette" \
		and bool(shown.get("bright", false)) and colour.s >= 0.4 and colour.h * 360.0 >= 20.0 and colour.h * 360.0 <= 50.0


func _check_draws(weight: float) -> void:
	var inner: Drum = drum.drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 31010 + int(weight)
	var hot := -1
	var loaded := 0
	for chamber in inner.chamber_count():
		if inner.module_at(chamber) != ModuleDb.NONE and not inner.is_passive_chamber(chamber):
			if inner.is_overclocked_chamber(chamber):
				hot = chamber
			else:
				loaded += 1
	var empties := 0
	var drawn_hot := 0
	var passives := 0
	for n in DRAWS:
		var chamber := int(drum.draw.call(inner, rng))
		if chamber < 0 or chamber >= inner.chamber_count() or inner.module_at(chamber) == ModuleDb.NONE:
			empties += 1
		elif inner.is_passive_chamber(chamber):
			passives += 1
		elif chamber == hot:
			drawn_hot += 1
	check(empties == 0, "§8ям.10 (weight %.0f) never an empty chamber: %d of %d" % [weight, empties, DRAWS])
	check(passives == 0, "38.2 (weight %.0f) never a passive chamber: %d of %d" % [weight, passives, DRAWS])
	if hot >= 0:
		var want := weight / (float(loaded) + weight)
		var share := float(drawn_hot) / float(DRAWS)
		check(absf(share - want) <= 0.06, "§8яу.1 the overclocked one's weight %.0f: %.2f of the draws (%d others: %.2f)" % [weight, share, loaded, want])
	print("NOTE §8яу.1 weight %.0f: %d plain firing, overclocked %d, drawn %d of %d, passives drawn %d" % [weight, loaded, hot, drawn_hot, DRAWS, passives])


## Tier 2 with decree/force: up the stairs, to the first room `id` takes, the room quiet but its fight on (a
## creep standing in a far corner, the rest killed, no more waves); the decree, or null.
func _to_the_decree(id: StringName, run_seed: int, extra: Dictionary = {}) -> Object:
	MetaStore.reach_tier(2)
	await start_main(run_seed, KNOBS.merged({&"decree/force": _force_of(id)}, true).merged(extra, true))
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


## A shot in the drum's loop: the strong strike (its key is the grab's - «ПКМ - сильный удар / выстрел»), the
## drum charged first; true once Events.drum_fired came (1.5 s at most).
func _loop_shot() -> bool:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"grab")
	var until := clock.now + 1.5
	while fired.size() <= count and clock.now < until:
		await physics_frames(1)
	return fired.size() > count


## F1's decree/force for `id`: its place in the game's own order (8yap.1 took «Очередь» out of it).
static func _force_of(id: StringName) -> float:
	return float(Decree.ORDER.find(id) + 1)
