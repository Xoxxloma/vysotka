## Rules §8ям.6 (task 31.11, «Капремонт»; 35.5, the author: «серая масса ... со
## стенами»): the look of a fallen section - a hole in the floor down to the
## storey below (capital_pit.gdshader: the slab's broken top and its cut, under it
## the floor below lit by the hole, the ceiling's pipes, the fallen slab's
## rubble - no shaft), rods of rebar sticking out over its torn edge. A
## fallen neighbour opens their shared side (join): one hole. And the warned
## section's cracks (cracks_texture: dark branching lines). No black hole, no
## signal colour: the danger's red is its warning's telegraph alone.
class_name CapitalPit
extends RefCounted

const SHADER := preload("res://art/capital_pit.gdshader")
const DEPTH := 3.2
const REBAR_COLOR := Color(0.25, 0.2, 0.17)
const REBARS := 9
const CRACKS_PIXELS := 256
## 33.11e: the cracks' looks drawn, each mirrored four ways (crack_material).
const CRACK_LOOKS := 4
## The sides by open_sides' order: -x, +x, -z, +z (outward).
const SIDES: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
## The floor below's tint against the room's own (its picture's colour times it).
const BELOW_TINT := 0.9
## A torn hole's quad over the floor (above its painted lines).
const WELL_HIGH := 0.02

static var _grain: ImageTexture
static var _crack_materials: Array[StandardMaterial3D] = []
static var _dust_material: StandardMaterial3D


## The pit of `rect` (room space) - a node at its middle. `broken`: its slab's
## top torn round it, rebar over it, the fallen slab's rubble below (a house's
## floor); false - a clean cut (tier 2's opening draws its own edge). `floor`:
## the room's floor material - the floor below its picture (none: bare concrete).
static func make(rect: Rect2, broken: bool = true, floor: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var quad := PlaneMesh.new()
	quad.size = rect.size
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"size", rect.size)
	material.set_shader_parameter(&"depth", DEPTH)
	material.set_shader_parameter(&"grain", grain())
	material.set_shader_parameter(&"broken", 1.0 if broken else 0.0)
	material.set_shader_parameter(&"open_sides", Vector4.ZERO)
	if floor != null and floor.albedo_texture != null:
		material.set_shader_parameter(&"below", floor.albedo_texture)
		material.set_shader_parameter(&"below_scale", floor.uv1_scale.x if floor.uv1_world_triplanar else 0.5)
		var tint := floor.albedo_color * BELOW_TINT
		material.set_shader_parameter(&"floor_color", Color(tint.r, tint.g, tint.b))
	var well := MeshInstance3D.new()
	well.name = "Well"
	well.mesh = quad
	well.material_override = material
	# A torn hole over what the floor had painted on it (tier 2's aisle lines at
	# 1.2-1.6 cm); a clean opening under its steel edge.
	well.position.y = WELL_HIGH if broken else 0.006
	well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(well)
	if not broken:
		return root
	# Rods of the slab's rebar over its torn edge, bent down a little (each its
	# side's: a fallen neighbour there takes them).
	var rust := StandardMaterial3D.new()
	rust.albedo_color = REBAR_COLOR
	rust.roughness = 0.9
	var half := rect.size * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	for k in REBARS:
		var rod := CylinderMesh.new()
		rod.top_radius = 0.012
		rod.bottom_radius = 0.012
		rod.height = rng.randf_range(0.3, 0.6)
		rod.radial_segments = 5
		rod.material = rust
		var bar := MeshInstance3D.new()
		bar.mesh = rod
		var side := rng.randi_range(0, SIDES.size() - 1)
		var out := Vector3(SIDES[side].x, 0.0, SIDES[side].y)
		var along := rng.randf_range(-0.85, 0.85)
		var edge := Vector3(out.x * half.x, 0.0, out.z * half.y) + Vector3(absf(out.z) * along * half.x, 0.0, absf(out.x) * along * half.y)
		# Over the well (its quad hides what is under it): out of the torn top,
		# tipped down into the dark, its inner end through the quad.
		bar.position = edge - out * (0.12 + rod.height * 0.45) + Vector3(0.0, WELL_HIGH + 0.01, 0.0)
		bar.basis = Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(0.08, 0.3))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.set_meta(&"side", side)
		root.add_child(bar)
	return root


## Pits `a` of `a_rect` and `b` of `b_rect` side by side (35.5): their shared side
## open on both - no edge, no rebar there, the floor below lit on; one hole.
## Nothing for pits apart.
static func join(a: Node3D, a_rect: Rect2, b: Node3D, b_rect: Rect2) -> void:
	for side in SIDES.size():
		var out := SIDES[side]
		var touching := false
		if out.x != 0.0:
			var a_edge := a_rect.end.x if out.x > 0.0 else a_rect.position.x
			var b_edge := b_rect.position.x if out.x > 0.0 else b_rect.end.x
			touching = absf(a_edge - b_edge) < 0.01 and minf(a_rect.end.y, b_rect.end.y) - maxf(a_rect.position.y, b_rect.position.y) > 0.1
		else:
			var a_edge := a_rect.end.y if out.y > 0.0 else a_rect.position.y
			var b_edge := b_rect.position.y if out.y > 0.0 else b_rect.end.y
			touching = absf(a_edge - b_edge) < 0.01 and minf(a_rect.end.x, b_rect.end.x) - maxf(a_rect.position.x, b_rect.position.x) > 0.1
		if touching:
			_open(a, side)
			_open(b, side ^ 1)


## `pit`'s side `side` open: its well's edge gone there, its rebar there taken.
static func _open(pit: Node3D, side: int) -> void:
	var well := pit.get_node_or_null(^"Well") as MeshInstance3D
	if well != null and well.material_override is ShaderMaterial:
		var material := well.material_override as ShaderMaterial
		var sides: Vector4 = material.get_shader_parameter(&"open_sides")
		sides[side] = 1.0
		material.set_shader_parameter(&"open_sides", sides)
	for child in pit.get_children():
		if child.has_meta(&"side") and int(child.get_meta(&"side")) == side:
			child.queue_free()


## The concrete's grain (shared; made at once, no worker thread of a
## NoiseTexture2D left at the game's quit).
static func grain() -> ImageTexture:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		var image := noise.get_seamless_image(128, 128)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


## 33.11e (the author's «дичайшие просадки» in «Капремонт», build task-34): a
## section's cracks' material - one of CRACK_LOOKS looks each mirrored four ways
## (`draw` picks it), made once a game and kept. A StandardMaterial3D's shader
## goes with the last material of its kind and is compiled anew for the next:
## 16-35 ms of a frame in a window at each line's cracks (freed with its fall).
## A line's cracks darken together, one line cracked at a time: shared, reset.
static func crack_material(draw: int) -> StandardMaterial3D:
	if _crack_materials.is_empty():
		for k in CRACK_LOOKS:
			var look := cracks_texture(7919 * (k + 1))
			for mirror in 4:
				var material := StandardMaterial3D.new()
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_texture = look
				material.roughness = 1.0
				material.uv1_scale = Vector3(-1.0 if mirror & 1 else 1.0, -1.0 if mirror & 2 else 1.0, 1.0)
				_crack_materials.append(material)
		# Its shader compiled now (at its rid's first ask), not at the first crack.
		var _shader := _crack_materials[0].get_rid()
	var material := _crack_materials[posmod(draw, _crack_materials.size())]
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
	return material


## The cracks' and falls' dust motes' material (unshaded, their colour by the
## particles'), one kept for the game (crack_material: no shader made anew).
static func dust_material() -> StandardMaterial3D:
	if _dust_material == null:
		_dust_material = StandardMaterial3D.new()
		_dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_material.vertex_color_use_as_albedo = true
		var _shader := _dust_material.get_rid()
	return _dust_material


## A section's cracks: dark branching lines on clear (CRACKS_PIXELS square), by `seed`.
static func cracks_texture(seed: int) -> ImageTexture:
	var image := Image.create_empty(CRACKS_PIXELS, CRACKS_PIXELS, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dark := Color(0.06, 0.055, 0.05, 1.0)
	for _crack in 5:
		var at := Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8)) * CRACKS_PIXELS
		var way := Vector2.from_angle(rng.randf() * TAU)
		var steps := rng.randi_range(60, 140)
		for step in steps:
			way = way.rotated(rng.randf_range(-0.45, 0.45)).normalized()
			at += way * 2.0
			if at.x < 1.0 or at.y < 1.0 or at.x > CRACKS_PIXELS - 2 or at.y > CRACKS_PIXELS - 2:
				break
			var width := 2 if step < steps * 0.6 else 1
			image.fill_rect(Rect2i(int(at.x), int(at.y), width, width), dark)
			# A branch now and then.
			if rng.randf() < 0.025:
				var branch := at
				var turn := way.rotated(rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0))
				for _b in rng.randi_range(10, 30):
					turn = turn.rotated(rng.randf_range(-0.4, 0.4)).normalized()
					branch += turn * 2.0
					if branch.x < 1.0 or branch.y < 1.0 or branch.x > CRACKS_PIXELS - 2 or branch.y > CRACKS_PIXELS - 2:
						break
					image.fill_rect(Rect2i(int(branch.x), int(branch.y), 1, 1), dark)
	return ImageTexture.create_from_image(image)
