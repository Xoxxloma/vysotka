## Acceptance: a save of the builds before the tier's alarm (rules §8яю.2 «старое сохранение без раздела — тревога 0»,
## §8ц.9 «записи нет — встреча обычная», §8яяв.1) loads whole and goes on: the purchases, the scrap, the counters as
## they were; the alarm from nothing; no boss remembers; no class for one who has been back.
extends "res://tests/qa/qa_base.gd"

const ALARM := preload("res://run/alarm.gd")
const MEMORY := preload("res://run/bosses/boss_memory.gd")
const RUN_SEED := 1170
## A file with no [alarm] and no [bosses]; [house] with the head the Trio remembered.
const SAVE := {
	"story": {"intro_seen": true, "passes": 2, "breakthroughs": 1, "returns": 30, "ending": "stay"},
	"save": {"version": 3},
	"meta": {
		"scrap": 1234, "boss_met": true, "boss_attempts": 12, "tier_reached": 4, "wins_t1": 7, "wins_t2": 5, "wins_t3": 2,
		"wins_roof": 1, "runs": 30, "paid": [["health", 1, 40], ["health", 2, 55], ["booster", 1, 100]],
	},
	"steps": {"health": 2, "booster": 1, "clock": 1},
	"talks": {"boss/cook_last": 2, "shelter/in_first": 1, "boss/fall_last_cook": 3, "foreman/met": 1},
	"house": {"trio_head": "cook", "brigade_form": "line", "runs": [{"boss": "trio", "paths": {"1": {"stairs": 1}}, "shots": {}}]},
	"last_run": {"rooms_before": 10, "end": "death", "rooms": 15, "scrap": 200, "record": false, "best_rooms": 37, "streak": 1},
}


func cleanup() -> void:
	ALARM.clear()
	Tiers.clear_numbers()
	super()


func _lay_old() -> ConfigFile:
	var kept := ConfigFile.new()
	for section: String in SAVE:
		for key: String in SAVE[section]:
			kept.set_value(section, key, SAVE[section][key])
	check_eq(kept.save(MetaStore.file()), OK, "control: laid")
	MetaStore.forget()
	return kept


func test_an_old_save_goes_on() -> bool:
	var old := _lay_old()
	var scrap: int = old.get_value("meta", "scrap")
	await start_shelter(RUN_SEED)
	await past_the_intro()
	check(director.in_basement(), "the shelter")
	check_eq(MetaStore.scrap(), scrap, "the scrap")
	for id: String in old.get_section_keys("steps"):
		var bought: int = old.get_value("steps", id)
		check_eq(MetaStore.steps(StringName(id)), bought, "the purchase «%s»" % id)
	check(not ALARM.known(), "§8яю.2 the old wins are not carried over: no alarm known")
	player.teleport(director.basement_talk().exit().exit_from())
	await physics_frames(6)
	check(not overlay.hud.house_text().contains("ТРЕВОГА"), "nor named: %s" % overlay.hud.house_text())
	for id: StringName in TierDef.BOSSES:
		check(MEMORY.last(id) == null, "§8ц.9 %s remembers nothing" % id)
	director.basement_talk().exit_asked.emit()
	await room_built()
	check_eq([director.state, director.run.level, director.run.room], [RunDirector.State.FIGHT, 1, 1], "straight to room 1: no class, no hall")
	director.start_room(director.plan().size())
	await room_built()
	await past_the_entrance()
	for enemy in waves.get_enemies():
		if enemy is Boss:
			check_near((enemy as Boss).health.max_hp, 1890.0, "§8яю.2 the Trio as before the first win", 1.0)
			player.health.invulnerable = true
			kill(enemy, HitInfo.KIND_AREA)
	await game_seconds(6.0)
	check_eq(director.state, RunDirector.State.CLEARED, "control: won")
	check(ALARM.saved(1).beaten and MEMORY.last(TierDef.TRIO) != null, "the win kept beside the old sections")
	await finish()
	var now := ConfigFile.new()
	check_eq(now.load(MetaStore.file()), OK, "the save read again")
	for section: String in ["story", "steps", "talks"]:
		for key: String in old.get_section_keys(section):
			check(now.has_section_key(section, key), "[%s] %s is still there" % [section, key])
	var wins: int = now.get_value("meta", "wins_t1", 0)
	var had: int = old.get_value("meta", "wins_t1")
	check_eq(wins, had + 1, "the wins go on counting")
	return true
