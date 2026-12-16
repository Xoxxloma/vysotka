## Rules §8яе.1 (the author's plan 26, step 11; D-078): «Студия» - the Host's
## arena, a hall about 20 x 14 m of the house's TV studio, out of primitives (no
## art made for it). In the north the stage behind the ramp: a low barrier with
## glass from wall to wall (an obstacle of the world, Layers.WORLD - not the rail:
## the dash and a knock go over a rail, the hero would be up at the Host and a
## flung copy stuck on the stage); the Host on the stage. Along the side walls the
## stands - the tenants' dark silhouettes, no fight; over the stage the news board
## and «АПЛОДИСМЕНТЫ». Two TV cameras by the walls, no more cover. The middle open
## (12 x 8 m at least); between things and walls flush (under 0.5 m) or a way
## (1.6 m and more) - the soak bot's. The three broadcast antennas' spots
## (ANTENNAS) kept clear (§8яе.5, slice C). No doors: the arena ends with the Host.
class_name StudioRoom
extends RefCounted

const ID := &"studio"
const SIZE := Vector2(20.0, 14.0)
## The hero comes in at the south.
const SPAWN := Vector2(0.0, 5.0)
## The stage (room XZ): behind the ramp, the Host on it (HOST).
const STAGE := Rect2(-10.0, -7.0, 20.0, 2.0)
## The ramp: its barrier from wall to wall in front of the stage (an obstacle).
const RAMP := Rect2(-10.0, -5.0, 20.0, 0.4)
## The barrier's look: low, its glass over it.
const RAMP_HEIGHT := 0.9
const GLASS_HEIGHT := 0.9
const HOST := Vector2(0.0, -6.0)
## The stands along the side walls (obstacles, flush with the walls).
const STANDS: Array[Rect2] = [Rect2(-10.0, -3.6, 1.4, 7.0), Rect2(8.6, -3.6, 1.4, 7.0)]
## Rules §8яэ.2 (task 71): as tier 3's boss's stub (open_exit) the east stand
## shorter and a door in the east wall past it - the way on to the roof's stairs.
const EXIT_STAND := Rect2(8.6, -3.6, 1.4, 4.2)
const EXIT_DOOR := Vector2(10.0, 2.1)
## The two TV cameras by the walls (the south corners' sides, flush).
const CAMERAS: Array[Rect2] = [Rect2(-10.0, 4.8, 0.9, 0.9), Rect2(9.1, 4.8, 0.9, 0.9)]
## §8яе.5 (slice C): the broadcast antennas' spots, kept clear.
const ANTENNAS: Array[Vector2] = [Vector2(-5.5, -2.0), Vector2(5.5, -2.0), Vector2(0.0, 2.5)]
## Where a copy comes in: the stage's two ends, down off it (§8яе.2).
const COPY_SPOTS: Array[Vector2] = [Vector2(-6.5, -3.4), Vector2(6.5, -3.4)]
## The room's one enemy spawn: on the floor before the ramp (the wave director stands the
## Host there, the director puts him on his stage at once; QA's room audit: a spawn
## inside the stage's block).
const ENEMY_SPAWNS: Array[Vector2] = [Vector2(0.0, -3.8)]
## The boards over the stage: the news (LED_T3_*, up to ~51 signs: long enough to
## stand whole, never run - the scriptwriter's 2.5 signs a second) and the applause.
const NEWS_AT := Vector3(-2.5, 3.4, -6.9)
const NEWS_LENGTH := 8.0
const APPLAUSE_AT := Vector3(5.6, 3.4, -6.9)
const APPLAUSE_LENGTH := 2.6
## The tenants on the stands: rows of dark silhouettes.
const SILHOUETTE_ROWS := 2
const SILHOUETTE_STEP := 0.9
const COLOR_STAGE := Color(0.13, 0.13, 0.16)
const COLOR_RAMP := Color(0.2, 0.2, 0.23)
const COLOR_GLASS := Color(0.7, 0.8, 0.86, 0.18)
const COLOR_STAND := Color(0.16, 0.15, 0.17)
const COLOR_TENANT := Color(0.06, 0.06, 0.07)
const COLOR_CAMERA := Color(0.22, 0.22, 0.25)
## Its nodes (StudioRoom.build), found by these names.
const STAGE_NODE := "StudioStage"
const NEWS_NODE := "StudioNews"
const APPLAUSE_NODE := "StudioApplause"


static func make() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = SIZE
	layout.player_spawn = SPAWN
	layout.enemy_spawns = PackedVector2Array(ENEMY_SPAWNS)
	layout.calm_floor = true
	layout.neon = false
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.themes.assign([])
	var obstacles: Array[Rect2] = [STAGE, RAMP]
	obstacles.append_array(STANDS)
	obstacles.append_array(CAMERAS)
	layout.obstacles = obstacles
	layout.doors = PackedVector2Array()
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [] as Array[Dictionary]
	return layout


## Rules §8яэ.2: the studio as tier 3's boss's stub - its east stand shorter
## (EXIT_STAND) and its door (EXIT_DOOR) in the east wall; F1's arena has none.
static func open_exit(layout: RoomLayout) -> void:
	var obstacles: Array[Rect2] = []
	for rect in layout.obstacles:
		obstacles.append(EXIT_STAND if rect == STANDS[1] else rect)
	layout.obstacles = obstacles
	layout.doors = PackedVector2Array([EXIT_DOOR])


## The stands as `layout` has them (open_exit's shorter east one).
static func stands_of(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = STANDS.duplicate()
	if layout != null and layout.obstacles.has(EXIT_STAND):
		out[1] = EXIT_STAND
	return out


## The studio's own nodes (Arena.build, under its geometry): the stage's floor
## and its ramp with the glass, the stands with their tenants, the cameras, the
## boards. Built in the grey too (the tests see them).
static func build(geometry: Node3D) -> void:
	var stage := Node3D.new()
	stage.name = STAGE_NODE
	geometry.add_child(stage)
	_box(stage, "Floor", Vector3(STAGE.get_center().x, 0.15, STAGE.get_center().y), Vector3(STAGE.size.x, 0.3, STAGE.size.y), COLOR_STAGE)
	_box(stage, "Ramp", Vector3(RAMP.get_center().x, RAMP_HEIGHT * 0.5, RAMP.get_center().y), Vector3(RAMP.size.x, RAMP_HEIGHT, RAMP.size.y), COLOR_RAMP)
	var glass := _box(stage, "Glass", Vector3(RAMP.get_center().x, RAMP_HEIGHT + GLASS_HEIGHT * 0.5, RAMP.get_center().y), Vector3(RAMP.size.x, GLASS_HEIGHT, 0.04), COLOR_GLASS)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arena := geometry.get_parent() as Arena
	var stands := stands_of(arena.layout if arena != null else null)
	for index in stands.size():
		var rect := stands[index]
		var stand := Node3D.new()
		stand.name = "Stand%d" % index
		geometry.add_child(stand)
		# Two steps of the stand, the tenants in rows on them, facing the middle.
		var inner := 1.0 if index == 0 else -1.0
		for row in SILHOUETTE_ROWS:
			var depth := rect.size.x / SILHOUETTE_ROWS
			var x := rect.position.x + depth * (row + 0.5) if index == 0 else rect.end.x - depth * (row + 0.5)
			var step_height := 0.35 + 0.35 * (SILHOUETTE_ROWS - 1 - row)
			_box(stand, "Step%d" % row, Vector3(x, step_height * 0.5, rect.get_center().y), Vector3(depth, step_height, rect.size.y), COLOR_STAND)
			var count := floori(rect.size.y / SILHOUETTE_STEP)
			for seat in count:
				var z := rect.position.y + SILHOUETTE_STEP * (seat + 0.5)
				var tenant := _capsule(stand, "Tenant%d_%d" % [row, seat], Vector3(x, step_height + 0.55, z), COLOR_TENANT)
				tenant.rotation.y = PI * 0.5 * inner
	for index in CAMERAS.size():
		var rect := CAMERAS[index]
		var camera := Node3D.new()
		camera.name = "Camera%d" % index
		geometry.add_child(camera)
		_box(camera, "Tripod", Vector3(rect.get_center().x, 0.7, rect.get_center().y), Vector3(0.25, 1.4, 0.25), COLOR_CAMERA)
		_box(camera, "Body", Vector3(rect.get_center().x, 1.55, rect.get_center().y), Vector3(0.7, 0.45, 0.45), COLOR_CAMERA)
	# The boards dark till the Host's news or the audience's word (none of the house's notices).
	for each: Array in [[NEWS_NODE, NEWS_AT, NEWS_LENGTH], [APPLAUSE_NODE, APPLAUSE_AT, APPLAUSE_LENGTH]]:
		var board := LedBoard.new()
		board.name = each[0]
		board.position = each[1]
		board.length = each[2]
		geometry.add_child(board)
		board.show_still("")


## The studio's news board (null off the studio).
static func news_of(arena: Node) -> LedBoard:
	return arena.find_child(NEWS_NODE, true, false) as LedBoard if arena != null else null


static func applause_of(arena: Node) -> LedBoard:
	return arena.find_child(APPLAUSE_NODE, true, false) as LedBoard if arena != null else null


static func _box(parent: Node3D, name: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.metallic_specular = 0.9
		material.roughness = 0.1
	box.material = material
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)
	return mesh


static func _capsule(parent: Node3D, name: String, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.22
	capsule.height = 1.1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	capsule.material = material
	mesh.mesh = capsule
	mesh.position = at
	parent.add_child(mesh)
	return mesh
