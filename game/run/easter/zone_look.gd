## Task 83.2 (rules §8яяа.2): the Zone's look, apart from its rules (zone_field.gd) -
## the nut (a small hex primitive), an anomaly's light when a nut or the hero found it
## (LIT: an acid yellow-green - no red, the enemies' danger; no teal, the hero's; no
## white noise, the glitch's), the hero's fire after «жарка», a nut's end over each
## kind (thrown aside, burnt, gone), the grass of the overgrown floor, the sounds.
## Every material here is one for all and made before the first frame of the room
## (engineering §7: no shader compiled mid-room): the discs stand there from the build,
## see-through till lit.
## No class_name: preload("res://run/easter/zone_look.gd").
extends RefCounted

## An anomaly's light (the proposal of task 83.2): acid yellow-green.
const LIT := Color(0.74, 0.86, 0.24)
const LIT_ALPHA := 0.42
const LIT_ENERGY := 1.6
const NUT_COLOR := Color(0.52, 0.5, 0.46)
const NUT_RADIUS := 0.08
const NUT_HEIGHT := 0.05
const FIRE := Palette.ORANGE
const FIRE_ENERGY := 2.2
const GRASS := Color(0.3, 0.34, 0.19)
const GRASS_TUFTS := 70
const BLADES := 5
const BLADE := Vector3(0.035, 0.34, 0.035)
## The sounds (SfxPlayer's, by id): the hero in an anomaly, a nut over one.
const STRUCK: Dictionary[StringName, StringName] = {&"meat": &"press_slam", &"fry": &"arson_fire", &"spring": &"pipe_jet"}
const NUT_END: Dictionary[StringName, StringName] = {&"meat": &"press_hiss", &"fry": &"arson_fire", &"spring": &"pipe_jet"}

static var _disc: StandardMaterial3D
static var _nut: StandardMaterial3D
static var _flash: StandardMaterial3D
static var _grass: StandardMaterial3D


## An anomaly's light disc, `radius` m, see-through (set_lit 0) - under `parent` at `at`.
static func disc(parent: Node3D, at: Vector2, radius: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.01
	mesh.radial_segments = 32
	mesh.rings = 1
	mesh.material = _disc_material()
	var node := MeshInstance3D.new()
	node.name = "AnomalyLight"
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(at.x, 0.03, at.y)
	var light := OmniLight3D.new()
	light.name = "Glow"
	light.light_color = LIT
	light.omni_range = radius * 2.2
	light.light_energy = 0.0
	light.visible = false
	light.position = Vector3(0.0, 0.6, 0.0)
	node.add_child(light)
	parent.add_child(node)
	set_lit(node, 0.0)
	return node


## The disc's light now: 0 off, 1 full.
static func set_lit(node: MeshInstance3D, share: float) -> void:
	node.transparency = 1.0 - clampf(share, 0.0, 1.0)
	var light := node.get_node_or_null(^"Glow") as OmniLight3D
	if light != null:
		light.visible = share > 0.0
		light.light_energy = LIT_ENERGY * clampf(share, 0.0, 1.0)


## A nut: a flat six-sided primitive.
static func nut() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = NUT_RADIUS
	mesh.bottom_radius = NUT_RADIUS
	mesh.height = NUT_HEIGHT
	mesh.radial_segments = 6
	mesh.rings = 1
	if _nut == null:
		_nut = StandardMaterial3D.new()
		_nut.albedo_color = NUT_COLOR
		_nut.metallic = 0.7
		_nut.roughness = 0.45
	mesh.material = _nut
	var node := MeshInstance3D.new()
	node.name = "Nut"
	node.mesh = mesh
	return node


## The nut's end over an anomaly of `kind` begins: its sound; «жарка» a flash.
static func nut_end(nut_node: Node3D, kind: StringName) -> void:
	Events.sfx.emit(NUT_END.get(kind, &""), nut_node.global_position)
	if kind == &"fry":
		var flash := MeshInstance3D.new()
		flash.name = "Flash"
		var sphere := SphereMesh.new()
		sphere.radius = 0.25
		sphere.height = 0.5
		sphere.material = _flash_material()
		flash.mesh = sphere
		nut_node.add_child(flash)


## The nut `share` (0..1) through its end of `kind`: «мясорубка» crushes it to nothing,
## «жарка» flares and burns it out; «трамплин» throws it whole (its flight the field's).
static func nut_fading(nut_node: Node3D, kind: StringName, share: float) -> void:
	match kind:
		&"meat":
			nut_node.scale = Vector3.ONE * maxf(1.0 - share, 0.05)
		&"fry":
			var flash := nut_node.get_node_or_null(^"Flash") as Node3D
			if flash != null:
				flash.scale = Vector3.ONE * (0.4 + share * 1.6)
				flash.transparency = share


## The hero in an anomaly of `kind`: its sound.
static func struck(kind: StringName, at: Vector3) -> void:
	Events.sfx.emit(STRUCK.get(kind, &""), at)


## The hero's fire after «жарка»: an orange flicker over him; null stops it.
static func burn(hero: Node3D, on: bool, time: float) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var light := hero.get_node_or_null(^"ZoneFire") as OmniLight3D
	if not on:
		if light != null:
			light.queue_free()
		return
	if light == null:
		light = OmniLight3D.new()
		light.name = "ZoneFire"
		light.light_color = FIRE
		light.omni_range = 2.4
		light.position = Vector3(0.0, 1.0, 0.0)
		hero.add_child(light)
	light.light_energy = FIRE_ENERGY * (0.7 + 0.3 * sin(time * 23.0) * sin(time * 7.0))


## The overgrown floor: tufts of dry grass on the free floor of `layout` by `seed`.
static func grass(parent: Node3D, layout: RoomLayout, seed: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"grass"])
	var blade := BoxMesh.new()
	blade.size = BLADE
	if _grass == null:
		_grass = StandardMaterial3D.new()
		_grass.albedo_color = GRASS
		_grass.roughness = 1.0
	blade.material = _grass
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = blade
	var transforms: Array[Transform3D] = []
	var half := layout.size * 0.5 - Vector2(0.6, 0.6)
	for tuft in GRASS_TUFTS:
		var at := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		if not layout.is_free(at, 0.3):
			continue
		for index in BLADES:
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.15, 0.55))
			basis = basis.scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
			var offset := Vector3(rng.randf_range(-0.12, 0.12), BLADE.y * 0.45, rng.randf_range(-0.12, 0.12))
			transforms.append(Transform3D(basis, Vector3(at.x, 0.0, at.y) + offset))
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var node := MultiMeshInstance3D.new()
	node.name = "Grass"
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## The nut's and the flash's materials drawn once at the room's build, barely seen
## (engineering §7): a node under `parent` the field frees after a few frames.
static func warm(parent: Node3D) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Warm"
	holder.position = Vector3(0.0, -0.2, 0.0)
	var shown := nut()
	holder.add_child(shown)
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.05
	sphere.height = 0.1
	sphere.material = _flash_material()
	flash.mesh = sphere
	flash.transparency = 0.99
	holder.add_child(flash)
	parent.add_child(holder)
	return holder


static func _disc_material() -> StandardMaterial3D:
	if _disc == null:
		_disc = StandardMaterial3D.new()
		_disc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_disc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_disc.albedo_color = Color(LIT.r, LIT.g, LIT.b, LIT_ALPHA)
		_disc.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _disc


static func _flash_material() -> StandardMaterial3D:
	if _flash == null:
		_flash = StandardMaterial3D.new()
		_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash.albedo_color = Color(FIRE.r, FIRE.g, FIRE.b, 0.8)
	return _flash
