## The Conductor's stage's own look (docs/levels/tier4.md §1.19; its layout PalaceRooms.make_stage): the podium's flat
## round, the line down the middle, the holographic backdrop on the far wall, the footlights along the near one and the
## recorded hall beyond them, the chandeliers' light. All drawn, no body of its own; no red (the fight's alone).
extends OwnLook

const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const CHANDELIER_LOOK := preload("res://rooms/palace/chandelier_look.gd")
## The podium and the line lie under every telegraph (Telegraph.FLOOR_Y).
const PODIUM_TOP := 0.02
const RIM := 0.1
const LINE_WIDTH := 0.14
const LINE_Y := 0.012
const COLOR_PODIUM := Color(0.62, 0.62, 0.61)
const COLOR_LINE := Color(0.6, 0.6, 0.58)
## The backdrop: this far off the wall, its colour (the palace's cold white, dim), its arches this wide.
const BACKDROP_OFF := 0.06
const BACKDROP_ALPHA := 0.4
const ARCH := 3.0
const BACKDROP_PIXELS := Vector2i(1024, 128)
## The footlights: a trough this deep and high along the near wall, a lamp every so many metres.
const TROUGH := Vector2(0.24, 0.22)
const LAMP_EVERY := 1.0
const LAMP_RADIUS := 0.07
## The hall beyond the near wall: its first row this far behind it, its rows; its light on the podium.
const HALL_BEHIND := 0.9
const HALL_ROWS := 2
const SPOT_HIGH := 7.0
const SPOT_ENERGY := 5.0

static var _backdrop: StandardMaterial3D


func build(layout: RoomLayout, _geometry: Node3D) -> void:
	var half := layout.size * 0.5
	_podium()
	_line(half)
	_wall_picture(layout.size.x, -half.y + BACKDROP_OFF)
	_footlights(half)
	_hall(half)
	for at: Vector2 in PalaceRooms.BOSS_STAGE_CHANDELIERS:
		var chandelier := CHANDELIER_LOOK.new()
		chandelier.name = "Chandelier%d" % get_child_count()
		chandelier.position = Vector3(at.x, 0.0, at.y)
		add_child(chandelier)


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
	spot.position = at + Vector3(0.0, SPOT_HIGH, 1.5)
	add_child(spot)
	spot.look_at_from_position(spot.position, at, Vector3.FORWARD)


## The line down the middle: what half of the stage is free of a wave is read by it.
func _line(half: Vector2) -> void:
	add_child(STAND_INS.box("MiddleLine", Vector3(LINE_WIDTH, LINE_Y, half.y * 2.0), Vector3(PalaceRooms.PODIUM.x, LINE_Y * 0.5, 0.0), COLOR_LINE))


func _wall_picture(width: float, z: float) -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(width, ArenaFrame.WALL_HEIGHT)
	plane.material = backdrop()
	var mesh := MeshInstance3D.new()
	mesh.name = "Backdrop"
	mesh.mesh = plane
	mesh.position = Vector3(0.0, ArenaFrame.WALL_HEIGHT * 0.5, z)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## The backdrop's picture: a colonnade of light - arches brighter at their feet; made once.
static func backdrop() -> StandardMaterial3D:
	if _backdrop == null:
		var image := Image.create(BACKDROP_PIXELS.x, BACKDROP_PIXELS.y, false, Image.FORMAT_RGBA8)
		var across := PalaceRooms.BOSS_STAGE_SIZE.x / ARCH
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


## The recorded hall behind the footlights, facing the stage.
func _hall(half: Vector2) -> void:
	var hall := HoloAudience.new()
	hall.name = "Hall"
	hall.rows = HALL_ROWS
	hall.seats = floori(half.x * 2.0 / HoloAudience.SEAT_STEP) - 1
	hall.seed = hash(name)
	hall.position = Vector3(0.0, 0.0, half.y + ArenaFrame.WALL_THICKNESS + HALL_BEHIND)
	hall.rotation.y = PI
	add_child(hall)
