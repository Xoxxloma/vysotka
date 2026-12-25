## Rules §8р.2, the Housekeeper's voice: the house answers what the intruder does - a reaction
## (LedBoard.REACTS, line LED_REACT_<KIND>_<N>) on every LED board of the room in progress; `led/reactions` 0 -
## none. §8яю.2: the tier's alarm on the same boards - its change over the beaten boss, a line in the tier's rooms. RunDirector's child (setup at its setup, new_run at its begin).
class_name HouseVoice
extends Node

const RunLive := preload("res://run/run_live.gd")
const ALARM := preload("res://run/alarm.gd")
const ALARM_WORDS := preload("res://run/alarm_words.gd")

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
## The hero's health share at or under which: low.
const LOW_SHARE := 0.25
## The boards' light flashes this long (s) with a change of the alarm.
const ALARM_FLASH := 1.2

## The reactions said in this run, in order (kinds) - the tests, the run's log.
var said: Array[StringName] = []
var _director: RunLive
var _arena: Arena
var _health: Health
var _broken: int = 0
var _hurt: bool = false
var _hp: float = -1.0
var _over: Dictionary[StringName, bool] = {}
var _rng := RandomNumberGenerator.new()


func setup(director: RunLive, arena: Arena, player: Node) -> void:
	_director = director
	_arena = arena
	_rng.randomize()
	if not director.room_started.is_connected(_on_room_started):
		director.room_started.connect(_on_room_started)
		director.alarm_changed.connect(_on_alarm_changed)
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


## Says `kind` on the boards of the room in progress (one line of its for all; LedBoard.react:
## one a board each `led/react_cooldown`, a newer one taking the waiting one's place). Kinds:
## DAMAGE the room's 3rd thing broken; ELITE an elite down; UNSTABLE / CRITICAL psychosis past
## is_over the first time in the run (the word «психоз» never on a board); CLEAN a room cleared
## unhurt; LOW the hero down to LOW_SHARE of his health.
func react(kind: StringName) -> void:
	if not on() or _arena == null or not is_inside_tree():
		return
	var keys := LedBoard.react_keys(kind)
	if keys.is_empty():
		return
	var text := Strings.world(keys[_rng.randi_range(0, keys.size() - 1)])
	said.append(kind)
	for board in _boards():
		board.react(text)


## The boards of the room in progress.
func _boards() -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	if _arena == null or not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group(LedBoard.GROUP):
		var board := node as LedBoard
		if board != null and _arena.is_ancestor_of(board):
			out.append(board)
	return out


## §8яю.2: the alarm changed by the win - still on the boards till the room goes, on each after the beaten boss's last
## word there; told once a board has shown it.
func _on_alarm_changed(change: AlarmChange) -> void:
	var text := ALARM_WORDS.of_change(change, Strings.world)
	var boards := _boards()
	if text == "" or boards.is_empty():
		return
	for board in boards:
		board.after_shown.connect(ALARM.shown.bind(change.tier), CONNECT_ONE_SHOT)
		board.show_after(text, ALARM_FLASH)


## §8яю.2: a tier on alarm says so in each fighting room, after the lines the room came with; a boss's boards and
## an easter's are their own.
func _tell_alarm(info: RoomInfo) -> void:
	if not info.fight or info.type == Tiers.BOSS or info.place != &"":
		return
	var text := ALARM_WORDS.in_room(_director.tier_alarm(Tiers.def(info.level).alarm_tier), info.room)
	if text == "":
		return
	for board in _boards():
		board.queue.push_back(text)


func _room_reset() -> void:
	_broken = 0
	_hurt = false
	if _health != null:
		_hp = _health.hp


func _on_room_started(info: RoomInfo) -> void:
	_room_reset()
	_tell_alarm(info)


func _on_thing_broken(_thing: Node3D, _break_class: StringName, _cause: StringName) -> void:
	_broken += 1
	if _broken == BROKEN:
		react(DAMAGE)


func _on_enemy_died(enemy: Actor, _hit: HitInfo) -> void:
	if is_instance_valid(enemy) and enemy.is_elite:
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
	if Psychosis.ladder_on():
		return Psychosis.step_of(total) >= (Psychosis.SWAP if kind == CRITICAL else Psychosis.DOUBLE)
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
