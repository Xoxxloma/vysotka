## Rules §8ях.4 (task 71, S3; the author's `tasks/tier3.md`): a clerk of «Отдел»,
## tier 3's crowd. The creep's body and blow (its windup zone on the floor, the
## lunge, a punch in the windup cuts it - `dept/stagger`), on its own numbers.
## While its squad (DepartmentSquad) holds two of them at least it walks with it:
## stands on its spot round the hero `dept/ring` away and strikes from there on
## its own (task 73.1, the author: «каждому раздать свою атаку и бить могут
## разрозненно») - its own windup `dept/windup` 0.6 s on its own melee token, its
## own clock: the first blow its share of `dept/offset` after it joins, the next
## `dept/cooldown` and that share again after a windup began. No waiting for the
## others. Without a token it holds its spot (no circling). Left alone - a creep
## (Creep's circling and tokens). Never an elite (§8ях.3).
##
## Task 75.2 (the author on task-74: «отдел не делает вообще ничего, атаки если и
## есть то ультра медленные и я по моему от них не получил ни единого урона»; 66
## killed, one touch): a shorter windup and rest, a heavier blow, a faster walk, a
## blow from further, and its lunge aimed at the hero: its zone follows him the
## first `dept/track` of the windup, then stands; aimed where he will be at the
## middle of the lunge, `dept/lead` of his move (0 - where he stands): a hero who
## walks on is struck, one who turns or dashes in the last moment is not.
##
## Task 92 (the author on task-85: «крипов точно нужно делать опаснее на 3 лвле»;
## his run 994783 at «15 забегов»: tier 3's fighting rooms 42 damage in 7, tier 2's
## 133 in 5; the critic's .logs/critic/t92): the mass of tier 3 to tier 2's weight -
## `dept/hp` 60 (69 on tier 3, was 46: an overclocked «Импульс» no longer takes a
## whole three at once; the shock-worker 91), `dept/damage` 16 (21.6 on tier 3),
## `dept/cooldown` 0.7 (its own clock 2.2 s, was 2.6).
##
## Knobs by the rules' names (`dept/*`, §8ях.4); the numbers the plan of task 71
## (.logs/critic/t71/plan.md, S3) where it has them, else §8ях.4; task 73.1 the
## windup and the offset; task 75.2 all of them anew.
class_name Department
extends Creep

const ROLE := &"department"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"dept/hp": 60.0,
	&"dept/speed": 7.4,
	&"dept/damage": 16.0,
	&"dept/windup": 0.42,
	&"dept/recovery": 0.55,
	&"dept/stagger": 0.6,
	&"dept/ring": 2.0,
	&"dept/strike_from": 3.6,
	&"dept/cooldown": 0.7,
	&"dept/offset": 0.7,
	&"dept/lead": 0.5,
	&"dept/track": 0.25,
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
## Seconds before it may begin its next blow in its squad (its own clock).
var _rest_left: float = 0.0
## Windups it began in its squad (tests, the record).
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
		_rest_left = offset_share() * tune(&"dept/offset")


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The creep's keys as its own; the damage of its blow scaled as an enemy's own
## role's (Enemy.tune reads the role's prefix: «Злые», §8яу.39).
func tune(key: StringName) -> float:
	var own: StringName = KEY_MAP.get(key, key)
	var value := super.tune(own)
	if String(own).begins_with("dept/") and LADDER.is_dealt(own):
		value *= LADDER.angry()
	return value


func _max_hp() -> float:
	return tune(&"dept/hp")


## §8ях.3: «Отдел» is never an elite.
func make_elite() -> void:
	pass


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


## 0..1 - its own share of `dept/offset` (from its id: no part of the run's chance).
func offset_share() -> float:
	return fposmod(float(get_instance_id() % 7919) * 0.381966, 1.0)


## Seconds before it may begin its next blow in its squad.
func rest_left() -> float:
	return _rest_left


func _tick(delta: float) -> void:
	_rest_left = maxf(_rest_left - delta, 0.0)
	if in_squad() and has_live_target():
		squad.tick(delta, target)
	# Task 75.2: the windup follows the hero its first dept/track.
	if state == State.WINDUP and has_live_target() and windup_left() > tune(&"creep/windup") - tune(&"dept/track"):
		_aim_lunge()
	var was := state
	super._tick(delta)
	if was == State.WINDUP and state == State.LUNGE:
		var look := _look()
		if look != null and look.has_method(&"strike"):
			look.call(&"strike", tune(&"creep/lunge_duration"))


## In a squad: to its spot round the hero, facing him; its own blow when its clock
## is out, he is within `dept/strike_from` in a clear line and a token is free.
## Alone: the creep's chase (tokens, circling).
func _chase(delta: float) -> void:
	if not in_squad():
		super._chase(delta)
		return
	if _rest_left <= 0.0 and can_strike() and distance_to_target() <= tune(&"dept/strike_from") and has_clear_line(target.global_position) and AttackTokens.take(target, AttackTokens.MELEE, self):
		_begin_own_windup()
		return
	var spot := squad.spot_of(self)
	if flat_distance(spot, global_position) > DepartmentSquad.SLOT_NEAR * 0.5:
		walk_to(spot, tune(&"creep/speed") * pace(), delta)
	else:
		stop()
	face(direction_to_target())


## Its own windup in its squad; its clock from now: `dept/cooldown` past the blow and its share of `dept/offset`.
func _begin_own_windup() -> void:
	squad_windups += 1
	_enter(State.WINDUP)
	_rest_left = tune(&"creep/windup") + tune(&"creep/lunge_duration") + tune(&"creep/recovery") + tune(&"dept/cooldown") + offset_share() * tune(&"dept/offset")
	var look := _look()
	if look != null and look.has_method(&"windup"):
		look.call(&"windup", tune(&"creep/windup"))


## Task 75.2: the lunge aimed `dept/lead` of the way the hero goes till the middle of the lunge.
func _windup_direction() -> Vector3:
	var here := flat(target.global_position)
	var body := target as CharacterBody3D
	if body != null:
		var going := Vector3(body.velocity.x, 0.0, body.velocity.z)
		var ahead := maxf(windup_left(), 0.0) + tune(&"creep/lunge_duration") * 0.5
		here += going * ahead * clampf(tune(&"dept/lead"), 0.0, 1.5)
	var way := here - flat(global_position)
	return way.normalized() if way.length() > 0.05 else direction_to_target()


func _look() -> Node:
	return visual.get_node_or_null(^"Look") if visual != null else null
