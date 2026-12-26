## The Conductor's stage's own look (docs/levels/tier4.md §1.19; its layout PalaceRooms.make_stage): a theatre's - the
## portal with its curtain and the stage behind it (stage_portal.gd), boxes in the side walls, boards, the podium, the
## footlights and the hall beyond them, the big chandelier. No body of its own; no red (the fight's alone).
## The fight calls: curtain, rings, spotlight, chandelier, clap.
extends OwnLook

const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const CHANDELIER_LOOK := preload("res://rooms/palace/chandelier_look.gd")
const ROOMS := preload("res://rooms/boss_stage_rooms.gd")
const ALCOVES := preload("res://art/wall_alcoves.gd")
const PORTAL := preload("res://art/stage_portal.gd")
const AUDITORIUM := preload("res://art/auditorium_look.gd")
const RINGS := preload("res://art/sound_rings.gd")
const DARK := preload("res://art/stage_dark.gd")
## The boards, the podium and the line lie under every telegraph (Telegraph.FLOOR_Y).
const BOARDS_Y := 0.011
const PODIUM_TOP := 0.024
const RIM := 0.1
const LINE_WIDTH := 0.14
const LINE_Y := 0.015
const COLOR_PODIUM := Color(0.62, 0.62, 0.61)
const COLOR_LINE := Color(0.6, 0.6, 0.58)
## The colonnade's picture (the palace's cold white, dim), its arches this wide.
const BACKDROP_ALPHA := 0.4
const ARCH := 2.0
const BACKDROP_PIXELS := Vector2i(1024, 128)
## The footlights: a trough this deep and high along the near wall, a lamp every so many metres.
const TROUGH := Vector2(0.24, 0.22)
const LAMP_EVERY := 1.0
const LAMP_RADIUS := 0.07
## The hall beyond the near wall: its front row this far behind the wall's face, its floor this far down.
const HALL_BEHIND := 0.6
const HALL_DOWN := 0.35
const HALL_ROWS := 2
const PIT_HIGH := ArenaFrame.NEAR_WALL_VISUAL_HEIGHT + 0.02
const SPOT_HIGH := 7.0
const SPOT_ENERGY := 5.0
## The big chandelier: over the stage's middle, this much larger than the palace's own.
const CHANDELIER_AT := Vector3(0.0, 0.0, 1.2)
const CHANDELIER_SIZE := 1.8
## So much larger, its pattern would lie over the telegraphs: it stands this much lower (m).
const CHANDELIER_SUNK := 0.02

static var _backdrop: StandardMaterial3D

var portal: PORTAL
var sound: RINGS
var dark: DARK

## The chandelier that hangs, its fall's seconds left and all of them; the one that lies.
var _hanging: CHANDELIER_LOOK
var _lying: CHANDELIER_LOOK
var _fall_left: float = 0.0
var _fall_total: float = 0.0


func build(layout: RoomLayout, geometry: Node3D) -> void:
	var half := layout.size * 0.5
	_boards(layout.size)
	_podium()
	_line(half)
	var rooms: Array[Rect2] = [ROOMS.portal(layout)]
	for box in ROOMS.boxes(layout):
		rooms.append(box["room"])
	for inward: Vector2 in ALCOVES.WALLS:
		ALCOVES.open(self, geometry, layout, inward, rooms)
	_portal(layout)
	for box in ROOMS.boxes(layout):
		AUDITORIUM.box(self, box["at"], box["inward"], ROOMS.BOX_WIDE, box["seats"], hash([name, box["at"]]))
	_footlights(half)
	_hall(half)
	_hanging = _chandelier(CHANDELIER_AT)
	dark = DARK.new()
	dark.name = "Dark"
	dark.light_color = STAND_INS.COLOR_COLD
	dark.room = geometry
	dark.picture = portal.picture
	add_child(dark)


# --- the fight's calls -----------------------------------------------------------

## The curtain drawn aside, or drawn together.
func curtain(open: bool) -> void:
	portal.draw(open)


## Rings of sound round his podium: one a section that plays.
func rings(count: int) -> void:
	sound.set_count(count)


## The last stage: the hall dark, one spotlight on `follow` (none - on the stage's middle).
func spotlight(on: bool, follow: Node3D = null) -> void:
	dark.fall(on, follow)
	# Its wide spot on the boards goes with the rest: it lights up again to fall.
	_hanging.visible = not on or _fall_left > 0.0


## The big chandelier comes down on `at` in `seconds` and lies there; the one that lay there before is gone with it.
func chandelier(at: Vector3, seconds: float) -> void:
	_hanging.position = Vector3(at.x, -CHANDELIER_SUNK, at.z)
	_hanging.visible = true
	_fall_total = maxf(seconds, 0.01)
	_fall_left = _fall_total


## The hall and the boxes clap.
func clap() -> void:
	HoloAudience.clap_all(get_tree())


# --- as it goes ------------------------------------------------------------------

func _process(delta: float) -> void:
	if _fall_left <= 0.0:
		return
	_fall_left -= delta * WorldTime.of(self)
	if _fall_left > 0.0:
		_hanging.warn(_fall_left, _fall_total)
		return
	_hanging.fall()
	if _lying != null:
		_lying.queue_free()
	_lying = _hanging
	_hanging = _chandelier(CHANDELIER_AT)
	_hanging.visible = false


# --- its parts --------------------------------------------------------------------

## The stage's boards over the hall's marble.
func _boards(size: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var boards := MeshInstance3D.new()
	boards.name = "Boards"
	boards.mesh = plane
	boards.material_override = AUDITORIUM.stage_boards()
	boards.position.y = BOARDS_Y
	boards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boards)


func _portal(layout: RoomLayout) -> void:
	var rect := ROOMS.portal(layout)
	portal = PORTAL.new()
	portal.name = "Portal"
	portal.wide = rect.size.x
	portal.deep = rect.size.y
	portal.backdrop = backdrop()
	portal.beside = layout.size.x * 0.5 + ArenaFrame.WALL_THICKNESS - portal.wide * 0.5
	portal.position = Vector3(rect.get_center().x, 0.0, rect.end.y)
	add_child(portal)


func _chandelier(at: Vector3) -> CHANDELIER_LOOK:
	var made := CHANDELIER_LOOK.new()
	made.name = "BigChandelier%d" % get_child_count()
	made.position = at + Vector3.DOWN * CHANDELIER_SUNK
	made.scale = Vector3.ONE * CHANDELIER_SIZE
	add_child(made)
	return made


## A pale marble round in a rim of muted gilt, a cold spot of its own on it.
func _podium() -> void:
	var at := Vector3(PalaceRooms.PODIUM.x, 0.0, PalaceRooms.PODIUM.y)
	for part: Array in [
		["PodiumRim", PalaceRooms.PODIUM_RADIUS, PODIUM_TOP * 0.8, STAND_INS.COLOR_GILT],
		["Podium", PalaceRooms.PODIUM_RADIUS - RIM, PODIUM_TOP, COLOR_PODIUM],
	]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[1]
		disc.bottom_radius = disc.top_radius
		disc.height = part[2]
		disc.material = STAND_INS.material(part[3] as Color)
		var mesh := MeshInstance3D.new()
		mesh.name = str(part[0])
		mesh.mesh = disc
		mesh.position = at + Vector3(0.0, disc.height * 0.5, 0.0)
		add_child(mesh)
	var spot := SpotLight3D.new()
	spot.name = "PodiumSpot"
	spot.light_color = STAND_INS.COLOR_COLD
	spot.light_energy = SPOT_ENERGY
	spot.spot_range = SPOT_HIGH + 2.0
	spot.spot_angle = 22.0
	spot.shadow_enabled = false
	add_child(spot)
	spot.look_at_from_position(at + Vector3(0.0, SPOT_HIGH, 1.5), at, Vector3.FORWARD)
	sound = RINGS.new()
	sound.name = "Rings"
	sound.position = at
	add_child(sound)


## The line from the podium down the middle: what half of the stage is free of a wave is read by it.
func _line(half: Vector2) -> void:
	var long := half.y - PalaceRooms.PODIUM.y
	add_child(STAND_INS.box("MiddleLine", Vector3(LINE_WIDTH, LINE_Y, long), Vector3(PalaceRooms.PODIUM.x, LINE_Y * 0.5, half.y - long * 0.5), COLOR_LINE))


## The backdrop's picture: a colonnade of light - arches brighter at their feet; made once.
static func backdrop() -> StandardMaterial3D:
	if _backdrop == null:
		var image := Image.create(BACKDROP_PIXELS.x, BACKDROP_PIXELS.y, false, Image.FORMAT_RGBA8)
		var across := ROOMS.PORTAL_WIDE / ARCH
		for x in BACKDROP_PIXELS.x:
			var u := fposmod(float(x) / BACKDROP_PIXELS.x * across, 1.0) * 2.0 - 1.0
			for y in BACKDROP_PIXELS.y:
				var v := 1.0 - float(y) / BACKDROP_PIXELS.y
				var top := 0.55 + 0.3 * sqrt(maxf(1.0 - pow(u / 0.8, 2.0), 0.0))
				var inside := absf(u) < 0.8 and v < top
				var glow := lerpf(0.85, 0.25, v / top) if inside else (0.5 if absf(u) > 0.9 or v > 0.93 else 0.12)
				image.set_pixel(x, y, Color(STAND_INS.COLOR_COLD, glow * BACKDROP_ALPHA))
		image.generate_mipmaps()
		_backdrop = StandardMaterial3D.new()
		_backdrop.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_backdrop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_backdrop.albedo_texture = ImageTexture.create_from_image(image)
	return _backdrop


## The trough flush with the near wall (nearer to it than the hero's body can come) and its amber lamps.
func _footlights(half: Vector2) -> void:
	var z := half.y - TROUGH.x * 0.5
	add_child(STAND_INS.box("Footlights", Vector3(half.x * 2.0, TROUGH.y, TROUGH.x), Vector3(0.0, TROUGH.y * 0.5, z), STAND_INS.COLOR_WOOD))
	var lamp := SphereMesh.new()
	lamp.radius = LAMP_RADIUS
	lamp.height = LAMP_RADIUS * 2.0
	lamp.material = STAND_INS.glow(STAND_INS.COLOR_AMBER)
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	lamps.mesh = lamp
	var count := floori(half.x * 2.0 / LAMP_EVERY)
	lamps.instance_count = count
	for index in count:
		lamps.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3((float(index) + 0.5) * LAMP_EVERY - half.x, TROUGH.y, z)))
	var row := MultiMeshInstance3D.new()
	row.name = "Lamps"
	row.multimesh = lamps
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)


## The recorded hall behind the footlights, facing the stage, the wall's curb between them dark.
func _hall(half: Vector2) -> void:
	add_child(STAND_INS.box("Pit", Vector3(half.x * 2.0, PIT_HIGH, ArenaFrame.WALL_THICKNESS), Vector3(0.0, PIT_HIGH * 0.5, half.y + ArenaFrame.WALL_THICKNESS * 0.5), PORTAL.COLOR_DARK))
	var hall := HoloAudience.new()
	hall.name = "Hall"
	hall.rows = HALL_ROWS
	hall.seats = floori(half.x * 2.0 / HoloAudience.SEAT_STEP) - 1
	hall.seed = hash(name)
	hall.position = Vector3(0.0, -HALL_DOWN, half.y + HALL_BEHIND)
	hall.rotation.y = PI
	add_child(hall)
