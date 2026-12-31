## Rules §8у.7: the Brigade's entrance, as the Trio's short one (§8о.4) - the wall's
## board lights up and the foreman says one line while the Brigade stands and the
## hero has no control; E finishes the line, E held skips.
class_name BrigadeIntro
extends BossEntrance

const WHO := &"foreman"
const MET_KEY := "met"
const LAST_KEY := "intro_last"
const LINES := "BOSS2_INTRO_%d"
const TITLE := &"NAME_FOREMAN"
const ENTRY := &"LED_BRIGADE_ENTRY"
const FIRST_SEC := 6.0
const SHORT_SEC := 2.5
const HOLD_SEC := 1.0
const SPOKEN := preload("res://text/spoken.gd")
## Typed as the talks (§8н.14).
const CHARS_PER_SEC := 60.0

var brigade: Brigade
## The first meeting (the longer one).
var first: bool = false
## The line said (a key).
var key: StringName = &""
var skipped: bool = false
## §8ц.9-10: `key` is about the last fight or the Brigade's note.
var _of_memory: bool = false
var _age: float = 0.0
var _typed: float = 0.0
var _held_e: float = 0.0
## The talk's windows, made at the first read (_talk_panels).
var _panels: GroupList


## The foreman's lines, in order.
static func lines() -> Array[StringName]:
	return LedBoard.numbered(LINES)


## The run's call: its entrance as it comes in (its body the call's).
func play(cue: STAGE_CUE) -> void:
	start(cue.actor as Brigade, cue.hero, cue.line)


## Starts it for the hero `player`; `memory` - the foreman's line about the last fight or the note (§8ц.9-10), &"" one
## of his own. The meeting line he has not said yet stays for the next time.
func start(p_brigade: Brigade, player: Node, memory: StringName = &"") -> void:
	brigade = p_brigade
	_player = player
	_of_memory = memory != &""
	first = MetaStore.talk_value(WHO, MET_KEY) == 0 and not _of_memory
	key = memory if _of_memory else _choose()
	if not _of_memory:
		MetaStore.set_talk_value(WHO, MET_KEY, 1)
	_running = true
	brigade.held = true
	_hold_hero(true)
	var board := brigade.wall_board()
	if board != null:
		board.show_still(Strings.world(ENTRY))
	_show()


## Its length: the first meeting's, the next ones'; a line about the last fight is read to its end.
func seconds() -> float:
	if _of_memory:
		return SPOKEN.seconds(Strings.of(key), SHORT_SEC)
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
	return SPOKEN.next(all.slice(1), WHO, LAST_KEY)


func _process(delta: float) -> void:
	if not _running:
		return
	if not is_instance_valid(brigade) or not brigade.is_active():
		_end(true)
		return
	# A long frame (a room just built) is no step of it.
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
		(panel as TalkPanel).show_speaker(WHO, Strings.of(TITLE), Strings.of(key), int(_typed) if is_typing() else -1, "", Palette.DANGER)


func _end(was_skipped: bool) -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(brigade):
		brigade.held = false
	for panel in _talk_panels():
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


## The talk's windows (their group kept for the tick's reads: engineering §11.2); made at the first.
func _talk_panels() -> Array[Node]:
	if _panels == null:
		_panels = GroupList.new(get_tree(), TalkPanel.GROUP)
	return _panels.nodes()
