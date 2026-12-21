## Task 105.5 (the critic's plan .logs/critic/t105/plan.md §2.2-2.3; docs/tasks/84_tier4_palace.md
## 84.1, task 103): tier 4's waves on «Театр» and «Парадные» - the rows the tier's tables and
## tier 2's workers made (Workforce), their roles given out anew for the palace, as OfficeForce
## does for tier 3 (TierForce asks it; «Изнанка» keeps the institution's residents):
## - the corps de ballet `t4/corps_share` 0.4 of the room's ordinary slots (one at least),
##   set one by one into the wave with most free slots, no more than `t4/corps_max` 9 a wave;
## - the violinists `t4/violin_share` 0.2, one a wave in turn, no more than `t4/violin_max` 4
##   a wave;
## - the rest the specials - the piano, the trumpeter, the ballerina - drawn by their weights
##   `t4/mix_*`; a room's first draws go to the kinds it has not got yet until it has
##   `t4/kinds_min` 3 of them; no more than `t4/piano_max` 2 pianos (one in room 2, where he
##   is met; open floor 8 x 8 m, no corridor), `t4/trumpet_max` 4 trumpeters,
##   `t4/ballerina_max` 4 ballerinas; a slot no special fits - the corps (no more than
##   `t4/corps_max` a wave), past that a violinist while the wave has room, else the corps;
## - «Колокол» (three singers) from fighting room `t4/bell_from` 3, one three in a room, in
##   its second wave, on open floor 10 x 10 m (no corridor), in `t4/bell_room` 0.7 of such
##   rooms - in place of three of the wave's ordinary slots, the corps first;
## - the first meetings: the corps, the violinist, the trumpeter, the ballerina from room 1,
##   the piano from room 2, «Колокол» from room 3;
## - an elite only the violinist, the trumpeter, the piano (the piano in the tier's second
##   half on open floor): its slot's role when it is one of them and fits, else one of them
##   drawn (the violinist last); the corps, the ballerina and the singers never;
## - the rehearsal hall (REHEARSAL, docs/levels/tier4.md §1.9): the corps' share and the
##   ballerina's weight `t4/rehearsal` 2 times.
## A role whose slice is not in the game yet (LIVE) comes as the corps (the plan: «роль,
## которой ещё нет в коде, заменяется Кордебалетом»); an elite one as the institution's elite
## of its kind (STAND_INS_ELITE: an elite room keeps its elite) - each slice of 105.6-105.10
## adds its role to LIVE.
class_name PalaceForce
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"t4/corps_share": 0.4,
	&"t4/corps_max": 9.0,
	&"t4/violin_share": 0.2,
	&"t4/violin_max": 4.0,
	&"t4/piano_max": 2.0,
	&"t4/trumpet_max": 4.0,
	&"t4/ballerina_max": 4.0,
	&"t4/mix_piano": 1.2,
	&"t4/mix_trumpet": 1.0,
	&"t4/mix_ballerina": 1.0,
	&"t4/kinds_min": 3.0,
	&"t4/bell_from": 3.0,
	## The rooms that may take «Колокол» (from t4/bell_from, its floor) that do: the plan's
	## mean of ~2 singers a fight (§2.3), the lead's number (105.5), not the plan's.
	&"t4/bell_room": 0.7,
	&"t4/rehearsal": 2.0,
}
## Tier 4's roles (their scripts' ROLE; literals here: no enemy's script loaded by the director's part).
const CORPS := &"corps_ballet"
const VIOLIN := &"violinist"
const PIANO := &"piano"
const TRUMPET := &"trumpeter"
const BALLERINA := &"ballerina"
const BELL := &"bell_singer"
const ROLES: Array[StringName] = [CORPS, VIOLIN, PIANO, TRUMPET, BALLERINA, BELL]
## The roles in the game now (their slices: 105.5 the corps; 105.6 the piano, 105.7 the
## trumpeter, 105.8 the ballerina, 105.9 «Колокол», 105.10 the violinist add theirs).
const LIVE: Array[StringName] = [CORPS, BALLERINA, BELL, VIOLIN, PIANO, TRUMPET]
## What an elite of a role not in the game yet comes as: the institution's elite of its kind.
const STAND_INS_ELITE: Dictionary[StringName, StringName] = {
	VIOLIN: &"typist", TRUMPET: &"shredder", PIANO: &"nomenklatura",
}
## «Колокол»'s three singers.
const TRIO := 3
## The open floor the piano needs (the plan §2.3) and «Колокол» (task 103), metres.
const PIANO_FLOOR := Vector2(8.0, 8.0)
const BELL_FLOOR := Vector2(10.0, 10.0)
## The rehearsal hall's form (tier4.md §1.9; its room comes with 105.14).
const REHEARSAL_FORM := &"rehearsal_hall"
## The roles of tiers 1-3 an elite's slot reads as (its own role when it is one of ELITES).
const SWAPS: Dictionary[StringName, StringName] = {
	&"shooter": VIOLIN, &"welder": VIOLIN, &"typist": VIOLIN,
	&"brute": PIANO, &"loader": PIANO, &"nomenklatura": PIANO,
	&"kamikaze": TRUMPET, &"fixer": TRUMPET, &"fused": TRUMPET, &"shredder": TRUMPET,
	&"jumper": BALLERINA, &"courier": BALLERINA,
}
## The fighting room from which a role comes.
const FROM_ROOM: Dictionary[StringName, int] = {CORPS: 1, VIOLIN: 1, TRUMPET: 1, BALLERINA: 1, PIANO: 2}
## The specials and their weights' knobs.
const MIX: Dictionary[StringName, StringName] = {
	PIANO: &"t4/mix_piano", TRUMPET: &"t4/mix_trumpet", BALLERINA: &"t4/mix_ballerina",
}
## The most of a role in a room, by its knob.
const MOST: Dictionary[StringName, StringName] = {
	PIANO: &"t4/piano_max", TRUMPET: &"t4/trumpet_max", BALLERINA: &"t4/ballerina_max",
}
## The piano in the room he is met first (room 2) - one.
const PIANO_FIRST := 1
## An elite only of these three.
const ELITES: Array[StringName] = [VIOLIN, TRUMPET, PIANO]
## The room's kinds (room_kind()).
const PLAIN := &"plain"
const REHEARSAL := &"rehearsal"


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `rows` of a palace's room with tier 4's roles (in place, also returned). `draw_seed`: the
## room's draw; -1 - from the rows themselves (the run's draws made them).
static func compose(rows: Array, ordinal: int, second_half: bool, layout: RoomLayout, draw_seed: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = draw_seed if draw_seed >= 0 else hash([rows, ordinal, String(layout.id) if layout != null else ""])
	var room := Composing.new(ordinal, second_half, layout, room_kind(layout), rng)
	_give_out(rows, room)
	_bell(rows, room)
	for wave: Array in rows:
		_cap_corps(wave)
	return stand_in(rows, layout)


## The room's kind: the rehearsal hall's, else plain.
static func room_kind(layout: RoomLayout) -> StringName:
	return REHEARSAL if layout != null and RoomTemplates.form_of(layout.id) == REHEARSAL_FORM else PLAIN


## What one room's composing knows: where it is, what it has given out.
class Composing:
	var ordinal: int
	var second_half: bool
	var layout: RoomLayout
	var kind: StringName
	var rng: RandomNumberGenerator
	var counts: Dictionary[StringName, int] = {}
	## The violinists of the wave being composed.
	var wave_violins: int = 0

	func _init(p_ordinal: int, p_second_half: bool, p_layout: RoomLayout, p_kind: StringName, p_rng: RandomNumberGenerator) -> void:
		ordinal = p_ordinal
		second_half = p_second_half
		layout = p_layout
		kind = p_kind
		rng = p_rng

	func add(role: StringName) -> void:
		counts[role] = counts.get(role, 0) + 1


## True when `role` may come in fighting room `ordinal`.
static func allowed(role: StringName, ordinal: int) -> bool:
	if role == BELL:
		return ordinal >= roundi(knob(&"t4/bell_from"))
	return ordinal >= int(FROM_ROOM.get(role, 1))


## True when `layout` has open floor of `least` (both sides), no corridor; null - yes.
static func open_floor(layout: RoomLayout, least: Vector2) -> bool:
	if layout == null:
		return true
	if String(layout.id).contains("corridor"):
		return false
	var size := layout.size
	return maxf(size.x, size.y) >= maxf(least.x, least.y) and minf(size.x, size.y) >= minf(least.x, least.y)


## The room's roles by shares - the elites first, then the corps, the violinists, the specials.
static func _give_out(rows: Array, room: Composing) -> void:
	var by_wave: Array[Array] = []
	var total := 0
	for wave: Array in rows:
		var own: Array[Dictionary] = []
		for enemy: Dictionary in wave:
			if enemy.get("elite", false):
				enemy["role"] = _elite_role(SWAPS.get(enemy["role"], enemy["role"]), room)
				room.add(enemy["role"])
			else:
				enemy["role"] = &""
				own.append(enemy)
		total += own.size()
		by_wave.append(own)
	if total == 0:
		return
	var share := knob(&"t4/corps_share") * (knob(&"t4/rehearsal") if room.kind == REHEARSAL else 1.0)
	_lay_corps(by_wave, maxi(roundi(float(total) * clampf(share, 0.0, 1.0)), 1), room)
	_lay_violins(rows, by_wave, roundi(float(total) * knob(&"t4/violin_share")), room)
	for index in rows.size():
		room.wave_violins = _of(rows[index], VIOLIN).size()
		for enemy: Dictionary in by_wave[index]:
			if enemy["role"] == &"":
				enemy["role"] = _special(room, _of(rows[index], CORPS).size())
				room.add(enemy["role"])
				if enemy["role"] == VIOLIN:
					room.wave_violins += 1


## `count` of the corps one by one into the wave with most free slots, under the wave's cap.
static func _lay_corps(by_wave: Array[Array], count: int, room: Composing) -> void:
	for dancer in count:
		var best := -1
		var best_room := 0
		for index in by_wave.size():
			var open := _unset(by_wave[index]).size()
			var dancers := (by_wave[index] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == CORPS).size()
			if open > best_room and dancers < corps_max():
				best = index
				best_room = open
		if best < 0:
			return
		_unset(by_wave[best])[0]["role"] = CORPS
		room.add(CORPS)


## The corps a wave at most (`t4/corps_max`).
static func corps_max() -> int:
	return maxi(roundi(knob(&"t4/corps_max")), 1)


## The violinists a wave at most (`t4/violin_max`).
static func violin_max() -> int:
	return maxi(roundi(knob(&"t4/violin_max")), 0)


## `count` violinists one a wave in turn, no more than `t4/violin_max` a wave.
static func _lay_violins(rows: Array, by_wave: Array[Array], count: int, room: Composing) -> void:
	var placed := 0
	var progress := true
	while placed < count and progress:
		progress = false
		for index in by_wave.size():
			if placed >= count:
				return
			var open := _unset(by_wave[index])
			if open.is_empty() or _of(rows[index], VIOLIN).size() >= violin_max():
				continue
			open[0]["role"] = VIOLIN
			room.add(VIOLIN)
			placed += 1
			progress = true


static func _unset(slots: Array) -> Array:
	return slots.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == &"")


## An elite's role: `wanted` when it is one of ELITES and fits, else one of them drawn by the
## specials' weights, else a violinist (an elite is never the corps).
static func _elite_role(wanted: StringName, room: Composing) -> StringName:
	if ELITES.has(wanted) and (wanted == VIOLIN or fits(wanted, room, true)):
		return wanted
	var drawn := _draw(room, true)
	return drawn if drawn != &"" else VIOLIN


## A special for an ordinary slot; none fits - the corps while the wave holds fewer than
## `t4/corps_max` (`dancers`: the wave's now), else a violinist while the wave has room, else the corps.
static func _special(room: Composing, dancers: int) -> StringName:
	var drawn := _draw(room, false)
	if drawn != &"":
		return drawn
	if dancers < corps_max():
		return CORPS
	return VIOLIN if room.wave_violins < violin_max() else CORPS


## True when one more `role` may come in `room` (`elite`: as an elite): met by now, its
## floor, its limits.
static func fits(role: StringName, room: Composing, elite: bool = false) -> bool:
	if not allowed(role, room.ordinal):
		return false
	if role == PIANO and (not open_floor(room.layout, PIANO_FLOOR) or (elite and not room.second_half)):
		return false
	if MOST.has(role) and room.counts.get(role, 0) >= most(role, room.ordinal):
		return false
	return not (role == VIOLIN and room.wave_violins >= violin_max())


## How many of `role` a room `ordinal` may have.
static func most(role: StringName, ordinal: int) -> int:
	if role == PIANO and ordinal <= int(FROM_ROOM[PIANO]):
		return PIANO_FIRST
	return roundi(knob(MOST[role])) if MOST.has(role) else 1 << 20


## The weight of a special in `room`'s draw (`t4/mix_*`; the ballerina's ×`t4/rehearsal` in the rehearsal hall).
static func weight(role: StringName, room: Composing = null) -> float:
	var out := maxf(knob(MIX[role]), 0.0) if MIX.has(role) else 0.0
	if role == BALLERINA and room != null and room.kind == REHEARSAL:
		out *= maxf(knob(&"t4/rehearsal"), 0.0)
	return out


## A special by weight among those that fit (an elite's: of ELITES); while the room has
## fewer than `t4/kinds_min` kinds of them, a kind it has not got yet first. &"" when none fits.
static func _draw(room: Composing, elite: bool) -> StringName:
	var fitting: Array[StringName] = []
	for role: StringName in MIX:
		if weight(role, room) > 0.0 and fits(role, room, elite) and (not elite or ELITES.has(role)):
			fitting.append(role)
	if fitting.is_empty():
		return &""
	var kinds := 0
	for role: StringName in MIX:
		kinds += 1 if room.counts.get(role, 0) > 0 else 0
	if kinds < roundi(knob(&"t4/kinds_min")):
		var fresh := fitting.filter(func(role: StringName) -> bool: return room.counts.get(role, 0) == 0)
		if not fresh.is_empty():
			fitting.assign(fresh)
	var total := 0.0
	for role in fitting:
		total += weight(role, room)
	var roll := room.rng.randf() * total
	for role in fitting:
		roll -= weight(role, room)
		if roll < 0.0:
			return role
	return fitting.back()


## «Колокол»: one three in the room's second wave (the only one's with one wave), in place
## of three of its ordinary slots - the corps first - from `t4/bell_from`, on its floor, in
## `t4/bell_room` of such rooms.
static func _bell(rows: Array, room: Composing) -> void:
	if rows.is_empty() or not allowed(BELL, room.ordinal) or not open_floor(room.layout, BELL_FLOOR):
		return
	if room.rng.randf() >= knob(&"t4/bell_room"):
		return
	var wave: Array = rows[mini(1, rows.size() - 1)]
	var plain := wave.filter(func(enemy: Dictionary) -> bool: return not enemy.get("elite", false))
	if plain.size() < TRIO:
		return
	plain.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["role"] == CORPS and b["role"] != CORPS)
	for index in TRIO:
		plain[index]["role"] = BELL
		room.add(BELL)


## A wave's corps no more than `t4/corps_max` (the rest of them go).
static func _cap_corps(wave: Array) -> void:
	var dancers := _of(wave, CORPS)
	while dancers.size() > corps_max():
		wave.erase(dancers.pop_back())


static func _of(wave: Array, role: StringName) -> Array:
	return wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == role and not enemy.get("elite", false))


## `rows` with every role not in the game yet (LIVE) as its stand-in: the corps (an elite the
## institution's elite of its kind, STAND_INS_ELITE - the Nomenklatura man only on his floor
## of `layout`, else a typist); the corps itself not in the game - «Отдел» (OfficeForce, the
## plan: the slices pour one by one).
static func stand_in(rows: Array, layout: RoomLayout = null) -> Array:
	var mass := CORPS if LIVE.has(CORPS) else OfficeForce.DEPARTMENT
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role: StringName = enemy["role"]
			if not ROLES.has(role) or LIVE.has(role):
				continue
			if enemy.get("elite", false) and STAND_INS_ELITE.has(role):
				enemy["role"] = STAND_INS_ELITE[role]
				if enemy["role"] == OfficeForce.NOMENKLATURA and not OfficeForce.open_floor(layout):
					enemy["role"] = OfficeForce.TYPIST
			else:
				enemy["role"] = mass
				enemy["elite"] = false
	return rows


## The roles of `rows`.
static func roles_of(rows: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if not out.has(enemy["role"]):
				out.append(enemy["role"])
	return out
