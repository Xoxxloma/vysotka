## One boss as data (docs/engineering.md §14 П4, П11): everything a boss differs by from the others, in one row - its
## body's scene, the rules of its room (a BossRoom script), its arena, its entrance, its track, its boards, its
## trophies, the flag the house keeps of it. The run reads the fields and names no boss; the scripts and scenes go by path (a preload would close a
## load cycle: a boss's scene leads back to the run). from_row() checks the row's keys.
class_name BossDef
extends RefCounted

## The keys of a row, each once: a row missing one or holding another is no boss (from_row).
const KEYS: Array[String] = [
	"id", "name_key", "role", "scene", "room", "arena", "intro", "track", "board", "sign_key", "trophies", "house_key",
	"house_field", "house_line",
]
## The keys a row may leave out: its body has no health of its own to grow (a stand-in's horde), no shares of its own,
## nothing to say of its last fight, no note about it.
const OPTIONAL: Array[String] = ["hp_key", "hp_shares", "lines", "note", "note_line", "note_mark"]
## The moments of `lines` the run asks for: the boss greets the hero who lost to it the last time, who beat it then; it
## stands over the hero it has just felled.
const AFTER_LOSS := &"after_loss"
const AFTER_WIN := &"after_win"
const KILL := &"kill"

## Its id: its name in the summary, the log, the shelter's talks and the house's memory (&"kadrovik").
var id: StringName
## The key of its name in the strings table (the killer's name on the death screen, the shelter's word).
var name_key: StringName
## Its body's role (Actor.role): its waves' rows name it, the run's scenes keep its scene under it; &"" no body.
var role: StringName
## Its body's scene (res://...tscn): the root an Actor (its role `role`).
var scene: String
## The rules of its room (res://...gd): its waves, what it does as the boss stands and falls, where its trophy lies.
var room: String
## The knob of its body's health: what grows the bosses of a level grows it (§8яю.2); &"" none.
var hp_key: StringName
## The knobs of its health's own multipliers in place of its level's rungs (§8яю.2), in their order: before the first
## win over it, after it, at the alarm's level 1 and so on; past the last one the rungs. [] the rungs from the start.
var hp_shares: Array[StringName] = []
## Its arena's room template.
var arena: StringName
## Its entrance's scene (res://...); "" none.
var intro: String
## Its room's own track (MusicDirector); &"" the tier's.
var track: StringName
## Its room's notices' set (LedBoard) and the key of the sign over its door (§8с.1).
var board: StringName
var sign_key: StringName
## The trophies its fall gives (§8щ.1, ModuleDb's trophy rows' ids).
var trophies: Array[StringName] = []
## §8ц.1-2: the flag of its last fight the house keeps - its key in the house's save (HouseMemory.keep_boss; "" none),
## the field of the house's answer it fills and the answer's line. A line with no key: the answer is its last fight won
## (§8ц.9), the field - the fight's mark.
var house_key: String
var house_field: String
var house_line: StringName
## Its words by what the save remembers of its last fight (§8ц.9): a moment above -> the pattern of its lines' keys
## (LedBoard.numbered: "..._%d"), with "{mark}" the last fight's mark (BossRoom.mark). A moment left out - silence.
var lines: Dictionary[StringName, String] = {}
## §8ц.10: the archive's note about it, one of its tier's (TierDef.notes takes it from here; 0 none); the key of its
## one greeting to the hero who has read it, and whose line that is among its faces (BossRoom.mark's names; &"" it has
## one).
var note: int = 0
var note_line: StringName
var note_mark: StringName


## The boss of `row` (KEYS, each once, and what of OPTIONAL it has); null, with an error, for a row missing a key or holding one more.
static func from_row(row: Dictionary) -> BossDef:
	var wrong := row_errors(row)
	if not wrong.is_empty():
		push_error("BossDef %s: %s" % [row.get("id", "?"), ", ".join(wrong)])
		return null
	var out := BossDef.new()
	out.id = row["id"]
	out.name_key = row["name_key"]
	out.role = row["role"]
	out.scene = row["scene"]
	out.room = row["room"]
	out.arena = row["arena"]
	out.intro = row["intro"]
	out.track = row["track"]
	out.board = row["board"]
	out.sign_key = row["sign_key"]
	out.trophies.assign(row["trophies"] as Array)
	out.house_key = row["house_key"]
	out.house_field = row["house_field"]
	out.house_line = row["house_line"]
	out.hp_key = row.get("hp_key", &"")
	out.hp_shares.assign(row.get("hp_shares", []) as Array)
	out.lines.assign(row.get("lines", {}) as Dictionary)
	out.note = row.get("note", 0)
	out.note_line = row.get("note_line", &"")
	out.note_mark = row.get("note_mark", &"")
	return out


## A copy of it with `p_track` its room's track (Tiers.def: a level past the run's tiers plays the roof's music).
func with_track(p_track: StringName) -> BossDef:
	var out := BossDef.new()
	out.id = id
	out.name_key = name_key
	out.role = role
	out.scene = scene
	out.room = room
	out.arena = arena
	out.intro = intro
	out.track = p_track
	out.board = board
	out.sign_key = sign_key
	out.trophies = trophies.duplicate()
	out.house_key = house_key
	out.house_field = house_field
	out.house_line = house_line
	out.hp_key = hp_key
	out.hp_shares = hp_shares.duplicate()
	out.lines = lines.duplicate()
	out.note = note
	out.note_line = note_line
	out.note_mark = note_mark
	return out


## What is wrong with `row`'s keys: "missing <key>", "unknown <key>"; [] none.
static func row_errors(row: Dictionary) -> PackedStringArray:
	var wrong := PackedStringArray()
	for key: String in KEYS:
		if not row.has(key):
			wrong.append("missing %s" % key)
	for key: Variant in row:
		if not KEYS.has(str(key)) and not OPTIONAL.has(str(key)):
			wrong.append("unknown %s" % key)
	return wrong
