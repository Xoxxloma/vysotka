## Rules §7а.12 (task 44.3, the author: «все её атаки — это склейка одиночных, а у
## бригады это выглядит как монолитная»): the Triple-Faced fights in combos - two
## or three of her blows in a row, `boss/combo_gap` from one's end to the next's
## windup (`_late` in phases 2-3), no pause of a blow inside; one window at the end,
## `boss/combo_window` open (not stunned) - or the stun of a crashed run or a broken
## shield where the combo ends in one. No walk to reach before a blow: a combo
## begins where she stands, «near» only when the hero is within its first blow's
## reach and a step of `boss/combo_step` (taken over that windup). §8яц.6 (task 59):
## no walk of the cook's after her window - the hero within `boss/cook/near` gets
## «Под руку», within `boss/cook/lunge_len` the same begun with «Выпад», further
## «Подача»; her series ends by where he is (boss_cook.gd). Which combo - at random
## of those the distance allows, never the same twice running; between combos a
## single blow of hers by `boss/single_chance`, never two running, none in phase 1.
## Her change cuts a combo off. Each combo's record (§7а.11): started, ended in its
## window, the hero's health lost in it; the single blows apart. The Boss asks
## next() in her pause, after() at a blow's end. No class_name:
## preload("res://enemies/boss_combos.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"boss/combo_gap": 0.4,
	&"boss/combo_gap_late": 0.25,
	&"boss/combo_window": 2.0,
	&"boss/combo_step": 1.5,
	&"boss/single_chance": 0.3,
	&"boss/cook/near": 4.0,
	&"boss/cleaner/charge_lead": 0.4,
	&"boss/concierge/keys_second_angle": 30.0,
	## 0: her own moves off from her start (Boss.own_moves; a test's pin before she comes).
	&"boss/own_moves": 1.0,
	## Task 60.4 (the author: «может ей скорости добавить в последней трети в разбегах
	## и атаках как у бригады»): phase 3 her tempo this many times (phase_pace).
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
const SINGLES := &"singles"

## The combo running ({} none), its next step; the last combo begun, whether the
## last move was a single blow.
var combo: Dictionary = {}
var step: int = 0
var last_name: StringName = &""
var last_single: bool = false
## A single blow running (its window is its own).
var single: bool = false
## Waiting for her shield's fate (the «check» combo's end).
var shield_wait: bool = false
## §7а.11: name -> {started, finished, hero_damage}; SINGLES -> {count, hero_damage}.
var tally: Dictionary = {}
var _hero_hp: float = -1.0


## Her next move in her pause: {"blow", "step" (m), "aim" (a way, or none)}, or
## {"wait": seconds}.
func next(boss: Boss) -> Dictionary:
	if shield_wait:
		if boss.shielded:
			return {"wait": LOOK_AGAIN}
		# Broken: its stun was the window (Boss._break_shield).
		_end(boss, true)
	if not combo.is_empty():
		return _next_step(boss)
	if boss.phase >= 2 and not last_single and boss.rng().randf() < boss.tune(&"boss/single_chance"):
		var blow := _single(boss)
		if blow != &"":
			last_single = true
			single = true
			_count(SINGLES, "count")
			_hero_hp = _hero(boss)
			return {"blow": blow, "step": _step(boss, blow)}
	var pick := _pick(boss)
	if pick.is_empty():
		return {"wait": LOOK_AGAIN}
	combo = pick
	step = 0
	last_name = pick["name"]
	last_single = false
	_count(pick["name"], "started")
	_hero_hp = _hero(boss)
	var move := _next_step(boss)
	if bool(pick.get("near", false)) and move.has("blow") and move["blow"] != Boss.LUNGE:
		move["step"] = _step(boss, _melee_of(pick))
	return move


## The pause after `blow` (its own `pause` a single's or none of a combo's): inside
## a combo combo_gap; at its end combo_window (§8яц.6: «Выпад»'s own `pause`), its
## window opened then (none where a stun of its end is the window). A single opens
## its old window.
func after(boss: Boss, blow: StringName, pause: float) -> float:
	if single or combo.is_empty():
		single = false
		_count(SINGLES, "hero_damage", maxf(_hp_lost(boss), 0.0))
		if Boss.WINDOW_BLOWS.has(blow):
			boss.window_opened.emit(blow, pause)
		return pause
	step += 1
	if blow == Boss.CHECK and boss.shielded:
		shield_wait = true
		return LOOK_AGAIN
	if _more(boss):
		return boss.tune(&"boss/combo_gap_late") if boss.phase >= 2 else boss.tune(&"boss/combo_gap")
	return _window(boss, pause if blow == Boss.LUNGE else -1.0)


## A run's end (Boss._slip / _crash), its last: a crash's stun `open` is the
## window, a slip's combo_window inside a combo (`open` a single's); its window opened.
func after_run(boss: Boss, crashed: bool, open: float) -> float:
	if single or combo.is_empty():
		single = false
		_count(SINGLES, "hero_damage", maxf(_hp_lost(boss), 0.0))
		boss.window_opened.emit(Boss.CHARGE, open)
		return open
	step += 1
	if crashed:
		boss.window_opened.emit(StringName(combo["name"]), open)
		_end(boss, true)
		return open
	return _window(boss)


## Rules §7а.5 (task 60.4, as the Brigade's phase 3, ×1.15): her tempo now - in
## phase 3 `boss/phase_3_pace`, else 1. Her walk, the cleaner's runs and the cook's
## «Выпад» go this many times faster, the windups of all three faces (the ladle's
## yank too) as many times shorter; her windows, glitches and changes keep theirs.
func phase_pace(boss: Boss) -> float:
	return maxf(boss.tune(&"boss/phase_3_pace"), 0.01) if boss.phase >= 3 else 1.0


## Her change cuts the combo off (its window the change's stun).
func cut(boss: Boss) -> void:
	if not combo.is_empty():
		_end(boss, false)
	single = false
	shield_wait = false


## The combo's window, `open` long (below 0: combo_window).
func _window(boss: Boss, open: float = -1.0) -> float:
	open = boss.tune(&"boss/combo_window") if open < 0.0 else open
	boss.window_opened.emit(StringName(combo["name"]), open)
	_end(boss, true)
	return open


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
				return {"blow": Boss.CHARGE, "aim": boss.lead_aim(boss.tune(&"boss/cleaner/charge_lead"))}
			KEYS_SECOND:
				if boss.keys_out():
					return {"wait": LOOK_AGAIN}
				if boss.keys_may(true):
					return {"blow": Boss.KEYS, "aim": _second_keys(boss)}
			WHISTLE_IF:
				if boss.whistle_may():
					return {"blow": Boss.WHISTLE}
			Boss.KEYS:
				if boss.keys_may(false):
					return {"blow": Boss.KEYS}
			_:
				return {"blow": token}
		step += 1
	# Nothing more may come: the window now.
	return {"wait": _window(boss)}


## True while a step of the combo may still come (the steps that may not, skipped).
func _more(boss: Boss) -> bool:
	var blows: Array = combo["blows"]
	for k in range(step, blows.size()):
		match StringName(blows[k]):
			KNIVES_LATE:
				if boss.phase >= 2:
					return true
			WHISTLE_IF:
				if boss.whistle_may():
					return true
			_:
				return true
	return false


## A combo the distance allows (see the top), not the last one when another may.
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
		if bool(one.get("check", false)) and not boss.check_may():
			continue
		if one["blows"][0] == Boss.KEYS and not bool(one.get("check", false)) and not boss.keys_may(false):
			continue
		fit.append(one)
	var fresh: Array[Dictionary] = []
	for one in fit:
		if one["name"] != last_name:
			fresh.append(one)
	if not fresh.is_empty():
		fit = fresh
	return {} if fit.is_empty() else fit[boss.rng().randi() % fit.size()]


## A single blow of hers the moment allows (the near ones within a step), &"" none.
func _single(boss: Boss) -> StringName:
	var may: Array[StringName] = []
	for blow: StringName in Boss.ATTACKS[boss.persona]:
		match blow:
			Boss.LADLE, Boss.MOP:
				if boss.distance_to_target() <= _reach(boss, blow) + boss.tune(&"boss/combo_step"):
					may.append(blow)
			Boss.KEYS:
				if boss.keys_may(false):
					may.append(blow)
			Boss.WHISTLE:
				if boss.whistle_may():
					may.append(blow)
			Boss.CHECK:
				if boss.check_may():
					may.append(blow)
			_:
				may.append(blow)
	return &"" if may.is_empty() else may[boss.rng().randi() % may.size()]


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
func _second_keys(boss: Boss) -> Vector3:
	var to := boss.direction_to_target()
	var turn := deg_to_rad(boss.tune(&"boss/concierge/keys_second_angle"))
	var ahead := boss.lead_aim(0.5)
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
		tally[key] = {"count": 0, "hero_damage": 0.0} if name == SINGLES else {"started": 0, "finished": 0, "hero_damage": 0.0}
	var row: Dictionary = tally[key]
	row[field] = snappedf(float(row[field]) + amount, 0.1) if field == "hero_damage" else int(row[field]) + int(amount)


static func _hero(boss: Boss) -> float:
	var health := boss.target.get(&"health") as Health if is_instance_valid(boss.target) else null
	return health.hp if health != null else -1.0


## The hero's health lost since the move began (healing in it not counted back).
func _hp_lost(boss: Boss) -> float:
	var now := _hero(boss)
	return _hero_hp - now if _hero_hp >= 0.0 and now >= 0.0 else 0.0
