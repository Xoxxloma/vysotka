## Turns a run seed into the full list of floors: rooms, waves, sub-seeds.
## A pure function of the seed: no physics, no nodes, no global random state.
class_name RunPlanner
extends RefCounted

const FIRST_FLOOR := 50
const LAST_FLOOR := 41

const RAIDER := &"raider"
const SHOOTER := &"shooter"
const HEAVY := &"heavy"
const MINIBOSS := &"miniboss"
## Does not fight: runs to a loudspeaker and calls the house. Never bought out of
## the budget and never picked at random: the planner places him (see _place_snitch).
const SNITCH := &"snitch"

## What one enemy costs out of the floor budget.
const COST: Dictionary[StringName, int] = {RAIDER: 1, SHOOTER: 2, HEAVY: 4, SNITCH: 0}
## How often an archetype is picked when it is affordable.
const WEIGHT: Dictionary[StringName, int] = {RAIDER: 3, SHOOTER: 2, HEAVY: 1}
## Floors from the top (0 = floor 50) at which an archetype first appears.
const UNLOCK_AT: Dictionary[StringName, int] = {RAIDER: 0, SHOOTER: 1, HEAVY: 3, SNITCH: 1}
## Enemy budget per regular floor, from floor 50 down to 42: the difficulty curve.
## Sized from the soak bot: with the first curve (3..16) it cleared a floor in about
## 6 s, far under the 40-60 s target even allowing for a human being several times slower.
const BUDGETS: Array[int] = [4, 5, 7, 9, 11, 13, 15, 18, 20]
## Regular floors with index below this have two waves, the rest three.
const THREE_WAVES_FROM := 3
## Enemy budget of a whole big floor (four halls), from floor 50 down to 42.
## About three arenas of the first design: the target is two to three minutes a floor.
const BIG_BUDGETS: Array[int] = [16, 20, 26, 32, 38, 44, 50, 56, 62]
## The hall the player starts in gets this share of an equal split: the fight
## opens small and the rest of the floor is what the player walks into.
const START_HALL_SHARE := 0.6
## Doorways sit on a grid of this many metres, so their position reads as a choice of a few.
const DOOR_STEP := 3.0
## A snitch is an event, not a fixture: the floor he first appears on always has
## one, every later big floor has one this often.
const SNITCH_CHANCE_PERCENT := 50
## From this floor index the last wave always opens with a heavy, so the hardest
## archetype is a certainty in the second half and not a lucky roll.
const HEAVY_GUARANTEED_FROM := 5
const MAX_PER_WAVE := 7
## A hall is bigger than the view and its group does not arrive all at once.
const MAX_PER_HALL := 9
const MAX_SHOOTERS_PER_WAVE := 3
## The boss floor is one wave: the mini-boss and the adds that arrive with it.
const BOSS_WAVE: Array[StringName] = [MINIBOSS, RAIDER, RAIDER]


static func floor_count() -> int:
	return FIRST_FLOOR - LAST_FLOOR + 1


## `budget_scale` multiplies every floor's enemy budget (1.0 = the designed curve):
## the one knob for "floors are too short / too long" on a playtest.
##
## `big_floors`: regular floors are four halls with a group of enemies in each
## instead of one arena with waves. The boss floor is the same either way.
##
## `levels`: the run is the assembled floors of LevelDb, one after another, and
## nothing else: no boss floor, no planned rooms. The other two arguments are ignored.
static func plan(
	run_seed: int, budget_scale: float = 1.0, big_floors: bool = false, levels: bool = false
) -> Array[FloorPlan]:
	var seeds := RandomNumberGenerator.new()
	seeds.seed = run_seed
	if levels:
		return _plan_levels(seeds)
	var floors: Array[FloorPlan] = []
	var previous_template := &""
	for index in floor_count():
		var floor_plan := FloorPlan.new()
		floor_plan.number = FIRST_FLOOR - index
		floor_plan.seed = seeds.randi()
		var rng := RandomNumberGenerator.new()
		rng.seed = floor_plan.seed
		floor_plan.mirrored = rng.randi() % 2 == 1
		if floor_plan.number == LAST_FLOOR:
			floor_plan.is_boss = true
			floor_plan.template_id = RoomTemplates.BOSS_ID
			floor_plan.waves = [BOSS_WAVE.duplicate()]
		elif big_floors:
			floor_plan.template_id = FloorComposer.ID
			floor_plan.budget = maxi(roundi(BIG_BUDGETS[mini(index, BIG_BUDGETS.size() - 1)] * budget_scale), 1)
			_make_halls(rng, index, floor_plan)
		else:
			floor_plan.template_id = _pick_template(rng, index, previous_template)
			floor_plan.budget = maxi(roundi(BUDGETS[mini(index, BUDGETS.size() - 1)] * budget_scale), 1)
			floor_plan.waves = _make_waves(rng, index, floor_plan.budget)
		previous_template = floor_plan.template_id
		floors.append(floor_plan)
	return floors


## The seed of a run of levels decides only what is random on a floor: the
## implants on offer and who the house sends.
static func _plan_levels(seeds: RandomNumberGenerator) -> Array[FloorPlan]:
	var floors: Array[FloorPlan] = []
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		var floor_plan := FloorPlan.new()
		floor_plan.number = level.number
		floor_plan.seed = seeds.randi()
		floor_plan.template_id = id
		floor_plan.level_id = id
		floor_plan.title = level.title
		floor_plan.call_crew = level.call_crew.duplicate()
		floor_plan.intro = level.intro
		floor_plan.intro_hot = level.intro_hot
		floor_plan.start_hall = -1
		floor_plan.lift_wait = level.lift_wait
		floor_plan.lift_call_at_doors = level.lift_call_at_doors
		floor_plan.lift_cargo = level.lift_cargo.duplicate()
		floor_plan.modifiers = level.modifiers.duplicate(true)
		for label in level.places:
			var place := level.places[label]
			if place.carrier >= 0:
				floor_plan.carriers.append(floor_plan.groups.size())
				floor_plan.carrier_slots.append(place.carrier)
				floor_plan.carrier_notes.append(place.note)
			floor_plan.hall_templates.append(StringName(label))
			floor_plan.hall_mirrored.append(false)
			floor_plan.groups.append(place.group.duplicate())
			floor_plan.budget += cost_of(place.group)
		floors.append(floor_plan)
	return floors


## One line per floor; equal for equal seeds.
static func describe(floors: Array[FloorPlan]) -> String:
	var lines := PackedStringArray()
	for floor_plan in floors:
		lines.append(floor_plan.describe())
	return "\n".join(lines)


static func cost_of(wave: Array) -> int:
	var total := 0
	for id: StringName in wave:
		total += COST.get(id, 0)
	return total


## Enemies the house sends to floor `index` (0 = floor 50) when a call for
## reinforcements goes through: `budget` spent by the costs, unlocks and caps of a
## planned wave. Never empty.
static func reinforcement(rng: RandomNumberGenerator, index: int, budget: int) -> Array[StringName]:
	var wave: Array[StringName] = []
	_fill_wave(rng, index, maxi(budget, 1), wave, 1)
	if wave.is_empty():
		wave.append(RAIDER)
	return wave


## The first floor is always the open room: the player learns the controls there.
static func _pick_template(rng: RandomNumberGenerator, index: int, previous: StringName) -> StringName:
	if index == 0:
		return &"open"
	var options: Array[StringName] = []
	for id in RoomTemplates.IDS:
		if id != previous:
			options.append(id)
	return options[rng.randi() % options.size()]


## Fills the big-floor fields of `floor_plan`: four different rooms as halls,
## doorways, the start hall and a group of enemies for each hall.
static func _make_halls(rng: RandomNumberGenerator, index: int, floor_plan: FloorPlan) -> void:
	var hall_count := FloorComposer.hall_count()
	# The player starts in one of the two halls nearest to the camera.
	floor_plan.start_hall = hall_count - 1 - rng.randi() % FloorComposer.GRID.x
	var pool: Array[StringName] = RoomTemplates.IDS.duplicate()
	# The first floor always opens in the open room: the player learns the controls there.
	var opens_in := &"open" if index == 0 else &""
	pool.erase(opens_in)
	for hall in hall_count:
		var picked := pool[rng.randi() % pool.size()]
		if opens_in != &"" and hall == floor_plan.start_hall:
			picked = opens_in
		pool.erase(picked)
		floor_plan.hall_templates.append(picked)
		floor_plan.hall_mirrored.append(rng.randi() % 2 == 1)
	for door in FloorComposer.DOOR_COUNT:
		var limit := FloorComposer.DOOR_SHIFT_NS if door < FloorComposer.DOOR_WEST else FloorComposer.DOOR_SHIFT_WE
		var steps := int(limit / DOOR_STEP)
		floor_plan.doors.append(rng.randi_range(-steps, steps) * DOOR_STEP)
	# Half of the floors are a ring of four doorways, half are a chain of three.
	floor_plan.closed_door = rng.randi_range(0, FloorComposer.DOOR_COUNT - 1) if rng.randi() % 2 == 1 else -1

	# The start hall gets a smaller share; halls visited later get the remainder.
	var shares: Array[int] = []
	var start_share := maxi(roundi(float(floor_plan.budget) / hall_count * START_HALL_SHARE), 1)
	var rest := maxi(floor_plan.budget - start_share, 0)
	for hall in hall_count:
		@warning_ignore("integer_division")
		shares.append(start_share if hall == floor_plan.start_hall else rest / (hall_count - 1))
	var extra := rest % (hall_count - 1)
	for hall in hall_count:
		if extra > 0 and hall != floor_plan.start_hall:
			shares[hall] += 1
			extra -= 1
	# From the second half on, the hall across the floor from the start always holds a heavy.
	var far_hall := hall_count - 1 - floor_plan.start_hall
	# The start hall is filled first, so nothing a full hall could not hold lands in it.
	var order: Array[int] = [floor_plan.start_hall]
	for hall in hall_count:
		floor_plan.groups.append([])
		if hall != floor_plan.start_hall:
			order.append(hall)
	var carry := 0
	for hall in order:
		var group: Array[StringName] = []
		var left := shares[hall] + carry
		if index >= HEAVY_GUARANTEED_FROM and hall == far_hall and left >= COST[HEAVY]:
			group.append(HEAVY)
			left -= COST[HEAVY]
		# Budget a full hall could not hold moves on to the next one.
		carry = _fill_wave(rng, index, left, group, 1 if index < 7 else 2, MAX_PER_HALL)
		if group.is_empty():
			group.append(RAIDER)
		floor_plan.groups[hall] = group
	_place_snitch(rng, index, floor_plan)


## Adds a snitch to one of the halls the player does not start in, on the floors
## that have one. Rolled last, so it never changes the rest of the floor.
static func _place_snitch(rng: RandomNumberGenerator, index: int, floor_plan: FloorPlan) -> void:
	var roll := rng.randi() % 100
	var pick := rng.randi()
	if index < UNLOCK_AT[SNITCH]:
		return
	if index > UNLOCK_AT[SNITCH] and roll >= SNITCH_CHANCE_PERCENT:
		return
	var halls: Array[int] = []
	for hall in floor_plan.groups.size():
		if hall != floor_plan.start_hall:
			halls.append(hall)
	floor_plan.groups[halls[pick % halls.size()]].append(SNITCH)


static func _make_waves(rng: RandomNumberGenerator, index: int, budget: int) -> Array[Array]:
	var wave_count := 2 if index < THREE_WAVES_FROM else 3
	# Later waves get the remainder, so a floor ramps up instead of opening with its hardest wave.
	var shares: Array[int] = []
	for wave_index in wave_count:
		shares.append(budget / wave_count)
	for extra in budget % wave_count:
		shares[wave_count - 1 - extra] += 1

	var waves: Array[Array] = []
	var carry := 0
	for wave_index in wave_count:
		var wave: Array[StringName] = []
		var left := shares[wave_index] + carry
		if index >= HEAVY_GUARANTEED_FROM and wave_index == wave_count - 1 and left >= COST[HEAVY]:
			wave.append(HEAVY)
			left -= COST[HEAVY]
		left = _fill_wave(rng, index, left, wave, 1 if index < 7 else 2)
		# Budget a full wave could not hold moves on to the next one.
		carry = left
		if wave.is_empty():
			wave.append(RAIDER)
		waves.append(wave)
	return waves


## Spends `budget` on enemies for floor `index` and appends them to `wave`, which
## may already hold some. Returns the budget it could not spend.
static func _fill_wave(
	rng: RandomNumberGenerator, index: int, budget: int, wave: Array[StringName], max_heavies: int,
	max_size: int = MAX_PER_WAVE
) -> int:
	var left := budget
	var shooters := wave.count(SHOOTER)
	var heavies := wave.count(HEAVY)
	while left > 0 and wave.size() < max_size:
		var options: Array[StringName] = []
		var total_weight := 0
		for id: StringName in [RAIDER, SHOOTER, HEAVY]:
			if index < UNLOCK_AT[id] or COST[id] > left:
				continue
			if id == SHOOTER and shooters >= MAX_SHOOTERS_PER_WAVE:
				continue
			if id == HEAVY and heavies >= max_heavies:
				continue
			options.append(id)
			total_weight += WEIGHT[id]
		if options.is_empty():
			break
		var roll := rng.randi() % total_weight
		var picked := options[0]
		for id in options:
			roll -= WEIGHT[id]
			if roll < 0:
				picked = id
				break
		wave.append(picked)
		left -= COST[picked]
		if picked == SHOOTER:
			shooters += 1
		elif picked == HEAVY:
			heavies += 1
	return left
