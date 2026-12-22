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
extends TierComposer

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


## The room's typists' kind (TYPISTS): its clerks' share, its typists, their cap a wave (room_kind()).
var crowd: bool = false
## The shredders and the Nomenklatura men of the room together at most (`red_max`).
var red_max: int = 3


func _init() -> void:
	tier = TIER
	mass = Roles.DEPARTMENT
	mass_cap = &"t3/dept_max"
	mass_share = &"t3/dept_share"
	line = Roles.TYPIST
	line_share = &"t3/typist_share"
	line_cap = &"t3/typist_max"
	line_elites = true
	swaps = SWAPS
	mix = MIX
	caps = MOST
	from_room = FROM_ROOM
	first_one = Roles.NOMENKLATURA
	kinds_min = &"t3/kinds_min"
	tuning = TUNING


## True when the Nomenklatura man fits `layout`: open floor, no corridor.
static func open_floor(place: RoomLayout) -> bool:
	return floor_open(place, OPEN_FLOOR)


## True when the courier has a ring to run (no corridor).
static func ring(place: RoomLayout) -> bool:
	return place == null or not String(place.id).contains("corridor")


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Task 75.1: the room's kind - the typists' room (`t3/typist_room`), the dense room
## (`t3/dense_room`, not with a decree), else plain; from room TYPIST_ROOM_FROM. One roll.
static func room_kind(at: int, draw: RandomNumberGenerator, decree: bool = false) -> StringName:
	var roll := draw.randf()
	if at < TYPIST_ROOM_FROM:
		return PLAIN
	var typists := knob(&"t3/typist_room")
	if roll < typists:
		return TYPISTS
	if not decree and roll < typists + knob(&"t3/dense_room"):
		return DENSE
	return PLAIN


## The room's kind by its one roll; a crowded one (the typists', the dense) for the music and TypistGate.
func _begin(decree: bool) -> void:
	kind = room_kind(ordinal, rng, decree)
	crowd_room = kind != PLAIN
	red_max = roundi(Tiers.knob("red_max", TIER))
	crowd = kind == TYPISTS


## The typists' room: its own typists' cap a wave.
func _line_cap() -> StringName:
	return &"t3/typist_room_max" if crowd else line_cap


## The typists' room: «Отдел» its own share.
func _mass_share() -> float:
	return knob(&"t3/typist_room_dept" if crowd else mass_share)


## The typists' room: every ordinary slot a typist where the wave has room.
func _line_count(total: int) -> int:
	return total if crowd else super(total)


## The Nomenklatura man only on open floor, the courier only where he has a ring.
func _floor_lets(role: StringName, _elite: bool) -> bool:
	if role == Roles.NOMENKLATURA:
		return open_floor(layout)
	return role != Roles.COURIER or ring(layout)


## The shredders and the Nomenklatura men no more than `red_max` together.
func _room_lets(role: StringName) -> bool:
	var red: int = counts.get(Roles.SHREDDER, 0) + counts.get(Roles.NOMENKLATURA, 0)
	return not ((role == Roles.SHREDDER or role == Roles.NOMENKLATURA) and red >= red_max)


## «Архив» on its path, then the bundles.
func _before_cap(rows: Array, path: StringName) -> void:
	if path == Tiers.FLATS:
		for wave: Array in rows:
			_archive(wave)
	_bundle(rows)


## The dense room.
func _after_cap(rows: Array) -> void:
	if kind == DENSE:
		_thicken(rows, knob(&"t3/dense_count"))


## «Архив»: three of every six clerks of a wave - a typist and a courier (a
## typist where the courier may not come); none where the wave has its typists
## (`t3/typist_max`).
func _archive(wave: Array) -> void:
	var clerks := _of(wave, Roles.DEPARTMENT)
	var trades := clerks.size() / (SIZE * 2)
	var typists := _line_in(wave)
	for index in trades:
		var courier: bool = fits(Roles.COURIER)
		var needed := 1 if courier else 2
		if typists + needed > line_max:
			return
		for remove in SIZE:
			wave.erase(clerks.pop_back())
		wave.append({"role": Roles.TYPIST, "elite": false})
		wave.append({"role": Roles.COURIER if courier else Roles.TYPIST, "elite": false})
		typists += needed
		if courier:
			add(Roles.COURIER)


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
			for copier: Dictionary in _of(rows[index], Roles.COPIER):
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


## Task 75.1, the dense room: each wave `times` as many - its own ordinary roles
## once more in their order (the clerks too, cut to `t3/dept_max` before), no
## copier over the room's limit; never an elite.
func _thicken(rows: Array, times: float) -> void:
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
			if role == Roles.COPIER and counts.get(Roles.COPIER, 0) >= most(Roles.COPIER, ordinal):
				continue
			added.append({"role": role, "elite": false})
			add(role)
		wave.append_array(added)
