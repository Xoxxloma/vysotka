## White sparks off an enemy's guard (BruteArmor, EliteShield): a blow of the fists it held, a crack, a break. White: the
## guard's steel, no signal colour. No class_name: preload("res://art/guard_sparks.gd").
extends RefCounted

const SPARK := preload("res://art/guard_spark.tres")
const SPEED := 4.5
const GRAVITY := 14.0
const LIFE := 0.55
## Off a blow: few and short, thrown back the way it came, from the fists' height.
const BLOW := 9
const BLOW_LIFE := 0.3
const BLOW_SPREAD := 40.0
const BLOW_Y := 1.15
const BLOW_RISE := 0.6


## A fist on what guards `body`, `out` metres from its middle: sparks off the `side` it came from (Guards.side_of).
static func blow(body: Node3D, side: Vector3, out: float) -> void:
	var sparks := system(BLOW, BLOW_LIFE)
	sparks.name = "BlowSparks"
	sparks.direction = side + Vector3.UP * BLOW_RISE
	sparks.spread = BLOW_SPREAD
	throw(sparks, body, body.global_position + side * out + Vector3.UP * BLOW_Y)


## `sparks` once from `at`: the room's, not `body`'s - they fall though it dies of it - and gone as they go out.
static func throw(sparks: CPUParticles3D, body: Node3D, at: Vector3) -> void:
	var room := body.get_tree().get_first_node_in_group(Groups.ARENA)
	(room if room != null else body.get_parent()).add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## `amount` sparks at once, out and up from a point, falling, gone in `life`; none till it is told to emit.
static func system(amount: int, life: float) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = maxi(amount, 1)
	sparks.lifetime = life
	sparks.local_coords = false
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = SPEED * 0.5
	sparks.initial_velocity_max = SPEED
	sparks.gravity = Vector3.DOWN * GRAVITY
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.2
	sparks.mesh = SPARK
	sparks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return sparks
