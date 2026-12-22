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
	## The rooms that may take «Колокол» (from t4/bell_from, its floor) that do: the plan's
	## mean of ~2 singers a fight (§2.3), the lead's number (105.5), not the plan's.
	&"t4/bell_room": 0.7,
	&"t4/rehearsal": 2.0,
}
## The roles in the game now (their slices: 105.5 the corps; 105.6 the piano, 105.7 the
## trumpeter, 105.8 the ballerina, 105.9 «Колокол», 105.10 the violinist add theirs).
const LIVE: Array[StringName] = [Roles.CORPS, Roles.BALLERINA, Roles.BELL, Roles.VIOLIN, Roles.PIANO, Roles.TRUMPET]
## What an elite of a role not in the game yet comes as: the institution's elite of its kind.
const STAND_INS_ELITE: Dictionary[StringName, StringName] = {
	Roles.VIOLIN: &"typist", Roles.TRUMPET: &"shredder", Roles.PIANO: &"nomenklatura",
}
## «Колокол»'s three singers.
const TRIO := 3
## The open floor the piano needs (the plan §2.3) and «Колокол» (task 103), metres.
const PIANO_FLOOR := Vector2(8.0, 8.0)
const BELL_FLOOR := Vector2(10.0, 10.0)
## The rehearsal hall's form (tier4.md §1.9; its room comes with 105.14).
const REHEARSAL_FORM := &"rehearsal_hall"
## The roles of tiers 1-3 an elite's slot reads as (its own role when Roles.may_be_elite says so).
const SWAPS: Dictionary[StringName, StringName] = {
	&"shooter": Roles.VIOLIN, &"welder": Roles.VIOLIN, &"typist": Roles.VIOLIN,
	&"brute": Roles.PIANO, &"loader": Roles.PIANO, &"nomenklatura": Roles.PIANO,
	&"kamikaze": Roles.TRUMPET, &"fixer": Roles.TRUMPET, &"fused": Roles.TRUMPET, &"shredder": Roles.TRUMPET,
	&"jumper": Roles.BALLERINA, &"courier": Roles.BALLERINA,
}
## The fighting room from which a role comes.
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
	line = Roles.VIOLIN
	mix = MIX
	caps = MOST
	from_room = FROM_ROOM
	first_one = Roles.PIANO
	kinds_min = &"t4/kinds_min"
	tuning = TUNING


static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `rows` of a palace's room with tier 4's roles (in place, also returned). `draw_seed`: the
## room's draw; -1 - from the rows themselves (the run's draws made them). Its path and a decree change nothing.
func compose(rows: Array, p_ordinal: int, p_second_half: bool, _path: StringName, p_layout: RoomLayout, draw_seed: int = -1, _decree: bool = false) -> Array:
	rng.seed = draw_seed if draw_seed >= 0 else hash([rows, p_ordinal, String(p_layout.id) if p_layout != null else ""])
	ordinal = p_ordinal
	second_half = p_second_half
	layout = p_layout
	kind = room_kind(p_layout)
	line_max = violin_max()
	_give_out(rows)
	_bell(rows)
	for wave: Array in rows:
		_cap_corps(wave)
	return stand_in(rows, p_layout)


## The room's kind: the rehearsal hall's, else plain.
static func room_kind(place: RoomLayout) -> StringName:
	return REHEARSAL if place != null and RoomTemplates.form_of(place.id) == REHEARSAL_FORM else PLAIN


## «Колокол» from `t4/bell_from`.
func _from(role: StringName) -> int:
	if role == Roles.BELL:
		return roundi(knob(&"t4/bell_from"))
	return super(role)


## The room's roles by shares - the elites first, then the corps, the violinists, the specials.
func _give_out(rows: Array) -> void:
	var by_wave: Array[Array] = []
	var total := 0
	for wave: Array in rows:
		var own: Array[Dictionary] = []
		for enemy: Dictionary in wave:
			if enemy.get("elite", false):
				enemy["role"] = _elite_role(SWAPS.get(enemy["role"], enemy["role"]))
				add(enemy["role"])
			else:
				enemy["role"] = &""
				own.append(enemy)
		total += own.size()
		by_wave.append(own)
	if total == 0:
		return
	var share := knob(&"t4/corps_share") * (knob(&"t4/rehearsal") if kind == REHEARSAL else 1.0)
	_lay_corps(by_wave, maxi(roundi(float(total) * clampf(share, 0.0, 1.0)), 1))
	_lay_violins(rows, by_wave, roundi(float(total) * knob(&"t4/violin_share")))
	for index in rows.size():
		wave_line = _of(rows[index], Roles.VIOLIN).size()
		for enemy: Dictionary in by_wave[index]:
			if enemy["role"] == &"":
				enemy["role"] = _special(_of(rows[index], Roles.CORPS).size())
				add(enemy["role"])
				if enemy["role"] == Roles.VIOLIN:
					wave_line += 1


## `count` of the corps one by one into the wave with most free slots, under the wave's cap.
func _lay_corps(by_wave: Array[Array], count: int) -> void:
	for dancer in count:
		var best := -1
		var best_room := 0
		for index in by_wave.size():
			var open := _unset(by_wave[index]).size()
			var dancers := (by_wave[index] as Array).filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Roles.CORPS).size()
			if open > best_room and dancers < corps_max():
				best = index
				best_room = open
		if best < 0:
			return
		_unset(by_wave[best])[0]["role"] = Roles.CORPS
		add(Roles.CORPS)


## The corps a wave at most (`t4/corps_max`).
static func corps_max() -> int:
	return maxi(roundi(knob(&"t4/corps_max")), 1)


## The violinists a wave at most (`t4/violin_max`).
static func violin_max() -> int:
	return maxi(roundi(knob(&"t4/violin_max")), 0)


## `count` violinists one a wave in turn, no more than `t4/violin_max` a wave.
func _lay_violins(rows: Array, by_wave: Array[Array], count: int) -> void:
	var placed := 0
	var progress := true
	while placed < count and progress:
		progress = false
		for index in by_wave.size():
			if placed >= count:
				return
			var open := _unset(by_wave[index])
			if open.is_empty() or _of(rows[index], Roles.VIOLIN).size() >= violin_max():
				continue
			open[0]["role"] = Roles.VIOLIN
			add(Roles.VIOLIN)
			placed += 1
			progress = true


## An elite's role: `wanted` when it may come elite (Roles.may_be_elite) and fits, else one of them drawn by the
## specials' weights, else a violinist (an elite is never the corps).
func _elite_role(wanted: StringName) -> StringName:
	if Roles.may_be_elite(wanted, TIER) and (wanted == Roles.VIOLIN or fits(wanted, true)):
		return wanted
	var drawn := _draw(true)
	return drawn if drawn != &"" else Roles.VIOLIN


## A special for an ordinary slot; none fits - the corps while the wave holds fewer than
## `t4/corps_max` (`dancers`: the wave's now), else a violinist while the wave has room, else the corps.
func _special(dancers: int) -> StringName:
	var drawn := _draw(false)
	if drawn != &"":
		return drawn
	if dancers < corps_max():
		return Roles.CORPS
	return Roles.VIOLIN if wave_line < violin_max() else Roles.CORPS


## The piano on open floor `PIANO_FLOOR`, an elite one in the tier's second half.
func _floor_lets(role: StringName, elite: bool) -> bool:
	return role != Roles.PIANO or (floor_open(layout, PIANO_FLOOR) and (not elite or second_half))


## The ballerina's weight ×`t4/rehearsal` in the rehearsal hall.
func _weight_scale(role: StringName) -> float:
	return maxf(knob(&"t4/rehearsal"), 0.0) if role == Roles.BALLERINA and kind == REHEARSAL else 1.0


## «Колокол»: one three in the room's second wave (the only one's with one wave), in place
## of three of its ordinary slots - the corps first - from `t4/bell_from`, on its floor, in
## `t4/bell_room` of such rooms.
func _bell(rows: Array) -> void:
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


## A wave's corps no more than `t4/corps_max` (the rest of them go).
static func _cap_corps(wave: Array) -> void:
	var dancers := _of(wave, Roles.CORPS)
	while dancers.size() > corps_max():
		wave.erase(dancers.pop_back())


## `rows` with every role not in the game yet (LIVE) as its stand-in: the corps (an elite the
## institution's elite of its kind, STAND_INS_ELITE - the Nomenklatura man only on his floor
## of `layout`, else a typist); the corps itself not in the game - «Отдел» (OfficeForce, the
## plan: the slices pour one by one).
static func stand_in(rows: Array, place: RoomLayout = null) -> Array:
	var mass := Roles.CORPS if LIVE.has(Roles.CORPS) else Roles.DEPARTMENT
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role: StringName = enemy["role"]
			if not Roles.of_tier(TIER).has(role) or LIVE.has(role):
				continue
			if enemy.get("elite", false) and STAND_INS_ELITE.has(role):
				enemy["role"] = STAND_INS_ELITE[role]
				if enemy["role"] == Roles.NOMENKLATURA and not OfficeForce.open_floor(place):
					enemy["role"] = Roles.TYPIST
			else:
				enemy["role"] = mass
				enemy["elite"] = false
	return rows
