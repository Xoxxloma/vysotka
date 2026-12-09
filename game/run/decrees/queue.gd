## Rules §8ям.8 (task 31.13, the author's tasks/31_roomds.md §3): «Очередь» -
## hold the place in the queue. A circle on the open floor (`decree/queue_radius`
## 1.5 m, a pale office line and a sign on a stand), no nearer than
## `decree/queue_from_entry` to the hero's way in. Its progress
## (`decree/queue_sec` 30 s in all) runs while the hero stands in it and no
## enemy does; out of it, it melts `decree/queue_decay` a second, never below 0.
##
## The enemies go for the circle: `decree/queue_takers` 2 of them at most (the
## melee nearest to it, 31.13c, 6b9dc46) walk into it and stand there; one gone
## (dead, on the hero now) - its place to the nearest. The rest are on the hero
## as always, the shooters, welders, inspectors, jumpers and fixers too; within
## `decree/queue_near` of the hero, or with him in the circle, every one is on
## him. The healers and the fused go on as they were.
##
## The room's table of waves, every wave after the first only with the circle
## clear (31.13b, 35cd32a: tier/wave_next_share brings none while it is held).
## No wave comes round (31.13d on tier 2, 0cb86d2; 31.13e on tier 1 too,
## 4370a45): the table's waves down, the rest of the progress runs
## `decree/queue_finish_rate` 3 times as fast. With `decree/queue_loop` N >= 1
## (the author's text, question 47) the room's last N waves come round again
## instead, each only with the circle clear and no more alive than its biggest
## wave (093642f). Its waves `decree/queue_density` 1.5 times as large as the
## same room's without it (31.13g, the author on the report: «в очереди
## спавнить врагов надо сильнее, кажется»; the room's mix of roles). At 100 %:
## the boards say «СЛЕДУЮЩИЙ», the enemies left run for the doors and are gone
## (no kill, no scrap), the room clears as always.
##
## Over the circle its progress (the Housekeeper's amber); on the boards
## QUEUE_WAIT_1 by default, QUEUE_WAIT_2 with the hero out and the progress
## melting, QUEUE_WAIT_3 with an enemy in it, QUEUE_NEXT_1/2 when it came. The
## record: `next_sec` (to «следующий»), `held_sec` (the enemies held the circle),
## `progress_max` (its most), `in_circle_share` (the hero's time in it, 31.13b).
extends Decree

const KNOBS := {
	&"decree/queue_radius": 1.5,
	&"decree/queue_sec": 30.0,
	&"decree/queue_decay": 0.5,
	## [РЕШЕНИЕ] (31.13): nearer than this to the hero an enemy is on him, not the circle.
	&"decree/queue_near": 4.0,
	## [РЕШЕНИЕ] (31.13c, 6b9dc46; dev3's measure: on tier 2 two to five
	## shock-workers and loaders stood in the circle 84 % of the time): at most
	## this many go for the circle at once.
	&"decree/queue_takers": 2.0,
	&"decree/queue_from_entry": 5.0,
	## [РЕШЕНИЕ] (31.13e, 4370a45; the critic on 39da06b: tier 1's Queue 110 s, x6
	## an ordinary room, 12 waves, 10.6 fled): 0 - no wave comes round on any
	## tier; N >= 1 - the room's last N waves come round (the author's text,
	## question 47; 2 was the default before).
	&"decree/queue_loop": 0.0,
	## [РЕШЕНИЕ] (31.13d, 0cb86d2): the table's waves all down (no wave to come
	## round: decree/queue_loop 0), the rest of the progress runs this many times as fast.
	&"decree/queue_finish_rate": 3.0,
	## [АВТОР] (31.13g, after the report): each wave of the room this many times
	## as large (wave_density; the room's mix of roles).
	&"decree/queue_density": 1.5,
}
const WAIT_KEY := "QUEUE_WAIT_%d"
const NEXT_KEY := "QUEUE_NEXT_%d"
## The board states (QUEUE_WAIT_<N> by lead's letter of 31.13).
const SAY_WAIT := 1
const SAY_OUT := 2
const SAY_HELD := 3
const SAY_NEXT := 4
## A state lasts this long before the boards say it.
const SAY_AFTER := 0.8
## The institution's pale floor line - no signal colour.
const LINE_COLOR := Color(0.97, 0.93, 0.78)
const LINE_WIDTH := 0.14
const LINE_LIFT := 0.025
## Its dark edge each side; the progress ring inside it (its track dark).
const EDGE_COLOR := Color(0.05, 0.05, 0.055)
const EDGE_WIDTH := 0.035
const PROGRESS_IN := 0.24
const PROGRESS_WIDTH := 0.13
## The stencil inside the circle (QUEUE_FLOOR, «МЕСТО В ОЧЕРЕДИ»): its letters'
## height, their step along the arc, the arc's radius in from the line.
const STENCIL_KEY := &"QUEUE_FLOOR"
const STENCIL_HEIGHT := 0.2
const STENCIL_STEP := 0.17
const STENCIL_IN := 0.52
const BAR_SIZE := Vector2(1.6, 0.16)
const BAR_HEIGHT := 2.6
const BAR_BACK := Color(0.05, 0.05, 0.06, 0.85)
## The stand of the sign: its post, its plate, the queue's sign on it.
const POST_HEIGHT := 1.25
const PLATE_SIZE := Vector2(0.56, 0.56)
## The enemies left at 100 %: run for the doors this fast, gone by then.
const FLEE_SPEED := 6.0
const FLEE_SEC := 3.0
const FLEE_REACH := 1.2
## The ranged (never takers, 31.13c: on the hero); those left alone.
const RANGED: Array[StringName] = [&"shooter", &"welder", &"inspector", &"jumper", &"fixer"]
const LEFT_ALONE: Array[StringName] = [&"support", &"fused"]

## The circle's centre (the floor), its radius.
var centre := Vector3.INF
var radius: float = 1.5
## Seconds stood in it (the progress) and the share of queue_sec.
var progress: float = 0.0
var done: bool = false

var _clock: float = 0.0
## Seconds the hero stood in the circle (31.13b's in_circle_share).
var _in_time: float = 0.0
var _table: int = 0
## 31.13e: the room's last waves come round (decree/queue_loop >= 1).
var _loops: bool = false
var _looped: int = 0
var _biggest: int = 0
var _say: int = SAY_WAIT
var _said: int = SAY_WAIT
var _say_for: float = 0.0
var _bar_fill: MeshInstance3D
var _bar_mesh: QuadMesh
var _progress_ring: MeshInstance3D
var _ring_share: float = -1.0
var _fleeing: Array[Node3D] = []
## 31.13c: the ones going for the circle now (at most decree/queue_takers).
## Untyped: one killed is freed, and a typed slot would not take it.
var _takers: Array = []
var _flee_left: float = 0.0
## The boards' line to say and the boards not told yet (the decree's own
## announcement first: a board with it still waiting is told later).
var _line: String = ""
var _line_to: Array[LedBoard] = []


## 31.13g: the room's waves `decree/queue_density` times as large.
func wave_density() -> float:
	return maxf(knob(&"decree/queue_density"), 0.0)


func begin() -> void:
	radius = knob(&"decree/queue_radius")
	centre = spot()
	counters["next_sec"] = 0.0
	counters["held_sec"] = 0.0
	counters["progress_max"] = 0.0
	counters["in_circle_share"] = 0.0
	if not centre.is_finite():
		# No floor for it: the room as an ordinary fight.
		counters["no_place"] = 1.0
		done = true
		return
	_draw()
	_loops = roundi(knob(&"decree/queue_loop")) >= 1
	if is_instance_valid(waves):
		_table = waves.wave_count
		for index in _table:
			var wave := waves.wave_def(index)
			if wave != null:
				_biggest = maxi(_biggest, wave.enemy_count())
		waves.next_gate = _gate


func tick(delta: float) -> void:
	_clock += delta
	if not centre.is_finite():
		return
	if done:
		return
	_loop_waves()
	var hero_in := in_circle(player)
	var held := enemy_in_circle()
	if held:
		count("held_sec", delta)
	# 31.13b: the critic's measure - the hero's share of time in the circle.
	if hero_in:
		_in_time += delta
	counters["in_circle_share"] = _in_time / maxf(_clock, 0.001)
	if hero_in and not held:
		var rate := knob(&"decree/queue_finish_rate") if all_down() else 1.0
		progress = minf(progress + delta * rate, knob(&"decree/queue_sec"))
	elif not hero_in:
		progress = maxf(progress - knob(&"decree/queue_decay") * delta, 0.0)
	counters["progress_max"] = maxf(float(counters.get("progress_max", 0.0)), progress)
	_steer(hero_in, delta)
	_bar()
	if progress >= knob(&"decree/queue_sec") - 0.0001:
		_next()
		return
	_board(SAY_HELD if held else (SAY_OUT if not hero_in and progress > 0.0 else SAY_WAIT), delta)


func holds_clear() -> bool:
	return not done


## The run after the queue came (the room cleared, the director's tick over):
## the enemies leaving, the boards' last line.
func _physics_process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the leaving ones' time at the world's pace
	if not is_begun():
		return
	if done:
		_flee(delta)
	_push_line()


func end() -> void:
	if is_instance_valid(waves) and waves.next_gate.is_valid():
		waves.next_gate = Callable()
	# The enemies back on the hero (a decree ended mid-fight: F1).
	if is_instance_valid(waves) and is_instance_valid(player):
		for enemy in waves.get_enemies():
			if enemy is Enemy and not (enemy as Enemy).has_live_target():
				(enemy as Enemy).target = player
	for enemy in _fleeing:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_fleeing.clear()
	super()


## The share of the queue stood, 0..1.
func share() -> float:
	return clampf(progress / maxf(knob(&"decree/queue_sec"), 0.001), 0.0, 1.0)


func in_circle(body: Node3D) -> bool:
	if not is_instance_valid(body) or not centre.is_finite():
		return false
	return Vector2(body.global_position.x - centre.x, body.global_position.z - centre.z).length() <= radius


## 31.13e: true when the room's last waves come round (decree/queue_loop >= 1).
func loops() -> bool:
	return _loops


## 31.13d/e: no wave comes round and the table's are all down - none alive,
## none on the way in.
func all_down() -> bool:
	return not _loops and is_instance_valid(waves) and waves.wave_index >= waves.wave_count - 1 and waves.alive_count() == 0 and waves.pending_count() == 0


## True with an enemy of the room's fight (not leaving) standing in the circle.
func enemy_in_circle() -> bool:
	if not is_instance_valid(waves):
		return false
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and not _fleeing.has(enemy) and in_circle(enemy):
			return true
	return false


## The circle's centre on the room's open floor: its whole round clear of every
## obstacle, pit and hatch, inside the room, `decree/queue_from_entry` from the
## hero's way in, reachable from it; the nearest to the room's middle of those,
## a little by the room's draw. INF with none.
func spot() -> Vector3:
	if not is_instance_valid(arena) or arena.layout == null:
		return Vector3.INF
	var room := arena.layout
	var bounds := room.bounds().grow(-(radius + 0.8))
	var entry := arena.get_player_spawn()
	var middle := bounds.get_center()
	var best := Vector3.INF
	var best_score := INF
	var step := 0.5
	var y := bounds.position.y
	while y <= bounds.end.y:
		var x := bounds.position.x
		while x <= bounds.end.x:
			var at := Vector3(x, 0.0, y)
			if _free_round(at, room) and Vector2(at.x - entry.x, at.z - entry.z).length() >= knob(&"decree/queue_from_entry"):
				var score := Vector2(x, y).distance_to(middle) + rng.randf() * 1.5
				if score < best_score and _reachable(entry, at):
					best = at
					best_score = score
			x += step
		y += step
	return best


func _free_round(at: Vector3, room: RoomLayout) -> bool:
	var point := Vector2(at.x, at.z)
	for rect in room.obstacles:
		if rect.grow(radius + 0.35).has_point(point):
			return false
	for list: Array in [room.belts, room.presses]:
		for item: Variant in list:
			var rect: Rect2 = (item as Dictionary)["rect"] if item is Dictionary else item
			if rect.grow(radius + 0.5).has_point(point):
				return false
	return not arena.over_pit(at, radius + 0.4)


func _reachable(from: Vector3, to: Vector3) -> bool:
	if arena.nav == null:
		return true
	return not arena.nav.find_path(Vector3(from.x, 0.0, from.z), to).is_empty()


# --- the enemies ----------------------------------------------------------------

## The circle (§8ям.8, 31.13c): the takers (_pick_takers) into it and standing
## there; every other one on the hero as always, every one with him near or in it.
func _steer(hero_in: bool, delta: float) -> void:
	if not is_instance_valid(waves) or not is_instance_valid(player):
		return
	_pick_takers(hero_in)
	for node in waves.get_enemies():
		var enemy := node as Enemy
		if enemy == null or not is_instance_valid(enemy) or _fleeing.has(enemy) or LEFT_ALONE.has(enemy.role):
			continue
		if not _takers.has(enemy):
			if enemy.target != player:
				enemy.target = player
			continue
		if enemy.target != null:
			enemy.target = null
		if not _steerable(enemy):
			continue
		if in_circle(enemy) and Vector2(enemy.global_position.x - centre.x, enemy.global_position.z - centre.z).length() <= radius * 0.7:
			enemy.stop()
			enemy.face(player.global_position - enemy.global_position)
		else:
			enemy.walk_to(centre, _speed(enemy), delta * WorldTime.of(enemy))  # §8яо.2: its step, not the hero's
			if enemy.move_velocity.length_squared() > 0.0001:
				enemy.face(enemy.move_velocity)


## 31.13c (6b9dc46): the ones going for the circle - `decree/queue_takers` at
## most, the melee only. One gone (dead, left the room's fight, on the hero now:
## near him, him in the circle or held) - its place to the nearest to the circle
## of those the decree may walk. A stunned one keeps its place.
func _pick_takers(hero_in: bool) -> void:
	var near := knob(&"decree/queue_near")
	# Held (a brute's grab, a loader's lift), he keeps every one on him: the lift
	# runs on its target, and taken off a far loader with him thrown over it, it
	# went idle with him in its hands - up in the air for good (the soak, tier 2).
	var held: bool = player.has_method(&"is_seized") and bool(player.call(&"is_seized"))
	var enemies := waves.get_enemies()
	var keep: Array = []
	for item: Variant in _takers:
		if is_instance_valid(item) and _may_take(item as Enemy, enemies, hero_in, held, near):
			keep.append(item)
	var room := maxi(int(knob(&"decree/queue_takers")), 0)
	while keep.size() < room:
		var best: Enemy = null
		var best_d := INF
		for node in enemies:
			var enemy := node as Enemy
			if enemy == null or keep.has(enemy) or not _may_take(enemy, enemies, hero_in, held, near) or not _steerable(enemy):
				continue
			var d := Vector2(enemy.global_position.x - centre.x, enemy.global_position.z - centre.z).length()
			if d < best_d:
				best = enemy
				best_d = d
		if best == null:
			break
		keep.append(best)
	_takers = keep


## True when `enemy` may go for the circle now: alive in the room's fight, not
## leaving, melee, neither a healer nor fused, not on the hero.
func _may_take(enemy: Enemy, enemies: Array, hero_in: bool, held: bool, near: float) -> bool:
	if enemy == null or not is_instance_valid(enemy) or not enemies.has(enemy) or _fleeing.has(enemy):
		return false
	if LEFT_ALONE.has(enemy.role) or RANGED.has(enemy.role):
		return false
	if enemy.health == null or enemy.health.is_dead():
		return false
	return not (hero_in or held or Enemy.flat_distance(enemy.global_position, player.global_position) <= near)


## 31.13c: the ones going for the circle now (tests, the soak's watch).
func takers() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for item: Variant in _takers:
		if is_instance_valid(item) and item is Enemy:
			out.append(item as Enemy)
	return out


## True when the decree may walk `enemy` (alive, in the room, not stunned, held,
## knocked about or still coming in).
static func _steerable(enemy: Enemy) -> bool:
	return enemy.is_inside_tree() and enemy.health != null and not enemy.health.is_dead() \
		and not enemy.is_stunned() and not enemy.is_held() and not enemy.is_knocked() and not enemy.is_entering()


## Its walk's speed: its role's `<role>/speed` knob (5 m/s with none), its pace.
static func _speed(enemy: Enemy) -> float:
	var key := StringName(String(enemy.role) + "/speed")
	return (Tuning.f(key, 5.0) if Tuning.has_key(key) else 5.0) * enemy.pace()


# --- the waves -----------------------------------------------------------------

## The room on its last wave: one more of its last ones, round again.
func _loop_waves() -> void:
	if not _loops or not is_instance_valid(waves) or _table <= 0 or waves.wave_index < waves.wave_count - 1:
		return
	var loop := clampi(roundi(knob(&"decree/queue_loop")), 1, _table)
	var source := waves.wave_def(_table - loop + _looped % loop)
	if source == null:
		return
	waves.add_wave(source.duplicate(true) as WaveDef)
	_looped += 1


## WaveDirector.next_gate (31.13b, rules 35cd32a - the critic on 618d337: at the
## author's waves overlapping 0.6 the enemies held the circle 90 % of the time,
## «СЛЕДУЮЩИЙ» never came): every wave after the first, the table's too, only
## with the circle clear of enemies (its share, its timeout or the wave before
## dead as always besides); a looped one also no more alive than the room's
## biggest wave.
func _gate(index: int) -> bool:
	if index <= 0 or done:
		return true
	if enemy_in_circle():
		return false
	return index < _table or waves.alive_count() <= _biggest


# --- the end of the queue --------------------------------------------------------

## 100 %: «СЛЕДУЮЩИЙ»; the enemies left run for the doors and are gone, out of
## the room's count at once (no kill, no scrap); the room clears as always.
func _next() -> void:
	done = true
	count("next_sec", _clock)
	_bar()
	_board(SAY_NEXT, SAY_AFTER)
	if not is_instance_valid(waves):
		release()
		return
	waves.next_gate = Callable()
	# No looped wave waits any more: the one under way is the room's last.
	waves.finish_now()
	for node in waves.get_enemies():
		var enemy := node as Enemy
		waves.release(node)
		if enemy == null:
			node.queue_free()
			continue
		enemy.target = null
		enemy.collision_layer = 0
		if enemy.hurtbox != null:
			enemy.hurtbox.set_deferred(&"monitorable", false)
			enemy.hurtbox.set_deferred(&"monitoring", false)
		_fleeing.append(enemy)
	_flee_left = FLEE_SEC
	count("fled", _fleeing.size())
	release()


func _flee(delta: float) -> void:
	if _fleeing.is_empty():
		return
	_flee_left -= delta
	var doors: Array[Vector3] = []
	for door in arena.get_doors():
		doors.append(door.get_entry_point())
	for node: Node3D in _fleeing.duplicate():
		if not is_instance_valid(node):
			_fleeing.erase(node)
			continue
		var enemy: Node3D = node
		var at: Vector3 = enemy.global_position
		var goal := at
		for point in doors:
			if goal == at or Vector2(point.x - at.x, point.z - at.z).length() < Vector2(goal.x - at.x, goal.z - at.z).length():
				goal = point
		var e := enemy as Enemy
		if _flee_left <= 0.0 or Vector2(goal.x - at.x, goal.z - at.z).length() <= FLEE_REACH:
			_fleeing.erase(enemy)
			enemy.queue_free()
			continue
		if e != null:
			e.walk_to(goal, FLEE_SPEED, delta)
			if e.move_velocity.length_squared() > 0.0001:
				e.face(e.move_velocity)


# --- what it shows -------------------------------------------------------------

## The boards say `say` once it has lasted SAY_AFTER (not the same twice).
func _board(say: int, delta: float) -> void:
	if say != _say:
		_say = say
		_say_for = 0.0
	_say_for += delta
	if _say == _said or _say_for < SAY_AFTER:
		return
	_said = _say
	var key := &""
	if _say == SAY_NEXT:
		var keys := numbered_keys(StringName(NEXT_KEY))
		key = keys[rng.randi_range(0, keys.size() - 1)] if not keys.is_empty() else &""
	else:
		key = StringName(WAIT_KEY % _say)
	var line := Strings.of(key) if key != &"" else ""
	if line.is_empty() or line == String(key):
		return
	_line = line
	_line_to.clear()
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and is_instance_valid(arena) and arena.is_ancestor_of(board):
			_line_to.append(board)
	_push_line()


## The line to the boards not told yet - each once the decree's announcement
## (its DECREE_QUEUE_BOARD_<N>) is not waiting on it any more.
func _push_line() -> void:
	if _line_to.is_empty():
		return
	var announced: Array[String] = []
	for board_key in board_keys(id):
		announced.append(Strings.of(board_key))
	for board in _line_to.duplicate():
		if not is_instance_valid(board):
			_line_to.erase(board)
		elif not announced.has(board.reaction_waiting()):
			board.react(_line)
			_line_to.erase(board)


func _draw() -> void:
	var root := Node3D.new()
	root.name = "QueuePlace"
	root.position = Vector3(centre.x, 0.0, centre.z)
	own(root)
	# The line on the floor (the lead after the frames: an office's floor paint,
	# warm white on a dark edge - read on the pale tiles and the dark concrete).
	var edge := _floor_ring("Edge", radius, LINE_WIDTH + 2.0 * EDGE_WIDTH, EDGE_COLOR, LINE_LIFT)
	root.add_child(edge)
	var ring := _floor_ring("Line", radius, LINE_WIDTH, LINE_COLOR, LINE_LIFT + 0.002)
	root.add_child(ring)
	# The progress along the circle, clockwise from the north (amber); its track dark.
	root.add_child(_floor_ring("Track", radius - PROGRESS_IN, PROGRESS_WIDTH, EDGE_COLOR, LINE_LIFT))
	_progress_ring = MeshInstance3D.new()
	_progress_ring.name = "ProgressRing"
	_progress_ring.position.y = LINE_LIFT + 0.004
	_progress_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Decree.AMBER
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.cull_mode = BaseMaterial3D.CULL_DISABLED
	_progress_ring.material_override = amber
	root.add_child(_progress_ring)
	# The stencil inside it, along its southern arc (upright for the camera).
	_stencil(root)
	# The sign on its stand at the circle's edge, towards the room's middle.
	var middle := arena.layout.bounds().get_center()
	var toward := Vector2(middle.x - centre.x, middle.y - centre.z)
	var side := toward.normalized() if toward.length() > 0.1 else Vector2(0.0, 1.0)
	var stand := Node3D.new()
	stand.name = "Stand"
	stand.position = Vector3(side.x, 0.0, side.y) * (radius + 0.35)
	root.add_child(stand)
	var post := MeshInstance3D.new()
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.035
	post_mesh.bottom_radius = 0.035
	post_mesh.height = POST_HEIGHT
	post.mesh = post_mesh
	post.position.y = POST_HEIGHT * 0.5
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.32, 0.33, 0.36)
	metal.metallic = 0.6
	metal.roughness = 0.45
	post.material_override = metal
	stand.add_child(post)
	var foot := MeshInstance3D.new()
	var foot_mesh := CylinderMesh.new()
	foot_mesh.top_radius = 0.18
	foot_mesh.bottom_radius = 0.2
	foot_mesh.height = 0.04
	foot.mesh = foot_mesh
	foot.position.y = 0.02
	foot.material_override = metal
	stand.add_child(foot)
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(PLATE_SIZE.x, PLATE_SIZE.y, 0.03)
	plate.mesh = plate_mesh
	plate.position.y = POST_HEIGHT + PLATE_SIZE.y * 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.06, 0.07)
	plate.material_override = dark
	stand.add_child(plate)
	var mark := Sprite3D.new()
	mark.name = "Sign"
	mark.texture = Decree.icon(Decree.QUEUE)
	if mark.texture != null:
		mark.pixel_size = (PLATE_SIZE.x * 0.8) / float(mark.texture.get_width())
	mark.modulate = Decree.AMBER
	mark.shaded = false
	mark.position = Vector3(0.0, POST_HEIGHT + PLATE_SIZE.y * 0.5, 0.02)
	stand.add_child(mark)
	# The progress over the circle.
	var bar := Node3D.new()
	bar.name = "Progress"
	bar.position.y = BAR_HEIGHT
	root.add_child(bar)
	var back := MeshInstance3D.new()
	var back_mesh := QuadMesh.new()
	back_mesh.size = BAR_SIZE + Vector2(0.06, 0.06)
	back.mesh = back_mesh
	back.material_override = _bar_material(BAR_BACK, 0)
	bar.add_child(back)
	_bar_fill = MeshInstance3D.new()
	_bar_mesh = QuadMesh.new()
	_bar_fill.mesh = _bar_mesh
	_bar_fill.material_override = _bar_material(Decree.AMBER, 1)
	bar.add_child(_bar_fill)
	_bar()


func _bar() -> void:
	if _progress_ring != null and absf(share() - _ring_share) > 0.002:
		_ring_share = share()
		_progress_ring.mesh = _arc_mesh(radius - PROGRESS_IN, PROGRESS_WIDTH, _ring_share) if _ring_share > 0.002 else null
	if _bar_fill == null:
		return
	var width := BAR_SIZE.x * share()
	_bar_fill.visible = width > 0.005
	_bar_mesh.size = Vector2(maxf(width, 0.005), BAR_SIZE.y)
	_bar_mesh.center_offset = Vector3(-BAR_SIZE.x * 0.5 + width * 0.5, 0.0, 0.0)


static func _bar_material(color: Color, priority: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = priority
	return material


## A painted ring on the floor: `width` round `r`, `color`, `lift` over the floor.
static func _floor_ring(ring_name: String, r: float, width: float, color: Color, lift: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = ring_name
	ring.mesh = _ring_mesh(r, width)
	ring.position.y = lift
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = paint
	return ring


## `share` of a flat ring round `r`, clockwise on the screen from its north
## (the camera looks north: -Z up the screen, +X right).
static func _arc_mesh(r: float, width: float, share_of: float) -> ArrayMesh:
	var segments := maxi(ceili(64.0 * share_of), 1)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in segments + 1:
		var angle := TAU * share_of * float(i) / float(segments)
		var way := Vector3(sin(angle), 0.0, -cos(angle))
		vertices.append(way * (r - width * 0.5))
		vertices.append(way * (r + width * 0.5))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in segments:
		var a := i * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The stencil (QUEUE_FLOOR) letter by letter along the circle's southern arc,
## inside its line, each upright for the camera (its top to the middle); none
## while the strings table has no such line.
func _stencil(root: Node3D) -> void:
	var text := Strings.of(STENCIL_KEY)
	if text.is_empty() or text == String(STENCIL_KEY):
		return
	var r := radius - STENCIL_IN
	var count := text.length()
	var step := STENCIL_STEP / maxf(r, 0.1)
	var holder := Node3D.new()
	holder.name = "Stencil"
	holder.position.y = LINE_LIFT + 0.003
	root.add_child(holder)
	for i in count:
		var letter := text.substr(i, 1)
		if letter == " ":
			continue
		var angle := (float(i) - float(count - 1) * 0.5) * step
		var label := Label3D.new()
		label.text = letter
		label.font_size = 64
		label.pixel_size = STENCIL_HEIGHT / 64.0
		label.modulate = LINE_COLOR
		label.outline_size = 10
		label.outline_modulate = EDGE_COLOR
		label.shaded = false
		label.double_sided = false
		var right := Vector3(cos(angle), 0.0, -sin(angle))
		var up := Vector3(-sin(angle), 0.0, -cos(angle))
		label.basis = Basis(right, up, right.cross(up))
		label.position = Vector3(sin(angle), 0.0, cos(angle)) * r
		holder.add_child(label)


## A flat ring of `width` round `r` on the floor (XZ).
static func _ring_mesh(r: float, width: float) -> ArrayMesh:
	var segments := 64
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in segments + 1:
		var angle := TAU * float(i) / float(segments)
		var way := Vector3(cos(angle), 0.0, sin(angle))
		vertices.append(way * (r - width * 0.5))
		vertices.append(way * (r + width * 0.5))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in segments:
		var a := i * 2
		indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
