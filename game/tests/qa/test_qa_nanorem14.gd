## Acceptance, rules 8ж.5 (task 14, D-050): «Нанорем» remade.
## - 1 health a second while health is below 30 % of the most; up to it, not past it;
## - after a blow received, a pause of 3 s;
## - taken twice: the threshold 50 %;
## - the old effect (10 for 5 kills in 3 s, §8б) gone;
## - a safety, not immortality: only to the threshold, stopped under blows.
## «Раз» 2 and the card's line by the catalog: test_qa_upgrades.
##
## The code (game-developer2): run.upgrades[&"nanorem"], the knobs upgrade/nanorem_rate,
## _below, _below_2, _pause; the pause by Events.player_hit. Until the code holds
## `upgrade/nanorem_below`, PENDING.
extends "res://tests/qa/qa_base.gd"

const MARK := "upgrade/nanorem_below"
## No harm but the test's own blows; no psychosis bonus.
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"player/max_hp": 100.0,
}
const RATE := 1.0
const BELOW := 0.3
const BELOW_TWICE := 0.5
const PAUSE := 3.0


func _setup(run_seed: int, times: int) -> void:
	await start_main(run_seed, QUIET)
	no_hit_stop()
	await stage()
	if times > 0:
		director.run.upgrades[&"nanorem"] = times
	else:
		director.run.upgrades.erase(&"nanorem")
	await physics_frames(2)


func _most() -> float:
	return player.health.max_hp


## `amount` of a blow on the hero, as an enemy's lands (Health -> Events.player_hit);
## his blinking after a blow waited out.
func _blow(amount: float) -> void:
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))
	await physics_frames(1)


## 5: below 30 % of the most, 1 a second; up to 30 %, not past it; above it, nothing.
func test_one_a_second_below_30_percent_up_to_it() -> bool:
	if not awaits(MARK, "rules 8zh.5: «Нанорем» below 30 %"):
		return true
	await _setup(14501, 1)
	var most := _most()
	player.health.hp = most * 0.15
	var from := player.health.hp
	await game_seconds(5.0)
	check_near(player.health.hp - from, RATE * 5.0, "§8ж.5 1 health a second below 30 %%: %.2f in 5 s" % (player.health.hp - from), 0.3)
	player.health.hp = most * BELOW - 2.0
	await game_seconds(5.0)
	check_near(player.health.hp, most * BELOW, "§8ж.5 up to 30 %% of the most, not past it: %.2f" % player.health.hp, 0.05)
	player.health.hp = most * 0.4
	await game_seconds(4.0)
	check_near(player.health.hp, most * 0.4, "§8ж.5 above 30 %% nothing: %.2f" % player.health.hp, 0.01)
	await finish()
	return true


## 5: a blow received pauses it 3 s, then it goes on at 1 a second.
func test_a_blow_pauses_it_3_s() -> bool:
	if not awaits(MARK, "rules 8zh.5: the pause after a blow"):
		return true
	await _setup(14502, 1)
	player.health.hp = _most() * 0.1
	await game_seconds(1.0)
	await _blow(2.0)
	var after := player.health.hp
	await game_seconds(PAUSE - 0.2)
	check_near(player.health.hp, after, "§8ж.5 nothing for 3 s after a blow: %.2f gained in 2.8 s" % (player.health.hp - after), 0.01)
	await game_seconds(1.2)
	var gained := player.health.hp - after
	check(gained >= RATE * 0.6 and gained <= RATE * 1.4, "§8ж.5 after the pause 1 a second again: %.2f gained in the 1.2 s past it (1 s of it)" % gained)
	# A second blow in the pause starts it again.
	await _blow(1.0)
	var again := player.health.hp
	await game_seconds(1.5)
	await _blow(1.0)
	var last := player.health.hp
	await game_seconds(2.5)
	check_near(player.health.hp, last, "§8ж.5 a blow in the pause: its 3 s from the last blow: %.2f gained" % (player.health.hp - last), 0.01)
	check(again > last, "control: the blows landed: %.1f -> %.1f" % [again, last])
	await finish()
	return true


## 5: taken twice, the threshold 50 %: 1 a second below it, up to it.
func test_taken_twice_up_to_50_percent() -> bool:
	if not awaits(MARK, "rules 8zh.5: «Нанорем» twice"):
		return true
	await _setup(14503, 2)
	var most := _most()
	player.health.hp = most * 0.4
	var from := player.health.hp
	await game_seconds(3.0)
	check_near(player.health.hp - from, RATE * 3.0, "§8ж.5 taken twice: 1 a second at 40 %%: %.2f in 3 s" % (player.health.hp - from), 0.3)
	player.health.hp = most * BELOW_TWICE - 1.5
	await game_seconds(4.0)
	check_near(player.health.hp, most * BELOW_TWICE, "§8ж.5 taken twice: up to 50 %%, not past it: %.2f" % player.health.hp, 0.05)
	await finish()
	return true


## 5: without it, nothing comes back; with it, kills heal nothing (the old effect, 10
## for 5 kills in 3 s, gone) - above its threshold, five kills in 1 s.
func test_none_without_it_and_kills_heal_nothing() -> bool:
	if not awaits(MARK, "rules 8zh.5: the old effect gone"):
		return true
	await _setup(14504, 0)
	player.health.hp = _most() * 0.15
	var from := player.health.hp
	await game_seconds(4.0)
	check_near(player.health.hp, from, "§8ж.5 without «Нанорем» nothing comes back", 0.01)
	await finish()
	await _setup(14505, 1)
	player.health.hp = _most() * 0.6
	var keeper := spawn(&"creep", player.global_position + Vector3(8.0, 0.0, 0.0))
	var batch: Array[Enemy] = []
	for i in 5:
		batch.append(spawn(&"creep", player.global_position + Vector3(3.0, 0.0, float(i) * 0.6 - 1.2)))
	await physics_frames(5)
	var before := player.health.hp
	for creep in batch:
		kill(creep)
		await game_seconds(0.2)
	await game_seconds(1.0)
	check_near(player.health.hp, before, "§8ж.5 five kills in 1 s heal nothing (the old 10 gone): %.2f" % (player.health.hp - before), 0.01)
	kill(keeper)
	await finish()
	return true
