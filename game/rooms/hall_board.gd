## Rules §8н.7, §8н.15б: the hall's LED board over the way to room 1 - only the
## goal line (LED_HALL_GOAL), over and over, led/hall_speed signs a second;
## goal_passed once it has run through once.
class_name HallBoard
extends LedBoard

signal goal_passed

const SPEED_KEY := &"led/hall_speed"
const SPEED := 5.0
const GOAL_KEY := "LED_HALL_GOAL"
## The line when the strings' table has no such key.
const GOAL_TEXT := "ВЫХОДЫ ИЗ ЗДАНИЯ ЗАКРЫТЫ · ЭВАКУАЦИЯ — ЧЕРЕЗ КРЫШУ"
const HALL_GROUP := Groups.HALL_BOARDS
## Over the way on, its length as seen (m).
const HALL_LENGTH := 4.0
## Its letters this many times a board's, to read from the game's camera at a
## glance: the whole board scaled, its face HALL_LENGTH long.
const SCALE_KEY := &"led/hall_scale"
const SCALE := 2.0

## How many times the goal line has passed out at the left.
var passes: int = 0


static func goal() -> String:
	var text := String(TranslationServer.translate(GOAL_KEY))
	return GOAL_TEXT if text == GOAL_KEY or text.is_empty() else text


## Hangs the hall's board over `door` (a point of the north wall) under `look`.
static func hang(look: Node3D, door: Vector2) -> HallBoard:
	var board := HallBoard.new()
	board.name = "HallBoard"
	var scale_by := clampf(Tuning.f(SCALE_KEY, SCALE), 0.5, 4.0)
	board.length = HALL_LENGTH / scale_by
	board.scale = Vector3.ONE * scale_by
	board.seed = 47
	# Its middle as high as a board's over a door, its bottom no lower for its size.
	board.position = Vector3(door.x, OVER_DOOR_HEIGHT + 0.12 * (scale_by - 1.0), door.y + OVER_DOOR_OUT)
	look.add_child(board)
	return board


func _ready() -> void:
	chars_per_sec = maxf(Tuning.f(SPEED_KEY, SPEED), 0.5)
	queue = [goal()]
	super()
	add_to_group(HALL_GROUP)
	message_passed.connect(_on_message_passed)


func _on_message_passed(text: String) -> void:
	# The goal again, nothing else in between.
	queue.append(goal())
	if text == goal():
		passes += 1
		if passes == 1:
			goal_passed.emit()


## Seconds from the board's start till the goal line has passed out once at
## this speed: its empty start, the line through the face, the empty run after.
func goal_seconds() -> float:
	return START_EMPTY + float(goal().length() * (GLYPH_COLS + GLYPH_GAP) + columns + EMPTY_RUN) / (chars_per_sec * float(GLYPH_COLS + GLYPH_GAP))
