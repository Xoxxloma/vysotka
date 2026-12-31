## Rules §8яю.2 with a beaten boss's own word on its boards, in the game's own rooms: the Brigade's «ПЛАН СОРВАН» stands
## its time and the tier's alarm takes the board after it; a boss with no word on the boards has the alarm at once.
extends TestCase

const MAIN := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")
const ALARM := preload("res://run/alarm.gd")
const SOURCE := &"test_boss_last_word"
const SEED := 2001

var _scene: MAIN


func pinned() -> Dictionary:
	return {
		&"run/start_at_boss": 1.0,  # The run begins in the boss's room: the way to it is not looked at here.
		&"run/basement": 0.0,  # As above: no shelter before it.
		&"story/intro": 0.0,  # Nor the new game's comic.
	}


func cleanup() -> void:
	if is_instance_valid(_scene):
		_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	tree.paused = false
	super()


## The fight with tier `tier`'s boss on, one win short of its alarm's first level.
func _fight(tier: int) -> void:
	for of: int in [1, tier]:
		var alarm := ALARM.saved(of)
		alarm.beaten = true
		alarm.wins = alarm.to_next - 1 if of == tier else 0
		ALARM.keep(alarm)
	MetaStore.set_boss_met()
	Tuning.add_modifier(SOURCE, &"run/start_tier", Tuning.Op.SET, float(tier))
	MAIN.pending_seed = SEED
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	var director := _scene.director
	check(await _until(func() -> bool: return director.state == RunDirector.State.FIGHT and not director.services.bosses.entrance_running()), "control: the fight")
	check(director.run.writes_progress, "control: the run counts")


func _until(what: Callable, most: float = 12.0) -> bool:
	for _i: int in roundi(most * Engine.physics_ticks_per_second):
		if what.call():
			return true
		await physics_frames(1)
	return what.call()


func _boards() -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	for board: LedBoard in _scene.arena.find_children("*", "LedBoard", true, false):
		out.append(board)
	return out


func test_the_brigade_s_plan_failed_then_the_alarm() -> bool:
	await _fight(2)
	var brigade := tree.get_first_node_in_group(Brigade.GROUP) as Brigade
	check(brigade != null, "control: the Brigade")
	if brigade == null:
		return true
	var board := brigade.plan_boards.plan_board()
	check(board != null, "control: its plan's board")
	var last := HitInfo.make(brigade.health.max_hp * 10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, &"test")
	last.true_damage = true
	brigade.health.apply_hit(last)
	check_eq(board.shown, Strings.of(Brigade.FALL_TEXT), "its last word")
	check(await _until(func() -> bool: return ALARM.saved(2).level == 1), "control: the win counted")
	check_eq(board.shown, Strings.of(Brigade.FALL_TEXT), "won: its word stands")
	var up := Strings.of(&"ALARM_UP_1") % 2
	check(await _until(func() -> bool: return board.shown == up, LedBoard.tuned(&"led/last_word_sec")), "then the alarm: %s" % board.shown)
	await seconds(3.0)
	for each in _boards():
		check(each.still and each.shown == up, "on %s till the room goes: %s" % [each.name, each.shown])
	check(ALARM.saved(2).news == null, "told")
	return true


func test_a_boss_without_a_word_on_the_boards_has_the_alarm_at_once() -> bool:
	await _fight(3)
	check(not _boards().is_empty(), "control: a board in his room")
	_scene.director.services.bosses.win_tier()
	for board in _boards():
		check_eq(board.shown, Strings.of(&"ALARM_UP_1") % 3, "at once on %s" % board.name)
	check(ALARM.saved(3).news == null, "told")
	return true
