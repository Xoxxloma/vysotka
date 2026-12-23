## The concierge's guards (§8яц.8): in her «round» window (`boss/combo_window`, at her wave's end) her nearest
## `boss/concierge/guards` creeps stand between her and the hero and strike him within reach, else walk back;
## the window over, her change or fall frees them. Record: §7а.11. The Boss calls tick(); preload it.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"boss/concierge/guards": 2.0,
	&"boss/concierge/guard_from": 1.5,
}
## Off the line from her to him, each side (m).
const SIDE := 0.8
const ROW := "guards"

var b: Boss
## The creeps standing guard now, in the order of their places.
var guards: Array[Enemy] = []
var _left: float = 0.0


func _init(host: Boss) -> void:
	b = host
	b.window_opened.connect(_on_window)
	b.glitch_started.connect(release)


func _on_window(attack: StringName, seconds: float) -> void:
	# Her window is her wave's, whatever step ended it - never her broken shield's stun.
	if attack == Boss.CHECK or b.persona != Boss.CONCIERGE:
		return
	release()
	var here := Flat.of(b.global_position)
	var mine: Array[Enemy] = b.tenants.my_creeps().filter(func(creep: Enemy) -> bool:
		return not creep.has_meta(Boss.SHIELD_META))
	mine.sort_custom(func(one: Enemy, other: Enemy) -> bool:
		return Flat.of(one.global_position).distance_to(here) < Flat.of(other.global_position).distance_to(here))
	mine.resize(mini(mine.size(), maxi(roundi(b.tune(&"boss/concierge/guards")), 0)))
	# Each to the place on its own side of her line (places(): the first to the side
	# of way x UP, the second to the other): their ways do not cross before her.
	var side := b.direction_to_target().cross(Vector3.UP)
	mine.sort_custom(func(one: Enemy, other: Enemy) -> bool:
		return (Flat.of(one.global_position) - here).dot(side) > (Flat.of(other.global_position) - here).dot(side))
	guards = mine
	_left = seconds
	if guards.is_empty():
		return
	b.combos.note(ROW, "windows")
	if not b.health.damaged.is_connected(_on_her_hit):
		b.health.damaged.connect(_on_her_hit)
	tick(0.0)


## Each tick of hers: the guards to their places, or at him within their reach.
func tick(delta: float) -> void:
	if guards.is_empty():
		return
	_left -= delta
	if _left <= 0.0 or b.persona != Boss.CONCIERGE or not b.has_live_target():
		release()
		return
	var spots := places()
	for i in guards.size():
		var guard := guards[i]
		if not is_instance_valid(guard) or guard.health == null or guard.health.is_dead():
			continue
		var creep := guard as Creep
		var busy := creep != null and (creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE or creep.state == Creep.State.RECOVERY)
		if busy or guard.distance_to_target() <= guard.tune(&"creep/attack_range"):
			guard.walk_off_end()
		else:
			guard.walk_off(spots[i], guard.tune(&"creep/speed") * guard.pace())


## Their places now: on her line to him guard_from off her, SIDE to each side of it
## by turns (a third and on further out).
func places() -> Array[Vector3]:
	var here := Flat.of(b.global_position)
	var way := b.direction_to_target()
	var side := way.cross(Vector3.UP).normalized()
	var middle := here + way * b.tune(&"boss/concierge/guard_from")
	var out: Array[Vector3] = []
	for i in guards.size():
		var far := SIDE * float(1 + floori(i / 2.0) * 2)
		out.append(middle + side * far * (1.0 if i % 2 == 0 else -1.0))
	return out


## Their own minds again.
func release() -> void:
	for guard in guards:
		if is_instance_valid(guard):
			guard.walk_off_end()
	guards.clear()
	_left = 0.0


func _on_her_hit(hit: HitInfo) -> void:
	if not guards.is_empty() and hit != null and hit.source == b.target:
		b.combos.note(ROW, "hits_on_her")
