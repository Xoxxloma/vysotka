## The fire a Brigade's bottle leaves where it breaks (BrigadeBillet): the shooter's FirePuddle burning the hero
## alone, so the five walk their formation through it and its bar is not burnt down by its own fire. Its time is
## t2boss/fire_sec, its circle the billet's (t2boss/throw_radius).
extends FirePuddle

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/fire_sec": 3.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func burn_sec() -> float:
	return tuned(&"t2boss/fire_sec")


func _ready() -> void:
	super._ready()
	name = "BrigadeFire"
	# Its Brigade down, its fire goes out with its bottles (Brigade._on_died).
	var brigade := source as Brigade if is_instance_valid(source) else null
	if brigade != null and brigade.health != null:
		brigade.health.died.connect(_on_brigade_down, CONNECT_ONE_SHOT)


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
		box.take_hit(HitInfo.make(Shooter.tuned(&"shooter/puddle_damage") * Enemy.damage_scale_of(by), HitInfo.KIND_AREA, by, Vector3.ZERO, 0.0, FIRE_TAG).afar())
