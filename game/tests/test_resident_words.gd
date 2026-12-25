## Rules §8ш.2, §8ш.10: every resident of the house has what his talk window shows - his words for each line his row
## gives, a portrait of each voice by him - and is remembered: his first meeting a talk, the next ones a greeting, his
## deal in the run's record. A tier whose own residents are all ready is theirs.
extends "res://tests/resident_case.gd"


static func _neighbours(tier: int = 0) -> Array[StringName]:
	return ResidentEvents.ids().filter(func(id: StringName) -> bool: return NeighbourTalks.is_neighbour(id) and (tier == 0 or ResidentEvents.def(id).tier == tier))


func test_every_neighbour_has_his_words() -> bool:
	for id in _neighbours():
		var one := ResidentEvents.def(id)
		var parts: Array[String] = ["NAME", "LINE_2", "OPT_1", "AFTER_1", "AGAIN"]
		for n in one.talk.size():
			parts.append("TALK_%d" % (n + 1))
		for n in one.greets.size():
			parts.append("GREET_%d" % (n + 1))
		for part in parts:
			check(Strings.known(one.key(part)), "%s: %s" % [id, one.key(part)])
		# A line in the table past the ones his row names is one nobody hears.
		for part: String in ["TALK_%d" % (one.talk.size() + 1), "GREET_%d" % (one.greets.size() + 1)]:
			check(not Strings.known(one.key(part)), "%s: his row says who speaks %s" % [id, one.key(part)])
	return true


func test_every_voice_has_its_portrait() -> bool:
	for id in _neighbours():
		var one := ResidentEvents.def(id)
		for speaker: String in one.talk + one.greets:
			var who := NeighbourTalks.portrait_of(id, speaker)
			check(who != &"" and Dialogues.portrait(who, Dialogues.CALM) != null, "%s, %s: a portrait «%s»" % [id, speaker, who])
	return true


func test_no_two_neighbours_share_a_portrait() -> bool:
	var whose: Dictionary[StringName, StringName] = {}
	for id in _neighbours():
		var who := NeighbourTalks.portrait_of(id)
		check(not whose.has(who), "%s has the portrait of %s: «%s»" % [id, whose.get(who, &""), who])
		whose[who] = id
	return true


func test_a_tier_of_ready_residents_is_theirs_alone() -> bool:
	for tier in range(1, Tiers.levels() + 1):
		var own := _neighbours(tier)
		if own.is_empty() or not own.all(func(id: StringName) -> bool: return ResidentEvents.def(id).ready):
			continue
		var met := {}
		for left in range(own.size(), 0, -1):
			var here := ResidentEvents.pool(tier, met, 0)
			check_eq(here.size(), left, "tier %d, %d met: %s" % [tier, met.size(), here])
			check(here.all(func(id: StringName) -> bool: return own.has(id)), "tier %d: its own alone: %s" % [tier, here])
			met[here[0]] = "leave"
		check(ResidentEvents.pool(tier, met, 0).is_empty(), "tier %d: nobody twice a run" % tier)
	return true


func test_the_residents_of_tier_3_are_remembered() -> bool:
	await _each_is_remembered(_neighbours(3))
	return true
