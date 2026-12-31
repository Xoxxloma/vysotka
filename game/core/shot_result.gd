## One shot of the drum as it went off (docs/engineering.md §14 П3, П5): what Events.drum_fired carries - the chamber
## fired, the module in it, how it ended and by which key. Made by the drum (Drum.fire_chamber, a jammed step) and
## completed by its controller (`via`); read by the look, the sound and the boards.
class_name ShotResult
extends RefCounted

## How it ended (Drum.OUT_*): a module's shot or a misfire.
var outcome: StringName = &""
## The module in the chamber fired (ModuleDb id; ModuleDb.NONE for an empty one).
var module: StringName = &""
## The chamber fired, 0..; -1 none.
var chamber: int = -1
## §8яу.4: the chamber was overclocked (its shot adds psychosis/overclock_shot; a misfire never does).
var overclocked: bool = false
## Why it misfired (Drum.REASON_*: an empty chamber, a passive augment's, a fixer's field §8т.8); "" a module's shot.
var misfire_reason: String = ""
## The key that fired it (DrumController.VIA_F).
var via: StringName = &""
## A module's shot of the module that fired last time: its name is said on the screen and beside him no more.
var same_again: bool = false
## A jammed shot's step (§8т.8): what the chamber passed held (Drum.HOLDS_*); &"" for a shot that fired.
var content: StringName = &""


## Its fields in a line (a test's message, a log's note).
func _to_string() -> String:
	return "ShotResult(%s %s chamber %d%s%s%s%s)" % [outcome, module, chamber, " overclocked" if overclocked else "",
		" " + misfire_reason if misfire_reason != "" else "", " via " + String(via) if via != &"" else "",
		" " + String(content) if content != &"" else ""]
