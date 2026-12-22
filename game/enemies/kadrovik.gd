## Task 72 (docs/tasks/72_boss_kadrovik.md; design.md §8яэ.4; the author: «по центру
## стол и сам босс не двигается / тогда у него должны быть фазы когда его бить и
## когда он неуязвим / атак должно быть 5+»; «нужно делать связки атак а не
## одиночность, чтобы была неприрывная картина боя»): «Кадровик», tier 3's boss.
## He sits at his desk by his hall's far wall (task 75.4, the author: «мы обсуждали что
## он будет стоять у стены») and never moves.
## - «ПРИЁМ ЗАКРЫТ»: the glass round him holds every blow and shot - the main state.
## - Windows (the glass out): the pad (`kadr/pad_sec` 5 s after a wave of attacks -
##   task 73.5, the author: «волну атак секунд на 10-12 и потом 5 секунд окно»; task
##   78.5 the wave's slots, KadrWave); «Подпишите здесь» - the hero
##   pulled to his desk, `kadr/sign_window` 1.2 s till the stamp falls on him (a
##   dash out of the pull - none); «Раздел закрыт» - a section closed (its threshold
##   of health), `kadr/page_sec` 4 s. A hit can take him no lower than his section's
##   threshold; the next section begins only by a hit out of «Раздел закрыт».
## - His attacks (KadrMoves) only hurt the hero; they go one after another with no
##   pause (`kadr/link` the breath of one step to the next) - a pause is only a window.
##   Task 78.5 (the author on task-77: «волны очень мелкие»; «замешать 1 одинарная две
##   двойные 1 одинарная 3 двойные - пауза»): a wave is its slots (KadrWave) - singles
##   (one attack) and doubles (two at once), never two singles running, their counts
##   out of ranges by the run's seed (78.4), each kind out of its section's bag (task
##   75.4: «нужно добавить ему рандома»), «Приказ» all of them, no calls; the wave's
##   slots done (or kadr/wave_most over) - the pad. Sections by health: «Анкета»
##   (100-70 %), «Характеристика» (70-40), «Взыскания» (40-15), «Приказ» (15-0).
##   The wave's tempo grows a section (`kadr/tempo_step`: his
##   telegraphs shorter, his lines and rings faster - pace()). At 0 his finale -
##   «Местонахождение», «Дело… приостановлено» (KADR_END_* in turn) - and his fall:
##   the room cleared. Task 91 (the author: «его стол и все остальное должно исчезать с ним + у
##   него ОЧЕНЬ долгая анимация смерти»): his last blow puts out every attack of his and his
##   clerks (KadrFall.put_out), the finale is kadr/final_sec 2.5 s, and in his fall his figure and
##   desk shrink away (kadr/vanish_sec) and he is freed - nothing of his outlives his hall.
## Lines KADR_* (the scriptwriter's, 23718976). His look a prototype (KadrLook).
class_name Kadrovik
extends Enemy

signal window_opened(kind: StringName, seconds: float)
signal window_closed(kind: StringName)
signal section_changed(section: int)
signal step_started(step: StringName, chain: StringName)

const ROLE := &"kadr"
const SCENE := "res://enemies/kadrovik.tscn"
## His draws' seed while the run has given him none (seed_with): never the clock or the
## instance, so a run and a test replay (engineering §6.2).
const DEFAULT_SEED := 7207
const MOVES := preload("res://enemies/kadr_moves.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const LOOK := preload("res://art/kadr_look.gd")
const WAVE := preload("res://enemies/kadr_wave.gd")
const FALL := preload("res://enemies/kadr_fall.gd")
const PAD := &"pad"
const SIGN := &"sign"
const PAGE := &"page"
const TUNING: Dictionary[StringName, float] = {
	## Task 73.5: about 3 min of a fight with no miss in the windows (pad 5 s a 15.5 s cycle).
	## Task 78.5 (the lead: more health, no cap on a window's damage): the author's 225-265
	## a second in a window took a section a pad - 4 waves a fight; 7500 (x1.2 of task 78.3 for
	## him) - about 8 waves, a fight of about 2-2.3 min. Was 4400.
	&"kadr/hp": 7500.0,
	## The sections' thresholds (shares of his health).
	&"kadr/section_2": 0.7,
	&"kadr/section_3": 0.4,
	&"kadr/section_4": 0.15,
	&"kadr/intro_sec": 3.0,
	## Task 78.5: the wave's slots (KadrWave) - doubles and singles, each count out of its range by
	## the run's seed (78.4, the author: «3-4-5 минимум но n*2 макс»); 7 slots of the author's «1 2 1 3»
	## about 10-12 s (task 73.5), 5 slots about 8 s, 10 about 14. A wave never longer than
	## wave_most (the pad at the end of the step it passed on). Then the pad's window.
	&"kadr/wave_doubles_min": 4.0,
	&"kadr/wave_doubles_max": 7.0,
	&"kadr/wave_singles_min": 1.0,
	&"kadr/wave_singles_max": 3.0,
	&"kadr/wave_most": 15.0,
	## Task 78.5 («штампы + волны листков», «волны листков плюс ... линии»): the paper's doubles this many
	## times in a bag, the other doubles once; the single stamps from «Взыскания» in this share of the bags.
	&"kadr/paper_weight": 3.0,
	&"kadr/stamp_late_share": 0.5,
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
	## «Печать» a volley: this many plates at once (late from «Взыскания»; task 78.5 - the author:
	## «возможно иногда слишком много штампов но это под конец» - 3, was 4), aimed where the hero
	## will be (his run x the red's time x stamp_lead, kadr/stamp_lead_max metres at most).
	&"kadr/stamp_volley": 3.0,
	&"kadr/stamp_volley_late": 3.0,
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
	## «По вызову»: two of «Отдел» (a courier while that many of his clerks live).
	## Task 94 (the clerk a single a quarter stronger than tier 2's shock-worker; the
	## critic's .logs/critic/t94, the author: «если он так считает то ок»): 2 and 2 (were 3).
	&"kadr/call_count": 2.0,
	&"kadr/call_cap": 2.0,
	&"kadr/call_hold": 0.5,
	## «Резолюция»: the line across the hall with its gap.
	&"kadr/res_speed": 6.0,
	&"kadr/res_gap": 3.0,
	## Task 79.6: the crossed two's gaps (wider; no stamp in them while they go).
	&"kadr/res_gap_cross": 4.5,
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
	## From section ring_gaps_from (0 «Анкета») ring_gaps gaps of ring_gap_deg in it
	## (before «Взыскания» ring_gaps_early). Doubled - the second ring_double later.
	&"kadr/ring_warn": 0.5,
	&"kadr/ring_speed": 8.0,
	&"kadr/ring_width": 0.6,
	&"kadr/ring_damage": 16.0,
	&"kadr/ring_knock": 4.0,
	&"kadr/ring_gaps": 2.0,
	&"kadr/ring_gap_deg": 30.0,
	## Task 85.2 (the author on task-83c: «третий босс слишком много спамит волнами в совокупности с другими
	## активностями / если у тебя только 1 рывок очень тяжело уйти даже на 1 и 2 стадии»): gaps from «Анкета»
	## (was 2, «Взыскания»: 6 rings a wave only the dash went through, none from «Взыскания»); in «Анкета» and
	## «Характеристика» ring_gaps_early of them - on foot out of a ring from 96-98 % of the hall with a man's
	## reaction (the critic's grid, .logs/critic/t85/ring_grid.py; 2 gaps - 84-86 %).
	&"kadr/ring_gaps_from": 0.0,
	&"kadr/ring_gaps_early": 3.0,
	&"kadr/ring_double": 1.0,
	&"kadr/ring_hold": 0.7,
	## Task 75.4: «Циркуляр» in a series - this many rings (from «Взыскания» _late) this far
	## apart (no shorter than the dash's turn, 0.8 s; not by the tempo), each with its gaps.
	## Task 85.2: 2 before «Взыскания» (was 3; fewer rings a wave there, _late 4 as it was).
	&"kadr/burst_count": 2.0,
	&"kadr/burst_count_late": 4.0,
	&"kadr/burst_gap": 1.0,
	## His lines over his head: the file's and the sections' this long, the attacks' this long.
	&"kadr/read_sec": 2.5,
	&"kadr/line_sec": 1.8,
	## The finale: its lines' times from its start (KADR_END_1..4), his fall at its end.
	## Task 91 (the author: «у него ОЧЕНЬ долгая анимация смерти»): 2.5 s (was 5) - his last
	## blow to his being gone 2.9 s with kadr/vanish_sec, as the Trio's 2.94 (her glitch and fall),
	## the Brigade's fall 2.5.
	&"kadr/final_sec": 2.5,
	## Task 91: his fall - his figure with his desk and the paw shrink away this long, then he is gone.
	&"kadr/vanish_sec": 0.4,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"kadr/archive_damage",
	&"kadr/refusal_damage",
	&"kadr/res_damage",
	&"kadr/ring_damage",
	&"kadr/sheet_damage",
	&"kadr/sign_damage",
	&"kadr/stamp_damage",
]
## The finale's lines at these shares of kadr/final_sec (task 91: the last one the longest, to his fall's end).
const FINAL_AT: Array[float] = [0.0, 0.2, 0.4, 0.6]
const BAR := &"KADR_BAR"

## His section (0 «Анкета» .. 3 «Приказ»).
var section: int = 0
## The glass stands (blows and shots refused).
var glass_up: bool = true
## The window open now (&"" none) and its seconds left.
var window: StringName = &""
var window_left: float = 0.0
## The slot now (a single's step, a double's «a+b») and the wave's slots to come.
var chain: StringName = &""
var queue: Array[StringName] = []
## The record (tests, the run's log): the steps {step, chain (the slot), kind (single,
## double), wave, t, until}, each wave's slots as planned, the windows {kind, t, sec},
## blows refused by the glass, his age.
var steps: Array[Dictionary] = []
var waves: Array[Array] = []
var windows: Array[Dictionary] = []
var refused: int = 0
var age: float = 0.0
var moves: RefCounted
var look: RefCounted
## His last blow and his fall (KadrFall): his things out, his figure gone.
var fall: RefCounted
## His waves' slots and bags (KadrWave).
var wave: RefCounted
var rng := RandomNumberGenerator.new()
## «Дом помнит» (§8яэ.4, the hero's file): func() -> KadrLines.House, given by the run as he comes
## (engineering §1.1: up only by a Callable); none - nothing remembered (a test).
var house: Callable = Callable()

var _hold: float = 0.0
var _intro_left: float = -1.0
## The wave's seconds of attacks so far (the windows not counted).
var wave_time: float = 0.0
## The slots begun in this section.
var _chain_turn: int = 0
var _turn_due: bool = false
var _final_left: float = -1.0
var _final_said: int = 0
var _down: bool = false
var _told: Array = []
var _hit_close_said: bool = false
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	rng.seed = DEFAULT_SEED
	rooted = true
	separation_enabled = false
	knockback_scale = 0.0
	moves = MOVES.new(self)
	wave = WAVE.new(self)
	fall = FALL.new(self)
	look = LOOK.new()
	look.call(&"build", visual if visual != null else self, self)
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	_bar_told = is_inside_tree()
	moves.call(&"warm")
	_take_seat.call_deferred()
	_tell_bar()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# His steps' delayed parts hold lambdas of KadrMoves (a cycle): let go.
	if moves != null:
		moves.call(&"cancel")
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func _exit_tree() -> void:
	KadrSeal.clear()


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


## His draws (the waves' counts and bags, the gaps, the lines) by the run's seed
## (RunDirector, the boss's stream - bosses.gd _seed_boss): the same seed, the same fight.
func seed_with(value: int) -> void:
	rng.seed = value
	if wave != null:
		wave.call(&"reset")


## What the house remembers as he reads the hero's file now (house's); nothing without it.
func house_file() -> LINES.House:
	var file: LINES.House = house.call() if house.is_valid() else null
	return file if file != null else LINES.House.new()


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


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


func make_elite() -> void:
	pass


func stops_thrown() -> bool:
	return true


func is_fallen() -> bool:
	return _down


## His seat: the hall's desk by its far wall (OfficeRooms.BOSS_DESK) when he is in the boss's hall;
## where he was put otherwise (a test, F1). He faces the hall's near wall.
func _take_seat() -> void:
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena if is_inside_tree() else null
	if arena != null and arena.layout != null and arena.layout.id == OfficeRooms.BOSS_HALL_ID:
		global_position = arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y))
	face(Vector3.BACK)


## The hall in the world's XZ (the Resolution's way): the arena's, else 24 x 18 round him.
func hall() -> Rect2:
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena if is_inside_tree() else null
	if arena != null and arena.layout != null:
		var size := arena.layout.size
		return Rect2(Vector2(arena.global_position.x, arena.global_position.z) - size * 0.5, size)
	return Rect2(Vector2(global_position.x, global_position.z) - Vector2(12.0, 9.0), Vector2(24.0, 18.0))


## Where the hero stands when he is pulled to the desk: before it.
func desk_front() -> Vector3:
	return Flat.of(global_position) + facing * (body_radius + 0.8)


# --- the fight ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	if look != null:
		look.call(&"tick", step)
	if moves != null and not _down:
		moves.call(&"tick", step)
	if fall != null:
		fall.call(&"tick", step)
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


## The section's first wave, its line (and the file's after «Анкета»'s): new bags.
func _begin_section() -> void:
	say(LINES.of(StringName("KADR_PHASE_%d_LINE" % (section + 1))), tune(&"kadr/read_sec"))
	_chain_turn = 0
	wave.call(&"reset")
	_start_wave()
	_tell_bar()


## A wave planned (KadrWave): its slots in the queue, its clock from nought.
func _start_wave() -> void:
	wave_time = 0.0
	queue.assign(wave.call(&"plan"))
	var kinds: Array = []
	for slot: StringName in queue:
		kinds.append(WAVE.kind_of(slot))
	waves.append(kinds)
	_hold = 0.0


## The section's slots (tests): its singles and doubles.
static func section_slots(index: int) -> Array[StringName]:
	return WAVE.slots_of(index)


## The wave's next slot; its slots done (or kadr/wave_most over) - the pad's window.
func _next_step() -> void:
	if queue.is_empty() or wave_time >= tune(&"kadr/wave_most"):
		queue.clear()
		say(LINES.one("KADR_PAD_%d", rng), tune(&"kadr/line_sec"))
		open_window(PAD, tune(&"kadr/pad_sec"))
		return
	chain = queue.pop_front()
	_chain_turn += 1
	# The scriptwriter: one line of the file a section, at its second slot.
	if _chain_turn == 2:
		var read := LINES.read(section, _told, rng, house_file())
		if read != "":
			say(read, tune(&"kadr/read_sec"))
	var kind: StringName = WAVE.kind_of(chain)
	step_started.emit(chain, kind)
	var hold: float = moves.call(&"run", chain, tune(&"kadr/wave_most") - wave_time)
	steps.append({"step": chain, "chain": chain, "kind": kind, "wave": waves.size() - 1, "t": snappedf(age, 0.001), "until": snappedf(age + maxf(hold, 0.0), 0.001)})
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
	_start_wave()


## «Раздел закрыт»: the wave dropped (what is in the air falls), the next section, the window.
func _turn_page() -> void:
	moves.call(&"cancel")
	queue.clear()
	if window != &"":
		window = &""
	section = mini(section + 1, WAVE.SINGLES.size() - 1)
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
	fall.call(&"put_out")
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
		# The last line stays on to his fall's end.
		var final_line := _final_said == FINAL_AT.size()
		say(LINES.of(StringName("KADR_END_%d" % _final_said)), total - gone + tune(&"kadr/vanish_sec") if final_line else total * 0.3)
		if final_line:
			fall.call(&"slump", total - gone)
	if _final_left <= 0.0:
		var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, target, Vector3.ZERO, 0.0, &"kadr_final")
		last.true_damage = true
		health.apply_hit(last)


## His fall: the bar gone, out of the enemies; his figure and desk shrink away, then he is
## freed (task 91: before, his desk stayed - in his hall and in every room after it).
func _die(_hit: HitInfo) -> void:
	_down = true
	_final_left = -1.0
	moves.call(&"cancel")
	KadrSeal.clear()
	remove_from_group(Groups.ENEMIES)
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	fall.call(&"put_out")
	fall.call(&"begin", tune(&"kadr/vanish_sec"))
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


# --- lines, the bar --------------------------------------------------------------------

func say(text: String, seconds: float) -> void:
	if look != null:
		look.call(&"say", text, seconds)


func line_text() -> String:
	return str(look.call(&"line_text")) if look != null else ""


## The HUD's bar: «Кадровик · <section>», the glass as the shield's colour, the thresholds marked.
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if _down:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	var title := LINES.of(BAR)
	var name_of := LINES.of(StringName("KADR_PHASE_%d" % (section + 1)))
	if name_of != "":
		title = "%s · %s" % [title, name_of]
	var marks := PackedFloat32Array([tune(&"kadr/section_2"), tune(&"kadr/section_3"), tune(&"kadr/section_4")])
	Events.boss_bar_changed.emit(title, health.hp / maxf(health.max_hp, 1.0), glass_up, marks)
