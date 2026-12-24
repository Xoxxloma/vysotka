## Extension probe «a new state of the run» (docs/engineering.md §14 П4, П8): a state no file of the game knows lets
## the hero and the drum do what its row says. Green means, with no file of the game edited:
## 1. its row joins the states' table (RunLive.states_table) and is taken out after;
## 2. the director's set_state() of it gives the hero his control and his calm by the row;
## 3. the drum works by the row: off, on whoever stands, or on while somebody stands to hit.
extends TestCase

const STATE_DEF := preload("res://run/state_def.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")
const RUN_SEED := 1141

var _main: MAIN
## A number past RunLive.State's own.
var _probe_state: int = 900


## The run straight into tier 1's first room: the way there is a rule of its own, not the state's.
func pinned() -> Dictionary:
	return {&"run/basement": 0.0}


func cleanup() -> void:
	RunDirector.states_table.erase(_probe_state)
	super()


func _enter(def: STATE_DEF) -> void:
	RunDirector.states_table[_probe_state] = def
	_main.director.set_state(RunDirector.State.CHOOSE)
	check(not _main.player.control_enabled, "control: a screen's state takes the hero's control away")
	_main.director.set_state(_probe_state as RunDirector.State)


func _build() -> void:
	MAIN.pending_seed = RUN_SEED
	_main = MAIN_SCENE.instantiate() as MAIN
	add_node(_main)
	await physics_frames(3)
	_main.waves.stop()


func test_a_new_state_by_its_row_alone() -> bool:
	await _build()
	var drum := _main.drum
	_enter(STATE_DEF.new(true, true))
	check(_main.player.control_enabled, "acts: the hero answers the player")
	check(_main.player.is_calm(), "calm: he stands calm")
	check(not drum.input_enabled and not drum.combat_active, "its drum off")
	_enter(STATE_DEF.new(true, false, STATE_DEF.DrumWork.ON))
	check(not _main.player.is_calm(), "not calm: he stands as in a fight")
	check(drum.input_enabled, "its drum on with nobody there")
	_enter(STATE_DEF.new(true, false, STATE_DEF.DrumWork.WITH_FOES))
	check(not drum.input_enabled, "with foes: the drum off while nobody stands")
	var foe := add_node(StubEnemy.make_scene().instantiate()) as Node3D
	_main.waves.track(foe)
	_enter(STATE_DEF.new(true, false, STATE_DEF.DrumWork.WITH_FOES))
	check(drum.input_enabled and drum.combat_active, "and on as one does")
	_enter(STATE_DEF.new())
	check(not _main.player.control_enabled and not drum.input_enabled, "an empty row lets nothing")
	return true


func test_a_state_with_no_row_lets_nothing() -> bool:
	var def := RunDirector.state_def(_probe_state)
	check(not def.acts and not def.calm and not def.drum_works(3), "no row: the hero and the drum stand by")
	check(RunDirector.state_def(RunDirector.State.FIGHT).acts, "control: the fight's row lets him act")
	return true
