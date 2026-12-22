## Task 83.3 (rules §8яяа.3): the Corridor - tier 1's easter, a nod to «Олдбой»'s
## corridor fight: the reference is the angle and the situation, no film's name, man or
## music. The author: «делай естественно».
##   - The place (rooms/side_corridor.gd): about 40 x 3 m of a living floor, seen from the
##     side (corridor_view.gd). The hero walks its line alone - left and right: his depth
##     held on the line (LINE_Z) every tick after him; his blows look left or right
##     (the aim's side by the mouse against him on the screen, the pad's stick or walk).
##   - No dash and no drum: the dash's length 0 while it lasts (a press starts none), the
##     room no fight of the director's (its state CLEARED: the drum's keys off,
##     RunContext.FightPart.update_drum). His fists and the strong strike as ever; the grab (and
##     its throw at a wall) where the game has it on - by default off: a blow's push
##     slams one into the corridor's wall as anywhere.
##   - Tier 1's creeps and brutes (`corridor/brute_share` of them) come as a wall from
##     both ends - `corridor/ahead_share` of them from the way on - every
##     `corridor/spawn_gap` s, `corridor/alive` at once at most, `corridor/total` in all,
##     `corridor/spawn_off` m off him (out of the frame), `corridor/first` at the start
##     ahead. They strike by turns (corridor_queue.gd): `corridor/attackers` at once, the
##     rest wait in line `corridor/wait_gap` m off him, each next `corridor/wait_step` m on.
##     The brute's charge is off in here (no way aside in a corridor): its grab, slam and
##     leap stay.
##   - The goal - the corridor's end: `corridor/finish` m short of its east wall, or its
##     door («Комната») - the win: the exit room with the reward. A death - the exit room
##     with the health of the way in (the part's, run/director/easter.gd).
##   - The music: tier 1's fight (its wave started: MusicDirector).
## The easter part's room script (EasterRooms.ROOMS "room"): begin(part), stop(), back_key.
## Its enemies are the director's waves' (WaveDirector.spawn_at - its count, the drum's
## and the log's), its one wave never clears (clear_gate): the room's end is this one's.
## No class_name: preload("res://run/easter/corridor_room.gd").
extends Node3D

const PLACE := preload("res://rooms/side_corridor.gd")
const QUEUE := preload("res://run/easter/corridor_queue.gd")
const VIEW := preload("res://run/easter/corridor_view.gd")
## The director's easter part that runs it (begin()).
const EASTER := preload("res://run/director/easter.gd")
const NAME_KEY := &"CORRIDOR_NAME"
const HINT_KEY := &"CORRIDOR_HINT"
## The part's kinds: the way on at the end (EasterPart.KIND_OUT), its sign.
const KIND_OUT := &"easter_out"
const OUT_KEY := &"ZONE_EXIT"
## The Tuning modifiers' source while it lasts.
const SOURCE := &"easter_corridor"
## After the hero and the enemies in the tick (their steps done: his line, their turns).
const PRIORITY := 100
## A new enemy no nearer to him than this (m): else the other end, else none now.
const SPAWN_NEAR := 4.0
## Off the end walls (m): where one may stand up.
const END_MARGIN := 0.8
## Its width the enemies stand up over (z, m either side of the line).
const SPREAD_Z := 0.9
const TUNING: Dictionary[StringName, float] = {
	## How many strike at once (the nearest); the rest wait their turn.
	&"corridor/attackers": 2.0,
	## How many stand in the corridor at once at most, how many come in all.
	&"corridor/alive": 8.0,
	&"corridor/total": 30.0,
	## Seconds between two coming in; how many stand ahead at the start.
	&"corridor/spawn_gap": 1.1,
	&"corridor/first": 4.0,
	## The brutes' share of them; the share that comes from the way on (the rest behind).
	&"corridor/brute_share": 0.2,
	&"corridor/ahead_share": 0.6,
	## How far off the hero they stand up (out of the frame), m.
	&"corridor/spawn_off": 11.0,
	## The line of the waiting: the first this far off him, each next this much further (m);
	## their walk to it (m/s).
	&"corridor/wait_gap": 2.6,
	&"corridor/wait_step": 1.1,
	&"corridor/wait_speed": 3.0,
	## The end: this far short of the east wall (m) - the win.
	&"corridor/finish": 1.5,
}
## What is off while it lasts (Tuning SET under SOURCE): the dash (its length 0) and
## the brute's charge (never farther than this off the hero).
const OFF: Dictionary[StringName, float] = {&"player/dash_duration": 0.0, &"brute/charge_min_range": 1000.0}

## The exit room's caption after a death (EasterPart reads it).
var back_key: StringName = &"CORRIDOR_CAPTION_BACK"
var part: EASTER
var d: RunDirector
var hero: Node3D
var queue: QUEUE = QUEUE.new()
var view: VIEW
var _rng := RandomNumberGenerator.new()
var _spawned: int = 0
var _spawn_left: float = 0.0
## The way the hero's blows look: +1 east (the way on), -1 west.
var _side: float = 1.0
var _running: bool = false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	VIEW.register()


func _ready() -> void:
	process_physics_priority = PRIORITY


## Into the Corridor: its place built, the dash and the brute's charge off, the side
## camera, its one wave (the music), the first enemies ahead, the way on at its end.
func begin(easter_part: EASTER) -> void:
	part = easter_part
	d = part.d
	hero = d.ctx.hero
	name = "Corridor"
	register()
	# Its one wave never ends (the music's): no «волна 1/1» in the room line.
	part.build_room(PLACE.make(), NAME_KEY, {EASTER.WAVE_LINE: false})
	for key: StringName in OFF:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, OFF[key])
	_rng.seed = hash([d.run.run_seed, d.run.level, &"corridor"])
	for door in d.ctx.arena.get_doors():
		if not door.entered.is_connected(d.ctx.doors.on_door_entered):
			door.entered.connect(d.ctx.doors.on_door_entered)
		door.open(KIND_OUT, Strings.of(OUT_KEY), Door.KIND_NEXT)
	view = VIEW.new()
	view.name = "SideView"
	add_child(view)
	view.setup(hero, PLACE.SIZE, d.ctx.arena.to_global(Vector3(0.0, 0.0, PLACE.LINE_Z)).z)
	var wave_rng := RandomNumberGenerator.new()
	wave_rng.seed = _rng.seed
	d.ctx.waves.start([WaveDef.new()] as Array[WaveDef], d.ctx.arena, hero, wave_rng)
	d.ctx.waves.clear_gate = func() -> bool: return false
	_running = true
	_side = 1.0
	_spawned = 0
	for index in roundi(tuned(&"corridor/first")):
		_spawn(1, tuned(&"corridor/spawn_off") * (0.6 + 0.25 * index))
	_spawn_left = tuned(&"corridor/spawn_gap")
	Events.caption_requested.emit(Strings.of(HINT_KEY), Events.CAPTION_INFO)


## The Corridor over (won, died or left): its enemies gone, the dash, the charge and
## the aim the hero's own again, the camera its rig's.
func stop() -> void:
	if not _running:
		return
	_running = false
	Tuning.remove_modifiers(SOURCE)
	if is_instance_valid(d) and is_instance_valid(d.ctx.waves):
		queue.release(d.ctx.waves.get_enemies())
		d.ctx.waves.stop()
	var player := hero as Player
	if is_instance_valid(player):
		player.clear_aim_override()
	if is_instance_valid(view):
		view.queue_free()


func _exit_tree() -> void:
	stop()


## True while it runs (begun, not stopped).
func is_running() -> bool:
	return _running


## The side the hero's blows look now (+1 east, -1 west).
func side() -> float:
	return _side


## Turns his blows to `way` (+1 east, -1 west) - a test's, a bot's; the next tick's
## mouse or pad has its say again.
func turn(way: float) -> void:
	_side = 1.0 if way >= 0.0 else -1.0


func _physics_process(delta: float) -> void:
	if not _running or not is_instance_valid(hero):
		return
	_hold_line()
	_aim()
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = maxf(tuned(&"corridor/spawn_gap"), 0.05)
		if d.ctx.waves.alive_count() < roundi(tuned(&"corridor/alive")):
			_spawn(1 if _rng.randf() < tuned(&"corridor/ahead_share") else -1, tuned(&"corridor/spawn_off"))
	queue.tick(hero, d.ctx.waves.get_enemies(), roundi(tuned(&"corridor/attackers")),
		tuned(&"corridor/wait_gap"), tuned(&"corridor/wait_step"), tuned(&"corridor/wait_speed"))
	if _local_x() >= PLACE.finish_x(tuned(&"corridor/finish")):
		part.finish(true)


## His depth on the line: whatever moved him (a push, a body, his walk) - along it alone.
func _hold_line() -> void:
	var line := d.ctx.arena.to_global(Vector3(0.0, 0.0, PLACE.LINE_Z)).z
	if absf(hero.global_position.z - line) > 0.0001:
		hero.global_position.z = line
	var body := hero as CharacterBody3D
	if body != null:
		body.velocity.z = 0.0


## His blows left or right: the pad's stick (else its walk) on the pad; the mouse's
## side of him on the screen; with neither (headless) his walk.
func _aim() -> void:
	var player := hero as Player
	if player == null:
		return
	var way := 0.0
	if player.is_gamepad_mode():
		var stick := Input.get_axis(&"aim_left", &"aim_right")
		way = stick if absf(stick) >= Player.AIM_STICK_MIN else Input.get_axis(&"move_left", &"move_right")
	else:
		var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
		if camera != null and not camera.is_position_behind(player.global_position):
			way = get_viewport().get_mouse_position().x - camera.unproject_position(player.global_position).x
		else:
			way = player.get_move_input().x
	if absf(way) >= Player.AIM_STICK_MIN:
		_side = signf(way)
	player.set_aim_override(Vector3(_side, 0.0, 0.0))


func _local_x() -> float:
	return d.ctx.arena.to_local(hero.global_position).x


## One enemy stands up `off` m ahead (`way` +1) or behind (-1) of the hero, within the
## corridor, no nearer to him than SPAWN_NEAR - else at the other end, else none.
func _spawn(way: int, off: float) -> void:
	if _spawned >= roundi(tuned(&"corridor/total")):
		return
	var from := _local_x()
	var end := PLACE.SIZE.x * 0.5 - END_MARGIN
	for side_way: int in [way, -way]:
		var x := clampf(from + side_way * off, -end, end)
		if absf(x - from) < SPAWN_NEAR:
			continue
		var brute := _rng.randf() < tuned(&"corridor/brute_share")
		var scene: PackedScene = d._enemy_scenes.get(Roles.BRUTE if brute else Roles.CREEP)
		if scene == null:
			return
		var at := d.ctx.arena.to_global(Vector3(x, 0.0, PLACE.LINE_Z + _rng.randf_range(-SPREAD_Z, SPREAD_Z)))
		if d.ctx.waves.spawn_at(scene, at) != null:
			_spawned += 1
		return
