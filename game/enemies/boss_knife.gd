## A knife of the Triple-Faced's cook (rules §7а: a fan of five, 14 m/s): it
## flies as a rivet does - stopped by walls and by the hero, through enemies on
## their feet - and hurts as a knife (HitInfo tag KNIFE_TAG).
class_name BossKnife
extends Rivet

const KNIFE_GROUP := &"boss_knives"
const KNIFE_TAG := &"knife"


func _ready() -> void:
	super._ready()
	name = "Knife"
	add_to_group(KNIFE_GROUP)


func _strike(box: Hurtbox) -> void:
	var by: Node = source if is_instance_valid(source) else null
	box.take_hit(HitInfo.make(damage, HitInfo.KIND_CONTACT, by, direction, 0.0, KNIFE_TAG))
