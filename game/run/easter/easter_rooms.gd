## Task 83.1 (docs/tasks/83_easter_rooms.md; rules §8яяа): the easter rooms - a rare
## room of a tier, a nod to a film or a game. The author: «я хочу добавлять в каждый
## ярус пасхалочный уровень который появляется не всегда»; «смерть в любой пасхалке -
## ты просто перемещаешься в комнату типа отдыха (без восстановления хп) с хп на
## момент входа в комнату пасхалки - и ярус продолжается»; «победа - та же комната
## только с лутом».
## Here the rules alone: which easter a tier has (ROOMS), whether a run's tier draws it
## (`easter/chance`, `easter/force`, `easter/only`), from which room on, and which rooms
## may show its door - a room whose single way on leads to a plain fight: the easter
## takes that fight's place (fits()). The door, the room, the death and the exit room
## are the director's part (run/director/easter.gd).
## No class_name: preload("res://run/easter/easter_rooms.gd").
extends RefCounted

## The Zone (a nod to «Сталкер», 83.2) - the first easter, tier 2's.
const ZONE := &"zone"
## The Corridor (a nod to «Олдбой», 83.3) - tier 1's.
const CORRIDOR := &"corridor"
## The Night shift (a nod to «Hotline Miami», 83.4) - tier 3's.
const NIGHT := &"night_shift"
## Each easter: its id, its tier and its room's script (a Node: begin(part), stop(),
## caught(hit) optional - run/director/easter.gd); the Zone's the part's own, "" a stub
## (straight to the exit room). `easter/only` counts them from 1 in this order.
const ROOMS: Array[Dictionary] = [
	{"id": ZONE, "tier": 2, "room": ""},
	{"id": CORRIDOR, "tier": 1, "room": "res://run/easter/corridor_room.gd"},
	{"id": NIGHT, "tier": 3, "room": "res://run/easter/night_shift.gd"},
]
## The plain fights an easter may take the place of (an elite's room keeps its elite).
const TAKES: Array[StringName] = [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE]
const TUNING: Dictionary[StringName, float] = {
	## The share of a tier's runs its easter's door shows in (at most one a run).
	&"easter/chance": 0.15,
	## 1: every run's tier with an easter shows its door - each tier its own, «at most one
	## a run» off (the playtest's, the tests': the author's «нужно проверить все три сразу»).
	&"easter/force": 0.0,
	## 0: any easter; N: only the N-th of ROOMS (1 - the Zone, 2 - the Corridor, 3 - the Night shift).
	&"easter/only": 0.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The easter of `tier` (`easter/only` heard); &"" none.
static func of_tier(tier: int) -> StringName:
	var only := roundi(tuned(&"easter/only"))
	for index in ROOMS.size():
		if only > 0 and index + 1 != only:
			continue
		if int(ROOMS[index]["tier"]) == tier:
			return ROOMS[index]["id"]
	return &""


## The script of easter `id`'s room ("" - none: the Zone's the part's own, a stub).
static func room_of(id: StringName) -> String:
	for room in ROOMS:
		if room["id"] == id:
			return String(room.get("room", ""))
	return ""


## True when the run whose easter so far is `easter` ({} none; RunState.easter) may
## show tier `tier`'s: none yet; with `easter/force` 1 one a tier - the last on another.
static func may_show(easter: Dictionary, tier: int) -> bool:
	if easter.is_empty():
		return true
	return tuned(&"easter/force") >= 0.5 and int(easter.get("tier", 0)) != tier


## True when run `run_seed`'s tier `tier` draws its easter: by `easter/chance`, the
## same draw each time for the seed and the tier; always with `easter/force` 1.
static func drawn(run_seed: int, tier: int) -> bool:
	if tuned(&"easter/force") >= 0.5:
		return true
	return _rng(run_seed, tier).randf() < clampf(tuned(&"easter/chance"), 0.0, 1.0)


## The first room of the tier (1-based) its door may show in: by the seed, in the
## first half of the tier's `size` rooms; 1 with `easter/force`.
static func from_room(run_seed: int, tier: int, size: int) -> int:
	if tuned(&"easter/force") >= 0.5:
		return 1
	var rng := _rng(run_seed, tier)
	rng.randf()
	return rng.randi_range(1, maxi(size / 2, 1))


## True when room `room` of `plan` may show an easter's door: its one way on (no fork
## after it) leads to a plain fight (TAKES) with no fork after it either, and a room
## that is no boss's comes after that fight - the exit room's way on leads there.
static func fits(plan: TierPlan, room: int) -> bool:
	if plan == null or room < 1 or room + 2 > plan.size():
		return false
	if bool(plan.rooms[room - 1].get("fork_after", false)) or bool(plan.rooms[room].get("fork_after", false)):
		return false
	return TAKES.has(plan.type_of(room + 1)) and plan.type_of(room + 2) != TierPlan.BOSS


static func _rng(run_seed: int, tier: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, &"easter", tier])
	return rng
