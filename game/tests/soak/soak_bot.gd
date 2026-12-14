## Soak bot: plays whole runs of the real main scene, both levels (rules §8с.10:
## both tiers, the stairs between them by E), through real
## input (move, punch, dash, the drum, interact). It walks to the nearest enemy
## along the room's route, punches it, dashes out of a brute's circle that is
## about to land and fires the drum whenever it is ready.
##
## A brute's circle is seen REACTION_SEC after its telegraph began. While it is
## pending the bot does not walk into it (it waits at its edge, SLAM_MARGIN
## out); caught inside, it leaves when the time left is what it takes to walk
## out plus FLEE_SPARE_SEC (SLAM_FLEE_SEC at the latest), with a dash, and a
## creep's lunge does not turn it aside then. It heads for the nearest point
## outside every pending circle it can walk to in a straight line past the
## bodies of the enemies (the creeps without a token circle 3-4 m from it, just
## at the edge of the circle, and stop a walk and a dash alike); with none, the
## nearest it can walk to past the walls only; cornered, along the room's route
## to the nearest. While a circle is pending, a creep is dodged without a dash:
## the dash is kept for the circle, and the dash key is pressed only with a
## charge in hand (_can_dash). Running straight away from the centre took
## it into walls and bodies, and once out of the margin it walked straight back
## in to its target (raw seeds 30, 40, 48, 58: every slam that hit, hit it
## fleeing, 0-1.5 m from where it began).
##
## A creep's windup (D-036: from 3.5 m, 0.5 s) is seen REACTION_SEC after it
## began, like a person would. One creep winding up within its attack range
## plus CREEP_DANGER_MARGIN, with no brute's circle over the bot and enough of
## the windup left to walk up to punching distance, and neither the creep nor
## the spot it would be punched from inside a pending circle, is met: the bot
## steps up and punches it, which breaks the lunge. Otherwise every such creep
## is dodged: sideways to its line, with a dash. The run line counts the
## windups met and dodged, and the hits taken by the role of who dealt them. It stands still to punch only with a clear line to its target: within
## reach but behind a corner, it walks on round it. On odd seeds it goes for the
## nearest creep instead, grabs whatever creep or support is in reach and throws
## it at once: at the nearest of the lift shaft, a chute hatch, a ready
## switchboard or steam pipe within 6 m, otherwise at the nearest other enemy; a brute it still punches. In a cleared room it picks up a module that
## lies there, then lines up in front of a door and pushes straight into it: the
## rest on even seeds, the fight on odd ones. On the install screen it answers
## through the director: the first empty chamber.
##
## D-038. The strip of a brute's piston, seen REACTION_SEC after its windup
## began and STRIP_MARGIN wider, is left and kept out of like a circle; with no
## way out along the room it runs across the strip's line.
##
## D-040. A brute's charge: its path is seen REACTION_SEC after the windup began,
## and at once while it runs, STRIP_MARGIN wider, and left like the piston's strip.
##
## D-039. A shooter's aim line is seen REACTION_SEC after its aim began. While it
## points at the bot (within SHOT_DODGE_DEG) through the aim and the burst, the
## bot runs across it without stopping, to one side it keeps for that burst (it
## turns to the other when the floor there ends): the line follows no faster
## than 35° a second and falls behind. It holds no shield. A shooter is the first
## target of all, and its reload is when the bot reaches it.
##
## Each run prints its kills by the source of the last hit (Events.enemy_died:
## melee, throw, drum) and how many of them went down the shaft: a number about
## the balance of the throw against the fists.
##
## Healed seeds: the bot is healed every tick and cannot die, so the run reaches
## its end unless something is broken (a room that never ends, a script error, a
## state that never changes); anything else is a failure. Raw seeds: no healing;
## how far the bot gets is a number about balance, not a failure.
##
## On the end screen of the last healed run it presses R and checks that the
## scene starts the same run again.
##
## Started by tools/soak.gd. Prints one line per run. The numbers are a smoke
## signal for balance, not a measure of it: the bot is no player.
extends RefCounted

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const SOAK_STYLES := preload("res://tests/soak/soak_styles.gd")
## Rules §8ф.3: the seconds of the core's beam's sweep ahead it keeps out of.
const BEAM_AHEAD := 1.0
const PULSE_ACTIONS: Array[StringName] = [&"punch", &"dash", &"drum_fire", &"interact", &"grab"]
## The bot stops walking this close to its target: inside the reach of a punch.
const PUNCH_DISTANCE := 1.9
## The bot leaves a brute's circle when this much of its telegraph is left, at the latest.
const SLAM_FLEE_SEC := 0.55
## How far outside the circle it wants to be.
const SLAM_MARGIN := 0.8
## Time to spare over the walk out of a circle: when it leaves.
const FLEE_SPARE_SEC := 0.25
## A shooter's line pointing within this of the bot is aimed at it (D-039).
const SHOT_DODGE_DEG := 30.0
## How far ahead a run across a line is looked at: the floor there must be walkable.
const ACROSS_STEP := 1.5
## How far outside the strip of a brute's piston (D-038).
const STRIP_MARGIN := 0.6
## Directions tried for the way out of the circles, and the step along each.
const EXIT_DIRECTIONS := 16
const EXIT_STEP := 0.25
const EXIT_REACH := 9.0
## How far ahead a step is looked at: one that ends in a pending circle is not taken.
const NO_ENTRY_STEP := 0.5
## Room kept between the bot and an enemy's body it would walk past.
const BODY_GAP := 0.05
## A creep's windup is seen this long after it began (a person's reaction).
const REACTION_SEC := 0.25
## A creep winding up within its attack range plus this is answered: met or dodged.
const CREEP_DANGER_MARGIN := 0.6
## Time to spare over the walk to punching distance before a winding creep is met.
const MEET_SPARE_SEC := 0.1
## A hard creep (rules 2.4, task 2 step 3: its attack cut twice, a punch no longer
## cuts it) is left alone: the bot steps away from one this near, never meets its
## lunge with a punch and punches others first.
const POISED_KEEP := 2.5
## Close enough to a module to press the key.
const PICKUP_DISTANCE := 1.0
const TICK := 1.0 / 60.0
## The bot is as wide as the player's body, so wherever the player can stand a route starts.
const BODY_RADIUS := 0.42
## A waypoint nearer than this is where the bot stands already.
const WAYPOINT_SKIP := 0.2
## A body of BODY_RADIUS can stand nowhere inside the square corner of an
## obstacle grown by this much (0.4 / sqrt(2) is 0.28).
const LINE_RADIUS := 0.25
## A direction key is held when the step has at least this share along its axis.
const AXIS_PRESS := 0.22
const CHAMBERS := 6
## A shaft whose nearest edge is nearer than this is where the bot throws.
const SHAFT_THROW_DISTANCE := 6.0
## A dash is not made when it would end this near over a pit (rules §2.13, task 41).
const DASH_EDGE_MARGIN := 0.5
## The height the bot looks for a wall that stops its dash at: over the pits' rails.
const DASH_WALL_HEIGHT := 1.6
## A barrel is thrown at only from this far beyond its blast (task 3).
const BARREL_MARGIN := 0.5
## A door takes only a push into the wall, from its doorway. The bot walks along
## the room's route to this far in front of the door (the floor there is free:
## the room templates are tested for it) and pushes straight in once it stands
## in the doorway: no further out than Door.DEPTH and no more than DOOR_LANE aside.
## Lining up further out on the door's line once pushed it into an obstacle on
## that line (seed 36, the middle block of `block`).
const DOOR_APPROACH := 0.9
const DOOR_LANE := 0.7
## Rules §8к.5 (task 16): the shelter's door is shut and takes E - the bot
## walks to within this of its point (BasementTalk.REACH is 1.6) and presses E.
const EXIT_NEAR := 0.8
## A cleared room (the lead, step 7's flake on 038f3ae: 180 s against a pit's edge
## at (-8.7, 2.7) of gallery_v2_mirrored): no STUCK_GAIN nearer the goal for
## STUCK_SEC - a pickup is left as out of reach, for a door the bot walks
## DETOUR_SEC to a free point DETOUR_RADIUS off and tries again.
const STUCK_SEC := 2.0
const STUCK_GAIN := 0.3
const DETOUR_SEC := 1.2
const DETOUR_RADIUS := 3.0
const KILL_KINDS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## Rules §8у.14: a biting chain of the Brigade is a strip this much wider each
## side than its reach (it comes on: seen before it is touched), always due.
const CHAIN_MARGIN := 1.0
const CHAIN_DUE := 0.2

var _tree: SceneTree
var _room_limit_sec: float = 180.0
## Task 32 (T1, the lead): a boss's room 300 s - the Brigade's fight is 2-3 min (§8ял.8); at the author's pace a run goes past 180.
const BOSS_LIMIT_SEC := 300.0
var _failures: PackedStringArray = []
var _runs_won: int = 0
var _rooms_total: int = 0
var _dashes: int = 0
var _punches: int = 0
var _restarts: int = 0
## Counters of the run in progress.
var _hits: int = 0
var _shots: Dictionary[StringName, int] = {}
var _resolved: Dictionary[StringName, int] = {}
var _doors: Dictionary[StringName, int] = {}
var _doors_total: Dictionary[StringName, int] = {}
var _grabs: int = 0
var _throws: int = 0
## Kills of the run in progress by the kind of the last hit, and those down the shaft.
var _kills: Dictionary[StringName, int] = {}
var _shaft_kills: int = 0
var _grabs_total: int = 0
var _throws_total: int = 0
## Rules §8в.1: the strong strikes landed, of the run and of all runs.
var _strikes: int = 0
var _strikes_total: int = 0
## Out of being stuck in a cleared room (_stuck_on, _detour): the goal watched,
## its best distance, how long no nearer; the pickups left; the detour now.
var _stuck_goal: int = 0
var _stuck_best: float = INF
var _stuck_for: float = 0.0
var _out_of_reach: Dictionary[int, bool] = {}
var _detour_left: float = 0.0
var _detour_to: Vector3 = Vector3.ZERO
var _detours: int = 0
## What the bot did about it, for the run's line.
var _stuck_notes: PackedStringArray = []
var _shaft_kills_total: int = 0
## Kills by the surroundings (a switchboard, a pipe, a chute hatch) in the run, and in all.
var _env_kills: int = 0
var _env_kills_total: int = 0
## Falls of the hero over an edge this run (rules §2.13, D-040).
var _falls: int = 0
var _shots_total: int = 0
var _pickups_total: int = 0
## Rules §8б.13: the upgrades the bot took (the first card each time).
var _upgrades_taken: int = 0
## §8яс.15 (task 44.5): the styles it leads with, a run each by turns (soak.gd
## style=heavy,agile,shooter: SOAK_STYLES' order of the cards); none - the first card.
var lead_styles: Array[StringName] = []
var _style: StringName = &""
## Rules §8б.7: the containers of augmentations it opened.
var _augments_taken: int = 0
## Instance id of a brute -> game seconds it has been telegraphing its slam.
var _telegraphs: Dictionary[int, float] = {}
## The one winding creep the bot steps up to and punches this tick; null: none (_danger).
var _meet: Creep = null
## The brutes' circles seen pending this tick: (x, z, radius with SLAM_MARGIN) and
## the seconds left of each (_danger).
var _circles: PackedVector3Array = PackedVector3Array()
var _circles_left: PackedFloat32Array = PackedFloat32Array()
## The pistons' strips seen pending this tick (grown by STRIP_MARGIN), the seconds
## left of each and the way each strikes (_danger).
var _strips: Array[PackedVector2Array] = []
var _strips_left: PackedFloat32Array = PackedFloat32Array()
var _strips_along: PackedVector3Array = PackedVector3Array()
## Instance id of a brute -> game seconds it has been winding up its piston.
var _pistons: Dictionary[int, float] = {}
## Instance id of a brute -> game seconds it has been winding up or running its charge.
var _charges: Dictionary[int, float] = {}
## Instance id of a brute -> game seconds it has been winding up its grab (task 4).
var _grabs_seen: Dictionary[int, float] = {}
## Instance id of a shooter -> game seconds the bot has seen it aim this time.
var _aims: Dictionary[int, float] = {}
## Instance id of a shooter -> the side (1 or -1) the bot runs to across its line.
var _across_sides: Dictionary[int, float] = {}
## True when the run this tick is out of a circle (it takes the dash); kept from
## tick to tick while the bot is in a pending circle (_danger).
var _fleeing_circle: bool = false
## Hits taken in the run in progress by the role of who dealt them.
var _hits_by: Dictionary[StringName, int] = {}
## Instance id of a creep -> game seconds the bot has seen it winding up; dropped
## when the windup is over. Counted by the bot, as a person would: the length of
## a windup is a knob that may change.
var _windups: Dictionary[int, float] = {}
## Instance id of a winding creep -> how the bot first answered this windup
## (&"met" or &"dodged"); dropped when the windup is over.
var _answers: Dictionary[int, StringName] = {}
## Windups met and dodged in the run in progress.
var _met: int = 0
var _dodged: int = 0


## Plays one run per seed: `raw_seeds` without healing first, then `seeds` healed.
## `tuned`: knobs set before the first run, as the host would set them in F1.
## True when every healed run was won and the input was exercised.
func run(
	tree: SceneTree, seeds: Array[int], raw_seeds: Array[int], room_limit_sec: float,
	tuned: Dictionary[StringName, float] = {}
) -> bool:
	_tree = tree
	_room_limit_sec = room_limit_sec
	# Rules §8н (task 19): the end screen of before - R restarts from it (the last
	# run's check); each soak a new game, so its first run comes to in the empty
	# shelter and goes through the hall (story/intro 1, §8н.7), the rest with the three.
	Tuning.set_value(&"run/end_screen", 1.0)
	MetaStore.new_game()
	for key in tuned:
		Tuning.set_value(key, tuned[key])
	# Rules §8с.10 (task 21): the bot goes through both tiers - tier 2 open from
	# the first run (the first win over the Trio would open it and end that run);
	# §8ф.8: and up to the roof (run/roof), opened as tier 2.
	if Tiers.levels() >= 2:
		MetaPerks.open_tier(Tiers.levels())
	if not tuned.is_empty():
		print("soak knobs: %s" % tuned)
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_on_player_dashed)
	Events.player_fell.connect(_on_player_fell)
	Events.player_swung.connect(_on_player_swung)
	Events.drum_fired.connect(_on_drum_fired)
	Events.module_resolved.connect(_on_module_resolved)
	Events.door_taken.connect(_on_door_taken)
	Events.grab_started.connect(_on_grab_started)
	Events.enemy_thrown.connect(_on_enemy_thrown)
	Events.enemy_died.connect(_on_enemy_died)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	var order: Array[int] = []
	order.append_array(raw_seeds)
	order.append_array(seeds)
	for index in order.size():
		var run_seed := order[index]
		var healed := index >= raw_seeds.size()
		_style = lead_styles[index % lead_styles.size()] if not lead_styles.is_empty() else &""
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed, healed)
		if _style != &"":
			print(SOAK_STYLES.report(scene, run_seed, _style))
		_release_all()
		if index == order.size() - 1 and healed and _failures.is_empty():
			scene = await _restart_from_end_screen(scene, run_seed)
		Engine.time_scale = 1.0
		tree.paused = false
		if is_instance_valid(scene):
			scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	Events.player_hit.disconnect(_on_player_hit)
	Events.player_dashed.disconnect(_on_player_dashed)
	Events.player_fell.disconnect(_on_player_fell)
	Events.player_swung.disconnect(_on_player_swung)
	Events.drum_fired.disconnect(_on_drum_fired)
	Events.module_resolved.disconnect(_on_module_resolved)
	Events.door_taken.disconnect(_on_door_taken)
	Events.grab_started.disconnect(_on_grab_started)
	Events.enemy_thrown.disconnect(_on_enemy_thrown)
	Events.enemy_died.disconnect(_on_enemy_died)
	if _failures.is_empty() and _runs_won != seeds.size():
		_failures.append("%d healed runs won, expected %d" % [_runs_won, seeds.size()])
	if _failures.is_empty() and (_punches == 0 or _dashes == 0 or _shots_total == 0):
		_failures.append("the input was not exercised: %d punches, %d dashes, %d drum shots" % [_punches, _dashes, _shots_total])
	var grabbers := false
	for run_seed in order:
		grabbers = grabbers or _grabber(run_seed)
	if _failures.is_empty() and grabbers and (_grabs_total == 0 or _throws_total == 0):
		_failures.append("the grab was not exercised: %d grabs, %d throws" % [_grabs_total, _throws_total])
	if _failures.is_empty() and _striker() and _strikes_total == 0:
		_failures.append("the strong strike was not exercised (rules §8в.1)")
	if _failures.is_empty() and not seeds.is_empty() and _restarts != 1:
		_failures.append("the restart from the end screen was not exercised")
	# Rules §8яе.7: the Host's arena (run/start_at_host) has no door - the run ends at his fall.
	if _failures.is_empty() and not seeds.is_empty() and _doors_total.get(Door.KIND_NEXT, 0) == 0 and Tuning.f(&"run/start_at_host", 0.0) < 0.5:
		_failures.append("no door was walked through")
	if _failures.is_empty():
		print("SOAK DONE healed=%d raw=%d runs_won=%d rooms=%d punches=%d dashes=%d shots=%d grabs=%d throws=%d shaft_kills=%d env_kills=%d pickups=%d rests=%d restarts=%d upgrades=%d augments=%d strikes=%d" % [
			seeds.size(), raw_seeds.size(), _runs_won, _rooms_total, _punches, _dashes, _shots_total,
			_grabs_total, _throws_total, _shaft_kills_total, _env_kills_total, _pickups_total, _doors_total.get(Door.KIND_REST, 0), _restarts,
			_upgrades_taken, _augments_taken, _strikes_total,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


func _on_player_hit(hit: HitInfo) -> void:
	_hits += 1
	var role: StringName = &"other"
	if is_instance_valid(hit.source) and hit.source is Enemy:
		role = (hit.source as Enemy).role
	_hits_by[role] = _hits_by.get(role, 0) + 1


func _on_player_dashed() -> void:
	_dashes += 1


func _on_player_fell(_at: Vector3) -> void:
	_falls += 1


func _on_player_swung() -> void:
	_punches += 1


func _on_drum_fired(result: Dictionary) -> void:
	var outcome: StringName = result.get("outcome", &"")
	_shots[outcome] = _shots.get(outcome, 0) + 1
	_shots_total += 1


func _on_module_resolved(_id: StringName, action: StringName, _chamber: int) -> void:
	_resolved[action] = _resolved.get(action, 0) + 1
	_pickups_total += 1


func _on_grab_started(_enemy: Node3D) -> void:
	_grabs += 1
	_grabs_total += 1


## A strong strike landed (or a carrying module struck instead).
func _on_struck(_hits: int, _kills: int, _charged: bool, _carried: bool) -> void:
	_strikes += 1
	_strikes_total += 1


func _on_enemy_thrown(_enemy: Node3D) -> void:
	_throws += 1
	_throws_total += 1


func _on_enemy_died(_enemy: Node3D, hit: HitInfo) -> void:
	_kills[hit.kind] = _kills.get(hit.kind, 0) + 1
	if hit.tag == Enemy.SHAFT_TAG:
		_shaft_kills += 1
		_shaft_kills_total += 1
	elif EnvTarget.is_env_tag(hit.tag):
		_env_kills += 1
		_env_kills_total += 1


func _on_door_taken(kind: StringName) -> void:
	_doors[kind] = _doors.get(kind, 0) + 1
	_doors_total[kind] = _doors_total.get(kind, 0) + 1


## The run's first room as the knobs start it: tier `run/start_tier`'s first
## (its stairs or its fight), its boss's with `run/start_at_boss`; or the basement.
static func _first_room(director: RunDirector) -> bool:
	if director.in_basement():
		return true
	if director.run.level != Tiers.start_tier():
		return false
	if Tuning.f(&"run/start_at_boss", 0.0) >= 0.5:
		return director.state == RunDirector.State.FIGHT and director.room_type() == TierPlan.BOSS
	return director.run.room <= 1 and (director.state == RunDirector.State.FIGHT or director.state == RunDirector.State.CLEARED)


## Presses R on the end screen of a finished run. The scene must reload itself and
## start a run with the same seed. Returns the scene that is current afterwards.
func _restart_from_end_screen(scene: Node, run_seed: int) -> Node:
	# Rules §8г.22: a death's screen opens ui/death_screen_delay after it.
	var screen := scene.find_child("EndScreen", true, false) as EndScreen if is_instance_valid(scene) else null
	for i in 600:
		if screen == null or screen.is_open():
			break
		await _tree.process_frame
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"drum_spin"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _tree.process_frame
	for i in 10:
		if _tree.current_scene != null and _tree.current_scene != scene:
			break
		await _tree.process_frame
	var fresh := _tree.current_scene
	if fresh == null or fresh == scene:
		_failures.append("seed %d: R on the end screen did not reload the scene" % run_seed)
		return scene if is_instance_valid(scene) else null
	var director: RunDirector = fresh.get(&"director")
	if director != null and director.state == RunDirector.State.PREPARE:
		# Rules §8а.14а: the screen before the climb comes first; the gate's bot buys nothing.
		director.skip_shop()
	if director == null or director.run == null or director.run.run_seed != run_seed:
		_failures.append("seed %d: the scene reloaded by R does not run the same seed" % run_seed)
	elif not _first_room(director):
		_failures.append("seed %d: the scene reloaded by R is not in the first fight nor the basement" % run_seed)
	else:
		_restarts += 1
		print("seed %d: R on the end screen started the same run again" % run_seed)
	return fresh


func _play(scene: Node, run_seed: int, healed: bool) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var drum: DrumController = scene.get(&"drum")
	var health := player.get_node(^"Health") as Health
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	if strike != null and not strike.struck.is_connected(_on_struck):
		strike.struck.connect(_on_struck)
	var mode := "healed" if healed else "raw"
	var run_time := 0.0
	var room_time := 0.0
	var longest := 0.0
	var longest_room := ""
	var rooms_done := 0
	var place := "%d.%d" % [director.run.level, director.run.room]
	var frame := 0
	var outcome := ""
	_hits = 0
	_hits_by = {}
	_shots = {}
	_resolved = {}
	_doors = {}
	_grabs = 0
	_throws = 0
	_strikes = 0
	_stuck_notes = []
	_forget_stuck()
	_kills = {}
	_shaft_kills = 0
	_env_kills = 0
	_falls = 0
	_telegraphs.clear()
	_windups.clear()
	_answers.clear()
	_met = 0
	_dodged = 0

	while outcome == "":
		await _tree.physics_frame
		frame += 1
		if healed:
			health.heal(1000.0)
		var now := "%d.%d" % [director.run.level, director.run.room]
		if now != place:
			rooms_done += 1
			if room_time > longest:
				longest = room_time
				longest_room = place
			place = now
			room_time = 0.0
			_telegraphs.clear()
			_windups.clear()
			_answers.clear()
			_forget_stuck()
		var step := TICK * Engine.time_scale
		# Rules §8х.4 (task 21; the story's end on): the roof's choice - «вниз», so
		# the runs go on (the lead: the 200 seeds' bot).
		var choice := _tree.get_first_node_in_group(RoofChoice.GROUP) as RoofChoice
		if choice != null and choice.is_open():
			_release_all()
			choice.choose(RoofChoice.STAY)
			continue
		match director.state:
			RunDirector.State.FIGHT:
				run_time += step
				room_time += step
				if director.boss_intro() != null:
					# Rules §8о.4 (task 20): the Trio's entrance - a short E now and then reads it
					# on (the short one goes by itself).
					_release_all()
					_set_action(&"interact", frame % 12 < 3)
				else:
					_director = director
					_fight(frame, step, player, waves, arena, drum, _grabber(run_seed))
			RunDirector.State.CLEARED, RunDirector.State.BASEMENT, RunDirector.State.HALL:
				room_time += step if SOAK_STYLES.shut_note(_tree, frame) else _walk_out(frame, player, arena, director, run_seed, step)
			RunDirector.State.INSTALL:
				_release_all()
				_answer_install(director, drum)
			RunDirector.State.PREPARE:
				# Before the climb (rules §8а.14а): the gate's bot buys nothing.
				_release_all()
				director.skip_shop()
			RunDirector.State.CHOOSE:
				# Rules §8б.13: the choice of an upgrade - the first card.
				_release_all()
				var offered := SOAK_STYLES.by_style(director.offered_upgrades(), _style)
				if not offered.is_empty():
					director.take_upgrade(offered[0])
					_upgrades_taken += 1
				# Rules §8б.7-9: an augmentation - the first card into its first chamber (§8яф.2: a trophy into its slot, no chamber).
				var augments := SOAK_STYLES.by_style(director.offered_augments(), _style)
				if not augments.is_empty():
					var chambers := director.augment_chambers(augments[0])
					if (chambers.is_empty() and not ModuleDb.is_trophy(augments[0])) or not director.take_augment(augments[0], chambers[0] if not chambers.is_empty() else -1):
						# The storekeeper's exchange has no «В ЛОМ» (task 30.1): declined.
						if not director.scrap_augments():
							director.leave_augments()
					_augments_taken += 1
			RunDirector.State.VICTORY:
				rooms_done += 1
				outcome = "victory"
			RunDirector.State.DEAD:
				outcome = "died in %s" % place
			_:
				_release_all()
		if outcome == "" and room_time > (BOSS_LIMIT_SEC if director.room_type() == TierPlan.BOSS else _room_limit_sec):
			_failures.append("seed %d (%s): room %s (%s) not finished in %d s, state %s; player at %s; alive: %s; modules: %s; doors: %s" % [
				run_seed, mode, place, director.room_info().get("layout", "?"), int(BOSS_LIMIT_SEC if director.room_type() == TierPlan.BOSS else _room_limit_sec),
				RunDirector.State.find_key(director.state), player.global_position.snappedf(0.1),
				_describe_enemies(waves, player), _describe_pickups(director), _describe_doors(arena),
			])
			outcome = "stuck in %s" % place
	if room_time > longest:
		longest = room_time
		longest_room = place
	_rooms_total += rooms_done
	for note in _stuck_notes:
		# The game's to look at too: a pickup out of reach is a thing the author cannot take.
		print("seed %d: out of being stuck: %s" % [run_seed, note])
	if outcome == "victory" and healed:
		_runs_won += 1
	elif healed and not outcome.begins_with("stuck"):
		_failures.append("seed %d: the healed bot %s" % [run_seed, outcome])
	print("seed %d (%s, %s): %s, rooms %d, fight time %.0f s, longest room %s %.0f s, hits taken %d %s, falls %d, hp left %d, kills %d (%s), creep windups met %d dodged %d, grabs %d, throws %d, strikes %d, shots %d %s, modules %s, doors %s, scrap %d" % [
		run_seed, mode, ("%s " % _style if _style != &"" else "") + ("strike" if _striker() else ("grab" if _grabber(run_seed) else "fists")), outcome, rooms_done, run_time, longest_room, longest,
		_hits, _hits_by, _falls, roundi(health.hp), _sum(_kills), _describe_kills(), _met, _dodged, _grabs, _throws, _strikes, _sum(_shots), _shots,
		_resolved, _doors, director.run.scrap,
	])


## Odd seeds grab and throw; even ones fight with the fists only. With the
## strong strike on the grab's button (rules §8в.1, R-46) nobody grabs.
static func _grabber(run_seed: int) -> bool:
	return absi(run_seed) % 2 == 1 and not Strike.is_on()


## Rules §8в.1-2 (task 10): the strong strike on the grab's button - every seed
## strikes; in the drum's loop only with the drum charged (the strike is the
## shot), outside it whenever the strike is ready.
static func _striker() -> bool:
	return Strike.is_on()


func _sum(counts: Dictionary[StringName, int]) -> int:
	var total := 0
	for key in counts:
		total += counts[key]
	return total


## "melee 12, throw 7, drum 3, shaft 4": every source, also one with no kills, then the shaft.
func _describe_kills() -> String:
	var parts := PackedStringArray()
	for kind in KILL_KINDS:
		parts.append("%s %d" % [kind, _kills.get(kind, 0)])
	for kind: StringName in _kills:
		if not KILL_KINDS.has(kind):
			parts.append("%s %d" % [kind, _kills[kind]])
	parts.append("shaft %d" % _shaft_kills)
	parts.append("surroundings %d" % _env_kills)
	return ", ".join(parts)


## Task 31 (rules §8ям): the run's director, the decree of the room in its fight.
var _director: RunDirector
## «Бег трусцой» (§8ям.11): the side the bot paces to, standing idle being harm.
var _jog_side: float = 1.0


## Task 31 (rules §8ям): the room's decree if it is `id`, null otherwise.
func _decree_now(id: StringName) -> Decree:
	var now: Decree = _director.decree() if is_instance_valid(_director) else null
	return now if now != null and now.id == id else null


func _fight(
	frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena, drum: DrumController,
	use_grab: bool
) -> void:
	_set_action(&"interact", false)
	var grab := player.get_node_or_null(^"WeaponMount/Grab") as Grab
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike if _striker() else null
	if strike != null and strike.is_winding_up():
		# The strong strike winds up (the hero stands): nothing else till its blow.
		_set_action(&"punch", false)
		_set_action(&"dash", false)
		_set_action(&"grab", false)
		_set_move(Vector3.ZERO)
		return
	if use_grab and grab != null and grab.is_holding():
		# An enemy in the hands: turn to where it goes and throw.
		_set_action(&"punch", false)
		_set_action(&"dash", false)
		_set_action(&"drum_fire", false)
		_set_move(Vector3.ZERO)
		_aim(player, _throw_direction(player, arena, waves, grab.held_enemy()))
		_set_action(&"grab", frame % 2 == 0)
		return
	# The drum whenever it is ready: pressed on even frames, so every press is a new press.
	var drum_ready := drum != null and drum.is_enabled() and drum.combat_active and drum.is_ready()
	_set_action(&"drum_fire", drum_ready and frame % 2 == 0)
	var away := _danger(step, player, arena, waves)
	if _meet != null:
		# A creep winding up within reach of a few steps: up to it and punch, which breaks the lunge.
		_meet_creep(frame, player, arena, _meet)
		return
	if away != Vector3.ZERO:
		# Out of the blow first: run from it and dash, unless the dash is kept for a circle.
		_aim(player, away)
		_set_move(away)
		_set_action(&"punch", false)
		_set_action(&"grab", false)
		_set_action(&"dash", frame % 2 == 0 and _can_dash(player) and not _dash_falls(player, arena, away) and (_fleeing_circle or (_circles.is_empty() and _strips.is_empty())))
		return
	_set_action(&"dash", false)
	var target := _nearest_enemy(player, waves, use_grab)
	if target == null:
		_set_action(&"punch", false)
		_set_action(&"grab", false)
		# §8ям.11: never idle in «Бег трусцой» - a pace to and fro.
		if _decree_now(Decree.JOG) != null:
			if frame % 45 == 0:
				_jog_side = -_jog_side
			_set_move(_keep_out(player, Vector3(_jog_side, 0.0, 0.0)))
			return
		_set_move(Vector3.ZERO)
		return
	var to_target := _flat(target.global_position - player.global_position)
	var distance := to_target.length()
	var in_reach := distance <= PUNCH_DISTANCE and _clear_line(player, target)
	_aim(player, to_target)
	# Walk along the room's route; stand still once the fists reach.
	var move := Vector3.ZERO
	if not in_reach:
		move = _keep_out(player, _next_step(player, arena, _route(arena, player.global_position, target.global_position)))
	_set_move(move)
	# Whoever the grab would take now is taken, unless it is a brute (it would be
	# refused); anybody else in reach, and everybody on a seed without the grab, is punched.
	var grabs := false
	if use_grab and grab != null and grab.cooldown_left() <= 0.0:
		var reachable := grab.target_in_reach()
		grabs = reachable != null and reachable.has_method(&"can_be_grabbed") and reachable.call(&"can_be_grabbed")
	if strike != null and strike.is_ready() and distance <= PUNCH_DISTANCE + 0.3 and _clear_line(player, target):
		# In the loop the strike is the shot: with the drum charged; outside it, whenever ready.
		grabs = drum_ready or not Guards.loop_on()
	_set_action(&"grab", grabs and frame % 2 == 0)
	_set_action(&"punch", not grabs and frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3 and _clear_line(player, target))


## Where the held enemy is thrown: at the nearest of the lift shaft, a chute
## hatch and a ready switchboard or steam pipe (task 2, A2.2) within
## SHAFT_THROW_DISTANCE, otherwise at the nearest other enemy.
func _throw_direction(player: Node3D, arena: Arena, waves: WaveDirector, held: Node3D) -> Vector3:
	var here := Vector2(player.global_position.x, player.global_position.z)
	var aims: Array[Vector2] = []
	var shaft := arena.get_shaft()
	if shaft.has_area():
		var edge := Vector2(clampf(here.x, shaft.position.x, shaft.end.x), clampf(here.y, shaft.position.y, shaft.end.y))
		if here.distance_to(edge) < SHAFT_THROW_DISTANCE:
			aims.append(shaft.get_center())
	for rect in arena.layout.hatches:
		var corner := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
		var world := Rect2(Vector2(corner.x, corner.z), rect.size)
		var near := Vector2(clampf(here.x, world.position.x, world.end.x), clampf(here.y, world.position.y, world.end.y))
		if here.distance_to(near) < SHAFT_THROW_DISTANCE:
			aims.append(world.get_center())
	# The gallery's edge and pits: at a metre past the nearest point of each.
	for rect in arena.layout.drops:
		var corner := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
		var world := Rect2(Vector2(corner.x, corner.z), rect.size)
		var near := Vector2(clampf(here.x, world.position.x, world.end.x), clampf(here.y, world.position.y, world.end.y))
		var reach := here.distance_to(near)
		if reach < SHAFT_THROW_DISTANCE:
			aims.append(near + (near - here) / reach if reach > 0.01 else near)
	for target in EnvTargets.targets(arena):
		var at := Vector2(target.global_position.x, target.global_position.z)
		# Not a barrel the hero would stand in the blast of (task 3).
		if target.kind == EnvTarget.KIND_BARREL and here.distance_to(at) < EnvTargets.tuned(&"env/barrel_radius") + BARREL_MARGIN:
			continue
		if target.is_ready() and here.distance_to(at) < SHAFT_THROW_DISTANCE:
			aims.append(at)
	var aim := Vector2.INF
	for candidate in aims:
		if aim == Vector2.INF or here.distance_to(candidate) < here.distance_to(aim):
			aim = candidate
	if aim != Vector2.INF:
		return Vector3(aim.x - here.x, 0.0, aim.y - here.y)
	var best := Vector3.ZERO
	var best_distance := INF
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy) or enemy == held:
			continue
		var to_enemy := _flat(enemy.global_position - player.global_position)
		if to_enemy.length() < best_distance:
			best_distance = to_enemy.length()
			best = to_enemy
	if best != Vector3.ZERO:
		return best
	return _flat(held.global_position - player.global_position) if is_instance_valid(held) else Vector3.FORWARD


## Rules §8з (task 15): the basement - the bot buys nothing and leaves by its door
## (up to it and E, §8к.5); the hall (§8н.7) once open. Polish backlog 27 (dev1): a
## story's film (the tree paused) is waited out - no room's time, no being stuck.
func _walk_out(frame: int, player: Node3D, arena: Arena, director: RunDirector, run_seed: int, step: float) -> float:
	var story := _tree.get_first_node_in_group(StoryDirector.GROUP) as StoryDirector
	if story != null and story.in_film():
		_release_all()
		return 0.0
	_leave(frame, player, arena, director, run_seed)
	return step


## A cleared room: the module that lies there first, then a door.
func _leave(frame: int, player: Node3D, arena: Arena, director: RunDirector, run_seed: int) -> void:
	_set_action(&"punch", false)
	_set_action(&"dash", false)
	_set_action(&"drum_fire", false)
	_set_action(&"grab", false)
	var pickups: Array[Node3D] = []
	pickups.append_array(director.get_pickups())
	# 49.P3 the stash's medkit (a tier's rewards elsewhere it leaves), §8б.13 the upgrades, §8б.7 the augments' containers.
	pickups.append_array(director.get_rewards() if director.room_type() == Tiers.STASH else [])
	pickups.append_array(director.get_upgrade_pickups())
	pickups.append_array(director.get_augment_pickups())
	# One that the bot could not get near is left (a container over a pit).
	pickups = pickups.filter(func(pickup: Node3D) -> bool: return not _out_of_reach.has(pickup.get_instance_id()))
	var step := TICK * Engine.time_scale
	# Rules §8ш.5 (task 21): a resident's event - up to him, E through his lines,
	# «Уйти» on his deals (the bot takes no deal); then the room as any.
	var who := director.resident()
	if who != null and not who.talked and _detour_left <= 0.0:
		var screen := _tree.get_first_node_in_group(EventChoiceScreen.GROUP) as EventChoiceScreen
		if screen != null and screen.is_open():
			_set_move(Vector3.ZERO)
			screen.choose(ResidentEvents.LEAVE)
			return
		var to_him := _flat(who.global_position - player.global_position)
		if director.resident_talk() == null and to_him.length() > Resident.TALK_REACH - 0.4:
			if _stuck_on(who.get_instance_id(), to_him.length(), step):
				who.talked = true
				_stuck_notes.append("%d.%d: the resident out of reach, left" % [director.run.level, director.run.room])
				return
			_walk_to(player, arena, who.global_position)
			_set_action(&"interact", false)
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 12 < 3)
		return
	if _detour_left > 0.0:
		# Out of a corner it stood in: to a free point near, then the goal again.
		_detour_left -= step
		_walk_to(player, arena, _detour_to)
		_set_action(&"interact", false)
		return
	if not pickups.is_empty():
		var pickup := pickups[0]
		var to_pickup := _flat(pickup.global_position - player.global_position)
		if to_pickup.length() > PICKUP_DISTANCE:
			if _stuck_on(pickup.get_instance_id(), to_pickup.length(), step):
				_out_of_reach[pickup.get_instance_id()] = true
				_stuck_notes.append("%d.%d: %s at %s out of reach, left" % [
					director.run.level, director.run.room, pickup.name, pickup.global_position.snappedf(0.1),
				])
				return
			_walk_to(player, arena, pickup.global_position)
			_set_action(&"interact", false)
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 2 == 0)
		return
	# Rules §8к.5 (task 16): the shelter's door is shut - up to its point and E.
	var way_out := director.basement_exit()
	if way_out != null:
		var to_exit := _flat(way_out.exit_from() - player.global_position)
		if to_exit.length() > EXIT_NEAR:
			_set_action(&"interact", false)
			if _stuck_on(way_out.get_instance_id(), to_exit.length(), step):
				_stuck_notes.append("%d.%d: %s" % [director.run.level, director.run.room, _detour(player, arena, way_out.exit_from())])
				return
			_walk_to(player, arena, way_out.exit_from())
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 2 == 0)
		return
	_set_action(&"interact", false)
	var door := _pick_door(arena, run_seed)
	if door == null:
		_set_move(Vector3.ZERO)
		return
	if _stuck_on(door.get_instance_id(), _flat(door.global_position - player.global_position).length(), step):
		_stuck_notes.append("%d.%d: %s" % [director.run.level, director.run.room, _detour(player, arena, door.global_position)])
		return
	var inward := door.global_basis.z
	var from_door := _flat(player.global_position - door.global_position)
	var aside := absf(from_door.dot(door.global_basis.x))
	var out := from_door.dot(inward)
	if aside <= DOOR_LANE and out <= Door.DEPTH:
		# In the doorway: straight into the wall, one key, until the door takes the push.
		_aim(player, -inward)
		_set_move(-inward)
	else:
		_walk_to(player, arena, door.global_position + inward * DOOR_APPROACH)


## Whether the bot stands stuck on its way to `goal` (an instance id) in a
## cleared room: no STUCK_GAIN nearer to it for STUCK_SEC. A new goal starts over.
func _stuck_on(goal: int, distance: float, step: float) -> bool:
	if goal != _stuck_goal:
		_stuck_goal = goal
		_stuck_best = distance
		_stuck_for = 0.0
		return false
	if distance < _stuck_best - STUCK_GAIN:
		_stuck_best = distance
		_stuck_for = 0.0
		return false
	_stuck_for += step
	if _stuck_for < STUCK_SEC:
		return false
	_stuck_for = 0.0
	_stuck_best = distance
	return true


## Out of a corner (the lead, step 7's flake): DETOUR_SEC to a free point of the
## nav DETOUR_RADIUS aside of the way to `goal` and a metre back, left and right in
## turn as the room's detours go.
func _detour(player: Node3D, arena: Arena, goal: Vector3) -> String:
	_detours += 1
	var here := _flat(player.global_position)
	var along := _flat(goal) - here
	along = along.normalized() if along.length() > 0.05 else Vector3.FORWARD
	var side := along.cross(Vector3.UP) * (1.0 if _detours % 2 == 1 else -1.0)
	var wanted := here + side * DETOUR_RADIUS * (1.0 + float((_detours - 1) / 2) * 0.5) - along
	var open: Vector2 = arena.nav.nearest_open(Vector2(wanted.x, wanted.z)) if arena.nav != null else Vector2(wanted.x, wanted.z)
	_detour_to = Vector3(open.x, 0.0, open.y)
	_detour_left = DETOUR_SEC
	return "stood %.0f s at %s on the way to a door, a detour to %s" % [STUCK_SEC, _flat(player.global_position).snappedf(0.1), _detour_to.snappedf(0.1)]


## A new room: what was out of reach and the detours are forgotten.
func _forget_stuck() -> void:
	_out_of_reach.clear()
	_stuck_goal = 0
	_stuck_for = 0.0
	_detour_left = 0.0
	_detours = 0


## The rest on even seeds, the fight on odd ones; otherwise the door there is.
func _pick_door(arena: Arena, run_seed: int) -> Door:
	var wanted := Door.KIND_REST if run_seed % 2 == 0 else Door.KIND_FIGHT
	var any: Door = null
	for door in arena.get_doors():
		if not door.is_open():
			continue
		if door.kind == wanted:
			return door
		if any == null:
			any = door
	return any


## The install screen, answered through the director: the first empty chamber,
## and when there is none the module goes to scrap.
func _answer_install(director: RunDirector, drum: DrumController) -> void:
	var id := director.offered_module()
	if drum != null:
		for chamber in CHAMBERS:
			if drum.drum.module_at(chamber) == ModuleDb.NONE and drum.can_install(chamber, id):
				if director.install(chamber):
					return
	director.scrap()


func _walk_to(player: Node3D, arena: Arena, goal: Vector3) -> void:
	var move := _next_step(player, arena, _route(arena, player.global_position, goal))
	if move == Vector3.ZERO:
		move = _flat(goal - player.global_position)
	_aim(player, move)
	_set_move(move)


## How the bot answers the attacks it sees now. Returns which way to run, zero
## for nowhere; sets `_meet` to the one winding creep to step up to and punch
## instead (see the head of this file), or null.
func _danger(step: float, player: Node3D, arena: Arena, waves: WaveDirector) -> Vector3:
	var away := Vector3.ZERO
	var winding: Array[Creep] = []
	_meet = null
	var was_fleeing := _fleeing_circle
	_fleeing_circle = false
	_circles.clear()
	_circles_left.clear()
	_strips.clear()
	_strips_left.clear()
	_strips_along.clear()
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		if enemy is Brigade:
			_see_brigade(enemy as Brigade)
			continue
		var brute := enemy as Brute
		if brute != null:
			_see_piston(step, brute)
			_see_charge(step, brute)
			_see_grab(step, brute)
			if brute.state != Brute.State.TELEGRAPH:
				_telegraphs.erase(brute.get_instance_id())
				continue
			var shown: float = _telegraphs.get(brute.get_instance_id(), 0.0) + step
			_telegraphs[brute.get_instance_id()] = shown
			if shown >= REACTION_SEC:
				var centre := brute.slam_centre()
				_circles.append(Vector3(centre.x, centre.z, brute.tune(&"brute/slam_radius") + SLAM_MARGIN))
				_circles_left.append(brute.tune(&"brute/telegraph") - shown)
			continue
		var creep := enemy as Creep
		if creep == null:
			continue
		if creep.is_poised():
			var from_hard := _flat(player.global_position - creep.global_position)
			if from_hard.length() < POISED_KEEP:
				away += from_hard.normalized() if from_hard.length() > 0.05 else Vector3.RIGHT
		var id := creep.get_instance_id()
		if creep.state != Creep.State.WINDUP:
			_windups.erase(id)
			_answers.erase(id)
			continue
		var seen_for: float = _windups.get(id, 0.0) + step
		_windups[id] = seen_for
		var offset := _flat(player.global_position - creep.global_position)
		if seen_for >= REACTION_SEC and offset.length() < creep.tune(&"creep/attack_range") + CREEP_DANGER_MARGIN:
			winding.append(creep)
	_see_fire(player)
	# Rules §8с.12: the press's lit outline is a circle over its plate (its half
	# diagonal and the margin) to be out of by its blow.
	for node in _tree.get_nodes_in_group(MachinePress.GROUP):
		var press := node as MachinePress
		if press != null and press.is_inside_tree() and press.is_warning():
			var at := press.global_position
			_circles.append(Vector3(at.x, at.z, press.rect.size.length() * 0.5 + SLAM_MARGIN))
			_circles_left.append(press.time_to_blow())
	# Rules §8т.1-2: a fixer's zone in its telegraph and a fused's strike in its
	# telegraph are circles to be out of (the fused's sector by his whole reach).
	for node in _tree.get_nodes_in_group(FixerZone.GROUP):
		var zone := node as FixerZone
		if zone != null and zone.is_inside_tree() and zone.is_warning():
			_circles.append(Vector3(zone.global_position.x, zone.global_position.z, zone.radius + SLAM_MARGIN))
			_circles_left.append(maxf(zone.left, 0.0))
	# Rules §8ф.3 (task 21): the core's beam - the wedge it crosses in the next
	# second, a strip to be out of (or dashed through).
	for node in _tree.get_nodes_in_group(RoofBeam.GROUP):
		var beam := node as RoofBeam
		if beam != null and beam.is_inside_tree() and not beam.is_queued_for_deletion():
			_strips.append(beam.ahead(BEAM_AHEAD))
			_strips_left.append(beam.strike_left())
			_strips_along.append(RoofBeam._dir(beam.angle()))
	for enemy in waves.get_enemies():
		var fused := enemy as Fused
		if fused != null and is_instance_valid(fused) and fused.is_winding_up():
			_circles.append(Vector3(fused.global_position.x, fused.global_position.z, fused.tune(&"fused/reach") + SLAM_MARGIN))
			_circles_left.append(fused.windup_left())
		# Rules §8яе.3: a Host's copy warning of a zone shot - its red form (as far
		# as it reaches from its centre) a circle to be out of.
		var copy := enemy as HostCopy
		if copy != null and is_instance_valid(copy) and copy.state == HostCopy.State.WARN and copy.shot.get("class") == CopyCasts.ZONE:
			var centre: Vector3 = copy.shot["at"]
			var reach := 0.0
			for point: Vector3 in copy.shot["outline"]:
				reach = maxf(reach, Vector2(point.x - centre.x, point.z - centre.z).length())
			_circles.append(Vector3(centre.x, centre.z, reach + SLAM_MARGIN))
			_circles_left.append(copy.warn_left())
	for known: int in _telegraphs.keys():
		if not is_instance_id_valid(known):
			_telegraphs.erase(known)
	for known: int in _pistons.keys():
		if not is_instance_id_valid(known):
			_pistons.erase(known)
	for known: int in _grabs_seen.keys():
		if not is_instance_id_valid(known):
			_grabs_seen.erase(known)
	for known: int in _charges.keys():
		if not is_instance_id_valid(known):
			_charges.erase(known)
	for known: int in _answers.keys():
		if not is_instance_id_valid(known):
			_answers.erase(known)
	for known: int in _windups.keys():
		if not is_instance_id_valid(known):
			_windups.erase(known)
	# A circle over the bot comes first: when it is time, out of every circle, and nothing else.
	var here := player.global_position
	var soonest := INF
	for index in _circles.size():
		if _in_circle(here, _circles[index]):
			soonest = minf(soonest, _circles_left[index])
	for index in _strips.size():
		if _in_strip(here, _strips[index]):
			soonest = minf(soonest, _strips_left[index])
	var under_circle := soonest < INF
	if under_circle:
		var route := _way_out(player, arena, waves)
		var speed := maxf(Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), 0.1)
		var walk := _route_length(here, route) / speed
		# Once on its way out it keeps going: the length of the way out changes from
		# tick to tick as bodies move, and a run that stopped and started again
		# sent its dash (fired on the tick after the press, along the keys held
		# then) back into the brute (raw seed 33).
		if was_fleeing or soonest <= maxf(SLAM_FLEE_SEC, walk + FLEE_SPARE_SEC):
			for creep in winding:
				_answer(creep, &"dodged")
			_fleeing_circle = true
			var out := _next_step(player, arena, route) if not route.is_empty() else Vector3.ZERO
			if out.length() > 0.05:
				return out.normalized()
			# Nowhere to go: straight away from the nearest centre, or across a strip.
			return _away_from_circles(here)
	# A shooter's line on the bot: across it, before any creep (D-039).
	var across := _across_lines(step, player, arena, waves)
	if across != Vector3.ZERO and not under_circle:
		for creep in winding:
			_answer(creep, &"dodged")
		return across
	if winding.size() == 1 and not under_circle and _can_meet(player, winding[0]):
		_meet = winding[0]
		_answer(_meet, &"met")
		return Vector3.ZERO
	var nearest_aside := Vector3.ZERO
	var nearest := INF
	for creep in winding:
		_answer(creep, &"dodged")
		# Sideways: the lunge goes straight along the line it was aimed on.
		var offset := _flat(player.global_position - creep.global_position)
		var aside := Vector3(-offset.z, 0.0, offset.x)
		aside = aside.normalized() if aside.length() > 0.05 else Vector3.RIGHT
		away += aside
		if offset.length() < nearest:
			nearest = offset.length()
			nearest_aside = aside
	if away.length() <= 0.05:
		# Two lunges whose sides cancel: aside from the nearer one.
		away = nearest_aside
	if away == Vector3.ZERO:
		return away
	away = away.normalized()
	# Not into a pending circle: the other side, or (both sides in one) no dodge at all.
	if _keep_out(player, away) != Vector3.ZERO:
		return away
	return -away if _keep_out(player, -away) != Vector3.ZERO else Vector3.ZERO


## Rules §8у.14 (the lead: the Brigade fought as a player would): its running
## ring a circle to be out of before its squeeze (the way out across the chain
## with a dash, as from any circle); each chain that bites a strip to keep out of
## (its reach and CHAIN_MARGIN each side: walking in is never, a dash across when
## it comes) - so its workers are hit in its breaks, when nothing bites.
## §8ял.8 (task 31): the ring laid from the walls holds the hall - its circle the
## one it squeezes (RING_TO round its middle), not all it holds while it comes in
## (the bot ran from the whole hall into its walls): the chain coming is a strip.
func _see_brigade(brigade: Brigade) -> void:
	if not brigade.is_active():
		return
	var squeeze := brigade.squeeze_in()
	if squeeze >= 0.0:
		var middle := brigade.middle()
		_circles.append(Vector3(middle.x, middle.z, minf(brigade.radius(), Brigade.RING_TO) + SLAM_MARGIN))
		_circles_left.append(squeeze)
	for chain in brigade.chains:
		if not is_instance_valid(chain) or not chain.is_biting():
			continue
		var ends := chain.ends()
		var along := Enemy.flat(ends[1] - ends[0])
		if along.length() < 0.05:
			continue
		var way := along.normalized()
		var side := Vector3(-way.z, 0.0, way.x)
		var wide := BrigadeChain.REACH + CHAIN_MARGIN
		var a := Enemy.flat(ends[0]) - way * wide
		var b := Enemy.flat(ends[1]) + way * wide
		_strips.append(PackedVector2Array([
			Vector2(a.x + side.x * wide, a.z + side.z * wide), Vector2(b.x + side.x * wide, b.z + side.z * wide),
			Vector2(b.x - side.x * wide, b.z - side.z * wide), Vector2(a.x - side.x * wide, a.z - side.z * wide),
		]))
		_strips_left.append(CHAIN_DUE)
		_strips_along.append(along.normalized())


## True when `point` is inside `circle` (x, z, radius).
static func _in_circle(point: Vector3, circle: Vector3) -> bool:
	return Vector2(point.x - circle.x, point.z - circle.y).length() < circle.z


## True when `point` is inside a pending circle or strip.
func _in_any_circle(point: Vector3) -> bool:
	for circle in _circles:
		if _in_circle(point, circle):
			return true
	for strip in _strips:
		if _in_strip(point, strip):
			return true
	return false


## True when `point` is inside `strip` (a polygon on XZ).
static func _in_strip(point: Vector3, strip: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), strip)


## `outline` (flat world points) on XZ, grown by `margin`.
static func _grown(outline: PackedVector3Array, margin: float) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point in outline:
		polygon.append(Vector2(point.x, point.z))
	var grown := Geometry2D.offset_polygon(polygon, margin)
	return grown[0] if not grown.is_empty() else polygon


## A brute winding up its piston: its strip is pending REACTION_SEC after the windup began.
func _see_piston(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if brute.state != Brute.State.PISTON:
		_pistons.erase(id)
		return
	var shown: float = _pistons.get(id, 0.0) + step
	_pistons[id] = shown
	if shown < REACTION_SEC:
		return
	var left := brute.tune(&"brute/piston_windup") - shown
	if brute.has_method(&"piston_left"):
		left = float(brute.call(&"piston_left"))
	_strips.append(_grown(brute.piston_outline(), STRIP_MARGIN))
	_strips_left.append(left)
	_strips_along.append(brute.piston_direction())


## The shooters' fire (D-040) as circles to keep out of: where a bottle lands,
## seen REACTION_SEC after it left the hand, and every burning puddle (now); the
## cook's boiling water (§7а.12) as the fire - its drop's red circle seen
## REACTION_SEC after it showed, her boiling puddles (now).
func _see_fire(player: Node3D) -> void:
	var flight := Shooter.tuned(&"shooter/bottle_flight")
	for node in player.get_tree().get_nodes_in_group(FireBottle.GROUP):
		var bottle := node as FireBottle
		if bottle == null or bottle.time_left() > flight - REACTION_SEC:
			continue
		_circles.append(Vector3(bottle.landing.x, bottle.landing.z, bottle.radius + SLAM_MARGIN))
		_circles_left.append(bottle.time_left())
	for node in player.get_tree().get_nodes_in_group(FirePuddle.GROUP):
		var puddle := node as FirePuddle
		if puddle == null or puddle.is_queued_for_deletion():
			continue
		_circles.append(Vector3(puddle.centre.x, puddle.centre.z, puddle.radius + SLAM_MARGIN))
		_circles_left.append(0.0)
	for node in player.get_tree().get_nodes_in_group(Boss.BOILING.DROP_GROUP):
		var boss := node.get(&"boss") as Boss
		var left := float(node.get(&"left"))
		if not is_instance_valid(boss) or left > boss.tune(&"boss/cook/boil_warn") - REACTION_SEC:
			continue
		var spot: Vector3 = node.get(&"spot")
		_circles.append(Vector3(spot.x, spot.z, boss.tune(&"boss/cook/boil_puddle_radius") + SLAM_MARGIN))
		_circles_left.append(left)
	for node in player.get_tree().get_nodes_in_group(WaterPuddle.GROUP):
		var water := node as WaterPuddle
		if water == null or water.is_queued_for_deletion() or water.is_wet() or water.source is not Boss:
			continue
		_circles.append(Vector3(water.centre.x, water.centre.z, water.radius + SLAM_MARGIN))
		_circles_left.append(0.0)


## A brute winding up its grab (task 4): the zone before its hands is pending
## REACTION_SEC after the windup began, STRIP_MARGIN wider, and left like a strip.
func _see_grab(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if brute.state != Brute.State.GRAB_WINDUP:
		_grabs_seen.erase(id)
		return
	var shown: float = _grabs_seen.get(id, 0.0) + step
	_grabs_seen[id] = shown
	if shown < REACTION_SEC:
		return
	_strips.append(_grown(brute.grab_outline(), STRIP_MARGIN))
	_strips_left.append(brute.grab_left())
	_strips_along.append((brute.grab_outline()[3] - brute.grab_outline()[0]).normalized())


## A brute winding up or running its charge (D-040): its path is pending
## REACTION_SEC after the windup began, at once while it runs.
func _see_charge(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if not brute.is_charging():
		_charges.erase(id)
		return
	var shown: float = _charges.get(id, 0.0) + step
	_charges[id] = shown
	var running := brute.state == Brute.State.CHARGE
	if shown < REACTION_SEC and not running:
		return
	_strips.append(_grown(brute.charge_outline(), STRIP_MARGIN))
	_strips_left.append(0.0 if running else brute.charge_left())
	_strips_along.append(brute.charge_direction())


## Which way to run across the lines of the shooters aimed at the bot (seen
## REACTION_SEC after their aim began): across each, to the side kept for it;
## zero when none is aimed at it.
func _across_lines(step: float, player: Node3D, arena: Arena, waves: WaveDirector) -> Vector3:
	var run := Vector3.ZERO
	var here := _flat(player.global_position)
	var nav := arena.nav.with_radius(BODY_RADIUS)
	for enemy in waves.get_enemies():
		var shooter := enemy as Shooter
		if shooter == null or not is_instance_valid(shooter):
			continue
		var id := shooter.get_instance_id()
		if not shooter.is_aiming():
			_aims.erase(id)
			_across_sides.erase(id)
			continue
		var seen: float = _aims.get(id, 0.0) + step
		_aims[id] = seen
		if seen < REACTION_SEC:
			continue
		var to_bot := here - _flat(shooter.global_position)
		if to_bot.length() < 0.05 or rad_to_deg(shooter.aim_direction().angle_to(to_bot.normalized())) > SHOT_DODGE_DEG:
			continue
		var along := shooter.aim_direction()
		var across := Vector3(-along.z, 0.0, along.x)
		var side: float = _across_sides.get(id, 0.0)
		if side == 0.0:
			side = 1.0 if nav.is_walkable_line(here, here + across * ACROSS_STEP) else -1.0
		elif not nav.is_walkable_line(here, here + across * side * ACROSS_STEP):
			side = -side
		_across_sides[id] = side
		run += across * side
	for known: int in _aims.keys():
		if not is_instance_id_valid(known):
			_aims.erase(known)
			_across_sides.erase(known)
	return run.normalized() if run.length() > 0.05 else Vector3.ZERO


## The way to the nearest point outside every pending circle: a straight walk
## past the walls and the enemies' bodies; failing that, past the walls only;
## failing that, the room's route to the nearest such point it leads out to.
## Empty when there is none.
func _way_out(player: Node3D, arena: Arena, waves: WaveDirector) -> PackedVector3Array:
	var here := _flat(player.global_position)
	var nav := arena.nav.with_radius(BODY_RADIUS)
	var bodies := PackedVector3Array()
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Enemy:
			bodies.append(Vector3(enemy.global_position.x, enemy.global_position.z, (enemy as Enemy).body_radius))
	var clear := INF
	var clear_point := here
	var walkable := INF
	var walkable_point := here
	var outside: Array[Vector3] = []
	for index in EXIT_DIRECTIONS:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * index / EXIT_DIRECTIONS)
		var length := EXIT_STEP
		while length <= EXIT_REACH and _in_any_circle(here + direction * length):
			length += EXIT_STEP
		if length > EXIT_REACH:
			continue
		var point := here + direction * length
		outside.append(point)
		if not nav.is_walkable_line(here, point):
			continue
		if length < walkable:
			walkable = length
			walkable_point = point
		if length < clear and not _passes_a_body(here, point, bodies):
			clear = length
			clear_point = point
	if clear < INF:
		return PackedVector3Array([clear_point])
	if walkable < INF:
		return PackedVector3Array([walkable_point])
	# Cornered: along the room's route to the nearest point outside it leads to.
	var best := PackedVector3Array()
	var best_length := INF
	for point in outside:
		var route := nav.find_path(here, point)
		if route.is_empty() or _in_any_circle(route[route.size() - 1]):
			continue
		var length := _route_length(here, route)
		if length < best_length:
			best_length = length
			best = route
	return best


## True when a body walking from `from` to `to` would touch one of `bodies` (x, z, radius).
static func _passes_a_body(from: Vector3, to: Vector3, bodies: PackedVector3Array) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for body in bodies:
		var centre := Vector2(body.x, body.y)
		if centre.distance_to(a) < 0.05:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(centre, a, b)
		if closest.distance_to(centre) < body.z + BODY_RADIUS + BODY_GAP:
			return true
	return false


## Length of the walk along `route` from `from`.
static func _route_length(from: Vector3, route: PackedVector3Array) -> float:
	var length := 0.0
	var at := _flat(from)
	for point in route:
		length += at.distance_to(_flat(point))
		at = _flat(point)
	return length


## Across the line of a strip the bot stands in; otherwise away from the centre
## of the nearest pending circle.
func _away_from_circles(here: Vector3) -> Vector3:
	for index in _strips.size():
		if not _in_strip(here, _strips[index]):
			continue
		var middle := Vector2.ZERO
		for point in _strips[index]:
			middle += point / _strips[index].size()
		var along := _strips_along[index]
		var across := Vector3(-along.z, 0.0, along.x)
		var side := signf(Vector3(here.x - middle.x, 0.0, here.z - middle.y).dot(across))
		return across * (side if side != 0.0 else 1.0)
	var best := Vector3.BACK
	var nearest := INF
	for circle in _circles:
		var from_centre := Vector3(here.x - circle.x, 0.0, here.z - circle.y)
		if from_centre.length() < nearest and from_centre.length() > 0.05:
			nearest = from_centre.length()
			best = from_centre.normalized()
	return best


## `move` unless it steps from outside into a pending circle: then the bot waits
## at the edge until the blow has landed.
func _keep_out(player: Node3D, move: Vector3) -> Vector3:
	if move.length() < 0.01 or (_circles.is_empty() and _strips.is_empty()):
		return move
	var here := player.global_position
	var ahead := here + _flat(move).normalized() * NO_ENTRY_STEP
	for circle in _circles:
		if _in_circle(ahead, circle) and not _in_circle(here, circle):
			return Vector3.ZERO
	for strip in _strips:
		if _in_strip(ahead, strip) and not _in_strip(here, strip):
			return Vector3.ZERO
	return move


## True when what is left of the creep's windup lets the bot walk up to punching
## distance with MEET_SPARE_SEC to spare, and neither the creep nor the spot the
## bot would punch it from is inside a pending circle.
func _can_meet(player: Node3D, creep: Creep) -> bool:
	# A punch does not break the lunge of a hard creep: it is dodged.
	if creep.is_poised():
		return false
	var to_creep := _flat(creep.global_position - player.global_position)
	var distance := to_creep.length()
	var spot := player.global_position
	if distance > PUNCH_DISTANCE:
		spot = creep.global_position - to_creep / distance * PUNCH_DISTANCE
	if _in_any_circle(creep.global_position) or _in_any_circle(spot):
		return false
	var speed := maxf(Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), 0.1)
	return creep.windup_left() >= maxf(distance - PUNCH_DISTANCE, 0.0) / speed + MEET_SPARE_SEC


## Counts the first answer to a creep's windup.
func _answer(creep: Creep, how: StringName) -> void:
	var id := creep.get_instance_id()
	if _answers.has(id):
		return
	_answers[id] = how
	if how == &"met":
		_met += 1
	else:
		_dodged += 1


## Up to the winding creep and punch it (presses on even frames, as always).
func _meet_creep(frame: int, player: Node3D, arena: Arena, creep: Creep) -> void:
	var to_creep := _flat(creep.global_position - player.global_position)
	var distance := to_creep.length()
	var clear := _clear_line(player, creep)
	_aim(player, to_creep)
	_set_action(&"dash", false)
	_set_action(&"grab", false)
	var move := Vector3.ZERO
	if distance > PUNCH_DISTANCE or not clear:
		move = _keep_out(player, _next_step(player, arena, _route(arena, player.global_position, creep.global_position)))
	_set_move(move)
	_set_action(&"punch", frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3 and clear)


## True when a press of the dash key starts a dash now. A press without a charge
## is held by the player for player/dash_buffer and fires when the charge comes
## back, in whatever direction the bot walks then: pressed through a dodge, it
## sent the bot into the brute it had fled and left no dash for the circle that
## came next (raw seeds 33 and 35, the grabbing bot).
## True when a dash along `along` would end with the bot's centre over a pit (the
## shaft, a chute hatch, a fallen section, the gallery's edge) or within
## DASH_EDGE_MARGIN of its end over one: the hero falls there (rules §2.13 with
## task 41, df33de95: a dash that ends on the floor past a pit carries him over
## it). Its end where a wall of the room stops it short (DASH_WALL_HEIGHT, over
## the pits' low rails; a prop as tall, which the dash passes, is taken for a
## wall too - a rare guess short of its end).
func _dash_falls(player: Node3D, arena: Arena, along: Vector3) -> bool:
	var direction := _flat(along)
	if direction.length() < 0.001:
		return false
	direction = direction.normalized()
	var speed := Tuning.f(&"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"])
	var duration := Tuning.f(&"player/dash_duration", Player.TUNING_DEFAULTS[&"player/dash_duration"])
	var reach := speed * duration
	var from := _flat(player.global_position)
	var up := Vector3.UP * DASH_WALL_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from + up, from + up + direction * (reach + Player.BODY_RADIUS), Layers.WORLD)
	var exclude: Array[RID] = [(player as CollisionObject3D).get_rid()]
	query.exclude = exclude
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var wall: Vector3 = hit["position"]
		reach = maxf(_flat(wall - from).length() - Player.BODY_RADIUS, 0.0)
	var steps := ceili(2.0 * DASH_EDGE_MARGIN / 0.25)
	for i in steps + 1:
		var t := reach - DASH_EDGE_MARGIN + 2.0 * DASH_EDGE_MARGIN * float(i) / steps
		if t >= 0.0 and arena.over_pit(from + direction * t):
			return true
	return false


func _can_dash(player: Node3D) -> bool:
	# The pause after the finisher (rules 2.4a): no dash, and the bot sees it.
	var fists := player.get_node_or_null(^"WeaponMount/Fists") as Fists
	if fists != null and fists.finisher_lock_left() > 0.0:
		return false
	return int(player.call(&"get_dash_charges")) > 0 and not bool(player.call(&"is_dashing"))


## True when nothing of `world` stands between the bot and `target` at the height
## a punch is cast at: the punch and the grab do not reach through it. Standing
## within reach behind the corner of an obstacle and punching the wall held the
## grabbing bot in a room for minutes (the lab, 2·6 of the mirrored `block`: a
## support 1.6 m away round the corner of the middle block).
func _clear_line(player: Node3D, target: Node3D) -> bool:
	var from := Vector3(player.global_position.x, WeaponBase.ATTACK_HEIGHT, player.global_position.z)
	var to := Vector3(target.global_position.x, WeaponBase.ATTACK_HEIGHT, target.global_position.z)
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Which way to walk along a route: towards the farthest of its waypoints the bot
## can walk to in a straight line from where it stands; failing that, towards the
## first one that is not underfoot. A route starts at the middle of a grid cell,
## which may lie behind the bot: heading there first, then along the route found
## from the new spot, rocked the bot on the spot at the corner of a pillar
## (seed 32 played after 31, room 1.2). The straight line is checked with the
## body's radius, and when no waypoint passes, with LINE_RADIUS: the room grows an
## obstacle by a square, so a round body at its corner stands "inside" it.
func _next_step(player: Node3D, arena: Arena, path: PackedVector3Array) -> Vector3:
	for radius: float in [BODY_RADIUS, LINE_RADIUS]:
		var nav := arena.nav.with_radius(radius)
		for index in range(path.size() - 1, -1, -1):
			var step := _flat(path[index] - player.global_position)
			if step.length() > WAYPOINT_SKIP and nav.is_walkable_line(player.global_position, path[index]):
				return step
	for index in path.size():
		var step := _flat(path[index] - player.global_position)
		if step.length() > WAYPOINT_SKIP or index == path.size() - 1:
			return step
	return Vector3.ZERO


func _route(arena: Arena, from: Vector3, to: Vector3) -> PackedVector3Array:
	return arena.nav.with_radius(BODY_RADIUS).find_path(from, to)


func _aim(player: Node3D, direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.length() > 0.01 and player.has_method(&"set_aim_override"):
		player.call(&"set_aim_override", flat.normalized())


## The nearest enemy that is past its spawn mark; with none, the nearest one of
## any kind. A shooter before anybody (D-039): it shoots while it lives and backs
## away slower than the bot. `grabber`: then a creep. Not a support: while anybody else lives it
## keeps 6-9 m away and runs, and chasing it past a brute never ends (seed 1, room
## 1.6). A support that comes within reach is grabbed all the same (_fight).
func _nearest_enemy(player: Node3D, waves: WaveDirector, grabber: bool) -> Node3D:
	# Ranks: 0 a shooter (D-039), 1 a creep for the grab, 2 anybody active, 3 under the
	# spawn mark or a hard creep (rules 2.4).
	# Rules §8ф.3 (task 21): a rank more - the roof's antennas and its open core
	# before anybody else active (the fight ends with them).
	var best: Array[Node3D] = [null, null, null, null, null]
	var best_distance: Array[float] = [INF, INF, INF, INF, INF]
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		# Rules §8т.2: his machine stalled after the room's last wave - no target.
		if enemy is Fused and not (enemy as Fused).powered:
			continue
		# Rules §8яе.2: the Host is no target - his copies are.
		if enemy is Host:
			continue
		# §8ф.3: the core no target while an antenna shields it.
		if enemy is HouseCore and (enemy as HouseCore).shielded():
			continue
		# Rules §8у (task 21): the Brigade is one enemy of the wave, its root the
		# formation's middle with no body - its workers are the targets, the
		# nearest standing one as anybody active.
		if enemy is Brigade:
			for worker in (enemy as Brigade).workers:
				if is_instance_valid(worker) and worker.is_active():
					var near := worker.global_position.distance_squared_to(player.global_position)
					if near < best_distance[3]:
						best_distance[3] = near
						best[3] = worker
			continue
		var distance := enemy.global_position.distance_squared_to(player.global_position)
		var rank := 3
		if enemy.has_method(&"is_active") and not enemy.call(&"is_active"):
			rank = 4
		elif enemy is RoofAntenna or enemy is HouseCore:
			rank = 2
		elif enemy is Creep and (enemy as Creep).is_poised():
			rank = 4
		elif enemy is Shooter or enemy is Fixer:
			rank = 0
		# §8як.9 (question 41, cadf11f): the fused is the workshops' healer, target
		# number one - his aura heals and enrages the room (was §8т.2's «no target,
		# he switches off»: every room with him waited for the wave's timeout).
		elif enemy is Fused:
			rank = 0
		# Rules §8яв.1 (task 24): marked «БРАК», the inspector first - a blow takes the
		# mark off (the loader's ram and the welder's beam it meets as the brute's
		# charge and the shooter's line: theirs are those classes').
		elif enemy is Inspector and Inspector.is_marked(player):
			rank = 0
		elif grabber and enemy is Creep:
			rank = 1
		if distance < best_distance[rank]:
			best_distance[rank] = distance
			best[rank] = enemy
	for found in best:
		if found != null:
			return found
	return null


func _set_move(direction: Vector3) -> void:
	var flat := Vector2(direction.x, direction.z)
	if flat.length() > 0.05:
		flat = flat.normalized()
	else:
		flat = Vector2.ZERO
	# A low threshold: a step that is mostly along one axis still leans to the
	# side it needs, so the bot slides off a corner and does not push into it.
	_set_action(&"move_left", flat.x < -AXIS_PRESS)
	_set_action(&"move_right", flat.x > AXIS_PRESS)
	_set_action(&"move_up", flat.y < -AXIS_PRESS)
	_set_action(&"move_down", flat.y > AXIS_PRESS)


func _set_action(action: StringName, pressed: bool) -> void:
	if pressed:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _release_all() -> void:
	for action in MOVE_ACTIONS + PULSE_ACTIONS:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func _describe_enemies(waves: WaveDirector, player: Node3D) -> String:
	var parts := PackedStringArray()
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		parts.append("%s [%s, %s] at %s (%.1f m from the player, state %s)" % [enemy.name, (enemy.get_script() as Script).resource_path.get_file() if enemy.get_script() != null else "?",
			enemy.get(&"role"), enemy.global_position.snappedf(0.1), enemy.global_position.distance_to(player.global_position), enemy.get(&"state")])
	return "; ".join(parts) if not parts.is_empty() else "none"


func _describe_pickups(director: RunDirector) -> String:
	var parts := PackedStringArray()
	for pickup in director.get_pickups():
		parts.append("%s at %s" % [pickup.module_id, pickup.global_position.snappedf(0.1)])
	return "; ".join(parts) if not parts.is_empty() else "none"


func _describe_doors(arena: Arena) -> String:
	var parts := PackedStringArray()
	for door in arena.get_doors():
		if door.is_open():
			parts.append("%s at %s" % [door.kind, door.global_position.snappedf(0.1)])
	return "; ".join(parts) if not parts.is_empty() else "none open"


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
