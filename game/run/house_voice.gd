## Rules §8р.2 (task 21, idea 2, the Housekeeper's voice): the house answers what
## the intruder does - a reaction (LedBoard.REACTS, its line LED_REACT_<KIND>_<N>
## at random) to every LED board of the room in progress, first in its queue
## (LedBoard.react: one a board each `led/react_cooldown`, a newer one taking the
## waiting one's place):
## - DAMAGE: the 3rd thing broken in the room («порча общего имущества»);
## - ELITE: an elite down («передовик выбыл»);
## - UNSTABLE / CRITICAL: psychosis over 40 / 70 (with the ladder from its steps
##   40 and 60, «Порог» in them - §8яу.41) the first time in the run (the
##   word «психоз» never on a board: «нарушение режима», «нестабильный посторонний»);
## - CLEAN: a fight's room cleared, the hero not hurt in it;
## - LOW: the hero down to 25 % of his health.
## `led/reactions` 0 - none (TestCase pins it: the old tests of the boards).
## RunDirector's child (setup at its setup, new_run at its begin).
class_name HouseVoice
extends Node

const DAMAGE := &"DAMAGE"
const ELITE := &"ELITE"
const UNSTABLE := &"UNSTABLE"
const CRITICAL := &"CRITICAL"
const CLEAN := &"CLEAN"
const LOW := &"LOW"
## The things broken in a room that make the house speak.
const BROKEN := 3
## Psychosis (0..100) over these: unstable, critical (`psychosis/ladder` 0; with
## the ladder they come with its «Двоение» and «Подмена», is_over).
const UNSTABLE_AT := 40.0
const CRITICAL_AT := 70.0
const LADDER := preload("res://drum/psychosis_ladder.gd")
## The hero's health share at or under which: low.
const LOW_SHARE := 0.25

## The reactions said in this run, in order (kinds) - the tests, the run's log.
var said: Array[StringName] = []
var _director: RunDirector
var _arena: Arena
var _health: Health
var _broken: int = 0
var _hurt: bool = false
var _hp: float = -1.0
var _over: Dictionary[StringName, bool] = {}
var _rng := RandomNumberGenerator.new()


func setup(director: RunDirector, arena: Arena, player: Node) -> void:
	_director = director
	_arena = arena
	_rng.randomize()
	if not director.room_started.is_connected(_on_room_started):
		director.room_started.connect(_on_room_started)
	for pair: Array in [[Events.thing_broken, _on_thing_broken], [Events.enemy_died, _on_enemy_died],
			[Events.psychosis_changed, _on_psychosis], [Events.room_cleared, _on_room_cleared]]:
		var event: Signal = pair[0]
		if not event.is_connected(pair[1]):
			event.connect(pair[1])
	var health := player.get_node_or_null(^"Health") as Health if player != null else null
	if health != _health:
		if _health != null and _health.changed.is_connected(_on_health):
			_health.changed.disconnect(_on_health)
		_health = health
		if _health != null:
			_health.changed.connect(_on_health)
			_hp = _health.hp


## A new run: psychosis's first crossings again.
func new_run() -> void:
	_over.clear()
	said.clear()
	_room_reset()


## True while the house answers (`led/reactions`).
static func on() -> bool:
	return LedBoard.tuned(&"led/reactions") >= 0.5


## Says `kind` on the boards of the room in progress (one line of its for all).
func react(kind: StringName) -> void:
	if not on() or _arena == null or not is_inside_tree():
		return
	var keys := LedBoard.react_keys(kind)
	if keys.is_empty():
		return
	var text := Strings.of(keys[_rng.randi_range(0, keys.size() - 1)])
	said.append(kind)
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and _arena.is_ancestor_of(board):
			(board as LedBoard).react(text)


func _room_reset() -> void:
	_broken = 0
	_hurt = false
	if _health != null:
		_hp = _health.hp


func _on_room_started(_info: Dictionary) -> void:
	_room_reset()


func _on_thing_broken(_thing: Node3D, _break_class: StringName, _cause: StringName) -> void:
	_broken += 1
	if _broken == BROKEN:
		react(DAMAGE)


func _on_enemy_died(enemy: Node3D, _hit: HitInfo) -> void:
	if is_instance_valid(enemy) and enemy.get(&"is_elite") == true:
		react(ELITE)


func _on_psychosis(total: float, _base: float, _accumulated: float) -> void:
	for kind: StringName in [UNSTABLE, CRITICAL]:
		if is_over(kind, total) and not _over.has(kind):
			_over[kind] = true
			react(kind)


## Psychosis `total` is past `kind`'s mark: UNSTABLE over 40, CRITICAL over 70; with
## the ladder (§8яу.41: the mark 70 gone to 60) UNSTABLE from «Двоение» on, CRITICAL
## from «Подмена» on - their thresholds, «Порог» in them, as the steps count them.
static func is_over(kind: StringName, total: float) -> bool:
	if LADDER.on():
		return LADDER.step_of(total) >= (LADDER.SWAP if kind == CRITICAL else LADDER.DOUBLE)
	return total > (CRITICAL_AT if kind == CRITICAL else UNSTABLE_AT)


func _on_health(hp: float, max_hp: float) -> void:
	var was := _hp
	_hp = hp
	if was < 0.0 or hp >= was:
		return
	_hurt = true
	if max_hp > 0.0 and hp > 0.0 and hp / max_hp <= LOW_SHARE and was / max_hp > LOW_SHARE:
		react(LOW)


func _on_room_cleared() -> void:
	if not _hurt:
		react(CLEAN)
