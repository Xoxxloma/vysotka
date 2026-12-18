## A thing of a kit (task 5 §1): the model `game/art/props/<prop>/model.glb`
## brought to `size` when it is there, otherwise a grey box of `size` - so a
## prop the lead is still making stands in its place by name and turns into its
## model as its file comes. A flat thing on a wall (`flat`) is the picture
## `game/art/props/<prop>/flat.png` on a plane of `size` x and y, otherwise a
## grey board.
##
## Its kit dresses it by a seed: it is there with `chance`, it is `alt` instead
## with `alt_chance` (a broken or another version), it turns up to `yaw_jitter`
## degrees and shifts up to `shift` metres. A thing that breaks (break_class
## `small` or `cover`, task 5 §3) is in the group &"breakable" with the meta
## &"break_class": game-developer's Breakables breaks it by the box of its meshes.
class_name KitItem
extends Node3D

const GROUP := &"breakable"
const META := &"break_class"
const FLAT_FILE := "flat.png"
const COLOR_BOX := Color(0.42, 0.42, 0.44)
const LIGHT_REACH := 2.5
## A model is brought to its height unless its footprint then outgrows `size`
## by more than this (a model lying on its side): then it fits the footprint.
const FOOTPRINT_SLACK := 1.3

@export var prop: String = ""
## Width (x), height (y), depth (z) it should have, facing +Z.
@export var size: Vector3 = Vector3(0.5, 0.5, 0.5)
@export var flat: bool = false
## &"small", &"cover" or none (&""): RoomLayout.BREAK_*.
@export var break_class: StringName = &""
@export_range(0.0, 1.0) var chance: float = 1.0
@export var alt: String = ""
@export_range(0.0, 1.0) var alt_chance: float = 0.0
@export var yaw_jitter: float = 0.0
@export var shift: float = 0.0
## Task 13 (rules §8д.1): in its assembly's swapped variant (Kit.VARIANT_SWAP)
## it is `swap` instead - a thing of the same kind - of `swap_size` (ZERO: its
## own size).
@export var swap: String = ""
@export var swap_size: Vector3 = Vector3.ZERO
## A piece of a thing drawn of boxes (a scaffold's poles, a duct's sheets): the
## thing is counted once, by its piece that is no `part` (R-61).
@export var part: bool = false
## Its stand-in rolled up (a carpet, §8д.26): a cylinder lying along x, `size.x`
## long and `size.y` across.
@export var roll: bool = false
## Task 13 (the critic on the sheet): its model's colours times this - a cloth
## of its own (the bundles' ochre, green, grey-blue: never a signal's hue).
@export var tint: Color = Color.WHITE
## Its stand-in turning about its own middle round z, degrees a second (a
## fan's blades in their grille); 0 still.
@export var spin: float = 0.0
## Task 13 (the critic: the people's bundles the colour of the rubbish): its
## model in a cloth of its own instead of its colours - CLOTH_* a check of a
## blanket or a kerchief in one of three muted palettes, or the rubbish's
## polyethylene, black or grey. 0 its own. Never a signal's hue.
@export var cloth: int = CLOTH_NONE

const CLOTH_NONE := 0
const CLOTH_OCHRE := 1
const CLOTH_GREEN := 2
const CLOTH_BLUE := 3
const CLOTH_BLACK_PLASTIC := 4
const CLOTH_GREY_PLASTIC := 5
## A check's colours: its ground, its broad stripes, its thin ones.
const CHECKS: Dictionary[int, Array] = {
	CLOTH_OCHRE: [Color(0.62, 0.47, 0.24), Color(0.38, 0.28, 0.2), Color(0.8, 0.74, 0.6)],
	CLOTH_GREEN: [Color(0.42, 0.48, 0.36), Color(0.76, 0.72, 0.6), Color(0.2, 0.21, 0.2)],
	CLOTH_BLUE: [Color(0.44, 0.48, 0.56), Color(0.78, 0.74, 0.62), Color(0.58, 0.45, 0.25)],
}
const PLASTICS: Dictionary[int, Color] = {
	CLOTH_BLACK_PLASTIC: Color(0.1, 0.1, 0.11),
	CLOTH_GREY_PLASTIC: Color(0.36, 0.37, 0.38),
}
## A check repeats this many times a metre of the model.
const CHECK_SCALE := 2.5

static var _cloths: Dictionary[int, StandardMaterial3D] = {}

var _spun: Node3D
## A hologram over it (HoloFace): the picture `holo` of its prop's folder,
## `holo_height` m high, its middle at `holo_at` (metres, from its foot).
@export var holo: String = ""
@export var holo_at: Vector3 = Vector3.ZERO
@export var holo_height: float = 0.4
## A stand-in that glows (a lens, a lamp): its colour times this; a flat
## picture glows by its own colours times `color` and this; 0 none.
@export var glow: float = 0.0
## Task 27, §4: a machine's screen - its paint dark, its amber in a map of its
## own (T2Materials.screen), not the box's colour glowing.
@export var screen: bool = false
## Task 27, §4: a pane of glass (the checkpoint's guard booth): its colour seen
## through, GLASS_ALPHA of it, glossy.
@export var glass: bool = false
const GLASS_ALPHA := 0.3
## A small light of its colour at its middle; 0 none.
@export var light_energy: float = 0.0
## How far its light reaches (rules §8г.19, art bible §2.7: a screen's amber
## lights its wall, never the floor - shorter than it hangs high).
@export var light_reach: float = LIGHT_REACH
## Its model's colours lifted as every prop's are (PropLight.lift: from above
## they read apart from the floor); false: its own texture as it is (the
## shelter's half car, task 16: the author wants its grey-blue and rust).
@export var lifted: bool = true
## The colour of its stand-in (no model, no picture): grey, or what a plain
## thing of its own is (a stage's boards, a cloth); never a colour of the
## signals (art bible: red, teal, violet).
@export var color: Color = COLOR_BOX

static var _flats: Dictionary[String, Texture2D] = {}
## Task 71 S11 (tier3.md §4: the institution's own screens cold white, the
## Housekeeper's amber): its model's amber screens cold - the copy of its picture
## beside it, "<picture>_cold.<ext>" (game/art/props only, assets/ untouched); a
## model with no copy as it is.
@export var cold: bool = false
const COLD_SUFFIX := "_cold"
static var _colds: Dictionary = {}
## Task 74 (tier3.md §4: the institution's screens, the memory bank's crystals
## cold white; the coolant's liquid since 77.6b `liquid`, amber): its model's light parts glow - the emission
## map "<picture>_glow.jpg" beside its picture (game/art/props only), cold white
## times this; 0 none. One material per picture, made once and kept (§7).
@export var glow_map: float = 0.0
const GLOW_SUFFIX := "_glow.jpg"
const COLOR_GLOW := Color(0.92, 0.94, 0.95)
static var _glows: Dictionary = {}
## Task 77.6 (the author: the coolant's «жидкость внутри не видна ... водопроводные трубы»):
## its model's light parts glass tubes of a liquid glowing amber (77.6b, CoolantLook.LIQUID), bubbles
## rising in it (art/coolant_look.gd), this strong; 0 none. For a model whose liquid is only painted.
@export var liquid: float = 0.0
const COOLANT := preload("res://art/coolant_look.gd")


## Builds the thing by `rng` (as its `swap` when `swapped`): false when it is
## left out.
func dress(rng: RandomNumberGenerator, swapped: bool = false) -> bool:
	if rng.randf() >= chance:
		visible = false
		return false
	var name_now := prop
	if swapped and swap != "":
		name_now = swap
		if swap_size != Vector3.ZERO:
			size = swap_size
	elif alt != "" and rng.randf() < alt_chance:
		name_now = alt
	rotation.y += deg_to_rad(rng.randf_range(-yaw_jitter, yaw_jitter))
	position += Vector3(rng.randf_range(-shift, shift), 0.0, rng.randf_range(-shift, shift))
	var drawn := _flat(name_now) if flat else _solid(name_now)
	# Which prop it is (game-developer's Breakables looks for "<prop>_broken").
	drawn.set_meta(&"prop", name_now)
	set_meta(&"prop", name_now)
	add_child(drawn)
	# Task 30.8: the foundry's pouring robot on its cut model moves (its phase
	# read off the kit's dice, not thrown: the rest of the kit dressed as ever).
	if name_now == FoundryMotion.ROBOT:
		FoundryMotion.robot(self, drawn, float(posmod(rng.state, 1000)) / 1000.0)
	if spin != 0.0:
		# About its middle, not its foot.
		drawn.position = Vector3.ZERO
		_spun = drawn
		set_process(true)
	if light_energy > 0.0:
		var light := OmniLight3D.new()
		light.name = "Light"
		light.light_color = color
		light.light_energy = light_energy
		light.omni_range = light_reach
		light.light_specular = 0.1
		light.position = Vector3(0.0, size.y * 0.5, size.z * 0.6)
		add_child(light)
	if holo != "":
		var path := ObstacleLook.PROPS_DIR.path_join(name_now).path_join(holo)
		if ResourceLoader.exists(path):
			var face := HoloFace.make(load(path) as Texture2D, holo_height)
			face.position = holo_at
			add_child(face)
	if break_class != &"":
		add_to_group(GROUP)
		set_meta(META, break_class)
	return true


func _solid(name_now: String) -> Node3D:
	var scene := ObstacleLook.scene_of(name_now)
	if scene == null:
		return _box(size)
	var box := ObstacleLook.bounds_of(name_now)
	var scale := size.y / maxf(box.size.y, 0.001)
	var footprint := maxf(box.size.x * scale / maxf(size.x, 0.001), box.size.z * scale / maxf(size.z, 0.001))
	if footprint > FOOTPRINT_SLACK:
		scale /= footprint
	var model := scene.instantiate() as Node3D
	if lifted:
		PropLight.lift(model)
	if tint != Color.WHITE:
		_tinted(model)
	if cold:
		cold_screens(model)
	if glow_map > 0.0:
		glow_parts(model, glow_map)
	if liquid > 0.0:
		COOLANT.apply(model, liquid)
	if cloth != CLOTH_NONE:
		_clothed(model, cloth_of(cloth))
	model.scale = Vector3.ONE * scale
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	return model


func _ready() -> void:
	set_process(_spun != null)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _spun != null:
		_spun.rotate_z(deg_to_rad(spin) * delta)


## The material of cloth `kind` (CLOTH_*), made once: a check drawn of its
## palette's stripes, laid over the model from three sides; a polyethylene
## smooth and a little shiny.
static func cloth_of(kind: int) -> StandardMaterial3D:
	if not _cloths.has(kind):
		var material := StandardMaterial3D.new()
		if PLASTICS.has(kind):
			material.albedo_color = PLASTICS[kind]
			material.roughness = 0.35
			material.metallic_specular = 0.6
		else:
			var colours: Array = CHECKS.get(kind, CHECKS[CLOTH_OCHRE])
			var image := Image.create(32, 32, false, Image.FORMAT_RGB8)
			for y in 32:
				for x in 32:
					var colour: Color = colours[0]
					if (x % 16) < 5 or (y % 16) < 5:
						colour = colours[1]
					if x % 16 == 9 or y % 16 == 9:
						colour = colours[2]
					image.set_pixel(x, y, colour)
			material.albedo_texture = ImageTexture.create_from_image(image)
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * CHECK_SCALE
			material.roughness = 0.95
		_cloths[kind] = material
	return _cloths[kind]


## Every surface of `model` in `material`.
static func _clothed(model: Node3D, material: StandardMaterial3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, material)


## Every surface of `model` whose picture has a cold copy beside it (COLD_SUFFIX)
## in that copy - one material made a material, kept.
static func cold_screens(model: Node3D) -> int:
	var swapped := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			if not _colds.has(material):
				var path := material.albedo_texture.resource_path
				var cold_path := "%s%s.%s" % [path.get_basename(), COLD_SUFFIX, path.get_extension()]
				var copy: StandardMaterial3D = null
				if path != "" and ResourceLoader.exists(cold_path):
					copy = material.duplicate() as StandardMaterial3D
					copy.albedo_texture = load(cold_path) as Texture2D
					if material.emission_texture == material.albedo_texture:
						copy.emission_texture = copy.albedo_texture
				_colds[material] = copy
			if _colds[material] != null:
				mesh.set_surface_override_material(surface, _colds[material])
				swapped += 1
	return swapped


## Every surface of `model` whose picture has a glow map beside it (GLOW_SUFFIX)
## glowing by it, cold white x `energy`; the count of such surfaces.
static func glow_parts(model: Node3D, energy: float) -> int:
	var lit := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			var key := [material, energy]
			if not _glows.has(key):
				var path := material.albedo_texture.resource_path
				var glow_path := path.get_basename() + GLOW_SUFFIX
				var copy: StandardMaterial3D = null
				if path != "" and ResourceLoader.exists(glow_path):
					copy = material.duplicate() as StandardMaterial3D
					copy.emission_enabled = true
					copy.emission_texture = load(glow_path) as Texture2D
					# Its map times the colour (ADD would light the whole model).
					copy.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					copy.emission = COLOR_GLOW
					copy.emission_energy_multiplier = energy
				_glows[key] = copy
			if _glows[key] != null:
				mesh.set_surface_override_material(surface, _glows[key])
				lit += 1
	return lit


## Its model's surfaces times `tint` (a copy of each: the shared ones stay).
func _tinted(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				continue
			var copy := material.duplicate() as StandardMaterial3D
			copy.albedo_color = material.albedo_color * tint
			mesh.set_surface_override_material(surface, copy)


func _flat(name_now: String) -> Node3D:
	var path := ObstacleLook.PROPS_DIR.path_join(name_now).path_join(FLAT_FILE)
	if not _flats.has(path):
		_flats[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var picture: Texture2D = _flats[path]
	if picture == null:
		return _box(Vector3(size.x, size.y, 0.03))
	var material := StandardMaterial3D.new()
	material.albedo_texture = picture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness = 0.9
	if glow > 0.0:
		# A picture that shines by itself (the shelter's heater, its coils: task
		# 16): each of its colours as bright as it is, times `color`.
		material.emission_enabled = true
		material.emission_texture = picture
		material.emission = color
		material.emission_energy_multiplier = glow
	# The picture keeps its proportions inside `size`.
	var aspect := float(picture.get_width()) / maxf(float(picture.get_height()), 1.0)
	var drawn := Vector2(size.x, size.x / aspect)
	if drawn.y > size.y:
		drawn = Vector2(size.y * aspect, size.y)
	var quad := QuadMesh.new()
	quad.size = drawn
	quad.material = material
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.position = Vector3(0.0, drawn.y * 0.5, 0.01)
	return plane


func _box(box_size: Vector3) -> MeshInstance3D:
	var mesh: PrimitiveMesh
	if roll:
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = box_size.y * 0.5
		cylinder.bottom_radius = box_size.y * 0.5
		cylinder.height = box_size.x
		mesh = cylinder
	else:
		var cube := BoxMesh.new()
		cube.size = box_size
		mesh = cube
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	if glass:
		material.albedo_color.a = GLASS_ALPHA
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.05
		material.metallic = 0.3
	mesh.material = T2Materials.screen() if screen else material
	var box := MeshInstance3D.new()
	box.name = "StandIn"
	box.mesh = mesh
	box.position = Vector3(0.0, box_size.y * 0.5, 0.0)
	if roll:
		# A cylinder stands along y: laid down along x.
		box.rotation = Vector3(0.0, 0.0, PI * 0.5)
	return box

