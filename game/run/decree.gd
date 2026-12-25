## A decree (rules §8ям): a fighting room with a condition - it changes how the fight goes, not what it gives.
## Each is its own script res://run/decrees/<id>.gd (SCRIPT_PATH, no class_name; or one given a level:
## TierDef.give_decree), its order and bans in it (OWN_ORDER, OWN_NOT_ON); the director calls, in order:
## templates(), shape(), compose(), begin(), tick(), holds_clear(), cleared(), end() (an override calls super()).
class_name Decree
extends Node

## release(): the decree that held the room lets it go (the director's part clears the room if none holds it).
signal released
## ask_waves_again(): the room cleared, its table of waves once more (§8яэ.6, «Сверхурочные»).
signal waves_asked
## §8яэ: tell_count() - the decree's live count, "" none: its mark on the HUD shows it (the overlay hears it).
signal count_told(text: String)

const RunLive := preload("res://run/run_live.gd")
## §8ям.1: the ordinary fighting rooms - a decree's; never an elite room (but one a full alarm adds: fits_room), a
## rest, an event, a boss, the stairs or the vents' own rules.
const ROOM_TYPES: Array[StringName] = [Tiers.SKIRMISH, Tiers.FIGHT, Tiers.HORDE]
## A decree's own file says (constants read by name, docs/engineering.md §14 П4): ORDER - its place in §8ям.4's order
## (`decree/force` N, 1 the first: §8ям.6-12а, then §8яэ.3's); NOT_ON - the room types it never takes beside
## §8ям.1's (§8ян.6); KNOBS - its own knobs. Which tiers it is open on lives only in TierDef.decrees.
const OWN_ORDER := "ORDER"
const OWN_NOT_ON := "NOT_ON"
## The place of a decree whose file says none: after every one that does.
const ORDER_NONE := 1000
const SCRIPT_PATH := "res://run/decrees/%s.gd"
## §8ям.3: keys of the strings table: the plate's name and
## one-line rule, the boards' lines as the hero comes in (N from 1 while the
## table has it).
const RULE_KEY := "DECREE_%s_RULE"
const BOARD_KEY := "DECREE_%s_BOARD_%d"
## The most board lines looked for.
const BOARD_MAX := 9
## §8ям.2-3: its name, its sign and the Housekeeper's amber live in rooms/decree_look.gd, below the run (the doors
## paint them); the HUD reads them there. Here only the strings' key part of its rule and boards.
const SIGNS := preload("res://rooms/decree_look.gd")
const GROUP := &"decrees"
## The tag of a decree's blow that lays the room's rest down at its end
## («Приём по записи»): their deaths are no kills of the hero's (fight.gd).
const DISMISS_TAG := &"decree_dismiss"
const TUNING: Dictionary[StringName, float] = {
	## 0: the plan lays none (the tests' default); F1's force still works.
	&"decree/enabled": 1.0,
	## From 1: that decree (in_order) in every fighting room from now on, this one too; 0 none.
	&"decree/force": 0.0,
	## §8ям.1: decrees on any path through a tier.
	&"decree/per_tier": 2.0,
}

## A test's own script for an id (in place of SCRIPT_PATH's); cleared by the test.
static var scripts: Dictionary[StringName, Script] = {}

var id: StringName = &""
var director: RunLive
var arena: Arena
var player: Node3D
var waves: WaveDirector
## The run's enemies' scenes by role (setup: the director's, the same dictionary).
var enemy_scenes: Dictionary[StringName, PackedScene] = {}
## The run's drum (setup); null - a run with none.
var drum: DrumController
## The room's table of waves (lists of {role, elite}) as the director made it, given just before begin().
var room_waves: Array = []
## The room's layout (built from it by begin()).
var layout: RoomLayout
## The room's own draws (the run's seed, tier and room).
var rng := RandomNumberGenerator.new()
## §8ям.5: what the record keeps of the room - name -> number (count()).
var counters: Dictionary = {}

var _begun := false
var _ended := false
var _owned: Array[Node] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The frame's knobs and every decree's own (`const KNOBS := {key: default}`
## in its script): F1 lists them from the first frame.
static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	for decree in in_order():
		var knobs := knobs_of(decree)
		for key: StringName in knobs:
			Tuning.f(key, float(knobs[key]))


## `decree`'s script (a test's own first), null when it is not there.
static func _script_of(decree: StringName) -> Script:
	if not exists(decree):
		return null
	return scripts[decree] if scripts.has(decree) else load(_own_path(decree)) as Script


## The game's decrees - every one open on a level (TierDef.decree_ids: its rows' and the ones given at run time)
## whose script is there - in §8ям.4's order (each one's ORDER in its file; ties by id).
static func in_order() -> Array[StringName]:
	var out: Array[StringName] = []
	for decree in TierDef.decree_ids():
		if exists(decree):
			out.append(decree)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		return _order_of(a) < _order_of(b) or (_order_of(a) == _order_of(b) and String(a) < String(b)))
	return out


## §8ям.4: `decree`'s place in the order - its file's ORDER (ORDER_NONE for none).
static func _order_of(decree: StringName) -> int:
	return _own(decree, OWN_ORDER, ORDER_NONE) as int


## §8ян.6: the room types `decree` never takes beside §8ям.1's - its file's NOT_ON ([] for none).
static func _not_on(decree: StringName) -> Array:
	return _own(decree, OWN_NOT_ON, []) as Array


## A constant `what` of `decree`'s own file (its folder's or the one given a level), `none` without it - never a
## test's stand-in script (scripts) in its place: the order and the bans are the decree's.
static func _own(decree: StringName, what: String, none: Variant) -> Variant:
	var path := _own_path(decree)
	if decree == &"" or not ResourceLoader.exists(path):
		return none
	return _constants_of(load(path) as Script).get(what, none)


## The constants a decree's script says of itself (ORDER, NOT_ON, KNOBS), by their names; {} for no script.
static func _constants_of(script: Script) -> Dictionary:
	return script.get_script_constant_map() if script != null else {}


## The path of `decree`'s own file: the one given a level (TierDef.give_decree), else SCRIPT_PATH's.
static func _own_path(decree: StringName) -> String:
	var given := TierDef.given_decree_path(decree)
	return given if given != "" else SCRIPT_PATH % decree


## `decree`'s own knobs and their defaults ({} for none).
static func knobs_of(decree: StringName) -> Dictionary:
	var script := _script_of(decree)
	return _constants_of(script).get("KNOBS", {}) as Dictionary


## The plan lays decrees (`decree/enabled`).
static func enabled() -> bool:
	return tuned(&"decree/enabled") >= 0.5


## F1's decree (`decree/force`, from 1), &"" for none.
static func forced() -> StringName:
	var index := roundi(tuned(&"decree/force"))
	var all := in_order() if index >= 1 else ([] as Array[StringName])
	return all[index - 1] if index >= 1 and index <= all.size() else &""


## The decrees open on `tier` whose scripts are there, in their order (in_order) - the plan's (TierDef.decrees: §8ям.1,
## one set for tiers 1-2, another for tiers 3-4).
static func open_on(tier: int) -> Array[StringName]:
	var own := Tiers.def(tier).decrees
	return in_order().filter(func(decree: StringName) -> bool: return own.has(decree))


## §8ям.1 with §8яэ.3: the decrees the plan lays on any path through `tier` -
## `decree/per_tier`; a tier with its own number (TierDef.decrees_own_count) its t<N>/decrees (t3/decrees, t4/decrees).
static func per_tier(tier: int) -> int:
	var def := Tiers.def(tier)
	return roundi(def.knob("decrees") if def.decrees_own_count else tuned(&"decree/per_tier"))


## §8ям.1: no two decrees in a row, never the tier's first fighting room - but on
## tiers 3-4 (§8яэ.3: «почти каждая комната» - every ordinary fighting room may: TierDef.decrees_apart).
static func apart(tier: int) -> bool:
	return Tiers.def(tier).decrees_apart


## A room of `type` may have a decree (§8ям.1).
static func fits(type: StringName) -> bool:
	return ROOM_TYPES.has(type)


## A room of `type` may have `decree` (§8ям.1, §8ян.6: fits(), and none of its file's NOT_ON); `added` - as one a full
## alarm adds (§8яю.2): a room with an elite too.
static func fits_room(decree: StringName, type: StringName, added: bool = false) -> bool:
	return (fits(type) or added and type == Tiers.ELITE) and not _not_on(decree).has(type)


## §8ян.6, the plan's pick (TierPlan.lay_decrees, fix_decrees): out of `ids` the
## first in their order that may lie in a room of `type` (fits_room), taken
## from them; &"" none, `ids` as they were.
static func take_fitting(ids: Array[StringName], type: StringName) -> StringName:
	for at in ids.size():
		if fits_room(ids[at], type):
			return ids.pop_at(at)
	return &""


## `decree` is open on a level (TierDef.decree_ids) and its script is there (a test's own, or its own file).
static func exists(decree: StringName) -> bool:
	if decree == &"" or not TierDef.decree_ids().has(decree):
		return false
	return scripts.has(decree) or ResourceLoader.exists(_own_path(decree))


## A new decree of `decree` (not in the tree yet); null when its script is not there.
static func make(decree: StringName) -> Decree:
	if not exists(decree):
		return null
	var script := _script_of(decree)
	var made := (script as GDScript).new() as Decree if script is GDScript else null
	if made == null:
		return null
	made.id = decree
	made.name = "Decree_" + String(decree)
	return made


static func rule_key(decree: StringName) -> StringName:
	return StringName(RULE_KEY % SIGNS.key_part(decree))


## The plate's one-line rule of `decree`.
static func rule_of(decree: StringName) -> String:
	return Strings.of(rule_key(decree))


## The boards' lines of `decree` as the hero comes in: DECREE_<ID>_BOARD_<N>, N
## from 1 while the table has it.
static func board_keys(decree: StringName) -> Array[StringName]:
	return _numbered_keys(StringName(BOARD_KEY.replace("%s", SIGNS.key_part(decree))))


## §8ям.3: one of the boards' lines of `decree` by `rng`; "" with none.
static func board_line(decree: StringName, rng: RandomNumberGenerator) -> String:
	var keys := board_keys(decree)
	return Strings.world(keys[rng.randi_range(0, keys.size() - 1)]) if not keys.is_empty() else ""


## Keys `pattern` % N (one "%d" in it), N from 1 while the strings table has it
## (Strings.of gives the key itself for none) - DECREE_<ID>_BOARD_%d and the like.
static func _numbered_keys(pattern: StringName, most: int = BOARD_MAX) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in range(1, most + 1):
		var key := StringName(String(pattern) % n)
		if Strings.of(key) == String(key):
			break
		out.append(key)
	return out


## Called by the director before templates(): the room this decree is for, the run's enemies' scenes and drum.
func setup(p_director: RunLive, p_arena: Arena, p_player: Node3D, p_waves: WaveDirector, room_seed: int,
		p_scenes: Dictionary[StringName, PackedScene], p_drum: DrumController) -> void:
	director = p_director
	arena = p_arena
	player = p_player
	waves = p_waves
	enemy_scenes = p_scenes
	drum = p_drum
	rng.seed = room_seed


# --- the hooks (a decree overrides what it needs) ---------------------------------

## The places a room with this decree takes on `path` of `tier` (RoomTemplates
## ids); empty - the path's own, as always.
func templates(_path: StringName, _tier: int) -> Array[StringName]:
	return []


## Each wave of the room this many times larger (TierPlan.waves_of's density,
## the room's mix of roles as ever; with tier 2's late density); 1 - as always.
func wave_density() -> float:
	return 1.0


## §8ям.12а: the room's waves (lists of {role, elite}) as the table made them on
## `tier` (RunDirector.Services.RoomsPart.tier_waves, all of a fighting room's: the specials, the
## workshops' roles, the fixers) - its own in their place; as they are by default.
func compose(rows: Array, _tier: int) -> Array:
	return rows


## Before the room is built: its layout, made and laid (tier 2's machines too).
func shape(_layout: RoomLayout) -> void:
	pass


## The room built, the first wave on its way.
func begin() -> void:
	pass



## Every physics frame of the fight.
func tick(_delta: float) -> void:
	pass


## True keeps the room fighting with its waves all down, till release().
func holds_clear() -> bool:
	return false


## True where its water stands at `at` (the hero's step there splashes, hero_world_sounds.gd); «Потоп»'s.
func in_water(_at: Vector3) -> bool:
	return false


## The fight over: the doors open.
func cleared() -> void:
	pass


## The room left. An override calls super() - the knobs and the nodes back.
func end() -> void:
	Tuning.remove_modifiers(source())
	for node in _owned:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			drop(node)
	_owned.clear()


## `node` gone (a decree's own, the decree itself): in the tree queued - it
## leaves at its frame's end, as the room's things do; out of it with no
## parent freed at once - nothing else will (unhooked first and queued, a node
## could outlive the process); out of it under a parent
## queued - that parent's going takes it anyway.
static func drop(node: Node) -> void:
	if node.is_inside_tree() or node.get_parent() != null:
		node.queue_free()
	else:
		node.free()


## What the playtest record keeps (§8ям.5).
func record() -> Dictionary:
	var out := {"id": String(id)}
	out.merge(counters)
	return out


# --- for the decrees -----------------------------------------------------------------

## One of this decree's own knobs (its script's KNOBS) as F1 has it now.
func knob(key: StringName) -> float:
	var knobs: Dictionary = _constants_of(get_script() as Script).get("KNOBS", {})
	return Tuning.f(key, float(knobs.get(key, 0.0)))


## The modifier source of this decree's knobs (taken away at end()).
func source() -> StringName:
	return StringName("decree/" + String(id))


## A knob changed while the room lasts: Tuning.add_modifier under source().
func modify(key: StringName, op: Tuning.Op, value: float) -> void:
	Tuning.add_modifier(source(), key, op, value)


## `node` under `parent` (the room's geometry by default; else this decree),
## freed at end().
func own(node: Node, parent: Node = null) -> Node:
	if parent == null:
		parent = geometry()
	if parent == null:
		parent = self
	parent.add_child(node)
	_owned.append(node)
	return node


## The room's geometry node (rebuilt with the room), null outside one.
func geometry() -> Node3D:
	return arena.get_node_or_null(^"Geometry") as Node3D if is_instance_valid(arena) else null


## `counters[what]` += `by`.
func count(what: String, by: float = 1.0) -> void:
	counters[what] = float(counters.get(what, 0.0)) + by


## §8яэ: a decree's live count ("" none) - still on the room's boards (a running line at 2.5 signs a second
## would not tell it) and by its mark on the HUD (count_told): the text of `key` with `values` in it.
func tell_count(key: StringName, values: Dictionary) -> void:
	for board in _boards():
		board.show_still(Strings.put(Strings.world(key), values, Strings.LANGUAGES.SOURCE))
	if is_inside_tree():
		count_told.emit(Strings.fill(key, values))


## §8яэ: an event of the decree - the boards run again, the line first as a reaction (the text of `key`).
func tell_event(key: StringName) -> void:
	for board in _boards():
		board.still = false
		board.react(Strings.world(key))


## The room's LED boards.
func _boards() -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	if not is_inside_tree() or not is_instance_valid(arena):
		return out
	for node in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if node is LedBoard and arena.is_ancestor_of(node):
			out.append(node as LedBoard)
	return out


## Lets the room go (after holds_clear() turned false): it clears now.
func release() -> void:
	if is_instance_valid(director):
		released.emit()


## Asks for the room's table of waves once more (the director's part: only in a cleared room).
func ask_waves_again() -> void:
	if is_instance_valid(director):
		waves_asked.emit()


## The director's: begin() once.
func start() -> void:
	if _begun or _ended:
		return
	_begun = true
	add_to_group(GROUP)
	Events.sfx.emit(&"decree_on", Vector3.INF)  # The decree announced.
	begin()


## The director's: end() once (and as the node leaves the tree with its room).
func finish() -> void:
	if _ended:
		return
	_ended = true
	end()


func is_begun() -> bool:
	return _begun and not _ended


func _exit_tree() -> void:
	finish()
