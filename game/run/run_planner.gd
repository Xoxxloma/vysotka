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

## What one enemy costs out of the floor budget.
const COST: Dictionary[StringName, int] = {RAIDER: 1, SHOOTER: 2, HEAVY: 4}
## How often an archetype is picked when it is affordable.
const WEIGHT: Dictionary[StringName, int] = {RAIDER: 3, SHOOTER: 2, HEAVY: 1}
## Floors from the top (0 = floor 50) at which an archetype first appears.
const UNLOCK_AT: Dictionary[StringName, int] = {RAIDER: 0, SHOOTER: 1, HEAVY: 3}
## Enemy budget per regular floor, from floor 50 down to 42: the difficulty curve.
## Sized from the soak bot: with the first curve (3..16) it cleared a floor in about
## 6 s, far under the 40-60 s target even allowing for a human being several times slower.
const BUDGETS: Array[int] = [4, 5, 7, 9, 11, 13, 15, 18, 20]
## Regular floors with index below this have two waves, the rest three.
const THREE_WAVES_FROM := 3
## From this floor index the last wave always opens with a heavy, so the hardest
## archetype is a certainty in the second half and not a lucky roll.
const HEAVY_GUARANTEED_FROM := 5
const MAX_PER_WAVE := 7
const MAX_SHOOTERS_PER_WAVE := 3
## The boss floor is one wave: the mini-boss and the adds that arrive with it.
const BOSS_WAVE: Array[StringName] = [MINIBOSS, RAIDER, RAIDER]


static func floor_count() -> int:
	return FIRST_FLOOR - LAST_FLOOR + 1


## `budget_scale` multiplies every floor's enemy budget (1.0 = the designed curve):
## the one knob for "floors are too short / too long" on a playtest.
static func plan(run_seed: int, budget_scale: float = 1.0) -> Array[FloorPlan]:
	var seeds := RandomNumberGenerator.new()
	seeds.seed = run_seed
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
		else:
			floor_plan.template_id = _pick_template(rng, index, previous_template)
			floor_plan.budget = maxi(roundi(BUDGETS[mini(index, BUDGETS.size() - 1)] * budget_scale), 1)
			floor_plan.waves = _make_waves(rng, index, floor_plan.budget)
		previous_template = floor_plan.template_id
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
	rng: RandomNumberGenerator, index: int, budget: int, wave: Array[StringName], max_heavies: int
) -> int:
	var left := budget
	var shooters := wave.count(SHOOTER)
	var heavies := wave.count(HEAVY)
	while left > 0 and wave.size() < MAX_PER_WAVE:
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
