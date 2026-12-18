## Task 72 (docs/tasks/72_boss_kadrovik.md; design.md §8яэ.4; the author: «по центру
## стол и сам босс не двигается / тогда у него должны быть фазы когда его бить и
## когда он неуязвим / атак должно быть 5+»; «нужно делать связки атак а не
## одиночность, чтобы была неприрывная картина боя»): «Кадровик», tier 3's boss.
## He sits at his desk by his hall's far wall (task 75.4, the author: «мы обсуждали что
## он будет стоять у стены») and never moves.
## - «ПРИЁМ ЗАКРЫТ»: the glass round him holds every blow and shot - the main state.
## - Windows (the glass out): the pad (`kadr/pad_sec` 5 s after a wave of attacks
##   `kadr/wave_sec` long - task 73.5, the author: «волну атак секунд на 10-12 и потом
##   5 секунд окно»); «Подпишите здесь» - the hero
##   pulled to his desk, `kadr/sign_window` 1.2 s till the stamp falls on him (a
##   dash out of the pull - none); «Раздел закрыт» - a section closed (its threshold
##   of health), `kadr/page_sec` 4 s. A hit can take him no lower than his section's
##   threshold; the next section begins only by a hit out of «Раздел закрыт».
## - His attacks (KadrMoves) only hurt the hero; they go in chains with no pause
##   between them (`kadr/link` the breath of one step to the next) - a pause is only
##   a window. Sections by health: «Анкета» (100-70 %) C1, C7, C2; «Характеристика»
##   (70-40) C3, C4, C8, C1; «Взыскания» (40-15) C5, C9, C6, C8; «Приказ» (15-0) all of
##   them, no calls. Task 75.4 (the author: «нужно добавить ему рандома / сейчас атаки
##   почти всегда зациклены по очереди»): no turn - a section's chains come out of its
##   bag (each its weight times, the combos C10-C13 kadr/combo_weight, shuffled by the
##   run's rng: seed_with), never one chain twice running; C10-C13 his attacks at once
##   (a series of rings, a ring under stamps). The wave's tempo grows a section (`kadr/tempo_step`: his
##   telegraphs shorter, his lines and rings faster - pace()). At 0 his finale -
##   «Местонахождение», «Дело… приостановлено» (KADR_END_* in turn) - and his fall:
##   the room cleared.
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
	## Task 73.5: about 3 min of a fight with no miss in the windows (pad 5 s a 15.5 s cycle).
	&"kadr/hp": 4400.0,
	## The sections' thresholds (shares of his health).
	&"kadr/section_2": 0.7,
	&"kadr/section_3": 0.4,
	&"kadr/section_4": 0.15,
	&"kadr/intro_sec": 3.0,
	## The wave: his attacks this long (the pad at the first step's end after it), then the pad's window.
	&"kadr/wave_sec": 10.0,
	&"kadr/pad_sec": 5.0,
	&"kadr/page_sec": 4.0,
	## The wave's tempo a section: telegraphs / (1 + this x section), speeds x it.
	&"kadr/tempo_step": 0.1,
	## A step to the next (no pause: the chain's breath).
	&"kadr/link": 0.1,
	## The stamp: its plate, its red outline, its blow; «ОТКАЗАНО» after it.
	&"kadr/stamp_size": 2.2,
	## Task 77.4 (the author on task-76b: «если он появляется прямо над тобой ты должен
	## обычным бегом иметь возможность выбежать»): 0.6 s (was 0.5); the tempo never
	## cuts a stamp's red below the run out of a plate centred on the hero - its
	## half-diagonal and his body at his base run - plus kadr/stamp_react (KadrMoves.stamp_warn).
	&"kadr/stamp_warn": 0.6,
	&"kadr/stamp_react": 0.3,
	&"kadr/stamp_damage": 22.0,
	&"kadr/refusal_sec": 5.0,
	&"kadr/refusal_damage": 5.0,
	&"kadr/refusal_tick": 0.5,
	## «Печать» a volley: this many plates at once (late from «Взыскания»), aimed where the hero
	## will be (his run x the red's time x stamp_lead, kadr/stamp_lead_max metres at most).
	&"kadr/stamp_volley": 3.0,
	&"kadr/stamp_volley_late": 4.0,
	&"kadr/stamp_lead": 0.8,
	&"kadr/stamp_lead_max": 3.0,
	## «Очередь»: stamps one after another on the hero, each aimed with lead.
	&"kadr/run_count": 4.0,
	&"kadr/run_gap": 0.3,
	## «Визирование»: stamps in a row, this far apart, this much later each.
	&"kadr/visa_count": 6.0,
	&"kadr/visa_step": 1.9,
	&"kadr/visa_gap": 0.14,
	## «Листы дела»: the fan.
	&"kadr/sheet_count": 7.0,
	&"kadr/sheet_arc": 70.0,
	&"kadr/sheet_speed": 11.0,
	&"kadr/sheet_damage": 7.0,
	&"kadr/sheet_warn": 0.45,
	## «Подпишите здесь»: the pull to his desk, its window, its stamp.
	&"kadr/sign_windup": 0.35,
	&"kadr/sign_sec": 2.0,
	&"kadr/sign_speed": 7.0,
	&"kadr/sign_near": 3.0,
	&"kadr/sign_window": 1.2,
	&"kadr/sign_damage": 30.0,
	## «Опечатать»: his line, then F silent this long.
	&"kadr/seal_windup": 0.5,
	&"kadr/seal_sec": 5.0,
	## «По вызову»: a three of «Отдел» (a courier while that many of his clerks live).
	&"kadr/call_count": 3.0,
	&"kadr/call_cap": 3.0,
	&"kadr/call_hold": 0.5,
	## «Резолюция»: the line across the hall with its gap.
	&"kadr/res_speed": 6.0,
	&"kadr/res_gap": 3.0,
	&"kadr/res_warn": 0.55,
	&"kadr/res_damage": 18.0,
	&"kadr/res_knock": 6.0,
	&"kadr/res_lead": 0.3,
	## «Архив»: the files falling (the Trio's collapse's chunks).
	&"kadr/archive_warn": 0.65,
	&"kadr/archive_damage": 16.0,
	&"kadr/archive_radius": 0.9,
	&"kadr/archive_block": 2.0,
	&"kadr/archive_back": 3.0,
	&"kadr/archive_ring": 6.0,
	&"kadr/archive_ring_radius": 2.8,
	&"kadr/archive_hold": 0.5,
	## «Циркуляр» (task 73.5): a ring of sheets out of his desk across the hall - its red
	## round the desk ring_warn, then it goes ring_speed (faster than the hero runs); it
	## touches the hero once - ring_damage and a push; the dash's i-frames take him through.
	## From section ring_gaps_from (0 «Анкета») ring_gaps gaps of ring_gap_deg in it.
	## Doubled - the second ring_double later.
	&"kadr/ring_warn": 0.5,
	&"kadr/ring_speed": 8.0,
	&"kadr/ring_width": 0.6,
	&"kadr/ring_damage": 16.0,
	&"kadr/ring_knock": 4.0,
	&"kadr/ring_gaps": 2.0,
	&"kadr/ring_gap_deg": 30.0,
	&"kadr/ring_gaps_from": 2.0,
	&"kadr/ring_double": 1.0,
	&"kadr/ring_hold": 0.7,
	## Task 75.4: «Циркуляр» in a series - this many rings (from «Взыскания» _late) this far
	## apart (no shorter than the dash's turn, 0.8 s; not by the tempo), each with its gaps.
	&"kadr/burst_count": 3.0,
	&"kadr/burst_count_late": 4.0,
	&"kadr/burst_gap": 1.0,
	## Task 75.4: the combos' (C10-C13) weight in a section's bag, the other chains' 1 (0 - none).
	&"kadr/combo_weight": 1.0,
	## His lines over his head: the file's and the sections' this long, the attacks' this long.
	&"kadr/read_sec": 2.5,
	&"kadr/line_sec": 1.8,
	## The finale: its lines' times from its start (KADR_END_1..4), his fall at its end.
	&"kadr/final_sec": 5.0,
}
## The finale's lines at these shares of kadr/final_sec.
const FINAL_AT: Array[float] = [0.0, 0.24, 0.52, 0.72]
## The chains: their steps (KadrMoves.run; «a+b» - at once).
## Task 73.5: more stamps (volleys, runs) from «Анкета»; C7-C9 the new «Циркуляр»
## (single, doubled) and «Резолюция» crossed. Task 75.4: C10-C13 the combos - a series
## of rings; a ring and his stamps at once.
const CHAINS: Dictionary[StringName, Array] = {
	&"c1": [&"sheets", &"stamp", &"stamp_run"],
	&"c2": [&"sign", &"sheets", &"stamp"],
	&"c3": [&"visa", &"seal", &"call"],
	&"c4": [&"sheets_cross", &"visa_across", &"stamp"],
	&"c5": [&"resolution", &"stamp_gap", &"archive_back"],
	&"c6": [&"archive_ring", &"sign"],
	&"c7": [&"circular", &"stamp", &"stamp_run"],
	&"c8": [&"circular_double", &"stamp"],
	&"c9": [&"resolution_cross", &"stamp_run"],
	&"c10": [&"circular_burst", &"stamp"],
	&"c11": [&"circular+stamp_run", &"stamp", &"stamp_run"],
	&"c12": [&"circular_double+stamp", &"stamp_run", &"stamp"],
	&"c13": [&"circular_burst+stamp_run", &"stamp"],
}
const COMBOS: Array[StringName] = [&"c10", &"c11", &"c12", &"c13"]
## The sections' chains (their bag; the wave goes on through them); «Приказ» all of them, no calls (KadrMoves).
const SECTION_CHAINS: Array = [
	[&"c1", &"c7", &"c2", &"c10", &"c11"],
	[&"c3", &"c4", &"c8", &"c1", &"c10", &"c11", &"c12"],
	[&"c5", &"c9", &"c6", &"c8", &"c10", &"c11", &"c12", &"c13"],
	[&"c1", &"c7", &"c4", &"c9", &"c2", &"c5", &"c8", &"c3", &"c6", &"c10", &"c11", &"c12", &"c13"],
]
## The wave's most (the rule: «волна 10-12 с»): kadr/wave_sec and this - a series of rings
## near its end sends fewer (KadrMoves._burst).
const WAVE_SLACK := 2.0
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
## The section's chains still to come (draw_chain).
var bag: Array[StringName] = []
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
## The wave's seconds of attacks so far (the windows not counted).
var wave_time: float = 0.0
## The chains begun in this section.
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


## His draws (the bag, the gaps, the lines) by the run's seed (RunDirector, the boss's
## stream - bosses.gd _seed_boss): the same seed, the same fight.
func seed_with(value: int) -> void:
	rng.seed = value
	bag.clear()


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


## His seat: the hall's desk by its far wall (OfficeRooms.BOSS_DESK) when he is in the boss's hall;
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
	wave_time += delta
	if bool(moves.call(&"busy")):
		return
	_hold -= delta
	if _hold > 0.0:
		return
	_next_step()


## The section's first chain, its line (and the file's after «Анкета»'s).
func _begin_section() -> void:
	say(LINES.of(StringName("KADR_PHASE_%d_LINE" % (section + 1))), tune(&"kadr/read_sec"))
	wave_time = 0.0
	_chain_turn = 0
	bag.clear()
	_start_chain()
	_tell_bar()


func _start_chain() -> void:
	chain = draw_chain()
	_chain_turn += 1
	queue.assign(CHAINS[chain])
	# The scriptwriter: one line of the file a section, at its second chain.
	if _chain_turn == 2:
		var read := LINES.read(section, _told, rng, LINES.now_of(self))
		if read != "":
			say(read, tune(&"kadr/read_sec"))
	_hold = 0.0


## The section's next chain out of its bag; the bag empty - a new one: each chain of the
## section its weight times (_weight), shuffled by his rng. Never the chain just gone,
## while the section has another (the one most left first when it is over half the bag).
func draw_chain() -> StringName:
	if bag.is_empty():
		var counts: Dictionary[StringName, int] = {}
		for id: StringName in SECTION_CHAINS[section]:
			if _weight(id) > 0:
				counts[id] = _weight(id)
		if counts.is_empty():
			counts[SECTION_CHAINS[section][0]] = 1
		var last := chain
		var total := 0
		for id in counts:
			total += counts[id]
		while total > 0:
			var pick := _pick(counts, last, total)
			bag.append(pick)
			counts[pick] -= 1
			total -= 1
			last = pick
	return bag.pop_front()


func _pick(counts: Dictionary[StringName, int], last: StringName, total: int) -> StringName:
	var most: StringName = &""
	for id in counts:
		if most == &"" or counts[id] > counts[most]:
			most = id
	if counts[most] * 2 > total and most != last:
		return most
	var weight := 0
	for id in counts:
		weight += counts[id] if id != last else 0
	if weight <= 0:
		return last
	var roll := rng.randi_range(1, weight)
	for id in counts:
		if id == last:
			continue
		roll -= counts[id]
		if roll <= 0:
			return id
	return most


## A chain's copies in its section's bag: 1, the combos kadr/combo_weight.
func _weight(id: StringName) -> int:
	return maxi(roundi(tune(&"kadr/combo_weight")), 0) if id in COMBOS else 1


## The next step of the chain (the chain over - the next one); the wave over - the pad's window.
func _next_step() -> void:
	if wave_time >= tune(&"kadr/wave_sec"):
		wave_time = 0.0
		queue.clear()
		say(LINES.one("KADR_PAD_%d", rng), tune(&"kadr/line_sec"))
		open_window(PAD, tune(&"kadr/pad_sec"))
		return
	if queue.is_empty():
		_start_chain()
	var step: StringName = queue.pop_front()
	step_started.emit(step, chain)
	var hold: float = moves.call(&"run", step, tune(&"kadr/wave_sec") + WAVE_SLACK - wave_time)
	steps.append({"step": step, "chain": chain, "t": snappedf(age, 0.001), "until": snappedf(age + maxf(hold, 0.0), 0.001)})
	_hold = maxf(hold, 0.0) + quick(&"kadr/link")


## The wave's tempo now: 1 in «Анкета», + kadr/tempo_step a section after it.
func pace() -> float:
	return 1.0 + maxf(tune(&"kadr/tempo_step"), 0.0) * float(section)


## A time of his (a telegraph, a gap) at the section's tempo.
func quick(key: StringName) -> float:
	return tune(key) / pace()


## A speed of his at the section's tempo.
func fast(key: StringName) -> float:
	return tune(key) * pace()


## A step that held the chain itself is over (KadrMoves' sign): the chain goes on
## `extra` later (its record's end now).
func step_over(extra: float) -> void:
	if not steps.is_empty():
		steps[-1]["until"] = snappedf(age + extra, 0.001)
	_hold = extra + quick(&"kadr/link")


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
