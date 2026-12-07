## Task 13 (rules §8д.1-6, D-048): the catalog of assemblies - kits
## (game/rooms/kits/<name>.tscn) the generator sets whole into the places of a
## room by the room's themes (§8д.5). 27 by the rules' table: per theme its
## small, medium and large ones, nine of them little scenes the world tells of
## itself. Each one's record is on its scene (Kit: theme, size_class, at_wall,
## cover, story, only_in, lamps); its things are the props of the tier, those
## still to come from Meshy (§8д.9) grey boxes of their size till their files
## come (KitItem).
class_name Assemblies
extends RefCounted

## The themes of §8д.5.
const KITCHEN := &"kitchen"
const FLATS := &"flats"
## The corridor's (the rules' «коридор»).
const HALL := &"hall"
const VENT := &"vent"
const TECH := &"tech"
const COMMON := &"common"
const THEMES: Array[StringName] = [KITCHEN, FLATS, HALL, VENT, TECH, COMMON]
const NAMES: Array[String] = [
	"kitchen_pots", "kitchen_sink", "kitchen_stove_row", "kitchen_dinner", "kitchen_commons",
	"flat_bundles", "flat_coats", "flat_barricade", "flat_kids", "flat_shelter",
	"hall_chute", "hall_mail", "hall_bench", "hall_repair", "hall_landing",
	"vent_fan", "vent_damper", "vent_open_duct", "vent_lair", "vent_guides_camp",
	"tech_valves", "tech_cabinets", "tech_generator", "tech_pump_room",
	"junk_crates", "junk_tyres", "junk_wrecks",
]

## A side of a place closer than this to a wall or a thing touches it (§8г.2:
## closer than this two things touch; R-55).
const TOUCH := 0.5
## Or a full way between them (§8г.2).
const WAY := 2.5
## Plan 26 (QA's trace of the night bot's seed 6): a hole's (a drop's, a hatch's,
## the shaft's) touch is closer - a gap over this lets a body flung over the
## hole's edge in, and the edge's body presses it into the thing.
const HOLE_TOUCH := 0.3
## Plan 26: sides overlapping by more than this face each other (facing_gap).
const FACING_SPAN := 0.01
## R-75: covers that break whole (Kit.break_class cover) in a fighting room at
## least - assemblies, and where its places hold too few the template's junk
## (layout.spare_junk) makes them up.
const MIN_BREAKING := 2
## §8д.4 (R-67): a cover hides the hero just behind it (this far) from a
## shooter this far off its other side, both on floor this free round.
const HIDE_BEHIND := 0.6
const HIDE_SHOOTER := 6.0
const HIDE_FREE := 0.4
const JUNK := "junk"
## The art bible's three layers of time: in every room a group of the future -
## the assemblies with the things of 2146 (§8д.6, in bold in its table).
const FUTURE: Array[String] = [
	"kitchen_commons", "flat_kids", "flat_shelter", "hall_mail", "hall_bench", "hall_landing",
	"vent_damper", "vent_lair", "vent_guides_camp", "tech_valves", "tech_cabinets", "tech_pump_room",
	"junk_crates", "junk_wrecks",
]
## Rules §8с.4 (task 21): the workshops' assemblies - tier 2's places alone
## take them (their themes are no tier 1 place's): the machines' row, the
## charging, the take-apart, the board of honour, the boiler room, the store.
## Out of NAMES (the 27 of §8д.6's table); catalog() is both.
const MACHINES := &"machines"
const CHARGING := &"charging"
const SCRAPYARD := &"scrapyard"
const HONOR := &"honor"
const BOILER := &"boiler"
const STORE := &"store"
## Rules §8яв.6а (task 24): tier 2's rests in the middle of it - the locker room.
const LOCKERS := &"lockers"
const T2_THEMES: Array[StringName] = [MACHINES, CHARGING, SCRAPYARD, HONOR, BOILER, STORE, LOCKERS]
const T2_NAMES: Array[String] = [
	"shop_bench", "shop_machine_row", "shop_line", "charge_post", "charge_bay",
	"scrap_pile", "scrap_bay", "scrap_yard", "honor_small", "honor_board",
	"boiler_valves", "boiler_unit", "boiler_room", "store_crates", "store_rack", "store_aisle",
	"locker_row", "soda_corner",
]
## Their group of the future (§8д.6): the tech of the AGI's era.
const T2_FUTURE: Array[String] = [
	"shop_bench", "shop_machine_row", "shop_line", "charge_post", "charge_bay",
	"scrap_pile", "scrap_bay", "scrap_yard",
]
## The inward normal of a place by the north wall (R-68: «стена в кадре»).
const NORTH := Vector2(0.0, 1.0)
## The obstacles' kind of an assembly (as a kit's: ObstacleLook draws it).
const PREFIX := "kit:"
## What the look names an assembly's node: Assembly_<name>.
const NODE_PREFIX := "Assembly_"

static var _info: Dictionary[String, Dictionary] = {}


## The record of assembly `name`: "theme", "size" (Kit.SIZE_*), "at_wall",
## "wall_in_frame" (by a north wall only), "cover", "story", "after_breakthrough"
## (§8н.11: set after breakthrough N only), "only_in" (ids of
## templates; empty: any), "variants" (2-3) and "block" (its obstacle before
## the props' scale). {} for no such one.
static func info(name: String) -> Dictionary:
	if not _info.has(name):
		var scene := Kit.scene_of(name)
		if scene == null:
			return {}
		var kit := scene.instantiate() as Kit
		_info[name] = {
			"theme": kit.theme, "size": kit.size_class, "at_wall": kit.at_wall,
			"wall_in_frame": kit.wall_in_frame,
			"cover": kit.cover, "story": kit.story, "only_in": kit.only_in.duplicate(),
			"after_breakthrough": kit.after_breakthrough,
			"variants": kit.variants(), "block": kit.block,
		}
		kit.free()
	return _info[name]


## Rules §8н.11: the assembly of `record` may be set now - its
## after_breakthrough no more than the breakthroughs so far.
static func available(record: Dictionary) -> bool:
	return int(record.get("after_breakthrough", 0)) <= MetaStore.breakthroughs()


## Its spot on the floor now - the block grown by the props' scale (PropScale)
## - about its root, facing +Z (its back at -z).
static func footprint(name: String) -> Rect2:
	var block: Vector2 = info(name).get("block", Vector2.ZERO) * PropScale.of_kit(name)
	return Rect2(-block * 0.5, block)


## Every assembly: the 27 of §8д.6 and the workshops' (§8с.4).
static func catalog() -> Array[String]:
	var out: Array[String] = NAMES.duplicate()
	out.append_array(T2_NAMES)
	return out


## An assembly of the art bible's future (FUTURE, T2_FUTURE).
static func is_future(name: String) -> bool:
	return FUTURE.has(name) or T2_FUTURE.has(name)


## The assemblies of `theme`, of `size` (Kit.SIZE_*; &"" any), in the catalog's order.
static func of_theme(theme: StringName, size: StringName = &"") -> Array[String]:
	var out: Array[String] = []
	for name in catalog():
		var record := info(name)
		if record.get("theme") == theme and (size == &"" or record.get("size") == size):
			out.append(name)
	return out



## Rules §8д.3-4 with R-67 and R-68: the room `layout` of the template `id`
## (plain or mirrored) set with its assemblies - one into each of its places
## (layout.places: {rect, size, wall}) by `seed` and the run's `picks` (what
## is set is recorded into them). An assembly of the place's size, of the
## room's themes or its passport's "also", only_in kept, one "at the wall"
## only at a wall, one with its story on the wall in frame only at the north
## one; none twice in a room, none where it stood in this place of the
## template (its mirrored twin) this run but where nothing else fits (R-74).
## Of those the ones the run has not set yet, then the ones set once, then the
## least set in a variant not seen; a cover in every fighting room but the net
## of ducts (its masses are its cover, R-67); one of the room's own theme, two
## covers that break whole in a fighting room, the template's junk making up
## (R-75). Each is an obstacle (PREFIX + name, its spot and yaw), a medium or a
## large one an island of its theme; layout.assemblies says {name, variant,
## place, rect, theme, yaw, obstacle}.
static func dress(layout: RoomLayout, id: StringName, picks: AssemblyPicks, seed: int) -> void:
	layout.assemblies = [] as Array[Dictionary]
	if layout.places.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var base := StringName(String(id).trim_suffix(AssemblyPicks.MIRRORED))
	var solids := solids_of(layout)
	# One by one into the places; each set is a thing the next ones keep off.
	var chosen: Array[String] = []
	var spots: Array = []
	for index in layout.places.size():
		var taken := _taken(solids, spots, -1)
		var name := _choose(layout, base, index, picks, chosen, taken, Callable(), rng)
		chosen.append(name)
		spots.append(_spot(name, layout.places[index], layout, taken, rng) if name != "" else [])
	# (Rules §8с.4: a place of tier 2 by its form.)
	var fight := RoomTemplates.is_fight_id(base)
	var is_cover := func(name: String) -> bool: return bool(info(name)["cover"])
	var own: StringName = layout.themes[0] if not layout.themes.is_empty() else &""
	var is_own := func(name: String) -> bool: return info(name)["theme"] == own
	var breaks := func(name: String) -> bool: return Kit.break_class_of(name) == RoomLayout.BREAK_COVER
	var is_future := func(name: String) -> bool: return Assemblies.is_future(name)
	# What the room must hold, in turn: a cover in every fighting room but the
	# net of ducts (its masses are its cover, R-67, §8д.4); one of its own theme
	# (its first: the kitchen's stoves, R-75); a group of the future (the art
	# bible's three layers of time - the islands' holo TV and immersion chair
	# went with them); two covers that break whole in a fighting room (R-75).
	var musts: Array = []
	if fight and RoomTemplates.form_of(base) != PlaceRooms.VENT_DUCTS:
		# (Only in a place it can hide the hero in: not one shut in a corner.)
		var hiding: Array[bool] = []
		for place: Dictionary in layout.places:
			hiding.append(hides(layout, place["rect"], solids))
		musts.append([is_cover, 1, func(index: int) -> bool: return hiding[index]])
	if own != &"":
		musts.append([is_own, 1])
	musts.append([is_future, 1])
	if fight:
		musts.append([breaks, MIN_BREAKING, Callable(), layout.spare_junk.is_empty()])
	for turn in musts.size():
		var held: Array = musts.slice(0, turn)
		# A place holding the last of a kind met before keeps it: what comes
		# into it then must be of that kind too.
		var keeps := func(index: int) -> Array:
			var out: Array = []
			for must: Array in held:
				var want: Callable = must[0]
				var at: Callable = must[2] if must.size() > 2 else Callable()
				if not at.is_null() and not at.call(index):
					continue
				var holders := 0
				for other in chosen.size():
					if chosen[other] != "" and want.call(chosen[other]) and (at.is_null() or at.call(other)):
						holders += 1
				if chosen[index] != "" and want.call(chosen[index]) and holders <= int(must[1]):
					out.append(want)
			return out
		var where: Callable = musts[turn][2] if (musts[turn] as Array).size() > 2 else Callable()
		var relax: bool = musts[turn][3] if (musts[turn] as Array).size() > 3 else true
		_ensure(layout, base, picks, chosen, spots, solids, rng, musts[turn][0], int(musts[turn][1]), keeps, where, relax)
	_reoffer(layout, base, picks, chosen, spots, solids, rng, musts)
	_pad(layout)
	for index in layout.places.size():
		var name := chosen[index]
		if name == "" or (spots[index] as Array).is_empty():
			continue
		var variant := _variant(name, picks, rng)
		var rect: Rect2 = spots[index][0]
		var yaw: float = spots[index][1]
		var record := info(name)
		var obstacle := layout.obstacles.size()
		layout.obstacles.append(rect)
		layout.obstacle_kinds.append(StringName(PREFIX + name))
		layout.obstacle_yaws.append(yaw)
		layout.obstacle_breaks.append(Kit.break_class_of(name))
		layout.obstacle_scales.append(PropScale.of_kit(name))
		if record["size"] != Kit.SIZE_SMALL:
			layout.islands.append({"theme": record["theme"], "members": PackedInt32Array([obstacle])})
		layout.assemblies.append({
			"name": StringName(name), "variant": variant, "place": index, "rect": rect,
			"theme": record["theme"], "yaw": yaw, "obstacle": obstacle,
		})
		if picks != null:
			picks.record(id, index, StringName(name), variant)
	if fight:
		_make_up_with_junk(layout)


## R-75: a fighting room whose assemblies (and things) hold fewer than
## MIN_BREAKING covers that break gets the template's junk (layout.spare_junk,
## {at, yaw}) one by one, each keeping the ways (a touch or 2.5 m), till it has.
static func _make_up_with_junk(layout: RoomLayout) -> void:
	var breaking := 0
	for index in layout.obstacles.size():
		if layout.obstacle_break(index) == RoomLayout.BREAK_COVER:
			breaking += 1
	var all := solids_of(layout)
	for spare: Dictionary in layout.spare_junk:
		if breaking >= MIN_BREAKING:
			return
		var rect := junk_rect(spare)
		if all.any(func(solid: Rect2) -> bool: return solid.intersects(rect)) or not keeps_the_ways(rect, layout, all):
			continue
		layout.obstacles.append(rect)
		layout.obstacle_kinds.append(StringName(PREFIX + JUNK))
		layout.obstacle_yaws.append(float(spare.get("yaw", 0.0)))
		layout.obstacle_breaks.append(Kit.break_class_of(JUNK))
		layout.obstacle_scales.append(PropScale.of_kit(JUNK))
		all.append(rect)
		breaking += 1


## The spot of a heap of junk of the template's (layout.spare_junk): its block
## at the props' scale, turned by its yaw to the nearest quarter, about `at`.
static func junk_rect(spare: Dictionary) -> Rect2:
	var block := Kit.block_of(JUNK) * PropScale.of_kit(JUNK)
	if posmod(roundi(float(spare.get("yaw", 0.0)) / 90.0), 2) == 1:
		block = Vector2(block.y, block.x)
	var at: Vector2 = spare["at"]
	return Rect2(at - block * 0.5, block)


## `count` of the room's places hold an assembly `want` says yes to where they
## can: the largest places first, in place of what was chosen there - a place
## whose assembly is the last of a kind met before (`keeps`: those kinds) only
## by one of those kinds too.
static func _ensure(layout: RoomLayout, base: StringName, picks: AssemblyPicks, chosen: Array[String], spots: Array, solids: Array[Rect2], rng: RandomNumberGenerator, want: Callable, count: int, keeps: Callable, where: Callable = Callable(), relax: bool = true) -> void:
	var have := 0
	for index in chosen.size():
		if chosen[index] != "" and want.call(chosen[index]) and (where.is_null() or where.call(index)):
			have += 1
	if have >= count:
		return
	var order := range(layout.places.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _area(layout.places[a]) > _area(layout.places[b]))
	# First nowhere taking into a place what stood in it this run (the twin's,
	# R-68); only when no place can, that one again (R-74) - unless `relax` is
	# off (the template's junk makes the breakables up).
	for strict: bool in ([true, false] if relax else [true]):
		for index: int in order:
			if have >= count:
				return
			if not where.is_null() and not where.call(index):
				continue
			var name := chosen[index]
			if name != "" and want.call(name):
				continue
			var kept: Array = keeps.call(index)
			var taken := _taken(solids, spots, index)
			var others := chosen.duplicate()
			others[index] = ""
			var all := func(candidate: String) -> bool:
				return want.call(candidate) and kept.all(func(kind: Callable) -> bool: return kind.call(candidate))
			var pick := _choose(layout, base, index, picks, others, taken, all, rng, strict)
			var moved := -1
			if pick == "" and not where.is_null():
				# The one that fits may stand in a place it is no use in (a cover
				# shut in a corner): it moves here, that place is chosen again.
				var useless := others.duplicate()
				for other in chosen.size():
					if other != index and not where.call(other) and kept.is_empty() and keeps.call(other).is_empty():
						useless[other] = ""
				pick = _choose(layout, base, index, picks, useless, taken, all, rng, strict)
				moved = chosen.find(pick)
			if pick != "":
				chosen[index] = pick
				spots[index] = _spot(pick, layout.places[index], layout, taken, rng)
				have += 1
				if moved >= 0 and moved != index:
					var rest := chosen.duplicate()
					rest[moved] = ""
					var again := _taken(solids, spots, moved)
					var name_again := _choose(layout, base, moved, picks, rest, again, Callable(), rng)
					chosen[moved] = name_again
					spots[moved] = _spot(name_again, layout.places[moved], layout, again, rng) if name_again != "" else []


## R-68 (task 27, §5: QA's run 13701, the mirrored kitchen - its kitchen_pots
## chosen first into its 4th place, flat_coats so into its 5th; a must took the
## 4th, kitchen_pots set nowhere, flat_coats twice): a pick a must took the
## place of is free again - each place chosen while it stood elsewhere takes the
## less set one that fits there now, when it meets every must the one there
## holds (their counts stay). No draw of `rng` but for a place that changes.
static func _reoffer(layout: RoomLayout, base: StringName, picks: AssemblyPicks, chosen: Array[String], spots: Array, solids: Array[Rect2], rng: RandomNumberGenerator, musts: Array) -> void:
	if picks == null:
		return
	for index in chosen.size():
		var name := chosen[index]
		if name == "" or (spots[index] as Array).is_empty():
			continue
		var held: Array[Callable] = []
		for must: Array in musts:
			var at: Callable = must[2] if must.size() > 2 else Callable()
			if (must[0] as Callable).call(name) and (at.is_null() or at.call(index)):
				held.append(must[0])
		var meets := func(other: String) -> bool: return held.all(func(want: Callable) -> bool: return want.call(other))
		var mine := _score(name, picks)
		var stood: Array = picks.stood_in(base, index)
		var taken := _taken(solids, spots, index)
		var better := candidates(layout, base, index, taken).filter(func(other: String) -> bool:
			return not chosen.has(other) and not stood.has(StringName(other)) and _score(other, picks) < mine and meets.call(other))
		if better.is_empty():
			continue
		var others := chosen.duplicate()
		others[index] = ""
		var pick := _choose(layout, base, index, picks, others, taken, meets, rng, true)
		if pick == "" or _score(pick, picks) >= mine:
			continue
		var spot := _spot(pick, layout.places[index], layout, taken, rng)
		if spot.is_empty():
			continue
		chosen[index] = pick
		spots[index] = spot


## §8д.4 (R-67, §8г.4): whether a cover standing in `rect` can hide the hero
## from a shooter whole - from one of its sides, the hero just behind it (0.6
## m) and a shooter 6 m off the other side both on free floor of the room
## (`solids` and its walls keep 0.4 m off them); the rays between pass through it.
static func hides(layout: RoomLayout, rect: Rect2, solids: Array[Rect2]) -> bool:
	var room := layout.bounds()
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var reach := absf(way.x) * rect.size.x * 0.5 + absf(way.y) * rect.size.y * 0.5
		var hero := rect.get_center() - way * (reach + HIDE_BEHIND)
		var shooter := rect.get_center() + way * (reach + HIDE_SHOOTER)
		var free := func(at: Vector2) -> bool:
			return room.grow(-HIDE_FREE).has_point(at) and not solids.any(func(solid: Rect2) -> bool: return solid.grow(HIDE_FREE).has_point(at))
		if free.call(hero) and free.call(shooter):
			return true
	return false


## What an assembly keeps off (R-55, §8г.2): the room's things and its holes -
## a hole counts as a body for a trap.
static func solids_of(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = layout.obstacles.duplicate()
	out.append_array(layout.drops)
	out.append_array(layout.hatches)
	if layout.has_shaft():
		out.append(layout.shaft)
	return out


## `solids` with the spots set so far, but place `but`'s.
static func _taken(solids: Array[Rect2], spots: Array, but: int) -> Array[Rect2]:
	var out := solids.duplicate()
	for index in spots.size():
		if index != but and not (spots[index] as Array).is_empty():
			out.append(spots[index][0])
	return out


## The assemblies that may stand in place `index` of `layout` (template
## `base`): its size, the room's themes and "also", only_in, the wall's marks,
## and a spot in it keeps the ways (spots()) off `solids` (solids_of() when
## empty). In the catalog's order.
static func candidates(layout: RoomLayout, base: StringName, index: int, solids: Array[Rect2] = []) -> Array[String]:
	var place: Dictionary = layout.places[index]
	var also: Array = PlaceRooms.passport(base).get("also", [])
	var wall: Vector2 = place.get("wall", Vector2.ZERO)
	var keep_off := solids if not solids.is_empty() else solids_of(layout)
	var out: Array[String] = []
	for name in catalog():
		var record := info(name)
		if record["size"] != place["size"]:
			continue
		if not layout.themes.has(record["theme"]) and not also.has(name):
			continue
		var only: Array = record["only_in"]
		if not only.is_empty() and not only.has(base):
			continue
		if bool(record["at_wall"]) and wall == Vector2.ZERO:
			continue
		if not available(record):
			continue
		if bool(record["wall_in_frame"]) and not wall.is_equal_approx(NORTH):
			continue
		if spots(name, place, layout, keep_off).is_empty():
			continue
		out.append(name)
	return out


## R-68's order for place `index`: not in the room yet (`chosen`), not where it
## stood in this place this run; then the run's unseen, its once set, the least
## set in a variant not seen yet, the least set. Where only what stood there
## fits (a place of one candidate: the red corner's and the gallery's large
## ones, the pump room, the guides' camp), the twin takes it again - in a
## variant the run has not seen when it has one (_variant; R-74) - not when
## `strict`. Only ones `want` says yes to when it is given. "" when none may
## stand there.
static func _choose(layout: RoomLayout, base: StringName, index: int, picks: AssemblyPicks, chosen: Array, solids: Array[Rect2], want: Callable, rng: RandomNumberGenerator, strict: bool = false) -> String:
	var stood: Array = picks.stood_in(base, index) if picks != null else []
	var fitting := candidates(layout, base, index, solids).filter(func(name: String) -> bool:
		return not chosen.has(name) and (want.is_null() or want.call(name)))
	var fresh := fitting.filter(func(name: String) -> bool: return not stood.has(StringName(name)))
	var pool: Array = fresh if not fresh.is_empty() or strict else fitting
	var best: Array[String] = []
	var best_score := INF
	for name: String in pool:
		var score := _score(name, picks)
		if score < best_score:
			best_score = score
			best = [name]
		elif score == best_score:
			best.append(name)
	if best.is_empty():
		return ""
	return best[rng.randi_range(0, best.size() - 1)]


## Lower first: never set this run, set once, then by how many times - one with
## a variant not seen yet before one with none.
static func _score(name: String, picks: AssemblyPicks) -> float:
	if picks == null:
		return 0.0
	var times := picks.count(StringName(name))
	if times < 2:
		return float(times)
	var fresh := false
	for variant in int(info(name)["variants"]):
		fresh = fresh or not picks.has_variant(StringName(name), variant)
	return 2.0 + float(times) * 2.0 + (0.0 if fresh else 1.0)


## A variant the run has not seen `name` in, else any.
static func _variant(name: String, picks: AssemblyPicks, rng: RandomNumberGenerator) -> int:
	var all := int(info(name)["variants"])
	var fresh: Array[int] = []
	for variant in all:
		if picks == null or not picks.has_variant(StringName(name), variant):
			fresh.append(variant)
	if fresh.is_empty():
		return rng.randi_range(0, all - 1)
	return fresh[rng.randi_range(0, fresh.size() - 1)]


## The yaw a kit's front faces `inward` at (as the kits': its front from +Z,
## 180 north, -90 east, 90 west).
static func _facing(inward: Vector2) -> float:
	if inward.y < -0.5:
		return 180.0
	if inward.x > 0.5:
		return -90.0
	if inward.x < -0.5:
		return 90.0
	return 0.0


## Rules §8д.3, R-68 п. 27: where in `place` `name` may stand - [[its spot,
## its yaw], ...]. By a wall it faces into the room, its back on the wall; in
## the middle along or across. A smaller one than its place lies flush to a
## side of it on each axis (a corner of it), never in its middle; and every
## gap it leaves to the room's walls and to `solids` is a touch (under TOUCH)
## or a full way (WAY) - the place's slack never opens a trap (R-55, §8г.2).
static func spots(name: String, place: Dictionary, layout: RoomLayout, solids: Array[Rect2]) -> Array:
	var rect: Rect2 = place["rect"]
	var foot := footprint(name).size
	var wall: Vector2 = place.get("wall", Vector2.ZERO)
	var yaws: Array[float] = []
	if wall != Vector2.ZERO:
		yaws.append(_facing(wall))
	else:
		yaws.append_array([0.0, 180.0, 90.0, -90.0])
	var out: Array = []
	for yaw in yaws:
		var size := foot if is_zero_approx(fmod(absf(yaw), 180.0)) else Vector2(foot.y, foot.x)
		if size.x > rect.size.x + 0.001 or size.y > rect.size.y + 0.001:
			continue
		var xs := _flush(rect, size, 0, wall)
		var ys := _flush(rect, size, 1, wall)
		for x in xs:
			for y in ys:
				var spot := Rect2(Vector2(x, y), size)
				if keeps_the_ways(spot, layout, solids):
					out.append([spot, yaw])
	return out


## The starts along `axis` of a thing `size` flush to a side of `rect`: the
## wall's side alone at a wall across that axis.
static func _flush(rect: Rect2, size: Vector2, axis: int, wall: Vector2) -> Array[float]:
	var low := rect.position[axis]
	var high := rect.end[axis] - size[axis]
	var out: Array[float] = []
	if wall[axis] > 0.5 or is_equal_approx(low, high):
		out.append(low)
	elif wall[axis] < -0.5:
		out.append(high)
	else:
		out.append_array([low, high])
	return out


## Every gap of `rect` to the room's walls and to `solids` a touch or a way -
## a gap across free floor: one with another solid in it (a mass cut into
## several rects, a wall behind a mass) is none.
static func keeps_the_ways(rect: Rect2, layout: RoomLayout, solids: Array[Rect2]) -> bool:
	var all := solids.duplicate()
	all.append_array(walls_of(layout))
	var holes := holes_of(layout)
	for solid in all:
		var touch := HOLE_TOUCH if holes.has(solid) else TOUCH
		if not _touch_or_way(apart(rect, solid), touch) and not shielded(rect, solid, all):
			return false
	return true


## Plan 26 (R-55, the lead): how far apart `a` and `b` stand face to face -
## their sides across from each other over more than FACING_SPAN; INF when
## they meet corner to corner only (no pocket: a body slips out either way).
static func facing_gap(a: Rect2, b: Rect2) -> float:
	for axis in 2:
		var across := 1 - axis
		var low := maxf(a.position[across], b.position[across])
		var high := minf(a.end[across], b.end[across])
		if high - low > FACING_SPAN:
			return maxf(0.0, maxf(a.position[axis] - b.end[axis], b.position[axis] - a.end[axis]))
	return INF


## The room's holes: its drops, its hatches, its shaft.
static func holes_of(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = layout.drops.duplicate()
	out.append_array(layout.hatches)
	if layout.has_shaft():
		out.append(layout.shaft)
	return out


## The room's walls as solids a metre thick round its floor.
static func walls_of(layout: RoomLayout) -> Array[Rect2]:
	var half := layout.size * 0.5
	return [
		Rect2(-half.x - 1.0, -half.y - 1.0, layout.size.x + 2.0, 1.0),
		Rect2(-half.x - 1.0, half.y, layout.size.x + 2.0, 1.0),
		Rect2(-half.x - 1.0, -half.y, 1.0, layout.size.y),
		Rect2(half.x, -half.y, 1.0, layout.size.y),
	] as Array[Rect2]


## Whether the floor between `rect` and `solid` holds another of `others`: the
## gap between them is then no free one.
## Across from each other (their sides overlapping along one axis) the gap is
## barred by one that covers it all along that axis; corner to corner, by one
## in the floor between the corners.
static func shielded(rect: Rect2, solid: Rect2, others: Array[Rect2]) -> bool:
	var between := Rect2()
	var across := -1
	for axis in 2:
		var low := maxf(rect.position[axis], solid.position[axis])
		var high := minf(rect.end[axis], solid.end[axis])
		if low < high:
			across = axis
		else:
			# Apart along this axis: the floor between their sides.
			low = minf(rect.end[axis], solid.end[axis])
			high = maxf(rect.position[axis], solid.position[axis])
		between.position[axis] = low
		between.size[axis] = high - low
	for other in others:
		if other == solid:
			continue
		if across >= 0:
			var gap := 1 - across
			var covers := other.position[across] <= between.position[across] + 0.01 and other.end[across] >= between.end[across] - 0.01
			var in_gap := other.position[gap] < between.end[gap] - 0.01 and other.end[gap] > between.position[gap] + 0.01
			if covers and in_gap:
				return true
		else:
			# (Two things touching leave no floor between: an empty rect, and Rect2
			# errors on a negative size - meat_proxies.gd's calls found it.)
			var inner := between.grow(-0.01)
			if inner.size.x > 0.0 and inner.size.y > 0.0 and other.intersects(inner):
				return true
	return false


static func _touch_or_way(gap: float, touch: float = TOUCH) -> bool:
	return gap < touch or gap >= WAY - 0.001


## The least distance between two rects (0 when they touch or overlap).
static func apart(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


## One of the spots of `name` in `place` drawn by `rng`; [] for none.
static func _spot(name: String, place: Dictionary, layout: RoomLayout, solids: Array[Rect2], rng: RandomNumberGenerator) -> Array:
	var all := spots(name, place, layout, solids)
	if all.is_empty():
		return []
	return all[rng.randi_range(0, all.size() - 1)]


static func _area(place: Dictionary) -> float:
	var rect: Rect2 = place["rect"]
	return rect.get_area()


## The layout's obstacle lists as long as its obstacles.
static func _pad(layout: RoomLayout) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	while layout.obstacle_scales.size() < layout.obstacles.size():
		layout.obstacle_scales.append(0.0)
