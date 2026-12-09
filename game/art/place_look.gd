## The look of a room made as a place (task 4, PlaceRooms): the floor is no
## longer one tiling - patches of parquet, linoleum and bare concrete where the
## tiles were ripped off, puddles and debris on it - and the things with no body
## of their own: the windows of a wall with the light of outside, the broken
## railing of the gallery and the city's light below it. (Rules §8г.6: the
## washing on its lines is gone - «вся кривая и косая», no replacement.)
## Nothing of it is in anybody's way. Built under the room's Look by RoomLook.
class_name PlaceLook
extends RefCounted

const FLOOR_DIR := "res://art/textures/floor/"
const SURFACES: Dictionary[String, String] = {
	"parquet": "parquet_tile.png", "linoleum": "linoleum_tile.png", "concrete": "concrete_ripped_tiles_tile.png",
}
const DECALS: Dictionary[String, String] = {
	"puddle": "puddle_decal.png", "debris": "debris_decal.png",
	# Task 5: the paper of the rooms (the lead's decals with alpha).
	"newspapers": "newspapers_decal.png", "folders": "folders_decal.png",
	# Task 31.9b (rules §8ял.9): the machines' shavings - tier 2's floor in order.
	"shavings": "shavings_decal.png",
}
## A patch's picture repeats every this many metres; it lies this high over the
## tiles; its pictures are darker than the tiles: lifted to stay lighter than
## the characters (art bible §2).
const PATCH_TILE := 2.4
const PATCH_Y := 0.008
const PATCH_LIFT := Color(1.45, 1.5, 1.6)
## A patch is this many pieces, each turned up to PATCH_TURN degrees.
const PATCH_PIECES := 4
const PATCH_TURN := 14.0
## The author (task 10, the polish backlog): a covering never lies over a hole
## of the floor - a hatch, a drop, the shaft. A piece that reaches one is laid
## as cells of PATCH_CELL m, those over the hole (grown by HOLE_MARGIN) left out.
const PATCH_CELL := 0.25
const HOLE_MARGIN := 0.1
## The author (the polish backlog): the things of a wall never lie over a
## doorway - this much clear on each side of a door and over it, as far as
## DOORWAY_DEPTH into the room (and DOORWAY_BEHIND into the wall). A thing on
## the floor lower than WALL_THING_FROM (a mat, shoes at a flat's door) stays.
const DOOR_CLEAR := 0.3
const DOORWAY_DEPTH := 0.35
const DOORWAY_BEHIND := 0.3
const WALL_THING_FROM := 1.0
## The windows: panes of the cold light of outside, frames, each its light.
const COLOR_PANE := Color(0.62, 0.7, 0.82)
const COLOR_WINDOW_FRAME := Color(0.22, 0.23, 0.26)
const WINDOW_SIZE := Vector2(1.6, 1.5)
const WINDOW_SILL := 1.0
## Task 27, §4: the workshops' tall windows - their size, sill and darker glass.
const WINDOW_TALL := Vector2(1.3, 2.2)
const WINDOW_TALL_SILL := 0.55
const COLOR_PANE_DARK := Color(0.34, 0.4, 0.5)
const WINDOW_ENERGY := 1.3
## A window's glass this far out of its holder (the holder 0.02 m off the wall):
## in front of the wainscot's face (WAINSCOT_OFF + WAINSCOT_THICK / 2, 0.03 m off
## the wall) and inside its frame's bars. Task 30.7 (the author: «нижняя треть
## моргает»): at 0.01 the glass lay in that face - the lower third of a tall
## window, its part under the band's top (1.2 m), flickered.
const WINDOW_GLASS_OUT := 0.025
const WINDOW_REACH := 7.0
## The railing: a piece every RAIL_STEP, some missing, every one bent.
const RAIL_STEP := 1.6
const RAIL_HEIGHT := 0.95
const RAIL_MISSING := 0.3
## A window's pool of light on the floor.
const POOL_ENERGY := 6.0
const POOL_REACH := 10.0
## A hanging lamp: its shade, its bulb, its light.
const COLOR_LAMP := Color(1.0, 0.9, 0.72)
## A lowered wall kit's lights stop this far above the floor (_lights_off_floor).
const KIT_FLOOR_CLEAR := 0.2
## The vents' net: a joint of a duct every RIB_EVERY m, a rib of its steel
## RIB_WIDTH wide, RIB_HEIGHT over the floor and off its walls, up them to
## RIB_UNDER_CUT under their cut (the author after task 12: over the cut's edge
## they read as a railing's posts).
## The joints of a duct's segments: the ends of its floor's sheets (DuctSurfaces, 4 m).
const RIB_EVERY := 4.0
const RIB_WIDTH := 0.2
const RIB_HEIGHT := 0.025
const RIB_OVER := 0.3
const RIB_UNDER_CUT := 0.1
const COLOR_RIB := Color(0.82, 0.85, 0.88)
## Rules §8г.20 (the lead after 4d45789): the dirt and the condensate along a
## duct's walls - a dark band GRIME_WIDTH into it, darkest at the wall.
const GRIME_WIDTH := 0.7
const GRIME_ALPHA := 0.6
const COLOR_GRIME := Color(0.13, 0.12, 0.1)
const DUCT_FLOOR_LIFT := 0.004
const GRIME_LIFT := 0.007
const GRIME_STEP := 0.5
static var _grime_material: StandardMaterial3D
## The city below: lights beyond the edge, warm-grey, dim.
const COLOR_CITY := Color(0.86, 0.8, 0.7)
const CITY_EVERY := 8.0
const CITY_ENERGY := 1.6
const CITY_REACH := 9.0
## Task 5: the city's lights warm and uneven, in patches.
const COLOR_CITY_WARM := Color(1.0, 0.72, 0.45)
const CITY_DOTS := 220
const CITY_DEPTH := 7.0
const CITY_FAR := 6.0
const CITY_HAZE_ALPHA := 0.16


## The city's lights deep below the edge: CITY_DOTS small dim points, warm or
## cold white, between CITY_DEPTH below and the edge's level, beyond the edge.
static func _city_lights(edge: Rect2) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(edge)
	var dot := SphereMesh.new()
	dot.radius = 0.07
	dot.height = 0.14
	dot.radial_segments = 6
	dot.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	dot.material = glow
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = dot
	many.instance_count = CITY_DOTS
	for i in CITY_DOTS:
		# On the dark of the edge's void: far below, so small.
		var at := Vector3(rng.randf_range(edge.position.x, edge.end.x), 0.03, rng.randf_range(edge.position.y + 0.15, edge.end.y - 0.1))
		var size := rng.randf_range(0.25, 0.7)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		var colour := COLOR_CITY_WARM if rng.randf() < 0.65 else COLOR_CITY
		many.set_instance_color(i, colour * rng.randf_range(0.5, 1.0))
	var lights := MultiMeshInstance3D.new()
	lights.name = "CityLights"
	lights.multimesh = many
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lights


## A soft warm haze deep below the edge, brightest under it, gone far out.
static func _city_haze(edge: Rect2) -> MeshInstance3D:
	var gradient := Gradient.new()
	# Brightest at the far side of the void, gone at the floor's edge.
	gradient.set_color(0, Color(COLOR_CITY_WARM, 0.0))
	gradient.set_color(1, Color(COLOR_CITY_WARM, CITY_HAZE_ALPHA))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	var plane := PlaneMesh.new()
	plane.size = edge.size
	plane.material = material
	var haze := MeshInstance3D.new()
	haze.name = "CityHaze"
	haze.mesh = plane
	haze.position = Vector3(edge.get_center().x, 0.02, edge.get_center().y)
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return haze


## Dresses `layout`'s floor and decor under `look`. Returns what was placed.
static func dress(layout: RoomLayout, look: Node3D) -> int:
	var placed := 0
	var holes := floor_holes(layout)
	var classic_columns := 0
	for patch in layout.floor_patches:
		placed += _patch(look, patch, holes)
	for decal in layout.decals:
		placed += _decal(look, decal)
	var index := 0
	for item in layout.decor:
		match String(item.get("kind", "")):
			"model":
				placed += _model(look, item)
			"windows":
				placed += _windows(look, item, layout)
			"railing":
				placed += _railing(look, item, index)
			"outside_light":
				placed += _city(look, item)
			"lamp":
				placed += _lamp(look, item)
			"floor_cable":
				placed += _floor_cable(look, item, index)
			"aisle_line":
				placed += _aisle_line(look, item, index)
			"wainscot":
				placed += _wainscot(look, layout)
			"stencil":
				placed += _stencil(look, item, index)
			"column_cables":
				# Task 30.13: the classic hall's on every other column, on its round shaft.
				if ClassicHall.on(layout):
					classic_columns += 1
					if classic_columns % ClassicHall.CABLES_EVERY == 1:
						var on_shaft := item.duplicate()
						var wide := float(item.get("wide", 1.2))
						on_shaft["at"] = (item["at"] as Vector2) - Vector2(0.0, wide * 0.5 * (1.0 - ClassicHall.SHAFT_SHARE * ClassicHall.ENTASIS))
						on_shaft["wide"] = wide * ClassicHall.SHAFT_SHARE * ClassicHall.ENTASIS
						placed += _column_cables(look, on_shaft, index)
				else:
					placed += _column_cables(look, item, index)
			"hatch_zone":
				placed += _hatch_zone(look, item, index)
			"wet":
				placed += _wet(look, item, index)
			"plan_screen":
				placed += _plan_screen(look, item)
			"glint":
				placed += _glint(look, item)
			"kit":
				# Task 30.13 (b): over a raised far wall the crane and the trusses over its cornice.
				if ClassicHall.raised(layout) and String(item.get("kit", "")) in ["truss_run", "crane_bridge"]:
					var raised := item.duplicate()
					raised["lift"] = ClassicHall.over_north(float(item.get("lift", 0.0)))
					placed += _kit(look, raised, index)
				else:
					placed += _kit(look, item, index)
			"duct_ribs":
				placed += _duct_ribs(look, item)
			"sign":
				placed += _neon(look, NeonLook.sign(String(item["text"]), hash([item["at"], index])), item)
			"poster":
				placed += _neon(look, NeonLook.poster(hash([item["at"], index])), item)
		index += 1
	# Task 30.13: the classic hall's pilasters, frieze and cornice.
	if ClassicHall.on(layout):
		placed += ClassicHall.dress_walls(look, layout)
	clear_doorways(look, layout)
	# Rules §8з.2 (task 15): the basement is out of the house's order - no board
	# of the Housekeeper's, no poster, no hologram.
	if layout.id == Basement.ID:
		return placed
	# Rules §8н.7 (task 19): the hall - its one board over the way on, the goal
	# line on it (HallBoard); no poster, no hologram.
	if layout.id == Lobby.ID:
		if not layout.doors.is_empty():
			HallBoard.hang(look, layout.doors[0])
			placed += 1
		return placed
	# Rules §8е.1 (task 13б): the Housekeeper's LED boards, 1-2 a room.
	var boards := LedBoard.dress(layout, look, layout.dress_seed)
	placed += boards.size()
	# Tier 2, No. 51: the Brigade's arena - the shift's big plan board beside the door.
	# (In the boards' list: the posters and the hologram keep clear of it.)
	if layout.id == AssemblyHall.ID:
		boards.append(ShiftBoard.hang(look, AssemblyHall.SHIFT_BOARD, AssemblyHall.SHIFT_LOW))
		placed += 1
	# Rules §8е.6в (R-77): the lit poster or the hologram's place, the paper ones.
	placed += PosterLook.dress(layout, look, hash([layout.dress_seed, "posters"]), boards).size()
	# Rules §8г.18: a red beacon by each hazard.
	placed += NeonLook.beacons(layout, look)
	return placed


## The openings of `layout`'s doors in the space of its look: the doors of the
## run (on the far wall) and the doors of the flats its enemies come in by,
## each Door.WIDTH and DOOR_CLEAR either side, as high as the door and
## DOOR_CLEAR more, from DOORWAY_BEHIND in the wall to DOORWAY_DEPTH out of it.
static func doorways(layout: RoomLayout) -> Array[AABB]:
	var places: Array[Vector2] = []
	for door in layout.doors:
		places.append(door)
	for index in layout.entry_points.size():
		if index < layout.entry_kinds.size() and layout.entry_kinds[index] == EntryPoint.KIND_DOOR:
			places.append(layout.entry_points[index])
	var room := layout.bounds()
	var half := Door.WIDTH * 0.5 + DOOR_CLEAR
	var high := Door.HEIGHT + DOOR_CLEAR
	var deep := DOORWAY_DEPTH + DOORWAY_BEHIND
	var out: Array[AABB] = []
	for at in places:
		var to_wall := [absf(at.y - room.position.y), absf(at.y - room.end.y), absf(at.x - room.position.x), absf(at.x - room.end.x)]
		var wall: int = to_wall.find(to_wall.min())
		match wall:
			0:
				out.append(AABB(Vector3(at.x - half, 0.0, room.position.y - DOORWAY_BEHIND), Vector3(half * 2.0, high, deep)))
			1:
				out.append(AABB(Vector3(at.x - half, 0.0, room.end.y - DOORWAY_DEPTH), Vector3(half * 2.0, high, deep)))
			2:
				out.append(AABB(Vector3(room.position.x - DOORWAY_BEHIND, 0.0, at.y - half), Vector3(deep, high, half * 2.0)))
			_:
				out.append(AABB(Vector3(room.end.x - DOORWAY_DEPTH, 0.0, at.y - half), Vector3(deep, high, half * 2.0)))
	return out


## The author (task 10, the polish backlog: pipes over the way out): a thing of
## a kit with no body - a wall's pipes, wires, notices - whose box reaches into
## a doorway (doorways()) is not drawn. Returns how many were hidden.
static func clear_doorways(look: Node3D, layout: RoomLayout) -> int:
	var openings := doorways(layout)
	if openings.is_empty():
		return 0
	var hidden := 0
	for child in look.get_children():
		var kit := child as Kit
		if kit == null or kit.block != Vector2.ZERO:
			continue
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item == null or not item.visible:
				continue
			if over_doorway(ArtModel.to_root(item, look) * AABB(Vector3(-item.size.x * 0.5, 0.0, -item.size.z * 0.5), item.size), openings):
				item.visible = false
				# Nothing to break where nothing is drawn.
				if item.is_in_group(KitItem.GROUP):
					item.remove_from_group(KitItem.GROUP)
				hidden += 1
	return hidden


## A thing of a wall with box `box` lies over one of `openings`: it reaches
## into one and is no low thing of the floor.
static func over_doorway(box: AABB, openings: Array[AABB]) -> bool:
	if box.end.y <= WALL_THING_FROM:
		return false
	for opening in openings:
		if opening.intersects(box):
			return true
	return false


## The holes of `layout`'s floor no covering lies over: its chute hatches, its
## drops and its shaft, each grown by HOLE_MARGIN.
static func floor_holes(layout: RoomLayout) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	for hatch in layout.hatches:
		holes.append(hatch.grow(HOLE_MARGIN))
	for drop in layout.drops:
		holes.append(drop.grow(HOLE_MARGIN))
	if layout.has_shaft():
		holes.append(layout.shaft.grow(HOLE_MARGIN))
	return holes


static func _patch(look: Node3D, patch: Dictionary, holes: Array[Rect2] = []) -> int:
	var file: String = SURFACES.get(String(patch.get("surface", "")), "")
	if file == "" or not ResourceLoader.exists(FLOOR_DIR + file):
		return 0
	var rect: Rect2 = patch["rect"]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(FLOOR_DIR + file)
	material.albedo_color = PATCH_LIFT
	material.roughness = 0.85
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / PATCH_TILE
	# A patch is torn, not a rectangle on the grid: a few pieces of it, each a
	# little turned and shifted (the critic after 6120618), the picture mapped by
	# the world so they meet as one covering.
	var holder := Node3D.new()
	holder.name = "FloorPatch%d" % look.get_child_count()
	holder.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	holder.rotation.y = deg_to_rad(float(patch.get("yaw", 0.0)))
	look.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	for i in PATCH_PIECES:
		var size := rect.size * Vector2(rng.randf_range(0.6, 1.0), rng.randf_range(0.6, 1.0))
		var mesh := MeshInstance3D.new()
		mesh.position = Vector3(rng.randf_range(-0.2, 0.2) * rect.size.x, PATCH_Y + 0.001 * i, rng.randf_range(-0.2, 0.2) * rect.size.y)
		mesh.rotation.y = deg_to_rad(rng.randf_range(-PATCH_TURN, PATCH_TURN))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Where the piece lies in the room: the holder's place and turn, then its own.
		var to_room := Transform3D(Basis(Vector3.UP, holder.rotation.y), holder.position) * Transform3D(Basis(Vector3.UP, mesh.rotation.y), mesh.position)
		mesh.mesh = _piece_mesh(size, to_room, holes, material)
		if mesh.mesh == null:
			mesh.free()
			continue
		holder.add_child(mesh)
	return 1


## A piece of a patch of `size`, lying by `to_room`: a plane, or where it
## reaches a hole its cells but those over the hole; null when none is left.
static func _piece_mesh(size: Vector2, to_room: Transform3D, holes: Array[Rect2], material: Material) -> Mesh:
	var reach := size.length() * 0.5
	var centre := Vector2(to_room.origin.x, to_room.origin.z)
	var near: Array[Rect2] = []
	for hole in holes:
		if hole.grow(reach).has_point(centre):
			near.append(hole)
	if near.is_empty():
		var plane := PlaneMesh.new()
		plane.size = size
		plane.material = material
		return plane
	var cells := Vector2i(maxi(ceili(size.x / PATCH_CELL), 1), maxi(ceili(size.y / PATCH_CELL), 1))
	var step := Vector2(size.x / cells.x, size.y / cells.y)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var kept := 0
	for x in cells.x:
		for z in cells.y:
			var a := Vector3(-size.x * 0.5 + step.x * x, 0.0, -size.y * 0.5 + step.y * z)
			var b := a + Vector3(step.x, 0.0, step.y)
			var middle := to_room * ((a + b) * 0.5)
			var over := false
			for hole in near:
				if hole.grow(step.length() * 0.5).has_point(Vector2(middle.x, middle.z)):
					over = true
					break
			if over:
				continue
			kept += 1
			# Two triangles, wound to face up.
			for corner: Vector3 in [a, Vector3(b.x, 0.0, a.z), b, a, b, Vector3(a.x, 0.0, b.z)]:
				tool.add_vertex(corner)
	if kept == 0:
		return null
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	return mesh


static func _decal(look: Node3D, item: Dictionary) -> int:
	var file: String = DECALS.get(String(item.get("kind", "")), "")
	if file == "" or not ResourceLoader.exists(FLOOR_DIR + file):
		return 0
	var at: Vector2 = item["at"]
	var size := float(item.get("size", 1.5))
	var decal := Decal.new()
	decal.name = "Decal%d" % look.get_child_count()
	decal.texture_albedo = load(FLOOR_DIR + file)
	decal.size = Vector3(size, 0.6, size)
	decal.position = Vector3(at.x, 0.2, at.y)
	decal.rotation.y = deg_to_rad(float(item.get("yaw", 0.0)))
	decal.modulate = RoomLook.COLOR_COLD_TINT
	# The floor's layer only: never on a character (CharacterVisual.CHARACTER_LAYER).
	decal.cull_mask = 1
	look.add_child(decal)
	return 1


## Rules §8к.4 (task 16): a screen of the plan (PlanScreen) on the teacher's
## desk - `at` (x, z), `lift` (the desk's top), `yaw` (its face from +Z),
## `height`, `seed` (which plan).
static func _plan_screen(look: Node3D, item: Dictionary) -> int:
	var screen := PlanScreen.make(float(item.get("height", 0.6)), int(item.get("seed", 1)))
	var at: Vector2 = item["at"]
	screen.position = Vector3(at.x, float(item.get("lift", 0.0)), at.y)
	screen.rotation.y = deg_to_rad(float(item.get("yaw", 0.0)))
	look.add_child(screen)
	return 1


static func _model(look: Node3D, item: Dictionary) -> int:
	var name := String(item.get("model", ""))
	var scene := ObstacleLook.scene_of(name)
	if scene == null:
		return 0
	var box := ObstacleLook.bounds_of(name)
	# Rules §8г.1: as large as the knobs say now.
	var scale := float(item.get("height", 1.0)) * PropScale.of_model(name) / maxf(box.size.y, 0.001)
	var at: Vector2 = item["at"]
	var model := scene.instantiate() as Node3D
	model.name = "Decor"
	model.scale = Vector3.ONE * scale
	model.rotation.y = deg_to_rad(float(item.get("yaw", 0.0)))
	var shift := Basis(Vector3.UP, model.rotation.y) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * scale
	model.position = Vector3(at.x + shift.x, -box.position.y * scale + float(item.get("lift", 0.0)), at.y + shift.z)
	look.add_child(model)
	return 1


## The vents' net (the lead, task 10: a duct reads as a tunnel): the joints of
## the segments of a duct `rect` - every RIB_EVERY or so across the way a light
## rib of its steel on the floor and up its two walls, short of their cut; none
## where a rib would stand in `skip` (a chamber, a crossing way). Returns how
## many ribs.
static func _duct_ribs(look: Node3D, item: Dictionary) -> int:
	var rect: Rect2 = item["rect"]
	var skip: Array = item.get("skip", [])
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var width := rect.size.y if along_x else rect.size.x
	var count := maxi(roundi(length / RIB_EVERY), 1)
	var step := length / count
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_RIB
	steel.metallic = 0.5
	steel.roughness = 0.35
	var holder := Node3D.new()
	holder.name = "DuctRibs%d" % look.get_child_count()
	look.add_child(holder)
	# §8г.20: the sheets of its floor along it - the room's floor runs along X,
	# a duct along Z gets the sheets turned over it.
	if not along_x:
		var sheets := PlaneMesh.new()
		sheets.size = rect.size
		sheets.material = DuctSurfaces.duct_floor_z()
		var floor_z := MeshInstance3D.new()
		floor_z.name = "FloorZ"
		floor_z.mesh = sheets
		floor_z.position = Vector3(rect.get_center().x, DUCT_FLOOR_LIFT, rect.get_center().y)
		floor_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(floor_z)
	_duct_grime(holder, rect, along_x, skip)
	var ribs := 0
	for i in count:
		var along := (rect.position.x if along_x else rect.position.y) + step * (float(i) + 0.5)
		var middle := Vector2(along, rect.get_center().y) if along_x else Vector2(rect.get_center().x, along)
		if skip.any(func(other: Rect2) -> bool: return other.grow(RIB_WIDTH).has_point(middle)):
			continue
		var floor := BoxMesh.new()
		floor.size = Vector3(RIB_WIDTH, RIB_HEIGHT, width) if along_x else Vector3(width, RIB_HEIGHT, RIB_WIDTH)
		floor.material = steel
		holder.add_child(_rib(floor, Vector3(middle.x, RIB_HEIGHT * 0.5, middle.y)))
		# Up both walls, short of their cut: the ring of the joint inside the
		# duct (its top hidden in the wall, nothing over the cut's edge).
		for side: float in [-1.0, 1.0]:
			var edge := middle + (Vector2(0.0, side * width * 0.5) if along_x else Vector2(side * width * 0.5, 0.0))
			var band := BoxMesh.new()
			var height := ObstacleLook.mass_height() - RIB_UNDER_CUT
			band.size = Vector3(RIB_WIDTH, height, RIB_OVER) if along_x else Vector3(RIB_OVER, height, RIB_WIDTH)
			band.material = steel
			var into := (Vector2(0.0, side) if along_x else Vector2(side, 0.0)) * (RIB_OVER * 0.5 - RIB_HEIGHT)
			holder.add_child(_rib(band, Vector3(edge.x + into.x, height * 0.5, edge.y + into.y)))
		ribs += 1
	return ribs


## The dirt along both long walls of duct `rect`, but where a chamber or a
## crossing duct (`skip`) opens it: bands, each as long as its wall runs.
static func _duct_grime(holder: Node3D, rect: Rect2, along_x: bool, skip: Array) -> void:
	var length := rect.size.x if along_x else rect.size.y
	var start := rect.position.x if along_x else rect.position.y
	for side: float in [-1.0, 1.0]:
		var wall := (rect.get_center().y + side * rect.size.y * 0.5) if along_x else (rect.get_center().x + side * rect.size.x * 0.5)
		var runs: Array[Vector2] = []
		var from := -1.0
		var steps := maxi(roundi(length / GRIME_STEP), 1)
		for i in steps + 1:
			var along := start + length * float(i) / steps
			var point := Vector2(along, wall) if along_x else Vector2(wall, along)
			var open := i == steps or skip.any(func(other: Rect2) -> bool: return other.grow(0.05).has_point(point - (Vector2(0.0, side) if along_x else Vector2(side, 0.0)) * 0.1))
			if not open and from < 0.0:
				from = along
			elif open and from >= 0.0:
				runs.append(Vector2(from, along))
				from = -1.0
		for run in runs:
			var band := PlaneMesh.new()
			band.size = Vector2(run.y - run.x, GRIME_WIDTH)
			band.material = _grime()
			var mesh := MeshInstance3D.new()
			mesh.name = "Grime%d" % holder.get_child_count()
			mesh.mesh = band
			var middle := (run.x + run.y) * 0.5
			var inward := wall - side * GRIME_WIDTH * 0.5
			mesh.position = Vector3(middle, GRIME_LIFT, inward) if along_x else Vector3(inward, GRIME_LIFT, middle)
			# Its -Z edge (the dark one) against the wall.
			if along_x:
				mesh.rotation.y = 0.0 if side < 0.0 else PI
			else:
				mesh.rotation.y = PI * 0.5 if side < 0.0 else -PI * 0.5
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mesh)


## Dark at its -Z edge, gone at its +Z edge. Made once.
static func _grime() -> StandardMaterial3D:
	if _grime_material == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(COLOR_GRIME, GRIME_ALPHA))
		gradient.set_color(1, Color(COLOR_GRIME, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
		texture.width = 8
		texture.height = 64
		_grime_material = StandardMaterial3D.new()
		_grime_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grime_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_grime_material.albedo_texture = texture
	return _grime_material


## Rules §8г.18: a sign or a poster of NeonLook on its wall, turned as a kit is.
static func _neon(look: Node3D, node: Node3D, item: Dictionary) -> int:
	var at: Vector2 = item["at"]
	node.name = "%s%d" % [node.name, look.get_child_count()]
	node.position = Vector3(at.x, 0.0, at.y)
	node.rotation.y = deg_to_rad(-float(item.get("yaw", 0.0)))
	look.add_child(node)
	return 1


static func _rib(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var rib := MeshInstance3D.new()
	rib.mesh = mesh
	rib.position = at
	rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rib


## Windows in a wall: frames, panes of cold light, a light inside each.
static func _windows(look: Node3D, item: Dictionary, layout: RoomLayout) -> int:
	var wall := String(item.get("wall", "north"))
	var half := layout.size * 0.5
	var from := float(item.get("from", -half.x))
	var to := float(item.get("to", half.x))
	var count := maxi(1, int(item.get("count", 3)))
	# Task 27, §4 (docs/levels/tier2.md: «высокие окна»): a workshop's tall
	# windows - taller, from lower, their glass darker, the cold light behind it.
	var tall := bool(item.get("tall", false))
	var window_size := WINDOW_TALL if tall else WINDOW_SIZE
	var sill := WINDOW_TALL_SILL if tall else WINDOW_SILL
	# Task 30.13: the classic hall's windows on the dado's rail, the city in their glass.
	var classic := tall and ClassicHall.on(layout)
	if classic:
		window_size = ClassicHall.window_size(wall, layout)
		sill = ClassicHall.window_sill(wall, layout)
	var pane := StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.albedo_color = COLOR_PANE_DARK if tall else COLOR_PANE
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = COLOR_WINDOW_FRAME
	var placed := 0
	for i in count:
		var t := from + (to - from) * (float(i) + 0.5) / count
		var at: Vector3
		var inward: Vector3
		match wall:
			"east":
				at = Vector3(half.x - 0.02, 0.0, t)
				inward = Vector3.LEFT
			"west":
				at = Vector3(-half.x + 0.02, 0.0, t)
				inward = Vector3.RIGHT
			_:
				at = Vector3(t, 0.0, -half.y + 0.02)
				inward = Vector3.BACK
		var holder := Node3D.new()
		holder.name = "Window%d" % look.get_child_count()
		holder.position = at
		holder.rotation.y = atan2(inward.x, inward.z)
		look.add_child(holder)
		var glass := QuadMesh.new()
		glass.size = window_size
		glass.material = pane
		if classic:
			var length := layout.size.x if wall == "north" else layout.size.y
			glass.material = ClassicHall.glass((t + length * 0.5) / length, window_size)
		var mesh := MeshInstance3D.new()
		mesh.mesh = glass
		mesh.position = Vector3(0.0, sill + window_size.y * 0.5, WINDOW_GLASS_OUT)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mesh)
		for bar: Array in [[Vector3(window_size.x + 0.12, 0.08, 0.06), Vector3(0.0, sill, 0.03)],
				[Vector3(window_size.x + 0.12, 0.08, 0.06), Vector3(0.0, sill + window_size.y, 0.03)],
				[Vector3(0.08, window_size.y, 0.06), Vector3(-window_size.x * 0.5, sill + window_size.y * 0.5, 0.03)],
				[Vector3(0.08, window_size.y, 0.06), Vector3(window_size.x * 0.5, sill + window_size.y * 0.5, 0.03)],
				[Vector3(0.05, window_size.y, 0.05), Vector3(0.0, sill + window_size.y * 0.5, 0.03)]] + (ClassicHall.window_bars(window_size, sill) if classic else []):
			var box := BoxMesh.new()
			box.size = bar[0]
			box.material = frame_material if bar.size() < 3 else bar[2]
			var piece := MeshInstance3D.new()
			piece.mesh = box
			piece.position = bar[1]
			holder.add_child(piece)
		var light := OmniLight3D.new()
		light.name = "WindowLight"
		light.position = Vector3(0.0, sill + window_size.y * 0.5, 0.9)
		light.light_color = COLOR_PANE
		light.light_energy = WINDOW_ENERGY * 0.4
		light.omni_range = WINDOW_REACH * 0.5
		light.light_specular = 0.2
		holder.add_child(light)
		# The window's pool of light on the floor (task 4: the light leads the eye).
		var pool := SpotLight3D.new()
		pool.name = "WindowPool"
		pool.position = Vector3(0.0, sill + window_size.y, -0.4)
		pool.rotation = Vector3(-0.75, 0.0, 0.0)
		pool.light_color = COLOR_PANE
		pool.light_energy = POOL_ENERGY
		pool.spot_range = POOL_REACH
		pool.spot_angle = 24.0
		pool.shadow_enabled = true
		holder.add_child(pool)
		placed += 1
	return placed


## The broken railing along the edge at `y`: a bent piece every RAIL_STEP, some missing.
static func _railing(look: Node3D, item: Dictionary, index: int) -> int:
	var scene := ObstacleLook.scene_of("railing_broken")
	if scene == null:
		return 0
	var box := ObstacleLook.bounds_of("railing_broken")
	var y := float(item.get("y", 0.0))
	var from := float(item.get("from", -10.0))
	var to := float(item.get("to", 10.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([y, from, to, index])
	var scale := minf(RAIL_STEP / maxf(box.size.x, 0.001), RAIL_HEIGHT / maxf(box.size.y, 0.001))
	var placed := 0
	var x := from + RAIL_STEP * 0.5
	while x < to:
		if rng.randf() >= RAIL_MISSING:
			var piece := scene.instantiate() as Node3D
			piece.name = "Railing"
			piece.scale = Vector3.ONE * scale
			piece.rotation = Vector3(rng.randf_range(-0.25, 0.12), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.15, 0.15))
			piece.position = Vector3(x - box.get_center().x * scale, -box.position.y * scale, y - box.get_center().z * scale)
			look.add_child(piece)
			placed += 1
		x += RAIL_STEP
	return placed


## Rules §8с.12 (task 21): a white line of an aisle painted on the workshops'
## floor ({from, to} in the room's XZ) - their finish, no hazard: this wide,
## worn grey-white, just over the floor.
const AISLE_WIDTH := 0.09
const AISLE_COLOR := Color(0.72, 0.72, 0.69)
## Rules §8яв.6 (task 24, the author's art bible): tier 2's walkways yellow -
## muted, worn, never glowing (the workshops' markings, ShaftLook.MARKINGS_GROUP).
const AISLE_YELLOW := Color(0.5, 0.43, 0.17)
const AISLE_YELLOW_WIDTH := 0.12
## Rules §8яв.6: the walls in two tones - their lower band the factory's oil
## paint (green-grey), this high, just off the wall; not the near (south) wall
## the camera looks over, not the doorways.
const WAINSCOT_COLOR := Color(0.2, 0.25, 0.23)
const WAINSCOT_HEIGHT := 1.2
const WAINSCOT_OFF := 0.02
const WAINSCOT_THICK := 0.02


static func _wainscot(look: Node3D, layout: RoomLayout) -> int:
	var half := layout.size * 0.5
	# (Task 27, §4: the factory's paint, chipped - T2Materials.)
	var material := T2Materials.paint_of(WAINSCOT_COLOR)
	# Task 30.13: the classic hall's dado - dark stone, ClassicHall.DADO_HIGH.
	var high := WAINSCOT_HEIGHT
	if ClassicHall.on(layout):
		material = ClassicHall.dado()
		high = ClassicHall.DADO_HIGH
	var holder := Node3D.new()
	holder.name = "Wainscot"
	look.add_child(holder)
	var openings := doorways(layout)
	var placed := 0
	# The far wall along x, the side ones along z.
	var walls: Array = [
		[Vector2(-half.x, -half.y + WAINSCOT_OFF), Vector2(half.x, -half.y + WAINSCOT_OFF)],
		[Vector2(-half.x + WAINSCOT_OFF, -half.y), Vector2(-half.x + WAINSCOT_OFF, half.y)],
		[Vector2(half.x - WAINSCOT_OFF, -half.y), Vector2(half.x - WAINSCOT_OFF, half.y)],
	]
	for wall: Array in walls:
		var from: Vector2 = wall[0]
		var to: Vector2 = wall[1]
		var length := from.distance_to(to)
		var steps := maxi(ceili(length / 0.25), 1)
		var run_from := -1.0
		for step in steps + 1:
			var t := float(step) / float(steps)
			var at := from.lerp(to, t)
			var open := step < steps
			if open:
				for box: AABB in openings:
					if box.grow(0.05).has_point(Vector3(at.x, 0.5, at.y)):
						open = false
			if open and run_from < 0.0:
				run_from = t
			elif not open and run_from >= 0.0:
				placed += _wainscot_piece(holder, from.lerp(to, run_from), at, material, high)
				run_from = -1.0
	return placed


## Task 27, §4 (docs/levels/tier2.md: «кабельные стволы по колоннам»): a
## bundle of three cables up a column's south face (`at` its middle on that
## face, `wide` its width) from its base's top to under its neck, in steel
## clamps every CLAMP_EVERY.
const CABLES_FROM := 0.45
const CABLES_TO := 2.6
const CLAMP_EVERY := 0.55
static var _cable_paint: StandardMaterial3D
static var _clamp_paint: StandardMaterial3D


static func _column_cables(look: Node3D, item: Dictionary, index: int) -> int:
	if _cable_paint == null:
		_cable_paint = StandardMaterial3D.new()
		_cable_paint.albedo_color = Color(0.09, 0.09, 0.1)
		_cable_paint.roughness = 0.55
		_clamp_paint = StandardMaterial3D.new()
		_clamp_paint.albedo_color = Color(0.4, 0.41, 0.43)
		_clamp_paint.metallic = 0.6
		_clamp_paint.roughness = 0.4
	var at: Vector2 = item.get("at", Vector2.ZERO)
	var wide := float(item.get("wide", 1.2))
	var holder := Node3D.new()
	holder.name = "ColumnCables%d" % index
	holder.position = Vector3(at.x, 0.0, at.y)
	look.add_child(holder)
	var length := CABLES_TO - CABLES_FROM
	for cable: Array in [[-0.17, 0.05], [0.0, 0.035], [0.15, 0.045]]:
		var tube := CylinderMesh.new()
		tube.top_radius = cable[1]
		tube.bottom_radius = cable[1]
		tube.height = length
		tube.radial_segments = 8
		tube.material = _cable_paint
		var mesh := MeshInstance3D.new()
		mesh.mesh = tube
		mesh.position = Vector3(float(cable[0]) * wide / 1.2, CABLES_FROM + length * 0.5, 0.06 + float(cable[1]))
		holder.add_child(mesh)
	var clamps := int(length / CLAMP_EVERY)
	for step in clamps + 1:
		var box := BoxMesh.new()
		box.size = Vector3(wide * 0.5, 0.04, 0.16)
		box.material = _clamp_paint
		var clamp := MeshInstance3D.new()
		clamp.mesh = box
		clamp.position = Vector3(0.0, CABLES_FROM + 0.1 + step * CLAMP_EVERY, 0.08)
		holder.add_child(clamp)
	return 1


## Task 27, §4 (docs/levels/tier2.md: «цеховая подвесная лампа»): the
## workshops' pendant lamp - a steel shade over its light, its rim lit from
## within, on its rod up to the trusses; no shadow of its own.
const SHADE_RADIUS := 0.3
const SHADE_HIGH := 0.24
const SHADE_ROD := 1.8
## Task 28 (batch A, No. 54): the shade the shop lamp's model when its file is
## there (art/props/shop_lamp: its chain, its shade, its bulb) - its rim as wide
## as the shade of primitives (SHADE_LAMP_RIM: its rim's radius of its file;
## SHADE_LAMP_RIM_AT: the rim's height over its foot, of its file's height) at
## the light, its bulb under it; the light, the glowing face and the rod as ever
## (the lead: the same light; lighter and higher, §8як.11, by PropLight's lift).
const SHADE_LAMP := "shop_lamp"
const SHADE_LAMP_RIM := 0.338
const SHADE_LAMP_RIM_AT := 0.174
static var _shade_paint: StandardMaterial3D


static func _shade(tint: Color) -> Node3D:
	if _shade_paint == null:
		_shade_paint = StandardMaterial3D.new()
		# (The author on 4393a07's frames: lighter, higher - the lamps hung higher too.)
		_shade_paint.albedo_color = Color(0.46, 0.47, 0.5)
		_shade_paint.metallic = 0.6
		_shade_paint.roughness = 0.45
	var holder := Node3D.new()
	holder.name = "Shade"
	var rod_from := SHADE_HIGH
	var lamp := ObstacleLook.scene_of(SHADE_LAMP)
	if lamp != null:
		var box := ObstacleLook.bounds_of(SHADE_LAMP)
		var scale := SHADE_RADIUS / SHADE_LAMP_RIM
		var model := lamp.instantiate() as Node3D
		model.name = "Lamp"
		model.scale = Vector3.ONE * scale
		# Its rim just over the light, its bulb under it.
		var foot := 0.02 - SHADE_LAMP_RIM_AT * box.size.y * scale
		model.position = Vector3(-box.get_center().x * scale, foot - box.position.y * scale, -box.get_center().z * scale)
		PropLight.lift(model)
		holder.add_child(model)
		rod_from = foot + box.size.y * scale
	if lamp == null:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.07
		cone.bottom_radius = SHADE_RADIUS
		cone.height = SHADE_HIGH
		cone.material = _shade_paint
		var shade := MeshInstance3D.new()
		shade.name = "Cone"
		shade.mesh = cone
		shade.position.y = SHADE_HIGH * 0.5
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(shade)
	var face := CylinderMesh.new()
	face.top_radius = SHADE_RADIUS - 0.03
	face.bottom_radius = SHADE_RADIUS - 0.03
	face.height = 0.01
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(minf(tint.r * 1.4, 1.0), minf(tint.g * 1.4, 1.0), minf(tint.b * 1.4, 1.0))
	face.material = hot
	var glow := MeshInstance3D.new()
	glow.name = "Face"
	glow.mesh = face
	glow.position.y = 0.01
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(glow)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.015
	rod.bottom_radius = 0.015
	rod.height = SHADE_ROD
	rod.material = _shade_paint
	var hang := MeshInstance3D.new()
	hang.name = "Rod"
	hang.mesh = rod
	hang.position.y = rod_from + SHADE_ROD * 0.5
	hang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(hang)
	# §8як.11 (the lead after task 28's frames: a shade at 3.6 m hides the head of
	# a figure ~1.5 m north of it from the 55° camera): the shade marks the
	# stencil as a column does - an enemy and its warnings show through it.
	SeeThrough.mark_column(holder)
	return holder


## Task 27, §4 (the critic after a09953c: «ковш на цепях из примитивов»): the
## ladle on its hoist made of primitives - its stand-in barrel and bar chains
## hidden: a tapered steel bucket with its rim and spout (its molten kept), two
## chains of links LINK apart up to the hoist. Task 28 (batch A, No. 17): on its
## model when the kit's Ladle wears it (LADLE_MODEL: its glued chains cut in
## Blender, tools/models/props/ladle.py) - no bucket of primitives, the chains of
## links from its trunnions' tops (its points ChainL, ChainR) up to the hoist.
const LINK := 0.14
const LADLE_MODEL := "ladle_hoist"
const LADLE_POINTS: Array[String] = ["ChainL", "ChainR"]
static var _ladle_steel: StandardMaterial3D


static func _ladle(kit: Node3D) -> void:
	if _ladle_steel == null:
		_ladle_steel = StandardMaterial3D.new()
		_ladle_steel.albedo_color = Color(0.2, 0.2, 0.22)
		_ladle_steel.metallic = 0.6
		_ladle_steel.roughness = 0.5
	var chain_xs: Array[float] = []
	var from_y := 1.9
	var to_y := 4.9
	var ladle := kit.get_node_or_null(^"Ladle") as KitItem
	var anchors: Array[Vector3] = []
	if ladle != null and ladle.prop == LADLE_MODEL:
		anchors = _ladle_anchors(kit, ladle)
	for name: String in ["Ladle", "ChainW", "ChainE"]:
		var part := kit.get_node_or_null(NodePath(name)) as Node3D
		if part == null:
			continue
		if name == "Ladle" and not anchors.is_empty():
			continue
		part.visible = false
		if name != "Ladle":
			chain_xs.append(part.position.x)
	if not anchors.is_empty():
		# Task 30.8 (the author): from time to time it goes down into the pit and
		# up (FoundryMotion) - its chains a drop's links longer, those over the
		# hoist hidden till they are paid out.
		var links := _ladle_chains(kit, anchors, to_y, FoundryMotion.LADLE_DROP + FoundryMotion.LADLE_SWAY + LINK)
		FoundryMotion.ladle(kit, links, to_y, fposmod(float(hash(String(kit.name))) * 0.001, 1.0))
		return
	var bucket := CylinderMesh.new()
	bucket.top_radius = 0.78
	bucket.bottom_radius = 0.58
	bucket.height = 1.25
	bucket.material = _ladle_steel
	var body := MeshInstance3D.new()
	body.name = "LadleBody"
	body.mesh = bucket
	body.position.y = 0.66
	kit.add_child(body)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.72
	lip.outer_radius = 0.86
	lip.material = _ladle_steel
	var rim := MeshInstance3D.new()
	rim.name = "LadleRim"
	rim.mesh = lip
	rim.position.y = 1.28
	kit.add_child(rim)
	var nose := BoxMesh.new()
	nose.size = Vector3(0.28, 0.1, 0.5)
	nose.material = _ladle_steel
	var spout := MeshInstance3D.new()
	spout.name = "LadleSpout"
	spout.mesh = nose
	spout.position = Vector3(0.0, 1.24, 0.92)
	spout.rotation.x = -0.25
	kit.add_child(spout)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.085
	ring.rings = 6
	ring.ring_segments = 8
	ring.material = _ladle_steel
	for chain in chain_xs.size():
		var x := chain_xs[chain]
		var links := int((to_y - from_y) / LINK)
		for step in links + 1:
			var link := MeshInstance3D.new()
			link.name = "Link%d_%d" % [chain, step]
			link.mesh = ring
			link.position = Vector3(x, from_y + step * LINK, 0.0)
			# Each upright, each turned a quarter from the one before.
			link.rotation = Vector3(0.0, PI * 0.5 * (step % 2), PI * 0.5)
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kit.add_child(link)


## The ladle's model's chain points (LADLE_POINTS) in `kit`'s space; none when its
## model is not drawn (no file: KitItem's box).
static func _ladle_anchors(kit: Node3D, ladle: KitItem) -> Array[Vector3]:
	return _points_in(kit, ladle, LADLE_POINTS)


## `item`'s model's points `names` in `kit`'s space; none when one is missing
## (no file: KitItem's box).
static func _points_in(kit: Node3D, item: Node3D, names: Array[String]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for name in names:
		var point := item.find_child(name, true, false) as Node3D
		if point == null:
			return []
		out.append(_in_kit(kit, point).origin)
	return out


## `node`'s place in `kit`'s space.
static func _in_kit(kit: Node3D, node: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != kit:
		place = (at as Node3D).transform * place
		at = at.get_parent()
	return place


## The chains' steel (the ladle's, the crane's hook's, the chain hoist's).
static func _chain_steel() -> StandardMaterial3D:
	if _ladle_steel == null:
		_ladle_steel = StandardMaterial3D.new()
		_ladle_steel.albedo_color = Color(0.2, 0.2, 0.22)
		_ladle_steel.metallic = 0.6
		_ladle_steel.roughness = 0.5
	return _ladle_steel


## Tier 2's props, batch B (task 28, No. 7): the crane's hook with its crate on
## its model (tools/models/props/hoist.py: its point CRANE_POINT, its pulley
## block's shackle) - the rope and the hook of boxes hidden, a chain of links from
## the shackle up to the bridge (the kit's 0).
const CRANE_POINT: Array[String] = ["Chain"]
## Batch C (No. 24): the chain hoist's hook (its model's Hook, its origin its top)
## lowered HOIST_DROP under its body, the chain from its body (ChainTop) to it.
const HOIST_DROP := 0.7
const HOIST_POINT: Array[String] = ["ChainTop"]


static func _crane(kit: Node3D) -> void:
	var crate := kit.get_node_or_null(^"Load") as Node3D
	if crate == null:
		return
	var anchors := _points_in(kit, crate, CRANE_POINT)
	if anchors.is_empty():
		return
	for name: String in ["Rope", "Hook"]:
		var part := kit.get_node_or_null(NodePath(name)) as Node3D
		if part != null:
			part.visible = false
	_ladle_chains(kit, anchors, 0.0)


static func _chain_hoist(kit: Node3D) -> void:
	var hoist := kit.get_node_or_null(^"Hoist") as Node3D
	if hoist == null:
		return
	var hook := hoist.find_child("Hook", true, false) as Node3D
	var top := _points_in(kit, hoist, HOIST_POINT)
	if hook == null or top.is_empty():
		return
	var stretch := _in_kit(kit, hook.get_parent() as Node3D).basis.get_scale().y
	hook.position.y -= HOIST_DROP / maxf(stretch, 0.001)
	_ladle_chains(kit, [_in_kit(kit, hook).origin] as Array[Vector3], top[0].y)


## Its chains of links from each of `anchors` straight up to `to_y` (the hoist)
## and `over` it (the ladle's chain paid out as it goes down: hidden up there).
static func _ladle_chains(kit: Node3D, anchors: Array[Vector3], to_y: float, over: float = 0.0) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.085
	ring.rings = 6
	ring.ring_segments = 8
	ring.material = _chain_steel()
	for chain in anchors.size():
		var from := anchors[chain]
		var links := int((to_y + over - from.y) / LINK)
		for step in links + 1:
			var link := MeshInstance3D.new()
			link.name = "Link%d_%d" % [chain, step]
			link.mesh = ring
			link.position = Vector3(from.x, from.y + step * LINK, from.z)
			link.rotation = Vector3(0.0, PI * 0.5 * (step % 2), PI * 0.5)
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kit.add_child(link)
			out.append(link)
	return out


## Task 27, §4: a hatched zone of the floor (`rect`), the workshops'
## yellow-black (T2Materials.stripe, muted; ShaftLook.MARKINGS_GROUP).
static func _hatch_zone(look: Node3D, item: Dictionary, index: int) -> int:
	var rect: Rect2 = item.get("rect", Rect2())
	if not rect.has_area():
		return 0
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = T2Materials.stripe()
	var zone := MeshInstance3D.new()
	zone.name = "HatchZone%d" % index
	zone.mesh = plane
	zone.position = Vector3(rect.get_center().x, 0.005, rect.get_center().y)
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_to_group(ShaftLook.MARKINGS_GROUP)
	look.add_child(zone)
	return 1


## Task 27, §4: a stencilled number or name in the factory's paint
## (T2Materials.stencil) - on the floor (`floor`: flat, its top to the far
## wall, read from the camera's side) or on a wall's face `lift` up, `yaw` its face.
static func _stencil(look: Node3D, item: Dictionary, index: int) -> int:
	var node := T2Materials.stencil(String(item.get("text", "")), float(item.get("height", 0.22)))
	node.name = "Stencil%d" % index
	var at: Vector2 = item.get("at", Vector2.ZERO)
	if bool(item.get("floor", false)):
		node.position = Vector3(at.x, 0.004, at.y)
		node.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	else:
		node.position = Vector3(at.x, float(item.get("lift", 2.2)), at.y)
		node.rotation.y = deg_to_rad(float(item.get("yaw", 0.0)))
	look.add_child(node)
	return 1


static func _wainscot_piece(holder: Node3D, from: Vector2, to: Vector2, material: Material, high: float = WAINSCOT_HEIGHT) -> int:
	var length := from.distance_to(to)
	if length < 0.2:
		return 0
	var along_x := absf(to.x - from.x) > absf(to.y - from.y)
	var box := BoxMesh.new()
	box.size = Vector3(length, high, WAINSCOT_THICK) if along_x else Vector3(WAINSCOT_THICK, high, length)
	box.material = material
	var piece := MeshInstance3D.new()
	piece.name = "Band"
	piece.mesh = box
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := (from + to) * 0.5
	piece.position = Vector3(middle.x, high * 0.5, middle.y)
	holder.add_child(piece)
	return 1


static func _aisle_line(look: Node3D, item: Dictionary, index: int) -> int:
	var from: Vector2 = item["from"]
	var to: Vector2 = item["to"]
	var length := from.distance_to(to)
	if length < 0.1:
		return 0
	var mesh := BoxMesh.new()
	var yellow := bool(item.get("yellow", false))
	mesh.size = Vector3(length, 0.004, float(item.get("width", AISLE_YELLOW_WIDTH if yellow else AISLE_WIDTH)))
	var material := StandardMaterial3D.new()
	material.albedo_color = AISLE_YELLOW if yellow else AISLE_COLOR
	material.roughness = 0.95
	mesh.material = material
	var line := MeshInstance3D.new()
	line.name = "AisleLine%d" % index
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if yellow:
		line.add_to_group(ShaftLook.MARKINGS_GROUP)
	var middle := (from + to) * 0.5
	line.position = Vector3(middle.x, 0.012, middle.y)
	line.rotation.y = -atan2(to.y - from.y, to.x - from.x)
	look.add_child(line)
	return 1


## A cable on the floor (_floor_cable): its thickness, its sides, its steps a span.
const CABLE_RADIUS := 0.028
const CABLE_SIDES := 6
const CABLE_STEPS := 8
const CABLE_COLOR := Color(0.07, 0.07, 0.075)
## A wet patch (_wet): a dark glass that takes the lamps' light.
const WET_COLOR := Color(0.07, 0.08, 0.1, 0.75)
const WET_GLOW := 0.05

## The lamps' colours by their decor's "color" (none: COLOR_LAMP).
const LAMP_COLORS: Dictionary[String, Color] = {
	"cold": RoomLook.COLOR_COLD,
	"warm": Color(1.0, 0.7, 0.42),
	# Rules §8с.4 (task 21): the workshops' amber - colder than the flats' warm
	# (its hue under the allies' ochre of test_qa_colors: 0.08).
	"amber": Color(1.0, 0.74, 0.5),
	"green": Color(0.56, 0.92, 0.6),
}

## A lamp over `at` at `height`: its warm light, no body (task 13, the lead on
## the sheet of the assemblies: from the camera at 55° the shade of a lamp
## 2.6 m up lay right on the thing under it - dark it read as a hole in the
## floor, light as a plate on the thing; no ceiling is in the frame for it to
## hang from). The light alone.
static func _lamp(look: Node3D, item: Dictionary) -> int:
	var at: Vector2 = item["at"]
	var height := float(item.get("height", 2.6))
	var holder := Node3D.new()
	holder.name = String(item.get("name", "Lamp%d" % look.get_child_count()))
	holder.position = Vector3(at.x, height, at.y)
	look.add_child(holder)
	# The vents' net (task 10): a cold lamp ("color": "cold"); the basement (§8з.2):
	# the warm one at the ambulance, the green one over the teacher's desk.
	var tint: Color = LAMP_COLORS.get(String(item.get("color", "")), COLOR_LAMP)
	var light := SpotLight3D.new()
	light.name = "LampLight"
	light.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	light.light_color = tint
	light.light_energy = float(item.get("energy", 7.0))
	light.spot_range = height + 3.0
	light.spot_angle = float(item.get("angle", 50.0))
	light.shadow_enabled = true
	# A soft edge (the basement's lamps: a pool, not a burnt plate).
	light.spot_angle_attenuation = float(item.get("soft", 1.0))
	# Q-34 (R-76): a plain lamp lights the floor and the things, not the figures.
	light.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	holder.add_child(light)
	if bool(item.get("shade", false)):
		holder.add_child(_shade(tint))
	if bool(item.get("bulb", false)):
		# A bulb in its cage on the wall (the basement's cold lamp): seen, not a hole.
		var bulb := MeshInstance3D.new()
		bulb.name = "Bulb"
		var ball := SphereMesh.new()
		ball.radius = 0.08
		ball.height = 0.16
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(tint.r * 2.2, tint.g * 2.2, tint.b * 2.2)
		ball.material = hot
		bulb.mesh = ball
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(bulb)
		var cage := MeshInstance3D.new()
		cage.name = "Cage"
		var box := BoxMesh.new()
		box.size = Vector3(0.24, 0.3, 0.2)
		var wire := StandardMaterial3D.new()
		wire.albedo_color = Color(0.16, 0.16, 0.17)
		wire.metallic = 0.5
		wire.roughness = 0.5
		wire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wire.albedo_color.a = 0.35
		box.material = wire
		cage.mesh = box
		holder.add_child(cage)
	return 1


## A cable lying on the floor (the basement: from the generator to the things it
## feeds), a smooth curve through `points` (x, z), CABLE_RADIUS thick, black rubber.
static func _floor_cable(look: Node3D, item: Dictionary, index: int) -> int:
	var points: PackedVector2Array = item.get("points", PackedVector2Array())
	if points.size() < 2:
		return 0
	var along: Array[Vector3] = []
	for i in points.size() - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, points.size() - 1)]
		for step in CABLE_STEPS:
			var t := float(step) / CABLE_STEPS
			var t2 := t * t
			var t3 := t2 * t
			var at := 0.5 * (2.0 * p1 + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			along.append(Vector3(at.x, CABLE_RADIUS, at.y))
	var last := points[points.size() - 1]
	along.append(Vector3(last.x, CABLE_RADIUS, last.y))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in along.size():
		var ahead := (along[mini(i + 1, along.size() - 1)] - along[maxi(i - 1, 0)]).normalized()
		var side := ahead.cross(Vector3.UP).normalized()
		var up := side.cross(ahead).normalized()
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in CABLE_SIDES:
			var angle := TAU * k / CABLE_SIDES
			var out := side * cos(angle) + up * sin(angle)
			ring.append(along[i] + out * CABLE_RADIUS)
			ring_normals.append(out)
		rings.append(ring)
		normals.append(ring_normals)
	for i in rings.size() - 1:
		for k in CABLE_SIDES:
			var n := (k + 1) % CABLE_SIDES
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, n), Vector2i(i, k), Vector2i(i + 1, n), Vector2i(i, n)]:
				mesh.surface_set_normal(normals[corner.x][corner.y])
				mesh.surface_add_vertex(rings[corner.x][corner.y])
	mesh.surface_end()
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = CABLE_COLOR
	rubber.roughness = 0.45
	var cable := MeshInstance3D.new()
	cable.name = "FloorCable%d" % index
	cable.mesh = mesh
	cable.material_override = rubber
	look.add_child(cable)
	return 1


## A wet patch of the floor that shows the lamps (the basement's puddles by the
## concept): the puddle's shape, glassy, a hair over the floor, with the faint
## light of the lamp over it in it ("glow": a LAMP_COLORS key) - there are no
## reflections in the room's environment to show it.
static func _wet(look: Node3D, item: Dictionary, index: int) -> int:
	var file: String = DECALS["puddle"]
	if not ResourceLoader.exists(FLOOR_DIR + file):
		return 0
	var at: Vector2 = item["at"]
	var size := float(item.get("size", 1.5))
	var glass := StandardMaterial3D.new()
	glass.albedo_texture = load(FLOOR_DIR + file)
	glass.albedo_color = WET_COLOR
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Neutral dark glass: a lamp shows in it as a narrow highlight only (the lead).
	glass.roughness = 0.02
	glass.metallic_specular = 1.0
	var glow: Color = LAMP_COLORS.get(String(item.get("glow", "")), Color.BLACK)
	if glow != Color.BLACK:
		glass.emission_enabled = true
		glass.emission = glow
		glass.emission_energy_multiplier = WET_GLOW
		glass.emission_texture = glass.albedo_texture
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.material = glass
	var wet := MeshInstance3D.new()
	wet.name = "Wet%d" % index
	wet.mesh = plane
	wet.position = Vector3(at.x, 0.006, at.y)
	wet.rotation.y = deg_to_rad(float(item.get("yaw", 0.0)))
	wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(wet)
	return 1


## Task 5: a kit that is no obstacle (Kit.block ZERO: the things of a wall, the
## small things on a floor) at `at`, turned by `yaw` (its front from +Z), `lift`
## off the floor, dressed by its index in the decor.
static func _kit(look: Node3D, item: Dictionary, index: int) -> int:
	var at: Vector2 = item["at"]
	# Rules §8г.1: as large as the knobs say now.
	var kit := Kit.make(String(item["kit"]), hash([String(item["kit"]), index, at]), PropScale.of_kit(String(item["kit"])))
	if kit == null:
		return 0
	kit.name = "Kit%d_%s" % [index, item["kit"]]
	if String(item["kit"]) == "ladle_hoist":
		_ladle(kit)
	elif String(item["kit"]) == "crane_bridge":
		_crane(kit)
	elif String(item["kit"]) == "chain_hoist":
		_chain_hoist(kit)
	if bool(item.get("dark", false)):
		# Task 27, §4: the workshops' amber only of the melt and the screens -
		# a wall thing's light off, its glow kept.
		for light in kit.find_children("*", "OmniLight3D", true, false):
			light.get_parent().remove_child(light)
			light.free()
	kit.position = Vector3(at.x, float(item.get("lift", 0.0)), at.y)
	kit.rotation.y = deg_to_rad(-float(item.get("yaw", 0.0)))
	if kit.position.y < 0.0:
		_lights_off_floor(kit)
		_under_the_cut(kit)
	look.add_child(kit)
	return 1


## A wall kit lowered onto a duct wall's side (§8д.8): a thing of it that would
## stand over the cut (the cables' drop up to a room's ceiling) is left out.
static func _under_the_cut(kit: Node3D) -> void:
	var cut := ObstacleLook.mass_height()
	for node in kit.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item != null and kit.position.y + (item.position.y + item.size.y) * kit.scale.y > cut + 0.001:
			item.visible = false


## Art bible 2.7: the walls' amber never lights the floor. A kit hung lower than
## on a room's wall (on a duct's cut, PlaceRooms.on_duct_cut()) keeps each of its
## lights' reach KIT_FLOOR_CLEAR above the floor.
static func _lights_off_floor(kit: Node3D) -> void:
	for node in kit.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		var from_kit := Transform3D.IDENTITY
		var step: Node = light
		while step != kit and step is Node3D:
			from_kit = (step as Node3D).transform * from_kit
			step = step.get_parent()
		var height := (kit.transform * from_kit).origin.y
		light.omni_range = clampf(height - KIT_FLOOR_CLEAR, 0.0, light.omni_range)


## A bright small light over a thing (the chandelier's glints): the one highlight.
static func _glint(look: Node3D, item: Dictionary) -> int:
	var at: Vector2 = item["at"]
	var light := OmniLight3D.new()
	light.name = "Glint%d" % look.get_child_count()
	light.position = Vector3(at.x, float(item.get("height", 0.9)), at.y)
	light.light_color = COLOR_LAMP
	light.light_energy = float(item.get("energy", 3.0))
	light.omni_range = float(item.get("range", 2.6))
	look.add_child(light)
	return 1


## The city's light from below the edge: dim lights beyond it every CITY_EVERY,
## and the glow of it over the void of the edge, brightest at its far side.
static func _city(look: Node3D, item: Dictionary) -> int:
	var y := float(item.get("y", 0.0))
	var from := float(item.get("from", -10.0))
	var to := float(item.get("to", 10.0))
	if item.has("edge"):
		# Task 5 (the lead after 52a780d: three orange balls read as an
		# interface): the city deep below the edge - many small dim lights,
		# warm and cold white, and a soft glow over them.
		var edge: Rect2 = item["edge"]
		look.add_child(_city_lights(edge))
		if CITY_HAZE_ALPHA > 0.0:
			look.add_child(_city_haze(edge))
	var placed := 0
	var x := from
	var lights := RandomNumberGenerator.new()
	lights.seed = hash([from, to, y])
	while x <= to + 0.001:
		var light := OmniLight3D.new()
		light.name = "CityLight"
		light.position = Vector3(x + lights.randf_range(-2.0, 2.0), -0.4, y)
		light.light_color = COLOR_CITY.lerp(COLOR_CITY_WARM, lights.randf())
		light.light_energy = CITY_ENERGY * lights.randf_range(0.5, 1.4)
		light.omni_range = CITY_REACH
		light.light_specular = 0.1
		look.add_child(light)
		placed += 1
		x += CITY_EVERY
	return placed
