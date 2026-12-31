## A deed as data (rules §8л.3, docs/engineering.md §14 П4): what a run must reach once for rows of the shelter's shop
## to be sold. The runs report what they measure, the shop asks by its row (run/deeds.gd); neither names a deed.
class_name DeedDef
extends RefCounted

## The keys of a row, each once: a row missing one or holding another is no deed (from_row).
const KEYS: Array[String] = ["measure", "key", "opens", "words"]

## Its id: its key in the save.
var id: StringName
## What of a run it watches (run/deeds.gd's measures).
var measure: StringName
## The knob of how far that must go in one run.
var key: StringName
## The shop's rows it opens (MetaPerks.DEFS' ids).
var opens: Array[StringName] = []
## The key of the words of a row still waiting for it; its one %d - the knob's number.
var words: StringName


## Deed `p_id` of `row`; null and an error for a row with a wrong key.
static func from_row(p_id: StringName, row: Dictionary) -> DeedDef:
	if row.size() != KEYS.size() or not row.has_all(KEYS):
		push_error("DeedDef %s: its keys are %s, not %s" % [p_id, row.keys(), KEYS])
		return null
	var out := DeedDef.new()
	out.id = p_id
	out.measure = row["measure"]
	out.key = row["key"]
	out.opens.assign(row["opens"] as Array)
	out.words = row["words"]
	return out
