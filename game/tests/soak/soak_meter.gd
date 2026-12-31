## What a fight of the soak bot's was made of: the seconds, the damage by what dealt it and what the hero took, the shots
## and the blows, how long the enemies stood in the chamber's fire and went slowed. It hears the game's bus and samples
## each tick (tick()). No class_name: preload("res://tests/soak/soak_meter.gd").
extends RefCounted

const FIRE := preload("res://drum/effects/arson.gd")
const FIRE_CHAMBER := &"arson"
const HUNDREDTHS := preload("res://core/hundredths.gd")
const TALLY := preload("res://run/run_log_tally.gd")
## The walls round a body are looked for this far, m, along so many rays.
const WALL_FAR := 8.0
const WALL_RAYS := 16
## Those so near the hero at a shot, m, and the seconds a wall's blow on one of them is told by that shot.
const NEAR := 3.0
const SLAM_WITHIN := 0.7

var seconds: float = 0.0
## The blows that landed on the enemies and what they took of the health they met.
var tally := TALLY.new()
var taken: float = 0.0
var counts: Dictionary[String, int] = {
	"shots": 0, "dashes": 0, "strikes": 0, "swings": 0, "fist_hits": 0, "crits": 0, "shot_crits": 0, "slams": 0, "kills": 0, "hurts": 0}
var shot_times: Array[float] = []
## The chamber's blows each shot landed (up to the next one's), the seconds the drum stood charged, those with nobody up
## and what the blows would have dealt past the health they met.
var shot_hits: Array[int] = []
var charged: float = 0.0
var alone: float = 0.0
var past: float = 0.0
## The nearest wall at each shot, m: to the hero, to each the shot struck.
var hero_walls: Array[float] = []
var struck_walls: Array[float] = []
## Each near him at a shot: [the metres from its side to the wall behind it, away from him; how it takes a push; a wall's
## blow within SLAM_WITHIN: 1, a body's: 2, none: 0].
var behind: Array[Array] = []
## The psychosis the fight began with, all it brought, its peak; its breakdowns.
var psychosis: Dictionary[String, float] = {"start": -1.0, "added": 0.0, "peak": 0.0, "breaks": 0.0}
## Seconds the bodies up were in all, of them slowed, in a pool of the chamber's fire, burning on; a boss's apart.
var bodies: Dictionary[String, float] = {"up": 0.0, "slowed": 0.0, "pool": 0.0, "burning": 0.0}
var boss: Dictionary[String, float] = {"up": 0.0, "slowed": 0.0, "pool": 0.0, "burning": 0.0}

var _hp: Dictionary[int, float] = {}
var _brigade: Brigade
var _loop: PsychosisLoop
var _psychosis: float = 0.0
var _swing_tick: int = -1
var _chamber: StringName = &""
var _hero: Node3D
## Those up at the last tick; the wall by each of them at the last shot, by its id.
var _up: Array[Node3D] = []
var _walls: Dictionary[int, float] = {}
## The rows of `behind` of the last shot, by the body's id.
var _behind: Dictionary[int, Array] = {}


func open(hero: Node3D) -> void:
	_hero = hero
	_loop = PsychosisLoop.of(hero.get_tree())
	if _loop != null:
		_loop.breakdown_started.connect(_on_breakdown)
	Events.psychosis_changed.connect(_on_psychosis)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_count.bind("dashes"))
	Events.strike_struck.connect(_count.bind("strikes"))
	Events.drum_fired.connect(_on_drum_fired)
	Events.wall_slammed.connect(_on_wall_slammed)


func close() -> void:
	if is_instance_valid(_loop):
		_loop.breakdown_started.disconnect(_on_breakdown)
	Events.psychosis_changed.disconnect(_on_psychosis)
	Events.enemy_hit.disconnect(_on_enemy_hit)
	Events.enemy_died.disconnect(_on_enemy_died)
	Events.player_hit.disconnect(_on_player_hit)
	Events.player_dashed.disconnect(_count.bind("dashes"))
	Events.strike_struck.disconnect(_count.bind("strikes"))
	Events.drum_fired.disconnect(_on_drum_fired)
	Events.wall_slammed.disconnect(_on_wall_slammed)


## A step of the fight, its enemies `up`; `fires` - the pools of the chamber's fire now ({at, radius}); `ready` - the drum
## is charged.
func tick(step: float, up: Array[Node3D], fires: Array[Dictionary], ready: bool) -> void:
	seconds += step
	charged += step if ready else 0.0
	alone += step if up.is_empty() else 0.0
	_up = up
	for body in up:
		var enemy := body as Actor
		if enemy == null:
			continue
		if enemy is Brigade:
			_watch(enemy as Brigade)
			continue
		if enemy.health != null:
			_hp[enemy.get_instance_id()] = enemy.health.hp
		if not enemy.is_active():
			continue
		var row := boss if enemy is Conductor or enemy is OrchestraSection or enemy is Boss or enemy is Kadrovik else bodies
		_sample(row, enemy, step, fires)
	if is_instance_valid(_brigade):
		for worker in _brigade.workers:
			if is_instance_valid(worker) and worker.is_active():
				_sample(boss, worker, step, fires)


func record() -> Dictionary:
	var dealt := {}
	var blows := {}
	for row in tally.rows():
		var what := "%s/%s" % [row.kind, row.tag if row.tag != &"" else &"fist"]
		dealt[what] = HUNDREDTHS.of((dealt.get(what, 0.0) as float) + row.damage)
		blows[what] = (blows.get(what, 0) as int) + row.hits
	# The same damage by whose it was, as the run's log writes it for a player.
	var build := {}
	tally.write_to(build)
	return {"sec": HUNDREDTHS.of(seconds), "taken": HUNDREDTHS.of(taken), "dealt": dealt, "blows": blows, "build": build, "counts": counts, "shot_times": shot_times.map(HUNDREDTHS.of),
		"shot_hits": shot_hits, "charged": HUNDREDTHS.of(charged), "alone": HUNDREDTHS.of(alone), "past": HUNDREDTHS.of(past),
		"hero_walls": hero_walls.map(HUNDREDTHS.of), "struck_walls": struck_walls.map(HUNDREDTHS.of), "behind": behind, "psychosis": psychosis,
		"bodies": bodies, "boss": boss}


func _sample(row: Dictionary[String, float], enemy: Actor, step: float, fires: Array[Dictionary]) -> void:
	row["up"] += step
	if enemy is Enemy and (enemy as Enemy).is_slowed():
		row["slowed"] += step
	if FIRE.burns(enemy, FIRE_CHAMBER):
		row["burning"] += step
	for fire in fires:
		var at: Vector3 = fire["at"]
		if Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z).length() <= (fire["radius"] as float):
			row["pool"] += step
			return


## The Brigade's workers hand their blows to its one bar: what the bar lost is what was dealt.
func _watch(brigade: Brigade) -> void:
	if _brigade == brigade:
		return
	_brigade = brigade
	brigade.health.damaged.connect(func(hit: HitInfo) -> void: _add(hit, hit.amount))


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.crit:
		counts["crits"] += 1
	if hit.shot_crit > 1.0:
		counts["shot_crits"] += 1
	if hit.kind == HitInfo.KIND_MELEE and hit.tag != HitInfo.TAG_STRIKE and not hit.second_hand:
		counts["fist_hits"] += 1
		if Engine.get_physics_frames() != _swing_tick:
			_swing_tick = Engine.get_physics_frames()
			counts["swings"] += 1
	if hit.kind == HitInfo.KIND_DRUM and hit.tag == _chamber and _walls.has(enemy.get_instance_id()):
		struck_walls.append(_walls[enemy.get_instance_id()])
		_walls.erase(enemy.get_instance_id())
	if enemy is BrigadeWorker or enemy.health == null:
		return
	# Of the last blow only what was left to take.
	var id := enemy.get_instance_id()
	var left := enemy.health.hp
	var useful := hit.amount if left > 0.0 else minf(hit.amount, _hp.get(id, enemy.health.max_hp) as float)
	past += hit.amount - useful
	_add(hit, useful)
	_hp[id] = left


func _add(hit: HitInfo, amount: float) -> void:
	tally.add(hit, amount)
	if hit.kind == HitInfo.KIND_DRUM and hit.tag == _chamber and not shot_hits.is_empty():
		shot_hits[-1] += 1


func _on_enemy_died(enemy: Actor, _hit: HitInfo) -> void:
	_hp.erase(enemy.get_instance_id())
	counts["kills"] += 1


func _on_player_hit(hit: HitInfo) -> void:
	taken += hit.amount
	counts["hurts"] += 1


func _on_drum_fired(result: ShotResult) -> void:
	if result.outcome == Drum.OUT_MODULE:
		counts["shots"] += 1
		shot_times.append(seconds)
		shot_hits.append(0)
		_chamber = result.module
		hero_walls.append(_nearest_wall(_hero))
		_walls.clear()
		_behind.clear()
		for body in _up:
			if is_instance_valid(body) and body.is_inside_tree():
				_walls[body.get_instance_id()] = _nearest_wall(body)
				_look_behind(body as Enemy)


func _look_behind(enemy: Enemy) -> void:
	if enemy == null or not enemy.is_active():
		return
	var away := enemy.global_position - _hero.global_position
	away.y = 0.0
	if away.length() < 0.05 or away.length() > NEAR:
		return
	var row := [HUNDREDTHS.of(to_wall(enemy, away.normalized(), WALL_FAR) - enemy.body_radius), HUNDREDTHS.of(enemy.push_scale()), 0]
	behind.append(row)
	_behind[enemy.get_instance_id()] = row


func _on_wall_slammed(enemy: Actor, hit: HitInfo) -> void:
	counts["slams"] += 1
	if not shot_times.is_empty() and seconds - shot_times[-1] <= SLAM_WITHIN and _behind.has(enemy.get_instance_id()):
		_behind[enemy.get_instance_id()][2] = 1 if hit.tag == &"wall" else 2


static func _nearest_wall(body: Node3D) -> float:
	var nearest := WALL_FAR
	for ray in WALL_RAYS:
		nearest = minf(nearest, to_wall(body, Vector3.FORWARD.rotated(Vector3.UP, TAU * ray / WALL_RAYS), WALL_FAR))
	return nearest


## The metres from `body` to a wall along `way`; `far` - none nearer.
static func to_wall(body: Node3D, way: Vector3, far: float) -> float:
	var from := Vector3(body.global_position.x, WeaponBase.ATTACK_HEIGHT, body.global_position.z)
	var met := body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * far, Layers.WORLD))
	return far if met.is_empty() else from.distance_to(met["position"] as Vector3)


func _on_psychosis(total: float, _base: float, _accumulated: float) -> void:
	if psychosis["start"] < 0.0:
		psychosis["start"] = total
	else:
		psychosis["added"] += maxf(total - _psychosis, 0.0)
	psychosis["peak"] = maxf(psychosis["peak"], total)
	_psychosis = total


func _on_breakdown() -> void:
	psychosis["breaks"] += 1.0


func _count(what: String) -> void:
	counts[what] += 1
