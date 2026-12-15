## Task 59.8 (the author on build task-58: «они бросают гранату и горит огонь»): the
## fire a Brigade's bottle leaves where it breaks (BrigadeBillet) - the shooter's
## FirePuddle, its look, its time and its burn on its knobs (shooter/puddle_sec,
## shooter/puddle_tick, shooter/puddle_damage) - burning the hero alone: the
## Brigade's five walk their formation through it, and its bar (every hit on a
## worker) is not to be burnt down by its own fire.
extends FirePuddle


func _ready() -> void:
	super._ready()
	name = "BrigadeFire"
	# Its Brigade down, its fire goes out with its bottles (Brigade._on_died).
	var bar: Variant = source.get(&"health") if is_instance_valid(source) else null
	if bar is Health:
		(bar as Health).died.connect(_on_brigade_down, CONNECT_ONE_SHOT)


func _on_brigade_down(_hit: HitInfo) -> void:
	if not is_out():
		_go_out()


## One tick of the fire on the hero in it.
func burn() -> void:
	if is_out():
		return
	var by: Node = source if is_instance_valid(source) else null
	for box in FirePuddle.victims(get_world_3d(), centre, radius, outline):
		if box.collision_layer & Layers.PLAYER_HURTBOX == 0:
			continue
		box.take_hit(HitInfo.make(Shooter.tuned(&"shooter/puddle_damage") * Enemy.damage_scale_of(by), HitInfo.KIND_AREA, by, Vector3.ZERO, 0.0, FIRE_TAG))
