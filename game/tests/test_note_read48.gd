## §8ч.1: a note picked up opens at once (title and text) and still goes into the notebook, read; E, Esc or A
## close it, not in its first LOCK_SEC. The world stands still while it is open and goes on with no jump;
## the closing key reaches nothing else (a second note stays), Esc never opens the pause.
extends TestCase

const SOURCE := &"test_note_read48"
const NoteReader := preload("res://ui/note_reader.gd")
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const SCREEN := Vector2i(1600, 900)

var _scene: Node
var _director: RunDirector
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	for action: StringName in [&"interact", &"pause", &"ui_accept"]:
		Input.action_release(action)
	tree.paused = false
	super()


func _main() -> void:
	for row: Array in [[&"run/basement", 0.0], [&"story/intro", 0.0], [&"room/fade", 0.0], [&"wave/spawn_telegraph", 0.0],
			[&"creep/damage", 0.0], [&"shooter/rivet_damage", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4806)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	_director = _scene.get(&"director")
	_player = _scene.get(&"player")
	# The room's first wave in: enemies alive, the run's clock going.
	for i in 900:
		await physics_frames(1)
		if i > 30 and not tree.get_nodes_in_group(Groups.ENEMIES).is_empty():
			break


## Note `note` laid at the hero's feet by the director (as a cleared room lays one).
func _lay(note: int, offset: Vector3 = Vector3.ZERO) -> NotePickup:
	_director.services.talks.call(&"_lay_note", note, _player.global_position + offset)
	await physics_frames(1)
	var notes: Array[Node] = tree.get_nodes_in_group(Groups.NOTE_PICKUPS)
	return notes[-1] as NotePickup if not notes.is_empty() else null


func _reader() -> NoteReader:
	var overlay := _scene.get(&"overlay") as RunOverlay
	return overlay.find_child("NoteReader", true, false) as NoteReader if overlay != null else null


## A key pressed and let go as the player does it: an event through the viewport.
func _tap(action: StringName) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


## E with the polled way the pickup reads it (Input.is_action_just_pressed).
func _pick() -> void:
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await frames(1)


## Every note whole in its window: nothing off the screen, no «[TODO]», nothing to scroll.
func test_every_note_fits_the_window() -> bool:
	var port := SubViewport.new()
	port.size = SCREEN
	add_node(port)
	var reader := NoteReader.new()
	port.add_child(reader)
	await frames(1)
	var notes: Array[int] = Archive.NOTES_REAL.duplicate()
	for tier in range(1, Tiers.MOST + 1):
		notes.append_array(Archive.notes_of_tier(tier))
	for note in notes:
		check(reader.show_offer(NOTE_OFFER.new(note)), "note %d opens" % note)
		await frames(2)
		var plate := (reader.find_child("Panel", true, false) as Control).get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(plate), "§8ч.1 note %d whole in %s: %s" % [note, SCREEN, plate])
		check(not reader.get_text().contains("[TODO]"), "§8ч.5 note %d: no [TODO]" % note)
		reader.close()
		await frames(NoteReader.HOLD_FRAMES + 2)
	return true


func test_a_note_read_at_once_the_world_still() -> bool:
	await _main()
	var reader := _reader()
	check(reader != null, "48.6 the overlay has the note's window")
	if reader == null:
		return true
	var enemies: Array[Node] = tree.get_nodes_in_group(Groups.ENEMIES)
	check(not enemies.is_empty(), "control: enemies alive in the room")
	var note := TierDef.HOUSE_NOTES[2]
	var pickup := await _lay(note)
	check(pickup != null, "control: the note at his feet")
	await _pick()
	check(reader.is_open() and reader.note() == note, "48.6 picked up: open at once")
	var text := reader.get_text()
	check(text.contains(Archive.note_title(note)) and text.contains(Archive.note_text(note).left(20)), "48.6 its title and text: %s" % text.left(80))
	check(Archive.notes_found().has(note), "§8ч.1 in the teacher's notebook all the same")
	var banner := tree.get_first_node_in_group(TaskBanner.GROUP) as TaskBanner
	check(banner == null or not banner.text().contains(Archive.note_title(note)), "48.6 no plate «Записка: <title>» besides it")
	check(tree.paused, "48.6 the world stands still")
	# Still: the run's clock and the enemies.
	var clock := _director.elapsed
	var where: Array[Vector3] = []
	for enemy: Node3D in enemies:
		where.append(enemy.global_position)
	await seconds(1.0)
	check_eq(_director.elapsed, clock, "48.6 the run's clock stands while it is open")
	for index in enemies.size():
		if is_instance_valid(enemies[index]):
			check((enemies[index] as Node3D).global_position.is_equal_approx(where[index]), "48.6 an enemy stands while it is open")
	# A second note at his feet: the E that closes this one must not take it.
	var second := await _lay(TierDef.HOUSE_NOTES[3], Vector3(0.3, 0.0, 0.0))
	check(second != null, "control: a second note at his feet")
	await _tap(&"interact")
	check(not reader.is_open(), "48.6 E shuts it")
	check(Archive.is_note_read(note), "48.6 read: no dot in the notebook")
	await physics_frames(4)
	check(not tree.paused, "48.6 the world goes on")
	check(is_instance_valid(second) and not second.is_queued_for_deletion() and not Archive.notes_found().has(TierDef.HOUSE_NOTES[3]), "48.6 the E that shut it took nothing else")
	# On with no jump: the clock as the time goes.
	var from := _director.elapsed
	await seconds(0.5)
	var went := _director.elapsed - from
	check(went > 0.3 and went < 0.7, "48.6 the run's clock goes on, no jump: %.2f s in 0.5 s" % went)
	return true


func test_not_in_its_first_moment_esc_and_a_shut_it_no_pause() -> bool:
	await _main()
	var reader := _reader()
	if reader == null:
		check(false, "48.6 the overlay has the note's window")
		return true
	await _lay(TierDef.HOUSE_NOTES[4])
	await _pick()
	check(reader.is_open(), "control: open")
	await _tap(&"interact")
	check(reader.is_open(), "48.6 not in its first %.1f s (the E that picked it up)" % NoteReader.LOCK_SEC)
	await seconds(NoteReader.LOCK_SEC)
	await _tap(&"pause")
	check(not reader.is_open(), "48.6 Esc shuts it")
	await physics_frames(4)
	check(not PauseOverlay.is_menu_open(tree), "48.6 Esc shuts the note, no pause menu")
	check(not tree.paused, "48.6 the world goes on after Esc")
	await _lay(TierDef.HOUSE_NOTES[5])
	await _pick()
	check(reader.is_open(), "control: open again")
	await seconds(NoteReader.LOCK_SEC)
	await _tap(&"ui_accept")
	check(not reader.is_open(), "48.6 A shuts it")
	await physics_frames(4)
	check(not tree.paused, "the world goes on")
	return true
