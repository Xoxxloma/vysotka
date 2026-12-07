## Acceptance, rules 8як.18 (3544a65; the author: the healer an aura, not a beam - changes §7 and D-039):
##   - an aura of ~5 m round the healer, on the floor a pulsing red ring - a thin contour, no fill;
##   - the enemies inside healed ~4 % of their maximum a second and enraged: +25 % to their attack's pace
##     and their run; the brute's armour not mended; two auras do not add up;
##   - the healer frail, no attack of its own; it keeps to the crowd's middle, not away from the hero;
##   - its death a reward: the aura bursts, the rage drops, the enemies freeze 0.5 s.
## Read by game-developer's names (before his code): the key &"support/aura_radius" (the marker), the
## ring AuraRing under the healer, Enemy.in_aura(), pace() / rest_scale(), Health.heal, the burst AuraBurst
## in the room, Enemy.is_stunned(); the crowd's middle the mean of the room's living enemies but healers.
## PENDING till the marker. §7's beam tests (test_qa_healer) stand down with it.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "&\"support/aura_radius\""
const RADIUS := 5.0
const HEAL_SHARE := 0.04
const RAGE := 0.25
const DEATH_STUN := 0.5
const CREEP_HP := 200.0
const KNOBS := {&"creep/hp": CREEP_HP, &"brute/hp": 2000.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0}
const SPOT := Vector3(0.0, 0.0, 2.0)


func _setup(run_seed: int, extra: Dictionary = {}) -> void:
	await start_main(run_seed, KNOBS.merged(extra, true))
	no_hit_stop()
	await stage()
	place_player(Vector3(-10.0, 0.0, 6.0))
	await physics_frames(2)


static func _wound(enemy: Enemy, share: float) -> void:
	enemy.health.apply_hit(HitInfo.make(enemy.health.max_hp * share, HitInfo.KIND_AREA))


static func _in_aura(enemy: Enemy) -> bool:
	return is_instance_valid(enemy) and bool(enemy.call(&"in_aura"))


## Health gained by each of `enemies` over `seconds`.
func _gains(enemies: Array[Enemy], seconds: float) -> Array[float]:
	var before: Array[float] = []
	for enemy in enemies:
		before.append(enemy.health.hp)
	await game_seconds(seconds)
	var out: Array[float] = []
	for i in enemies.size():
		out.append(enemies[i].health.hp - before[i] if is_instance_valid(enemies[i]) else -1.0)
	return out


## The ring's meshes under the healer: their vertices' distances from the healer on the floor.
static func _ring_reach(healer: Node3D) -> Vector2:
	var ring := healer.find_child("AuraRing", true, false)
	if ring == null:
		return Vector2(-1.0, -1.0)
	var near := INF
	var far := 0.0
	for node in [ring] + ring.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			for point: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at := mesh.global_transform * point
				var off := Vector2(at.x - healer.global_position.x, at.z - healer.global_position.z).length()
				near = minf(near, off)
				far = maxf(far, off)
	return Vector2(near, far) if far > 0.0 else Vector2(-1.0, -1.0)


## Inside heals 4 % a second and is enraged (+25 % pace, the rest after an attack shorter); outside not;
## the healer's own: none; the ring red, about 5 m, a contour (no vertex near its middle), pulsing.
func test_the_aura_heals_and_enrages_inside_only() -> bool:
	if not awaits_text(MARK, "rules 8як.18: the healer's aura (game-developer)"):
		return true
	await _setup(28181)
	var healer := spawn(&"support", SPOT) as Enemy
	var inside := spawn(&"creep", SPOT + Vector3(3.0, 0.0, 0.0))
	var outside := spawn(&"creep", SPOT + Vector3(-7.5, 0.0, 0.0))
	await physics_frames(5)
	_wound(inside, 0.5)
	_wound(outside, 0.5)
	await physics_frames(3)
	check(_in_aura(inside), "§8як.18 the creep 3 m off in the aura")
	check(not _in_aura(outside), "§8як.18 the creep 7.5 m off not in it")
	var gains := await _gains([inside, outside] as Array[Enemy], 2.0)
	check_near(gains[0], CREEP_HP * HEAL_SHARE * 2.0, "§8як.18 inside healed 4 %% of its maximum a second (2 s)", 1.5)
	check_near(gains[1], 0.0, "§8як.18 outside not healed", 0.001)
	var pace_in := float(inside.call(&"pace"))
	var pace_out := float(outside.call(&"pace"))
	check(pace_out > 0.0 and absf(pace_in / pace_out - (1.0 + RAGE)) <= 0.02, "§8як.18 enraged: its run +25 %%: %.3f against %.3f" % [pace_in, pace_out])
	var rest_in := float(inside.call(&"rest_scale"))
	var rest_out := float(outside.call(&"rest_scale"))
	check(rest_in > 0.0 and absf(rest_out / rest_in - (1.0 + RAGE)) <= 0.02, "§8як.18 enraged: its attacks' pace +25 %% (the rest after one shorter): %.3f against %.3f" % [rest_in, rest_out])
	# The ring comes in game-developer's slice 2 (its look): checked once its name is in the code.
	var reach := _ring_reach(healer)
	print("AURA ring: nearest %.2f, farthest %.2f m" % [reach.x, reach.y])
	if not code_holds("\"AuraRing\""):
		pending("§8як.18 the aura's ring - awaits \"AuraRing\" (game-developer's slice 2)")
	else:
		check(reach.y > 0.0, "§8як.18 a ring on the floor round the healer (AuraRing)")
	if reach.y > 0.0:
		check(absf(reach.y - RADIUS) <= 0.4, "§8як.18 the ring ~5 m: %.2f" % reach.y)
		check(reach.x >= reach.y * 0.8, "§8як.18 a thin contour, no fill: its vertices %.2f-%.2f m off" % [reach.x, reach.y])
		var ring := healer.find_child("AuraRing", true, false)
		var colours: Array[Color] = []
		var scales: Array[float] = []
		for i in 6:
			await game_seconds(0.15)
			var meshes := ring.find_children("*", "MeshInstance3D", true, false)
			var mesh := (ring if ring is MeshInstance3D else (meshes[0] if not meshes.is_empty() else null)) as GeometryInstance3D
			var material := mesh.material_override as BaseMaterial3D if mesh != null else null
			if material != null:
				colours.append(material.albedo_color)
			scales.append((ring as Node3D).global_basis.get_scale().x if ring is Node3D else 1.0)
		check(not colours.is_empty() and colours.all(func(c: Color) -> bool: return COLORS.signal_of(Color(c.r, c.g, c.b, 1.0)) == COLORS.RED), "§8як.18 the ring red: %s" % [colours.slice(0, 3)])
		var pulsing := false
		for i in range(1, colours.size()):
			pulsing = pulsing or not colours[i].is_equal_approx(colours[0])
		for i in range(1, scales.size()):
			pulsing = pulsing or not is_equal_approx(scales[i], scales[0])
		check(pulsing, "§8як.18 the ring pulses (its colour or size): %s / %s" % [colours.slice(0, 3), scales.slice(0, 3)])
	# No attack of its own: the hero by it 3 s, nothing from it.
	var from_hits := player_hits.size()
	place_player(healer.global_position + Vector3(1.2, 0.0, 0.0))
	await game_seconds(3.0)
	var its := 0
	for i in range(from_hits, player_hits.size()):
		if player_hits[i].source == healer:
			its += 1
	check_eq(its, 0, "§8як.18 the healer has no attack of its own")
	await finish()
	return true


## Two auras: a creep in both healed and enraged as in one; a brute's armour not mended in it.
func test_two_auras_do_not_add_up_and_the_armour_stays_cracked() -> bool:
	if not awaits_text(MARK, "rules 8як.18: auras do not add up (game-developer)"):
		return true
	# The drum's loop: its brutes armoured (§8в.13) - the armour to watch.
	await _setup(28182, {&"drum/preset": 7.0})
	var _one := spawn(&"support", SPOT + Vector3(-1.5, 0.0, 0.0))
	var _two := spawn(&"support", SPOT + Vector3(1.5, 0.0, 0.0))
	var both := spawn(&"creep", SPOT + Vector3(0.0, 0.0, 1.0))
	var alone := spawn(&"creep", SPOT + Vector3(0.0, 0.0, -12.0))
	var brute := spawn(&"brute", SPOT + Vector3(0.0, 0.0, 2.5)) as Brute
	await physics_frames(5)
	_wound(both, 0.5)
	await physics_frames(3)
	var gains := await _gains([both] as Array[Enemy], 2.0)
	check_near(gains[0], CREEP_HP * HEAL_SHARE * 2.0, "§8як.18 in two rings healed as in one (4 %%/s, 2 s)", 1.5)
	var pace_both := float(both.call(&"pace"))
	var pace_alone := float(alone.call(&"pace"))
	check(pace_alone > 0.0 and absf(pace_both / pace_alone - (1.0 + RAGE)) <= 0.02, "§8як.18 in two rings enraged as in one (+25 %%): %.3f against %.3f" % [pace_both, pace_alone])
	# The brute's armour: two blows counted, then 3 s in the rings - the count stays.
	var armor: Node = brute.call(&"armor") if brute != null and brute.has_method(&"armor") else null
	check(armor != null, "control: the brute's armour")
	if armor != null and _in_aura(brute):
		for i in 2:
			armor.call(&"guard_hit", HitInfo.make(5.0, HitInfo.KIND_MELEE, player, Vector3(0.0, 0.0, -1.0), 0.0))
		var hits := int(armor.call(&"hits"))
		var intact := bool(armor.call(&"is_intact"))
		await game_seconds(3.0)
		check(hits > 0, "control: the armour took the blows: %d" % hits)
		check(int(armor.call(&"hits")) >= hits and bool(armor.call(&"is_intact")) == intact, "§8як.18 the aura does not mend the brute's armour: %d -> %d" % [hits, int(armor.call(&"hits"))])
	await finish()
	return true


## Its death: the burst, the rage off at once, the ones in it frozen 0.5 s.
func test_the_healer_s_death_bursts_its_aura_and_freezes_them() -> bool:
	if not awaits_text(MARK, "rules 8як.18: the healer's death (game-developer)"):
		return true
	await _setup(28183)
	var healer := spawn(&"support", SPOT) as Enemy
	var inside := spawn(&"creep", SPOT + Vector3(2.5, 0.0, 0.0))
	var other := spawn(&"creep", SPOT + Vector3(-2.5, 0.0, 1.0))
	await physics_frames(5)
	check(_in_aura(inside) and _in_aura(other), "control: both in the aura")
	kill(healer)
	await physics_frames(1)
	check(not _in_aura(inside) and not _in_aura(other), "§8як.18 the rage drops at once: out of the aura")
	var burst := arena.find_child("AuraBurst", true, false) != null or main.find_child("AuraBurst", true, false) != null
	if code_holds("\"AuraBurst\""):
		check(burst, "§8як.18 the aura bursts (AuraBurst)")
	else:
		pending("§8як.18 the aura's burst - awaits \"AuraBurst\" (game-developer's slice 2)")
	var from := clock.now
	var stunned_to := -1.0
	var stunned := false
	while clock.now < from + 1.5:
		var now := is_instance_valid(inside) and bool(inside.call(&"is_stunned"))
		stunned = stunned or now
		if stunned and not now and stunned_to < 0.0:
			stunned_to = clock.now
			break
		await physics_frames(1)
	check(stunned, "§8як.18 the ones in it freeze")
	if stunned_to >= 0.0:
		check_near(stunned_to - from, DEATH_STUN, "§8як.18 frozen 0.5 s", 0.1)
	await finish()
	return true


## It keeps to the crowd's middle (the mean of the room's living enemies but healers) and does not run off
## from the hero (§7's «behind, out of reach» gone).
func test_the_healer_keeps_to_the_crowd_s_middle() -> bool:
	if not awaits_text(MARK, "rules 8як.18: the healer in the crowd's middle (game-developer)"):
		return true
	await _setup(28184)
	var crowd: Array[Enemy] = []
	for at: Vector3 in [Vector3(5.0, 0.0, 4.0), Vector3(7.0, 0.0, 4.0), Vector3(6.0, 0.0, 6.0)]:
		crowd.append(spawn(&"creep", at))
	var healer := spawn(&"support", Vector3(-4.0, 0.0, -2.0), true) as Enemy
	await game_seconds(5.0)
	var middle := Vector3.ZERO
	for enemy in crowd:
		middle += enemy.global_position / float(crowd.size())
	var off := flat_distance(healer.global_position, middle)
	check(off <= 1.0, "§8як.18 the healer at the crowd's middle: %.2f m off it" % off)
	# The hero walks up to it: it stays in the crowd.
	place_player(middle + Vector3(-2.0, 0.0, 0.0))
	await game_seconds(3.0)
	middle = Vector3.ZERO
	for enemy in crowd:
		if is_instance_valid(enemy):
			middle += enemy.global_position / float(crowd.size())
	off = flat_distance(healer.global_position, middle)
	check(off <= 1.5, "§8як.18 with the hero 2 m off it keeps to the crowd, not away: %.2f m off its middle" % off)
	await finish()
	return true
