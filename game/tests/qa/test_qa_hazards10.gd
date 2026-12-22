## Acceptance, rules 8c.3 (task 10; 58b3cbc, df8b51d R-46): an enemy knocked back
## faster than 6 m/s (the shaft's threshold, 2.14) that touches a switchboard, a
## pipe, a barrel or a gas cylinder sets it off as a thrown one does (2.17) - by
## any push, not the hero's only, with the grab or without, at any preset. Slower:
## nothing. The switchboard by a knocked creep is test_qa_env's already.
##
## The code (game-developer's slice 10.1). Until the code holds `strike/windup`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const TOUGH := {
	&"creep/hp": 500.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"env/pipe_period": 1000.0, &"env/count_min": 4.0, &"env/count_max": 4.0,
}
## The kitchen's cylinder is a barrel with the cylinder's model (EnvTargets.GAS_MODEL).
const GAS_MODEL := "gas_cylinder"

var took: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, TOUGH.merged(knobs, true))
	no_hit_stop()
	await stage()
	took = []
	if not Events.env_took.is_connected(_on_took):
		Events.env_took.connect(_on_took)
	await physics_frames(2)


func _on_took(enemy: Node3D, what: StringName) -> void:
	took.append([enemy, what, clock.now])


func _teardown() -> void:
	if Events.env_took.is_connected(_on_took):
		Events.env_took.disconnect(_on_took)
	await finish()


func _targets(kind: StringName, gas: bool = false) -> Array[EnvTarget]:
	var out: Array[EnvTarget] = []
	for target in EnvTargets.targets(arena):
		if target.kind == kind and (String(target.get(&"model_override")) == GAS_MODEL) == gas:
			out.append(target)
	return out


static func spot_of(target: EnvTarget) -> Vector3:
	return Vector3(target.global_position.x, 0.0, target.global_position.z)


static func inward_of(target: EnvTarget) -> Vector3:
	return Vector3(target.inward.x, 0.0, target.inward.y).normalized()


func _taken(enemy: Variant) -> StringName:
	for entry: Array in took:
		if entry[0] == enemy:
			return entry[1]
	return &""


## A room with a hazard of `kind` (`gas`: the kitchen's cylinder): the first of the
## seeds that has one; null when none.
func _room_with(kind: StringName, gas: bool, knobs: Dictionary) -> EnvTarget:
	if gas:
		# The cylinders stand in the kitchen (PlaceRooms.KITCHEN): the room built for the test.
		await _setup(3810, knobs)
		arena.build(PlaceRooms.make(PlaceRooms.KITCHEN))
		await physics_frames(3)
		if not _targets(kind, true).is_empty():
			return _targets(kind, true)[0]
		await _teardown()
		return null
	for run_seed in range(3810, 3890):
		await _setup(run_seed, knobs)
		for target in _targets(kind, gas):
			if _room_round(target):
				return target
		await _teardown()
	return null


## The scene's spots by `target` on open floor (whatever room the run opened): the creep 1 m out of
## it, the hero 1.6 m behind the creep, a barrel's bystander 2 m to the side.
func _room_round(target: EnvTarget) -> bool:
	var out := _away_from(target)
	var spots: Array[Vector3] = [spot_of(target) + out * 1.0, spot_of(target) + out * 2.6]
	if target.kind == EnvTarget.KIND_BARREL:
		spots.append(spot_of(target) + Vector3(-out.z, 0.0, out.x) * 2.0)
	for at in spots:
		var local := arena.to_local(at)
		if not arena.layout.is_free(Vector2(local.x, local.z), 0.5):
			return false
	return true


## Which way into the room from a barrel: toward the centre of the arena.
func _away_from(target: EnvTarget) -> Vector3:
	if target.kind != EnvTarget.KIND_BARREL:
		return inward_of(target)
	var toward := flat(arena.to_global(Vector3.ZERO) - spot_of(target))
	return toward.normalized() if toward.length() > 0.5 else Vector3.RIGHT


## A creep 1 m out from `target`, the hero 1.6 m beyond it, aiming at the target.
func _creep_before(target: EnvTarget) -> Enemy:
	var out := _away_from(target)
	var creep := spawn(&"creep", spot_of(target) + out * 1.0)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = spot_of(target) + out * 1.0
	creep.clear_knockback()
	place_player(creep.global_position + out * 1.6)
	aim(-out)
	await physics_frames(2)
	return creep


## How `creep` is sent into the hazard: the strike, a finisher, a push of nobody's.
func _send(creep: Enemy, target: EnvTarget, how: String, speed: float) -> void:
	match how:
		"strike":
			await tap(&"grab")
			await game_seconds(0.25 + 0.6)
		"punch":
			await tap(&"punch")
			await game_seconds(0.7)
		"push":
			creep.apply_knockback(-_away_from(target) * speed)
			await game_seconds(0.7)


## What a hazard did to the creep: "pipe" - 30 of the pipe and a stun; "barrel" -
## it blew up (a bystander 2 m off took 40); "" - nothing.
func _set_off(target: EnvTarget, creep: Enemy, bystander: Enemy) -> String:
	if _taken(creep) != target.kind:
		return ""
	if target.kind == EnvTarget.KIND_PIPE:
		var pipe := hits_on(creep).filter(func(h: Dictionary) -> bool: return h["tag"] == EnvTarget.TAGS[EnvTarget.KIND_PIPE])
		return "pipe" if pipe.size() == 1 and is_equal_approx(float(pipe[0]["amount"]), 30.0) and creep.is_stunned() else "pipe?"
	if target.kind == EnvTarget.KIND_BARREL:
		# Its blast's own blow (a push of one body into another, §8яш.1, is no part of it).
		var blast := 0.0
		for hit: Dictionary in (hits_on(bystander) if bystander != null else []):
			if hit["tag"] == EnvTarget.TAGS[EnvTarget.KIND_BARREL]:
				var amount: float = hit["amount"]
				blast += amount
		return "barrel" if bystander != null and is_equal_approx(blast, 40.0) else "barrel?"
	return String(target.kind)


## Each way and speed against `kind`, each in a fresh room. `rows`: [how, speed, knobs, set off].
func _try(kind: StringName, gas: bool, rows: Array) -> void:
	for row: Array in rows:
		var target := await _room_with(kind, gas, row[2])
		check(target != null, "control: a room with a %s%s" % [kind, " (gas)" if gas else ""])
		if target == null:
			return
		var bystander: Enemy = null
		if kind == EnvTarget.KIND_BARREL:
			var out := _away_from(target)
			bystander = spawn(&"creep", spot_of(target) + Vector3(-out.z, 0.0, out.x) * 2.0)
		var creep := await _creep_before(target)
		var hits_before := hits_on(creep).size()
		await _send(creep, target, String(row[0]), float(row[1]))
		check(String(row[0]) == "push" or hits_on(creep).size() > hits_before, "control: the %s landed" % row[0])
		var what := _set_off(target, creep, bystander)
		var wanted := (String(kind) if row[3] else "")
		check_eq(what, wanted, "§8c.3 %s%s: a creep sent by %s at %.0f m/s %s" % [kind, " (gas)" if gas else "", row[0], row[1], "sets it off" if row[3] else "does not"])
		await _teardown()


## The pipe: 30 and a stun, from 6 m/s by anything - the strike (16), a finisher
## with the grab on (12, R-46), a push of nobody's (12); 4 m/s nothing.
func test_a_creep_knocked_into_the_pipe_sets_it_off() -> bool:
	await _try(EnvTarget.KIND_PIPE, false, [
		["strike", 16.0, {}, true],
		["punch", 12.0, {&"fists/knockback": 12.0}, true],
		["push", 12.0, {}, true],
		["punch", 4.0, {&"fists/knockback": 4.0}, false],
		["push", 4.0, {}, false],
	])
	return true


## The barrel: 40 and 10 m/s to everyone within 3 m, from 6 m/s by anything.
func test_a_creep_knocked_into_a_barrel_blows_it_up() -> bool:
	await _try(EnvTarget.KIND_BARREL, false, [
		["strike", 16.0, {}, true],
		["push", 12.0, {}, true],
		["punch", 4.0, {&"fists/knockback": 4.0}, false],
	])
	return true


## The kitchen's gas cylinder: as the barrel (rules 2a, 2.18).
func test_a_creep_knocked_into_a_gas_cylinder_blows_it_up() -> bool:
	await _try(EnvTarget.KIND_BARREL, true, [
		["strike", 16.0, {}, true],
		["push", 4.0, {}, false],
	])
	return true
