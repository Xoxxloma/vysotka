## Acceptance, task 47 (the lead on the author's fight: 39 % of her damage the keys' way back,
## unseen; the author: «по ключам тоже ок»; docs/tasks/47_playtest_task47.md; rules §7а.2 - what
## is about to strike is red; game-developer's 87c63ffa): the concierge's keys in flight.
## - From the flight's first frame a live thin red line from the keys to where they go: out -
##   to the turn (where they go no farther); back - to her, where she stands now, though she
##   moved; gone with the keys. Thinner and paler than her windup's strip (a line, not a zone).
## - The keys in flight bigger than in her hand (x1.8), a short red trail behind them, no shadow.
## Their damage, speed and way are her fight's as before (test_qa_boss_concierge, test_boss).
## Read by game-developer's names: BossKeysThrow (group boss_keys_thrown) line() - a Telegraph
## «FlightLine» - and line_end (flat, INF before the first step), LINE_WIDTH, LINE_ALPHA,
## FLIGHT_SIZE; its CPUParticles3D «Trail»; Telegraph.LINE_MAX_WIDTH, ALPHA_ZONE; the Boss's
## become(), perform(KEYS) and her Tool_Keys.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
	&"boss/concierge/speed": 0.0,
}


func _boss(run_seed: int, ahead: float) -> Enemy:
	await start_main(run_seed, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(ahead, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss


## The world scale of the keys' model under `root` (its first visible mesh, not the flight's
## line - a Telegraph, a mesh too): the same model in her hand and in flight, its spin aside.
static func _size(root: Node) -> float:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.is_visible_in_tree() and not (mesh is Telegraph) and mesh.mesh != null:
			return mesh.global_basis.get_scale().length() / sqrt(3.0)
	return 0.0


func _thrown() -> Array[Node]:
	return tree.get_nodes_in_group(BossKeysThrow.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


## The keys thrown: their line from the first frame, out to the turn, back to her where she
## stands now (she moved), gone with them; thin and pale; the keys x1.8, a red trail, no shadow.
func test_the_keys_flight_drawn_to_where_they_go() -> bool:
	var boss := await _boss(47801, 5.0)
	boss.call(&"become", Boss.CONCIERGE)
	await physics_frames(3)
	var tool := boss.find_child("Tool_Keys", true, false) as Node3D
	var in_hand := _size(tool) if tool != null else 0.0
	check(in_hand > 0.0, "control: her keys in her hand: scale %.2f" % in_hand)
	# Thin and pale: a line, not a zone.
	check(BossKeysThrow.LINE_WIDTH <= Telegraph.LINE_MAX_WIDTH and BossKeysThrow.LINE_WIDTH < 0.9, "47 the flight's line thin: %.2f m (her windup's strip 0.9, a line at most %.2f)" % [BossKeysThrow.LINE_WIDTH, Telegraph.LINE_MAX_WIDTH])
	check(BossKeysThrow.LINE_ALPHA < Telegraph.ALPHA_ZONE, "47 the flight's line paler than a zone: %.2f under %.2f" % [BossKeysThrow.LINE_ALPHA, Telegraph.ALPHA_ZONE])
	boss.call(&"perform", Boss.KEYS)
	var keys: Node3D = null
	var until := clock.now + 3.0
	while clock.now < until and keys == null:
		await physics_frames(1)
		var thrown := _thrown()
		keys = thrown[0] as Node3D if not thrown.is_empty() else null
	check(keys != null, "control: her keys thrown")
	if keys == null:
		await finish()
		return true
	var line: Telegraph = keys.call(&"line")
	check(line != null and line.is_visible_in_tree(), "47 the flight's line from its first frame")
	if line != null:
		check(line.mesh != null and line.mesh.get_surface_count() > 0, "47 the line drawn from its first frame")
	# The flight: the line's end held at the turn out, at her back; the farthest the keys went.
	var start := flat(keys.global_position)
	var farthest := 0.0
	var turn_end := Vector3.INF
	var out_ends: Array[Vector3] = []
	var back_off: Array[float] = []
	var moved := false
	var trail_ok := false
	var biggest := 0.0
	var line_seen := line
	var out := true
	while is_instance_valid(keys) and keys.is_inside_tree() and not keys.is_queued_for_deletion() and clock.now < until + 6.0:
		var at := flat(keys.global_position)
		var gone := at.distance_to(start)
		var end: Vector3 = keys.get(&"line_end")
		# Their way: out or back (BossKeysThrow's own; by the distance if it is not there).
		var leg: Variant = keys.get(&"_out")
		var now_out: bool = bool(leg) if leg != null else not (gone + 0.05 < farthest)
		if out and not now_out:
			out = false
			turn_end = end
		farthest = maxf(farthest, gone)
		if out and end.is_finite():
			out_ends.append(end)
		elif not out:
			if not moved:
				# She steps 1.5 m aside as they come back: the line goes to where she stands now.
				boss.global_position += Vector3(0.0, 0.0, 1.5)
				moved = true
			elif end.is_finite():
				back_off.append(flat(end).distance_to(flat(boss.global_position)))
		biggest = maxf(biggest, _size(keys))
		var trail := keys.get_node_or_null(^"Trail") as CPUParticles3D
		if trail != null and trail.emitting and trail.color_ramp != null:
			trail_ok = COLORS.signal_of(trail.color_ramp.get_color(0)) == COLORS.RED and trail.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await physics_frames(1)
	check(not out, "control: the keys turned back")
	if not out_ends.is_empty():
		var spread := 0.0
		for end in out_ends:
			spread = maxf(spread, end.distance_to(out_ends[0]))
		check(spread < 0.05, "47 out, the line's end stands at the turn: it moves %.2f m" % spread)
		check_near(flat(out_ends[0]).distance_to(start), farthest, "47 out, the line ends where the keys turn (%.1f m out)" % farthest, 0.4)
	check(not back_off.is_empty(), "control: the line's end read on the way back")
	if not back_off.is_empty():
		check(back_off.max() < 0.8, "47 back, the line's end at her where she stands now (she moved 1.5 m): %.2f m off at most" % back_off.max())
	check(not is_instance_valid(line_seen) or not line_seen.is_inside_tree(), "47 the keys gone, the line gone with them")
	check(trail_ok, "47 the keys' trail red, no shadow")
	if in_hand > 0.0:
		check_near(biggest / in_hand, BossKeysThrow.FLIGHT_SIZE, "47 the keys in flight x1.8 their size in her hand (scale %.3f / %.3f)" % [biggest, in_hand], 0.1)
	await finish()
	return true
