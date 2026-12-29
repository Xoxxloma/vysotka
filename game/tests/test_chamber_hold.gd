## A shot leaves its enemies for the fists: where «Стриж» lands and where «Гарпун» brings the hooked one, those near are
## stunned and stay where they stand; only what throws on purpose throws. On the game's defaults.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP := preload("res://enemies/creep.tscn")
const LUNGE := &"lunge"
const HARPOON := &"harpoon"
## The flight and a step after it; the hook out to 7 m and its catch pulled back - each at most.
const SHOT_SEC := 1.2
## He stood where he was, m: nothing threw him.
const STOOD := 0.15
## A stun is told this near its seconds.
const NEAR_SEC := 0.06

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


## `chamber` at `level` with `passives`, the hero at the origin aiming ahead, the drum charged.
func _stage(chamber: StringName, level: int = 1, passives: Array[StringName] = []) -> void:
	if _rig == null:
		_rig = Rig.new(self, chamber, passives)
	_rig.hold(chamber, passives)
	while _rig.rig.drum.drum.level_of(chamber) < level:
		check(_rig.rig.drum.drum.raise_level(chamber, level), "control: a level up")
	Events.drum_changed.emit()
	_rig.hero.teleport(Vector3.ZERO)
	_rig.rig.drum.cut_cooldown(100.0)
	await _rig.wait(0.4)


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(Rig.TOUGH)
	enemy.health.reset()
	return enemy


## F, then each of `bodies` watched: the seconds it was stunned for in one piece (0 - never), all of them over.
func _stunned_by_a_shot(bodies: Array[Enemy]) -> Array[float]:
	var ticks: Array[int] = []
	ticks.resize(bodies.size())
	check(_rig.rig.drum.fire(), "control: F")
	var left := SHOT_SEC * Engine.physics_ticks_per_second
	while left > 0.0 or bodies.any(func(body: Enemy) -> bool: return body.is_stunned()):
		await physics_frames(1)
		left -= 1.0
		for index in bodies.size():
			if bodies[index].is_stunned():
				ticks[index] += 1
	var out: Array[float] = []
	for count in ticks:
		out.append(float(count) / Engine.physics_ticks_per_second)
	return out


func _drop(bodies: Array[Enemy]) -> void:
	for body in bodies:
		body.free()


# --- «Стриж» ----------------------------------------------------------------------------

func test_the_landing_stuns_those_near_and_throws_nobody() -> bool:
	for row: Array in [[1, 1.0], [2, 1.0], [3, 1.3]]:
		await _stage(LUNGE, row[0] as int)
		var spots: Array[Vector3] = [Vector3(1.8, 0.0, -9.0), Vector3(-1.4, 0.0, -10.0), Vector3(3.6, 0.0, -9.0)]
		var bodies: Array[Enemy] = []
		for spot in spots:
			bodies.append(_creep(spot))
		await physics_frames(2)
		var stunned := await _stunned_by_a_shot(bodies)
		check(Rig.lost(bodies[0]) > 0.0, "control: the blast struck")
		check_near(stunned[0], row[1] as float, "level %d: one beside him" % row[0], NEAR_SEC)
		check_near(stunned[1], row[1] as float, "level %d: one ahead of him" % row[0], NEAR_SEC)
		check_near(stunned[2], 0.0, "level %d: one past the blast" % row[0])
		for index in spots.size():
			check(Flat.distance(bodies[index].global_position, spots[index]) < STOOD, "level %d: he stands where he stood: %s" % [row[0], bodies[index].global_position])
		_drop(bodies)
	return true


## The lane throws aside as ever and stuns nobody, the third level neither.
func test_the_lane_throws_and_stuns_nobody() -> bool:
	for level: int in [1, 3]:
		await _stage(LUNGE, level)
		var bodies: Array[Enemy] = [_creep(Vector3(0.5, 0.0, -4.0))]
		await physics_frames(2)
		var stunned := await _stunned_by_a_shot(bodies)
		check(Rig.lost(bodies[0]) > 0.0, "control: the lane struck")
		check_near(stunned[0], 0.0, "level %d: no stun" % level)
		check(bodies[0].global_position.x > 1.5, "level %d: thrown aside: x %.1f" % [level, bodies[0].global_position.x])
		_drop(bodies)
	return true


## «Бульдозер» carries off those at the landing too, on purpose.
func test_the_plow_carries_those_at_the_landing() -> bool:
	await _stage(LUNGE, 1, [&"lunge_plow"])
	var bodies: Array[Enemy] = [_creep(Vector3(1.8, 0.0, -9.0))]
	await physics_frames(2)
	var stunned := await _stunned_by_a_shot(bodies)
	check(bodies[0].global_position.z < -11.0, "along the flight: z %.1f" % bodies[0].global_position.z)
	check_near(stunned[0], 1.0, "and stunned", NEAR_SEC)
	_drop(bodies)
	return true


# --- «Гарпун» ---------------------------------------------------------------------------

## The hooked one is held as ever; those round him are held where they stand, whatever the passives.
func test_the_hook_holds_the_hooked_one_and_those_round_him() -> bool:
	for row: Array in [[1, []], [3, []], [1, [&"harpoon_splash"]]]:
		var passives: Array[StringName] = []
		passives.assign(row[1] as Array)
		await _stage(HARPOON, row[0] as int, passives)
		var told := "level %d %s" % [row[0], passives]
		var by_him := Vector3(2.4, 0.0, -1.5)
		var far := Vector3(-6.0, 0.0, -1.5)
		var bodies: Array[Enemy] = [_creep(Vector3(0.0, 0.0, -7.0)), _creep(by_him), _creep(far)]
		await physics_frames(2)
		var stunned := await _stunned_by_a_shot(bodies)
		check(Rig.lost(bodies[1]) > 0.0, "control: the splash struck")
		check_near(stunned[0], 1.5, "%s: the hooked one" % told, NEAR_SEC)
		check_near(stunned[1], 0.8, "%s: one by him" % told, NEAR_SEC)
		check_near(stunned[2], 0.0, "%s: one far off" % told)
		check(Flat.distance(bodies[1].global_position, by_him) < STOOD, "%s: he stands where he stood: %s" % [told, bodies[1].global_position])
		_drop(bodies)
	return true
