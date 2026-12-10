## Task 35.8, slice 1 (tasks/35-neighbours.md «Находки на полу»; the lead's plan of
## 10 Dec): the look of the finds on the floor - one model a kind, what it holds shown
## by its hologram card (FindHolo):
## - «Паёк», an upgrade (UpgradePickup): a state parcel in wrapping paper and string;
##   its card amber, going through the posters of the upgrades the run may still draw;
## - «Кассета», an augmentation (AugmentPickup): a steel cylinder, its core glowing;
##   its card the augmentations' (the run's pool and the passive ones), the core the
##   card's colour - teal an active one, dim white a passive one (the author's);
## - «Ящик», a boss's trophy (AugmentPickup.trophy): a heavy case, its lock amber; its
##   card its tier's trophies.
## Seen from above (the file's «Видно сверху»): a soft ring of light on the floor under
## each - amber under the ration and the case (art-bible §2's exception, the lead), the
## hero's teal under the cassette - and a small light lighting the floor.
## Nothing of the game: the pickups' reach, titles, hints, groups and signals as before.
## Engineering §7: its materials made once and kept (warm, the fighting room's build:
## a cassette falls in a fight), its pictures loaded off the main thread (FindHolo).
class_name FindLook
extends RefCounted

enum Kind { RATION, CASSETTE, CASE }

const HOLO := preload("res://pickups/find_holo.gd")
const HOLO_SHADER := preload("res://pickups/find_holo.gdshader")
const MODELS: Dictionary[Kind, String] = {Kind.RATION: "pickup_ration", Kind.CASSETTE: "pickup_cassette", Kind.CASE: "pickup_case"}
## Its longest side on the floor (m): big enough to read from the camera.
const SIZES: Dictionary[Kind, float] = {Kind.RATION: 0.62, Kind.CASSETTE: 0.75, Kind.CASE: 0.85}
const AMBER := Color(1.0, 0.66, 0.2)
const TEAL := Palette.HERO
## A passive augmentation's card and core: dim white.
const PASSIVE := Color(0.74, 0.76, 0.78)
## A trophy's card: the cold white of its frame on the drum (§8щ.4).
const TROPHY := ModuleDb.TROPHY_COLOR
const RING_SIZE := 1.7
const RING_ALPHA := 0.55
const LIGHT_ENERGY := 1.3
const LIGHT_RANGE := 1.8
const LIGHT_UP := 0.35
## The card's middle over the floor (m): just over its find, under its title
## (1.45-1.55; the camera steep, heights close on the screen).
const CARD_UP := 0.68
## The cassette's core: a glowing band round its window (its model's own window
## a picture), in the model's share of its length.
const CORE_AT := -0.06
const CORE_LENGTH := 0.36
const CORE_GROW := 1.04
## The cards a find goes through, at most.
const SHOWS := 6
## The letters a trophy's name may hold (warm).
const ALPHABET := "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя-« »0123456789"

static var _kept: Array[Material] = []
static var _ring: ImageTexture
static var _frame: ImageTexture


## The find of `kind` under `parent` (a pickup at the floor): its model (named
## "Model", the pickup turns it), its ring and light, its card going through
## `shows` / `tints`. Its holder.
static func build(parent: Node3D, kind: Kind, shows: Array[String], tints: Array[Color]) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Find"
	parent.add_child(holder)
	var color := TEAL if kind == Kind.CASSETTE else AMBER
	var body := model(kind)
	if body != null:
		holder.add_child(body)
	var ring := MeshInstance3D.new()
	ring.name = "FloorRing"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * RING_SIZE
	quad.orientation = PlaneMesh.FACE_Y
	ring.mesh = quad
	var ring_material := holo_material(Color(color, RING_ALPHA))
	ring_material.albedo_texture = ring_texture()
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, 0.02, 0.0)
	holder.add_child(ring)
	var light := OmniLight3D.new()
	light.name = "FloorLight"
	light.light_color = color
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.position = Vector3(0.0, LIGHT_UP, 0.0)
	holder.add_child(light)
	var holo := HOLO.new()
	holo.name = "Holo"
	holo.shows = shows
	holo.tints = tints
	holo.position = Vector3(0.0, CARD_UP, 0.0)
	if kind == Kind.CASSETTE and body != null:
		holo.core = _core(body)
	holder.add_child(holo)
	return holder


## The model of `kind` alone, standing on the floor round its middle, SIZES long
## (the neighbours' stalls, game-developer2's 35.7); null without its art.
static func model(kind: Kind) -> Node3D:
	var name: String = MODELS[kind]
	var scene := ObstacleLook.scene_of(name)
	if scene == null:
		return null
	var box := ObstacleLook.bounds_of(name)
	var scale := SIZES[kind] / maxf(maxf(box.size.x, box.size.z), 0.001)
	var inner := scene.instantiate() as Node3D
	inner.scale = Vector3.ONE * scale
	inner.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	PropLight.lift(inner)
	var holder := Node3D.new()
	holder.name = "Model"
	holder.set_meta(&"find", name)
	holder.add_child(inner)
	return holder


## The cards of an upgrade's ration: the posters of the upgrades the run may still
## draw (amber), at most SHOWS.
static func upgrade_shows(director: Node, shows: Array[String], tints: Array[Color]) -> void:
	var run := director.get(&"run") as RunState if director != null else null
	var perks: Array[StringName] = []
	if director != null and director.has_method(&"run_teacher_perks"):
		perks = director.call(&"run_teacher_perks")
	var taken: Dictionary = {}
	if run != null:
		taken = run.upgrades
	var ids := Upgrades.candidates(taken, perks)
	for id in ids:
		var path := CardChoiceScreen.POSTER_DIR + String(id) + ".jpg"
		if shows.size() < SHOWS and ResourceLoader.exists(path):
			shows.append(path)
			tints.append(AMBER)


## The cards of an augmentation's cassette: the run's active pool's and the passive
## ones by turns (teal, dim white), at most SHOWS.
static func augment_shows(director: Node, shows: Array[String], tints: Array[Color]) -> void:
	var actives: Array[StringName] = []
	if director != null and director.has_method(&"run_augment_pool"):
		actives = director.call(&"run_augment_pool")
	if actives.is_empty():
		actives = ModuleDb.augment_actives()
	var passives := ModuleDb.passive_ids()
	for index in maxi(actives.size(), passives.size()):
		for pair: Array in [[actives, TEAL], [passives, PASSIVE]]:
			var ids: Array[StringName] = pair[0]
			if index < ids.size() and shows.size() < SHOWS and ChamberIcon.has_icon(ids[index]):
				shows.append(ChamberIcon.DIR + String(ids[index]) + ".png")
				tints.append(pair[1])


## The cards of a boss's case: its tier's trophies (cold white) - their icons, their
## names where they have none (FindHolo.TEXT: the trophies have no icon of their own).
static func trophy_shows(director: Node, shows: Array[String], tints: Array[Color]) -> void:
	var run := director.get(&"run") as RunState if director != null else null
	for id in ModuleDb.trophies_of_tier(run.level if run != null else 1):
		if shows.size() >= SHOWS:
			break
		var def := ModuleDb.get_def(id)
		if ChamberIcon.has_icon(id):
			shows.append(ChamberIcon.DIR + String(id) + ".png")
		elif def != null:
			shows.append(HOLO.TEXT + def.title)
		else:
			continue
		tints.append(TROPHY)


## A hologram card's picture (FindHolo): find_holo.gdshader's, its tint amber till
## a card is shown.
static func card_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = HOLO_SHADER
	material.set_shader_parameter(&"tint", Color(AMBER, 0.0))
	return material


## A ring's and a card frame's material: unshaded, added, both faces, its picture's
## alpha - one kind, kept (warm).
static func holo_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.albedo_texture = ring_texture()
	return material


## The materials a find keeps (warm).
static func kept() -> Array[Material]:
	return _kept


## Makes one of each kind of a find's materials and its pictures once a game, each
## compiled (get_rid) and drawn a few frames on a small quad under `parent` at `at`
## (under the floor: a fighting room's build, RunDirector's warm-up).
static func warm(parent: Node, at: Vector3) -> void:
	if not _kept.is_empty() or parent == null or not parent.is_inside_tree():
		return
	var holder := Node3D.new()
	holder.name = "FindLookWarmup"
	holder.top_level = true
	parent.add_child(holder)
	holder.global_position = at + Vector3(0.0, -4.0, 0.0)
	# Each model drawn there too: its pictures sent to the card before a fight.
	for kind: Kind in MODELS:
		var body := model(kind)
		if body != null:
			holder.add_child(body)
	var dummy := Node3D.new()
	var core := _core(dummy)
	for material: Material in [holo_material(AMBER), core, card_material()]:
		_kept.append(material)
		var _shader := material.get_rid()
		var shown := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.05, 0.05)
		shown.mesh = quad
		shown.material_override = material
		holder.add_child(shown)
	frame_texture()
	dummy.free()
	# A trophy's name on its card (FindHolo's caption): its letters drawn once at
	# its size (the first case's frame 10-12 ms, its glyphs made then).
	var letters := Label3D.new()
	letters.font_size = HOLO.TEXT_SIZE
	letters.pixel_size = HOLO.TEXT_PIXEL
	letters.shaded = false
	letters.text = ALPHABET
	holder.add_child(letters)
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(holder.queue_free)


## A soft ring, white on clear: bright at its middle radius, soft both ways - made once.
static func ring_texture() -> ImageTexture:
	if _ring != null:
		return _ring
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var off := Vector2(x + 0.5, y + 0.5) / float(size) - Vector2(0.5, 0.5)
			var r := off.length() * 2.0
			var band := exp(-pow((r - 0.62) / 0.16, 2.0))
			var inside := 0.25 * (1.0 - smoothstep(0.0, 0.62, r))
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(band + inside, 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, r))))
	_ring = ImageTexture.create_from_image(image)
	return _ring


## A card's frame, white on clear: a thin line round its edge, corners brighter - made once.
static func frame_texture() -> ImageTexture:
	if _frame != null:
		return _frame
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var edge := mini(mini(x, size - 1 - x), mini(y, size - 1 - y))
			var corner := mini(x, size - 1 - x) < 10 and mini(y, size - 1 - y) < 10
			var alpha := 1.0 if edge < 2 else (0.25 if edge < 4 else 0.04)
			if corner and edge < 4:
				alpha = 1.0
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_frame = ImageTexture.create_from_image(image)
	return _frame


## The cassette's core: a glowing band round the window of `body` (its length on
## X), unshaded; its material (FindHolo colours it).
static func _core(body: Node3D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = TEAL
	var length := SIZES[Kind.CASSETTE]
	var box := ObstacleLook.bounds_of(MODELS[Kind.CASSETTE])
	var scale := length / maxf(maxf(box.size.x, box.size.z), 0.001)
	var band := CylinderMesh.new()
	band.top_radius = box.size.y * 0.5 * scale * CORE_GROW
	band.bottom_radius = band.top_radius
	band.height = length * CORE_LENGTH
	band.radial_segments = 16
	band.rings = 1
	band.material = material
	var core := MeshInstance3D.new()
	core.name = "Core"
	core.mesh = band
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.rotation = Vector3(0.0, 0.0, PI * 0.5)
	core.position = Vector3(length * CORE_AT, box.size.y * 0.5 * scale, 0.0)
	body.add_child(core)
	return material
