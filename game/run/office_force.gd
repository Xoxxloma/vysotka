## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - the rows the tier's tables and tier 2's workers made (Workforce), their
## roles swapped for tier 3's:
## - creep, shock-worker -> «Отдел» (Department), a wave's clerks a whole number
##   of threes (rounded, three at least);
## - shooter, welder -> the typist; brute, loader -> the Nomenklatura man;
##   healer, inspector -> the copier; jumper -> the courier; kamikaze, fixer,
##   fused -> the shredder (§8ях.3's slots);
## - «Отдел» half the clerks' slots (task 73.2, the author: «очень странный
##   баланс врагов, сильных я вообще увидел только перед боссом»): `t3/dept_share`
##   of a wave's creep and shock-worker slots stay clerks (rounded to threes), the
##   rest are drawn from the mix (MIX: the typist 1, the shredder 1, the courier 1,
##   the Nomenklatura man 2 - task 73.2б, the author: «понизить их количество и
##   поднять номенклатурщиков») within the limits below;
## - the typists a wave `t3/typist_max` 6 at most, in the typists' room
##   `t3/typist_room_max` 10 (the author: «30 машинисток в орде это очень много -
##   невозможно будет увернуться»; «Аврал» doubles a wave after: 12 and 20); and
##   alive at once `t3/typist_alive_max` 6, in the typists' room and «Аврал»
##   `t3/typist_alive_room` 10 - the waves' gate (waves/typist_gate.gd, 73.2в);
## - a role refused (not met yet, a room's limit, no open floor, no ring) is drawn
##   from the mix the same way (the critic's t71: every refusal had turned into
##   «Отдел»); nothing in the mix fits - «Отдел», whole threes (73.2б: not a typist);
## - the typists' room (the author: «в некоторых комнатах их прям МНОГО ... я бы и
##   иногда такое количество врагов делал»): from fighting room 2, one room in
##   about 1 / `t3/typist_room`, `t3/typist_room_dept` of the clerks' slots stay
##   clerks and every slot freed is a typist;
## - the first meetings by the fighting room (task 73.2: «Шредеры, Номенклатурщики
##   и Курьеры с первых комнат»): from 1 «Отдел» and the typist, from 2 the
##   shredder, the courier and one Nomenklatura man, from 3 the copier and three
##   Nomenklatura men a room (73.2б);
## - an elite only the typist, the shredder, the Nomenklatura man (§8ях.3; their
##   traits §8ях.11а), any other elite slot a typist;
## - in a room: three Nomenklatura men (one in room 2; 73.2б), one copier, two couriers, two shredders at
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
## §8ях.3: «Отдел»'s threes in a wave at most (the lead's polish of 71); task
## 73.2: the share of the clerks' slots that stay «Отдел», the typists' room's
## chance and its clerks' share.
const TUNING: Dictionary[StringName, float] = {
	&"t3/dept_alive": 2.0,
	&"t3/dept_share": 0.5,
	&"t3/typist_room": 0.22,
	&"t3/typist_room_dept": 0.25,
	&"t3/typist_max": 6.0,
	&"t3/typist_room_max": 10.0,
	&"t3/typist_alive_max": 6.0,
	&"t3/typist_alive_room": 10.0,
}
## Task 73.2в: the room composed last is the typists' room (TypistGate's cap,
## `t3/typist_alive_room`; compose() runs as each fighting room of tier 3 begins).
static var crowd_room: bool = false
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
## The fighting room from which a role comes (task 73.2; the plan's S10 had the
## shredder from 3, the Nomenklatura man and the copier the second half).
const FROM_ROOM: Dictionary[StringName, int] = {
	&"department": 1, TYPIST: 1, &"courier": 2, &"shredder": 2, &"nomenklatura": 2, &"copier": 3,
}
## Task 73.2: what a freed or refused slot is drawn from, by weight.
const MIX: Dictionary[StringName, float] = {TYPIST: 1.0, SHREDDER: 1.0, COURIER: 1.0, NOMENKLATURA: 2.0}
## The typists' room not before this fighting room (room 1 meets them first).
const TYPIST_ROOM_FROM := 2
## The marks of a slot while it is composed (never left in a row).
const FREED := &"freed"
## §8ях.3: an elite only of these three (each its own trait, §8ях.11а).
const ELITES: Array[StringName] = [TYPIST, SHREDDER, NOMENKLATURA]
const MOST: Dictionary[StringName, int] = {&"nomenklatura": 3, &"copier": 1, &"courier": 2, &"shredder": 2}
## Task 73.2б: the Nomenklatura men in the room he is met first (room 2) - one; from room 3 MOST's three.
const NOMENKLATURA_FIRST := 1


## True when `role` may come in fighting room `ordinal` (`_second_half` kept for the callers: no rule of it now).
static func allowed(role: StringName, ordinal: int, _second_half: bool) -> bool:
	return ordinal >= int(FROM_ROOM.get(role, 1))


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


## `rows` of a tier 3 room with tier 3's roles (in place, also returned). `draw_seed`:
## the room's draw (the typists' room, the mix); -1 - from the rows themselves
## (the run's draws made them).
static func compose(rows: Array, ordinal: int, second_half: bool, path: StringName, layout: RoomLayout, draw_seed: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = draw_seed if draw_seed >= 0 else hash([rows, ordinal, path, String(layout.id) if layout != null else ""])
	var crowd := typist_room(ordinal, rng)
	crowd_room = crowd
	var share := knob(&"t3/typist_room_dept" if crowd else &"t3/dept_share")
	var room := Composing.new(ordinal, second_half, layout, roundi(Tiers.knob("red_max", 3)), crowd, rng)
	room.typist_max = roundi(knob(&"t3/typist_room_max" if crowd else &"t3/typist_max"))
	for wave: Array in rows:
		_free_slots(wave, share)
		room.wave_typists = 0
		for enemy: Dictionary in wave:
			enemy["role"] = _role_for(enemy, room)
			if enemy["role"] == TYPIST:
				room.wave_typists += 1
	if path == TierPlan.FLATS:
		for wave: Array in rows:
			_archive(wave, room)
	_bundle(rows)
	for wave: Array in rows:
		_threes(wave)
	return rows


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True when this room is the typists' room (from room TYPIST_ROOM_FROM, `t3/typist_room` of them).
static func typist_room(ordinal: int, rng: RandomNumberGenerator) -> bool:
	var roll := rng.randf()
	return ordinal >= TYPIST_ROOM_FROM and roll < knob(&"t3/typist_room")


## What one room's composing knows: where it is, what it has given out.
class Composing:
	var ordinal: int
	var second_half: bool
	var layout: RoomLayout
	var red_max: int
	var crowd: bool
	## The typists of a wave at most, and of the wave being composed.
	var typist_max: int = 6
	var wave_typists: int = 0
	var rng: RandomNumberGenerator
	var counts: Dictionary[StringName, int] = {}

	func _init(p_ordinal: int, p_second_half: bool, p_layout: RoomLayout, p_red_max: int, p_crowd: bool, p_rng: RandomNumberGenerator) -> void:
		ordinal = p_ordinal
		second_half = p_second_half
		layout = p_layout
		red_max = p_red_max
		crowd = p_crowd
		rng = p_rng


## A wave's clerks' slots (creep, shock-worker; not an elite's): `share` of them
## stay «Отдел», whole threes (rounded), the rest FREED.
static func _free_slots(wave: Array, share: float) -> void:
	var slots: Array = wave.filter(func(enemy: Dictionary) -> bool: return SWAPS.get(enemy["role"], enemy["role"]) == DEPARTMENT and not enemy.get("elite", false))
	var keep := mini(roundi(float(slots.size()) * share / float(SIZE)) * SIZE, slots.size())
	for index in range(keep, slots.size()):
		slots[index]["role"] = FREED


static func _role_for(enemy: Dictionary, room: Composing) -> StringName:
	var role: StringName = SWAPS.get(enemy["role"], enemy["role"])
	var elite := bool(enemy.get("elite", false))
	if elite and not ELITES.has(role):
		role = TYPIST if fits(TYPIST, room) else _draw(room, true)
	elif role == FREED or (role != DEPARTMENT and not fits(role, room)):
		role = _draw(room, elite)
	room.counts[role] = room.counts.get(role, 0) + 1
	return role


## True when one more `role` may come in `room`: met by now, its floor, its limits.
static func fits(role: StringName, room: Composing) -> bool:
	if not allowed(role, room.ordinal, room.second_half):
		return false
	if role == NOMENKLATURA and not open_floor(room.layout):
		return false
	if role == COURIER and not ring(room.layout):
		return false
	if MOST.has(role) and room.counts.get(role, 0) >= most(role, room.ordinal):
		return false
	if role == TYPIST and room.wave_typists >= room.typist_max:
		return false
	var red: int = room.counts.get(SHREDDER, 0) + room.counts.get(NOMENKLATURA, 0)
	return not ((role == SHREDDER or role == NOMENKLATURA) and red >= room.red_max)


## How many of `role` a room `ordinal` may have.
static func most(role: StringName, ordinal: int) -> int:
	if role == NOMENKLATURA and ordinal <= int(FROM_ROOM[NOMENKLATURA]):
		return NOMENKLATURA_FIRST
	return MOST.get(role, 1 << 20)


## A role from MIX by weight among those that fit (an elite's: of ELITES; on
## every path, «Архив» too - the lead's 73.2); the typists' room - a typist while
## its wave has room for one. None fits - «Отдел» (73.2б; an elite's slot - a
## typist over the limit: an elite is never a clerk, §8ях.3).
static func _draw(room: Composing, elite: bool) -> StringName:
	if room.crowd and fits(TYPIST, room):
		return TYPIST
	var pool: Array[StringName] = []
	var total := 0.0
	for role: StringName in MIX:
		if fits(role, room) and (not elite or ELITES.has(role)):
			pool.append(role)
			total += MIX[role]
	if pool.is_empty():
		return TYPIST if elite else DEPARTMENT
	var roll := room.rng.randf() * total
	for role in pool:
		roll -= MIX[role]
		if roll < 0.0:
			return role
	return pool.back()


## «Архив»: a three of every six clerks of a wave - a typist and a courier (a
## typist where the courier may not come); none where the wave has its typists
## (`t3/typist_max`).
static func _archive(wave: Array, room: Composing) -> void:
	var clerks := _of(wave, DEPARTMENT)
	var swaps := clerks.size() / (SIZE * 2)
	var typists := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == TYPIST).size()
	for index in swaps:
		var courier: bool = allowed(COURIER, room.ordinal, room.second_half) and ring(room.layout) and room.counts.get(COURIER, 0) < MOST[COURIER]
		var needed := 1 if courier else 2
		if typists + needed > room.typist_max:
			return
		for remove in SIZE:
			wave.erase(clerks.pop_back())
		wave.append({"role": TYPIST, "elite": false})
		wave.append({"role": COURIER if courier else TYPIST, "elite": false})
		typists += needed
		if courier:
			room.counts[COURIER] = room.counts.get(COURIER, 0) + 1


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
	var most := maxi(roundi(knob(&"t3/dept_alive")), 1) * SIZE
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
