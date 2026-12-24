## The look of the finds on the floor, one model a kind with a hologram card (FindHolo) of what it holds:
## «Паёк» (an upgrade), «Кассета» (an augmentation), «Ящик» (a boss's trophy), each with a ring of light under it.
## Materials made once and warmed with the fighting room's build (§11.1); nothing of the game's rules here.
class_name FindLook
extends RefCounted

enum Kind { RATION, CASSETTE, CASE }

const HOLO := preload("res://pickups/find_holo.gd")
const HOLO_SHADER := preload("res://pickups/find_holo.gdshader")
## The goods' shelf in the neighbours' things' paints (their parts).
const HELD := preload("res://art/held_things.gd")
## The live run as its parts see it (its pool, its RunState): the run's director by its contract.
const RUN_LIVE := preload("res://run/run_live.gd")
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
## Over the glass with a margin no depth test mistakes (GLASS_GROW).
const CORE_GROW := 1.06
## Its window closed by dark cold glass over the model (the model's own picture shows the core in a sand gold - the
## three's ochre, art bible §2): a sleeve round its middle over the front pane (its corners 1.03 of the body's radius)
## and the back slot (longer than the core's band: its core's ends showed past the band), under the band, so the
## window shows no gold wherever the cassette lies (on the floor, on the storekeeper's shelf). No signal: grey-blue
## under the teal's saturation, dark.
const GLASS_NAME := &"Glass"
const GLASS_COLOR := Color(0.07, 0.085, 0.1)
const GLASS_GROW := 1.035
const GLASS_LENGTH := 0.44
## The cards a find goes through, at most.
const SHOWS := 6
## The letters a trophy's name may hold (warm).
const ALPHABET := "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя-« »0123456789"

static var _kept: Array[Material] = []
## The cassette's glass, one for every cassette.
static var _glass: StandardMaterial3D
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


## The model of `kind` alone, standing on the floor round its middle, SIZES long; null without its art.
static func model(kind: Kind) -> Node3D:
	var name: String = MODELS[kind]
	var scene := PropModels.scene_of(name)
	if scene == null:
		return null
	var box := PropModels.bounds_of(name)
	var scale := SIZES[kind] / maxf(maxf(box.size.x, box.size.z), 0.001)
	var inner := scene.instantiate() as Node3D
	inner.scale = Vector3.ONE * scale
	inner.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	PropLight.lift(inner)
	var holder := Node3D.new()
	holder.name = "Model"
	holder.set_meta(&"find", name)
	holder.add_child(inner)
	if kind == Kind.CASSETTE:
		holder.add_child(_sleeve(GLASS_NAME, GLASS_GROW, GLASS_LENGTH, glass_material()))
	return holder


## The goods the residents stand by - the queue's rations in stacks («Пайки»), the storekeeper's cassettes in
## rows on a steel shelf («Кассеты»). The finds' own models (no light, ring or hologram: those the finds'
## alone); null for none.
const RATION_STACKS: Array[Vector3] = [Vector3(-0.2, 0.0, 0.0), Vector3(0.42, 0.0, 0.1)]
const RATION_HIGH := 0.31
const SHELF := Vector3(0.95, 1.2, 0.42)
const SHELF_LEVELS: Array[float] = [0.06, 0.46, 0.86]
const CASSETTES_A_SHELF := 4
const CASSETTE_SCALE := 0.5
## The finds' lifted paints dimmed this much on the goods (under the vestibule's
## lamp the rations' paper glared white; the finds on the floor keep theirs).
const GOODS_DIM := 0.6

## The dimmed paints, by their paint's id - weak: a copy goes with the goods that wear it.
static var _dim_cache: Dictionary[int, WeakRef] = {}


static func goods(kind: StringName) -> Node3D:
	var goods_node := Node3D.new()
	goods_node.name = "Goods_%s" % kind
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		&"ration_stack":
			for k in RATION_STACKS.size():
				for level in 2 - k:
					var ration := model(Kind.RATION)
					if ration == null:
						goods_node.free()
						return null
					ration.position = RATION_STACKS[k] + Vector3(0.0, float(level) * RATION_HIGH, 0.0)
					ration.rotation.y = rng.randf_range(-0.25, 0.25)
					goods_node.add_child(ration)
		&"cassette_shelf":
			for x: float in [-SHELF.x * 0.5, SHELF.x * 0.5]:
				for z: float in [-SHELF.z * 0.5, SHELF.z * 0.5]:
					HELD.add_box(goods_node, Vector3(0.035, SHELF.y, 0.035), Vector3(x, SHELF.y * 0.5, z), &"steel_dark")
			for level in SHELF_LEVELS:
				HELD.add_box(goods_node, Vector3(SHELF.x, 0.025, SHELF.z), Vector3(0.0, level, 0.0), &"steel")
				for k in CASSETTES_A_SHELF:
					var cassette := model(Kind.CASSETTE)
					if cassette == null:
						goods_node.free()
						return null
					cassette.scale = Vector3.ONE * CASSETTE_SCALE
					# Lying across the shelf (its long axis X turned to its depth).
					cassette.rotation.y = PI * 0.5
					cassette.position = Vector3(-SHELF.x * 0.375 + float(k) * SHELF.x * 0.25, level + 0.0125, 0.0)
					goods_node.add_child(cassette)
		_:
			goods_node.free()
			return null
	# Props of the room, not figures: no toon (the finds' models lifted as every prop,
	# dimmed here; the shelf's parts in their plain paints).
	for node in goods_node.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.material_override != null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var paint := mesh.get_active_material(surface) as StandardMaterial3D
			if paint == null:
				continue
			var ref: WeakRef = _dim_cache.get(paint.get_instance_id())
			var dim := ref.get_ref() as StandardMaterial3D if ref != null else null
			if dim == null:
				dim = paint.duplicate() as StandardMaterial3D
				dim.albedo_color = Color(paint.albedo_color.r * GOODS_DIM, paint.albedo_color.g * GOODS_DIM, paint.albedo_color.b * GOODS_DIM, paint.albedo_color.a)
				_dim_cache[paint.get_instance_id()] = weakref(dim)
			mesh.set_surface_override_material(surface, dim)
	return goods_node


## The cards of an upgrade's ration: the posters of `ids` (the upgrades the run may still
## draw, UpgradePickup.poster_ids; amber), at most SHOWS.
static func upgrade_shows(ids: Array[StringName], shows: Array[String], tints: Array[Color]) -> void:
	for id in ids:
		var path := CardKind.poster_path(id)
		if shows.size() < SHOWS and ResourceLoader.exists(path):
			shows.append(path)
			tints.append(AMBER)


## The cards of an augmentation's cassette: the run's active pool's (`director` the run's, RUN_LIVE) and the
## passive ones by turns (teal, dim white), at most SHOWS.
static func augment_shows(director: Node, shows: Array[String], tints: Array[Color]) -> void:
	var live := director as RUN_LIVE
	var actives: Array[StringName] = live.run_augment_pool() if live != null else ([] as Array[StringName])
	if actives.is_empty():
		actives = ModuleDb.augment_actives()
	var passives := ModuleDb.passive_ids()
	for index in maxi(actives.size(), passives.size()):
		for pair: Array in [[actives, TEAL], [passives, PASSIVE]]:
			var ids: Array[StringName] = pair[0]
			if index < ids.size() and shows.size() < SHOWS and CardKind.has_icon(ids[index]):
				shows.append(CardKind.icon_path(ids[index]))
				tints.append(pair[1])


## The cards of a boss's case: its tier's trophies (cold white) - their icons, their
## names where they have none (FindHolo.TEXT: the trophies have no icon of their own).
static func trophy_shows(director: Node, shows: Array[String], tints: Array[Color]) -> void:
	var live := director as RUN_LIVE
	var run: RunState = live.run if live != null else null
	for id in ModuleDb.trophies_of_tier(run.level if run != null else 1):
		if shows.size() >= SHOWS:
			break
		var def := ModuleDb.get_def(id)
		if CardKind.has_icon(id):
			shows.append(CardKind.icon_path(id))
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
	for material: Material in [holo_material(AMBER), core, card_material(), glass_material()]:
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
	# A trophy's name on its card: its letters drawn once at its size, so the first case's frame makes no glyphs.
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
	body.add_child(_sleeve(&"Core", CORE_GROW, CORE_LENGTH, material))
	return material


## The cassette's dark glass over its window, one material for all.
static func glass_material() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = GLASS_COLOR
		_glass.metallic = 0.4
		_glass.roughness = 0.15
	return _glass


## A sleeve round the cassette's window (its length on X, standing on the floor as model() stands it): `grow` x its
## body's radius, `share` of its length, at CORE_AT.
static func _sleeve(name: StringName, grow: float, share: float, material: Material) -> MeshInstance3D:
	var length := SIZES[Kind.CASSETTE]
	var box := PropModels.bounds_of(MODELS[Kind.CASSETTE])
	var scale := length / maxf(maxf(box.size.x, box.size.z), 0.001)
	var band := CylinderMesh.new()
	band.top_radius = box.size.y * 0.5 * scale * grow
	band.bottom_radius = band.top_radius
	band.height = length * share
	band.radial_segments = 16
	band.rings = 1
	band.material = material
	var sleeve := MeshInstance3D.new()
	sleeve.name = name
	sleeve.mesh = band
	sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sleeve.rotation = Vector3(0.0, 0.0, PI * 0.5)
	sleeve.position = Vector3(length * CORE_AT, box.size.y * 0.5 * scale, 0.0)
	return sleeve
