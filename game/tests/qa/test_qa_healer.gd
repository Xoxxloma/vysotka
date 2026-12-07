## Acceptance, rules 7 (D-039, d59299e, rules 58589e9): the healer. Health 35,
## 4.9 m/s; 6-9 m from the hero, 2 m behind its own (a brute, else a creep; a
## shooter is never a shield). Its beam: on the most wounded ally (by the share
## of health lost, the nearer when equal; a wounded brute first) within 8 m and
## not behind a wall; 10 health a second while it holds; a dim green ribbon, not
## red (rules 7.2). Any hit breaks the beam and stuns it 0.5 s; a new beam no
## sooner than 1.5 s after the hit. Never itself or the one held; held or
## stunned, it heals nobody.
extends "res://tests/qa/qa_base.gd"

const QaColors := preload("res://tests/qa/test_qa_colors.gd")

const SPOT := Vector3(0.0, 0.0, 2.0)
const TOUGH := {&"creep/hp": 200.0, &"brute/hp": 2000.0, &"creep/damage": 0.0, &"brute/damage": 0.0}
## Rules 8як.18 (3544a65, the author): the beam replaced by an aura round the healer, the healer in the
## crowd's middle (game-developer). These tests of the beam and of «behind its shield» stand till its
## key is in the code; then test_qa_aura28.
const AURA := "&\"support/aura_radius\""


func _beam_gone() -> bool:
	if code_holds(AURA):
		check(true, "§7's beam replaced by §8як.18's aura (test_qa_aura28)")
		return true
	return false


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, TOUGH.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(Vector3(-10.0, 0.0, 6.0))
	await physics_frames(2)


static func wound(enemy: Enemy, share: float) -> void:
	enemy.health.apply_hit(HitInfo.make(enemy.health.max_hp * share, HitInfo.KIND_AREA))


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


func test_health_35_the_beam_heals_the_most_wounded_within_8_m_10_a_second() -> bool:
	if _beam_gone():
		return true
	await _setup(3501)
	var healer := spawn(&"support", SPOT) as Support
	var most := spawn(&"creep", SPOT + Vector3(4.0, 0.0, 0.0))
	var less := spawn(&"creep", SPOT + Vector3(0.0, 0.0, 3.0))
	var far := spawn(&"creep", SPOT + Vector3(-8.6, 0.0, 0.0))
	await physics_frames(2)
	check_near(healer.health.max_hp, RULES[&"support/hp"], "§7 the healer has 35 health")
	# Wounded itself - a hit, which holds the beam back 1.5 s - before the others.
	wound(healer, 0.5)
	await game_seconds(1.6)
	wound(most, 0.5)
	wound(less, 0.2)
	wound(far, 0.75)
	await physics_frames(3)
	var gains := await _gains([most, less, far, healer] as Array[Enemy], 1.0)
	check_near(gains[0], 10.0, "§7 the beam heals the most wounded (half its health lost) 10 a second", 0.35)
	check_near(gains[1], 0.0, "§7 one beam: the less wounded waits", 0.001)
	check_near(gains[2], 0.0, "§7 8.6 m away is out of reach of the beam (8 m)", 0.001)
	check_near(gains[3], 0.0, "§7 never itself", 0.001)
	# Healed back to its share of the other, the beam may go on to whoever is now worse.
	await finish()
	return true


## The order: a wounded brute first; else by the share lost, the nearer when equal.
func test_a_wounded_brute_first_else_the_share_lost_the_nearer_when_equal() -> bool:
	if _beam_gone():
		return true
	await _setup(3502)
	var healer := spawn(&"support", SPOT) as Support
	var brute := spawn(&"brute", SPOT + Vector3(7.0, 0.0, 0.0))
	var creep := spawn(&"creep", SPOT + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	wound(brute, 0.1)
	wound(creep, 0.6)
	await physics_frames(3)
	var gains := await _gains([brute, creep] as Array[Enemy], 0.6)
	check(gains[0] > 4.0 and is_zero_approx(gains[1]), "§7 a wounded brute takes the beam before a creep worse off: %s" % [gains])
	await finish()
	await _setup(3503)
	spawn(&"support", SPOT)
	var near := spawn(&"creep", SPOT + Vector3(3.0, 0.0, 0.0))
	var away := spawn(&"creep", SPOT + Vector3(-6.0, 0.0, 0.0))
	await physics_frames(2)
	wound(near, 0.3)
	wound(away, 0.3)
	await physics_frames(3)
	gains = await _gains([near, away] as Array[Enemy], 0.6)
	check(gains[0] > 4.0 and is_zero_approx(gains[1]), "§7 equal shares lost: the nearer takes the beam: %s" % [gains])
	await finish()
	return true


## Not through walls: room 1·1 has a block at x -7..-5, z -2.5..-0.5.
func test_the_beam_goes_through_no_wall() -> bool:
	if _beam_gone():
		return true
	await _setup(3504)
	spawn(&"support", Vector3(-9.0, 0.0, -1.5))
	var hidden := spawn(&"creep", Vector3(-3.0, 0.0, -1.5))
	var seen := spawn(&"creep", Vector3(-9.0, 0.0, 3.0))
	await physics_frames(2)
	wound(hidden, 0.6)
	wound(seen, 0.2)
	await physics_frames(3)
	var gains := await _gains([hidden, seen] as Array[Enemy], 1.0)
	check_near(gains[0], 0.0, "§7 the more wounded creep behind the block is not healed", 0.001)
	check(gains[1] > 6.0, "§7 the beam goes to the one it sees: +%.1f" % gains[1])
	await finish()
	return true


## A hit breaks the beam and stuns the healer 0.5 s; the next beam no sooner than
## 1.5 s after the hit.
func test_a_hit_breaks_the_beam_stuns_0_5_s_and_the_next_beam_waits_1_5_s() -> bool:
	if _beam_gone():
		return true
	await _setup(3505)
	var healer := spawn(&"support", SPOT) as Support
	var creep := spawn(&"creep", SPOT + Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	wound(creep, 0.8)
	await game_seconds(0.5)
	check(healer.is_beaming(), "control: the beam is on")
	place_player(SPOT + Vector3(-1.4, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var from := enemy_hits.size()
	await tap(&"punch")
	var hit_at := -1.0
	for i in 20:
		await physics_frames(1)
		if not hits_on(healer, from).is_empty():
			hit_at = hits_on(healer, from)[0]["t"]
			break
	check(hit_at >= 0.0, "control: the punch landed on the healer")
	check(not healer.is_beaming(), "§7 the hit breaks the beam")
	check(healer.is_stunned(), "§7 and stuns the healer")
	place_player(Vector3(-10.0, 0.0, 6.0))
	while healer.is_stunned() and clock.now - hit_at < 2.0:
		await physics_frames(1)
	check_near(clock.now - hit_at, 0.5, "§7 for 0.5 s", 3.0 * TICK)
	var hp := creep.health.hp
	while creep.health.hp <= hp + 0.001 and clock.now - hit_at < 3.0:
		await physics_frames(1)
	check_near(clock.now - hit_at, 1.5, "§7 the next beam 1.5 s after the hit", 3.0 * TICK)
	await finish()
	return true


## Held, the healer heals nobody; the creep the hero holds is not healed.
func test_held_it_heals_nobody_and_the_held_is_not_healed() -> bool:
	if _beam_gone():
		return true
	await _setup(3506)
	var healer := spawn(&"support", SPOT) as Support
	var creep := spawn(&"creep", SPOT + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	wound(creep, 0.5)
	place_player(SPOT + Vector3(-1.3, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == healer, "control: the hero holds the healer")
	var gains := await _gains([creep] as Array[Enemy], 1.0)
	check_near(gains[0], 0.0, "§7 held, the healer heals nobody", 0.001)
	await finish()
	await _setup(3507)
	spawn(&"support", SPOT)
	var held := spawn(&"creep", SPOT + Vector3(-3.0, 0.0, 0.0))
	await physics_frames(2)
	wound(held, 0.5)
	place_player(held.global_position + Vector3(-1.3, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	grab = player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "control: the hero holds the wounded creep")
	gains = await _gains([held] as Array[Enemy], 1.0)
	check_near(gains[0], 0.0, "§7/§2.7 the creep the hero holds is not healed", 0.001)
	await finish()
	return true


## Where it stands: 6-9 m from the hero, behind its shield - a brute if there is
## one, else a creep; never a shooter.
func test_it_stands_behind_a_brute_else_a_creep_never_a_shooter() -> bool:
	if _beam_gone():
		return true
	for row: Array in [[&"brute", &"creep"], [&"creep", &"shooter"]]:
		await _setup(3508, {&"shooter/first_shot": 1000.0})
		place_player(Vector3(-8.0, 0.0, 2.0))
		var shield := spawn(row[0], Vector3(-2.0, 0.0, 2.0))
		var other := spawn(row[1], Vector3(-3.0, 0.0, -2.5))
		var healer := spawn(&"support", Vector3(3.0, 0.0, -4.0), true) as Support
		await game_seconds(4.0)
		var from_hero := flat_distance(healer.global_position, player.global_position)
		check(from_hero >= 6.0 - 0.3 and from_hero <= 9.0 + 0.3, "§7 the healer keeps 6-9 m from the hero: %.2f m" % from_hero)
		var off := _off_segment(shield.global_position, player.global_position, healer.global_position)
		check(off < shield.body_radius, "§7 with a %s and a %s it stands behind the %s: %.2f m off the line to the hero" % [row[0], row[1], row[0], off])
		check_near(flat_distance(healer.global_position, shield.global_position), 2.0, "§7 2 m behind it", 0.7)
		await finish()
	return true


static func _off_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
	var p := Vector2(point.x, point.z)
	var from := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	var along := clampf((p - from).dot(to - from) / maxf((to - from).length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(from + (to - from) * along)


## Rules 7.2, 10.8: the beam is no attack and not red - a dim green ribbon.
func test_the_beam_is_a_dim_green_ribbon_not_red() -> bool:
	if _beam_gone():
		return true
	await _setup(3509)
	var healer := spawn(&"support", SPOT) as Support
	var creep := spawn(&"creep", SPOT + Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	wound(creep, 0.5)
	await game_seconds(0.3)
	var beam := healer.find_child("HealBeam", true, false) as GeometryInstance3D
	check(beam != null and beam.is_visible_in_tree(), "§7 the beam is seen while it heals")
	if beam != null:
		var colour := (beam.material_override as BaseMaterial3D).albedo_color
		check_eq(QaColors.signal_of(colour), &"", "§7.2/§10.8 the beam wears no signal colour: %s" % colour)
		check(colour.h > 0.2 and colour.h < 0.45, "§7.2 it is green: hue %.2f" % colour.h)
		check(colour.v < 0.8, "§7.2 and dim: value %.2f" % colour.v)
	await finish()
	return true
