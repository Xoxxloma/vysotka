## The dress of tier 4's way behind the walls, «Изнанка» (TierDress; docs/levels/tier4.md §1.11-1.13, §3.4): the
## palace's hazards and rules, none of its marble and silk - black-painted walls with the fly ropes and their weights'
## rail, lattice props of the stage for columns, raised stage lifts for the masses, cable trays for the mains, the
## staff's grey doors; the light a cold white, the machines' own the service's amber (§1.0: most of it here). The floor
## is the place's: the gridiron's grating, the trap room's black boards, the technical floor's concrete. Its rooms -
## rooms/service_ways.gd. No class_name: TierDef.BACKSTAGE_DRESS.
extends "res://art/service_dress.gd"

const HALLS := preload("res://art/palace_look.gd")
const PARTS := preload("res://art/service_parts.gd")
const WALLS := preload("res://art/service_walls.gd")

## The centre lamps: the palace's cold neutral white.
const COLOR_LAMP := Color(0.96, 0.96, 0.95)
## The service's amber, a machine's lamp: the Housekeeper's hue, dimmer than its boards.
const AMBER := NeonLook.AMBER
## The ways in it draws (the rest - the house's).
const WAYS: Array[StringName] = [RoomLayout.ENTRY_VENT, RoomLayout.ENTRY_BREACH, RoomLayout.ENTRY_DOOR]
const COLOR_STEEL := Color(0.42, 0.41, 0.39)
const COLOR_IRON := Color(0.17, 0.17, 0.18)
const COLOR_DARK := Color(0.07, 0.07, 0.075)
const COLOR_ROPE := Color(0.56, 0.52, 0.45)
const COLOR_SHEET := Color(0.42, 0.42, 0.42)
## The wall: black paint over plaster, a graphite band at its foot.
const COLOR_WALL := Color(0.46, 0.435, 0.4)
const COLOR_BAND := Color(0.29, 0.275, 0.255)
const WALL_TILE := 3.0
const WALL_PIXELS := 256
const BAND_HIGH := 0.95
## The floors: the picture's side (m), its pixels; the gridiron's slats and bearers, the stage's boards.
const FLOOR_TILE := 4.0
const FLOOR_PIXELS := 512
const COLOR_SLAT := Color(0.44, 0.44, 0.45)
const COLOR_GAP := Color(0.19, 0.19, 0.2)
const SLATS := 20
const BEARERS := 2
const COLOR_BOARD := Color(0.45, 0.42, 0.39)
const COLOR_SEAM := Color(0.24, 0.225, 0.215)
const BOARDS := 14
## Which form has which floor (the rest: clean concrete).
const GRID_FORM := &"cable_tunnel"
const STAGE_FORM := &"vent_box"
## A lattice prop: its legs' half span, a leg's side, its bays.
const LEG := 0.1
const BAYS := 3
## The fly ropes on the far wall: how many a set, how far apart, from the crest to the locking rail.
const ROPES := 6
const ROPE_STEP := 0.17
const ROPE_RADIUS := 0.02
const LOCK_RAIL := 1.05
const ROPE_EVERY := 3.0
## A cable tray over its saddles, its cables.
const TRAY_HIGH := 0.42
const CABLES: Array[float] = [0.085, 0.06, 0.1, 0.07, 0.085]
const CABLE_TONES: Array[Color] = [Color(0.13, 0.13, 0.13), Color(0.46, 0.44, 0.4), Color(0.2, 0.2, 0.2), Color(0.5, 0.37, 0.19), Color(0.26, 0.25, 0.24)]
## A strap over the cables every so far.
const STRAP_EVERY := 2.0
## The amber lamps by the ropes: how strong, how far (a wall's thing: the floor hardly lit).
const LAMP_ENERGY := 1.3
const LAMP_RANGE := 2.6
const LAMPS := 3

static var _wall_paint: StandardMaterial3D
static var _grid: StandardMaterial3D
static var _stage: StandardMaterial3D

func _init() -> void:
	super(HALLS.new(), PARTS.paint(COLOR_STEEL, 0.3, 0.6), AMBER, 0.8, COLOR_LAMP)


## A dead stage behind the wall: ropes, timber, an orchestra tuning far off.
func ambience() -> StringName:
	return &"amb_backstage_loop"


# --- the background ----------------------------------------------------------

func wall() -> StandardMaterial3D:
	if _wall_paint == null:
		var image := Image.create_empty(WALL_PIXELS, WALL_PIXELS, false, Image.FORMAT_RGB8)
		image.fill(COLOR_WALL)
		var foot := roundi(WALL_PIXELS * (1.0 - BAND_HIGH / WALL_TILE))
		image.fill_rect(Rect2i(0, foot, WALL_PIXELS, WALL_PIXELS - foot), COLOR_BAND)
		# The steel ribs of the fly tower.
		for x: int in [0, WALL_PIXELS >> 1]:
			image.fill_rect(Rect2i(x, 0, 10, WALL_PIXELS), COLOR_BAND.lightened(0.08))
			image.fill_rect(Rect2i(x + 10, 0, 2, WALL_PIXELS), COLOR_BAND.darkened(0.3))
		_wall_paint = _mapped(image, WALL_TILE, 0.9)
	return _wall_paint


func floor_of(layout: RoomLayout) -> StandardMaterial3D:
	match PlaceKit.form_of(layout.id):
		GRID_FORM:
			if _grid == null:
				_grid = _mapped(_grating(), FLOOR_TILE, 0.7)
			return _grid
		STAGE_FORM:
			if _stage == null:
				_stage = _mapped(_boards(), FLOOR_TILE, 0.85)
			return _stage
	return DuctSurfaces.concrete(true)


static func _mapped(image: Image, tile: float, roughness: float) -> StandardMaterial3D:
	image.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(image)
	made.roughness = roughness
	made.metallic_specular = 0.25
	made.uv1_triplanar = true
	made.uv1_world_triplanar = true
	made.uv1_scale = Vector3.ONE / tile
	return made


## The gridiron: long steel slats with the dark between them, bearers across.
static func _grating() -> Image:
	var image := Image.create_empty(FLOOR_PIXELS, FLOOR_PIXELS, false, Image.FORMAT_RGB8)
	image.fill(COLOR_GAP)
	var step := float(FLOOR_PIXELS) / SLATS
	for i in SLATS:
		image.fill_rect(Rect2i(0, roundi(i * step), FLOOR_PIXELS, roundi(step * 0.68)), COLOR_SLAT if i % 2 == 0 else COLOR_SLAT.darkened(0.05))
	for i in BEARERS:
		var x := roundi(FLOOR_PIXELS * (float(i) + 0.5) / BEARERS)
		image.fill_rect(Rect2i(x - 9, 0, 18, FLOOR_PIXELS), COLOR_SLAT.darkened(0.12))
		image.fill_rect(Rect2i(x + 9, 0, 3, FLOOR_PIXELS), COLOR_GAP)
	return image


## The black boards under the stage: worn, laid along the room, their butts apart.
static func _boards() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	var image := Image.create_empty(FLOOR_PIXELS, FLOOR_PIXELS, false, Image.FORMAT_RGB8)
	var step := float(FLOOR_PIXELS) / BOARDS
	for i in BOARDS:
		var from := roundi(i * step)
		var deep := roundi((i + 1) * step) - from
		var butt := rng.randi_range(0, FLOOR_PIXELS - 1)
		for half in 2:
			var tone := COLOR_BOARD.lightened(rng.randf_range(0.0, 0.05)).darkened(rng.randf_range(0.0, 0.08))
			var x := butt if half == 0 else 0
			image.fill_rect(Rect2i(x, from, FLOOR_PIXELS - butt if half == 0 else butt, deep), tone)
		image.fill_rect(Rect2i(0, from, FLOOR_PIXELS, 2), COLOR_SEAM)
		image.fill_rect(Rect2i(butt, from, 2, deep), COLOR_SEAM)
	return image


# --- the things --------------------------------------------------------------

func build_obstacle(holder: Node3D, layout: RoomLayout, index: int) -> bool:
	var rect := layout.obstacles[index]
	match layout.obstacle_kind(index):
		PlaceKit.PILLAR:
			_prop(holder, rect)
		PlaceKit.DUCT:
			if PlaceKit.form_of(layout.id) == STAGE_FORM:
				_platform(holder, rect)
			else:
				_climate(holder, rect)
		PlaceKit.MAINS:
			_tray(holder, rect)
		_:
			return false
	return true


## A column: a lattice prop of the stage - four legs, braces, its dark hoist inside, a plate on top.
func _prop(holder: Node3D, rect: Rect2) -> void:
	var root := Node3D.new()
	root.name = "Column"
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	holder.add_child(root)
	var top := ArenaFrame.WALL_HEIGHT
	var wide := minf(rect.size.x, rect.size.y)
	var iron := PARTS.paint(COLOR_IRON, 0.3, 0.6)
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	var parts := PARTS.new()
	parts.box(Vector3(wide + 0.06, 0.14, wide + 0.06), Vector3(0.0, 0.07, 0.0), steel)
	parts.box(Vector3(wide * 0.42, top - 0.3, wide * 0.42), Vector3(0.0, top * 0.5, 0.0), PARTS.paint(COLOR_DARK))
	var half := (wide - LEG) * 0.5
	for x: float in [-half, half]:
		for z: float in [-half, half]:
			parts.box(Vector3(LEG, top - 0.2, LEG), Vector3(x, top * 0.5, z), steel)
	var bay := (top - 0.4) / BAYS
	for i in BAYS:
		var low := 0.2 + bay * i
		for face: Vector3 in [Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)]:
			var across := Vector3.UP.cross(face) * half
			var out := face * (half + LEG * 0.3)
			var up := Vector3(0.0, low + bay, 0.0)
			var down := Vector3(0.0, low, 0.0)
			parts.bar(out + down - across, out + up + across, 0.05, 0.03, face, steel)
			parts.bar(out + down + across, out + up - across, 0.05, 0.03, face, steel)
			parts.bar(out + up - across, out + up + across, 0.06, 0.04, face, iron)
	parts.box(Vector3(wide + 0.1, 0.16, wide + 0.1), Vector3(0.0, top - 0.08, 0.0), steel)
	# The hoist on its top: from above a winding drum in its cheeks, not a plain lid.
	parts.rod(Vector3(-0.34, top + 0.22, 0.0), Vector3(0.34, top + 0.22, 0.0), 0.2, PARTS.paint(COLOR_ROPE, 0.0, 0.95))
	for x: float in [-0.38, 0.38]:
		parts.rod(Vector3(x - 0.03, top + 0.24, 0.0), Vector3(x + 0.03, top + 0.24, 0.0), 0.3, PARTS.paint(COLOR_SHEET, 0.2, 0.7))
	parts.box(Vector3(0.2, 0.2, 0.24), Vector3(0.0, top + 0.1, 0.4), PARTS.paint(COLOR_SHEET, 0.2, 0.7))
	parts.box(Vector3(0.16, 0.08, 0.04), Vector3(0.0, 1.9, half + LEG), PARTS.lit(AMBER, 1.1))
	parts.commit(root, "Shaft")
	SeeThrough.mark_column(root)


## A mass of the ducts: a stage lift stopped halfway - its boarded floor, a steel frame round it, its scissors in the
## dark under it; as high as the house's cut.
func _platform(holder: Node3D, rect: Rect2) -> void:
	var high := PlaceKit.mass_height()
	var centre := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	var iron := PARTS.paint(COLOR_SHEET, 0.2, 0.7)
	var parts := PARTS.new()
	var size := Vector3(rect.size.x, 0.2, rect.size.y)
	parts.box(Vector3(size.x - 0.12, high - 0.2, size.z - 0.12), centre + Vector3(0.0, (high - 0.2) * 0.5, 0.0), PARTS.paint(COLOR_DARK))
	parts.box(size, centre + Vector3(0.0, high - 0.1, 0.0), steel)
	parts.box(Vector3(size.x + 0.04, 0.12, size.z + 0.04), centre + Vector3(0.0, 0.06, 0.0), steel)
	# Its floor: boards across it.
	var boards := maxi(roundi(size.x / 0.3), 2)
	for i in boards:
		var x := -size.x * 0.5 + 0.08 + (size.x - 0.16) * (float(i) + 0.5) / boards
		parts.box(Vector3((size.x - 0.16) / boards - 0.02, 0.02, size.z - 0.16), centre + Vector3(x, high + 0.005, 0.0), PARTS.paint(COLOR_BOARD.darkened(0.06 * (i % 3))))
	# The scissors in each bay of its near side, and at its ends.
	var bays := maxi(roundi(size.x / 1.5), 1)
	var bay := size.x / bays
	var near := centre + Vector3(-size.x * 0.5, 0.0, size.z * 0.5 - 0.02)
	for i in bays:
		var left := near + Vector3(bay * i + 0.08, 0.0, 0.0)
		var right := near + Vector3(bay * (i + 1) - 0.08, 0.0, 0.0)
		var low := Vector3(0.0, 0.14, 0.0)
		var up := Vector3(0.0, high - 0.2, 0.0)
		parts.bar(left + low, right + up, 0.09, 0.05, Vector3.BACK, iron)
		parts.bar(right + low, left + up, 0.09, 0.05, Vector3.BACK, iron)
		parts.box(Vector3(0.1, high - 0.2, 0.06), near + Vector3(bay * i + 0.05, (high - 0.2) * 0.5, 0.0), steel)
	# The service's lamp under its lip.
	parts.box(Vector3(minf(size.x * 0.3, 1.2), 0.04, 0.03), centre + Vector3(0.0, high - 0.1, size.z * 0.5 + 0.01), PARTS.lit(AMBER, 0.95))
	parts.commit(holder, "DuctWall")


## The technical floor's casing: the palace's climate - sheet steel, its flanges, a cooling grille with its lamp.
func _climate(holder: Node3D, rect: Rect2) -> void:
	var high := PlaceKit.mass_height()
	var centre := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var sheet := PARTS.paint(COLOR_SHEET, 0.2, 0.7)
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	var parts := PARTS.new()
	parts.box(Vector3(rect.size.x, high - 0.02, rect.size.y), centre + Vector3(0.0, high * 0.5, 0.0), sheet)
	var ribs := maxi(roundi(rect.size.x / 0.9), 2)
	for i in ribs + 1:
		var x := -rect.size.x * 0.5 + rect.size.x * float(i) / ribs
		parts.box(Vector3(0.06, high + 0.02, rect.size.y + 0.05), centre + Vector3(clampf(x, -rect.size.x * 0.5 + 0.03, rect.size.x * 0.5 - 0.03), high * 0.5, 0.0), steel)
	# The fans' louvres on its top.
	for i in ribs:
		var x := -rect.size.x * 0.5 + rect.size.x * (float(i) + 0.5) / ribs
		for k in 5:
			parts.box(Vector3(0.6, 0.02, 0.07), centre + Vector3(x, high + 0.01, -0.36 + 0.18 * k), PARTS.paint(COLOR_IRON, 0.3, 0.6))
	parts.box(Vector3(0.5, 0.04, 0.02), centre + Vector3(rect.size.x * 0.28, high * 0.82, rect.size.y * 0.5 + 0.035), PARTS.lit(AMBER, 1.0))
	parts.commit(holder, "DuctWall")


## The mains: a cable tray on low saddles (§8г.20), black cables in it, the service's amber line down its near rail.
func _tray(holder: Node3D, rect: Rect2) -> void:
	var steel := PARTS.paint(COLOR_SHEET, 0.2, 0.7)
	var iron := PARTS.paint(COLOR_IRON, 0.3, 0.6)
	var root := Node3D.new()
	root.name = "Mains"
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var along_x := rect.size.x >= rect.size.y
	root.rotation.y = 0.0 if along_x else PI * 0.5
	holder.add_child(root)
	var long := rect.size.x if along_x else rect.size.y
	var wide := rect.size.y if along_x else rect.size.x
	var parts := PARTS.new()
	parts.box(Vector3(long, 0.03, wide - 0.06), Vector3(0.0, TRAY_HIGH, 0.0), iron)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(long, 0.2, 0.05), Vector3(0.0, TRAY_HIGH + 0.08, side * (wide * 0.5 - 0.03)), steel)
	parts.box(Vector3(long - 0.3, 0.035, 0.02), Vector3(0.0, TRAY_HIGH + 0.08, wide * 0.5 + 0.005), PARTS.lit(AMBER, 0.75))
	for i in CABLES.size():
		var radius := CABLES[i]
		var z := -wide * 0.5 + 0.14 + (wide - 0.28) * float(i) / (CABLES.size() - 1)
		parts.rod(Vector3(-long * 0.5 + 0.02, TRAY_HIGH + 0.02 + radius, z), Vector3(long * 0.5 - 0.02, TRAY_HIGH + 0.02 + radius, z), radius, PARTS.paint(CABLE_TONES[i], 0.0, 0.6))
	var straps := maxi(roundi(long / STRAP_EVERY), 1)
	for i in straps:
		var x := -long * 0.5 + long * (float(i) + 0.5) / straps
		parts.box(Vector3(0.12, 0.03, wide - 0.06), Vector3(x, TRAY_HIGH + 0.23, 0.0), steel)
	var saddles := maxi(roundi(long / 2.2), 1) + 1
	for i in saddles:
		var x := -long * 0.5 + 0.2 + (long - 0.4) * float(i) / (saddles - 1)
		parts.box(Vector3(0.12, TRAY_HIGH, wide - 0.1), Vector3(x, TRAY_HIGH * 0.5, 0.0), iron)
	parts.commit(root, "Tray")


# --- the walls and the floor -------------------------------------------------

func furnish(look: Node3D, layout: RoomLayout) -> void:
	var root := Node3D.new()
	root.name = "Backstage"
	look.add_child(root)
	var parts := PARTS.new()
	_crest(parts, layout)
	var spots := WALLS.far_spots(look, layout, ROPES * ROPE_STEP + 0.2, ROPE_EVERY)
	for i in spots.size():
		_ropes(parts, Vector3(spots[i], 0.0, -layout.size.y * 0.5))
	for item: Dictionary in layout.decor:
		if item.get("kind", "") == "floor_run":
			var from: Vector2 = item["from"]
			var to: Vector2 = item["to"]
			for span in WALLS.floor_spans(layout, from, to, 0.15):
				_wagon_rail(parts, span[0], span[1])
	parts.commit(root, "Fittings", false)
	for i in mini(spots.size(), LAMPS):
		var lamp := OmniLight3D.new()
		lamp.name = "ServiceLamp%d" % i
		lamp.light_color = AMBER
		lamp.light_energy = LAMP_ENERGY
		lamp.omni_range = LAMP_RANGE
		lamp.light_specular = 0.0
		lamp.shadow_enabled = false
		lamp.light_cull_mask = RoomKit.PLAIN_LAMP_CULL
		lamp.position = Vector3(spots[floori(float(i * spots.size()) / mini(spots.size(), LAMPS))], LOCK_RAIL + 0.5, -layout.size.y * 0.5 + 0.55)
		root.add_child(lamp)


## The headblocks' beam on the far wall's top, its pulleys; a plain girder on the side walls'.
func _crest(parts: PARTS, layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var top := ArenaFrame.WALL_HEIGHT
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	var iron := PARTS.paint(COLOR_IRON, 0.3, 0.6)
	parts.box(Vector3(layout.size.x + 1.0, 0.07, 0.42), Vector3(0.0, top + 0.26, -half.y - 0.25), steel)
	parts.box(Vector3(layout.size.x + 1.0, 0.24, 0.08), Vector3(0.0, top + 0.12, -half.y - 0.25), iron)
	var blocks := roundi(layout.size.x / 1.1)
	for i in blocks:
		var x := -half.x + layout.size.x * (float(i) + 0.5) / blocks
		parts.rod(Vector3(x - 0.05, top + 0.36, -half.y - 0.12), Vector3(x + 0.05, top + 0.36, -half.y - 0.12), 0.17, PARTS.paint(COLOR_SHEET, 0.2, 0.7))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.3, 0.07, layout.size.y), Vector3(side * (half.x + 0.2), top + 0.2, 0.0), steel)
		parts.box(Vector3(0.08, 0.18, layout.size.y), Vector3(side * (half.x + 0.2), top + 0.09, 0.0), iron)


## A set of the fly ropes at `foot` of the far wall: from the blocks down to the locking rail, a tag a rope.
func _ropes(parts: PARTS, foot: Vector3) -> void:
	var top := ArenaFrame.WALL_HEIGHT + 0.3
	var rope := PARTS.paint(COLOR_ROPE, 0.0, 0.95)
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	var wide := ROPES * ROPE_STEP
	for i in ROPES:
		var x := (float(i) - (ROPES - 1) * 0.5) * ROPE_STEP
		var at := foot + Vector3(x, 0.0, 0.14)
		parts.rod(at + Vector3(0.0, LOCK_RAIL - 0.5, 0.0), at + Vector3(0.0, top, 0.0), ROPE_RADIUS, rope)
		parts.box(Vector3(0.07, 0.16, 0.07), at + Vector3(0.0, LOCK_RAIL + 0.1, 0.03), PARTS.paint(COLOR_SHEET, 0.2, 0.7))
	parts.box(Vector3(wide + 0.16, 0.1, 0.16), foot + Vector3(0.0, LOCK_RAIL, 0.1), steel)
	parts.box(Vector3(wide + 0.16, 0.08, 0.16), foot + Vector3(0.0, LOCK_RAIL - 0.52, 0.1), steel)
	for i in 3:
		parts.box(Vector3(0.09, 0.04, 0.02), foot + Vector3((float(i) - 1.0) * wide * 0.33, LOCK_RAIL, 0.19), PARTS.lit(AMBER, 1.2 if i != 1 else 0.4))


## The scenery wagons' rail (on the technical floor a cable's slot) flush in the floor from `from` to `to`: two steel
## strips and the dark between.
func _wagon_rail(parts: PARTS, from: Vector2, to: Vector2) -> void:
	var a := Vector3(from.x, 0.008, from.y)
	var b := Vector3(to.x, 0.008, to.y)
	var across := Vector3.UP.cross((b - a).normalized()) * 0.09
	parts.bar(a, b, 0.14, 0.004, Vector3.UP, PARTS.paint(COLOR_DARK))
	for side: float in [-1.0, 1.0]:
		parts.bar(a + across * side, b + across * side, 0.05, 0.012, Vector3.UP, PARTS.paint(COLOR_SHEET, 0.2, 0.7))


# --- the doors ---------------------------------------------------------------

func way_look(kind: StringName, size: Vector2) -> Node3D:
	if not WAYS.has(kind):
		return null
	var root := Node3D.new()
	var parts := PARTS.new()
	if kind == RoomLayout.ENTRY_VENT:
		var steel := PARTS.paint(COLOR_SHEET, 0.2, 0.7)
		parts.box(Vector3(size.x + 0.2, size.y + 0.2, 0.06), Vector3(0.0, size.y * 0.5, 0.03), steel)
		parts.box(Vector3(size.x, size.y, 0.02), Vector3(0.0, size.y * 0.5, 0.065), PARTS.paint(COLOR_DARK))
		for i in 4:
			parts.box(Vector3(size.x, 0.045, 0.03), Vector3(0.0, size.y * (float(i) + 0.7) / 4.4, 0.085), steel)
		parts.box(Vector3(0.12, 0.05, 0.03), Vector3(size.x * 0.5, size.y + 0.05, 0.07), PARTS.lit(AMBER, 1.1))
	else:
		_staff_door(root, parts, size)
	parts.commit(root, "Frame")
	return root


## The staff's door in a hole's place: two of its leaves (№ 58) in a steel frame, a lamp over them.
func _staff_door(root: Node3D, parts: PARTS, size: Vector2) -> void:
	var steel := PARTS.paint(COLOR_STEEL, 0.35, 0.55)
	parts.box(Vector3(size.x, size.y, 0.02), Vector3(0.0, size.y * 0.5, 0.01), PARTS.paint(COLOR_IRON, 0.3, 0.6))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.1, size.y, 0.12), Vector3(side * (size.x * 0.5 - 0.05), size.y * 0.5, 0.06), steel)
	parts.box(Vector3(size.x, 0.12, 0.12), Vector3(0.0, size.y - 0.06, 0.06), steel)
	parts.box(Vector3(0.5, 0.05, 0.02), Vector3(0.0, size.y - 0.06, 0.125), PARTS.lit(AMBER, 1.1))
	var scene := PropModels.scene_of(HALLS.SERVICE_DOOR)
	if scene == null:
		return
	var box := PropModels.bounds_of(HALLS.SERVICE_DOOR)
	var leaf_size := Vector3(size.x * 0.5 - 0.1, size.y - 0.12, 0.1)
	var fit := (leaf_size + Vector3(0.0, HALLS.SERVICE_DOOR_SUNK, 0.0)) / box.size.max(Vector3.ONE * 0.001)
	for side: float in [-1.0, 1.0]:
		var leaf := scene.instantiate() as Node3D
		leaf.scale = fit
		leaf.position = Vector3(side * leaf_size.x * 0.5 - box.get_center().x * fit.x, -HALLS.SERVICE_DOOR_SUNK - box.position.y * fit.y, 0.02 - box.position.z * fit.z)
		PropLight.lift(leaf)
		root.add_child(leaf)


func dress_exit_grate(door: Door) -> bool:
	return DoorLook.dress_whole(door, HALLS.SERVICE_DOOR, "ServiceDoor")
