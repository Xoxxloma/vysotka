## The look of tier 4's places (Palace.on; docs/levels/tier4.md §1.0): burgundy silk walls over a graphite dado,
## a muted gilt rail (saturation under 0.53: the three's gold untouched); relight: a chandelier's cold spot in each
## centre lamp's place, no other round pool (§1.0). Layout: rooms/palace/palace_dress.gd. The dress of tier 4's places
## (TierDress: its walls, the flats' cut its salons, its doors, its hazards, its light). No class_name: TierDef.PALACE_DRESS.
extends TierDress

const CHANDELIER_LOOK := preload("res://rooms/palace/chandelier_look.gd")
const DOOR_BEYOND := preload("res://art/door_beyond.gd")
const DOUBLE_DOOR := preload("res://art/double_door_look.gd")
## tier4.md §1.0: burgundy - the first window (hue 0.94-0.955, saturation 0.40-0.55,
## brightness up to 0.30): wine with a chill, far from the red of danger (0.005).
const SILK_HUE := 0.947
const SILK_SAT := 0.46
const SILK_VALUE := 0.28
## Its damask: vertical bands a little lighter and darker, this much either way.
const SILK_BANDS := 0.05
const SILK_TILE := 1.2
## Muted gilt (tier4.md §1.0: hue 0.10-0.13, saturation 0.30-0.53, brightness up to 0.55).
const GILT := Color(0.5, 0.42, 0.275)
## The dado's dark graphite marble and its veins.
const DADO := Color(0.16, 0.16, 0.17)
const DADO_VEIN := Color(0.3, 0.3, 0.31)
const CHANDELIER_NAME := "PalaceChandelier%d"
## The palace's light: cold neutral white (§1.0: saturation up to 0.05, blue over green
## up to 0.03).
const COLOR_COLD := Color(0.96, 0.96, 0.95)
## The sconces: one every this along a wall, this clear of a doorway, a way in, a window
## and the shaft; their light this high and this far out of the wall, this strong and
## this short (under its height: the floor untouched).
const SCONCE := "palace_sconce"
const SCONCE_EVERY := 4.0
const SCONCE_CLEAR := 0.6
const SCONCE_HIGH := 2.0
const SCONCE_OUT := 0.3
const SCONCE_ENERGY := 1.6
const SCONCE_RANGE := 1.85
## Its ways on (palace_dress.gd), the lamp of the passage beyond them.
const PALACE_DOOR := Palace.DRESS.DOOR
const PASSAGE_ENERGY := 1.6
## § 3 № 58: the staff's door its enemies come in by, a grey leaf in the hall's panelling. Its model has a splinter
## under its plinth: that much of its height is under the floor, 2.4 m over it.
const SERVICE_DOOR := "palace_service_door"
const SERVICE_DOOR_SIZE := Vector3(1.9, 2.65, 0.2)
const SERVICE_DOOR_SUNK := 0.25
## tier4.md §1.0: the flats' cut its salons - its kits, its dark parquet, its silk walls, a cold white lamp.
const CUT_THEME := &"salon"
const CUT_KITS: Array = [["palace_sofa", "palace_holo_fireplace", "palace_display_case"], ["palace_console_table", "palace_banquette"]]
const CUT_FLOOR := "palace_parquet"
## Its hazards' looks (palace_hazards.gd).
const HAZARDS := preload("res://rooms/palace/palace_hazards.gd")
## Its grand lift: dark marble, its gilt, mirrors.
const LIFT := preload("res://art/palace_lift.gd")

static var _silk: StandardMaterial3D
static var _dado: StandardMaterial3D
static var _gilt: StandardMaterial3D

var _lift: LiftLook = LIFT.new(gilt())


## The burgundy silk of the walls: matte, its bands of a damask; made once.
static func silk() -> StandardMaterial3D:
	if _silk == null:
		var image := Image.create(64, 4, false, Image.FORMAT_RGB8)
		var base := Color.from_hsv(SILK_HUE, SILK_SAT, SILK_VALUE)
		for x in 64:
			# A wide band, a narrow one, a gap: the repeat of a damask's stripe.
			var t := float(x) / 64.0
			var band := 1.0 + SILK_BANDS * (cos(t * TAU) * 0.7 + cos(t * TAU * 4.0) * 0.3)
			for y in 4:
				image.set_pixel(x, y, Color(base.r * band, base.g * band, base.b * band))
		image.generate_mipmaps()
		_silk = StandardMaterial3D.new()
		_silk.albedo_texture = ImageTexture.create_from_image(image)
		_silk.roughness = 1.0
		_silk.metallic_specular = 0.1
		_silk.uv1_triplanar = true
		_silk.uv1_world_triplanar = true
		_silk.uv1_scale = Vector3.ONE / SILK_TILE
	return _silk


## The dado: dark graphite marble with dull veins.
static func dado() -> StandardMaterial3D:
	if _dado == null:
		_dado = ClassicHall.stone(DADO, DADO_VEIN, 0.45, 1.2)
	return _dado


## Muted gilt: a little metal, no glow.
static func gilt() -> StandardMaterial3D:
	if _gilt == null:
		_gilt = StandardMaterial3D.new()
		_gilt.albedo_color = GILT
		_gilt.metallic = 0.55
		_gilt.roughness = 0.5
	return _gilt


## The palace's light in `look` (RoomLook.dress, after the house's lamps): the centre
## lamps their light alone, cold white (a chandelier's wide light over the hall), their
## bulbs out, a chandelier's spot in each of their places; sconces on its walls.
static func relight(look: Node3D, layout: RoomLayout) -> void:
	for node in look.get_children():
		if node.name.begins_with("CentreBulb"):
			look.remove_child(node)
			node.queue_free()
		elif node.name.begins_with("CentreLamp"):
			(node as Light3D).light_color = COLOR_COLD
	if not Palace.DRESS.on_form(layout):
		return
	var index := 0
	for at in RoomLook.lamp_spots(layout):
		var holder := Node3D.new()
		holder.name = CHANDELIER_NAME % index
		holder.position = Vector3(at.x, 0.0, at.y)
		look.add_child(holder)
		var chandelier := CHANDELIER_LOOK.new()
		chandelier.name = "Look"
		holder.add_child(chandelier)
		index += 1
	sconces(look, layout)


## The sconces (palace_sconce) on `layout`'s far and side walls every SCONCE_EVERY, off
## its doorways, ways in and windows; each its small cold light on the wall's silk,
## too short to reach the floor (no pool of light there but the chandeliers').
static func sconces(look: Node3D, layout: RoomLayout) -> int:
	var half := layout.size * 0.5
	var openings := PlaceKit.doorways(layout)
	var windows := ClassicHall.windows_of(layout)
	var placed := 0
	# [wall, its middle, along it, the way into the room]
	for side: Array in [["north", Vector2(0.0, -half.y), Vector2.RIGHT, Vector2.DOWN],
			["west", Vector2(-half.x, 0.0), Vector2.DOWN, Vector2.RIGHT], ["east", Vector2(half.x, 0.0), Vector2.DOWN, Vector2.LEFT]]:
		var middle: Vector2 = side[1]
		var along: Vector2 = side[2]
		var inward: Vector2 = side[3]
		var length := layout.size.x if side[0] == "north" else layout.size.y
		var count := maxi(floori(length / SCONCE_EVERY), 1)
		for k in count:
			var offset := -length * 0.5 + length * (float(k) + 0.5) / count
			var at := middle + along * offset
			if not _sconce_fits(layout, at, offset, openings, windows.get(side[0], [])):
				continue
			placed += PlaceLook.dress_kit(look, {"kit": SCONCE, "at": at, "yaw": -rad_to_deg(atan2(inward.x, inward.y))}, 9000 + placed)
			var lamp := OmniLight3D.new()
			lamp.name = "SconceLight%d" % placed
			lamp.light_color = COLOR_COLD
			lamp.light_energy = SCONCE_ENERGY
			lamp.omni_range = SCONCE_RANGE
			lamp.light_specular = 0.0
			lamp.shadow_enabled = false
			lamp.light_cull_mask = RoomKit.PLAIN_LAMP_CULL
			var spot := at + inward * SCONCE_OUT
			lamp.position = Vector3(spot.x, SCONCE_HIGH, spot.y)
			look.add_child(lamp)
	return placed


static func _sconce_fits(layout: RoomLayout, at: Vector2, offset: float, openings: Array[AABB], windows: Array) -> bool:
	for box: AABB in openings:
		if box.grow(SCONCE_CLEAR).has_point(Vector3(at.x, 1.0, at.y)):
			return false
	for way in layout.entry_points:
		if way.distance_to(at) < Door.WIDTH * 0.5 + SCONCE_CLEAR:
			return false
	for window: float in windows:
		if absf(window - offset) < ClassicPlan.WINDOW.x * 0.5 + SCONCE_CLEAR:
			return false
	return layout.shaft.grow(SCONCE_CLEAR).has_point(at) == false


# --- its dress (TierDress) ---------------------------------------------------

## Its walls silk, its frieze white marble, its rail gilt.
func hall_paint(part: HallPart) -> StandardMaterial3D:
	match part:
		HallPart.WALL:
			return silk()
		HallPart.DADO:
			return dado()
		HallPart.FRIEZE:
			return ClassicHall.marble()
		HallPart.RAIL:
			return gilt()
	return null


## An empty marble foyer, its crystal ringing.
func ambience() -> StringName:
	return &"amb_palace_loop"


func cut_theme() -> StringName:
	return CUT_THEME


func cut_kits() -> Array:
	return CUT_KITS


func cut_floor() -> String:
	return CUT_FLOOR


## The cold white of the offices' lamps (Offices.LAMP_COLOR).
func cut_lamp(_own: Color) -> Color:
	return PlaceLook.LAMP_COLORS[Offices.LAMP_COLOR]


func lift_look() -> LiftLook:
	return _lift


func light(look: Node3D, _geometry: Node3D, layout: RoomLayout) -> void:
	relight(look, layout)


## Past it one more of its halls wherever it leads: a burgundy runner on dark marble, its silk over the
## dado, its gilt rail, its cold light.
func dress_exit_door(door: Door) -> bool:
	var passage := DOOR_BEYOND.Passage.new(dado(), silk(), dado(), silk(), gilt(), ClassicHall.DADO_HIGH, COLOR_COLD, PASSAGE_ENERGY)
	return DOUBLE_DOOR.hang_on(door, PALACE_DOOR, Palace.DRESS.DOOR_SIZE, passage)


## No worn iron in it.
func clean_ways_in() -> bool:
	return true


func takes_chutes() -> bool:
	return false


func way_door() -> WayDoor:
	return WayDoor.new(SERVICE_DOOR, SERVICE_DOOR_SIZE, SERVICE_DOOR_SUNK)


func hazard_model(kind: StringName) -> String:
	return HAZARDS.model_of(kind)


func hazard_look(model: String) -> Array:
	return HAZARDS.look_of(model)


func hazard_stand_in(model: String, size: Vector3) -> Node3D:
	return HAZARDS.stand_in(model, size)


## The fireworks crate's stencil on its front.
func dress_hazard(hazard: Node3D) -> void:
	var target := hazard as EnvTarget
	if target != null and target.model_override == HAZARDS.CRATE:
		HAZARDS.stencil(target)


## A chute hatch in a marble floor is foreign to it (tier4.md §1.0).
func takes_hatches() -> bool:
	return false


## As tier 2's (tier4.md §1.0).
func clean_drops() -> bool:
	return true
