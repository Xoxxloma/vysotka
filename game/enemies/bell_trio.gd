## Task 105.9 (docs/tasks/84_tier4_palace.md 84.1, task 103: the critic's 103б-103в,
## .logs/critic/t103/report.md; the plan .logs/critic/t105/plan.md §2.2): «Колокол» - its three
## singers (BellSinger) as one. They walk in a knot after the first of them on her feet (the
## leader), back to back RING_M round its middle, slowly to the hero, and stand `bell/stand`
## 4.5 m off him (closer he comes, they stay). Round the knot the dome breathes like a wave of
## music: its radius from its peak to `bell/r_min` 2.5 m and back in `bell/breath` 4 s (a
## cosine); its peak `bell/r_max` 5 m with three alive, `bell/r_lost` 1 m less a singer dead
## (5 -> 4 -> 3).
## - It heals the enemies inside, the smaller the stronger: from `bell/heal_min` 1.5 % of their
##   most a second at `bell/r_max` to `bell/heal_max` 8 % at `bell/r_min` (by the dome's own
##   radius), never more than `bell/heal_cap` 6 a second each; never a singer; no rage.
## - At its peak a band `bell/forte_band` 1 m inside its edge hits the hero (`bell/forte_damage`,
##   «форте»); squeezed, the small circle `bell/piano_r` 2.5 m at the knot's feet hits him
##   (`bell/piano_damage`, «пиано», the lead's pick); `bell/warn` 0.6 s before each its place
##   fills red and the singers stand and sing. The hero inside is hurt by nothing else; its own
##   never (the hero's hurtboxes alone).
## - It sings while one of them is on her feet (not held, thrown, stunned or frozen); its middle
##   is theirs. The last one dead - the dome torn (AuraLook.burst).
## A RefCounted: each singer holds it; whichever ticks first in a physics frame drives it.
class_name BellTrio
extends RefCounted

const LOOK := preload("res://art/bell_dome_look.gd")
const GROUP := &"bell_singers"
const SIZE := 3
## The singers stand back to back this far round the knot's middle (m): with their bodies
## ∅ ~2.4 m (the critic's 103б §1 - why r_min is no less than 2.5).
const RING_M := 0.8
## Near enough to her spot (m).
const ARRIVED := 0.3
## While the leader walks, the others keep this near their spots (no stop and go).
const FOLLOW_M := 0.08
## The leader waits for a follower this far off her spot (they walk as one).
const GATHER_M := 2.0
## They walk again once the hero is this much further than `bell/stand`.
const STAND_SLACK := 0.5
## The breath starts a quarter in (shrinking): its first blow - «пиано» - comes with its
## whole warning.
const START_SHARE := 0.25
## The blows (what `singing()` names).
const NONE := 0
const FORTE := 1
const PIANO := 2
const TAG_FORTE := &"bell_forte"
const TAG_PIANO := &"bell_piano"

## Its singers in the order they joined (the dead ones dropped).
var members: Array[Enemy] = []
## No new singer joins: three in, or one lost.
var sealed: bool = false
## The dome's middle now (flat).
var centre: Vector3 = Vector3.ZERO
## Where in its breath it is (s): 0 the peak, half the breath squeezed.
var time: float = 0.0
## Who it healed at its last tick; the health it gave all in all (the record, the tests).
var covered: Array[Enemy] = []
var healed_total: float = 0.0
## Its blows so far (the tests, the record).
var fortes: int = 0
var pianos: int = 0

var _started: bool = false
var _frame: int = -1
var _slots: Dictionary[int, float] = {}
var _look: Node3D
## The open trio of a room (parent instance id -> BellTrio) while singers still join it.
static var _open: Dictionary[int, BellTrio] = {}
## Enemy instance id -> the physics frame a dome last healed it (in_dome: the look's rim).
static var _healed: Dictionary[int, int] = {}


## `member` (entering the tree under `parent`) joins the open trio there, or a new one.
static func join(member: Enemy, parent: Node) -> BellTrio:
	for key: int in _open.keys():
		if instance_from_id(key) == null:
			_open.erase(key)
	var key := parent.get_instance_id() if parent != null else 0
	var trio: BellTrio = _open.get(key)
	if trio == null or trio.sealed:
		trio = BellTrio.new()
		_open[key] = trio
	trio._slots[member.get_instance_id()] = TAU * float(trio.members.size()) / float(SIZE)
	trio.members.append(member)
	member.add_to_group(GROUP)
	if trio.members.size() >= SIZE:
		trio._seal()
	return trio


## Forgets the open trios and the healed marks (a test, a new room).
static func clear() -> void:
	_open.clear()
	_healed.clear()


## True when a dome healed `enemy` this physics frame or the last (the rim of those it heals).
static func in_dome(enemy: Node) -> bool:
	return enemy != null and _healed.get(enemy.get_instance_id(), -10) >= Engine.get_physics_frames() - 1


func _seal() -> void:
	sealed = true
	for key: int in _open.keys():
		if _open[key] == self:
			_open.erase(key)


## Its knob `key` (as its singers read it: «Злые» on its blows).
func knob(key: StringName) -> float:
	var any := _any()
	return any.tune(key) if any != null else Tuning.default_of(key)


## The singers alive (dead or freed ones out).
func alive() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for member in members:
		if is_instance_valid(member) and member.health != null and not member.health.is_dead():
			out.append(member)
	return out


## Those of them that sing now: on their feet, not held, thrown, stunned or frozen.
func voices() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for member in alive():
		if member.is_inside_tree() and member.is_active() and not member.is_held() and not member.is_thrown() and not member.is_stunned() and not member.is_frozen():
			out.append(member)
	return out


## Its peak now (m): `bell/r_max`, `bell/r_lost` less for each of the three not alive.
func peak_radius() -> float:
	var lost := maxi(SIZE - alive().size(), 0)
	return maxf(knob(&"bell/r_max") - knob(&"bell/r_lost") * float(lost), knob(&"bell/r_min"))


## How far it is squeezed now: 0 at its peak, 1 at `bell/r_min`.
func squeeze() -> float:
	return 0.5 - 0.5 * cos(TAU * time / maxf(knob(&"bell/breath"), 0.01))


## Its radius now (m).
func radius() -> float:
	return lerpf(peak_radius(), knob(&"bell/r_min"), squeeze())


## What it heals a second inside, of the most of each, at `reach` (m): from `bell/heal_min` at
## `bell/r_max` to `bell/heal_max` at `bell/r_min` - the smaller the stronger.
func heal_rate(reach: float) -> float:
	var r_min := knob(&"bell/r_min")
	var share := clampf((reach - r_min) / maxf(knob(&"bell/r_max") - r_min, 0.01), 0.0, 1.0)
	return lerpf(knob(&"bell/heal_max"), knob(&"bell/heal_min"), share)


## The blow being warned of now (NONE, FORTE, PIANO): its place red, the singers sing.
func singing() -> int:
	var breath := knob(&"bell/breath")
	var warn := knob(&"bell/warn")
	if not _started:
		return NONE
	if time >= breath - warn:
		return FORTE
	if time >= breath * 0.5 - warn and time < breath * 0.5:
		return PIANO
	return NONE


## How far the warning of the blow coming is (0..1).
func warned() -> float:
	var breath := knob(&"bell/breath")
	var warn := maxf(knob(&"bell/warn"), 0.01)
	match singing():
		FORTE:
			return clampf((time - breath + warn) / warn, 0.0, 1.0)
		PIANO:
			return clampf((time - breath * 0.5 + warn) / warn, 0.0, 1.0)
	return 0.0


## Where `member` should stand now (its own place without a leader).
func spot_of(member: Enemy) -> Vector3:
	var leader := _leader()
	if leader == null or not _slots.has(member.get_instance_id()):
		return Enemy.flat(member.global_position)
	var knot := Enemy.flat(leader.global_position) - _slot(leader)
	if member == leader:
		knot = _goal(leader, knot)
	return _on_floor(member, knot + _slot(member))


## True while the leader walks (the others keep to their spots closer: FOLLOW_M).
func walking() -> bool:
	var leader := _leader()
	return leader != null and leader.move_velocity.length_squared() > 0.0001


## Her back to the knot's middle: the way she faces standing.
func outward(member: Enemy) -> Vector3:
	var way := _slot(member)
	return way.normalized() if way.length_squared() > 0.0001 else member.facing


## Once a physics frame, from whichever singer ticks first: the breath, the blows, the heal, the look.
func tick(delta: float) -> void:
	var frame := Engine.get_physics_frames()
	if _frame == frame:
		return
	_frame = frame
	if alive().is_empty():
		_end()
		return
	if alive().size() < members.size() and not sealed:
		_seal()
	var singers := voices()
	covered.clear()
	if singers.is_empty():
		_show(false)
		return
	centre = _middle(singers)
	var breath := maxf(knob(&"bell/breath"), 0.01)
	if not _started:
		_started = true
		time = breath * START_SHARE
	var before := time
	time += delta
	if before < breath * 0.5 and time >= breath * 0.5:
		_piano(singers)
	if time >= breath:
		time -= breath
		_forte(singers)
	_heal(delta, frame)
	_show(true)


## A singer died: no new one joins; none left - the dome torn.
func lose() -> void:
	_seal()
	if alive().is_empty():
		_end()


## The first of them on her feet in the order they joined (else the first alive): she leads.
func leader() -> Enemy:
	return _leader()


func _leader() -> Enemy:
	for member in voices():
		return member
	for member in alive():
		return member
	return null


func _any() -> Enemy:
	for member in members:
		if is_instance_valid(member):
			return member
	return null


func _slot(member: Enemy) -> Vector3:
	var angle: float = _slots.get(member.get_instance_id(), 0.0)
	return Vector3(cos(angle), 0.0, sin(angle)) * RING_M


## The knot's middle the leader takes it to: `bell/stand` off the hero along the way they come,
## where it is when he is no further (or the others are still gathering).
func _goal(leader: Enemy, knot: Vector3) -> Vector3:
	if not leader.has_live_target():
		return knot
	for member in voices():
		if member != leader and Enemy.flat_distance(member.global_position, knot + _slot(member)) > GATHER_M:
			return knot
	var hero := Enemy.flat(leader.target.global_position)
	var stand := knob(&"bell/stand")
	var away := knot - hero
	var far := away.length()
	# Walking, she goes on to `bell/stand`; standing, she waits till he is STAND_SLACK further.
	var walking := leader.move_velocity.length_squared() > 0.0001
	if far <= stand + (0.0 if walking else STAND_SLACK):
		return knot
	return hero + away / maxf(far, 0.001) * stand


## `spot` or, off the walkable floor, the nearest walkable point.
func _on_floor(member: Enemy, spot: Vector3) -> Vector3:
	var nav := member.nav
	if nav != null and not nav.is_walkable_line(spot, spot):
		var open := nav.nearest_open(Vector2(spot.x, spot.z))
		return Vector3(open.x, 0.0, open.y)
	return spot


static func _middle(singers: Array[Enemy]) -> Vector3:
	var sum := Vector3.ZERO
	for member in singers:
		sum += Enemy.flat(member.global_position)
	return sum / float(singers.size())


## Every other enemy on its feet inside (never a singer, a thrown one or a phantom) heals by
## heal_rate() of its most a second, `bell/heal_cap` at most, no more than it lacks.
func _heal(delta: float, frame: int) -> void:
	var source := _any()
	if source == null or not source.is_inside_tree():
		return
	var reach := radius()
	var rate := heal_rate(reach)
	var cap := knob(&"bell/heal_cap")
	for node: Node in source.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is not Enemy or node.is_in_group(GROUP) or Phantom.is_phantom(node):
			continue
		var other: Enemy = node
		if other.health == null or other.health.is_dead() or not other.is_active() or other.is_thrown():
			continue
		if Enemy.flat_distance(other.global_position, centre) > reach:
			continue
		covered.append(other)
		_healed[other.get_instance_id()] = frame
		var give := minf(minf(other.health.max_hp * rate, cap) * delta, other.health.max_hp - other.health.hp)
		if give > 0.0:
			other.health.heal(give)
			healed_total += give


## «Форте»: at the peak the band `bell/forte_band` inside the edge hits the hero.
func _forte(singers: Array[Enemy]) -> void:
	fortes += 1
	var source := singers[0]
	var peak := peak_radius()
	var inner := peak - knob(&"bell/forte_band")
	for found in source.player_hurtboxes_near(centre, peak):
		if Enemy.flat_distance(found.global_position, centre) < inner:
			continue
		found.take_hit(_hit(source, &"bell/forte_damage", TAG_FORTE, found.global_position))
	_sing(singers, true)


## «Пиано»: squeezed, the small circle `bell/piano_r` at the knot's feet hits the hero.
func _piano(singers: Array[Enemy]) -> void:
	pianos += 1
	var source := singers[0]
	for found in source.player_hurtboxes_near(centre, knob(&"bell/piano_r")):
		found.take_hit(_hit(source, &"bell/piano_damage", TAG_PIANO, found.global_position))
	_sing(singers, true)


func _hit(source: Enemy, key: StringName, tag: StringName, at: Vector3) -> HitInfo:
	var away := Enemy.flat(at) - centre
	var way := away.normalized() if away.length_squared() > 0.0001 else Vector3.ZERO
	return HitInfo.make(source.tune(key), HitInfo.KIND_AREA, source, way, 0.0, tag)


## The singers' song in their looks: the warning held (windup), the blow sung out (strike).
func _sing(singers: Array[Enemy], out: bool) -> void:
	for member in singers:
		var look := member.visual.get_node_or_null(^"Look") if member.visual != null else null
		if look == null:
			continue
		if out and look.has_method(&"strike"):
			look.call(&"strike")
		elif not out and look.has_method(&"windup"):
			look.call(&"windup", knob(&"bell/warn"))


## Its dome's look: made with its first song, under the singers' room.
func _show(sounding: bool) -> void:
	if not is_instance_valid(_look):
		_look = null
		if not sounding:
			return
		var source := _any()
		var room := source.get_parent() if source != null else null
		if room == null:
			return
		_look = LOOK.new()
		_look.name = LOOK.NAME
		room.add_child(_look)
		_look.call(&"setup", knob(&"bell/r_max"), source)
	if not sounding:
		_look.call(&"quiet")
		return
	var was := _look.get(&"warning") as int
	var now := singing()
	if now != NONE and was != now:
		_sing(voices(), false)
	_look.call(&"place", centre, radius(), squeeze(), now, warned(), peak_radius(), knob(&"bell/forte_band"), knob(&"bell/piano_r"))


## The last one dead: the dome torn, the trio done.
func _end() -> void:
	_seal()
	covered.clear()
	if is_instance_valid(_look):
		_look.call(&"tear", radius())
	_look = null
