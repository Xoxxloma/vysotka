## The healer (rules §8як.18, the author 7 December: an aura instead of the beam
## of section 7 and D-039): never attacks; an aura of `support/aura_radius` 5 m
## round it - every other enemy in it (Enemy.touch_aura, a time: two auras as
## one) heals `support/aura_heal` 4 % of its most a second (never the brute's
## armour) and rages: ×(1 + `support/aura_rage`) its walk and its attacks' pace
## (the pauses between them; a windup as ever, the telegraphs read).
## Fragile (`support/hp` 35 - the lead: one series of fists, as a creep's), no
## attack; it keeps to the middle of the crowd (the mean of the room's living
## enemies but the supports) and never runs from the hero. A hit does not stop the
## aura (the lead: the answer is to kill it). Its death pops the aura: the rage off
## those in it at once, they freeze `support/death_stun` 0.5 s (Enemy.freeze: their
## pose held, a flinch from it - never knocked down) - the window.
## Enraged by a glitch, it walks at the target and stops CLOSE_UP off him. §8яз
## (task 42, the author's run 253900, room 9: «враги столкнулись в левом верхнем
## углу и не бегут на меня» - the wave's four healers, the last of it, stood by
## their far way in, the wave unending till he walked there): when nobody but
## supports is left alive in the room (Enemy.is_last_in_room) it does the same -
## the hero ends the room without a search.
## The inspector of tier 2 (Inspector) extends it with its own mechanic (the
## stamp, §8яв.1): no aura (has_aura false), the healer's old keeping behind its
## shield (cover_point) and its hit's stun (`support/interrupt_stun`).
class_name Support
extends Enemy

## Its aura popped (its death): where, who were in it (the look's burst, §8як.18).
signal aura_popped(at: Vector3, members: Array[Enemy])

const TUNING: Dictionary[StringName, float] = {
	&"support/hp": 35.0,
	&"support/speed": 4.9,
	&"support/keep_min": 6.0,
	&"support/keep_max": 9.0,
	&"support/interrupt_stun": 0.5,
	&"support/aura_radius": 5.0,
	&"support/aura_heal": 0.04,
	&"support/aura_rage": 0.25,
	&"support/aura_pulse": 1.2,
	&"support/death_stun": 0.5,
}
## How far behind its shield (the ally between it and the hero) it stands (the inspector's).
const BEHIND := 2.0
## Closer than this to where it wants to be, it stands.
const ARRIVED := 0.6
## Its spot stays this far inside the room.
const ROOM_MARGIN := 1.0
## Enraged, it comes this close and stops.
const CLOSE_UP := 1.5
const BRUTE := &"brute"
const CREEP := &"creep"

## Who its aura covered at its last tick (the look, the run log, its death's pop).
var aura_members: Array[Enemy] = []
## Health its aura gave, all in all (the run log reads it): each member's share of
## a tick (two healers on one enemy both count theirs).
var healed_total: float = 0.0
## Enemy-seconds its aura held, all in all (the run log: how much it covered).
var held_sec: float = 0.0
## Its aura's ring on the floor (AuraLook.RING_NAME).
var _ring: MeshInstance3D


func _init() -> void:
	role = &"support"


## Task 47.7: its aura's loop started.
var _aura_heard: bool = false


func _ready() -> void:
	# Before the group: its heirs (the inspector, the copier, the singer) come through here.
	keeps_company = false
	super._ready()
	if health == null:
		return
	health.damaged.connect(_on_hit)
	if has_aura():
		# §8як.18: its ring on the floor (AuraLook), cut to the room's floor.
		_ring = AuraLook.ring_of(self)
		if not is_instance_valid(_arena):
			_arena = get_tree().get_first_node_in_group(Groups.ARENA)
		var room := _arena as Arena
		if room != null and room.layout != null:
			AuraLook.clip(_ring, room.layout, room.global_position)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	super._physics_process(delta)
	if has_aura():
		_aura_tick(delta)
		if _ring != null:
			_ring.visible = health != null and not health.is_dead() and _can_act()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"support/hp")


## True when it has the aura (§8як.18): the healer; the inspector says no.
func has_aura() -> bool:
	return true


## Its aura's reach (m).
func aura_radius() -> float:
	return tune(&"support/aura_radius")


## How many its aura covers now.
func aura_count() -> int:
	return aura_members.size()


## True while an enemy that is not a support is alive in the room (one under its
## spawn mark too): supports left to themselves do not run from the player.
## §8яз: no support is company, the healer's nor the inspector's (was: its own role).
func has_company() -> bool:
	return not is_last_in_room()


## The middle of the crowd (§8як.18): the mean of the room's living enemies on their
## feet but the supports, on the floor, inside the room; its own place when none.
## Its own share of it (the critic, the lead): with another healer alive, those
## nearer to it than to every other - two healers, two rings, two marks; the whole
## crowd when none is nearer to it (it comes closer, and the crowd splits).
func crowd_middle() -> Vector3:
	var healers: Array[Vector3] = []
	var crowd: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if other.health == null or other.health.is_dead():
			continue
		if other is Support:
			if (other as Support).has_aura():
				healers.append(Flat.of(other.global_position))
			continue
		if other._takes_space():
			crowd.append(Flat.of(other.global_position))
	if crowd.is_empty():
		return Flat.of(global_position)
	var own := _own_share(crowd, healers)
	var spot := _mean(own if not own.is_empty() else crowd)
	if room_nav != null:
		var room := room_nav.bounds().grow(-ROOM_MARGIN)
		if room.has_area():
			spot.x = clampf(spot.x, room.position.x, room.end.x)
			spot.z = clampf(spot.z, room.position.y, room.end.y)
	return spot


## Task 48.3 (the author's run 548821, room 9 - task 42's corner again): the room
## round `spot` when one of its crowd stands on it - their two bodies and a gap; 0
## when none does. It stops at that one's edge: two healers walked into the wave's
## last shooter, the middle of their crowd, and held it in a corner for good.
func _body_round(spot: Vector3) -> float:
	var most := 0.0
	for node: Node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == self or node is not Enemy or node is Support:
			continue
		var other: Enemy = node
		if other.health == null or other.health.is_dead() or not other._takes_space():
			continue
		var round := body_radius + other.body_radius + STEER_GAP
		if Flat.distance(other.global_position, spot) < round:
			most = maxf(most, round)
	return most


## Of `crowd`, those nearer to it than to each of the other `healers` (a tie its).
func _own_share(crowd: Array[Vector3], healers: Array[Vector3]) -> Array[Vector3]:
	if healers.is_empty():
		return crowd
	var here := Flat.of(global_position)
	var out: Array[Vector3] = []
	for at in crowd:
		var mine := true
		for healer in healers:
			if healer.distance_squared_to(at) < here.distance_squared_to(at):
				mine = false
				break
		if mine:
			out.append(at)
	return out


static func _mean(points: Array[Vector3]) -> Vector3:
	var sum := Vector3.ZERO
	for at in points:
		sum += at
	return sum / float(points.size())


## Where it wants to stand: behind its shield as the hero sees it, 6-9 m from
## the hero, inside the room.
func cover_point() -> Vector3:
	var hero := Flat.of(target.global_position)
	var spot := Flat.of(global_position)
	var shield := shield_of()
	if shield != null:
		var away := Flat.of(shield.global_position) - hero
		if away.length() < 0.1:
			away = Flat.of(global_position) - hero
		spot = Flat.of(shield.global_position) + away.normalized() * BEHIND
	var offset := spot - hero
	if offset.length() < 0.01:
		offset = -direction_to_target()
	# Standing within ARRIVED of its spot, it stays inside the band.
	var near := tune(&"support/keep_min") + ARRIVED
	var far := maxf(tune(&"support/keep_max") - ARRIVED, near)
	spot = hero + offset.normalized() * clampf(offset.length(), near, far)
	if room_nav != null:
		var room := room_nav.bounds().grow(-ROOM_MARGIN)
		if room.has_area():
			spot.x = clampf(spot.x, room.position.x, room.end.x)
			spot.z = clampf(spot.z, room.position.y, room.end.y)
	return spot


## The ally it hides behind: the brute nearest to it, else the nearest creep
## (never a shooter or another healer); null when there is none on its feet.
func shield_of() -> Enemy:
	var nearest_brute: Enemy = null
	var nearest_other: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if (other.role != BRUTE and other.role != CREEP) or not other._takes_space():
			continue
		var distance := Flat.distance(other.global_position, global_position)
		if other.role == BRUTE:
			if nearest_brute == null or distance < Flat.distance(nearest_brute.global_position, global_position):
				nearest_brute = other
		elif nearest_other == null or distance < Flat.distance(nearest_other.global_position, global_position):
			nearest_other = other
	return nearest_brute if nearest_brute != null else nearest_other


func _tick(delta: float) -> void:
	if not has_live_target():
		stop()
		return
	var speed := tune(&"support/speed") * pace()
	# §8яз (task 42): left alone - up to the hero.
	if not has_company():
		if distance_to_target() > CLOSE_UP:
			walk_to(target.global_position, speed, delta)
			_face_the_way()
		else:
			stop()
			face(direction_to_target())
		return
	var spot := crowd_middle()
	if Flat.distance(spot, global_position) > ARRIVED + _body_round(spot):
		walk_to(spot, speed, delta)
		_face_the_way()
	else:
		stop()
		face(direction_to_target())


## Its aura's tick: every other enemy on its feet within its reach touched
## (Enemy.touch_aura). Held, thrown, stunned or under its spawn mark it covers nobody.
func _aura_tick(delta: float) -> void:
	aura_members.clear()
	if health == null or health.is_dead() or not _can_act():
		return
	# Task 47.7 (No. 64): its aura's hum, from its first tick till it dies.
	if not _aura_heard:
		_aura_heard = true
		Events.sfx_loop.emit(&"support_aura_loop", self, true)
	var given := aura_tick(self, aura_radius(), aura_members, delta)
	healed_total += given.x
	held_sec += given.y


## §8як.18's aura of `owner` (the healer's; the fused's, §8як.9) one tick: every
## other enemy on its feet within `reach` touched with the aura's rage and heal
## (Enemy.touch_aura - two auras on one as one), `members` filled with them. Vector2(the health it gives,
## the enemy-seconds it holds) this tick.
static func aura_tick(owner: Enemy, reach: float, members: Array[Enemy], delta: float) -> Vector2:
	members.clear()
	var given := Vector2.ZERO
	var rate := Tuning.f(&"support/aura_heal", TUNING[&"support/aura_heal"])
	var rage := Tuning.f(&"support/aura_rage", TUNING[&"support/aura_rage"])
	for node: Node in owner.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == owner or node is not Enemy:
			continue
		var other: Enemy = node
		if other.health == null or other.health.is_dead() or not other._takes_space():
			continue
		if Flat.distance(other.global_position, owner.global_position) > reach:
			continue
		other.touch_aura(rage, rate)
		members.append(other)
		given.y += delta
		given.x += minf(other.health.max_hp - other.health.hp, other.health.max_hp * rate * delta)
	return given


## §8як.18: `owner`'s aura popped (its death) - `members` lose their rage at
## once and freeze `support/death_stun` (their pose held, a flinch from it, never
## knocked down); the ring's burst in the room. Those it popped.
static func pop_aura(owner: Enemy, members: Array[Enemy], reach: float) -> Array[Enemy]:
	var popped: Array[Enemy] = []
	var stun := Tuning.f(&"support/death_stun", TUNING[&"support/death_stun"])
	for other in members:
		if is_instance_valid(other) and other.health != null and not other.health.is_dead():
			other.clear_aura()
			other.freeze(stun, Flat.of(other.global_position) - Flat.of(owner.global_position))
			popped.append(other)
	members.clear()
	if owner.get_parent() != null:
		# Task 48.9: its pluses blown out with the torn ring.
		AuraLook.burst(owner.get_parent(), owner.global_position, reach, AuraLook.pluses_of(owner))
	return popped


## A hit: the aura goes on (the lead: kill it); the inspector (no aura) is stunned.
func _on_hit(_hit: HitInfo) -> void:
	if health.is_dead() or has_aura():
		return
	stun(tune(&"support/interrupt_stun"))


## §8як.18: its death pops the aura - those in it lose their rage at once and
## stand `support/death_stun`.
func _on_died(hit: HitInfo) -> void:
	if has_aura():
		# The critic, the lead: they freeze where they are; the ring torn - a red
		# ring flung out, a flash (AuraLook.BURST_NAME).
		var at := global_position
		var popped := pop_aura(self, aura_members, aura_radius())
		aura_popped.emit(at, popped)
		if _ring != null:
			_ring.visible = false
	super._on_died(hit)


func _can_act() -> bool:
	return _takes_space() and not is_stunned()


func _face_the_way() -> void:
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
