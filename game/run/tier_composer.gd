## One fighting room's roles given out by its tier's rules (docs/engineering.md §2.4: one algorithm, the tier
## brings data and hooks; rules §8ях.3, docs/levels/tier4.md §2.2-2.3). A composer is made for one room: the
## tier's description its class sets, and what the room has given out so far.
class_name TierComposer
extends RefCounted

## A role's most in the room it is met first (first_one).
const FIRST_MET := 1
## No cap of a role's own.
const NO_CAP := 1 << 20

## The tier whose roles it gives out (Roles.of_tier, Roles.may_be_elite).
var tier: int
## The line role: laid one a wave in turn, no more than line_max a wave (the typist, the violinist).
var line: StringName
## The specials drawn by weight: role -> its weight's knob.
var mix: Dictionary[StringName, StringName] = {}
## The most of a special in a room: role -> its knob.
var caps: Dictionary[StringName, StringName] = {}
## The fighting room from which a role comes (1 for a role not named).
var from_room: Dictionary[StringName, int] = {}
## The heavy one of the tier: FIRST_MET of him in the room he is met first.
var first_one: StringName
## The knob of how many kinds of specials a room's first draws go to.
var kinds_min: StringName
## The tier's knobs and their defaults.
var tuning: Dictionary[StringName, float] = {}

## The room: its fighting room's number, the tier's half, its place, its kind, its draw.
var ordinal: int = 1
var second_half: bool = false
var layout: RoomLayout
var kind: StringName = &"plain"
var rng := RandomNumberGenerator.new()
## What the room has given out, by role.
var counts: Dictionary[StringName, int] = {}
## The line role a wave at most, and in the wave being composed.
var line_max: int = 0
var wave_line: int = 0


## One more `role` given out in the room.
func add(role: StringName) -> void:
	counts[role] = counts.get(role, 0) + 1


## True when `role` may come by now (from_room, _from).
func met(role: StringName) -> bool:
	return ordinal >= _from(role)


## True when one more `role` may come in the room (`elite`: as an elite): met by now, its floor, its limits.
func fits(role: StringName, elite: bool = false) -> bool:
	if not met(role) or not _floor_lets(role, elite):
		return false
	if caps.has(role) and counts.get(role, 0) >= most(role, ordinal):
		return false
	if role == line and wave_line >= line_max:
		return false
	return _room_lets(role)


## How many of `role` a room `at` may have.
func most(role: StringName, at: int) -> int:
	if role == first_one and at <= from_room[first_one]:
		return FIRST_MET
	return roundi(tuned(caps[role])) if caps.has(role) else NO_CAP


## The weight of a special in the draw (its mix knob, times _weight_scale).
func weight(role: StringName) -> float:
	if not mix.has(role):
		return 0.0
	return maxf(tuned(mix[role]), 0.0) * _weight_scale(role)


## The tier's knob `key`.
func tuned(key: StringName) -> float:
	return Tuning.f(key, tuning[key])


## A special by weight among those that fit (an elite's: Roles.may_be_elite); while the room has fewer than
## `kinds_min` kinds of them, a kind it has not got yet first. &"" when none fits.
func _draw(elite: bool) -> StringName:
	var fitting: Array[StringName] = []
	for role: StringName in mix:
		if weight(role) > 0.0 and fits(role, elite) and (not elite or Roles.may_be_elite(role, tier)):
			fitting.append(role)
	if fitting.is_empty():
		return &""
	var kinds := 0
	for role: StringName in mix:
		kinds += 1 if counts.get(role, 0) > 0 else 0
	if kinds < roundi(tuned(kinds_min)):
		var fresh := fitting.filter(func(role: StringName) -> bool: return counts.get(role, 0) == 0)
		if not fresh.is_empty():
			fitting.assign(fresh)
	var total := 0.0
	for role: StringName in fitting:
		total += weight(role)
	var roll := rng.randf() * total
	for role: StringName in fitting:
		roll -= weight(role)
		if roll < 0.0:
			return role
	return fitting.back()


# --- the tier's hooks ------------------------------------------------------------------------------

## The fighting room from which `role` comes.
func _from(role: StringName) -> int:
	return from_room.get(role, 1)


## True when the room's floor lets `role` in (`elite`: as an elite).
func _floor_lets(_role: StringName, _elite: bool) -> bool:
	return true


## True when the room's own limits let one more `role` in.
func _room_lets(_role: StringName) -> bool:
	return true


## What a special's weight is multiplied by in this room.
func _weight_scale(_role: StringName) -> float:
	return 1.0


# --- slots -----------------------------------------------------------------------------------------

## The slots of `slots` with no role yet.
static func _unset(slots: Array) -> Array:
	return slots.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == &"")


## The ordinary slots of `wave` of `role`.
static func _of(wave: Array, role: StringName) -> Array:
	return wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == role and not enemy.get("elite", false))


## True when `layout` has open floor of `least` (both sides), no corridor; no layout - yes.
static func floor_open(place: RoomLayout, least: Vector2) -> bool:
	if place == null:
		return true
	if String(place.id).contains("corridor"):
		return false
	var size := place.size
	return maxf(size.x, size.y) >= maxf(least.x, least.y) and minf(size.x, size.y) >= minf(least.x, least.y)


## The roles of `rows`, each once.
static func roles_of(rows: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if not out.has(enemy["role"]):
				out.append(enemy["role"])
	return out
