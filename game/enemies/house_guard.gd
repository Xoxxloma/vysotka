## The house's guard against the module the hero fires most (§8ц.3, §8ц.7; HouseMemory.module_answer): on
## house/guard_share of creeps, shooters and shock-workers as they come in. Marked on the body, a grey ring round
## its red spot; the guard's effect lives in ModuleEffects and the casing.
class_name HouseGuard
extends RefCounted

## The roles a guard goes on.
const ROLES: Array[StringName] = [&"creep", &"shooter", &"shock"]
const MARK_NAME := "HouseGuardMark"
const RING_NAME := "HouseGuardRing"
const COLOR_RING := Color(0.6, 0.62, 0.66)
const HALF := 0.5
const MARK := preload("res://art/house_guard_mark.gd")
## §8ц.3: the share of creeps, shooters and shock-workers a guard goes on (F1, §8ц.5).
const SHARE_KEY := &"house/guard_share"
const TUNING: Dictionary[StringName, float] = {&"house/guard_share": 0.3}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Registers the guard's knobs (F1 lists them from the run's start; HouseMemory.register).
static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The guard of `node` (an enemy, a hit's source; Actor.house_guard): the module, &"" with none.
static func of(node: Variant) -> StringName:
	if not is_instance_valid(node) or node is not Actor:
		return &""
	return (node as Actor).house_guard


## True when `node` is guarded against `module` (Actor.guarded_against).
static func against(node: Variant, module: StringName) -> bool:
	return Actor.guarded_against(node, module)


## The guard `module` put on `enemy` (before or after it enters the tree): Actor.house_guard, its mark and the
## ring.
static func put(enemy: Node3D, module: StringName) -> void:
	if enemy is Actor:
		(enemy as Actor).house_guard = module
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


## A body's mark of `module`'s guard (on the model's bones, art/house_guard_mark.gd); null for a module with none.
static func _mark(module: StringName) -> Node3D:
	return MARK.make(module)


static func _material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
