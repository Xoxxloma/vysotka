## A Kadrovik stamp's red lasts at least the run out of a plate centred on the hero plus kadr/stamp_react,
## in every section; its outline and head seen from its first frame; the hero who runs out by a corner
## with no dash, at once or after a short look, takes nothing. Its count and damage stay.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SOURCE := &"test_kadr_stamp77"
## The escape's sum: a plate 2.2 m - its half-diagonal 1.56 + the body 0.4, at 7 m/s, + 0.3.
const ESCAPE := (2.2 * 0.5 * 1.41421356 + 0.4) / 7.0 + 0.3
## A reaction time: the hero who looks this long before he runs.
const LOOK := 0.25
## A slower look: in the first section, where the tempo is the slowest, there is time for it too.
const LATE_LOOK := 0.4
const FROM := Vector3(-6.0, 0.0, 3.0)

var _arena: Arena
var _player: Player


func cleanup() -> void:
	for action: StringName in [&"move_right", &"move_down"]:
		Input.action_release(action)
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


func _begin() -> Kadrovik:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(FROM.x, FROM.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = FROM
	add_node(_player)
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3.ZERO
	_arena.add_child(kadr)
	return kadr


func _clear_stamps() -> void:
	for node in tree.get_nodes_in_group(STAMP.GROUP):
		node.free()


func test_the_numbers_stay() -> bool:
	check_near(Kadrovik.TUNING[&"kadr/stamp_damage"], 22.0, "77.4: its damage as before")
	check_near(Kadrovik.TUNING[&"kadr/stamp_volley"], 3.0, "77.4: a volley's plates as before")
	check_near(Kadrovik.TUNING[&"kadr/stamp_volley_late"], 3.0, "late 3 (task 78.5: fewer stamps late, was 4)")
	check_near(Kadrovik.TUNING[&"kadr/run_count"], 4.0, "a run's stamps as before")
	check_near(Kadrovik.TUNING[&"kadr/stamp_size"], 2.2, "its plate as before")
	check(Kadrovik.TUNING[&"kadr/stamp_warn"] > 0.5, "77.4: raised by its knob: %s" % Kadrovik.TUNING[&"kadr/stamp_warn"])
	return true


## Its red in every section at least the escape's sum; seen from its first frame.
func test_its_red_lasts_the_run_out_in_every_section() -> bool:
	var kadr := _begin()
	_player.control_enabled = false
	await physics_frames(2)
	for section in 4:
		kadr.section = section
		var stamp := kadr.moves.stamp_at(Flat.of(_player.global_position)) as STAMP
		check(stamp.warn >= ESCAPE - 0.001, "section %d: its red %.3f s, the run out %.3f s" % [section, stamp.warn, ESCAPE])
		await physics_frames(1)
		var outline := stamp.get_node(^"Outline") as Node3D
		var head := stamp.get_node(^"Head") as Node3D
		check(stamp.is_warning() and outline.visible and head.visible, "section %d: its outline and head seen from its first frame" % section)
		_clear_stamps()
	return true


## The hero at the plate's centre runs out by its corner (the farthest way), no dash.
func test_the_hero_under_it_runs_out_with_no_dash() -> bool:
	var kadr := _begin()
	await physics_frames(2)
	for look: float in [0.0, LOOK]:
		for section in 4:
			kadr.section = section
			_player.teleport(FROM)
			_player.velocity = Vector3.ZERO
			await physics_frames(2)
			var hp := _player.health.hp
			var stamp := kadr.moves.stamp_at(Flat.of(_player.global_position)) as STAMP
			var waited := 0.0
			while is_instance_valid(stamp) and stamp.is_warning():
				if waited >= look - 0.0001:
					Input.action_press(&"move_right")
					Input.action_press(&"move_down")
				await physics_frames(1)
				waited += 1.0 / 60.0
			await physics_frames(2)
			Input.action_release(&"move_right")
			Input.action_release(&"move_down")
			check(not _player.is_dashing(), "control: no dash")
			check(not bool(stamp.get(&"struck_hero")), "section %d, a look of %.2f s: out from under it, untouched" % [section, look])
			check_near(_player.health.hp, hp, "section %d, a look of %.2f s: no damage" % [section, look], 0.01)
			_clear_stamps()
	return true


## «Анкета», the slowest tempo: the hero who only sees the red LATE_LOOK after it lit still runs out from under a plate
## centred on him.
func test_a_late_look_is_in_time_in_the_first_section() -> bool:
	var kadr := _begin()
	await physics_frames(2)
	var stamp := kadr.moves.stamp_at(Flat.of(_player.global_position)) as STAMP
	await physics_frames(roundi(LATE_LOOK * 60.0))
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	while is_instance_valid(stamp) and stamp.is_warning():
		await physics_frames(1)
	await physics_frames(2)
	check(not _player.is_dashing(), "control: no dash")
	check(not stamp.struck_hero, "a look of %.2f s, a run by the corner: untouched" % LATE_LOOK)
	return true


## The lead goes by the red's time: a hero who only runs on straight meets a stamp of the run in every section past the
## first, however long it burns.
func test_a_straight_run_is_no_way_out_of_the_run_of_stamps() -> bool:
	var kadr := _begin()
	kadr.position = Vector3(0.0, 0.0, -8.0)
	await physics_frames(2)
	for section in range(1, 4):
		kadr.section = section
		_player.teleport(Vector3(-11.0, 0.0, 3.0))
		_player.velocity = Vector3.ZERO
		Input.action_press(&"move_right")
		await physics_frames(20)
		var stamp := kadr.moves.stamp_at(kadr.moves.lead_spot(kadr.moves.stamp_warn())) as STAMP
		while is_instance_valid(stamp) and stamp.is_warning():
			await physics_frames(1)
		await physics_frames(2)
		Input.action_release(&"move_right")
		check(stamp.struck_hero, "section %d: the stamp's lead meets the one who runs straight on" % section)
		_clear_stamps()
	return true
