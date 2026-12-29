## What of the hero's build worked in the run log's room (the record's "build"): the damage by whose it was
## (run_log_tally.gd), the second presses of F the chamber took (ModuleEffect.again) and those that went to the drum, the
## chamber's shots that struck nobody. RunLog holds it. No class_name: preload("res://run/run_log_build.gd").
extends RefCounted

const TALLY := preload("res://run/run_log_tally.gd")

var _tally := TALLY.new()
var _drum: DrumLive
## The module of the run's last shot: what a press of F is asked of first; NONE before the first.
var _last_shot: StringName = ModuleDb.NONE
## The presses of F by the module fired before them: {taken, to_drum, denied}.
var _presses: Dictionary[StringName, Dictionary] = {}


func _init() -> void:
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_denied.connect(_on_drum_denied)


## The drum of the run, `null` none.
func listen(drum: DrumLive) -> void:
	_drum = drum
	if drum != null and not drum.went_on.is_connected(_on_went_on):
		drum.went_on.connect(_on_went_on)


func begin_run() -> void:
	_last_shot = ModuleDb.NONE


func begin_room() -> void:
	_tally.clear()
	_presses.clear()


## The hero's side dealt `hit` in the room.
func add(hit: HitInfo) -> void:
	_tally.add(hit, hit.amount)


## The room's "build" into its `record`, whose shots and trophies are there already: TALLY.write_to's parts (a trophy's
## `procs` - as often as it said it worked, where it says so) with
##   again {module: {taken - F's presses that went on with its last shot, to_drum - all the others in a fight, denied - of
##     those, the ones the drum had no shot for}};
##   shots, missed - the shots of a chamber with a blow of its own (ModuleDef.blow), those that struck nobody.
func write_to(record: Dictionary) -> void:
	var build := {}
	_tally.write_to(build)
	var trophies: Dictionary = record.get("trophies", {})
	var perks: Dictionary = build["perks"]
	for id: String in perks:
		var line: Dictionary = perks[id]
		var told: Dictionary = trophies.get(id, {})
		if line["kind"] == TALLY.TROPHY and (told.get("procs", 0) as int) > 0:
			line["procs"] = told["procs"]
	var again := {}
	for module in _presses:
		again[String(module)] = _presses[module].duplicate()
	build["again"] = again
	build["shots"] = 0
	build["missed"] = 0
	for shot: Dictionary in record.get("shots", []):
		var def := ModuleDb.get_def(StringName(shot["module"] as String)) if shot["outcome"] == String(Drum.OUT_MODULE) else null
		if def != null and def.blow != &"":
			build["shots"] += 1
			build["missed"] += int((shot["targets"] as int) == 0)
	record["build"] = build


func _on_went_on(module: StringName) -> void:
	_count(module, "taken")


func _on_drum_fired(result: ShotResult) -> void:
	if result.via == DrumLive.VIA_F and _last_shot != ModuleDb.NONE:
		_count(_last_shot, "to_drum")
	if result.outcome == Drum.OUT_MODULE:
		_last_shot = result.module


func _on_drum_denied() -> void:
	if _last_shot != ModuleDb.NONE and is_instance_valid(_drum) and _drum.combat_active:
		_count(_last_shot, "to_drum")
		_count(_last_shot, "denied")


func _count(module: StringName, what: String) -> void:
	if not _presses.has(module):
		_presses[module] = {"taken": 0, "to_drum": 0, "denied": 0}
	_presses[module][what] += 1
