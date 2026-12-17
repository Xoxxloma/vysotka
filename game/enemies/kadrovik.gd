## Task 72 (docs/tasks/72_boss_kadrovik.md; design.md §8яэ.4; the author: «по центру
## стол и сам босс не двигается / тогда у него должны быть фазы когда его бить и
## когда он неуязвим / атак должно быть 5+»; «нужно делать связки атак а не
## одиночность, чтобы была неприрывная картина боя»): «Кадровик», tier 3's boss.
## He sits at his desk in the middle of his hall and never moves.
## - «ПРИЁМ ЗАКРЫТ»: the glass round him holds every blow and shot - the main state.
## - Windows (the glass out): the pad (`kadr/pad_sec` 3 s after `kadr/pad_every` 2
##   chains, `kadr/pad_every_late` 3 in «Приказ»); «Подпишите здесь» - the hero
##   pulled to his desk, `kadr/sign_window` 1.2 s till the stamp falls on him (a
##   dash out of the pull - none); «Раздел закрыт» - a section closed (its threshold
##   of health), `kadr/page_sec` 4 s. A hit can take him no lower than his section's
##   threshold; the next section begins only by a hit out of «Раздел закрыт».
## - His attacks (KadrMoves) only hurt the hero; they go in chains with no pause
##   between them (`kadr/link` the breath of one step to the next) - a pause is only
##   a window. Sections by health: «Анкета» (100-70 %) C1, C2; «Характеристика»
##   (70-40) C3, C4; «Взыскания» (40-15) C5, C6; «Приказ» (15-0) all of them in turn,
##   no calls. At 0 his finale - «Местонахождение», «Дело… приостановлено» (KADR_END_*
##   in turn) - and his fall: the room cleared.
## Lines KADR_* (the scriptwriter's, 23718976). His look a prototype (KadrLook).
class_name Kadrovik
extends Enemy

signal window_opened(kind: StringName, seconds: float)
signal window_closed(kind: StringName)
signal section_changed(section: int)
signal step_started(step: StringName, chain: StringName)

const ROLE := &"kadr"
const SCENE := "res://enemies/kadrovik.tscn"
const MOVES := preload("res://enemies/kadr_moves.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const LOOK := preload("res://art/kadr_look.gd")
const PAD := &"pad"
const SIGN := &"sign"
const PAGE := &"page"
const TUNING: Dictionary[StringName, float] = {
	## 1 - tier 3's boss is he; 0 - the studio's stub as it was (§8яэ.2), till the author chooses.
	&"kadr/on": 1.0,
	&"kadr/hp": 3000.0,
	## The sections' thresholds (shares of his health).
	&"kadr/section_2": 0.7,
	&"kadr/section_3": 0.4,
	&"kadr/section_4": 0.15,
	&"kadr/intro_sec": 3.0,
	## The windows: the pad, every this many chains (every late in «Приказ»); «Раздел закрыт».
	&"kadr/pad_sec": 3.0,
	&"kadr/pad_every": 2.0,
	&"kadr/pad_every_late": 3.0,
	&"kadr/page_sec": 4.0,
	## A step to the next (no pause: the chain's breath).
	&"kadr/link": 0.15,
	## The stamp: its plate, its red outline, its blow; «ОТКАЗАНО» after it.
	&"kadr/stamp_size": 2.2,
	&"kadr/stamp_warn": 0.8,
	&"kadr/stamp_damage": 22.0,
	&"kadr/refusal_sec": 5.0,
	&"kadr/refusal_damage": 5.0,
	&"kadr/refusal_tick": 0.5,
	## «Визирование»: stamps in a row, this far apart, this much later each.
	&"kadr/visa_count": 5.0,
	&"kadr/visa_step": 1.9,
	&"kadr/visa_gap": 0.22,
	## «Листы дела»: the fan.
	&"kadr/sheet_count": 7.0,
	&"kadr/sheet_arc": 70.0,
	&"kadr/sheet_speed": 11.0,
	&"kadr/sheet_damage": 7.0,
	&"kadr/sheet_warn": 0.45,
	## «Подпишите здесь»: the pull to his desk, its window, its stamp.
	&"kadr/sign_windup": 0.5,
	&"kadr/sign_sec": 2.0,
	&"kadr/sign_speed": 5.5,
	&"kadr/sign_near": 3.0,
	&"kadr/sign_window": 1.2,
	&"kadr/sign_damage": 30.0,
	## «Опечатать»: his line, then F silent this long.
	&"kadr/seal_windup": 0.7,
	&"kadr/seal_sec": 9.0,
	## «По вызову»: a three of «Отдел» (a courier while that many of his clerks live).
	&"kadr/call_count": 3.0,
	&"kadr/call_cap": 3.0,
	&"kadr/call_hold": 0.8,
	## «Резолюция»: the line across the hall with its gap.
	&"kadr/res_speed": 4.0,
	&"kadr/res_gap": 3.0,
	&"kadr/res_warn": 0.8,
	&"kadr/res_damage": 18.0,
	&"kadr/res_knock": 6.0,
	&"kadr/res_lead": 0.6,
	## «Архив»: the files falling (the Trio's collapse's chunks).
	&"kadr/archive_warn": 0.9,
	&"kadr/archive_damage": 16.0,
	&"kadr/archive_radius": 0.9,
	&"kadr/archive_block": 2.0,
	&"kadr/archive_back": 3.0,
	&"kadr/archive_ring": 6.0,
	&"kadr/archive_ring_radius": 2.8,
	&"kadr/archive_hold": 0.5,
	## His lines over his head: the file's and the sections' this long, the attacks' this long.
	&"kadr/read_sec": 2.5,
	&"kadr/line_sec": 1.8,
	## The finale: its lines' times from its start (KADR_END_1..4), his fall at its end.
	&"kadr/final_sec": 5.0,
}
## The finale's lines at these shares of kadr/final_sec.
const FINAL_AT: Array[float] = [0.0, 0.24, 0.52, 0.72]
## The chains: their steps (KadrMoves.run).
const CHAINS: Dictionary[StringName, Array] = {
	&"c1": [&"sheets", &"stamp", &"stamp"],
	&"c2": [&"sign", &"sheets"],
	&"c3": [&"visa", &"seal", &"call"],
	&"c4": [&"sheets_cross", &"visa_across"],
	&"c5": [&"resolution", &"stamp_gap", &"archive_back"],
	&"c6": [&"archive_ring", &"sign"],
}
## The sections' chains in turn; «Приказ» all of them, no calls (KadrMoves).
const SECTION_CHAINS: Array = [[&"c1", &"c2"], [&"c3", &"c4"], [&"c5", &"c6"], [&"c1", &"c4", &"c2", &"c5", &"c3", &"c6"]]
const BAR := &"KADR_BAR"

## His section (0 «Анкета» .. 3 «Приказ»).
var section: int = 0
## The glass stands (blows and shots refused).
var glass_up: bool = true
## The window open now (&"" none) and its seconds left.
var window: StringName = &""
var window_left: float = 0.0
## The chain now and its steps to come.
var chain: StringName = &""
var queue: Array[StringName] = []
## The record (tests, the run's log): the steps {step, chain, t, until}, the
## windows {kind, t, sec}, blows refused by the glass, his age.
var steps: Array[Dictionary] = []
var windows: Array[Dictionary] = []
var refused: int = 0
var age: float = 0.0
var moves: RefCounted
var look: RefCounted
var rng := RandomNumberGenerator.new()

var _hold: float = 0.0
var _intro_left: float = -1.0
var _chains_done: int = 0
var _chain_turn: int = 0
var _turn_due: bool = false
var _final_left: float = -1.0
var _final_said: int = 0
var _down: bool = false
var _told: Array = []
var _hit_close_said: bool = false
var _hud: Node


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	rng.seed = hash([get_instance_id(), ROLE])
	rooted = true
	separation_enabled = false
	knockback_scale = 0.0
	moves = MOVES.new(self)
	look = LOOK.new()
	look.call(&"build", visual if visual != null else self, self)
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	_hud = get_tree().get_first_node_in_group(GameHud.GROUP) if is_inside_tree() else null
	moves.call(&"warm")
	_take_seat.call_deferred()
	_tell_bar()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# His steps' delayed parts hold lambdas of KadrMoves (a cycle): let go.
	if moves != null:
		moves.call(&"cancel")
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


func _exit_tree() -> void:
	KadrSeal.clear()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Rules §8яэ.4: tier 3's boss is the Kadrovik (kadr/on), else the studio's stub.
static func on() -> bool:
	return tuned(&"kadr/on") >= 0.5


func _max_hp() -> float:
	return tune(&"kadr/hp")


# --- he never moves, is never pushed, grabbed, stunned, made elite -------------------

func _knockback_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


func strike_push(_impulse: Vector3, _source: Node) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func freeze(_seconds: float, _away: Vector3) -> void:
	pass


func can_be_grabbed() -> bool:
	return false


func make_elite() -> void:
	pass


func stops_thrown() -> bool:
	return true


func is_fallen() -> bool:
	return _down


## His seat: the hall's desk (OfficeRooms.BOSS_DESK) when he is in the boss's hall;
## where he was put otherwise (a test, F1). He faces the hall's near wall.
func _take_seat() -> void:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena if is_inside_tree() else null
	if arena != null and arena.layout != null and arena.layout.id == OfficeRooms.BOSS_HALL_ID:
		global_position = arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y))
	face(Vector3.BACK)


## The hall in the world's XZ (the Resolution's way): the arena's, else 24 x 18 round him.
func hall() -> Rect2:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena if is_inside_tree() else null
	if arena != null and arena.layout != null:
		var size := arena.layout.size
		return Rect2(Vector2(arena.global_position.x, arena.global_position.z) - size * 0.5, size)
	return Rect2(Vector2(global_position.x, global_position.z) - Vector2(12.0, 9.0), Vector2(24.0, 18.0))


## Where the hero stands when he is pulled to the desk: before it.
func desk_front() -> Vector3:
	return flat(global_position) + facing * (body_radius + 0.8)


# --- the fight ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	if look != null:
		look.call(&"tick", step)
	if moves != null and not _down:
		moves.call(&"tick", step)
	KadrSeal.tick(self, step)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	if _down:
		return
	age += delta
	if _final_left >= 0.0:
		_tick_final(delta)
		return
	if not has_live_target():
		return
	if _intro_left < 0.0:
		_intro_left = tune(&"kadr/intro_sec")
		say(LINES.one("KADR_OPEN_%d", rng), tune(&"kadr/read_sec"))
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - delta, 0.0)
		if _intro_left <= 0.0:
			_begin_section()
		return
	if _turn_due:
		_turn_due = false
		_turn_page()
		return
	if window != &"":
		window_left -= delta
		if window_left <= 0.0:
			_close_window()
		return
	if bool(moves.call(&"busy")):
		return
	_hold -= delta
	if _hold > 0.0:
		return
	_next_step()


## The section's first chain, its line (and the file's after «Анкета»'s).
func _begin_section() -> void:
	say(LINES.of(StringName("KADR_PHASE_%d_LINE" % (section + 1))), tune(&"kadr/read_sec"))
	_chains_done = 0
	_chain_turn = 0
	_start_chain()
	_tell_bar()


func _start_chain() -> void:
	var order: Array = SECTION_CHAINS[section]
	chain = order[_chain_turn % order.size()]
	_chain_turn += 1
	queue.assign(CHAINS[chain])
	# The scriptwriter: one line of the file a section, at its second chain.
	if _chain_turn == 2:
		var read := LINES.read(section, _told, rng, LINES.now_of(self))
		if read != "":
			say(read, tune(&"kadr/read_sec"))
	_hold = 0.0


## The next step of the chain; the chain over - the next one, or the pad's window.
func _next_step() -> void:
	if queue.is_empty():
		_chains_done += 1
		var every := roundi(tune(&"kadr/pad_every_late" if section >= 3 else &"kadr/pad_every"))
		if _chains_done >= maxi(every, 1):
			_chains_done = 0
			say(LINES.one("KADR_PAD_%d", rng), tune(&"kadr/line_sec"))
			open_window(PAD, tune(&"kadr/pad_sec"))
			return
		_start_chain()
	var step: StringName = queue.pop_front()
	step_started.emit(step, chain)
	var hold: float = moves.call(&"run", step)
	steps.append({"step": step, "chain": chain, "t": snappedf(age, 0.001), "until": snappedf(age + maxf(hold, 0.0), 0.001)})
	_hold = maxf(hold, 0.0) + tune(&"kadr/link")


## A step that held the chain itself is over (KadrMoves' sign): the chain goes on
## `extra` later (its record's end now).
func step_over(extra: float) -> void:
	if not steps.is_empty():
		steps[-1]["until"] = snappedf(age + extra, 0.001)
	_hold = extra + tune(&"kadr/link")


## A window: the glass out for `seconds` (KadrMoves' sign window ends by its stamp).
func open_window(kind: StringName, seconds: float) -> void:
	window = kind
	window_left = seconds
	_hit_close_said = false
	_set_glass(false)
	windows.append({"kind": kind, "t": snappedf(age, 0.001), "sec": seconds})
	window_opened.emit(kind, seconds)


func _close_window() -> void:
	var was := window
	window = &""
	window_left = 0.0
	_set_glass(true)
	window_closed.emit(was)
	if was == PAGE:
		_begin_section()
		return
	if was == SIGN:
		moves.call(&"sign_over")
		return
	_start_chain()


## «Раздел закрыт»: the chain dropped (what is in the air falls), the next section, the window.
func _turn_page() -> void:
	moves.call(&"cancel")
	queue.clear()
	if window != &"":
		window = &""
	section = mini(section + 1, SECTION_CHAINS.size() - 1)
	section_changed.emit(section)
	say(LINES.one("KADR_CLOSED_%d", rng), tune(&"kadr/line_sec"))
	open_window(PAGE, tune(&"kadr/page_sec"))
	_tell_bar()


## His health may go no lower than this now: his section's threshold (none in «Приказ»).
func floor_hp() -> float:
	if section >= 3 or health == null:
		return 0.0
	return health.max_hp * tune(StringName("kadr/section_%d" % (section + 2)))


func _pre_hit(hit: HitInfo) -> bool:
	if _down or _final_left >= 0.0 or hit == null:
		return false
	if glass_up:
		refused += 1
		look.call(&"flash_glass")
		Events.sfx.emit(&"rivet_hit", global_position + Vector3(0.0, 1.2, 0.0))
		return false
	var floor := floor_hp()
	if section < 3 and health.hp - hit.amount <= floor:
		hit.amount = maxf(health.hp - floor, 0.0)
		if window != PAGE:
			_turn_due = true
		return hit.amount > 0.0
	if section >= 3 and hit.amount >= health.hp - 0.01:
		hit.amount = maxf(health.hp - 0.01, 0.0)
		_begin_final()
		return hit.amount > 0.0
	if window == SIGN and not _hit_close_said and _is_heros(hit):
		_hit_close_said = true
		say(LINES.one("KADR_HIT_CLOSE_%d", rng), tune(&"kadr/line_sec"))
	return true


func _is_heros(hit: HitInfo) -> bool:
	return hit.source is Player or hit.kind == HitInfo.KIND_MELEE or hit.kind == HitInfo.KIND_DRUM


func _set_glass(up: bool) -> void:
	glass_up = up
	look.call(&"set_glass", up)
	_tell_bar()


# --- the finale --------------------------------------------------------------------------

func _begin_final() -> void:
	if _final_left >= 0.0:
		return
	moves.call(&"cancel")
	queue.clear()
	window = &""
	KadrSeal.clear()
	_final_left = tune(&"kadr/final_sec")
	_final_said = 0
	_set_glass(false)


func is_final() -> bool:
	return _final_left >= 0.0


func _tick_final(delta: float) -> void:
	var total := tune(&"kadr/final_sec")
	_final_left -= delta
	var gone := total - _final_left
	while _final_said < FINAL_AT.size() and gone >= FINAL_AT[_final_said] * total:
		_final_said += 1
		say(LINES.of(StringName("KADR_END_%d" % _final_said)), total * 0.3)
	if _final_left <= 0.0:
		var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, target, Vector3.ZERO, 0.0, &"kadr_final")
		last.true_damage = true
		health.apply_hit(last)


## His fall: the bar gone, out of the enemies (his desk stays as it was).
func _die(_hit: HitInfo) -> void:
	_down = true
	_final_left = -1.0
	moves.call(&"cancel")
	KadrSeal.clear()
	remove_from_group(GROUP)
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	look.call(&"set_glass", false)
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


# --- lines, the bar --------------------------------------------------------------------

func say(text: String, seconds: float) -> void:
	if look != null:
		look.call(&"say", text, seconds)


func line_text() -> String:
	return str(look.call(&"line_text")) if look != null else ""


## The HUD's bar: «Кадровик · <section>», the glass as the shield's colour, the thresholds marked.
func _tell_bar() -> void:
	if not is_instance_valid(_hud) or health == null:
		return
	if _down:
		_hud.call(&"set_boss_bar", "", -1.0)
		return
	var title := LINES.of(BAR)
	var name_of := LINES.of(StringName("KADR_PHASE_%d" % (section + 1)))
	if name_of != "":
		title = "%s · %s" % [title, name_of]
	var marks := PackedFloat32Array([tune(&"kadr/section_2"), tune(&"kadr/section_3"), tune(&"kadr/section_4")])
	_hud.call(&"set_boss_bar", title, health.hp / maxf(health.max_hp, 1.0), glass_up, marks)
