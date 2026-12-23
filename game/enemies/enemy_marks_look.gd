## An enemy's marks (rules §7, §10.8): the red disc on the floor where it is about to appear, an elite's red body
## and the augmentation's bar across its shoulders. Its enemy builds them (MARKS_LOOK) and gives their colours.
extends RefCounted


## The mark of an enemy about to appear, `radius` wide, in `color` (the danger's red), seen through a column.
static func spawn_mark(radius: float, color: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	# One for all, kept (Telegraph.mark_material, engineering §11.1).
	disc.material = Telegraph.mark_material(color)
	var mark := MeshInstance3D.new()
	mark.name = "SpawnMark"
	mark.mesh = disc
	mark.position = Vector3(0.0, 0.03, 0.0)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return mark


## §7: an elite's body, its `base` reddened, glowing `glow` times as bright (no gold: art bible §2).
static func elite_red(base: BaseMaterial3D, glow: float) -> StandardMaterial3D:
	var red := StandardMaterial3D.new()
	red.albedo_color = base.albedo_color.lerp(Palette.DANGER, 0.5) if base != null else Palette.DANGER
	red.roughness = 0.5
	red.emission_enabled = true
	red.emission = Palette.DANGER
	red.emission_energy_multiplier = glow
	return red


## The augmentation: a bar of red light across the shoulders of a body `local_radius` wide in the model's own
## measure (a body grown whole is scaled with it, §8ж.4).
static func augmentation(local_radius: float) -> MeshInstance3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Palette.DANGER
	var bar := BoxMesh.new()
	bar.size = Vector3(local_radius * 2.6, 0.12, 0.12)
	bar.material = glow
	var shoulders := MeshInstance3D.new()
	shoulders.name = "Augmentation"
	shoulders.mesh = bar
	shoulders.position = Vector3(0.0, 1.5, local_radius)
	shoulders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shoulders
