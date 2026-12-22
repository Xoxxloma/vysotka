## The run's record of the tier's choices (task 46 T4 - out of run_log.gd): the doors and
## the paths (§8а), the rewards offered and taken, the upgrades' and the augments' choices
## (§8б.13, §8б.7: what was offered, taken, into which chamber, the screen's seconds), the
## modules picked and resolved, the meta's purchases and resets (§8л), the climb's, the
## teacher's tasks, the fists' factors. RunLog holds it (RunLog._choices); the tier's
## record and the clock are the log's. No class_name: preload("res://run/run_log_choices.gd").
extends RefCounted

const MODULE_LEVELS := preload("res://drum/module_levels.gd")

var l: RunLog
## Game seconds at which each module of the tier fell (to its pick-up).
var _dropped_at: Dictionary[StringName, float] = {}
## Wall seconds when the install screen of the tier opened; -1 while it is not open.
var _choice_since: float = -1.0
## The drum as the screen found it: what each chamber held, where the hammer was.
var _chambers_before: Array[StringName] = []
var _hammer_before: int = 0
## A module bought before the climb: its screen comes next.
var _climb_pending: bool = false
## The modules dropped on the level; module id -> which drop of the level it was.
var _drops_on_level: int = 0
var _drop_numbers: Dictionary[StringName, int] = {}
## Module id -> how many times the install screen was opened for it, and for
## how many wall seconds in all.
var _offers: Dictionary[StringName, int] = {}
var _screen_sec: Dictionary[StringName, float] = {}
## The module the install screen is open for now; when it opened.
var _screen_module: StringName = &""
var _screen_since: float = 0.0


func _init(host: RunLog) -> void:
	l = host
	Events.easter_logged.connect(_on_easter_logged)


## Its signals of the director and of Events (RunLog.setup).
func listen() -> void:
	var by_director: Dictionary[StringName, Callable] = {
		&"doors_opened": _on_doors_opened, &"rewards_offered": _on_rewards_offered,
		&"module_choice_offered": _on_module_choice_offered, &"climb_bought": _on_climb_bought,
		&"upgrade_offered": _on_upgrade_offered, &"upgrade_taken": _on_upgrade_taken,
		&"augment_offered": _on_augment_offered, &"augment_taken": _on_augment_taken,
		&"augments_left": _on_augments_left, &"path_edited": _on_path_edited, &"event_done": _on_event_done,
		# Rules §8л.9: the lasting purchases.
		&"meta_laid": _on_meta_laid, &"head_start_given": _on_head_start_given,
		&"upgrades_rerolled": _on_upgrades_rerolled, &"upgrade_swapped": _on_upgrade_swapped,
		# Rules §8м.3 («Перестановка»): each swap of two chambers.
		&"chambers_reordered": _on_chambers_reordered, &"hammer_settled": _on_hammer_settled,
	}
	for signal_name: StringName in by_director:
		l.connect_director(signal_name, by_director[signal_name])
	Events.meta_bought.connect(_on_meta_bought)
	Events.meta_reset.connect(_on_meta_reset)
	Events.teacher_task_done.connect(_on_teacher_task_done)
	Events.path_chosen.connect(_on_path_chosen)
	Events.reward_taken.connect(_on_reward_taken)
	Events.module_picked.connect(_on_module_picked)
	Events.module_resolved.connect(_on_module_resolved)


## A new level: its drops counted anew.
func new_level() -> void:
	_drops_on_level = 0
	_drop_numbers.clear()


## An elite's module dropped (§8а.11): its item in the tier's record; which drop of the level it is.
func module_dropped(id: StringName) -> int:
	if not l.tier_record.is_empty():
		_dropped_at[id] = l.clock_sec
		(l.tier_record["modules"]["items"] as Array).append(_module_item(id, "elite"))
	_drops_on_level += 1
	_drop_numbers[id] = _drops_on_level
	_offers.erase(id)
	_screen_sec.erase(id)
	return _drops_on_level


## Adds the wall seconds the install screen stood open to its module.
func close_screen() -> void:
	if _screen_module == &"":
		return
	_screen_sec[_screen_module] = _screen_sec.get(_screen_module, 0.0) + maxf(l.wall_now() - _screen_since, 0.0)
	_screen_module = &""


## Rules §8б.24 (§8б.15): the fists' factors from the upgrades at her door; §8м.8: from what
## is bought, and all of them (the alarm of §8б.15 reads the run's alone) - into `tier`.
func add_fists_at_boss(tier: Dictionary) -> void:
	tier["fists_at_boss"] = _fists_factors()
	tier["fists_at_boss_meta"] = _rounded_factors(MetaPerks.fists_factors())
	tier["fists_at_boss_all"] = _all_fists_factors()


## Rules §8яяа.1 (task 83): an easter's step - its door shown, the way in, the end (its
## outcome and seconds), the reward: an event "easter".
func _on_easter_logged(fields: Dictionary) -> void:
	l.add_event("easter", fields.duplicate())


## A fork's ways out: the paths offered after this room.
func _on_doors_opened(kinds: Array[StringName]) -> void:
	if l.tier_record.is_empty() or kinds.is_empty() or not kinds.all(func(k: StringName) -> bool: return Tiers.PATHS.has(k)):
		return
	var offered: Array[String] = []
	for kind in kinds:
		offered.append(String(kind))
	(l.tier_record["forks"] as Array).append({"room": l.room_number, "offered": offered, "taken": "", "change": ""}.merged(_when()))


func _on_path_chosen(path: StringName) -> void:
	var forks: Array = l.tier_record.get("forks", [])
	if not forks.is_empty() and str(forks[-1]["taken"]) == "":
		forks[-1]["taken"] = String(path)


## The things of a choice laid in the room.
func _on_rewards_offered(kinds: Array[StringName], amounts: Array[float]) -> void:
	if l.tier_record.is_empty():
		return
	var offered: Array[String] = []
	for kind in kinds:
		offered.append(String(kind))
	var rounded: Array[float] = []
	for amount in amounts:
		rounded.append(RunLog.round2(amount))
	(l.tier_record["rewards"] as Array).append({
		"room": l.room_number, "type": str(l.room_now.get("tier_type", "")), "path": str(l.room_now.get("path", "")),
		"offered": offered, "amounts": rounded, "taken": "", "amount": 0.0,
	}.merged(_when()))


## A reward taken: the thing of this room's choice, or a skirmish's scrap.
func _on_reward_taken(reward: StringName, amount: float) -> void:
	if l.tier_record.is_empty():
		return
	var rewards: Array = l.tier_record["rewards"]
	if not rewards.is_empty() and int(rewards[-1]["room"]) == l.room_number and str(rewards[-1]["taken"]) == "" \
			and (rewards[-1]["offered"] as Array).has(String(reward)):
		rewards[-1]["taken"] = String(reward)
		rewards[-1]["amount"] = RunLog.round2(amount)
		return
	rewards.append({
		"room": l.room_number, "type": str(l.room_now.get("tier_type", "")), "path": str(l.room_now.get("path", "")),
		"offered": [], "amounts": [], "taken": String(reward), "amount": RunLog.round2(amount),
	}.merged(_when()))


## Rules §8б.13: the choice of an upgrade opens - what it offers, in which room.
func _on_upgrade_offered(ids: Array[StringName]) -> void:
	if l.tier_record.is_empty():
		return
	var item := _choice_item("upgrade", ids)
	# Task 67: each card's level it brings and the level held before (0 - new, more - a rise).
	item["levels"] = ids.map(func(id: StringName) -> int: return Upgrades.offered_level(id))
	item["from"] = ids.map(func(id: StringName) -> int: return Upgrades.level_of(id))
	(l.tier_record["choices"] as Array).append(item)
	_choice_since = l.wall_now()


## The upgrade taken: the choice's answer and its screen's seconds.
func _on_upgrade_taken(id: StringName, _offered: Array[StringName]) -> void:
	var choices: Array = l.tier_record.get("choices", [])
	for index in range(choices.size() - 1, -1, -1):
		var item: Dictionary = choices[index]
		if item["kind"] == "upgrade" and str(item["taken"]) == "":
			item["taken"] = String(id)
			item["style"] = Styles.log_style(id)  # Rules §8яс.7: "" a neutral or a psychosis one, "crossing" one.
			# Task 67: the level taken and whether it was a rise («подъём») or a new card («новая»).
			item["taken_level"] = Upgrades.level_of(id)
			var at := (item["offered"] as Array).find(String(id))
			var held: Array = item.get("from", [])
			item["rise"] = at >= 0 and at < held.size() and int(held[at]) > 0
			item["screen_sec"] = RunLog.round2(l.wall_now() - _choice_since)
			return


## Rules §8б.7-9: the container opened - the augmentations offered, in which room;
## §8яу.33 (task 50): those of them overclocked.
func _on_augment_offered(ids: Array[StringName]) -> void:
	if l.tier_record.is_empty():
		return
	var item := _choice_item("augment", ids)
	var hot: Variant = l.director_node.call(&"offered_overclocked") if l.director_node != null and l.director_node.has_method(&"offered_overclocked") else []
	item["overclocked"] = (hot as Array).map(func(id: Variant) -> String: return String(id))
	# Task 67.3б: the level each card brings (N+1 for one the drum holds, 1 a new one).
	var drum: Drum = l.drum_controller.drum if is_instance_valid(l.drum_controller) else null
	item["levels"] = ids.map(func(id: StringName) -> int: return MODULE_LEVELS.offered_level(drum, id) if not ModuleDb.is_trophy(id) else 0)
	(l.tier_record["choices"] as Array).append(item)
	_choice_since = l.wall_now()


## The augmentation taken (§8б.24): into which chamber (1..7), over what, the
## screen's seconds; "scrap" for «В ЛОМ». A boss's trophy (§8яф.11, task 55): its
## "slot" (1..4) in place of "chamber" - it stands in no chamber.
func _on_augment_taken(id: StringName, _offered: Array[StringName], chamber: int, replaced: StringName) -> void:
	var choices: Array = l.tier_record.get("choices", [])
	for index in range(choices.size() - 1, -1, -1):
		var item: Dictionary = choices[index]
		if item["kind"] == "augment" and str(item["taken"]) == "":
			item["taken"] = String(id) if id != &"" else "scrap"
			item["style"] = Styles.log_style(id)
			item["chamber"] = chamber + 1 if chamber >= 0 else 0
			if ModuleDb.is_trophy(id):
				item.erase("chamber")
				item["slot"] = ModuleDb.trophy_slot(id) + 1
			item["replaced"] = String(replaced)
			# Task 67.3б: the level it has now ("raise": a held one's, no chamber).
			var level := l.drum_controller.drum.level_of(id) if is_instance_valid(l.drum_controller) and id != &"" and not ModuleDb.is_trophy(id) else 0
			item["level"] = level
			item["raise"] = chamber < 0 and level >= 2
			item["screen_sec"] = RunLog.round2(l.wall_now() - _choice_since)
			return


## §8ш.3 (task 30.1): the storekeeper's exchange declined - "left", no chamber.
func _on_augments_left(_offered: Array[StringName]) -> void:
	var choices: Array = l.tier_record.get("choices", [])
	for index in range(choices.size() - 1, -1, -1):
		var item: Dictionary = choices[index]
		if item["kind"] == "augment" and str(item["taken"]) == "":
			item["taken"] = "left"
			item["screen_sec"] = RunLog.round2(l.wall_now() - _choice_since)
			return


## A choice of the tier's record (§8б.24): `kind` "upgrade" or "augment".
func _choice_item(kind: String, ids: Array[StringName]) -> Dictionary:
	var offered: Array[String] = []
	for id in ids:
		offered.append(String(id))
	return {
		"kind": kind, "room": l.room_number, "type": str(l.room_now.get("tier_type", "")), "offered": offered,
		"taken": "", "chamber": 0, "replaced": "", "screen_sec": -1.0,
	}.merged(_when())


## Task 63.3 (the critic's 12: «комната 2» in both tiers): a record's level and game second.
func _when() -> Dictionary:
	return {"level": l.level_now, "t": RunLog.round2(l.clock_sec)}


## Rules §8б.18: what the path taken at the fork did to the run after it.
func _on_path_edited(_path: StringName, change: String) -> void:
	var forks: Array = l.tier_record.get("forks", [])
	if not forks.is_empty():
		forks[-1]["change"] = change


## The fists' damage and tempo factors from the run's upgrades and their product (§8б.15).
func _fists_factors() -> Dictionary:
	return _rounded_factors(_run_fists_factors())


func _run_fists_factors() -> Dictionary:
	var taken: Variant = l.director_node.call(&"taken_upgrades") if is_instance_valid(l.director_node) and l.director_node.has_method(&"taken_upgrades") else {}
	return Upgrades.fists_factors(taken if taken is Dictionary else {})


## §8м.8 (7d3e70d): all the fists' factors at the boss's door - damage
## 1 + «Кулаки» + «Карепин» (the bought outside the run's cap), tempo
## «Палов» × «Сервопривод», their product.
func _all_fists_factors() -> Dictionary:
	var run := _run_fists_factors()
	var meta := MetaPerks.fists_factors()
	var damage := float(run["damage"]) + float(meta["damage"]) - 1.0
	var tempo := float(run["tempo"]) * float(meta["tempo"])
	return _rounded_factors({"damage": damage, "tempo": tempo, "product": damage * tempo})


func _rounded_factors(factors: Dictionary) -> Dictionary:
	var out := factors.duplicate()
	for key: String in out:
		out[key] = RunLog.round2(out[key])
	return out


## Rules §8ш.4 (task 21, idea 10): a resident's event and the choice made in it
## (its price and what it gave): an event "resident".
func _on_event_done(info: Dictionary) -> void:
	l.add_event("resident", info.duplicate())


## A module of the tier's record: where it came from, what became of it.
func _module_item(id: StringName, source: String) -> Dictionary:
	return {
		"module": String(id), "source": source, "room": l.room_number,
		"outcome": "not_picked", "chamber": 0, "replaced": "", "from_hammer": -1,
		"pick_sec": -1.0, "screen_sec": -1.0,
	}


## The item of `id` still waiting for its fate; {} when there is none.
func _open_item(id: StringName) -> Dictionary:
	var items: Array = l.tier_record.get("modules", {}).get("items", [])
	for index in range(items.size() - 1, -1, -1):
		var item: Dictionary = items[index]
		if item["module"] == String(id) and item["outcome"] == "not_picked":
			return item
	return {}


func _on_module_picked(module_id: StringName) -> void:
	if l.tier_record.is_empty():
		return
	var item := _open_item(module_id)
	if not item.is_empty() and _dropped_at.has(module_id):
		item["pick_sec"] = RunLog.round2(l.clock_sec - _dropped_at[module_id])
		_dropped_at.erase(module_id)


static func _names(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out


## Rules §8л.9: the shelter's door - the steps bought, the tasks done, the
## tasks the run counts, the run's pools.
func _on_meta_laid(info: Dictionary) -> void:
	var steps := {}
	var bought: Dictionary = info.get("steps", {})
	for id in bought:
		steps[String(id)] = int(bought[id])
	l.add_event_or_keep("meta_exit", {
		"steps": steps,
		"tasks_done": _names(info.get("tasks_done", [])),
		"tasks_counted": _names(info.get("tasks_counted", [])),
		"augment_pool": _names(info.get("augment_pool", [])),
		"teacher_perks": _names(info.get("teacher_perks", [])),
		"acting": bool(info.get("acting", false)),
		# Task 67: the stage of the cards' levels opened for the run, the runs begun.
		"unlock_stage": int(info.get("unlock_stage", -1)),
		"runs": int(info.get("runs", 0)),
	})


## Rules §8л.9: a step bought in the shelter - what, the step, the price, the scrap before.
func _on_meta_bought(id: StringName, step: int, price: int, scrap_before: int) -> void:
	l.add_event_or_keep("meta_buy", {"id": String(id), "step": step, "price": price, "scrap_before": scrap_before})


## Rules §8л.9: the engineer's reset - the scrap given back, the scrap before.
func _on_meta_reset(returned: int, scrap_before: int) -> void:
	l.add_event_or_keep("meta_reset", {"returned": returned, "scrap_before": scrap_before})


## Rules §8л.9: a task of the teacher done (the room in the event).
func _on_teacher_task_done(id: StringName, _text: String) -> void:
	l.add_event_or_keep("teacher_task", {"id": String(id)})


## Rules §8л.9: «Переброс» - the cards before, the new ones, rerolls left.
func _on_upgrades_rerolled(offered: Array[StringName], drawn: Array[StringName], left: int) -> void:
	l.add_event_or_keep("reroll", {"offered": _names(offered), "new": _names(drawn), "left": left})


## Rules §8л.9: the upgrades of «Фора».
func _on_head_start_given(ids: Array[StringName]) -> void:
	l.add_event_or_keep("head_start", {"ids": _names(ids)})


## «Перемена» (§8л.13): the upgrade given up for a choice of three.
## Task 67.2: where (a rest room's or the moonshiner's), the level given up, the rest's
## swaps the run has left.
func _on_upgrade_swapped(id: StringName, info: Dictionary) -> void:
	l.add_event_or_keep("swap", {"id": String(id), "where": String(info.get("where", "")), "level": int(info.get("level", 0)), "left": int(info.get("left", 0))})


## «Перестановка» (§8м.3): the chambers swapped (from 1) and what each held
## before ("" for nothing).
func _on_chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName) -> void:
	l.add_event_or_keep("reorder", {"a": a + 1, "b": b + 1, "a_held": String(held_a), "b_held": String(held_b)})


## §8м.3: the screen shut with the hammer on an empty chamber - where it went (from 1).
func _on_hammer_settled(left: int, now: int) -> void:
	l.add_event_or_keep("reorder_hammer", {"from": left + 1, "to": now + 1})


## Rules §8а.14а: what was bought before the climb, kept apart from the elites' modules.
func _on_climb_bought(what: StringName, price: int, scrap_before: int) -> void:
	l.open_tier()
	var climb: Dictionary = l.tier_record.get("climb", {})
	var before := String(climb.get("bought", ""))
	if before != "" and before != "none" and what != &"none":
		# Rules §8в.16в (`meta/purchases` 2): the second purchase joins the first:
		# "module+hp", the prices summed, the scrap before the first.
		climb["bought"] = before + "+" + String(what)
		climb["price"] = int(climb.get("price", 0)) + price
	else:
		l.tier_record["climb"] = {"bought": String(what), "price": price, "scrap_before": scrap_before}
	_climb_pending = what == &"module"


## The install screen opens: the drum as it is now (to tell what a module replaced).
func _on_module_choice_offered(module_ids: Array[StringName]) -> void:
	if l.tier_record.is_empty() or module_ids.is_empty():
		return
	if _climb_pending:
		_climb_pending = false
		(l.tier_record["modules"]["items"] as Array).append(_module_item(module_ids[0], "climb"))
	_chambers_before.clear()
	_hammer_before = 0
	if is_instance_valid(l.drum_controller):
		for chamber in l.drum_controller.drum.chamber_count():
			_chambers_before.append(l.drum_controller.drum.module_at(chamber))
		_hammer_before = l.drum_controller.drum.hammer
	_choice_since = l.wall_now()


## Its fate on the install screen: put in (where, over what, how far from the
## hammer for a drum fired in order) or scrap; the screen's seconds.
func _resolve_item(module_id: StringName, action: StringName, chamber: int) -> void:
	var item := _open_item(module_id)
	if item.is_empty():
		return
	item["screen_sec"] = RunLog.round2(l.wall_now() - _choice_since)
	if action == &"install":
		item["outcome"] = "installed"
		item["chamber"] = chamber + 1
		var held: StringName = _chambers_before[chamber] if chamber >= 0 and chamber < _chambers_before.size() else ModuleDb.NONE
		item["replaced"] = String(held) if held != ModuleDb.NONE else "empty"
		if not _chambers_before.is_empty():
			item["from_hammer"] = posmod(chamber - _hammer_before, _chambers_before.size())
		if item["source"] == "elite" and int(l.tier_record["modules"]["first_install_room"]) == 0:
			l.tier_record["modules"]["first_install_room"] = l.room_number
	else:
		item["outcome"] = "scrap"


func _on_module_resolved(module_id: StringName, action: StringName, chamber: int) -> void:
	close_screen()
	if _choice_since >= 0.0 and (action == &"install" or action == &"scrap"):
		# Task 6 (§8а.11): the module's fate on the install screen.
		_resolve_item(module_id, action, chamber)
		_choice_since = -1.0
	var fields := {
		"module": String(module_id),
		"action": String(action),
		# 1..6 as in the rules; 0 when the module went into no chamber.
		"chamber": chamber + 1 if chamber >= 0 else 0,
		"number_on_level": _drop_numbers.get(module_id, 0),
		"offers": _offers.get(module_id, 0),
		"screen_sec": RunLog.round2(_screen_sec.get(module_id, 0.0)),
	}
	if RunLog.DECISIONS.has(action) and is_instance_valid(l.director_node) and l.director_node.has_method(&"elites_ahead"):
		var ahead: Variant = l.director_node.call(&"elites_ahead")
		if ahead is int:
			fields["elites_ahead"] = ahead
	l.add_event("module", fields)
	_offers.erase(module_id)
	_screen_sec.erase(module_id)
