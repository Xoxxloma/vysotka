## The registry of a room's things by kind (docs/engineering.md §14 П4): a kind once, with its script (a RoomThing)
## by path. A layout lays a thing as an entry of its kind (RoomLayout.add_thing); build() makes the entries in the
## room - the layout's order of kinds, each kind's entries in turn. Neither the layout nor the builder names a thing's
## script; a new kind is a constant and a row here. By path, not preloaded: a thing knows the room it stands in.
class_name RoomThings
extends RefCounted

## Tier 4's auditorium (docs/levels/tier4.md §1.0): the footlights at the stage's edge, the chandeliers over the
## middle.
const FOOTLIGHTS := &"footlights"
const CHANDELIER := &"chandelier"
## The roof's gap into the light (§8х.10: its marker).
const ROOF_LIGHT_GAP := &"roof_light_gap"
## «Студия»'s stage, stands, cameras and boards (§8яе.1).
const STUDIO_STAGE := &"studio_stage"
## kind -> its RoomThing's script.
const TABLE: Dictionary[StringName, String] = {
	FOOTLIGHTS: "res://rooms/palace/footlights.gd",
	CHANDELIER: "res://rooms/palace/chandelier.gd",
	ROOF_LIGHT_GAP: "res://rooms/roof_light_gap.gd",
	STUDIO_STAGE: "res://rooms/studio_look.gd",
}

## Rows added at run time (RoomThings.add: a kind of a test's own), taken out by remove().
static var _registered: Dictionary[StringName, String] = {}


## The script of the things of `kind`; "" for a kind with no row.
static func path_of(kind: StringName) -> String:
	if _registered.has(kind):
		return _registered[kind]
	return TABLE.get(kind, "")


## Adds the row `kind` -> `script_path` for this run of the game (a kind not in TABLE).
static func add(kind: StringName, script_path: String) -> void:
	_registered[kind] = script_path


static func remove(kind: StringName) -> void:
	_registered.erase(kind)


## Makes the things `layout` lays under `geometry`, each set from its entry before it goes in.
static func build(layout: RoomLayout, geometry: Node3D) -> void:
	for kind: StringName in layout.things:
		var path := path_of(kind)
		var script := load(path) as GDScript if not path.is_empty() else null
		if script == null:
			push_error("RoomThings: no thing of the kind `%s` (laid in `%s`)" % [kind, layout.id])
			continue
		for entry: Dictionary in layout.things[kind]:
			var made: Variant = script.new()
			if not made is RoomThing:
				if made is Node:
					(made as Node).free()
				push_error("RoomThings: %s is no RoomThing" % path)
				break
			var thing := made as RoomThing
			thing.lay(layout, entry)
			geometry.add_child(thing)
