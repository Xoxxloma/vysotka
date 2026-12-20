## Task 78.5 (docs/tasks/78_difficulty_length.md; design.md §8яэ.4; the author on build task-77: «мне нравится
## паттерн того как атакует третий босс / волнами атак / у него проблема что волны очень мелкие»; «возможно стоит
## поднять баланс в сторону того что штампы + волны листков / потом волны листков плюс ... линии горизонтальны и
## вертикальные / и придумать еще пару связок двойных и после этого замешать 1 одинарная две двойные 1 одинарная
## 3 двойные - пауза / что нибудь такое»; 78.4: «я не люблю точные цифры ... делай везде какой то ренж»): the
## Kadrovik's wave - its slots, singles (one attack of his) and doubles («a+b», two at once: KadrMoves.run) mixed,
## never two singles running; the pad after the last.
## - How many: doubles kadr/wave_doubles_min..max, singles kadr/wave_singles_min..max (no more than the doubles'
##   gaps hold), each drawn by his rng (the run's seed: Kadrovik.seed_with) - no count to read off before the pad.
## - Which: each kind out of its section's bag, each slot its weight times, shuffled by his rng; a bag over - a new
##   one; never the slot just gone while the bag has another (task 75.4's bag, its slots now). The paper's doubles
##   (a ring under stamps, a ring with the lines) kadr/paper_weight times, the others once; the single stamps from
##   «Взыскания» in kadr/stamp_late_share of the bags («штампов под конец меньше»).
extends RefCounted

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
## Each section's doubles. Task 75.4's: a ring under a run of stamps, a doubled ring under a volley, a series of
## rings under a run; task 78.5's: a ring with the crossed lines, a doubled ring with a line, a line with a stamp in
## its gap - task 85.2: from «Анкета» (there every double had a ring).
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
## The paper's doubles - the author's «штампы + волны листков» and «волны листков плюс ... линии» (kadr/paper_weight).
const PAPER: Array[StringName] = [&"circular+stamp_run", &"circular_double+stamp", &"circular+resolution_cross",
	&"circular_double+resolution", &"circular_burst+stamp_run"]
## The single stamps, fewer from «Взыскания» (LATE_FROM).
const STAMPS: Array[StringName] = [&"stamp", &"stamp_run"]
const LATE_FROM := 2

var k: Kadrovik
## Each kind's bag (its slots to come), its slot just gone, the bags made this section.
var bags: Dictionary = {SINGLE: [], DOUBLE: []}
var last: Dictionary = {SINGLE: &"", DOUBLE: &""}
var made: Dictionary = {SINGLE: 0, DOUBLE: 0}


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


## Every slot the section may send (tests: the bags' ids).
static func slots_of(section: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var at := clampi(section, 0, SINGLES.size() - 1)
	out.assign(SINGLES[at])
	for slot: StringName in DOUBLES[at]:
		out.append(slot)
	return out


## The next wave's slots in order: `doubles` doubles, `singles` singles in their gaps (never two running).
func plan() -> Array[StringName]:
	var doubles := _count(&"kadr/wave_doubles_min", &"kadr/wave_doubles_max")
	var singles := mini(_count(&"kadr/wave_singles_min", &"kadr/wave_singles_max"), doubles + 1)
	if doubles + singles <= 0:
		doubles = 1
	# The gaps round the doubles (before each, after the last): `singles` of them at random.
	var gaps: Array[int] = []
	for i in doubles + 1:
		gaps.append(i)
	for i in range(gaps.size() - 1, 0, -1):
		var j := k.rng.randi_range(0, i)
		var keep := gaps[i]
		gaps[i] = gaps[j]
		gaps[j] = keep
	var taken := gaps.slice(0, singles)
	var out: Array[StringName] = []
	for i in doubles + 1:
		if taken.has(i):
			out.append(draw(SINGLE))
		if i < doubles:
			out.append(draw(DOUBLE))
	return out


## A count out of the knobs' range (`low`..`high`, both kept), by his rng.
func _count(low: StringName, high: StringName) -> int:
	var least := maxi(roundi(k.tune(low)), 0)
	return k.rng.randi_range(least, maxi(roundi(k.tune(high)), least))


## The next slot of `kind` out of its bag; the bag empty - a new one: each slot of the section its weight times
## (_weight), shuffled by his rng, never the slot just gone while there is another (the one most left first when
## it is over half the bag).
func draw(kind: StringName) -> StringName:
	var bag: Array = bags[kind]
	if bag.is_empty():
		var counts: Dictionary[StringName, int] = {}
		var pool: Array = (SINGLES if kind == SINGLE else DOUBLES)[clampi(k.section, 0, SINGLES.size() - 1)]
		for id: StringName in pool:
			var weight := _weight(kind, id)
			if weight > 0:
				counts[id] = weight
		if counts.is_empty():
			counts[pool[0]] = 1
		made[kind] = int(made[kind]) + 1
		var gone: StringName = last[kind]
		var total := 0
		for id in counts:
			total += counts[id]
		while total > 0:
			var pick := _pick(counts, gone, total)
			bag.append(pick)
			counts[pick] -= 1
			total -= 1
			gone = pick
	var slot: StringName = bag.pop_front()
	last[kind] = slot
	return slot


func _pick(counts: Dictionary[StringName, int], gone: StringName, total: int) -> StringName:
	var most: StringName = &""
	for id in counts:
		if most == &"" or counts[id] > counts[most]:
			most = id
	if counts[most] * 2 > total and most != gone:
		return most
	var weight := 0
	for id in counts:
		weight += counts[id] if id != gone else 0
	if weight <= 0:
		return gone
	var roll := k.rng.randi_range(1, weight)
	for id in counts:
		if id == gone:
			continue
		roll -= counts[id]
		if roll <= 0:
			return id
	return most


## A slot's copies in the bag about to be made: a paper double kadr/paper_weight, another double 1; a single 1, the
## single stamps from «Взыскания» only in kadr/stamp_late_share of the section's bags (0.5: every second, from the
## second).
func _weight(kind: StringName, id: StringName) -> int:
	if kind == DOUBLE:
		return maxi(roundi(k.tune(&"kadr/paper_weight")), 0) if PAPER.has(id) else 1
	if k.section >= LATE_FROM and STAMPS.has(id):
		var share := clampf(k.tune(&"kadr/stamp_late_share"), 0.0, 1.0)
		var bag := int(made[SINGLE])
		return 1 if floori(float(bag + 1) * share + 0.0001) > floori(float(bag) * share + 0.0001) else 0
	return 1
