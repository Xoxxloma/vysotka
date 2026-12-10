## The author (11 Dec, the polish backlog): tier 1's walls fuller («можно
## действительно немного подгрузить») and its tiled floor worn («пол яруса 1 —
## можно чуть больше изменить»: parquet, linoleum, concrete, litter) - RoomTemplates'
## WALL_DRESS and FLOOR_WEAR in its places. The floor: patches on the tiled
## places alone, on the open floor (§8г.3), clear of the doorways, the ways in,
## the hazards and the holes; the litter the same whatever the props' scale
## (§8г.1). The walls: the place's passport's kits, none on a north wall (the
## posters' and the neon's), the top run clear of the doorways; a mirrored room's
## wall kits the mirror of the plain one's (its mounts mirrored) - the top run
## between its own ways in (EntryPoints lays them after the mirror, by its own
## draw). The vents' chamber and net none.
extends TestCase

const DRESS := RoomTemplates.WALL_DRESS
const WEAR := RoomTemplates.FLOOR_WEAR
const SEEDS: Array[int] = [0, 7, 31]
const SOURCE := &"test_tier1_dress"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func test_the_tiled_places_floor_worn() -> bool:
	for id: StringName in PlaceRooms.IDS:
		for seed in SEEDS:
			for mirrored: bool in [false, true]:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]
				if layout.surface != RoomLayout.SURFACE_TILES:
					check(layout.floor_patches.is_empty(), "%s: not tiled - no patch" % label)
					continue
				check(layout.floor_patches.size() >= WEAR.PATCHES_MIN, "%s: the tiled floor worn: %d patches" % [label, layout.floor_patches.size()])
				var kinds := {}
				var holes := PlaceLook.floor_holes(layout)
				for patch in layout.floor_patches:
					kinds[patch["surface"]] = true
					var rect: Rect2 = patch["rect"]
					var at := rect.get_center()
					check(layout.is_free(at, rect.size.length() * WEAR.REACH), "%s: §8г.3 the patch at %s on open floor" % [label, at])
					check(WEAR._clear(layout, at, holes), "%s: the patch at %s clear of the doors, the ways, the hazards, the holes" % [label, at])
					if patch["surface"] == "parquet":
						check_eq(patch.get("lift"), WEAR.PARQUET_LIFT, "%s: the parquet warmed to wood" % label)
				check(kinds.size() >= 2, "%s: of more than one covering: %s" % [label, kinds.keys()])
	return true


func test_the_middle_worn_too() -> bool:
	for id: StringName in [PlaceRooms.KITCHEN, PlaceRooms.HALL, PlaceRooms.GALLERY]:
		var layout := RoomTemplates.make(id, false)
		var near := layout.floor_patches.filter(func(patch: Dictionary) -> bool: return (patch["rect"] as Rect2).get_center().length() < minf(layout.size.x, layout.size.y) * 0.3)
		check(not near.is_empty(), "the author's «особенно в центре»: %s a patch near its middle" % id)
	return true


func test_the_litter_whatever_the_props_scale() -> bool:
	for id: StringName in [PlaceRooms.KITCHEN, PlaceRooms.CORRIDOR_T]:
		var plain := RoomTemplates.make(id, false, null, 5)
		Tuning.add_modifier(SOURCE, &"props/scale", Tuning.Op.SET, 1.3)
		var grown := RoomTemplates.make(id, false, null, 5)
		Tuning.remove_modifiers(SOURCE)
		check_eq(grown.decals, plain.decals, "§8г.1 %s: the litter and the stains as they were at props/scale 1.3" % id)
	return true


func test_the_walls_hang_the_passports_kits() -> bool:
	for id: StringName in PlaceRooms.IDS:
		var layout := RoomTemplates.make(id, false, null, 7)
		var passport: Array = PlaceRooms.passport(id)["kits"]
		var kits := layout.decor.filter(func(item: Dictionary) -> bool: return String(item.get("kind", "")) == "kit")
		for item in kits:
			check(passport.has(String(item["kit"])), "%s: %s of its passport" % [id, item["kit"]])
		if DRESS.kits_of(id).is_empty():
			check(not kits.any(func(item: Dictionary) -> bool: return item["kit"] == DRESS.TOP), "%s: no wall kits, no top run" % id)
			continue
		var tops := kits.filter(func(item: Dictionary) -> bool: return item["kit"] == DRESS.TOP)
		check(not tops.is_empty(), "%s: the top run of pipes and wires" % id)
		var half := RoomMounts._width_of(DRESS.TOP) * 0.5
		for item in tops:
			var at: Vector2 = item["at"]
			for door in layout.doors:
				var apart := (at - door).abs()
				# On the door's wall line: its segment clear of the doorway and its board.
				if minf(apart.x, apart.y) <= RoomMounts.ON_LINE:
					check(maxf(apart.x, apart.y) >= DRESS.TOP_DOOR_CLEAR + half - 0.05, "%s: the top run at %s off the door at %s" % [id, at, door])
	return true


func test_the_north_wall_left_to_the_posters() -> bool:
	for id: StringName in PlaceRooms.IDS:
		var layout := RoomTemplates.make(id, false, null, 7)
		var plain := _hand_hung(id)
		for item in layout.decor:
			var kit := String(item.get("kit", ""))
			if not DRESS.WALL_KITS.has(kit) or plain.has([kit, item["at"]]):
				continue
			check(layout.inward_normal(item["at"]) != Vector2(0.0, 1.0), "%s: %s at %s - none on the north wall" % [id, kit, item["at"]])
	return true


func test_a_mirrored_room_hangs_the_mirror() -> bool:
	for id: StringName in PlaceRooms.IDS:
		for seed in SEEDS:
			var plain := RoomTemplates.make(id, false, null, seed)
			var mirrored := RoomTemplates.make(id, true, null, seed)
			var a := _kits(plain, 1.0)
			var b := _kits(mirrored, -1.0)
			check_eq(b, a, "%s seed %d: the mirrored room's wall kits (but the top run) the plain one's mirrored" % [id, seed])
	return true


func test_none_off_tier_1() -> bool:
	for id: StringName in [&"t2_corridor_t", &"t2_gallery_v2", PlaceRooms.BOSS, RoomTemplates.TIER_REST]:
		check(DRESS.kits_of(id).is_empty(), "%s: no wall dress" % id)
		var layout := RoomTemplates.make(id, false)
		check(not WEAR.applies(layout, id), "%s: no worn floor" % id)
	return true


## The plain template's own wall kits ([kit, at]): the place as PlaceRooms made it.
func _hand_hung(id: StringName) -> Array:
	var out := []
	for item in PlaceRooms.make(id, false).decor:
		out.append([String(item.get("kit", "")), item.get("at")])
	return out


## `layout`'s kits but the top run's, sorted, their x times `flip` (the mirror back).
func _kits(layout: RoomLayout, flip: float) -> Array:
	var out := []
	for item in layout.decor:
		if String(item.get("kind", "")) == "kit" and item["kit"] != DRESS.TOP:
			var at: Vector2 = item["at"]
			out.append("%s %.2f %.2f" % [item["kit"], at.x * flip, at.y])
	out.sort()
	return out
