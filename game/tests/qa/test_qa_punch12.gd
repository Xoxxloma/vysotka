## Acceptance, rules 8g.15-16 (task 12, 78ea5df, 5d558c1): the hero's blows are seen.
## 15: running and punching, the legs run (a layer by bones) - the model does not
##     stand still; a flash at the point of the hit and the fist's trail on the swing,
##     turquoise; an enemy jerks back on a hit even without a push. (The hit-stops of
##     60 and 100 ms: test_qa_feel.)
## 16: the clips' speed from the attack speed («Рефлекс Палова»: the series' interval
##     / 1.2 - the clips x 1.2).
##
## The code (game-developer's piece V): HeroLook.legs() -> LegsFromRun (weight;
## _process_modification() poses the legs), HeroLook.punch_marks() -> PunchMarks
## (trail_points(), trail_nodes(), shown_flashes()), CharacterVisual.flinch_offset(),
## HeroLook.attack_speed() (game-developer's 5f131de).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const DASHLOOK := preload("res://tests/qa/test_qa_dashlook12.gd")
const HERO := Vector3(-3.0, 0.0, 2.0)
const THIGH := "mixamorig_LeftUpLeg"


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, {&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"creep/hp": 5000.0}.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(3)


func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The left thigh's turn as the legs' layer poses it now: [weight, rotation].
func _thigh(look: HeroLook) -> Array:
	var legs: Node = look.call(&"legs")
	if legs == null:
		return [0.0, Quaternion.IDENTITY]
	var skeleton := (legs as SkeletonModifier3D).get_skeleton()
	legs.call(&"_process_modification")
	var bone := skeleton.find_bone(THIGH) if skeleton != null else -1
	return [float(legs.get(&"weight")), skeleton.get_bone_pose_rotation(bone) if bone >= 0 else Quaternion.IDENTITY]


## Samples the thigh every 3 ticks for `seconds` while `punching` punches every 0.3 s
## and `move` is held: {weight (mean), swing (the widest angle between two samples, °),
## blow (a blow clip was seen playing)}.
func _sample_legs(look: HeroLook, move: StringName, punching: bool, seconds: float) -> Dictionary:
	if move != &"":
		hold(move)
	var rots: Array[Quaternion] = []
	var weights := 0.0
	var blow := false
	var next_punch := clock.now
	var until := clock.now + seconds
	while clock.now < until:
		if punching and clock.now >= next_punch:
			Input.action_press(&"punch")
			next_punch = clock.now + 0.3
		await physics_frames(1)
		Input.action_release(&"punch")
		await physics_frames(2)
		var seen := _thigh(look)
		weights += float(seen[0])
		rots.append(seen[1])
		blow = blow or bool(look.call(&"is_blow_playing"))
	if move != &"":
		release(move)
	var widest := 0.0
	for a in rots:
		for b in rots:
			widest = maxf(widest, rad_to_deg(a.angle_to(b)))
	return {"weight": weights / maxf(rots.size(), 1.0), "swing": widest, "blow": blow}


## 15: running and punching the legs run - the thigh swings as in a run, the layer on;
## standing and punching it is off and the thigh keeps still.
func test_running_and_punching_the_legs_run() -> bool:
	await _setup(12511)
	var look := _look()
	check(look != null and look.call(&"legs") != null, "control: the hero's legs' layer")
	if look == null or look.call(&"legs") == null:
		await finish()
		return true
	# Far from walls: the run along the room's middle.
	place_player(Vector3(-6.0, 0.0, 2.0))
	await physics_frames(2)
	var running := await _sample_legs(look, &"move_right", true, 1.0)
	check(bool(running["blow"]), "control: the punches played while running")
	check(float(running["weight"]) >= 0.6, "§8g.15 running and punching, the legs' run layer is on: %.2f" % running["weight"])
	check(float(running["swing"]) >= 15.0, "§8g.15 running and punching, the thigh swings as in a run: %.0f°" % running["swing"])
	place_player(HERO)
	await game_seconds(0.5)
	var standing := await _sample_legs(look, &"", true, 1.0)
	check(float(standing["weight"]) <= 0.2, "§8g.15 standing and punching, no run in the legs: %.2f" % standing["weight"])
	await finish()
	return true


## 15: the fist's trail on the swing and a flash at the hit, turquoise; the flash only
## for the hero's blows.
func test_the_fist_leaves_a_trail_and_a_hit_a_flash_turquoise() -> bool:
	await _setup(12512)
	var look := _look()
	var marks: Node = look.call(&"punch_marks") if look != null else null
	check(marks != null, "control: the punch marks")
	if marks == null:
		await finish()
		return true
	var bag := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	var from := enemy_hits.size()
	var trail := 0
	var trail_signals: Dictionary = {}
	Input.action_press(&"punch")
	for i in 20:
		await physics_frames(1)
		if i == 1:
			Input.action_release(&"punch")
		var points: Array = marks.call(&"trail_points")
		var total := 0
		for n: int in points:
			total += n
		trail = maxi(trail, total)
		for node: Node in marks.call(&"trail_nodes"):
			if (node as Node3D).is_visible_in_tree():
				trail_signals.merge(DASHLOOK._signals_of(node))
		if not hits_on(bag, from).is_empty() and (marks.call(&"shown_flashes") as Array).size() > 0:
			break
	check(not hits_on(bag, from).is_empty(), "control: the punch landed")
	check(trail >= 3, "§8g.15 the fist's trail on the swing: %d points" % trail)
	check(trail_signals.keys() == [COLORS.TEAL], "§8g.15 the trail turquoise: %s" % [trail_signals.keys()])
	var flashes: Array = marks.call(&"shown_flashes")
	check(not flashes.is_empty(), "§8g.15 a flash at the point of the hit")
	for flash: Node3D in flashes:
		check(flat_distance(flash.global_position, bag.global_position) <= 1.2, "§8g.15 the flash at the creep: %.2f m from it" % flat_distance(flash.global_position, bag.global_position))
		check(DASHLOOK._signals_of(flash).keys() == [COLORS.TEAL], "§8g.15 the flash turquoise: %s" % [DASHLOOK._signals_of(flash).keys()])
	# Not the hero's blow (an area's): no flash.
	await game_seconds(0.4)
	var before := (marks.call(&"shown_flashes") as Array).size()
	bag.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check_eq((marks.call(&"shown_flashes") as Array).size(), before, "§8g.15 a blow not of the hero's fists flashes nothing")
	await finish()
	return true


## 15: an enemy jerks back from the hero on a hit even without a push (`fists/knockback`
## 0): its model, not its body; and comes back.
func test_an_enemy_jerks_back_on_a_hit_without_a_push() -> bool:
	await _setup(12513, {&"fists/knockback": 0.0})
	var bag := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	var visual: Node = null
	for node in bag.find_children("*", "", true, false):
		if node is CharacterVisual:
			visual = node
			break
	check(visual != null, "control: the creep's look")
	if visual == null:
		await finish()
		return true
	var body_at := bag.global_position
	var from := enemy_hits.size()
	await tap(&"punch")
	var widest := Vector3.ZERO
	for i in 12:
		if not hits_on(bag, from).is_empty():
			var offset: Vector3 = visual.call(&"flinch_offset")
			if flat(offset).length() > flat(widest).length():
				widest = offset
		await physics_frames(1)
	check(not hits_on(bag, from).is_empty(), "control: the punch landed")
	check(flat_distance(bag.global_position, body_at) < 0.03, "control: no push - the body stays (%.3f m)" % flat_distance(bag.global_position, body_at))
	check(flat(widest).length() >= 0.05, "§8g.15 the model jerks on the hit: %.3f m" % flat(widest).length())
	check(flat(widest).normalized().dot(Vector3.RIGHT) > 0.7, "§8g.15 back, away from the hero: %s" % widest)
	await game_seconds(0.4)
	check(flat(visual.call(&"flinch_offset") as Vector3).length() < 0.01, "§8g.15 and comes back")
	await finish()
	return true


## 15 (5d558c1): the filled fan of a swing's arc goes; a thin rim at the reach stays
## and goes out with the swing. The arc's mesh: every point of it near the reach,
## none near the hero (a fan has its point there), the band thin.
func test_the_swing_shows_a_thin_rim_not_a_filled_fan() -> bool:
	await _setup(12515)
	var found := player.find_children("ArcFlash", "MeshInstance3D", true, false)
	check(not found.is_empty(), "control: the fists' arc")
	if found.is_empty():
		await finish()
		return true
	var arc := found[0] as MeshInstance3D
	var at := player.global_position
	var distances: Array[float] = []
	Input.action_press(&"punch")
	for i in 8:
		await physics_frames(1)
		if i == 1:
			Input.action_release(&"punch")
		if arc.visible and distances.is_empty() and arc.mesh != null and arc.mesh.get_surface_count() > 0:
			var arrays := arc.mesh.surface_get_arrays(0)
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				distances.append(flat_distance(arc.global_transform * v, at))
	check(not distances.is_empty(), "§8g.15 the swing shows its arc")
	if not distances.is_empty():
		var nearest: float = distances.min()
		var farthest: float = distances.max()
		check(nearest >= 1.5, "§8g.15 no filled fan: the arc's nearest point %.2f m from the hero" % nearest)
		check(farthest - nearest <= 0.2, "§8g.15 a thin rim at the reach: %.2f - %.2f m" % [nearest, farthest])
	await game_seconds(0.3)
	check(not arc.visible, "§8g.15 the rim goes out with the swing")
	await finish()
	return true


## 16: «Рефлекс Палова» (the series' interval / 1.2) plays the blows' clips 1.2 times
## faster.
func test_the_clips_speed_follows_the_attack_speed() -> bool:
	await _setup(12514)
	var look := _look()
	var base := float(look.call(&"attack_speed")) if look != null else 0.0
	knob(&"fists/interval", RULES[&"fists/interval"] / 1.2)
	await physics_frames(1)
	var faster := float(look.call(&"attack_speed")) if look != null else 0.0
	check(base > 0.0, "control: an attack speed")
	check_near(faster / maxf(base, 0.001), 1.2, "§8g.16 the interval / 1.2 - the clips 1.2 times faster", 0.01)
	await finish()
	return true
