## «Пристрелка» (§8яф.23, the shooter's card): the chance of a shot's crit grows with each shot that hit and was no crit,
## a crit begins it anew; what is no judged shot changes nothing; the count is the run's; it is shown by the drum.
extends TestCase

const SOURCE := &"test_zeroing"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const CRIT_MARK := preload("res://ui/crit_mark.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const CARD := &"zeroing"
const CHANCE := &"shot_crit/chance"

var _controller: DrumController
var _effects: ModuleEffects
var _run: RunState
var _spark_heard: int = 0
## The enemies -> where each stands: the wave throws them, the next shot finds them back.
var _foes: Dictionary[Dummy, Vector3] = {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	_foes.clear()
	if Events.player_crit.is_connected(_on_crit):
		Events.player_crit.disconnect(_on_crit)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _on_crit(_enemy: Actor, _hit: HitInfo) -> void:
	_spark_heard += 1


## The hero aiming -Z, his drum with the wave, an enemy ahead; the run holds the card at `level` (0 none).
func _stage(level: int = 1) -> void:
	_run = RunState.start(1)
	if level > 0:
		_run.upgrades[CARD] = level
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player, func() -> RunState: return _run)
	_controller = rig.drum
	_effects = rig.effects
	LoopDrum.start(_controller, 1, [&"wave"])
	Events.player_crit.connect(_on_crit)
	_spark_heard = 0
	await physics_frames(2)


func _dummy(at: Vector3 = Vector3(0.0, 0.0, -1.5)) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	_foes[dummy] = at
	return dummy


## A shot of `id`, judged against a chance held at `most` by the general limit: 0 - never a crit, 1 - as it is.
func _shot(id: StringName = &"wave", most: float = 0.0) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, most)
	for foe in _foes:
		foe.global_position = _foes[foe]
	await physics_frames(2)
	_effects.cast(id)
	await seconds(0.5)
	Tuning.remove_modifiers(SOURCE)


func _chance() -> float:
	return ShotCrit.tuned(CHANCE)


func _step(level: int) -> float:
	return Upgrades.powered(&"upgrade/zeroing", {CARD: level})


func test_it_grows_by_its_step_and_a_crit_begins_it_anew() -> bool:
	await _stage()
	_dummy()
	var step := _step(1)
	check_near(_chance(), step, "§8яф.23 the first shot has one step")
	for index in 3:
		await _shot()
		check_near(_chance(), step * (index + 2), "%d shots with no crit" % (index + 1))
	_run.shots_uncrit = 1000
	await physics_frames(2)
	check_near(Crit.capped(_chance()), Crit.tuned(&"crit/chance_max"), "the general limit holds")
	await _shot(&"wave", 1.0)
	check_eq(_run.shots_uncrit, 0, "a crit: the count begins anew")
	check_near(_chance(), step, "one step again")
	check_eq(_spark_heard, 0, "«Искра» hears nothing of it")
	return true


func test_its_level_is_its_step() -> bool:
	await _stage(3)
	check(_step(1) < _step(2) and _step(2) < _step(3), "control: each level's step greater")
	_run.shots_uncrit = 1
	await physics_frames(2)
	check_near(_chance(), 2.0 * _step(3), "two steps of its level")
	_run.upgrades[CARD] = 1
	await physics_frames(2)
	check_near(_chance(), 2.0 * _step(1), "the count kept, the step its level's")
	return true


## No enemy touched, no damage in the module, a repeat of a shot judged: the count stands.
func test_what_is_not_judged_changes_nothing() -> bool:
	await _stage()
	await _shot()
	check_eq(_run.shots_uncrit, 0, "§8яф.23 a shot into the air")
	var foe := _dummy()
	await _shot(&"casing")
	await _shot(&"stim")
	check_eq(_run.shots_uncrit, 0, "a module with no damage")
	var shots: Array[Shot] = []
	_effects.shot_cast.connect(func(shot: Shot) -> void: shots.append(shot))
	await _shot()
	check_eq(_run.shots_uncrit, 1, "control: a hit with no crit")
	_effects.repeat(shots[0], 1.0)
	await seconds(0.5)
	check_eq(_run.shots_uncrit, 1, "«Дублёр»'s repeat is the same shot")
	_dummy(Vector3(1.0, 0.0, -1.8))
	_dummy(Vector3(-1.0, 0.0, -1.8))
	await _shot()
	check_eq(_run.shots_uncrit, 2, "a shot over many is one")
	check(is_instance_valid(foe), "control: he stands")
	return true


func test_the_count_is_the_run_s() -> bool:
	await _stage()
	_dummy()
	await _shot()
	Events.door_taken.emit(&"stairs")
	Events.tier_room_started.emit(RoomInfo.new())
	await physics_frames(2)
	check_near(_chance(), 2.0 * _step(1), "§8яф.23 a door keeps it")
	_run = RunState.start(2)
	await physics_frames(2)
	check_near(_chance(), 0.0, "a new run without the card: no chance of a shot's crit")
	_run.upgrades[CARD] = 1
	await physics_frames(2)
	check_near(_chance(), _step(1), "with it - from the beginning")
	return true


## By the drum: nothing without a chance, the chance as it grows, a flare on a crit.
func test_the_drum_shows_it() -> bool:
	await _stage(0)
	var widget := DrumWidget.new()
	widget.size = Vector2(160.0, 182.0)
	add_node(widget)
	widget.bind(_controller)
	await frames(2)
	var mark := widget.find_child(CRIT_MARK.NAME, false, false) as CRIT_MARK
	check(mark != null and not mark.visible, "no card - no word")
	_run.upgrades[CARD] = 1
	await physics_frames(2)
	await frames(2)
	check(mark.visible and mark.said().contains(str(Strings.percent(_step(1)))), "the chance: %s" % mark.said())
	_dummy()
	await _shot()
	await frames(2)
	check(mark.said().contains(str(Strings.percent(2.0 * _step(1)))), "grown by a shot: %s" % mark.said())
	check(not mark.is_flaring(), "control: at rest")
	_run.shots_uncrit = 1000
	await physics_frames(2)
	Tuning.add_modifier(SOURCE, &"crit/chance_max", Tuning.Op.SET, 1.0)
	_effects.cast(&"wave")
	await frames(4)
	check(mark.is_flaring(), "§8яф.23 it flares on a crit")
	return true
