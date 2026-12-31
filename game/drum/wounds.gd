## What eats at a body for a while (rules §8яяг): a wound that bleeds, a fire that clings - so much health a second for
## so many, dealt in blows TICK_SEC apart with the scale and the crit of the shot that left it, each its number over the
## body. A source (a passive's id) has one of them on a body: laid again it begins its time anew and does not add up;
## two sources run side by side. No body is spared, a boss takes it whole. One node under the body, gone with it. Its
## blows are at second hand: no passive hears them, no guard breaks of them; the trophies that count a shot's blows count
## them whatever the source (HitInfo.wound_of). No class_name: preload("res://drum/wounds.gd").
extends Node3D

const SELF := preload("res://drum/wounds.gd")
const LOOK := preload("res://drum/wounds_look.gd")
const NODE_NAME := "Wounds"
const TICK_SEC := 0.5
const EPSILON := 0.0001


## One source's.
class Wound:
	extends RefCounted

	var shot: Shot
	var per_sec: float = 0.0
	var left: float = 0.0
	## Of its time what no blow has paid yet.
	var owed: float = 0.0
	var look: LOOK
	var kind: LOOK.Kind


var _body: Actor
var _wounds: Dictionary[StringName, Wound] = {}


## `source` leaves on `enemy` a loss of `per_sec` × `shot`'s scales a second for `seconds`, seen as `kind` (LOOK's
## Kind.TORN - thin pale sparks, Kind.FIRE - tongues of fire).
static func lay(enemy: Actor, source: StringName, shot: Shot, per_sec: float, seconds: float, kind: LOOK.Kind) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead() or per_sec <= 0.0 or seconds <= 0.0:
		return
	var wounds := on(enemy)
	if wounds == null:
		wounds = SELF.new()
		wounds.stand_under(enemy)
	wounds.begin(source, shot, per_sec, seconds, kind)


## What eats at `enemy` now; null - nothing.
static func on(enemy: Actor) -> SELF:
	return enemy.get_node_or_null(NODE_NAME) as SELF


## Seconds `source`'s has left on the body (0: none).
func left(source: StringName) -> float:
	return _wounds[source].left if _wounds.has(source) else 0.0


## The shot that left `source`'s on the body, the last to begin it anew; null - there is none.
func shot_of(source: StringName) -> Shot:
	return _wounds[source].shot if _wounds.has(source) else null


## What `source`'s has not bitten for yet is let go: something else eats at the body in its place for now (the pool it
## stands in).
func forgive(source: StringName) -> void:
	if _wounds.has(source):
		_wounds[source].owed = 0.0


## Its looks drawn once a game under the floor, before the first of them is laid in a fight.
static func warm(parent: Node) -> void:
	LOOK.warm(parent)


func _physics_process(delta: float) -> void:
	for source: StringName in _wounds.keys():
		var wound := _wounds[source]
		wound.owed += minf(delta, wound.left)
		wound.left -= delta
		if wound.owed >= TICK_SEC - EPSILON:
			wound.owed = maxf(wound.owed - TICK_SEC, 0.0)
			_bite(source, wound, TICK_SEC)
		elif wound.left <= 0.0 and wound.owed > EPSILON:
			_bite(source, wound, wound.owed)
		if wound.left <= EPSILON or _body.health.is_dead():
			_wounds.erase(source)
			_tell_body()
			wound.look.go()


## Under `body`, once.
func stand_under(body: Actor) -> void:
	name = NODE_NAME
	_body = body
	body.add_child(self)


## `source`'s from now on, or its time anew.
func begin(source: StringName, shot: Shot, per_sec: float, seconds: float, kind: LOOK.Kind) -> void:
	var wound: Wound = _wounds.get(source)
	if wound == null:
		wound = Wound.new()
		wound.kind = kind
		wound.look = LOOK.new()
		add_child(wound.look)
		wound.look.stand_on(_body, kind)
		_wounds[source] = wound
	_tell_body()
	wound.shot = shot
	wound.per_sec = per_sec
	wound.left = seconds


## The body's facts of what eats at it now.
func _tell_body() -> void:
	_body.wounded = not _wounds.is_empty()
	_body.bleeding = _wounds.values().any(func(wound: Wound) -> bool: return wound.kind == LOOK.Kind.TORN)


## A blow for `seconds` of `wound`.
func _bite(source: StringName, wound: Wound, seconds: float) -> void:
	if not wound.shot.is_live():
		return
	var before := _body.health.hp
	if wound.shot.strike_beside(_body, wound.per_sec * seconds, Vector3.ZERO, 0.0, source, true):
		wound.look.tell(before - _body.health.hp)
