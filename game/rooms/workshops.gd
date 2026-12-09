## Rules §8с.5 with §8с.12-13 (task 21, idea 3): the machines of tier 2's rooms -
## the belt (Conveyor) and the press (MachinePress), «things, not markings».
## In the odd fighting rooms of tier 2 (1, 3, 5: its signature) one or two of
## them in place of the room's old hazards - 2-4 hazards a room in all, as ever
## (§2.16): the first a belt (its plainest sign), the second a pair (the press's
## plate centred on the belt's end), the ones after a belt or a press, a pair in
## one belt room of three.
## Each on free floor: off the room's things, its places, its holes and the
## shaft, off the hero's way in, the doors' fronts, the enemies' ways in and
## spawn points and the old hazards (the belt is no free point: RoomLayout.on_machine).
class_name Workshops
extends RefCounted

## The belt: its width, its lengths (longest first), the grid it is looked for on.
const BELT_WIDTH := 1.75
const BELT_LENGTHS: Array[float] = [10.0, 9.0, 8.0, 7.0, 6.0]
const STEP := 0.5
## The press's plate, and how much of the belt's end it covers (§8с.12).
const PRESS_SIZE := Vector2(2.0, 2.0)
## Clearances: off things and holes, off the walls, off the hero's way in, the
## doors' fronts and the enemies' ways in and spawn points, off the old hazards.
const FROM_SOLID := 0.6
## §8с.13: a belt keeps this off the room's things - it lies in an aisle of the
## shop hall's rows of machines (2.8 m between them).
const BELT_CLEAR := 0.4
const FROM_WALL := 1.0
const FROM_SPAWN := 2.5
const FROM_DOOR := 3.0
const FROM_ENTRY := 2.5
const FROM_ENEMY_SPAWN := 1.5
const FROM_HAZARD := 1.5
## Rules §8с.13 (plan 26, A4; the night bot's seed 46, t2_corridor_l mirrored:
## its three doors behind a belt along a narrow bend and a press's plate): the
## hero's way from where he comes in to the floor DOOR_FRONT before every door -
## over the floor past the presses' plates; a belt only crossed (on it a step
## goes across it: along it, it would be the whole way of a bend). A machine
## that cuts a door off is laid elsewhere. Cells of WAY_CELL, his radius HERO_RADIUS.
const HERO_RADIUS := 0.42
const DOOR_FRONT := 1.0
## The cells round the floor before a door that count as reaching it.
const DOOR_NEAR := 0.75
const WAY_CELL := 0.5
## A step on the floor's cells: [dx, dz, its axis - 1 across x, 2 across z].
const WAY_STEPS: Array[Vector3i] = [Vector3i(1, 0, 1), Vector3i(-1, 0, 1), Vector3i(0, 1, 2), Vector3i(0, -1, 2)]
## §8с.5: a press at the belt's end in one belt room of three.
const PAIR_ONE_IN := 3


## Rules §8с.4 (task 21): the themes of tier 2's places by their path - the
## workshop's halls the machines' rows, the charging, the take-apart and the
## board of honour; the cable tunnel the boiler room, the charging, the
## take-apart; the store its racks, the take-apart, the board of honour. The
## first is the place's own (Assemblies.dress: one of it at least).
const HALL_THEMES: Array[StringName] = [Assemblies.MACHINES, Assemblies.CHARGING, Assemblies.SCRAPYARD, Assemblies.HONOR]
const TUNNEL_THEMES: Array[StringName] = [Assemblies.BOILER, Assemblies.CHARGING, Assemblies.SCRAPYARD]
const STORE_THEMES: Array[StringName] = [Assemblies.STORE, Assemblies.SCRAPYARD, Assemblies.HONOR]
const REST_THEMES: Array[StringName] = [Assemblies.LOCKERS, Assemblies.HONOR]
## The forms of each (a form not here is a hall's).
const TUNNEL_FORMS: Array[StringName] = [&"cable_tunnel", &"vent_box", &"tech_floor", &"vent_ducts"]
const STORE_FORMS: Array[StringName] = [&"corridor_t", &"corridor_l", &"corridor_kitchen", &"gallery_v2", &"dormitory", &"sewing_hall", &"small_kitchen"]
## The halls are hazy (§8с.12): the halls of the workshop's path.
const HAZY_FORMS: Array[StringName] = [&"shop_hall", &"pillar_hall_v2", &"kitchen_v2", &"pillar_hall", &"lathe_hall", &"foundry", &"shaft_room", &"small_shop"]
## Rules §8яв.6 (task 24, the author's art bible «Ярус 2 — Цеха»): the halls'
## trusses under the ceiling and the crane's bridge - over the far wall, where
## the camera at 55° draws them above its top (a beam over the floor would lie
## across the fight): the trusses TRUSS_IN inside the far wall TRUSS_LIFT up,
## the bridge CRANE_IN inside it CRANE_LIFT up (in a hall CRANE_MIN wide or more).
const TRUSS_IN := 0.5
const TRUSS_LIFT := 5.0
const TRUSS_RUN := 6.0
const CRANE_IN := 0.8
const CRANE_LIFT := 4.2
const CRANE_MIN := 22.0
## Rules §8яв.2г, §8яв.4 (13d95b1, the author): tier 2's vents are «Вентиляция»
## again - their ducts keep the vents' look of tier 1, the workshops' dressing
## light: no two-tone walls, no walkways' lines laid on them.
const VENT_FORMS: Array[StringName] = [&"vent_box", &"tech_floor", &"vent_ducts"]
## Task 27, §4 (docs/levels/tier2.md «Итог»): the workshops' own forms on the
## factory's concrete (T2Materials), their machines' inventory numbers stencilled
## on the floor before them, the shop's name on the far wall. Tier 1's corridors,
## the dormitory and the vents keep their look (the author, §8як.6).
const FACTORY_FORMS: Array[StringName] = [&"shop_hall", &"lathe_hall", &"foundry", &"shaft_room", &"sewing_hall", &"small_shop"]
## Task 31.9b: tier 2's floor in order (no class_name of its own).
const WORKSHOP_FLOOR := preload("res://rooms/workshop_floor.gd")
## The machines whose numbers are stencilled (kits of the forms).
const NUMBERED: Array[String] = ["cnc_lathe", "machine_stub", "shop_machine_row", "sewing_row", "mould_row", "assembly_line", "cupola", "cutting_table", "winch"]
const NUMBER_HEIGHT := 0.32
const NUMBER_OFF := 0.45
const SHOP_NAME_HEIGHT := 0.55
const SHOP_NAME_LIFT := 2.3
## The things of tier 1's flats on the walls, the workshops' in their place.
const WALL_SWAPS: Dictionary[String, String] = {
	"wall_kitchen": "wall_cables", "hangers": "wall_cables", "wall_stand": "electrical",
}
## §8с.4: the workshops' concrete - the floors there are, of another shade.
const FLOOR_TINT := Color(0.96, 0.92, 0.84)
## §8с.4: lamps under the ceiling, fewer than tier 1's: every third left out,
## the rest this much of their light; §8яв.6 (task 24, the author's art bible):
## cold white, hard, in pools (they were amber: the amber is the machines' screens').
const LAMP_EVERY := 3
const LAMP_SHARE := 0.8
const LAMP_COLOR := "cold"
## Task 27, §4 (the author on 4393a07: the shades higher): the pendant lamps'
## height and their light for the further fall.
const SHADE_HEIGHT := 3.6
const SHADE_LIFT_ENERGY := 1.15
## §8с.12: the white lines of the aisles - this far inside the walls, off
## what stands on the floor by this much, no shorter than this.
const LINE_IN := 1.1
const LINE_CLEAR := 0.35
const LINE_STEP := 0.25
const LINE_MIN := 1.5


## Rules §8с.4: tier 2's place `id` (RoomTemplates.T2_PREFIX + a form): the
## form (WorkshopRooms' own or tier 1's) set as the workshops (redress), its
## places set with their assemblies by the run's `picks` and `seed`, its mounts.
static func make(id: StringName, mirrored: bool, picks: AssemblyPicks, seed: int) -> RoomLayout:
	var form := RoomTemplates.form_of(id)
	var layout: RoomLayout = WorkshopRooms.make(form, mirrored) if WorkshopRooms.IDS.has(form) else RoomTemplates._made(form, mirrored)
	layout.id = StringName(RoomTemplates.T2_PREFIX + String(layout.id))
	redress(layout, form)
	Assemblies.dress(layout, layout.id, picks, seed)
	layout.mounts = RoomMounts.of(layout)
	# Tier-2 props, batch C (No. 57): a sand box against a wall - before the
	# proxies (they took the shaft room's last wall), after all the rest.
	sand_box(layout, form, seed)
	# Task 28 §5: the meat proxies - after the hazards, the assemblies and the
	# mounts (each as it was), by a seed of their own.
	MeatProxies.place(layout, form, seed)
	# Task 31.9b (rules §8ял.9): the floor in order - no tier 1's dirt and rubble.
	WORKSHOP_FLOOR.tidy(layout)
	return layout


## Tier-2 props, batch C (tier2.md No. 57: «по цехам у стен, 1 на цех»): the kit's
## name; how far its back stands off the wall.
const SAND_BOX := "sand_box"
const SAND_BOX_GAP := 0.05


## One sand box in workshop `layout` (form `form`, its room seed `seed`): against a
## wall, facing in, by a seed of its own (laid before the meat proxies), at a spot a meat proxy could stand at
## (MeatProxies' checks: R-55, the floor before it free, off the doors' fronts,
## the spawns, the hazards, the floor's decor, the walls' mounts, the fused's
## rails, the ways in kept). True when laid.
static func sand_box(layout: RoomLayout, form: StringName, seed: int) -> bool:
	if not FACTORY_FORMS.has(form):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SAND_BOX, String(layout.id), seed])
	var block := Kit.block_of(SAND_BOX)
	var runs := fused_lines(layout)
	var clear_ways: Array[int] = []
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if EntryPoints.walk_clear(layout, point, layout.inward_normal(point)):
			clear_ways.append(index)
	var spots := MeatProxies._wall_spots(layout)
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := spots[i]
		spots[i] = spots[j]
		spots[j] = swap
	for spot: Dictionary in spots:
		var out_way: Vector2 = spot["out"]
		var at: Vector2 = spot["back"] + out_way * (SAND_BOX_GAP + block.y * 0.5)
		var box := Vector2(block.y, block.x) if absf(out_way.x) > 0.5 else block
		var rect := Rect2(at - box * 0.5, box)
		if not MeatProxies._fits(layout, rect, out_way, runs, clear_ways):
			continue
		# Its front (+Z) turned out of the wall (a kit's yaw turns by minus).
		PlaceRooms._kits(layout, [[SAND_BOX, at, -rad_to_deg(atan2(out_way.x, out_way.y))]])
		return true
	return false


## Sets a form's `layout` as the workshops (§8с.4, §8с.12): its themes, the
## flats' things of its walls swapped, bare concrete of the workshops' shade,
## amber lamps fewer, the aisles' white lines, the halls' haze.
static func redress(layout: RoomLayout, form: StringName) -> void:
	var themes := HALL_THEMES
	if TUNNEL_FORMS.has(form):
		themes = TUNNEL_THEMES
	elif STORE_FORMS.has(form):
		themes = STORE_THEMES
	elif form == RoomTemplates.TIER_REST:
		# §8яв.6а (task 24): the rests in the middle of tier 2 - the locker room.
		themes = REST_THEMES
	layout.themes.assign(themes)
	var decor: Array[Dictionary] = []
	var lamp := 0
	var lined := false
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		if kind == "kit" and WALL_SWAPS.has(String(item.get("kit", ""))):
			item = item.duplicate()
			item["kit"] = WALL_SWAPS[String(item["kit"])]
		elif kind == "lamp":
			lamp += 1
			# (The workshops' own forms are lit as they are laid.)
			if lamp % LAMP_EVERY == 0 and not WorkshopRooms.IDS.has(form):
				continue
			item = item.duplicate()
			item["color"] = LAMP_COLOR
			item["energy"] = float(item.get("energy", 7.0)) * LAMP_SHARE
			if FACTORY_FORMS.has(form):
				# Task 27, §4: the workshops' pendant lamps (the author: higher).
				item["shade"] = true
				item["height"] = maxf(float(item.get("height", 3.0)), SHADE_HEIGHT)
				item["energy"] = float(item["energy"]) * SHADE_LIFT_ENERGY
		elif kind == "aisle_line":
			lined = true
			# §8яв.6: the walkways' yellow (muted, not glowing).
			item = item.duplicate()
			item["yellow"] = true
		decor.append(item)
	layout.decor = decor
	if layout.surface == RoomLayout.SURFACE_TILES:
		layout.surface = RoomLayout.SURFACE_CONCRETE
	if FACTORY_FORMS.has(form):
		layout.surface = RoomLayout.SURFACE_FACTORY
		stencil(layout, FACTORY_FORMS.find(form) + 1)
		windows(layout)
		floor_cables(layout)
		hatch_zones(layout)
		upravdom(layout)
		# Task 27, §4 (docs/levels/tier2.md: «кабельные стволы по колоннам»): a
		# bundle of cables up each column's south face, the one the camera sees.
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
				var column := layout.obstacles[index]
				layout.decor.append({"kind": "column_cables", "at": Vector2(column.get_center().x, column.end.y), "wide": column.size.x})
	elif ClassicHall.on(layout):
		# Task 31.9 (the lead: «окна с городом там, где стена наружная»): the
		# store's corridors, its gallery, the dormitory in the classic order - the
		# city's windows on their far wall.
		windows(layout)
	var patches: Array[Dictionary] = []
	for patch: Dictionary in layout.floor_patches:
		if String(patch.get("surface", "")) == "concrete":
			patches.append(patch)
	layout.floor_patches = patches
	layout.floor_tint = FLOOR_TINT
	layout.haze = 1.0 if HAZY_FORMS.has(form) else 0.0
	if lamp == 0:
		# A form lit by its neon alone (the old rooms of task 3): two amber lamps
		# under the ceiling over its halves.
		for x: float in [-layout.size.x * 0.25, layout.size.x * 0.25]:
			layout.decor.append({"kind": "lamp", "at": Vector2(x, 0.0), "height": 2.8, "energy": 5.0, "angle": 60.0, "color": LAMP_COLOR})
	if VENT_FORMS.has(form):
		return
	if not lined:
		for line: Array in aisle_lines(layout):
			layout.decor.append({"kind": "aisle_line", "from": line[0], "to": line[1], "yellow": true})
	# §8яв.6: the walls in two tones - their lower band the factory's oil paint.
	layout.decor.append({"kind": "wainscot"})
	if HAZY_FORMS.has(form):
		overhead(layout)
	if FACTORY_FORMS.has(form):
		wet(layout)
		oil(layout)
		# Task 27, §4: the workshops' amber only of the melt and the screens -
		# every wall and overhead thing's light off (its glow kept).
		for item: Dictionary in layout.decor:
			if String(item.get("kind", "")) == "kit":
				item["dark"] = true


## Task 27, §4 (docs/levels/tier2.md: «Здание: ... высокие окна»): the tall
## windows of `layout`'s far wall - WINDOWS_MAX at most, WINDOW_APART apart,
## where no door (WINDOW_FROM_DOOR), no wall thing nor the shop's name
## (WINDOW_FROM_THING), no thing or hole against the wall stands; dark glass,
## the cold light behind it (PlaceLook's decor "windows", "tall").
const WINDOWS_MAX := 5
const WINDOW_APART := 2.6
const WINDOW_FROM_DOOR := 1.5
const WINDOW_FROM_THING := 1.1
const WINDOW_FROM_END := 1.6
## The widest window's half (the classic hall's tall one, ClassicHall.NORTH_WINDOW).
const WINDOW_HALF_MOST := 0.75


static func windows(layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var near := -half.y + 1.0
	var blocked: Array[Vector2] = []
	for door in layout.doors:
		if door.y < near:
			blocked.append(Vector2(door.x - WINDOW_FROM_DOOR, door.x + WINDOW_FROM_DOOR))
	# (dev3 on 30.7: the lathe hall's vent way in stood on its west window.) A way
	# in's own width (EntryPoint.SIZES), the widest window's half and a margin.
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if point.y < near:
			var kind: StringName = layout.entry_kinds[index] if index < layout.entry_kinds.size() else EntryPoint.KIND_VENT
			var reach: float = EntryPoint.SIZES.get(kind, Vector2(1.0, 1.0)).x * 0.5 + WINDOW_HALF_MOST + 0.15
			blocked.append(Vector2(point.x - reach, point.x + reach))
	for item: Dictionary in layout.decor:
		var at: Variant = item.get("at")
		if at is Vector2 and (at as Vector2).y < near and String(item.get("kind", "")) != "lamp":
			var reach := WINDOW_FROM_THING + (0.6 if String(item.get("kind", "")) == "stencil" else 0.0)
			blocked.append(Vector2((at as Vector2).x - reach, (at as Vector2).x + reach))
	var against: Array[Rect2] = layout.obstacles.duplicate()
	if layout.has_shaft():
		against.append(layout.shaft)
	against.append_array(layout.hatches)
	for rect in against:
		if rect.position.y < near:
			blocked.append(Vector2(rect.position.x - 0.9, rect.end.x + 0.9))
	var placed: Array[float] = []
	var x := -half.x + WINDOW_FROM_END
	while x <= half.x - WINDOW_FROM_END and placed.size() < WINDOWS_MAX:
		var free := not blocked.any(func(span: Vector2) -> bool: return x > span.x and x < span.y)
		if free and (placed.is_empty() or x - placed[-1] >= WINDOW_APART):
			placed.append(x)
		x += 0.25
	for at in placed:
		layout.decor.append({"kind": "windows", "wall": "north", "from": at - 0.01, "to": at + 0.01, "count": 1, "tall": true})


## Task 27, §4 (the critic after a09953c: the oil only by the machines and the
## ways, no camouflage): a small dark glossy stain before each numbered
## machine's south side, OIL_OFF out, OIL_SIZE, on free floor (PlaceLook's "wet"
## with no glow - its glass dark).
const OIL_OFF := 0.45
const OIL_SIZE := Vector2(0.8, 1.2)


static func oil(layout: RoomLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), &"oil"])
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		if not kind.begins_with(PlaceRooms.KIT_PREFIX) or not NUMBERED.has(kind.trim_prefix(PlaceRooms.KIT_PREFIX)):
			continue
		var rect := layout.obstacles[index]
		var size := rng.randf_range(OIL_SIZE.x, OIL_SIZE.y)
		var at := Vector2(rect.get_center().x + rng.randf_range(-rect.size.x, rect.size.x) * 0.3, rect.end.y + OIL_OFF)
		if layout.is_free(at, size * WET_FREE) and not layout.on_machine(at, size * WET_FREE):
			layout.decor.append({"kind": "wet", "at": at, "size": size, "yaw": rng.randf_range(0.0, 180.0), "oil": true})


## Task 27, §4 (docs/levels/tier2.md «Во всех комнатах яруса: Управдом - табло
## плана на стене, громкоговоритель на колонне, камера-глаз на кран-балке или
## колонне»): in a hall with columns its loudspeaker on one of them (a wall's
## moves there) and an eye on another (or another face of it) - a face whose
## floor before it is free, CUE_OUT off it, facing out. The plan's board is the
## LED board over the north door (LedBoard, tier 1's; task 28: in the plan
## board's model). Task 28 (batch A, No. 53, the art bible: «камера-глаз на
## кран-балке»): the eye is the house's camera (kit house_camera) - on the crane's
## bridge where a hall has one (the bridge's own, overhead), else on a column.
const CUE_OUT := 0.02
const HOUSE_CAMERA := "house_camera"


static func upravdom(layout: RoomLayout) -> void:
	var faces: Array[Dictionary] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) != RoomTemplates.PILLAR:
			continue
		var column := layout.obstacles[index]
		var centre := column.get_center()
		# West, east, south (the north the camera never sees): [out, yaw as a wall's].
		for face: Array in [[Vector2.LEFT, 90.0], [Vector2.RIGHT, -90.0], [Vector2.DOWN, 0.0]]:
			var out: Vector2 = face[0]
			var at := centre + out * (absf(out.x) * column.size.x + absf(out.y) * column.size.y) * 0.5
			if layout.is_free(at + out * 0.35, 0.15):
				faces.append({"column": index, "at": at + out * CUE_OUT, "yaw": float(face[1])})
	if faces.is_empty():
		# A hall with no column: its loudspeaker on a wall, the west one's middle
		# (or the east one's) where its floor is free.
		if not layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "loudspeaker"):
			var half := layout.size * 0.5
			for wall: Array in [[Vector2(-half.x + CUE_OUT, 0.0), -90.0, Vector2.RIGHT], [Vector2(half.x - CUE_OUT, 0.0), 90.0, Vector2.LEFT]]:
				var at: Vector2 = wall[0]
				if layout.is_free(at + (wall[2] as Vector2) * 0.6, 0.3):
					layout.decor.append({"kind": "kit", "kit": "loudspeaker", "at": at, "yaw": float(wall[1])})
					break
		return
	# The wall's ones give way to the columns'.
	var kept: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		if not (String(item.get("kind", "")) == "kit" and ["loudspeaker", "upravdom_eye", HOUSE_CAMERA].has(String(item.get("kit", "")))):
			kept.append(item)
	layout.decor = kept
	# (The south faces carry the cables up their middles: the sides first.)
	faces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["yaw"]) != 0.0 and float(b["yaw"]) == 0.0)
	var speaker: Dictionary = faces[0]
	layout.decor.append({"kind": "kit", "kit": "loudspeaker", "at": speaker["at"], "yaw": speaker["yaw"]})
	var eye: Dictionary = speaker
	for face in faces:
		if int(face["column"]) != int(speaker["column"]):
			eye = face
			break
	if eye == speaker and faces.size() > 1:
		eye = faces[1]
	if eye != speaker:
		layout.decor.append({"kind": "kit", "kit": HOUSE_CAMERA, "at": eye["at"], "yaw": eye["yaw"]})


## Task 27, §4 (docs/levels/tier2.md «Итог»: «разметка пола (декали)»): the
## yellow-black hatched zones of the floor where the work is - each assembly
## line's ends (its loading), the cupola's front (its pouring), ZONE_DEEP deep,
## on free floor only (PlaceLook's decor "hatch_zone", the workshops' markings).
const ZONE_DEEP := 0.9
const ZONED: Array[String] = ["assembly_line", "cupola"]


static func hatch_zones(layout: RoomLayout) -> void:
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index)).trim_prefix(PlaceRooms.KIT_PREFIX)
		if not ZONED.has(kind):
			continue
		var rect := layout.obstacles[index]
		var zones: Array[Rect2] = []
		if kind == "assembly_line":
			if rect.size.y >= rect.size.x:
				zones = [Rect2(rect.position.x, rect.position.y - ZONE_DEEP - 0.1, rect.size.x, ZONE_DEEP), Rect2(rect.position.x, rect.end.y + 0.1, rect.size.x, ZONE_DEEP)]
			else:
				zones = [Rect2(rect.position.x - ZONE_DEEP - 0.1, rect.position.y, ZONE_DEEP, rect.size.y), Rect2(rect.end.x + 0.1, rect.position.y, ZONE_DEEP, rect.size.y)]
		else:
			zones = [Rect2(rect.position.x, rect.end.y + 0.1, rect.size.x, ZONE_DEEP)]
		for zone in zones:
			var free := true
			for corner: Vector2 in [zone.position, zone.end, Vector2(zone.position.x, zone.end.y), Vector2(zone.end.x, zone.position.y), zone.get_center()]:
				if not layout.is_free(corner, 0.02):
					free = false
			if free:
				layout.decor.append({"kind": "hatch_zone", "rect": zone})


## Task 27, §4 (docs/levels/tier2.md: «кабели по полу»): a cable on the floor
## from each column's bundle (its south face) to the nearest numbered machine,
## CABLE_REACH at most, bent a little, across free floor only (no thing, no hole).
const CABLE_REACH := 9.0
const CABLE_BEND := 0.35


static func floor_cables(layout: RoomLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), &"cables"])
	var machines: Array[Rect2] = []
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		if kind.begins_with(PlaceRooms.KIT_PREFIX) and NUMBERED.has(kind.trim_prefix(PlaceRooms.KIT_PREFIX)):
			machines.append(layout.obstacles[index])
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) != RoomTemplates.PILLAR:
			continue
		var column := layout.obstacles[index]
		var from := Vector2(column.get_center().x, column.end.y + 0.25)
		var best := Vector2.INF
		for rect in machines:
			# The point of its side nearest the column.
			var to := Vector2(clampf(from.x, rect.position.x, rect.end.x), clampf(from.y, rect.position.y, rect.end.y))
			if to.distance_to(from) < best.distance_to(from):
				best = to
		if best == Vector2.INF or best.distance_to(from) > CABLE_REACH:
			continue
		var side := (best - from).orthogonal().normalized() * rng.randf_range(-CABLE_BEND, CABLE_BEND)
		# (It comes down the column's bundle: from its face, out, across.)
		var face := Vector2(from.x, column.end.y + 0.08)
		var points := PackedVector2Array([face, from, from.lerp(best, 0.35) + side, from.lerp(best, 0.7) - side * 0.5, best])
		var clear := true
		var length := from.distance_to(best)
		for step in range(1, 10):
			var at := from.lerp(best, float(step) / 10.0)
			# (Off both its ends' things by its own lie.)
			if at.distance_to(from) > 0.4 and at.distance_to(best) > 0.4 and not layout.is_free(at, 0.12):
				clear = false
		if length < 1.0:
			clear = false
		if clear:
			layout.decor.append({"kind": "floor_cable", "points": points})


## Task 27, §4 (the lead after slice 3: the references' wet concrete, the
## lamps' light in its puddles): a puddle under each of `layout`'s lamps,
## WET_OFF off it by the room's seed, on free floor, its glass catching the
## lamp's cold (PlaceLook's decor "wet", "glow").
const WET_OFF := 0.7
const WET_SIZE := Vector2(1.0, 1.5)
const WET_FREE := 0.35


static func wet(layout: RoomLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), &"wet"])
	var puddles: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) != "lamp":
			continue
		var at: Vector2 = item["at"]
		var size := rng.randf_range(WET_SIZE.x, WET_SIZE.y)
		var turn := rng.randf() * TAU
		# (Round the lamp till a spot is free: the puddle's picture is its middle.)
		for attempt in 8:
			var spot := at + Vector2.from_angle(turn + attempt * TAU / 8.0) * WET_OFF
			if layout.is_free(spot, size * WET_FREE) and not layout.on_machine(spot, size * WET_FREE):
				puddles.append({"kind": "wet", "at": spot, "size": size, "yaw": rng.randf_range(0.0, 180.0), "glow": LAMP_COLOR})
				break
	layout.decor.append_array(puddles)


## Task 27, §4: `layout`'s stencils - each numbered machine's inventory number
## on the floor NUMBER_OFF before its south side (its north one when that is
## not free), the shop's name «ЦЕХ № `shop`» on the far wall where no door
## nor wall thing is.
static func stencil(layout: RoomLayout, shop: int) -> void:
	var seed := hash(String(layout.id))
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		if not kind.begins_with(PlaceRooms.KIT_PREFIX) or not NUMBERED.has(kind.trim_prefix(PlaceRooms.KIT_PREFIX)):
			continue
		var rect := layout.obstacles[index]
		# Before its south side, else its north one, else a side (a row of
		# them flush: their fronts to the walkway).
		for at: Vector2 in [Vector2(rect.get_center().x, rect.end.y + NUMBER_OFF), Vector2(rect.get_center().x, rect.position.y - NUMBER_OFF),
				Vector2(rect.end.x + NUMBER_OFF, rect.get_center().y), Vector2(rect.position.x - NUMBER_OFF, rect.get_center().y)]:
			if layout.is_free(at, NUMBER_HEIGHT):
				layout.decor.append({"kind": "stencil", "at": at, "floor": true, "height": NUMBER_HEIGHT, "text": T2Materials.inventory_number(seed, index)})
				break
	var half := layout.size * 0.5
	var best := NAN
	var best_room := -1.0
	for step in range(-int(half.x) + 3, int(half.x) - 2):
		var x := float(step)
		var room := INF
		for door in layout.doors:
			if door.y < -half.y + 0.5:
				room = minf(room, absf(door.x - x))
		for item: Dictionary in layout.decor:
			var at: Variant = item.get("at")
			if at is Vector2 and (at as Vector2).y < -half.y + 1.0 and String(item.get("kind", "")) != "lamp":
				room = minf(room, absf((at as Vector2).x - x))
		if room > best_room + 0.001:
			best_room = room
			best = x
	if not is_nan(best) and best_room >= 2.0:
		layout.decor.append({"kind": "stencil", "at": Vector2(best, -half.y + 0.03), "yaw": 0.0, "lift": SHOP_NAME_LIFT, "height": SHOP_NAME_HEIGHT, "text": "ЦЕХ № %d" % shop})


## Rules §8яв.6: the trusses along the far wall of a hall and, in a wide one,
## the crane's bridge before them (decor kits, no body).
static func overhead(layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var runs := floori((layout.size.x - 2.0) / TRUSS_RUN)
	for i in runs:
		var x := -TRUSS_RUN * float(runs - 1) * 0.5 + TRUSS_RUN * float(i)
		layout.decor.append({"kind": "kit", "kit": "truss_run", "at": Vector2(x, -half.y + TRUSS_IN), "yaw": 0.0, "lift": TRUSS_LIFT})
	if layout.size.x >= CRANE_MIN:
		layout.decor.append({"kind": "kit", "kit": "crane_bridge", "at": Vector2(0.0, -half.y + CRANE_IN), "yaw": 0.0, "lift": CRANE_LIFT})
		# Task 28: the house's camera on the bridge (its own), not on a column.
		layout.decor = layout.decor.filter(func(item: Dictionary) -> bool: return String(item.get("kit", "")) != HOUSE_CAMERA)


## §8с.12: the white lines of the aisles along a form's walls, LINE_IN inside
## them, broken where a thing, a place, a hole, the shaft or a door's front
## stands on them: [from, to] each, LINE_MIN long at least.
static func aisle_lines(layout: RoomLayout) -> Array:
	var room := layout.bounds().grow(-LINE_IN)
	var sides: Array = [
		[room.position, Vector2(room.end.x, room.position.y)],
		[Vector2(room.position.x, room.end.y), room.end],
		[room.position, Vector2(room.position.x, room.end.y)],
		[Vector2(room.end.x, room.position.y), room.end],
	]
	var out: Array = []
	for side: Array in sides:
		var from: Vector2 = side[0]
		var to: Vector2 = side[1]
		var length := from.distance_to(to)
		var run_from := Vector2.INF
		var last := Vector2.INF
		var steps := floori(length / LINE_STEP)
		for step in steps + 1:
			var at := from.lerp(to, float(step) / float(maxi(steps, 1)))
			if _line_free(layout, at):
				if run_from == Vector2.INF:
					run_from = at
				last = at
			else:
				if run_from != Vector2.INF and run_from.distance_to(last) >= LINE_MIN:
					out.append([run_from, last])
				run_from = Vector2.INF
		if run_from != Vector2.INF and run_from.distance_to(last) >= LINE_MIN:
			out.append([run_from, last])
	return out


static func _line_free(layout: RoomLayout, at: Vector2) -> bool:
	if not layout.is_free(at, LINE_CLEAR):
		return false
	for place: Dictionary in layout.places:
		if (place["rect"] as Rect2).grow(LINE_CLEAR).has_point(at):
			return false
	for door in layout.doors:
		if door.distance_to(at) < PlaceRooms.DOOR_FRONT + 0.5:
			return false
	return true


## Rules §8т.2, §8т.4 (task 21, idea 4): the fused grow into the workshops'
## machines - by a machines' row, a boiler room or a take-apart (an assembly or
## a kit of the form's), the middle of one of its sides FUSED_OFF out; on free
## floor off the machines (belts, presses), FUSED_FROM_SPAWN off the hero's way
## in, FUSED_FROM_DOOR off the doors, FUSED_APART apart. Up to `count` by `rng`.
const FUSED_THEMES: Array[StringName] = [Assemblies.MACHINES, Assemblies.BOILER, Assemblies.SCRAPYARD]
const FUSED_OFF := 0.75
const FUSED_CLEAR := 0.6
const FUSED_FROM_SPAWN := 5.0
const FUSED_FROM_DOOR := 3.0
const FUSED_FROM_ENTRY := 2.0
const FUSED_APART := 4.0
## Rules §8як.9 with tasks 30.3 and 41 (dev2's diagnosis of the author's run: the
## kits along the walls left no wall a free 6 m; the author's answer to question
## 41, cadf11f: the fused static, no rails): the fused's lines - where he stands,
## along the row of machines he grew into, on its aisle side - FUSED_LINE_OFF off
## the machines' face, every point of it within FUSED_LINE_ALONG of one (a row
## with gaps up to ~2 m one line), his floor free all along (_line_fits), the
## aisle before it free (FUSED_LINE_FRONT: the share FUSED_LINE_FRONT_FREE of its
## points free that far out), FUSED_LINE_MIN long at least; the room's best
## FUSED_LINE_MOST of them by their middles' distance to the room's middle (the
## fight's), FUSED_LINE_APART apart. The meat proxies and the sand box stand off
## them (laid after them), so they are read without them (DRESS_KINDS).
const FUSED_LINE_OFF := 0.75
const FUSED_LINE_ALONG := 1.25
const FUSED_LINE_MIN := 4.0
const FUSED_LINE_STEP := 0.25
const FUSED_LINE_FRONT: Array[float] = [1.5, 2.5]
const FUSED_LINE_FRONT_FREE := 0.6
const FUSED_LINE_MOST := 2
const FUSED_LINE_APART := 2.5
## No point of a rail this near the hero's way in (his reach, fused/reach 3, and
## a metre): his cart does not ride up to strike the hero coming in.
const FUSED_LINE_FROM_SPAWN := 4.0
const DRESS_KINDS: Array[String] = ["meat_proxy", "kit:sand_box"]


## The rects of the room's things the fused may grow into (FUSED_THEMES').
static func fused_machines(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		if not kind.begins_with(Assemblies.PREFIX):
			continue
		var record := Assemblies.info(kind.trim_prefix(Assemblies.PREFIX))
		if FUSED_THEMES.has(record.get("theme", &"")):
			out.append(layout.obstacles[index])
	return out


static func fused_spots(layout: RoomLayout, count: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	if count <= 0 or fused_machines(layout).is_empty():
		return out
	# §8як.9: one on each line (fused_lines: along his machines), at its point nearest
	# the room's middle, FUSED_FROM_SPAWN off the hero's way in, FUSED_APART apart.
	var runs := fused_lines(layout)
	var order: Array[int] = []
	for index in range(0, runs.size(), 2):
		order.append(index)
	_shuffle(order, rng)
	for index in order:
		if out.size() >= count:
			break
		var best := Vector2.INF
		var steps := maxi(int(runs[index].distance_to(runs[index + 1]) / FUSED_LINE_STEP), 1)
		for step in steps + 1:
			var at := runs[index].lerp(runs[index + 1], float(step) / steps)
			if at.distance_to(layout.player_spawn) < FUSED_FROM_SPAWN:
				continue
			var apart := true
			for taken in out:
				apart = apart and taken.distance_to(at) >= FUSED_APART
			if apart and (best == Vector2.INF or at.length() < best.length()):
				best = at
		if best != Vector2.INF:
			out.append(best)
	return out


## Rules §8як.9 (tasks 30.3, 41): the fused's lines of `layout` (pairs of ends) -
## see FUSED_LINE_OFF.
static func fused_lines(layout: RoomLayout) -> PackedVector2Array:
	var machines := fused_machines(layout)
	var half := layout.size * 0.5
	var found: Array[Dictionary] = []
	var lines: Dictionary = {}
	for rect in machines:
		# Its four sides FUSED_LINE_OFF out, each a line across the room: [from, to, out].
		for side: Array in [
			[Vector2(-half.x, rect.position.y - FUSED_LINE_OFF), Vector2(half.x, rect.position.y - FUSED_LINE_OFF), Vector2.UP],
			[Vector2(-half.x, rect.end.y + FUSED_LINE_OFF), Vector2(half.x, rect.end.y + FUSED_LINE_OFF), Vector2.DOWN],
			[Vector2(rect.position.x - FUSED_LINE_OFF, -half.y), Vector2(rect.position.x - FUSED_LINE_OFF, half.y), Vector2.LEFT],
			[Vector2(rect.end.x + FUSED_LINE_OFF, -half.y), Vector2(rect.end.x + FUSED_LINE_OFF, half.y), Vector2.RIGHT],
		]:
			var from: Vector2 = side[0]
			var out_way: Vector2 = side[2]
			var key := "%s|%.2f" % [out_way, from.y if is_zero_approx(out_way.x) else from.x]
			if lines.has(key):
				continue
			lines[key] = true
			found.append_array(_line_runs(layout, machines, from, side[1], out_way))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) < float(b["score"]))
	var out := PackedVector2Array()
	for run: Dictionary in found:
		if out.size() >= FUSED_LINE_MOST * 2:
			break
		var apart := true
		for index in range(0, out.size(), 2):
			var near := Geometry2D.get_closest_points_between_segments(run["from"], run["to"], out[index], out[index + 1])
			apart = apart and near[0].distance_to(near[1]) >= FUSED_LINE_APART
		if apart:
			out.append(run["from"])
			out.append(run["to"])
	return out


## The runs of the line `from`-`to` (its aisle `out`) a fused's line may lie on:
## every point of his floor free (_line_fits) and along a machine (FUSED_LINE_ALONG), FUSED_LINE_MIN
## long, the aisle before it free - each {from, to, score}.
static func _line_runs(layout: RoomLayout, machines: Array[Rect2], from: Vector2, to: Vector2, out_way: Vector2) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	var steps := int(from.distance_to(to) / FUSED_LINE_STEP)
	var start := -1
	for step in steps + 2:
		var fits := false
		if step <= steps:
			var at := from.lerp(to, float(step) / steps)
			fits = _line_fits(layout, at) and _along_machines(machines, at)
		if fits and start < 0:
			start = step
		elif not fits and start >= 0:
			var a := from.lerp(to, float(start) / steps)
			var b := from.lerp(to, float(step - 1) / steps)
			start = -1
			if a.distance_to(b) < FUSED_LINE_MIN - 0.001:
				continue
			var count := 0
			var free := 0
			var points := maxi(int(a.distance_to(b) / FUSED_LINE_STEP), 1)
			for i in points + 1:
				var on := a.lerp(b, float(i) / points)
				for ahead in FUSED_LINE_FRONT:
					count += 1
					if _bare_free(layout, on + out_way * ahead, 0.3):
						free += 1
			if float(free) / float(count) < FUSED_LINE_FRONT_FREE:
				continue
			runs.append({"from": a, "to": b, "score": (a + b).length() * 0.5})
	return runs


static func _along_machines(machines: Array[Rect2], at: Vector2) -> bool:
	for rect in machines:
		if Assemblies.apart(Rect2(at, Vector2.ZERO), rect) <= FUSED_LINE_ALONG:
			return true
	return false


## A fused may stand at `at` on his line: free floor off the machines, the doors
## and the ways in, FUSED_LINE_FROM_SPAWN off the hero's way in; the room's dress
## (DRESS_KINDS) aside.
static func _line_fits(layout: RoomLayout, at: Vector2) -> bool:
	if not _bare_free(layout, at, FUSED_CLEAR) or layout.on_machine(at, FUSED_CLEAR + 0.3):
		return false
	if at.distance_to(layout.player_spawn) < FUSED_LINE_FROM_SPAWN:
		return false
	for door in layout.doors:
		if door.distance_to(at) < FUSED_FROM_DOOR:
			return false
	for point in layout.entry_points:
		if point.distance_to(at) < FUSED_FROM_ENTRY:
			return false
	return true


## RoomLayout.is_free with the room's dress (DRESS_KINDS: laid off the fused's lines) left out.
static func _bare_free(layout: RoomLayout, at: Vector2, radius: float) -> bool:
	if layout.is_free(at, radius):
		return true
	if not layout.bounds().grow(-radius).has_point(at):
		return false
	for index in layout.obstacles.size():
		if layout.obstacles[index].grow(radius).has_point(at) and not layout.is_broken(index) and not DRESS_KINDS.has(String(layout.obstacle_kind(index))):
			return false
	if layout.has_shaft() and layout.shaft.grow(radius).has_point(at):
		return false
	for block in layout.blocks:
		if block.grow(radius).has_point(at):
			return false
	for hatch in layout.hatches:
		if hatch.grow(radius).has_point(at):
			return false
	for drop in layout.drops:
		if drop.grow(radius).has_point(at):
			return false
	return true


static func _fused_fits(layout: RoomLayout, at: Vector2) -> bool:
	if not layout.is_free(at, FUSED_CLEAR) or layout.on_machine(at, FUSED_CLEAR + 0.3):
		return false
	if at.distance_to(layout.player_spawn) < FUSED_FROM_SPAWN:
		return false
	for door in layout.doors:
		if door.distance_to(at) < FUSED_FROM_DOOR:
			return false
	for point in layout.entry_points:
		if point.distance_to(at) < FUSED_FROM_ENTRY:
			return false
	return true


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = items[i]
		items[i] = items[j]
		items[j] = keep


## The machines of a fighting room of tier 2 whose number among them is
## `ordinal` (from 1): none in the even ones (§8с.13: the odd ones, 1, 3, 5),
## in the odd ones - the n-th of them by (ordinal + 1) / 2 - the first a belt,
## the second a pair (a belt and a press on its end), the others a belt or a
## press, sometimes a pair, by `seed`. Puts them on `layout` (belts, presses)
## and takes as many old hazards out of it. Returns what was laid: {belt, press, pair}.
## `pair_due` (the director's: the tier's sure pair not laid yet): a pair from
## the second machine room on, till one is laid (a room with no room for it
## hands it on to the next one).
static func lay(layout: RoomLayout, ordinal: int, seed: int, pair_due: bool = false) -> Dictionary:
	var laid := {"belt": false, "press": false, "pair": false}
	if not machine_room(ordinal):
		return laid
	# Rules §8яв.4: the sewing hall has no hazards of its own.
	if String(layout.id).contains(String(WorkshopRooms.SEWING_HALL)):
		return laid
	@warning_ignore("integer_division")
	var nth := (ordinal + 1) / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"workshops"])
	# What the room keeps whatever comes (its drops, hatches, gas): the machines
	# no more than env/count_max leaves beside them (§2.16: 2-4 in all).
	var room_for := roundi(EnvTargets.tuned(&"env/count_max")) - _kept(layout)
	if room_for <= 0:
		return laid
	var want_belt := rng.randf() < 0.6
	var pair := want_belt and rng.randi_range(1, PAIR_ONE_IN) == 1
	if nth == 1:
		want_belt = true
		pair = false
	elif nth == 2 or pair_due:
		want_belt = true
		pair = true
	pair = pair and room_for >= 2
	# §8с.13: the room's floor and its doors for the hero, before any machine.
	var ways := ways_of(layout)
	if want_belt:
		# The sure pair looks for a belt whose end has the press's plate's room.
		var belt := find_belt(layout, rng, pair, ways)
		if belt.is_empty() and pair:
			belt = find_belt(layout, rng, false, ways)
		if not belt.is_empty():
			layout.belts.append(belt)
			laid["belt"] = true
			if pair:
				var on_end := press_on_belt(belt)
				if press_fits(layout, on_end, true):
					layout.presses.append(on_end)
					# (A belt found for no pair: its press may cut a door off.)
					if doors_reached(layout, ways):
						laid["press"] = true
						laid["pair"] = true
					else:
						layout.presses.pop_back()
	if not laid["belt"]:
		var press := find_press(layout, rng, ways)
		if press != Rect2():
			layout.presses.append(press)
			laid["press"] = true
	_make_room(layout, int(laid["belt"]) + int(laid["press"]))
	return laid


## True when the fighting room `ordinal` of tier 2 has machines (§8с.13: the odd ones).
static func machine_room(ordinal: int) -> bool:
	return ordinal > 0 and ordinal % 2 == 1


## §8с.13: the press's plate centred on `belt`'s end ({rect, along}) - a metre
## over the belt, a metre past it: what the belt carries stops in its middle.
static func press_on_belt(belt: Dictionary) -> Rect2:
	var rect: Rect2 = belt["rect"]
	var along: Vector2 = belt["along"]
	var centre := rect.get_center()
	var half_length := (rect.size.x if absf(along.x) > 0.5 else rect.size.y) * 0.5
	var at := centre + along * half_length
	return Rect2(at - PRESS_SIZE * 0.5, PRESS_SIZE)


## A belt on free floor of `layout`: {rect, along}; {} when none fits. With
## `pair`, only one whose end has room for the press's plate (press_on_belt).
## §8с.13: none (with its press) that cuts a door off (doors_reached; `ways` the
## room's floor, ways_of).
static func find_belt(layout: RoomLayout, rng: RandomNumberGenerator, pair: bool = false, ways: Dictionary = {}) -> Dictionary:
	for length in BELT_LENGTHS:
		var found: Array[Dictionary] = []
		for across_x: bool in [true, false]:
			var size := Vector2(length, BELT_WIDTH) if across_x else Vector2(BELT_WIDTH, length)
			for rect in _grid(layout, size):
				if _fits(layout, rect, false, BELT_CLEAR):
					var way := Vector2(1.0, 0.0) if across_x else Vector2(0.0, 1.0)
					for along: Vector2 in ([way, -way] if pair else [way if rng.randf() < 0.5 else -way]):
						var belt := {"rect": rect, "along": along}
						if not pair or press_fits(layout, press_on_belt(belt), true):
							found.append(belt)
		if found.is_empty():
			continue
		if ways.is_empty():
			ways = ways_of(layout)
		# Drawn as before; one that cuts a door off out, the next drawn.
		while not found.is_empty():
			var index := rng.randi_range(0, found.size() - 1)
			var belt: Dictionary = found[index]
			layout.belts.append(belt)
			if pair:
				layout.presses.append(press_on_belt(belt))
			var reaches := doors_reached(layout, ways)
			layout.belts.pop_back()
			if pair:
				layout.presses.pop_back()
			if reaches:
				return belt
			found.remove_at(index)
	return {}


## A press's plate on free floor of `layout`; Rect2() when none fits - §8с.13:
## none that cuts a door off.
static func find_press(layout: RoomLayout, rng: RandomNumberGenerator, ways: Dictionary = {}) -> Rect2:
	var found: Array[Rect2] = []
	for rect in _grid(layout, PRESS_SIZE):
		if press_fits(layout, rect, false):
			found.append(rect)
	if not found.is_empty() and ways.is_empty():
		ways = ways_of(layout)
	while not found.is_empty():
		var index := rng.randi_range(0, found.size() - 1)
		layout.presses.append(found[index])
		var reaches := doors_reached(layout, ways)
		layout.presses.pop_back()
		if reaches:
			return found[index]
		found.remove_at(index)
	return Rect2()


## §8с.13: the room's floor for the hero before any machine - {origin, cols,
## free (a byte a cell: 1 walkable), start (his way in's cell), doors (each
## door's cells by its front, only the doors this floor reaches)}.
static func ways_of(layout: RoomLayout) -> Dictionary:
	var room := layout.bounds()
	var cols := ceili(room.size.x / WAY_CELL)
	var rows := ceili(room.size.y / WAY_CELL)
	var free := PackedByteArray()
	free.resize(cols * rows)
	var ways := {"origin": room.position, "cols": cols, "rows": rows, "free": free}
	for index in free.size():
		free[index] = 1 if layout.is_free(_way_cell(ways, index), HERO_RADIUS) else 0
	ways["free"] = free
	var start := -1
	var nearest := INF
	for index in free.size():
		var distance := _way_cell(ways, index).distance_squared_to(layout.player_spawn)
		if free[index] == 1 and distance < nearest:
			nearest = distance
			start = index
	ways["start"] = start
	var doors: Array[PackedInt32Array] = []
	for door in layout.doors:
		var inward := layout.inward_normal(door)
		if inward == Vector2.ZERO:
			inward = (room.get_center() - door).normalized()
		var front := door + inward * DOOR_FRONT
		var cells := PackedInt32Array()
		for index in free.size():
			if free[index] == 1 and _way_cell(ways, index).distance_to(front) <= DOOR_NEAR:
				cells.append(index)
		doors.append(cells)
	# Only the doors its floor reaches are the machines' care (a door cut off
	# by the room itself is no machine's doing).
	var reached := _flood(ways, PackedByteArray(), PackedByteArray())
	var kept: Array[PackedInt32Array] = []
	for cells in doors:
		if _any_reached(reached, cells):
			kept.append(cells)
	ways["doors"] = kept
	return ways


## §8с.13: every door `ways` (ways_of) holds reached with `layout`'s machines
## laid - the presses' plates no floor, a belt's cells crossed only.
static func doors_reached(layout: RoomLayout, ways: Dictionary = {}) -> bool:
	if ways.is_empty():
		ways = ways_of(layout)
	var free: PackedByteArray = ways["free"]
	var blocked := PackedByteArray()
	blocked.resize(free.size())
	var across := PackedByteArray()
	across.resize(free.size())
	for index in free.size():
		if free[index] == 0:
			continue
		var at := _way_cell(ways, index)
		for press in layout.presses:
			if press.grow(HERO_RADIUS).has_point(at):
				blocked[index] = 1
		for belt: Dictionary in layout.belts:
			if (belt["rect"] as Rect2).has_point(at):
				var along: Vector2 = belt["along"]
				across[index] = 2 if absf(along.x) > 0.5 else 1
	var reached := _flood(ways, blocked, across)
	for cells: PackedInt32Array in ways["doors"]:
		if not _any_reached(reached, cells):
			return false
	return true


## The cells reached from `ways`' start: 4 ways round, not `blocked`; on a belt's
## cell (`across` its step's axis) only across it.
static func _flood(ways: Dictionary, blocked: PackedByteArray, across: PackedByteArray) -> PackedByteArray:
	var free: PackedByteArray = ways["free"]
	var cols: int = ways["cols"]
	var rows: int = ways["rows"]
	var reached := PackedByteArray()
	reached.resize(free.size())
	var start: int = ways["start"]
	if start < 0 or (not blocked.is_empty() and blocked[start] == 1):
		return reached
	reached[start] = 1
	var queue := PackedInt32Array([start])
	var head := 0
	while head < queue.size():
		var index := queue[head]
		head += 1
		var col := index % cols
		@warning_ignore("integer_division")
		var row := (index - col) / cols
		for step in WAY_STEPS:
			var next_col := col + step.x
			var next_row := row + step.y
			if next_col < 0 or next_col >= cols or next_row < 0 or next_row >= rows:
				continue
			var next := next_row * cols + next_col
			if free[next] == 0 or reached[next] == 1:
				continue
			if not blocked.is_empty() and blocked[next] == 1:
				continue
			if not across.is_empty() and ((across[index] != 0 and across[index] != step.z) or (across[next] != 0 and across[next] != step.z)):
				continue
			reached[next] = 1
			queue.append(next)
	return reached


static func _any_reached(reached: PackedByteArray, cells: PackedInt32Array) -> bool:
	for index in cells:
		if reached[index] == 1:
			return true
	return false


static func _way_cell(ways: Dictionary, index: int) -> Vector2:
	var cols: int = ways["cols"]
	var col := index % cols
	var origin: Vector2 = ways["origin"]
	@warning_ignore("integer_division")
	var row := (index - col) / cols
	return origin + (Vector2(col, row) + Vector2(0.5, 0.5)) * WAY_CELL


static func press_fits(layout: RoomLayout, rect: Rect2, on_belt: bool) -> bool:
	return _fits(layout, rect, on_belt)


## The rects of `size` on a STEP grid inside the room, FROM_WALL off its walls.
static func _grid(layout: RoomLayout, size: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var room := layout.bounds().grow(-FROM_WALL)
	var x := room.position.x
	while x + size.x <= room.end.x + 0.001:
		var z := room.position.y
		while z + size.y <= room.end.y + 0.001:
			out.append(Rect2(Vector2(x, z), size))
			z += STEP
		x += STEP
	return out


## `rect` on free floor of `layout` (§8с.5, §8с.12): off its things, places,
## holes and shaft, its doors' fronts, the hero's way in, the enemies' ways in
## and spawn points, the old hazards and the machines laid (a press on its
## belt's end, `on_belt`, may lie on that belt).
static func _fits(layout: RoomLayout, rect: Rect2, on_belt: bool, clear: float = FROM_SOLID) -> bool:
	var grown := rect.grow(clear)
	for solid in Assemblies.solids_of(layout):
		if solid.intersects(grown):
			return false
	for place: Dictionary in layout.places:
		if (place["rect"] as Rect2).intersects(grown):
			return false
	if rect.grow(FROM_SPAWN).has_point(layout.player_spawn):
		return false
	for door in layout.doors:
		if rect.grow(FROM_DOOR).has_point(door):
			return false
	for point in layout.entry_points:
		if rect.grow(FROM_ENTRY).has_point(point):
			return false
	for point in layout.enemy_spawns:
		if rect.grow(FROM_ENEMY_SPAWN).has_point(point):
			return false
	var hazards: Array[Vector2] = []
	for point in layout.panels:
		hazards.append(point)
	for point in layout.pipes:
		hazards.append(point)
	for point in layout.barrels:
		hazards.append(point)
	for point in hazards:
		if rect.grow(FROM_HAZARD).has_point(point):
			return false
	for belt: Dictionary in layout.belts:
		if not on_belt and (belt["rect"] as Rect2).grow(FROM_SOLID).intersects(rect):
			return false
	for press in layout.presses:
		if press.grow(FROM_SOLID).intersects(rect):
			return false
	return true


## The hazards of `layout` no machine takes the place of: its drops, its
## hatches, its gas cylinders.
static func _kept(layout: RoomLayout) -> int:
	var gas := 0
	for at in layout.barrels:
		if layout.gas.has(at):
			gas += 1
	return layout.drops.size() + layout.hatches.size() + gas


## §8с.5: the machines in place of the old hazards - 2-4 a room in all
## (env/count_max): `added` of them taken out, the barrels first, then the
## panels, the pipes; never below what the room keeps (its drops, its gas).
static func _make_room(layout: RoomLayout, added: int) -> void:
	var high := roundi(EnvTargets.tuned(&"env/count_max"))
	var count := func() -> int:
		return layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.hatches.size() + layout.drops.size() + layout.belts.size() + layout.presses.size()
	var out := added
	while out > 0 or count.call() > high:
		var taken := false
		for index in range(layout.barrels.size() - 1, -1, -1):
			if not layout.gas.has(layout.barrels[index]):
				layout.barrels.remove_at(index)
				taken = true
				break
		if not taken and not layout.panels.is_empty():
			layout.panels.remove_at(layout.panels.size() - 1)
			taken = true
		if not taken and not layout.pipes.is_empty():
			layout.pipes.remove_at(layout.pipes.size() - 1)
			taken = true
		if not taken:
			return
		out -= 1
