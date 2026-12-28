## «Кадровик», tier 3's boss (§8яэ.4): he sits at one of his hall's desks (KadrDesks), his attacks out of it into the
## hall, behind glass that holds every blow; windows (the pad after a wave, «Подпишите здесь», «Раздел закрыт») drop
## it, and after a window he rides to another desk (KadrRide) with no glass. Waves of KadrMoves slots (KadrWave) by health sections, faster each; at 0 his finale and KadrFall. Lines
## KADR_*, look KadrLook (prototype).
class_name Kadrovik
extends Enemy

signal window_opened(kind: StringName, seconds: float)
signal window_closed(kind: StringName)
signal section_changed(section: int)
signal step_started(step: StringName, chain: StringName)

const ROLE := &"kadr"
## Its traits (Traits): what the rules of the fight read of its body - a boss's whole: the world's slow by half, the
## psychosis ladder's «Злые» only, no decoy, no pull, no mark's boost.
const TRAITS: Array[StringName] = [
	Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.NO_PULL, Traits.DECOY_PROOF, Traits.TROPHY_BOSS,
	Traits.MARK_PROOF,
]
const SCENE := "res://enemies/kadrovik.tscn"
## His draws' seed while the run has given him none (seed_with): never the clock or the
## instance, so a run and a test replay (engineering §6.2).
const DEFAULT_SEED := 7207
const MOVES := preload("res://enemies/kadr_moves.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const SPOKEN := preload("res://text/spoken.gd")
const LOOK := preload("res://art/kadr_look.gd")
const SPEECH := preload("res://art/speech_label.gd")
const WAVE := preload("res://enemies/kadr_wave.gd")
const FALL := preload("res://enemies/kadr_fall.gd")
const DESKS := preload("res://enemies/kadr_desks.gd")
const RIDES := preload("res://enemies/kadr_ride.gd")
const PAD := &"pad"
const SIGN := &"sign"
const PAGE := &"page"
const RIDE := &"ride"
const TUNING: Dictionary[StringName, float] = {
	## A fight of 2-2.5 min, 6-7 waves, at a strong player's damage in a window and the tier's more health on it.
	&"kadr/hp": 6250.0,
	## The sections' thresholds (shares of his health).
	&"kadr/section_2": 0.7,
	&"kadr/section_3": 0.4,
	&"kadr/section_4": 0.15,
	&"kadr/intro_sec": 3.0,
	## The place his fight begins at: a row of his hall's table (OfficeRooms.BOSS_DESKS), 0 - by the far wall.
	&"kadr/first_desk": 0.0,
	## The ride to another desk after a window (KadrRide): the red of its whole way this long, then its speed, its blow and
	## push (m), its width; its bounces off the walls by section. Not by the section's tempo.
	&"kadr/ride_warn": 0.7,
	&"kadr/ride_speed": 14.0,
	&"kadr/ride_damage": 30.0,
	&"kadr/ride_knock": 5.0,
	&"kadr/ride_width": 2.0,
	&"kadr/ride_bounces_1": 0.0,
	&"kadr/ride_bounces_2": 0.0,
	&"kadr/ride_bounces_3": 1.0,
	&"kadr/ride_bounces_4": 2.0,
	## The wave's slots (KadrWave): doubles and singles, each count out of its range by the run's seed. A wave never
	## longer than wave_most (the pad at the end of the step it passed on). Then the pad's window.
	&"kadr/wave_doubles_min": 4.0,
	&"kadr/wave_doubles_max": 7.0,
	&"kadr/wave_singles_min": 1.0,
	&"kadr/wave_singles_max": 3.0,
	&"kadr/wave_most": 15.0,
	## The paper's doubles this many times in a bag, the other doubles once; the single stamps from «Взыскания» in
	## this share of the bags.
	&"kadr/paper_weight": 3.0,
	&"kadr/stamp_late_share": 0.5,
	&"kadr/pad_sec": 5.0,
	&"kadr/page_sec": 4.0,
	## The wave's tempo a section: telegraphs / (1 + this x section), speeds x it.
	&"kadr/tempo_step": 0.1,
	## A step to the next (no pause: the chain's breath).
	&"kadr/link": 0.1,
	## The stamp: its plate, its red outline, its blow; the trace of it, «ОТКАЗАНО», lies refusal_sec.
	&"kadr/stamp_size": 2.2,
	## The tempo never cuts a stamp's red below the run out of a plate centred on the hero - its half-diagonal and his
	## body at his base run - plus kadr/stamp_react (KadrMoves.stamp_warn).
	&"kadr/stamp_warn": 0.75,
	&"kadr/stamp_react": 0.3,
	&"kadr/stamp_damage": 22.0,
	&"kadr/refusal_sec": 5.0,
	## «Печать» a volley: this many plates at once (late from «Взыскания»), aimed where the hero will be (his run x the
	## red's time x stamp_lead, kadr/stamp_lead_max metres at most).
	&"kadr/stamp_volley": 3.0,
	&"kadr/stamp_volley_late": 3.0,
	&"kadr/stamp_lead": 0.8,
	&"kadr/stamp_lead_max": 4.0,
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
	## «По вызову»: clerks of «Отдел» (a courier while that many of his clerks live).
	&"kadr/call_count": 2.0,
	&"kadr/call_cap": 2.0,
	&"kadr/call_hold": 0.5,
	## «Резолюция»: the line across the hall with its gap.
	&"kadr/res_speed": 6.0,
	&"kadr/res_gap": 3.0,
	## The crossed two's gaps (wider; no stamp in them while they go).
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
	## «Циркуляр»: a ring of sheets out of his desk across the hall - its red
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
	## Gaps from «Анкета»; in «Анкета» and «Характеристика» ring_gaps_early of them, so a ring can be left on foot,
	## with no dash, from almost anywhere in the hall.
	&"kadr/ring_gaps_from": 0.0,
	&"kadr/ring_gaps_early": 3.0,
	&"kadr/ring_double": 1.0,
	&"kadr/ring_hold": 0.7,
	## «Циркуляр» in a series - this many rings (from «Взыскания» _late) this far apart (no shorter than the dash's
	## turn; not by the tempo), each with its gaps.
	&"kadr/burst_count": 2.0,
	&"kadr/burst_count_late": 4.0,
	&"kadr/burst_gap": 1.0,
	## His lines over his head: the file's and the sections' this long, the attacks' this long.
	&"kadr/read_sec": 2.5,
	&"kadr/line_sec": 1.8,
	## The finale: its lines (ENDINGS) from its start, his fall at its end; with kadr/vanish_sec about
	## as long as the Trio's and the Brigade's falls.
	&"kadr/final_sec": 2.5,
	## His fall: his figure with his desk and the paw shrink away this long, then he is gone.
	&"kadr/vanish_sec": 0.4,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [
	&"kadr/archive_damage",
	&"kadr/res_damage",
	&"kadr/ride_damage",
	&"kadr/ring_damage",
	&"kadr/sheet_damage",
	&"kadr/sign_damage",
	&"kadr/stamp_damage",
]
## The finale's endings, one a fight, never the last fight's again, and by the count of an ending's lines their shares
## of kadr/final_sec (the last one the longest, to his fall's end).
const ENDINGS: Array[Array] = [
	[&"KADR_END_1", &"KADR_END_2", &"KADR_END_3", &"KADR_END_4"],
	[&"KADR_FALL_1_A", &"KADR_FALL_1_B"], [&"KADR_FALL_2_A", &"KADR_FALL_2_B"], [&"KADR_FALL_3_A", &"KADR_FALL_3_B"],
]
const FINAL_AT: Dictionary[int, Array] = {4: [0.0, 0.2, 0.4, 0.6], 2: [0.0, 0.5]}
## Whose lines said last the save keeps ([talks] kadrovik/...).
const SAVE_WHO := &"kadrovik"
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
var moves: MOVES
var look: LOOK
## His last blow and his fall (KadrFall): his things out, his figure gone.
var fall: FALL
## His places and their desks (KadrDesks).
var desks: DESKS
## His way from one to another (KadrRide): the window RIDE.
var ride: RIDES
## His waves' slots and bags (KadrWave).
var wave: WAVE
var rng := RandomNumberGenerator.new()
## «Дом помнит» (§8яэ.4, the hero's file): func() -> KadrLines.House, given by the run as he comes
## (engineering §1.1: up only by a Callable); none - nothing remembered (a test).
var house: Callable = Callable()
## The key of his line about the last fight with the hero (§8ц.9), given by the run as he comes; &"" none.
var greeting: StringName = &""

var _hold: float = 0.0
var _intro_left: float = -1.0
## The wave's seconds of attacks so far (the windows not counted).
var wave_time: float = 0.0
## The slots begun in this section.
var _chain_turn: int = 0
var _turn_due: bool = false
## The section turned («Раздел закрыт»), its first wave not begun: after the window and the ride.
var _section_due: bool = false
var _final_left: float = -1.0
var _final_said: int = 0
## The lines of this fight's ending (ENDINGS).
var _ending: Array[StringName] = []
var _down: bool = false
var _told: Array = []
var _hit_close_said: bool = false
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false


func _init() -> void:
	role = ROLE
	traits.assign(TRAITS)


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
	look.build(self)
	desks = DESKS.new()
	add_child(desks)
	ride = RIDES.new(self, desks)
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	# §8яд, §8н.6: a warm-up's build under the floor is no fight - no big bar from it, nor its going.
	_bar_told = is_inside_tree() and not EnemyWarmup.is_warmup(self)
	moves.warm()
	ride.warm()
	_take_seat.call_deferred()
	_tell_bar()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# His steps' delayed parts hold lambdas of KadrMoves (a cycle): let go.
	if moves != null:
		moves.cancel()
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
		wave.reset()


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _max_hp() -> float:
	return tune(&"kadr/hp")


# --- he never walks, is never pushed, grabbed, stunned, made elite -------------------

func push_scale() -> float:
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


## His places: his hall's (OfficeRooms.BOSS_DESKS) when he is in it; the one where he was put otherwise (a test, F1),
## he facing the near wall.
func _take_seat() -> void:
	if not is_inside_tree():
		return
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena != null and arena.layout != null and arena.layout.id == OfficeRooms.BOSS_HALL_ID:
		desks.lay(arena, OfficeRooms.BOSS_DESKS, roundi(tune(&"kadr/first_desk")))
	else:
		desks.lay_one(global_position, Vector3.BACK)
	_sit()


## At his desk of now, facing the hall from it.
func _sit() -> void:
	var place := desks.his()
	global_position = place.at
	face(place.facing)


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


## Where his trophy lies: before his desk - on its spot itself it would hide the door's «ДАЛЬШЕ».
func _trophy_spot(_spot_of: Callable) -> Vector3:
	return desk_front()


# --- the fight ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	if look != null:
		look.tick(step)
		_place_line()
	if moves != null and not _down:
		moves.tick(step)
	if fall != null:
		fall.tick(step)
	KadrSeal.tick(self, step)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	if _down:
		return
	age += delta
	if _final_left >= 0.0:
		ride.tick(delta)
		_tick_final(delta)
		return
	if window == RIDE:
		if not ride.tick(delta):
			_close_window()
		return
	if not has_live_target():
		return
	if _intro_left < 0.0:
		_intro_left = tune(&"kadr/intro_sec")
		# §8ц.9: about the last fight, else one of his own; the show's chance - the fight's draws never hear of it.
		say(LINES.of(greeting if greeting != &"" else SPOKEN.next(LedBoard.numbered("KADR_OPEN_%d"), SAVE_WHO, "open")), tune(&"kadr/read_sec"))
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
	if moves.busy():
		return
	_hold -= delta
	if _hold > 0.0:
		return
	_next_step()


## The section's first wave, its line (and the file's after «Анкета»'s): new bags.
func _begin_section() -> void:
	_section_due = false
	say(LINES.of(StringName("KADR_PHASE_%d_LINE" % (section + 1))), tune(&"kadr/read_sec"))
	_chain_turn = 0
	wave.reset()
	_start_wave()
	_tell_bar()


## A wave planned (KadrWave): its slots in the queue, its clock from nought.
func _start_wave() -> void:
	wave_time = 0.0
	queue.assign(wave.plan())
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
	# One line of the file a section, at its second slot.
	if _chain_turn == 2:
		var read := LINES.read(section, _told, rng, LINES.file_of(house))
		if read != "":
			say(read, tune(&"kadr/read_sec"))
	var kind: StringName = WAVE.kind_of(chain)
	step_started.emit(chain, kind)
	var hold := moves.run(chain, tune(&"kadr/wave_most") - wave_time)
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


## A window's end: after the pad's and the page's he rides to another desk, if he has one, his glass still out; at his
## desk - the glass up and the fight goes on.
func _close_window() -> void:
	var was := window
	window = &""
	window_left = 0.0
	window_closed.emit(was)
	if (was == PAD or was == PAGE) and _ride_away():
		return
	if _turn_due:
		# The section's last blow came on the way: its window begins with no glass between.
		return
	_set_glass(true)
	if was == SIGN:
		moves.sign_over()
	elif _section_due:
		_begin_section()
	else:
		_start_wave()


## Off to another desk (the window RIDE); false when he has none.
func _ride_away() -> bool:
	var seconds := ride.begin(hall(), roundi(tune(StringName("kadr/ride_bounces_%d" % (section + 1)))), rng)
	if seconds > 0.0:
		open_window(RIDE, seconds)
	return seconds > 0.0


## «Раздел закрыт»: the wave dropped (what is in the air falls), the next section, the window.
func _turn_page() -> void:
	moves.cancel()
	queue.clear()
	window = &""
	_section_due = true
	section = mini(section + 1, WAVE.SINGLES.size() - 1)
	section_changed.emit(section)
	Events.sfx.emit(&"kadr_page", global_position)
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
		look.flash_glass()
		Events.sfx.emit(&"kadr_glass_hit", global_position + Vector3(0.0, 1.2, 0.0))
		return false
	var floor := floor_hp()
	if section < 3 and health.hp - hit.amount <= floor:
		hit.amount = maxf(health.hp - floor, 0.0)
		# One section a window: none more before the new one's first wave.
		if not _section_due:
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
	if up != glass_up:
		Events.sfx.emit(&"kadr_glass_up" if up else &"kadr_glass_down", global_position)
	glass_up = up
	look.set_glass(up)
	_tell_bar()


# --- the finale --------------------------------------------------------------------------

func _begin_final() -> void:
	if _final_left >= 0.0:
		return
	moves.cancel()
	queue.clear()
	window = &""
	KadrSeal.clear()
	fall.put_out()
	ride.home()
	_final_left = tune(&"kadr/final_sec")
	_final_said = 0
	_ending = _choose_ending()
	_set_glass(false)


## An ending for this fight, never the last fight's again.
func _choose_ending() -> Array[StringName]:
	var firsts: Array[StringName] = []
	for ending: Array in ENDINGS:
		firsts.append(ending[0])
	var out: Array[StringName] = []
	out.assign(ENDINGS[firsts.find(SPOKEN.next(firsts, SAVE_WHO, "ending"))])
	return out


func is_final() -> bool:
	return _final_left >= 0.0


func _tick_final(delta: float) -> void:
	var total := tune(&"kadr/final_sec")
	_final_left -= delta
	var gone := total - _final_left
	var times: Array = FINAL_AT[_ending.size()]
	while _final_said < _ending.size() and gone >= float(times[_final_said]) * total:
		_final_said += 1
		# A line stays till the next one, the last to his fall's end.
		var final_line := _final_said == _ending.size()
		say(LINES.of(_ending[_final_said - 1]), total - gone + tune(&"kadr/vanish_sec") if final_line else total)
		if final_line:
			fall.slump(total - gone)
	if _final_left <= 0.0:
		var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, target, Vector3.ZERO, 0.0, &"kadr_final")
		last.true_damage = true
		health.apply_hit(last)


## His fall: the bar gone, out of the enemies; his figure and desk shrink away, then he is freed, so nothing of
## his stays in later rooms.
func _die(_hit: HitInfo) -> void:
	_down = true
	_final_left = -1.0
	moves.cancel()
	ride.stop()
	KadrSeal.clear()
	remove_from_group(Groups.ENEMIES)
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	fall.put_out()
	fall.begin(tune(&"kadr/vanish_sec"))
	Events.sfx.emit(&"kadr_fall", global_position)
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


# --- lines, the bar --------------------------------------------------------------------

func say(text: String, seconds: float) -> void:
	if look != null:
		look.say(text, seconds)
		_place_line()


## His line on the floor before his desk; the glass's sign over the glass, with no room there under the line.
func _place_line() -> void:
	if not is_inside_tree():
		return
	if line_text() != "":
		var nearer := Vector3.BACK * LOOK.LINE_ASIDE * (1.0 - facing.dot(Vector3.BACK))
		SPEECH.place(look.line, desk_front() + facing * LOOK.LINE_BEFORE + nearer + Vector3.UP * LOOK.LINE_HEIGHT)
	if glass_up:
		var top := global_position + Vector3.UP * LOOK.GLASS_HEIGHT
		SPEECH.place_clear(look.sign_label, top, LOOK.SIGN_OVER, desk_front(), look.line if look.line.visible else null)


func line_text() -> String:
	return look.line_text() if look != null else ""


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
