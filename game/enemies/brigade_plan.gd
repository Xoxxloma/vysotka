## The Brigade's plan (§8у.4, §8у.13: a counter of the hero's mistakes) and its boards: the wall's nearest and the
## shift's big board when the room has it - «ПЛАН СМЕНЫ: N %», «досрочно», «опыт учтён», «план сорван», the foreman's
## board's events between them. The Brigade's part `plan_boards`; the plan's numbers are the Brigade's fields.
extends RefCounted

## The room's sound it asks its stand-ins of (AudioDirector is it).
const ROOM_SOUND := preload("res://core/room_sound.gd")

var brigade: Brigade
## The shift's big board (ShiftBoard) when the room has it - the plan, «досрочно» and the plan failed there; the
## wall's then the events and its own slogans between them. Its moment's hold and the line it shows.
var _shift: ShiftBoard
var _shift_hold: float = 0.0
var _shift_text: String = ""
var _rush_left: float = 0.0
var _taken: float = 0.0
var _board_text: String = ""
var _board_hold: float = 0.0
## True while the hold is a moment of its own («досрочно», «опыт учтён»): the
## foreman's board's events (show_on_wall) never cut it.
var _board_own: bool = false
var _audio: Node


func _init(owner_brigade: Brigade) -> void:
	brigade = owner_brigade


## +plan_rate a second; ahead of time at 100 %; the HUD and the wall's board told.
func tick(delta: float) -> void:
	if _rush_left > 0.0:
		_rush_left -= delta
		if _rush_left <= 0.0:
			brigade.hurry = 1.0
	add(Brigade.tuned(&"t2boss/plan_rate") * delta)
	_board_hold = maxf(_board_hold - delta, 0.0)
	_shift_hold = maxf(_shift_hold - delta, 0.0)
	_tell_board()


## The plan moved by `percent` (a hit on the hero +10, every 150 taken -5).
func add(percent: float) -> void:
	var before := roundi(brigade.plan)
	brigade.plan = clampf(brigade.plan + percent, 0.0, 100.0)
	brigade.plan_peak = maxf(brigade.plan_peak, brigade.plan)
	if brigade.plan >= 100.0:
		_plan_done()
	if roundi(brigade.plan) != before:
		brigade.plan_changed.emit(brigade.plan)
		brigade.tell_bar()


## §8у.13: `amount` taken from its bar - every t2boss/plan_cut_every taken -plan_cut («срыв плана»).
func taken(amount: float) -> void:
	_taken += amount
	var every := Brigade.tuned(&"t2boss/plan_cut_every")
	while every > 0.0 and _taken >= every:
		_taken -= every
		add(-Brigade.tuned(&"t2boss/plan_cut"))


## «ПЛАН ВЫПОЛНЕН ДОСРОЧНО»: ×1.3 for 10 s, the plan back to 40 %, the board
## flashing it, a sound.
func _plan_done() -> void:
	brigade.plan = Brigade.PLAN_AFTER_DONE
	brigade.rushes += 1
	brigade.hurry = Brigade.RUSH
	_rush_left = Brigade.RUSH_SEC
	brigade.plan_done.emit()
	var board := plan_board()
	if board is ShiftBoard:
		# «Досрочно» is the shift's board's moment; the wall's events go on.
		_shift_hold = Brigade.PLAN_DONE_SHOWN
		_shift_text = ""
	else:
		_board_hold = Brigade.PLAN_DONE_SHOWN
		_board_own = true
		_board_text = ""
	if board != null:
		board.show_still(Strings.world(Brigade.PLAN_DONE_TEXT))
		board.flash(Brigade.PLAN_DONE_FLASH)
	_sound(Brigade.PLAN_DONE_SOUND)


## §8ц.2: the remembered formation first - «ОПЫТ УЧТЁН» on the wall's board a moment of its own.
func experience() -> void:
	_board_hold = Brigade.EXPERIENCE_SHOWN
	_board_own = true
	var board := wall_board()
	if board != null:
		board.show_still(Strings.world(Brigade.EXPERIENCE_TEXT))
		_board_text = ""


## §8у.8: «ПЛАН СОРВАН» flashing on the plan's board (the shift's when the room has it).
func failed() -> void:
	var board := plan_board()
	if board != null:
		board.last_word(Strings.world(Brigade.FALL_TEXT), Brigade.PLAN_DONE_FLASH)


## The wall's board: «ПЛАН СМЕНЫ: N %», still (not after «досрочно» a moment). With the shift's board in the room
## «ПЛАН N %» (HUD_PLAN) there, and the wall's board, its event over, back to its own slogans.
func _tell_board() -> void:
	var shift := shift_board()
	if shift != null:
		if _shift_hold <= 0.0:
			var line := Strings.world(Brigade.SHIFT_PLAN) % roundi(brigade.plan)
			if line != _shift_text:
				_shift_text = line
				shift.show_still(line)
		var wall := wall_board()
		if wall != null and _board_hold <= 0.0 and wall.still and not brigade.is_falling():
			wall.still = false
		return
	if _board_hold > 0.0:
		return
	var board := wall_board()
	if board == null:
		return
	var text := Strings.world(Brigade.PLAN_SHIFT) % roundi(brigade.plan)
	if text != _board_text:
		_board_text = text
		board.show_still(text)


## An event of the foreman's board on the wall's too - its full text (BrigadeBoard: its lines joined by « · ») for
## `seconds`, a long one run through; never over a moment of its own (_board_own) nor after its fall; an `urgent`
## one (a fail) cuts another event's, a slogan never does.
func show_on_wall(text: String, seconds: float, urgent: bool = false) -> void:
	if text.is_empty() or brigade.is_falling() or (brigade.health != null and brigade.health.is_dead()) or (_board_hold > 0.0 and (_board_own or not urgent)):
		return
	var board := wall_board()
	if board == null:
		return
	_board_hold = seconds if board.fits(text) else maxf(seconds, float(text.length()) / LedBoard.CHARS_PER_SEC)
	_board_own = false
	board.show_still(text)
	_board_text = ""


## The board of the plan, «досрочно» and the plan failed: the shift's when the room has it, else the wall's.
func plan_board() -> LedBoard:
	var shift := shift_board()
	return shift if shift != null else wall_board()


## The room's shift board (ShiftBoard), found once; null without one.
func shift_board() -> ShiftBoard:
	if _shift != null and is_instance_valid(_shift):
		return _shift
	_shift = null
	if not brigade.is_inside_tree():
		return null
	for node in brigade.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if node is ShiftBoard and Brigade.flat((node as Node3D).global_position).distance_to(Brigade.flat(brigade.global_position)) < 30.0:
			_shift = node
			break
	return _shift


## The room's board nearest it (the wall's: the events; the plan's without a
## shift board; never the hall's goal board, Groups.HALL_BOARDS), found once.
func wall_board() -> LedBoard:
	if brigade.plan_board != null and is_instance_valid(brigade.plan_board):
		return brigade.plan_board
	brigade.plan_board = null
	if not brigade.is_inside_tree():
		return null
	var best := INF
	for node in brigade.get_tree().get_nodes_in_group(LedBoard.GROUP):
		var board := node as LedBoard
		if board == null or board.is_in_group(Groups.HALL_BOARDS) or board is ShiftBoard:
			continue
		var distance := Brigade.flat(board.global_position).distance_to(Brigade.flat(brigade.global_position))
		if distance < best and distance < 30.0:
			best = distance
			brigade.plan_board = board
	return brigade.plan_board


func _sound(sound: StringName) -> void:
	if _audio == null or not is_instance_valid(_audio):
		_audio = ROOM_SOUND.find_in(brigade.get_tree().root)
	if _audio != null:
		(_audio as ROOM_SOUND).play(sound)
