## Rules §8у.7 (task 21, idea 5): the Brigade's entrance - as the Trio's short
## one (§8о.4). Its wall's board lights «БРИГАДА КОММУНИСТИЧЕСКОГО ТРУДА · ПЛАН НА
## СМЕНУ: ПОСТОРОННИЙ», the foreman says one line in the dialogue window (the
## plate «Бригадир», no portrait: none is made): the first meeting ([talks]
## foreman/met - «Новая игра» wipes it) its first line, about FIRST_SEC; the
## next ones a line of the others at random, never the same twice running,
## SHORT_SEC. While it lasts the Brigade stands (Brigade.held: no formation, no
## plan) and the hero has no control. E: the rest of the line, then the fight;
## E held HOLD_SEC: the fight at once. RunDirector makes it as the Brigade
## comes in (boss2/intro 1; TestCase 0).
class_name BrigadeIntro
extends Node

signal finished(skipped: bool)

const WHO := &"foreman"
const MET_KEY := "met"
const LAST_KEY := "intro_last"
const LINES := "BOSS2_INTRO_%d"
const TITLE := &"NAME_FOREMAN"
const ENTRY := &"LED_BRIGADE_ENTRY"
const FIRST_SEC := 6.0
const SHORT_SEC := 2.5
const HOLD_SEC := 1.0
## Typed as the talks (§8н.14).
const CHARS_PER_SEC := 60.0

var brigade: Brigade
## The first meeting (the longer one).
var first: bool = false
## The line said (a key).
var key: StringName = &""
var skipped: bool = false
var _player: Node
var _running: bool = false
var _age: float = 0.0
var _typed: float = 0.0
var _held_e: float = 0.0


## The foreman's lines, in order.
static func lines() -> Array[StringName]:
	return LedBoard.numbered(LINES)


func start(p_brigade: Brigade, player: Node) -> void:
	brigade = p_brigade
	_player = player
	first = MetaStore.talk_value(WHO, MET_KEY) == 0
	key = _choose()
	MetaStore.set_talk_value(WHO, MET_KEY, 1)
	_running = true
	brigade.held = true
	_hold_hero(true)
	var board: LedBoard = brigade.call(&"_board")
	if board != null:
		board.show_still(Strings.of(ENTRY))
	_show()


func is_running() -> bool:
	return _running


## Its length: the first meeting's, the next ones'.
func seconds() -> float:
	return FIRST_SEC if first else SHORT_SEC


func is_typing() -> bool:
	return _typed < float(Strings.of(key).length())


## The first meeting the first line; after it one of the others at random, never
## the one said last.
func _choose() -> StringName:
	var all := lines()
	if all.is_empty():
		return &""
	if first or all.size() == 1:
		MetaStore.set_talk_value(WHO, LAST_KEY, 0)
		return all[0]
	var last := MetaStore.talk_value(WHO, LAST_KEY, 0)
	var pool: Array[int] = []
	for index in range(1, all.size()):
		if index != last:
			pool.append(index)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var at := pool[rng.randi_range(0, pool.size() - 1)]
	MetaStore.set_talk_value(WHO, LAST_KEY, at)
	return all[at]


func _process(delta: float) -> void:
	if not _running:
		return
	if not is_instance_valid(brigade) or not brigade.is_active():
		_end(true)
		return
	# A long frame (a room just built) no step of it.
	_age += minf(delta, 0.1)
	if is_typing():
		_typed = minf(_typed + delta * CHARS_PER_SEC, float(Strings.of(key).length()))
	_show()
	if Input.is_action_pressed(&"interact"):
		_held_e += delta
		if _held_e >= HOLD_SEC:
			skipped = true
			_end(true)
			return
	elif _held_e > 0.0:
		_held_e = 0.0
		if is_typing():
			_typed = float(Strings.of(key).length())
		else:
			_end(false)
			return
	if _age >= seconds() and not is_typing():
		_end(false)


func _show() -> void:
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).show_speaker(WHO, Strings.of(TITLE), Strings.of(key), int(_typed) if is_typing() else -1, "", Palette.DANGER)


func _end(was_skipped: bool) -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(brigade):
		brigade.held = false
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


func _hold_hero(hold: bool) -> void:
	if _player != null and is_instance_valid(_player) and &"control_enabled" in _player:
		_player.set(&"control_enabled", not hold)
