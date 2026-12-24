## The basement in the run (rules §8з.3, §8и, §8к.5): with `run/basement` 1 a run begins in it - no fight, the door
## shut, the three at work, a talk by E (the three's screens of §8л.5), «E — выйти» at the door to the tier's first
## room; with the knob 0 the run is as before.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const META := "user://test_basement_run_meta.cfg"
const SOURCE := &"test_basement_run"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: HeroStub
var _drum: DrumController


func cleanup() -> void:
	super.cleanup()
	for action: StringName in [&"interact", &"pause", &"move_down"]:
		Input.action_release(action)
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _build(scrap: int = 0) -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	# §8н.9: the three are in the shelter after the first return - a save with one.
	MetaStore.add_story_return()
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	_player.add_to_group(Groups.PLAYER)
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_director.begin(9090)
	await physics_frames(3)
	# §8н.8: he comes to seated in the doctor's chair; his first move gets him up (Player.stand) - the stub's by hand.
	_player.seated = false


func _ally(who: StringName) -> BasementAlly:
	for ally in _director.get_allies():
		if ally.who == who:
			return ally
	return null


## The hero by `ally`, where its talk is measured from.
func _go_to(ally: BasementAlly, away: float = 0.3) -> void:
	_player.global_position = ally.talk_from() + Vector3(0.0, 0.0, away)
	await physics_frames(2)


## §8к.6: how many of `ally`'s body meshes wear something over them (an outline).
func _overlays(ally: BasementAlly) -> int:
	return ally.body_meshes().filter(func(mesh: MeshInstance3D) -> bool: return mesh.material_overlay != null).size()


## One press of `action`: seen by the game on the second tick, then let go.
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func test_a_run_begins_in_the_basement_without_a_fight() -> bool:
	await _build()
	check_eq(_director.state, RunDirector.State.BASEMENT, "§8з.3 the run begins in the basement")
	check(_director.in_basement(), "in_basement")
	check_eq(_director.run.room, 0, "no room of the tier yet")
	check_eq(_director.room_info().type, Tiers.BASEMENT, "room_info: the basement")
	check_eq(_arena.layout.id, RoomTemplates.BASEMENT, "its template")
	var stand := _arena.to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y))
	check(_player.global_position.distance_to(stand) < 0.1, "§8н.8 the hero comes to by the doctor's chair")
	await physics_frames(60)
	check(_waves.get_enemies().is_empty(), "no enemy in a second")
	check_eq(_director.state, RunDirector.State.BASEMENT, "still there: nothing brings a fight")
	var doors := _arena.get_doors()
	check_eq(doors.size(), 1, "one door")
	if doors.size() == 1:
		check(not doors[0].is_open() and doors[0].kind == Door.KIND_NEXT, "§8к.5 shut, the way on")
		check_eq(doors[0].get_label(), "", "§8з.1 nothing over it")
		check(_director.basement_exit() != null and _director.basement_exit().door == doors[0], "§8к.5 its way out by E")
	var whos: Array[StringName] = []
	for ally in _director.get_allies():
		whos.append(ally.who)
	check_eq(whos, [BasementAlly.ENGINEER, BasementAlly.DOCTOR, BasementAlly.TEACHER] as Array[StringName], "§8и.1, §8н.9 the three in it (after the first return)")
	check(_director.basement_talk() != null, "the talk to them")
	check(tree.get_nodes_in_group(&"basement_stalls").is_empty(), "§8и.5 no places of purchase of their own")
	return true


## §8к.5: the door takes no walk into it; near it «E — выйти», from afar none;
## E there - the tier's first room.
func test_out_by_e_at_its_door_the_first_room() -> bool:
	await _build()
	var door := _arena.get_doors()[0]
	var way_out := _director.basement_exit()
	check(way_out != null, "control: the way out")
	if way_out == null:
		return true
	# In the doorway, a while: the door is shut.
	_player.global_position = door.get_entry_point()
	await physics_frames(30)
	check(not door.is_open() and _director.in_basement(), "§8к.5 no walk into it takes the hero")
	check(way_out.is_hint_visible() and way_out.hint_text() == "E — выйти", "near it «E — выйти» (§8н.13 from the table, as it was)")
	check(way_out.hint_label().global_position.distance_to(door.global_position) < 2.0, "by the door")
	for ally in _director.get_allies():
		check(not ally.is_hint_visible(), "%s: no hint of its own" % ally.who)
	_player.global_position = way_out.exit_from() + Vector3(0.0, 0.0, BasementTalk.REACH + 0.5)
	await physics_frames(2)
	check(not way_out.is_hint_visible(), "from afar none")
	_player.global_position = way_out.exit_from() + Vector3(0.0, 0.0, BasementTalk.REACH - 0.3)
	await physics_frames(2)
	check(way_out.is_hint_visible(), "near again")
	var taken: Array[StringName] = []
	var on_door := func(kind: StringName) -> void: taken.append(kind)
	Events.door_taken.connect(on_door)
	await _tap(&"interact")
	await RunSteps.room_built(_director)
	Events.door_taken.disconnect(on_door)
	check_eq(_director.run.room, 1, "§8к.5 E leads to the tier's first room")
	check_eq(_director.state, RunDirector.State.FIGHT, "its fight")
	check(not _director.in_basement(), "out of the basement")
	check_eq(taken, [Door.KIND_NEXT] as Array[StringName], "once, as through a door")
	var left := tree.get_nodes_in_group(BasementAlly.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(_director.get_allies().is_empty() and left.is_empty() and _director.basement_talk() == null, "the three stay behind")
	check(_director.basement_exit() == null, "the way out with them")
	return true


## §8и.3: near one of them its hint, from afar none; no outline on it near or
## far (§8к.6); E - the talk: it turns to the hero, the hero stands; Esc ends it.
func test_near_one_the_hint_and_e_talks() -> bool:
	await _build(150)
	var teacher := _ally(BasementAlly.TEACHER)
	var talk := _director.basement_talk()
	check(teacher != null and talk != null, "control: the teacher and the talk")
	if teacher == null or talk == null:
		return true
	var changes: Array = []
	_director.talk_changed.connect(func(ally: BasementAlly) -> void: changes.append(ally))
	await _go_to(teacher, BasementTalk.REACH + 1.0)
	check(not teacher.is_hint_visible() and not teacher.is_reachable(), "from afar no hint")
	check(_overlays(teacher) == 0, "§8к.6 no outline from afar")
	await _go_to(teacher, BasementTalk.REACH - 0.2)
	check(teacher.is_hint_visible() and teacher.hint_text() == "E — поговорить", "near it «E — поговорить» (§8н.13 from the table, as it was)")
	check(teacher.is_reachable() and _overlays(teacher) == 0, "§8к.6 in reach, and still no outline")
	for other in _director.get_allies():
		if other != teacher:
			check(not other.is_hint_visible() and not other.is_reachable(), "%s far: nothing" % other.who)
	check(not _director.basement_exit().is_hint_visible(), "§8к.5 nor the door's")
	await _tap(&"interact")
	check(teacher.is_talking() and _director.talking_ally() == teacher, "E: the talk")
	check_eq(changes, [teacher], "talk_changed(the teacher)")
	check(not teacher.is_hint_visible() and _overlays(teacher) == 0, "in it no hint, no outline")
	check(not _player.control_enabled, "§8и.3 the hero stands")
	check(teacher.offers_screen(), "§8л.5 his line opens his notebook's screen")
	await _tap(&"pause")
	check(not teacher.is_talking() and _director.talking_ally() == null, "R-83 Esc ends it")
	check_eq(changes, [teacher, null], "talk_changed(null)")
	check(_player.control_enabled, "the hero free")
	return true


## §8н.14: a move frees nothing in a talk; END_REACH away ends it (§8и.3).
func test_walking_off_ends_the_talk() -> bool:
	await _build()
	var teacher := _ally(BasementAlly.TEACHER)
	await _go_to(teacher)
	await _tap(&"interact")
	check(teacher.is_talking(), "control: the talk")
	Input.action_press(&"move_down")
	await physics_frames(2)
	Input.action_release(&"move_down")
	check(not _player.control_enabled and teacher.is_talking(), "§8н.14 a move frees nothing, the talk goes on")
	_player.global_position = teacher.talk_from() + Vector3(0.0, 0.0, BasementTalk.END_REACH - 0.2)
	await physics_frames(2)
	check(teacher.is_talking(), "within END_REACH it goes on")
	_player.global_position = teacher.talk_from() + Vector3(0.0, 0.0, BasementTalk.END_REACH + 0.2)
	await physics_frames(2)
	check(not teacher.is_talking() and _director.talking_ally() == null, "§8и.3 past 2.5 m it ends")
	return true


func test_with_the_knob_off_the_run_is_as_before() -> bool:
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	await _build()
	check_eq(_director.run.room, 1, "run/basement 0: the first room at once")
	check(not _director.in_basement(), "no basement")
	return true
