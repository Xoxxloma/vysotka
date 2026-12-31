## The run log's record of the tier's choices: doors and paths (§8а), the scrap taken, the upgrades' and augments'
## choices (§8б.13, §8б.7), the meta's purchases and resets (§8л), the teacher's tasks, the fists' factors. RunLog holds it (RunLog._choices). No class_name: preload("res://run/run_log_choices.gd").
extends RefCounted

const MODULE_LEVELS := preload("res://drum/module_levels.gd")
const HUNDREDTHS := preload("res://core/hundredths.gd")

var l: RunLog
## Wall seconds when the tier's choice on the screen opened; -1 while none is open.
var _choice_since: float = -1.0


func _init(host: RunLog) -> void:
	l = host
	Events.easter_logged.connect(_on_easter_logged)


## Its signals of the director and of Events (RunLog.setup).
func listen() -> void:
	var by_director: Dictionary[StringName, Callable] = {
		&"doors_opened": _on_doors_opened, &"upgrade_taken": _on_upgrade_taken, &"augment_taken": _on_augment_taken,
		&"augments_left": _on_augments_left, &"path_edited": _on_path_edited, &"event_done": _on_event_done,
		# Rules §8л.9: the lasting purchases.
		&"meta_laid": _on_meta_laid, &"head_start_given": _on_head_start_given,
		&"upgrades_rerolled": _on_upgrades_rerolled, &"upgrade_swapped": _on_upgrade_swapped,
		# Rules §8м.3 («Перестановка»): each swap of two chambers.
		&"chambers_reordered": _on_chambers_reordered, &"hammer_settled": _on_hammer_settled,
	}
	for signal_name: StringName in by_director:
		l.connect_director(signal_name, by_director[signal_name])
	# П11: a choice opened anew - an upgrade's, an augmentation's (Offer.opens).
	if l.director_node != null:
		l.director_node.offer_due.connect(_on_offer_due)
	Events.meta_bought.connect(_on_meta_bought)
	Events.meta_reset.connect(_on_meta_reset)
	Events.teacher_task_done.connect(_on_teacher_task_done)
	Events.path_chosen.connect(_on_path_chosen)
	Events.reward_taken.connect(_on_reward_taken)


## Its sections of the tier's empty record.
func tier_section() -> Dictionary:
	return {
		"forks": [],
		"rewards": [],
		# Empty, the log's format (playtest_export, tools/playtests_to_csv.py read them): no module drops nor a climb's
		# purchase in the game (§8б, §8л).
		"modules": {"items": [], "first_install_room": 0},
		"climb": {"bought": "", "price": 0, "scrap_before": 0},
		# Rules §8б.24: every choice of the tier - an upgrade here, an augmentation - what was offered,
		# what was taken, into which chamber, over what, the screen's seconds, the room; and the fists'
		# factors from the upgrades at the boss's door (§8б.15).
		"choices": [],
		"fists_at_boss": {},
		"fists_at_boss_meta": {},
		"fists_at_boss_all": {},
	}


## Rules §8б.24 (§8б.15): the fists' factors from the upgrades at her door; §8м.8: from what
## is bought, and all of them (the alarm of §8б.15 reads the run's alone) - into `tier`.
func add_fists_at_boss(tier: Dictionary) -> void:
	tier["fists_at_boss"] = _fists_factors()
	tier["fists_at_boss_meta"] = _rounded_factors(MetaPerks.fists_factors())
	tier["fists_at_boss_all"] = _all_fists_factors()


## Rules §8яяа.1: an easter's step - its door shown, the way in, the end (its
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


## A reward taken (a room's scrap, §8б.17; an easter's).
func _on_reward_taken(reward: StringName, amount: float) -> void:
	if l.tier_record.is_empty():
		return
	(l.tier_record["rewards"] as Array).append({
		"room": l.room_number, "type": str(l.room_now.get("tier_type", "")), "path": str(l.room_now.get("path", "")),
		"offered": [], "amounts": [], "taken": String(reward), "amount": HUNDREDTHS.of(amount),
	}.merged(_when()))


## A choice offered: the one it opens anew in the tier's record (an offer shown again opens none).
func _on_offer_due(offer: Offer) -> void:
	match offer.opens:
		Offer.UPGRADE_CHOICE:
			_on_upgrade_offered(offer.options())
		Offer.AUGMENT_CHOICE:
			_on_augment_offered(offer)


## Rules §8б.13: the choice of an upgrade opens - what it offers, in which room.
func _on_upgrade_offered(ids: Array[StringName]) -> void:
	if l.tier_record.is_empty():
		return
	var item := _choice_item("upgrade", ids)
	# Each card's level it brings and the level held before (0 - new, more - a rise).
	var run := _run()
	item["levels"] = ids.map(func(id: StringName) -> int: return Upgrades.offered_level(run, id))
	item["from"] = ids.map(func(id: StringName) -> int: return run.card_level(id) if run != null else 0)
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
			# The level taken and whether it was a rise («подъём») or a new card («новая»).
			var run := _run()
			item["taken_level"] = run.card_level(id) if run != null else 0
			var at := (item["offered"] as Array).find(String(id))
			var held: Array = item.get("from", [])
			item["rise"] = at >= 0 and at < held.size() and int(held[at]) > 0
			item["screen_sec"] = HUNDREDTHS.of(l.wall_now() - _choice_since)
			return


## Rules §8б.7-9: the container opened - the augmentations offered, in which room.
func _on_augment_offered(offer: Offer) -> void:
	if l.tier_record.is_empty():
		return
	var ids := offer.options()
	var item := _choice_item("augment", ids)
	# The level each card brings (N+1 for one the drum holds, 1 a new one).
	var drum: Drum = l.drum_controller.drum if is_instance_valid(l.drum_controller) else null
	item["levels"] = ids.map(func(id: StringName) -> int: return MODULE_LEVELS.offered_level(drum, id) if not ModuleDb.is_trophy(id) else 0)
	# The cards that came flashed, and whether the one taken was.
	item["flashed"] = _names(offer.flashed())
	item["taken_flashed"] = false
	(l.tier_record["choices"] as Array).append(item)
	_choice_since = l.wall_now()


## The augmentation taken (§8б.24): into which place (1..6), over what, the
## screen's seconds; "scrap" for «В ЛОМ». A boss's trophy (§8яф.11): its
## "slot" (1..4) in place of "chamber" - it stands in no chamber.
func _on_augment_taken(id: StringName, _offered: Array[StringName], chamber: int, replaced: StringName) -> void:
	var choices: Array = l.tier_record.get("choices", [])
	for index in range(choices.size() - 1, -1, -1):
		var item: Dictionary = choices[index]
		if item["kind"] == "augment" and str(item["taken"]) == "":
			item["taken"] = String(id) if id != &"" else "scrap"
			item["style"] = Styles.log_style(id)
			item["chamber"] = Drum.Slot.number_of(chamber)
			if ModuleDb.is_trophy(id):
				item.erase("chamber")
				item["slot"] = ModuleDb.trophy_slot(id) + 1
			item["replaced"] = String(replaced)
			item["taken_flashed"] = (item["flashed"] as Array).has(String(id))
			# The level it has now ("raise": a held one's, no chamber).
			var level := l.drum_controller.drum.level_of(id) if is_instance_valid(l.drum_controller) and id != &"" and not ModuleDb.is_trophy(id) else 0
			item["level"] = level
			item["raise"] = chamber < 0 and level >= 2
			item["screen_sec"] = HUNDREDTHS.of(l.wall_now() - _choice_since)
			return


## §8ш.3: the storekeeper's exchange declined - "left", no chamber.
func _on_augments_left(_offered: Array[StringName]) -> void:
	var choices: Array = l.tier_record.get("choices", [])
	for index in range(choices.size() - 1, -1, -1):
		var item: Dictionary = choices[index]
		if item["kind"] == "augment" and str(item["taken"]) == "":
			item["taken"] = "left"
			item["screen_sec"] = HUNDREDTHS.of(l.wall_now() - _choice_since)
			return


## A choice of the tier's record (§8б.24): `kind` "upgrade" or "augment", its tier (an augmentation's "level" is its own).
func _choice_item(kind: String, ids: Array[StringName]) -> Dictionary:
	var offered: Array[String] = []
	for id in ids:
		offered.append(String(id))
	return {
		"kind": kind, "room": l.room_number, "type": str(l.room_now.get("tier_type", "")), "offered": offered,
		"taken": "", "chamber": 0, "replaced": "", "screen_sec": -1.0, "tier": l.level_now, "t": HUNDREDTHS.of(l.clock_sec),
	}


## A record's level and game second: a room's number alone repeats in every tier.
## The run the log follows (its director's), null none.
func _run() -> RunState:
	return l.director_node.run if is_instance_valid(l.director_node) else null


func _when() -> Dictionary:
	return {"level": l.level_now, "t": HUNDREDTHS.of(l.clock_sec)}


## Rules §8б.18: what the path taken at the fork did to the run after it.
func _on_path_edited(_path: StringName, change: String) -> void:
	var forks: Array = l.tier_record.get("forks", [])
	if not forks.is_empty():
		forks[-1]["change"] = change


## The fists' damage and tempo factors from the run's upgrades and their product (§8б.15).
func _fists_factors() -> Dictionary:
	return _rounded_factors(_run_fists_factors())


func _run_fists_factors() -> Dictionary:
	var taken: Dictionary[StringName, int] = l.director_node.taken_upgrades() if is_instance_valid(l.director_node) else ({} as Dictionary[StringName, int])
	return Upgrades.fists_factors(taken)


## §8м.8: all the fists' factors at the boss's door - damage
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
		out[key] = HUNDREDTHS.of(out[key])
	return out


## Rules §8ш.4: a resident's event and the choice made in it
## (its price and what it gave): an event "resident".
func _on_event_done(deal: EventDeal) -> void:
	l.add_event("resident", _deal_record(deal))


## The deal's line of the record: what it cost, then each gift it gave in the order a deal gives them.
static func _deal_record(deal: EventDeal) -> Dictionary:
	var out := {"event": String(deal.event), "choice": String(deal.choice), "hp_paid": deal.hp_paid, "psychosis": deal.psychosis, "scrap": deal.scrap}
	if deal.instead != "":
		out["instead"] = deal.instead
	if not is_nan(deal.hp_gained):
		out["hp_gained"] = deal.hp_gained
	if deal.swap:
		out["swap"] = true
	if deal.upgrade != &"":
		out["upgrade"] = String(deal.upgrade)
	if not is_nan(deal.fists):
		out["fists"] = deal.fists
	if deal.gift != &"":
		out["gift"] = String(deal.gift)
	if not deal.flashed.is_empty():
		out["flashed"] = _names(deal.flashed)
		out["taken_flashed"] = deal.flashed.has(deal.gift)
	if not is_nan(deal.hp_max):
		out["hp_max"] = deal.hp_max
	if not is_nan(deal.armor):
		out["armor"] = deal.armor
	if not is_nan(deal.speed):
		out["speed"] = deal.speed
	if deal.reality_note:
		out["reality_note"] = true
	if deal.leak != "":
		out["leak"] = deal.leak
	if deal.fight:
		out["fight"] = true
	if deal.given_up != &"":
		out["given_up"] = String(deal.given_up)
	if not is_nan(deal.cobalt):
		out["cobalt"] = deal.cobalt
	if deal.alarm != 0:
		out["alarm"] = deal.alarm
	if deal.competed:
		out.merge({"fight_sec": deal.fight_sec, "hits": deal.hits, "hero_damage": deal.hero_damage, "shield_broken": deal.shield_broken})
	return out


static func _names(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out


## Rules §8л.9: the shelter's door - the steps bought, the tasks done, the
## tasks the run counts, the run's pools.
func _on_meta_laid(laid: MetaExit) -> void:
	var steps := {}
	for id: StringName in laid.steps:
		steps[String(id)] = laid.steps[id]
	l.add_event_or_keep("meta_exit", {
		"steps": steps,
		"tasks_done": _names(laid.tasks_done),
		"tasks_counted": _names(laid.tasks_counted),
		"augment_pool": _names(laid.augment_pool),
		"teacher_perks": _names(laid.teacher_perks),
		"acting": laid.acting,
		# The stage of the cards' levels opened for the run, the runs begun.
		"unlock_stage": laid.unlock_stage,
		"runs": laid.runs,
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
## Where (a rest room's or the moonshiner's), the level given up, the rest's
## swaps the run has left.
func _on_upgrade_swapped(id: StringName, where: String, level: int, left: int) -> void:
	l.add_event_or_keep("swap", {"id": String(id), "where": where, "level": level, "left": left})


## «Перестановка» (§8м.3): the chambers swapped (from 1) and what each held
## before ("" for nothing).
func _on_chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName) -> void:
	l.add_event_or_keep("reorder", {"a": Drum.Slot.number_of(a), "b": Drum.Slot.number_of(b), "a_held": String(held_a), "b_held": String(held_b)})


## §8м.3: the screen shut with the hammer on an empty chamber - where it went (from 1).
func _on_hammer_settled(left: int, now: int) -> void:
	l.add_event_or_keep("reorder_hammer", {"from": Drum.Slot.number_of(left), "to": Drum.Slot.number_of(now)})

