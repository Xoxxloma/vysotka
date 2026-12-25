## A clerk of «Отдел», tier 3's crowd (§8ях.4): a single tier 3 creep on one of three models (DepartmentLook) on its
## own `dept/*` knobs, slower than the hero (§8т.3), never elite (§8ях.3). Its lunge is aimed: the zone tracks him
## for `dept/track`, `dept/lead` ahead of his move - walking on gets hit, a late turn or dash does not.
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
## How a tier scales its knobs (Knob, Tiers): the health and the blows; its health ×<tier>/enemy_hp, not the creep's:
## a single a quarter stronger than tier 2's shock-worker.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"dept/hp": Knob.TIER_HP,
	&"dept/damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"dept/damage"]
## Its own sounds of its states: a stapler cocked, its folders swung (docs/sound-bible.md §2).
const STATE_SOUNDS_OWN: Dictionary[State, StringName] = {
	State.WINDUP: &"clerk_windup", State.LUNGE: &"clerk_lunge", State.FEINT: &"clerk_feint",
}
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
	super()
	role = ROLE
	hit_sound = &"clerk_hit"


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
	# The windup follows the hero its first dept/track.
	if state == State.WINDUP and has_live_target() and windup_left() > tune(&"creep/windup") - tune(&"dept/track"):
		_aim_lunge()
	var was := state
	super._tick(delta)
	if was == State.WINDUP and state == State.LUNGE:
		var look := _look()
		if look != null:
			look.strike(tune(&"creep/lunge_duration"))


## The lunge aimed `dept/lead` of the way the hero goes till the middle of the lunge.
func _windup_direction() -> Vector3:
	var here := Flat.of(target.global_position)
	var body := target as CharacterBody3D
	if body != null:
		var going := Vector3(body.velocity.x, 0.0, body.velocity.z)
		var ahead := maxf(windup_left(), 0.0) + tune(&"creep/lunge_duration") * 0.5
		here += going * ahead * clampf(tune(&"dept/lead"), 0.0, 1.5)
	var way := here - Flat.of(global_position)
	return way.normalized() if way.length() > 0.05 else direction_to_target()


func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS_OWN


func _look() -> Tier3Look:
	return visual.get_node_or_null(^"Look") as Tier3Look if visual != null else null
