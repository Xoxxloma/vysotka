## How the hero's last fight with each boss ended (rules §8ц.9), the save's only record of it: won or lost, and what
## its room marks it by (BossRoom.mark: the Trio's head). It picks the boss's words by it - its greeting, its word over
## the fallen hero - out of the sets of its row (BossDef.lines), naming no boss; the hero who has read the note about it
## is greeted by that first, once a save (§8ц.10). No class_name:
## preload("res://run/bosses/boss_memory.gd").
extends RefCounted

const SPOKEN := preload("res://text/spoken.gd")
const TUNING: Dictionary[StringName, float] = {
	## The share of the entrances that remember the last fight; the rest greet as if none was kept.
	&"bosses/memory_share": 0.667,
}
## The save's section (MetaStore.section_value): a boss's id -> [WON or LOST, its mark].
const SECTION := "bosses"
const WON := "won"
const LOST := "lost"
## [talks] <boss>/note_said: it has greeted the hero by its note.
const NOTE_SAID := "note_said"


## A fight with a boss that ended.
class Fight:
	extends RefCounted
	## The hero won it.
	var won: bool = false
	## What its room marked it by; &"" nothing.
	var mark: StringName = &""


## What a boss greets the hero with in place of its usual line.
class Greeting:
	extends RefCounted
	## The line's key; &"" - its usual greeting.
	var line: StringName = &""
	## Whose line it is among the boss's faces (BossRoom.mark); &"" it has one.
	var mark: StringName = &""


## The last fight with boss `id` that ended; null none kept.
static func last(id: StringName) -> Fight:
	var kept: Variant = MetaStore.section_value(SECTION, id, PackedStringArray())
	if kept is not PackedStringArray:
		return null
	var row: PackedStringArray = kept
	if row.size() != 2 or (row[0] != WON and row[0] != LOST):
		return null
	var out := Fight.new()
	out.won = row[0] == WON
	out.mark = StringName(row[1])
	return out


## `run`'s fight with `boss` ended; a run with no progress of its own (RunState.writes_progress) leaves no trace.
static func note(run: RunState, boss: BossDef, won: bool, mark: StringName) -> void:
	if run != null and run.writes_progress:
		MetaStore.set_section_value(SECTION, boss.id, PackedStringArray([WON if won else LOST, String(mark)]))


## What `boss` greets the hero with in `run`: the note about it read - its line about that, once a save (a run with no
## progress of its own leaves it unsaid); else its line about the last fight - none with none kept, none in its row, or
## this time it greets as ever.
static func greeting(run: RunState, boss: BossDef) -> Greeting:
	var out := Greeting.new()
	if _note_unsaid(boss):
		if run != null and run.writes_progress:
			MetaStore.set_talk_value(boss.id, NOTE_SAID, 1)
		out.line = boss.note_line
		out.mark = boss.note_mark
		return out
	var fight := last(boss.id)
	if fight == null or SPOKEN.dice().randf() >= Tuning.f(&"bosses/memory_share", TUNING[&"bosses/memory_share"]):
		return out
	out.line = line(boss, BossDef.AFTER_WIN if fight.won else BossDef.AFTER_LOSS, fight.mark)
	out.mark = fight.mark if out.line != &"" else &""
	return out


## The note about `boss` read, its line about it not said yet.
static func _note_unsaid(boss: BossDef) -> bool:
	return boss.note_line != &"" and Archive.is_note_read(boss.note) and MetaStore.talk_value(boss.id, NOTE_SAID) == 0


## The key of one of `boss`'s lines for `moment` (BossDef.lines) under `mark`, never the last one again; &"" none.
static func line(boss: BossDef, moment: StringName, mark: StringName) -> StringName:
	var pattern: String = boss.lines.get(moment, "")
	if pattern.is_empty():
		return &""
	var keys := LedBoard.numbered(pattern.format({"mark": String(mark).to_upper()}))
	return SPOKEN.next(keys, boss.id, "%s_%s" % [moment, mark])
