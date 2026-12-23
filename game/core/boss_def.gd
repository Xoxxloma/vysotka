## One boss as data (docs/engineering.md §14 П4, П11): everything a boss differs by from the others, in one row - its
## body's scene, the rules of its room (a BossRoom script), its arena, its entrance, its track, its boards, its
## trophies. The run reads the fields and names no boss; the scripts and scenes go by path (a preload would close a
## load cycle: a boss's scene leads back to the run). from_row() checks the row's keys.
class_name BossDef
extends RefCounted

## The keys of a row, each once: a row missing one or holding another is no boss (from_row).
const KEYS: Array[String] = [
	"id", "name_key", "scene", "room", "arena", "intro", "track", "board", "sign_key", "trophies",
]

## Its id: its name in the summary, the log, the shelter's talks and the house's memory (&"kadrovik").
var id: StringName
## The key of its name in the strings table (the killer's name on the death screen, the shelter's word).
var name_key: StringName
## Its body's scene (res://...tscn): the root an Actor with Traits.BOSS_BODY.
var scene: String
## The rules of its room (res://...gd): its waves, what it does as the boss stands and falls, where its trophy lies.
var room: String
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


## The boss of `row` (KEYS, each once); null, with an error, for a row missing a key or holding one more.
static func from_row(row: Dictionary) -> BossDef:
	var wrong := row_errors(row)
	if not wrong.is_empty():
		push_error("BossDef %s: %s" % [row.get("id", "?"), ", ".join(wrong)])
		return null
	var out := BossDef.new()
	out.id = row["id"]
	out.name_key = row["name_key"]
	out.scene = row["scene"]
	out.room = row["room"]
	out.arena = row["arena"]
	out.intro = row["intro"]
	out.track = row["track"]
	out.board = row["board"]
	out.sign_key = row["sign_key"]
	out.trophies.assign(row["trophies"] as Array)
	return out


## What is wrong with `row`'s keys: "missing <key>", "unknown <key>"; [] none.
static func row_errors(row: Dictionary) -> PackedStringArray:
	var wrong := PackedStringArray()
	for key: String in KEYS:
		if not row.has(key):
			wrong.append("missing %s" % key)
	for key: Variant in row:
		if not KEYS.has(str(key)):
			wrong.append("unknown %s" % key)
	return wrong
