## Rules §8яяг.3: no more than three of a chamber's own passives in a run, whatever the hero takes - else two runs of one
## chamber end with the same drum. On the game's defaults: 200 runs a chamber, an own passive taken out of every choice
## that brings one.
extends TestCase

const RUNS := 200
## The choices of augmentations of a run past the early one, the exchanges among them.
const CHOICES := 8
const MOST := 3
const TRIPLES_OF_SIX := 20


## The own passives in the drum at the end of run `index`, sorted.
func _run_of(chamber: StringName, index: int) -> Array[StringName]:
	var run := RunState.start(index + 1)
	var rng := run.rng(RunState.STREAM_AUGMENT)
	var drum := Drum.new()
	var layout: Array[StringName] = [chamber]
	while layout.size() < Drum.CHAMBERS:
		layout.append(Drum.EMPTY)
	drum.setup_augments(layout)
	var own := ModuleDb.own_passives(chamber)
	var ids := AugmentDraw.own(drum, rng)
	for turn in CHOICES + 1:
		# Greedy: its own first; without one the first card.
		var mine := ids.filter(own.has)
		var taken: StringName = mine[0] if not mine.is_empty() else ids[0]
		if drum.module_ids().has(taken):
			drum.raise_level(taken, 3)
		elif drum.has_empty():
			drum.install(drum.module_ids().size(), taken)
		ids = AugmentDraw.offer(drum, rng)
	var held := drum.module_ids().filter(own.has)
	held.sort()
	return held


func test_a_greedy_run_holds_three_and_the_threes_differ() -> bool:
	for chamber in ModuleDb.start_chambers():
		var met: Dictionary[String, int] = {}
		var most := 0
		for index in RUNS:
			var held := _run_of(chamber, index)
			most = maxi(most, held.size())
			if held.size() == MOST:
				var key := ",".join(held)
				met[key] = met.get(key, 0) + 1
		check_eq(most, MOST, "%s: three of its own at most, and they are got" % chamber)
		check(met.size() >= 15, "%s: %d of the %d threes met" % [chamber, met.size(), TRIPLES_OF_SIX])
	return true
