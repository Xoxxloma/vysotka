## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - the rows the tier's tables and tier 2's workers made (Workforce), their
## roles given out anew for tier 3.
## Task 75.1 (the author on task-74: «у нас пиздец какой перекос в сторону машинисток
## и отсутствуют вообще практически другие враги … ты можешь нормальный баланс
## сделать?»; his run: typists 79, «Отдел» 66, the other four 22 all told): a room's
## roles go by shares, not by the slots' old roles:
## - «Отдел» `t3/dept_share` 0.2 of the room's ordinary slots (one at least), set
##   one by one into the wave with most free slots (the shredders' three clerks and
##   the spare slots bring it to ~30 %); task 94 (the author: «тройку разобьем на
##   одиночек»): each clerk a single, no threes, no more than `t3/dept_max` 9 a wave;
## - the typists `t3/typist_share` 0.2, spread over the waves one by one, no more
##   than `t3/typist_max` 4 a wave (the bundles, «Архив», the typists' room bring
##   them to ~25 %);
## - the rest the specials - the Nomenklatura man, the shredder, the courier, the
##   copier - drawn by their weights `t3/mix_*`; a room's first draws go to the
##   kinds it has not got yet until it has `t3/kinds_min` 3 of them (from room 3
##   they are all met: three kinds a room where its floor lets them); in a room no
##   more than `t3/nomen_max` 3 Nomenklatura men, `t3/shredder_max` 4 shredders,
##   `t3/courier_max` 4 couriers, `t3/copier_max` 3 copiers, the shredders and the
##   Nomenklatura men `t3/red_max` together; a slot no special fits - «Отдел» (no
##   more than `t3/dept_max` a wave), past that a typist while the wave has room
##   for one (a corridor's spare slots were all typists);
## - the first meetings by the fighting room: «Отдел», the typist, the shredder
##   and the courier from room 1, the Nomenklatura man (one in room 2) and the
##   copier from room 2;
## - the Nomenklatura man only on open floor (`OPEN_FLOOR` 10 x 8 m, no corridor -
##   the author's 70.1), the courier only where he has a ring (no corridor);
## - an elite only the typist, the shredder, the Nomenklatura man (§8ях.3; their
##   traits §8ях.11а): its slot's role when it is one of them and fits, else one
##   of them drawn (the typist last);
## - the typists' room (rare now, `t3/typist_room` 0.08 from room 2): «Отдел»
##   `t3/typist_room_dept` 0.25, the rest typists up to `t3/typist_room_max` 10 a
##   wave; the alive cap of the typists (waves/typist_gate.gd) `t3/typist_alive_max`
##   5, `t3/typist_alive_room` 10 in the typists', the dense room and «Аврал»;
## - the dense room (the lead's 75.1, the author: «единственная комната которая
##   что то вызвала это опять был аврал»): from room 2, `t3/dense_room` 0.2 of the
##   rooms with no decree, each wave `t3/dense_count` 1.5 times as many (its own
##   roles once more, the clerks too, never an elite, no copier over its limit),
##   at full health;
## - the bundles (the lead's 71): the copier behind a heavy one (in its wave),
##   the courier with a typist, the shredder with three clerks of «Отдел» (SIZE);
## - «Архив» (Tiers.FLATS): three of every six clerks of a wave a typist and
##   a courier.
## «Пневмопочта» (Tiers.VENT) keeps tier 2's workers (the director does not call this).
class_name OfficeForce
extends RefCounted

## The tier whose roles it gives out (Roles.of_tier, Roles.may_be_elite: §8ях.3 an elite only the typist,
## the shredder, the Nomenklatura man, each its own trait, §8ях.11а).
const TIER := 3

## The clerks of the bundles: a shredder's wave holds this many, «Архив» swaps this many of every twice as many.
const SIZE := 3
const TUNING: Dictionary[StringName, float] = {
	## Task 94 (the author: «тройку разобьем на одиночек»; the critic's .logs/critic/t94):
	## clerks a wave at most, as many as task 92's three threes (was `t3/dept_alive` 3 threes).
	&"t3/dept_max": 9.0,
	&"t3/dept_share": 0.2,
	&"t3/typist_share": 0.2,
	&"t3/typist_room": 0.08,
	&"t3/typist_room_dept": 0.25,
	&"t3/typist_max": 4.0,
	&"t3/typist_room_max": 10.0,
	&"t3/typist_alive_max": 5.0,
	&"t3/typist_alive_room": 10.0,
	&"t3/kinds_min": 3.0,
	&"t3/mix_nomen": 1.2,
	&"t3/mix_shredder": 1.0,
	&"t3/mix_courier": 1.0,
	&"t3/mix_copier": 0.6,
	&"t3/nomen_max": 3.0,
	&"t3/shredder_max": 4.0,
	&"t3/courier_max": 4.0,
	&"t3/copier_max": 3.0,
	&"t3/dense_room": 0.2,
	&"t3/dense_count": 1.5,
}
## Task 73.2в with 75.1: the room composed last is a crowded one - the typists',
## the dense room (TypistGate's cap `t3/typist_alive_room`; compose() runs as each
## fighting room of tier 3 begins).
static var crowd_room: bool = false
## The open floor the Nomenklatura man needs (§8ях.3), metres.
const OPEN_FLOOR := Vector2(10.0, 8.0)
## The roles of tiers 1-2 an elite's slot reads as (its own role when Roles.may_be_elite says so).
const SWAPS: Dictionary[StringName, StringName] = {
	&"creep": Roles.DEPARTMENT, &"shock": Roles.DEPARTMENT,
	&"shooter": Roles.TYPIST, &"welder": Roles.TYPIST,
	&"brute": Roles.NOMENKLATURA, &"loader": Roles.NOMENKLATURA,
	&"support": Roles.COPIER, &"inspector": Roles.COPIER,
	&"jumper": Roles.COURIER,
	&"kamikaze": Roles.SHREDDER, &"fixer": Roles.SHREDDER, &"fused": Roles.SHREDDER,
}
## The fighting room from which a role comes (task 75.1: each met in rooms 1-2).
const FROM_ROOM: Dictionary[StringName, int] = {
	&"department": 1, Roles.TYPIST: 1, &"courier": 1, &"shredder": 1, &"nomenklatura": 2, &"copier": 2,
}
## Task 75.1: the specials and their weights' knobs.
const MIX: Dictionary[StringName, StringName] = {
	Roles.NOMENKLATURA: &"t3/mix_nomen", Roles.SHREDDER: &"t3/mix_shredder", Roles.COURIER: &"t3/mix_courier", Roles.COPIER: &"t3/mix_copier",
}
## Task 75.1: the most of a role in a room, by its knob.
const MOST: Dictionary[StringName, StringName] = {
	Roles.NOMENKLATURA: &"t3/nomen_max", Roles.SHREDDER: &"t3/shredder_max", Roles.COURIER: &"t3/courier_max", Roles.COPIER: &"t3/copier_max",
}
## The typists' and the dense room not before this fighting room.
const TYPIST_ROOM_FROM := 2
## The kind of a room (room_kind()).
const PLAIN := &"plain"
const TYPISTS := &"typists"
const DENSE := &"dense"
## Task 73.2б: the Nomenklatura men in the room he is met first (room 2) - one.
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
## the room's draw (its kind, the mix); -1 - from the rows themselves (the run's
## draws made them). `decree`: the room has a decree (no dense room then).
static func compose(rows: Array, ordinal: int, second_half: bool, path: StringName, layout: RoomLayout, draw_seed: int = -1, decree: bool = false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = draw_seed if draw_seed >= 0 else hash([rows, ordinal, path, String(layout.id) if layout != null else ""])
	var kind := room_kind(ordinal, rng, decree)
	crowd_room = kind != PLAIN
	var room := Composing.new(ordinal, second_half, layout, roundi(Tiers.knob("red_max", 3)), kind == TYPISTS, rng)
	room.typist_max = roundi(knob(&"t3/typist_room_max" if room.crowd else &"t3/typist_max"))
	_give_out(rows, room)
	if path == Tiers.FLATS:
		for wave: Array in rows:
			_archive(wave, room)
	_bundle(rows)
	for wave: Array in rows:
		_cap_clerks(wave)
	if kind == DENSE:
		_thicken(rows, knob(&"t3/dense_count"), room)
	return rows


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Task 75.1: the room's kind - the typists' room (`t3/typist_room`), the dense room
## (`t3/dense_room`, not with a decree), else plain; from room TYPIST_ROOM_FROM. One roll.
static func room_kind(ordinal: int, rng: RandomNumberGenerator, decree: bool = false) -> StringName:
	var roll := rng.randf()
	if ordinal < TYPIST_ROOM_FROM:
		return PLAIN
	var typists := knob(&"t3/typist_room")
	if roll < typists:
		return TYPISTS
	if not decree and roll < typists + knob(&"t3/dense_room"):
		return DENSE
	return PLAIN


## What one room's composing knows: where it is, what it has given out.
class Composing:
	var ordinal: int
	var second_half: bool
	var layout: RoomLayout
	var red_max: int
	var crowd: bool
	## The typists of a wave at most, and of the wave being composed.
	var typist_max: int = 4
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

	func add(role: StringName) -> void:
		counts[role] = counts.get(role, 0) + 1


## Task 75.1: the room's roles by shares - the elites first, then «Отдел»'s
## clerks, the typists, the specials.
static func _give_out(rows: Array, room: Composing) -> void:
	var free: Array[Dictionary] = []
	var by_wave: Array[Array] = []
	for wave: Array in rows:
		var own: Array[Dictionary] = []
		for enemy: Dictionary in wave:
			if enemy.get("elite", false):
				enemy["role"] = _elite_role(SWAPS.get(enemy["role"], enemy["role"]), room)
				room.add(enemy["role"])
			else:
				enemy["role"] = &""
				own.append(enemy)
				free.append(enemy)
		by_wave.append(own)
	var total := free.size()
	if total == 0:
		return
	var dept_share := knob(&"t3/typist_room_dept" if room.crowd else &"t3/dept_share")
	_lay_clerks(by_wave, maxi(roundi(float(total) * dept_share), 1), room)
	var typists := total if room.crowd else roundi(float(total) * knob(&"t3/typist_share"))
	_lay_typists(rows, by_wave, typists, room)
	for index in rows.size():
		room.wave_typists = _typists_in(rows[index])
		for enemy: Dictionary in by_wave[index]:
			if enemy["role"] == &"":
				enemy["role"] = _special(room, (rows[index] as Array).filter(func(other: Dictionary) -> bool: return other["role"] == Roles.DEPARTMENT).size())
				room.add(enemy["role"])
				if enemy["role"] == Roles.TYPIST:
					room.wave_typists += 1


## `count` clerks of «Отдел» one by one into the wave with most free slots, under the wave's cap.
static func _lay_clerks(by_wave: Array[Array], count: int, room: Composing) -> void:
	for clerk in count:
		var best := -1
		var best_room := 0
		for index in by_wave.size():
			var open := _unset(by_wave[index]).size()
			var clerks := (by_wave[index] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Roles.DEPARTMENT).size()
			if open > best_room and clerks < dept_max():
				best = index
				best_room = open
		if best < 0:
			return
		_unset(by_wave[best])[0]["role"] = Roles.DEPARTMENT
		room.add(Roles.DEPARTMENT)


## Clerks a wave at most (`t3/dept_max`).
static func dept_max() -> int:
	return maxi(roundi(knob(&"t3/dept_max")), 1)


## `count` typists one a wave in turn, no more than the room's cap a wave.
static func _lay_typists(rows: Array, by_wave: Array[Array], count: int, room: Composing) -> void:
	var placed := 0
	var progress := true
	while placed < count and progress:
		progress = false
		for index in by_wave.size():
			if placed >= count:
				return
			var open := _unset(by_wave[index])
			if open.is_empty() or _typists_in(rows[index]) >= room.typist_max:
				continue
			open[0]["role"] = Roles.TYPIST
			room.add(Roles.TYPIST)
			placed += 1
			progress = true


static func _unset(slots: Array) -> Array:
	return slots.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == &"")


static func _typists_in(wave: Array) -> int:
	return wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Roles.TYPIST).size()


## An elite's role: `wanted` when it may come elite (Roles.may_be_elite) and fits, else one of them
## drawn by the specials' weights, else a typist (an elite is never a clerk, §8ях.3).
static func _elite_role(wanted: StringName, room: Composing) -> StringName:
	if Roles.may_be_elite(wanted, TIER) and (wanted == Roles.TYPIST or fits(wanted, room)):
		return wanted
	var drawn := _draw(room, true)
	return drawn if drawn != &"" else Roles.TYPIST


## A special for an ordinary slot; none fits - «Отдел» while the wave holds fewer
## than `t3/dept_max` (`clerks`: the wave's now), else a typist while the wave
## has room, else «Отдел» (cut to `t3/dept_max` after).
static func _special(room: Composing, clerks: int) -> StringName:
	var drawn := _draw(room, false)
	if drawn != &"":
		return drawn
	if clerks < dept_max():
		return Roles.DEPARTMENT
	return Roles.TYPIST if room.wave_typists < room.typist_max else Roles.DEPARTMENT


## True when one more `role` may come in `room`: met by now, its floor, its limits.
static func fits(role: StringName, room: Composing) -> bool:
	if not allowed(role, room.ordinal, room.second_half):
		return false
	if role == Roles.NOMENKLATURA and not open_floor(room.layout):
		return false
	if role == Roles.COURIER and not ring(room.layout):
		return false
	if MOST.has(role) and room.counts.get(role, 0) >= most(role, room.ordinal):
		return false
	if role == Roles.TYPIST and room.wave_typists >= room.typist_max:
		return false
	var red: int = room.counts.get(Roles.SHREDDER, 0) + room.counts.get(Roles.NOMENKLATURA, 0)
	return not ((role == Roles.SHREDDER or role == Roles.NOMENKLATURA) and red >= room.red_max)


## How many of `role` a room `ordinal` may have.
static func most(role: StringName, ordinal: int) -> int:
	if role == Roles.NOMENKLATURA and ordinal <= int(FROM_ROOM[Roles.NOMENKLATURA]):
		return NOMENKLATURA_FIRST
	return roundi(knob(MOST[role])) if MOST.has(role) else 1 << 20


## The weight of a special in the draw (`t3/mix_*`).
static func weight(role: StringName) -> float:
	return maxf(knob(MIX[role]), 0.0) if MIX.has(role) else 0.0


## A special by weight among those that fit (an elite's: Roles.may_be_elite); while the
## room has fewer than `t3/kinds_min` kinds of them, a kind it has not got yet
## first. &"" when none fits.
static func _draw(room: Composing, elite: bool) -> StringName:
	var fitting: Array[StringName] = []
	for role: StringName in MIX:
		if weight(role) > 0.0 and fits(role, room) and (not elite or Roles.may_be_elite(role, TIER)):
			fitting.append(role)
	if fitting.is_empty():
		return &""
	var kinds := 0
	for role: StringName in MIX:
		kinds += 1 if room.counts.get(role, 0) > 0 else 0
	if kinds < roundi(knob(&"t3/kinds_min")):
		var fresh := fitting.filter(func(role: StringName) -> bool: return room.counts.get(role, 0) == 0)
		if not fresh.is_empty():
			fitting.assign(fresh)
	var total := 0.0
	for role in fitting:
		total += weight(role)
	var roll := room.rng.randf() * total
	for role in fitting:
		roll -= weight(role)
		if roll < 0.0:
			return role
	return fitting.back()


## «Архив»: three of every six clerks of a wave - a typist and a courier (a
## typist where the courier may not come); none where the wave has its typists
## (`t3/typist_max`).
static func _archive(wave: Array, room: Composing) -> void:
	var clerks := _of(wave, Roles.DEPARTMENT)
	var swaps := clerks.size() / (SIZE * 2)
	var typists := _typists_in(wave)
	for index in swaps:
		var courier: bool = fits(Roles.COURIER, room)
		var needed := 1 if courier else 2
		if typists + needed > room.typist_max:
			return
		for remove in SIZE:
			wave.erase(clerks.pop_back())
		wave.append({"role": Roles.TYPIST, "elite": false})
		wave.append({"role": Roles.COURIER if courier else Roles.TYPIST, "elite": false})
		typists += needed
		if courier:
			room.add(Roles.COURIER)


## The lead's bundles: the copier in the heavy one's wave; a typist in every
## courier's wave; three clerks of «Отдел» (SIZE) in every shredder's wave.
static func _bundle(rows: Array) -> void:
	var heavy_wave := -1
	for index in rows.size():
		if not _of(rows[index], Roles.NOMENKLATURA).is_empty():
			heavy_wave = index
			break
	if heavy_wave >= 0:
		for index in rows.size():
			if index == heavy_wave:
				continue
			for copier in _of(rows[index], Roles.COPIER):
				(rows[index] as Array).erase(copier)
				(rows[heavy_wave] as Array).append(copier)
	for wave: Array in rows:
		if not _of(wave, Roles.COURIER).is_empty() and _of(wave, Roles.TYPIST).is_empty():
			var clerks := _of(wave, Roles.DEPARTMENT)
			if not clerks.is_empty():
				clerks[0]["role"] = Roles.TYPIST
			else:
				wave.append({"role": Roles.TYPIST, "elite": false})
		if not _of(wave, Roles.SHREDDER).is_empty():
			while _of(wave, Roles.DEPARTMENT).size() < SIZE:
				wave.append({"role": Roles.DEPARTMENT, "elite": false})


## A wave's clerks no more than `t3/dept_max` (the rest of them go).
static func _cap_clerks(wave: Array) -> void:
	var clerks := _of(wave, Roles.DEPARTMENT)
	while clerks.size() > dept_max():
		wave.erase(clerks.pop_back())


## Task 75.1, the dense room: each wave `times` as many - its own ordinary roles
## once more in their order (the clerks too, cut to `t3/dept_max` before), no
## copier over the room's limit; never an elite.
static func _thicken(rows: Array, times: float, room: Composing) -> void:
	if times <= 1.0:
		return
	for wave: Array in rows:
		var wanted := roundi(float(wave.size()) * (times - 1.0))
		var added: Array = []
		for enemy: Dictionary in wave.duplicate():
			if added.size() >= wanted:
				break
			var role: StringName = enemy["role"]
			if enemy.get("elite", false):
				continue
			if role == Roles.COPIER and room.counts.get(Roles.COPIER, 0) >= most(Roles.COPIER, room.ordinal):
				continue
			added.append({"role": role, "elite": false})
			room.add(role)
		wave.append_array(added)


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
