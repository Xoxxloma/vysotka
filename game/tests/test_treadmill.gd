## The delivery man's treadmill: he runs on it on the spot, his planted feet going back with its belt; his
## head, not his run, turns to the hero; nobody walks through it and no blow moves him off it.
extends "res://tests/resident_case.gd"

const RUNNING_BELT := preload("res://art/running_belt.gd")
const PARTS := preload("res://tests/stubs/figure_parts.gd")
## A blade's ball this near its lowest stands on the belt; it slips along it no more than this in one step (metres).
const PLANTED := 0.01
const SLIP := 0.02
const FPS := 60.0


func _look() -> CharacterVisual:
	return _director.resident().get_node(^"Look") as CharacterVisual


## A bone's `mark` (PARTS.worn) as it is drawn (in his own space).
func _at(mark: Node3D) -> Transform3D:
	return _look().global_transform.affine_inverse() * mark.global_transform


## How far to a side `mark` faces off how it stood at `from` (degrees).
func _yaw(mark: Node3D, from: Transform3D) -> float:
	return rad_to_deg((_at(mark).basis * from.basis.inverse()).orthonormalized().get_euler().y)


## The balls' places over `length` seconds: side -> its points, a frame each.
func _steps(length: float) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {"Left": [], "Right": []}
	var marks: Dictionary[String, Node3D] = {}
	for side: String in out:
		marks[side] = PARTS.worn(_look(), side + "ToeBase")
	for frame in roundi(length * FPS):
		await tree.process_frame
		for side: String in out:
			out[side].append(_at(marks[side]).origin)
	return out


func test_his_planted_feet_go_with_the_belt() -> bool:
	await _meet(&"delivery_man", 119801)
	await _steps(1.0)
	var steps := await _steps(3.0)
	for side: String in steps:
		var points: Array = steps[side]
		var heights := points.map(func(at: Vector3) -> float: return at.y)
		var low: float = heights.min()
		var high: float = heights.max()
		check(high - low > 0.12, "his %s foot lifted: a run" % side)
		var stood := 0
		var from := 0.0
		var worst := 0.0
		var planted := 0
		for at: Vector3 in points:
			if at.y - low > PLANTED:
				stood = 0
				continue
			if stood == 0:
				from = at.z
			worst = maxf(worst, absf(at.z - from - RUNNING_BELT.PACE * stood / FPS))
			stood += 1
			planted += 1
		check(planted > 10 and worst <= SLIP, "his %s foot slips along the belt by %.1f cm at most" % [side, worst * 100.0])
	return true


func test_he_runs_on_through_a_blow_and_turns_his_head_alone() -> bool:
	await _meet(&"delivery_man", 119801)
	var him := _director.resident()
	var at := him.position
	var hero := _scene.player
	hero.teleport(him.global_position + Vector3(-1.3, 0.0, 0.7))
	var head := PARTS.worn(_look(), "Head")
	var hips := PARTS.worn(_look(), "Hips")
	await physics_frames(40)
	var head_from := _at(head)
	var hips_from := _at(hips)
	hero.teleport(him.global_position + Vector3(1.3, 0.0, 0.7))
	await physics_frames(40)
	check(absf(_yaw(head, head_from)) > 50.0, "his head goes after the hero from one side to the other: %.0f" % _yaw(head, head_from))
	check(absf(_yaw(hips, hips_from)) < 25.0, "his body runs straight on: %.0f" % _yaw(hips, hips_from))
	him.flinch(Vector3.RIGHT)
	await physics_frames(20)
	check(him.position.is_equal_approx(at), "a blow moves him no step off the belt")
	check(_look().current_animation().ends_with("jog_forward"), "he runs on: %s" % _look().current_animation())
	return true


func test_nobody_walks_through_it() -> bool:
	await _meet(&"delivery_man", 119801)
	var him := _director.resident()
	var foot: Vector2 = him.layout.get_meta(Resident.FOOT_META)
	var from := him.global_position + Vector3(0.0, 0.9, foot.y * 0.5 + 0.6)
	var query := PhysicsRayQueryParameters3D.create(from, him.global_position + Vector3(foot.x * 0.45, 0.9, foot.y * 0.45), Layers.WORLD)
	check(not him.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "its corner stops a body")
	return true
