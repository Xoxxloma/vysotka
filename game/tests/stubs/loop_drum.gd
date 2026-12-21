## The game's drum for tests (rules §8в, §8б, §8д.21): the loop with the rewards' drum,
## as every run has it - no preset knob; a test names only the chambers it needs.
## No class_name on purpose (as stub_enemy.gd): `const LoopDrum := preload("res://tests/stubs/loop_drum.gd")`.
extends RefCounted

## A chamber with nothing in it (Drum's layout word).
const EMPTY := &"empty"
## The rewards' drum: six chambers (§8б.2).
const CHAMBERS := 6
const LOOT_KEY := &"loot/module_chance"


## The loop's numbers laid on the knobs anew at the next DrumController.setup()
## (the static note of the knobs' owner forgotten): a test that moved them before is not
## carried into this one.
static func fresh() -> void:
	DrumController.numbers_of = -99
	# Those numbers write the elites' loot chance too: its key known first (the run's), so the
	# test runner puts it back after the file as the game's write, not a value left waiting.
	Tuning.f(LOOT_KEY, RunDirector.TUNING[LOOT_KEY])


## A run's start of `controller` (rules §8б.2: the wave in chamber 1, five empty), seeded
## with `rng_seed`, in a fight (combat_active); with `ids`, those in the chambers from the
## first one on (lay()).
static func start(controller: DrumController, rng_seed: int = 1, ids: Array[StringName] = []) -> void:
	fresh()
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	controller.setup(rng)
	controller.combat_active = true
	if not ids.is_empty():
		lay(controller, ids)


## The drum of a started `controller` holds `ids` from chamber 1 on (EMPTY for an empty
## one), the rest empty up to CHAMBERS; no levels, no trophies, the hammer on chamber 1.
## Each one goes in by DrumController.install, as the game's installs do (psychosis refit).
static func lay(controller: DrumController, ids: Array[StringName]) -> void:
	var layout: Array[StringName] = []
	layout.resize(CHAMBERS)
	layout.fill(EMPTY)
	controller.drum.setup_augments(layout)
	for i: int in mini(ids.size(), CHAMBERS):
		if ids[i] != EMPTY:
			controller.install(i, ids[i])
	Events.drum_changed.emit()


## The drum of `controller` is the game's: the loop, the rewards' drum (a test's control).
static func is_game_drum(controller: DrumController) -> bool:
	return controller.is_loop() and controller.rewards()
