## The state of one run: its seed, the planned floors, where the player is and
## which implants were taken. Deterministic: the same seed and the same choices
## give the same floors and the same implant offers.
class_name RunState
extends RefCounted

const OFFER_SIZE := 3
## Multiplier of every floor's enemy budget; read when a run starts.
const BUDGET_SCALE_KEY := &"run/budget_scale"
## 1: floors are four halls with a group of enemies in each; 0: one arena with
## waves, the first design. Read when a run starts.
const BIG_FLOORS_KEY := &"run/big_floors"
const BIG_FLOORS_DEFAULT := 0.0

var run_seed: int = 0
var floors: Array[FloorPlan] = []
var floor_index: int = 0
var owned: Array[StringName] = []
## Counters for the death screen.
var kills: int = 0


## Starts a clean run: removes every implant effect left from the previous one.
static func start(p_seed: int) -> RunState:
	Tuning.remove_modifiers_with_prefix(ImplantDef.SOURCE_PREFIX)
	var run := RunState.new()
	run.run_seed = p_seed
	run.floors = RunPlanner.plan(
		p_seed, Tuning.f(BUDGET_SCALE_KEY, 1.0), Tuning.f(BIG_FLOORS_KEY, BIG_FLOORS_DEFAULT) >= 0.5
	)
	return run


## A seed for "new run" that is different every time the game is played.
static func random_seed() -> int:
	var generator := RandomNumberGenerator.new()
	generator.randomize()
	# Six digits: short enough to read off the death screen and type back in.
	return generator.randi_range(100000, 999999)


func current() -> FloorPlan:
	return floors[floor_index]


func is_last_floor() -> bool:
	return floor_index >= floors.size() - 1


## Moves to the next floor. False when the run is already on its last floor.
func advance() -> bool:
	if is_last_floor():
		return false
	floor_index += 1
	return true


## Implants offered after the current floor: distinct, never one already owned.
## Fewer than OFFER_SIZE when the pool is running out.
func offer() -> Array[ImplantDef]:
	var pool: Array[StringName] = []
	for id in ImplantDb.ids():
		if not owned.has(id):
			pool.append(id)
	var rng := current().rng(FloorPlan.STREAM_IMPLANTS)
	var out: Array[ImplantDef] = []
	while out.size() < OFFER_SIZE and not pool.is_empty():
		var picked := pool[rng.randi() % pool.size()]
		pool.erase(picked)
		out.append(ImplantDb.find(picked))
	return out


## Takes an implant and applies its modifiers. False for an unknown or already owned id.
func take(id: StringName) -> bool:
	if owned.has(id):
		return false
	var implant := ImplantDb.find(id)
	if implant == null:
		return false
	owned.append(id)
	implant.apply()
	return true
