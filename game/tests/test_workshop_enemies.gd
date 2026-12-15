## Rules §8т with the critic's §8т.7 (task 21, idea 4): the workshops' enemies.
## The fixer's zone slows the hero's walk 30 % (task 51; 40 before) inside only, never his dash; a
## blow in its telegraph breaks the setting. The fused is never pushed nor
## grabbed, strikes his sector only after its telegraph, takes a thrown enemy's
## blow twice, switches off once the room's last wave is down. The shock-worker
## grows by its steps to its cap and no further (its speed to +5 %). Tier 2's
## waves have their roles: the shock-workers in place of creeps, the fixers in a
## fight and a horde from room 3, one new role a room; an elite may be a fixer
## or a shock-worker, never the fused.
extends TestCase

const SOURCE := &"test_workshop_enemies"
const PLAYER_SCENE := preload("res://player/player.tscn")
const FIXER_SCENE := preload("res://enemies/fixer.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const SHOCK_SCENE := preload("res://enemies/shock.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	FixerZone.reset()
	super()


func _floor() -> Arena:
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	return _arena


func _player_at(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(at)
	return player


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, _arena.nav if _arena != null else null)
	enemy.position = at
	add_node(enemy)
	return enemy


# --- the fixer -------------------------------------------------------------------

func test_the_zone_slows_the_walk_inside_only_never_the_dash() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 0.0))
	var walk := Tuning.f(&"player/speed", 7.0)
	var dash := Tuning.f(&"player/dash_speed", 17.5)
	var zone := FixerZone.make(Vector3.ZERO)
	add_node(zone)
	check_near(zone.radius, 3.0, "§8т.7 radius 3 m")
	await physics_frames(2)
	check(zone.is_warning(), "its telegraph first")
	check_near(Tuning.f(&"player/speed", 7.0), walk, "no slow in the telegraph")
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.1)
	check(zone.is_field(), "§8т.7 the field after 0.5 s")
	check_near(Tuning.f(&"player/speed", 7.0), walk * 0.7, "§8т.1 (task 51) the walk 30 % slower inside")
	check_near(Tuning.f(&"player/dash_speed", 17.5), dash, "§8т.1 the dash as ever")
	player.teleport(Vector3(4.0, 0.0, 0.0))
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 7.0), walk, "outside: as ever")
	player.teleport(Vector3(1.0, 0.0, 1.0))
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 7.0), walk * 0.7, "inside again")
	zone.cancel()
	await physics_frames(2)
	check_near(Tuning.f(&"player/speed", 7.0), walk, "the zone gone: as ever")
	return true


func test_a_blow_in_the_telegraph_breaks_the_setting() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 4.0))
	var fixer := _enemy(FIXER_SCENE, Vector3(0.0, 0.0, -3.0), player) as Fixer
	await physics_frames(2)
	fixer.set(&"_period_left", 0.0)
	await physics_frames(3)
	check(fixer.is_setting(), "control: its zone in the telegraph")
	var zone := fixer.zone
	fixer.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player))
	await physics_frames(2)
	check(not is_instance_valid(zone) or zone.is_queued_for_deletion(), "§8т.1 the setting broken: no zone")
	check_eq(fixer.zones_broken, 1, "counted")
	check(fixer.is_stunned(), "it reels as the healer does")
	check_near(fixer.health.max_hp, 60.0, "§8т.1 health 60")
	return true


# --- the fused -------------------------------------------------------------------

func test_the_fused_is_never_moved_and_strikes_after_its_telegraph() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 1.8))
	var fused := _enemy(FUSED_SCENE, Vector3.ZERO, player) as Fused
	await physics_frames(2)
	check_near(fused.health.max_hp, 100.0, "§8як.9 health 100 (the healer of the workshops: target number one; was 140)")
	check(not fused.can_be_grabbed(), "§8т.2 never grabbed")
	var at := fused.global_position
	fused.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 20.0))
	await physics_frames(10)
	check(fused.global_position.distance_to(at) < 0.02, "§8т.2 never pushed")
	fused.make_elite()
	check(not fused.is_elite, "§8т.5 never an elite")
	var hp := player.health.hp
	fused.set(&"_period_left", 0.0)
	await physics_frames(2)
	check(fused.is_winding_up(), "§8т.2 its telegraph first")
	check_near(fused.windup_left(), 0.9, "0.9 s of it", 0.05)
	await seconds(0.5)
	check_near(player.health.hp, hp, "no blow before the telegraph ends")
	await seconds(0.6)
	check_eq(fused.strikes, 1, "the blow")
	check_near(hp - player.health.hp, 25.0, "§8т.2 25", 0.5)
	# Blow to blow 3 s, the telegraph inside it (the lead, QA's question).
	# The first telegraph began 1.1 s ago: the next blow at 3.9 s from it.
	await seconds(2.6)
	check_eq(fused.strikes, 1, "no second blow before 3 s")
	await seconds(0.5)
	check_eq(fused.strikes, 2, "§8т.2 the next blow 3 s after the first")
	return true


func test_a_thrown_enemy_hits_the_fused_twice() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 6.0))
	var fused := _enemy(FUSED_SCENE, Vector3.ZERO, player) as Fused
	await physics_frames(2)
	var hp := fused.health.hp
	fused.health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_THROW, player))
	check_near(hp - fused.health.hp, 50.0, "§8т.7 a throw x2: 50")
	return true


func test_the_fused_switches_off_after_the_last_wave() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 5.0))
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	var waves := WaveDirector.new()
	add_node(waves)
	var cleared: Array[bool] = []
	waves.cleared.connect(func() -> void: cleared.append(true))
	var wave := WaveDef.new().add(CREEP_SCENE, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	waves.start([wave] as Array[WaveDef], _arena, player, rng)
	var fused := FUSED_SCENE.instantiate() as Fused
	fused.setup(player, _arena.nav)
	fused.position = Vector3(-4.0, 0.0, -3.0)
	add_node(fused)
	waves.adopt(fused)
	await physics_frames(3)
	check_eq(waves.alive_count(), 2, "control: the creep and the fused")
	for enemy in waves.get_enemies():
		if enemy is not Fused:
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(5)
	check(not fused.powered, "§8т.7 the last wave down: he switches off")
	check(not fused.is_active(), "out of the fight")
	check(not cleared.is_empty(), "§8т.2 the room clears")
	return true


# --- the shock-worker --------------------------------------------------------------

func test_the_shock_worker_grows_by_steps_to_its_cap() -> bool:
	_floor()
	var player := _player_at(Vector3(0.0, 0.0, 9.0))
	var shock := _enemy(SHOCK_SCENE, Vector3.ZERO, player) as Shock
	await physics_frames(2)
	check_near(shock.health.max_hp, 70.0, "§8т.3 health 70")
	shock.lived = 0.0
	check_near(shock.growth(), 0.0, "no growth at first")
	check_near(shock.tune(&"creep/damage"), 15.0, "§8т.3 a blow 15")
	var windup := shock.tune(&"creep/windup")
	var recovery := shock.tune(&"creep/recovery")
	var speed := shock.tune(&"creep/speed")
	shock.lived = 8.5
	check_near(shock.growth(), 0.2, "two steps of 4 s: +20 %")
	check_near(shock.tune(&"creep/damage"), 18.0, "the damage with it")
	check_near(shock.tune(&"creep/recovery"), recovery / 1.2, "the attack's tempo with it: its recovery")
	check_near(shock.tune(&"creep/windup"), windup, "§8яв.3а never its windup (§7's floor)")
	check_near(shock.tune(&"creep/speed"), speed * 1.05, "§8т.7 the speed to +5 % only")
	shock.lived = 100.0
	check_near(shock.growth(), 0.6, "§8т.3 its cap +60 %")
	check_near(shock.tune(&"creep/damage"), 15.0 * 1.6, "no higher")
	check(shock.tune(&"creep/speed") < Tuning.f(&"player/speed", 7.0), "§8т.7 slower than the hero")
	await physics_frames(2)
	check(shock.growth_share() >= 1.0, "its look at the cap")
	return true


# --- tier 2's waves ----------------------------------------------------------------

func test_tier_two_waves_have_the_workshops_roles() -> bool:
	# §8яв.2б-3а's mix (task 30.12: `t2/mix` 0; §8яв.2б.1's in test_workforce30).
	Tuning.add_modifier(SOURCE, &"t2/mix", Tuning.Op.SET, 0.0)
	var director := RunDirector.new()
	add_node(director)
	director.run = RunState.start(2201)
	director.run.level = 2
	var rows := TierPlan.waves_of(TierPlan.FIGHT, false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2)
	var creeps := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == LevelTable.CREEP:
				creeps += 1
	# §8яв.2 (task 24): all met, the table's roles swapped - every creep's slot 0.75 shock-worker.
	director.run.met_roles = {Tiers.SHOCK: true, Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true, Tiers.FUSED: true, Tiers.INSPECTOR: true}
	var mixed: Array = director.call(&"_with_workshop_roles", rows.duplicate(true), {"type": TierPlan.FIGHT, "ordinal": 4, "assigned": [] as Array[StringName], "fixers": 2, "fused": 0})
	var shocks := 0
	var fixers := 0
	var left := 0
	for wave: Array in mixed:
		for enemy: Dictionary in wave:
			if enemy["role"] == Tiers.SHOCK and not enemy.get("elite", false):
				shocks += 1
			elif enemy["role"] == Tiers.FIXER:
				fixers += 1
			elif enemy["role"] == LevelTable.CREEP:
				left += 1
	check(shocks > 0 and absf(float(shocks) / float(creeps) - 0.75) < 0.12, "§8яв.3а a creep's slot 0.75 shock-worker: %d of %d" % [shocks, creeps])
	check_eq(left, 0, "§8яв.2 no creep on tier 2")
	check_eq(fixers, 2, "§8т.4 the fixers")
	# One new role a room while the rooms are enough, the welder first (test_workforce24: the guarantee).
	director.run.tier = TierPlan.build(2201, 2)
	director.run.path = TierPlan.STAIRS
	director.run.vent_offer = false
	director.run.met_roles = {}
	var layout := RoomTemplates.make(&"t2_shop_hall")
	var firsts: Array[StringName] = []
	for room in range(1, director.run.tier.size() + 1):
		if not TierPlan.FIGHTING.has(director.run.tier.type_of(room)):
			continue
		director.run.room = room
		var roles: Dictionary = director.call(&"_workshop_roles", director.run.tier.type_of(room), layout, director.run.rng(room))
		var assigned: Array[StringName] = roles["assigned"]
		check(assigned.size() <= 1, "§8яв.2б one new role a room (room %d): %s" % [room, assigned])
		firsts.append_array(assigned)
		director.call(&"_with_workshop_roles", TierPlan.waves_of(director.run.tier.type_of(room), false, true, TierPlan.STAIRS, Tiers.SHOCK, [], 2), roles)
	check(not firsts.is_empty() and firsts[0] == Tiers.WELDER, "§8яв.2б the welder first: %s" % [firsts])
	check(director.run.met_roles.has(Tiers.SHOCK), "the shock-worker met (room 1's mass)")
	var seen := {}
	for seed in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		seen[Workforce.elite_role(true, director.run.met_roles, rng)] = true
	check(seen.has(Tiers.FIXER) and seen.has(Tiers.SHOCK), "§8т.5 an elite fixer or shock-worker")
	check(not seen.has(Tiers.FUSED) and not seen.has(Tiers.INSPECTOR), "§8т.5 never an elite fused, §8яв.2 nor an inspector")
	return true
