## Tier 4's roles on «Театр» and «Парадные» for the one composer (TierComposer; docs/levels/tier4.md §2.2-2.3,
## docs/tasks/84_tier4_palace.md): the corps de ballet the mass, the violinist the line, the piano, the trumpeter and the ballerina
## the specials; the palace's own rules are hooks: «Колокол», the piano's floor, the rehearsal hall.
## - the first meetings by fighting room (FROM_ROOM); the piano one in the room he is met first, on open floor
##   PIANO_FLOOR, an elite one only in the tier's second half;
## - «Колокол» (three singers) from fighting room `t4/bell_from`, one three in a room, in its second wave, on
##   open floor BELL_FLOOR, in `t4/bell_room` of such rooms - in place of three ordinary slots, the corps first;
## - an elite only the violinist, the trumpeter, the piano; the corps, the ballerina and the singers never;
## - the rehearsal hall (REHEARSAL_FORM, tier4.md §1.9): the corps' share and the ballerina's weight
##   ×`t4/rehearsal`.
class_name PalaceForce
extends TierComposer

## The tier whose roles it gives out (Roles.of_tier; Roles.may_be_elite: an elite only the violinist,
## the trumpeter, the piano).
const TIER := 4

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
	## The rooms that may take «Колокол» (from t4/bell_from, its floor) that do: ~2 singers a fight on mean.
	&"t4/bell_room": 0.7,
	&"t4/rehearsal": 2.0,
}
## «Колокол»'s three singers.
const TRIO := 3
## The open floor the piano needs and «Колокол», metres.
const PIANO_FLOOR := Vector2(8.0, 8.0)
const BELL_FLOOR := Vector2(10.0, 10.0)
## The rehearsal hall's form (tier4.md §1.9).
const REHEARSAL_FORM := &"rehearsal_hall"
## The roles of tiers 1-3 an elite's slot reads as (its own role when Roles.may_be_elite says so).
const SWAPS: Dictionary[StringName, StringName] = {
	Roles.SHOOTER: Roles.VIOLIN, Roles.WELDER: Roles.VIOLIN, Roles.TYPIST: Roles.VIOLIN,
	Roles.BRUTE: Roles.PIANO, Roles.LOADER: Roles.PIANO, Roles.NOMENKLATURA: Roles.PIANO,
	Roles.KAMIKAZE: Roles.TRUMPET, Roles.FIXER: Roles.TRUMPET, Roles.FUSED: Roles.TRUMPET, Roles.SHREDDER: Roles.TRUMPET,
	Roles.JUMPER: Roles.BALLERINA, Roles.COURIER: Roles.BALLERINA,
}
## The fighting room from which a role comes («Колокол»: `t4/bell_from`).
const FROM_ROOM: Dictionary[StringName, int] = {Roles.CORPS: 1, Roles.VIOLIN: 1, Roles.TRUMPET: 1, Roles.BALLERINA: 1, Roles.PIANO: 2}
## The specials and their weights' knobs.
const MIX: Dictionary[StringName, StringName] = {
	Roles.PIANO: &"t4/mix_piano", Roles.TRUMPET: &"t4/mix_trumpet", Roles.BALLERINA: &"t4/mix_ballerina",
}
## The most of a role in a room, by its knob.
const MOST: Dictionary[StringName, StringName] = {
	Roles.PIANO: &"t4/piano_max", Roles.TRUMPET: &"t4/trumpet_max", Roles.BALLERINA: &"t4/ballerina_max",
}
## The room's kinds (room_kind()).
const PLAIN := &"plain"
const REHEARSAL := &"rehearsal"


func _init() -> void:
	tier = TIER
	mass = Roles.CORPS
	mass_cap = &"t4/corps_max"
	mass_share = &"t4/corps_share"
	line = Roles.VIOLIN
	line_share = &"t4/violin_share"
	line_cap = &"t4/violin_max"
	swaps = SWAPS
	mix = MIX
	caps = MOST
	from_room = FROM_ROOM
	first_one = Roles.PIANO
	kinds_min = &"t4/kinds_min"
	tuning = TUNING


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The room's kind: the rehearsal hall's, else plain.
static func room_kind(place: RoomLayout) -> StringName:
	return REHEARSAL if place != null and RoomTemplates.form_of(place.id) == REHEARSAL_FORM else PLAIN


## The palace's draw does not hang on its path.
func _seed_of(rows: Array, at: int, _path: StringName, place: RoomLayout) -> int:
	return hash([rows, at, String(place.id) if place != null else ""])


func _begin(_decree: bool) -> void:
	kind = room_kind(layout)


## The corps' share ×`t4/rehearsal` in the rehearsal hall.
func _mass_share() -> float:
	return knob(&"t4/corps_share") * (knob(&"t4/rehearsal") if kind == REHEARSAL else 1.0)


## «Колокол» from `t4/bell_from`.
func _from(role: StringName) -> int:
	if role == Roles.BELL:
		return roundi(knob(&"t4/bell_from"))
	return super(role)


## The piano on open floor PIANO_FLOOR, an elite one in the tier's second half.
func _floor_lets(role: StringName, elite: bool) -> bool:
	return role != Roles.PIANO or (floor_open(layout, PIANO_FLOOR) and (not elite or second_half))


## The ballerina's weight ×`t4/rehearsal` in the rehearsal hall.
func _weight_scale(role: StringName) -> float:
	return maxf(knob(&"t4/rehearsal"), 0.0) if role == Roles.BALLERINA and kind == REHEARSAL else 1.0


## «Колокол»: one three in the room's second wave (the only one's with one wave), in place of three of its
## ordinary slots - the corps first - from `t4/bell_from`, on its floor, in `t4/bell_room` of such rooms.
func _before_cap(rows: Array, _path: StringName) -> void:
	if rows.is_empty() or not met(Roles.BELL) or not floor_open(layout, BELL_FLOOR):
		return
	if rng.randf() >= knob(&"t4/bell_room"):
		return
	var wave: Array = rows[mini(1, rows.size() - 1)]
	var plain := wave.filter(func(enemy: Dictionary) -> bool: return not enemy.get("elite", false))
	if plain.size() < TRIO:
		return
	plain.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["role"] == Roles.CORPS and b["role"] != Roles.CORPS)
	for index in TRIO:
		plain[index]["role"] = Roles.BELL
		add(Roles.BELL)
