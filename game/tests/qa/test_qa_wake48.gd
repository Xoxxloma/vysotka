## Acceptance, task 48.1 (the author on build task-48, «Продолжить» with his save: «я очнулся в
## убежище и почему я не могу двигаться?» - «пока ничего не купил у медика, я не мог двигаться»;
## game-developer-3's d10776a5). The rules it stands on:
## 8н.8: after a death (and «Продолжить») he comes to in the doctor's chair; the first move gets him
##    up and he walks at once; no talk opens by itself (the author, 5 Dec: «разговор сам не
##    открывается»).
## 8як.1 / task 27 §2: the entry lines - E with no one in reach turns the next one.
## 8н.14: a talk with the three - the window with the world's pause («ввод движения не действует»);
##    Esc closes the talk, and he moves again.
## 8яж.4 (with 8н.15б): the summary plate over the shelter waits for E, a punch or Esc after its
##    first second; moving never shuts it; «{interact} — дальше».
## The author's way: he came to in the chair (by the doctor), pressed E through the three's entry
## lines, and E opened the doctor's talk - its world pause held him till the shop. After a death the
## E that shut the plate did the same. Here: E in the chair turns the entry lines and opens no talk;
## he walks every way the room lets him; E that shuts the plate is the plate's alone; up and by the
## doctor, E talks as ever and Esc lets him go.
extends "res://tests/qa/qa_base.gd"

## The shelter of a player with a return in the save: the story on, the three there, no end screen.
const SHELTER := {&"story/intro": 1.0, &"run/end_screen": 0.0, &"run/basement": 1.0, &"run/structure": 1.0, &"wave/spawn_telegraph": 0.0}
## 8н.15б / 8яж.4: no input in the plate's first second shuts it.
const PLATE_GUARD_SEC := 1.0
## A walk of half a second: anything under this is «he cannot move» (a walk is ~2 m in it).
const WALK_SEC := 0.5
const MOVED_M := 0.3
## The author's leafing through the entry lines: three E's.
const AUTHOR_E := 3


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("wake48")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_scrap(30)
	MetaStore.add_story_return()


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	StoryDirector.pending_summary = {}


func _doctor() -> BasementAlly:
	for ally in director.get_allies():
		if ally.who == BasementAlly.DOCTOR:
			return ally
	return null


func _plate() -> SummaryPlate:
	var story := director.story()
	return story.plate if story != null else null


func _plate_open() -> bool:
	var plate := _plate()
	return plate != null and plate.is_open()


## How far a hold of `action` for WALK_SEC carries him (flat metres).
func _walk(action: StringName) -> float:
	var from := player.global_position
	hold(action)
	await game_seconds(WALK_SEC)
	release(action)
	await physics_frames(3)
	return flat_distance(player.global_position, from)


## The four ways from where he stands: {action: metres}.
func _walk_four() -> Dictionary:
	var out := {}
	for action: StringName in [&"move_down", &"move_left", &"move_right", &"move_up"]:
		out[action] = await _walk(action)
	return out


static func _ways_walked(walked: Dictionary) -> int:
	var ways := 0
	for action: StringName in walked:
		if float(walked[action]) > MOVED_M:
			ways += 1
	return ways


## Back by the doctor, standing: where his talk is taken from, a little off it.
func _by_the_doctor() -> bool:
	var doctor := _doctor()
	if doctor == null:
		return false
	var at := doctor.talk_from()
	place_player(Vector3(at.x, player.global_position.y, at.z))
	await physics_frames(3)
	var talk := director.basement_talk()
	return talk != null and talk.hint_ally() == doctor


## The author's way: «Продолжить» (the save with a return) - he comes to in the doctor's chair, the
## three's entry lines run, he presses E through them; then he walks.
func test_e_through_the_entry_lines_then_he_walks_every_way() -> bool:
	_fresh_meta()
	await start_main(48101, SHELTER)
	no_hit_stop()
	await physics_frames(5)
	check(director.in_basement(), "control: the shelter")
	check_eq(director.get_allies().size(), 3, "control: the three there (a return in the save)")
	check(player.is_seated(), "§8н.8 he comes to in the doctor's chair")
	var doctor := _doctor()
	check(doctor != null and flat_distance(player.global_position, doctor.talk_from()) <= 2.0, "control: the chair by the doctor (the author's case): %.2f m" % (flat_distance(player.global_position, doctor.talk_from()) if doctor != null else -1.0))
	var talk := director.basement_talk()
	var until := clock.now + 8.0
	while clock.now < until and not talk.barking():
		await physics_frames(1)
	check(talk.barking(), "control: an entry line said")
	for press in AUTHOR_E:
		await tap(&"interact")
		await game_seconds(0.4)
		check(director.talking_ally() == null, "§8н.8 E #%d in the chair opens no talk (the doctor's world pause held the author)" % (press + 1))
		check(not tree.paused, "control: the tree not paused after E #%d" % (press + 1))
	check(talk.hint_ally() == null, "§8н.8 no «E — поговорить» over the doctor while he sits")
	var walked := await _walk_four()
	print("NOTE task 48.1 the author's way, walked after %d E in the chair: %s" % [AUTHOR_E, walked])
	check(not player.is_seated(), "§8н.8 the first move got him up")
	check(_ways_walked(walked) >= 3, "§8н.8 he walks at once - at least three of four ways over %.1f m in %.1f s: %s" % [MOVED_M, WALK_SEC, walked])
	check(director.talking_ally() == null, "§8н.8 no talk opened by itself")
	await _done()
	return true


## Up and by the doctor, E talks as ever (8н.14: the world's pause - moving does nothing), Esc
## closes the talk and he walks.
func test_up_e_talks_to_the_doctor_and_esc_lets_him_go() -> bool:
	_fresh_meta()
	await start_main(48102, SHELTER)
	no_hit_stop()
	await physics_frames(5)
	check(await _walk(&"move_down") > MOVED_M, "control: up from the chair, he walks")
	check(await _by_the_doctor(), "control: by the doctor, «E — поговорить» over him")
	await tap(&"interact")
	await physics_frames(3)
	var talking := director.talking_ally()
	check(talking != null and talking.who == BasementAlly.DOCTOR, "§8н.14 up, E talks to the doctor")
	var held := await _walk(&"move_down")
	check(held <= 0.05, "§8н.14 the talk's world pause: moving does nothing (%.2f m)" % held)
	await press_key(KEY_ESCAPE)
	await physics_frames(3)
	check(director.talking_ally() == null, "§8н.14 Esc closes the talk")
	check(not tree.paused, "control: Esc in a talk does not open the pause")
	var walked := await _walk_four()
	check(_ways_walked(walked) >= 3, "§8н.14 after Esc he walks again: %s" % walked)
	await _done()
	return true


## After a death: the plate over the shelter, he comes to in the chair by the doctor; up (moving never
## shuts the plate), E shuts the plate and opens no talk; he walks; the next E talks.
func test_after_a_death_the_plate_s_e_opens_no_talk() -> bool:
	_fresh_meta()
	await start_main(48103, SHELTER)
	no_hit_stop()
	await physics_frames(5)
	var door: Door = null
	for each in arena.get_doors():
		if each.kind == Door.KIND_NEXT:
			door = each
	check(door != null, "control: the shelter's door up")
	if door == null:
		await _done()
		return true
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while director.in_basement() and clock.now < until:
		await physics_frames(1)
	check(not director.in_basement(), "control: out of the shelter")
	catch_restarts()
	knob(&"player/hurt_invuln", 0.0)
	player.health.apply_hit(HitInfo.make(player.health.hp + 1000.0, HitInfo.KIND_MELEE))
	until = clock.now + 10.0
	while clock.now < until and restarts.is_empty():
		await physics_frames(1)
	check(not restarts.is_empty(), "control: the death asked for the shelter")
	if restarts.is_empty():
		await _done()
		return true
	await reload(restarts[restarts.size() - 1], SHELTER)
	until = clock.now + 5.0
	while clock.now < until and not (director.in_basement() and _plate_open()):
		await physics_frames(1)
	check(director.in_basement() and _plate_open(), "control: back in the shelter, the summary over it")
	check(player.is_seated(), "§8н.8 after the death he comes to in the doctor's chair")
	var opened := clock.now
	await game_seconds(maxf(PLATE_GUARD_SEC + 0.1 - (clock.now - opened), 0.0))
	hold(&"move_down")
	await physics_frames(4)
	release(&"move_down")
	await physics_frames(3)
	check(not player.is_seated(), "control: up from the chair")
	check(_plate_open(), "§8яж.4 moving never shuts the plate")
	check(await _by_the_doctor(), "control: up, by the doctor, his hint (the author's case)")
	await tap(&"interact")
	await physics_frames(3)
	check(not _plate_open(), "§8яж.4 E shuts the plate")
	check(director.talking_ally() == null, "§8н.8 the plate's E opens no talk with the doctor")
	var walked := await _walk_four()
	check(_ways_walked(walked) >= 3, "§8н.8 after the plate he walks at once: %s" % [walked])
	check(await _by_the_doctor(), "control: by the doctor again")
	await tap(&"interact")
	await physics_frames(3)
	var talking := director.talking_ally()
	check(talking != null and talking.who == BasementAlly.DOCTOR, "§8н.14 the next E talks to the doctor as ever")
	await press_key(KEY_ESCAPE)
	await physics_frames(3)
	await _done()
	return true
