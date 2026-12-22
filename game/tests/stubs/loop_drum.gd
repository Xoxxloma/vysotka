## The game's drum for tests (rules §8в, §8б, §8д.21): the loop with the rewards' drum,
## as every run has it; a test names only the chambers it needs.
## No class_name on purpose (as stub_enemy.gd): `const LoopDrum := preload("res://tests/stubs/loop_drum.gd")`.
extends RefCounted

## A chamber with nothing in it (Drum's layout word).
const EMPTY := Drum.EMPTY
## The rewards' drum: six chambers (§8б.2).
const CHAMBERS := Drum.CHAMBERS


## A run's start of `controller` (rules §8б.2: the wave in chamber 1, five empty), seeded
## with `rng_seed`, in a fight (combat_active); with `ids`, those in the chambers from the
## first one on (lay()).
static func start(controller: DrumController, rng_seed: int = 1, ids: Array[StringName] = []) -> void:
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
	return controller.is_enabled() and controller.rewards()
