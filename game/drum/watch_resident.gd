## Rules §8щ.2 (task 21, idea 11; the lead's reading 6) with §8яф.7-8 (task 55):
## «Код вахты»'s resident - the one a drum's shot calls for `life` seconds to
## fight for the hero (they add up: each its own time and strength).
## The creep's model (creep_blades) in the warm toon of the three (AllyLook.warm)
## with a rim of our ochre (Palette.ALLY: an ally's, never the enemies' red),
## no spot under its feet. A simple mind: to the nearest enemy, a blow of
## `damage` every `hit_every` s within REACH of its body - the hero's blow
## (Trophies.blow), inheriting as it lands the modules' damage, the fists', a
## crit by his chance and the strength of the shot that called it (`called`),
## together trophy/watch_code/most at most (Trophies.resident_scale) - no attack
## tokens, none at the hero ever. It has no
## hurtbox: no enemy strikes it, no enemy aims at it; walls stop it, bodies
## do not. With no enemy it keeps by the hero.
class_name WatchResident
extends CharacterBody3D

const GROUP := &"watch_residents"
const MODEL := &"creep_blades"
const HEIGHT := 1.75
const BODY := 0.35
## Its walk (m/s); a blow reaches this far past both bodies.
const SPEED := 4.5
const REACH := 0.6
## With no enemy: by the hero, no nearer than this.
const KEEP_BY := 1.6
const ATTACK := "Thrust_Slash"
const ATTACK_SEC := 0.45
const TAG := &"watch_code"
## Its rim: our ochre, this wide on the screen.
const RIM_COLOR := Palette.ALLY
const RIM_PX := 3.0

var life: float = 5.0
var damage: float = 5.0
var hit_every: float = 1.0
## §8яф.8: the strength of the shot that called it (1 a plain one; an
## overclocked one's, «Встречный план»'s more).
var called: float = 1.0
var hero: Node3D
var effects: ModuleEffects
var look: CharacterVisual
var _hit_left: float = 0.0
var _blows: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = Layers.WORLD
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY
	capsule.height = HEIGHT
	shape.shape = capsule
	shape.position.y = HEIGHT * 0.5
	add_child(shape)
	look = CharacterVisual.new()
	look.name = "Look"
	look.model_name = MODEL
	look.height = HEIGHT
	look.walk_animation = "Sneaky_Walk"
	look.run_animation = "Lean_Forward_Sprint"
	look.run_from = 3.0
	look.turn_self = true
	look.spot_strength = 0.0
	look.spot_radius = 0.0
	look.pinned_animations = PackedStringArray([ATTACK])
	add_child(look)
	if look.has_model():
		dress(look)


## The three's warm toon on its own copies of the materials, our ochre rim over it.
static func dress(visual: CharacterVisual) -> void:
	AllyLook.warm(visual)
	var rim := ShaderMaterial.new()
	rim.shader = ArtToon.INK_SHADER
	rim.set_shader_parameter(&"ink_color", RIM_COLOR)
	rim.set_shader_parameter(&"width_px", RIM_PX)
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon == null:
				toon = mesh.material_override as ShaderMaterial
			if toon == null or toon.shader != ArtToon.TOON_SHADER:
				continue
			# None of the enemies' red off the creep's own paint (its marks, its
			# blades' edges): its hues to the three's warm grey, no signal kept.
			toon.set_shader_parameter(&"keep_hue", 0.0)
			toon.set_shader_parameter(&"signal_saturation", 1.0)
			toon.set_shader_parameter(&"signal_glow", 0.0)
			toon.next_pass = rim


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	_hit_left = maxf(_hit_left - delta, 0.0)
	var here := Enemy.flat(global_position)
	var target := _nearest(here)
	var way := Vector3.ZERO
	if target != null:
		var to := Enemy.flat(target.global_position) - here
		var body: Variant = target.get(&"body_radius")
		var reach := BODY + (float(body) if body != null else 0.4) + REACH
		if to.length() > reach:
			way = to.normalized()
		elif _hit_left <= 0.0:
			_strike(target, to)
		if look != null and to.length() > 0.01:
			look.face(to)
	elif is_instance_valid(hero):
		var to := Enemy.flat(hero.global_position) - here
		if to.length() > KEEP_BY:
			way = to.normalized()
	velocity = way * SPEED
	if look != null and way.length() > 0.0:
		look.face(way)
	move_and_slide()


## Blows it has struck.
func blows() -> int:
	return _blows


func _nearest(here: Vector3) -> Node3D:
	if not is_instance_valid(effects):
		return null
	var best: Node3D = null
	var best_distance := INF
	for enemy in effects.targets():
		var distance := Enemy.flat(enemy.global_position).distance_to(here)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


func _strike(target: Node3D, to: Vector3) -> void:
	_hit_left = hit_every
	_blows += 1
	var crit := Trophies.crit_roll()
	Trophies.blow(hero, target, damage * Trophies.resident_scale(called, crit), to.normalized() if to.length() > 0.01 else Vector3.FORWARD, 2.0, TAG, crit)
	if look != null:
		look.play_action(ATTACK, ATTACK_SEC)
