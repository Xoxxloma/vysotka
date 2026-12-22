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
const COLOR_RING := Color(0.6, 0.62, 0.66)
const HALF := 0.5
const MARK := preload("res://art/house_guard_mark.gd")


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
	var visual := (enemy as Enemy).visual if enemy is Enemy else null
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


## A body's mark of `module`'s guard (task 64.6: on the model's bones, art/house_guard_mark.gd);
## null for a module with none.
static func _mark(module: StringName) -> Node3D:
	return MARK.make(module)


static func _material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
