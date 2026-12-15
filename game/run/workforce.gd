## Rules §8яв.2-2г with the critic's §8яв.3а (the author's task 24, D-075): the
## workers of tier 2's waves. Tier 1's tables (§8ж.1, TierPlan.waves_of) with
## its roles swapped - a creep's slot ×`t2/shock_per_slot` 0.75 shock-workers
## (8 → 6), the brute's the loader, the shooter's the welder, the healer's the
## inspector, the late jumper's and kamikaze's a shock-worker; an inspector's
## slot in a fight's second wave too (`t2/inspector_fights`, 0 since §8як.17:
## the inspector comes by the healer's share, TierPlan.role_shares); one
## inspector a wave at most (§8як.17, the lead by the author's share: its mark
## does not stack; one a room before). Never tier 1's enemies there - but on the vents (§8яв.2г:
## tier 1's tables, no worker, no role met there).
##
## Every run meets all six before the Brigade (§8яв.2в, the author: «они
## обязательные»): the shock-worker in room 1's first wave (the mass, no new
## role); then, as each fighting room of the tier begins, it gets the first
## unmet roles of ORDER that may come there (FROM_ROOM: the welder from room 1,
## the loader, the fixer and the fused from room 2, the inspector from room 3) -
## one a room, or as many as the guarantee needs: more unmet roles than the
## tier's fighting rooms left before the Brigade (the vents' not counted;
## before a fork by the worst path still possible - the vents when they will
## be at its door, t2/vent_offer drawn as the tier begins) spreads them evenly
## over those rooms (the critic: ceil(unmet / left) a room, not the surplus all
## in this one).
## An assigned role comes in the room's second wave in a shock-worker's place
## (then the third, ..., then the first; two a wave when there are more of
## them than waves); a role the table brings that is new and not assigned is a
## shock-worker instead (one new a room) and comes later. The fused never comes
## in a wave: he stands from the first at a machine's spot, or at a wall when
## the room has none and he cannot wait (§8т.2); with neither he stays unmet
## and the next fighting room is assigned him again - the last one before the
## Brigade stands him on any free floor (floor_spots). t2/red_max never cuts an
## assigned fixer or fused - the random ones after them. An elite is of a met
## role only (shock, welder, loader in the second half, fixer).
class_name Workforce
extends RefCounted

const ORDER: Array[StringName] = [Tiers.WELDER, Tiers.LOADER, Tiers.FIXER, Tiers.FUSED, Tiers.INSPECTOR]
## The fighting room of the tier (from 1) each may first come in (§8яв.2б).
const FROM_ROOM: Dictionary[StringName, int] = {
	Tiers.WELDER: 1, Tiers.LOADER: 2, Tiers.FIXER: 2, Tiers.FUSED: 2, Tiers.INSPECTOR: 3,
}
## Rules §8яв.2б.1 (task 30.12, `t2/mix` 1): one new role a room in this order -
## the welder in fighting room 1, the inspector in 2, the fixer in 3, the loader
## in 4; the fused in the first room from 3 with a spot by its machines that
## brings no other new role. The last fighting room before the Brigade takes
## every one still unmet whatever its room (the guarantee, §8яв.2в).
const MIX_ORDER: Array[StringName] = [Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.LOADER, Tiers.FUSED]
const MIX_FROM: Dictionary[StringName, int] = {
	Tiers.WELDER: 1, Tiers.INSPECTOR: 2, Tiers.FIXER: 3, Tiers.LOADER: 4, Tiers.FUSED: 3,
}
## §8яв.2б.1: what takes a shock-worker's place past t2/shock_share - the met
## ones of these, in turn (the inspector is one a wave; the fixers and the fused
## have their counts under t2/red_max).
const FILLERS: Array[StringName] = [Tiers.WELDER, Tiers.LOADER]
## §8яв.2б.1: the second half's elite room's elite - one of these met.
const LATE_ELITES: Array[StringName] = [Tiers.WELDER, Tiers.LOADER]
## Tier 1's roles and what they are on tier 2.
const SWAPS: Dictionary[StringName, StringName] = {
	LevelTable.CREEP: Tiers.SHOCK, LevelTable.BRUTE: Tiers.LOADER, LevelTable.SHOOTER: Tiers.WELDER,
	LevelTable.SUPPORT: Tiers.INSPECTOR, LevelTable.JUMPER: Tiers.SHOCK, LevelTable.KAMIKAZE: Tiers.SHOCK,
}
## The roles that are tier 1's (none of them on tier 2 but the vents').
const TIER1: Array[StringName] = [
	LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SHOOTER, LevelTable.SUPPORT, LevelTable.JUMPER, LevelTable.KAMIKAZE,
]
## The six of tier 2.
const ALL: Array[StringName] = [Tiers.SHOCK, Tiers.WELDER, Tiers.LOADER, Tiers.FIXER, Tiers.FUSED, Tiers.INSPECTOR]
## A fused at a wall: this far off it, tried every WALL_STEP along it.
const WALL_OFF := 1.0
const WALL_STEP := 1.0
## The last room's floor spot keeps this off the hero's way in.
const FLOOR_FROM_SPAWN := 1.0


## The tier's fighting rooms from `room` (its number, from 1) on to the
## Brigade that meet tier 2's roles: none on the vents; after a fork ahead
## none either when the vents will be at its door (`vent_offer`: the worst
## path still possible), else those of the plan.
static func rooms_left(plan: TierPlan, room: int, path: StringName, vent_offer: bool) -> int:
	if plan == null:
		return 0
	var fork := -1
	for after in plan.forks():
		if after >= room:
			fork = after
			break
	var count := 0
	for number in range(room, plan.size() + 1):
		var type := plan.type_of(number)
		if type == TierPlan.BOSS:
			break
		if not TierPlan.FIGHTING.has(type):
			continue
		var past_fork := fork >= 0 and number > fork
		if past_fork and vent_offer:
			continue
		if not past_fork and path == TierPlan.VENT:
			continue
		count += 1
	return count


## The roles assigned to the fighting room `ordinal` (from 1) with `left`
## fighting rooms of tier 2 before the Brigade (this one counted): the first
## unmet of ORDER that may come here, ceil(unmet / left) of them (the critic:
## spread evenly - one a room while the rooms are enough; the last room takes
## all). `fused_here`: the room has a machine's spot for the fused; without it
## he waits for a later room while he may.
static func assign(met: Dictionary, ordinal: int, left: int, fused_here: bool) -> Array[StringName]:
	var mix := mix_on()
	var unmet: Array[StringName] = []
	for role in MIX_ORDER if mix else ORDER:
		if not met.has(role):
			unmet.append(role)
	var out: Array[StringName] = []
	if unmet.is_empty():
		return out
	var wanted := ceili(float(unmet.size()) / float(maxi(left, 1)))
	var from := MIX_FROM if mix else FROM_ROOM
	# §8яв.2б.1: the last room before the Brigade takes them all, its number or not.
	var may: Array[StringName] = unmet.filter(func(role: StringName) -> bool: return ordinal >= int(from[role]) or (mix and left <= 1))
	# The fused waits for a room with a machine's spot while the others can fill
	# this one (§8яв.2б.1 since §8як.9's healer: a wall will do - he never waits).
	if not mix and not fused_here and left > 1 and may.has(Tiers.FUSED) and may.size() > wanted:
		may.erase(Tiers.FUSED)
	for role in may:
		if out.size() >= wanted:
			break
		out.append(role)
	return out


## The elite's role of a fighting room of tier 2: one already met (an elite
## never brings a role in): the shock-worker, the welder, the loader in the
## second half, the fixer.
static func elite_role(second_half: bool, met: Dictionary, rng: RandomNumberGenerator, elite_room: bool = false) -> StringName:
	# §8яв.2б.1: the second half's elite room - a welder or a loader.
	if mix_on() and second_half and elite_room:
		var late: Array[StringName] = LATE_ELITES.filter(func(role: StringName) -> bool: return met.has(role))
		if not late.is_empty():
			return late[rng.randi_range(0, late.size() - 1)]
	var roles: Array[StringName] = [Tiers.SHOCK]
	for role: StringName in [Tiers.WELDER, Tiers.LOADER, Tiers.FIXER]:
		if met.has(role) and (role != Tiers.LOADER or second_half):
			roles.append(role)
	return roles[rng.randi_range(0, roles.size() - 1)]


## Tier 1's roles of `rows` swapped for tier 2's, in place: a wave's creeps
## ×t2/shock_per_slot shock-workers (half up, one at least), the others one
## for one (an elite of tier 1's role too: the stand-in's brigadier a loader).
static func swap(rows: Array) -> Array:
	var per_slot := maxf(Tiers.tuned(&"t2/shock_per_slot"), 0.0)
	for wave: Array in rows:
		var creeps := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == LevelTable.CREEP and not enemy.get("elite", false))
		var keep := maxi(roundi(float(creeps.size()) * per_slot), 1) if not creeps.is_empty() else 0
		while creeps.size() > keep:
			wave.erase(creeps.pop_back())
		for enemy: Dictionary in wave:
			var role: StringName = enemy["role"]
			if SWAPS.has(role):
				enemy["role"] = SWAPS[role]
			# The inspector is never an elite (§8яв.2): the healer's elite a shock-worker.
			if enemy.get("elite", false) and enemy["role"] == Tiers.INSPECTOR:
				enemy["role"] = Tiers.SHOCK
	return rows


## The waves of a fighting room of tier 2 (not the vents'): `rows` of
## TierPlan.waves_of swapped (swap), an inspector's slot in a fight's second
## wave from room FROM_ROOM's on (t2/inspector_fights), every role the run
## has not met and this room has not been assigned a shock-worker, one
## inspector at most, the assigned roles (but the fused) put in.
static func compose(rows: Array, type: StringName, ordinal: int, met: Dictionary, assigned: Array[StringName]) -> Array:
	swap(rows)
	if type == TierPlan.FIGHT and rows.size() >= 2 and ordinal >= int(FROM_ROOM[Tiers.INSPECTOR]) and Tiers.tuned(&"t2/inspector_fights") >= 0.5:
		(rows[1] as Array).push_front({"role": Tiers.INSPECTOR, "elite": false})
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role: StringName = enemy["role"]
			if enemy.get("elite", false):
				continue
			if role != Tiers.SHOCK and not met.has(role) and not assigned.has(role):
				enemy["role"] = Tiers.SHOCK
	one_inspector(rows)
	put_in(rows, assigned.filter(func(role: StringName) -> bool: return role != Tiers.FUSED and role != Tiers.FIXER))
	return rows


## True with §8яв.2б.1's mix (`t2/mix` 1, task 30.12).
static func mix_on() -> bool:
	return Tiers.tuned(&"t2/mix") >= 0.5


## Rules §8яв.2б.1 (task 30.12): the waves of a fighting room of tier 2 (not the
## vents') at its `ordinal` - `rows` of TierPlan.waves_of swapped (swap); a
## role the run has not met and this room was not `assigned` a shock-worker
## (one new a room); every role met or assigned on: the inspector one in each
## wave from t2/inspector_from, the welder and the loader each in the room (the
## second wave first, put_in); `fixers` in the second wave and `fused` fewer in
## the first (they stand from it), each in a shock-worker's place; then (from
## t2/shock_share_from) the shock-workers no more than t2/shock_share of all (the fused counted) - the
## rest FILLERS in turn, the most crowded wave first. The room's count stays.
static func compose_mix(rows: Array, ordinal: int, met: Dictionary, assigned: Array[StringName], fixers: int, fused: int) -> Array:
	swap(rows)
	if rows.is_empty():
		return rows
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role: StringName = enemy["role"]
			if not enemy.get("elite", false) and role != Tiers.SHOCK and not met.has(role) and not assigned.has(role):
				enemy["role"] = Tiers.SHOCK
	var here := met.duplicate()
	for role in assigned:
		here[role] = true
	if here.has(Tiers.INSPECTOR) and (ordinal >= roundi(Tiers.tuned(&"t2/inspector_from")) or assigned.has(Tiers.INSPECTOR)):
		for wave: Array in rows:
			if not wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == Tiers.INSPECTOR):
				_in_shock_place(wave, Tiers.INSPECTOR)
	one_inspector(rows)
	put_in(rows, FILLERS.filter(func(role: StringName) -> bool: return here.has(role)))
	var second: Array = rows[mini(1, rows.size() - 1)]
	for i in fixers:
		_in_shock_place(second, Tiers.FIXER)
	for i in fused:
		var first: Array = rows[0]
		for index in first.size():
			if first[index]["role"] == Tiers.SHOCK and not first[index].get("elite", false):
				first.remove_at(index)
				break
	if ordinal >= roundi(Tiers.tuned(&"t2/shock_share_from")):
		share_shock(rows, fused, FILLERS.filter(func(role: StringName) -> bool: return here.has(role)))
	return rows


## §8яв.2б.1: the shock-workers of `rows` (and `extra` enemies beside them, the
## fused) no more than t2/shock_share of all: the plain ones past it become
## `fillers` in turn, from the wave with the most of them. An elite stays.
static func share_shock(rows: Array, extra: int, fillers: Array[StringName]) -> void:
	if fillers.is_empty():
		return
	var total := extra
	var shocks := 0
	for wave: Array in rows:
		total += wave.size()
		for enemy: Dictionary in wave:
			if enemy["role"] == Tiers.SHOCK:
				shocks += 1
	var cap := floori(float(total) * clampf(Tiers.tuned(&"t2/shock_share"), 0.0, 1.0))
	var turn := 0
	while shocks > cap:
		var best: Array = []
		var most := 0
		for wave: Array in rows:
			var plain := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Tiers.SHOCK and not enemy.get("elite", false)).size()
			if plain > most:
				most = plain
				best = wave
		if most == 0:
			return
		_in_shock_place(best, fillers[turn % fillers.size()])
		turn += 1
		shocks -= 1


## `role` in the place of a plain shock-worker of `wave`; with none, one more.
static func _in_shock_place(wave: Array, role: StringName) -> void:
	for enemy: Dictionary in wave:
		if enemy["role"] == Tiers.SHOCK and not enemy.get("elite", false):
			enemy["role"] = role
			return
	wave.append({"role": role, "elite": false})


## §8яв.1 with §8як.17 (the lead by the author's share: its mark does not
## stack): one inspector a wave - the first of each kept, the others
## shock-workers (one a room before).
static func one_inspector(rows: Array) -> void:
	for wave: Array in rows:
		var inspectors := 0
		for enemy: Dictionary in wave:
			if enemy["role"] == Tiers.INSPECTOR and not enemy.get("elite", false):
				inspectors += 1
				if inspectors > 1:
					enemy["role"] = Tiers.SHOCK


## The assigned roles not in the waves yet, each in a shock-worker's place -
## the second wave first, then the later ones, then the first; round again
## (two a wave) when they are more than the waves.
static func put_in(rows: Array, roles: Array) -> void:
	if rows.is_empty():
		return
	var order: Array[int] = []
	for index in range(1, rows.size()):
		order.append(index)
	order.append(0)
	var turn := 0
	for role: StringName in roles:
		if has_role(rows, role):
			continue
		var wave: Array = rows[order[turn % order.size()]]
		turn += 1
		var replaced := false
		for enemy: Dictionary in wave:
			if enemy["role"] == Tiers.SHOCK and not enemy.get("elite", false):
				enemy["role"] = role
				replaced = true
				break
		if not replaced:
			wave.append({"role": role, "elite": false})


static func has_role(rows: Array, role: StringName) -> bool:
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role:
				return true
	return false


## The roles of `rows` (and the fused and fixers beside them).
static func roles_of(rows: Array) -> Dictionary:
	var out := {}
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			out[enemy["role"]] = true
	return out


## The last fighting room before the Brigade with an assigned fused and no
## spot at a machine or a wall (the lead): any free floor - as the room's
## spawns are checked (RoomLayout.is_free, off the machines), not on the
## hero's way in; up to `count`, apart.
static func floor_spots(layout: RoomLayout, count: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	if count <= 0 or layout == null:
		return out
	var room := layout.bounds().grow(-WALL_OFF)
	var candidates: Array[Vector2] = []
	var x := room.position.x
	while x <= room.end.x:
		var z := room.position.y
		while z <= room.end.y:
			candidates.append(Vector2(x, z))
			z += WALL_STEP
		x += WALL_STEP
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = kept
	for at in candidates:
		if out.size() >= count:
			break
		if not layout.is_free(at, Workshops.FUSED_CLEAR) or layout.on_machine(at, Workshops.FUSED_CLEAR):
			continue
		if at.distance_to(layout.player_spawn) < FLOOR_FROM_SPAWN:
			continue
		var apart := true
		for taken in out:
			apart = apart and taken.distance_to(at) >= Workshops.FUSED_APART
		if apart:
			out.append(at)
	return out


## Up to `count` spots for the fused at the room's walls (§8т.2: no machine's
## spot; §8як.9: the nearest the room's middle first): WALL_OFF in from them,
## free floor off the machines, the hero's way in and the doors (Workshops'
## rules), apart.
static func wall_spots(layout: RoomLayout, count: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	if count <= 0 or layout == null:
		return out
	var room := layout.bounds().grow(-WALL_OFF)
	var candidates: Array[Vector2] = []
	var x := room.position.x
	while x <= room.end.x:
		candidates.append(Vector2(x, room.position.y))
		candidates.append(Vector2(x, room.end.y))
		x += WALL_STEP
	var z := room.position.y + WALL_STEP
	while z < room.end.y:
		candidates.append(Vector2(room.position.x, z))
		candidates.append(Vector2(room.end.x, z))
		z += WALL_STEP
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = kept
	# §8як.9: the nearest the room's middle first (by whole metres; the draw within).
	var middle := layout.bounds().get_center()
	var order: Array[int] = []
	for i in candidates.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var da := roundi(candidates[a].distance_to(middle))
		var db := roundi(candidates[b].distance_to(middle))
		return da < db or (da == db and a < b))
	for index in order:
		var at := candidates[index]
		if out.size() >= count:
			break
		if not Workshops._fused_fits(layout, at):
			continue
		var apart := true
		for taken in out:
			apart = apart and taken.distance_to(at) >= Workshops.FUSED_APART
		if apart:
			out.append(at)
	return out
