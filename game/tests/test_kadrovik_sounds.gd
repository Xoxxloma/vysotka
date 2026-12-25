## The Kadrovik's sounds (rules §8яэ.4, §13.4, docs/sound-bible.md §2): each of his moves strikes as itself, its
## warning first and never cut by its distance; the winch and the line are heard as long as they last.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/kadrovik.tscn")
const SOURCE := &"test_kadrovik_sounds"
const HIS := "kadr_"
const HERO_AT := Vector3(0.0, 0.0, 2.0)
## His move -> its warning and its blow.
const MOVES: Dictionary[StringName, Array] = {
	&"stamp": [&"kadr_stamp_windup", &"kadr_stamp"],
	&"sheets": [&"kadr_sheets_windup", &"kadr_sheets", &"kadr_sheet_hit"],
	&"circular": [&"kadr_ring_windup", &"kadr_ring"],
	&"resolution": [&"kadr_resolution_windup"],
	&"seal": [&"kadr_seal_windup", &"kadr_seal"],
	&"archive_ring": [&"kadr_archive_windup", &"files_fall"],
	&"call": [&"office_call"],
	&"sign": [&"kadr_sign_windup", &"kadr_stamp_windup", &"kadr_stamp"],
}
## The others' sounds he once borrowed.
const STRANGERS: Array[StringName] = [&"press_slam", &"typist_burst", &"rivet_hit", &"chain_lash", &"chunk_land"]

var _room: FIGHT
var _kadr: Kadrovik
var _loops: Array[Array] = []


func cleanup() -> void:
	if Events.sfx_loop.is_connected(_hear_loop):
		Events.sfx_loop.disconnect(_hear_loop)
	_loops.clear()
	if _room != null:
		_room.close()
		_room = null
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	AttackTokens.clear()
	super()


func _hear_loop(id: StringName, _owner: Node3D, on: bool) -> void:
	_loops.append([id, on])


## Him at his desk with no chain of his own (his intro long), the hero before him.
func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 1000.0)
	_room = FIGHT.new(self, HERO_AT, Vector2(24.0, 18.0))
	Events.sfx_loop.connect(_hear_loop)
	_kadr = _room.enemy(SCENE, Vector3(0.0, 0.0, -6.0)) as Kadrovik
	await physics_frames(2)


func test_every_sound_of_his_is_his_own() -> bool:
	var files := (add_node(AudioDirector.new()) as AudioDirector).files
	await frames(1)
	var his := SfxPlayer.ENEMY.SOUNDS.keys().filter(func(id: StringName) -> bool: return String(id).begins_with(HIS))
	check(not his.is_empty(), "control: he has sounds")
	for id: StringName in his:
		check(not files.streams_of(id).is_empty(), "%s has its files" % id)
		check(SfxPlayer.paths_of(id)[0].contains(id), "%s from its own file" % id)
		check(not SfxPlayer.ENEMY.WINDUP_OF.has(id), "%s: heard across his hall" % id)
	return true


func test_each_move_strikes_as_itself() -> bool:
	await _begin()
	for move in MOVES:
		_room.heard.clear()
		_kadr.moves.run(move)
		var ids: Array[StringName] = []
		ids.assign(MOVES[move])
		var missing: Array[StringName] = await _room.missing_after(ids, 6.0)
		check(missing.is_empty(), "%s: heard %s (not: %s)" % [move, ids, missing])
		for i in range(1, ids.size()):
			check(_room.heard.find(ids[i - 1]) < _room.heard.find(ids[i]), "%s: %s before %s" % [move, ids[i - 1], ids[i]])
		var strange := _room.heard.filter(func(id: StringName) -> bool: return STRANGERS.has(id))
		check(strange.is_empty(), "%s: nothing borrowed (%s)" % [move, strange])
	return true


## A stamp's outline may be lit long before it falls (the sign's): the head is heard going up only at the end.
func test_the_stamp_s_warning_ends_with_its_blow() -> bool:
	await _begin()
	var long := 1.5
	_kadr.moves.stamp_at(HERO_AT, long)
	await physics_frames(roundi(0.5 * Engine.physics_ticks_per_second))
	check(not _room.heard.has(&"kadr_stamp_windup"), "not at once")
	var missing: Array[StringName] = await _room.missing_after([&"kadr_stamp_windup"], long)
	check(missing.is_empty(), "then heard")
	check(not _room.heard.has(&"kadr_stamp"), "before the blow")
	return true


func test_the_winch_and_the_line_are_heard_as_long_as_they_last() -> bool:
	await _begin()
	_kadr.moves.run(&"sign")
	await _room.missing_after([&"kadr_stamp"], 6.0)
	_ended(&"kadr_sign_loop")
	_kadr.moves.run(&"resolution")
	for step in 4 * Engine.physics_ticks_per_second:
		if _loops.has([&"kadr_resolution_loop", true]):
			break
		await physics_frames(1)
	check(_loops.has([&"kadr_resolution_loop", true]), "the line hums as it goes")
	return true


func _ended(id: StringName) -> void:
	check(_loops.has([id, true]), "%s heard" % id)
	check(_loops.rfind([id, false]) > _loops.find([id, true]), "%s over with its fact" % id)


func test_his_glass_is_heard_only_as_it_moves() -> bool:
	await _begin()
	check(not _room.heard.has(&"kadr_glass_up") and not _room.heard.has(&"kadr_glass_down"), "silent as he comes")
	_kadr.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _room.hero, Vector3.FORWARD))
	check(_room.heard.has(&"kadr_glass_hit"), "a blow on the glass is glass (%s)" % [_room.heard])
	_kadr.open_window(Kadrovik.PAGE, 0.2)
	check(_room.heard.has(&"kadr_glass_down"), "down for the window")
	return true
