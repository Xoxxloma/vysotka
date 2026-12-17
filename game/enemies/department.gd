## Rules §8ях.4 (task 71, S3; the author's `tasks/tier3.md`): a clerk of «Отдел»,
## tier 3's crowd. The creep's body and blow (its windup zone on the floor, the
## lunge, a punch in the windup cuts it - `dept/stagger`), on its own numbers;
## while its squad (DepartmentSquad) holds two of them at least it fights only
## in it: stands on its spot round the hero, the windup `dept/windup` 1.08 s
## (frame 27 of `Department_Strike`, the lead's 71) begun with its others in one
## frame, the blow at once, no token of its own. Left alone - a creep (Creep's
## circling and tokens). Never an elite (§8ях.3).
##
## Knobs by the rules' names (`dept/*`, §8ях.4); the numbers the plan of task 71
## (.logs/critic/t71/plan.md, S3) where it has them, else §8ях.4.
class_name Department
extends Creep

const ROLE := &"department"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"dept/hp": 40.0,
	&"dept/speed": 6.6,
	&"dept/damage": 10.0,
	&"dept/windup": 1.08,
	&"dept/recovery": 1.0,
	&"dept/stagger": 0.6,
	&"dept/ring": 2.2,
	&"dept/gather": 2.5,
	&"dept/strike_from": 3.0,
	&"dept/cooldown": 2.5,
	# Task 71, the lead (tier 3's elites): a squad with an elite winds up shorter.
	&"dept/elite_windup": 0.8,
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

## Its squad while it holds; null alone.
var squad: DepartmentSquad
## Its place in its squad as it joined (0..2; the look's model), -1 never in one.
var _squad_index: int = -1
## The physics frame its squad's windup began (its timer runs from the next).
var _windup_frame: int = -1
## Squad windups it began (tests, the record).
var squad_windups: int = 0


func _init() -> void:
	role = ROLE


## A dept/* knob's value (the squad reads them).
static func knob(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func _enter_tree() -> void:
	# Before its children (the look reads squad_index() entering the tree).
	# A copier's copy is alone (§8ях.7): no squad.
	if squad == null and _squad_index < 0 and get_parent() != null and not has_meta(COPY_META):
		squad = DepartmentSquad.join(self, get_parent())
		_squad_index = squad.members.find(self)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The creep's keys as its own; the damage of its blow scaled as an enemy's own
## role's (Enemy.tune reads the role's prefix: «Злые», §8яу.39).
func tune(key: StringName) -> float:
	var own: StringName = KEY_MAP.get(key, key)
	if own == &"dept/windup" and (is_elite or (in_squad() and squad.has_elite())):
		own = &"dept/elite_windup"
	var value := super.tune(own)
	if String(own).begins_with("dept/") and LADDER.is_dealt(own):
		value *= LADDER.angry()
	return value


func _max_hp() -> float:
	return tune(&"dept/hp")


## 0..2 - which of the three it is in its squad (the look's model); -1 never in one.
func squad_index() -> int:
	return _squad_index


## True while it fights in a squad of two at least.
func in_squad() -> bool:
	return squad != null and is_instance_valid(squad) and squad.holds()


## Free to begin a blow now: on the floor, not stunned, held, thrown or in one.
func can_strike() -> bool:
	return _takes_space() and not is_stunned() and not is_held() and not is_thrown() and (state == State.CHASE or state == State.IDLE)


## Its squad left it alone: a creep from now on.
func leave_squad() -> void:
	squad = null


## Its squad's windup, in `frame` with its others: the creep's windup now.
func begin_squad_windup(frame: int) -> void:
	_windup_frame = frame
	squad_windups += 1
	_enter(State.WINDUP)
	var look := _look()
	if look != null and look.has_method(&"windup"):
		look.call(&"windup", tune(&"creep/windup"))


func _tick(delta: float) -> void:
	if in_squad() and has_live_target():
		squad.tick(delta, target)
	# The frame its squad began the windup counts for none: all of them run it
	# from the next, whoever ticked first.
	if state == State.WINDUP and _windup_frame == Engine.get_physics_frames():
		return
	var was := state
	super._tick(delta)
	if was == State.WINDUP and state == State.LUNGE:
		var look := _look()
		if look != null and look.has_method(&"strike"):
			look.call(&"strike", tune(&"creep/lunge_duration"))


## In a squad: to its spot round the hero, facing him; the squad begins the blow.
## Alone: the creep's chase (tokens, circling).
func _chase(delta: float) -> void:
	if not in_squad():
		super._chase(delta)
		return
	var spot := squad.spot_of(self)
	if flat_distance(spot, global_position) > DepartmentSquad.SLOT_NEAR * 0.5:
		walk_to(spot, tune(&"creep/speed") * pace(), delta)
	else:
		stop()
	face(direction_to_target())


func _look() -> Node:
	return visual.get_node_or_null(^"Look") if visual != null else null
