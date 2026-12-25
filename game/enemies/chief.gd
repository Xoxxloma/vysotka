## «Начальник отдела»: a big Nomenklatura man in tier 3's elite room before the middle rest, on his own chief/* knobs
## (never elite). Chains of moves with no pause (slam, chief_moves.gd), each ending in his pinball and a dizzy window;
## by health he calls «Отдел» clerks and speeds up; CHIEF_* lines, those without text unsaid; his bar is CHIEF_BAR.
class_name ChiefOfDepartment
extends Nomenklatura

const ROLE_C := &"chief"
## Its traits (Traits): what the rules of the fight read of its body.
const TRAITS: Array[StringName] = [Traits.DAZE_PROOF, Traits.STANDS_FIRM]
const TUNING_C: Dictionary[StringName, float] = {
	&"chief/hp": 1500.0,
	&"chief/scale": 1.35,
	&"chief/speed": 6.5,
	# The pinball.
	&"chief/spin": 0.4,
	&"chief/aim_track": 0.25,
	&"chief/roll_speed": 26.0,
	&"chief/leg_max": 30.0,
	&"chief/bounce_from": 0.0,
	&"chief/bounces_min": 3.0,
	&"chief/bounces_max": 7.0,
	&"chief/ram_damage": 50.0,
	&"chief/ram_knock": 6.0,
	&"chief/dizzy": 1.2,
	# «Кулаком по столу».
	&"chief/slam_windup": 0.45,
	&"chief/slam_radius": 3.0,
	&"chief/slam_damage": 40.0,
	&"chief/slam_knock": 7.0,
	# «Папки веером» (the fan follows the hero till chief/folder_lock before the throw).
	&"chief/folder_warn": 0.4,
	&"chief/folder_lock": 0.15,
	&"chief/folder_lead": 1.0,
	&"chief/folder_gap": 0.25,
	&"chief/folder_volleys": 3.0,
	&"chief/folder_count": 7.0,
	&"chief/folder_arc": 70.0,
	&"chief/folder_speed": 21.0,
	&"chief/folder_damage": 16.0,
	# «Выговор».
	&"chief/reprimand_windup": 0.38,
	&"chief/reprimand_track": 0.22,
	&"chief/reprimand_length": 7.0,
	&"chief/reprimand_sec": 0.22,
	&"chief/reprimand_reach": 2.8,
	&"chief/reprimand_width": 2.0,
	&"chief/reprimand_damage": 35.0,
	# «Стопка дел».
	&"chief/stack_count": 4.0,
	&"chief/stack_gap": 0.22,
	&"chief/stack_warn": 0.75,
	&"chief/stack_lead": 1.0,
	&"chief/stack_radius": 1.5,
	&"chief/stack_damage": 22.0,
	# The chains.
	&"chief/chain_min": 2.0,
	&"chief/chain_max": 4.0,
	&"chief/link": 0.1,
	&"chief/rest": 0.6,
	&"chief/rest_late": 0.25,
	&"chief/call_from": 0.6,
	&"chief/call_after": 1.5,
	&"chief/call_sec": 12.0,
	## Clerks per call.
	&"chief/call_count": 2.0,
	&"chief/late_from": 0.3,
	&"chief/intro_sec": 3.5,
	&"chief/say_gap": 8.0,
	&"chief/line_sec": 2.0,
	&"chief/fall_sec": 3.0,
}
## Its knobs' traits (Knob): his health grows as his tier's boss's (§8яю.2).
const KNOB_TRAITS_C: Dictionary[StringName, StringName] = {&"chief/hp": Knob.BOSS_HP}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_C: Array[StringName] = [
	&"chief/folder_damage",
	&"chief/ram_damage",
	&"chief/reprimand_damage",
	&"chief/slam_damage",
	&"chief/stack_damage",
]
## His chair's and his body's keys (the Nomenklatura's, the loader's) read as his own.
const CHIEF_MAP: Dictionary[StringName, StringName] = {
	&"nomen/hp": &"chief/hp",
	&"nomen/speed": &"chief/speed",
	&"nomen/spin": &"chief/spin",
	&"loader/aim_track": &"chief/aim_track",
	&"nomen/roll_speed": &"chief/roll_speed",
	&"nomen/leg_max": &"chief/leg_max",
	&"nomen/bounce_from": &"chief/bounce_from",
	&"nomen/damage": &"chief/ram_damage",
	&"nomen/knock": &"chief/ram_knock",
	&"nomen/open": &"chief/dizzy",
	&"nomen/skid": &"chief/dizzy",
	&"nomen/spin_windup": &"chief/slam_windup",
	&"nomen/spin_reach": &"chief/slam_radius",
	&"nomen/spin_damage": &"chief/slam_damage",
	&"nomen/spin_knock": &"chief/slam_knock",
	&"loader/lift_length": &"chief/reprimand_reach",
	&"loader/lift_width": &"chief/reprimand_width",
	&"loader/lift_damage": &"chief/reprimand_damage",
}
## His hands' and his desk's sounds, the rest his chair's (the Nomenklatura's); his chair spins up sooner than theirs.
const CHIEF_SOUNDS: Dictionary[StringName, StringName] = {
	&"nomen_spin_windup": &"chief_spin_windup",
	&"nomen_slam_windup": &"chief_slam_windup",
	&"brute_slam": &"chief_slam",
	&"brute_grab": &"chief_seize",
	&"loader_drop": &"chief_throw",
}
## His moves a chain draws from (chief/link between them), then PINBALL. A move that cannot be now (SLAM: the hero
## out of the slam's circle; REPRIMAND: no line for the dash, nearer than SHORTEST_REPRIMAND or further than its
## dash) is not drawn; none can - his pinball comes.
const SLAM := &"slam"
const FOLDERS := &"folders"
const REPRIMAND := &"reprimand"
const STACK := &"stack"
const PINBALL := &"pinball"
const ATTACKS: Array[StringName] = [SLAM, FOLDERS, REPRIMAND, STACK]
## A chain's step to be drawn when it comes.
const ANY := &"any"
const MOVES := preload("res://enemies/chief_moves.gd")
const SPEECH := preload("res://art/speech_label.gd")
## «Выговор» not nearer than this (m): up close the chain goes on.
const SHORTEST_REPRIMAND := 1.5
const BAR := &"CHIEF_BAR"
const DEPARTMENT_SCENE_PATH := "res://enemies/department.tscn"
## Where his line hangs over the floor (metres, his body's scale 1) and how it looks.
const HEAD := 2.4
const LINE_OVER := 1.0
const COLOR_LINE := Color(0.92, 0.93, 0.95)
## His draws' seed while the run has given him none (seed_with): never the clock or the
## instance, so a run and a test replay.
const DEFAULT_SEED := 7103
## His clerks come round him this far when the room has no ways in (a test).
const CALL_RING := 4.0

## Lines said (tests, the record), clerks' calls made.
var lines: Array[StringName] = []
var calls: int = 0
var _line: Label3D
var _line_left: float = 0.0
var _intro_left: float = -1.0
var _gap_left: float = 0.0
var _call_from_on: bool = false
var _late_on: bool = false
var _call_in: float = -1.0
var _call_clock: float = 0.0
var _rng := RandomNumberGenerator.new()
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
## His moves (folders, reprimand, the stars); the chain's steps left; this series' bounces; his window's rest due
## as the chain ends.
var moves: MOVES
var _chain: Array[StringName] = []
var _series_bounces: int = 0
var _rest_due: bool = false
## Records (tests): the chains begun (their names), the steps begun.
var chains: Array[StringName] = []
var steps: Array[StringName] = []


func _init() -> void:
	super()
	role = ROLE_C
	traits.append_array(TRAITS)


func _ready() -> void:
	super._ready()
	_rng.seed = DEFAULT_SEED
	_line = SPEECH.make(0.0)
	_line.name = "ChiefLine"
	_line.modulate = COLOR_LINE
	_line.top_level = true
	add_child(_line)
	# §8яд, §8н.6: a warm-up's build under the floor is no fight - no big bar from it, nor its going.
	_bar_told = is_inside_tree() and not EnemyWarmup.is_warmup(self)
	moves = MOVES.new(self)
	moves.warm()
	health.damaged.connect(_on_chief_damaged)
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func deals(key: StringName) -> bool:
	return DEALT_C.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = super._tuning()
	all.merge(TUNING_C, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = NOMEN_MAP.get(key, key)
	own = CHIEF_MAP.get(own, own)
	if own == &"nomen/bounces":
		return float(_series_bounces) if _series_bounces > 0 else super.tune(&"chief/bounces_max")
	return super.tune(own)


func _own_sound(id: StringName) -> StringName:
	return CHIEF_SOUNDS.get(id, super._own_sound(id))


func grown_scale() -> float:
	return tune(&"chief/scale")


## His numbers are his own: never an elite.
func make_elite() -> void:
	pass


## His health's share.
func share() -> float:
	return health.hp / maxf(health.max_hp, 1.0) if health != null else 0.0


## His line now ("" none).
func line_text() -> String:
	return _line.text if _line != null and _line.visible else ""


func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	_tick_line(step)
	_gap_left = maxf(_gap_left - step, 0.0)
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - step, 0.0)
	# His calls count here past his intro: a stun (the blow that took him to the call share stuns him) never
	# holds them; his phase line has its full chief/call_after before his clerks.
	if _intro_left == 0.0 and _spawn_left <= 0.0 and health != null and not health.is_dead() and has_live_target():
		_tick_calls(step)
	if moves != null:
		moves.tick_dizzy(step, is_open() and health != null and not health.is_dead())
		moves.tick_stacks(step, health != null and not health.is_dead())
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if not has_live_target():
		super._tick(delta)
		return
	if _intro_left < 0.0:
		_intro_left = tune(&"chief/intro_sec")
		_say_one("CHIEF_INTRO_%d", _intro_left, true)
	if _intro_left > 0.0:
		stop()
		face(direction_to_target())
		return
	if moves != null and moves.busy():
		moves.tick(delta)
		return
	super._tick(delta)


## The next step of his chain (a new chain when it is over), steps following with no rest (chief/link), each
## drawn as it comes.
func _choose() -> bool:
	if _chain.is_empty():
		_chain = _new_chain()
	while not _chain.is_empty():
		var step: StringName = _chain.pop_front()
		if step == ANY:
			step = _draw_step()
		if _begin_step(step):
			steps.append(step)
			return true
	return false


## His draws (his chains, moves, bounces, lines) by the run's seed (RunDirector, as
## he comes): the same seed, the same fight.
func seed_with(value: int) -> void:
	_rng.seed = value


## His next chain set by hand (tests, a probe): `chain`'s steps, then his own draws.
func plan_chain(chain: Array[StringName]) -> void:
	_chain.assign(chain)


## chief/chain_min to chief/chain_max moves drawn as they come, then his pinball.
func _new_chain() -> Array[StringName]:
	var length := _rng.randi_range(roundi(tune(&"chief/chain_min")), maxi(roundi(tune(&"chief/chain_max")), roundi(tune(&"chief/chain_min"))))
	chains.append(&"random")
	var out: Array[StringName] = []
	for i in maxi(length, 0):
		out.append(ANY)
	out.append(PINBALL)
	return out


## One of his moves that can be now, not the last one again; none - his pinball.
func _draw_step() -> StringName:
	var last: StringName = steps.back() if not steps.is_empty() else &""
	var can: Array[StringName] = []
	for move in ATTACKS:
		if move != last and _can(move):
			can.append(move)
	if can.is_empty():
		return PINBALL
	return can[_rng.randi_range(0, can.size() - 1)]


func _can(move: StringName) -> bool:
	match move:
		SLAM:
			return distance_to_target() <= _slam_reach()
		REPRIMAND:
			var distance := distance_to_target()
			return distance >= SHORTEST_REPRIMAND and distance <= tune(&"chief/reprimand_length") + body_radius and has_clear_line(target.global_position)
	return true


## The slam reaches him: his circle (its radius ×his scale), a little short of its edge.
func _slam_reach() -> float:
	return _zone(&"brute/slam_radius") * 0.9


func _begin_step(step: StringName) -> bool:
	match step:
		SLAM:
			if distance_to_target() > _slam_reach():
				return false
			_enter(State.TELEGRAPH)
			_say_one("CHIEF_SLAM_%d", tune(&"chief/line_sec"), false)
		FOLDERS:
			moves.begin_folders()
			_say_one("CHIEF_FOLDERS_%d", tune(&"chief/line_sec"), false)
		REPRIMAND:
			if distance_to_target() < SHORTEST_REPRIMAND or not has_clear_line(target.global_position):
				return false
			moves.begin_reprimand()
			_say_one("CHIEF_REPRIMAND_%d", tune(&"chief/line_sec"), false)
		STACK:
			moves.begin_stack()
		PINBALL:
			_enter(State.CHARGE_WINDUP)
		_:
			return false
	return true


## «Выговор»'s end (chief_moves.gd): the loader's lift on the hero in its reach
## along `along` - thrown behind him; none - his hands close on air. True when caught.
func reprimand_seize(along: Vector3) -> bool:
	_grab_direction = along
	_lift_from = Flat.of(global_position)
	_toss_at = Vector3.INF
	if _seize():
		_enter(State.GRAB_HOLD)
		return true
	_enter(State.RECOVERY)
	return false


func _enter(next: State) -> void:
	var was := state
	if next == State.CHARGE:
		_series_bounces = _rng.randi_range(roundi(tune(&"chief/bounces_min")), roundi(tune(&"chief/bounces_max")))
		_rest_due = true
	super._enter(next)
	if next == State.RECOVERY and not _chain.is_empty():
		_state_left = tune(&"chief/link")
	elif next == State.CHASE and was != State.CHASE:
		if not _chain.is_empty():
			_rest_left = tune(&"chief/link")
		elif _rest_due:
			_rest_due = false
			_rest_left = tune(&"chief/rest_late") if _late_on else tune(&"chief/rest")


## The series stood short (a corner, the open floor, held): the same window as after its last bounce.
func _stand(here: Vector3) -> void:
	rams_stood += 1
	DustCloud.puff(here, get_parent())
	Events.sfx.emit(_own_sound(&"loader_crash"), here)
	stop()
	_enter(State.IDLE)
	_stun_open()


## His pinball rolls past the room's hazards untouched: they stood in every series' way, and the panel's shock
## (every enemy's death) killed him from full health in one pass.
func _hazard_met() -> bool:
	return false


## A stun drops a move begun.
func _interrupt() -> void:
	if moves != null:
		moves.cancel()
	super._interrupt()


## The stars over his head show (tests).
func dizzy_shown() -> bool:
	return moves != null and moves.dizzy_shown()


## The calls of «Отдел» from chief/call_from: the first chief/call_after after his line, then every chief/call_sec
## while none of his clerks lives. Counted in _physics_process, stunned too.
func _tick_calls(delta: float) -> void:
	if not _call_from_on:
		return
	if _call_in >= 0.0:
		_call_in -= delta
		if _call_in <= 0.0:
			_call_in = -1.0
			_call()
		return
	_call_clock -= delta
	if _call_clock <= 0.0 and not _clerks_alive():
		_call()


func _call() -> void:
	_call_clock = tune(&"chief/call_sec")
	var scene := load(DEPARTMENT_SCENE_PATH) as PackedScene
	var scenes: Array[PackedScene] = []
	for i in roundi(tune(&"chief/call_count")):
		scenes.append(scene)
	calls += 1
	Events.sfx.emit(&"office_call", global_position)
	_say_one("CHIEF_CALL_%d", tune(&"chief/line_sec"), true)
	var waves := RoomWaves.running(get_tree() if is_inside_tree() else null)
	if waves != null:
		waves.send_in(scenes)
		return
	# No room's director (a test): they stand up round him.
	for i in scenes.size():
		var angle := TAU * float(i) / float(scenes.size())
		var at := Flat.of(global_position) + Vector3(cos(angle), 0.0, sin(angle)) * CALL_RING
		if nav != null:
			var open := nav.nearest_open(Vector2(at.x, at.z))
			at = Vector3(open.x, 0.0, open.y)
		var clerk := scene.instantiate() as Enemy
		clerk.setup(target, room_nav)
		clerk.position = at
		get_parent().add_child(clerk)


## No more than one call of his alive: a clerk of the room lives.
func _clerks_alive() -> bool:
	return not _room_clerks().is_empty()


## The live clerks of «Отдел» in the room.
func _room_clerks() -> Array[Node]:
	var out: Array[Node] = []
	if not is_inside_tree():
		return out
	for node in _room_enemies():
		var clerk := node as Department
		if clerk != null and clerk.health != null and not clerk.health.is_dead() and not clerk.is_queued_for_deletion():
			out.append(clerk)
	return out


func _on_chief_damaged(_hit: HitInfo) -> void:
	_tell_bar()
	if health == null or health.is_dead():
		return
	var now := share()
	if not _call_from_on and now <= tune(&"chief/call_from"):
		_call_from_on = true
		_call_in = tune(&"chief/call_after")
		_say_one("CHIEF_PHASE60_%d", tune(&"chief/line_sec"), true)
	if not _late_on and now <= tune(&"chief/late_from"):
		_late_on = true
		_say_one("CHIEF_PHASE30_%d", tune(&"chief/line_sec"), true)


func _bounced() -> void:
	if _gap_left <= 0.0:
		_say_one("CHIEF_BOUNCE_%d", tune(&"chief/line_sec"), false)


func _struck_hero() -> void:
	if _gap_left <= 0.0:
		_say_one("CHIEF_HIT_%d", tune(&"chief/line_sec"), false)


## A copier copied him: his line, past the gap.
func copied() -> void:
	_say_one("CHIEF_COPY_%d", tune(&"chief/line_sec"), true)


func _stun_open() -> void:
	super._stun_open()
	_say_one("CHIEF_STUN_%d", tune(&"chief/line_sec"), true)


## His fall: the line stays chief/fall_sec where he fell, the bar goes.
func _die(hit: HitInfo) -> void:
	if moves != null:
		moves.cancel()
		moves.tick_dizzy(0.0, false)
	var keys := LedBoard.numbered("CHIEF_FALL_%d")
	if not keys.is_empty() and get_parent() != null:
		var key: StringName = keys[_rng.randi_range(0, keys.size() - 1)]
		lines.append(key)
		var left := _line.duplicate() as Label3D
		left.text = Strings.of(key)
		left.visible = true
		get_parent().add_child(left)
		_place_line(left)
		left.get_tree().create_timer(tune(&"chief/fall_sec"), false).timeout.connect(left.queue_free)
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
	super._die(hit)


## One of the lines `pattern` % 1, 2... for `seconds`; `always` - past the gap
## (the phases, his calls); the others keep chief/say_gap between them.
func _say_one(pattern: String, seconds: float, always: bool) -> void:
	var keys := LedBoard.numbered(pattern)
	if keys.is_empty() or _line == null:
		return
	if not always and _gap_left > 0.0:
		return
	var key: StringName = keys[_rng.randi_range(0, keys.size() - 1)]
	var text := Strings.of(key)
	if text.is_empty() or text == String(key):
		return  # A key with no text yet.
	lines.append(key)
	_line.text = text
	_line.visible = true
	_line_left = seconds
	_gap_left = tune(&"chief/say_gap")
	var look := _look()
	if look != null:
		if pattern.contains("CALL") or pattern.contains("PHASE"):
			look.shout()
		else:
			look.talk(seconds)


func _tick_line(delta: float) -> void:
	if _line == null:
		return
	if _line_left > 0.0:
		_line_left -= delta
		if _line_left <= 0.0:
			_line.visible = false
	_place_line(_line)


func _place_line(line: Label3D) -> void:
	SPEECH.place_clear(line, global_position + Vector3.UP * HEAD * body_size, LINE_OVER * body_size, global_position)


func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if health.is_dead():
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	Events.boss_bar_changed.emit(Strings.of(BAR), share(), false, PackedFloat32Array([tune(&"chief/call_from"), tune(&"chief/late_from")]))
