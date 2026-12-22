## Rules §8ях.4 (task 71, S3; the author's `tasks/tier3.md`): a clerk of «Отдел»,
## tier 3's crowd. The creep's body and blow (its windup zone on the floor, the
## lunge, a punch in the windup cuts it - `dept/stagger`), on its own numbers:
## Creep's chase - a melee token near the hero, else circling him. Never an elite
## (§8ях.3).
##
## Task 75.2 (the author on task-74: «отдел не делает вообще ничего, атаки если и
## есть то ультра медленные и я по моему от них не получил ни единого урона»; 66
## killed, one touch): its lunge aimed at the hero: its zone follows him the first
## `dept/track` of the windup, then stands; aimed where he will be at the middle of
## the lunge, `dept/lead` of his move (0 - where he stands): a hero who walks on is
## struck, one who turns or dashes in the last moment is not.
##
## Task 94 (the author: «может просто тройку разобьем на одиночек и у них будет три
## модели вместо одной и сделаем их сильнее крипов яруса 2 процентов на 20-30»;
## then «можно прибавить процентов 10хп»; the critic's B1, .logs/critic/t94/report_b.md):
## no threes - each clerk a single creep of tier 3 on one of the three models
## (DepartmentLook), against tier 2's shock-worker through his life (91 health, blow
## 20.7, rest 0.35): `dept/hp` 62 (×t3/enemy_hp 1.55 = 96, no longer a one-series
## role), `dept/damage` 19 (×1.35 = 25.65), `dept/recovery` 0.28, `dept/speed` 6.9
## (below the hero's 7, as the shock-worker's §8т.3), `dept/windup` 0.42 as it was.
##
## Knobs by the rules' names (`dept/*`, §8ях.4).
class_name Department
extends Creep

const ROLE := &"department"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"dept/hp": 62.0,
	&"dept/speed": 6.9,
	&"dept/damage": 19.0,
	&"dept/windup": 0.42,
	&"dept/recovery": 0.28,
	&"dept/stagger": 0.6,
	&"dept/lead": 0.5,
	&"dept/track": 0.25,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"dept/damage"]
## The creep's keys read as these (its body, its blow).
const KEY_MAP: Dictionary[StringName, StringName] = {
	&"creep/hp": &"dept/hp",
	&"creep/speed": &"dept/speed",
	&"creep/damage": &"dept/damage",
	&"creep/windup": &"dept/windup",
	&"creep/recovery": &"dept/recovery",
	&"creep/stagger": &"dept/stagger",
}


func _init() -> void:
	role = ROLE


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The creep's keys as its own; the damage of its blow scaled as an enemy's own
## role's (Enemy.tune reads the role's prefix: «Злые», §8яу.39).
func tune(key: StringName) -> float:
	var own: StringName = KEY_MAP.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"dept/hp")


## §8ях.3: «Отдел» is never an elite.
func make_elite() -> void:
	pass


func _tick(delta: float) -> void:
	# Task 75.2: the windup follows the hero its first dept/track.
	if state == State.WINDUP and has_live_target() and windup_left() > tune(&"creep/windup") - tune(&"dept/track"):
		_aim_lunge()
	var was := state
	super._tick(delta)
	if was == State.WINDUP and state == State.LUNGE:
		var look := _look()
		if look != null and look.has_method(&"strike"):
			look.call(&"strike", tune(&"creep/lunge_duration"))


## Task 75.2: the lunge aimed `dept/lead` of the way the hero goes till the middle of the lunge.
func _windup_direction() -> Vector3:
	var here := Flat.of(target.global_position)
	var body := target as CharacterBody3D
	if body != null:
		var going := Vector3(body.velocity.x, 0.0, body.velocity.z)
		var ahead := maxf(windup_left(), 0.0) + tune(&"creep/lunge_duration") * 0.5
		here += going * ahead * clampf(tune(&"dept/lead"), 0.0, 1.5)
	var way := here - Flat.of(global_position)
	return way.normalized() if way.length() > 0.05 else direction_to_target()


func _look() -> Node:
	return visual.get_node_or_null(^"Look") if visual != null else null
