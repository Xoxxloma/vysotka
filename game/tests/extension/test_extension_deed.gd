## Extension probe «a new deed» (rules §8л.3; docs/engineering.md §14 П4): what a run must reach once opens a row of the
## shelter's shop. Green means, with no file of the game edited: a stand-in deed given at run time (its row and its
## knob, both under tests/extension/) locks the row it opens and says what it waits for; a run that does not reach it, or
## that writes no progress, leaves it so; the run that does opens the row for good, and the shop sells it.
extends TestCase

const DEEDS := preload("res://run/deeds.gd")
const PROBE := preload("res://tests/extension/probe_deed.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector


func cleanup() -> void:
	DEEDS.take(PROBE.ID)
	Knob.take(PROBE)
	super()


func _row() -> Dictionary:
	for row: Dictionary in MetaPerks.rows(MetaPerks.ENGINEER):
		if row["id"] == PROBE.OPENS:
			return row
	return {}


## A run out of the shelter whose psychosis stood `over` its floor at the most, left for the menu.
func _run_with(over: float, counts: bool = true) -> void:
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(arena, player, waves, scenes)
	_director.begin(1130)
	await physics_frames(2)
	await RunSteps.out_of_basement(_director)
	_director.run.writes_progress = _director.run.writes_progress and counts
	_director.services.endings.track_psychosis(over, over)
	check(_director.quit_run(), "control: the run over")


func test_a_new_deed_locks_its_row_till_a_run_does_it() -> bool:
	MetaStore.add_scrap(1000)
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.BUY, "control: sold with no deed on it")
	Knob.give(PROBE)
	DEEDS.give(DeedDef.from_row(PROBE.ID, PROBE.ROW))
	var goal := Knob.default_of(PROBE.GOAL)
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.LOCKED, "its row waits")
	check(not MetaPerks.buy(PROBE.OPENS), "and is not sold")
	check_eq(PerkShopScreen.state_text(_row()), Strings.of(PROBE.ROW["words"] as StringName) % roundi(goal), "saying what for, by its knob")
	check_eq(MetaPerks.state(&"health"), MetaPerks.BUY, "the rows it does not name are sold")
	await _run_with(goal - 1.0)
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.LOCKED, "a run that fell short: still locked")
	await _run_with(goal, false)
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.LOCKED, "a run that writes no progress: still locked")
	await _run_with(goal)
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.BUY, "a run that did it: sold")
	check_eq(PerkShopScreen.state_text(_row()), Strings.of(PerkShopScreen.TEXT_BUY), "in the usual words")
	check(MetaPerks.buy(PROBE.OPENS), "bought")
	DEEDS.take(PROBE.ID)
	return true


## A row bought before its deed was asked for stays the player's; after the engineer's reset it waits as any other.
func test_a_step_bought_before_stays_sold() -> bool:
	MetaStore.add_scrap(1000)
	check(MetaPerks.buy(PROBE.OPENS), "control: a step bought")
	Knob.give(PROBE)
	DEEDS.give(DeedDef.from_row(PROBE.ID, PROBE.ROW))
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.BUY, "the next step sold")
	MetaPerks.reset()
	check_eq(MetaPerks.state(PROBE.OPENS), MetaPerks.LOCKED, "reset: it waits")
	return true
