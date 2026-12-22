## Task 73.2в (the author on task 73.2б's table: «30 машинисток в орде это очень
## много - невозможно будет увернуться»; the lead's 73.2в): on tier 3 a typist
## does not come into the room while `t3/typist_alive_max` 6 typists live there
## (`t3/typist_alive_room` 10 in the typists' room and under «Аврал»). Her place
## waits in the queue and she comes as soon as fewer live - she is neither lost
## nor another role. The ones let go and not in yet count as alive (no
## overshoot). The waves overlap (the next comes as the last thins), so a cap on
## a wave's count alone let 13-14 live at once (73.2б's bot).
##
## WaveDirector calls it; no class_name: preload("res://waves/typist_gate.gd").
extends RefCounted

const SCENE_PATH := "res://enemies/typist.tscn"
const ROLE := &"typist"
## A queue entry's marks: let go (counts as alive), held once (its way lights again).
const GO := "typist_go"
const HELD := "typist_held"
## The decree whose room takes the room's cap (Decree.RUSH, its group Decree.GROUP).
const RUSH := &"rush"
const DECREES := &"decrees"


## The most typists alive at once in the room of `waves` (`crowded`: a crowded room's, WaveDirector.crowded);
## 0 - no gate (not tier 3, or no run's director beside it).
static func most(waves: Node, crowded: bool) -> int:
	var parent := waves.get_parent()
	var director := parent.get_node_or_null(^"RunDirector") if parent != null else null
	var run: RunState = director.get(&"run") as RunState if director != null else null
	if run == null or run.level != OfficeForce.TIER:
		return 0
	var crowd := crowded or _rush(waves.get_tree())
	return maxi(roundi(OfficeForce.knob(&"t3/typist_alive_room" if crowd else &"t3/typist_alive_max")), 1)


static func _rush(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for node in tree.get_nodes_in_group(DECREES):
		if node.get(&"id") == RUSH:
			return true
	return false


static func is_typist(scene: PackedScene) -> bool:
	return scene != null and scene.resource_path == SCENE_PATH


## True while `pending` (a typist of the queue) waits: `most` typists alive in
## `alive`, those of `queue` let go counted with them. Let go - marked GO.
static func waits(pending: Dictionary, alive: Array[Node3D], queue: Array[Dictionary], most: int) -> bool:
	if most <= 0 or bool(pending.get(GO, false)) or not is_typist(pending.get("scene") as PackedScene):
		return false
	if count(alive, queue) >= most:
		pending[HELD] = true
		return true
	pending[GO] = true
	return false


## Typists alive in `alive` and let go in `queue`.
static func count(alive: Array[Node3D], queue: Array[Dictionary]) -> int:
	var out := 0
	for enemy in alive:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.get(&"role") == ROLE:
			var health := enemy.get_node_or_null(^"Health") as Health
			if health == null or not health.is_dead():
				out += 1
	for entry in queue:
		if bool(entry.get(GO, false)):
			out += 1
	return out


## A wave placed at once (not by the ways): its typists over `most` go to `queue`
## for the wave `wave_index` instead (time 0: the next ticks, as the gate lets them).
static func hold_over(scenes: Array[PackedScene], elites: Array[bool], apart: Array[bool], alive: Array[Node3D], queue: Array[Dictionary], wave_index: int, most: int) -> int:
	if most <= 0:
		return 0
	var room := most - count(alive, queue)
	var held := 0
	for i in range(scenes.size() - 1, -1, -1):
		if not is_typist(scenes[i]):
			continue
		var typists_here := 0
		for j in i:
			typists_here += 1 if is_typist(scenes[j]) else 0
		if typists_here < room:
			continue
		queue.append({"wave": wave_index, "time": 0.0, "scene": scenes[i], "elite": elites[i], "apart": apart[i], HELD: true})
		scenes.remove_at(i)
		elites.remove_at(i)
		apart.remove_at(i)
		held += 1
	return held
