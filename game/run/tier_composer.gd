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
## The mass role: laid first, one by one into the wave with most free slots, no more than mass_max() a wave
## (the clerks of «Отдел», the corps de ballet); its share of the ordinary slots - _mass_share().
var mass: StringName
var mass_cap: StringName
var mass_share: StringName
## The line role: laid one a wave in turn, no more than line_max a wave (the typist, the violinist); its share
## of the ordinary slots and its cap a wave by knob.
var line: StringName
var line_share: StringName
var line_cap: StringName
## True when an elite of the line role counts in its wave's cap.
var line_elites: bool = false
## The specials drawn by weight, in the registry's order: role -> its weight's knob (its row's: RoleDef.mix).
var mix: Dictionary[StringName, StringName] = {}
## The most of a special in a room: role -> its knob (RoleDef.most).
var caps: Dictionary[StringName, StringName] = {}
## The fighting room from which a role comes (RoleDef.from_room; 1 for a role not of the tier).
var from_room: Dictionary[StringName, int] = {}
## True once mix, caps and from_room are read from the tier's rows (_read_roles).
var _rows_read: bool = false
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
## A crowded room (the institution's typists' or dense room, the palace's by its count): the music's
## (MusicVariants.crowded), tier 3's typists' cap (TypistGate).
var crowded: bool = false


## `rows` of a fighting room with the tier's roles (in place, also returned): the elites, the mass, the line,
## the specials, then the tier's own passes (_before_cap), the mass's cap a wave, the rest (_after_cap).
## `draw_seed`: the room's draw; -1 - from the rows themselves (the run's draws made them). `decree`: the
## room has a decree.
func compose(rows: Array, p_ordinal: int, p_second_half: bool, path: StringName, p_layout: RoomLayout, draw_seed: int = -1, decree: bool = false) -> Array:
	rng.seed = draw_seed if draw_seed >= 0 else _seed_of(rows, p_ordinal, path, p_layout)
	ordinal = p_ordinal
	second_half = p_second_half
	layout = p_layout
	_read_roles()
	_begin(decree)
	line_max = maxi(roundi(tuned(_line_cap())), 0)
	var waves := WaveSlot.of_rows(rows)
	_give_out(waves)
	_before_cap(waves, path)
	for wave: Array in waves:
		_cap_mass(wave)
	_after_cap(waves)
	WaveSlot.into_rows(waves, rows)
	return rows


## The mass a wave at most.
func mass_max() -> int:
	return maxi(roundi(tuned(mass_cap)), 1)


## One more `role` given out in the room.
func add(role: StringName) -> void:
	counts[role] = counts.get(role, 0) + 1


## True when `role` may come by now (from_room, _from).
func met(role: StringName) -> bool:
	_read_roles()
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
	_read_roles()
	if role == first_one and at <= from_room[first_one]:
		return FIRST_MET
	return roundi(tuned(caps[role])) if caps.has(role) else NO_CAP


## The weight of a special in the draw (its mix knob, times _weight_scale).
func weight(role: StringName) -> float:
	_read_roles()
	if not mix.has(role):
		return 0.0
	return maxf(tuned(mix[role]), 0.0) * _weight_scale(role)


## The tier's knob `key` - its own, or one a role's row names (its default its owner's: Knob).
func tuned(key: StringName) -> float:
	return Tuning.f(key, tuning[key] if tuning.has(key) else Knob.default_of(key))


## The tier's roles' draw from their rows (Roles): the specials, their caps, the rooms they come from - once.
func _read_roles() -> void:
	if _rows_read:
		return
	_rows_read = true
	mix = {}
	caps = {}
	from_room = {}
	for role: StringName in Roles.of_tier(tier):
		var def := Roles.of(role)
		from_room[role] = def.from_room
		if def.mix != &"":
			mix[role] = def.mix
		if def.most != &"":
			caps[role] = def.most


## The room's roles by shares - the elites first, then the mass, the line, the specials.
func _give_out(waves: Array[Array]) -> void:
	var by_wave: Array[Array] = []
	var total := 0
	for wave: Array in waves:
		var own: Array[WaveSlot] = []
		for slot: WaveSlot in wave:
			if slot.elite:
				slot.role = _elite_role(Roles.in_place_of(slot.role, tier))
				add(slot.role)
			else:
				slot.role = &""
				own.append(slot)
		total += own.size()
		by_wave.append(own)
	if total == 0:
		return
	_lay_mass(by_wave, maxi(roundi(float(total) * clampf(_mass_share(), 0.0, 1.0)), 1))
	_lay_line(waves, by_wave, _line_count(total))
	for index in waves.size():
		var wave: Array = waves[index]
		wave_line = _line_in(wave)
		for slot: WaveSlot in by_wave[index]:
			if slot.role == &"":
				slot.role = _special(_of(wave, mass).size())
				add(slot.role)
				if slot.role == line:
					wave_line += 1


## `count` of the mass one by one into the wave with most free slots, under the wave's cap.
func _lay_mass(by_wave: Array[Array], count: int) -> void:
	for each in count:
		var best := -1
		var best_room := 0
		for index in by_wave.size():
			var open := _unset(by_wave[index]).size()
			var massed := by_wave[index].filter(func(slot: WaveSlot) -> bool: return slot.role == mass).size()
			if open > best_room and massed < mass_max():
				best = index
				best_room = open
		if best < 0:
			return
		(_unset(by_wave[best])[0] as WaveSlot).role = mass
		add(mass)


## `count` of the line one a wave in turn, no more than line_max a wave.
func _lay_line(waves: Array[Array], by_wave: Array[Array], count: int) -> void:
	var placed := 0
	var progress := true
	while placed < count and progress:
		progress = false
		for index in by_wave.size():
			if placed >= count:
				return
			var open := _unset(by_wave[index])
			if open.is_empty() or _line_in(waves[index]) >= line_max:
				continue
			(open[0] as WaveSlot).role = line
			add(line)
			placed += 1
			progress = true


## The line role in `wave` (its elites too where line_elites).
func _line_in(wave: Array) -> int:
	if line_elites:
		return wave.filter(func(slot: WaveSlot) -> bool: return slot.role == line).size()
	return _of(wave, line).size()


## An elite's role: `wanted` when it may come elite (Roles.may_be_elite) and fits, else one of them drawn by
## the specials' weights, else the line role (an elite is never the mass).
func _elite_role(wanted: StringName) -> StringName:
	if Roles.may_be_elite(wanted, tier) and (wanted == line or fits(wanted, true)):
		return wanted
	var drawn := _draw(true)
	return drawn if drawn != &"" else line


## A special for an ordinary slot; none fits - the mass while the wave holds fewer than mass_max()
## (`massed`: the wave's now), else the line while the wave has room, else the mass (cut to mass_max() after).
func _special(massed: int) -> StringName:
	var drawn := _draw(false)
	if drawn != &"":
		return drawn
	if massed < mass_max():
		return mass
	return line if wave_line < line_max else mass


## A wave's mass no more than mass_max() (the rest of it goes).
func _cap_mass(wave: Array) -> void:
	var massed := _of(wave, mass)
	while massed.size() > mass_max():
		var last: WaveSlot = massed.pop_back()
		_erase(wave, last)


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

## The room's draw from its rows, its number, its path, its place.
func _seed_of(rows: Array, at: int, path: StringName, place: RoomLayout) -> int:
	return hash([rows, at, path, String(place.id) if place != null else ""])


## The room begins: its kind (`decree`: it has a decree).
func _begin(_decree: bool) -> void:
	kind = &"plain"


## The knob of the line role's cap a wave in this room.
func _line_cap() -> StringName:
	return line_cap


## The mass's share of the room's ordinary slots (0..1).
func _mass_share() -> float:
	return tuned(mass_share)


## How many of the room's `total` ordinary slots the line takes.
func _line_count(total: int) -> int:
	return roundi(float(total) * tuned(line_share))


## The tier's passes after the roles are given out, before the mass's cap (`path`: the room's).
func _before_cap(_waves: Array[Array], _path: StringName) -> void:
	pass


## The tier's passes after the mass's cap.
func _after_cap(_waves: Array[Array]) -> void:
	pass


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

## Takes out of `wave` the first slot that reads as `slot` (WaveSlot.as_row): a wave's rows were taken out by
## their contents, and two alike rows are one to the waves - which of them goes keeps their order.
static func _erase(wave: Array, slot: WaveSlot) -> void:
	var row := slot.as_row()
	for index in wave.size():
		if (wave[index] as WaveSlot).as_row() == row:
			wave.remove_at(index)
			return


## The slots of `slots` with no role yet.
static func _unset(slots: Array) -> Array:
	return slots.filter(func(slot: WaveSlot) -> bool: return slot.role == &"")


## The ordinary slots of `wave` of `role`.
static func _of(wave: Array, role: StringName) -> Array:
	return wave.filter(func(slot: WaveSlot) -> bool: return slot.role == role and not slot.elite)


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

