## Task 70.2-70.3 (docs/tasks/70_playtest_task67.md, the author 17.12; rules design.md
## «Пробник вертушки» §8яу.48-55 and §8яо.2 «Четвёртое измерение», marked «70.2/70.3»):
## - «Четвёртое измерение» «срезать точно 50%»: its time halved on every level - 1 / 1.25 /
##   1.5 s (was 2 / 2.5 / 3), the slow's strength kept (80 / 90 / 95 %); with a boss in the
##   room («на боссах … всё время, а не половину») the whole of it half that - its level's
##   and its overclock's too; measured on the chamber's own shot under the wheel;
## - the wheel: F's third shot of one stand clicks the drum on at once (an ordinary click:
##   the same signal the sound, the widget and the arm hear), `drum/wheel_shots_per_stand` 0
##   no limit; fewer than `drum/wheel_min_active` 3 firing chambers - the wheel stops on every
##   chamber, the empty and the passive ones are empty stands: F there a dry click (a misfire,
##   no psychosis, the charge spent, the hammer stays, not a shot of the stand); the HUD's
##   «дальше» and the mark say so; three firing - only on them, as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const WHEEL := preload("res://drum/drum_wheel.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const SOURCE := &"test_wheel70"
const COOLDOWN := 6.0
const STEP := 0.05
## The rules' click: every 12-18 s.
const HIGH := 18.0
## Task 70.2: «Четвёртое измерение» by its level, s (was 2 / 2.5 / 3), and its slow.
const SLOW_SEC: Array[float] = [1.0, 1.25, 1.5]
const SLOW_SHARE: Array[float] = [0.8, 0.9, 0.95]
## §8яу.5: the overclock's ×1.5 on a chamber with no damage.
const OVERCLOCK := 1.5

var _player: Player
var _controller: DrumController
var _rng: RandomNumberGenerator
var _arena: Arena
var _fired: Array[Dictionary] = []
var _clicks: Array[Dictionary] = []
var _cast: Array[StringName] = []


func cleanup() -> void:
	super.cleanup()
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	for node in tree.get_nodes_in_group(&"slowtime") if tree != null else []:
		node.free()
	WorldTime.end()
	AudioBuses.slowtime_muffle(false)
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	DrumController.numbers_of = -99


## The loop's rewards' drum under the wheel (the wave in chamber 0) with `ids` put into
## chambers 1, 2 ... (EMPTY left empty); in a fight, charged.
func _stage(ids: Array[StringName], more: Dictionary = {}) -> void:
	DrumController.numbers_of = -99
	var knobs := {&"drum/enabled": 1.0, &"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0,
			&"psychosis/bonus_max": 0.0, &"psychosis/start_accumulated": 0.0, &"drum/cooldown": COOLDOWN, &"drum/wheel": 1.0}
	knobs.merge(more, true)
	for key: StringName in knobs:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, float(knobs[key]))
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	_rng = RandomNumberGenerator.new()
	_rng.seed = 70
	_controller.setup(_rng)
	_controller.combat_active = true
	for i in ids.size():
		if ids[i] != DrumPresets.EMPTY:
			_controller.install(i + 1, ids[i])
	_fired.clear()
	_clicks.clear()
	_cast.clear()
	Events.drum_fired.connect(_on_fired)
	_controller.wheel_clicked.connect(func(click: Dictionary) -> void: _clicks.append(click))
	_controller.module_cast.connect(func(id: StringName) -> void: _cast.append(id))


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


## The wheel's own clicks (not its settling off a chamber it never stops on).
func _real_clicks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for click in _clicks:
		if not click.get("settled", false):
			out.append(click)
	return out


func _charge() -> void:
	_controller.advance(_controller.cooldown_left() + 0.01)


## F charged by the fists (§8в.5), no fight time spent - the wheel's wait stands.
func _charge_by_fists() -> void:
	for i in 100:
		if _controller.is_ready():
			return
		_controller.charge_by_fists(1)
	check(_controller.is_ready(), "control: the fists charged F")


## The fight goes on till the wheel's next click (at most a wait and a step). True when it came.
func _until_click() -> bool:
	var before := _real_clicks().size()
	for i in roundi((HIGH + 1.0) / STEP):
		_controller.advance(STEP)
		if _real_clicks().size() > before:
			return true
	return false


## The chambers the hammer stands on over `count` clicks of the wheel, the first one first.
func _visits(count: int) -> Array[int]:
	var out: Array[int] = [_controller.drum.hammer]
	for i in count:
		check(_until_click(), "control: click %d came" % (i + 1))
		out.append(_controller.drum.hammer)
	return out


func test_the_knobs() -> bool:
	for pair: Array in [[&"drum/wheel_shots_per_stand", 3.0], [&"drum/wheel_min_active", 3.0]]:
		check(WHEEL.TUNING.has(pair[0]), "70.3 F1 knob `%s`" % pair[0])
		check_near(WHEEL.TUNING.get(pair[0], -1.0), pair[1], "its default %s" % pair[1], 0.0001)
	check_near(WorldTime.TUNING[&"slowtime/sec"], SLOW_SEC[0], "70.2 level 1: 1 s (was 2)")
	check_near(LEVELS.tuned(&"slowtime/sec_l2"), SLOW_SEC[1], "70.2 level 2: 1.25 s (was 2.5)")
	check_near(LEVELS.tuned(&"slowtime/sec_l3"), SLOW_SEC[2], "70.2 level 3: 1.5 s (was 3)")
	check_near(WorldTime.TUNING[&"slowtime/slow"], SLOW_SHARE[0], "70.2 the slow's strength kept: level 1 80 %")
	check_near(LEVELS.tuned(&"slowtime/slow_l2"), SLOW_SHARE[1], "level 2 90 %")
	check_near(LEVELS.tuned(&"slowtime/slow_l3"), SLOW_SHARE[2], "level 3 95 %")
	check_near(WorldTime.TUNING.get(&"slowtime/boss_share", -1.0), 0.5, "70.2 with a boss - half")
	check(not WorldTime.TUNING.has(&"slowtime/boss_sec"), "70.2 the boss's fixed 1.5 s gone")
	return true


## «Четвёртое измерение» (chamber 1) fired by F under the wheel: the world's slow it starts.
func _slowtime_shot() -> float:
	WorldTime.end()
	for node in tree.get_nodes_in_group(&"slowtime"):
		node.free()
	_charge()
	_controller.drum.hammer = 1
	var out := _controller.loop_shot()
	check_eq(out["module"], &"slowtime", "control: F fired «Четвёртое измерение»")
	return WorldTime.left()


## 70.2: the time on each level halved, the strength kept; the card's line says it.
func test_slowtime_halved_on_every_level() -> bool:
	_stage([&"slowtime", &"chain"])
	check(_controller.wheel_holds() and not WHEEL.stops_all(_controller.drum), "control: the wheel holds, three firing")
	for level in [1, 2, 3]:
		while _controller.drum.level_of(&"slowtime") < level:
			check(_controller.drum.raise_level(&"slowtime", LEVELS.TOP), "control: up to %d" % (_controller.drum.level_of(&"slowtime") + 1))
		Events.drum_changed.emit()
		check_near(_slowtime_shot(), SLOW_SEC[level - 1], "70.2 level %d: the world slow %.2f s" % [level, SLOW_SEC[level - 1]], 0.001)
		check_near(WorldTime.world_scale(), 1.0 - SLOW_SHARE[level - 1], "level %d: its strength kept" % level, 0.0001)
		var line := ModuleDb.augment_line(&"slowtime", level)
		check(line.contains(Upgrades._metres(SLOW_SEC[level - 1]) + " с,"), "70.2 the card says %s s at level %d: «%s»" % [SLOW_SEC[level - 1], level, line])
		check(line.contains("С боссом в комнате — вдвое короче."), "70.2 the card: with a boss half")
	return true


## 70.2, 64.8 (the author: «в боссах все должно быть половиной»; 17.12 «на боссах … всё
## время, а не половину»): with a boss in the room the whole slow half its level's time -
## and of the overclock's ×1.5.
func test_with_a_boss_half_on_every_level() -> bool:
	_stage([&"slowtime", &"chain"])
	var layout := RoomLayout.new()
	layout.id = &"wheel70_room"
	layout.size = Vector2(24.0, 18.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = Vector3(-6.0, 0.0, -4.0)
	add_node(boss)
	await physics_frames(2)
	check(WorldTime.boss_in(tree), "control: a live boss in the room")
	for level in [1, 2, 3]:
		while _controller.drum.level_of(&"slowtime") < level:
			_controller.drum.raise_level(&"slowtime", LEVELS.TOP)
		Events.drum_changed.emit()
		check_near(_slowtime_shot(), SLOW_SEC[level - 1] * 0.5, "70.2 a boss, level %d: half, %.3f s" % [level, SLOW_SEC[level - 1] * 0.5], 0.001)
		check_near(WorldTime.of(boss), 1.0 - SLOW_SHARE[level - 1], "the boss slowed by its strength", 0.0001)
	check(_controller.drum.overclock(&"slowtime"), "control: overclocked")
	check_near(_slowtime_shot(), SLOW_SEC[2] * OVERCLOCK * 0.5, "70.2 overclocked at level 3 with a boss: ×1.5, half", 0.001)
	boss.free()
	await physics_frames(1)
	check_near(_slowtime_shot(), SLOW_SEC[2] * OVERCLOCK, "control: with no boss the overclocked whole", 0.001)
	return true


## 70.3: F's third shot of a stand clicks the drum on at once - an ordinary click (from,
## to, its 3 shots, not Q's), a new wait; the next stand starts its count anew.
func test_the_third_shot_clicks() -> bool:
	_stage([&"chain", &"rail"])
	check(not WHEEL.stops_all(_controller.drum), "control: three firing chambers")
	_controller.advance(STEP)
	for n in 2:
		_charge_by_fists()
		_controller.loop_shot()
		check_eq(_controller.drum.hammer, 0, "§8яу.50 shot %d: the hammer stays" % (n + 1))
	check(_real_clicks().is_empty(), "no click after two shots")
	_charge_by_fists()
	_controller.loop_shot()
	check_eq(_fired.size(), 3, "control: three shots")
	check_eq(_fired.back().get("chamber", -1), 0, "the third of the same chamber")
	var clicks := _real_clicks()
	check_eq(clicks.size(), 1, "70.3 the third shot clicked the drum on at once")
	if clicks.size() == 1:
		check_eq([clicks[0]["from"], clicks[0]["to"], clicks[0]["module"], clicks[0]["shots"], clicks[0]["q"]], [0, 1, &"wave", 3, false], "an ordinary click: the wave's 3 shots, by itself")
	check_eq(_controller.drum.hammer, 1, "the hammer on the next one")
	check_near(_controller.wheel.left, _controller.wheel.total, "a new wait", 0.0001)
	check_eq(_controller.wheel.shots, 0, "the new stand's count anew")
	for n in 2:
		_charge_by_fists()
		_controller.loop_shot()
	check_eq([_controller.drum.hammer, _real_clicks().size()], [1, 1], "two shots of the next stand: it stands")
	return true


func test_no_limit_with_the_knob_0() -> bool:
	_stage([&"chain", &"rail"], {&"drum/wheel_shots_per_stand": 0.0})
	_controller.advance(STEP)
	for n in 5:
		_charge_by_fists()
		_controller.loop_shot()
	check_eq([_fired.size(), _controller.drum.hammer, _real_clicks().size()], [5, 0, 0], "`drum/wheel_shots_per_stand` 0: five shots, the hammer stood")
	return true


## 70.3: one firing chamber - the wheel stops on every chamber in turn; the lone module the
## current only its share of the circle.
func test_one_firing_stops_on_every_chamber() -> bool:
	_stage([&"kinetic"])
	var count := _controller.drum.chamber_count()
	check(count >= 3, "control: a drum of %d chambers" % count)
	check(WHEEL.stops_all(_controller.drum), "70.3 one firing: empty stands")
	var want: Array[int] = []
	for i in count + 1:
		want.append(i % count)
	check_eq(_visits(count), want, "70.3 every chamber in turn, the passive and the empty ones too")
	return true


func test_two_firing_stop_on_every_chamber() -> bool:
	_stage([DrumPresets.EMPTY, &"kinetic", &"chain"])
	check(WHEEL.stops_all(_controller.drum), "70.3 two firing: empty stands")
	check_eq(_visits(4), [0, 1, 2, 3, 4] as Array[int], "70.3 the empty (1) and the passive (2) stands between the firing ones")
	return true


## 70.3 with three firing - as before: only on them, over the passive and the empty.
func test_three_firing_only_on_them() -> bool:
	_stage([&"kinetic", DrumPresets.EMPTY, &"chain", &"rail"])
	check(not WHEEL.stops_all(_controller.drum), "70.3 three firing: no empty stand")
	check_eq(_visits(4), [0, 3, 4, 0, 3] as Array[int], "§8яу.51 only the firing ones")
	return true


## 70.3: F on an empty stand - a dry click: a misfire, no psychosis, the charge spent, the
## hammer stays, no cast, not a shot of the stand; the HUD's «дальше» and the mark say so.
func test_f_on_an_empty_stand_does_not_fire() -> bool:
	_stage([DrumPresets.EMPTY, &"kinetic", &"chain"])
	check(_until_click(), "control: a click")
	check_eq(_controller.drum.hammer, 1, "control: on the empty chamber 1")
	check(_controller.drum.is_empty_chamber(1), "control: it is empty")
	check_eq(_controller.shot_under_hammer(), ModuleDb.NONE, "70.3 what F fires now: nothing")
	var mark := ChamberMark.next_of(_controller)
	check(bool(mark.get("crossed", false)) and mark.get("module", &"x") == ModuleDb.NONE, "70.3 the mark: crossed, empty: %s" % [mark])
	var widget := DrumWidget.new()
	widget.dial_look = true
	widget.size = Vector2(164.0, 200.0)
	add_node(widget)
	widget.bind(_controller)
	await frames(2)
	check_eq(widget.next_text(), Strings.of(DrumWidget.NEXT_MISFIRE_TEXT), "70.3 the widget: «дальше: осечка»")
	check_eq(widget.highlighted_chamber(), 1, "70.3 the empty chamber under the hammer lit")
	var psychosis := _controller.psychosis_total()
	_charge()
	check(_controller.is_ready(), "control: F charged")
	var out := _controller.loop_shot()
	check_eq(out["outcome"], DrumController.LOOP_MISFIRE, "70.3 F on the empty stand: a misfire")
	check(_cast.is_empty(), "no module cast")
	check_eq([_fired.back().get("chamber", -1), _fired.back().get("misfire_reason", "")], [1, Drum.REASON_EMPTY], "its chamber, «пусто»")
	check_eq(_controller.drum.hammer, 1, "the hammer stays")
	check(not _controller.is_ready(), "the charge spent")
	check_near(_controller.psychosis_total(), psychosis, "no psychosis", 0.0001)
	check_eq(_controller.wheel.shots, 0, "not a shot of the stand")
	check(_until_click(), "control: the next click")
	check_eq(_controller.drum.hammer, 2, "on the passive one")
	_charge()
	_controller.loop_shot()
	check_eq([_fired.back().get("outcome"), _fired.back().get("misfire_reason", "")], [Drum.OUT_MISFIRE, Drum.REASON_PASSIVE], "70.3 a passive stand: its misfire too")
	check(_cast.is_empty(), "still no cast")
	check(_until_click(), "control: the next click")
	check_eq(_controller.drum.hammer, 3, "on «Разрядник»")
	_charge()
	check_eq(_controller.loop_shot()["module"], &"chain", "control: a firing stand fires")
	check_eq(_cast, [&"chain"] as Array[StringName], "its cast")
	return true
