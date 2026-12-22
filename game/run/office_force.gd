## Tier 3's roles for the one composer (TierComposer; rules §8ях.3, §8ях.11а): «Отдел»'s clerks the mass, the
## typist the line, the Nomenklatura man, the shredder, the courier and the copier the specials; the institution's
## own rules are hooks: its room kinds, «Архив», the bundles, the dense room.
## - the first meetings by fighting room (FROM_ROOM); the Nomenklatura man one in the room he is met first, only on
##   open floor OPEN_FLOOR, the courier only where he has a ring (no corridor); the shredders and the Nomenklatura
##   men of a room no more than `t3/red_max` together;
## - an elite only the typist, the shredder, the Nomenklatura man (a typist's elite counts in its wave's cap);
## - the typists' room (`t3/typist_room`, from room TYPIST_ROOM_FROM): «Отдел» `t3/typist_room_dept`, the rest
##   typists up to `t3/typist_room_max` a wave;
## - the dense room (`t3/dense_room` of the rooms with no decree, from room TYPIST_ROOM_FROM): each wave
##   ×`t3/dense_count` - its own ordinary roles once more, never an elite, no copier over his cap;
## - the bundles: the copier in the heavy one's wave, a typist in every courier's wave, SIZE clerks in every
##   shredder's wave;
## - «Архив» (Tiers.FLATS): SIZE of every twice SIZE clerks of a wave a typist and a courier.
## «Пневмопочта» (Tiers.VENT) keeps tier 2's workers (TierDef.force_of).
class_name OfficeForce
extends TierComposer

## The tier whose roles it gives out (Roles.of_tier, Roles.may_be_elite: §8ях.3 an elite only the typist,
## the shredder, the Nomenklatura man, each its own trait, §8ях.11а).
const TIER := 3

## The clerks of the bundles: a shredder's wave holds this many, «Архив» swaps this many of every twice as many.
const SIZE := 3
const TUNING: Dictionary[StringName, float] = {
	## Clerks a wave at most, each a single.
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
## The room composed last is a crowded one - the typists', the dense room (TypistGate's cap
## `t3/typist_alive_room`; compose() runs as each fighting room of tier 3 begins).
static var crowd_room: bool = false
## The open floor the Nomenklatura man needs (§8ях.3), metres.
const OPEN_FLOOR := Vector2(10.0, 8.0)
## The roles of tiers 1-2 an elite's slot reads as (its own role when Roles.may_be_elite says so).
const SWAPS: Dictionary[StringName, StringName] = {
	Roles.CREEP: Roles.DEPARTMENT, Roles.SHOCK: Roles.DEPARTMENT,
	Roles.SHOOTER: Roles.TYPIST, Roles.WELDER: Roles.TYPIST,
	Roles.BRUTE: Roles.NOMENKLATURA, Roles.LOADER: Roles.NOMENKLATURA,
	Roles.SUPPORT: Roles.COPIER, Roles.INSPECTOR: Roles.COPIER,
	Roles.JUMPER: Roles.COURIER,
	Roles.KAMIKAZE: Roles.SHREDDER, Roles.FIXER: Roles.SHREDDER, Roles.FUSED: Roles.SHREDDER,
}
## The fighting room from which a role comes: each met in rooms 1-2.
const FROM_ROOM: Dictionary[StringName, int] = {
	Roles.DEPARTMENT: 1, Roles.TYPIST: 1, Roles.COURIER: 1, Roles.SHREDDER: 1, Roles.NOMENKLATURA: 2, Roles.COPIER: 2,
}
## The specials and their weights' knobs.
const MIX: Dictionary[StringName, StringName] = {
	Roles.NOMENKLATURA: &"t3/mix_nomen", Roles.SHREDDER: &"t3/mix_shredder", Roles.COURIER: &"t3/mix_courier", Roles.COPIER: &"t3/mix_copier",
}
## The most of a role in a room, by its knob.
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


## The room's kind - the typists' room (`t3/typist_room`), the dense room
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
	crowded = kind != PLAIN
	crowd_room = crowded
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


## The bundles: the copier in the heavy one's wave; a typist in every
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


## The dense room: each wave `times` as many - its own ordinary roles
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
