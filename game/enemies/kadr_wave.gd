## The Kadrovik's wave (§8яэ.4): singles and doubles («a+b», KadrMoves.run) mixed, never two singles running, a pad
## after the last. Counts drawn from the kadr/wave_* ranges by his seeded rng; slots drawn from weighted, shuffled
## bags per kind, never repeating the last slot (paper doubles kadr/paper_weight, late stamps kadr/stamp_late_share).
## Two slots with LINES never run one after the other in a wave: the new lines would start under the old ones.
extends RefCounted

## §8ц.2: a wave begins with the attack the house remembered.
signal recalled

const SHUFFLE := preload("res://core/shuffle.gd")
const SINGLE := &"single"
const DOUBLE := &"double"
## Each section's singles: «Анкета», «Характеристика», «Взыскания», «Приказ» (all of them, no calls).
const SINGLES: Array = [
	[&"stamp", &"stamp_run", &"sheets", &"sign", &"circular", &"visa"],
	[&"sheets_cross", &"visa_across", &"seal", &"call", &"resolution", &"stamp_run", &"circular"],
	[&"resolution_cross", &"archive_back", &"archive_ring", &"sign", &"stamp", &"stamp_run", &"visa", &"sheets_cross"],
	[&"stamp", &"stamp_run", &"sheets", &"sheets_cross", &"visa", &"visa_across", &"sign", &"seal", &"resolution",
		&"resolution_cross", &"circular", &"archive_back", &"archive_ring"],
]
## Each section's doubles: rings under stamps or a volley, rings with the crossed lines or a line, a line with a
## stamp in its gap (from «Анкета», where every double has a ring).
const DOUBLES: Array = [
	[&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross", &"circular_burst+stamp_run",
		&"resolution+stamp_gap"],
	[&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross", &"circular_double+resolution",
		&"resolution+stamp_gap", &"circular_burst+stamp_run"],
	[&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross", &"circular_double+resolution",
		&"resolution+stamp_gap", &"circular_burst+stamp_run"],
	[&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross", &"circular_double+resolution",
		&"resolution+stamp_gap", &"circular_burst+stamp_run"],
]
## The paper's doubles - stamps with sheet waves, sheet waves with lines (kadr/paper_weight).
const PAPER: Array[StringName] = [&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross",
	&"circular_double+resolution", &"circular_burst+stamp_run"]
## The single stamps, fewer from «Взыскания» (LATE_FROM).
const STAMPS: Array[StringName] = [&"stamp", &"stamp_run"]
const LATE_FROM := 2
## The attack (attack_of) whose lines cross the whole hall: «Резолюция», along his look or crossed.
const LINES := &"resolution"

var k: Kadrovik
## Each kind's bag (its slots to come), its slot just gone, the bags made this section.
var bags: Dictionary = {SINGLE: [], DOUBLE: []}
var last: Dictionary = {SINGLE: &"", DOUBLE: &""}
var made: Dictionary = {SINGLE: 0, DOUBLE: 0}
## §8ц.2: the attack (attack_of) the first wave of the first section that has it begins with, given by his room; its
## place in the order is all it changes. &"" none, or begun with already.
var remembered: StringName = &""


func _init(kadrovik: Kadrovik) -> void:
	k = kadrovik


## A new section (or a new seed): new bags.
func reset() -> void:
	for kind: StringName in [SINGLE, DOUBLE]:
		(bags[kind] as Array).clear()
		last[kind] = &""
		made[kind] = 0


static func kind_of(slot: StringName) -> StringName:
	return DOUBLE if String(slot).contains("+") else SINGLE


## §8ц.1: a step's attack as the hero takes it - its first word; «Визирование» is stamps in a row.
static func attack_of(step: String) -> StringName:
	var word := step.get_slice("_", 0)
	return &"stamp" if word == "visa" else StringName(word)


## `attack` (attack_of) is one of the slot's.
static func has_attack(slot: StringName, attack: StringName) -> bool:
	for part: String in String(slot).split("+"):
		if attack_of(part) == attack:
			return true
	return false


## Every slot the section may send (tests: the bags' ids).
static func slots_of(section: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var at := clampi(section, 0, SINGLES.size() - 1)
	out.assign(SINGLES[at])
	for slot: StringName in DOUBLES[at]:
		out.append(slot)
	return out


## The next wave's slots in order: `doubles` doubles, `singles` singles in their gaps (never two running). The first
## knows nothing of the wave before it: a window lies between.
func plan() -> Array[StringName]:
	var doubles := _count(&"kadr/wave_doubles_min", &"kadr/wave_doubles_max")
	var singles := mini(_count(&"kadr/wave_singles_min", &"kadr/wave_singles_max"), doubles + 1)
	if doubles + singles <= 0:
		doubles = 1
	# The gaps round the doubles (before each, after the last): `singles` of them at random.
	var gaps: Array[int] = []
	for i in doubles + 1:
		gaps.append(i)
	SHUFFLE.in_place(gaps, k.rng)
	var taken := gaps.slice(0, singles)
	_begin_remembered(taken, gaps)
	var out: Array[StringName] = []
	var before: StringName = &""
	for i in doubles + 1:
		if taken.has(i):
			before = draw(SINGLE, before)
			out.append(before)
		if i < doubles:
			before = draw(DOUBLE, before)
			out.append(before)
	return out


## §8ц.2: the wave about to be drawn begins with the remembered attack, alone if the section has it so, else in a
## double: `taken` (the singles' gaps, out of `gaps`) has the first gap or not by it, the kind's new bag that slot first.
func _begin_remembered(taken: Array[int], gaps: Array[int]) -> void:
	if remembered == &"":
		return
	for kind: StringName in [SINGLE, DOUBLE]:
		var slot := _slot_of(kind, remembered)
		if slot == &"" or not (bags[kind] as Array).is_empty():
			continue
		if kind == SINGLE and not taken.has(0):
			if taken.is_empty():
				continue
			taken[0] = 0
		elif kind == DOUBLE and taken.has(0):
			if taken.size() == gaps.size():
				continue
			taken[taken.find(0)] = gaps[taken.size()]
		_fill(kind, slot)
		remembered = &""
		recalled.emit()
		return


## The section's first slot of `kind` with `attack` in it; &"" none.
func _slot_of(kind: StringName, attack: StringName) -> StringName:
	for slot: StringName in _pool(kind):
		if has_attack(slot, attack):
			return slot
	return &""


## The section's slots of `kind`.
func _pool(kind: StringName) -> Array:
	return (SINGLES if kind == SINGLE else DOUBLES)[clampi(k.section, 0, SINGLES.size() - 1)]


## A count out of the knobs' range (`low`..`high`, both kept), by his rng.
func _count(low: StringName, high: StringName) -> int:
	var least := maxi(roundi(k.tune(low)), 0)
	return k.rng.randi_range(least, maxi(roundi(k.tune(high)), least))


## The next slot of `kind` out of its bag; the bag empty - a new one: each slot of the section its weight times
## (_weight), shuffled by his rng, never the slot just gone while there is another (the one most left first when
## it is over half the bag). `before` - the wave's step before it: the first slot that may follow it goes, those passed
## over keep their place and come next; none left - a new bag behind them; none in the section - the front one as it is.
func draw(kind: StringName, before: StringName = &"") -> StringName:
	var bag: Array = bags[kind]
	if bag.is_empty():
		_fill(kind)
	var may_follow := func(id: StringName) -> bool:
		return id != last[kind] and not (has_attack(before, LINES) and has_attack(id, LINES))
	var at := bag.find_custom(may_follow)
	if at < 0 and _pool(kind).any(func(id: StringName) -> bool: return _weight(kind, id) > 0 and may_follow.call(id)):
		_fill(kind)
		at = bag.find_custom(may_follow)
	var slot: StringName = bag.pop_at(maxi(at, 0))
	last[kind] = slot
	return slot


## A new bag of `kind`, `first` ahead of the rest (&"" - as they fall).
func _fill(kind: StringName, first: StringName = &"") -> void:
	var counts: Dictionary[StringName, int] = {}
	var pool := _pool(kind)
	for id: StringName in pool:
		var weight := _weight(kind, id)
		if weight > 0:
			counts[id] = weight
	if counts.is_empty():
		counts[pool[0]] = 1
	made[kind] = int(made[kind]) + 1
	var gone: StringName = last[kind]
	(bags[kind] as Array).append_array(SHUFFLE.bag_from(first, counts, gone, k.rng))


## A slot's copies in the bag about to be made: a paper double kadr/paper_weight, another double 1; a single 1, the
## single stamps from «Взыскания» only in kadr/stamp_late_share of the section's bags.
func _weight(kind: StringName, id: StringName) -> int:
	if kind == DOUBLE:
		return maxi(roundi(k.tune(&"kadr/paper_weight")), 0) if PAPER.has(id) else 1
	if k.section >= LATE_FROM and STAMPS.has(id):
		var share := clampf(k.tune(&"kadr/stamp_late_share"), 0.0, 1.0)
		var bag := int(made[SINGLE])
		return 1 if floori(float(bag + 1) * share + 0.0001) > floori(float(bag) * share + 0.0001) else 0
	return 1
