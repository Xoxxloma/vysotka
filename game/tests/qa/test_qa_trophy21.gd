## Acceptance, rules 8shch.1, 5 (task 21, idea 11, D-068; game-developer2's 9aba18a, 3527f50,
## f54273b): a boss's trophy only when the run goes on.
## 1: after the boss falls, if the run goes on (the Trio before her stairs), a container «ТРОФЕЙ»;
##    after the run's last boss none.
## Mutation (the lead): a trophy offered after the run's last boss.
## The code by name: RunDirector (trophy_pickup, is_last_boss), Boss; trophy/drop 1 (TestCase 0).
extends "res://tests/qa/qa_base.gd"

const MARK := "func trophy_pickup"
const AT_BOSS := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0, &"trophy/drop": 1.0,
	&"run/start_at_boss": 1.0, &"boss/intro": 0.0, &"run/end_screen": 0.0,
	&"wave/spawn_telegraph": 0.0, &"player/max_hp": 100000.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"psychosis/bonus_max": 0.0,
}


func _fresh(tier: int) -> void:
	MetaStore.path = qa_meta_path("trophy21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(tier)


func _done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _the_boss() -> Node3D:
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if node is Boss and main.is_ancestor_of(node):
			return node
	return null


## The Trio down; up to `seconds` for a trophy. True when one lies in the room.
func _trophy_after_her(seconds: float) -> bool:
	var boss: Node3D = null
	var until := clock.now + 6.0
	while boss == null and clock.now < until:
		await physics_frames(1)
		boss = _the_boss()
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		return false
	kill(boss)
	until = clock.now + seconds
	while director.call(&"trophy_pickup") == null and clock.now < until:
		await physics_frames(1)
	return director.call(&"trophy_pickup") != null


## 1: two tiers - the Trio is not the last boss: her trophy lies there; one tier - she is the
## run's last: none.
func test_a_trophy_only_while_the_run_goes_on() -> bool:
	if not awaits_text(MARK, "rules 8shch.1: the trophy"):
		return true
	_fresh(2)
	await start_main(21901, AT_BOSS.merged({&"run/tiers": 2.0}, true))
	no_hit_stop()
	catch_restarts()
	check(not bool(director.call(&"is_last_boss")), "control: two tiers - the Trio not the last boss")
	check(await _trophy_after_her(10.0), "§8щ.1 the run goes on: her trophy («ТРОФЕЙ») after her fall")
	await finish()
	_done()
	_fresh(1)
	await start_main(21902, AT_BOSS.merged({&"run/tiers": 1.0}, true))
	no_hit_stop()
	catch_restarts()
	check(bool(director.call(&"is_last_boss")), "control: one tier - the Trio the run's last boss")
	check(not await _trophy_after_her(8.0), "§8щ.1, §8щ.5 (M) the run's last boss: no trophy")
	await finish()
	_done()
	return true
