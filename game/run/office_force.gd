## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - the rows the tier's tables and tier 2's workers made (Workforce), their
## roles swapped for tier 3's:
## - creep, shock-worker -> «Отдел» (Department), a wave's clerks a whole number
##   of threes (rounded, three at least);
## - shooter, welder -> the typist; brute, loader -> the Nomenklatura man;
##   healer, inspector -> the copier; jumper -> the courier; kamikaze, fixer,
##   fused -> the shredder (§8ях.3's slots);
## - the first meetings by the fighting room (the plan's S10; one new role a
##   room): from 1 «Отдел» and the typist, from 2 the courier, from 3 the
##   shredder, from the second half (the chief's room shows them) the
##   Nomenklatura man and the copier; a role not met yet is «Отдел»;
## - an elite only the typist, the shredder, the Nomenklatura man (§8ях.3; their
##   traits §8ях.11а), any other elite slot a typist;
## - in a room: one Nomenklatura man, one copier, two couriers, two shredders at
##   most, shredders and the Nomenklatura man `t3/red_max` together; the
##   Nomenklatura man only on open floor (`OPEN_FLOOR` 10 x 8 m, no corridor - the
##   author's 70.1), the courier only where he has a ring (no corridor);
## - the bundles (the lead's 71): the copier behind a heavy one (in its wave),
##   the courier with a typist, the shredder with a three of «Отдел»;
## - «Архив» (TierPlan.FLATS): the typists and the couriers - a three of every
##   six clerks a typist and a courier.
## «Пневмопочта» (TierPlan.VENT) keeps tier 2's workers (the director does not call this).
class_name OfficeForce
extends RefCounted

const SIZE := 3
## §8ях.3: «Отдел»'s threes in a wave at most (the lead's polish of 71).
const TUNING: Dictionary[StringName, float] = {&"t3/dept_alive": 2.0}
## Tier 3's roles (their scripts' ROLE; literals here: no script of an enemy loaded by the director's part).
const DEPARTMENT := &"department"
const TYPIST := &"typist"
const NOMENKLATURA := &"nomenklatura"
const COPIER := &"copier"
const COURIER := &"courier"
const SHREDDER := &"shredder"
const ROLES: Array[StringName] = [DEPARTMENT, TYPIST, NOMENKLATURA, COPIER, COURIER, SHREDDER]
## The open floor the Nomenklatura man needs (§8ях.3), metres.
const OPEN_FLOOR := Vector2(10.0, 8.0)
const SWAPS: Dictionary[StringName, StringName] = {
	&"creep": DEPARTMENT, &"shock": DEPARTMENT,
	&"shooter": TYPIST, &"welder": TYPIST,
	&"brute": NOMENKLATURA, &"loader": NOMENKLATURA,
	&"support": COPIER, &"inspector": COPIER,
	&"jumper": COURIER,
	&"kamikaze": SHREDDER, &"fixer": SHREDDER, &"fused": SHREDDER,
}
## The fighting room from which a role comes (the plan's S10); SECOND - the second half.
const SECOND := 99
const FROM_ROOM: Dictionary[StringName, int] = {
	&"department": 1, TYPIST: 1, &"courier": 2, &"shredder": 3, &"nomenklatura": SECOND, &"copier": SECOND,
}
## §8ях.3: an elite only of these three (each its own trait, §8ях.11а).
const ELITES: Array[StringName] = [TYPIST, SHREDDER, NOMENKLATURA]
const MOST: Dictionary[StringName, int] = {&"nomenklatura": 1, &"copier": 1, &"courier": 2, &"shredder": 2}


## True when `role` may come in fighting room `ordinal` (`second_half` of the tier).
static func allowed(role: StringName, ordinal: int, second_half: bool) -> bool:
	var from := int(FROM_ROOM.get(role, 1))
	return second_half if from == SECOND else ordinal >= from


## True when the Nomenklatura man fits `layout`: open floor, no corridor.
static func open_floor(layout: RoomLayout) -> bool:
	if layout == null:
		return true
	if String(layout.id).contains("corridor"):
		return false
	var size := layout.size
	return maxf(size.x, size.y) >= OPEN_FLOOR.x and minf(size.x, size.y) >= OPEN_FLOOR.y


## True when the courier has a ring to run (no corridor).
static func ring(layout: RoomLayout) -> bool:
	return layout == null or not String(layout.id).contains("corridor")


## `rows` of a tier 3 room with tier 3's roles (in place, also returned).
static func compose(rows: Array, ordinal: int, second_half: bool, path: StringName, layout: RoomLayout) -> Array:
	var counts: Dictionary[StringName, int] = {}
	var red_max := roundi(Tiers.knob("red_max", 3))
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			enemy["role"] = _role_for(enemy, ordinal, second_half, layout, counts, red_max)
	if path == TierPlan.FLATS:
		for wave: Array in rows:
			_archive(wave, ordinal, second_half, layout, counts)
	_bundle(rows)
	for wave: Array in rows:
		_threes(wave)
	return rows


static func _role_for(enemy: Dictionary, ordinal: int, second_half: bool, layout: RoomLayout, counts: Dictionary[StringName, int], red_max: int) -> StringName:
	var role: StringName = SWAPS.get(enemy["role"], enemy["role"])
	if role == NOMENKLATURA and not open_floor(layout):
		role = SHREDDER
	if role == COURIER and not ring(layout):
		role = TYPIST
	if not allowed(role, ordinal, second_half):
		role = DEPARTMENT
	var red: int = counts.get(SHREDDER, 0) + counts.get(NOMENKLATURA, 0)
	var red_role := role == SHREDDER or role == NOMENKLATURA
	if MOST.has(role) and (counts.get(role, 0) >= MOST[role] or (red_role and red >= red_max)):
		role = DEPARTMENT
	if bool(enemy.get("elite", false)) and not ELITES.has(role):
		role = TYPIST
	counts[role] = counts.get(role, 0) + 1
	return role


## «Архив»: a three of every six clerks of a wave - a typist and a courier (a
## typist where the courier may not come).
static func _archive(wave: Array, ordinal: int, second_half: bool, layout: RoomLayout, counts: Dictionary[StringName, int]) -> void:
	var clerks := _of(wave, DEPARTMENT)
	var swaps := clerks.size() / (SIZE * 2)
	for index in swaps:
		for remove in SIZE:
			wave.erase(clerks.pop_back())
		wave.append({"role": TYPIST, "elite": false})
		var courier: bool = allowed(COURIER, ordinal, second_half) and ring(layout) and counts.get(COURIER, 0) < MOST[COURIER]
		wave.append({"role": COURIER if courier else TYPIST, "elite": false})
		if courier:
			counts[COURIER] = counts.get(COURIER, 0) + 1


## The lead's bundles: the copier in the heavy one's wave; a typist in every
## courier's wave; a three of «Отдел» in every shredder's wave.
static func _bundle(rows: Array) -> void:
	var heavy_wave := -1
	for index in rows.size():
		if not _of(rows[index], NOMENKLATURA).is_empty():
			heavy_wave = index
			break
	if heavy_wave >= 0:
		for index in rows.size():
			if index == heavy_wave:
				continue
			for copier in _of(rows[index], COPIER):
				(rows[index] as Array).erase(copier)
				(rows[heavy_wave] as Array).append(copier)
	for wave: Array in rows:
		if not _of(wave, COURIER).is_empty() and _of(wave, TYPIST).is_empty():
			var clerks := _of(wave, DEPARTMENT)
			if not clerks.is_empty():
				clerks[0]["role"] = TYPIST
			else:
				wave.append({"role": TYPIST, "elite": false})
		if not _of(wave, SHREDDER).is_empty():
			while _of(wave, DEPARTMENT).size() < SIZE:
				wave.append({"role": DEPARTMENT, "elite": false})


## A wave's clerks a whole number of threes (an elite clerk one of them): rounded
## to the nearest, three at least, no more than `t3/dept_alive` threes.
static func _threes(wave: Array) -> void:
	var clerks := _of(wave, DEPARTMENT)
	var elites := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == DEPARTMENT and enemy.get("elite", false)).size()
	var all := clerks.size() + elites
	if all == 0:
		return
	var most := maxi(roundi(Tuning.f(&"t3/dept_alive", TUNING[&"t3/dept_alive"])), 1) * SIZE
	var wanted := mini(maxi(roundi(float(all) / float(SIZE)), 1) * SIZE, most)
	while clerks.size() + elites > wanted and not clerks.is_empty():
		wave.erase(clerks.pop_back())
	while clerks.size() + elites < wanted:
		var clerk := {"role": DEPARTMENT, "elite": false}
		wave.append(clerk)
		clerks.append(clerk)


static func _of(wave: Array, role: StringName) -> Array:
	return wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == role and not enemy.get("elite", false))


## The roles of `rows` (the met ones of the run).
static func roles_of(rows: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if not out.has(enemy["role"]):
				out.append(enemy["role"])
	return out
