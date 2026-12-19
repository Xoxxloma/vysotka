## Task 81.4 (docs/tasks/81_shared_mechanics.md, the author: «еще штампы нужно
## переделать / отказано должен быть ровно в штампе а сейчас надпись огромная»).
## The «ОТКАЗАНО» print after a blow lies inside its plate: its tilted box (-14
## degrees as before - the author: «надпись отказано пусть идет по диагонали как и
## шла») no wider and no taller than the plate less a margin of 8-10 % on each edge
## (the tighter side filled to that margin), centred on it - for any kadr/stamp_size,
## a volley's plates as one alone. Its damage zone stays the plate.
## Red on the old code (kadr_stamp.gd _lay_print, pixel_size 0.0045 x side): the word
## on a 2.2 m plate 3.9 m wide.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SOURCE := &"test_kadr_stamp81"
## The task's margin: 8-10 % of the plate's side on each edge.
const MARGIN_MIN := 0.08
const MARGIN_MAX := 0.10
## The word's tilt on the floor, as before task 81.4.
const TILT := 14.0
const SIZES: Array[float] = [1.2, 2.2, 4.0]
const FROM := Vector3(-6.0, 0.0, 3.0)

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


func _begin() -> Kadrovik:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"kadr/refusal_sec", Tuning.Op.SET, 30.0)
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


## Waits for every stamp to lay its print, then checks each word against its plate.
func _check_prints(label: String) -> void:
	var stamps := tree.get_nodes_in_group(STAMP.GROUP)
	check(not stamps.is_empty(), "%s: control, stamps laid" % label)
	for i in 60:
		if stamps.all(func(s: Node) -> bool: return bool(s.call(&"is_print"))):
			break
		await physics_frames(1)
	await frames(2)
	for stamp: Node3D in stamps:
		check(bool(stamp.call(&"is_print")), "%s: control, its print on the floor" % label)
		var word := stamp.get_node_or_null(^"Refusal/Word") as Label3D
		check(word != null, "%s: control, its «ОТКАЗАНО» there" % label)
		if word == null:
			continue
		var plate: Rect2 = stamp.get(&"rect")
		var box: AABB = word.global_transform * word.get_aabb()
		var flat := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
		check(box.size.x > 0.01 and box.size.z > 0.01, "%s: control, the word shaped (%s)" % [label, box.size])
		var inner := plate.grow_individual(-plate.size.x * MARGIN_MIN, -plate.size.y * MARGIN_MIN, -plate.size.x * MARGIN_MIN, -plate.size.y * MARGIN_MIN)
		check(inner.grow(0.002).encloses(flat), "%s: the word %s tilted, inside its plate %s less 8 %% an edge" % [label, flat, plate])
		var fill := maxf(flat.size.x / plate.size.x, flat.size.y / plate.size.y)
		check(fill >= 1.0 - 2.0 * MARGIN_MAX - 0.002, "%s: its tighter side filled to a margin of 10 %% at most (%.3f of the plate)" % [label, fill])
		check(flat.get_center().distance_to(plate.get_center()) < 0.01, "%s: centred on its plate (%s vs %s)" % [label, flat.get_center(), plate.get_center()])
		var along := word.global_basis.x.normalized()
		check_near(rad_to_deg(acos(clampf(absf(along.dot(Vector3.RIGHT)), 0.0, 1.0))), TILT, "%s: tilted on its plate as before (%s)" % [label, along], 0.5)
		check(absf(word.global_basis.z.normalized().dot(Vector3.UP)) > 0.999, "%s: flat on the floor" % label)
		var corner := Vector3(plate.end.x - 0.01, 0.0, plate.end.y - 0.01)
		check(bool(stamp.call(&"covers", corner)) and not bool(stamp.call(&"covers", corner + Vector3(0.05, 0.0, 0.05))), "%s: its zone the plate as before" % label)


## One stamp alone, at each plate size.
func test_the_word_fits_a_lone_plate_of_any_size() -> bool:
	for side: float in SIZES:
		Tuning.add_modifier(SOURCE, &"kadr/stamp_size", Tuning.Op.SET, side)
		var kadr := _begin()
		_player.control_enabled = false
		await physics_frames(2)
		kadr.moves.call(&"stamp_at", Vector3(4.0, 0.0, -3.0), 0.05)
		await _check_prints("a plate of %.1f m" % side)
		_clear_stamps()
		_arena.queue_free()
		_player.queue_free()
		Tuning.remove_modifiers(SOURCE)
		await physics_frames(2)
	return true


## A volley's plates: each word in its own plate.
func test_the_word_fits_each_plate_of_a_volley() -> bool:
	for side: float in [1.2, 2.2]:
		Tuning.add_modifier(SOURCE, &"kadr/stamp_size", Tuning.Op.SET, side)
		Tuning.add_modifier(SOURCE, &"kadr/stamp_warn", Tuning.Op.SET, 0.05)
		Tuning.add_modifier(SOURCE, &"kadr/stamp_react", Tuning.Op.SET, 0.0)
		var kadr := _begin()
		_player.control_enabled = false
		await physics_frames(2)
		kadr.moves.call(&"_volley")
		check(tree.get_nodes_in_group(STAMP.GROUP).size() >= 2, "a volley of %.1f m: control, its plates" % side)
		await _check_prints("a volley of %.1f m" % side)
		_clear_stamps()
		_arena.queue_free()
		_player.queue_free()
		Tuning.remove_modifiers(SOURCE)
		await physics_frames(2)
	return true
