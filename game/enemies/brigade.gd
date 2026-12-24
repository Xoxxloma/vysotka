## «Бригада коммунистического труда» (§8у, D-062), tier 2's boss: five worker robots on one chain (BrigadeWorker,
## the foreman the middle one) and one bar «Бригада» for all; one action of the hero's takes from it once, its most
## on any worker (§8у.13). The wave director and the run see one enemy: this root, an Actor with no shape and no
## collision layers (its Health; setup(), spawn_in()); its moments' sounds - brigade_sounds.gd.
class_name Brigade
extends Actor
# Formations (§8у.3, §8у.6, §8у.13), each gathered (chain slack, harmless), then run (taut and moving: it strikes):
# - LINE: across the arena, walking at the hero, turning at the wall - t2boss/line_passes passes;
# - RING: laid round the hero to the walls, closing to RING_TO, its squeeze striking him;
# - STAR: the foreman in the middle, four spokes round him at t2boss/star_turn, the foreman taking more; it stands
#   t2boss/star_settle formed, then he walks at the hero and shoves him off (§8яц.2, StarPush);
# - PENDULUM, SCISSORS (§8у.15): their own files, children in `shapes`, from phase 2 (PHASE_2_ORDER).
# Between them the gather's short break, the ends throwing billets (child Series: regroups, combos); after N
# formations the overheat (§8яц.1, child Overheat). Phases by the bar: line and ring, then the star too, then all at
# random, never the same twice; from phase 2 breaks let in Stakhanovites (`call_in`; none while t2boss/extras_max
# stand, §8у.14).
# §8у.14: the line's across is set once as it is laid; every place is kept on the open floor with its worker's body
# round it (OpenFloor.open) - the line goes along a wall, the ring flattens on it. Its parts (no nodes): OpenFloor,
# Ring (laid over the hall, its squeeze), Bar (one action takes its most once), PlanBoards (the plan on the boards).
# §8ял.8: one knob t2boss/speed on all its moves (pace()); a formation's warning never under t2boss/*_warn_min; a
# gathering runs once nobody gets nearer (GATHER_STALL); a formation torn only by stuns within it; billets
# (BrigadeBillet, §8яц.9) at a hero farther than t2boss/throw_from, by workers with no taut chain.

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

enum Form { BREAK, LINE, RING, STAR, PENDULUM, SCISSORS }

const SCENE := "res://enemies/brigade.tscn"
const ROLE := &"brigade"
## The run's log finds it by this group (§8у.11).
const GROUP := &"brigades"
const COUNT := 5
## The foreman: the middle one of the chain.
const FOREMAN_AT := 2
## The bar's title in the HUD (the strings table).
const BAR_TITLE := &"HUD_BRIGADE"
## Its knobs' defaults (§8у.14: 3600 health; §8у.2-3).
const TUNING: Dictionary[StringName, float] = {
	&"t2boss/hp": 3600.0,
	# §8у.8: its men down, they go away over this, the Brigade with them.
	&"t2boss/vanish_sec": 0.4,
	# §8у.14: a break lets in no Stakhanovite while this many stand (or come).
	&"t2boss/extras_max": 3.0,
	# Stakhanovites at every this-th break of phases 2-3.
	&"t2boss/extras_every": 2.0,
	&"t2boss/chain_damage": 20.0,
	&"t2boss/chain_knockback": 9.0,
	&"t2boss/line_gap": 3.0,
	# §8ял.8: its pace on all its moves (×speed/3: the numbers below at 3); the break (phase 1, the others by
	# BREAK_SHARE).
	&"t2boss/speed": 3.0,
	# Between formations only the gather's break, nothing more taken in it.
	&"t2boss/break_sec": 0.3,
	&"t2boss/break_takes": 1.0,
	# §8ял.8: each move's own number (m/s, °/s, passes, s).
	&"t2boss/line_speed": 16.0,
	&"t2boss/line_passes": 3.0,
	&"t2boss/ring_close": 7.0,
	&"t2boss/ring_hold": 0.3,
	&"t2boss/star_turn": 240.0,
	# §8яц.2: the star's run (s) and the foreman's walk at the hero in it (m/s × its pace).
	&"t2boss/star_sec": 4.0,
	&"t2boss/star_walk": 3.5,
	&"t2boss/gather_speed": 18.0,
	# A formation's warning in seconds, never cut by its pace.
	&"t2boss/line_warn_min": 0.5,
	&"t2boss/ring_warn_min": 0.6,
	&"t2boss/star_warn_min": 0.9,
	&"t2boss/star_settle": 0.75,
	# §8ял.8: the billets.
	&"t2boss/throw_from": 4.0,
	&"t2boss/throw_radius": 1.2,  # its fire the same circle
	&"t2boss/throw_warn": 0.6,
	# §8у.15: the Brigade throws once in this many seconds.
	&"t2boss/throw_period": 1.5,
	&"t2boss/throw_pair_from": 2.0,
	&"t2boss/throw_damage": 15.0,
	&"t2boss/throw_knockback": 9.0,
	# §8у.13: the plan - a counter of the hero's mistakes.
	&"t2boss/plan_rate": 0.5,
	&"t2boss/plan_cut": 5.0,
	&"t2boss/plan_cut_every": 150.0,
	&"t2boss/plan_hit": 10.0,
	# §8у.13: a drum's shot or a thrown one stuns a worker, then it is immune a while.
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
## The shift's board's line, the foreman's board's «ПЛАН N %».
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
const FORM_LINES: Dictionary = {Form.LINE: "BOSS2_FORM_LINE_%d", Form.RING: "BOSS2_FORM_RING_%d", Form.STAR: "BOSS2_FORM_STAR_%d", Form.PENDULUM: "BOSS2_FORM_PENDULUM_%d", Form.SCISSORS: "BOSS2_FORM_SCISSORS_%d"}
## §8ц.2: the formations' names in the house's memory; the board's line as the remembered one comes first,
## shown this long.
const FORM_NAMES: Dictionary = {Form.LINE: "line", Form.RING: "ring", Form.STAR: "star", Form.PENDULUM: "pendulum", Form.SCISSORS: "scissors"}
const EXPERIENCE_TEXT := &"LED_EXPERIENCE"
## §8ц.8: the foreman's own line on the remembered formation, in place of its shout.
const REMEMBER_LINES: Dictionary = {Form.LINE: "BOSS2_REMEMBER_LINE_%d", Form.RING: "BOSS2_REMEMBER_RING_%d", Form.STAR: "BOSS2_REMEMBER_STAR_%d", Form.PENDULUM: "BOSS2_REMEMBER_PENDULUM_%d", Form.SCISSORS: "BOSS2_REMEMBER_SCISSORS_%d"}
const EXPERIENCE_SHOWN := 3.0
const PLAN_DONE_LINES := "BOSS2_PLAN_DONE_%d"
const BREAK_LINES := "BOSS2_BREAK_%d"
const FALL_LINES := "BOSS2_FALL_%d"
## §8у.8: the fall - the chain bursts link by link, they go down, «ПЛАН СОРВАН».
const FALL_TEXT := &"LED_PLAN_FAILED"
const FALL_LINK_SEC := 0.18
const FALL_SEC := 2.5
## The phases by the bar's share (§8у.6): 2 from, 3 from.
const PHASE_2_FROM := 0.66
const PHASE_3_FROM := 0.33
## Each phase's break (§8ял.8: a share of the knob's) and pace.
const BREAK_SHARE: Array[float] = [1.0, 0.75, 0.5]
const PACE: Array[float] = [1.0, 1.0, 1.15]
## The foreman in the star takes ×1.5 (a break t2boss/break_takes).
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
## A ring's chain no shorter than this (two bodies side by side and room).
const RING_LINK_MIN := 1.6
## STAR (§8у.13: radius 5 m, through the columns): its turn a second (rad),
## its run's length (t2boss/star_sec).
const STAR_RADIUS := 5.0
## Phases 2-3: the Stakhanovites a break lets in.
const BREAK_EXTRAS := 2
## §8у.15: phase 2's order - the pendulum and the scissors among the others.
const PHASE_2_ORDER: Array[Form] = [Form.PENDULUM, Form.LINE, Form.SCISSORS, Form.RING, Form.STAR]

## The five, the foreman at FOREMAN_AT.
var workers: Array[BrigadeWorker] = []
## The chain's pieces now (by the formation: line - neighbours, ring - closed,
## star - spokes from the foreman).
var chains: Array[BrigadeChain] = []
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
## §8ц.2: the formation that hurt the hero most last time - the first one (RunDirector sets it; BREAK none). The
## hero's damage by formation.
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
## The wall's board of the plan (the room's board nearest; null without one), found once (PlanBoards).
var plan_board: LedBoard
var _torn_now: bool = false
## §8у.7: its entrance holds it (BrigadeIntro): it stands, its plan waits.
var held: bool = false
var _line: Label3D
var _line_left: float = 0.0
var _said_any_break: bool = false
var _fall_left: float = -1.0
var _falling: bool = false
## Its fall played through: what is left of its going away; -1 not yet.
var _vanish_left: float = -1.0
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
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
## §8ял.8: a gathering's stall - each one's nearest to its place so far, the
## time none got nearer.
var _gather_best: Array[float] = []
var _stall_left: float = 0.0
## §8ял.8: the workers stunned as this formation began (their stuns tear nothing).
var _stale_stuns: Array[BrigadeWorker] = []
## §8ял.8: the billets thrown (its child Throws throws them).
var throws: int = 0
## This formation's warning left (its gathering lasts it at least).
var _warn_left: float = 0.0
## The star formed - its stand before it turns, s (-1 not formed yet).
var _settle_left: float = -1.0
## The breaks of phases 2-3 so far (Stakhanovites at every extras_every-th).
var _late_breaks: int = 0
## §8яц.1: the overheat after N formations (its seconds by after()); §8яц.2 the star's shove.
const Overheat := preload("res://enemies/brigade_long_break.gd")
const StarPush := preload("res://enemies/brigade_star_push.gd")
var overheat: Overheat
## The series - regroups, combos, the gathers' billets (its child Series).
const Series := preload("res://enemies/brigade_series.gd")
var series: Series
## §8у.15: the formations of their own files, its children by Form; the billets' child.
const SHAPES: Dictionary = {Form.PENDULUM: preload("res://enemies/brigade_pendulum.gd"), Form.SCISSORS: preload("res://enemies/brigade_scissors.gd")}
var shapes: Dictionary = {}
## Its parts (no nodes) and its signs' look.
const OpenFloor := preload("res://enemies/brigade_floor.gd")
const Ring := preload("res://enemies/brigade_ring.gd")
const Bar := preload("res://enemies/brigade_bar.gd")
const PlanBoards := preload("res://enemies/brigade_plan.gd")
const SIGNS := preload("res://enemies/brigade_signs_look.gd")
const SPOKEN := preload("res://text/spoken.gd")
var open_floor: OpenFloor
var ring: Ring
var bar: Bar
var plan_boards: PlanBoards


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


func _init() -> void:
	role = ROLE
	traits.assign([Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.MARK_PROOF])
	open_floor = OpenFloor.new(self)
	ring = Ring.new(self)
	bar = Bar.new(self)
	plan_boards = PlanBoards.new(self)


func _ready() -> void:
	add_to_group(GROUP)
	# Never the clock (a ring of another turn each run): a run and a test replay; the director gives it the run's
	# (seed_rng).
	seed_rng(DEFAULT_SEED)
	# Its knobs known (F1, a test's read) from its coming in, each by its own
	# default - not first read with another's (a held Brigade reads its speed
	# only as it moves).
	for key: StringName in TUNING:
		tuned(key)
	health = get_node(^"Health") as Health
	health.set_max_hp(tuned(&"t2boss/hp"))
	health.restore_to(1.0)
	health.changed.connect(func(_hp: float, _max: float) -> void:
		bar_changed.emit(share())
		tell_bar()
		_check_phase())
	health.died.connect(_on_died)
	var scene := load(BrigadeWorker.SCENE) as PackedScene
	for index: int in COUNT:
		var worker := scene.instantiate() as BrigadeWorker
		worker.name = "Foreman" if index == FOREMAN_AT else "Worker%d" % index
		worker.foreman = index == FOREMAN_AT
		if target != null:
			worker.setup(target, nav)
		worker.position = Vector3((float(index) - float(COUNT - 1) * 0.5) * tuned(&"t2boss/line_gap"), 0.0, 0.0)
		add_child(worker)
		worker.health.damaged.connect(bar.hit_on.bind(worker))
		workers.append(worker)
	_link(Form.LINE)
	overheat = Overheat.new()
	add_child(overheat)
	series = Series.new()
	add_child(series)
	add_child(StarPush.new())
	series.thrower = Series.THROWS.new()
	add_child(series.thrower)
	for which: Form in SHAPES:
		shapes[which] = SHAPES[which].new()
		add_child(shapes[which])
	_bar_told = true
	tell_bar()
	Events.player_hit.connect(_on_player_hit)
	for worker: BrigadeWorker in workers:
		# §8у.5: a worker stunned is its own (two at once tear the formation).
		worker.stunned.connect(worker_stunned.emit.bind(worker))
	_line = SIGNS.line_label(COLOR_LINE)
	add_child(_line)
	formation_started.connect(func(which: Form) -> void: say_one((REMEMBER_LINES if _remembered_now else FORM_LINES).get(which, "")))
	plan_done.connect(func() -> void: say_one(PLAN_DONE_LINES))
	# Moved by its spawner (out and in again): its bar told again.
	tree_entered.connect(tell_bar)
	begin_break(_break_sec())



func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


## The HUD's bar «Бригада» (GameHud) and its plan under it, hidden once it is down; §8яд: the marks of its
## phases on it (§8у.6).
func tell_bar() -> void:
	if _bar_told:
		Events.boss_bar_changed.emit(Strings.of(BAR_TITLE), share() if is_active() else -1.0, false, PackedFloat32Array([PHASE_2_FROM, PHASE_3_FROM]))
		Events.boss_plan_changed.emit(plan if is_active() else -1.0)


## Its draws (the ring's and the star's turns, phase 3's formations, its
## lines) from `value` - the run's (RunDirector), the same seed the same fight.
func seed_rng(value: int) -> void:
	_rng.seed = value


## The spawner's (WaveDirector): the hero it is after and the room's way-finding.
func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	nav = p_nav
	for worker: BrigadeWorker in workers:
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


## The break of its phase (§8ял.8): the knob's × BREAK_SHARE.
func _break_sec() -> float:
	return tuned(&"t2boss/break_sec") * BREAK_SHARE[clampi(phase, 1, 3) - 1]


## Its pace now (§8ял.8): t2boss/speed's share of its default × the phase's × its hurry × STUNNED_PACE with one of
## them stunned (§8у.5) - 1 at the defaults in phase 1: each move's knob its own number then.
func pace() -> float:
	return speed() / TUNING[&"t2boss/speed"] * PACE[phase - 1] * hurry * (STUNNED_PACE if stunned_count() > 0 else 1.0)


## §8ял.8: the knob on all its moves (t2boss/speed).
static func speed() -> float:
	return maxf(tuned(&"t2boss/speed"), 0.05)


## The ring's closing (m/s at pace 1), the star's turn (rad/s at pace 1).
static func ring_close() -> float:
	return maxf(tuned(&"t2boss/ring_close"), 0.1)


static func star_turn() -> float:
	return deg_to_rad(tuned(&"t2boss/star_turn"))


## §8ял.8: how many are stunned now by a stun within this formation.
func _fresh_stuns() -> int:
	var count := 0
	for worker: BrigadeWorker in workers:
		count += 1 if worker.is_stunned() and not _stale_stuns.has(worker) else 0
	return count


## How many of them are stunned now.
func stunned_count() -> int:
	var count := 0
	for worker: BrigadeWorker in workers:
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


## Its seconds left (time_left) out now: in a break, the next formation on its next step.
func end_break() -> void: _left = 0.0


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	bar.tick(delta)
	_tick_line(delta)
	if _falling:
		_tick_fall(delta)
		return
	if _vanish_left >= 0.0:
		_tick_vanish(delta)
		return
	if not is_active() or held:
		return
	plan_boards.tick(delta)
	# §8у.5: two stunned at once tear the formation - a break at once, once a
	# formation; §8ял.8: by stuns within it (not two stunned in the break before).
	if form != Form.BREAK and not _torn_now and _fresh_stuns() >= 2:
		_torn_now = true
		torn += 1
		formation_torn.emit()
		_formation_over(true)
	match form:
		Form.BREAK:
			_left -= delta
			if _left <= 0.0:
				var next := next_form()
				if next_override == Form.BREAK:
					series.drawn(next)
				begin_form(next)
		_:
			if not running:
				_gather(delta)
			else:
				_run(delta)
	for chain: BrigadeChain in chains:
		chain.moving = running and form != Form.BREAK


# --- the formations ------------------------------------------------------------

## §8у.6: the next formation - phase 1 line, ring; phase 2 line, ring, star; phase
## 3 at random, never the last one.
func next_form() -> Form:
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
		order = PHASE_2_ORDER
	if phase >= 3:
		var pool := order.filter(func(f: Form) -> bool: return f != _last)
		return pool[_rng.randi_range(0, pool.size() - 1)]
	var next: Form = order[_order_at % order.size()]
	_order_at += 1
	# A combo's second (or a regroup) just ran it - the one after it.
	if next == _last:
		next = order[_order_at % order.size()]
		_order_at += 1
	return next


## Its formation `next` begun now: gathering to its places, its warning (as its break's end brings it).
func begin_form(next: Form) -> void:
	form = next
	_last = next
	running = false
	_torn_now = false
	_squeezed = false
	_gather_left = GATHER_MOST
	# Its warning in seconds, not cut by the pace.
	_warn_left = shapes[next].warn() if shapes.has(next) else tuned({Form.LINE: &"t2boss/line_warn_min", Form.RING: &"t2boss/ring_warn_min", Form.STAR: &"t2boss/star_warn_min"}.get(next, &"t2boss/line_warn_min"))
	_gather_best.clear()
	_stall_left = GATHER_STALL
	_settle_left = -1.0
	_stale_stuns.clear()
	for worker: BrigadeWorker in workers:
		if worker.is_stunned():
			_stale_stuns.append(worker)
	_passes = 0
	_link(next)
	match next:
		Form.LINE:
			_place_line()
		Form.RING:
			_turn = _rng.randf() * TAU
			_middle = open_floor.ring_middle()
			_radius = ring.lay(_middle, _turn)
		Form.STAR:
			_middle = open_floor.clamped(flat(open_floor.center()), STAR_RADIUS)
			_radius = STAR_RADIUS
			_turn = _rng.randf() * TAU
			_show_telegraph(true)
		_ when shapes.has(next):
			shapes[next].begin()
	# §8ц.2: the remembered one - «ОПЫТ УЧТЁН» on the wall's board a moment.
	_remembered_now = remembered != Form.BREAK and next == remembered
	if _remembered_now:
		remembered = Form.BREAK
		plan_boards.experience()
	formation_started.emit(next)


## A formation over (or `torn`): counted (Overheat.after) - the overheat after the series' N-th; else a combo's
## second at once, or the gather's break with the ends' billets; torn - its short window.
func _formation_over(torn: bool = false) -> void:
	var seconds := overheat.after(Series.tuned(&"t2boss/torn_sec") if torn else _break_sec())
	var next := series.next_now(overheat.active or torn)
	if next != Form.BREAK:
		begin_form(next as Form)
		return
	begin_break(seconds)
	if not overheat.active and not torn:
		series.gather_throws()


## Its break of `seconds` now (as a formation's end brings it: the board, the line, the extras of phases 2-3).
func begin_break(seconds: float) -> void:
	form = Form.BREAK
	running = false
	_left = seconds
	_show_telegraph(false)
	for worker: BrigadeWorker in workers:
		worker.goal = worker.global_position
		worker.speed = 0.0
		worker.look_at_way = toward_hero(worker.global_position)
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
	# At every extras_every-th break of phases 2-3.
	if phase >= 2 and call_in.is_valid():
		_late_breaks += 1
		if _late_breaks % maxi(roundi(tuned(&"t2boss/extras_every")), 1) == 0:
			call_in.call(BREAK_EXTRAS)


## Its places while gathering at t2boss/gather_speed; runs once all are near
## (or none gets nearer, or after GATHER_MOST) and its warning is through.
func _gather(delta: float) -> void:
	_gather_left -= delta
	_warn_left -= delta
	var places := form_places()
	_goals = places.duplicate()
	var near := true
	var gained := false
	if _gather_best.size() != workers.size():
		_gather_best.clear()
		_gather_best.resize(workers.size())
		_gather_best.fill(INF)
	for index: int in workers.size():
		var worker := workers[index]
		worker.goal = places[index]
		worker.speed = tuned(&"t2boss/gather_speed") * pace()
		worker.look_at_way = toward_hero(worker.global_position)
		var off := flat(worker.global_position).distance_to(flat(places[index]))
		near = near and off <= GATHER_NEAR
		# §8ял.8: one still off its place got nearer it (its place moves too: a
		# ring's with the hero - nearer it all the same).
		if off > GATHER_NEAR and off < _gather_best[index] - GATHER_GAIN:
			_gather_best[index] = off
			gained = true
	if form == Form.RING:
		ring.lengths(places)
	_stall_left = GATHER_STALL if gained else _stall_left - delta
	var formed := near or _stall_left <= 0.0 or _gather_left <= 0.0
	if formed and form == Form.STAR and _settle_left < 0.0:
	# A beat before it turns: its warning's rest + star_settle.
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
					_formation_over()
					return
				_line_way = -_line_way
			_drive(tuned(&"t2boss/line_speed") * pace())
		Form.RING:
			# The hero out of it (not caught, slipped out) - a regroup on him at once.
			if series.regroup():
				return
			_radius = maxf(_radius - ring_close() * step, RING_TO)
			_drive(ring_close() * pace() * 2.0)
			# §8у.14: closed to RING_TO - its hold: the chain squeezes, once. §8ял.8: the hold runs from the moment it
			# closed, not a time reckoned at its start by the pace then (a stun as it began left it standing).
			if not _squeezed and _radius <= RING_TO + 0.001:
				_squeezed = true
				_left = tuned(&"t2boss/ring_hold")
				ring.squeeze(_middle)
			if _squeezed:
				_left -= delta
				if _left <= 0.0:
					_formation_over()
					return
			else:
				_left = squeeze_in() + tuned(&"t2boss/ring_hold")
		Form.STAR:
			_left -= delta
			_turn = wrapf(_turn + star_turn() * step, 0.0, TAU)
			# §8яц.2: its middle walks at the hero (off the walls by half its radius).
			_middle = open_floor.open_point(open_floor.clamped(_middle.move_toward(hero_flat(), tuned(&"t2boss/star_walk") * step), STAR_RADIUS))
			# A spoke drawn in by a wall or a thing: as long as its places apart (or its
			# span, never stretched past it) - taut, it bites.
			var spots := form_places()
			for chain: BrigadeChain in chains:
				chain.length = clampf(maxf(flat(spots[FOREMAN_AT]).distance_to(flat(spots[workers.find(chain.b)])), chain.span()), RING_LINK_MIN, STAR_RADIUS)
			_drive(star_turn() * STAR_RADIUS * pace() * 1.5)
			if _left <= 0.0:
				_formation_over()
				return
		_ when shapes.has(form):
			if shapes[form].advance(step):
				_formation_over()
				return
			_drive(shapes[form].drive())
	if form == Form.RING:
		ring.lengths(form_places())


## Each to its place at `speed` - §8у.14: one behind it more than CATCH_FROM
## hurries, up to ×(1 + CATCH_MOST): the formation holds by a wall.
func _drive(speed: float) -> void:
	var places := form_places()
	# §8у.14: a place never leaps (a ray of the ring past a thing's corner):
	# its worker's goal goes to it no faster than PLACE_SLEW.
	if _goals.size() != places.size():
		_goals = places.duplicate()
	var step := PLACE_SLEW * pace() * get_physics_process_delta_time()
	for index: int in workers.size():
		var worker := workers[index]
		_goals[index] = _goals[index].move_toward(places[index], step)
		worker.goal = _goals[index]
		var behind := flat(worker.global_position).distance_to(flat(_goals[index]))
		worker.speed = maxf(speed, 0.1) * 1.5 * (1.0 + clampf(behind - CATCH_FROM, 0.0, CATCH_MOST))
		worker.look_at_way = toward_hero(worker.global_position)


## Each one's place in the formation now, on the open floor (§8у.14).
func form_places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	match form:
		Form.LINE:
			var gap := tuned(&"t2boss/line_gap")
			for index: int in COUNT:
				out.append(_line_at + _line_across * (float(index) - float(COUNT - 1) * 0.5) * gap)
		Form.RING:
			out = ring.places(_middle, _radius, _turn)
		Form.STAR:
			var outer := 0
			for index: int in COUNT:
				if index == FOREMAN_AT:
					out.append(_middle)
					continue
				var angle := _turn + TAU * float(outer) / float(COUNT - 1)
				out.append(_middle + Vector3(cos(angle), 0.0, sin(angle)) * STAR_RADIUS)
				outer += 1
		_ when shapes.has(form):
			out = shapes[form].places()
		_:
			for worker: BrigadeWorker in workers:
				out.append(worker.global_position)
			return out
	# Out of a thing: the ring's and the star's toward their middle (drawn in,
	# never stretched); the line's by the thing's nearest side (toward its middle
	# would slide a place along the line, off its neighbour).
	# (§8ял.8: a laid ring's places are open by its ways' own measure.)
	if form == Form.RING and ring.is_laid():
		return out
	var slide := form != Form.LINE
	for index: int in out.size():
		out[index] = open_floor.open(out[index], flat(_middle), open_floor.body_of(index), slide)
	return out


# --- the billets (§8ял.8: its child Throws) ---------------------------------------

## The flat distance from the hero to the nearest worker (INF without one).
func nearest_to_hero() -> float:
	var hero := hero_flat()
	var nearest := INF
	for worker: BrigadeWorker in workers:
		nearest = minf(nearest, flat(worker.global_position).distance_to(hero))
	return nearest


# --- the line (§8у.14) -------------------------------------------------------------

## LINE: across the arena's long way, at the end of it farther from the hero,
## walking at him; its middle across at the hero's (its ends and their bodies
## inside the walls). Its across set here, once (§8у.14).
func _place_line() -> void:
	_lay_line()
	_line_across = _line_way.cross(Vector3.UP).normalized()


func _lay_line() -> void:
	var room := arena()
	var long_x := room.size.x >= room.size.y
	var hero := hero_flat()
	var half := float(COUNT - 1) * 0.5 * tuned(&"t2boss/line_gap") + PLACE_BODY + PLACE_ROOM
	# §8у.14: in a room with less than LINE_SHIFT_MIN each side of it the line goes down the middle - following the
	# hero there pushed an end into the long walls' machine rows.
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
	for chain: BrigadeChain in chains:
		chain.queue_free()
	chains.clear()
	match which:
		Form.STAR:
			for index: int in COUNT:
				if index != FOREMAN_AT:
					chains.append(_chain(workers[FOREMAN_AT], workers[index], STAR_RADIUS))
		Form.RING:
			for index: int in COUNT:
				chains.append(_chain(workers[index], workers[(index + 1) % COUNT], chord(RING_FROM, COUNT)))
		_ when shapes.has(which):
			shapes[which].link()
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
		_telegraph = SIGNS.star_telegraph(STAR_RADIUS)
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


## The hero's spot on the floor (its own without one).
func hero_flat() -> Vector3:
	return flat(target.global_position) if is_instance_valid(target) else flat(global_position)


## The flat way from `from` to the hero (zero on him).
func toward_hero(from: Vector3) -> Vector3:
	var way := hero_flat() - flat(from)
	return way.normalized() if way.length() > 0.1 else Vector3.ZERO


## `point` on the floor (y 0).
static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


# --- the bar (§8у.13: its part Bar) -----------------------------------------------

## What a hit on `worker` is worth now: t2boss/break_takes in a break (the overheat its own), the foreman ×1.5 in
## the star (§8у.3).
func takes(worker: BrigadeWorker) -> float:
	if form == Form.BREAK:
		return overheat.takes() if overheat.active else tuned(&"t2boss/break_takes")
	if form == Form.STAR and worker == foreman():
		return STAR_FOREMAN_TAKES
	return 1.0


# --- the plan (§8у.4, §8у.13: its part PlanBoards) ------------------------------------

## The plan moved by `percent` (a hit on the hero +10, every 150 taken -5).
func add_plan(percent: float) -> void:
	plan_boards.add(percent)


## An event of the foreman's board on the wall's too (BrigadeBoard), for `seconds`; an `urgent` one cuts another's.
func show_on_wall(text: String, seconds: float, urgent: bool = false) -> void:
	plan_boards.show_on_wall(text, seconds, urgent)


## The room's board nearest it (the wall's), found once.
func wall_board() -> LedBoard:
	return plan_boards.wall_board()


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


# --- the captions (§8у.13) ----------------------------------------------------------

## Says `text` over the foreman for `seconds`.
func say(text: String, seconds: float = LINE_SEC) -> void:
	if _line == null or text.is_empty():
		return
	_line.text = text
	_line.visible = true
	_line.modulate = COLOR_LINE
	_line_left = seconds
	line_said.emit(text)


## One of the lines `pattern` % 1, 2... at random: a cry, it never cuts a longer word said now.
func say_one(pattern: String) -> void:
	if pattern.is_empty() or _line_left > LINE_SEC:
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
		SIGNS.place_line(_line, boss.global_position + Vector3(0.0, LINE_HEIGHT, 0.0))
	if _line_left <= 0.0:
		return
	_line_left -= delta
	_line.modulate = Color(COLOR_LINE, clampf(_line_left / LINE_FADE, 0.0, 1.0))
	_line.visible = _line_left > 0.0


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
	for index: int in chains.size():
		if index < gone and is_instance_valid(chains[index]) and chains[index].visible:
			chains[index].visible = false
			chains[index].set_physics_process(false)
	if _fall_left <= 0.0:
		_falling = false
		_vanish_left = maxf(tuned(&"t2boss/vanish_sec"), 0.0)
		fell.emit()


## Its men shrink away where they lie, as the other bosses go; then it is freed: nothing of it in the rooms after.
func _tick_vanish(delta: float) -> void:
	_vanish_left = maxf(_vanish_left - delta, 0.0)
	var size := _vanish_left / maxf(tuned(&"t2boss/vanish_sec"), 0.01)
	for worker: BrigadeWorker in workers:
		if worker.visual != null:
			worker.visual.scale = Vector3.ONE * clampf(size, 0.01, 1.0)
	if _vanish_left <= 0.0:
		queue_free()


func _on_died(_hit: HitInfo) -> void:
	tell_bar()
	_show_telegraph(false)
	# §8ял.8: its billets in the air and lying go with it.
	for child in get_children():
		if child is BrigadeBillet:
			child.queue_free()
	running = false
	held = false
	for chain: BrigadeChain in chains:
		chain.moving = false
	for worker: BrigadeWorker in workers:
		worker.goal = worker.global_position
		worker.speed = 0.0
		worker.fall_down()
	say(Strings.of(SPOKEN.next(LedBoard.numbered(FALL_LINES), ROLE, "fall")), FALL_SEC)
	# The plan failed on the shift's board when the room has it.
	plan_boards.failed()
	_falling = true
	_fall_left = FALL_SEC
