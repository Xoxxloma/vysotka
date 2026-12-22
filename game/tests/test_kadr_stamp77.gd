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
		var stamp: Node3D = kadr.moves.call(&"stamp_at", Flat.of(_player.global_position))
		check(float(stamp.get(&"warn")) >= ESCAPE - 0.001, "section %d: its red %.3f s, the run out %.3f s" % [section, float(stamp.get(&"warn")), ESCAPE])
		await physics_frames(1)
		var outline := stamp.get_node(^"Outline") as Node3D
		var head := stamp.get_node(^"Head") as Node3D
		check(bool(stamp.call(&"is_warning")) and outline.visible and head.visible, "section %d: its outline and head seen from its first frame" % section)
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
			var stamp: Node3D = kadr.moves.call(&"stamp_at", Flat.of(_player.global_position))
			var waited := 0.0
			while is_instance_valid(stamp) and bool(stamp.call(&"is_warning")):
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
