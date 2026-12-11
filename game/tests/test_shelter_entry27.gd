## Task 27 §2-3, slice 2: as the hero comes back to the shelter (the story on,
## the three there) one of them speaks a set of his (§8як.1, aac730d) - each line over its head and
## as the subtitle with his portrait (TalkPanel.show_bark), one after another
## (BasementTalk.bark_seconds each), then quiet; E with no one in reach shows
## the next; a talk ends them. Without the story no entry lines.
## Its own lines (Dialogues.use_data): the scriptwriter's live in the file.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const DATA := {
	"teacher": {"in": [{"id": "b1", "cond": "death_brute", "lines": ["T_BRUTE_LINE", "T_BRUTE_LINE_2"]}]},
	"engineer": {"in": [{"id": "b1", "cond": "death_brute", "lines": ["E_BRUTE_LINE", "E_BRUTE_LINE_2"]}]},
	"doctor": {"in": [{"id": "b1", "cond": "death_brute", "lines": ["D_BRUTE_LINE", "D_BRUTE_LINE_2"]}]},
}
## Far from the three and the door (the basement's floor).
const AWAY := Vector3(0.0, 0.0, 1.5)


func pinned() -> Dictionary:
	return {&"run/basement": 1.0, &"story/intro": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0, &"meta/shop": 0.0}


func cleanup() -> void:
	for action: StringName in [&"interact"]:
		Input.action_release(action)
	tree.paused = false
	Dialogues.reload()
	# The story's knob off (test_without_the_story_no_entry_lines) goes with the test.
	Tuning.remove_modifiers(&"test_shelter_entry27")
	super.cleanup()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


## The shelter after a death by the brute (a return in the save, the three there).
func _start(story: bool = true) -> Array:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(5)
	MetaStore.add_story_return()
	ShelterTalks.pose(&"death_brute")
	if not story:
		Tuning.add_modifier(&"test_shelter_entry27", &"story/intro", Tuning.Op.SET, 0.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 27)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	return [scene, scene.get(&"director"), scene.get(&"overlay"), scene.get(&"player")]


func _ally(director: RunDirector, who: StringName) -> BasementAlly:
	for ally in director.get_allies():
		if ally.who == who:
			return ally
	return null


func _until(done: Callable, most: float) -> bool:
	var waited := 0.0
	while not done.call() and waited < most:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return done.call()


func test_one_speaks_his_set_over_his_head_and_as_the_subtitle() -> bool:
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	check(director.in_basement() and director.get_allies().size() == 3, "control: the shelter, the three there")
	player.call(&"teleport", director.basement_talk().get_parent().to_global(AWAY))
	var talk := director.basement_talk()
	check(await _until(func() -> bool: return talk.barking(), 3.0), "§2 the three speak as he comes back")
	var lines := talk.entry_lines()
	check(lines.size() == 2 and lines[0]["who"] == lines[1]["who"], "§8як.1 one of the three, his set of two: %s" % [lines])
	var said: Array[StringName] = []
	for i in lines.size():
		var line := talk.bark_line()
		var who: StringName = line.get("who", &"")
		said.append(who)
		check_eq(line.get("cond"), &"death_brute", "§2 the line of the run's condition (a death by the brute)")
		var ally := _ally(director, who)
		check(ally != null and ally.is_saying() and ally.bark_text() == tr(StringName(line["text"])), "§2 over %s's head: his line" % who)
		await frames(1)
		var panel := overlay.talk_panel
		check(panel.is_bark() and panel.speaker() == who, "§2 the subtitle: %s's" % who)
		check_eq(panel.name_text(), BasementAlly.title_of(who), "his name on its plate")
		var others := director.get_allies().filter(func(a: BasementAlly) -> bool: return a.who != who and a.is_saying())
		check(others.is_empty(), "one at a time")
		var left := BasementTalk.bark_seconds(tr(StringName(line["text"])))
		check(left >= BasementTalk.BARK_MIN and left <= BasementTalk.BARK_MAX, "its seconds %.1f" % left)
		await physics_frames(roundi(left * 60.0) + 3)
	check(not talk.barking(), "§2 then quiet")
	await frames(1)
	check(not overlay.talk_panel.is_shown(), "the subtitle gone")
	check(director.get_allies().all(func(a: BasementAlly) -> bool: return not a.is_saying()), "no line over any head")
	check(said.size() == lines.size() and not said.has(&""), "control: each line had its speaker: %s" % [said])
	return true


func test_e_shows_the_next_a_talk_ends_them() -> bool:
	ShelterTalks.seed_with(1)
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	player.call(&"teleport", director.basement_talk().get_parent().to_global(AWAY))
	var talk := director.basement_talk()
	check(await _until(func() -> bool: return talk.barking(), 3.0), "control: an entry line")
	var first := talk.bark_line()
	await physics_frames(5)
	await _tap(&"interact")
	check(not talk.barking() or talk.bark_line() != first, "§2 E with no one in reach: the next one (or the end)")
	# Again from the start: a talk ends them.
	talk.end_entry()
	ShelterTalks.pose(&"death_brute")
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.IN_SET_LAST, 0)
	talk.begin_entry()
	check(await _until(func() -> bool: return talk.barking(), 3.0), "control: entry lines again")
	var doctor := _ally(director, &"doctor")
	player.call(&"teleport", doctor.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await _tap(&"interact")
	await frames(1)
	check(talk.talking_ally() == doctor and not talk.barking(), "§2 a talk ends them")
	check(overlay.talk_panel.is_shown() and not overlay.talk_panel.is_bark(), "the window is the talk's")
	check(director.get_allies().all(func(a: BasementAlly) -> bool: return not a.is_saying()), "no line over any head")
	return true


func test_without_the_story_no_entry_lines() -> bool:
	var started: Array = await _start(false)
	var director: RunDirector = started[1]
	await physics_frames(roundi(BasementTalk.ENTRY_DELAY * 60.0) + 30)
	check(director.in_basement() and not director.basement_talk().barking(), "no story: no entry lines")
	check(director.basement_talk().entry_lines().is_empty(), "none chosen")
	return true
