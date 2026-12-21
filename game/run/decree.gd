## Rules §8ям (task 31, D-081; the author's tasks/31_roomds.md): a decree - a
## fighting room with a condition. The Housekeeper sets it on the boards as the
## hero comes in, and it changes how the fight goes, not what it gives.
##
## The base of the six (§8яп.1, task 35.2: «Очередь» gone - the author: «бесполезная
## комната»). Each decree is its own script at
## res://run/decrees/<id>.gd (SCRIPT_PATH), `extends Decree`, no class_name of
## its own. A decree whose script is not there yet is never laid or started
## (exists()). The director (RunDirector) makes it at a room's start and calls,
## in this order:
## - templates(): before the place is picked - the places its room takes (the
##   path's own when empty: Капремонт's and Уплотнение's own templates);
## - shape(layout): before the room is built - change the layout if it must;
## - compose(rows, tier): the room's waves as the table made them - its own
##   ones (Тяжёлое решение: the heavies alone);
## - begin(): the room built, its first wave on the way (the node is in the
##   tree, under the room's geometry);
## - tick(delta): every physics frame of the fight (the director's FIGHT);
## - holds_clear(): asked when the room's waves are all down - true keeps the
##   room fighting till the decree calls release() (none of the six does);
## - cleared(): the fight over, the doors open;
## - end(): the room left (the next one, the run's end, the room rebuilt). The
##   base takes the decree's knob modifiers (modify()) and its nodes (own())
##   away; an override calls super().
## record() is what the playtest record keeps of it (§8ям.5): its id and
## `counters`.
##
## F1 (§8ям.4): `decree/force` 1-6 - that decree in every fighting room from
## now on, the room under way too (shape() is not called for a room already
## built, nor templates()); `decree/enabled` 0 - none laid by the plan (the
## tests' default, TestCase); `decree/per_tier` - how many the plan lays on any
## path through a tier.
class_name Decree
extends Node

const CAPITAL := &"capital"
const CROWDING := &"crowding"
const FLOOD := &"flood"
const ROULETTE := &"roulette"
const JOG := &"jog"
## §8ям.12а (the author, 9 Dec: «добавить ещё одну комнату — тяжёлое решение»).
const HEAVY := &"heavy"
## Rules §8яэ.3-6 (task 71, the author 17.12): tier 3's five - «Приём по записи»,
## «Внеплановая проверка», «Тишина в зале», «Аврал», «Сверхурочные» (S14).
const APPOINTMENT := &"appointment"
const AUDIT := &"audit"
const OVERTIME := &"overtime"
const SILENCE := &"silence"
const RUSH := &"rush"
## §8ям.4: the order of `decree/force` (1 the first) - the order of §8ям.6-12а,
## then §8яэ's (7-11).
const ORDER: Array[StringName] = [CAPITAL, CROWDING, FLOOD, ROULETTE, JOG, HEAVY, APPOINTMENT, AUDIT, SILENCE, RUSH, OVERTIME]
## The table of tasks/31 (and §8ям.12а): the tier each one is open from.
const FROM_TIER: Dictionary[StringName, int] = {
	CAPITAL: 1, CROWDING: 1, FLOOD: 2, ROULETTE: 2, JOG: 2, HEAVY: 1,
	APPOINTMENT: 3, AUDIT: 3, SILENCE: 3, RUSH: 3, OVERTIME: 3,
}
## §8яэ.3 (the lead, 17.12): the plan lays on tier 3 only its own five.
const TIER3: Array[StringName] = [APPOINTMENT, AUDIT, SILENCE, RUSH, OVERTIME]
## Task 105.4 (the critic's plan §1, §8.6): tier 4 has none of its own yet - the old six,
## their roles the palace's (TierForce.heavy, TierForce.mass); tier 3's call its clerks.
const TIER4: Array[StringName] = [CAPITAL, CROWDING, FLOOD, ROULETTE, JOG, HEAVY]
## §8ям.1: the ordinary fighting rooms - a decree's; never an elite room, a
## rest, an event, a boss, the stairs or the vents' own rules.
const ROOM_TYPES: Array[StringName] = [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE]
## Rules §8ян.6, task 33.4 (the critic on the author's playtest of task-31d, room 8: «Русская
## рулетка» on a horde - 126 s of fists x0.5, wearing, not dangerous): the room
## types a decree never takes, beside §8ям.1's. The plan's; F1's force as ever.
## §8яэ (the critic's plan): «Аврал», «Тишина в зале», «Приём по записи» never on
## a horde - a horde's count runs into the floor's limit of the living.
const NOT_ON: Dictionary[StringName, Array] = {
	ROULETTE: [TierPlan.HORDE],
	RUSH: [TierPlan.HORDE], SILENCE: [TierPlan.HORDE], APPOINTMENT: [TierPlan.HORDE],
}
const SCRIPT_PATH := "res://run/decrees/%s.gd"
## §8ям.3: keys of the strings table (the scriptwriter's): the plate's name and
## one-line rule, the boards' lines as the hero comes in (N from 1 while the
## table has it).
const NAME_KEY := "DECREE_%s_NAME"
const RULE_KEY := "DECREE_%s_RULE"
const BOARD_KEY := "DECREE_%s_BOARD_%d"
## The most board lines looked for.
const BOARD_MAX := 9
## §8ям.2-3: the Housekeeper's amber - the signs, the plate, the mark; never red.
const AMBER := NeonLook.AMBER
## §8ям.2: the signs (tools/art/decree_icons.py: white lines, tinted AMBER) -
## <id>.png for the door, <id>_small.png (a thicker line) for the HUD.
const ICON_PATH := "res://art/ui/decrees/%s%s.png"
const GROUP := &"decrees"
## The HUD's decree mark (ui/decree_hud.gd) - tell_count's.
const HUD_GROUP := &"decree_hud"
## Task 77.3: the tag of a decree's blow that lays the room's rest down at its end
## («Приём по записи»): their deaths are no kills of the hero's (fight.gd).
const DISMISS_TAG := &"decree_dismiss"
const TUNING: Dictionary[StringName, float] = {
	## 0: the plan lays none (the tests' default); F1's force still works.
	&"decree/enabled": 1.0,
	## 1-11: that decree (ORDER) in every fighting room from now on, this one too; 0 none.
	&"decree/force": 0.0,
	## §8ям.1: decrees on any path through a tier.
	&"decree/per_tier": 2.0,
}

## A test's own script for an id (in place of SCRIPT_PATH's); cleared by the test.
static var scripts: Dictionary[StringName, Script] = {}

var id: StringName = &""
var director: RunDirector
var arena: Arena
var player: Node3D
var waves: WaveDirector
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
	for decree in ORDER:
		var knobs := knobs_of(decree)
		for key: StringName in knobs:
			Tuning.f(key, float(knobs[key]))


## `decree`'s script (a test's own first), null when it is not there.
static func script_of(decree: StringName) -> Script:
	if not exists(decree):
		return null
	return scripts[decree] if scripts.has(decree) else load(SCRIPT_PATH % decree) as Script


## `decree`'s own knobs and their defaults ({} for none).
static func knobs_of(decree: StringName) -> Dictionary:
	var script := script_of(decree)
	return (script.get_script_constant_map().get("KNOBS", {}) as Dictionary) if script != null else {}


## The plan lays decrees (`decree/enabled`).
static func enabled() -> bool:
	return tuned(&"decree/enabled") >= 0.5


## F1's decree (`decree/force` 1-6), &"" for none.
static func forced() -> StringName:
	var index := roundi(tuned(&"decree/force"))
	return ORDER[index - 1] if index >= 1 and index <= ORDER.size() else &""


## `decree` is open on `tier` (FROM_TIER).
static func opens_on(decree: StringName, tier: int) -> bool:
	return FROM_TIER.has(decree) and tier >= FROM_TIER[decree]


## The decrees open on `tier` whose scripts are there, in ORDER - the plan's
## (§8яэ.3: on tier 3 only TIER3; tier 3's never below it; 105.4: on tier 4 only TIER4).
static func open_on(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for decree in ORDER:
		if opens_on(decree, tier) and exists(decree) and (tier != 3 or TIER3.has(decree)) and (tier != 4 or TIER4.has(decree)):
			out.append(decree)
	return out


## §8ям.1 with §8яэ.3: the decrees the plan lays on any path through `tier` -
## `decree/per_tier`, on tier 3 `t3/decrees`, on tier 4 `t4/decrees` (105.4).
static func per_tier(tier: int) -> int:
	var own := StringName("t%d/decrees" % tier)
	return roundi(Tiers.tuned(own) if tier >= 3 and Tiers.TUNING.has(own) else tuned(&"decree/per_tier"))


## §8ям.1: no two decrees in a row, never the tier's first fighting room - but on
## tier 3 (§8яэ.3: «почти каждая комната» - every ordinary fighting room may).
static func apart(tier: int) -> bool:
	return tier != 3


## A room of `type` may have a decree (§8ям.1).
static func fits(type: StringName) -> bool:
	return ROOM_TYPES.has(type)


## A room of `type` may have `decree` (§8ям.1 and 33.4: fits(), and none of
## its NOT_ON).
static func fits_room(decree: StringName, type: StringName) -> bool:
	return fits(type) and not (NOT_ON.get(decree, []) as Array).has(type)


## 33.4, the plan's pick (TierPlan.lay_decrees, fix_decrees): out of `ids` the
## first in their order that may lie in a room of `type` (fits_room), taken
## from them; &"" none, `ids` as they were.
static func take_fitting(ids: Array[StringName], type: StringName) -> StringName:
	for at in ids.size():
		if fits_room(ids[at], type):
			return ids.pop_at(at)
	return &""


## `decree`'s script is there (a test's own, or SCRIPT_PATH's).
static func exists(decree: StringName) -> bool:
	if decree == &"" or not FROM_TIER.has(decree):
		return false
	return scripts.has(decree) or ResourceLoader.exists(SCRIPT_PATH % decree)


## A new decree of `decree` (not in the tree yet); null when its script is not there.
static func make(decree: StringName) -> Decree:
	if not exists(decree):
		return null
	var script := script_of(decree)
	var made := (script as GDScript).new() as Decree if script is GDScript else null
	if made == null:
		return null
	made.id = decree
	made.name = "Decree_" + String(decree)
	return made


## The part of the strings' keys: CAPITAL, CROWDING, FLOOD, ROULETTE, JOG, HEAVY.
static func key_part(decree: StringName) -> String:
	return String(decree).to_upper()


static func name_key(decree: StringName) -> StringName:
	return StringName(NAME_KEY % key_part(decree))


static func rule_key(decree: StringName) -> StringName:
	return StringName(RULE_KEY % key_part(decree))


## The plate's name of `decree` (§8ям.3).
static func name_of(decree: StringName) -> String:
	return Strings.of(name_key(decree))


## The plate's one-line rule of `decree`.
static func rule_of(decree: StringName) -> String:
	return Strings.of(rule_key(decree))


## The boards' lines of `decree` as the hero comes in: DECREE_<ID>_BOARD_<N>, N
## from 1 while the table has it.
static func board_keys(decree: StringName) -> Array[StringName]:
	return numbered_keys(StringName(BOARD_KEY.replace("%s", key_part(decree))))


## §8ям.2: the sign of `decree` (white, to be tinted AMBER); `small` the HUD's.
## Null with none.
static func icon(decree: StringName, small: bool = false) -> Texture2D:
	var path := ICON_PATH % [String(decree), "_small" if small else ""]
	return load(path) as Texture2D if decree != &"" and ResourceLoader.exists(path) else null


## §8ям.3: one of the boards' lines of `decree` by `rng`; "" with none.
static func board_line(decree: StringName, rng: RandomNumberGenerator) -> String:
	var keys := board_keys(decree)
	return Strings.of(keys[rng.randi_range(0, keys.size() - 1)]) if not keys.is_empty() else ""


## Keys `pattern` % N (one "%d" in it), N from 1 while the strings table has it
## (Strings.of gives the key itself for none) - DECREE_<ID>_BOARD_%d and the like.
static func numbered_keys(pattern: StringName, most: int = BOARD_MAX) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in range(1, most + 1):
		var key := StringName(String(pattern) % n)
		if Strings.of(key) == String(key):
			break
		out.append(key)
	return out


## Called by the director before templates(): the room this decree is for.
func setup(p_director: RunDirector, p_arena: Arena, p_player: Node3D, p_waves: WaveDirector, room_seed: int) -> void:
	director = p_director
	arena = p_arena
	player = p_player
	waves = p_waves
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
## `tier` (RunDirector._tier_waves, all of a fighting room's: the specials, the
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
## could outlive the process; suspected in the full check's leak at exit, 9 Dec -
## that one was the hero's ring, this kept safe); out of it under a parent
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
	var knobs: Dictionary = (get_script() as Script).get_script_constant_map().get("KNOBS", {})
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


## §8яэ (the lead after the texts' review): a decree's live count - still on the
## room's boards (a running line at 2.5 signs a second would not tell it) and by
## its mark on the HUD (DecreeHud.set_count, the group HUD_GROUP).
func tell_count(text: String) -> void:
	for board in _boards():
		board.show_still(text)
	if is_inside_tree():
		get_tree().call_group(HUD_GROUP, &"set_count", text)


## §8яэ: an event of the decree - the boards run again, the line first as a reaction.
func tell_event(text: String) -> void:
	for board in _boards():
		board.still = false
		board.react(text)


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
		director.decree_released()


## The director's: begin() once.
func start() -> void:
	if _begun or _ended:
		return
	_begun = true
	add_to_group(GROUP)
	Events.sfx.emit(&"decree_on", Vector3.INF)  # Task 47.7b, No. 71: the decree announced.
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
