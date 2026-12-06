## Rules §8ц.3 with the critic's §8ц.7 (task 21, idea 8): the house's guard
## against the module the hero fires most (HouseMemory.module_answer) - on
## house/guard_share of the run's creeps, shooters and shock-workers, drawn as
## each comes in (WaveDirector). On the enemy: its meta META (the module), a
## mark on its body of primitives and the props of the house (no red), a grey
## ring round its red spot. What each guard does is the drum's (ModuleEffects)
## and the hero's (the casing):
## - stun «Помеха»: screened implants - never stunned by it;
## - chain «Разрядник»: grounded - the discharge never jumps to them nor hurts;
## - arson «Керогаз»: fireproof - never burn;
## - lunge «Стриж»: steady - the lunge's blow x0.5, never knocked;
## - heartburst «Синтез Корчатова»: in helmets - the blast x0.5;
## - casing «Панцирь»: armour-piercing - their blow goes through the casing.
class_name HouseGuard
extends RefCounted

const META := &"house_guard"
## The roles a guard goes on.
const ROLES: Array[StringName] = [&"creep", &"shooter", &"shock"]
const MARK_NAME := "HouseGuardMark"
const RING_NAME := "HouseGuardRing"
const COLOR_STEEL := Color(0.52, 0.54, 0.57)
const COLOR_ASBESTOS := Color(0.62, 0.62, 0.6)
const COLOR_CABLE := Color(0.08, 0.08, 0.09)
const COLOR_RING := Color(0.6, 0.62, 0.66)
const HALF := 0.5


## The guard of `node` (an enemy, a hit's source): the module, &"" with none.
static func of(node: Variant) -> StringName:
	if node == null or not is_instance_valid(node) or node is not Node:
		return &""
	return StringName((node as Node).get_meta(META, &""))


## True when `node` is guarded against `module`.
static func against(node: Variant, module: StringName) -> bool:
	return module != &"" and of(node) == module


## The guard `module` put on `enemy` (before or after it enters the tree): the
## meta, its mark and the ring.
static func put(enemy: Node3D, module: StringName) -> void:
	enemy.set_meta(META, module)
	var visual := enemy.get(&"visual") as Node3D
	var holder: Node3D = visual if visual != null else enemy
	var mark := _mark(module)
	if mark != null:
		mark.name = MARK_NAME
		holder.add_child(mark)
	var ring := MeshInstance3D.new()
	ring.name = RING_NAME
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	torus.material = _material(COLOR_RING, true)
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.03, 0.0)
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enemy.add_child(ring)


## A body's mark of `module`'s guard (primitives at a figure's heights).
static func _mark(module: StringName) -> Node3D:
	var root := Node3D.new()
	match module:
		&"stun":
			# A steel collar.
			root.add_child(_torus(Vector3(0.0, 1.45, 0.0), 0.11, 0.17, COLOR_STEEL))
		&"chain":
			# A cable from the belt to the floor.
			var cable := _box(Vector3(0.04, 0.95, 0.04), COLOR_CABLE)
			cable.position = Vector3(0.18, 0.48, 0.12)
			cable.rotation.z = 0.25
			root.add_child(cable)
		&"arson":
			# A grey asbestos cape over the shoulders and back.
			var cape := _box(Vector3(0.6, 0.75, 0.05), COLOR_ASBESTOS)
			cape.position = Vector3(0.0, 1.05, 0.2)
			root.add_child(cape)
		&"lunge":
			# Shoulder pads (the wide stance is the pads' look).
			for side: float in [-1.0, 1.0]:
				var pad := _box(Vector3(0.18, 0.08, 0.22), COLOR_STEEL)
				pad.position = Vector3(0.27 * side, 1.4, 0.0)
				root.add_child(pad)
		&"heartburst":
			# A helmet.
			var helmet := MeshInstance3D.new()
			var dome := SphereMesh.new()
			dome.radius = 0.17
			dome.height = 0.17
			dome.is_hemisphere = true
			dome.material = _material(COLOR_STEEL)
			helmet.mesh = dome
			helmet.position = Vector3(0.0, 1.72, 0.0)
			root.add_child(helmet)
		&"casing":
			# A spike on the fist.
			var spike := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.05
			cone.height = 0.16
			cone.material = _material(COLOR_STEEL)
			spike.mesh = cone
			spike.position = Vector3(0.32, 0.95, -0.18)
			spike.rotation.x = -PI * 0.5
			root.add_child(spike)
		_:
			return null
	return root


static func _torus(at: Vector3, inner: float, outer: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.material = _material(color)
	node.mesh = torus
	node.position = at
	return node


static func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _material(color)
	node.mesh = box
	return node


static func _material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
