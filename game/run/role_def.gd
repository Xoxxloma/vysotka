## One enemy role of the registry (Roles, docs/engineering.md §2.5, §14 П4): its scene and script by path (loaded when
## the run warms them, not preloaded: an enemy's scene leads back to the run), the tier whose force brings it, and
## all the rest the systems read of it - its place in the line, its traits, its card, its death's sound, its draw.
class_name RoleDef
extends RefCounted

## The places in the line (slot): the next tier's force puts its own role of the same place where a role of a tier
## below stood (TierComposer; rules §8ях.3, docs/levels/tier4.md §2.2) - the crowd, the line, the heavy one, the
## healer, the runner, the blast. NONE: no place, nobody takes it over.
const NONE := &""
const MASS := &"mass"
const LINE := &"line"
const HEAVY := &"heavy"
const HEALER := &"healer"
const RUNNER := &"runner"
const BLAST := &"blast"
const SLOTS: Array[StringName] = [NONE, MASS, LINE, HEAVY, HEALER, RUNNER, BLAST]
## The kinds of a role: plain; may come elite; a room's boss (boss).
const KIND_PLAIN := 0
const KIND_ELITE := 1
const KIND_BOSS := 2
## A row: [its scene, its script, its tier, its kind (KIND_*)] and, fifth, what of OWN_KEYS it has.
const ROW_SIZE := 4
## The keys of a row's fifth part: its slot; its traits (Traits, the body takes them: Enemy); its card's strings name
## (CARD_<NAME>_TITLE, Archive); its death's sound (AudioDirector); its draw on its tier - the knob of its weight among
## the specials, the knob of its most in a room, the fighting room it comes from (TierComposer).
const OWN_KEYS: Array[String] = ["slot", "traits", "card", "death", "mix", "most", "from"]

var id: StringName
var scene: String
var script_path: String
## The tier whose force gives it out (rules §7-§8: tier 1's tables, §8т tier 2's workers, §8ях, §8яэ); 0 - no tier's (§8яяв).
var tier: int
## A tier's force may give it out as an elite (§8ях.3 on tier 3; tier 4's the palace's three).
var elite: bool
## A room's boss (§8ях.2: the chief): no force gives it out, no tier scales its numbers.
var boss: bool
## Its place in the line (SLOTS).
var slot: StringName = NONE
## Its body's traits beside its script's own (Actor.traits).
var traits: Array[StringName] = []
## Its card's strings name; "" - no card of its own.
var card: String = ""
## Its death's sound (EnemySfx); &"" - the common one only.
var death: StringName = &""
## Its draw among its tier's specials: its weight's knob (&"" - no special), its most's knob (&"" - no cap), the
## fighting room it comes from.
var mix: StringName = &""
var most: StringName = &""
var from_room: int = 1


## Role `role` of row `row` (Roles.TABLE's form); null with an error for a wrong row (row_errors).
static func from_row(role: StringName, row: Array) -> RoleDef:
	var wrong := row_errors(row)
	if not wrong.is_empty():
		push_error("RoleDef %s: %s" % [role, ", ".join(wrong)])
		return null
	var out := RoleDef.new()
	out.id = role
	out.scene = row[0]
	out.script_path = row[1]
	out.tier = row[2]
	var kind: int = row[3]
	out.elite = kind == KIND_ELITE
	out.boss = kind == KIND_BOSS
	var own: Dictionary = row[ROW_SIZE] if row.size() > ROW_SIZE else {}
	out.slot = own.get("slot", NONE)
	out.traits.assign(own.get("traits", []) as Array)
	out.card = own.get("card", "")
	out.death = own.get("death", &"")
	out.mix = own.get("mix", &"")
	out.most = own.get("most", &"")
	out.from_room = own.get("from", 1)
	return out


## What is wrong with row `row`: its four parts and their types, a fifth part's keys (OWN_KEYS), slot and traits.
static func row_errors(row: Array) -> PackedStringArray:
	var wrong := PackedStringArray()
	if row.size() < ROW_SIZE or row.size() > ROW_SIZE + 1:
		wrong.append("%d parts, not %d or %d" % [row.size(), ROW_SIZE, ROW_SIZE + 1])
		return wrong
	if not (row[0] is String and (row[0] as String).ends_with(".tscn")):
		wrong.append("its scene %s" % [row[0]])
	if not (row[1] is String and (row[1] as String).ends_with(".gd")):
		wrong.append("its script %s" % [row[1]])
	if not row[2] is int:
		wrong.append("its tier %s" % [row[2]])
	if not (row[3] is int and [KIND_PLAIN, KIND_ELITE, KIND_BOSS].has(row[3])):
		wrong.append("its kind %s" % [row[3]])
	if row.size() == ROW_SIZE:
		return wrong
	if not row[ROW_SIZE] is Dictionary:
		wrong.append("its fifth part not a dictionary")
		return wrong
	var own: Dictionary = row[ROW_SIZE]
	for key: Variant in own:
		if not OWN_KEYS.has(str(key)):
			wrong.append("unknown %s" % key)
	if not SLOTS.has(own.get("slot", NONE)):
		wrong.append("slot %s" % [own.get("slot")])
	for trait_id: Variant in own.get("traits", []):
		if not Traits.ALL.has(trait_id):
			wrong.append("trait %s" % [trait_id])
	return wrong
