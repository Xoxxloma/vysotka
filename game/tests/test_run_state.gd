extends TestCase

const SOURCE := &"test_run_state"


## A planned run: these tests are about the run from floor 50 down to the boss.
func _start(run_seed: int) -> RunState:
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)
	var run := RunState.start(run_seed)
	Tuning.remove_modifiers(SOURCE)
	return run


func _offer_ids(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	for implant in run.offer():
		out.append(implant.id)
	return out


func test_implant_table_is_well_formed() -> bool:
	var implants := ImplantDb.all()
	check(implants.size() >= 12 and implants.size() <= 15, "12 to 15 implants, got %d" % implants.size())
	var seen: Dictionary[StringName, bool] = {}
	var tags: Dictionary[StringName, int] = {}
	for implant in implants:
		check(not seen.has(implant.id), "id `%s` is unique" % implant.id)
		seen[implant.id] = true
		check(not implant.title.is_empty() and not implant.text.is_empty(), "`%s` has a title and a text" % implant.id)
		check(not implant.modifiers.is_empty(), "`%s` changes at least one value" % implant.id)
		for modifier in implant.modifiers:
			check(String(modifier["key"]).contains("/"), "`%s` key `%s` is <system>/<name>" % [implant.id, modifier["key"]])
		tags[implant.tag] = tags.get(implant.tag, 0) + 1
	for tag: StringName in [&"gun", &"melee", &"dash", &"body"]:
		check(tags.get(tag, 0) >= 2, "at least two `%s` implants so a build can lean that way" % tag)
	check(ImplantDb.find(&"no_such_implant") == null, "unknown id gives null")
	return true


func test_offers_are_distinct_and_reproducible() -> bool:
	var first := _offer_ids(_start(42))
	var second := _offer_ids(_start(42))
	check_eq(first.size(), RunState.OFFER_SIZE, "three implants are offered")
	check_eq(first, second, "the same seed offers the same implants")
	var unique: Dictionary[StringName, bool] = {}
	for id in first:
		unique[id] = true
	check_eq(unique.size(), first.size(), "an offer has no duplicates")
	return true


func test_owned_implants_are_never_offered_again() -> bool:
	var run := _start(7)
	var taken: Array[StringName] = []
	while true:
		var offered := _offer_ids(run)
		for id in offered:
			check(not taken.has(id), "floor %d does not offer owned `%s`" % [run.current().number, id])
		if not offered.is_empty():
			check(run.take(offered[0]), "taking an offered implant works")
			taken.append(offered[0])
		if not run.advance():
			break
	check_eq(run.owned.size(), taken.size(), "owned list matches what was taken")
	check(not run.take(taken[0]), "an owned implant cannot be taken twice")
	check(not run.take(&"no_such_implant"), "an unknown implant cannot be taken")
	Tuning.remove_modifiers_with_prefix(ImplantDef.SOURCE_PREFIX)
	return true


func test_taking_an_implant_changes_tuning_and_a_new_run_clears_it() -> bool:
	var run := _start(1)
	var base := Tuning.f(&"gun/ammo_max", 6.0)
	check(run.take(&"extended_mag"), "implant taken")
	check_near(Tuning.f(&"gun/ammo_max", 6.0), base + 3.0, "magazine grows by 3")
	check(run.take(&"long_arm"), "second implant taken")
	check_near(Tuning.f(&"melee/arc_deg", 110.0), Tuning.base(&"melee/arc_deg", 110.0) + 40.0, "arc grows by 40 degrees")
	Tuning.add_modifier(&"not_an_implant", &"runstatetest/other", Tuning.Op.ADD, 1.0)
	_start(2)
	check_near(Tuning.f(&"gun/ammo_max", 6.0), base, "a new run starts without implant effects")
	check(not Tuning.has_modifiers(&"melee/arc_deg"), "no implant modifiers are left")
	check(Tuning.has_modifiers(&"runstatetest/other"), "modifiers that are not implants survive a new run")
	Tuning.remove_modifiers(&"not_an_implant")
	return true


func test_run_walks_all_floors() -> bool:
	var run := _start(42)
	check_eq(run.current().number, 50, "a run starts on floor 50")
	var steps := 0
	while run.advance():
		steps += 1
	check_eq(steps, 9, "nine descents")
	check_eq(run.current().number, 41, "the run ends on floor 41")
	check(run.is_last_floor(), "the last floor is reported")
	check(not run.advance(), "there is nothing below the last floor")
	return true
