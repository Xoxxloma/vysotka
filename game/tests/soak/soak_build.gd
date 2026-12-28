## A build put on a run by the game's own choices (rules §8яяг): the chamber, its passives and the cards each to its
## level, the bosses' trophies, the rung its cards bring. Every thing goes through RewardsPart as a player takes it, one
## level a choice; what the rules hold back is not laid past them - it is told in `refused`. Or drawn as the game's
## choices would give it, a tier after another. The run stands on its tier's stairs, no room begun.
## No class_name: preload("res://tests/soak/soak_build.gd").
extends RefCounted

const PASSIVES := preload("res://drum/module_levels.gd")
## What a tier gives (rules §8яяг): the choices of augmentations and of cards.
const AUGMENTS_A_TIER := 3
const CARDS_A_TIER := 5
const LEVEL_MARK := ":"

## What did not go on, each with why; empty - the build is on whole.
var refused: PackedStringArray = []
## Everything taken, in its order, a level a line.
var taken: PackedStringArray = []

var _director: RunDirector
var _drum: DrumController


func _init(director: RunDirector, drum: DrumController) -> void:
	_director = director
	_drum = drum


## The build of `sheet`: {chamber, passives, cards, trophies}, a thing «id» or «id:level». True - on whole.
func put_on(sheet: Dictionary) -> bool:
	_choose_chamber(StringName(str(sheet.get("chamber", ""))))
	_director.run.bosses_won = maxi(_director.run.bosses_won, _director.run.level - 1)
	var left: Array[Array] = []
	for key: String in ["cards", "passives", "trophies"]:
		for word: Variant in sheet.get(key, []):
			for level in maxi(int(str(word).get_slice(LEVEL_MARK, 1)), 1) if str(word).contains(LEVEL_MARK) else 1:
				left.append([key, StringName(str(word).get_slice(LEVEL_MARK, 0))])
	# One may wait for another: a crossing for its pair's cards, a psych card for the overclock.
	var went := true
	while went and not left.is_empty():
		went = false
		for entry: Array in left.duplicate():
			if _take(entry[0] as String, entry[1] as StringName):
				left.erase(entry)
				went = true
	for entry in left:
		refused.append("%s %s: %s" % [str(entry[0]).trim_suffix("s"), entry[1], _why_not(entry[0] as String, entry[1] as StringName)])
	_grant_rung()
	return refused.is_empty()


## A build the game's choices give `chamber` by `tier`'s stairs and `augments` and `cards` choices past them, one card of
## each choice at random by `rng`.
func draw(chamber: StringName, rng: RandomNumberGenerator, augments: int, cards: int) -> void:
	_choose_chamber(chamber)
	var run := _director.run
	var top := run.level
	var cap := _drum.drum.level_cap
	for tier in range(1, top + 1):
		_drum.drum.level_cap = mini(Tiers.def(tier).drum_level, cap)
		for choice in AUGMENTS_A_TIER if tier < top else augments:
			var offer := AugmentDraw.offer(_drum.drum, rng)
			if not offer.is_empty():
				_take("passives", offer[rng.randi_range(0, offer.size() - 1)])
		for choice in CARDS_A_TIER if tier < top else cards:
			# On the first tier a card taken comes no more (CardLevels.tier_cap).
			var held: Array[StringName] = []
			if tier == 1:
				held.assign(run.upgrades.keys())
			var ids := Styles.draw_upgrades(run, rng, [], held)
			if not ids.is_empty():
				_take("cards", ids[rng.randi_range(0, ids.size() - 1)])
		if tier < top:
			run.bosses_won = maxi(run.bosses_won, tier)
			var won := ModuleDb.trophies_of_tier(tier, run.overclocked).filter(_drum.drum.can_take_trophy)
			if not won.is_empty():
				_take("trophies", won[rng.randi_range(0, won.size() - 1)] as StringName)
			_grant_rung()
	_drum.drum.level_cap = cap


func _choose_chamber(chamber: StringName) -> void:
	if not ModuleDb.start_chambers().has(chamber):
		refused.append("chamber %s: no chamber of a run" % chamber)
		return
	if not _drum.drum.module_ids().has(chamber):
		_drum.drum.replace_start(maxi(_drum.drum.shot_chamber(), 0), chamber)
	_drum.drum.open_levels(_drum.drum.level_cap)
	Events.drum_changed.emit()


func _take(key: String, id: StringName) -> bool:
	if not _why_not(key, id).is_empty():
		return false
	var rewards := _director.services.rewards
	var went := false
	if key == "cards":
		var run := _director.run
		rewards.open_upgrade_choice([id] as Array[StringName])
		# A choice in an ordinary room: a level up, no better choice of the stairs'.
		Upgrades.offer_levels(run, {id: Upgrades.LEVELS.offer_level(id, run.card_level(id), 0, Upgrades.LEVELS.tier_cap(run))})
		went = rewards.take_upgrade(id)
	else:
		rewards.open_augment_choice([id] as Array[StringName])
		went = rewards.take_augment(id, _empty_place(id))
		if not went:
			rewards.leave_augments()
	if went:
		taken.append("%s:%d" % [id, _level_of(key, id)])
	return went


func _level_of(key: String, id: StringName) -> int:
	return _director.run.card_level(id) if key == "cards" else maxi(_drum.drum.level_of(id), 1)


func _empty_place(id: StringName) -> int:
	for place in _director.services.rewards.augment_chambers(id):
		if _drum.drum.is_empty_chamber(place):
			return place
	return -1


## Why the game would not bring `id` into a choice now; "" - it would.
func _why_not(key: String, id: StringName) -> String:
	match key:
		"cards":
			return _why_no_card(id)
		"passives":
			return _why_no_passive(id)
	for tier in range(1, _director.run.level):
		if ModuleDb.trophies_of_tier(tier, _director.run.overclocked).has(id):
			return "" if _drum.drum.can_take_trophy(id) else "its boss's slot is taken"
	return "of no boss behind him, off the choices or for an overclocked chamber alone"


func _why_no_card(id: StringName) -> String:
	var run := _director.run
	if Styles.open_crossings(run).has(id):
		return ""
	if StyleCards.crossings().has(id):
		return "its crossing is not open"
	if Styles.held_back(run).has(id):
		return "held back in this run (its chamber, no overclock, a level the tier does not give)"
	return "" if Upgrades.candidates(run.upgrades).has(id) else "not in the choices (off them, or at its top level)"


func _why_no_passive(id: StringName) -> String:
	if PASSIVES.can_raise(_drum.drum, id):
		return ""
	if _drum.drum.module_ids().has(id):
		return "at the tier's top level"
	if not AugmentDraw.fresh(_drum.drum).has(id):
		return "another chamber's, or not beside one held"
	return "" if _empty_place(id) >= 0 else "no empty chamber"


func _grant_rung() -> void:
	var due := Styles.rung_due(_director.run)
	if due != &"":
		_director.services.rewards.grant_stairs_rung()
		taken.append(str(due))
