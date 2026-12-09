## Task 31.9b (rules §8ял.9, the last point; the lead by the author's word
## «больше порядка, меньше разрушений»): tier 2's floor in order. Tier 1's
## picture left on it goes: no black dirt and no rubble - one or two oil stains
## by the machines kept, the puddles under the lamps kept (the lead on the
## author's lathe hall: the wet tiles catching the lamps are its air, not dirt);
## in the rubble's place boxes of parts and shavings; the
## L corridor's heap of collapse (a cover of its template) a stack of crates of
## the same size and body; the holes clean openings (art/pit_edge.gd). The
## ventilation as it was (its tier 1's ways for the enemies).
## No class_name: preload("res://rooms/workshop_floor.gd").
extends RefCounted

## The floor's pictures that are tier 1's mess.
const DROP_DECALS: Array[String] = ["debris", "puddle", "newspapers", "folders"]
## A kit's spill (Kit.spill) on such a floor: its debris the machines'
## shavings, the rest none (Kit.spill_swaps while RoomLook dresses the room).
const SPILLS: Dictionary = {"debris": "shavings", "puddle": "", "newspapers": "", "folders": ""}
## The decor's rubble and junk in their places as containers (decor kits).
const MODEL_SWAPS: Dictionary = {"rubble_pile": "parts_pallet", "mattress": "parts_pallet", "bucket": "parts_bin"}
const KIT_SWAPS: Dictionary = {"edge_debris": "parts_bin"}
## An obstacle's kit swapped for one of the same block and break class.
const OBSTACLE_SWAPS: Dictionary = {&"kit:collapse": &"kit:crate_stack"}
## Oil stains by the machines kept (Workshops.oil), at most.
const OIL_MOST := 2


## True for a room of tier 2 whose floor is kept in order: a workshop's place,
## not the ventilation's (its own rules: no railings, RoomLayout.railings false).
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(RoomTemplates.T2_PREFIX) and layout.railings and not Workshops.TUNNEL_FORMS.has(RoomTemplates.form_of(layout.id))


## True for `rect`, a drop of `layout`, over the night city - the edge its
## outside_light looks over (the gallery's): the lead on 31.9b's frames kept its
## black void with the city's lights below and its rim as they were - a well
## there makes it a floor below and the house is lost. The well and the steel
## edge are for the holes in the floor and «Капремонт»'s falls only.
static func city_edge(layout: RoomLayout, rect: Rect2) -> bool:
	if layout == null:
		return false
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "outside_light" and item.has("edge") and (item["edge"] as Rect2).grow(0.05).encloses(rect):
			return true
	return false


## `layout` (tier 2's, laid and dressed: Workshops.make) in order: the mess's
## decals out, the oil cut to OIL_MOST (the lamps' puddles kept), the rubble
## and junk as containers, the collapse a stack of crates.
static func tidy(layout: RoomLayout) -> void:
	if not on(layout):
		return
	var decals: Array[Dictionary] = []
	for decal in layout.decals:
		if not DROP_DECALS.has(String(decal.get("kind", ""))):
			decals.append(decal)
	layout.decals = decals
	var decor: Array[Dictionary] = []
	var oil := 0
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		if kind == "wet" and bool(item.get("oil", false)):
			# The oil by the machines, a few; the lamps' puddles (Workshops.wet) kept.
			if oil >= OIL_MOST:
				continue
			oil += 1
		elif kind == "model" and MODEL_SWAPS.has(String(item.get("model", ""))):
			item = {"kind": "kit", "kit": MODEL_SWAPS[String(item["model"])], "at": item.get("at", Vector2.ZERO), "yaw": float(item.get("yaw", 0.0))}
		elif kind == "kit" and KIT_SWAPS.has(String(item.get("kit", ""))):
			item = item.duplicate()
			item["kit"] = KIT_SWAPS[String(item["kit"])]
		decor.append(item)
	layout.decor = decor
	for index in layout.obstacle_kinds.size():
		var swap: Variant = OBSTACLE_SWAPS.get(layout.obstacle_kinds[index])
		if swap != null:
			layout.obstacle_kinds[index] = swap
