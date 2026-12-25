## Rules §8ф.5: the roof's entrance, as the Brigade's (§8у.7) - the spire's board
## lights up and the Housekeeper says one line in amber (§8ц) while the core holds
## and the hero has no control; E finishes the line, E held skips.
class_name RoofIntro
extends BossEntrance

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
var _age: float = 0.0
var _typed: float = 0.0
var _held_e: float = 0.0
## The talk's windows, made at the first read (_talk_panels).
var _panels: GroupList


## The Housekeeper's lines, in order.
static func lines() -> Array[StringName]:
	return LedBoard.numbered(LINES)


## §8ф.5: the roof met (its first entrance seen).
static func met() -> bool:
	return MetaStore.talk_value(WHO, MET_KEY) != 0


## The run's call: its entrance over the core held (the call's body), the spire's board (the call's).
func play(cue: STAGE_CUE) -> void:
	var held: HouseCore = cue.actor
	var spire: LedBoard = cue.board
	start(held, spire, cue.hero)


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
		board.show_still(Strings.world(ENTRY))
	_show()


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
	for panel in _talk_panels():
		(panel as TalkPanel).show_speaker(WHO, Strings.of(TITLE), Strings.of(key), int(_typed) if is_typing() else -1, "", VOICE)


func _end(was_skipped: bool) -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(core):
		core.held = false
	for panel in _talk_panels():
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


## The talk's windows (their group kept for the tick's reads: engineering §11.2); made at the first.
func _talk_panels() -> Array[Node]:
	if _panels == null:
		_panels = GroupList.new(get_tree(), TalkPanel.GROUP)
	return _panels.nodes()
