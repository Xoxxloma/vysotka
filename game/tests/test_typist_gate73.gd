## On tier 3 a typist does not come in while 6 typists live in the room (10 in the typists' room and under
## «Аврал»): her place waits and comes as soon as fewer live, not lost nor another role; the ones let go count
## as alive. Other tiers: no gate.
extends TestCase

const GATE := preload("res://waves/typist_gate.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_typist_gate73"


## The run's director by its contract (RunLive), its run on the tier the test sets.
class FakeDirector:
	extends "res://run/run_live.gd"

	func _init() -> void:
		run = RunState.new()


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## A parent with a run's director of tier `level` and the waves' node beside it.
func _room(level: int) -> Node:
	var parent := add_node(Node.new())
	var director := FakeDirector.new()
	director.name = "RunDirector"
	director.run.level = level
	parent.add_child(director)
	var waves := Node.new()
	parent.add_child(waves)
	return waves


func _typists(count: int) -> Array[Node3D]:
	var scene := StubEnemy.make_scene(GATE.ROLE, "typist")
	var out: Array[Node3D] = []
	for i in count:
		out.append(add_node(scene.instantiate()) as Node3D)
	return out


func _typist_entry() -> Dictionary:
	return {"wave": 0, "time": 0.0, "scene": load(GATE.SCENE_PATH), "elite": false, "apart": false}


func test_the_caps_by_the_tier_and_the_room() -> bool:
	check_near(GATE.TUNING[&"t3/typist_alive_max"], 5.0, "75.1: five alive")
	check_near(GATE.TUNING[&"t3/typist_alive_room"], 10.0, "73.2в: ten in the typists' room, the dense room and «Аврал»")
	check_eq(GATE.most(_room(3), false), 5, "tier 3: five")
	check_eq(GATE.most(_room(3), true), 10, "the crowded room: ten")
	check_eq(GATE.most(_room(2), true), 0, "tier 2: no gate")
	check_eq(GATE.most(_room(4), true), 0, "tier 4: no gate, its crowded rooms (§13.11) as they were composed")
	check_eq(GATE.most(add_node(Node.new()), false), 0, "no run's director: no gate")
	return true


## The crowded room's cap is its room's: the mark the director sets as a room begins
## lives through its start(), and a room left (stop(): the stairs, an easter's room, the shelter) takes it
## along - none of it waits for the next room the director does not compose.
func test_the_crowded_mark_goes_with_its_room() -> bool:
	var waves := add_node(WaveDirector.new()) as WaveDirector
	waves.crowded = true
	waves.start([] as Array[WaveDef], null, add_node(Node3D.new()) as Node3D, RandomNumberGenerator.new())
	check(waves.crowded, "the room's own start keeps its mark")
	waves.stop()
	check(not waves.crowded, "the room left: the mark gone with it")
	return true


func test_the_seventh_waits_then_comes() -> bool:
	var alive := _typists(6)
	var queue: Array[Dictionary] = [_typist_entry(), _typist_entry()]
	check(GATE.waits(queue[0], alive, queue, 6), "six alive: the seventh waits")
	check(queue[0].has(GATE.HELD), "marked held (its way lights again when it goes)")
	(alive[0].get(&"health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))
	check(not GATE.waits(queue[0], alive, queue, 6), "five alive: she comes")
	check(GATE.waits(queue[1], alive, queue, 6), "the one let go counts: the next still waits")
	var other := {"wave": 0, "time": 0.0, "scene": StubEnemy.make_scene(&"department"), "elite": false, "apart": false}
	check(not GATE.waits(other, alive, queue, 6), "another role never waits")
	check(not GATE.waits(_typist_entry(), alive, queue, 0), "no gate: never waits")
	return true


func test_a_wave_placed_at_once_keeps_its_place_for_the_rest() -> bool:
	var alive := _typists(2)
	var typist := load(GATE.SCENE_PATH) as PackedScene
	var clerk := StubEnemy.make_scene(&"department")
	var scenes: Array[PackedScene] = []
	var elites: Array[bool] = []
	var apart: Array[bool] = []
	for i in 8:
		scenes.append(typist)
		elites.append(false)
		apart.append(false)
	scenes.append(clerk)
	elites.append(false)
	apart.append(false)
	var queue: Array[Dictionary] = []
	var held := GATE.hold_over(scenes, elites, apart, alive, queue, 0, 6)
	check_eq(held, 4, "two alive: four come, four wait")
	check_eq(scenes.filter(func(scene: PackedScene) -> bool: return GATE.is_typist(scene)).size(), 4, "four placed")
	check(scenes.has(clerk), "the clerk placed")
	check_eq(queue.size(), 4, "the four in the queue - not lost")
	return true
