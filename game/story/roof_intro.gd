## Rules §8ф.5 (task 21, idea 6): the roof's entrance - as the Brigade's (§8у.7).
## The spire's board lights «ПОСТОРОННИЙ НА КРЫШЕ» (LED_ROOF_1), the Housekeeper
## says one line in the dialogue window (the plate «Управдом», no portrait; its
## text amber - the house's voice, §8ц): the first meeting ([talks]
## housekeeper/met, «roof_met» - «Новая игра» wipes it) its first line, about
## FIRST_SEC; the next ones a line of the others at random, never the same
## twice running, SHORT_SEC. While it lasts the core holds (HouseCore.held: no
## wave called, no beam) and the hero has no control. E: the rest of the line,
## then the fight; E held HOLD_SEC: the fight at once. RunDirector makes it as
## the roof's fight begins (roof/intro 1; TestCase 0).
class_name RoofIntro
extends Node

signal finished(skipped: bool)

const WHO := &"housekeeper"
const MET_KEY := "met"
const LAST_KEY := "intro_last"
const LINES := "ROOF_INTRO_%d"
const TITLE := &"NAME_HOUSEKEEPER"
const ENTRY := &"LED_ROOF_1"
const FIRST_SEC := 6.0
const SHORT_SEC := 2.5
const HOLD_SEC := 1.0
const CHARS_PER_SEC := 60.0
## The house's amber (the workshops' lamps', under the allies' ochre).
const VOICE := Color(1.0, 0.74, 0.5)

var core: HouseCore
var board: LedBoard
var first: bool = false
var key: StringName = &""
var skipped: bool = false
var _player: Node
var _running: bool = false
var _age: float = 0.0
var _typed: float = 0.0
var _held_e: float = 0.0


## The Housekeeper's lines, in order.
static func lines() -> Array[StringName]:
	return LedBoard.numbered(LINES)


## §8ф.5: the roof met (its first entrance seen).
static func met() -> bool:
	return MetaStore.talk_value(WHO, MET_KEY) != 0


func start(p_core: HouseCore, p_board: LedBoard, player: Node) -> void:
	core = p_core
	board = p_board
	_player = player
	first = not met()
	key = _choose()
	MetaStore.set_talk_value(WHO, MET_KEY, 1)
	_running = true
	core.held = true
	_hold_hero(true)
	if board != null and is_instance_valid(board):
		board.show_still(Strings.of(ENTRY))
	_show()


func is_running() -> bool:
	return _running


func seconds() -> float:
	return FIRST_SEC if first else SHORT_SEC


func is_typing() -> bool:
	return _typed < float(Strings.of(key).length())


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
	if not is_instance_valid(core) or core.is_fallen():
		_end(true)
		return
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
		(panel as TalkPanel).show_speaker(WHO, Strings.of(TITLE), Strings.of(key), int(_typed) if is_typing() else -1, "", VOICE)


func _end(was_skipped: bool) -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(core):
		core.held = false
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


func _hold_hero(hold: bool) -> void:
	if _player != null and is_instance_valid(_player) and &"control_enabled" in _player:
		_player.set(&"control_enabled", not hold)
