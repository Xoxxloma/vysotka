## Rules §8яц.2 (task 59, the lead on the hall's corners: the star's spokes at a
## hero in a corner drawn in by its things to 0.4-0.6 m, the foreman 1.3-1.6 m off
## him, unbitten): while the star runs, the foreman shoves a hero nearer him than
## t2boss/star_push_from straight away from him - a push as the chain's knockback
## (t2boss/chain_knockback), no damage, once in PUSH_SEC at most. The workers and
## the star's middle stay where they are. The Brigade's child "StarPush".
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/star_push_from": 2.2,
}
const PUSH_SEC := 0.5

var brigade: Brigade
## The shoves so far (tests, the record).
var pushes: int = 0
var _left: float = 0.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	name = "StarPush"
	brigade = get_parent() as Brigade
	tuned(&"t2boss/star_push_from")


func _physics_process(delta: float) -> void:
	_left = maxf(_left - WorldTime.delta(self, delta), 0.0)
	if brigade == null or _left > 0.0 or brigade.form != Brigade.Form.STAR or not brigade.running or not brigade.is_active():
		return
	var boss := brigade.foreman()
	var hero := brigade.target
	if not is_instance_valid(boss) or not is_instance_valid(hero) or not hero.has_method(&"apply_knockback"):
		return
	var away := Vector3(hero.global_position.x - boss.global_position.x, 0.0, hero.global_position.z - boss.global_position.z)
	if away.length() >= tuned(&"t2boss/star_push_from"):
		return
	_left = PUSH_SEC
	pushes += 1
	hero.call(&"apply_knockback", (away.normalized() if away.length() > 0.01 else Vector3.BACK) * Brigade.tuned(&"t2boss/chain_knockback"))
