## The class of civil defence (rules §8яяв): the practice rooms between the shelter and the hall, one lesson after
## another by ROOMS; a new game's first run comes here by the doors' hall_reached, and `finished` leads to the hall.
## A service of the run (docs/engineering.md §14 П1, П6): it sees its port, names no director and no neighbour. What a
## room teaches is its lesson's own file; another room is another row of ROOMS.
## No class_name: preload("res://run/director/lessons.gd").
extends Node

## A room of the class built: its lesson (the screen and the camera take it from here).
signal room_opened(lesson: LESSON)
## The class left, by its last door or skipped.
signal finished

const PORT := preload("res://run/director/lessons_port.gd")
const LESSON := preload("res://run/lessons/lesson.gd")
const STATE := PORT.LIVE.State
const ROOMS: Array[GDScript] = [
	preload("res://run/lessons/store_room.gd"),
	preload("res://run/lessons/dummies_room.gd"),
	preload("res://run/lessons/alarm_room.gd"),
]
## The rules of the class, laid as it begins and off as it ends: a fall costs no health, the partition takes two
## strong strikes.
const SOURCE := &"class"
const RULES: Dictionary[StringName, float] = {&"hero/fall_damage": 0.0, &"break/cover_hits": 2.0}
const TYPE := &"class"
const BOARD_SPEED := 5.0
const BOARD_SCALE := 1.6

var port: PORT
var lesson: LESSON
var _at: int = -1
var _leaving: bool = false
## Out of this room - to the hall, whatever lessons are left.
var _skipped: bool = false


func _init(p_port: PORT) -> void:
	port = p_port
	name = "LessonsPart"
	port.live.state_changed.connect(_on_state_changed)


func start() -> void:
	for key: StringName in RULES:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, RULES[key])
	_at = -1
	_skipped = false
	_next()


## The rest of the class left out: the hall next. A room already on its way out leads there too.
func skip() -> void:
	if port.live.state != STATE.LESSON:
		return
	_skipped = true
	_leave()


func _next() -> void:
	_at += 1
	if _at >= ROOMS.size():
		_finish()
		return
	_drop_lesson()
	lesson = ROOMS[_at].new()
	lesson.port = LESSON.PORT.new()
	lesson.port.arena = port.scene.arena()
	lesson.port.hero = port.scene.hero()
	lesson.port.waves = port.scene.waves()
	lesson.port.drum = port.scene.drum()
	_open_room()


func _open_room() -> void:
	var arena := port.scene.arena()
	port.live.run.room = 0
	arena.build(RoomTemplates.make(lesson.room()))
	port.scene.hero().teleport(arena.get_player_spawn())
	port.set_info(_info())
	port.live.set_state(STATE.LESSON)
	add_child(lesson)
	_leaving = false
	for door in arena.get_doors():
		door.close()
		door.entered.connect(_leave.unbind(1))
	_tell_boards(arena)
	lesson.passed.connect(_on_passed)
	room_opened.emit(lesson)
	lesson.begin()
	port.update_drum()


## The house's boards say the lesson's lines, the first one first, as large and as quick as the hall's.
func _tell_boards(arena: Arena) -> void:
	var lines := LedBoard.set_text(lesson.board())
	for node in get_tree().get_nodes_in_group(LedBoard.GROUP):
		var board := node as LedBoard
		if board == null or not arena.is_ancestor_of(board) or lines.is_empty():
			continue
		board.use_set(lesson.board())
		board.queue.assign([lines[0]])
		board.chars_per_sec = BOARD_SPEED
		board.scale = Vector3.ONE * BOARD_SCALE


## A room of no tier: room 0, no fight (as the shelter's and the hall's).
func _info() -> RoomInfo:
	var info := RoomInfo.new()
	info.type = TYPE
	info.level = port.live.run.level
	info.template = lesson.room()
	info.path = port.live.run.path
	return info


func _on_passed() -> void:
	for door in port.scene.arena().get_doors():
		door.open(Door.KIND_NEXT, Strings.of(port.next_label), &"", Strings.world(port.next_label))


func _leave() -> void:
	if _leaving or port.live.state != STATE.LESSON:
		return
	_leaving = true
	port.through_dark(_go_on)


func _go_on() -> void:
	# Left for the menu in the door's dark: the class is over already.
	if port.live.state != STATE.LESSON:
		return
	if _skipped:
		_finish()
	else:
		_next()


func _finish() -> void:
	_close()
	finished.emit()


func _drop_lesson() -> void:
	port.scene.waves().stop()
	if is_instance_valid(lesson):
		lesson.queue_free()
	lesson = null


## Nothing of the class stays past it: its rules, its bodies, the drum's charge.
func _close() -> void:
	if _at < 0:
		return
	_at = -1
	Tuning.remove_modifiers(SOURCE)
	_drop_lesson()
	if port.scene.drum() != null:
		port.scene.drum().start_cooldown(0.0)


## Out of it any other way (the run left for the menu, begun anew).
func _on_state_changed(state: STATE) -> void:
	if state != STATE.LESSON:
		_close()


func _exit_tree() -> void:
	Tuning.remove_modifiers(SOURCE)
