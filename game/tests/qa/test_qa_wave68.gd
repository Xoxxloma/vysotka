## Acceptance, «Волна яруса» (rules §8ж.1: a 10-second room reads as a joke), in the real tier: res://main.tscn,
## the director's own rooms (start_room), the enemies as the room sends them (WaveDirector.enemy_spawned), nothing staged.
##   - «Засада вместо стычки» (`tier/ambush` 1): the skirmish is one wave - both waves of the table (8К, 6К + С)
##     at once, no third; of the creeps' places `tier/ambush_shooters` 1 a shooter, `tier/ambush_heavies` 1 a brute
##     (on tier 1 `roles/brute_share` 2 doubles him); the count as it was (15 on the flats); out of the ways in
##     nearest the hero (§8а.6, as the vents'), of the `tier/ambush_doors` 2 nearest only; its room line
##     «засада».
##   - «Нарастание»: the k-th of N fighting rooms of the tier has its waves 1.0 + 0.2·(k − 1)/(N − 1) times larger,
##     the more on creeps' places: the first fighting room as it was, the last before the boss ×1.2 on its creeps.
## TestCase pins the wave off (tier/ramp_* 1, tier/ambush 0, tier/elite_full 0) and the soft start off
## (tier/soft_rooms 0: its brutes would be creeps, §8ят); each test sets the rules' numbers itself.
extends "res://tests/qa/qa_base.gd"

## §8ж.1: the skirmish 8К + (6К + С); one shooter in the table.
const SKIRMISH_COUNT := 15
const TABLE_SHOOTERS := 1
## «Засада»: a shooter and a brute more; tier 1's brute share 2 (§8ж, `roles/brute_share`).
const AMBUSH_SHOOTERS := TABLE_SHOOTERS + 1
const AMBUSH_BRUTES := 2
## The ambush out of the 2 ways in nearest the hero only.
const AMBUSH_DOORS := 2
const RAMP_FROM := 1.0
const RAMP_TO := 1.2
## §8ям.4 `decree/enabled` 0: a decree changes its room's waves («Тяжёлое решение» all heavies) - 68's are the plain rooms'.
const WAVE_ON := {
	&"decree/enabled": 0.0, &"tier/ramp_from": RAMP_FROM, &"tier/ramp_to": RAMP_TO, &"tier/ambush": 1.0,
	&"tier/ambush_shooters": 1.0, &"tier/ambush_heavies": 1.0, &"tier/ambush_doors": AMBUSH_DOORS, &"tier/elite_full": 1.0,
}
## The hero untouchable, the room's own enemies left as they come (the counts are the subject).
const QUIET := {
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"brute/grab_damage_frac": 0.0,
	&"brute/charge_damage": 0.0, &"shooter/bottle_damage": 0.0, &"shooter/puddle_damage": 0.0,
}
const SEEDS: Array[int] = [68201, 68202, 68203, 68204, 68205, 68206, 68207, 68208]

## [enemy, wave index, where it came in, the clock, a phantom, a creep, its role] of the room in progress (read
## as it comes: a killed one is freed).
var _spawned: Array[Array] = []
var _waves_started: Array[Vector2i] = []


func _on_spawned(enemy: Node3D) -> void:
	_spawned.append([enemy, waves.wave_index, enemy.global_position, clock.now if clock != null else 0.0, Phantom.is_phantom(enemy), enemy is Creep, _role(enemy)])


static func _role(enemy: Node3D) -> StringName:
	if enemy is Shooter:
		return &"shooter"
	if enemy is Brute:
		return &"brute"
	if enemy is Creep:
		return &"creep"
	return StringName(enemy.get_class() if enemy.get_script() == null else (enemy.get_script() as Script).get_global_name())


func _on_wave_started(index: int, total: int) -> void:
	_waves_started.append(Vector2i(index, total))


func _start(run_seed: int, knobs: Dictionary) -> void:
	await start_main(run_seed, QUIET.merged(knobs, true))
	no_hit_stop()
	player.health.invulnerable = true
	waves.enemy_spawned.connect(_on_spawned)
	waves.wave_started.connect(_on_wave_started)


func _done() -> void:
	if waves != null and is_instance_valid(waves):
		if waves.enemy_spawned.is_connected(_on_spawned):
			waves.enemy_spawned.disconnect(_on_spawned)
		if waves.wave_started.is_connected(_on_wave_started):
			waves.wave_started.disconnect(_on_wave_started)
	_spawned.clear()
	_waves_started.clear()
	await finish()


## Room `room` of the tier entered by the director; the counts from nought.
func _enter(room: int) -> void:
	await stage()
	await physics_frames(2)
	_spawned.clear()
	_waves_started.clear()
	director.run.room = room
	director.start_room()
	await physics_frames(3)


## The room's own enemies (no phantom of psychosis: they are over the table).
func _own() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for row: Array in _spawned:
		if is_instance_valid(row[0]) and not bool(row[4]):
			out.append(row[0] as Node3D)
	return out


## The first fighting room of the first half on the flats of the run's tier 1 of `type`; 0 none.
func _room_of(type: StringName) -> int:
	if director.run.path != Tiers.FLATS:
		return 0
	for index in director.plan().size():
		var slot: Dictionary = director.plan().rooms[index]
		# §8ят.1: a soft room has no brute (creeps in his places) - the ambush's brute is counted past them.
		if slot["type"] == type and not bool(slot.get("second_half", false)) and not TierPlan.SOFT_START.covers_index(director.plan(), index):
			return index + 1
	return 0


## The fighting rooms of the tier, in order (room numbers).
func _fighting() -> Array[int]:
	var out: Array[int] = []
	for index in director.plan().size():
		if Tiers.FIGHTING.has(director.plan().type_of(index + 1)):
			out.append(index + 1)
	return out


## The room fought out: each enemy killed as it comes in, until the room is no longer fought (`most` s).
## How many of its own came.
func _fight_out(most: float = 120.0) -> int:
	var left := most
	while director.state == RunDirector.State.FIGHT and left > 0.0:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
	check(director.state != RunDirector.State.FIGHT, "control: room %s fought out in %.0f s" % [room_label(), most])
	return _spawned.filter(func(row: Array) -> bool: return not bool(row[4])).size()


static func _flat2(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


# --- the ambush ------------------------------------------------------------------------------------------

## «Засада вместо стычки»: a first-half skirmish of tier 1 on the flats, nothing killed for 25 s - one wave
## (wave_started once, total 1), all 15 of it in that wave, two shooters and two brutes; no wave after (the
## table's second would come at 20 s, §8в.15); the hero alive all along (the enemies harmless). Out of the ways in
## nearest the hero (§8а.6: of the ways far enough, `wave/entry_min_distance`), R-105: the 2 nearest only - every
## creep and shooter out of them (a brute may take another by §8яи, its line clear). Its room line «засада».
func test_the_ambush_both_waves_at_once_a_shooter_and_a_brute_more() -> bool:
	var room := 0
	for run_seed in SEEDS:
		# One variable: the ambush (the ramp's ends both 1 - the count exactly the table's). §8ш.7: the event room
		# takes the first skirmish from room 4 - with it no seed of 40 had a first-half one past the soft rooms; the
		# event room off here.
		await _start(run_seed, WAVE_ON.merged({&"tier/ramp_to": 1.0, &"tier/event_rooms": 0.0}, true))
		room = _room_of(Tiers.SKIRMISH)
		if room > 0:
			break
		await _done()
	check(room > 0, "control: a first-half skirmish on the flats in %d seeds" % SEEDS.size())
	if room == 0:
		return true
	await _enter(room)
	var hero_at := player.global_position
	var ways: Array[Dictionary] = arena.entry_points()
	check(ways.size() >= 2, "control: the room has %d ways in" % ways.size())
	var line_seen := false
	var dead_at := -1.0
	var hits_before := player_hits.size()
	var until := clock.now + 25.0
	while clock.now < until:
		await physics_frames(1)
		if not line_seen:
			for text in visible_texts(main):
				line_seen = line_seen or text.to_lower().contains("засада")
		if dead_at < 0.0 and director.state == RunDirector.State.DEAD:
			dead_at = clock.now
	print("NOTE 68.2 ambush: the hero hp %.0f, dead at %.1f, hits %s" % [player.health.hp, dead_at, player_hits.slice(hits_before).map(func(h: HitInfo) -> String: return "%s/%s/%.0f" % [h.tag, h.kind, h.amount])])
	check(dead_at < 0.0, "control: the hero alive through the 25 s")
	var own := _spawned.filter(func(row: Array) -> bool: return not bool(row[4]))
	var alive := _own().size()
	var shooters := own.filter(func(row: Array) -> bool: return row[6] == &"shooter").size()
	var brutes := own.filter(func(row: Array) -> bool: return row[6] == &"brute").size()
	var in_first := _spawned.filter(func(row: Array) -> bool: return int(row[1]) == 0).size()
	# Per way in: how many came out of it (the way nearest each one's first place); the brutes apart (§8яи).
	var per_way: Dictionary = {}
	var brute_ways: Array[int] = []
	for row: Array in own:
		var nearest := -1
		var best := INF
		for index in ways.size():
			var d := _flat2(ways[index]["at"]).distance_to(_flat2(row[2]))
			if d < best:
				best = d
				nearest = index
		if row[6] == &"brute":
			brute_ways.append(nearest)
		else:
			per_way[nearest] = int(per_way.get(nearest, 0)) + 1
	var by_distance: Array = []
	for index: int in per_way:
		if index >= 0:
			by_distance.append([_flat2(ways[index]["at"]).distance_to(_flat2(hero_at)), int(per_way[index])])
	by_distance.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	# The ways in far enough from the hero, nearest first: the ambush's are the first AMBUSH_DOORS of them.
	var far_enough := Tuning.f(&"wave/entry_min_distance", 4.0)
	var nearest_ways: Array = []
	for index in ways.size():
		var distance := _flat2(ways[index]["at"]).distance_to(_flat2(hero_at))
		if distance >= far_enough:
			nearest_ways.append([distance, index])
	nearest_ways.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var allowed: Array = nearest_ways.slice(0, AMBUSH_DOORS).map(func(row: Array) -> int: return int(row[1]))
	print("NOTE 68.2 ambush, room %s (%s): %d own (%s), %d alive after 25 s, waves started %s, by way (m, count) %s, the brutes' ways %s, the nearest far enough %s, spawned at %s" % [room_label(), director.state, own.size(), own.map(func(row: Array) -> String: return String(row[6])), alive, _waves_started, by_distance, brute_ways, nearest_ways, _spawned.map(func(row: Array) -> String: return "%d@%.1f" % [int(row[1]), float(row[3])])])
	check_eq(director.room_type(), Tiers.SKIRMISH, "control: a skirmish (its code type)")
	check_eq(_waves_started.size(), 1, "68.2 the ambush is one wave: wave_started once in 25 s")
	if not _waves_started.is_empty():
		check_eq(_waves_started[0].y, 1, "68.2 the ambush's waves: 1 (no third, no second)")
	# §8ян.9: the room's cut (`wave/count_scale`) off the table's count, rounded either way by the room's draw.
	var cut_count := SKIRMISH_COUNT * game_knob(&"wave/count_scale")
	check(own.size() == floori(cut_count) or own.size() == ceili(cut_count), "68.2 the count as it was: 8К + 6К + С = 15, x%.2f (§8ян.9) = %.2f: %d" % [game_knob(&"wave/count_scale"), cut_count, own.size()])
	check_eq(in_first, _spawned.size(), "68.2 both waves at once: every one of them in the first wave")
	check_eq(shooters, AMBUSH_SHOOTERS, "68.2 a shooter more: the table's 1 + `tier/ambush_shooters` 1")
	check_eq(brutes, AMBUSH_BRUTES, "68.2 a brute more, tier 1's `roles/brute_share` 2 doubling him")
	# §8а.6 × R-105: of the ways in far enough from the hero, the AMBUSH_DOORS nearest only.
	check(nearest_ways.size() > AMBUSH_DOORS, "control: the room has %d ways in far enough (more than %d)" % [nearest_ways.size(), AMBUSH_DOORS])
	check(not per_way.is_empty() and per_way.size() <= AMBUSH_DOORS, "R-105 the ambush out of %d ways in at most: %d (%s)" % [AMBUSH_DOORS, per_way.size(), by_distance])
	for index: int in per_way:
		check(allowed.has(index), "R-105 way %d is one of the %d nearest %s" % [index, AMBUSH_DOORS, allowed])
	check(line_seen, "68.2 the room line calls it «засада»")
	await _done()
	return true


# --- the ramp ---------------------------------------------------------------------------------------------

## «Нарастание»: the first, a middle and the last fighting room of tier 1 fought out with the ramp (1.0 → 1.2)
## and without (1 → 1), the same seed: room k of N - its waves 1 + 0.2·(k − 1)/(N − 1) times larger, the more in
## creeps' places (§8ж.1, as §8ял.6's density «волны ×1.2»): + 0.2·(k − 1)/(N − 1) of the room's enemies without
## it (±3 for the rounding of each wave and §8ян.9's cut, `wave/count_scale`, after it) - the first as it was, the
## last before the boss ×1.2. Two seeds.
func test_the_rooms_grow_to_the_boss() -> bool:
	for run_seed: int in [68211, 68212]:
		var counts := {}
		var creeps := {}
		var rooms: Array[int] = []
		var ordinal := {}
		var total := 0
		for to: float in [1.0, RAMP_TO]:
			# One variable: the ramp (the ambush off - a skirmish keeps its two waves either way).
			await _start(run_seed, WAVE_ON.merged({&"tier/ramp_to": to, &"tier/ambush": 0.0}, true))
			var fighting := _fighting()
			if rooms.is_empty() and fighting.size() >= 3:
				rooms = [fighting[0], fighting[fighting.size() / 2], fighting[-1]]
				total = fighting.size()
				for room in rooms:
					ordinal[room] = fighting.find(room) + 1
			for room in rooms:
				await _enter(room)
				_types[[run_seed, room]] = director.room_type()
				counts[[to, room]] = await _fight_out()
				creeps[[to, room]] = _spawned.filter(func(row: Array) -> bool: return bool(row[5]) and not bool(row[4])).size()
			await _done()
		check(rooms.size() == 3, "control: seed %d has 3 fighting rooms at least" % run_seed)
		if rooms.size() < 3:
			continue
		var shown: Array[String] = []
		for room in rooms:
			shown.append("room %d (k %d of %d, %s): %d -> %d, creeps %d" % [room, ordinal[room], total, director_type(run_seed, room), counts[[1.0, room]], counts[[RAMP_TO, room]], creeps[[1.0, room]]])
		print("NOTE 68.2 ramp seed %d: %s" % [run_seed, "; ".join(shown)])
		for room in rooms:
			var k: int = ordinal[room]
			var share := (RAMP_TO - RAMP_FROM) * float(k - 1) / float(maxi(total - 1, 1))
			var gain: int = int(counts[[RAMP_TO, room]]) - int(counts[[1.0, room]])
			var want := share * float(counts[[1.0, room]])
			if k == 1:
				check_eq(gain, 0, "68.2 seed %d: the first fighting room (%d) as it was" % [run_seed, room])
			else:
				check(absf(float(gain) - want) <= 3.0, "68.2 seed %d: fighting room %d of %d (room %d) ×%.3f on its %d enemies: +%d, the rules' +%.1f (±3)" % [run_seed, k, total, room, 1.0 + share, counts[[1.0, room]], gain, want])
			if k == total:
				check(gain > 0, "68.2 seed %d: the last fighting room before the boss (%d) larger with the ramp: +%d" % [run_seed, room, gain])
	return true


var _types := {}


## The type of `room` as the seed's tier had it (read while the scene stood; for the note).
func director_type(run_seed: int, room: int) -> String:
	return String(_types.get([run_seed, room], "?"))
