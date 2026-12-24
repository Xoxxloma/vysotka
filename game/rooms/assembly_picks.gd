## What the run has set of the assemblies so far (§8д.4): how many times each stood, in which variants and in
## which place of each template (a mirrored twin's place is the same). One a run (RunState), handed to every
## RoomTemplates.make; a room made without one is the run's first.
class_name AssemblyPicks
extends RefCounted

## What RoomTemplates adds to a mirrored room's id.
const MIRRORED := "_mirrored"

## name -> how many times it stood in the run.
var used: Dictionary[StringName, int] = {}
## name -> the variants (Kit.VARIANT_*) it stood in.
var variants: Dictionary[StringName, Array] = {}
## "<template>|<place>" -> the names that stood in that place of that
## template, plain or mirrored.
var stood: Dictionary[String, Array] = {}


## The key of `place` of the template `id` (a mirrored id's too).
static func key(id: StringName, place: int) -> String:
	return "%s|%d" % [String(id).trim_suffix(MIRRORED), place]


## A copy that records apart (a place tried before it is laid, the director's §8с.13 pair).
func copy() -> AssemblyPicks:
	var out := AssemblyPicks.new()
	out.used = used.duplicate()
	out.variants = variants.duplicate(true)
	out.stood = stood.duplicate(true)
	return out


func count(name: StringName) -> int:
	return used.get(name, 0)


func has_variant(name: StringName, variant: int) -> bool:
	return (variants.get(name, []) as Array).has(variant)


func stood_in(id: StringName, place: int) -> Array:
	return stood.get(key(id, place), [])


## `name` set in `variant` into `place` of the room of template `id`.
func record(id: StringName, place: int, name: StringName, variant: int) -> void:
	used[name] = count(name) + 1
	if not variants.has(name):
		variants[name] = []
	if not (variants[name] as Array).has(variant):
		(variants[name] as Array).append(variant)
	var at := key(id, place)
	if not stood.has(at):
		stood[at] = []
	(stood[at] as Array).append(name)
