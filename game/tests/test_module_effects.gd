extends TestCase
## The ten drum modules against docs/features/drum-brawl/design.md, section 4,
## on the real player and real enemies (training dummies and a brute).
## The player stands at the origin and aims at -Z unless a test says otherwise.

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")

const DAMAGE_KEY := &"player/damage_scale"
const FISTS_KEY := &"fists/damage_scale"
const AHEAD := Vector3(0.0, 0.0, -1.0)
## Hit points given to dummies that must survive what is tested.
const TOUGH := 1000.0
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _hits: Array[HitInfo] = []


## Counts calls of drop(): stands where the player's Grab stands.
class GrabProbe:
	extends Node3D

	var reasons: Array[StringName] = []

	func drop(reason: StringName) -> void:
		reasons.append(reason)


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): psychosis's old model too.
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_PRESETS.merged(OLD_PSYCHOSIS).merged(OLD_HERO)


## The player, a drum controller and the effects. `started` false keeps the
## controller idle: no psychosis, so damage is the plain number of the rules.
func _stage(started: bool = false) -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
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
	if started:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		_controller.setup(rng)
		_controller.combat_active = true
	_hits = []
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)


func _finish() -> void:
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _on_enemy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	_hits.append(hit)


## A training dummy that stays dead; `hp` 0 keeps its own 60.
func _dummy(at: Vector3, hp: float = 0.0) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	if hp > 0.0:
		dummy.health.max_hp = hp
		dummy.health.reset()
	return dummy


## What `enemy` lost; a dummy killed (respawn off: freed) - INF, named, not a script error.
func _lost(enemy: Variant) -> float:
	if not is_instance_valid(enemy):
		check(false, "a dummy was killed (freed) where the test reads its health")
		return INF
	return (enemy as Enemy).health.max_hp - (enemy as Enemy).health.hp


func _traces() -> int:
	return _effects.get_child_count()


func test_knobs_are_the_numbers_of_the_rules() -> bool:
	_stage()
	var rules: Dictionary[StringName, float] = {
		&"mod/wave_radius": 4.5, &"mod/wave_damage": 30.0, &"mod/wave_knockback": 14.0,
		&"mod/ram_distance": 7.0, &"mod/ram_duration": 0.27, &"mod/ram_width": 1.6,
		&"mod/ram_damage": 30.0, &"mod/ram_knockback": 10.0,
		&"mod/uppercut_arc_deg": 120.0, &"mod/uppercut_range": 3.0, &"mod/uppercut_damage": 15.0,
		&"mod/uppercut_stun": 1.0,
		&"mod/chain_targets": 4.0, &"mod/chain_damage": 35.0, &"mod/chain_first_range": 7.0,
		&"mod/chain_jump_range": 5.0, &"mod/chain_stun": 0.3,
		&"mod/arson_length": 5.0, &"mod/arson_width": 3.0, &"mod/arson_sec": 3.0,
		&"mod/arson_tick_damage": 3.0, &"mod/arson_tick_sec": 0.25,
		&"mod/stim_heal": 30.0, &"mod/casing_hits": 2.0,
		&"mod/heartburst_radius": 7.0, &"mod/heartburst_damage": 60.0, &"mod/heartburst_knockback": 16.0,
		&"mod/rage_sec": 5.0, &"mod/rage_scale": 2.0, &"mod/rage_psychosis": 6.0,
		&"mod/rewind_sec": 3.0,
	}
	for key: StringName in rules:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), rules[key], "`%s` default" % key)
	_finish()
	return true


func test_every_module_goes_off_without_a_target() -> bool:
	_stage(true)
	_player.health.invulnerable = false
	for id in ModuleDb.ids():
		var before := _traces()
		_effects.cast(id)
		check(_traces() > before, "`%s` leaves a mark with nobody around" % id)
		# The ram flies for a quarter of a second: let it land before the next module.
		await physics_frames(20)
	check_eq(_hits.size(), 0, "and nobody was hit")
	check_near(_player.health.hp, _player.health.max_hp, "the player is unharmed, the stim had nothing to heal")
	_finish()
	return true


func test_wave_hits_everyone_within_its_radius() -> bool:
	_stage()
	var near := _dummy(Vector3(0.0, 0.0, -3.0))
	var edge := _dummy(Vector3(4.4, 0.0, 0.0))
	var behind := _dummy(Vector3(0.0, 0.0, 2.0))
	var far := _dummy(Vector3(-4.7, 0.0, 0.0))
	_effects.cast(&"wave")
	check_near(_lost(near), 30.0, "3 m ahead: 30 damage")
	check_near(_lost(edge), 30.0, "4.4 m to the side: 30 damage")
	check_near(_lost(behind), 30.0, "behind the player: the wave goes all round")
	check_near(_lost(far), 0.0, "4.7 m away: outside the 4.5 m radius")
	check(near.knockback_velocity().is_equal_approx(Vector3(0.0, 0.0, -14.0)), "thrown away from the player at 14 m/s: %s" % near.knockback_velocity())
	check(edge.knockback_velocity().is_equal_approx(Vector3(14.0, 0.0, 0.0)), "each along its own line: %s" % edge.knockback_velocity())
	check(behind.knockback_velocity().is_equal_approx(Vector3(0.0, 0.0, 14.0)), "the one behind goes further back")
	check(far.knockback_velocity().is_zero_approx(), "the far one is not pushed")
	check_eq(_hits.size(), 3, "three enemies were hit")
	for hit in _hits:
		check_eq(hit.kind, HitInfo.KIND_DRUM, "the hit is a drum hit")
		check_eq(hit.tag, &"wave", "tagged with the module")
		check(hit.source == _player, "dealt by the player")
	check_near(_player.health.hp, 100.0, "the wave does not touch the player")
	_finish()
	return true


func test_heartburst_is_a_bigger_wave_that_costs_psychosis() -> bool:
	_stage()
	var near := _dummy(Vector3(0.0, 0.0, -2.0), TOUGH)
	var edge := _dummy(Vector3(-6.9, 0.0, 0.0), TOUGH)
	var far := _dummy(Vector3(0.0, 0.0, 7.2), TOUGH)
	var weak := _dummy(Vector3(3.0, 0.0, 3.0))
	_effects.cast(&"heartburst")
	check_near(_lost(near), 60.0, "2 m away: 60 damage")
	check_near(_lost(edge), 60.0, "6.9 m away: inside the 7 m radius")
	check_near(_lost(far), 0.0, "7.2 m away: outside")
	check(weak.health.is_dead(), "a 60 hp enemy dies of it")
	check(near.knockback_velocity().is_equal_approx(Vector3(0.0, 0.0, -16.0)), "thrown at 16 m/s: %s" % near.knockback_velocity())
	check(edge.knockback_velocity().is_equal_approx(Vector3(-16.0, 0.0, 0.0)), "away from the player: %s" % edge.knockback_velocity())
	_finish()
	return true


## §8яу.3 (task 50): «Синтез» is overclocked always - its +10 is its shot's (the
## drum's, test_drum_presets, test_overclock50); the cast alone adds none.
func test_heartburst_s_cast_adds_no_psychosis() -> bool:
	_stage(true)
	var near := _dummy(Vector3(0.0, 0.0, -2.0), TOUGH)
	check_near(_controller.psychosis_total(), 9.0, "psychosis 9 before the cast")
	_effects.cast(&"heartburst")
	check(not Tuning.has_key(&"mod/heartburst_psychosis"), "§8яу.3 no knob of its own")
	check_near(_controller.psychosis_accumulated(), 0.0, "§8яу.3 the cast alone: none")
	check_near(_lost(near), 60.0 * 1.045, "60 damage with the 4.5 % bonus of psychosis 9", 0.01)
	_finish()
	return true


func test_ram_flies_7_metres_and_ploughs_its_lane() -> bool:
	_stage()
	var in_lane := _dummy(Vector3(0.5, 0.0, -3.0))
	var other_side := _dummy(Vector3(-0.7, 0.0, -6.0))
	# Rules §8яш.1 (64.10): one flown at 6 m/s or faster into another hits both - `in_lane`, thrown
	# forward-right at 10 m/s, would hit a dummy 1.2 m right of the line ahead of it (30 + 30 = its 60:
	# dead). `beside` stands 1.2 m off on the left, behind `other_side`: nobody's flight crosses it.
	var beside := _dummy(Vector3(-1.2, 0.0, -3.5))
	var beyond := _dummy(Vector3(0.0, 0.0, -9.0))
	var behind := _dummy(Vector3(0.0, 0.0, 2.0))
	_player.health.invulnerable = false
	_effects.cast(&"ram")
	check(_player.is_launching(), "the player is in flight")
	check(_player.health.invulnerable, "and cannot be hurt in it")
	check(_effects.is_ramming(), "the ram is on")
	await physics_frames(8)
	check(_player.is_launching(), "still flying at 0.13 s")
	check(_player.global_position.z < -2.0 and _player.global_position.z > -5.0, "about half way: %s" % _player.global_position)
	await physics_frames(14)
	check(not _player.is_launching(), "landed after 0.27 s")
	check(not _effects.is_ramming(), "the ram is over")
	check_near(_player.global_position.z, -7.0, "7 m along the aim", 0.05)
	check_near(_player.global_position.x, 0.0, "straight", 0.05)
	check_near(_lost(in_lane), 30.0, "0.5 m off the line: 30 damage, once")
	check_near(_lost(other_side), 30.0, "0.7 m off on the other side: 30 damage, once")
	check_near(_lost(beside), 0.0, "1.2 m off: outside the 1.6 m lane")
	check_near(_lost(beyond), 0.0, "9 m ahead: the flight ends at 7")
	check_near(_lost(behind), 0.0, "behind the start: not in the way")
	check_eq(_hits.size(), 2, "two hits in all")
	for hit in _hits:
		check_eq(hit.tag, &"ram", "tagged with the module")
		check_near(hit.knockback, 10.0, "pushed at 10 m/s")
		check(hit.direction.z < -0.1, "forward: %s" % hit.direction)
	if _hits.size() == 2:
		check(_hits[0].direction.x > 0.1, "the one on the right is thrown to the right: %s" % _hits[0].direction)
		check(_hits[1].direction.x < -0.1, "the one on the left to the left: %s" % _hits[1].direction)
	_finish()
	return true


func test_ram_stops_at_a_wall() -> bool:
	_stage()
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 3.0, 1.0)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, -4.0)
	add_node(wall)
	var before_wall := _dummy(Vector3(0.3, 0.0, -2.0))
	var past_wall := _dummy(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_effects.cast(&"ram")
	await physics_frames(22)
	check(not _effects.is_ramming(), "the ram is over")
	check(_player.global_position.z > -3.5, "the player stopped at the wall: %s" % _player.global_position)
	check(_player.global_position.z < -2.5, "having flown up to it: %s" % _player.global_position)
	check_near(_lost(before_wall), 30.0, "the enemy before the wall was hit")
	check_near(_lost(past_wall), 0.0, "the one behind it was not: the lane ends where the flight did")
	_finish()
	return true


func test_uppercut_hits_the_arc_and_leaves_them_helpless() -> bool:
	_stage()
	var ahead := _dummy(Vector3(0.0, 0.0, -2.5))
	# 50 degrees off the aim, 2 m away: inside the 120 degree arc.
	var inside := _dummy(Vector3(sin(deg_to_rad(50.0)), 0.0, -cos(deg_to_rad(50.0))) * 2.0)
	# 70 degrees off: outside.
	var outside := _dummy(Vector3(-sin(deg_to_rad(70.0)), 0.0, -cos(deg_to_rad(70.0))) * 2.0)
	var too_far := _dummy(Vector3(0.0, 0.0, -3.4))
	var behind := _dummy(Vector3(0.0, 0.0, 1.5))
	_effects.cast(&"uppercut")
	check_near(_lost(ahead), 15.0, "2.5 m ahead: 15 damage")
	check_near(_lost(inside), 15.0, "50 degrees off the aim: 15 damage")
	check_near(_lost(outside), 0.0, "70 degrees off: outside the arc")
	check_near(_lost(too_far), 0.0, "3.4 m ahead: out of the 3 m reach")
	check_near(_lost(behind), 0.0, "behind: not hit")
	check(ahead.is_stunned() and inside.is_stunned(), "those hit are helpless")
	check(not outside.is_stunned() and not too_far.is_stunned() and not behind.is_stunned(), "the rest are not")
	check(ahead.knockback_velocity().is_zero_approx(), "the uppercut does not push")
	await physics_frames(54)
	check(ahead.is_stunned(), "still helpless at 0.9 s")
	await physics_frames(12)
	check(not ahead.is_stunned(), "on their feet after 1 s")
	_finish()
	return true


func test_uppercut_stuns_the_brute_too() -> bool:
	_stage()
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.position = Vector3(0.0, 0.0, -2.0)
	add_node(brute)
	_effects.cast(&"uppercut")
	check_near(_lost(brute), 15.0, "the brute takes 15")
	check(brute.is_stunned(), "and is helpless like anybody else")
	_finish()
	return true


func test_chain_jumps_to_four_targets() -> bool:
	_stage()
	var line: Array[Dummy] = []
	for i in 6:
		line.append(_dummy(Vector3(0.0, 0.0, -5.0 - 3.0 * i)))
	_effects.cast(&"chain")
	for i in 4:
		check_near(_lost(line[i]), 35.0, "target %d of the chain: 35 damage" % (i + 1))
		check(line[i].is_stunned(), "target %d is stunned" % (i + 1))
	for i in [4, 5]:
		check_near(_lost(line[i]), 0.0, "enemy %d: the chain ends after four" % (i + 1))
		check(not line[i].is_stunned(), "enemy %d is not stunned" % (i + 1))
	check_eq(_hits.size(), 4, "four hits, nobody twice")
	for hit in _hits:
		check_eq(hit.tag, &"chain", "tagged with the module")
		check_near(hit.knockback, 0.0, "the chain does not push")
	await physics_frames(12)
	check(line[0].is_stunned(), "still stunned at 0.2 s")
	await physics_frames(12)
	check(not line[0].is_stunned(), "over after 0.3 s")
	_finish()
	return true


func test_chain_takes_the_nearest_and_respects_its_ranges() -> bool:
	_stage()
	# The nearest first, whatever the aim; then the nearest to that one.
	var nearest := _dummy(Vector3(3.0, 0.0, 0.0))
	var second := _dummy(Vector3(6.0, 0.0, 0.0))
	var third := _dummy(Vector3(6.0, 0.0, 4.0))
	# 6 m from the third: one jump is 5 m at most.
	var out_of_jump := _dummy(Vector3(6.0, 0.0, 10.0))
	_effects.cast(&"chain")
	check_eq(_hits.size(), 3, "three targets")
	check_near(_lost(nearest), 35.0, "the nearest enemy is hit")
	check_near(_lost(second), 35.0, "then the one nearest to it")
	check_near(_lost(third), 35.0, "then the next")
	check_near(_lost(out_of_jump), 0.0, "6 m from the last one is too far for a jump")
	if _hits.size() == 3:
		check(_hits[0].direction.is_equal_approx(Vector3(1.0, 0.0, 0.0)), "the first bolt comes from the player")
		check(_hits[2].direction.is_equal_approx(Vector3(0.0, 0.0, 1.0)), "the third from the second target")
	_finish()
	return true


func test_chain_needs_a_first_target_within_7_metres() -> bool:
	_stage()
	var far := _dummy(Vector3(0.0, 0.0, -7.3))
	var further := _dummy(Vector3(0.0, 0.0, -9.0))
	_effects.cast(&"chain")
	check_eq(_hits.size(), 0, "nobody within 7 m: nobody is hit")
	check_near(_lost(far) + _lost(further), 0.0, "no damage")
	_player.teleport(Vector3(0.0, 0.0, -0.5))
	_effects.cast(&"chain")
	check_near(_lost(far), 35.0, "6.8 m away: the first target")
	check_near(_lost(further), 35.0, "and the bolt jumps on")
	_finish()
	return true


func test_arson_burns_its_strip_for_3_seconds() -> bool:
	_stage()
	var inside := _dummy(Vector3(1.0, 0.0, -2.5))
	var far_end := _dummy(Vector3(-1.4, 0.0, -4.9))
	var beside := _dummy(Vector3(1.8, 0.0, -2.5))
	var beyond := _dummy(Vector3(0.0, 0.0, -5.4))
	var behind := _dummy(Vector3(0.0, 0.0, 0.6))
	_effects.cast(&"arson")
	check_eq(_effects.zone_count(), 1, "a zone of fire appears")
	check_near(_lost(inside), 3.0, "the first tick lands at once: 3 damage")
	for tick in range(2, 13):
		_effects.advance(0.25)
		check_near(_lost(inside), 3.0 * tick, "tick %d at %s s" % [tick, 0.25 * (tick - 1)])
	check_near(_lost(far_end), 36.0, "the far corner of the 5 x 3 m strip burns the same")
	check_eq(_effects.zone_count(), 1, "the fire is still there at 2.75 s")
	_effects.advance(0.25)
	check_eq(_effects.zone_count(), 0, "and gone at 3 s")
	_effects.advance(1.0)
	check_near(_lost(inside), 36.0, "12 ticks of 3 in all")
	check_near(_lost(beside), 0.0, "1.8 m off the middle: outside the 3 m width")
	check_near(_lost(beyond), 0.0, "5.4 m ahead: past the 5 m length")
	check_near(_lost(behind), 0.0, "behind the player: not in the fire")
	check_near(_player.health.hp, 100.0, "the fire does not burn the player")
	for hit in _hits:
		check_eq(hit.tag, &"arson", "tagged with the module")
		check_near(hit.knockback, 0.0, "fire does not push")
	_finish()
	return true


func test_arson_burns_whoever_walks_in_and_stays_where_it_was_lit() -> bool:
	_stage()
	var walker := _dummy(Vector3(6.0, 0.0, -2.0))
	_effects.cast(&"arson")
	_effects.advance(0.25)
	check_near(_lost(walker), 0.0, "outside the fire: no damage")
	walker.global_position = Vector3(0.0, 0.0, -2.0)
	_effects.advance(0.25)
	check_near(_lost(walker), 3.0, "walked in: the next tick burns")
	# The player leaves and turns: the strip stays.
	_player.teleport(Vector3(10.0, 0.0, 10.0))
	_player.set_aim_override(Vector3(1.0, 0.0, 0.0))
	_effects.advance(0.25)
	check_near(_lost(walker), 6.0, "the fire stays where it was lit")
	walker.global_position = Vector3(6.0, 0.0, -2.0)
	_effects.advance(0.25)
	check_near(_lost(walker), 6.0, "walked out: no more damage")
	_effects.clear_zones()
	check_eq(_effects.zone_count(), 0, "a new room puts the fire out")
	_finish()
	return true


func test_stim_heals_30() -> bool:
	_stage()
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	check_near(_player.health.hp, 50.0, "the player is at 50")
	_effects.cast(&"stim")
	check_near(_player.health.hp, 80.0, "+30 health")
	_effects.cast(&"stim")
	check_near(_player.health.hp, 100.0, "not above the maximum")
	_effects.cast(&"stim")
	check_near(_player.health.hp, 100.0, "at full health it changes nothing")
	_finish()
	return true


func test_casing_absorbs_two_hits() -> bool:
	_stage()
	_effects.cast(&"casing")
	check_eq(_player.get_casing(), 2, "two charges")
	check(not _player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA)), "the first hit is absorbed whole")
	check_near(_player.health.hp, 100.0, "no damage")
	check_eq(_player.get_casing(), 1, "one charge left")
	_effects.cast(&"casing")
	check_eq(_player.get_casing(), 2, "a second cast tops it up to two, not three")
	# An absorbed hit gives the i-frames of a hit (rules §4): the next one comes after them.
	await seconds(0.65)
	_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	await seconds(0.65)
	_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(_player.get_casing(), 0, "both charges spent")
	check_near(_player.health.hp, 100.0, "still no damage")
	await seconds(0.65)
	check(_player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA)), "the third hit lands")
	check_near(_player.health.hp, 75.0, "25 damage")
	_finish()
	return true


func test_rage_doubles_the_fists_for_5_seconds() -> bool:
	_stage(true)
	check_near(Tuning.f(FISTS_KEY, 1.0), 1.0, "plain fists before")
	_effects.cast(&"rage")
	check(_effects.is_raging(), "rage is on")
	check_near(Tuning.f(FISTS_KEY, 1.0), 2.0, "fists hit twice as hard")
	check_near(_controller.psychosis_accumulated(), 6.0, "+6 psychosis")
	_effects.advance(4.9)
	check_near(Tuning.f(FISTS_KEY, 1.0), 2.0, "still doubled at 4.9 s")
	_effects.advance(0.2)
	check(not _effects.is_raging(), "over after 5 s")
	check_near(Tuning.f(FISTS_KEY, 1.0), 1.0, "the fists are plain again")
	check(not Tuning.has_modifiers(FISTS_KEY), "the modifier is gone")
	_finish()
	return true


func test_rage_cast_again_starts_its_time_over() -> bool:
	_stage(true)
	_effects.cast(&"rage")
	_effects.advance(3.0)
	_effects.cast(&"rage")
	check_near(Tuning.f(FISTS_KEY, 1.0), 2.0, "doubled, not quadrupled")
	check_near(_effects.rage_left(), 5.0, "5 s from the second cast")
	check_near(_controller.psychosis_accumulated(), 12.0, "each cast adds 6 psychosis")
	_effects.advance(4.9)
	check(_effects.is_raging(), "still on 7.9 s after the first cast")
	_effects.advance(0.2)
	check(not _effects.is_raging(), "over 5 s after the second")
	check_near(Tuning.f(FISTS_KEY, 1.0), 1.0, "the fists are plain again")
	_finish()
	return true


func test_rage_ends_with_the_player_and_with_the_scene() -> bool:
	_stage()
	_effects.cast(&"rage")
	check_near(Tuning.f(FISTS_KEY, 1.0), 2.0, "doubled")
	_player.health.invulnerable = false
	_player.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_AREA))
	check(_player.health.is_dead(), "the player died")
	check(not _effects.is_raging(), "rage ends with him")
	check_near(Tuning.f(FISTS_KEY, 1.0), 1.0, "the modifier is taken off")
	_finish()
	_stage()
	_effects.cast(&"rage")
	check(Tuning.has_modifiers(FISTS_KEY), "doubled again in a new scene")
	_effects.free()
	check(not Tuning.has_modifiers(FISTS_KEY), "removing the effects takes the modifier off")
	_finish()
	return true


func test_rewind_returns_to_3_seconds_ago() -> bool:
	_stage()
	var first := Vector3(2.0, 0.0, 3.0)
	var second := Vector3(-4.0, 0.0, 1.0)
	var third := Vector3(5.0, 0.0, -6.0)
	_effects.reset_history()
	_player.health.invulnerable = false
	_player.health.apply_hit(HitInfo.make(40.0, HitInfo.KIND_AREA))
	_player.teleport(first)
	for i in 10:
		_effects.advance(0.1)
	# At 1 s: the player has moved and lost 20 more.
	_player.teleport(second)
	_player.health.invulnerable = false
	_player.health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_AREA))
	for i in 10:
		_effects.advance(0.1)
	_player.teleport(third)
	for i in 15:
		_effects.advance(0.1)
	check_near(_player.health.hp, 40.0, "40 health now, 3.5 s in")
	check_near(_effects.history_span(), 3.0, "the history goes 3 s back", 0.11)
	_effects.cast(&"rewind")
	check(_player.global_position.is_equal_approx(first), "back where the player was 3 s ago: %s" % _player.global_position)
	check_near(_player.health.hp, 60.0, "with the health of that moment")
	_finish()
	return true


func test_rewind_with_a_short_history_goes_to_its_start() -> bool:
	_stage()
	var entry := Vector3(1.0, 0.0, 6.0)
	_player.teleport(entry)
	# A new room: what was before it is forgotten.
	_effects.reset_history()
	check_near(_effects.history_span(), 0.0, "no history right after the room is entered")
	for i in 10:
		_effects.advance(0.1)
	_player.teleport(Vector3(-3.0, 0.0, -2.0))
	for i in 5:
		_effects.advance(0.1)
	_effects.cast(&"rewind")
	check(_player.global_position.is_equal_approx(entry), "1.5 s of history: back to its earliest point: %s" % _player.global_position)
	_finish()
	return true


func test_rewind_never_lowers_health_and_survives_no_history() -> bool:
	_stage()
	_effects.reset_history()
	_player.health.invulnerable = false
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	for i in 20:
		_effects.advance(0.1)
	_player.health.heal(40.0)
	for i in 5:
		_effects.advance(0.1)
	_effects.cast(&"rewind")
	check_near(_player.health.hp, 90.0, "health was 50 then and is 90 now: it stays 90")
	var here := Vector3(4.0, 0.0, 4.0)
	_player.teleport(here)
	_effects.reset_history()
	_effects.cast(&"rewind")
	check(_player.global_position.is_equal_approx(here), "no history at all: the player stays")
	_finish()
	return true


func test_ram_and_rewind_break_the_grab() -> bool:
	_stage()
	var grab := _player.weapon_mount.get_node_or_null(^"Grab")
	if grab != null:
		# The real grab is in place: hold a dummy and see the hold break at the cast.
		_dummy(Vector3(0.0, 0.0, -1.2), TOUGH)
		await physics_frames(2)
		grab.call(&"try_grab")
		check(grab.call(&"is_holding"), "the grab holds the dummy")
		_effects.cast(&"wave")
		_effects.cast(&"stim")
		check(grab.call(&"is_holding"), "a wave and a stim leave the hold alone")
		# No history: the rewind moves nobody, the hold breaks all the same.
		_effects.reset_history()
		_effects.cast(&"rewind")
		check(not grab.call(&"is_holding"), "a rewind breaks the hold")
		grab.call(&"try_grab")
		check(grab.call(&"is_holding"), "the dummy is taken again")
		_effects.cast(&"ram")
		check(not grab.call(&"is_holding"), "a ram breaks the hold at the cast")
		await physics_frames(20)
		_finish()
		return true
	var probe := GrabProbe.new()
	probe.name = "Grab"
	_player.weapon_mount.add_child(probe)
	_effects.cast(&"wave")
	_effects.cast(&"stim")
	check_eq(probe.reasons.size(), 0, "a wave and a stim leave the grab alone")
	_effects.cast(&"rewind")
	var broken: Array[StringName] = [&"broken"]
	check_eq(probe.reasons, broken, "a rewind breaks the hold")
	_effects.cast(&"ram")
	broken.append(&"broken")
	check_eq(probe.reasons, broken, "and so does a ram")
	await physics_frames(20)
	_finish()
	return true


func test_psychosis_bonus_multiplies_module_damage() -> bool:
	_stage(true)
	_controller.add_psychosis(91.0)
	check_near(_controller.psychosis_total(), 100.0, "psychosis 100")
	check_near(Tuning.f(DAMAGE_KEY, 1.0), 1.5, "the bonus is +50 %")
	var near := _dummy(Vector3(0.0, 0.0, -2.0), TOUGH)
	_effects.cast(&"wave")
	check_near(_lost(near), 45.0, "the wave: 30 x 1.5")
	_effects.cast(&"uppercut")
	check_near(_lost(near), 45.0 + 22.5, "the uppercut: 15 x 1.5")
	_effects.cast(&"chain")
	check_near(_lost(near), 67.5 + 52.5, "the chain: 35 x 1.5")
	_effects.cast(&"arson")
	check_near(_lost(near), 120.0 + 4.5, "a tick of fire: 3 x 1.5")
	_controller.relieve_rest()
	_effects.advance(0.25)
	check_near(_lost(near), 124.5 + 3.0 * 1.375, "the next tick goes by psychosis 75", 0.01)
	_finish()
	return true


func test_a_shot_of_the_drum_casts_the_module() -> bool:
	_stage(true)
	Tuning.set_value(&"drum/mode", 1.0)
	var near := _dummy(Vector3(0.0, 0.0, -3.0))
	check(_controller.fire(), "the revolver fires chamber 1")
	check_near(_lost(near), 30.0 * 1.045, "the wave hit: 30 with the bonus of psychosis 9", 0.01)
	check(near.knockback_velocity().length() > 13.0, "and threw the enemy")
	_finish()
	return true


func test_enemies_under_their_spawn_mark_are_left_alone() -> bool:
	_stage()
	var spawning := _dummy(Vector3(0.0, 0.0, -2.0))
	spawning.spawn_in(5.0)
	var active: Array[Dummy] = []
	for i in 4:
		active.append(_dummy(Vector3(0.0, 0.0, -4.0 - 2.0 * i)))
	_effects.cast(&"chain")
	check_near(_lost(spawning), 0.0, "the one under its mark is not a target")
	check(not spawning.is_stunned(), "nor stunned")
	for i in 4:
		check_near(_lost(active[i]), 35.0, "active enemy %d is hit: the bolt spent none of its four jumps on the mark" % (i + 1))
	_effects.cast(&"wave")
	check(spawning.knockback_velocity().is_zero_approx(), "a wave does not push it either")
	_finish()
	return true


func test_a_dead_player_casts_nothing() -> bool:
	_stage()
	var near := _dummy(Vector3(0.0, 0.0, -2.0))
	_player.health.invulnerable = false
	_player.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_AREA))
	for id in ModuleDb.ids():
		_effects.cast(id)
	check_near(_lost(near), 0.0, "no module of a dead player hurts anybody")
	check_eq(_effects.zone_count(), 0, "no fire is lit")
	check(not _effects.is_raging(), "no rage starts")
	_finish()
	return true


## Task 41 (rules §2.13, the lead's [РЕШЕНИЕ]: the ram a dash along the aim): a
## room of 20 x 20 m round the player with the shaft 3 m across on the ram's 7 m.
func _shaft_room(shaft: Rect2) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"ram_shaft_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = shaft
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


## Task 41: the ram ending on the floor past the shaft (z -4 to -1) carried him
## over it - no fall, its 7 m flown, the one past the shaft in its lane struck.
func test_ram_ending_past_a_hole_carries_him_over() -> bool:
	var arena := _shaft_room(Rect2(-1.5, -4.0, 3.0, 3.0))
	_stage()
	var past := _dummy(Vector3(0.3, 0.0, -5.5))
	var fell: Array[Vector3] = []
	var on_fell := func(at: Vector3) -> void: fell.append(at)
	Events.player_fell.connect(on_fell)
	await physics_frames(2)
	var hp := _player.health.hp
	_effects.cast(&"ram")
	await physics_frames(24)
	Events.player_fell.disconnect(on_fell)
	check(not _effects.is_ramming(), "the ram is over")
	check(fell.is_empty(), "§2.13 (task 41) ended past the shaft: no fall")
	check_near(_player.global_position.z, -7.0, "carried over it, 7 m along the aim", 0.05)
	check(not arena.over_pit(_player.global_position, Player.BODY_RADIUS), "on the floor past it: %s" % _player.global_position)
	check_near(_player.health.hp, hp, "no damage", 0.01)
	check_near(_lost(past), 30.0, "its lane past the shaft struck")
	_finish()
	return true


## Task 41: the ram ending over the shaft (z -8.5 to -5.5) - he falls as it ends,
## where it ended: 25, back on the floor by its edge; the same stopped over it by
## the wall (the shaft at the room's wall, z -10 to -7).
func test_ram_ending_over_a_hole_drops_him() -> bool:
	for shaft: Rect2 in [Rect2(-1.5, -8.5, 3.0, 3.0), Rect2(-1.5, -10.0, 3.0, 3.0)]:
		var arena := _shaft_room(shaft)
		_stage()
		if shaft.position.y < -9.0:
			# 3.4 m nearer the wall: its 7 m run into it over the shaft.
			_player.teleport(Vector3(0.0, 0.0, -3.4))
		var fell: Array[Vector3] = []
		var fell_tick := [-1]
		var on_fell := func(at: Vector3) -> void:
			fell.append(at)
			fell_tick[0] = Engine.get_physics_frames()
		var landed_tick := [-1]
		var watch := func() -> void:
			if landed_tick[0] < 0 and not _player.is_launching():
				landed_tick[0] = Engine.get_physics_frames()
		Events.player_fell.connect(on_fell)
		await physics_frames(2)
		var hp := _player.health.hp
		_effects.cast(&"ram")
		await physics_frames(1)
		tree.physics_frame.connect(watch)
		await physics_frames(24)
		tree.physics_frame.disconnect(watch)
		Events.player_fell.disconnect(on_fell)
		var label := "the shaft z %.1f..%.1f" % [shaft.position.y, shaft.end.y]
		check_eq(fell.size(), 1, "§2.13 (task 41) %s: the ram ended over it, he falls" % label)
		check_near(hp - _player.health.hp, 25.0, "%s: 25 damage, its i-frames notwithstanding" % label, 0.01)
		if fell.size() == 1:
			check(arena.over_pit(fell[0]), "%s: down where it ended: %s" % [label, fell[0]])
			if shaft.position.y < -9.0:
				check(fell[0].z < -9.5, "%s: the wall stopped it over the shaft: %s" % [label, fell[0]])
			# The tick its flight ended (physics_frame comes before the tick's nodes: the next one's).
			check_eq(landed_tick[0] - 1, fell_tick[0], "%s: down on the tick its flight ended" % label)
		check(not arena.over_pit(_player.global_position, Player.BODY_RADIUS), "%s: back on the floor by its edge: %s" % [label, _player.global_position])
		check(_player.global_position.z > shaft.end.y, "%s: this side of it: %s" % [label, _player.global_position])
		_finish()
		for node: Node in [arena, _player, _controller, _effects]:
			node.queue_free()
		await physics_frames(2)
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)
