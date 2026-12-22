## Acceptance helper, rules §8л: the perks bought from the three - the meta store of a test, the steps
## and their prices, the shelter's screens; test_qa_perks17*.
extends "res://tests/qa/qa_base.gd"

const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const PERKS_PATH := "res://run/meta_perks.gd"
const DATA := "§8л-data"
## MetaPerks.apply(): the meta's effects laid again by the steps now (the door's director.lay_meta() lays
## them, fixes the run's pools, fills the health).
const LAY := &"apply"
var META_PATH: String = qa_meta_path("perks17")

## The effects.
const HEALTH_STEP := 10.0
## No harm and no bonus: the numbers are the purchases' and the upgrades' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"meta/perks": 1.0,
}
const SHELTER := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"meta/perks": 1.0}


# --- the code ------------------------------------------------------------------------------

func _perks() -> Script:
	return load(PERKS_PATH) as Script if ResourceLoader.exists(PERKS_PATH) else null


## MetaStore as a script: its new calls (steps, set_steps, tier_reached) through call().
static func _store() -> Script:
	return load("res://core/save/meta_store.gd")


static func _global(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _steps(id: StringName) -> int:
	return int(_store().call(&"steps", id))


func _buy(id: StringName) -> bool:
	return bool(_perks().call(&"buy", id))


func _spent() -> int:
	return int(_perks().call(&"spent"))


## A step of `id` bought and the meta laid again, as the shelter's door lays it (§8л.1):
## the effects of a step measured one at a time without a new run.
func _bought(id: StringName) -> void:
	check(_buy(id), "control: «%s» step %d bought" % [id, _steps(id)])
	_perks().call(LAY)
	await physics_frames(2)


func _apply(taken: Dictionary) -> void:
	_global(&"Upgrades").call(&"apply", taken)


func _clear() -> void:
	_global(&"Upgrades").call(&"clear")


## This test's own meta, empty, with `scrap` and the steps `steps` set (no scrap spent).
func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		_store().call(&"set_steps", id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


static func _sum(steps: Array, count: int) -> float:
	var sum := 0.0
	for i in count:
		sum += float(steps[i])
	return sum


# --- measures (as test_qa_upgrades) ---------------------------------------------------------

func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


func _screen() -> Node:
	return overlay.get(&"perk_shop") if overlay != null else null


func _panel() -> Node:
	for node in tree.get_nodes_in_group(&"talk_panel"):
		if main.is_ancestor_of(node):
			return node
	return null


func _offer() -> String:
	var panel := _panel()
	return String(panel.call(&"offer_text")) if panel != null else ""


func _places() -> Dictionary:
	var out := {}
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out
