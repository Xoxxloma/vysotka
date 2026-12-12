extends TestCase
## The drum model against docs/features/drum-brawl/design.md, sections 3 and 10.3,
## with §8яу.1 (task 50): no black chamber - six, 0..5 in code and 1..6 in the rules.

const ROULETTE := 0  # `drum/mode` = 0
const REVOLVER := 1  # `drum/mode` = 1
## Section 3.6: 10 % per strong module.
const TAX := 0.1
## Roulette shots per seed: 10000 expected per chamber, one standard deviation is about 93.
const SHOTS := 70000


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _drum(start_modules: int = 3) -> Drum:
	var drum := Drum.new()
	drum.setup(start_modules)
	return drum


func _chambers(drum: Drum) -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in 6:
		out.append(drum.module_at(chamber))
	return out


func test_six_chambers_and_knob_defaults() -> bool:
	check_eq(Drum.CHAMBERS, 6, "§8яу.1 six chambers")
	check_eq(Drum.MODULE_CHAMBERS, 6, "all six take modules")
	check_eq(Drum.MODE_ROULETTE, ROULETTE, "roulette is mode 0")
	check_eq(Drum.MODE_REVOLVER, REVOLVER, "revolver is mode 1")
	check_near(Drum.DEFAULTS[&"drum/start_modules"], 3.0, "drum/start_modules default")
	check_near(Drum.DEFAULTS[&"drum/misfire_per_strong"], TAX, "drum/misfire_per_strong default")
	return true


func test_starting_drum() -> bool:
	# Section 3.1: wave -> chamber 1, chain -> 3, stim -> 5, casing -> 2, ram -> 4.
	var expected: Dictionary[int, Array] = {
		1: [&"wave", &"", &"", &"", &"", &""],
		2: [&"wave", &"", &"chain", &"", &"", &""],
		3: [&"wave", &"", &"chain", &"", &"stim", &""],
		4: [&"wave", &"casing", &"chain", &"", &"stim", &""],
		5: [&"wave", &"casing", &"chain", &"ram", &"stim", &""],
	}
	for count: int in expected:
		var drum := _drum(count)
		var want: Array[StringName] = []
		want.assign(expected[count])
		check_eq(_chambers(drum), want, "chambers with %d starting modules" % count)
		check_eq(drum.module_ids().size(), count, "%d modules installed" % count)
		check_eq(drum.hammer, 0, "the hammer starts on chamber 1")
		check_eq(drum.strong_count(), 0, "no strong module among the starters")
	var three: Array[StringName] = [&"wave", &"chain", &"stim"]
	check_eq(_drum(3).module_ids(), three, "module_ids() goes in chamber order, without gaps")
	check_eq(_drum(3).module_at(6), &"", "no chamber past the sixth")
	return true


func test_setup_starts_over() -> bool:
	var drum := _drum(5)
	var rng := _rng(3)
	drum.install(5, &"rage")
	drum.fire(REVOLVER, rng, TAX)
	drum.spin(rng)
	drum.setup(1)
	var want: Array[StringName] = [&"wave"]
	check_eq(drum.module_ids(), want, "only the wave is left")
	check_eq(drum.hammer, 0, "the hammer is back on chamber 1")
	check(not drum.highlight_hidden, "the highlight is back")
	return true


func test_roulette_is_even_over_six_chambers() -> bool:
	var drum := _drum(3)
	var content: Array[StringName] = [&"wave", &"", &"chain", &"", &"stim", &""]
	for seed_value: int in [1, 20261129, 987654321]:
		var rng := _rng(seed_value)
		var counts: Array[int] = [0, 0, 0, 0, 0, 0]
		var wrong := 0
		for i in SHOTS:
			var shot := drum.fire(ROULETTE, rng, TAX)
			var chamber: int = shot["chamber"]
			counts[chamber] += 1
			# No strong module: a module always fires, the rest misfires.
			var outcome := &"misfire" if content[chamber] == &"" else &"module"
			if shot["outcome"] != outcome or shot["module"] != content[chamber]:
				wrong += 1
		var expected := SHOTS / 6.0
		for chamber in 6:
			check(absf(counts[chamber] - expected) < expected * 0.05,
				"seed %d: chamber %d came up %d times, expected about %d"
				% [seed_value, chamber + 1, counts[chamber], roundi(expected)])
		check_eq(wrong, 0, "seed %d: every shot did what its chamber holds" % seed_value)
	return true


func test_roulette_repeats_with_the_seed() -> bool:
	var first: Array[int] = []
	var second: Array[int] = []
	var drum := _drum(3)
	var rng := _rng(77)
	for i in 50:
		first.append(drum.fire(ROULETTE, rng, TAX)["chamber"])
	drum = _drum(3)
	rng = _rng(77)
	for i in 50:
		second.append(drum.fire(ROULETTE, rng, TAX)["chamber"])
	check_eq(first, second, "the same seed plays the same chambers")
	return true


func test_revolver_goes_round_in_order() -> bool:
	var drum := _drum(3)
	var rng := _rng(5)
	# Two full turns: every shot, a misfire too, moves the drum by one; 6 is followed by 1.
	var content: Array[StringName] = [&"wave", &"", &"chain", &"", &"stim", &""]
	for shot_index in 12:
		var chamber := shot_index % 6
		check_eq(drum.hammer, chamber, "shot %d: the hammer is on chamber %d" % [shot_index + 1, chamber + 1])
		var shot := drum.fire(REVOLVER, rng, TAX)
		check_eq(shot["chamber"], chamber, "shot %d fired the chamber under the hammer" % (shot_index + 1))
		check_eq(shot["module"], content[chamber], "shot %d: the module of that chamber" % (shot_index + 1))
		check_eq(shot["outcome"], &"misfire" if content[chamber] == &"" else &"module",
			"shot %d outcome" % (shot_index + 1))
	check_eq(drum.hammer, 0, "after 12 shots the hammer is on chamber 1 again")
	return true


func test_empty_chambers_misfire() -> bool:
	var drum := _drum(1)
	var rng := _rng(6)
	drum.hammer = 1
	var empty := drum.fire(REVOLVER, rng, 0.0)
	check_eq(empty["outcome"], &"misfire", "an empty chamber is a misfire even without the tax")
	check_eq(empty["module"], &"", "nothing was in it")
	check_eq(drum.hammer, 2, "the drum turned after the misfire")
	drum.hammer = 5
	drum.fire(REVOLVER, rng, 0.0)
	check_eq(drum.hammer, 0, "after the sixth chamber comes chamber 1")
	return true


func test_strong_modules_tax_loaded_chambers() -> bool:
	var drum := _drum(3)
	check_eq(drum.strong_count(), 0, "starters are not strong")
	check_near(drum.misfire_tax(TAX), 0.0, "no strong module, no tax")
	drum.install(1, &"uppercut")
	check_eq(drum.strong_count(), 1, "one strong module")
	check_near(drum.misfire_tax(TAX), 0.1, "10 % with one strong module")
	drum.install(3, &"rage")
	check_eq(drum.strong_count(), 2, "two strong modules")
	check_near(drum.misfire_tax(TAX), 0.2, "20 % with two")
	var rng := _rng(10)
	var loaded_shots := 0
	var loaded_misfires := 0
	var wrong := 0
	for i in SHOTS:
		var shot := drum.fire(ROULETTE, rng, TAX)
		var chamber: int = shot["chamber"]
		if chamber == 5:
			# The empty chamber does not depend on the tax.
			if shot["outcome"] != &"misfire":
				wrong += 1
			continue
		loaded_shots += 1
		if shot["outcome"] == &"misfire":
			loaded_misfires += 1
		elif shot["outcome"] != &"module" or shot["module"] != drum.module_at(chamber):
			wrong += 1
	check_eq(wrong, 0, "no shot did anything but its chamber's module or a misfire")
	# About 50000 loaded shots: one standard deviation of the share is 0.0018.
	check_near(float(loaded_misfires) / loaded_shots, 0.2, "loaded chambers misfire 20 % of the time", 0.01)
	return true


func test_no_tax_without_strong_modules() -> bool:
	var drum := _drum(5)
	var rng := _rng(11)
	var misfires := 0
	for i in 7000:
		var shot := drum.fire(REVOLVER, rng, TAX)
		if shot["module"] != &"" and shot["outcome"] != &"module":
			misfires += 1
	check_eq(misfires, 0, "five starters never misfire")
	return true


func test_dry_click_skips_and_turns() -> bool:
	var drum := _drum(3)
	var click := drum.dry_click()
	check_eq(click["outcome"], &"skip", "a dry click is a skip")
	check_eq(click["chamber"], 0, "it skipped chamber 1")
	check_eq(click["module"], &"wave", "the wave was under the hammer")
	check_eq(click["content"], &"module", "a module was skipped")
	check_eq(drum.hammer, 1, "the drum turned by one")
	var want: Array[StringName] = [&"wave", &"chain", &"stim"]
	check_eq(drum.module_ids(), want, "the skipped module stays in the drum")
	click = drum.dry_click()
	check_eq(click["content"], &"empty", "then an empty chamber was skipped")
	check_eq(click["module"], &"", "with nothing in it")
	check_eq(drum.hammer, 2, "and the drum turned again")
	# The chain is next: the click did not eat a shot.
	var shot := drum.fire(REVOLVER, _rng(13), TAX)
	check_eq(shot["module"], &"chain", "the next shot is the chain")
	check_eq(shot["outcome"], &"module", "and it fires")
	return true


func test_spin_lands_anywhere_and_hides_the_highlight() -> bool:
	var drum := _drum(3)
	var rng := _rng(15)
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	var spins := 12000
	for i in spins:
		drum.spin(rng)
		counts[drum.hammer] += 1
	var expected := spins / 6.0
	for chamber in 6:
		check(absf(counts[chamber] - expected) < expected * 0.1,
			"spin landed on chamber %d %d times, expected about %d"
			% [chamber + 1, counts[chamber], roundi(expected)])
	var want: Array[StringName] = [&"wave", &"chain", &"stim"]
	check_eq(drum.module_ids(), want, "spinning does not touch the modules")
	return true


func test_highlight_comes_back_after_fire_or_click() -> bool:
	var drum := _drum(3)
	var rng := _rng(16)
	check(drum.hammer_visible(REVOLVER, true), "revolver with peeking shows the hammer")
	check(not drum.hammer_visible(REVOLVER, false), "without peeking the hammer is not shown")
	check(not drum.hammer_visible(ROULETTE, true), "roulette has no hammer to show")
	drum.hammer = 2
	var left := drum.spin(rng)
	check_eq(left["chamber"], 2, "the spin reports the chamber the hammer left")
	check_eq(left["module"], &"chain", "and what was in it")
	check(drum.highlight_hidden, "the highlight goes off after a spin")
	check(not drum.hammer_visible(REVOLVER, true), "so the hammer is hidden")
	drum.spin(rng)
	check(drum.highlight_hidden, "a second spin keeps it off")
	drum.fire(REVOLVER, rng, TAX)
	check(not drum.highlight_hidden, "a shot brings the highlight back")
	check(drum.hammer_visible(REVOLVER, true), "and the hammer with it")
	drum.spin(rng)
	drum.dry_click()
	check(not drum.highlight_hidden, "a dry click brings it back too")
	return true


func test_shot_after_spin_fires_the_chamber_under_the_hammer() -> bool:
	var drum := _drum(5)
	var rng := _rng(17)
	for i in 30:
		drum.spin(rng)
		var landed := drum.hammer
		var shot := drum.fire(REVOLVER, rng, 0.0)
		check_eq(shot["chamber"], landed, "spin %d: the shot comes from where the hammer landed" % i)
		check_eq(drum.hammer, (landed + 1) % 6, "spin %d: then the drum turns by one" % i)
	return true


func test_install_into_empty_and_taken_chambers() -> bool:
	var drum := _drum(3)
	check_eq(drum.install(1, &"uppercut"), &"", "an empty chamber gives nothing back")
	check_eq(drum.module_at(1), &"uppercut", "the module is in chamber 2")
	check_eq(drum.install(0, &"rage"), &"wave", "a taken chamber gives back the old module")
	check_eq(drum.module_at(0), &"rage", "the new one took its place")
	var want: Array[StringName] = [&"rage", &"uppercut", &"chain", &"stim"]
	check_eq(drum.module_ids(), want, "the drum after two installs")
	check_eq(drum.strong_count(), 2, "both new modules are strong")
	check_eq(drum.install(1, &"wave"), &"uppercut", "a replaced module can come back elsewhere")
	check_eq(drum.strong_count(), 1, "one strong module left")
	check_eq(drum.install(5, &"rewind"), &"", "the sixth chamber takes a module")
	check_eq(drum.module_ids().size(), 5, "five modules now")
	return true


func test_install_only_into_six_module_chambers() -> bool:
	var drum := _drum(3)
	for chamber in 6:
		check(drum.can_install(chamber, &"rage"), "chamber %d takes a module" % (chamber + 1))
	check(not drum.can_install(-1, &"rage"), "no chamber before the first")
	check(not drum.can_install(6, &"rage"), "no chamber after the sixth")
	check(not drum.can_install(1, &"no_such_module"), "an unknown module is refused")
	check(not drum.can_install(1, &""), "the empty id is refused")
	check(not drum.can_install(1, &"wave"), "a module already in the drum is refused")
	return true


func test_misfire_share_over_six_chambers() -> bool:
	# Section 10.3 with §8яу.1: empty chambers and the tax on loaded ones.
	var drum := _drum(3)
	check_near(drum.misfire_share(TAX), 3.0 / 6.0, "3 starters: 3 empty of 6")
	check_near(_drum(1).misfire_share(TAX), 5.0 / 6.0, "1 starter: 5 empty")
	check_near(_drum(5).misfire_share(TAX), 1.0 / 6.0, "5 starters: 1 empty")
	drum.install(1, &"uppercut")
	check_near(drum.misfire_share(TAX), (2.0 + 4 * 0.1) / 6.0, "one strong: 2 empty + 4 loaded at 10 %")
	drum.install(3, &"heartburst")
	drum.install(5, &"rewind")
	check_near(drum.misfire_share(TAX), (6 * 0.3) / 6.0, "full drum, three strong")
	return true


func test_misfire_share_matches_the_roulette() -> bool:
	var drum := _drum(3)
	drum.install(1, &"uppercut")
	drum.install(3, &"rage")
	var share := drum.misfire_share(TAX)
	var rng := _rng(19)
	var misfires := 0
	for i in SHOTS:
		if drum.fire(ROULETTE, rng, TAX)["outcome"] == &"misfire":
			misfires += 1
	check_near(float(misfires) / SHOTS, share, "the number on the widget is what the roulette does", 0.01)
	return true


func test_forecast_tells_the_truth_under_a_visible_hammer() -> bool:
	var drum := _drum(3)
	drum.install(1, &"uppercut")
	var rng := _rng(20)
	var seen := drum.forecast(REVOLVER, true, TAX)
	check(seen["exact"], "revolver with peeking: the truth about the chamber")
	check_eq(seen["chamber"], 0, "about chamber 1")
	check_near(seen["chance"], 0.1, "a loaded chamber: the tax")
	drum.hammer = 3
	seen = drum.forecast(REVOLVER, true, TAX)
	check_near(seen["chance"], 1.0, "an empty chamber: 100 %")
	# Hidden hammer: the share over six chambers.
	var share := drum.misfire_share(TAX)
	for hidden: Dictionary in [
		drum.forecast(ROULETTE, true, TAX), drum.forecast(ROULETTE, false, TAX),
		drum.forecast(REVOLVER, false, TAX),
	]:
		check(not hidden["exact"], "no peeking or roulette: only the share")
		check_near(hidden["chance"], share, "the share over six chambers")
	drum.spin(rng)
	seen = drum.forecast(REVOLVER, true, TAX)
	check(not seen["exact"], "after a spin the widget knows only the share")
	check_near(seen["chance"], share, "the share after a spin")
	drum.dry_click()
	check(drum.forecast(REVOLVER, true, TAX)["exact"], "after a dry click the truth is back")
	return true
