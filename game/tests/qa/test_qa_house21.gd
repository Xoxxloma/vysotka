## Acceptance, rules 8ts with the critic's 8ts.7 (task 21, idea 8, D-065; game-developer's
## 3d28f2d, dc97338, d176640): the house remembers.
## 7 (changes 2): a path answered at 60 %+ of the window's choices on its tier (2 at least); a
##   module at 40 %+ of the chosen modules' shots and 10 at least; «Импульс Гарина» never counted.
## 2: at most house/max_answers 3 answers a run; none without memory; house/enabled 0 - none.
## 7: the path's answer - the favoured path's door shut at the tier's first fork.
## Mutations (the lead): an answer with the path under 60 %; «Импульс» counted toward a module's
## guard; more than 3 answers in a run.
## The code by name: HouseMemory (answers(tiers, brigade), path_answer, module_answer; the save's
## section house: runs [{paths {tier: {path: n}}, shots {module: n}}], trio_head, brigade_form).
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name HouseMemory"
const PATH_SHARE := 0.6
const MODULE_MIN := 10
const MAX_ANSWERS := 3


func _fresh() -> void:
	MetaStore.path = qa_meta_path("house21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	knob(&"house/enabled", 1.0)


func _done() -> void:
	unknob(&"house/enabled")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The window's runs as `records` (each {"paths": {"1": {...}}, "shots": {...}}).
func _remember(records: Array) -> void:
	MetaStore.set_house_value("runs", records)


func _answers(tiers: int = 2, brigade: bool = true) -> Array:
	return (HouseMemory as Script).call(&"answers", tiers, brigade)


static func _kinds(answers: Array) -> Array[String]:
	var out: Array[String] = []
	for answer: Dictionary in answers:
		out.append(String(answer.get("kind", "")))
	return out


## 7: the path - 2 of 4 (50 %) no answer; 3 of 5 (60 %) the answer, that path (M1).
func test_a_path_answered_from_60_percent() -> bool:
	if not awaits_text(MARK, "rules 8ts.7: the path"):
		return true
	_fresh()
	_remember([{"paths": {"1": {"vent": 1, "flats": 1}}}, {"paths": {"1": {"vent": 1, "stairs": 1}}}])
	check(not _kinds(_answers()).has("path"), "§8ц.7 (M1) the vent 2 of 4 (50 %%): no path's answer: %s" % [_answers()])
	_remember([{"paths": {"1": {"vent": 2, "flats": 1}}}, {"paths": {"1": {"vent": 1, "stairs": 1}}}])
	var answers := _answers()
	var path := ""
	for answer: Dictionary in answers:
		if String(answer.get("kind", "")) == "path":
			path = String(answer.get("path", ""))
	check_eq(path, "vent", "§8ц.7 the vent 3 of 5 (60 %%): its path answered: %s" % [answers])
	# Under its least count (one choice in the window): none.
	_remember([{"paths": {"1": {"vent": 1}}}])
	check(not _kinds(_answers()).has("path"), "§8ц.7 one choice in the window: no answer")
	_done()
	return true


## 1, 7: the module - «Импульс Гарина» (wave) never counted: 30 of it and 10 of «Помеха» - the
## stun answered (100 % of the chosen); 9 of the stun - none (under 10) (M2).
func test_the_impulse_never_counts_toward_a_guard() -> bool:
	if not awaits_text(MARK, "rules 8ts.7: the module"):
		return true
	_fresh()
	_remember([{"shots": {"wave": 30, "stun": 10}}])
	var guard := ""
	for answer: Dictionary in _answers():
		if String(answer.get("kind", "")) == "guard":
			guard = String(answer.get("module", ""))
	check_eq(guard, "stun", "§8ц.1, §8ц.7 (M2) «Импульс» not counted: 10 of «Помеха» against 30 of it - the stun answered")
	_remember([{"shots": {"wave": 60}}])
	check(not _kinds(_answers()).has("guard"), "§8ц.1 «Импульс» alone: no guard")
	_remember([{"shots": {"stun": 9}}])
	check(not _kinds(_answers()).has("guard"), "§8ц.7 9 shots of the stun (under 10): no guard")
	_remember([{"shots": {"stun": 10, "chain": 16}}])
	var answered := ""
	for answer: Dictionary in _answers():
		if String(answer.get("kind", "")) == "guard":
			answered = String(answer.get("module", ""))
	check_eq(answered, "chain", "§8ц.7 the most fired at 40 %%+ (16 of 26): the chain")
	_done()
	return true


## 2: everything remembered - at most 3 answers; nothing remembered - none; house/enabled 0 -
## none (M3).
func test_at_most_three_answers() -> bool:
	if not awaits_text(MARK, "rules 8ts.2: the answers"):
		return true
	_fresh()
	_remember([{"paths": {"1": {"vent": 3}, "2": {"flats": 3}}, "shots": {"stun": 12}}])
	MetaStore.set_house_value("trio_head", "cook")
	MetaStore.set_house_value("brigade_form", "line")
	var answers := _answers()
	check_eq(answers.size(), MAX_ANSWERS, "§8ц.2 (M3) everything remembered: 3 answers, no more: %s" % [_kinds(answers)])
	MetaStore.house_wipe()
	check(_answers().is_empty(), "§8ц.2 no memory: no answer")
	_remember([{"paths": {"1": {"vent": 3}}}])
	knob(&"house/enabled", 0.0)
	check(_answers().is_empty(), "§8ц.5 house/enabled 0: no answer")
	_done()
	return true


## 7: the vent answered on tier 1 - at the tier's first fork its door shut, the others open.
func test_the_favoured_path_shut_at_the_first_fork() -> bool:
	if not awaits_text(MARK, "rules 8ts.7: the path's door"):
		return true
	_fresh()
	_remember([{"paths": {"1": {"vent": 3}}}])
	await start_main(22001, {&"run/structure": 1.0, &"house/enabled": 1.0, &"wave/spawn_telegraph": 0.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	var fork_seen := false
	for room in 8:
		await physics_frames(3)
		if director.state == RunDirector.State.FIGHT:
			await clear_room(60.0)
		await physics_frames(5)
		var paths: Array[Door] = []
		var vent: Door = null
		for door in arena.get_doors():
			if door.kind in [Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT]:
				paths.append(door)
				if door.kind == Door.KIND_VENT:
					vent = door
		# The first fork where the vent is (game-developer: «где он есть»).
		if paths.size() >= 2 and vent != null:
			fork_seen = true
			for door in paths:
				var locked := bool(door.call(&"is_locked")) if door.has_method(&"is_locked") else false
				if door == vent:
					check(locked, "§8ц.7 the vent (answered) shut at the first fork it is at")
				else:
					check(not locked, "§8ц.7 the %s open at that fork" % door.kind)
			break
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if door_of(k) != null:
				kind = k
				break
		if kind == &"" or not await walk_through(kind):
			break
	check(fork_seen, "control: the tier's first fork reached")
	await finish()
	_done()
	return true
