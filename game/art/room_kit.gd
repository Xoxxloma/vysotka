## The room's kit (§1.1 sublayers: the kit of the world): the numbers of a room's look every part of it reads - the
## cold tint, the look's holder, the lamps' render layers, the yellow-black markings, how high an obstacle's look
## stands, the white-black frame of an edge. Names only the arena's frame (its rail colours).
class_name RoomKit
extends RefCounted

## The tint the pictures of the floor and the walls are laid in: cold grey-blue,
## the tone of the world (rules §10.8).
const COLOR_COLD_TINT := Color(0.86, 0.9, 1.0)
## Everything RoomLook.dress() adds hangs under a node of this name in the room's geometry.
const LOOK_NAME := "Look"
## The cut of the tops of the walls: dark, as in the concept; whitewash there
## would draw a light frame round the room.
const COLOR_CUT := Color(0.06, 0.065, 0.08)
## Its height on a wall's top.
const CUT_HEIGHT := 0.03
## Cold white of the lamps: a light, not a signal (art bible, section 2).
const COLOR_COLD := Color(0.82, 0.9, 1.0)
## The plain lamps - these and the places' own (PlaceLook "lamp") - light the floor and the things, not the
## figures (their meshes on Layers.RENDER_CHARACTER alone): a figure stays a dark silhouette on a
## light floor. Every render layer but theirs; the tubes and the moon still light them (their volume).
## Rules §8яе.3: the Host's copies on a layer of their own (Layers.RENDER_COPY) are figures too.
const PLAIN_LAMP_CULL := 0xFFFFF & ~(1 << (Layers.RENDER_CHARACTER - 1)) & ~(1 << (Layers.RENDER_COPY - 1))
## The figures' layers alone: the figures' moon and tubes.
const FIGURES_ONLY := (1 << (Layers.RENDER_CHARACTER - 1)) | (1 << (Layers.RENDER_COPY - 1))
## The yellow-black markings of tier 2's edges, rails and machines (ShaftLook, Conveyor, T2Materials).
const MARK_YELLOW := Color(0.55, 0.47, 0.16)
const MARK_BLACK := Color(0.08, 0.08, 0.09)
## A column of the hall reaches this high (the walls' height).
const PILLAR_HEIGHT := 3.0
## A wall this thick at least is a block of the flats (FlatsLook in a cut, ObstacleLook).
const ROOF_FROM := 3.0
## Never taller than this share of the obstacle's height.
const MAX_HEIGHT_SHARE := 0.9
## A scaffold's standards' tops (ScaffoldLook): the top lift's top rail and a little over it.
const SCAFFOLD_TOP := 3.2
const FLOOR_DIR := "res://art/textures/floor/"
const DECALS: Dictionary[String, String] = {
	"puddle": "puddle_decal.png", "debris": "debris_decal.png",
	# The paper of the rooms (decals with alpha).
	"newspapers": "newspapers_decal.png", "folders": "folders_decal.png",
	# Rules §8ял.9: the machines' shavings - tier 2's floor in order.
	"shavings": "shavings_decal.png",
	# Tier 3's.
	"t3_zone": "t3_zone_decal.png", "t3_tray": "t3_tray_decal.png", "t3_tracks": "t3_tracks_decal.png",
	"t3_stamps": "t3_stamps_decal.png", "t3_forms": "t3_forms_decal.png", "t3_coolant": "t3_coolant_decal.png",
}
## The workshops' tall windows - their size, sill and darker glass.
const WINDOW_TALL := Vector2(1.3, 2.2)
## A way in's leaf by its kind (EntryPoint; DoorLook draws a neighbour's way on as its way in) and its frame.
const ENTRY_MODELS: Dictionary[StringName, String] = {RoomLayout.ENTRY_DOOR: "door_iron_worn", RoomLayout.ENTRY_FRONT: "door_iron_wrecked"}
const ENTRY_FRAME := Color(0.3, 0.32, 0.36)
const ENTRY_SHOP_FRAME := 0.12
## The workshop's door (metres; the door's own frame: +Z into the room).
const SHOP_FRAME := 0.14
const SHOP_TRANSOM := 0.24
const SHOP_BAR := 0.07


## A frame of white and black stripes round a rectangle of `size` (the shaft's
## edge, rules §2.19), its bars `bar` wide and `depth` thick, in the node's XY
## plane, centred on it.
static func striped_frame(size: Vector2, bar: float, depth: float) -> Node3D:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = ArenaFrame.COLOR_RAIL_WHITE
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = ArenaFrame.COLOR_RAIL_BLACK
	var frame := Node3D.new()
	var outer := size + Vector2(bar, bar) * 2.0
	# Top and bottom run the whole width; the sides fill between them.
	var sides := [
		[Vector2(0.0, (outer.y - bar) * 0.5), outer.x, true],
		[Vector2(0.0, -(outer.y - bar) * 0.5), outer.x, true],
		[Vector2(-(outer.x - bar) * 0.5, 0.0), size.y, false],
		[Vector2((outer.x - bar) * 0.5, 0.0), size.y, false],
	]
	for side: Array in sides:
		var centre: Vector2 = side[0]
		var length: float = side[1]
		var along_x: bool = side[2]
		var count := maxi(roundi(length / (ArenaFrame.RAIL_STRIPE * 0.5)), 1)
		var piece_length := length / count
		for i in count:
			var stripe := BoxMesh.new()
			stripe.size = Vector3(piece_length if along_x else bar, bar if along_x else piece_length, depth)
			stripe.material = white if i % 2 == 0 else black
			var piece := MeshInstance3D.new()
			piece.mesh = stripe
			var offset := -length * 0.5 + (float(i) + 0.5) * piece_length
			piece.position = Vector3(centre.x + (offset if along_x else 0.0), centre.y + (0.0 if along_x else offset), 0.0)
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frame.add_child(piece)
	return frame


## A decal of the floor (DECALS) in `look`: item {at, size, kind, yaw}; 1, or 0 with no picture.
static func decal(look: Node3D, item: Dictionary) -> int:
	var kind: String = item.get("kind", "")
	var file: String = DECALS.get(kind, "")
	if file == "" or not ResourceLoader.exists(FLOOR_DIR + file):
		return 0
	var at: Vector2 = item["at"]
	var size: float = item.get("size", 1.5)
	var made := Decal.new()
	made.name = "Decal%d" % look.get_child_count()
	made.texture_albedo = load(FLOOR_DIR + file)
	made.size = Vector3(size, 0.6, size)
	made.position = Vector3(at.x, 0.2, at.y)
	var yaw: float = item.get("yaw", 0.0)
	made.rotation.y = deg_to_rad(yaw)
	made.modulate = RoomKit.COLOR_COLD_TINT
	# The floor's layer only: never on a character (CharacterVisual.CHARACTER_LAYER).
	made.cull_mask = 1
	look.add_child(made)
	return 1
