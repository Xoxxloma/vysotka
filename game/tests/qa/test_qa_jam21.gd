## Acceptance, rules 8t.8 (the author's own rule, the lead's 5eee5d8; game-developer's 63154bd): the
## fixer's field jams the drum.
## 8: the hero in a fixer's field (after its 0.5 s warning) - no recharge, neither by the time nor
##    by the fists; a shot a misfire, its charge spent (an overclocked active one too: no shot, no
##    psychosis - the lead's R-91, task 50); out of the field the recharge goes on where it stood.
##    The warning jams nothing.
## Mutations (the lead): the drum recharging in the field; a shot in the field firing; the jam in
## the warning (before the field).
## The loop's drum (task-10.cfg's: preset 7, the rewards), the zone the game's own (FixerZone.make,
## its warning, its field) at the hero. The code by name: DrumController (cooldown_left, is_ready,
## advance, is_jammed), Drum (hammer, chamber_info, overclock), FixerZone
## (make, is_warning, is_field), psychosis_accumulated.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## Rules 8t.1, 8t.7: the zone 3 m, its warning 0.5 s, its field 5 s.
const ZONE_RADIUS := 3.0
const ZONE_WARN := 0.5
## Rules 8c.5, 8c.6, 8c.8: the loop's recharge 6 s, a swing that hit 0.4, the strike 12 uncharged.
const BASE := 6.0
const CHARGE := 0.4
const WINDUP := 0.25
const UNCHARGED := 12.0

var _centre := Vector3.ZERO


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	check(_centre.is_finite(), "control: open floor in the room")
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (loop10's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return _centre + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)


## The fixer's zone (the game's own) at the hero's feet; true once its field is on.
func _zone_here() -> Node3D:
	var zone := (FixerZone as Script).call(&"make", _centre) as Node3D
	arena.add_child(zone)
	await physics_frames(1)
	return zone


func _until_field(zone: Node3D) -> bool:
	var until := clock.now + ZONE_WARN + 1.0
	while is_instance_valid(zone) and bool(zone.call(&"is_warning")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return is_instance_valid(zone) and bool(zone.call(&"is_field"))


func _strike_hits(enemy: Node3D, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == &"strike":
			out.append(hit)
	return out


## Q with the drum charged: its shot spends the charge (§8яу.12) - the recharge 6 s.
func _q() -> void:
	await _ready_drum()
	await tap(&"drum_click")
	await physics_frames(2)


## A floor point 4 m from the zone's middle, free in the layout (out of its 3 m).
func _out_of_zone() -> Vector3:
	for degrees: float in [180.0, 90.0, 270.0, 0.0, 135.0, 225.0, 45.0, 315.0]:
		var at := _ahead(ZONE_RADIUS + 1.0, degrees)
		var local := arena.to_local(at)
		if arena.layout.is_free(Vector2(local.x, local.z), 0.6):
			return at
	return _ahead(ZONE_RADIUS + 1.0, 180.0)


## 8: the warning jams nothing (M3); in the field the recharge stands - by the time (M1) and by
## the fists (M1); out of it it goes on where it stood.
func test_the_field_stands_the_recharge_the_warning_does_not() -> bool:
	await _setup(22301)
	var bag := await _enemy(&"creep", _ahead(1.5))
	# Two chambers loaded: Q begins the recharge (loop10's).
	drum.install(2, &"chain")
	await physics_frames(2)
	await _q()
	check(not drum.is_ready() and float(drum.cooldown_left()) > BASE - 0.5, "control: the recharge begun: %.2f s left" % float(drum.cooldown_left()))
	var zone := await _zone_here()
	check(bool(zone.call(&"is_warning")), "control: the zone lit (its warning)")
	var left := float(drum.cooldown_left())
	var t0 := clock.now
	var on := await _until_field(zone)
	check(on, "control: the zone's field on, the hero in it")
	# The warning (0.5 s, a frame of it gone before t0): the time recharges as ever (M3).
	var recharged := left - float(drum.cooldown_left())
	check_near(recharged, ZONE_WARN, "§8т.8 (M3) the warning jams nothing: %.2f s of its 0.5 recharged (%.2f s watched)" % [recharged, clock.now - t0], 3.0 * TICK)
	check(bool(drum.call(&"is_jammed")), "control: in the field the drum is jammed")
	# The field: 2 s of time take nothing (M1).
	left = float(drum.cooldown_left())
	await game_seconds(2.0)
	check_near(float(drum.cooldown_left()), left, "§8т.8 (M1) in the field the time recharges nothing", 0.001)
	# A swing that hit, in the field: nothing (M1, the fists).
	bag.global_position = _ahead(1.5)
	bag.clear_knockback()
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var from := enemy_hits.size()
	left = float(drum.cooldown_left())
	await tap(&"punch")
	await game_seconds(0.2)
	check(not hits_on(bag, from).is_empty(), "control: the punch in the field hit")
	check_near(float(drum.cooldown_left()), left, "§8т.8 (M1) in the field the fists charge nothing (0.4 a swing out of it)", 0.001)
	# Out of it: the recharge goes on where it stood.
	place_player(_out_of_zone())
	await physics_frames(2)
	check(not bool(drum.call(&"is_jammed")), "control: out of the field")
	left = float(drum.cooldown_left())
	t0 = clock.now
	await game_seconds(1.0)
	check_near(left - float(drum.cooldown_left()), clock.now - t0, "§8т.8 out of the field the recharge goes on", 2.0 * TICK)
	await finish()
	return true


## 8: a charged strike in the field - a misfire: no module fired (the wave's 25 nowhere), the
## strike uncharged (12), the charge spent, the hammer on (M2).
func test_a_strike_in_the_field_misfires_and_spends_the_charge() -> bool:
	await _setup(22302)
	var bag := await _enemy(&"creep", _ahead(1.5))
	var side := await _enemy(&"creep", _ahead(3.5, 100.0))
	# A second module: the hammer has somewhere to go past the wave.
	drum.install(2, &"chain")
	await physics_frames(2)
	await _ready_drum()
	var hammer := int(drum.drum.shot_chamber(true))
	check_eq(drum.drum.module_at(hammer), &"wave", "control: the wave under the hammer")
	var zone := await _zone_here()
	check(await _until_field(zone), "control: the zone's field on, the hero in it")
	check(drum.is_ready(), "control: the drum charged in the field")
	var shots := fired.size()
	var from := enemy_hits.size()
	var heard := captions.size()
	await tap(&"grab")
	await game_seconds(WINDUP + 0.3)
	check_eq(fired.size() - shots, 1, "control: the strike acted the drum once")
	if fired.size() > shots:
		var shot: Dictionary = fired[shots]
		check_eq(shot.get("outcome"), Drum.OUT_MISFIRE, "§8т.8 (M2) a shot in the field misfires: %s" % [shot])
	var strikes := _strike_hits(bag, from)
	check_eq(strikes.size(), 1, "control: the strike landed")
	if not strikes.is_empty():
		check_near(float(strikes[0]["amount"]), UNCHARGED, "§8т.8 (M2) the strike uncharged: 12", 0.001)
	check(hits_on(side, from).is_empty(), "§8т.8 (M2) no wave went off (the creep 3.5 m aside untouched)")
	var said := false
	for i in range(heard, captions.size()):
		said = said or captions[i].begins_with("ОСЕЧКА")
	check(said, "§8т.8 «ОСЕЧКА …» said: %s" % [captions.slice(heard)])
	check(not drum.is_ready(), "§8т.8 the charge spent")
	check(int(drum.drum.shot_chamber(true)) != hammer, "§8т.8 the hammer went on past the wave")
	await finish()
	return true


## 8 with §8яу.4 and the lead's R-91 (task 50): an overclocked active chamber in the field - a misfire
## too: no shot, so no +10 of psychosis; the charge spent. Out of the field the same chamber's shot
## gives its +10 (the control).
func test_an_overclocked_chamber_in_the_field_misfires_without_psychosis() -> bool:
	await _setup(22303)
	drum.install(1, &"chain", true)
	# A live enemy: the drum acts in a fight only.
	var _bag := await _enemy(&"creep", _ahead(1.5))
	await physics_frames(2)
	check(bool(drum.drum.is_overclocked_chamber(1)), "control: «Разрядник» (2) overclocked")
	# Out of the field its shot gives +10 (§8яу.4).
	drum.drum.hammer = 1
	await _ready_drum()
	var before := float(drum.psychosis_accumulated())
	await tap(&"grab")
	await game_seconds(WINDUP + 0.3)
	check_near(float(drum.psychosis_accumulated()) - before, 10.0, "control (§8яу.4): out of the field the overclocked shot +10", 0.001)
	await game_seconds(1.3)
	drum.drum.hammer = 1
	await _ready_drum()
	check_eq(int(drum.drum.shot_chamber(true)), 1, "control: the overclocked chamber under the hammer")
	var zone := await _zone_here()
	check(await _until_field(zone), "control: the zone's field on, the hero in it")
	var psychosis := float(drum.psychosis_accumulated())
	var shots := fired.size()
	await tap(&"grab")
	await game_seconds(WINDUP + 0.3)
	if fired.size() > shots:
		check_eq((fired[shots] as Dictionary).get("outcome"), Drum.OUT_MISFIRE, "§8т.8 the overclocked chamber in the field misfires: %s" % [fired[shots]])
	else:
		check(false, "control: the strike acted the drum")
	check_near(float(drum.psychosis_accumulated()), psychosis, "§8яу.4, R-91 no psychosis from it: no shot", 0.001)
	check(not drum.is_ready(), "§8т.8 the charge spent")
	await finish()
	await finish()
	return true
