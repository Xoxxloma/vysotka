## Task 30.13 (the author, 8 Dec: «стены точно такие же [как на ярусе 1]; они
## должны отличаться: больше порядка, меньше разрушений, наличие окон и вида
## города за ними, классические колонны, лепнина»; his references
## assets/props/tier2/_rooms/lathe_hall_1.png, sewing_hall.png): the workshops'
## hall as the Stalin house built it - a mock-up in the lathe hall first, the
## others after the author's «да». Godot geometry, no model:
## - its columns white marble on a lathe's profile (column): a square plinth, a
##   torus base, a fluted shaft narrowing up (entasis), a necking, an echinus and
##   a square abacus at the walls' top;
## - its walls clean plaster (plaster) over a dark stone dado with a moulded rail
##   (the walls' lower band, PlaceLook._wainscot), pilasters between its windows,
##   a Doric frieze (triglyphs and discs) and a stepped cornice under the top
##   (dress_walls) - cut at the doorways;
## - its tall windows on the dado's rail, their glass the night city (city): far
##   and near blocks of houses, their lit windows amber, a high-rise with a spire
##   - no red, no teal; a classic grid of bars, a stone sill and lintel.
## Task 32, T3: its switch t2/classic (0: tier 2 as before 30.13) removed.
##
## Task 31.9 (rules 8yal.9; question 43, the author: «вариант б хороший, только
## нужны ещё новые двери»; the lead on its rooms): the whole of tier 2 but its
## ducts - HALLS (the far wall under 6 m: the lathe hall, the foundry, the shaft's
## room, the sewing hall, the Brigade's assembly hall) all of it, the far wall
## double (raised); TRIMMED (the store's corridors, its gallery, the dormitory)
## its plaster, dado, pilasters, frieze and cornice and the city's windows on the
## far wall, no double wall. The ducts (cable tunnel, vent box, tech floor) as
## they were: tier 1's creeps' way.
class_name ClassicHall
extends RefCounted

const HALLS: Array[StringName] = [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room", &"t2_sewing_hall", &"brigade_hall", &"t2_capital_shop", &"t2_capital_bay"]
## Task 31.9: the rooms in its order with no double far wall.
## §8ям.7 (task 31.12): the crowding's small rooms too, as the workshops (t2_small_*).
const TRIMMED: Array[StringName] = [&"t2_corridor_t", &"t2_corridor_l", &"t2_gallery_v2", &"t2_dormitory", &"t2_small_kitchen"]
const SEED := 3013
## The column (metres): its shaft's radius of the pillar's rect's half, the
## plinth's height (and an engaged column's plinth's overhang), the base's tori,
## the shaft's top radius share (entasis), its flutes and their depth, the
## capital's heights.
const SHAFT_SHARE := 0.7
const PLINTH_HIGH := 0.16
const PLINTH_OUT := 0.12
const BASE_TOP := 0.44
const SHAFT_TOP := 2.45
const ENTASIS := 0.9
const FLUTES := 20
const FLUTE_DEPTH := 0.022
const SIDES := 120
const ECHINUS_TOP := 2.66
const ECHINUS_OUT := 0.09
const ABACUS_OUT := 0.11
## The cables' bundle (PlaceLook "column_cables") on one column in this many.
const CABLES_EVERY := 2
## The walls (metres): the dado's top and its rail, the frieze's band, the
## cornice's three steps (height, out from the wall), the pilasters.
const DADO_HIGH := 0.75
const RAIL_HIGH := 0.06
const RAIL_OUT := 0.06
const FRIEZE_FROM := 2.6
const FRIEZE_TO := 2.8
const FRIEZE_OUT := 0.05
const TRIGLYPH_EVERY := 1.2
const CORNICE: Array[Vector2] = [Vector2(2.8, 0.09), Vector2(2.87, 0.15), Vector2(2.94, 0.21)]
const WALL_TOP := 3.0
const PILASTER_WIDE := 0.46
const PILASTER_OUT := 0.07
const PILASTER_EVERY := 3.0
## The windows: their glass's size and sill (on the dado's rail), the span of
## the city's picture one shows (its share of the picture's width).
const WINDOW := Vector2(1.3, 1.66)
const WINDOW_SILL := DADO_HIGH + RAIL_HIGH + 0.02
## The trim's widest overhang each side of a window's glass (its lintel, window_bars).
const WINDOW_TRIM := 0.18
const CITY_SPAN := 0.2
const CITY_SIZE := Vector2i(2048, 1024)
## Colours: no signal (red, teal, violet) - the marble white-grey, the plaster
## warm grey, the dado dark green-grey stone, the city's lights amber.
const COLOR_MARBLE := Color(0.84, 0.83, 0.8)
const COLOR_VEIN := Color(0.52, 0.52, 0.53)
const COLOR_PLASTER := Color(0.64, 0.62, 0.58)
const COLOR_DADO := Color(0.16, 0.19, 0.18)
const COLOR_SKY_TOP := Color(0.09, 0.11, 0.19)
const COLOR_SKY_LOW := Color(0.42, 0.34, 0.27)
const COLOR_HOUSE_FAR := Color(0.16, 0.16, 0.19)
const COLOR_HOUSE_NEAR := Color(0.07, 0.07, 0.085)
const COLOR_TOWER := Color(0.2, 0.2, 0.23)
const COLOR_LIT := Color(1.0, 0.7, 0.38)
const COLOR_FRAME := Color(0.2, 0.21, 0.23)

## tier4.md §1.0: the palace's materials (its walls' silk, its dado, its gilt rail).
const PALACE := preload("res://art/palace_look.gd")

static var _marble: StandardMaterial3D
static var _plaster: StandardMaterial3D
static var _dado: StandardMaterial3D
static var _frame: StandardMaterial3D
static var _city: ImageTexture
## The turned parts made once a column's radius (the halls' columns alike).
static var _turned_made: Dictionary = {}


## True when `layout`'s room is built so (HALLS, TRIMMED).
static func on(layout: RoomLayout) -> bool:
	if layout == null:
		return false
	var id := _place(layout)
	# Task 71 S11 (tier3.md §4: «пилястры с лепниной, высокие окна в торцах»,
	# the walls whole): every place of tier 3 as the trimmed ones.
	# tier4.md §1.0 «Здание»: every place of tier 4 as the trimmed ones, its silk, dado
	# and rail the palace's (PALACE).
	return HALLS.has(id) or TRIMMED.has(id) or Offices.on(layout) or Palace.on(layout)


## True when `layout`'s far wall is the double one: a hall of HALLS (b).
static func raised(layout: RoomLayout) -> bool:
	return on(layout) and HALLS.has(_place(layout))


## The place `layout` is of (its mirrored copy's too).
static func _place(layout: RoomLayout) -> StringName:
	return StringName(String(layout.id).trim_suffix(AssemblyPicks.MIRRORED))


# --- the doors (task 31.9) ---------------------------------------------------

## Task 31.9 (the author: «новые двери, более чистые, рабочие, не как на первом
## этаже»): the ducts keep their grates (tier 1's creeps' way).
const DUCTS: Array[StringName] = [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"]


## The stencil on the `index`-th door of `layout` when its doors are the
## workshops' (DoorLook: a steel frame, painted leaves, a glazed transom): every
## room of tier 2 but its ducts - its shop's number («ЦЕХ № N», its wall's
## stencil), else the door's own («№ 34»). "" - tier 1's doors.
static func door_text(layout: RoomLayout, index: int) -> String:
	if layout == null:
		return ""
	var id := _place(layout)
	if DUCTS.has(id) or not (String(id).begins_with(RoomTemplates.T2_PREFIX) or id == AssemblyHall.ID or Offices.on(layout)):
		return ""
	# Task 71 S11 (tier3.md §2: «КАБ. 301»): tier 3's doors the offices' numbers.
	if Offices.on(layout):
		return "КАБ. %d" % (300 + 10 * (absi(hash(String(id))) % 9) + index + 1)
	for item: Dictionary in layout.decor:
		var text := String(item.get("text", ""))
		if String(item.get("kind", "")) == "stencil" and text.begins_with("ЦЕХ"):
			return text
	return "№ %d" % (10 * (absi(hash(String(id))) % 9 + 1) + index + 1)


# --- materials -------------------------------------------------------------

static func marble() -> StandardMaterial3D:
	if _marble == null:
		_marble = stone(COLOR_MARBLE, COLOR_VEIN, 0.3, 1.6)
	return _marble


## The walls' face of `layout`'s room: the plaster, the palace's silk (tier4.md §1.0).
static func plaster_of(layout: RoomLayout) -> StandardMaterial3D:
	return PALACE.silk() if Palace.on(layout) else plaster()


## The dado of `layout`'s room: the dark stone, the palace's dark marble (tier4.md §1.0).
static func dado_of(layout: RoomLayout) -> StandardMaterial3D:
	return PALACE.dado() if Palace.on(layout) else dado()


static func dado() -> StandardMaterial3D:
	if _dado == null:
		_dado = stone(COLOR_DADO, COLOR_DADO.lightened(0.25), 0.45, 1.2)
	return _dado


## The lead after the b frames (the plaster mid-grey under the hall's light):
## the walls' plaster lighter by its own material only - no light of a figure
## or of the floor changes (R-76: the floor lighter than the figures holds) -
## PLASTER_KEY its albedo's multiplier, FILL_KEY its glow (its own picture as
## emission, this strong); live from F1.
const PLASTER_KEY := &"t2/classic_plaster"
const FILL_KEY := &"t2/classic_wall_fill"
## (The lead with option b of question 43: 1.2 and 0.05 - the wall light, a
## little over the floor, its relief kept.)
const PLASTER_LIFT := 1.2
const WALL_FILL := 0.05


static func plaster() -> StandardMaterial3D:
	if _plaster == null:
		var noise := FastNoiseLite.new()
		noise.seed = SEED
		noise.frequency = 0.04
		var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				image.set_pixel(x, y, COLOR_PLASTER * (1.0 + 0.05 * noise.get_noise_2d(x, y)))
		_plaster = _material(image, 2.0, 0.9)
		_plaster.emission_texture = _plaster.albedo_texture
		_tune_plaster()
		if not Tuning.value_changed.is_connected(_on_tuning):
			Tuning.value_changed.connect(_on_tuning)
	return _plaster


static func _tune_plaster() -> void:
	var lift := maxf(Tuning.f(PLASTER_KEY, PLASTER_LIFT), 0.0)
	_plaster.albedo_color = Color(lift, lift, lift)
	var fill := maxf(Tuning.f(FILL_KEY, WALL_FILL), 0.0)
	_plaster.emission_enabled = fill > 0.0
	_plaster.emission = Color.WHITE
	_plaster.emission_energy_multiplier = fill


static func _on_tuning(key: StringName, _value: float) -> void:
	if _plaster != null and (key == PLASTER_KEY or key == FILL_KEY):
		_tune_plaster()


static func frame_paint() -> StandardMaterial3D:
	if _frame == null:
		_frame = StandardMaterial3D.new()
		_frame.albedo_color = COLOR_FRAME
		_frame.roughness = 0.6
	return _frame


## A polished stone of `base` with soft veins of `vein`, tiling every `tile` m.
static func stone(base: Color, vein: Color, roughness: float, tile: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = SEED + int(base.r * 100.0)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			# Seamless: the noise on a torus.
			var a := TAU * x / size
			var b := TAU * y / size
			var n := noise.get_noise_3d(cos(a) * 40.0, sin(a) * 40.0, cos(b) * 40.0 + sin(b) * 13.0)
			var v := pow(clampf(1.0 - absf(n) * 4.0, 0.0, 1.0), 10.0)
			image.set_pixel(x, y, base.lerp(vein, v * 0.35))
	return _material(image, tile, roughness)


static func _material(image: Image, tile: float, roughness: float) -> StandardMaterial3D:
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.roughness = roughness
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / tile
	return material


# --- the column ------------------------------------------------------------

## A white marble column in the pillar's `rect` (its body the collision), up to
## the walls' top; its body's own box hidden. Its plinth exactly the body (QA's
## test_qa_columns27, the lead: the hero stopped 6 cm short of a 1.08 m plinth,
## 18 cm short of the shaft - against the air); the shaft as the mock-up's.
## Returns 1.
static func column(holder: Node3D, body: Node3D, rect: Rect2) -> int:
	for node in body.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = false
	var centre := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) * 0.5 * SHAFT_SHARE
	var column := Node3D.new()
	column.name = "Column"
	column.position = Vector3(centre.x, 0.0, centre.y)
	holder.add_child(column)
	column.add_child(_box("Plinth", Vector3(rect.size.x, PLINTH_HIGH, rect.size.y), PLINTH_HIGH * 0.5))
	for part: Array in _profiles(radius, SHAFT_TOP):
		column.add_child(_turned(part[0], part[1], part[2], part[3]))
	var top := radius * ENTASIS
	var abacus := 2.0 * (top + ABACUS_OUT)
	column.add_child(_box("Abacus", Vector3(abacus, WALL_TOP - ECHINUS_TOP, abacus), (WALL_TOP + ECHINUS_TOP) * 0.5))
	# §8як.11: what is behind it shows through (its pixels marked: SeeThrough).
	SeeThrough.mark_column(column)
	return 1


## A column's base, shaft and capital of `radius` (r, y from the floor), its shaft
## up to `shaft_top` and its echinus over it: [name, profile, flutes, depth].
static func _profiles(radius: float, shaft_top: float) -> Array:
	# The base: a torus, a fillet, a smaller torus.
	var base := PackedVector2Array()
	for i in 9:
		var a := PI * i / 8.0
		base.append(Vector2(radius + 0.03 + 0.08 * sin(a), PLINTH_HIGH + 0.08 - 0.08 * cos(a)))
	base.append(Vector2(radius + 0.01, PLINTH_HIGH + 0.17))
	for i in 7:
		var a := PI * i / 6.0
		base.append(Vector2(radius + 0.035 * sin(a), PLINTH_HIGH + 0.24 - 0.035 * cos(a)))
	base.append(Vector2(radius, BASE_TOP))
	# The shaft, fluted, narrowing up.
	var shaft := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		shaft.append(Vector2(radius * lerpf(1.0, ENTASIS, t * t), lerpf(BASE_TOP, shaft_top, t)))
	# The necking, the echinus's quarter round.
	var top := radius * ENTASIS
	var echinus := ECHINUS_TOP - SHAFT_TOP - 0.06
	var capital := PackedVector2Array([Vector2(top, shaft_top), Vector2(top + 0.025, shaft_top + 0.01), Vector2(top + 0.025, shaft_top + 0.05), Vector2(top, shaft_top + 0.06)])
	for i in 7:
		var a := 0.5 * PI * i / 6.0
		capital.append(Vector2(top + ECHINUS_OUT * sin(a), shaft_top + 0.06 + echinus * (1.0 - cos(a))))
	return [["Base", base, 0, 0.0], ["Shaft", shaft, FLUTES, FLUTE_DEPTH], ["Echinus", capital, 0, 0.0]]


static func _box(name: String, size: Vector3, y: float) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = marble()
	var mesh := MeshInstance3D.new()
	mesh.name = name
	mesh.mesh = box
	mesh.position = Vector3(0.0, y, 0.0)
	return mesh


## A solid turned on a lathe: `profile` (radius, height) from the bottom up,
## round SIDES; `flutes` concave flutes of `depth` down its length; its top closed.
static func _turned(name: String, profile: PackedVector2Array, flutes: int, depth: float) -> MeshInstance3D:
	var key := [name, profile, flutes, depth]
	if not _turned_made.has(key):
		_turned_made[key] = _lathe(profile, flutes, depth)
	var mesh := MeshInstance3D.new()
	mesh.name = name
	mesh.mesh = _turned_made[key]
	mesh.material_override = marble()
	return mesh


static func _lathe(profile: PackedVector2Array, flutes: int, depth: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var rings: Array[PackedVector3Array] = []
	for point in profile:
		var ring := PackedVector3Array()
		for j in SIDES + 1:
			var a := TAU * j / SIDES
			var r := point.x
			if flutes > 0:
				r -= depth * pow(0.5 + 0.5 * cos(a * flutes), 2.0)
			ring.append(Vector3(cos(a) * r, point.y, sin(a) * r))
		rings.append(ring)
	for i in rings.size() - 1:
		for j in SIDES:
			var a := rings[i][j]
			var b := rings[i][j + 1]
			var c := rings[i + 1][j]
			var d := rings[i + 1][j + 1]
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
			tool.add_vertex(b)
			tool.add_vertex(d)
			tool.add_vertex(c)
	var last := rings[rings.size() - 1]
	var middle := Vector3(0.0, profile[profile.size() - 1].y, 0.0)
	for j in SIDES:
		tool.add_vertex(middle)
		tool.add_vertex(last[j])
		tool.add_vertex(last[j + 1])
	tool.generate_normals()
	return tool.commit()


# --- the walls -------------------------------------------------------------

## Task 30.13 (b), the author's for question 43 (from the fight's camera the
## 3 m walls were a thin strip): the far (north) wall double height - NORTH_HIGH
## - raised over the wall's body (raise_north: no collision of its own, the
## crane and the trusses over its cornice), its windows tall from NORTH_SILL,
## engaged columns between them up to its frieze; the side and near walls low as
## before (the floor not hidden). Task 32, T3: variant (a) - t2/classic_north 3,
## the far wall as the others - removed with the knob (6 its default).
## Task 31.9c (the lead before the author's playtest: «окна с городом ставь
## вторым ярусом над дверями»): its windows in two rows - the low ones
## (NORTH_WINDOW, in its free bays alone: FarWindows) their lintels level with a
## workshop door's head (DOOR_TOP, its transom's top), the upper row
## (UPPER_WINDOW: upper_windows) in every bay, over the doors too - its sill's
## foot UPPER_OVER_DOOR over a door's head, its lintel under the frieze.
const NORTH_HIGH := 6.0
const NORTH_SILL := 0.9
const DOOR_TOP := Door.HEIGHT + DoorLook.SHOP_BAR * 2.0 + DoorLook.SHOP_TRANSOM
const SILL_BAR := 0.07
const LINTEL_HIGH := 0.1
const NORTH_WINDOW := Vector2(1.5, DOOR_TOP - LINTEL_HIGH - NORTH_SILL)
const UPPER_OVER_DOOR := 0.5
const UPPER_SILL := DOOR_TOP + UPPER_OVER_DOOR + SILL_BAR
const UPPER_UNDER_FRIEZE := 0.1
const UPPER_WINDOW := Vector2(1.5, NORTH_HIGH - (WALL_TOP - FRIEZE_FROM) - UPPER_UNDER_FRIEZE - LINTEL_HIGH - UPPER_SILL)
const ENGAGED_RADIUS := 0.3
const ENGAGED_OUT := 0.06


## The far wall's body over the room's (Arena.WALL_HEIGHT) to NORTH_HIGH, its
## plaster; the dark cap of its cut on top of it. Called by RoomLook.dress.
static func raise_north(look: Node3D, geometry: Node3D, layout: RoomLayout) -> void:
	if not raised(layout):
		return
	var wall := geometry.get_node_or_null(^"WallNorth") as Node3D
	if wall == null:
		return
	var collision := wall.find_children("*", "CollisionShape3D", false, false)
	if collision.is_empty():
		return
	var size: Vector3 = ((collision[0] as CollisionShape3D).shape as BoxShape3D).size
	var rise := NORTH_HIGH - size.y
	var upper := MeshInstance3D.new()
	upper.name = "WallNorthUpper"
	var box := BoxMesh.new()
	box.size = Vector3(size.x, rise, size.z)
	box.material = plaster()
	upper.mesh = box
	upper.position = wall.position + Vector3(0.0, size.y * 0.5 + rise * 0.5, 0.0)
	look.add_child(upper)
	var cut := look.get_node_or_null(^"WallNorthCut") as Node3D
	if cut != null:
		cut.position.y += rise


## A decor kit over the far wall (the crane's bridge, the trusses) raised with
## it: the lift `lift` plus the rise.
static func over_north(lift: float) -> float:
	return lift + (NORTH_HIGH - WALL_TOP)


## The windows of `wall` of `layout`: their glass's size and sill (tall on a
## double far wall).
static func window_size(wall: String, layout: RoomLayout) -> Vector2:
	return NORTH_WINDOW if wall == "north" and raised(layout) else WINDOW


static func window_sill(wall: String, layout: RoomLayout) -> float:
	return NORTH_SILL if wall == "north" and raised(layout) else WINDOW_SILL


## The walls' rail on the dado, the pilasters (the engaged columns on a raised
## far wall), the frieze and the cornice along `layout`'s far and side walls,
## cut at its doorways (PlaceLook.doorways); off its windows, its doors and the
## things against its walls.
static func dress_walls(look: Node3D, layout: RoomLayout) -> int:
	var holder := Node3D.new()
	holder.name = "ClassicWalls"
	look.add_child(holder)
	var half := layout.size * 0.5
	var openings := PlaceLook.doorways(layout)
	var placed := 0
	# [wall's name, from, to, the way into the room]
	var walls: Array = [
		["north", Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2.DOWN],
		["west", Vector2(-half.x, -half.y), Vector2(-half.x, half.y), Vector2.RIGHT],
		["east", Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2.LEFT],
	]
	var windows := windows_of(layout)
	# tier4.md §1.0: the palace's frieze white marble (its walls silk), its rail gilt.
	var frieze_face: StandardMaterial3D = marble() if Palace.on(layout) else plaster()
	var rail: StandardMaterial3D = PALACE.gilt() if Palace.on(layout) else marble()
	for wall: Array in walls:
		var from: Vector2 = wall[1]
		var to: Vector2 = wall[2]
		var inward: Vector2 = wall[3]
		var top: float = NORTH_HIGH if wall[0] == "north" and raised(layout) else WALL_TOP
		var frieze := Vector2(top - (WALL_TOP - FRIEZE_FROM), top - (WALL_TOP - FRIEZE_TO))
		# The bands, run by run between the doorways.
		for run: Vector2 in _runs(from, to, openings, frieze.x):
			var a := from.lerp(to, run.x)
			var b := from.lerp(to, run.y)
			placed += _band(holder, a, b, inward, frieze.x, frieze.y, FRIEZE_OUT, frieze_face)
			for k in CORNICE.size():
				var low := top - (WALL_TOP - CORNICE[k].x)
				var high := top - (WALL_TOP - CORNICE[k + 1].x) if k + 1 < CORNICE.size() else top
				placed += _band(holder, a, b, inward, low, high, CORNICE[k].y, marble())
			placed += _triglyphs(holder, a, b, inward, frieze)
		for run: Vector2 in _runs(from, to, openings, DADO_HIGH):
			placed += _band(holder, from.lerp(to, run.x), from.lerp(to, run.y), inward, DADO_HIGH, DADO_HIGH + RAIL_HIGH, RAIL_OUT, rail)
		# The pilasters (engaged columns): every PILASTER_EVERY and either side of each window.
		var engaged: bool = wall[0] == "north" and raised(layout)
		var size: Vector2 = window_size(wall[0], layout)
		var length := from.distance_to(to)
		var along := (to - from) / length
		var spots: Array[float] = []
		# (Task 31.9c: on the double far wall the windows stand in its bays, its columns on their grid.)
		for at: float in ([] if engaged else windows.get(wall[0], [])):
			spots.append(at - size.x * 0.5 - (0.5 if engaged else 0.45))
			spots.append(at + size.x * 0.5 + (0.5 if engaged else 0.45))
		var t := PILASTER_EVERY * 0.5
		while t < length:
			spots.append(t - length * 0.5)
			t += PILASTER_EVERY
		var kept: Array[float] = []
		for s in spots:
			var at := (from + to) * 0.5 + along * s
			if absf(s) > length * 0.5 - 0.6 or kept.any(func(k: float) -> bool: return absf(k - s) < 0.9):
				continue
			if not _pilaster_fits(layout, at, inward, openings, windows.get(wall[0], []), s, size.x):
				continue
			kept.append(s)
			if engaged:
				placed += _engaged(holder, at, inward, frieze.x)
			else:
				placed += _pilaster(holder, at, inward, frieze.x)
	# Task 31.9c: the double far wall's upper row, every bay.
	for at in upper_windows(layout):
		placed += _upper_window(holder, layout, at)
	return placed


## Task 31.9c: the bays of the double far wall `length` long - the middles
## between the engaged columns' places (dress_walls: every PILASTER_EVERY from
## half of it).
static func bays(length: float) -> Array[float]:
	var out: Array[float] = []
	var t := PILASTER_EVERY
	while t + PILASTER_EVERY * 0.5 < length:
		out.append(t - length * 0.5)
		t += PILASTER_EVERY
	return out


## Task 31.9c: the upper row's windows of `layout`'s far wall (their middles):
## every bay of a double one, none on another.
static func upper_windows(layout: RoomLayout) -> Array[float]:
	var none: Array[float] = []
	return bays(layout.size.x) if raised(layout) else none


## Task 31.9c: an upper window of the double far wall `at` along it - the city
## in its glass (its share of the wall), its frame and the classic bars; no
## light of its own (the low windows light the floor).
static func _upper_window(holder: Node3D, layout: RoomLayout, at: float) -> int:
	var window := Node3D.new()
	window.name = "WindowUpper%d" % holder.get_child_count()
	window.position = Vector3(at, 0.0, -layout.size.y * 0.5 + 0.02)
	holder.add_child(window)
	var quad := QuadMesh.new()
	quad.size = UPPER_WINDOW
	quad.material = glass((at + layout.size.x * 0.5) / layout.size.x, UPPER_WINDOW)
	var pane := MeshInstance3D.new()
	pane.mesh = quad
	var middle := UPPER_SILL + UPPER_WINDOW.y * 0.5
	pane.position = Vector3(0.0, middle, PlaceLook.WINDOW_GLASS_OUT)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.add_child(pane)
	var frame: Array = [[Vector3(0.08, UPPER_WINDOW.y, 0.06), Vector3(-UPPER_WINDOW.x * 0.5, middle, 0.03), frame_paint()],
			[Vector3(0.08, UPPER_WINDOW.y, 0.06), Vector3(UPPER_WINDOW.x * 0.5, middle, 0.03), frame_paint()],
			[Vector3(0.05, UPPER_WINDOW.y, 0.05), Vector3(0.0, middle, 0.03), frame_paint()]]
	for bar: Array in frame + window_bars(UPPER_WINDOW, UPPER_SILL):
		var box := BoxMesh.new()
		box.size = bar[0]
		box.material = bar[2]
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = bar[1]
		window.add_child(piece)
	return 1


## The windows' places along each wall (decor "windows": their middles).
static func windows_of(layout: RoomLayout) -> Dictionary:
	var out := {}
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) != "windows":
			continue
		var wall := String(item.get("wall", "north"))
		var count := maxi(1, int(item.get("count", 3)))
		var from := float(item.get("from", 0.0))
		var to := float(item.get("to", 0.0))
		for i in count:
			(out.get_or_add(wall, []) as Array).append(from + (to - from) * (float(i) + 0.5) / count)
	return out


## The runs (shares of the wall from `from` to `to`) clear of `openings` at `height`.
static func _runs(from: Vector2, to: Vector2, openings: Array[AABB], height: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var steps := maxi(ceili(from.distance_to(to) / 0.1), 1)
	var start := -1.0
	for step in steps + 1:
		var t := float(step) / steps
		var at := from.lerp(to, t)
		var open := step < steps
		if open:
			for box: AABB in openings:
				if box.position.y <= height and box.end.y >= height and box.grow(0.05).has_point(Vector3(at.x, height, at.y)):
					open = false
		if open and start < 0.0:
			start = t
		elif not open and start >= 0.0:
			if (t - start) * from.distance_to(to) >= 0.3:
				out.append(Vector2(start, t))
			start = -1.0
	return out


## A band along the wall from `a` to `b` (on its face), from `low` to `high`, `out` deep.
static func _band(holder: Node3D, a: Vector2, b: Vector2, inward: Vector2, low: float, high: float, out: float, material: Material) -> int:
	var length := a.distance_to(b)
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var box := BoxMesh.new()
	box.size = Vector3(length, high - low, out) if along_x else Vector3(out, high - low, length)
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.name = "Band"
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := (a + b) * 0.5 + inward * out * 0.5
	mesh.position = Vector3(middle.x, (low + high) * 0.5, middle.y)
	holder.add_child(mesh)
	return 1


## The frieze's triglyphs (three upright bars) and its metopes' discs, every
## TRIGLYPH_EVERY along the run, in the frieze's band `frieze` (low, high).
static func _triglyphs(holder: Node3D, a: Vector2, b: Vector2, inward: Vector2, frieze: Vector2) -> int:
	var length := a.distance_to(b)
	var count := int(length / TRIGLYPH_EVERY)
	if count < 1:
		return 0
	var along := (b - a) / length
	var yaw := atan2(inward.x, inward.y)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.045, frieze.y - frieze.x - 0.03, 0.03)
	bar.material = marble()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.055
	disc.bottom_radius = 0.065
	disc.height = 0.025
	disc.radial_segments = 16
	disc.rings = 1
	disc.material = marble()
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	bars.mesh = bar
	bars.instance_count = count * 3
	var discs := MultiMesh.new()
	discs.transform_format = MultiMesh.TRANSFORM_3D
	discs.mesh = disc
	discs.instance_count = count
	var start := (length - (count - 1) * TRIGLYPH_EVERY) * 0.5
	var y := (frieze.x + frieze.y) * 0.5
	for i in count:
		var at := a + along * (start + i * TRIGLYPH_EVERY)
		for k in 3:
			var p := at + along * (k - 1) * 0.075 + inward * (FRIEZE_OUT + 0.015)
			bars.set_instance_transform(i * 3 + k, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y)))
		var m := at + along * TRIGLYPH_EVERY * 0.5 + inward * (FRIEZE_OUT + 0.012)
		if i == count - 1 and start + (i + 0.5) * TRIGLYPH_EVERY > length:
			m = at
		discs.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(m.x, y, m.y)))
	for many: MultiMesh in [bars, discs]:
		var node := MultiMeshInstance3D.new()
		node.name = "Frieze%d" % holder.get_child_count()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
	return 1


static func _pilaster_fits(layout: RoomLayout, at: Vector2, inward: Vector2, openings: Array[AABB], windows: Array, s: float, wide: float) -> bool:
	for box: AABB in openings:
		if box.grow(0.3).has_point(Vector3(at.x, 1.5, at.y)):
			return false
	for w: float in windows:
		if absf(w - s) < wide * 0.5 + PILASTER_WIDE * 0.5 + 0.1:
			return false
	# Nothing against the wall there (a thing's rect within 0.5 m of the spot).
	var probe := at + inward * 0.3
	for rect in layout.obstacles:
		if rect.grow(0.35).has_point(probe):
			return false
	for item: Dictionary in layout.decor:
		var where: Variant = item.get("at")
		if where is Vector2 and (where as Vector2).distance_to(at) < 0.8 and String(item.get("kind", "")) != "lamp" and String(item.get("kind", "")) != "kit":
			return false
	return true


static func _pilaster(holder: Node3D, at: Vector2, inward: Vector2, frieze_from: float) -> int:
	var node := Node3D.new()
	node.name = "Pilaster%d" % holder.get_child_count()
	node.position = Vector3(at.x, 0.0, at.y)
	node.rotation.y = atan2(inward.x, inward.y)
	holder.add_child(node)
	for part: Array in [
		[Vector3(PILASTER_WIDE, frieze_from - DADO_HIGH - RAIL_HIGH, PILASTER_OUT), DADO_HIGH + RAIL_HIGH],
		[Vector3(PILASTER_WIDE + 0.08, 0.1, PILASTER_OUT + 0.04), DADO_HIGH + RAIL_HIGH],
		[Vector3(PILASTER_WIDE + 0.1, 0.09, PILASTER_OUT + 0.05), frieze_from - 0.09],
	]:
		var size: Vector3 = part[0]
		var box := BoxMesh.new()
		box.size = size
		box.material = marble()
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position = Vector3(0.0, float(part[1]) + size.y * 0.5, size.z * 0.5)
		node.add_child(mesh)
	return 1


## An engaged column of the raised far wall: half its round out of the wall
## (ENGAGED_OUT more), its plinth, base, fluted shaft and capital as the hall's
## free columns', up to the frieze `frieze_from`.
static func _engaged(holder: Node3D, at: Vector2, inward: Vector2, frieze_from: float) -> int:
	var radius := ENGAGED_RADIUS
	var column := Node3D.new()
	column.name = "Engaged%d" % holder.get_child_count()
	var centre := at + inward * ENGAGED_OUT
	column.position = Vector3(centre.x, 0.0, centre.y)
	holder.add_child(column)
	var plinth := 2.0 * (radius + PLINTH_OUT * 0.7)
	column.add_child(_box("Plinth", Vector3(plinth, PLINTH_HIGH, plinth), PLINTH_HIGH * 0.5))
	var shaft_top := frieze_from - 0.32
	for part: Array in _profiles(radius, shaft_top):
		column.add_child(_turned(part[0], part[1], part[2], part[3]))
	var abacus := 2.0 * (radius * ENTASIS + ABACUS_OUT * 0.8)
	column.add_child(_box("Abacus", Vector3(abacus, 0.1, abacus), frieze_from - 0.05))
	return 1

# --- the windows' city -------------------------------------------------------

## The night city behind the windows (made once): the sky dark blue-grey to a
## warm haze low, far blocks of houses, the high-rise with its spire in the
## middle, near blocks; their windows lit amber here and there.
static func city() -> ImageTexture:
	if _city != null:
		return _city
	var size := CITY_SIZE
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var horizon := int(size.y * 0.85)
	for y in size.y:
		var t := clampf(float(y) / horizon, 0.0, 1.0)
		image.fill_rect(Rect2i(0, y, size.x, 1), COLOR_SKY_TOP.lerp(COLOR_SKY_LOW, pow(t, 2.6)))
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	# (Heights drawn for a 512 high picture: as tall a share of this one.)
	var tall := size.y / 512.0
	# The far blocks.
	var x := 0
	while x < size.x:
		var wide := rng.randi_range(40, 110)
		var high := int(rng.randi_range(70, 190) * tall)
		_house(image, rng, Rect2i(x, size.y - high, wide, high), COLOR_HOUSE_FAR, 0.25)
		x += wide + rng.randi_range(0, 12)
	# The high-rise in the middle: its stepped mass, its tower, its spire.
	var mid := size.x / 2
	for step: Array in [[300, 170], [210, 250], [130, 330], [84, 380], [48, 404]]:
		var w: int = step[0]
		var h := int(step[1] * tall)
		_house(image, rng, Rect2i(mid - w / 2, size.y - h, w, h), COLOR_TOWER, 0.35)
	var spire_from := int(404 * tall)
	var spire := int(70 * tall)
	for y in spire:
		var w := maxi(int(lerpf(9.0, 1.0, float(y) / spire)), 1)
		image.fill_rect(Rect2i(mid - w, size.y - spire_from - y, w * 2 + 1, 1), COLOR_TOWER.lightened(0.1))
	image.fill_rect(Rect2i(mid - 2, size.y - spire_from - spire - 5, 5, 5), COLOR_LIT)
	# The near blocks, lower and darker, round the tower's foot.
	x = 0
	while x < size.x:
		var wide := rng.randi_range(70, 160)
		var high := int(rng.randi_range(40, 100) * tall)
		if absi(x + wide / 2 - mid) > 120:
			_house(image, rng, Rect2i(x, size.y - high, wide, high), COLOR_HOUSE_NEAR, 0.2)
		x += wide + rng.randi_range(4, 30)
	image.generate_mipmaps()
	_city = ImageTexture.create_from_image(image)
	return _city


static func _house(image: Image, rng: RandomNumberGenerator, rect: Rect2i, colour: Color, lit: float) -> void:
	rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.fill_rect(rect, colour)
	var y := rect.position.y + 6
	while y < rect.end.y - 4:
		var x := rect.position.x + 4
		while x < rect.end.x - 4:
			if rng.randf() < lit:
				image.fill_rect(Rect2i(x, y, 3, 4), COLOR_LIT * rng.randf_range(0.45, 1.0))
			x += 8
		y += 10


## A classic window's more bars over the plain frame's (PlaceLook._windows: [size,
## at, material]): a second upright, two crossbars, a stone sill out of the wall
## under it and a lintel over it.
static func window_bars(size: Vector2, sill: float) -> Array:
	var bars: Array = []
	for x: float in [-size.x / 4.0, size.x / 4.0]:
		bars.append([Vector3(0.035, size.y, 0.045), Vector3(x, sill + size.y * 0.5, 0.03), frame_paint()])
	var rows := maxi(roundi(size.y / 0.6), 2)
	for k in range(1, rows):
		bars.append([Vector3(size.x, 0.035, 0.045), Vector3(0.0, sill + size.y * k / rows, 0.03), frame_paint()])
	bars.append([Vector3(size.x + 0.3, SILL_BAR, 0.12), Vector3(0.0, sill - SILL_BAR * 0.5, 0.06), marble()])
	bars.append([Vector3(size.x + WINDOW_TRIM * 2.0, LINTEL_HIGH, 0.1), Vector3(0.0, sill + size.y + LINTEL_HIGH * 0.5, 0.05), marble()])
	return bars


## The glass of a window of `size` `at` along its wall (its share of the wall
## from its start, 0..1): the city's picture round that share, at its own
## aspect (the picture's whole height).
static func glass(share: float, size: Vector2) -> StandardMaterial3D:
	var pane := StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.albedo_texture = city()
	var span := clampf(size.x / size.y * float(CITY_SIZE.y) / float(CITY_SIZE.x), 0.05, 1.0)
	var start := clampf(share - span * 0.5, 0.0, 1.0 - span)
	pane.uv1_scale = Vector3(span, 1.0, 1.0)
	pane.uv1_offset = Vector3(start, 0.0, 0.0)
	return pane
