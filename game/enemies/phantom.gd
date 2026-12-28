## A phantom of psychosis (§8в.12): a real enemy drawn as a bad signal (art/band_shift.gd: a dark body in bands
## with cuts of static, static for a head; art/phantom_stutter.gd: its gait in jumps) with its red spot, eyes and outline;
## whole and still through a breakdown. Rides
## under phantom_creep.tscn and phantom_shooter.tscn, so the waves and the boss's whistle bring it as their scene.
class_name Phantom
extends Node3D

## On the enemy: it is a phantom (is_phantom).
const META := &"phantom"
const GROUP := &"phantoms"
const SCENE_CREEP := "res://enemies/phantom_creep.tscn"
const SCENE_SHOOTER := "res://enemies/phantom_shooter.tscn"
const SHELL_GROW := 0.06
const SHELL_HEIGHT := 1.9
const SHELL_Y := 0.95
const LIGHT_Y := 1.0
const LIGHT_RANGE := 1.6
const LIGHT_ENERGY := 0.45
## Seeds apart: phantoms made one after another never jerk in step.
const SEEDS := 997
const STATIC := preload("res://art/static_look.gd")
const BANDS := preload("res://art/band_shift.gd")

## The meshes in the bad signal: its body's and its silhouette's copies (with no model: the capsule's shell).
var _bodies: Array[MeshInstance3D] = []
var _shell: MeshInstance3D
var _stutter: PhantomStutter
var _light: OmniLight3D
var _glowing: bool = true
var _dead: bool = false


## True for an enemy that is a phantom.
static func is_phantom(enemy: Node) -> bool:
	return enemy != null and enemy.has_meta(META)


## The scene of a phantom: the shooter's (`shooter`) or the creep's.
static func scene(shooter: bool) -> PackedScene:
	return load(SCENE_SHOOTER if shooter else SCENE_CREEP) as PackedScene


func _enter_tree() -> void:
	var enemy := get_parent()
	if enemy != null:
		enemy.set_meta(META, true)
		if enemy is Enemy:
			(enemy as Enemy).keeps_company = false
			# §8яд.5б: its bar in the glitch's colour while it glows.
			(enemy as Enemy).bar_glitch = is_glowing
		if enemy is Node3D:
			Events.sfx.emit(&"phantom_appear", (enemy as Node3D).global_position)
	add_to_group(GROUP)


func _ready() -> void:
	name = "Phantom"
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = Palette.GLITCH
	_light.omni_range = LIGHT_RANGE
	_light.light_energy = LIGHT_ENERGY
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, LIGHT_Y, 0.0)
	add_child(_light)
	var health := get_parent().get_node_or_null(^"Health") as Health if get_parent() != null else null
	if health != null:
		health.died.connect(_on_died)
	# Its look stands above it in the scene: its model is in.
	var look := SkinShell.look_of(get_parent())
	if look != null and look.has_model():
		_dress(look)
	else:
		_add_shell()


func _process(_delta: float) -> void:
	_show(not _dead and not PsychosisLive.breaking(get_tree()))


## True while it is a running signal (alive, not in a breakdown).
func is_glowing() -> bool:
	return _glowing


## The meshes of its body in the bad signal (the model's, or the capsule's shell).
func bodies() -> Array[MeshInstance3D]:
	return _bodies.filter(func(mesh: MeshInstance3D) -> bool: return is_instance_valid(mesh) and not SeeThrough.is_copy(mesh))


func _dress(look: CharacterVisual) -> void:
	_bodies = BANDS.dress(look.model, float(get_instance_id() % SEEDS))
	look.overlay_twin = BANDS.twin
	_stutter = PhantomStutter.new(look, _bodies, get_instance_id() % SEEDS)
	look.skeleton.add_child(_stutter)
	var enemy := get_parent() as Enemy
	if enemy != null and enemy.warmup:
		# Drawn once ahead of a fight (EnemyWarmup): a hit's flash has a shifted shader of its own.
		look.flash()


## No model: a shell of static over the capsule.
func _add_shell() -> void:
	var enemy := get_parent() as Enemy
	var capsule := CapsuleMesh.new()
	capsule.radius = (enemy.body_radius if enemy != null else 0.4) + SHELL_GROW
	capsule.height = SHELL_HEIGHT
	_shell = MeshInstance3D.new()
	_shell.name = "Shell"
	_shell.mesh = capsule
	_shell.material_override = STATIC.body_material()
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.position = Vector3(0.0, SHELL_Y, 0.0)
	add_child(_shell)
	_bodies.append(_shell)


func _show(on: bool) -> void:
	var changed := on != _glowing
	_glowing = on
	if _shell != null:
		_shell.visible = on
	for mesh in _bodies:
		if not is_instance_valid(mesh) or mesh == _shell:
			continue
		# The toon switch (F-key) dresses every mesh of a model: the bad signal keeps its own.
		var worn := BANDS.dead_material() if _dead else BANDS.body_material()
		if not SeeThrough.is_copy(mesh) and mesh.material_override != worn:
			mesh.material_override = worn
	if changed:
		BANDS.set_live(_bodies, BANDS.GONE if _dead else (BANDS.SIGNAL if on else BANDS.STILL))
	if not _dead and _stutter != null:
		_stutter.live = on
	if _light != null:
		_light.visible = on


func _on_died(_hit: HitInfo) -> void:
	_dead = true
	if _stutter != null and is_instance_valid(_stutter):
		_stutter.end()
	_glowing = true
	_show(false)
