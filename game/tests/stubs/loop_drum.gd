## The game's drum for tests (rules §8в, §8б, §8д.21): the loop with the rewards' drum,
## as every run has it; a test names only the chambers it needs.
## No class_name on purpose (as stub_enemy.gd): `const LoopDrum := preload("res://tests/stubs/loop_drum.gd")`.
extends RefCounted

## A chamber with nothing in it (Drum's layout word).
const EMPTY := Drum.EMPTY
## The places for the passives (§8яяг.2).
const CHAMBERS := Drum.CHAMBERS


## A run's start of `controller` (rules §8яяг.2: the wave its own chamber, six places empty), seeded
## with `rng_seed`, in a fight (combat_active); with `ids`, those in it (lay()).
static func start(controller: DrumController, rng_seed: int = 1, ids: Array[StringName] = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	controller.setup(rng)
	controller.combat_active = true
	if not ids.is_empty():
		lay(controller, ids)


## The drum of a started `controller` holds `ids`: the first the run's own chamber when it fires, the others in the
## places from the first one on (EMPTY for an empty one); no levels, no trophies, the hammer on the first that is there.
## What stands in a place goes in by DrumController.install, as the game's installs do (psychosis refit).
static func lay(controller: DrumController, ids: Array[StringName]) -> void:
	var fires := ModuleDb.has(ids[0]) and not ModuleDb.is_passive(ids[0])
	var held: Array[StringName] = ids.slice(1) if fires else ids
	controller.drum.setup_augments(ids[0] if fires else ModuleDb.NONE)
	controller.psychosis.fit(controller.drum.module_ids())
	for place: int in mini(held.size(), CHAMBERS):
		if held[place] != EMPTY:
			controller.install(place, held[place])
	Events.drum_changed.emit()


## The run's own chamber of `controller` taken flashed `times` more.
static func flash(controller: DrumController, times: int) -> void:
	for _time in times:
		controller.drum.flash(controller.drum.own_chamber())
	Events.drum_changed.emit()


## The drum of `controller` is the game's: the loop, the rewards' drum (a test's control).
static func is_game_drum(controller: DrumController) -> bool:
	return controller.is_enabled() and controller.rewards()
