# One soak run of many (rules §8ю.1, task 21, idea 14), driven by tools/soak_many.ps1:
# one seed a process. The soak bot (game/tests/soak/soak_bot.gd) plays the run to its end
# (both tiers, the roof when there is one); a watcher beside it writes, at each new room,
# the static memory and the tree's node count, and ends the run as stuck after `stuck`
# seconds of game time in a room with no progress (no hit or kill of an enemy, no wave, no
# door, no pickup, no change of the run's state or room).
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak_many.gd -- seed=7 [runs=2] [raw] [stuck=60] [tune=key:value,...] [nofight] [shots=<dir>]
#
# seed:  the run's seed; the bot is healed every tick (it goes to the run's end) unless `raw`.
# runs:  the seed's runs one after another in this process (2): the first loads what the
#        rooms need (a warm-up, hundreds of MB), a leak shows in the later ones.
# stuck: seconds of game time with no progress in a room before the run is called stuck.
# tune:  knobs set before the run, as key:value pairs (tools/soak.gd's).
# nofight: task 26's A4 - every enemy falls as it comes in; the bot only walks the rooms.
# shots: a windowed run (no --headless): a frame of each place a problem was found at, here.
#
# Lines: "ROOM seed=… n=… place=<tier>.<room> …" at each room, "END …" or "STUCK …" once,
# then the bot's own lines ("SOAK DONE …" / "SOAK FAILED …"). Task 26 (A3-A4), with
# game/tests/qa/qa_room_audit.gd in the tree: "ROOMCHECK … what=… at=… by=<body>" - the room
# as built half a second in (a door's floor or route blocked, a door not reached or only
# over a belt or a press, a spawn, a way in, a fused's spot or a choice's thing inside a
# body); "HEROCHECK" / "ENEMYCHECK" - the hero or an enemy inside a body (checked twice a
# second, an enemy twice running); "FRAMES … max_ms p99_ms over16" - a room's frame times
# past its first second (the CPU's when headless), its first second's worst apart; "SPIKE …
# frame=N t_room=… ms=… recent=[…]" - a frame over 100 ms, with the fight's events and the first of
# each kind of thing in the run (scene, script, Fx effect) in the second before it (A7);
# "UNSTUCK …" - an enemy put back out of a wall (0890207's Events.enemy_unstuck). Rules 8я-и:
# "ENEMYCHECK … what=wide_by_bad_way_<way>" - a wide one sent by a way that does not hold the rule
# while another holds; "ENEMYCHECK … what=wide_stood_<way>" - a wide one that stood where its walk
# in ended (WIDE_STOOD_*: pressed against a wall is no put-back); "WAYINFO" - the audit's ways that
# do not hold (the author's list, no fault); "WIDEWAY" - a wide one in a room where none holds.
# Exit: 0 - the bot's SOAK DONE; 1 - SOAK FAILED; 3 - stuck.
#
# This file must not name project classes: a --script main loop is compiled before the
# autoloads exist (tools/soak.gd). The bot and the run's nodes are reached by name.
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")

const EXIT_STUCK := 3
## The run's states (RunDirector extends it): their names for the log.
const RUN_LIVE := preload("res://run/run_live.gd")
## QA's audit of each room as built (task 26, A3-A4): its doors, spawns, routes.
const AUDIT := "res://tests/qa/qa_room_audit.gd"
## The rooms with a fight (TierPlan's and the boss's): their enemies' spawns and ways in checked.
const FOUGHT: Array[String] = ["skirmish", "fight", "horde", "elite", "boss"]
## A7 (the plan 26): a frame longer than this (wall ms) gets a SPIKE line.
const SPIKE_MS := 100.0
## §8т.2: the fused never moves - more than this from the place he holds is said (FUSEDMOVE). §8ян.3: he
## regroups to the fight (sinks, grows elsewhere) - a jump of more than FUSED_JUMP between two looks (half a
## second; a drift is slow) or his own moves counted up is a regroup: a FUSEDREGROUP line, the new place his.
const FUSED_DRIFT := 0.1
const FUSED_JUMP := 1.0
## §8ян.2: the rooms with never an enemy in them (a rest, the boss's rest, an event, the stairs).
const CALM_TYPES: Array[String] = ["rest", "rest_boss", "event", "stairway"]
## Rules 8я-и (the lead, 8 Dec): a wide one come in by a way that stands where its walk in ended -
## pressed against a wall, not inside it: no put-back, and the bot walks over to it - is said as
## ENEMYCHECK wide_stood_<kind>_<wall> when it stays within WIDE_STOOD_REACH of the spot it was first
## seen at past its walk in for WIDE_STOOD_SEC of game time while the hero is farther than
## WIDE_STOOD_HERO (past the brute's piston and the loader's thrust, 7 and 6 m: it should come at
## him) and it is free to move (not stunned, frozen, held, thrown or rooted).
const WIDE_STOOD_SEC := 5.0
const WIDE_STOOD_REACH := 1.0
const WIDE_STOOD_HERO := 8.0


## Watches the run of the current scene: a line per room, its end, being stuck.
class Watcher:
	extends Node

	signal stuck

	var seed_value: int = 0
	var stuck_sec: float = 60.0
	## The runs of the seed in this process, one after another (the bot's: a scene each).
	var runs: int = 1
	## Task 26 (A3-A4): QA's room audit (game/tests/qa/qa_room_audit.gd), loaded by path.
	var audit: Script = null
	## A4: no fight - every enemy that comes in falls at once (the bot only walks the rooms).
	var no_fight: bool = false
	## A folder for a frame of each place a problem was found at (a windowed run only).
	var shots: String = ""
	## trace=<role>@<place>: every 2nd physics frame in that room, each enemy of that role's
	## body, motion, knockback, state, path and slides, and the bot's target and route (a
	## developer's look at how a body got where it did).
	var trace_role: String = ""
	var trace_place: String = ""
	var bot: Object = null
	var _trace_frame: int = 0
	var _trace_last_t: float = 0.0
	var _wide_at: float = -1.0
	## wide_stood: each wide one come in by a way - its way's tag and whether the way holds the rule
	## for it ([tag, holds]); where it was first seen past its walk in and the seconds it stood there
	## ([spot, seconds]); the ones done with (left the spot, said, fell).
	var _wide_way: Dictionary = {}
	var _wide_end: Dictionary = {}
	var _wide_done: Dictionary = {}
	var _wide_last_t: float = -1.0
	## Rules 8я-и (99b4038): the audit's ways that do not hold the rule - for the list, no fault.
	var _way_info := RegEx.create_from_string("^(way_in_(walk_tight|line_blocked|end_blocked|no_path|elite_short)_|room_no_wide_way$)")
	var _run: int = 1
	## The arena's layout last audited; the frames left till the new one is (its props in).
	var _audited: Object = null
	var _audit_in: int = -1
	## The runtime checks' pace (frames), the enemies seen inside a body once (twice - said).
	var _check_in: int = 0
	var _inside_once: Dictionary = {}
	var _hero_inside_once: bool = false
	var _said: Dictionary = {}
	## The room's frame times (ms, the CPU's: headless draws nothing) and its first frames'.
	var _frames: PackedFloat32Array = PackedFloat32Array()
	var _frame_place: String = ""
	var _last_usec: int = 0
	var _shot_places: Dictionary = {}
	## The plan 26's A7 (game-developer2): a frame over SPIKE_MS said with what came just before it -
	## the fight's events and the first of each kind of thing in the run (a scene, a script, an
	## effect: a first load or compile shows there). [time, what], the last few.
	var _recent: Array = []
	## The fused's place he holds (his first in the room, or where he last grew - §8ян.3), and those said
	## (FUSEDMOVE); where each was at the last look and his moves count then.
	var _fused_at: Dictionary = {}
	var _fused_said: Dictionary = {}
	var _fused_last: Dictionary = {}
	var _fused_moves: Dictionary = {}
	var _room_t0: float = 0.0
	var _seen_kinds: Dictionary = {}
	## The scene of a run that has ended: the next run's is waited for.
	var _old_scene: Node = null
	var _scene: Node = null
	var _director: Node = null
	var _place: String = ""
	var _rooms: int = 0
	var _time: float = 0.0
	var _since: float = 0.0
	var _top_tier: int = 0
	var _done: bool = false
	var _last_why: String = "start"

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var events := get_tree().root.get_node_or_null(^"Events")
		if events == null:
			push_warning("soak_many: no Events autoload - progress only by rooms and states")
			return
		for name: StringName in [&"enemy_died", &"enemy_hit", &"wave_started", &"door_taken", &"module_resolved", &"boss_fell"]:
			_listen(events, name)
		# 0890207 (game-developer2): an enemy put back out of a wall or a pit's edge - a line each.
		if events.has_signal(&"enemy_unstuck"):
			events.connect(&"enemy_unstuck", _on_unstuck)
		# A7: more of the fight remembered for a spike's line (not progress: a drum shot of a bot
		# stuck is no way on).
		for name: StringName in [&"enemy_spawning", &"elite_spawned", &"drum_fired", &"hit_stop_requested"]:
			_note_only(events, name)
		# Rules 8я-и (b248d61): a wide one comes in only by a way that holds the rule.
		if events.has_signal(&"enemy_spawning"):
			events.connect(&"enemy_spawning", _on_spawning)
		get_tree().node_added.connect(_on_node_added)

	func _record(what: String) -> void:
		_recent.append([_time, what])
		if _recent.size() > 16:
			_recent.pop_front()

	## Connects `node`'s signal `name` to the record only.
	func _note_only(node: Object, name: StringName) -> void:
		if not node.has_signal(name):
			return
		var count := 0
		for info: Dictionary in node.get_signal_list():
			if info["name"] == name:
				count = (info["args"] as Array).size()
		var note := _record.bind(String(name))
		node.connect(name, note.unbind(count) if count > 0 else note)

	## The first of each kind in the run: its scene's file, an effect's name (ChamberFx's Fx*),
	## else its script's file.
	func _on_node_added(node: Node) -> void:
		var key := ""
		if not node.scene_file_path.is_empty():
			key = node.scene_file_path.get_file()
		elif String(node.name).begins_with("Fx"):
			key = "fx " + String(node.name).rstrip("0123456789")
		elif node.get_script() != null:
			key = (node.get_script() as Script).resource_path.get_file()
		if key.is_empty() or _seen_kinds.has(key):
			return
		_seen_kinds[key] = true
		_record("first " + key)

	## A frame over SPIKE_MS: its place, its number and time from the room's start, what came in
	## the second before it.
	func _spike(place: String, ms: float) -> void:
		var new_room := place != _place
		var near := PackedStringArray()
		for entry: Array in _recent:
			if _time - float(entry[0]) <= 1.0:
				near.append("%s@%.2f" % [entry[1], float(entry[0]) - _room_t0])
		print("SPIKE seed=%d run=%d place=%s frame=%d t_room=%.2f ms=%.1f recent=[%s]" % [
			seed_value, _run, place, 0 if new_room else _frames.size(), 0.0 if new_room else _time - _room_t0, ms, "; ".join(near),
		])

	## Rules 8я-и (b248d61, 461a3de): a wave body as wide as EntryPoints.WIDE_FROM or wider coming in
	## by a way the audit says does not hold the rule for its own radius (QA's way_problems; «no open
	## cell» alone a good way, _holds) while
	## another way of the room holds it - an ENEMYCHECK wide_by_bad_way_<kind>_<wall>; with none
	## holding (an elite in a room with no way for it: the best one is its), a WIDEWAY line, no check.
	func _on_spawning(enemy: Variant, _seconds: Variant) -> void:
		if audit == null or not (enemy is Node3D) or not is_instance_valid(enemy):
			return
		var body := enemy as Node3D
		if not (body.has_method(&"is_entering") and bool(body.call(&"is_entering"))):
			return
		var radius: Variant = body.get(&"body_radius")
		if not (radius is float) or float(radius) < _wide_from():
			return
		var arena: Variant = _scene.get(&"arena") if _scene != null else null
		if arena == null or not is_instance_valid(arena) or not (arena as Object).has_method(&"entry_points"):
			return
		var entries: Array = (arena as Object).call(&"entry_points")
		var nearest: Dictionary = {}
		var best := INF
		for entry: Dictionary in entries:
			var at: Vector3 = entry["at"]
			var d := Vector2(at.x - body.global_position.x, at.z - body.global_position.z).length()
			if d < best:
				best = d
				nearest = entry
		# Rules 8я-и (461a3de): a way checked by the radius of the one sent. One that holds: nothing to say.
		var r := float(radius)
		if nearest.is_empty():
			return
		var tag := "%s_%s" % [nearest.get("kind", ""), nearest.get("wall", "")]
		var holds := _holds(arena, nearest, r)
		# Watched past its walk in (wide_stood), by a way that holds or not.
		_wide_way[body.get_instance_id()] = [tag, holds]
		if holds:
			return
		var holding := 0
		for entry: Dictionary in entries:
			if _holds(arena, entry, r):
				holding += 1
		var role := str(body.get(&"role"))
		if holding > 0:
			_say("ENEMYCHECK", _place, "wide_by_bad_way_" + tag, nearest["at"], "%s r%.2f, %d of %d ways hold" % [role, float(radius), holding, entries.size()])
		else:
			print("WIDEWAY seed=%d run=%d place=%s role=%s way=%s none of %d ways holds t=%.1f" % [seed_value, _run, _place, role, tag, entries.size(), _time])

	## Rules 8я-и (f80682c, design.md's «Вход, где аудит QA находит только…»): a way holds for a body of `r`
	## when the audit (way_problems) finds nothing, or only «no open cell within 0.5 m of its walk's end» -
	## the director takes that way as good (the kitchen, the cable tunnel's grate: the line free for the body).
	func _holds(arena: Variant, entry: Dictionary, r: float) -> bool:
		for problem: Dictionary in (audit.call(&"way_problems", arena, entry, r) as Array):
			if not (String(problem.get("what", "")).begins_with("way_in_no_path_") and String(problem.get("by", "")).contains("no open cell")):
				return false
		return true

	## EntryPoints.WIDE_FROM (29e57de) read off its script; 0.55 when not there.
	func _wide_from() -> float:
		if _wide_at < 0.0:
			var script := load("res://rooms/entry_points.gd") as Script
			var consts: Dictionary = script.get_script_constant_map() if script != null else {}
			_wide_at = float(consts.get("WIDE_FROM", 0.55))
		return _wide_at

	func _on_unstuck(enemy: Variant, info: Variant) -> void:
		var role := str((enemy as Node).get(&"role")) if enemy is Node and is_instance_valid(enemy) else "?"
		print("UNSTUCK seed=%d run=%d place=%s role=%s t=%.1f info=%s" % [seed_value, _run, _place, role, _time, str(info)])

	## Connects `node`'s signal `name` (any number of arguments) to the progress.
	func _listen(node: Object, name: StringName) -> void:
		if not node.has_signal(name):
			return
		var count := 0
		for info: Dictionary in node.get_signal_list():
			if info["name"] == name:
				count = (info["args"] as Array).size()
		var progress := _progress.bind(String(name))
		node.connect(name, progress.unbind(count) if count > 0 else progress)

	func _progress(why: String) -> void:
		_since = 0.0
		_last_why = why
		_record(why)

	func _state_name() -> String:
		var state: Variant = _director.get(&"state")
		if state != null:
			var key: Variant = RUN_LIVE.State.find_key(int(state))
			if key != null:
				return String(key)
		return str(state)

	## A problem found: a line (once per what and place), a frame in a windowed run.
	func _say(kind: String, place: String, what: String, at: Vector3, by: String) -> void:
		var key := "%d|%s|%s|%s" % [_run, place, what, by]
		if _said.has(key):
			return
		_said[key] = true
		var template: Variant = _scene.get(&"arena").get(&"layout").get(&"id") if _scene != null and _scene.get(&"arena") != null else "?"
		print("%s seed=%d run=%d place=%s room=%s what=%s at=(%.1f,%.1f) by=%s t=%.1f" % [
			kind, seed_value, _run, place, str(template), what, at.x, at.z, by, _time,
		])
		if kind != "WAYINFO":
			_shoot(place, what)

	## The frame of a place, once (a windowed run: headless has no picture).
	func _shoot(place: String, what: String) -> void:
		if shots.is_empty() or DisplayServer.get_name() == "headless":
			return
		var key := "%d|%s" % [_run, place]
		if _shot_places.has(key):
			return
		_shot_places[key] = true
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image == null:
			return
		var file := shots.path_join("seed%d_run%d_%s_%s.png" % [seed_value, _run, place.replace(".", "-"), what])
		image.save_png(file)
		print("SHOT %s" % file)

	## The room's audit as built, its runtime checks (the hero, the enemies inside a
	## body), A4's no fight, the frame times. Each physics frame.
	func _room_checks(place: String) -> void:
		var arena: Variant = _scene.get(&"arena") if _scene != null else null
		if arena == null or not is_instance_valid(arena) or audit == null:
			return
		var layout: Variant = arena.get(&"layout")
		if layout != _audited:
			_audited = layout
			# Its props and breakables in: half a second (PropPreload's threads).
			_audit_in = 30
		if _audit_in > 0:
			_audit_in -= 1
			if _audit_in == 0:
				var type := str(_director.call(&"room_type")) if _director != null and _director.has_method(&"room_type") else ""
				for problem: Dictionary in audit.call(&"room", arena, FOUGHT.has(type)):
					# Rules 8я-и (99b4038): a way that does not hold the rule is no fault in itself (the
					# director sends no wide one through it) - a WAYINFO line for the author's list; the
					# fault is a wide one come through it (ENEMYCHECK wide_by_bad_way).
					var info := _way_info.search(str(problem["what"])) != null
					_say("WAYINFO" if info else "ROOMCHECK", place, problem["what"], problem["at"], problem["by"])
		var waves: Variant = _scene.get(&"waves")
		if not trace_role.is_empty() and place == trace_place:
			_trace(arena, waves)
		if no_fight and waves is Object and (waves as Object).has_method(&"get_enemies"):
			for enemy: Node in (waves as Object).call(&"get_enemies"):
				if is_instance_valid(enemy) and enemy.has_method(&"is_active") and enemy.call(&"is_active"):
					audit.call(&"fell", enemy, _scene.get(&"player"))
		_check_in -= 1
		if _check_in > 0:
			return
		_check_in = 30
		var player: Variant = _scene.get(&"player")
		if player is Node3D and is_instance_valid(player):
			var by: String = audit.call(&"body_at", arena, (player as Node3D).global_position, 0.2, 1 << 0)
			# Twice running (half a second), as an enemy: a chunk landing on him is pushed off.
			if by.is_empty():
				_hero_inside_once = false
			elif _hero_inside_once:
				_say("HEROCHECK", place, "hero_inside", (player as Node3D).global_position, by)
			else:
				_hero_inside_once = true
		if waves is Object and (waves as Object).has_method(&"get_enemies"):
			_check_fused(place, (waves as Object).call(&"get_enemies"))
			_check_calm(place)
			_check_wide_stood(place, (waves as Object).call(&"get_enemies"))
			for enemy: Node in (waves as Object).call(&"get_enemies"):
				if not is_instance_valid(enemy) or not (enemy is Node3D):
					continue
				# A body on no layer takes no room (the Host on his stage, 72a242b): never "inside".
				if enemy is CollisionObject3D and (enemy as CollisionObject3D).collision_layer == 0:
					continue
				var at := (enemy as Node3D).global_position
				var by: String = audit.call(&"body_at", arena, at, 0.2, 1 << 0)
				var id := enemy.get_instance_id()
				if by.is_empty():
					_inside_once.erase(id)
				elif _inside_once.has(id):
					_say("ENEMYCHECK", place, "enemy_inside_%s" % str(enemy.get(&"role")), at, by)
				else:
					_inside_once[id] = true

	## The fused (§8т.2: he never moves) moved more than FUSED_DRIFT from where he first stood
	## (in the room): a line once each - its room's type, how far, who is near (game-developer2's ask).
	func _check_fused(place: String, enemies: Array) -> void:
		for enemy: Variant in enemies:
			if not is_instance_valid(enemy) or not (enemy is Node3D) or str((enemy as Node).get(&"role")) != "fused":
				continue
			var body := enemy as Node3D
			if body.has_method(&"is_active") and not body.call(&"is_active") and not _fused_at.has(body.get_instance_id()):
				continue
			var id := body.get_instance_id()
			if not _fused_at.has(id):
				_fused_at[id] = body.global_position
				_fused_last[id] = body.global_position
				_fused_moves[id] = _moves_of(body)
				continue
			if _regrouped(place, body):
				continue
			var from: Vector3 = _fused_at[id]
			# Rules 8як.9 since question 41 (the workshops' healer): no rail - never off his first place.
			var moved := Vector2(body.global_position.x - from.x, body.global_position.z - from.z).length()
			if moved <= FUSED_DRIFT or _fused_said.has(id):
				continue
			_fused_said[id] = true
			var near := PackedStringArray()
			for other: Variant in enemies:
				if other != enemy and is_instance_valid(other) and other is Node3D:
					var d := (other as Node3D).global_position.distance_to(body.global_position)
					if d <= 2.5:
						near.append("%s@%.1f" % [str((other as Node).get(&"role")), d])
			var player: Variant = _scene.get(&"player")
			var hero_d := (player as Node3D).global_position.distance_to(body.global_position) if player is Node3D else -1.0
			var type := str(_director.call(&"room_type")) if _director != null and _director.has_method(&"room_type") else ""
			print("FUSEDMOVE seed=%d run=%d place=%s type=%s moved=%.2f from=(%.2f,%.2f) to=(%.2f,%.2f) t=%.1f hero=%.1f near=[%s]" % [
				seed_value, _run, place, type, moved, from.x, from.z, body.global_position.x, body.global_position.z, _time, hero_d, "; ".join(near),
			])

	## §8ян.2 («покой без врагов»): in a rest, an event, on the stairs never an enemy - one out of the count
	## (the fused, one switched off after the last wave, the Queue's) goes with its room as the rest. Any enemy
	## of the scene's tree there (the Host, a stage's hologram that never strikes, aside): an ENEMYCHECK
	## enemy_in_calm_<role>, once a room.
	func _check_calm(place: String) -> void:
		var type := str(_director.call(&"room_type")) if _director != null and _director.has_method(&"room_type") else ""
		if not CALM_TYPES.has(type):
			return
		# By the group's and the class's names: this runner is compiled before the autoloads (no game class here).
		for enemy: Node in _scene.get_tree().get_nodes_in_group(&"enemies"):
			var script: Script = enemy.get_script() if is_instance_valid(enemy) else null
			var host := script != null and script.get_global_name() == &"Host"
			if is_instance_valid(enemy) and enemy is Node3D and not enemy.is_queued_for_deletion() and not host:
				_say("ENEMYCHECK", place, "enemy_in_calm_%s" % str(enemy.get(&"role")), (enemy as Node3D).global_position, type)

	## §8ян.3: whether the fused `body` regrouped since the last look (a jump past FUSED_JUMP, or his moves
	## counted up) - then the place he holds is the new one, a FUSEDREGROUP line (the hero's distance as he grew).
	func _regrouped(place: String, body: Node3D) -> bool:
		var id := body.get_instance_id()
		var last: Vector3 = _fused_last[id]
		_fused_last[id] = body.global_position
		var moves := _moves_of(body)
		var jump := Vector2(body.global_position.x - last.x, body.global_position.z - last.z).length()
		if jump <= FUSED_JUMP and moves == int(_fused_moves[id]):
			return false
		_fused_moves[id] = moves
		var from: Vector3 = _fused_at[id]
		_fused_at[id] = body.global_position
		_fused_said.erase(id)
		var player: Variant = _scene.get(&"player")
		var hero_d := (player as Node3D).global_position.distance_to(body.global_position) if player is Node3D else -1.0
		print("FUSEDREGROUP seed=%d run=%d place=%s from=(%.2f,%.2f) to=(%.2f,%.2f) t=%.1f hero=%.1f moves=%d" % [
			seed_value, _run, place, from.x, from.z, body.global_position.x, body.global_position.z, _time, hero_d, moves,
		])
		return true

	## The fused's own count of his regroups (§8ян.3: game-developer's helper `regroup`, its `moves` - up in the
	## frame he is put at the new place; one grown back where he was not counted); -1 without one.
	static func _moves_of(body: Node3D) -> int:
		var regroup: Variant = body.get(&"regroup")
		var moves: Variant = (regroup as Object).get(&"moves") if regroup is Object else null
		return int(moves) if moves is int else -1

	## Rules 8я-и (the lead, 8 Dec): a wide one come in by a way (_on_spawning's) that stands
	## within WIDE_STOOD_REACH of where it was first seen past its walk in for WIDE_STOOD_SEC while
	## the hero is farther than WIDE_STOOD_HERO and it is free to move - a line once each
	## (ENEMYCHECK wide_stood_<kind>_<wall>; its way's holding said in `by`). Every half second.
	func _check_wide_stood(place: String, enemies: Array) -> void:
		var step := maxf(_time - _wide_last_t, 0.0) if _wide_last_t >= 0.0 else 0.0
		_wide_last_t = _time
		for id: int in _wide_way.keys():
			if not is_instance_id_valid(id):
				_wide_way.erase(id)
				_wide_end.erase(id)
				_wide_done.erase(id)
		var player: Variant = _scene.get(&"player")
		if not (player is Node3D) or not is_instance_valid(player):
			return
		var hero := (player as Node3D).global_position
		for enemy: Variant in enemies:
			if not is_instance_valid(enemy) or not (enemy is Node3D):
				continue
			var body := enemy as Node3D
			var id := body.get_instance_id()
			if not _wide_way.has(id) or _wide_done.has(id):
				continue
			if body.has_method(&"is_entering") and bool(body.call(&"is_entering")):
				continue
			if body.has_method(&"is_active") and not bool(body.call(&"is_active")):
				continue
			var health := body.get_node_or_null(^"Health")
			var hp: Variant = health.get(&"hp") if health != null else null
			if (hp is float or hp is int) and float(hp) <= 0.0:
				_wide_done[id] = true
				continue
			var at := body.global_position
			if not _wide_end.has(id):
				_wide_end[id] = [at, 0.0]
				continue
			var entry: Array = _wide_end[id]
			var spot: Vector3 = entry[0]
			if Vector2(at.x - spot.x, at.z - spot.z).length() > WIDE_STOOD_REACH:
				_wide_done[id] = true
				continue
			var hero_d := Vector2(hero.x - at.x, hero.z - at.z).length()
			if hero_d <= WIDE_STOOD_HERO or _bound(body):
				continue
			var stood := float(entry[1]) + step
			entry[1] = stood
			if stood < WIDE_STOOD_SEC:
				continue
			_wide_done[id] = true
			var way: Array = _wide_way[id]
			_say("ENEMYCHECK", place, "wide_stood_%s" % str(way[0]), spot, "%s r%.2f %.1f s within %.1f m, the hero %.1f m off, its way %s" % [
				str(body.get(&"role")), float(body.get(&"body_radius")), stood, WIDE_STOOD_REACH, hero_d, "holds" if bool(way[1]) else "does not hold",
			])

	## Not free to move of itself now: stunned, frozen (an aura's), held or thrown, rooted.
	func _bound(body: Node3D) -> bool:
		for query: StringName in [&"is_stunned", &"is_frozen", &"is_held", &"is_thrown"]:
			if body.has_method(query) and bool(body.call(query)):
				return true
		var rooted: Variant = body.get(&"rooted")
		return rooted is bool and rooted

	func _check_rewards() -> void:
		if _scene == null or not is_instance_valid(_scene) or _director == null:
			return
		var arena: Variant = _scene.get(&"arena")
		if arena == null:
			return
		for problem: Dictionary in audit.call(&"points", arena, audit.call(&"rewards_of", _director), "reward_blocked"):
			_say("ROOMCHECK", _place, problem["what"], problem["at"], problem["by"])

	func _trace(arena: Variant, waves: Variant) -> void:
		_trace_frame += 1
		if _trace_frame % 2 != 0 or not (waves is Object and (waves as Object).has_method(&"get_enemies")):
			return
		if trace_role == "hero":
			_trace_hero(arena)
			return
		for enemy: Variant in (waves as Object).call(&"get_enemies"):
			if not is_instance_valid(enemy) or not (enemy is CharacterBody3D) or str((enemy as Node).get(&"role")) != trace_role:
				continue
			var body := enemy as CharacterBody3D
			var path: Variant = body.get(&"_path")
			var index := int(body.get(&"_path_index")) if body.get(&"_path_index") != null else -1
			var count := (path as PackedVector3Array).size() if path is PackedVector3Array else -1
			var next := (path as PackedVector3Array)[index] if count > 0 and index >= 0 and index < count else Vector3.INF
			var normals := PackedStringArray()
			for i in body.get_slide_collision_count():
				var hit := body.get_slide_collision(i)
				normals.append("(%.2f,%.2f) %s" % [hit.get_normal().x, hit.get_normal().z, _who(hit.get_collider())])
			# The belts carrying where it stands (Conveyor.carries_at), the events since the last line.
			var belts := PackedStringArray()
			for belt: Node in get_tree().get_nodes_in_group(&"conveyors"):
				if belt.has_method(&"carries_at") and bool(belt.call(&"carries_at", body.global_position)):
					belts.append(String(belt.name))
			var events := PackedStringArray()
			for entry: Array in _recent:
				if float(entry[0]) > _trace_last_t:
					events.append("%s@%.2f" % [entry[1], float(entry[0])])
			# A brute's or a loader's own timers, where it has them (state's seconds, the ram's, its crash stun).
			var own := PackedStringArray()
			for key: StringName in [&"_state_left", &"_charge_travelled", &"_charge_reach", &"_crash_left", &"_aimed"]:
				var value: Variant = body.get(key)
				if value is float:
					own.append("%s=%.2f" % [String(key).trim_prefix("_"), value])
			# The Trio's chunks of plaster within 3 m (their spot, lying or falling, size): which one fell where.
			var near_chunks := _chunks_near(body.global_position, 3.0)
			if not near_chunks.is_empty():
				own.append("chunks=[%s]" % "; ".join(near_chunks))
			print("TRACE f=%d t=%.2f id=%d pos=(%.2f,%.2f) vel=(%.2f,%.2f) move=%s kb=%s state=%s stun=%s thrown=%s held=%s active=%s path=%d@%d next=%s slides=[%s] belt=[%s] events=[%s] own=[%s]" % [
				_trace_frame, _time, body.get_instance_id(), body.global_position.x, body.global_position.z, body.velocity.x, body.velocity.z,
				str(body.get(&"move_velocity")), str(body.get(&"_knockback")), str(body.get(&"state")), str(body.get(&"_stun_left")),
				str(body.get(&"_thrown")), str(body.get(&"_holder") != null), str(body.call(&"is_active")), count, index, str(next), "; ".join(normals),
				", ".join(belts), "; ".join(events), " ".join(own),
			])
		_trace_last_t = _time
		var player: Variant = _scene.get(&"player")
		if bot != null and player is Node3D and bot.has_method(&"_nearest_enemy"):
			var aim: Variant = bot.call(&"_nearest_enemy", player, waves, false)
			var route := -1
			if aim is Node3D and bot.has_method(&"_route"):
				route = (bot.call(&"_route", arena, (player as Node3D).global_position, (aim as Node3D).global_position) as PackedVector3Array).size()
			print("TRACEBOT f=%d hero=(%.2f,%.2f) target=%s route=%d" % [_trace_frame, (player as Node3D).global_position.x, (player as Node3D).global_position.z, ("%s@(%.2f,%.2f)" % [str((aim as Node).get(&"role")), (aim as Node3D).global_position.x, (aim as Node3D).global_position.z]) if aim is Node3D else "none", route])

	## A slide's collider in a TRACE line: its name, and for a body with no name of its own (Godot's
	## @CharacterBody3D@N) its script's class and its parent's path too (game-developer2: whose is it).
	func _who(collider: Variant) -> String:
		if not (collider is Node) or not is_instance_valid(collider):
			return "?"
		var node := collider as Node
		var said := String(node.name)
		if not said.begins_with("@"):
			return said
		var script: Variant = node.get_script()
		var kind := (script as Script).get_global_name() if script is Script else &""
		var shown := String(kind) if kind != &"" else (str((script as Script).resource_path.get_file()) if script is Script else node.get_class())
		var parent := node.get_parent()
		var where := "%s/%s" % [String(parent.get_parent().name) if parent != null and parent.get_parent() != null else "", String(parent.name)] if parent != null else "-"
		var role: Variant = node.get(&"role")
		return "%s[%s%s in %s]" % [said, shown, (" " + str(role)) if role != null else "", where]

	## The Trio's chunks of plaster (group falling_chunks) within `reach` of `at`: their spot, lying or
	## not, radius, instance id (to follow one chunk from line to line).
	func _chunks_near(at: Vector3, reach: float) -> PackedStringArray:
		var out := PackedStringArray()
		for chunk: Node in get_tree().get_nodes_in_group(&"falling_chunks"):
			if chunk is Node3D and is_instance_valid(chunk):
				var spot: Variant = chunk.get(&"at")
				var at3: Vector3 = spot if spot is Vector3 else (chunk as Node3D).global_position
				if Vector2(at3.x - at.x, at3.z - at.z).length() <= reach:
					out.append("#%d (%.2f,%.2f) lying=%s r=%.2f" % [chunk.get_instance_id() % 100000, at3.x, at3.z, str(chunk.call(&"is_lying")) if chunk.has_method(&"is_lying") else "?", float(chunk.get(&"radius"))])
		return out

	## trace=hero@<place>: the hero's body and motion, the WORLD body he is inside (if any), and
	## the Trio's chunks of plaster near him (their place, phase, side) - every 2nd frame while one is there.
	func _trace_hero(arena: Variant) -> void:
		var player: Variant = _scene.get(&"player")
		if not (player is CharacterBody3D) or not is_instance_valid(player):
			return
		var hero := player as CharacterBody3D
		var chunks := _chunks_near(hero.global_position, 3.0)
		if chunks.is_empty():
			return
		var inside: String = audit.call(&"body_at", arena, hero.global_position, 0.2, 1 << 0) if audit != null else "?"
		print("TRACEHERO f=%d t=%.2f pos=(%.2f,%.2f) vel=(%.2f,%.2f) dashing=%s inside=%s chunks=[%s]" % [
			_trace_frame, _time, hero.global_position.x, hero.global_position.z, hero.velocity.x, hero.velocity.z,
			str(hero.call(&"is_dashing")) if hero.has_method(&"is_dashing") else "?", inside, "; ".join(chunks),
		])

	## The room's frame times said as it ends: the worst, the 99th percentile, the frames
	## over 16.7 ms - past its first second (the loads of the room are its own line).
	func _frame_line(next_place: String) -> void:
		if not _frame_place.is_empty() and _frames.size() > 0:
			var all := _frames.duplicate()
			var settled := _frames.slice(mini(60, _frames.size()))
			var worst_first := 0.0
			for i in mini(60, all.size()):
				worst_first = maxf(worst_first, all[i])
			settled.sort()
			var worst := settled[settled.size() - 1] if settled.size() > 0 else 0.0
			var p99 := settled[int(floor(0.99 * float(settled.size() - 1)))] if settled.size() > 0 else 0.0
			var over := 0
			for value in settled:
				if value > 16.7:
					over += 1
			print("FRAMES seed=%d run=%d place=%s frames=%d first_s_max_ms=%.1f max_ms=%.1f p99_ms=%.1f over16=%d" % [
				seed_value, _run, _frame_place, all.size(), worst_first, worst, p99, over,
			])
		_frames = PackedFloat32Array()
		_frame_place = next_place

	func _physics_process(delta: float) -> void:
		if _done:
			return
		var scene := get_tree().current_scene
		if _old_scene != null:
			if scene == _old_scene or scene == null or not is_instance_valid(scene):
				# The next run's scene not yet in: not a hang either.
				_since += delta
				if _since >= stuck_sec:
					_done = true
					print("STUCK seed=%d run=%d place=- state=no-run t=%.1f no run started in %.0f s" % [seed_value, _run, _time, _since])
					stuck.emit()
				return
			_old_scene = null
		if scene != _scene:
			_scene = scene
			_director = scene.get(&"director") if scene != null else null
			if _director != null:
				_listen(_director, &"state_changed")
				_listen(_director, &"room_started")
				# The things of a choice: where they lie (a frame later - in the tree by then).
				if audit != null and _director.has_signal(&"rewards_offered"):
					_director.connect(&"rewards_offered", func(_kinds: Array, _amounts: Array) -> void: _check_rewards.call_deferred())
		var run: Variant = _director.get(&"run") if _director != null and is_instance_valid(_director) else null
		if run == null:
			# No run (the bot failed to start one, a script error): stuck too, not a hang.
			_since += delta
			if _since >= stuck_sec:
				_done = true
				print("STUCK seed=%d run=%d place=- state=no-run t=%.1f no run started in %.0f s" % [seed_value, _run, _time, _since])
				stuck.emit()
			return
		_time += delta
		_since += delta
		var place := "%d.%d" % [int(run.get(&"level")), int(run.get(&"room"))]
		# The frame's cost: the wall time since the last physics frame (headless runs them back to
		# back - each the whole step of the game; windowed with its drawing).
		var usec := Time.get_ticks_usec()
		if _last_usec > 0:
			var ms := float(usec - _last_usec) / 1000.0
			_frames.append(ms)
			if ms > SPIKE_MS:
				_spike(place, ms)
		_last_usec = usec
		_room_checks(place)
		if place != _place:
			_frame_line(place)
			_room_t0 = _time
			_place = place
			_rooms += 1
			_since = 0.0
			_last_why = "room"
			_top_tier = maxi(_top_tier, int(run.get(&"level")))
			var type: Variant = _director.call(&"room_type") if _director.has_method(&"room_type") else ""
			print("ROOM seed=%d run=%d n=%d place=%s type=%s t=%.1f static_mb=%.2f nodes=%d objects=%d resources=%d" % [
				seed_value, _run, _rooms, place, str(type), _time, OS.get_static_memory_usage() / 1048576.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			])
		var state := _state_name()
		if state == "VICTORY" or state == "DEAD":
			_frame_line("")
			_audited = null
			print("END seed=%d run=%d outcome=%s rooms=%d tiers=%d place=%s t=%.1f static_mb=%.2f nodes=%d" % [
				seed_value, _run, "victory" if state == "VICTORY" else "death", _rooms, _top_tier, place, _time,
				OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			])
			if _run >= runs:
				_done = true
				return
			# The next run of the seed: counted anew from its own first room.
			_run += 1
			_old_scene = _scene
			_place = ""
			_rooms = 0
			_time = 0.0
			_since = 0.0
			_top_tier = 0
			_last_why = "next run"
			return
		if _since >= stuck_sec:
			_done = true
			var player: Variant = _scene.get(&"player")
			var at := (player as Node3D).global_position.snappedf(0.1) if player is Node3D else Vector3.ZERO
			var waves: Variant = _scene.get(&"waves")
			var alive := 0
			var who := PackedStringArray()
			if waves is Object and (waves as Object).has_method(&"get_enemies"):
				var enemies: Array = (waves as Object).call(&"get_enemies")
				alive = enemies.size()
				# Task 26: who is left - their role, place, whether in the room yet, state.
				for enemy: Variant in enemies.slice(0, 6):
					if enemy is Node3D and is_instance_valid(enemy):
						var node := enemy as Node3D
						var state_of: Variant = node.get(&"state")
						who.append("%s@(%.1f,%.1f) active=%s state=%s" % [str(node.get(&"role")), node.global_position.x, node.global_position.z, str(node.call(&"is_active")) if node.has_method(&"is_active") else "?", str(state_of)])
			print("STUCK seed=%d run=%d place=%s state=%s t=%.1f no progress %.0f s (last: %s) player=%s alive=%d left=[%s]" % [
				seed_value, _run, place, state, _time, _since, _last_why, at, alive, "; ".join(who),
			])
			stuck.emit()


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	var run_seed := 1
	var raw := false
	var stuck_sec := 60.0
	var runs := 2
	var no_fight := false
	var shots := ""
	var trace := ""
	var tuned: Dictionary[StringName, float] = {}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seed="):
			run_seed = int(argument.trim_prefix("seed="))
		elif argument.begins_with("trace=") and argument.contains("@"):
			trace = argument.trim_prefix("trace=")
		elif argument == "nofight":
			no_fight = true
		elif argument.begins_with("shots="):
			shots = argument.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(shots)
		elif argument.begins_with("runs="):
			runs = maxi(int(argument.trim_prefix("runs=")), 1)
		elif argument == "raw":
			raw = true
		elif argument.begins_with("stuck="):
			stuck_sec = float(argument.trim_prefix("stuck="))
		elif argument.begins_with("tune="):
			for pair in argument.trim_prefix("tune=").split(",", false):
				var parts := pair.split(":")
				if parts.size() != 2 or not parts[1].is_valid_float():
					printerr("FAIL soak_many: `%s` is not key:value" % pair)
					print("SOAK FAILED 1 problem(s)")
					quit(1)
					return
				tuned[StringName(parts[0])] = float(parts[1])
	await process_frame
	var bot_script := load("res://tests/soak/soak_bot.gd") as GDScript
	if bot_script == null or not bot_script.can_instantiate():
		printerr("FAIL soak_many: cannot load the bot script")
		print("SOAK FAILED 1 problem(s)")
		quit(1)
		return
	var watcher := Watcher.new()
	watcher.name = "SoakWatcher"
	watcher.seed_value = run_seed
	watcher.stuck_sec = stuck_sec
	watcher.runs = runs
	watcher.no_fight = no_fight
	watcher.shots = shots
	if not trace.is_empty():
		watcher.trace_role = trace.get_slice("@", 0)
		watcher.trace_place = trace.get_slice("@", 1)
	# Task 26 (A3-A4): QA's room audit, when the tree has it (an older export has not).
	if ResourceLoader.exists(AUDIT):
		watcher.audit = load(AUDIT) as Script
	if watcher.audit == null:
		print("soak_many: no room audit (%s) - rooms not checked" % AUDIT)
	elif no_fight:
		print("soak_many: no fight - every enemy falls as it comes in (A4)")
	root.add_child(watcher)
	watcher.stuck.connect(func() -> void: quit(EXIT_STUCK))
	var bot: Object = bot_script.new()
	watcher.bot = bot
	# The seed `runs` times in a row: the first run loads what the rooms need, the next
	# ones show what memory and nodes do once it is loaded (a leak, not a warm-up).
	var healed: Array[int] = []
	var raws: Array[int] = []
	for i in runs:
		if raw:
			raws.append(run_seed)
		else:
			healed.append(run_seed)
	# The bot's own limit of a room far off: the watcher's no-progress decides stuck.
	var ok: bool = await bot.call(&"run", self, healed, raws, 36000.0, tuned)
	quit(0 if ok else 1)
