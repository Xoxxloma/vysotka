## Acceptance, rules 8t with the critic's 8t.7 (task 21, idea 4, D-061; game-developer's
## f04f035): the workshops' enemies.
## 1 with 7: the fixer - a zone where the hero stands, 3 m round, lit 0.5 s (red, a danger), then
##    a field 5 s: the hero 40 % slower in it and only in it; the dash not slowed; a punch on
##    the fixer while it sets the zone breaks it; one zone a fixer.
## 2 with 7: the fused - never moved by a knock-back (nor grabbed), 140 health; strikes its
##    sector after a 0.9 s windup, 25 a blow, every 3 s.
## 3 with 7: the shock-worker - its damage +10 % every 4 s of its life up to +60 %, its speed up to
##    +5 % only, its size up to x1.1.
## 4 with 7: tier 2's waves - fixers from the 3rd room, 1-2 in fights and hordes; the fused 0-2;
##    at most 3 red sources a room (the fused, the presses, the fixers); a new role first met in
##    a room where it is the only new one.
## Mutations (the lead): the fixer's zone slowing outside its 3 m; the fused moved by a
## knock-back; the shock-worker's speed past +5 %.
## The code by name: Fixer (zone, is_setting()), FixerZone (group fixer_zones: is_warning(),
## is_field(), covers()), Fused, Shock (lived), roles &"fixer", &"fused", &"shock".
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name FixerZone"
const FIXER := "res://enemies/fixer.tscn"
const FUSED := "res://enemies/fused.tscn"
const SHOCK := "res://enemies/shock.tscn"
const ZONE_RADIUS := 3.0
const ZONE_WARN := 0.5
const ZONE_SEC := 5.0
const SLOW := 0.4
const FUSED_HP := 140.0
## Rules 8yak.9 as the author answered question 41 (cadf11f, 8 Dec): the fused is the workshops'
## healer - he stands at his machine (or a wall), no rails at all; the tier 1 healer's aura (8yak.18:
## ~4 % of the maximum a second healed, +25 % rage) but 9 m round (fused/aura_radius; the healer's 5),
## auras never adding up, no armour mended; 100 health; his own close blow kept; his death bursts the
## aura, the rage drops, the ones in it frozen support/death_stun 0.5 s. Switched on by its knob.
## Rules 8yal.7 (task 31, the author: «радиус раза в полтора»): his aura 13.5 m - from the code's
## default of it on (game-developer), 9 m till then.
const HEALER_FUSED := "&\"fused/aura_radius\":"
const FUSED_HP_HEALER := 100.0
const FUSED_AURA := 9.0
const FUSED_AURA_31 := 13.5
const AURA_31 := "&\"fused/aura_radius\": 13.5"
const HEALER_AURA := 5.0
const HEAL_SHARE := 0.04
const RAGE := 0.25
const DEATH_STUN := 0.5
## §8яв.2б.1 with 8yak.9 (cadf11f): once met, the fused in every fighting room, two in the second half
## (t2/fused_late 2), within the red cap.
const FUSED_LATE := 2
const FUSED_REACH := 3.0
const FUSED_WARN := 0.9
const FUSED_PERIOD := 3.0
const FUSED_DAMAGE := 25.0
const SHOCK_DAMAGE := 15.0
const SHOCK_STEP_SEC := 4.0
const SHOCK_STEP := 0.1
const SHOCK_CAP := 0.6
const SHOCK_SPEED_CAP := 0.05
## §8т.7 (task 28 §3, the author): its look grows up to x1.25 (was x1.1); its body and radius as they are.
const SHOCK_SIZE_CAP := 1.25
const SHOCK_SIZE_MARK := "&\"shock/size_cap\": 0.25"
const DASH := 3.5
const PLAIN := {
	&"wave/spawn_telegraph": 0.0, &"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}


## An enemy of the scene `path` at `at`; `chase`: it hunts the hero.
func _spawn_path(path: String, at: Vector3, chase: bool) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(player if chase else null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	return enemy


func _zones() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(&"fixer_zones"):
		if node is Node3D and not node.is_queued_for_deletion():
			out.append(node)
	return out


## The hero's walking speed at `at` (the move key `toward` held 12 frames from a stand).
func _walk_speed(at: Vector3, toward: Vector3) -> float:
	place_player(at)
	await physics_frames(4)
	var action := move_action(toward)
	hold(action)
	await physics_frames(4)
	var from := player.global_position
	await physics_frames(12)
	var went := flat_distance(player.global_position, from)
	release(action)
	await physics_frames(3)
	return went / (12.0 * TICK)


## 1: the fixer's zone - lit 0.5 s, a field 5 s, 3 m round; the hero 40 % slower inside, not at
## 3.3 m from its middle; the dash in it not slowed (M1).
func test_the_fixer_s_zone_slows_inside_its_3_m_only() -> bool:
	if not awaits_text(MARK, "rules 8t.1: the fixer"):
		return true
	await start_main(21701, PLAIN)
	no_hit_stop()
	await stage()
	var here := player.global_position
	var fixer := _spawn_path(FIXER, here + Vector3(7.0, 0.0, 0.0), true)
	await physics_frames(3)
	var free_speed := await _walk_speed(here + Vector3(-4.0, 0.0, 4.0), Vector3.RIGHT)
	place_player(here)
	var zone: Node3D = null
	var until := clock.now + 6.0
	while zone == null and clock.now < until:
		await physics_frames(1)
		var zones := _zones()
		if not zones.is_empty():
			zone = zones[0]
	check(zone != null, "control: the fixer set a zone")
	if zone == null:
		await finish()
		return true
	var lit_at := clock.now
	while bool(zone.call(&"is_warning")) and clock.now < lit_at + 2.0:
		await physics_frames(1)
	check_near(clock.now - lit_at, ZONE_WARN, "§8т.7 the zone lit 0.5 s before its field", 2.0 * TICK)
	check(bool(zone.call(&"is_field")), "control: the zone's field on")
	var field_at := clock.now
	var middle := Vector3(zone.global_position.x, 0.0, zone.global_position.z)
	var inside := await _walk_speed(middle + Vector3(-1.5, 0.0, 0.0), Vector3.BACK)
	var at_edge := await _walk_speed(middle + Vector3(-(ZONE_RADIUS - 0.4), 0.0, 0.0), Vector3.BACK)
	var past := await _walk_speed(middle + Vector3(-(ZONE_RADIUS + 0.4), 0.0, 0.0), Vector3.BACK)
	check(free_speed > 3.0, "control: the hero walks: %.2f m/s" % free_speed)
	check_near(inside / free_speed, 1.0 - SLOW, "§8т.1 in the field 40 %% slower: %.2f of %.2f m/s" % [inside, free_speed], 0.05)
	check_near(at_edge / free_speed, 1.0 - SLOW, "§8т.7 2.6 m from its middle (inside its 3 m) slower: %.2f m/s" % at_edge, 0.05)
	check_near(past / free_speed, 1.0, "§8т.1, §8т.7 (M1) 3.4 m from its middle (outside its 3 m) not slowed: %.2f m/s" % past, 0.05)
	# The dash in the field as anywhere - toward the room's middle (the hero came in at a wall).
	place_player(middle)
	await physics_frames(3)
	var from := player.global_position
	var inward := move_action(arena.global_position - middle)
	hold(inward)
	Input.action_press(&"dash")
	var steps := 0
	while not player.is_dashing() and steps < 20:
		await physics_frames(1)
		steps += 1
	Input.action_release(&"dash")
	while player.is_dashing() and steps < 80:
		await physics_frames(1)
		steps += 1
	release(inward)
	check_near(flat_distance(player.global_position, from), DASH, "§8т.1 the dash in the field not slowed", 0.5)
	# The field ends after 5 s.
	until = field_at + ZONE_SEC + 0.5
	while is_instance_valid(zone) and bool(zone.call(&"is_field")) and clock.now < until:
		await physics_frames(1)
	check(not is_instance_valid(zone) or not bool(zone.call(&"is_field")), "§8т.1 the field over after 5 s")
	check_near(clock.now - field_at, ZONE_SEC, "§8т.1 the field 5 s", 0.1)
	check(_zones().size() <= 1, "§8т.1 one zone a fixer: %d" % _zones().size())
	await finish()
	return true


## 1: a punch on the fixer while it sets its zone (lit) breaks the zone - no field.
func test_a_punch_breaks_the_fixer_s_zone() -> bool:
	if not awaits_text(MARK, "rules 8t.1: the fixer's zone broken"):
		return true
	await start_main(21702, PLAIN)
	no_hit_stop()
	await stage()
	var here := player.global_position
	var fixer := _spawn_path(FIXER, here + Vector3(7.0, 0.0, 0.0), true)
	var zone: Node3D = null
	var until := clock.now + 6.0
	while zone == null and clock.now < until:
		await physics_frames(1)
		var zones := _zones()
		if not zones.is_empty():
			zone = zones[0]
	check(zone != null and bool(zone.call(&"is_warning")), "control: the zone lit")
	if zone == null or not is_instance_valid(fixer):
		await finish()
		return true
	place_player(fixer.global_position + Vector3(-1.2, 0.0, 0.0))
	aim_at(fixer.global_position)
	await tap(&"punch")
	await game_seconds(ZONE_WARN + 0.2)
	check(not is_instance_valid(zone) or not bool(zone.call(&"is_field")), "§8т.1 a punch while it sets the zone breaks it: no field")
	await finish()
	return true


## 2: the fused - not moved by the fists' knock-back (a creep is: the control), 140 health; its
## sector after a 0.9 s windup, 25 to the hero 2 m in front, every 3 s (M2).
func test_the_fused_stands_and_strikes_its_sector() -> bool:
	if not awaits_text(MARK, "rules 8t.2: the fused"):
		return true
	await start_main(21703, PLAIN)
	no_hit_stop()
	await stage()
	var here := player.global_position
	var fused := _spawn_path(FUSED, here + Vector3(0.0, 0.0, -2.0), true)
	await physics_frames(3)
	var hp_rule := FUSED_HP_HEALER if code_holds(HEALER_FUSED) else FUSED_HP
	check_near((fused.get_node(^"Health") as Health).max_hp, hp_rule, "§8т.7, §8як.9 (cadf11f) the fused's health %.0f" % hp_rule, 0.5)
	# Its blows on the hero in its reach.
	player.set_casing(0)
	var from_hits := player_hits.size()
	var windups: Array[float] = []
	var blows: Array[float] = []
	var winding := false
	var wound_at := 0.0
	var until := clock.now + FUSED_PERIOD * 2.0 + 1.0
	while clock.now < until:
		await physics_frames(1)
		place_player(here)
		var now := bool(fused.call(&"is_winding_up"))
		if now and not winding:
			wound_at = clock.now
		if winding and not now:
			windups.append(clock.now - wound_at)
			blows.append(clock.now)
		winding = now
	check(windups.size() >= 2, "control: two blows of the fused: %s" % [windups])
	for w in windups:
		check_near(w, FUSED_WARN, "§8т.2 its sector lit 0.9 s before the blow", 2.0 * TICK)
	if blows.size() >= 2:
		check_near(blows[1] - blows[0], FUSED_PERIOD, "§8т.2 a blow every 3 s", 2.0 * TICK)
	var amounts: Array[float] = []
	for i in range(from_hits, player_hits.size()):
		amounts.append(player_hits[i].amount)
	check(not amounts.is_empty() and amounts.all(func(a: float) -> bool: return is_equal_approx(a, FUSED_DAMAGE)), "§8т.2 25 a blow on the hero in its reach (tier 1): %s" % [amounts])
	# The fists' knock-back: a creep flies, the fused stands.
	player.health.invulnerable = true
	# Tough before it is made: the fists knock it, not kill it.
	knob(&"creep/hp", 5000.0)
	var creep := spawn(&"creep", here + Vector3(4.0, 0.0, 2.0))
	var moved_creep := await _punched_three_times(creep)
	var moved_fused := await _punched_three_times(fused)
	check(moved_creep > 0.5, "control: the fists' series knocks a creep back: %.2f m" % moved_creep)
	check(moved_fused <= 0.05, "§8т.2 (M2) the fused not moved by a knock-back: %.2f m" % moved_fused)
	check(not bool(fused.call(&"can_be_grabbed")), "§8т.2 the fused not grabbed")
	await finish()
	return true


## The fists' series of three on `enemy` from 1.2 m: how far it was moved.
func _punched_three_times(enemy: Node3D) -> float:
	if not is_instance_valid(enemy):
		return 0.0
	var at := enemy.global_position
	var side := Vector3(-1.2, 0.0, 0.0)
	place_player(at + side)
	aim_at(at)
	await physics_frames(3)
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.3)
	await game_seconds(0.5)
	return flat_distance(enemy.global_position, at) if is_instance_valid(enemy) else 0.0


## 3 with 7: the shock-worker - its blows 15, +10 % every 4 s of its life up to +60 % (24) and no
## more; its speed at most +5 % (M3); its look grows, at most x1.25 (task 28), its body and radius not.
func test_the_shock_worker_grows_to_its_caps() -> bool:
	if not awaits_text(MARK, "rules 8t.3: the shock-worker"):
		return true
	await start_main(21704, PLAIN)
	no_hit_stop()
	await stage()
	var here := player.global_position
	player.set_casing(0)
	var shock := _spawn_path(SHOCK, here + Vector3(6.0, 0.0, 0.0), true)
	var born := clock.now
	await physics_frames(2)
	# Its look (the visual) against its scale at birth; its body (the root) and its collision's radius.
	var look := shock.get(&"visual") as Node3D
	var look_base := look.scale.x if look != null else 1.0
	var radius_base := _radius_of(shock)
	var early_speed := await _run_speed(shock, here)
	var hits: Array = []
	var from_hits := player_hits.size()
	var biggest := 0.0
	var body_most := 0.0
	var until := born + SHOCK_STEP_SEC * 8.0
	while clock.now < until and is_instance_valid(shock):
		await physics_frames(1)
		for i in range(from_hits, player_hits.size()):
			hits.append([clock.now - born, player_hits[i].amount])
		from_hits = player_hits.size()
		if look != null and is_instance_valid(look):
			biggest = maxf(biggest, look.scale.x / maxf(look_base, 0.001))
		body_most = maxf(body_most, shock.scale.x)
	var radius_late := _radius_of(shock) if is_instance_valid(shock) else radius_base
	var late_speed := await _run_speed(shock, here)
	check(hits.size() >= 4, "control: the shock-worker's blows: %d" % hits.size())
	var wrong: Array[String] = []
	for row: Array in hits:
		var age: float = row[0]
		var wanted := SHOCK_DAMAGE * (1.0 + minf(SHOCK_STEP * floorf((age + 0.05) / SHOCK_STEP_SEC), SHOCK_CAP))
		var also := SHOCK_DAMAGE * (1.0 + minf(SHOCK_STEP * floorf((age - 0.05) / SHOCK_STEP_SEC), SHOCK_CAP))
		var got: float = row[1]
		if absf(got - wanted) > 0.01 and absf(got - also) > 0.01:
			wrong.append("%.1f s: %.2f (%.2f)" % [age, got, wanted])
	check(wrong.is_empty(), "§8т.3, §8т.7 its blows 15 +10 %% every 4 s up to +60 %%: %s" % [wrong.slice(0, 6)])
	var top := 0.0
	for row: Array in hits:
		top = maxf(top, float(row[1]))
	check(top <= SHOCK_DAMAGE * (1.0 + SHOCK_CAP) + 0.01, "§8т.3 never past +60 %%: %.2f" % top)
	check(early_speed > 1.0, "control: the shock-worker runs: %.2f m/s" % early_speed)
	if early_speed > 1.0:
		check(late_speed / early_speed <= 1.0 + SHOCK_SPEED_CAP + 0.02, "§8т.7 (M3) its speed at most +5 %%: %.2f -> %.2f m/s" % [early_speed, late_speed])
	check(look != null, "control: the shock-worker's look (its visual)")
	check(biggest > 1.02, "§8т.7 its growth seen in its size: its look x%.3f" % biggest)
	check(biggest <= SHOCK_SIZE_CAP + 0.01, "§8т.7 (task 28) its look at most x1.25: x%.3f" % biggest)
	# Full grown (+60 % by 8 steps) its look at the cap - once game-developer2's knob is 0.25 (rules 32142b9).
	if awaits_text(SHOCK_SIZE_MARK, "§8т.7 (task 28): the shock-worker's look grown to x1.25"):
		check(biggest >= SHOCK_SIZE_CAP - 0.01, "§8т.7 (task 28) full grown its look x1.25: x%.3f" % biggest)
	check(body_most <= 1.01, "§8т.7 (task 28) its body not grown: the root x%.3f" % body_most)
	check(absf(radius_late - radius_base) <= 0.005, "§8т.7 (task 28) its radius as it was: %.3f -> %.3f m" % [radius_base, radius_late])
	await finish()
	return true


## The radius of `enemy`'s own collision (its first capsule, cylinder or sphere shape); 0 for none.
static func _radius_of(enemy: Node) -> float:
	for node in enemy.get_children():
		var holder := node as CollisionShape3D
		if holder == null or holder.shape == null:
			continue
		if holder.shape is CapsuleShape3D:
			return (holder.shape as CapsuleShape3D).radius * holder.global_basis.get_scale().x
		if holder.shape is CylinderShape3D:
			return (holder.shape as CylinderShape3D).radius * holder.global_basis.get_scale().x
		if holder.shape is SphereShape3D:
			return (holder.shape as SphereShape3D).radius * holder.global_basis.get_scale().x
	return 0.0


## The shock-worker's run toward the hero from 8 m (0.5 s): its speed.
func _run_speed(shock: Node3D, here: Vector3) -> float:
	if not is_instance_valid(shock):
		return 0.0
	shock.global_position = here + Vector3(8.0, 0.0, 0.0)
	place_player(here)
	await physics_frames(10)
	var from := shock.global_position
	await game_seconds(0.5)
	return flat_distance(shock.global_position, from) / 0.5 if is_instance_valid(shock) else 0.0


## Rules 8як.9 (the author: «рельс, по которому он ездит»; game-developer2's 2a484bb): a fused on a
## rail along a wall rides to the point opposite the hero at fused/rail_speed 1.5 m/s, never strikes
## riding, stops and strikes as before; a knock back moves him neither off his rail nor along it; the
## rail drawn with its stops at both ends. Its rail laid by hand along the north wall of «open».
const RAIL := "func rail_goal("
const RAIL_SPEED := 1.5
func test_the_fused_rides_his_rail_and_strikes_standing() -> bool:
	# cadf11f: no rails at all - this case turns into «none, he stands».
	if code_holds(HEALER_FUSED):
		await _the_fused_has_no_rail()
		return true
	if not awaits_text(RAIL, "rules 8як.9: the fused on a rail (game-developer2's Fused.rail_goal)"):
		return true
	await start_main(27901, PLAIN)
	no_hit_stop()
	var layout := RoomTemplates.make(&"open", false)
	var north := layout.bounds().position.y + 1.0
	# (By name: the field goes with the rails, cadf11f - this case runs only before that.)
	layout.set(&"rails", PackedVector2Array([Vector2(-6.0, north), Vector2(6.0, north)]))
	arena.build(layout)
	await physics_frames(3)
	var rail := arena.get_node_or_null("Geometry/Rail0")
	check(rail != null and rail.find_child("Stop0", true, false) != null and rail.find_child("Stop1", true, false) != null, "§8як.9 the rail drawn, its stops at both ends")
	var from := arena.to_global(Vector3(-6.0, 0.0, north))
	var to := arena.to_global(Vector3(6.0, 0.0, north))
	place_player(arena.to_global(Vector3(4.0, 0.0, north + 2.4)))
	var fused := _spawn_path(FUSED, arena.to_global(Vector3(-5.0, 0.0, north)), true)
	await physics_frames(3)
	var hp := player.health.hp
	var struck_riding := false
	var off := 0.0
	var ridden := 0.0
	var riding_frames := 0
	var last := fused.global_position
	for i in 150:
		await physics_frames(1)
		off = maxf(off, Geometry3D.get_closest_point_to_segment(fused.global_position, from, to).distance_to(Vector3(fused.global_position.x, from.y, fused.global_position.z)))
		if bool(fused.get(&"riding")):
			riding_frames += 1
			ridden += Vector2(fused.global_position.x - last.x, fused.global_position.z - last.z).length()
			if player.health.hp < hp:
				struck_riding = true
		last = fused.global_position
	var speed := ridden / (float(riding_frames) / 60.0) if riding_frames > 0 else 0.0
	check(riding_frames >= 30, "control: he rode (%d frames)" % riding_frames)
	check(absf(speed - RAIL_SPEED) <= 0.2, "§8як.9 he rides at %.1f m/s: %.2f m/s" % [RAIL_SPEED, speed])
	check(off <= 0.05, "§8як.9 never off his rail: %.2f m" % off)
	check(not struck_riding, "§8як.9 he never strikes riding")
	# At the point opposite the hero he stops and strikes (fused/warn 0.9 s, reach 3 m).
	var until := clock.now + 12.0
	while clock.now < until and player.health.hp >= hp:
		await physics_frames(1)
	check(player.health.hp < hp, "§8як.9 stopped opposite the hero he strikes as before")
	check(not bool(fused.get(&"riding")), "§8як.9 he strikes standing")
	# A knock back: neither off his rail nor along it.
	var before := fused.global_position
	(fused.get(&"hurtbox") as Object).call(&"take_hit", HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3(0.0, 0.0, 1.0), 12.0))
	await physics_frames(20)
	var shifted := Geometry3D.get_closest_point_to_segment(fused.global_position, from, to).distance_to(Vector3(fused.global_position.x, from.y, fused.global_position.z))
	check(shifted <= 0.05, "§8як.9 a knock back does not move him off his rail: %.2f m" % shifted)
	check(Vector2(fused.global_position.x - before.x, fused.global_position.z - before.z).length() <= 0.1 or bool(fused.get(&"riding")), "§8як.9 nor along it")
	await finish()
	return true


## 8yak.9 since cadf11f: «рельсов нет - ни геометрии, ни езды». A rail asked of «open» by hand (as the
## rail's case did) draws nothing, and the fused at its end stays where he stands while the hero walks
## along it, 4 m off.
func _the_fused_has_no_rail() -> void:
	await start_main(27901, PLAIN)
	no_hit_stop()
	await stage()
	var layout := RoomTemplates.make(&"open", false)
	var north := layout.bounds().position.y + 1.0
	if "rails" in layout:
		layout.set(&"rails", PackedVector2Array([Vector2(-6.0, north), Vector2(6.0, north)]))
	arena.build(layout)
	await physics_frames(3)
	# (The fused's rail was drawn with its runners and stops - Runner0/1, Stop0/1; the shaft's railing
	# pieces are named Rail<N> too, ShaftLook's, and are no rail of his.)
	var drawn: Array[String] = []
	for node in arena.find_children("*", "", true, false):
		if node.find_child("Stop0", false, false) != null or node.find_child("Runner0", false, false) != null:
			drawn.append(String(node.name))
	check(drawn.is_empty(), "§8як.9 (cadf11f) no rail drawn: %s" % [drawn])
	var fused := _spawn_path(FUSED, arena.to_global(Vector3(-5.0, 0.0, north)), true)
	await physics_frames(3)
	var at := fused.global_position
	var far := 0.0
	for x: float in [-3.0, 0.0, 3.0, 5.0]:
		place_player(arena.to_global(Vector3(x, 0.0, north + 4.0)))
		await game_seconds(1.5)
		far = maxf(far, Vector2(fused.global_position.x - at.x, fused.global_position.z - at.z).length())
	check(far <= 0.05, "§8як.9 (cadf11f) he stands, rides nowhere: %.2f m off his place" % far)
	await finish()


## 8yak.9 (cadf11f): the fused's aura as the tier 1 healer's but 9 m round - a creep 1 m inside its edge
## healed ~4 % of its maximum a second and enraged +25 %, one 1.5 m past it not; his aura and a healer's
## do not add up, nor two of his; 100 health; his death bursts it - the rage off at once, the ones in it
## frozen 0.5 s. 8yal.7: 13.5 m round. In an open room 40 x 24 m laid for it (both radii on one line).
func test_the_fused_heals_in_his_aura_as_the_healer() -> bool:
	if not awaits_text(HEALER_FUSED, "rules 8як.9 (cadf11f): the fused, the workshops' healer"):
		return true
	var aura := FUSED_AURA_31 if code_holds(AURA_31) else FUSED_AURA
	var knobs := PLAIN.duplicate()
	knobs.merge({&"creep/hp": 200.0}, true)
	await start_main(21709, knobs)
	no_hit_stop()
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(5)
	var layout := RoomLayout.new()
	layout.id = &"qa_fused_aura"
	layout.size = Vector2(40.0, 24.0)
	layout.player_spawn = Vector2(16.0, -9.0)
	place_player(arena.to_global(Vector3(16.0, 0.0, -9.0)))
	await physics_frames(1)
	arena.build(layout)
	await physics_frames(3)
	place_player(arena.to_global(Vector3(16.0, 0.0, -9.0)))
	var spot := arena.to_global(Vector3(-16.0, 0.0, 0.0))
	var fused := _spawn_path(FUSED, spot, false)
	var inside := spawn(&"creep", spot + Vector3(aura - 1.0, 0.0, 0.0))
	var outside := spawn(&"creep", spot + Vector3(aura + 1.5, 0.0, 0.0))
	var plain := spawn(&"creep", spot + Vector3(30.0, 0.0, 9.0))
	await physics_frames(5)
	check_near((fused.get_node(^"Health") as Health).max_hp, FUSED_HP_HEALER, "§8як.9 his health 100", 0.5)
	for creep: Enemy in [inside, outside]:
		creep.health.apply_hit(HitInfo.make(creep.health.max_hp * 0.5, HitInfo.KIND_AREA))
	await physics_frames(3)
	var tag := "§8ял.7 13.5 m" if aura > FUSED_AURA else "§8як.9 9 m"
	check(bool(inside.call(&"in_aura")), "%s: a creep %.1f m off in his aura (past the healer's 5)" % [tag, aura - 1.0])
	check(not bool(outside.call(&"in_aura")), "%s: a creep %.1f m off not in it" % [tag, aura + 1.5])
	var before := [inside.health.hp, outside.health.hp]
	await game_seconds(2.0)
	check_near(inside.health.hp - float(before[0]), 200.0 * HEAL_SHARE * 2.0, "§8як.9 inside healed ~4 %% of its maximum a second (2 s)", 1.5)
	check_near(outside.health.hp - float(before[1]), 0.0, "§8як.9 outside not healed", 0.001)
	var pace_in := float(inside.call(&"pace"))
	var pace_plain := float(plain.call(&"pace"))
	check(pace_plain > 0.0 and absf(pace_in / pace_plain - (1.0 + RAGE)) <= 0.02, "§8як.9 enraged as by the healer: +25 %%: %.3f against %.3f" % [pace_in, pace_plain])
	# A healer by him and a second fused: the creep in all three healed and enraged as in one.
	var healer_by := spawn(&"support", inside.global_position + Vector3(1.0, 0.0, 2.0))
	var second_fused := _spawn_path(FUSED, inside.global_position + Vector3(0.0, 0.0, -6.0), false)
	await physics_frames(5)
	inside.health.apply_hit(HitInfo.make(inside.health.max_hp * 0.5, HitInfo.KIND_AREA))
	await physics_frames(3)
	var again := inside.health.hp
	await game_seconds(2.0)
	check_near(inside.health.hp - again, 200.0 * HEAL_SHARE * 2.0, "§8як.9 in his, a second fused's and a healer's aura healed as in one", 1.5)
	check(absf(float(inside.call(&"pace")) / pace_plain - (1.0 + RAGE)) <= 0.02, "§8як.9 auras never add up: the rage +25 %% still: %.3f" % float(inside.call(&"pace")))
	healer_by.queue_free()
	second_fused.queue_free()
	await physics_frames(3)
	# His death: the rage off at once, the ones in it frozen 0.5 s.
	check(bool(inside.call(&"in_aura")), "control: still in his aura")
	kill(fused)
	await physics_frames(1)
	check(not bool(inside.call(&"in_aura")), "§8як.9 his death: the rage drops at once")
	var frozen_by := &"is_frozen" if inside.has_method(&"is_frozen") else &"is_stunned"
	var from := clock.now
	var frozen := false
	var frozen_to := -1.0
	while clock.now < from + 1.5:
		var now := is_instance_valid(inside) and bool(inside.call(frozen_by))
		frozen = frozen or now
		if frozen and not now:
			frozen_to = clock.now
			break
		await physics_frames(1)
	check(frozen, "§8як.9 his death: the ones in his aura freeze")
	if frozen_to >= 0.0:
		check_near(frozen_to - from, DEATH_STUN, "§8як.9 frozen 0.5 s (support/death_stun)", 0.1)
	await finish()
	return true


## Rules 8ya-v (task 24, D-075; game-developer's slice G) over 8t.4: tier 2's six roles.
const T2_ROLES: Array[StringName] = [&"shock", &"welder", &"loader", &"inspector", &"fixer", &"fused"]
## The roles new to the player on tier 2 (the stakhanovite is the mass, met from room 1).
const T2_NEW: Array[StringName] = [&"welder", &"loader", &"inspector", &"fixer", &"fused"]
const T1_ROLES: Array[StringName] = [&"creep", &"shooter", &"support", &"brute", &"jumper", &"kamikaze"]
## Rules 8yav.2b.1 (task 30.12, question 42 - the lead's default; 471de24 with 71fb46d): tier 2's mix.
## Till game-developer's code holds its knob (the marker), the checks of 8yav.2-2v with 8yak.17 stand.
const NEW_MIX := "&\"t2/shock_share\":"
const FIGHTING_T2: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
## The fused's rooms (5572e8f, after game-developer2's 81bc904): a fighting room where
## Workshops.fused_spots finds a spot at the machines (a rail along their row - the lathe hall, the
## foundry, the sewing hall, at times the gallery and the L corridor); in the second half one a rail
## of the room (Workshops.rails), up to FUSED_LATE_MAX.
const FUSED_LATE_MAX := 2
## The shock-workers' cap of half a room from this fighting room on (1c06cac: rooms 1-2 the introduction).
const SHOCK_FROM := 3
## One new role a room, in this order (the fused apart: the first room with a spot from room 3).
const T2_ORDER: Array[StringName] = [&"welder", &"inspector", &"fixer", &"loader"]
## The red cap (t2/red_max, the author's 8yav.2): the fused, the fixers and the presses together.
const RED_MAX := 3
## The second half: an elite room's elite a welder or a loader.
const LATE_ELITES: Array[StringName] = [&"welder", &"loader"]


## 4 as 8ya-v.2-2v, 3a changed it, on a walk of two seeds (the vents' way left alone): every one of
## the six met before the Brigade; the welder first (room 1); the inspector not before room 3; the
## fixer from room 2; a fixer after its first meeting (a random one) only in fights and hordes,
## 1-2; at most 3 red sources a room (the fused, the presses, the fixers) but where an appointed
## red role first came; at most one inspector; no tier 1 enemy off the vents.
## With 8yav.2b.1 in the code (NEW_MIX), its fighting rooms (skirmish, fight, horde, elite; off the
## vents) instead (_new_mix_problems): from fighting room 3 the shock-workers at most half of all a
## room's enemies (1c06cac); one new role a room in the order welder (room 1), inspector, fixer, loader;
## the fused first in the first room with a spot at the machines from room 3 that brings no other new
## role (since cadf11f, 464c90e: the first fighting room from 3 with no other new role, at a machine or a
## wall), or by the guarantee (§8яв.2в) at a wall in the last fighting room before the Brigade - with the
## vents in the fork's door the last one before it (the worst path); the inspector in every
## fighting room from room 2, one a wave; 2 different special roles from room 2, 3 from room 3 (a
## skirmish 2); a met role on in every fighting room after (the fused by his spots, fixers within the
## red cap); once met, a fused in every fighting room with a spot (Workshops.fused_spots), in the second
## half one a rail of the room (Workshops.rails) up to two, none in a room with no spot; the red cap 3
## (the guarantee's, the presses, the fused, the fixers - cut from the end); the second half's elite
## room's elite a welder or a loader. Every one met before the Brigade, no tier 1 enemy, as before.
func test_tier_2_s_waves_and_their_roles() -> bool:
	if not awaits_text(MARK, "rules 8t.4: tier 2's waves"):
		return true
	MetaStore.reach_tier(2)
	var new_mix := code_holds(NEW_MIX)
	var problems: Array[String] = []
	var met_first: Dictionary = {}
	for run_seed: int in [21711, 21712]:
		var knobs := PLAIN.duplicate()
		knobs.merge({&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
		await start_main(run_seed, knobs)
		no_hit_stop()
		await physics_frames(5)
		check(await _up_the_stairs(), "control: tier 2's room 1 (seed %d)" % run_seed)
		var met: Dictionary = {}
		var rooms: Array[Dictionary] = []
		for room in 12:
			await physics_frames(3)
			var number := int(director.run.room)
			var info: Dictionary = director.room_info()
			var type := StringName(info.get("type", &""))
			if type in [&"boss", &"rest_boss"]:
				break
			var vents := StringName(info.get("path", &"")) == &"vent"
			var roles: Dictionary = {}
			var fixers: Dictionary = {}
			var plain_fixers: Dictionary = {}
			var fused: Dictionary = {}
			var inspectors: Dictionary = {}
			# §8як.17: the inspector at most one a wave (not a room); by the wave it came in.
			var inspectors_by_wave: Dictionary = {}
			# §8яв.2б.1: every enemy of the room over its waves, by role (an elite by its role, the fused
			# in, the phantoms out), and the elites' roles.
			var counted: Dictionary = {}
			var elites: Array[StringName] = []
			var until := clock.now + 150.0
			while director.state == RunDirector.State.FIGHT and clock.now < until:
				var wave_index := int(waves.get(&"wave_index"))
				for enemy in waves.get_enemies():
					if not is_instance_valid(enemy) or not (enemy is Enemy) or Phantom.is_phantom(enemy):
						continue
					var role := StringName(enemy.get(&"role"))
					roles[role] = true
					if not counted.has(enemy.get_instance_id()):
						counted[enemy.get_instance_id()] = role
						if (enemy as Enemy).is_elite:
							elites.append(role)
					match role:
						&"fixer":
							fixers[enemy.get_instance_id()] = true
							# §8яв.2: an elite may be a fixer (a met role) - the room's elite, not a wave's.
							if not (enemy as Enemy).is_elite:
								plain_fixers[enemy.get_instance_id()] = true
						&"fused":
							fused[enemy.get_instance_id()] = true
						&"inspector":
							if not inspectors.has(enemy.get_instance_id()):
								var in_wave: Dictionary = inspectors_by_wave.get_or_add(wave_index, {})
								in_wave[enemy.get_instance_id()] = true
							inspectors[enemy.get_instance_id()] = true
					if (enemy as Enemy).is_active():
						kill(enemy)
				await physics_frames(1)
			var presses := 0
			for node in tree.get_nodes_in_group(&"machine_presses"):
				if main.is_ancestor_of(node):
					presses += 1
			var tag := "seed %d room %d (%s%s)" % [run_seed, number, type, ", vents" if vents else ""]
			if vents:
				# §8яв.2г: the vents hold tier 1's enemies; they introduce none of tier 2's.
				rooms.append({"number": number, "type": type, "new": [], "vents": true, "fought": false})
			else:
				for role: StringName in roles:
					if T1_ROLES.has(role):
						problems.append("%s: a tier 1 enemy %s" % [tag, role])
				var new_here: Array[StringName] = []
				for role: StringName in T2_NEW:
					if roles.has(role) and not met.has(role):
						met[role] = number
						new_here.append(role)
				# An appointed role comes into any room; a random fixer only into fights and hordes, 1-2.
				# §8як.17 (3544a65, game-developer-3): the fixer by the jumper's share - fighting rooms 2, 4,
				# 6... of any type, 1-2; the fused by the kamikaze's - the second half, every third, 1.
				# (§8яв.2б.1 in the code: these give way to _new_mix_problems after the walk.)
				var shares := code_holds("\"roles/healer_from\"")
				var ordinal := int(info.get("ordinal", -1))
				if not fixers.is_empty() and not new_mix:
					if number < 2:
						problems.append("%s: a fixer before room 2" % tag)
				if new_mix:
					pass
				elif shares:
					var fixer_room := ordinal >= 2 and (ordinal - 2) % 2 == 0
					if not plain_fixers.is_empty() and not new_here.has(&"fixer") and (not fixer_room or plain_fixers.size() > 2):
						problems.append("%s (fighting %d): %d fixers outside the jumper's share" % [tag, ordinal, plain_fixers.size()])
					var fused_room := bool(info.get("second_half", false)) and ordinal > 0 and ordinal % 3 == 0
					if not fused.is_empty() and not new_here.has(&"fused") and (not fused_room or fused.size() > 1):
						problems.append("%s (fighting %d): %d fused outside the kamikaze's share" % [tag, ordinal, fused.size()])
				elif not plain_fixers.is_empty() and not new_here.has(&"fixer") and (not type in [&"fight", &"horde"] or plain_fixers.size() > 2):
					problems.append("%s: %d random fixers" % [tag, plain_fixers.size()])
				var appointed_red := new_here.has(&"fixer") or new_here.has(&"fused")
				if fused.size() + presses + fixers.size() > 3 and not appointed_red and not new_mix:
					problems.append("%s: red sources %d fused + %d presses + %d fixers" % [tag, fused.size(), presses, fixers.size()])
				if new_mix:
					pass
				elif shares:
					for wave: int in inspectors_by_wave:
						if (inspectors_by_wave[wave] as Dictionary).size() > 1:
							problems.append("%s: %d inspectors in wave %d" % [tag, (inspectors_by_wave[wave] as Dictionary).size(), wave + 1])
				elif inspectors.size() > 1:
					problems.append("%s: %d inspectors" % [tag, inspectors.size()])
				if new_here.has(&"inspector") and number < 3 and not new_mix:
					problems.append("%s: the inspector before room 3" % tag)
				var by_role: Dictionary = {}
				for id: int in counted:
					by_role[counted[id]] = int(by_role.get(counted[id], 0)) + 1
				var waves_inspectors: Array[int] = []
				for wave: int in inspectors_by_wave:
					waves_inspectors.append((inspectors_by_wave[wave] as Dictionary).size())
				# §8яв.2б.1 (5572e8f): the room's spots at the machines and its lines (the rails' till
				# cadf11f; game-developer2's e8a11a7 named them fused_lines), read off its layout - only
				# before the healer (he stands at a machine or a wall, one a room, two late: no lines needed).
				var spot_here := false
				var rails_here := 0
				if new_mix and not code_holds(HEALER_FUSED) and arena.layout != null:
					var rng := RandomNumberGenerator.new()
					rng.seed = 1
					spot_here = not Workshops.fused_spots(arena.layout, 1, rng).is_empty()
					rails_here = Workshops.fused_lines(arena.layout).size() / 2
				rooms.append({
					"number": number, "type": type, "new": new_here, "vents": false, "fought": not roles.is_empty(),
					"template": String(info.get("template", "")).trim_prefix("t2_"), "second_half": bool(info.get("second_half", false)),
					"roles": by_role, "total": counted.size(), "elites": elites, "presses": presses,
					"inspectors_by_wave": waves_inspectors, "spot": spot_here, "rails": rails_here,
				})
			await physics_frames(5)
			if int(director.state) == int(RunDirector.State.VICTORY):
				break
			var kind := &""
			# §8яв.2в with §8яв.2г: the vents in a door here (the fork) - the guarantee counts the worst path.
			if not rooms.is_empty():
				rooms[-1]["vent_door"] = door_of(Door.KIND_VENT) != null
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST, Door.KIND_VENT]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		# How many new roles a room brings is ceil(unmet / fight rooms left) (8ya-v.2v, fa1e3ef) - its
		# spread on 500 seeds is game-developer's test_workforce24; here every role met, in order.
		for role: StringName in T2_NEW:
			if not met.has(role):
				problems.append("seed %d: %s never met before the Brigade" % [run_seed, role])
		if met.has(&"welder") and int(met[&"welder"]) != 1:
			problems.append("seed %d: the welder first met in room %d, not 1" % [run_seed, int(met[&"welder"])])
		if new_mix:
			problems.append_array(_new_mix_problems(run_seed, rooms, bool(director.run.get(&"vent_offer")), code_holds(HEALER_FUSED)))
		met_first[run_seed] = met
		await finish()
	check(problems.is_empty(), "%s tier 2's waves: %s" % ["§8яв.2б.1" if new_mix else "§8яв.2-2в, §8яв.3а", problems])
	print("NOTE §8яв first met (room by role): %s" % [met_first])
	return true


## §8яв.2б.1 on the fighting rooms of one walk (`rooms` as the walk wrote them, in order): the problems.
## `vent_offer`: the run's draw of the vents in the fork's door (§8яв.2г) - a control of the doors seen.
## `healer`: 8yak.9 since cadf11f - the fused in every fighting room once met (at a machine or a wall),
## two in the second half, his first meeting from room 3 anywhere; before it by his spots and rails.
func _new_mix_problems(run_seed: int, rooms: Array[Dictionary], vent_offer: bool, healer: bool = false) -> Array[String]:
	var out: Array[String] = []
	var fighting: Array[Dictionary] = []
	# The fighting rooms' numbers among the tier's fighting rooms (the vents' too), as walked.
	var ordinals: Dictionary = {}
	for room in rooms:
		if FIGHTING_T2.has(StringName(room["type"])):
			ordinals[int(room["number"])] = ordinals.size() + 1
		if not bool(room["vents"]) and FIGHTING_T2.has(StringName(room["type"])) and room.has("roles"):
			fighting.append(room)
	if fighting.is_empty():
		out.append("seed %d: no fighting room of tier 2 walked" % run_seed)
		return out
	# §8яв.2в: the last fighting room before the Brigade - the walk's last, and with the vents in the
	# fork's door the last before that door (the guarantee counts the worst path: the vents bring none).
	var lasts: Dictionary = {int(fighting[-1]["number"]): true}
	var vents_seen := false
	for room in rooms:
		if not bool(room.get("vent_door", false)):
			continue
		vents_seen = true
		var before := -1
		for each in fighting:
			if int(each["number"]) <= int(room["number"]):
				before = int(each["number"])
		if before > 0:
			lasts[before] = true
	if vents_seen != vent_offer:
		out.append("seed %d: control - the vents' door seen %s, the run's vent_offer %s" % [run_seed, vents_seen, vent_offer])
	var met: Dictionary = {}
	var hall_passed := ""
	for room in fighting:
		var number := int(room["number"])
		var ordinal := int(ordinals.get(number, number))
		var type := StringName(room["type"])
		var roles: Dictionary = room["roles"]
		var new_here: Array = room["new"]
		# A spot at the machines (Workshops.fused_spots); the fused it wants once met.
		var hall := bool(room.get("spot", false))
		var late := bool(room["second_half"])
		var want := (mini(int(room.get("rails", 0)), FUSED_LATE_MAX) if late else 1) if hall else 0
		# cadf11f: the workshops' healer - in every fighting room, at a machine or a wall, two late.
		if healer:
			want = FUSED_LATE if late else 1
		var tag := "seed %d room %d (%s, %s, rails %d%s)" % [run_seed, number, type, room["template"], int(room.get("rails", 0)), ", second half" if late else ""]
		var fused := int(roles.get(&"fused", 0))
		var fixers := int(roles.get(&"fixer", 0))
		var presses := int(room["presses"])
		# The shock-workers at most half of all the room's enemies, from fighting room 3 (1c06cac: rooms
		# 1-2 the introduction).
		var shock := int(roles.get(&"shock", 0))
		if ordinal >= SHOCK_FROM and shock * 2 > int(room["total"]):
			out.append("%s: %d shock-workers of %d" % [tag, shock, int(room["total"])])
		# The inspector in every fighting room from room 2, one a wave.
		if number >= 2 and not roles.has(&"inspector"):
			out.append("%s: no inspector" % tag)
		for count: int in room["inspectors_by_wave"]:
			if count > 1:
				out.append("%s: %d inspectors in a wave" % [tag, count])
		# Different special roles: 2 from room 2, 3 from room 3 (a skirmish 2).
		var specials := 0
		for role: StringName in roles:
			if role != &"shock":
				specials += 1
		var need := 0
		if number >= 3 and type != &"skirmish":
			need = 3
		elif number >= 2:
			need = 2
		if specials < need:
			out.append("%s: %d different special roles, at least %d: %s" % [tag, specials, need, roles])
		# A role met before comes on in every fighting room (the fused by his spots; fixers within the cap).
		for role: StringName in met:
			if role == &"fused" or roles.has(role):
				continue
			if role == &"fixer" and fused + presses >= RED_MAX:
				continue
			out.append("%s: %s (met in room %d) missing" % [tag, role, int(met[role])])
		# The fused: first in the first room with a spot at the machines from room 3 bringing no other
		# new role (in the last fighting room before the Brigade on any floor, the guarantee's); then
		# one in every fighting room with a spot, in the second half one a rail up to two, none in a
		# room with no spot; cut only by the red cap.
		if new_here.has(&"fused"):
			if number < 3:
				out.append("%s: the fused first met before room 3" % tag)
			if not healer and not hall and not lasts.has(number):
				out.append("%s: the fused first met in a room with no spot at the machines" % tag)
			if hall_passed != "":
				out.append("%s: the fused first met here, not in %s" % [tag, hall_passed])
		elif met.has(&"fused"):
			var guaranteed := 1 if new_here.has(&"fixer") else 0
			if fused > want:
				out.append("%s: %d fused, the rule %d" % [tag, fused, want])
			elif fused < want and fused + presses + guaranteed < RED_MAX:
				out.append("%s: %d fused, the rule %d, the red cap not reached (%d presses)" % [tag, fused, want, presses])
		elif (hall or healer) and number >= 3 and new_here.is_empty() and hall_passed == "":
			# His room: the first from 3 bringing no other new role - with a spot at the machines; since
			# cadf11f any (a wall will do).
			hall_passed = "room %d (%s)" % [number, room["template"]]
		# The red cap: the fused, the fixers and the presses at most 3 but the guarantee's own.
		if fused + fixers + presses > RED_MAX and not (new_here.has(&"fixer") or new_here.has(&"fused")):
			out.append("%s: red sources %d fused + %d fixers + %d presses" % [tag, fused, fixers, presses])
		# Inside the cap the fused before the fixers.
		if met.has(&"fused") and (hall or healer) and fixers > (1 if new_here.has(&"fixer") else 0) and fused < want:
			out.append("%s: %d fixers while %d fused short of the rule" % [tag, fixers, fused])
		# The second half: the elite room's elite a welder or a loader.
		if late and type == &"elite":
			for role: StringName in room["elites"]:
				if not LATE_ELITES.has(role):
					out.append("%s: the elite a %s, not a welder or a loader" % [tag, role])
		for role: StringName in new_here:
			met[role] = number
	# One new role a room, in its order: welder, inspector, fixer, loader (never later before earlier).
	for i in range(1, T2_ORDER.size()):
		var a := T2_ORDER[i - 1]
		var b := T2_ORDER[i]
		if met.has(a) and met.has(b) and int(met[b]) < int(met[a]):
			out.append("seed %d: %s met in room %d before %s in room %d" % [run_seed, b, int(met[b]), a, int(met[a])])
	return out


## E at the stairs' way up: true in tier 2's room 1.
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
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1
