## Acceptance, rules 8yao.4-5 (task 34.4-34.5, D-082; game-developer2's 145fc2fb, the lead's 3fbc217f):
##   «Хронослед» (chronotrail, once): after a dash a strip of distorted time along its whole way for
##     chronotrail/sec 3 s, hitting the enemies standing in it chronotrail/dps 10 a second; with «Шлейф» (8l) it
##     stacks - the strip both slows and hits;
##   «Жёсткая посадка» (hard_landing, once): at the dash's end a blow over hard_landing/radius 2.5 m, of
##     hard_landing/share 0.5 of a fist's blow, a short push; with «Кинетик» (the wave at the dash's start) it
##     stacks - the dash hits at both ends.
## Their damage x upgrade/power / 1.5 (the lead, 3fbc217f): the rule's numbers at the game's power 1.5 - set
## here (TestCase pins 1). «Taken once»: test_qa_upgrades (their «Раз»). A dash along +X from open floor (as
## test_qa_meta18), enemies standing (no target); read by the hits' tags chronotrail and hard_landing (and
## kinetic), the strip's slow by is_slowed(). PENDING till the game has the upgrades.
extends "res://tests/qa/qa_base.gd"

const SEC := 3.0
const DPS := 10.0
const RADIUS := 2.5
## Task 67 (game-developer): «Жёсткая посадка» ур. 1 - a third of a fist's blow (the critic's table; a half from ур. 2).
const SHARE := 1.0 / 3.0
const FIST := 10.0
const CALM := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0, &"creep/damage": 0.0, &"creep/hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0, &"upgrade/power": 1.5,
}
## The strip's half width (chronotrail/width 1.4) and a creep's body: one 1.6 m off the way never in it.
const OFF_THE_WAY := 1.6
var META_PATH: String = qa_meta_path("dash34")

var _centre := Vector3.ZERO


## The knobs; a creep on the dash's way hit 10 a second for 3 s (30, a tick's slack), then no more; one 1.6 m
## off the way none; without the upgrade none.
func test_the_chronotrail_hits_on_the_way_3_s() -> bool:
	for taken: bool in [true, false]:
		if not await _setup(34501):
			return true
		if taken:
			_apply({&"chronotrail": 1})
		var on_way := await _enemy(&"creep", _ahead(1.75))
		var aside := await _enemy(&"creep", _ahead(1.75) + Vector3.BACK * OFF_THE_WAY)
		var from := enemy_hits.size()
		var ended := await _dash()
		await game_seconds(SEC + 0.5 - (clock.now - ended))
		var on := _tagged(on_way, &"chronotrail", from)
		if taken:
			for row: Array in [[&"chronotrail/sec", SEC], [&"chronotrail/dps", DPS]]:
				check_near(Tuning.default_of(row[0]), float(row[1]), "§8яо.4 %s %s in the game" % row, 0.001)
			check_near(on, DPS * SEC, "§8яо.4 «Хронослед»: the creep on the way %.0f a second for %.0f s" % [DPS, SEC], DPS * 0.25 + 0.01)
			check_eq(_tagged(aside, &"chronotrail", from), 0.0, "§8яо.4 one 1.6 m off the way: none")
			var later := enemy_hits.size()
			await game_seconds(1.0)
			check_eq(_tagged(on_way, &"chronotrail", later), 0.0, "§8яо.4 after its 3 s the strip hits no more")
		else:
			check_eq(on, 0.0, "control: without «Хронослед» none")
		await finish()
	return true


## With «Шлейф» bought: the creep on the way both slowed and hit (they stack).
func test_the_chronotrail_with_the_trail_slows_and_hits() -> bool:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.set_steps(&"trail", 1)
	if not await _setup(34501):
		_gone()
		return true
	_apply({&"chronotrail": 1})
	var on_way := await _enemy(&"creep", _ahead(1.75))
	var from := enemy_hits.size()
	await _dash()
	await physics_frames(2)
	check(on_way.is_slowed(), "§8яо.4 with «Шлейф» the strip slows the creep on the way")
	await game_seconds(1.0)
	check(_tagged(on_way, &"chronotrail", from) > 0.0, "§8яо.4 with «Шлейф» it hits it too")
	await finish()
	_gone()
	return true


## «Жёсткая посадка»: creeps within 2.5 m of where the dash ended hit with half a fist's blow and pushed; one
## farther none; with «Кинетик» the one by the start hit too (both ends).
func test_the_hard_landing_at_the_dash_s_end() -> bool:
	for kinetic: bool in [false, true]:
		if not await _setup(34501):
			return true
		_apply({&"hard_landing": 1})
		if kinetic:
			drum.install(1, &"kinetic")
			await physics_frames(2)
		var end_guess := _ahead(3.5)
		var near := await _enemy(&"creep", end_guess + Vector3.BACK * 1.8)
		var far := await _enemy(&"creep", end_guess + Vector3.BACK * 3.6)
		var by_start := await _enemy(&"creep", _centre + Vector3.FORWARD * 1.8)
		var from := enemy_hits.size()
		await _dash()
		var end := player.global_position
		await game_seconds(0.5)
		check(flat_distance(end_guess + Vector3.BACK * 1.8, end) <= RADIUS - 0.2 and flat_distance(end_guess + Vector3.BACK * 3.6, end) >= RADIUS + 0.4, "control: one within 2.5 m of the end, one past it (the end %s)" % end)
		var landed := _hits(near, &"hard_landing", from)
		for row: Array in [[&"hard_landing/radius", RADIUS], [&"hard_landing/share", SHARE]]:
			check_near(Tuning.default_of(row[0]), float(row[1]), "§8яо.5 %s %s in the game" % row, 0.001)
		check(landed.size() == 1 and absf(float(landed[0]["amount"]) - FIST * SHARE) <= 0.01, "§8яо.5 «Жёсткая посадка»: within 2.5 m half a fist's blow (%.1f): %s" % [FIST * SHARE, landed])
		check(not landed.is_empty() and float(landed[0].get("knockback", 0.0)) > 0.0, "§8яо.5 and a short push")
		check(_hits(far, &"hard_landing", from).is_empty(), "§8яо.5 farther than 2.5 m none (%.1f m)" % flat_distance(far.global_position, end))
		if kinetic:
			check(not _hits(by_start, &"kinetic", from).is_empty(), "§8яо.5 with «Кинетик» the dash hits at its start too")
			check(not landed.is_empty(), "§8яо.5 ... and at its end")
		await finish()
	return true


## The hits on `enemy` tagged `tag` since `from` (enemy_hits).
func _hits(enemy: Node, tag: StringName, from: int) -> Array:
	var out: Array = []
	for n in range(from, enemy_hits.size()):
		if enemy_hits[n]["enemy"] == enemy and StringName(enemy_hits[n].get("tag", &"")) == tag:
			out.append(enemy_hits[n])
	return out


func _tagged(enemy: Node, tag: StringName, from: int) -> float:
	var out := 0.0
	for hit: Dictionary in _hits(enemy, tag, from):
		out += float(hit["amount"])
	return out


func _apply(taken: Dictionary) -> void:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"Upgrades":
			load(entry["path"]).call(&"apply", taken)


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


## Open floor nearest the room's middle, the hero there aiming +X; false (and PENDING) while the game has no
## chronotrail/sec.
func _setup(run_seed: int) -> bool:
	await start_main(run_seed, CALM)
	no_hit_stop()
	await stage()
	# The upgrades in the game (their knobs are read once they act - default_of() is 0 before that).
	var known: Array = []
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"Upgrades":
			known = (load(entry["path"]) as Script).get_script_constant_map().get("ALL", [])
	if not known.has(&"chronotrail"):
		pending("§8яо.4-5 the dash's upgrades - await chronotrail/sec in the game")
		await finish()
		return false
	_centre = Vector3.INF
	for clear: float in [4.5, 4.0, 3.7]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	check(_centre.is_finite(), "control: open floor in the room")
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	return true


func _ahead(distance: float) -> Vector3:
	return _centre + Vector3.RIGHT * distance


## A dash along +X from the middle; the game time it ended.
func _dash() -> float:
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(1)
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	return clock.now


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## The point nearest the room's middle with `clear` m of floor round it (test_qa_meta18's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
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
