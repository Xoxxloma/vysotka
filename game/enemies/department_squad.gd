## Rules §8ях.4 (task 71, S3; the author's `tasks/tier3.md`): «Отдел» - the
## clerks come in threes and strike at once: one shared windup, the blow from
## three sides. The squad of the clerks of one room, formed by the order they
## come in (a wave's remainder a pair). It holds the one melee token of its blow
## (AttackTokens, the lead's 71: «общий отряд на один токен атаки»), sets its
## members round the hero `dept/ring` apart by 360°/n, gathers them at most
## `dept/gather` seconds from when the first of them is within `dept/strike_from`
## of him, then starts the windup of all who reached in one frame. After the
## blow `dept/cooldown` before the next gathering. A member lost (dead, gone)
## seals the squad for good; one member left - it is a creep again (Department).
##
## A Node (in the room's tree beside its members) only so the token's holder is
## a live node: AttackTokens drops a holder out of the tree.
class_name DepartmentSquad
extends Node

const GROUP := &"department_squad"
const SIZE := 3
## Near enough to its spot to count as standing on it (metres).
const SLOT_NEAR := 0.7

## The members in the order they joined (live ones only after prune()).
var members: Array[Department] = []
## No new member joins: full, lost one, or gathering already.
var sealed: bool = false
## Shared windups begun (tests, the record) and the physics frame of the last.
var strikes: int = 0
var windup_frame: int = -1

var _ticked_frame: int = -1
## Seconds of the gathering; below 0 - not gathering.
var _gather_clock: float = -1.0
var _cooldown_left: float = 0.0
var _striking: bool = false
var _target: Node3D
## Member instance id -> its spot round the hero this frame.
var _spots: Dictionary[int, Vector3] = {}
## Parent instance id -> the squad still open there (filled by the order they come).
static var _open: Dictionary[int, DepartmentSquad] = {}


## `member` (entering the tree under `parent`) joins the open squad there, or a new one.
static func join(member: Department, parent: Node) -> DepartmentSquad:
	var key := parent.get_instance_id()
	var squad: DepartmentSquad = _open.get(key) as DepartmentSquad if _open.has(key) else null
	if squad != null and is_instance_valid(squad):
		# One left over from a room gone (its members freed): sealed by the loss.
		squad._prune()
	if squad == null or not is_instance_valid(squad) or squad.sealed or squad.is_queued_for_deletion():
		squad = DepartmentSquad.new()
		squad.name = "DepartmentSquad"
		_open[key] = squad
		parent.add_child.call_deferred(squad, true)
	squad.members.append(member)
	member.tree_exited.connect(squad._on_member_gone, CONNECT_ONE_SHOT)
	if squad.members.size() >= SIZE:
		squad._seal()
	return squad


## Forgets the open squads (a test, a new room).
static func clear() -> void:
	_open.clear()


func _ready() -> void:
	add_to_group(GROUP)


func _seal() -> void:
	sealed = true
	for key: int in _open.keys():
		if _open[key] == self:
			_open.erase(key)


## True when one of its members is an elite (the lead's tier 3 elites: a shorter windup).
func has_elite() -> bool:
	for member in members:
		if is_instance_valid(member) and member.is_elite:
			return true
	return false


## True while this squad still strikes as one (two members at least).
func holds() -> bool:
	return members.size() >= 2 and not is_queued_for_deletion()


## Seconds before the next gathering may begin.
func cooldown_left() -> float:
	return _cooldown_left


func is_gathering() -> bool:
	return _gather_clock >= 0.0


func is_striking() -> bool:
	return _striking


## Where `member` should stand now (its own position when none).
func spot_of(member: Department) -> Vector3:
	return _spots.get(member.get_instance_id(), member.global_position)


## Once a physics frame, from whichever member ticks first.
func tick(delta: float, target: Node3D) -> void:
	var frame := Engine.get_physics_frames()
	if _ticked_frame == frame:
		return
	_ticked_frame = frame
	_target = target
	_prune()
	if not holds():
		# Still filling (its others not in yet): wait; lost its others: dissolve.
		if sealed:
			_dissolve()
		return
	if _striking:
		if _anyone_in_blow():
			return
		_striking = false
		AttackTokens.release(self)
		_cooldown_left = Tuning.f(&"dept/cooldown", Department.TUNING_OWN[&"dept/cooldown"])
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_place_spots()
	if _cooldown_left > 0.0:
		return
	var reach := Department.knob(&"dept/strike_from")
	if _gather_clock < 0.0:
		for member in members:
			if member.can_strike() and Enemy.flat_distance(member.global_position, target.global_position) <= reach:
				_gather_clock = 0.0
				_seal()
				break
		if _gather_clock < 0.0:
			return
	_gather_clock += delta
	if not _all_on_spots() and _gather_clock < Department.knob(&"dept/gather"):
		return
	var strikers: Array[Department] = []
	for member in members:
		if member.can_strike() and Enemy.flat_distance(member.global_position, target.global_position) <= reach and member.has_clear_line(target.global_position):
			strikers.append(member)
	if strikers.is_empty():
		return
	# One token for the whole blow; none free - it holds the ring and waits.
	if not AttackTokens.take(target, AttackTokens.MELEE, self):
		return
	_gather_clock = -1.0
	_striking = true
	strikes += 1
	windup_frame = frame
	for member in strikers:
		member.begin_squad_windup(frame)


## A member left the tree (dead, freed with its room): none left - the squad goes too.
func _on_member_gone() -> void:
	_prune()
	if members.is_empty() or (sealed and members.size() < 2):
		_dissolve()


func _anyone_in_blow() -> bool:
	for member in members:
		if member.state == Creep.State.WINDUP or member.state == Creep.State.LUNGE:
			return true
	return false


func _all_on_spots() -> bool:
	for member in members:
		if not member.can_strike():
			continue
		if Enemy.flat_distance(member.global_position, spot_of(member)) > SLOT_NEAR:
			return false
	return true


func _prune() -> void:
	var before := members.size()
	for index in range(members.size() - 1, -1, -1):
		var member := members[index]
		if not is_instance_valid(member) or member.is_queued_for_deletion() or not member.is_inside_tree() or member.health == null or member.health.is_dead():
			members.remove_at(index)
	if members.size() < before:
		_seal()


## Fewer than two: the last one fights as a creep, the token goes back.
func _dissolve() -> void:
	_seal()
	AttackTokens.release(self)
	for member in members:
		if is_instance_valid(member):
			member.leave_squad()
	members.clear()
	if is_inside_tree():
		queue_free()


## n spots round the hero `dept/ring` away, 360°/n apart, turned to where the
## squad stands; each member to the spot that makes the shortest ways in all
## (n <= 3: every order tried). A spot off the floor - the nearest walkable.
func _place_spots() -> void:
	_spots.clear()
	if _target == null or not is_instance_valid(_target):
		return
	var hero := Enemy.flat(_target.global_position)
	var centre := Vector3.ZERO
	for member in members:
		centre += Enemy.flat(member.global_position)
	centre /= float(members.size())
	var away := centre - hero
	var base := atan2(away.z, away.x) if away.length() > 0.05 else 0.0
	var radius := Department.knob(&"dept/ring")
	var count := members.size()
	var spots: Array[Vector3] = []
	for i in count:
		var angle := base + TAU * float(i) / float(count)
		var spot := hero + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var nav := members[0].nav
		if nav != null and not nav.is_walkable_line(spot, spot):
			var open := nav.nearest_open(Vector2(spot.x, spot.z))
			spot = Vector3(open.x, 0.0, open.y)
		spots.append(spot)
	var best: Array = []
	var best_cost := INF
	for order: Array in _orders(count):
		var cost := 0.0
		for i in count:
			cost += Enemy.flat(members[i].global_position).distance_squared_to(spots[order[i]])
		if cost < best_cost:
			best_cost = cost
			best = order
	for i in count:
		_spots[members[i].get_instance_id()] = spots[best[i]]


static func _orders(count: int) -> Array:
	match count:
		1:
			return [[0]]
		2:
			return [[0, 1], [1, 0]]
		_:
			return [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
