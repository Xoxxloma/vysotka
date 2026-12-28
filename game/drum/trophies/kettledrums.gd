## «Литавры» (rules §8яф.24, the Conductor's, a branch of the strong strike): a strong strike that landed is answered
## `delay` later from where it landed - a ring over `radius`, `share` of the strike's damage divided among all it takes,
## a push away from its middle. A strike into the air has none. The ring is no strike: it calls no second ring, no
## «Молот», leaves «Торсион» alone.
extends TrophyEffect

const LOOK := preload("res://drum/trophies/kettledrums_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"trophy/timpani/share": 0.8,
	&"trophy/timpani/delay": 0.6,
	&"trophy/timpani/radius": 5.0,
	&"trophy/timpani/push": 8.0,
}


## A ring on its way.
class Ring:
	extends RefCounted

	var at: Vector3
	var amount: float
	var left: float
	var look: LOOK


var _rings: Array[Ring] = []
## The strike coming out now: the places its arc's blows landed on, the heaviest of them.
var _places: Array[Vector3] = []
var _heaviest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	Events.enemy_hit.connect(_on_enemy_hit)
	if port.strike != null:
		port.strike.struck.connect(_on_struck)


func leave_room() -> void:
	for ring in _rings:
		if is_instance_valid(ring.look):
			ring.look.queue_free()
	_rings.clear()
	_places.clear()
	_heaviest = 0.0


func warm(parent: Node, at: Vector3) -> void:
	LOOK.warm(parent, at)


func advance(delta: float) -> void:
	for index in range(_rings.size() - 1, -1, -1):
		var ring := _rings[index]
		ring.left -= delta
		if ring.left <= 0.0:
			_rings.remove_at(index)
			if port.is_live():
				_beat(ring)


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if held() and port.by_hero(hit) and hit.tag == HitInfo.TAG_STRIKE:
		_places.append(Flat.of(enemy.global_position))
		_heaviest = maxf(_heaviest, hit.dealt())


## The strike is over: one ring for it, from the middle of those it hit.
func _on_struck(_hits: int, _kills: int) -> void:
	if _places.is_empty():
		return
	var middle := Vector3.ZERO
	for place in _places:
		middle += place / float(_places.size())
	var ring := Ring.new()
	ring.at = middle
	ring.amount = _heaviest * maxf(tune(&"trophy/timpani/share"), 0.0)
	ring.left = maxf(tune(&"trophy/timpani/delay"), 0.0)
	_places.clear()
	_heaviest = 0.0
	ring.look = LOOK.new()
	port.room().add_child(ring.look)
	ring.look.wait_at(middle, ring.left)
	_rings.append(ring)


## The ring out: its whole damage divided evenly among those within its radius.
func _beat(ring: Ring) -> void:
	var radius := tune(&"trophy/timpani/radius")
	var taken: Array[Actor] = []
	for enemy in port.targets():
		# To the body, as the strike's own reach: whom the strike threw stands at the ring's very edge by now.
		if Flat.distance(enemy.global_position, ring.at) <= radius + enemy.body_radius:
			taken.append(enemy)
	if is_instance_valid(ring.look):
		ring.look.beat(radius)
	Events.sfx.emit(&"trophy_timpani", ring.at)
	Events.trophy_worked.emit(id, PROC, 1.0)
	for enemy in taken:
		var way := Flat.of(enemy.global_position) - ring.at
		if way.length() < Shot.POINT_BLANK:
			way = Flat.of(enemy.global_position) - Flat.of(port.hero.global_position)
		strike(enemy, ring.amount / float(taken.size()), way.normalized(), tune(&"trophy/timpani/push"))
