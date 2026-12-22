## The characters in the dark graphic noir of the art bible (D-037): the
## materials of a loaded model are replaced by toon.gdshader, which keeps the
## texture of Meshy as the source of colour. Three modes: OFF the model as
## Meshy painted it, BANDS light in hard steps and the small noise of the
## texture flattened, INK the same with a thin dark ink line round the body
## (toon_ink.gdshader, the next pass) and ink on its inner edges.
##
## apply(root, mode) puts one mode on one model. attach(root) puts the mode of
## the scene (`mode`, INK unless somebody changed it) on a model and keeps it
## in GROUP, so set_mode() switches every attached character at once. The game
## calls attach() on every character model; the art test adds the key T and a
## caption on top (art_test/art_toon.gd).
##
## Nothing is written anywhere: the toon materials live in memory, one per
## material of Meshy and mode (kept in its metadata), so the copies of a crowd
## share them. The model's own materials are never changed; OFF puts back
## exactly what was there.
class_name ArtToon
extends RefCounted

enum Mode { OFF, BANDS, INK }

const TOON_SHADER := preload("res://art/toon.gdshader")
const INK_SHADER := preload("res://art/toon_ink.gdshader")
## Every model attach() was called on: set_mode() switches them all.
const GROUP := &"art_toon"
## What a mesh had before: its material_override and the override of each surface.
const META_OVERRIDE := &"art_toon_override"
const META_SURFACES := &"art_toon_surfaces"
## On a model: the mode it is in. On a material of Meshy: its toon material per mode.
const META_MODE := &"art_toon_mode"
const META_TOON := &"art_toon_material_%d"
## On a texture of Meshy: its copy with mipmaps.
const META_MIPMAPPED := &"art_toon_mipmapped"
## A Callable(root) kept on a root: what it wears over its toon, put back after
## every apply() (an enemy's red line, EnemyLine: a mode's change made its toons anew).
const META_AFTER := &"art_toon_after"
## The inner ink of the INK mode (toon.gdshader): the edges of the forms and
## the strokes of the paint.
const INK_RIM := 0.85
const INK_LINES := 0.9
## The ink line round the body (toon_ink.gdshader): dark, of no colour, thin.
const INK_COLOR := Color(0.02, 0.02, 0.03)
const INK_WIDTH_PX := 2.0

## The mode of the scene: what attach() puts on.
static var mode: Mode = Mode.INK
## Q-34 after the author's build (the lead: the figures dark on the floor by
## less light on them, not by a white floor): the strength of the figures' own
## key light (the shader's key_energy, 0.9 before), a knob in F1 - live on
## every toon material made.
const KEY_ENERGY_KEY := &"light/figure_key"
const KEY_ENERGY := 0.6
## Task 28, §3 (the lead): a model's material with an emission texture (the red
## of eyes, visors and lamps a map of its own: tools/models/emission.py) glows by
## that map - its strength a knob in F1, live on every toon made; its texture's own
## red glow (signal_glow, 1.4 in the shader) lowered to MAP_SIGNAL_GLOW there, so
## the rust and dull reds of the paint stay dull. Without a map, as ever.
const EMISSION_KEY := &"light/enemy_emission"
const EMISSION_ENERGY := 2.0
const MAP_SIGNAL_GLOW := 0.25
## The toons made (and the allies' copies adopted), for the knobs' live changes:
## weak - a toon goes with the model that wears it (T5b: held, every toon ever
## made stayed for the run, its mipmapped pictures with it).
static var _made: Array[WeakRef] = []
## The list's size at its last sweep of the gone ones.
static var _swept_at: int = 16
## The marking toons made, by their stencil reference (marking_shader).
static var _marking_shaders: Dictionary[int, Shader] = {}


## The toon that also writes `mask_ref` into the stencil (a figure's own mask): one shader a mask, made once -
## a second copy would compile anew in a fight (engineering §11).
static func marking_shader(mask_ref: int) -> Shader:
	if not _marking_shaders.has(mask_ref):
		var code := TOON_SHADER.code
		var render := "render_mode cull_disabled, specular_disabled;"
		var shader := Shader.new()
		shader.code = code.replace(render, render + "\nstencil_mode write, compare_always, %d;" % mask_ref) if code.contains(render) else code
		_marking_shaders[mask_ref] = shader
	return _marking_shaders[mask_ref]


## Puts `to_mode` on every mesh under `root` (the node itself included).
## Returns how many surfaces now carry a toon material (0 for OFF).
static func apply(root: Node3D, to_mode: Mode) -> int:
	var toon_surfaces := 0
	for mesh in _meshes(root):
		if mesh.mesh == null:
			continue
		_remember(mesh)
		var override: Material = mesh.get_meta(META_OVERRIDE)
		var surfaces: Array = mesh.get_meta(META_SURFACES)
		if override != null:
			# One material for the whole mesh (a capsule): it wins over the surfaces.
			mesh.material_override = override if to_mode == Mode.OFF else toon_material(override, to_mode)
			if to_mode != Mode.OFF:
				toon_surfaces += mesh.mesh.get_surface_count()
			continue
		for surface in mesh.mesh.get_surface_count():
			var before: Material = surfaces[surface] if surface < surfaces.size() else null
			if to_mode == Mode.OFF:
				mesh.set_surface_override_material(surface, before)
				continue
			var source := before if before != null else mesh.mesh.surface_get_material(surface)
			mesh.set_surface_override_material(surface, toon_material(source, to_mode))
			toon_surfaces += 1
	root.set_meta(META_MODE, to_mode)
	if root.has_meta(META_AFTER):
		(root.get_meta(META_AFTER) as Callable).call(root)
	return toon_surfaces


## Puts the mode of the scene on `root` and keeps it in GROUP, so set_mode()
## switches it with the others. Can be called before `root` is in the tree.
static func attach(root: Node3D) -> void:
	apply(root, mode)
	root.add_to_group(GROUP)


## The mode `root` is in; OFF for one nobody styled.
static func mode_of(root: Node3D) -> Mode:
	return root.get_meta(META_MODE, Mode.OFF)


## Puts `to_mode` on every model attach() was called on in `tree` and makes it
## the mode of the scene.
static func set_mode(tree: SceneTree, to_mode: Mode) -> void:
	mode = to_mode
	for node in tree.get_nodes_in_group(GROUP):
		var root := node as Node3D
		if root != null:
			apply(root, to_mode)


## The next mode after the one of the scene.
static func cycle(tree: SceneTree) -> void:
	set_mode(tree, ((mode + 1) % Mode.size()) as Mode)


## A copy of one of its toons (an ally's own, AllyLook.warm) follows the knobs too.
static func adopt(copy: ShaderMaterial) -> void:
	for ref in _made:
		if ref.get_ref() == copy:
			return
	_keep(copy)


## `toon` among the ones the knobs reach; the gone ones swept out as often as
## the list doubles.
static func _keep(toon: ShaderMaterial) -> void:
	if not Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.connect(_on_tuning)
	if _made.size() >= _swept_at * 2:
		_made.assign(_made.filter(func(ref: WeakRef) -> bool: return ref.get_ref() != null))
		_swept_at = maxi(_made.size(), 16)
	_made.append(weakref(toon))


## The toons still worn.
static func made() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for ref in _made:
		var toon := ref.get_ref() as ShaderMaterial
		if toon != null:
			out.append(toon)
	return out


static func _on_tuning(key: StringName, value: float) -> void:
	if key == KEY_ENERGY_KEY:
		for toon in made():
			toon.set_shader_parameter(&"key_energy", value)
	elif key == EMISSION_KEY:
		for toon in made():
			if bool(toon.get_shader_parameter(&"use_emission_map")):
				toon.set_shader_parameter(&"emission_energy", value)


## The toon material standing for `source` in `to_mode` (BANDS or INK), made
## once and kept in the metadata of `source`: every copy of a model gets the
## same one. `source` null: a plain grey one.
static func toon_material(source: Material, to_mode: Mode) -> ShaderMaterial:
	var key := StringName(String(META_TOON) % to_mode)
	if source != null and source.has_meta(key):
		return source.get_meta(key)
	var toon := ShaderMaterial.new()
	toon.shader = TOON_SHADER
	var texture: Texture2D = null
	var colour := Color(0.6, 0.62, 0.66)
	var base := source as BaseMaterial3D
	if base != null:
		texture = base.albedo_texture
		colour = base.albedo_color
	toon.set_shader_parameter(&"albedo_color", colour)
	toon.set_shader_parameter(&"use_texture", texture != null)
	if texture != null:
		toon.set_shader_parameter(&"albedo_texture", with_mipmaps(texture))
	toon.set_shader_parameter(&"key_energy", Tuning.f(KEY_ENERGY_KEY, KEY_ENERGY))
	# The red by its own map, when the model has one (its material's emission).
	var emission: Texture2D = base.emission_texture if base != null and base.emission_enabled else null
	toon.set_shader_parameter(&"use_emission_map", emission != null)
	if emission != null:
		toon.set_shader_parameter(&"emission_map", emission)
		toon.set_shader_parameter(&"emission_energy", Tuning.f(EMISSION_KEY, EMISSION_ENERGY))
		toon.set_shader_parameter(&"signal_glow", MAP_SIGNAL_GLOW)
	_keep(toon)
	var inked := to_mode == Mode.INK
	toon.set_shader_parameter(&"ink_rim", INK_RIM if inked else 0.0)
	toon.set_shader_parameter(&"ink_lines", INK_LINES if inked else 0.0)
	if inked:
		var ink := ShaderMaterial.new()
		ink.shader = INK_SHADER
		ink.set_shader_parameter(&"ink_color", INK_COLOR)
		ink.set_shader_parameter(&"width_px", INK_WIDTH_PX)
		toon.next_pass = ink
	if source != null:
		source.set_meta(key, toon)
	return toon


## `texture` with mipmaps: toon.gdshader blurs the paint by reading blurrier
## levels, and the textures of a GLB read at run time have none (an imported
## one usually has them already: then it is used as it is). A copy in memory,
## made once per texture and kept in its metadata.
static func with_mipmaps(texture: Texture2D) -> Texture2D:
	if texture.has_meta(META_MIPMAPPED):
		# true: the texture has its own mipmaps (a reference to itself would never be freed).
		var kept: Variant = texture.get_meta(META_MIPMAPPED)
		return texture if kept is bool else kept
	var mipmapped := texture
	var image := texture.get_image()
	if image != null and not image.is_empty() and not image.has_mipmaps():
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		mipmapped = ImageTexture.create_from_image(image)
	texture.set_meta(META_MIPMAPPED, mipmapped if mipmapped != texture else true)
	return mipmapped


static func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		found.append(root as MeshInstance3D)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		# A see-through copy ("...Xray": the hero's ghost, SeeThrough's enemy
		# copies) wears its own pass; a mode's change made it a toon before.
		if not String(node.name).ends_with("Xray"):
			found.append(node as MeshInstance3D)
	return found


## What the mesh wore before the first apply(): kept once, so OFF goes back to it.
static func _remember(mesh: MeshInstance3D) -> void:
	if mesh.has_meta(META_SURFACES):
		return
	var surfaces: Array[Material] = []
	for surface in mesh.mesh.get_surface_count():
		surfaces.append(mesh.get_surface_override_material(surface))
	mesh.set_meta(META_SURFACES, surfaces)
	mesh.set_meta(META_OVERRIDE, mesh.material_override)
