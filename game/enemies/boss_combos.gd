## The Triple-Faced fights in combos (§7а.12): two or three of her blows in a row, `boss/combo_gap` apart, struck
## where she stands; her combos come in waves with one window at the wave's end (§7а.13). The Boss asks next() in
## her pause, after() at a blow's end. Preload it.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"boss/combo_gap": 0.4,
	&"boss/combo_gap_late": 0.25,
	## Only at a wave's end.
	&"boss/combo_window": 3.0,
	&"boss/combo_step": 1.5,
	## A wave's steps by the phase, from min to max: each max a step under 2n, so a wave fits in her face's turn.
	&"boss/wave_min_1": 3.0,
	&"boss/wave_max_1": 5.0,
	&"boss/wave_min_2": 4.0,
	&"boss/wave_max_2": 7.0,
	&"boss/wave_min_3": 4.0,
	&"boss/wave_max_3": 7.0,
	## After a double a single by this chance (after a single a double always): phase 1
	## alternates, later the doubles grow.
	&"boss/wave_single_1": 1.0,
	&"boss/wave_single_2": 0.5,
	&"boss/wave_single_3": 0.35,
	## «Разгон + обвал за спиной»: the collapse's aimed chunks this far past the hero on her line.
	&"boss/cleaner/collapse_behind": 2.0,
	&"boss/cook/near": 4.0,
	&"boss/cleaner/charge_lead": 0.4,
	&"boss/concierge/keys_second_angle": 30.0,
	## 0: her own moves off from her start (Boss.own_moves; a test's pin before she comes).
	&"boss/own_moves": 1.0,
	## §7а.5: phase 3 her tempo this many times (phase_pace), as the Brigade's last third.
	&"boss/phase_3_pace": 1.15,
}
## Steps of a combo past her own blows: the knives again in phases 2-3 only; the
## charge where the hero will be in `charge_lead`; the second keys, turned
## `keys_second_angle` to the side he went, when the first are back; the whistle
## when it may come (else the combo ends with the keys).
const KNIVES_LATE := &"knives_late"
const CHARGE_LEAD := &"charge_lead"
const KEYS_SECOND := &"keys_second"
const WHISTLE_IF := &"whistle_if"
## §8яц.6: «Выпад» first when the hero is over `boss/cook/near` off her.
const LUNGE_IF := &"lunge_if"
## The concierge's keys of a double: in a wave her pause between keys does not hold them (her crowd does); out
## still, she waits for them.
const KEYS_NOW := &"keys_now"
## §7а.12's table: each persona's combos - its name (the record's, the window's),
## «near» (the hero within its first melee blow's reach and a step; with «lunge»
## within `boss/cook/lunge_len`), «far» (only over `boss/cook/lunge_len` off her),
## «late» (phases 2-3), «check» (when her check of documents may come), its steps in
## order. The ladle is its series and its end (the Boss chains them, §8яц.6).
const COMBOS: Dictionary[StringName, Array] = {
	&"cook": [
		{"name": &"under_hand", "near": true, "lunge": true, "blows": [LUNGE_IF, &"boil", &"ladle"]},
		{"name": &"serve", "far": true, "blows": [&"knives", &"boil", KNIVES_LATE]},
	],
	&"cleaner": [
		{"name": &"collapse_cleaning", "blows": [&"collapse", &"charge"]},
		{"name": &"sweep_cleaning", "near": true, "blows": [&"mop", CHARGE_LEAD]},
		{"name": &"flood", "near": true, "late": true, "blows": [&"mop", &"collapse"]},
	],
	&"concierge": [
		{"name": &"round", "blows": [&"keys", KEYS_SECOND, WHISTLE_IF]},
		{"name": &"check", "check": true, "blows": [&"keys", &"check"]},
	],
}
## While the keys are out (or her shield stands) she looks again this soon.
const LOOK_AGAIN := 0.1
## A wave's steps.
const SINGLE := &"single"
const DOUBLE := &"double"
const WAVES := "waves"
const DOUBLES_RUN := preload("res://enemies/boss_doubles.gd")
const WAY := preload("res://enemies/boss_way.gd")

## The combo running ({} none), its next step; the last combo begun.
var combo: Dictionary = {}
var step: int = 0
var last_name: StringName = &""
## Waiting for her shield's fate (the «check» combo's end).
var shield_wait: bool = false
## The wave: its steps as drawn, the steps still to come, the kind of the last step begun (&"" none this wave).
var wave_plan: Array[StringName] = []
var wave: Array[StringName] = []
var last_kind: StringName = &""
## This wave's steps as begun, in order (a step that gave way counted as it went).
var played: Array[StringName] = []
## No double may come where one is due after a single (and her keys are not out): the wave ends short.
var _short: bool = false
var doubles := DOUBLES_RUN.new()
## Her fight's randomness (the Boss's, by the run's seed): her waves and combos drawn from it.
var rng: RandomNumberGenerator
## §7а.11: name -> {started, finished, hero_damage} (the hero's health lost in it); WAVES -> {count, steps,
## doubles}.
var tally: Dictionary = {}
var _hero_hp: float = -1.0


## Her next move in her pause: {"blow", "step" (m), "aim" (a way, or none)}, or
## {"wait": seconds}.
func next(boss: Boss) -> Dictionary:
	if shield_wait:
		if boss.tenants.shielded:
			return {"wait": LOOK_AGAIN}
		# Broken: its stun was the hero's (Boss._break_shield); the wave goes on, or is over.
		_end(boss, true)
	if not combo.is_empty():
		return _next_step(boss)
	if wave.is_empty():
		draw_wave(boss)
	var pick := _pick_step(boss)
	if pick.is_empty() and _short:
		# No double may come after a single (the concierge's crowd): her wave ends here.
		_short = false
		wave.clear()
		note(WAVES, "short")
		return {"wait": _open(boss, last_name, &"")}
	if pick.is_empty():
		return {"wait": LOOK_AGAIN}
	combo = pick
	step = 0
	last_name = pick["name"]
	doubles.begin(pick)
	_count(pick["name"], "started")
	_hero_hp = _hero(boss)
	var move := _next_step(boss)
	if bool(pick.get("near", false)) and move.has("blow") and move["blow"] != Boss.LUNGE:
		move["step"] = _step(boss, _melee_of(pick))
	return move


## The pause after `blow` (its own `pause` for a blow alone): inside a combo, and
## between a wave's steps, combo_gap; at the wave's end combo_window, its window opened.
func after(boss: Boss, blow: StringName, pause: float) -> float:
	if combo.is_empty():
		if Boss.WINDOW_BLOWS.has(blow):
			boss.window_opened.emit(blow, pause)
		return pause
	step += 1
	if blow == Boss.CHECK and boss.tenants.shielded:
		shield_wait = true
		return LOOK_AGAIN
	if _more(boss):
		return gap(boss)
	return _combo_done(boss, blow)


## A run's end (BossRuns._stunned), its combo's last: `crashed` into something, or
## her last run with no crash. A crash's stun `open` is the hero's mid-wave (the
## wave goes on after it) and the window at its end; her last run with no crash
## goes straight on mid-wave, stunned `open` at the wave's end. Its window opened.
func after_run(boss: Boss, crashed: bool, open: float) -> float:
	if combo.is_empty():
		boss.window_opened.emit(Boss.CHARGE, open)
		return open
	step += 1
	var name := StringName(combo["name"])
	_end(boss, true)
	if not wave.is_empty() and not crashed:
		return gap(boss)
	boss.window_opened.emit(name, open)
	return open


## True when her run now ends mid-wave: her combo's last step, more steps of the wave to come.
func wave_goes_on() -> bool:
	return not combo.is_empty() and not wave.is_empty()


## Between her blows in a combo, between a wave's steps (§7а.12).
func gap(boss: Boss) -> float:
	return boss.tune(&"boss/combo_gap_late") if boss.phase >= 2 else boss.tune(&"boss/combo_gap")


## How long her ladle stays in the floor after the blow from above now (BossLook.play_slam):
## the window where it ends her wave, the gap where her wave goes on; alone its own.
func slam_hold(boss: Boss) -> float:
	if combo.is_empty():
		return boss.tune(&"boss/cook/slam_stuck")
	return boss.tune(&"boss/combo_window") if wave.is_empty() and not _more(boss, step + 1) else gap(boss)


## §7а.5: her tempo now - in phase 3 `boss/phase_3_pace`, else 1. Her walk, the cleaner's runs and the cook's
## «Выпад» go this many times faster, the windups of all three faces (the ladle's yank too) as many times
## shorter; her windows, glitches and changes keep theirs.
func phase_pace(boss: Boss) -> float:
	return maxf(boss.tune(&"boss/phase_3_pace"), 0.01) if boss.phase >= 3 else 1.0


## Her change cuts the combo off (its window the change's stun).
func cut(boss: Boss) -> void:
	if not combo.is_empty():
		_end(boss, false)
	shield_wait = false
	wave.clear()
	wave_plan.clear()
	played.clear()
	last_kind = &""
	doubles.cut()


## Her combo played to its end (its last `blow`): the wave's next step after
## combo_gap, or the wave's window - combo_window, open, not stunned; she stands
## shaken (BossLook: the shock clip), the ladle stuck in the floor where it ends one.
func _combo_done(boss: Boss, blow: StringName) -> float:
	var name := StringName(combo["name"])
	_end(boss, true)
	if not wave.is_empty():
		return gap(boss)
	return _open(boss, name, blow)


## The wave's window after `name` (its last `blow`), combo_window long.
func _open(boss: Boss, name: StringName, blow: StringName) -> float:
	var open := boss.tune(&"boss/combo_window")
	boss.window_opened.emit(name, open)
	if blow != Boss.SLAM:
		boss.figure.play_clip(Boss.CLIP_SHOCK, open)
	return open


## A new wave, drawn by the seed: `boss/wave_min_<phase>` to `boss/wave_max_<phase>` steps, each a single (one of
## her combos) or a double (BossDoubles); after a single always a double, after a double a single by
## `boss/wave_single_<phase>` (a wave begins as after a double). Where no double may come after a single (the
## concierge's keys in her crowd) the wave ends there. A stun mid-wave (a crash, the shield broken) is the hero's
## and the wave goes on after it; her change cuts it off.
func draw_wave(boss: Boss) -> void:
	var phase := clampi(boss.phase, 1, 3)
	var low := maxi(roundi(boss.tune(StringName("boss/wave_min_%d" % phase))), 1)
	var size := rng.randi_range(low, maxi(roundi(boss.tune(StringName("boss/wave_max_%d" % phase))), low))
	var single_after := boss.tune(StringName("boss/wave_single_%d" % phase))
	wave_plan.clear()
	var previous := DOUBLE
	for k in size:
		var kind := DOUBLE if previous == SINGLE else (SINGLE if rng.randf() < single_after else DOUBLE)
		wave_plan.append(kind)
		previous = kind
	wave = wave_plan.duplicate()
	played.clear()
	last_kind = &""
	note(WAVES, "count")


## The wave's next step as a combo the moment allows ({} none yet): a double where
## none fits gives way to a single only after a double (the single after it turned a
## double); a single where none fits, a double.
func _pick_step(boss: Boss) -> Dictionary:
	var kind: StringName = wave[0]
	var pick := doubles.pick(boss, last_name) if kind == DOUBLE else _pick(boss)
	if pick.is_empty() and kind == DOUBLE and last_kind != SINGLE:
		pick = _pick(boss)
		if not pick.is_empty():
			kind = SINGLE
			if wave.size() > 1:
				wave[1] = DOUBLE
	elif pick.is_empty() and kind == SINGLE:
		pick = doubles.pick(boss, last_name)
		kind = DOUBLE
	if pick.is_empty():
		_short = kind == DOUBLE and last_kind == SINGLE and not boss.tenants.keys_out()
		return {}
	wave.pop_front()
	last_kind = kind
	played.append(kind)
	note(WAVES, "steps")
	if kind == DOUBLE:
		note(WAVES, "doubles")
	return pick


func _end(boss: Boss, finished: bool) -> void:
	if finished:
		_count(combo["name"], "finished")
	_count(combo["name"], "hero_damage", maxf(_hp_lost(boss), 0.0))
	combo = {}
	step = 0
	shield_wait = false


## The combo's next step as her move; past a step that may not come, the next.
func _next_step(boss: Boss) -> Dictionary:
	var blows: Array = combo["blows"]
	while step < blows.size():
		var token: StringName = blows[step]
		match token:
			KNIVES_LATE:
				if boss.phase >= 2:
					return {"blow": Boss.KNIVES}
			LUNGE_IF:
				if boss.distance_to_target() > boss.tune(&"boss/cook/near"):
					return {"blow": Boss.LUNGE}
			CHARGE_LEAD:
				return {"blow": Boss.CHARGE, "aim": WAY.lead_aim(boss, boss.tune(&"boss/cleaner/charge_lead"))}
			KEYS_SECOND:
				if boss.tenants.keys_out():
					return {"wait": LOOK_AGAIN}
				if boss.tenants.keys_may(true):
					return {"blow": Boss.KEYS, "aim": second_keys(boss)}
			WHISTLE_IF:
				if boss.tenants.whistle_may():
					return {"blow": Boss.WHISTLE}
			Boss.KEYS:
				if boss.tenants.keys_may(false):
					return {"blow": Boss.KEYS}
			KEYS_NOW:
				if boss.tenants.keys_out():
					return {"wait": LOOK_AGAIN}
				if boss.tenants.keys_may(true):
					return {"blow": Boss.KEYS}
			_:
				return {"blow": token}
		step += 1
	# Nothing more may come: the wave's next step, or its window.
	return {"wait": _combo_done(boss, &"")}


## True while a step of the combo may still come from `from` on (-1: its next; the
## steps that may not, skipped).
func _more(boss: Boss, from: int = -1) -> bool:
	var blows: Array = combo["blows"]
	for k in range(step if from < 0 else from, blows.size()):
		match StringName(blows[k]):
			KNIVES_LATE:
				if boss.phase >= 2:
					return true
			WHISTLE_IF:
				if boss.tenants.whistle_may():
					return true
			_:
				return true
	return false


## A combo the distance allows, at random, not the last one when another may. No walk to reach: «near» only when
## the hero is within its first blow's reach and a step of `boss/combo_step`. The cook (§8яц.6): within
## `boss/cook/near` «Под руку», within `boss/cook/lunge_len` the same begun with «Выпад», further «Подача».
func _pick(boss: Boss) -> Dictionary:
	var distance := boss.distance_to_target()
	var fit: Array[Dictionary] = []
	for one: Dictionary in COMBOS.get(boss.persona, []):
		if bool(one.get("late", false)) and boss.phase < 2:
			continue
		var near := boss.tune(&"boss/cook/lunge_len") if bool(one.get("lunge", false)) else _reach(boss, _melee_of(one)) + boss.tune(&"boss/combo_step")
		if bool(one.get("near", false)) and distance > near:
			continue
		if bool(one.get("far", false)) and distance <= boss.tune(&"boss/cook/lunge_len"):
			continue
		if bool(one.get("check", false)) and not boss.tenants.check_may():
			continue
		if one["blows"][0] == Boss.KEYS and not bool(one.get("check", false)) and not boss.tenants.keys_may(false):
			continue
		fit.append(one)
	var fresh: Array[Dictionary] = []
	for one in fit:
		if one["name"] != last_name:
			fresh.append(one)
	if not fresh.is_empty():
		fit = fresh
	return {} if fit.is_empty() else fit[rng.randi() % fit.size()]


## The first melee blow of `one` (its «near» is that blow's reach).
static func _melee_of(one: Dictionary) -> StringName:
	for blow: StringName in one["blows"]:
		if blow == Boss.LADLE or blow == Boss.MOP:
			return blow
	return one["blows"][0]


static func _reach(boss: Boss, blow: StringName) -> float:
	match blow:
		Boss.LADLE:
			# The cook's «near»: the boiling water first, its series after it.
			return maxf(boss.tune(&"boss/cook/ladle_range") + boss.body_radius, boss.tune(&"boss/cook/near") - boss.tune(&"boss/combo_step"))
		Boss.MOP:
			return boss.tune(&"boss/cleaner/sweep_radius") + boss.body_radius
	return INF


## Her step over the windup to within `blow`'s reach: combo_step at most.
func _step(boss: Boss, blow: StringName) -> float:
	var reach := _reach(boss, blow)
	if reach == INF:
		return 0.0
	var short := boss.distance_to_target() - (boss.tune(&"boss/cook/ladle_range") + boss.body_radius if blow == Boss.LADLE else reach)
	return clampf(short, 0.0, boss.tune(&"boss/combo_step"))


## The second keys: `keys_second_angle` off the first's line, to the side the hero went.
func second_keys(boss: Boss) -> Vector3:
	var to := boss.direction_to_target()
	var turn := deg_to_rad(boss.tune(&"boss/concierge/keys_second_angle"))
	var ahead := WAY.lead_aim(boss, 0.5)
	var left := to.rotated(Vector3.UP, turn)
	var right := to.rotated(Vector3.UP, -turn)
	return left if left.dot(ahead) >= right.dot(ahead) else right


## §8яц.6-8's record (§7а.11): `row` of the tally -> {field: a count, or a «*damage» sum}.
func note(row: String, field: String, amount: float = 1.0) -> void:
	var fields: Dictionary = tally.get_or_add(row, {})
	fields[field] = snappedf(float(fields.get(field, 0.0)) + amount, 0.1) if field.ends_with("damage") else int(fields.get(field, 0)) + int(amount)


func _count(name: StringName, field: String, amount: float = 1.0) -> void:
	var key := String(name)
	if not tally.has(key):
		tally[key] = {"started": 0, "finished": 0, "hero_damage": 0.0}
	var row: Dictionary = tally[key]
	row[field] = snappedf(float(row[field]) + amount, 0.1) if field == "hero_damage" else int(row[field]) + int(amount)


static func _hero(boss: Boss) -> float:
	var health := boss.target.get_node_or_null(^"Health") as Health if is_instance_valid(boss.target) else null
	return health.hp if health != null else -1.0


## The hero's health lost since the move began (healing in it not counted back).
func _hp_lost(boss: Boss) -> float:
	var now := _hero(boss)
	return _hero_hp - now if _hero_hp >= 0.0 and now >= 0.0 else 0.0
