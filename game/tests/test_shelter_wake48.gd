## The author on build task-48 (seed 548821, «Продолжить» with his save): «я
## очнулся в убежище, и почему я не могу двигаться?» - «пока ничего не купил у
## медика, я не мог двигаться». He comes to in the doctor's chair, in the doctor's
## reach (§8н.8): the E that turned the entry lines (task 27 §2) opened the doctor's
## talk, whose world pause holds him (§8н.14) till Esc or the shop; after a death the
## E that shut the summary plate (§8яж.4) did the same. Now, seated, nobody is in
## his reach (BasementTalk._free) - E turns the entry lines - and the plate's E is
## the plate's alone (BasementTalk._plate_takes_e); E talks once he is up.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const WALK_FRAMES := 12

var _scene: Node


func pinned() -> Dictionary:
	return {&"run/basement": 1.0, &"story/intro": 1.0, &"run/end_screen": 0.0}


func cleanup() -> void:
	StoryDirector.pending_summary = {}
	Input.action_release(&"interact")
	Input.action_release(&"move_down")
	if tree != null:
		tree.paused = false
	super()


## main.tscn with the three in the shelter (R-88: scrap from before - a return).
func _main() -> RunDirector:
	MetaStore.add_scrap(30)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4801)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	var director: RunDirector = _scene.get(&"director")
	director.restart_requested.disconnect(_scene.restart)
	return director


## A death in room 1, the violet noise, the scene again as a restart reloads it.
func _after_a_death() -> RunDirector:
	var director := await _main()
	director.call(&"_on_exit_asked")
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.FIGHT, "control: room 1")
	var player: Player = _scene.get(&"player")
	player.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
	await seconds(DeathNoise.NOISE_SEC + 0.3)
	_scene.queue_free()
	await physics_frames(1)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	director = _scene.get(&"director")
	director.restart_requested.disconnect(_scene.restart)
	return director


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


## How far a walk down of WALK_FRAMES carries him (flat metres).
func _walk() -> float:
	var player: Player = _scene.get(&"player")
	var from := player.global_position
	Input.action_press(&"move_down")
	await physics_frames(WALK_FRAMES)
	Input.action_release(&"move_down")
	await physics_frames(1)
	return Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()


func _doctor_reach(director: RunDirector) -> bool:
	var player: Player = _scene.get(&"player")
	for ally in director.get_allies():
		if ally.who == BasementAlly.DOCTOR:
			var offset := player.global_position - ally.talk_from()
			return Vector2(offset.x, offset.z).length() <= BasementTalk.REACH
	return false


func test_after_a_continue_he_walks_at_once() -> bool:
	var director := await _main()
	check(director.in_basement(), "control: the shelter")
	check_eq(director.get_allies().size(), 3, "control: the three there")
	var player: Player = _scene.get(&"player")
	check(player.is_seated(), "§8н.8 he comes to in the doctor's chair")
	check(player.has_control(), "his control on as he comes to")
	var moved := await _walk()
	check(not player.is_seated(), "§8н.8 the first move gets him up")
	check(moved > 0.2, "and he walks at once: %.2f m" % moved)
	check(director.talking_ally() == null, "no talk opened by itself")
	return true


## The author's way: E while the three's entry lines run, he still in the chair.
func test_seated_e_turns_the_entry_lines_not_the_doctor_s_talk() -> bool:
	var director := await _main()
	var talk := director.basement_talk()
	check(_doctor_reach(director), "control: he comes to in the doctor's reach")
	await seconds(BasementTalk.ENTRY_DELAY + 0.3)
	check(talk.barking(), "control: an entry line said")
	var said := int(talk.get(&"_entry_at"))
	await _press(&"interact")
	check(director.talking_ally() == null, "§8н.8 E in the chair opens no talk")
	check_eq(int(talk.get(&"_entry_at")), said + 1, "task 27 §2: E turns the entry line (no one in reach seated)")
	var player: Player = _scene.get(&"player")
	check(player.has_control(), "his control on")
	check(talk.hint_ally() == null, "no «E — поговорить» over the doctor while he sits")
	var moved := await _walk()
	check(moved > 0.2, "he walks at once: %.2f m" % moved)
	check(_doctor_reach(director), "control: up, still in the doctor's reach")
	await _press(&"interact")
	var talking := director.talking_ally()
	check(talking != null and talking.who == BasementAlly.DOCTOR, "up, E talks to the doctor as ever")
	return true


## After a death: up from the chair (moving never shuts the plate), in the doctor's
## reach, E shuts the plate and opens no talk.
func test_after_a_death_the_plate_s_e_is_the_plate_s() -> bool:
	var director := await _after_a_death()
	check(director.in_basement(), "control: back in the shelter")
	var plate := director.story().plate
	check(plate.is_open() and plate.is_held(), "control: the summary plate waits for E")
	await seconds(SummaryPlate.LOCK_SEC + 0.1)
	await _step_up()
	check(plate.is_open(), "control: moving never shuts the plate")
	check(_doctor_reach(director), "control: up, in the doctor's reach")
	await _press(&"interact")
	check(not plate.is_open(), "§8яж.4 E shuts the plate")
	check(director.talking_ally() == null, "§8н.8 and opens no talk with the doctor")
	var player: Player = _scene.get(&"player")
	check(player.has_control(), "his control on")
	var moved := await _walk()
	check(moved > 0.2, "he walks at once after the plate: %.2f m" % moved)
	check(_doctor_reach(director), "control: still in the doctor's reach")
	await _press(&"interact")
	var talking := director.talking_ally()
	check(talking != null and talking.who == BasementAlly.DOCTOR, "E after the plate talks to the doctor as ever")
	return true


## The plate reads E in _process: at a high frame rate it may shut before the
## talk's physics tick sees the press - the press is still the plate's.
func test_the_plate_shut_first_its_e_still_opens_no_talk() -> bool:
	var director := await _after_a_death()
	var plate := director.story().plate
	check(plate.is_open(), "control: the summary plate")
	await seconds(SummaryPlate.LOCK_SEC + 0.1)
	await _step_up()
	Input.action_press(&"interact")
	plate.close()
	await physics_frames(3)
	check(director.talking_ally() == null, "the E that shut the plate opens no talk")
	Input.action_release(&"interact")
	await physics_frames(2)
	await _press(&"interact")
	check(director.talking_ally() != null, "the next E talks")
	return true


## Up from the chair by a short step down.
func _step_up() -> void:
	Input.action_press(&"move_down")
	await physics_frames(3)
	Input.action_release(&"move_down")
	await physics_frames(2)
	var player: Player = _scene.get(&"player")
	check(not player.is_seated(), "control: up from the chair")
