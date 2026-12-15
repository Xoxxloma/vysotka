## Rules §8у (task 21, idea 5; D-062): «Бригада коммунистического труда», tier 2's boss - five worker robots on one
## chain (BrigadeWorker; the foreman the middle one), one bar of health «Бригада» `t2boss/hp` for them all: a hit
## on any of them goes to it (§8у.13, the critic's blocker: one action of the hero's - a swing, a shot, a blast, a
## throw - takes from the bar once, the most it did to any of those it touched). The wave director and the run see
## one enemy: this root (its Health; setup(), spawn_in()).
##
## §8у.3, §8у.6, §8у.13 - the formations, each first gathered (its chain slack, harmless), then run (the chain taut
## and moving: it strikes):
## - LINE: across the arena (its long way), it walks at the hero `line_speed`, at the wall turns and walks back -
##   t2boss/line_passes passes;
## - RING: round the hero, RING_FROM metres, closing to RING_TO in RING_SEC;
## - STAR: the foreman walks to the arena's middle (its circle on the floor the telegraph), the four on STAR_RADIUS
##   chains round him at t2boss/star_turn; the foreman takes ×1.5 in it; §8яц.2 (task 59): as it runs
##   (t2boss/star_sec) he walks at the hero (t2boss/star_walk × pace), shoves him off (StarPush). Task 64.9: formed,
##   it stands t2boss/star_settle before it turns.
## Between them a BREAK (break_sec by the phase): they stand, the chain slack, ×1.25 taken. The phases by the bar:
## 100-66 % line and ring, 66-33 % the star too (break 2 s), 33-0 % one after another at random never the same
## twice (break 1.5 s, ×1.15 faster). In phases 2-3 each break lets in 2 Stakhanovites (`call_in`: the director's;
## creeps while there is no role «shock»; none while t2boss/extras_max stand, §8у.14).
##
## §8у.14 (the critic's play review): the line's way across is set once as it is laid (its turn only walks it back,
## its places never mirror); every place of every formation is kept on the open floor with its worker's body round
## it (_open: inside the walls, out of the room's things by their nearest side) - the line goes along a wall, the
## ring flattens on it.
##
## §8ял.8 (task 31: «медленный… ускорять минимум раза в три… 40 % времени стоит в углу»; 31.8b: «это должна быть
## напряжённая схватка»): one knob t2boss/speed on all its moves (pace()), each move its own knob at it; the
## phases' breaks t2boss/break_sec 1 / 0.75 / 0.5 s; a formation's warning never shorter than its
## t2boss/*_warn_min; the ring laid from the hero to the walls (_lay_ring), closing to RING_TO, its squeeze
## striking the hero in it; a gathering runs once nobody gets nearer its place (GATHER_STALL); a formation torn
## only by stuns within it; the billets (BrigadeBillet; §8яц.9: the shooter's bottle and its fire) at a hero
## farther than t2boss/throw_from, by workers with no taut chain, none in a break; the Stakhanovites at every
## t2boss/extras_every-th break of phases 2-3.
## §8яц.1 (task 59): after N formations the overheat (its child Overheat).
class_name Brigade
extends Node3D

## Its bar changed: its share of health left (0..1).
signal bar_changed(share: float)
## A formation began (gathering) / its run began / a break began.
signal formation_started(form: Form)
signal formation_run(form: Form)
signal break_started(seconds: float)
signal phase_changed(phase: int)
## §8у.4, §8у.13: its plan changed (percent); done ahead of time.
signal plan_changed(percent: float)
signal plan_done
## §8у.14: the ring's squeeze struck the hero.
signal squeezed
## §8ял.8: a worker threw a billet.
signal threw(billet: BrigadeBillet)
## §8у.5: a worker stunned; two at once tore the formation.
signal worker_stunned(worker: BrigadeWorker)
signal formation_torn
## §8у.13: a caption said over the foreman.
signal line_said(text: String)
## §8у.8: its fall played through (the chain burst, they down, «ПЛАН СОРВАН»).
signal fell
## §8яц.1: its overheat begun (`seconds` long).
signal overheat_started(seconds: float)

enum Form { BREAK, LINE, RING, STAR }

const SCENE := "res://enemies/brigade.tscn"
const ROLE := &"brigade"
## The run's log finds it by this group (§8у.11).
const GROUP := &"brigades"
const COUNT := 5
## The foreman: the middle one of the chain.
const FOREMAN_AT := 2
## §8у.13: hits of one kind and tag within this make one action (a throw, a ram
## sweeping over ticks); a hit on a body already hit in it opens a new one.
const ACTION_SEC := 0.25
## The bar's title in the HUD (the strings table).
const BAR_TITLE := &"HUD_BRIGADE"
## Its knobs' defaults (§8у.14: 3600 health; §8у.2-3).
const TUNING: Dictionary[StringName, float] = {
	&"t2boss/hp": 3600.0,
	# §8у.14: a break lets in no Stakhanovite while this many stand (or come).
	&"t2boss/extras_max": 3.0,
	# 31.8b (the lead): Stakhanovites at every this-th break of phases 2-3.
	&"t2boss/extras_every": 2.0,
	&"t2boss/chain_damage": 20.0,
	&"t2boss/chain_knockback": 9.0,
	&"t2boss/line_gap": 3.0,
	# §8ял.8 (31.8b): its pace on all its moves (×speed/3: the numbers below at 3);
	# the break (phase 1, the others by BREAK_SHARE).
	&"t2boss/speed": 3.0,
	&"t2boss/break_sec": 1.0,
	# §8ял.8 (31.8b): each move's own number (m/s, °/s, passes, s).
	&"t2boss/line_speed": 16.0,
	&"t2boss/line_passes": 3.0,
	&"t2boss/ring_close": 7.0,
	&"t2boss/ring_hold": 0.3,
	&"t2boss/star_turn": 240.0,
	# §8яц.2 (task 59): the star's run (s, was STAR_SEC 6) and the foreman's walk at
	# the hero in it (m/s × its pace).
	&"t2boss/star_sec": 4.0,
	&"t2boss/star_walk": 3.5,
	&"t2boss/gather_speed": 18.0,
	# The critic: a formation's warning in seconds, never cut by its pace.
	&"t2boss/line_warn_min": 0.5,
	&"t2boss/ring_warn_min": 0.6,
	&"t2boss/star_warn_min": 0.9,
	&"t2boss/star_settle": 0.75,
	# §8ял.8: the billets.
	&"t2boss/throw_from": 4.0,
	&"t2boss/throw_radius": 1.5,
	&"t2boss/throw_warn": 0.6,
	&"t2boss/throw_period": 1.0,
	&"t2boss/throw_pair_from": 2.0,
	&"t2boss/throw_damage": 15.0,
	&"t2boss/throw_knockback": 9.0,
	# §8у.13: the plan - a counter of the hero's mistakes.
	&"t2boss/plan_rate": 0.5,
	&"t2boss/plan_cut": 5.0,
	&"t2boss/plan_cut_every": 150.0,
	&"t2boss/plan_hit": 10.0,
	# §8у.13: a drum's shot or a thrown one stuns a worker 1.5 s, then 4 s not.
	&"t2boss/stun_sec": 1.5,
	&"t2boss/stun_immune": 4.0,
}
## §8у.4: the plan done - ×1.3 for 10 s, the plan down to 40 %.
const RUSH := 1.3
const RUSH_SEC := 10.0
const PLAN_AFTER_DONE := 40.0
## §8у.5: a stunned worker slows the formation.
const STUNNED_PACE := 0.7
## The strings of its plan on the wall's board and its sound ahead of time.
const PLAN_SHIFT := &"LED_PLAN_SHIFT"
## No. 51: the shift's board's line, the foreman's board's «ПЛАН N %».
const SHIFT_PLAN := &"HUD_PLAN"
const PLAN_DONE_TEXT := &"LED_PLAN_DONE"
const PLAN_DONE_SOUND := &"elite"
const PLAN_DONE_FLASH := 1.2
const PLAN_DONE_SHOWN := 2.5
## §8у.13: the captions over the foreman 1.5 s (as the Trio's, §7а.6).
const LINE_SEC := 1.5
const LINE_FADE := 0.3
const LINE_HEIGHT := 3.9
const COLOR_LINE := Color(0.92, 0.93, 0.95)
const FORM_LINES: Dictionary = {Form.LINE: "BOSS2_FORM_LINE_%d", Form.RING: "BOSS2_FORM_RING_%d", Form.STAR: "BOSS2_FORM_STAR_%d"}
## Rules §8ц.2 (task 21): the formations' names in the house's memory; the
## board's line as the remembered one comes first, shown this long.
const FORM_NAMES: Dictionary = {Form.LINE: "line", Form.RING: "ring", Form.STAR: "star"}
const EXPERIENCE_TEXT := &"LED_EXPERIENCE"
## §8ц.8: the foreman's own line on the remembered formation, in place of its shout.
const REMEMBER_LINES: Dictionary = {Form.LINE: "BOSS2_REMEMBER_LINE_%d", Form.RING: "BOSS2_REMEMBER_RING_%d", Form.STAR: "BOSS2_REMEMBER_STAR_%d"}
const EXPERIENCE_SHOWN := 3.0
const PLAN_DONE_LINES := "BOSS2_PLAN_DONE_%d"
const BREAK_LINES := "BOSS2_BREAK_%d"
const FALL_LINE := &"BOSS2_FALL"
## §8у.8: the fall - the chain bursts link by link, they go down, «ПЛАН СОРВАН».
const FALL_TEXT := &"LED_PLAN_FAILED"
const FALL_LINK_SEC := 0.18
const FALL_SEC := 2.5
## The phases by the bar's share (§8у.6): 2 from, 3 from.
const PHASE_2_FROM := 0.66
const PHASE_3_FROM := 0.33
## Each phase's break (§8ял.8: of the knob's - 1 / 0.75 / 0.5 s) and pace.
const BREAK_SHARE: Array[float] = [1.0, 0.75, 0.5]
const PACE: Array[float] = [1.0, 1.0, 1.15]
## A break takes ×1.25; the foreman in the star ×1.5.
const BREAK_TAKES := 1.25
const STAR_FOREMAN_TAKES := 1.5
## Gathering: their walk (m/s, × pace), how near their places, the most it lasts (s, ÷ t2boss/speed) - §8у.14: a
## formation runs once all are at their places (from a corner to the far one across the hall, round its things);
## §8ял.8: or once none of those still off its place got GATHER_GAIN nearer it for GATHER_STALL (one pushing into
## the hero by a wall, held by a thing) - the four never stand waiting by it.
const GATHER_NEAR := 0.6
const GATHER_MOST := 2.0
const GATHER_STALL := 0.3
const GATHER_GAIN := 0.1
## LINE: how far from the walls it turns (its passes t2boss/line_passes).
const WALL_MARGIN := 1.5
## §8у.14: a place's room round a worker's body (a worker's body without one).
const PLACE_BODY := 0.6
const PLACE_ROOM := 0.1
## §8у.14: the line follows the hero across only with this much room each side.
const LINE_SHIFT_MIN := 2.0
## A place out of a thing slides toward the middle by this step (m).
const SLIDE_STEP := 0.1
## A worker behind its place more than this (m) hurries, up to ×(1 + CATCH_MOST).
const CATCH_FROM := 0.5
const CATCH_MOST := 2.0
## A worker's goal follows its place no faster than this (m/s, × t2boss/speed):
## over the star's run in a rush, a ring's leap past a corner smoothed.
const PLACE_SLEW := 40.0
## RING (§8ял.8): laid from the hero to the walls, it closes from its farthest
## place to RING_TO at t2boss/ring_close (m/s, × pace); held at its smallest
## t2boss/ring_hold.
## RING_FROM its radius before it is laid (a test's ring alone).
const RING_FROM := 6.0
const RING_TO := 2.0

## Its five ways from its middle: of RING_WAYS round, those with RING_CLEAR of
## open floor or more (none nearer the hero than his body and a worker's); its
## middle the hero's spot kept RING_SIDE off the walls (a worker's body and room).
const RING_WAYS := 36
const RING_CLEAR := 1.4
const RING_SIDE := 0.85
## A set of ways keeps the hero this far inside its five at RING_TO (an even
## spread's own 2 m × cos 72° and a little less: the corners' widest gap 110°).
const RING_KEEP := 0.6
## A ring's chain no shorter than this (two bodies side by side and room).
const RING_LINK_MIN := 1.6
## STAR (§8у.13: radius 5 m, through the columns): its turn a second (rad),
## its run's length (t2boss/star_sec).
const STAR_RADIUS := 5.0
## Phases 2-3: the Stakhanovites a break lets in.
const BREAK_EXTRAS := 2
## §8ял.8: a billet leaves a worker's hand this high; a second one at once
## (phase t2boss/throw_pair_from on) lands where the hero runs to (his velocity
## over its flight) or, him standing, THROW_SIDE beside him.
const THROW_HAND := 1.7
const THROW_SIDE := 2.2
const THROW_LEAD_FROM := 1.0

## The five, the foreman at FOREMAN_AT.
var workers: Array[BrigadeWorker] = []
## The chain's pieces now (by the formation: line - neighbours, ring - closed,
## star - spokes from the foreman).
var chains: Array[BrigadeChain] = []
var health: Health
var target: Node3D
var nav: RoomNav
## The formation now and whether it runs (else it gathers or breaks).
var form: Form = Form.BREAK
var running: bool = false
## The phase (1-3) by the bar.
var phase: int = 1
## A pace on the formations (§8у.4 «досрочно» later), × the phase's.
var hurry: float = 1.0
## Lets in `count` enemies at a break (the director's; nothing without it).
var call_in: Callable = Callable()
## Tests: the next formation forced (Form.BREAK: none).
var next_override: Form = Form.BREAK
## Rules §8ц.2 (task 21): the formation that hurt the hero most last time - the
## first one (RunDirector sets it; BREAK none). The hero's damage by formation.
var remembered: Form = Form.BREAK
var hurt_by: Dictionary = {}
## §8ц.8: the formation begun now is the remembered one (its line the foreman's own).
var _remembered_now: bool = false
## §8у.4: the plan (%), its top this fight, how many times done ahead of time.
var plan: float = 0.0
var plan_peak: float = 0.0
var rushes: int = 0
## §8у.5: formations torn by two stunned.
var torn: int = 0
## The wall's board of the plan (the room's board nearest; null without one).
var plan_board: LedBoard
## No. 51: the shift's big board (ShiftBoard) when the room has it - the plan,
## «досрочно» and the plan failed there; the wall's then the events and its own
## slogans between them. Its moment's hold and the line it shows.
var shift_board: ShiftBoard
var _shift_hold: float = 0.0
var _shift_text: String = ""
var _rush_left: float = 0.0
var _taken: float = 0.0
var _torn_now: bool = false
var _board_text: String = ""
var _board_hold: float = 0.0
## True while the hold is a moment of its own («досрочно», «опыт учтён»): the
## foreman's board's events (show_on_wall) never cut it.
var _board_own: bool = false
var _audio: Node
## §8у.7: its entrance holds it (BrigadeIntro): it stands, its plan waits.
var held: bool = false
var _line: Label3D
var _line_left: float = 0.0
var _said_any_break: bool = false
var _fall_left: float = -1.0
var _falling: bool = false
var _actions: Array[Dictionary] = []
var _time: float = 0.0
var _hud: Node
var _left: float = 0.0
var _gather_left: float = 0.0
var _order_at: int = 0
var _last: Form = Form.BREAK
var _rng := RandomNumberGenerator.new()
## Its seed while the run has given it none (seed_rng).
const DEFAULT_SEED := 2191
## LINE: the way it walks (unit, flat), the line's middle, the passes done.
var _line_way: Vector3 = Vector3.RIGHT
## §8у.14: the line's across, set once in _place_line (its turn keeps it).
var _line_across: Vector3 = Vector3.FORWARD
## §8у.14: this ring's squeeze done.
var _squeezed: bool = false
## §8у.14: the workers' goals now (each following its place, _drive).
var _goals: Array[Vector3] = []
var _line_at: Vector3 = Vector3.ZERO
var _passes: int = 0
## RING / STAR: the middle, the radius now, the turn now.
var _middle: Vector3 = Vector3.ZERO
var _radius: float = RING_FROM
var _turn: float = 0.0
var _telegraph: MeshInstance3D
## §8ял.8: the ring's ways from its middle (flat, unit) and the open floor along
## each (m); empty - the five at even turns (a ring not laid in a room).
var _ring_ways: Array[Vector3] = []
var _ring_free: Array[float] = []
## §8ял.8: a gathering's stall - each one's nearest to its place so far, the
## time none got nearer.
var _gather_best: Array[float] = []
var _stall_left: float = 0.0
## §8ял.8: the workers stunned as this formation began (their stuns tear nothing).
var _stale_stuns: Array[BrigadeWorker] = []
## §8ял.8: the billets - till the next may fly, whose hand next, how many thrown.
var _throw_left: float = 0.0
var _throw_next: int = 0
var throws: int = 0
## 31.8b: this formation's warning left (its gathering lasts it at least).
var _warn_left: float = 0.0
## Task 64.9: the star formed - its stand before it turns, s (-1 not formed yet).
var _settle_left: float = -1.0
## 31.8b: the breaks of phases 2-3 so far (Stakhanovites at every extras_every-th).
var _late_breaks: int = 0
## §8яц.1: the overheat after N formations (its seconds by after()); §8яц.2 the star's shove.
const Overheat := preload("res://enemies/brigade_long_break.gd")
const StarPush := preload("res://enemies/brigade_star_push.gd")
var overheat: Overheat


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## §8у.6: the phase of a bar's `share`.
static func phase_of(share_left: float) -> int:
	if share_left > PHASE_2_FROM:
		return 1
	return 2 if share_left > PHASE_3_FROM else 3


## A ring's chord between two neighbours of `count` at `radius`.
static func chord(radius: float, count: int) -> float:
	return 2.0 * radius * sin(PI / float(count))


func _ready() -> void:
	add_to_group(GROUP)
	# Never the clock (QA: seed 21804 a ring of another turn each run): a run
	# and a test replay; the director gives it the run's (seed_rng).
	seed_rng(DEFAULT_SEED)
	# Its knobs known (F1, a test's read) from its coming in, each by its own
	# default - not first read with another's (a held Brigade reads its speed
	# only as it moves).
	for key: StringName in TUNING:
		tuned(key)
	health = get_node(^"Health") as Health
	health.max_hp = tuned(&"t2boss/hp")
	health.hp = health.max_hp
	health.changed.connect(func(_hp: float, _max: float) -> void:
		bar_changed.emit(share())
		_tell_bar()
		_check_phase())
	health.died.connect(_on_died)
	var scene := load(BrigadeWorker.SCENE) as PackedScene
	for index in COUNT:
		var worker := scene.instantiate() as BrigadeWorker
		worker.name = "Foreman" if index == FOREMAN_AT else "Worker%d" % index
		worker.foreman = index == FOREMAN_AT
		if target != null:
			worker.setup(target, nav)
		worker.position = Vector3((float(index) - float(COUNT - 1) * 0.5) * tuned(&"t2boss/line_gap"), 0.0, 0.0)
		add_child(worker)
		worker.health.damaged.connect(_on_worker_hit.bind(worker))
		workers.append(worker)
	_link(Form.LINE)
	overheat = Overheat.new()
	add_child(overheat)
	add_child(StarPush.new())
	_hud = get_tree().get_first_node_in_group(GameHud.GROUP)
	_tell_bar()
	Events.player_hit.connect(_on_player_hit)
	Events.throw_hit.connect(_on_throw_hit)
	for worker in workers:
		worker.stunned.connect(_on_worker_stunned.bind(worker))
	_line = Label3D.new()
	_line.name = "Line"
	_line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_line.no_depth_test = true
	_line.font_size = 52
	_line.outline_size = 12
	_line.pixel_size = 0.01
	_line.modulate = COLOR_LINE
	_line.visible = false
	_line.top_level = true
	add_child(_line)
	formation_started.connect(func(which: Form) -> void: say_one((REMEMBER_LINES if _remembered_now else FORM_LINES).get(which, "")))
	plan_done.connect(func() -> void: say_one(PLAN_DONE_LINES))
	# Moved by its spawner (out and in again): its bar told again.
	tree_entered.connect(_tell_bar)
	_begin_break(_break_sec())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


## The HUD's bar «Бригада» (GameHud) and its plan under it, hidden once it is down.
## §8яд (task 25, section 10): the marks of its phases on it (§8у.6).
func _tell_bar() -> void:
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", Strings.of(BAR_TITLE), share() if is_active() else -1.0, false, PackedFloat32Array([PHASE_2_FROM, PHASE_3_FROM]))
		_hud.call(&"set_boss_plan", plan if is_active() else -1.0)


## Its draws (the ring's and the star's turns, phase 3's formations, its
## lines) from `value` - the run's (RunDirector), the same seed the same fight.
func seed_rng(value: int) -> void:
	_rng.seed = value


## The spawner's (WaveDirector): the hero it is after and the room's way-finding.
func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	nav = p_nav
	for worker in workers:
		worker.setup(p_target, p_nav)


## The spawner's: it comes in at once (its entrance is the room's), in the
## middle of the room (the nearest open spot to it), its workers with it.
func spawn_in(_duration: float) -> void:
	if nav == null:
		return
	var middle := nav.nearest_open(nav.bounds().get_center())
	global_position = Vector3(middle.x, global_position.y, middle.y)


## True while it stands (its bar not out).
func is_active() -> bool:
	return health != null and health.hp > 0.0


## Its share of health left.
func share() -> float:
	return health.hp / health.max_hp if health != null and health.max_hp > 0.0 else 0.0


## The foreman.
func foreman() -> BrigadeWorker:
	return workers[FOREMAN_AT] if workers.size() > FOREMAN_AT else null


## The break of its phase (§8ял.8): the knob's × BREAK_SHARE (1 / 0.75 / 0.5 s).
func _break_sec() -> float:
	return tuned(&"t2boss/break_sec") * BREAK_SHARE[clampi(phase, 1, 3) - 1]


## Its pace now (§8ял.8): t2boss/speed's share of its default × the phase's ×
## its hurry (×1.3 ahead of time) × 0.7 with one of them stunned (§8у.5) - 1 at
## the defaults in phase 1: each move's knob its own number then.
func pace() -> float:
	return speed() / TUNING[&"t2boss/speed"] * PACE[phase - 1] * hurry * (STUNNED_PACE if stunned_count() > 0 else 1.0)


## §8ял.8: the knob on all its moves (t2boss/speed).
static func speed() -> float:
	return maxf(tuned(&"t2boss/speed"), 0.05)


## 31.8b: the ring's closing (m/s at pace 1), the star's turn (rad/s at pace 1).
static func ring_close() -> float:
	return maxf(tuned(&"t2boss/ring_close"), 0.1)


static func star_turn() -> float:
	return deg_to_rad(tuned(&"t2boss/star_turn"))


## §8ял.8: how many are stunned now by a stun within this formation.
func _fresh_stuns() -> int:
	var count := 0
	for worker in workers:
		count += 1 if worker.is_stunned() and not _stale_stuns.has(worker) else 0
	return count


## How many of them are stunned now.
func stunned_count() -> int:
	var count := 0
	for worker in workers:
		count += 1 if worker.is_stunned() else 0
	return count


## The room's inner rectangle (x, z); a 22 x 16 around it without a nav.
func arena() -> Rect2:
	if nav != null:
		return nav.bounds()
	return Rect2(global_position.x - 11.0, global_position.z - 8.0, 22.0, 16.0)


## The ring's radius now (RING) / the star's turn now (STAR).
func radius() -> float:
	return _radius


func turn() -> float:
	return _turn


## The ring's or the star's middle (flat).
func middle() -> Vector3:
	return _middle


## §8у.14: the seconds till the running ring closes to RING_TO (its squeeze);
## -1 when no ring runs or it has squeezed.
func squeeze_in() -> float:
	if form != Form.RING or not running or _squeezed:
		return -1.0
	var rate := ring_close() * pace()
	return maxf(_radius - RING_TO, 0.0) / maxf(rate, 0.001)


## Seconds left of the break or the run (0 while gathering).
func time_left() -> float:
	return _left


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_time += delta
	_tick_line(delta)
	if _falling:
		_tick_fall(delta)
		return
	if not is_active() or held:
		return
	_tick_plan(delta)
	_tick_throw(delta)
	# §8у.5: two stunned at once tear the formation - a break at once, once a
	# formation; §8ял.8: by stuns within it (not two stunned in the break before).
	if form != Form.BREAK and not _torn_now and _fresh_stuns() >= 2:
		_torn_now = true
		torn += 1
		formation_torn.emit()
		_begin_break(overheat.after(_break_sec()))
	match form:
		Form.BREAK:
			_left -= delta
			if _left <= 0.0:
				_begin(_next_form())
		_:
			if not running:
				_gather(delta)
			else:
				_run(delta)
	for chain in chains:
		chain.moving = running and form != Form.BREAK


# --- the formations ------------------------------------------------------------

## §8у.6: the next formation - phase 1 line, ring; phase 2 line, ring, star; phase
## 3 at random, never the last one.
func _next_form() -> Form:
	if next_override != Form.BREAK:
		return next_override
	# §8ц.2: the house remembers - the formation that hurt most first, the
	# order going on after it.
	if remembered != Form.BREAK:
		var at := [Form.LINE, Form.RING].find(remembered)
		if at >= 0:
			_order_at = at + 1
		return remembered
	var order: Array[Form] = [Form.LINE, Form.RING]
	if phase >= 2:
		order.append(Form.STAR)
	if phase >= 3:
		var pool := order.filter(func(f: Form) -> bool: return f != _last)
		return pool[_rng.randi_range(0, pool.size() - 1)]
	var next: Form = order[_order_at % order.size()]
	_order_at += 1
	return next


func _begin(next: Form) -> void:
	form = next
	_last = next
	running = false
	_torn_now = false
	_squeezed = false
	_gather_left = GATHER_MOST
	# 31.8b (the critic): its warning in seconds, not cut by the pace.
	_warn_left = tuned({Form.LINE: &"t2boss/line_warn_min", Form.RING: &"t2boss/ring_warn_min", Form.STAR: &"t2boss/star_warn_min"}.get(next, &"t2boss/line_warn_min"))
	_gather_best.clear()
	_stall_left = GATHER_STALL
	_settle_left = -1.0
	_stale_stuns.clear()
	for worker in workers:
		if worker.is_stunned():
			_stale_stuns.append(worker)
	_passes = 0
	_link(next)
	match next:
		Form.LINE:
			_place_line()
		Form.RING:
			_turn = _rng.randf() * TAU
			_lay_ring()
		Form.STAR:
			_middle = _clamped(_flat(_center()), STAR_RADIUS)
			_radius = STAR_RADIUS
			_turn = _rng.randf() * TAU
			_show_telegraph(true)
	# §8ц.2: the remembered one - «ОПЫТ УЧТЁН» on the wall's board a moment.
	_remembered_now = remembered != Form.BREAK and next == remembered
	if _remembered_now:
		remembered = Form.BREAK
		_board_hold = EXPERIENCE_SHOWN
		_board_own = true
		var board := _board()
		if board != null:
			board.show_still(Strings.of(EXPERIENCE_TEXT))
			_board_text = ""
	formation_started.emit(next)


func _begin_break(seconds: float) -> void:
	form = Form.BREAK
	running = false
	_left = seconds
	_show_telegraph(false)
	for worker in workers:
		worker.goal = worker.global_position
		worker.speed = 0.0
		worker.look_at_way = _toward_hero(worker.global_position)
	break_started.emit(seconds)
	# The first break (as it comes in) says nothing; §8яц.1: the overheat its own.
	if _said_any_break and not overheat.active:
		say_one(BREAK_LINES)
	_said_any_break = true
	# §8яц.1: the overheat - its look, line, board, sound; no Stakhanovites in it.
	if overheat.active:
		overheat.begin(seconds)
		overheat_started.emit(seconds)
		return
	# 31.8b (the lead): at every extras_every-th break of phases 2-3.
	if phase >= 2 and call_in.is_valid():
		_late_breaks += 1
		if _late_breaks % maxi(roundi(tuned(&"t2boss/extras_every")), 1) == 0:
			call_in.call(BREAK_EXTRAS)


## Its places while gathering at t2boss/gather_speed; runs once all are near
## (or none gets nearer, or after GATHER_MOST) and its warning is through.
func _gather(delta: float) -> void:
	_gather_left -= delta
	_warn_left -= delta
	var places := _places()
	_goals = places.duplicate()
	var near := true
	var gained := false
	if _gather_best.size() != workers.size():
		_gather_best.clear()
		_gather_best.resize(workers.size())
		_gather_best.fill(INF)
	for index in workers.size():
		var worker := workers[index]
		worker.goal = places[index]
		worker.speed = tuned(&"t2boss/gather_speed") * pace()
		worker.look_at_way = _toward_hero(worker.global_position)
		var off := _flat(worker.global_position).distance_to(_flat(places[index]))
		near = near and off <= GATHER_NEAR
		# §8ял.8: one still off its place got nearer it (its place moves too: a
		# ring's with the hero - nearer it all the same).
		if off > GATHER_NEAR and off < _gather_best[index] - GATHER_GAIN:
			_gather_best[index] = off
			gained = true
	if form == Form.RING:
		_ring_lengths(places)
	_stall_left = GATHER_STALL if gained else _stall_left - delta
	var formed := near or _stall_left <= 0.0 or _gather_left <= 0.0
	if formed and form == Form.STAR and _settle_left < 0.0:
		# Task 64.9 (the author: «…пол-секунды - секунду задержки перед кручением»): its warning's rest + star_settle.
		_settle_left = maxf(_warn_left, 0.0) + tuned(&"t2boss/star_settle")
	elif _settle_left > 0.0:
		_settle_left = maxf(_settle_left - delta, 0.0)
	if (formed or _settle_left >= 0.0) and _warn_left <= 0.0 and (form != Form.STAR or _settle_left == 0.0):
		running = true
		_show_telegraph(false)
		match form:
			Form.RING:
				_left = squeeze_in() + tuned(&"t2boss/ring_hold")
			Form.STAR:
				_left = tuned(&"t2boss/star_sec")
		formation_run.emit(form)


func _run(delta: float) -> void:
	var step := delta * pace()
	match form:
		Form.LINE:
			_line_at += _line_way * tuned(&"t2boss/line_speed") * step
			if _past_wall(_line_at, _line_way):
				_passes += 1
				if _passes >= maxi(roundi(tuned(&"t2boss/line_passes")), 1):
					_begin_break(overheat.after(_break_sec()))
					return
				_line_way = -_line_way
			_drive(tuned(&"t2boss/line_speed") * pace())
		Form.RING:
			_radius = maxf(_radius - ring_close() * step, RING_TO)
			_drive(ring_close() * pace() * 2.0)
			# §8у.14: closed to RING_TO - its hold: the chain squeezes, once. §8ял.8
			# (soak, seed 920475: a ring closed stood 1.6 s): the hold from the
			# moment it closed, not a time reckoned at its start by the pace then
			# (×0.7 with one stunned as it began).
			if not _squeezed and _radius <= RING_TO + 0.001:
				_squeezed = true
				_left = tuned(&"t2boss/ring_hold")
				_squeeze()
			if _squeezed:
				_left -= delta
				if _left <= 0.0:
					_begin_break(overheat.after(_break_sec()))
					return
			else:
				_left = squeeze_in() + tuned(&"t2boss/ring_hold")
		Form.STAR:
			_left -= delta
			_turn = wrapf(_turn + star_turn() * step, 0.0, TAU)
			# §8яц.2: its middle walks at the hero (off the walls by half its radius).
			_middle = _open_point(_clamped(_middle.move_toward(_hero_flat(), tuned(&"t2boss/star_walk") * step), STAR_RADIUS))
			# A spoke drawn in by a wall or a thing: as long as its places apart (or its
			# span, never stretched past it) - taut, it bites.
			var spots := _places()
			for chain in chains:
				chain.length = clampf(maxf(_flat(spots[FOREMAN_AT]).distance_to(_flat(spots[workers.find(chain.b)])), chain.span()), RING_LINK_MIN, STAR_RADIUS)
			_drive(star_turn() * STAR_RADIUS * pace() * 1.5)
			if _left <= 0.0:
				_begin_break(overheat.after(_break_sec()))
				return
	if form == Form.RING:
		_ring_lengths(_places())


## §8у.14 «Стяжка кольца»: the ring closed (its hold), the chain squeezes - a
## hero inside its pentagon (the five as they stand) takes one strike of the
## chain (t2boss/chain_damage, chain_knockback outward from the middle); in a
## dash he goes through (note_dodged, «Встречный»). Out of it - dashed through
## the chain or by a stunned one's hole - nothing.
func _squeeze() -> void:
	# The squeeze is the ring's one strike at its hold (QA: its push threw the
	# hero on the taut chain, a second bite 4 frames on): the chain rests the hold.
	for chain in chains:
		chain.rest(tuned(&"t2boss/ring_hold"))
	var pentagon := PackedVector2Array()
	for worker in workers:
		pentagon.append(Vector2(worker.global_position.x, worker.global_position.z))
	if pentagon.size() < 3 or not is_inside_tree():
		return
	var middle := Vector2(_middle.x, _middle.z)
	var reach := RING_TO
	for corner in pentagon:
		reach = maxf(reach, corner.distance_to(middle))
	# §8ял.8: its middle outside the five (a ring by a wall, in a corner: its ways
	# fanned over the open floor) - the walls close it: a hero within RING_TO of
	# its middle is in it too.
	var fanned := not Geometry2D.is_point_in_polygon(middle, pentagon)
	var shape := SphereShape3D.new()
	shape.radius = reach + 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(middle.x, BrigadeChain.HAND_HEIGHT, middle.y))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var found := result.get("collider") as Hurtbox
		if found == null:
			continue
		var at := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(at, pentagon) and not (fanned and at.distance_to(middle) <= RING_TO):
			continue
		var away := Vector3(at.x - middle.x, 0.0, at.y - middle.y)
		var hit := HitInfo.make(tuned(&"t2boss/chain_damage") * Enemy.damage_scale_of(null), HitInfo.KIND_CONTACT, self, away.normalized() if away.length() > 0.01 else Vector3.BACK, tuned(&"t2boss/chain_knockback"), BrigadeChain.TAG)
		if found.health != null and found.health.invulnerable:
			found.health.note_dodged(hit)
			continue
		found.take_hit(hit)
		squeezed.emit()


## Each to its place at `speed` - §8у.14: one behind it more than CATCH_FROM
## hurries, up to ×(1 + CATCH_MOST): the formation holds by a wall.
func _drive(speed: float) -> void:
	var places := _places()
	# §8у.14: a place never leaps (a ray of the ring past a thing's corner):
	# its worker's goal goes to it no faster than PLACE_SLEW.
	if _goals.size() != places.size():
		_goals = places.duplicate()
	var step := PLACE_SLEW * pace() * get_physics_process_delta_time()
	for index in workers.size():
		var worker := workers[index]
		_goals[index] = _goals[index].move_toward(places[index], step)
		worker.goal = _goals[index]
		var behind := _flat(worker.global_position).distance_to(_flat(_goals[index]))
		worker.speed = maxf(speed, 0.1) * 1.5 * (1.0 + clampf(behind - CATCH_FROM, 0.0, CATCH_MOST))
		worker.look_at_way = _toward_hero(worker.global_position)


## Each one's place in the formation now, on the open floor (§8у.14).
func _places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	match form:
		Form.LINE:
			var gap := tuned(&"t2boss/line_gap")
			for index in COUNT:
				out.append(_line_at + _line_across * (float(index) - float(COUNT - 1) * 0.5) * gap)
		Form.RING:
			for index in COUNT:
				if _ring_ways.size() == COUNT:
					out.append(_middle + _ring_ways[index] * minf(_radius, _ring_free[index]))
					continue
				var angle := _turn + TAU * float(index) / float(COUNT)
				out.append(_middle + Vector3(cos(angle), 0.0, sin(angle)) * _radius)
		Form.STAR:
			var outer := 0
			for index in COUNT:
				if index == FOREMAN_AT:
					out.append(_middle)
					continue
				var angle := _turn + TAU * float(outer) / float(COUNT - 1)
				out.append(_middle + Vector3(cos(angle), 0.0, sin(angle)) * STAR_RADIUS)
				outer += 1
		_:
			for worker in workers:
				out.append(worker.global_position)
			return out
	# Out of a thing: the ring's and the star's toward their middle (drawn in,
	# never stretched); the line's by the thing's nearest side (toward its middle
	# would slide a place along the line, off its neighbour).
	# (§8ял.8: a laid ring's places are open by its ways' own measure.)
	if form == Form.RING and _ring_ways.size() == COUNT:
		return out
	var slide := form != Form.LINE
	for index in out.size():
		out[index] = _open(out[index], _flat(_middle), _body_of(index), slide)
	return out


# --- the ring over the hall (§8ял.8) ---------------------------------------------

## The ring laid round the hero to the walls (§8ял.8: «почти весь пол внутри»): its middle his spot (RING_SIDE off
## the walls, out of the things: _ring_middle); its ways from there those of RING_WAYS round and the open floor's
## four corners with RING_CLEAR of open floor or more. Of the sets of five - spread evenly over the open ways
## (turned by each of them while all are open), or the four corners and the open way halving the widest gap between
## them - the one whose five on the walls hold the most floor, of those keeping the hero RING_KEEP inside it at
## RING_TO (none keeps him - by a wall, in a corner: the even spread). Each one's open floor its place's most; its
## radius the farthest of them: it closes from there, its places on the walls till it comes in past them.
func _lay_ring() -> void:
	_middle = _ring_middle()
	_ring_ways.clear()
	_ring_free.clear()
	var body := _widest_body()
	var room := arena().grow(-body)
	var far := room.size.length()
	var ways: Array[Vector3] = []
	for k in RING_WAYS:
		var angle := _turn + TAU * float(k) / float(RING_WAYS)
		ways.append(Vector3(cos(angle), 0.0, sin(angle)))
	var corners: Array[Vector3] = []
	for corner: Vector2 in [room.position, Vector2(room.end.x, room.position.y), room.end, Vector2(room.position.x, room.end.y)]:
		var to := Vector3(corner.x, 0.0, corner.y) - _middle
		if to.length() > 0.01:
			corners.append(to.normalized())
			ways.append(to.normalized())
	ways.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _angle_of(a) < _angle_of(b))
	var open_ways: Array[Vector3] = []
	var open_free: Array[float] = []
	for way in ways:
		var free := _middle.distance_to(_open(_middle + way * far, _middle, body, true))
		if free >= RING_CLEAR:
			open_ways.append(way)
			open_free.append(free)
	if open_ways.size() < COUNT:
		_radius = RING_FROM
		return
	var sets: Array = []
	var spread := func(turned: int) -> Array[int]:
		var picks: Array[int] = []
		for index in COUNT:
			picks.append((floori((float(index) + 0.5) * float(open_ways.size()) / float(COUNT)) + turned) % open_ways.size())
		picks.sort()
		return picks
	sets.append(spread.call(0))
	if open_ways.size() == ways.size():
		for turned in range(1, open_ways.size()):
			sets.append(spread.call(turned))
	var at_corners: Array[int] = []
	for corner in corners:
		var found := open_ways.find(corner)
		if found >= 0:
			at_corners.append(found)
	if at_corners.size() == 4:
		at_corners.sort()
		var widest := -1.0
		var fifth := -1
		for index in 4:
			var from := at_corners[index]
			var to := at_corners[(index + 1) % 4]
			var gap := wrapf(_angle_of(open_ways[to]) - _angle_of(open_ways[from]), 0.0, TAU)
			if gap > widest:
				var halfway := wrapf(_angle_of(open_ways[from]) + gap * 0.5, 0.0, TAU)
				var best := -1
				for k in open_ways.size():
					if at_corners.has(k):
						continue
					if best < 0 or absf(angle_difference(_angle_of(open_ways[k]), halfway)) < absf(angle_difference(_angle_of(open_ways[best]), halfway)):
						best = k
				if best >= 0:
					widest = gap
					fifth = best
		if fifth >= 0:
			var picks: Array[int] = at_corners.duplicate()
			picks.append(fifth)
			picks.sort()
			sets.append(picks)
	var chosen: Array = sets[0]
	var most := -1.0
	for picks: Array in sets:
		var walls := PackedVector2Array()
		var small := PackedVector2Array()
		for pick: int in picks:
			var on := _middle + open_ways[pick] * open_free[pick]
			var near := _middle + open_ways[pick] * minf(RING_TO, open_free[pick])
			walls.append(Vector2(on.x, on.z))
			small.append(Vector2(near.x, near.z))
		if _keeps(small, Vector2(_middle.x, _middle.z)) < RING_KEEP:
			continue
		var area := _area(walls)
		if area > most:
			most = area
			chosen = picks
	for pick: int in chosen:
		_ring_ways.append(open_ways[pick])
		_ring_free.append(open_free[pick])
	_radius = maxf(_ring_free.max(), RING_TO)


## A flat way's angle (0..TAU) from _turn: the ring's order round its middle.
func _angle_of(way: Vector3) -> float:
	return wrapf(atan2(way.z, way.x) - _turn, 0.0, TAU)


## How far `point` is inside `polygon` (its nearest side; negative outside).
static func _keeps(polygon: PackedVector2Array, point: Vector2) -> float:
	var nearest := INF
	for index in polygon.size():
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)))
	return nearest if Geometry2D.is_point_in_polygon(point, polygon) else -nearest


## A polygon's area.
static func _area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for index in polygon.size():
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		twice += a.x * b.y - b.x * a.y
	return absf(twice) * 0.5


## The ring's middle: the hero's spot, RING_SIDE in from the walls (a worker's
## body beside him), out of the room's things (the nearest open spot).
func _ring_middle() -> Vector3:
	var hero := _hero_flat()
	var room := arena().grow(-RING_SIDE)
	if room.size.x > 0.0 and room.size.y > 0.0:
		hero = Vector3(clampf(hero.x, room.position.x, room.end.x), 0.0, clampf(hero.z, room.position.y, room.end.y))
	return _open_point(hero)


## The widest of their bodies (and room).
func _widest_body() -> float:
	var widest := PLACE_BODY + PLACE_ROOM
	for index in workers.size():
		widest = maxf(widest, _body_of(index))
	return widest


## A ring's chains as long as their two places are apart (RING_LINK_MIN at least):
## taut where the five stand at their places, along the walls too.
func _ring_lengths(places: Array[Vector3]) -> void:
	if places.size() != COUNT or chains.size() != COUNT:
		return
	for index in COUNT:
		var apart := _flat(places[index]).distance_to(_flat(places[(index + 1) % COUNT]))
		chains[index].length = maxf(apart, RING_LINK_MIN)


# --- the billets (§8ял.8) ----------------------------------------------------------

## Outside a break (gathering or running), the hero farther than t2boss/throw_from
## from every worker: the next of them with a free hand (can_throw) throws a
## billet at his spot - from phase t2boss/throw_pair_from two at once, the second
## where he runs to; one throw each t2boss/throw_period for the Brigade.
func _tick_throw(delta: float) -> void:
	_throw_left = maxf(_throw_left - delta, 0.0)
	if form == Form.BREAK or _throw_left > 0.0 or not is_instance_valid(target) or not is_inside_tree():
		return
	var hero := _hero_flat()
	if nearest_to_hero() <= tuned(&"t2boss/throw_from"):
		return
	var count := 2 if phase >= roundi(tuned(&"t2boss/throw_pair_from")) else 1
	var thrown: Array[BrigadeWorker] = []
	for _try in workers.size():
		var worker := workers[_throw_next % workers.size()]
		_throw_next = (_throw_next + 1) % workers.size()
		if not can_throw(worker):
			continue
		throw_billet(worker, hero if thrown.is_empty() else _second_spot(worker, hero))
		thrown.append(worker)
		if thrown.size() >= count:
			break
	if not thrown.is_empty():
		_throw_left = tuned(&"t2boss/throw_period")


## 31.8b (the lead): `worker` has a hand free to throw - not stunned and no taut
## chain held while its formation runs (the line's two ends hold one: they throw).
func can_throw(worker: BrigadeWorker) -> bool:
	if worker.is_stunned():
		return false
	if not running:
		return true
	if form == Form.LINE:
		var at := workers.find(worker)
		if at == 0 or at == workers.size() - 1:
			return true
	for chain in chains:
		if (chain.a == worker or chain.b == worker) and chain.is_taut():
			return false
	return true


## The second billet's spot: where the hero runs to over its flight, or (him
## standing) THROW_SIDE beside him across the way from `worker`.
func _second_spot(worker: BrigadeWorker, hero: Vector3) -> Vector3:
	var body := target as CharacterBody3D
	var run := _flat(body.velocity) if body != null else Vector3.ZERO
	if run.length() >= THROW_LEAD_FROM:
		return hero + run * tuned(&"t2boss/throw_warn")
	var from := _flat(worker.global_position) - hero
	var side := from.cross(Vector3.UP).normalized() if from.length() > 0.01 else Vector3.RIGHT
	return hero + side * THROW_SIDE * (1.0 if _rng.randf() < 0.5 else -1.0)


## The flat distance from the hero to the nearest worker (INF without one).
func nearest_to_hero() -> float:
	var hero := _hero_flat()
	var nearest := INF
	for worker in workers:
		nearest = minf(nearest, _flat(worker.global_position).distance_to(hero))
	return nearest


## `worker` throws a billet from its hand at the floor at `at` (its red circle
## there till it lands).
func throw_billet(worker: BrigadeWorker, at: Vector3) -> BrigadeBillet:
	var billet := BrigadeBillet.new().setup(self, worker.global_position + Vector3(0.0, THROW_HAND, 0.0), _flat(at), tuned(&"t2boss/throw_warn"), tuned(&"t2boss/throw_radius"), tuned(&"t2boss/throw_damage") * Enemy.damage_scale_of(null), tuned(&"t2boss/throw_knockback"))
	billet.thrower = worker
	add_child(billet)
	throws += 1
	worker.look_at_way = _toward_hero(worker.global_position)
	threw.emit(billet)
	return billet


## The body's radius of worker `index` (and a little room).
func _body_of(index: int) -> float:
	var worker: BrigadeWorker = workers[index] if index < workers.size() else null
	return (worker.body_radius if worker != null else PLACE_BODY) + PLACE_ROOM


## §8у.14: `place` kept on the open floor with a body of `body` round it.
## `slide` (the ring, the star): seen from `toward`, the formation's middle -
## the last open point on the way from the middle out to it (a wall or a thing
## stops it: the ring flattens on them, drawn in, never stretched, never behind
## a thing from its middle). Else (the line): inside the room's walls (clamped:
## along a wall), out of its things by their nearest side.
func _open(place: Vector3, toward: Vector3, body: float, slide: bool = false) -> Vector3:
	var room := arena().grow(-body)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return _flat(place)
	var blocks: Array[Rect2] = []
	if nav != null:
		var layout := nav.layout()
		for index in layout.obstacles.size():
			if not layout.is_broken(index):
				blocks.append(layout.obstacles[index].grow(body))
	if slide:
		var from := Vector2(toward.x, toward.z)
		var to := Vector2(place.x, place.z)
		var seen := from
		var steps := ceili(from.distance_to(to) / SLIDE_STEP)
		for step in range(1, steps + 1):
			var point := from.lerp(to, float(step) / float(steps))
			if not room.has_point(point) or _in_any(blocks, point):
				break
			seen = point
		return Vector3(seen.x, 0.0, seen.y)
	var at := Vector2(clampf(place.x, room.position.x, room.end.x), clampf(place.z, room.position.y, room.end.y))
	for block in blocks:
		if block.has_point(at):
			at = _out_of(block, at, room)
	return Vector3(at.x, 0.0, at.y)


## The point of `block`'s sides nearest `at` that is still in `room`.
static func _out_of(block: Rect2, at: Vector2, room: Rect2) -> Vector2:
	var best := at
	var best_distance := INF
	for side: Vector2 in [
		Vector2(block.position.x, at.y), Vector2(block.end.x, at.y),
		Vector2(at.x, block.position.y), Vector2(at.x, block.end.y),
	]:
		if not room.grow(0.001).has_point(side):
			continue
		var distance := side.distance_to(at)
		if distance < best_distance:
			best_distance = distance
			best = side
	return best


## `point` on the open floor (a worker's body round it): itself, or the nearest
## open spot (a middle by the things: the ring's at the hero by the cabinets).
func _open_point(point: Vector3) -> Vector3:
	if nav == null:
		return point
	var widest := PLACE_BODY
	for index in workers.size():
		widest = maxf(widest, _body_of(index))
	var body := nav.with_radius(widest)
	if body.is_walkable_line(point, point):
		return point
	var open := body.nearest_open(Vector2(point.x, point.z))
	return Vector3(open.x, 0.0, open.y)


static func _in_any(blocks: Array[Rect2], at: Vector2) -> bool:
	for block in blocks:
		if block.has_point(at):
			return true
	return false


## LINE: across the arena's long way, at the end of it farther from the hero,
## walking at him; its middle across at the hero's (its ends and their bodies
## inside the walls). Its across set here, once (§8у.14).
func _place_line() -> void:
	_lay_line()
	_line_across = _line_way.cross(Vector3.UP).normalized()


func _lay_line() -> void:
	var room := arena()
	var long_x := room.size.x >= room.size.y
	var hero := _hero_flat()
	var half := float(COUNT - 1) * 0.5 * tuned(&"t2boss/line_gap") + PLACE_BODY + PLACE_ROOM
	# §8у.14: in a room with less than LINE_SHIFT_MIN each side of it (the
	# hall: 1.3 m) the line goes down the middle - following the hero there only
	# pushed an end into the long walls' machine rows.
	if long_x:
		var from_left := hero.x > room.get_center().x
		_line_way = Vector3.RIGHT if from_left else Vector3.LEFT
		var z := clampf(hero.z, room.position.y + half, room.end.y - half) if room.size.y - half * 2.0 >= LINE_SHIFT_MIN * 2.0 else room.get_center().y
		_line_at = Vector3((room.position.x + WALL_MARGIN) if from_left else (room.end.x - WALL_MARGIN), 0.0, z)
	else:
		var from_top := hero.z > room.get_center().y
		_line_way = Vector3.BACK if from_top else Vector3.FORWARD
		var x := clampf(hero.x, room.position.x + half, room.end.x - half) if room.size.x - half * 2.0 >= LINE_SHIFT_MIN * 2.0 else room.get_center().x
		_line_at = Vector3(x, 0.0, (room.position.y + WALL_MARGIN) if from_top else (room.end.y - WALL_MARGIN))


func _past_wall(at: Vector3, way: Vector3) -> bool:
	var room := arena()
	if absf(way.x) > 0.5:
		return at.x >= room.end.x - WALL_MARGIN if way.x > 0.0 else at.x <= room.position.x + WALL_MARGIN
	return at.z >= room.end.y - WALL_MARGIN if way.z > 0.0 else at.z <= room.position.y + WALL_MARGIN


## The chain's pieces for `which`: line and break - neighbours; ring - neighbours
## closed; star - spokes from the foreman.
func _link(which: Form) -> void:
	for chain in chains:
		chain.queue_free()
	chains.clear()
	match which:
		Form.STAR:
			for index in COUNT:
				if index != FOREMAN_AT:
					chains.append(_chain(workers[FOREMAN_AT], workers[index], STAR_RADIUS))
		Form.RING:
			for index in COUNT:
				chains.append(_chain(workers[index], workers[(index + 1) % COUNT], chord(RING_FROM, COUNT)))
		_:
			for index in COUNT - 1:
				chains.append(_chain(workers[index], workers[index + 1], tuned(&"t2boss/line_gap")))


func _chain(from: BrigadeWorker, to: BrigadeWorker, length: float) -> BrigadeChain:
	var chain := BrigadeChain.new()
	chain.name = "Chain_%s_%s" % [from.name, to.name]
	chain.a = from
	chain.b = to
	chain.length = length
	chain.damage = tuned(&"t2boss/chain_damage") * Enemy.damage_scale_of(null)
	chain.knockback = tuned(&"t2boss/chain_knockback")
	chain.source = self
	add_child(chain)
	return chain


## §8у.13: the star's telegraph - its circle on the floor at the middle while the
## foreman walks there (red: danger).
func _show_telegraph(on: bool) -> void:
	if on and _telegraph == null:
		_telegraph = MeshInstance3D.new()
		_telegraph.name = "StarTelegraph"
		var ring := TorusMesh.new()
		ring.inner_radius = STAR_RADIUS - 0.08
		ring.outer_radius = STAR_RADIUS + 0.08
		ring.rings = 48
		ring.ring_segments = 4
		_telegraph.mesh = ring
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Palette.DANGER
		# §8як.11: seen through a column too.
		SeeThrough.show_through(glow, Palette.DANGER)
		_telegraph.material_override = glow
		_telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_telegraph.top_level = true
		add_child(_telegraph)
	if _telegraph != null:
		_telegraph.visible = on
		_telegraph.global_position = Vector3(_middle.x, 0.04, _middle.z)


func _check_phase() -> void:
	var now := phase_of(share())
	if now > phase:
		phase = now
		_order_at = 0
		phase_changed.emit(phase)


func _hero_flat() -> Vector3:
	return _flat(target.global_position) if is_instance_valid(target) else _flat(global_position)


func _center() -> Vector3:
	var room := arena()
	var middle := room.get_center()
	if nav != null:
		middle = nav.nearest_open(middle)
	return Vector3(middle.x, 0.0, middle.y)


## `point` moved in from the walls by half of `reach` (not all of it: the hero
## by a wall stays near the ring's middle, the ring flattening on the wall).
func _clamped(point: Vector3, reach: float) -> Vector3:
	var room := arena().grow(-reach * 0.5)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return _flat(_center())
	return Vector3(clampf(point.x, room.position.x, room.end.x), 0.0, clampf(point.z, room.position.y, room.end.y))


func _toward_hero(from: Vector3) -> Vector3:
	var way := _hero_flat() - _flat(from)
	return way.normalized() if way.length() > 0.1 else Vector3.ZERO


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


# --- the bar -------------------------------------------------------------------

## §8у.13: a hit on `worker` - its body topped up, the bar taking what this hit
## adds to the most of its action (×1.25 in a break, the foreman ×1.5 in the star).
func _on_worker_hit(hit: HitInfo, worker: BrigadeWorker) -> void:
	worker.refill()
	if not is_active():
		return
	var amount := bar_amount(hit, worker, takes(worker))
	if amount > 0.0:
		health.apply_hit(HitInfo.make(amount, hit.kind, hit.source, hit.direction, 0.0, hit.tag))
		# §8у.13: every 150 taken -5 % of the plan («срыв плана»).
		_taken += amount
		var every := tuned(&"t2boss/plan_cut_every")
		while every > 0.0 and _taken >= every:
			_taken -= every
			add_plan(-tuned(&"t2boss/plan_cut"))


## What a hit on `worker` is worth now: ×1.25 in a break, the foreman ×1.5 in
## the star (§8у.3).
func takes(worker: BrigadeWorker) -> float:
	if form == Form.BREAK:
		return overheat.takes() if overheat.active else BREAK_TAKES
	if form == Form.STAR and worker == foreman():
		return STAR_FOREMAN_TAKES
	return 1.0


## What a hit of `hit.amount` (× `scale`) on `worker` takes from the bar
## (§8у.13): its action (one kind and tag in this physics frame, or within
## ACTION_SEC, no body twice) takes its most once.
func bar_amount(hit: HitInfo, worker: Node, scale: float = 1.0) -> float:
	var frame := Engine.get_physics_frames()
	var id := worker.get_instance_id()
	var amount := hit.amount * scale
	var found: Dictionary = {}
	for action in _actions:
		var same: bool = StringName(action["kind"]) == hit.kind and StringName(action["tag"]) == hit.tag
		var near: bool = int(action["frame"]) == frame or (hit.kind != HitInfo.KIND_MELEE and _time - float(action["at"]) <= ACTION_SEC)
		if same and near and not (action["hit"] as Dictionary).has(id):
			found = action
			break
	if found.is_empty():
		found = {"kind": hit.kind, "tag": hit.tag, "at": _time, "frame": frame, "most": 0.0, "hit": {}}
		_actions.append(found)
	(found["hit"] as Dictionary)[id] = true
	var adds := maxf(amount - float(found["most"]), 0.0)
	found["most"] = maxf(float(found["most"]), amount)
	# The old actions go (a second is enough).
	_actions = _actions.filter(func(action: Dictionary) -> bool: return _time - float(action["at"]) <= 1.0)
	return adds


# --- the plan (§8у.4, §8у.13) -----------------------------------------------------

## +plan_rate a second; ahead of time at 100 %; the HUD and the wall's board told.
func _tick_plan(delta: float) -> void:
	if _rush_left > 0.0:
		_rush_left -= delta
		if _rush_left <= 0.0:
			hurry = 1.0
	add_plan(tuned(&"t2boss/plan_rate") * delta)
	_board_hold = maxf(_board_hold - delta, 0.0)
	_shift_hold = maxf(_shift_hold - delta, 0.0)
	_tell_board()


## The plan moved by `percent` (a hit on the hero +10, every 150 taken -5).
func add_plan(percent: float) -> void:
	var before := roundi(plan)
	plan = clampf(plan + percent, 0.0, 100.0)
	plan_peak = maxf(plan_peak, plan)
	if plan >= 100.0:
		_plan_done()
	if roundi(plan) != before:
		plan_changed.emit(plan)
		_tell_bar()


## «ПЛАН ВЫПОЛНЕН ДОСРОЧНО»: ×1.3 for 10 s, the plan back to 40 %, the board
## flashing it, a sound.
func _plan_done() -> void:
	plan = PLAN_AFTER_DONE
	rushes += 1
	hurry = RUSH
	_rush_left = RUSH_SEC
	plan_done.emit()
	var board := _plan_board()
	if board is ShiftBoard:
		# No. 51: «досрочно» the shift's board's moment; the wall's events go on.
		_shift_hold = PLAN_DONE_SHOWN
		_shift_text = ""
	else:
		_board_hold = PLAN_DONE_SHOWN
		_board_own = true
		_board_text = ""
	if board != null:
		board.show_still(Strings.of(PLAN_DONE_TEXT))
		board.flash(PLAN_DONE_FLASH)
	_sound(PLAN_DONE_SOUND)


## The wall's board: «ПЛАН СМЕНЫ: N %», still (not after «досрочно» a moment).
## No. 51: with the shift's board in the room «ПЛАН N %» (HUD_PLAN) there, and the
## wall's board, its event over, back to its own slogans.
func _tell_board() -> void:
	var shift := _shift()
	if shift != null:
		if _shift_hold <= 0.0:
			var line := Strings.of(SHIFT_PLAN) % roundi(plan)
			if line != _shift_text:
				_shift_text = line
				shift.show_still(line)
		var wall := _board()
		if wall != null and _board_hold <= 0.0 and wall.still and not _falling:
			wall.still = false
		return
	if _board_hold > 0.0:
		return
	var board := _board()
	if board == null:
		return
	var text := Strings.of(PLAN_SHIFT) % roundi(plan)
	if text != _board_text:
		_board_text = text
		board.show_still(text)


## Task 28 (the lead): an event of the foreman's board on the wall's too - its
## full text (BrigadeBoard: its lines joined by « · ») for `seconds`, a long one
## run through; never over a moment of its own (_board_own) nor after its fall;
## an `urgent` one (a fail) cuts another event's, a slogan never does.
func show_on_wall(text: String, seconds: float, urgent: bool = false) -> void:
	if text.is_empty() or _falling or (health != null and health.is_dead()) or (_board_hold > 0.0 and (_board_own or not urgent)):
		return
	var board := _board()
	if board == null:
		return
	_board_hold = seconds if board.fits(text) else maxf(seconds, float(text.length()) / LedBoard.CHARS_PER_SEC)
	_board_own = false
	board.show_still(text)
	_board_text = ""


## The board of the plan, «досрочно» and the plan failed: the shift's (No. 51) when
## the room has it, else the wall's (dev3's: no branch of its own).
func _plan_board() -> LedBoard:
	var shift := _shift()
	return shift if shift != null else _board()


## No. 51: the room's shift board (ShiftBoard), found once; null without one.
func _shift() -> ShiftBoard:
	if shift_board != null and is_instance_valid(shift_board):
		return shift_board
	shift_board = null
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if node is ShiftBoard and _flat((node as Node3D).global_position).distance_to(_flat(global_position)) < 30.0:
			shift_board = node
			break
	return shift_board


## The room's board nearest it (the wall's: the events; the plan's without a
## shift board), found once.
func _board() -> LedBoard:
	if plan_board != null and is_instance_valid(plan_board):
		return plan_board
	plan_board = null
	if not is_inside_tree():
		return null
	var best := INF
	for node in get_tree().get_nodes_in_group(LedBoard.GROUP):
		var board := node as LedBoard
		if board == null or board is HallBoard or board is ShiftBoard:
			continue
		var distance := _flat(board.global_position).distance_to(_flat(global_position))
		if distance < best and distance < 30.0:
			best = distance
			plan_board = board
	return plan_board


func _on_player_hit(hit: HitInfo) -> void:
	if is_active() and is_inside_tree():
		add_plan(tuned(&"t2boss/plan_hit"))
		# §8ц.1: the hero's damage by formation, for the house's memory.
		if form != Form.BREAK and hit != null:
			hurt_by[form] = float(hurt_by.get(form, 0.0)) + hit.amount


## §8ц.1: the formation that hurt the hero most this fight ("line", "ring",
## "star"; "" none).
func worst_form() -> String:
	var worst := ""
	var most := 0.0
	for which: Form in hurt_by:
		if float(hurt_by[which]) > most:
			most = float(hurt_by[which])
			worst = String(FORM_NAMES.get(which, ""))
	return worst


## §8ц.2: the formation of `name` (FORM_NAMES; BREAK none).
static func form_of(form_name: String) -> Form:
	for which: Form in FORM_NAMES:
		if FORM_NAMES[which] == form_name:
			return which
	return Form.BREAK


func _sound(sound: StringName) -> void:
	if _audio == null or not is_instance_valid(_audio):
		_audio = null
		for node in get_tree().root.find_children("*", "Node", true, false):
			if node is AudioDirector:
				_audio = node
				break
	if _audio != null:
		(_audio as AudioDirector).play(sound)


# --- the stun (§8у.5, §8у.13) -------------------------------------------------------

## A thrown one into a worker stuns it (as a drum's shot).
func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	if victim is BrigadeWorker and workers.has(victim):
		(victim as BrigadeWorker).take_stun()


func _on_worker_stunned(worker: BrigadeWorker) -> void:
	worker_stunned.emit(worker)


# --- the captions (§8у.13) ----------------------------------------------------------

## Says `text` over the foreman for LINE_SEC.
func say(text: String) -> void:
	if _line == null or text.is_empty():
		return
	_line.text = text
	_line.visible = true
	_line.modulate = COLOR_LINE
	_line_left = LINE_SEC
	line_said.emit(text)


## One of the lines `pattern` % 1, 2... at random.
func say_one(pattern: String) -> void:
	if pattern.is_empty():
		return
	var keys := LedBoard.numbered(pattern)
	if not keys.is_empty():
		say(Strings.of(keys[_rng.randi_range(0, keys.size() - 1)]))


## The caption over the foreman, fading.
func line_text() -> String:
	return _line.text if _line != null and _line.visible else ""


func _tick_line(delta: float) -> void:
	var boss := foreman()
	if _line != null and boss != null:
		_line.global_position = boss.global_position + Vector3(0.0, LINE_HEIGHT, 0.0)
	if _line_left <= 0.0:
		return
	_line_left -= delta
	_line.modulate = Color(COLOR_LINE, clampf(_line_left / LINE_FADE, 0.0, 1.0))
	if _line_left <= 0.0:
		_line.visible = false


# --- the fall (§8у.8) ---------------------------------------------------------------

## True from its bar out to its fall played through.
func is_falling() -> bool:
	return _falling


## The chain bursts link by link (a piece each FALL_LINK_SEC), they go down
## (their death's pose, not dead: it waits for the next run), the board «ПЛАН
## СОРВАН»; `fell` after FALL_SEC.
func _tick_fall(delta: float) -> void:
	_fall_left -= delta
	var gone := int((FALL_SEC - _fall_left) / FALL_LINK_SEC)
	for index in chains.size():
		if index < gone and is_instance_valid(chains[index]) and chains[index].visible:
			chains[index].visible = false
			chains[index].set_physics_process(false)
	if _fall_left <= 0.0:
		_falling = false
		fell.emit()


func _on_died(_hit: HitInfo) -> void:
	_tell_bar()
	_show_telegraph(false)
	# §8ял.8: its billets in the air and lying go with it.
	for child in get_children():
		if child is BrigadeBillet:
			child.queue_free()
	running = false
	held = false
	for chain in chains:
		chain.moving = false
	for worker in workers:
		worker.goal = worker.global_position
		worker.speed = 0.0
		worker.fall_down()
	say(Strings.of(FALL_LINE))
	# (No. 51: the plan failed on the shift's board when the room has it.)
	var board := _plan_board()
	if board != null:
		board.show_still(Strings.of(FALL_TEXT))
		board.flash(PLAN_DONE_FLASH)
	_falling = true
	_fall_left = FALL_SEC
