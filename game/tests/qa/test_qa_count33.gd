## Acceptance, rules 8yan.9 (task 33.13, 8aafcb5e; the author on tier 1 with no upgrades: «с количеством врагов
## всё же немного переборщили, снизь процентов на 15»): the waves' enemies on both tiers x wave/count_scale 0.85
## (was 1); the elites and the roles' guarantees as they were; by the rooms - minus 15 % +- 2 % on seeds. In F1.
## By game-developer's 31.13 (RoomsPart's cut at the end of a room's waves): only the mass is cut - the creeps
## (tier 1, the vents), the shock-workers (tier 2) - never an elite, never the last of its kind in a wave, no
## other role. TestCase pins the knob 1 (the catalog's counts elsewhere stand); here the rule's 0.85 set.
## The room's waves as the director holds them for its first fighting room (RunDirector._room_waves, read as
## the capital decree reads them), 20 seeds a tier, the knob at 1 and at 0.85; then rooms walked - what came.
## PENDING till the game has wave/count_scale.
extends "res://tests/qa/qa_base.gd"

const SCALE := 0.85
const SLACK := 0.02
const MASS := {1: &"creep", 2: &"shock"}
const SEEDS := 20
const WALKED := 3
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"run/structure": 1.0,
}


## The planned waves of each tier's first fighting room at 1 and at 0.85: the same waves; in each the elites and
## every role but the mass as many, the mass no more, none of the wave's kinds gone; the rooms' sum x0.85 +- 2 %.
func test_a_room_s_waves_lose_15_percent_of_their_mass() -> bool:
	for tier: int in [1, 2]:
		var before := 0
		var after := 0
		for n in SEEDS:
			var run_seed := 33130 + 100 * tier + n
			var plain := await _plan(run_seed, tier, 1.0)
			var cut := await _plan(run_seed, tier, SCALE)
			if is_nan(float(cut["default"])):
				pending("§8ян.9 the waves x0.85 - awaits wave/count_scale in the game")
				return true
			if n == 0:
				check_near(float(cut["default"]), SCALE, "§8ян.9 wave/count_scale 0.85 in the game", 0.001)
			var tag := "tier %d seed %d (%s)" % [tier, run_seed, plain["template"]]
			var a: Array = plain["waves"]
			var b: Array = cut["waves"]
			check(String(cut["template"]) == String(plain["template"]) and a.size() == b.size(), "control: %s the same room and waves at 1 and 0.85" % tag)
			for w in mini(a.size(), b.size()):
				_same_but_the_mass(a[w], b[w], MASS[tier], "%s wave %d" % [tag, w + 1])
				before += _total(a[w])
				after += _total(b[w])
		check(before > 0 and absf(float(after) / float(before) - SCALE) <= SLACK, "§8ян.9 tier %d: the rooms' enemies x0.85 +- 2 %%: %d of %d (%.3f)" % [tier, after, before, float(after) / float(maxi(before, 1))])
	return true


## Rooms walked at 1 and at 0.85 (each enemy down once its wave is all out): what came - its elites and every
## role but the mass as many, the sum of the rooms fewer by about 15 %.
func test_fewer_come_in_the_rooms_walked() -> bool:
	for tier: int in [1, 2]:
		var before := 0
		var after := 0
		for n in WALKED:
			var run_seed := 33170 + 100 * tier + n
			var plain := await _walk(run_seed, tier, 1.0)
			var cut := await _walk(run_seed, tier, SCALE)
			if plain.is_empty() or cut.is_empty():
				return true
			var tag := "tier %d seed %d" % [tier, run_seed]
			for role: StringName in plain:
				if role != MASS[tier]:
					check_eq(int(cut.get(role, 0)), int(plain[role]), "§8ян.9 %s: its %s as many as at 1" % [tag, role])
			before += _total_of(plain)
			after += _total_of(cut)
		check(before > 0 and float(after) / float(before) <= SCALE + 0.05 and float(after) / float(before) >= SCALE - 0.05, "§8ян.9 tier %d: fewer came in the rooms walked: %d of %d" % [tier, after, before])
	return true


## The rows of a planned wave ([{role, elite}]): the elites, every kind but `mass` as many in `b` as in `a`; the
## mass no more; each kind of `a` still in `b` (the last of its kind never cut).
func _same_but_the_mass(a: Array, b: Array, mass: StringName, tag: String) -> void:
	var ka := _kinds(a)
	var kb := _kinds(b)
	for kind: String in ka:
		if kind == String(mass):
			check(int(kb.get(kind, 0)) <= int(ka[kind]) and int(kb.get(kind, 0)) >= 1, "§8ян.9 %s: the mass %s cut, never the last: %d of %d" % [tag, kind, kb.get(kind, 0), ka[kind]])
		else:
			check_eq(int(kb.get(kind, 0)), int(ka[kind]), "§8ян.9 %s: %s as many (only the mass is cut)" % [tag, kind])


## {kind: count} of a planned wave - its role, «elite» apart.
static func _kinds(wave: Array) -> Dictionary:
	var out := {}
	for enemy: Dictionary in wave:
		var kind := "elite %s" % enemy.get("role", "") if bool(enemy.get("elite", false)) else String(enemy.get("role", ""))
		out[kind] = int(out.get(kind, 0)) + 1
	return out


static func _total(wave: Array) -> int:
	return wave.size()


static func _total_of(roles: Dictionary) -> int:
	var out := 0
	for role: StringName in roles:
		out += int(roles[role])
	return out


## The first fighting room of `tier` on `run_seed` with wave/count_scale `scale`: {template, waves (the director's
## room waves), default (the game's own knob, NaN while it has none)}.
func _plan(run_seed: int, tier: int, scale: float) -> Dictionary:
	await _start(run_seed, tier, scale)
	var rows: Variant = director.get(&"_room_waves")
	var out := {"template": String(arena.layout.id), "waves": (rows as Array).duplicate(true) if rows is Array else [],
		"default": _game_default()}
	await finish()
	return out


## The first fighting room walked, every enemy down once its wave is all out: {role: how many came} (elites as
## «elite <role>»); empty (and PENDING) while the game has no wave/count_scale.
func _walk(run_seed: int, tier: int, scale: float) -> Dictionary:
	await _start(run_seed, tier, scale)
	if is_nan(_game_default()):
		pending("§8ян.9 the rooms walked - awaits wave/count_scale in the game")
		await finish()
		return {}
	var seen := {}
	var out := {}
	var until := clock.now + 120.0
	while director.state == RunDirector.State.FIGHT and clock.now < until and not tree.paused:
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or not (enemy is Enemy) or Phantom.is_phantom(enemy):
				continue
			if not seen.has(enemy.get_instance_id()):
				seen[enemy.get_instance_id()] = true
				var role := StringName(enemy.get(&"role"))
				var kind := StringName("elite %s" % role) if (enemy as Enemy).is_elite else role
				out[kind] = int(out.get(kind, 0)) + 1
			if (enemy as Enemy).is_active() and waves.pending_count() == 0:
				kill(enemy)
	check(director.state != RunDirector.State.FIGHT, "control: seed %d tier %d the room cleared" % [run_seed, tier])
	await finish()
	return out


## The game's own default of wave/count_scale (the test's 1 or 0.85 set over it); NaN while it has none.
static func _game_default() -> float:
	var value := Tuning.default_of(&"wave/count_scale")
	return value if value > 0.0 else NAN


func _start(run_seed: int, tier: int, scale: float) -> void:
	var knobs := KNOBS.merged({&"wave/count_scale": scale}, true)
	if tier >= 2:
		MetaStore.reach_tier(2)
		knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
	await start_main(run_seed, knobs)
	no_hit_stop()
	await physics_frames(5)
	if int(director.run.room) == 0:
		await _up_the_stairs()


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
