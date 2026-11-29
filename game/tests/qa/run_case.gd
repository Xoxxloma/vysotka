## Base of the run acceptance tests (QA, stages 2 and 3). Runs the real
## res://main.tscn with a given seed and can play it through: enemies are killed
## through their Health as soon as they are active, implants are taken with the
## choose_1 key.
extends "res://tests/qa/stage1_case.gd"

const RUN_SCENE := "res://main.tscn"
const MAIN_SCRIPT := "res://main.gd"
const DESIGN_SOURCE := &"qa:design"
## The switch of the three assembled levels (stage 9). RunState reads it when the
## run starts; spelled here because the suites were pinned before the key appeared.
const LEVELS_KEY := &"run/levels"
## Game ticks one floor may take in a played-through run before it counts as hung.
const FLOOR_TICK_LIMIT := 3600

var director: RunDirector
var waves: WaveDirector
var overlay: RunOverlay


func scene_path() -> String:
	return RUN_SCENE


## Which design of a floor the suite is about. False: the first one, one arena per
## floor with waves and the hunt (stages 2-6). True: the big floor of four halls.
## The suite must not depend on the default of run/big_floors.
func big_floors() -> bool:
	return false


## True: the run is the three assembled levels with exits (stage 9). False: the
## run of generated floors that are cleared, which stages 2-8 are about.
## The suite must not depend on the default of run/levels.
func levels() -> bool:
	return false


## The run reads run/levels and run/big_floors when it starts, so the switches are
## set before the scene loads. They stay for R and N; cleanup() removes every modifier.
func prepare() -> void:
	Tuning.add_modifier(DESIGN_SOURCE, LEVELS_KEY, Tuning.Op.SET, 1.0 if levels() else 0.0)
	Tuning.add_modifier(DESIGN_SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 1.0 if big_floors() else 0.0)


## Starts the run scene with this seed, the way a restart does.
func start_run(run_seed: int) -> bool:
	set_pending_seed(run_seed)
	return await start_game()


func set_pending_seed(run_seed: int) -> void:
	(load(MAIN_SCRIPT) as GDScript).set(&"pending_seed", run_seed)


func bind() -> bool:
	if not super.bind():
		return false
	director = _first_child_of_type(main, "RunDirector") as RunDirector
	waves = _first_child_of_type(main, "WaveDirector") as WaveDirector
	overlay = _first_child_of_type(main, "RunOverlay") as RunOverlay
	if director == null or waves == null or overlay == null:
		failures.append("run scene is missing the run director, the wave director or the overlay")
		return false
	return true


func cleanup() -> void:
	set_pending_seed(0)
	director = null
	waves = null
	overlay = null
	super.cleanup()


# --- what the player sees --------------------------------------------------------
# The only place that knows how the run UI is built.

func floor_text() -> String:
	return overlay.hud.get_floor_text()


func choice_open() -> bool:
	return overlay.choice.is_open()


func end_screen_open() -> bool:
	return overlay.end_screen.is_open()


func end_screen_text() -> String:
	return overlay.end_screen.get_text()


## The value shown next to a caption on the end screen ("Этаж", "Убил", "Сид забега"), or "".
func end_screen_stat(caption: String) -> String:
	var lines := end_screen_text().split("\n")
	var index := lines.find(caption)
	if index < 0 or index + 1 >= lines.size():
		return ""
	return lines[index + 1]


## Pips of the game HUD: x = filled, y = total.
func hud_health() -> Vector2i:
	var bar := overlay.hud.get_health_bar()
	return Vector2i(bar.current, bar.maximum)


func hud_ammo() -> Vector2i:
	var bar := overlay.hud.get_ammo_bar()
	return Vector2i(bar.current, bar.maximum)


## Enemies of the current floor that still exist.
func enemies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_enemies():
		if is_instance_valid(node) and node is Enemy:
			out.append(node)
	return out


func kill(enemy: Enemy) -> bool:
	return enemy.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))


## "Raider", "Shooter", ... for an enemy node.
func kind_of(enemy: Node) -> String:
	var script := enemy.get_script() as Script
	return String(script.get_global_name()) if script != null else enemy.get_class()


## Plays the current floor to its end without touching the player: every enemy is
## killed in the tick it becomes active. Returns what the floor was made of:
##   {number, room, budget, obstacles, player_spawn, waves: [[ "Kind@x,z", ... ], ...], kills, spawn_problems}
## Ends when the director leaves FIGHT; a floor that outlives the tick limit is a failure.
func play_floor() -> Dictionary:
	var plan := director.run.current()
	var record := {
		"number": plan.number,
		"room": plan.describe(),
		"budget": plan.budget,
		"obstacles": var_to_str(arena.layout.obstacles),
		"player_spawn": _point_text(player.global_position),
		"waves": [],
		"kills": 0,
		"spawn_problems": [],
	}
	var seen: Dictionary[int, bool] = {}
	var wave_seen := -1
	for tick in FLOOR_TICK_LIMIT:
		if director.state != RunDirector.State.FIGHT:
			return record
		if waves.wave_index != wave_seen:
			wave_seen = waves.wave_index
			var spawned: Array[String] = []
			for enemy in enemies():
				if not seen.has(enemy.get_instance_id()):
					seen[enemy.get_instance_id()] = true
					spawned.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
					var problem := _spawn_problem(enemy)
					if problem != "":
						record["spawn_problems"].append("%s at %s: %s" % [kind_of(enemy), _point_text(enemy.global_position), problem])
			record["waves"].append(spawned)
		for enemy in enemies():
			if enemy.is_active() and kill(enemy):
				record["kills"] += 1
		await physics_frames(1)
	failures.append("floor %d did not end in %d ticks (state %s, wave %d/%d, alive %d)" % [
		plan.number, FLOOR_TICK_LIMIT, director.state, waves.wave_index + 1, waves.wave_count, waves.alive_count(),
	])
	return record


## What is wrong with the place an enemy appeared at, or "" when it is fine:
## inside the room, clear of obstacles and not on top of the player.
func _spawn_problem(enemy: Enemy) -> String:
	var local := arena.to_local(enemy.global_position)
	var point := Vector2(local.x, local.z)
	if not arena.layout.bounds().has_point(point):
		return "outside the room"
	if not arena.layout.is_free(point, enemy.body_radius - WALL_SLACK):
		return "inside a wall or an obstacle"
	var gap := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z).length()
	# Rule 18 is about spawn points; enemies are spread around a point by wave/spawn_spread.
	var least := Tuning.f(&"wave/min_spawn_distance", 0.0) - 2.0 * Tuning.f(&"wave/spawn_spread", 0.0)
	if gap < least:
		return "%.2f m from the player, closer than %.2f" % [gap, least]
	return ""


## The ids on offer, in the order the overlay shows them.
func offer_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for implant in director.current_offer():
		out.append(implant.id)
	return out


## Takes the first implant with the choose_1 key and waits for the next floor.
func take_first_implant() -> bool:
	await tap(&"choose_1")
	for i in 30:
		if director.state == RunDirector.State.FIGHT:
			return true
		await physics_frames(1)
	failures.append("choose_1 did not start the next floor (state %s)" % director.state)
	return false


func _point_text(point: Vector3) -> String:
	return "%.2f,%.2f" % [point.x, point.z]
