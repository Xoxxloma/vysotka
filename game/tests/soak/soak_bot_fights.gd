## The soak bot of single fights: a build put on a run (soak_build.gd) and one room of a tier fought with it, then another
## build and the same room - many in one process, a line of json each (tools/soak_chambers.gd, `fights=`). One seed is one
## room, one wave, one draw of chances for whatever build stands in it. It keeps a player's pace, not a machine's: the
## constants below, measured off a playtest. The hero takes his blows and never dies of them.
extends "res://tests/soak/soak_bot_chambers.gd"

const BUILD := preload("res://tests/soak/soak_build.gd")
const METER := preload("res://tests/soak/soak_meter.gd")
const LUNGE := preload("res://drum/effects/lunge.gd")
## The drum is fired this long after it is ready, s: a player's shot comes 1-1.5 s after the charge.
const SHOT_LATE := 1.2
## Between two dashes, s: out of a danger the sooner, through an enemy of his own will the later.
const DASH_REST := 3.0
const DASH_OWN := 4.2
## Between two strong strikes, s.
const STRIKE_REST := 4.2
## Blows of the fists a second, by the time each takes at the game's own pace: quicker fists give more of them. A series
## is begun with a whole one saved up, no more than two are.
const FISTS_A_SEC := 1.0
const SERIES := 3.0
## A dash through an enemy is begun from this far, m.
const THROUGH_FROM := 1.4
const THROUGH_TO := 4.5
## The shot's aim is taken this long before it, s, at the enemy nearer than this, m, whose line or pool holds the most.
const AIM_AHEAD := 0.15
const AIM_FROM := 10.0
## With so many up near him the shot waits this much longer, s, for a line, a pool or a ring that holds as many.
const SHOT_WAIT := 1.6
const SHOT_CATCH := 3
const RING_FROM := 5.0
## The chamber that takes one enemy a shot; the one that throws those in its lane.
const ONE_CHAMBER := &"harpoon"
const THROWING := &"lunge"
const ROOM_LIMIT := 240.0
const BOSS_LIMIT := 420.0
## The story and the decrees off: the fight alone is measured.
const QUIET: Dictionary[StringName, float] = {
	&"story/comics": 0.0, &"story/intro": 0.0, &"decree/per_tier": 0.0, &"t3/decrees": 0.0, &"t4/decrees": 0.0,
	&"alarm/force": 0.0, &"run/basement": 0.0}

## The save every fight begins from (a file's path); "" - an empty one.
var meta: String = ""

var _effects: ModuleEffects
var _ready_for: float = 0.0
var _dash_rest: float = 0.0
var _strike_rest: float = 0.0
var _blows: float = 0.0
var _in_series: bool = false
var _strike_held: bool = false
var _through: bool = false
var _holds_shot: bool = false


## Plays each of `jobs` in turn, `done` called with its row.
func play_fights(tree: SceneTree, jobs: Array[Dictionary], done: Callable) -> void:
	_tree = tree
	for key in QUIET:
		Tuning.set_value(key, QUIET[key])
	Events.player_dashed.connect(_on_own_dash)
	Events.strike_struck.connect(_on_own_strike)
	Events.player_swung.connect(_on_own_swing)
	for job in jobs:
		done.call(await _play_job(job))
	Events.player_dashed.disconnect(_on_own_dash)
	Events.strike_struck.disconnect(_on_own_strike)
	Events.player_swung.disconnect(_on_own_swing)


## One fight: {name, seed, at (the tier the build is of), tier (the room's; none - `at`), room (its type), the build's
## sheet or `draw`: a seed the game's choices are drawn by, `psychosis`: what the run has gathered by the room and does not
## go under, `tune`: {knob: value} for it alone}.
func _play_job(job: Dictionary) -> Dictionary:
	var tuned := job.get("tune", {}) as Dictionary
	_tune(tuned)
	_lay_meta()
	var at := _whole(job, "at", 4)
	Tuning.set_value(&"run/start_tier", float(at))
	(load("res://main.gd") as GDScript).set(&"pending_seed", _whole(job, "seed", 1))
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	_tree.root.add_child(scene)
	_tree.current_scene = scene
	await _tree.physics_frame
	var director: RunDirector = scene.get(&"director")
	var drum: DrumController = scene.get(&"drum")
	var kit := BUILD.new(director, drum)
	_lay_build(kit, job)
	var row := job.duplicate()
	row["build"] = Array(kit.taken)
	row["refused"] = Array(kit.refused)
	row["levels"] = drum.drum.level_of(drum.drum.module_at(maxi(drum.drum.shot_chamber(), 0)))
	if kit.refused.is_empty():
		row.merge(await _play_room(scene, director, job, at), true)
	_release_all()
	Engine.time_scale = 1.0
	_tree.paused = false
	scene.queue_free()
	await _tree.process_frame
	await _tree.process_frame
	row["tuned"] = _untune(tuned)
	return row


## The knobs of `given` set for a fight.
static func _tune(given: Dictionary) -> void:
	for key: Variant in given:
		Tuning.set_value(StringName(str(key)), float(str(given[key])))


## The knobs of `given` back to their defaults; what the fight read of each (null - nobody did: no such knob, or none
## asked for it).
static func _untune(given: Dictionary) -> Dictionary:
	var read := {}
	for key: Variant in given:
		var knob := StringName(str(key))
		read[key] = null
		if Tuning.has_key(knob):
			read[key] = Tuning.base(knob, Tuning.default_of(knob))
	if not given.is_empty():
		var quiet: Array[StringName] = []
		quiet.assign(QUIET.keys())
		Tuning.reset_all(quiet)
	return read


## A whole number of a job: json knows no ints.
static func _whole(job: Dictionary, key: String, otherwise: int) -> int:
	return roundi(job.get(key, otherwise) as float)


func _lay_meta() -> void:
	if meta.is_empty():
		MetaStore.new_game()
		return
	DirAccess.copy_absolute(meta, ProjectSettings.globalize_path(MetaStore.file()))
	MetaStore.forget()


func _lay_build(kit: BUILD, job: Dictionary) -> void:
	if not job.has("draw"):
		kit.put_on(job)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_whole(job, "draw", 0), &"soak_draw"])
	kit.draw(StringName(str(job["chamber"])), rng, _whole(job, "augments", 0), _whole(job, "cards_more", 0))


## The room fought to its end or its limit: how it ended and the meter's numbers.
func _play_room(scene: Node, director: RunDirector, job: Dictionary, at: int) -> Dictionary:
	var tier := _whole(job, "tier", at)
	if tier != at:
		director.services.rooms.enter_tier(tier)
	var type := StringName(str(job.get("room", "elite")))
	var number := _room_of(director.plan(), type)
	if number <= 0:
		return {"outcome": "no such room"}
	director.run.room = number
	director.enter_room(true)
	var player: Player = scene.get(&"player")
	var health := player.get_node(^"Health") as Health
	health.never_dies = true
	if job.has("psychosis"):
		(scene.get(&"drum") as DrumController).raise_floor_to(_whole(job, "psychosis", 0))
	_begin_pace()
	_count_anew()
	_across_sides.clear()
	var meter := METER.new()
	meter.open(player)
	var outcome := await _fight_on(scene, director, health, meter, BOSS_LIMIT if type == Tiers.BOSS else ROOM_LIMIT)
	meter.close()
	return meter.record().merged({"outcome": outcome, "place": String(director.room_info().layout), "max_hp": health.max_hp})


func _fight_on(scene: Node, director: RunDirector, health: Health, meter: METER, limit: float) -> String:
	var player: Player = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var drum: DrumController = scene.get(&"drum")
	_effects = scene.get(&"effects")
	var fell := [false]
	var on_fell := func(_boss: Actor) -> void: fell[0] = true
	Events.boss_fell.connect(on_fell, CONNECT_ONE_SHOT)
	var frame := 0
	_director = director
	while director.state == RunDirector.State.FIGHT and meter.seconds < limit and not fell[0]:
		await _tree.physics_frame
		frame += 1
		health.heal(health.max_hp)
		if director.state != RunDirector.State.FIGHT:
			break
		if director.entrance_running():
			_release_all()
			_set_action(&"interact", frame % 12 < 3)
			continue
		var step := TICK * Engine.time_scale
		_fight(frame, step, player, waves, arena, drum)
		meter.tick(step, waves.get_enemies(), _fires(_effects), drum.is_ready())
	if Events.boss_fell.is_connected(on_fell):
		Events.boss_fell.disconnect(on_fell)
	return "done" if fell[0] or director.state != RunDirector.State.FIGHT else "not over"


## The pools of the chamber's fire on the floor.
static func _fires(effects: ModuleEffects) -> Array[Dictionary]:
	var fire := effects.effect_of(METER.FIRE_CHAMBER) if effects != null else null
	if fire == null:
		return []
	return fire.marks().filter(func(mark: Dictionary) -> bool: return mark.get("pool", false))


## The first room of `type` past the tier's first; 0 - its plan has none.
static func _room_of(plan: TierPlan, type: StringName) -> int:
	for number in range(2, plan.size() + 1):
		if plan.type_of(number) == type:
			return number
	return 1 if plan.type_of(1) == type else 0


# --- the pace ---------------------------------------------------------------------------

func _begin_pace() -> void:
	_ready_for = 0.0
	_dash_rest = 0.0
	_strike_rest = 0.0
	_blows = SERIES
	_in_series = false
	_strike_held = false
	_through = false
	_holds_shot = false


func _on_own_dash() -> void:
	_dash_rest = DASH_REST


func _on_own_strike() -> void:
	_strike_rest = STRIKE_REST


func _on_own_swing() -> void:
	_blows -= Tuning.f(&"fists/interval", Fists.TUNING[&"fists/interval"]) / Tuning.default_of(&"fists/interval")


func _fight(frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena, drum: DrumController) -> void:
	_ready_for = _ready_for + step if drum.is_ready() else 0.0
	_dash_rest -= step
	_strike_rest -= step
	_blows = minf(_blows + FISTS_A_SEC * step, SERIES * 2.0)
	_in_series = _blows > 0.0 if _in_series else _blows >= SERIES
	_strike_held = false
	super(frame, step, player, waves, arena, drum)
	_holds_shot = false
	if _ready_for >= SHOT_LATE - AIM_AHEAD:
		var few := _aim_shot(player, waves, drum) < SHOT_CATCH
		_holds_shot = few and _ready_for < SHOT_LATE + SHOT_WAIT
	_dash_through(player, waves, arena)


## A shot down a line or into a circle goes where it takes the most of them, as a player looks for; at a boss - at him.
## How many it would take; with fewer than SHOT_CATCH up, or a chamber that takes one, there is nothing to wait for.
func _aim_shot(player: Node3D, waves: WaveDirector, drum: DrumController) -> int:
	var shoots := AugmentDraw.chamber_of(drum.drum)
	var effect := _effects.effect_of(shoots) if shoots != ModuleDb.NONE else null
	var up: Array[Node3D] = waves.get_enemies().filter(func(body: Node3D) -> bool:
		return body is Actor and (body as Actor).is_active() and body.global_position.distance_to(player.global_position) < AIM_FROM)
	if effect == null or up.size() < 2 or up.any(func(body: Node3D) -> bool: return body is Conductor or body is Brigade):
		return SHOT_CATCH
	var shot := _effects.shot_of(shoots)
	var form := effect.aim_form(shot)
	var pool := METER.FIRE.radius_of(shot) if shoots == METER.FIRE_CHAMBER else 0.0
	if pool <= 0.0 and (form == null or form.kind != ModuleEffect.Form.STRIP):
		var near := up.filter(func(body: Node3D) -> bool: return body.global_position.distance_to(player.global_position) <= RING_FROM).size()
		return near if up.size() >= SHOT_CATCH else SHOT_CATCH
	var most := _aim_at_most(player, up, form, pool, shot if shoots == THROWING else null)
	return most if up.size() >= SHOT_CATCH and shoots != ONE_CHAMBER else SHOT_CATCH


## The hero aims at the one of `up` whose lane of `form`, or pool of `pool` m, holds the most of them, the nearer first;
## with a shot that throws (`thrower`) - the most of them and of the walls it throws them into. How many it holds.
func _aim_at_most(player: Node3D, up: Array[Node3D], form: ModuleEffect.Form, pool: float, thrower: Shot) -> int:
	var best: Node3D = null
	var most := 0
	var caught := 0
	up.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	for body in up:
		if not _clear_line(player, body):
			continue
		var held := up.filter(func(other: Node3D) -> bool:
			return other.global_position.distance_to(body.global_position) <= pool if pool > 0.0 else _in_lane(player, body, other, form))
		var worth := held.size()
		if thrower != null:
			var way := _flat(body.global_position - player.global_position).normalized()
			worth += held.filter(func(other: Node3D) -> bool: return _into_wall(player, other, way, thrower)).size()
		if worth > most:
			most = worth
			caught = held.size()
			best = body
	if best != null:
		_aim(player, best.global_position - player.global_position)
	return caught


## `thrower` flown along `way` throws `other` into a wall: aside of the lane, or along it by a plow - so far as the push
## still comes at the wall's speed.
static func _into_wall(player: Node3D, other: Node3D, way: Vector3, thrower: Shot) -> bool:
	var plow := thrower.shaped(LUNGE.PLOW)
	var off := _flat(other.global_position - player.global_position)
	var aside := off - way * off.dot(way)
	var thrown := way if plow > 0.0 or aside.length() < 0.05 else aside.normalized()
	var speed := plow if plow > 0.0 else thrower.tune(&"module/lunge/lane_knockback", ModuleDb.PRESET_TUNING[&"module/lunge/lane_knockback"])
	var slam := Tuning.f(&"enemy/wall_slam_speed", Enemy.BASE_TUNING[&"enemy/wall_slam_speed"])
	var reach := (speed * speed - slam * slam) / (2.0 * Tuning.f(&"enemy/knockback_friction", Enemy.BASE_TUNING[&"enemy/knockback_friction"]))
	return reach > 0.0 and METER.to_wall(other, thrown, reach + (other as Actor).body_radius) < reach + (other as Actor).body_radius


## `other` stands in the lane of `form` laid from `player` through `body`.
static func _in_lane(player: Node3D, body: Node3D, other: Node3D, form: ModuleEffect.Form) -> bool:
	var way := _flat(body.global_position - player.global_position).normalized()
	var off := _flat(other.global_position - player.global_position)
	var along := off.dot(way)
	return along > 0.0 and along <= form.length + form.ring and (off - way * along).length() <= form.width * 0.5 + (other as Actor).body_radius


## A dash of his own will, through the one he fights: it strikes, leaves him past a crowd and wakes the cards on it.
func _dash_through(player: Node3D, waves: WaveDirector, arena: Arena) -> void:
	if _dash_rest > DASH_REST - DASH_OWN or _meet != null or not _can_dash(player):
		return
	var target := _nearest_enemy(player, waves)
	if target == null or not _circles.is_empty() or not _strips.is_empty():
		return
	var way := _flat(target.global_position - player.global_position)
	if way.length() < THROUGH_FROM or way.length() > THROUGH_TO or not _clear_line(player, target) or _dash_falls(player, arena, way):
		return
	_set_move(way)
	_through = true
	_set_action(&"dash", true)
	_through = false


## The pace over every press the fight asks for.
func _set_action(action: StringName, pressed: bool) -> void:
	var wanted := pressed
	if action == &"grab":
		_strike_held = pressed and not _in_pace(action)
	elif action == &"punch" and _strike_held:
		# The strike is ready and kept: the fists go on instead of it.
		wanted = true
		_strike_held = false
	super(action, wanted and _in_pace(action))


func _in_pace(action: StringName) -> bool:
	match action:
		&"drum_fire":
			# With the drum uncharged it is the way back or the last shot gone on with.
			return _ready_for <= 0.0 or (_ready_for >= SHOT_LATE and not _holds_shot)
		&"dash":
			return _dash_rest <= 0.0 or _through
		&"grab":
			return _strike_rest <= 0.0
		&"punch":
			return _in_series
	return true
