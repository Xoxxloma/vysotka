## The blows that landed on the enemies, summed by what dealt them, and whose of the hero's build each was: his own hand's
## or his chamber's, a perk's (a passive's, a card's, a trophy's), nobody's. A blow costs a look-up and three sums; whose it
## is is asked once, as the sums are written. The run's log (run_log_build.gd) and the soak bot's meter count by it, so the
## bot's shares and a player's are told apart by one rule. No class_name: preload("res://run/run_log_tally.gd").
extends RefCounted

const HUNDREDTHS := preload("res://core/hundredths.gd")
## What a row of the record is of ("kind").
const HAND := "hand"
const CHAMBER := "chamber"
const PASSIVE := "passive"
const TROPHY := "trophy"
const CARD := "card"
## The series' punch, which has no tag, by its name in the record; a blow of no tag and not his.
const PUNCH := "punch"
const NAMELESS := "other"
const FIST_TAGS: Array[StringName] = [&"", HitInfo.TAG_FINISHER, HitInfo.TAG_DASH_STRIKE, HitInfo.TAG_STRIKE]


## The blows of one kind (HitInfo.kind) and one tag, the hero's or not.
class Row:
	extends RefCounted

	var kind: StringName
	var tag: StringName
	var by_hero: bool
	var damage: float = 0.0
	var hits: int = 0
	## The ticks of the game it struck in: one blow on a crowd is one, a burning floor's every bite is one.
	var procs: int = 0
	var _struck_at: int = -1

	func _init(p_kind: StringName, p_tag: StringName, p_by_hero: bool) -> void:
		kind = p_kind
		tag = p_tag
		by_hero = p_by_hero

	func add(amount: float) -> void:
		damage += amount
		hits += 1
		var tick := Engine.get_physics_frames()
		if tick != _struck_at:
			_struck_at = tick
			procs += 1


## HitInfo.kind -> {tag: Row}: the hero's blows, the others' (an enemy's into its own, the room's).
var _his: Dictionary[StringName, Dictionary] = {}
var _others: Dictionary[StringName, Dictionary] = {}


func clear() -> void:
	_his.clear()
	_others.clear()


## `hit` landed for `amount`.
func add(hit: HitInfo, amount: float) -> void:
	var by_hero := hit.kind == HitInfo.KIND_DRUM or (is_instance_valid(hit.source) and hit.source is Hero)
	var by_kind := _his if by_hero else _others
	if not by_kind.has(hit.kind):
		by_kind[hit.kind] = {}
	var by_tag: Dictionary = by_kind[hit.kind]
	var tag := hit.maker()
	var row: Row = by_tag.get(tag)
	if row == null:
		row = Row.new(hit.kind, tag, by_hero)
		by_tag[tag] = row
	row.add(amount)


func rows() -> Array[Row]:
	var out: Array[Row] = []
	for by_kind: Dictionary[StringName, Dictionary] in [_his, _others]:
		for by_tag: Dictionary in by_kind.values():
			out.append_array(by_tag.values())
	return out


## The sums into `build`:
##   perks {id: {kind (PASSIVE, CARD, TROPHY), damage, hits, procs (Row.procs)}} - each one's own blows; what it adds to
##     another's blow is that blow's;
##   own {id: the same} - his fists and his strong strike (HAND), his chamber's shots (CHAMBER);
##   no_owner {damage, hits, by {tag: damage}} - a wall's blow, a hazard he sent one into, an enemy's into its own;
##   environment - the damage of the room's own blows, sent by nobody.
## All four together are the damage dealt; the first three are the playtest's damage_dealt, which knows no environment.
func write_to(build: Dictionary) -> void:
	var perks := {}
	var own := {}
	var nobody := {"damage": 0.0, "hits": 0, "by": {}}
	var environment := 0.0
	for row in rows():
		var kind := _kind_of(row)
		if not kind.is_empty():
			var id := String(row.tag) if row.tag != &"" else PUNCH
			_put(own if kind == HAND or kind == CHAMBER else perks, id, kind, row)
		elif _is_environment(row):
			environment += row.damage
		else:
			var by: Dictionary = nobody["by"]
			var tag := String(row.tag) if row.tag != &"" else NAMELESS
			by[tag] = HUNDREDTHS.of((by.get(tag, 0.0) as float) + row.damage)
			nobody["damage"] += row.damage
			nobody["hits"] += row.hits
	nobody["damage"] = HUNDREDTHS.of(nobody["damage"] as float)
	build.merge({"perks": perks, "own": own, "no_owner": nobody, "environment": HUNDREDTHS.of(environment)}, true)


## One id may strike by blows of two kinds: they are one line.
static func _put(lines: Dictionary, id: String, kind: String, row: Row) -> void:
	var line: Dictionary = lines.get_or_add(id, {"kind": kind, "damage": 0.0, "hits": 0, "procs": 0})
	line["damage"] = HUNDREDTHS.of((line["damage"] as float) + row.damage)
	line["hits"] += row.hits
	line["procs"] += row.procs


## Whose the row is; "" - nobody's.
static func _kind_of(row: Row) -> String:
	if not row.by_hero:
		return ""
	if row.kind == HitInfo.KIND_MELEE and FIST_TAGS.has(row.tag):
		return HAND
	var def := ModuleDb.get_def(row.tag)
	if def != null:
		if ModuleDb.is_trophy(row.tag):
			return TROPHY
		return PASSIVE if def.passive else CHAMBER
	return CARD if StyleCards.has(row.tag) else ""


## A blow of a hazard's own, sent by nobody (RunLog.SOURCE_ENVIRONMENT).
static func _is_environment(row: Row) -> bool:
	return row.kind != HitInfo.KIND_MELEE and row.kind != HitInfo.KIND_THROW and row.kind != HitInfo.KIND_DRUM and EnvTarget.is_env_tag(row.tag)
