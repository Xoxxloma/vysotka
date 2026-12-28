## A body that takes more of everything for a while (rules §8яяг): every blow on it, whoever deals it and with what, is
## `share` stronger. Each source's mark has its own share and its own time, laid again it begins anew; the shares of
## different sources add up, with «Рассинхрон»'s (beside) `exposed/most` at most. No body is spared, a boss's neither.
## One node under the body, gone with it. No class_name: preload("res://drum/exposed.gd").
extends Node3D

const SELF := preload("res://drum/exposed.gd")
const LOOK := preload("res://drum/exposed_look.gd")
const NODE_NAME := "Exposed"
const TUNING: Dictionary[StringName, float] = {
	## All that makes a body take more, together.
	&"exposed/most": 0.5,
}


## One source's mark.
class Mark:
	extends RefCounted

	var share: float = 0.0
	var left: float = 0.0
	var look: LOOK


var _body: Actor
var _marks: Dictionary[StringName, Mark] = {}


## `source` marks `enemy`: `more` of every blow is added for `seconds`, seen as `kind` (LOOK's Kind.HOOK - a white hook
## over its head, Kind.SEAM - a white-hot seam across its body).
static func mark(enemy: Actor, source: StringName, more: float, seconds: float, kind: LOOK.Kind) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead() or more <= 0.0 or seconds <= 0.0:
		return
	var exposed := on(enemy)
	if exposed == null:
		exposed = SELF.new()
		exposed.stand_under(enemy)
	exposed.begin(source, more, seconds, kind)


## What `enemy` takes more by now; null - nobody has marked it.
static func on(enemy: Actor) -> SELF:
	return enemy.get_node_or_null(NODE_NAME) as SELF


## What a rule that adds a blow of its own to `hit` («Рассинхрон») may add at `more`: of the blow as it was before the
## marks raised it, all of them together `exposed/most` at most. The blow it makes carries `hit`'s `raised` on: it is one
## more share beside the marks', and they do not raise it.
static func beside(hit: HitInfo, more: float) -> float:
	return hit.dealt() * clampf(1.0 + most() - hit.raised, 0.0, maxf(more, 0.0))


static func most() -> float:
	return maxf(Tuning.f(&"exposed/most", TUNING[&"exposed/most"]), 0.0)


## The marks' shares together now.
func share() -> float:
	var all := 0.0
	for source in _marks:
		all += _marks[source].share
	return minf(all, most())


## Seconds `source`'s mark has left (0: none).
func left(source: StringName) -> float:
	return _marks[source].left if _marks.has(source) else 0.0


## Its looks drawn once a game under the floor, before the first of them is laid in a fight.
static func warm(parent: Node) -> void:
	LOOK.warm(parent)


func _physics_process(delta: float) -> void:
	for source: StringName in _marks.keys():
		var laid := _marks[source]
		laid.left -= delta
		if laid.left <= 0.0 or _body.health.is_dead():
			_marks.erase(source)
			laid.look.queue_free()
		else:
			laid.look.show_left(laid.left)


## Under `body`, once, hearing its blows.
func stand_under(body: Actor) -> void:
	name = NODE_NAME
	_body = body
	body.add_child(self)
	body.health.add_hit_interceptor(_raise)


## `source`'s from now on, or its time anew.
func begin(source: StringName, more: float, seconds: float, kind: LOOK.Kind) -> void:
	var laid: Mark = _marks.get(source)
	if laid == null:
		laid = Mark.new()
		laid.look = LOOK.new()
		add_child(laid.look)
		laid.look.stand_on(_body, kind)
		_marks[source] = laid
	laid.share = more
	laid.left = seconds
	laid.look.show_left(seconds)


## The body's Health asks it of every blow (Health.add_hit_interceptor); one that is a share beside the marks' (beside)
## has their raise already.
func _raise(hit: HitInfo) -> bool:
	if not _marks.is_empty() and is_equal_approx(hit.raised, 1.0):
		hit.raised = 1.0 + share()
		hit.amount *= hit.raised
	return true
