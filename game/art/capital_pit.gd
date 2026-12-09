## Rules §8ям.6 (task 31.11, «Капремонт»): the look of a fallen section - the
## shaft of a floor down (capital_pit.gdshader: the eye's ray into a box under
## the hole - the slab's thickness, concrete walls, the floor below lit by the
## hole), its slab's broken lip round it with rods of rebar sticking out. And
## the warned section's cracks (cracks_texture: dark branching lines). No black
## hole, no signal colour: the danger's red is its warning's telegraph alone.
class_name CapitalPit
extends RefCounted

const SHADER := preload("res://art/capital_pit.gdshader")
const DEPTH := 3.2
const LIP := 0.14
const LIP_HIGH := 0.05
const LIP_COLOR := Color(0.38, 0.37, 0.35)
const REBAR_COLOR := Color(0.25, 0.2, 0.17)
const REBARS := 7
const CRACKS_PIXELS := 256

static var _grain: ImageTexture


## The pit of `rect` (room space) - a node at its middle. `broken`: the slab's
## broken lip and rebar round it (a house's floor); false - the well alone (tier
## 2's clean opening draws its own edge, the decree's).
static func make(rect: Rect2, broken: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var quad := PlaneMesh.new()
	quad.size = rect.size
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"size", rect.size)
	material.set_shader_parameter(&"depth", DEPTH)
	material.set_shader_parameter(&"grain", grain())
	var well := MeshInstance3D.new()
	well.name = "Well"
	well.mesh = quad
	well.material_override = material
	well.position.y = 0.006
	well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(well)
	if not broken:
		return root
	# The slab's broken lip round it, a little over the floor.
	var lip := StandardMaterial3D.new()
	lip.albedo_color = LIP_COLOR
	lip.roughness = 1.0
	var half := rect.size * 0.5
	for side: Array in [
		[Vector3(rect.size.x + LIP * 2.0, LIP_HIGH, LIP), Vector3(0.0, 0.0, -half.y - LIP * 0.5)],
		[Vector3(rect.size.x + LIP * 2.0, LIP_HIGH, LIP), Vector3(0.0, 0.0, half.y + LIP * 0.5)],
		[Vector3(LIP, LIP_HIGH, rect.size.y), Vector3(-half.x - LIP * 0.5, 0.0, 0.0)],
		[Vector3(LIP, LIP_HIGH, rect.size.y), Vector3(half.x + LIP * 0.5, 0.0, 0.0)],
	]:
		var box := BoxMesh.new()
		box.size = side[0]
		box.material = lip
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = (side[1] as Vector3) + Vector3(0.0, LIP_HIGH * 0.5, 0.0)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(piece)
	# Rods of the slab's rebar over the edge, bent down a little.
	var rust := StandardMaterial3D.new()
	rust.albedo_color = REBAR_COLOR
	rust.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	for k in REBARS:
		var rod := CylinderMesh.new()
		rod.top_radius = 0.012
		rod.bottom_radius = 0.012
		rod.height = rng.randf_range(0.25, 0.5)
		rod.radial_segments = 5
		rod.material = rust
		var bar := MeshInstance3D.new()
		bar.mesh = rod
		var on_x := rng.randf() < 0.5
		var side_sign := -1.0 if rng.randf() < 0.5 else 1.0
		var along := rng.randf_range(-0.8, 0.8)
		var inward := Vector3(0.0, 0.0, -side_sign) if on_x else Vector3(-side_sign, 0.0, 0.0)
		var edge := Vector3(along * half.x, 0.0, side_sign * half.y) if on_x else Vector3(side_sign * half.x, 0.0, along * half.y)
		bar.position = edge + inward * rod.height * 0.45 + Vector3(0.0, -0.04, 0.0)
		# Lying along its way in, tipped down into the pit.
		bar.basis = Basis.looking_at(inward, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(0.1, 0.35))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bar)
	return root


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
