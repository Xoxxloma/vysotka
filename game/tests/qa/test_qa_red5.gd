## Acceptance, rules 10.8 as task 5 changed it (D-042, d6b9675): the zones of the
## enemies' attacks are a contour and a fill of 30 % (`telegraph/fill_alpha`), so
## the floor, the enemies and the hero show under them; the red edge of the pipe's
## jet only in the warning before the jet, during the jet only steam.
## The code (ef2f220): a zone is a Telegraph mesh, its fill and contour told apart by the
## alphas of their vertex colours.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)


## Every alpha the telegraphs under `owner` draw now.
static func alphas_of(owner: Node) -> Array[float]:
	var out: Array[float] = []
	for node in owner.find_children("*", "", true, false):
		var mark := node as Telegraph
		if mark == null or not mark.is_visible_in_tree() or mark.mesh == null:
			continue
		for surface in mark.mesh.get_surface_count():
			for colour: Color in mark.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
				out.append(colour.a)
	return out


## The zones of the enemies' attacks over their windups: the strongest fill (an
## alpha under 0.4) and the strongest contour (0.4 and over). The circle and the
## grab of the brute and the creep's lunge, the strip of its «Наскок» (task 60.9, «Громила задания
## 60.9» p. 3: a red strip; it took the place of its piston strip, gone with its piston) and the path
## of its charge (Q-18 fixed in fd9bfc4: they were drawn at 0.6 of a zone): a fill of
## 30 % and a contour over it. The timer's white front is a clock, not a signal.
func test_the_zones_of_attacks_are_a_contour_and_a_30_percent_fill() -> bool:
	# [name, role, distance, knobs, the windup's state name, the fill wanted]
	var rows: Array[Array] = [
		["the brute's circle", &"brute", 2.5, {&"brute/slam_close": 1.0}, "TELEGRAPH", 0.3],
		["the brute's grab", &"brute", 1.3, {}, "GRAB_WINDUP", 0.3],
		["the creep's lunge", &"creep", 2.0, {}, "WINDUP", 0.3],
		["the strip of the brute's «Наскок»", &"brute", 4.5, {}, "LEAP_WINDUP", 0.3],
		["the path of the brute's charge", &"brute", 10.0, {&"brute/charge_length": 14.0}, "CHARGE_WINDUP", 0.3],
	]
	for row in rows:
		var knobs: Dictionary = {
			&"brute/damage": 0.0, &"brute/piston_damage": 0.0, &"brute/charge_length": 0.0, &"brute/speed": 0.0,
			&"brute/slam_close": 0.0, &"brute/leap_damage": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"env/count_max": 0.0,
		}.merged(row[3], true)
		await start_main(5101, knobs)
		await stage()
		place_player(HERO)
		var enemy := spawn(row[1], HERO + Vector3(row[2], 0.0, 0.0), true)
		# §7 «Громила задания 60.9» p. 1 with 60.12: its circle only with the hero at its back or side (head on it
		# grabs) - the brute of the circle stands with its back to him; the others face him.
		enemy.call(&"face", Vector3.RIGHT if row[4] == "TELEGRAPH" else Vector3.LEFT)
		var wanted := int(Brute.State.get(row[4], -1)) if row[1] == &"brute" else int(Creep.State.get(row[4], -1))
		var until := clock.now + 4.0
		while clock.now < until and int(enemy.get(&"state")) != wanted:
			place_player(HERO)
			await physics_frames(1)
		check_eq(int(enemy.get(&"state")), wanted, "control: %s winds up" % row[0])
		var fill := 0.0
		var contour := 0.0
		while clock.now < until + 1.5 and int(enemy.get(&"state")) == wanted:
			for alpha in alphas_of(enemy):
				if alpha < 0.4:
					fill = maxf(fill, alpha)
				else:
					contour = maxf(contour, alpha)
			await physics_frames(1)
		check_near(fill, row[5], "§10.8 %s: its fill shows 30 %%" % row[0], 0.006)
		check(contour > fill + 0.2, "§10.8 %s: and a contour over it (%.2f against %.2f)" % [row[0], contour, fill])
		if row == rows[0]:
			check_near(Tuning.default_of(&"telegraph/fill_alpha"), 0.3, "§10.8 telegraph/fill_alpha is 0.3")
		await finish()
	return true


## The pipe's red edge on the floor shows while it hisses, not while it jets. The jet's start by the pipe's
## is_jetting() (by the hero's health before task 44, e2adc21b: the jet hurts him no more).
func test_the_pipe_s_red_edge_only_in_its_warning() -> bool:
	var target: EnvTarget = null
	for run_seed in range(3810, 3850):
		await start_main(run_seed, {&"env/count_min": 4.0, &"env/count_max": 4.0, &"player/max_hp": 100000.0, &"creep/damage": 0.0})
		await stage()
		for found in EnvTargets.targets(arena):
			if found.kind == EnvTarget.KIND_PIPE:
				target = found
				break
		if target != null:
			break
		await finish()
	check(target != null, "control: a room with a pipe")
	if target == null:
		return true
	var mark := target.get_node_or_null(^"JetMark") as Node3D
	check(mark != null, "control: the pipe has its mark on the floor (JetMark)")
	var inward := Vector3(target.inward.x, 0.0, target.inward.y).normalized()
	var at := Vector3(target.global_position.x, 0.0, target.global_position.z) + inward * 1.8
	target.set_jet_clock(0.0)
	var started := clock.now
	var first_jet := -1.0
	var shown_hissing := false
	var shown_jetting: Array[float] = []
	while clock.now - started < 3.0:
		place_player(at)
		await physics_frames(1)
		var t := clock.now - started
		var shown := mark != null and mark.is_visible_in_tree()
		if target.is_hissing() and shown:
			shown_hissing = true
		if target.is_jetting() and first_jet < 0.0:
			first_jet = t
		if first_jet >= 0.0 and t > first_jet + TICK and t < first_jet + 1.0 and shown:
			shown_jetting.append(t)
	check(first_jet > 0.0, "control: the pipe jetted (is_jetting)")
	check(shown_hissing, "§10.8 the pipe's red edge shows in its warning")
	check(shown_jetting.is_empty(), "§10.8 and not during the jet: shown at %s" % [shown_jetting])
	await finish()
	return true
