## The look of «Керогаз»'s pool (rules §8яб.8 with §8яд.5в): dark oil on the floor, a white-yellow flame on noise over it
## (ChamberFx.flame_disc) and tongues of it standing out of the oil, white at their root - seen burning at a glance on a
## light floor and on a dark one; faded with the pool's last moments. No class_name:
## preload("res://drum/fire_pool_look.gd").
extends RefCounted

const TONGUE := preload("res://enemies/fx/flame_tongue.gdshader")
## The oil's share of light: near black, a light floor under it gives the flame its dark.
const OIL_ALPHA := 0.88
## The tongues: rings of [share of the pool's radius, how many at REFERENCE_RADIUS, a card's width and height (m)].
const RINGS: Array[Array] = [[0.72, 9, 1.7, 1.35], [0.38, 5, 1.9, 1.8], [0.0, 1, 2.0, 2.1]]
const REFERENCE_RADIUS := 2.0
const TONGUE_FOOT := 0.03
const TONGUE_GLOW := 1.5
## How high they stand in their cards (the shader's `burn`).
const TONGUE_BURN := 1.0
## Its body a clear yellow - near white it read as teeth of ice; its edge the smoke's brown-grey.
const TONGUE_FIRE := Color(1.0, 0.86, 0.45)
const TONGUE_EDGE := Color(0.5, 0.42, 0.24)
## Drawn before all else that is seen through (art bible: danger reads over everything): the enemies' red zones, their bars
## (EnemyHealthBar.PRIORITY) and stars lie over the fire.
const OIL_PRIORITY := -6
const FLAME_PRIORITY := -5
const TONGUE_PRIORITY := -4
## A mire's rim (rules §8яяг): thick tar round the flame, never over it - a flat ring from this share of the radius to
## this one, this much of its thickness high.
const MIRE_IN := 0.88
const MIRE_OUT := 1.07
const MIRE_FLAT := 0.45


## One pool's look: its oil's, its flame's, its tongues' and its mire's materials.
class Pool:
	extends RefCounted

	var oil: StandardMaterial3D
	var flame: ShaderMaterial
	var tongues: ShaderMaterial
	## Null: no mire.
	var tar: StandardMaterial3D

	## The oil (`Floor`), the flame and its tongues, `radius` m, put under `zone`; `mire` - a rim of tar round it.
	static func dress(zone: Node3D, radius: float, mire: bool = false) -> Pool:
		var look := Pool.new()
		var disc := CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.04
		disc.radial_segments = 32
		look.oil = StandardMaterial3D.new()
		look.oil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.oil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.oil.albedo_color = Color(ChamberFx.OIL, OIL_ALPHA)
		look.oil.render_priority = OIL_PRIORITY
		_piece(zone, "Floor", disc, look.oil)
		var flame_disc := ChamberFx.flame_disc(radius)
		look.flame = flame_disc.material_override as ShaderMaterial
		look.flame.render_priority = FLAME_PRIORITY
		zone.add_child(flame_disc)
		look.stand_tongues(zone, radius)
		if mire:
			look.lay_tar(zone, radius)
		return look

	## Its tongues alone (the blast's gulp of them too).
	func stand_tongues(zone: Node3D, radius: float) -> void:
		tongues = ShaderMaterial.new()
		tongues.shader = TONGUE
		tongues.render_priority = TONGUE_PRIORITY
		tongues.set_shader_parameter(&"core_color", ChamberFx.FLAME_CORE)
		tongues.set_shader_parameter(&"fire_color", TONGUE_FIRE)
		tongues.set_shader_parameter(&"edge_color", TONGUE_EDGE)
		tongues.set_shader_parameter(&"glow", TONGUE_GLOW)
		tongues.set_shader_parameter(&"burn", TONGUE_BURN)
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		card.center_offset = Vector3(0.0, 0.5, 0.0)
		for ring: Array in RINGS:
			var share: float = ring[0]
			var most: int = ring[1]
			var width: float = ring[2]
			var height: float = ring[3]
			var count := maxi(roundi(most * radius / REFERENCE_RADIUS), 1) if share > 0.0 else 1
			for index in count:
				var angle := TAU * (index + randf_range(-0.25, 0.25)) / count
				var tongue := _piece(zone, "Tongue", card, tongues)
				tongue.position = Vector3(cos(angle), 0.0, sin(angle)) * radius * share * randf_range(0.9, 1.05)
				tongue.position.y = TONGUE_FOOT
				tongue.scale = Vector3(width * randf_range(0.85, 1.15), height * randf_range(0.85, 1.15), 1.0)
				# The pool may creep: a clock of its own, not its place's.
				tongue.set_instance_shader_parameter(&"own_seed", randf())

	func lay_tar(zone: Node3D, radius: float) -> void:
		var ring := TorusMesh.new()
		ring.inner_radius = radius * MIRE_IN
		ring.outer_radius = radius * MIRE_OUT
		ring.rings = 40
		ring.ring_segments = 10
		tar = StandardMaterial3D.new()
		tar.albedo_color = ChamberFx.OIL
		tar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tar.roughness = 0.15
		tar.render_priority = OIL_PRIORITY
		_piece(zone, "Tar", ring, tar).scale.y = MIRE_FLAT

	static func _piece(zone: Node3D, piece_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
		var piece := MeshInstance3D.new()
		piece.name = piece_name
		piece.mesh = mesh
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(piece)
		return piece

	## Its last moments: `left` s of `fade_sec` left, it fades.
	func fade(left: float, fade_sec: float) -> void:
		var share := left / fade_sec
		oil.albedo_color.a = OIL_ALPHA * share
		if tar != null:
			tar.albedo_color.a = share
		if flame != null:
			flame.set_shader_parameter(&"fade", share)
			tongues.set_shader_parameter(&"burn", TONGUE_BURN * share)
