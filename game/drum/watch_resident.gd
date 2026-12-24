## «Код вахты»'s resident (rules §8щ.2 with §8яф.7-8): a drum's shot calls it for `life` s to fight for the hero - the creep's
## model in the three's warm toon (AllyLook.warm), a Palette.ALLY rim, no spot. Its blow is the hero's (Trophies.blow, at most
## Trophies.resident_scale); no attack tokens; no hurtbox: no enemy strikes or aims at it. Walls stop it, bodies do not.
class_name WatchResident
extends CharacterBody3D

const GROUP := &"watch_residents"
const MODEL := &"creep_blades"
const HEIGHT := 1.75
const BODY := 0.35
## Its walk (m/s); a blow reaches this far past both bodies.
const SPEED := 4.5
const REACH := 0.6
## With no enemy: its place round the hero this far from him.
const KEEP_BY := 2.2
## Its place round a target: the ring this much inside its blow's reach; the side
## the hero stands on left free this wide (degrees) - the six share the rest.
const RING_INSIDE := 0.3
const HERO_GAP_DEG := 80.0
## Near enough to its place: it stands. Nearer the ring than this it walks round
## it; a turn smaller than this (degrees) it walks straight.
const ARRIVE := 0.2
const ROUND_FROM := 0.5
const ROUND_MIN_DEG := 35.0
## A wall between it and its place (it slides on it with the target in reach, or
## by the hero): it stands this long before it tries again.
const HOLD_SEC := 0.5
const ATTACK := "Thrust_Slash"
const ATTACK_SEC := 0.45
const TAG := &"watch_code"
## Its rim: Palette.ALLY, this wide on the screen.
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
## Its place of Trophies.RESIDENT_PLACES, given by turn so several never run into one figure (the standing ones' differ);
## its blow waits for no place.
var place: int = 0
var _hit_left: float = 0.0
var _blows: int = 0
var _hold_left: float = 0.0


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
	# One of ours: no spot under him (§10.8: the spot's decal is the enemies' red, even at strength 0).
	look.spot_kind = CharacterVisual.SpotKind.NONE
	look.pinned_animations = PackedStringArray([ATTACK])
	add_child(look)
	if look.has_model():
		dress(look)


## The three's warm toon on its own copies of the materials, the Palette.ALLY rim over it.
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
	_hold_left = maxf(_hold_left - delta, 0.0)
	var here := Flat.of(global_position)
	var target := _nearest(here)
	var way := Vector3.ZERO
	# Near what it keeps by (the target in reach, the hero's ring): a wall may hold it.
	var near := false
	var face := Vector3.ZERO
	if target != null:
		var centre := Flat.of(target.global_position)
		var to := centre - here
		var reach := BODY + ((target as Enemy).body_radius if target is Enemy else 0.4) + REACH
		near = to.length() <= reach
		if near and _hit_left <= 0.0:
			_strike(target, to)
		var ring := maxf(reach - RING_INSIDE, BODY)
		way = way_to_place(here, centre, centre + target_side(centre, place) * ring, ring)
		face = to if near else way
	elif is_instance_valid(hero):
		var centre := Flat.of(hero.global_position)
		near = centre.distance_to(here) <= KEEP_BY + 1.0
		way = way_to_place(here, centre, centre + Trophies.place_side(place) * KEEP_BY, KEEP_BY)
		face = way
	if near and _hold_left > 0.0:
		way = Vector3.ZERO
	velocity = way * SPEED
	if look != null and face.length() > 0.01:
		look.face(face)
	move_and_slide()
	if near and way != Vector3.ZERO and is_on_wall():
		_hold_left = HOLD_SEC


## Where its place `index` lies off a target at `centre`: a unit way. The side the
## hero stands on stays free (HERO_GAP_DEG); the places share the rest by turn - the
## first two at his flanks, the next two farther round, the last two behind it.
func target_side(centre: Vector3, index: int) -> Vector3:
	var to_hero := Vector3.BACK
	if is_instance_valid(hero):
		var off := Flat.of(hero.global_position) - centre
		if off.length() > 0.05:
			to_hero = off.normalized()
	var step := (360.0 - HERO_GAP_DEG) / float(Trophies.RESIDENT_PLACES)
	var turn := HERO_GAP_DEG * 0.5 + step * (float(index >> 1) + 0.5)
	return to_hero.rotated(Vector3.UP, deg_to_rad(turn if index % 2 == 0 else -turn))


## The way (a unit, or none: it stands) from `here` to its place `goal` on the ring
## `ring` round `centre`: straight from afar or for a small turn, else round the
## ring - never through the one in its middle.
static func way_to_place(here: Vector3, centre: Vector3, goal: Vector3, ring: float) -> Vector3:
	var to_goal := goal - here
	if to_goal.length() <= ARRIVE:
		return Vector3.ZERO
	var out := here - centre
	var far := out.length()
	if far < 0.01 or far > ring + ROUND_FROM:
		return to_goal.normalized()
	var turn := out.signed_angle_to(goal - centre, Vector3.UP)
	if absf(turn) < deg_to_rad(ROUND_MIN_DEG):
		return to_goal.normalized()
	var along := out.normalized().rotated(Vector3.UP, signf(turn) * PI * 0.5)
	return (along + out.normalized() * clampf((ring - far) / maxf(ring, 0.01), -1.0, 1.0)).normalized()


## Blows it has struck.
func blows() -> int:
	return _blows


func _nearest(here: Vector3) -> Node3D:
	if not is_instance_valid(effects):
		return null
	var best: Node3D = null
	var best_distance := INF
	for enemy in effects.targets():
		var distance := Flat.of(enemy.global_position).distance_to(here)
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
