## Acceptance, rules §8яу.19 and §8яу.32 (task 50, slice 2; the author: «почти все каморы имеют не
## сильно большой АОЕ / возможно нужно будет добавить дальнобойных и будет интереснее»): the two
## long-range chambers and «Белый шум», in a fight of the real game (main.tscn, the drum's loop), fired
## as the player fires them - RMB (for the two with a direction: the aim, then the shot, task 51.8).
## - «Гиперболоид» (`rail`): 40 to each on the line - it kills every light enemy of tier 1 (the creep
##   30, the healer 35, the shooter 40), the shooter standing behind a creep too; no push; it breaks
##   the armour (a brute's) and the shield (an elite's) of each it touches; reflashed - 60;
## - «Гарпун» (`harpoon`): the first on the line takes 30, loses its armour, flies to the hero up to
##   1.5 m before him and is stunned there 1.5 s; the one behind it is untouched; a brute is pulled
##   twice slower; the Trio and the fused one are not pulled - the damage, and for the fused a stun of
##   0.5 s (the Trio answers a stun her own way, §7а.5); reflashed - 45, a stun of 2.25 s;
## - «Белый шум» (`white_noise`): at once (no direction), 15 to every enemy on screen, no push,
##   reflashed always: +10 of psychosis a shot.
## Not here: the hook's pull over a shaft (the pulled one falls) - no room of the test has one on a
## line; the beam's and the hook's metres and the wall are game-developer's test_reach50 and the
## shapes of test_qa_aim51; «Белый шум» bought from the engineer - test_qa_augments, test_qa_meta18.
## Read by the code's names: Brute.armor() (is_intact()), Enemy.guard_of(EliteShield), is_stunned().
extends "res://tests/qa/qa_fight51.gd"

const KNOBS := {
	&"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
}
const RAIL := 40.0
const RAIL_REFLASHED := 60.0
const HOOK := 30.0
const HOOK_REFLASHED := 45.0
const HOOK_STOP := 1.5
const HOOK_STUN := 1.5
const HOOK_STUN_REFLASHED := 2.25
const HOOK_STUN_BOSS := 0.5
const NOISE := 15.0
const SHOT_PSYCHOSIS := 10.0
const BOSS := "res://enemies/boss.tscn"
const FUSED := "res://enemies/fused.tscn"


## `id` under the hammer fired by RMB: a directed chamber's two presses (the aim, the shot).
func _fire(id: StringName, way: Vector3) -> void:
	check(await _to(id), "control: `%s` under the hammer, charged" % id)
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	var shots := fired.size()
	await tap(&"grab")
	await physics_frames(2)
	if _strike.is_aiming():
		await tap(&"grab")
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(id, shots).size(), 1, "control: `%s` fired by RMB" % id)


## The hits of the chamber on `enemy` since `from`: not the strike's fist.
func _shot_hits(enemy: Variant, from: int) -> Array[Dictionary]:
	return hits_on(enemy, from).filter(func(h: Dictionary) -> bool: return h["tag"] != &"strike")


func _amounts(hits: Array[Dictionary]) -> Array:
	return hits.map(func(h: Dictionary) -> float: return h["amount"])


## How long `enemy` stays stunned from now, s (at most `limit`).
func _stunned_for(enemy: Enemy, limit: float) -> float:
	var from := clock.now
	while is_instance_valid(enemy) and enemy.is_stunned() and clock.now - from < limit:
		await physics_frames(1)
	return clock.now - from


## «Гиперболоид»: the line of the light enemies of tier 1 at their own health - the creep, the shooter
## behind it, the healer behind them - dies by one beam; a brute's armour and an elite's shield are
## broken by it; no push; reflashed - 60.
func test_the_beam_kills_the_light_ones_on_its_line_and_breaks_the_armour() -> bool:
	await _setup(50321, KNOBS.merged({&"creep/hp": 30.0}, true))
	var way := _open_way(7.0)
	check(way != Vector3.ZERO, "control: 7 m of open floor from the centre")
	if way == Vector3.ZERO:
		await finish()
		return true
	var side := way.cross(Vector3.UP).normalized()
	check(await _put(1, &"rail"), "control: «Гиперболоид» in the drum")
	var creep := await _enemy(&"creep", _centre + way * 3.5)
	var shooter := await _enemy(&"shooter", _centre + way * 5.0)
	var healer := await _enemy(&"support", _centre + way * 6.5)
	var beside := await _enemy(&"creep", _centre + way * 4.0 + side * 2.5)
	check_near(hp_of(creep), 30.0, "control: the creep's 30", 0.01)
	check_near(hp_of(shooter), 40.0, "control: the shooter's 40", 0.01)
	check_near(hp_of(healer), 35.0, "control: the healer's 35", 0.01)
	var from := enemy_hits.size()
	var dead := deaths.size()
	# The dead are freed soon: what the beam took of each kept by its id as it lands.
	var rows: Array = [[creep.get_instance_id(), "the creep"], [shooter.get_instance_id(), "the shooter behind the creep"], [healer.get_instance_id(), "the healer behind them"]]
	var landed := {}
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if hit.tag != &"strike":
			var id := enemy.get_instance_id()
			landed[id] = (landed.get(id, []) as Array) + [hit.amount]
	Events.enemy_hit.connect(on_hit)
	await _fire(&"rail", way)
	Events.enemy_hit.disconnect(on_hit)
	var died: Array = []
	for index in range(dead, deaths.size()):
		died.append(int(deaths[index]["id"]))
	for row: Array in rows:
		var took: Array = landed.get(row[0], [])
		check(took.size() == 1 and is_equal_approx(float(took[0]), RAIL), "§8яу.32 «Гиперболоид»: 40 to %s on the line: %s" % [row[1], took])
		check(died.has(row[0]), "§8яу.32 «Гиперболоид» kills %s" % row[1])
	check_eq(deaths.size() - dead, 3, "§8яу.32 one beam, three light enemies dead")
	check(_shot_hits(beside, from).is_empty() and hp_of(beside) > 0.0, "§8яу.32 the one 2.5 m beside the line untouched")
	# The armour and the shield; no push; reflashed.
	var brute := await _enemy(&"brute", _centre + way * 4.5) as Brute
	# An elite with her shield (test_qa_guards10's way).
	var elite: Enemy = ROLE_SCENES[&"creep"].instantiate()
	elite.setup(null, arena.nav)
	elite.make_elite()
	elite.call(&"give_shield")
	elite.position = _centre + way * 6.5
	waves.add_child(elite)
	waves.call(&"_track", elite)
	await game_seconds(1.5)
	elite.global_position = _centre + way * 6.5
	var armour := brute.armor()
	var shield := elite.guard_of(EliteShield) as EliteShield
	check(armour != null and armour.is_intact(), "control: the brute armoured (§8в.13)")
	check(shield != null and shield.is_intact(), "control: the elite's shield (§8в.14)")
	from = enemy_hits.size()
	var brute_at := brute.global_position
	await _fire(&"rail", way)
	check(armour != null and not armour.is_intact(), "§8яу.32 «Гиперболоид» breaks the armour of the brute on its line")
	check(shield != null and not shield.is_intact(), "§8яу.32 «Гиперболоид» breaks the shield of the elite on its line")
	var on_brute := _shot_hits(brute, from)
	check(on_brute.size() == 1 and is_equal_approx(float(on_brute[0]["amount"]), RAIL), "§8яу.32 and its 40 to the brute whole: %s" % [_amounts(on_brute)])
	check(flat_distance(brute.global_position, brute_at) < 0.3, "§8яу.32 «Гиперболоид»: no push (the brute moved %.2f m)" % flat_distance(brute.global_position, brute_at))
	check(await _put(1, &"rail", true), "control: «Гиперболоид» reflashed")
	from = enemy_hits.size()
	await _fire(&"rail", way)
	on_brute = _shot_hits(brute, from)
	check(on_brute.size() == 1 and is_equal_approx(float(on_brute[0]["amount"]), RAIL_REFLASHED), "§8яу.32 reflashed «Гиперболоид»: 60: %s" % [_amounts(on_brute)])
	await finish()
	return true


## The pull of the hook on `enemy` standing `off` m down `way`: [what the hook took, the pull's
## seconds from its first move to its stop, how far from the hero it stopped].
func _hooked(enemy: Enemy, way: Vector3, off: float) -> Array:
	enemy.global_position = _centre + way * off
	enemy.clear_knockback()
	await physics_frames(2)
	var stood := enemy.global_position
	var from := enemy_hits.size()
	check(await _to(&"harpoon"), "control: «Гарпун» under the hammer, charged")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(2)
	await tap(&"grab")
	var moved_at := -1.0
	var stopped_at := -1.0
	var last := stood
	var until := clock.now + 2.5
	while clock.now < until and stopped_at < 0.0:
		await physics_frames(1)
		if not is_instance_valid(enemy):
			break
		var now := enemy.global_position
		if moved_at < 0.0 and flat_distance(now, stood) > 0.15:
			moved_at = clock.now - TICK
		elif moved_at >= 0.0 and flat_distance(now, last) < 0.02:
			stopped_at = clock.now - TICK
		last = now
	var took := _shot_hits(enemy, from)
	var amount := float(took[0]["amount"]) if not took.is_empty() else 0.0
	return [amount, stopped_at - moved_at if moved_at >= 0.0 and stopped_at >= 0.0 else -1.0, flat_distance(enemy.global_position, player.global_position) if is_instance_valid(enemy) else -1.0]


## «Гарпун»: the first on the line - 30, to 1.5 m before the hero, stunned 1.5 s; the one behind it
## untouched; a brute loses its armour and comes twice slower; reflashed - 45, a stun of 2.25 s.
func test_the_hook_brings_the_first_on_its_line_to_the_fists() -> bool:
	await _setup(50322, KNOBS)
	var way := _open_way(7.0)
	check(way != Vector3.ZERO, "control: 7 m of open floor from the centre")
	if way == Vector3.ZERO:
		await finish()
		return true
	check(await _put(1, &"harpoon"), "control: «Гарпун» in the drum")
	var first := await _enemy(&"creep", _centre + way * 5.0)
	var second := await _enemy(&"creep", _centre + way * 6.8)
	var second_from := enemy_hits.size()
	var pulled: Array = await _hooked(first, way, 5.0)
	check_near(float(pulled[0]), HOOK, "§8яу.32 «Гарпун»: the first on the line takes 30", 0.01)
	check(float(pulled[2]) >= HOOK_STOP - 0.2 and float(pulled[2]) <= HOOK_STOP + 0.45, "§8яу.32 «Гарпун»: pulled to 1.5 m before the hero: %.2f m" % float(pulled[2]))
	check(first.is_stunned(), "§8яу.32 «Гарпун»: stunned where it came")
	var stun := float(pulled[1]) + await _stunned_for(first, 3.0)
	check(_shot_hits(second, second_from).is_empty() and flat_distance(second.global_position, _centre + way * 6.8) < 0.3, "§8яу.32 «Гарпун»: the one behind the first untouched, where it stood")
	check(float(pulled[1]) > 0.0, "control: the creep's pull timed: %.2f s" % float(pulled[1]))
	# The stun runs from the hook's bite; where it came it lasts the rest of its 1.5 s.
	check(stun >= HOOK_STUN - 0.25 and stun <= HOOK_STUN + 0.35, "§8яу.32 «Гарпун»: stunned 1.5 s (the pull and the rest: %.2f s)" % stun)
	kill(second)
	# A brute: its armour off, pulled twice slower over the same way.
	first.global_position = _centre - way * 3.0
	var brute := await _enemy(&"brute", _centre + way * 5.0) as Brute
	var armour := brute.armor()
	check(armour != null and armour.is_intact(), "control: the brute armoured")
	var heavy: Array = await _hooked(brute, way, 5.0)
	check_near(float(heavy[0]), HOOK, "§8яу.32 «Гарпун»: the brute takes its 30", 0.01)
	check(armour != null and not armour.is_intact(), "§8яу.32 «Гарпун»: the brute loses its armour")
	check(float(heavy[1]) > 0.0 and float(pulled[1]) > 0.0 and float(heavy[1]) / float(pulled[1]) >= 1.6 and float(heavy[1]) / float(pulled[1]) <= 2.5, "§8яу.32 «Гарпун»: a brute is pulled twice slower: %.2f s against the creep's %.2f s" % [float(heavy[1]), float(pulled[1])])
	kill(brute)
	await game_seconds(1.0)
	# Reflashed.
	check(await _put(1, &"harpoon", true), "control: «Гарпун» reflashed")
	var hot: Array = await _hooked(first, way, 5.0)
	check_near(float(hot[0]), HOOK_REFLASHED, "§8яу.32 reflashed «Гарпун»: 45", 0.01)
	var hot_stun := float(hot[1]) + await _stunned_for(first, 4.0)
	check(hot_stun >= HOOK_STUN_REFLASHED - 0.25 and hot_stun <= HOOK_STUN_REFLASHED + 0.35, "§8яу.32 reflashed «Гарпун»: a stun of 2.25 s (%.2f s)" % hot_stun)
	await finish()
	return true


## «Гарпун» on those it does not pull: the Trio stays where she stood and takes its 30; the fused one
## too, stunned 0.5 s.
func test_the_hook_does_not_pull_a_boss() -> bool:
	await _setup(50323, KNOBS.merged({&"boss/switch_sec_1": 1000.0, &"boss/cook/speed": 0.0}, true))
	var way := _open_way(6.0)
	check(way != Vector3.ZERO, "control: 6 m of open floor from the centre")
	if way == Vector3.ZERO:
		await finish()
		return true
	check(await _put(1, &"harpoon"), "control: «Гарпун» in the drum")
	var boss := await _enemy_of(BOSS, _centre + way * 5.0, false)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	boss.global_position = _centre + way * 5.0
	await physics_frames(2)
	var stood := boss.global_position
	var from := enemy_hits.size()
	check(await _to(&"harpoon"), "control: «Гарпун» under the hammer, charged")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(2)
	await tap(&"grab")
	await game_seconds(STRIKE_OUT + 0.4)
	var took := _shot_hits(boss, from)
	check(took.size() == 1 and is_equal_approx(float(took[0]["amount"]), HOOK), "§8яу.32 «Гарпун» on a boss: its 30: %s" % [_amounts(took)])
	check(flat_distance(boss.global_position, stood) < 0.4, "§8яу.32 «Гарпун» does not pull a boss: she moved %.2f m" % flat_distance(boss.global_position, stood))
	# The fused one (grown into the floor): not pulled either - the damage and a stun of 0.5 s. (The Trio
	# answers a stun her own way, §7а.5: no stun's seconds to measure on her.)
	kill(boss)
	await game_seconds(0.5)
	var fused := await _enemy_of(FUSED, _centre - way * 4.0, false)
	stood = fused.global_position
	from = enemy_hits.size()
	check(await _to(&"harpoon"), "control: «Гарпун» under the hammer, charged")
	place_player(_centre)
	aim(-way)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(2)
	await tap(&"grab")
	var bitten := -1.0
	var free_at := -1.0
	var limit := clock.now + 3.0
	while clock.now < limit and free_at < 0.0:
		await physics_frames(1)
		if bitten < 0.0 and not _shot_hits(fused, from).is_empty():
			bitten = clock.now
			check(fused.is_stunned(), "§8яу.32 «Гарпун» on the fused: stunned by the hook's bite")
		elif bitten >= 0.0 and not fused.is_stunned():
			free_at = clock.now
	check(bitten >= 0.0 and free_at >= 0.0 and absf((free_at - bitten) - HOOK_STUN_BOSS) <= 0.15, "§8яу.32 «Гарпун» on one it does not pull: a stun of 0.5 s (%.2f s)" % (free_at - bitten))
	var on_fused := _shot_hits(fused, from)
	check(on_fused.size() == 1 and is_equal_approx(float(on_fused[0]["amount"]), HOOK), "§8яу.32 «Гарпун» on the fused: its 30: %s" % [_amounts(on_fused)])
	check(flat_distance(fused.global_position, stood) < 0.3, "§8яу.32 «Гарпун» does not pull the fused")
	await finish()
	return true


## «Белый шум»: one RMB - no aim; 15 to every enemy on screen, near and far, no push; reflashed
## always - each shot +10 of psychosis.
func test_white_noise_strikes_everyone_on_screen_and_costs_ten() -> bool:
	await _setup(50324, KNOBS)
	var way := _open_way(6.0)
	check(way != Vector3.ZERO, "control: 6 m of open floor from the centre")
	if way == Vector3.ZERO:
		await finish()
		return true
	var side := way.cross(Vector3.UP).normalized()
	check(await _put(1, &"white_noise"), "control: «Белый шум» in the drum")
	check(drum.drum.is_overclocked_chamber(1), "§8яу.19 «Белый шум» reflashed always")
	var spots: Array[Vector3] = [_centre + way * 5.5, _centre - way * 3.0, _centre + side * 3.5, _centre - side * 3.5]
	var all: Array[Enemy] = []
	for spot in spots:
		all.append(await _enemy(&"creep", spot))
	check(await _to(&"white_noise"), "control: «Белый шум» under the hammer, charged")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	var before := drum.psychosis_total()
	var shots := fired.size()
	var from := enemy_hits.size()
	await tap(&"grab")
	await physics_frames(2)
	check(not _strike.is_aiming(), "task 51.8 «Белый шум» has no direction: no aim, the shot by one press")
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(&"white_noise", shots).size(), 1, "§8яу.19 «Белый шум» fired by RMB")
	for index in all.size():
		var took := _shot_hits(all[index], from)
		check(took.size() == 1 and is_equal_approx(float(took[0]["amount"]), NOISE), "§8яу.19 «Белый шум»: 15 to each enemy on screen (the one %.1f m off): %s" % [flat_distance(spots[index], _centre), _amounts(took)])
		if took.size() == 1:
			check_near(float(took[0]["knockback"]), 0.0, "§8яу.19 «Белый шум»: no push", 0.01)
		check(flat_distance(all[index].global_position, spots[index]) < 0.3, "§8яу.19 «Белый шум»: nobody moved")
	check_near(drum.psychosis_total() - before, SHOT_PSYCHOSIS, "§8яу.19 «Белый шум»: +10 of psychosis a shot", 0.01)
	await finish()
	return true
