## Task 51.8 (the author: «при нажатии первый раз появляется вектор и при нажатии
## второй раз по текущему вектору стреляет перк / если действие конусом то появляется
## конус»; the lead's rule, docs/tasks/51_playtest_task50.md, point 8): the chambers with
## a direction - «Гиперболоид», «Гарпун», «Стриж», «Помеха», «Таран-привод», «Сцепка» -
## aim as the throws do. The first press of the strong strike with the drum charged
## opens the aim: no blow, no shot, the shot's own shape on the floor in its own
## metres (a reflashed chamber's with its area ×1.25). The second is the press of
## before: the fist's blow and the shot with it, along the aim then. LMB and his dash
## close it, the charge kept; Q closes it and fires a random chamber. `strike/aim_directed`
## 0: one press fires. A chamber with no direction fires at once. The record: the aims
## counted as the throws' are, a shot out of an open aim `aimed`.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const SOURCE := &"test_aim_directed51"
const AHEAD := Vector3(0.0, 0.0, -1.0)
const RIGHT := Vector3(1.0, 0.0, 0.0)
## The rule's numbers (design.md §8яу.32, §3а, §8щ; the overclock's area ×1.25).
const RAIL_LENGTH := 18.0
const RAIL_WIDTH := 1.2
const HARPOON_REACH := 14.0
const HARPOON_WIDTH := 1.0
const STUN_RANGE := 7.0
const STUN_CONE_DEG := 90.0
const RAM_REACH := 4.0
const RAM_ARC_DEG := 140.0
const COUPLING_LENGTH := 9.0
const LUNGE_SPLASH := 2.0
const AREA := 1.25
## The strike's windup (0.25 s) and a little more.
const WINDUP_PASSED := 0.4
## engineering.md §7.3: the shape's tick is on the frame's way - this many ticks
## measured, each this long at most on the average (a frame is 16.7 ms).
const TICKS := 200
const TICK_MOST_MS := 1.0


## What the run director is to the log (the record's test).
class DirectorStub:
	extends Node

	signal room_started(info: Dictionary)
	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)
	signal install_offered(module_id: StringName)
	signal state_changed(state: int)

	var run: RunState
	var info: Dictionary = {}

	func enter() -> void:
		run = RunState.start(51)
		run.level = 1
		run.room = 1
		info = {"level": 1, "room": 1, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight", "choice": false, "layout": &"open", "waves": 2}
		room_started.emit(info.duplicate())

	func room_info() -> Dictionary:
		return info.duplicate()

	func elites_ahead() -> int:
		return 0


var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _strike: Strike
var _fired: Array[Dictionary] = []


func cleanup() -> void:
	_let_go()
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _let_go() -> void:
	for action: StringName in [&"punch", &"dash", &"grab"]:
		Input.action_release(action)
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(SOURCE)


## The stage down in the middle of a test: the next _stage() builds it anew (the
## checks made so far kept - cleanup() is the runner's, it forgets them).
func _unstage() -> void:
	_let_go()
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await physics_frames(2)


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


## The hero at the origin aiming AHEAD, the loop's drum charged, `id` under its hammer
## (`reflashed`: installed overclocked); «Импульс Гарина» in the chamber before it.
func _stage(id: StringName, reflashed: bool = false) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, id, reflashed)
	_controller.drum.hammer = 1
	_strike = _player.find_child("Strike", true, false) as Strike
	_fired.clear()
	Events.drum_fired.connect(_on_fired)


func _enemy(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at
	return wall


func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## The aim's shape on the floor now; {} with none.
func _shape() -> Dictionary:
	var node := _effects.get_node_or_null(AIM_SHAPE.NODE_NAME) as AIM_SHAPE
	return node.shape() if node != null else {}


func _modules_fired() -> Array[StringName]:
	var out: Array[StringName] = []
	for result in _fired:
		if result.get("outcome", &"") == Drum.OUT_MODULE:
			out.append(StringName(result.get("module", &"")))
	return out


## The first press: the aim opens (its shape under way), no blow and no shot.
func _open() -> void:
	_strike.press()
	await physics_frames(2)


## The second press and its windup through: the blow and the shot.
func _fire() -> void:
	_strike.press()
	await seconds(WINDUP_PASSED)


func test_the_knob_and_the_list() -> bool:
	_stage(&"rail")
	await physics_frames(2)
	check_near(Tuning.default_of(&"strike/aim_directed"), 1.0, "the rule: `strike/aim_directed` 1")
	check(Tuning.keys().has(&"strike/aim_directed"), "the knob listed in F1 (registered as the hero stands)")
	for id: StringName in [&"rail", &"harpoon", &"lunge", &"stun", &"ram_drive", &"coupling"]:
		check(Strike.takes_aim(id), "the rule: `%s` aims first" % id)
	for id: StringName in [&"heartburst", &"arson", &"decoy"]:
		check(Strike.takes_aim(id), "§8яд: the throw `%s` as before" % id)
	for id: StringName in [&"wave", &"casing", &"slowtime", &"white_noise", &"chain"]:
		check(not Strike.takes_aim(id), "the rule: `%s` has no direction - at once" % id)
	Tuning.add_modifier(SOURCE, &"strike/aim_directed", Tuning.Op.SET, 0.0)
	check(not Strike.takes_aim(&"rail") and Strike.takes_aim(&"heartburst"), "the knob 0: the directed at once, the throws aim still")
	return true


func test_the_first_press_aims_the_second_strikes_and_fires_along_the_aim() -> bool:
	_stage(&"rail")
	var by_him := _enemy(RIGHT * 1.5)
	var down_the_line := _enemy(RIGHT * 12.0)
	var ahead := _enemy(AHEAD * 10.0)
	await physics_frames(3)
	check(_strike != null and _controller.can_act(), "control: the strike, the drum charged")
	check(_shape().is_empty(), "under the hammer alone: no shape")
	await _open()
	check(_strike.is_aiming(), "the first press: the aim open")
	check(not _strike.is_winding_up() and _strike.blows == 0, "no blow")
	check(_fired.is_empty() and _controller.can_act(), "no shot, the charge kept")
	check_eq(_shape().get("kind", &""), AIM_SHAPE.STRIP, "the beam's strip on the floor")
	check(not _effects.is_marker_shown(), "no throw's circle with it")
	check((_shape()["aim"] as Vector3).distance_to(AHEAD) < 0.01, "along his aim")
	check_near(_lost(ahead) + _lost(by_him) + _lost(down_the_line), 0.0, "nobody hurt")
	# He turns: the shape follows, the shot goes where it points at the second press.
	_player.set_aim_override(RIGHT)
	await physics_frames(2)
	check((_shape()["aim"] as Vector3).distance_to(RIGHT) < 0.01, "redrawn after the aim every tick")
	_strike.press()
	await physics_frames(2)
	check(not _strike.is_aiming() and _strike.is_winding_up(), "the second press: the aim closed, the windup of before")
	check(_strike.is_aimed() and not _shape().is_empty(), "the shape stays through the windup")
	check(_fired.is_empty(), "the shot at the blow, not before")
	await seconds(WINDUP_PASSED)
	check_eq(_modules_fired(), [&"rail"] as Array[StringName], "the second press: «Гиперболоид» fired")
	check_eq(_strike.blows, 1, "and the fist's blow with it")
	check_near(_lost(down_the_line), 40.0, "the beam along the aim of the second press: 40")
	check(_lost(by_him) > 40.0 + 1.0, "the one by him: the beam and the strong blow (%.1f)" % _lost(by_him))
	check_near(_lost(ahead), 0.0, "where the aim was first: nothing")
	check(_shape().is_empty() and not _strike.is_aimed(), "the shape gone with the shot")
	check_eq(_strike.aims, 1, "the record: one aim opened")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_THROWN, 0)), 1, "and closed by its shot")
	return true


func test_lmb_and_the_dash_close_it_the_charge_kept() -> bool:
	_stage(&"harpoon")
	await physics_frames(3)
	await _open()
	check(_strike.is_aiming() and not _shape().is_empty(), "control: aiming, the shape shown")
	Input.action_press(&"punch")
	await physics_frames(2)
	Input.action_release(&"punch")
	check(not _strike.is_aiming(), "LMB closes it")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_LMB, 0)), 1, "by LMB")
	await physics_frames(1)
	check(_shape().is_empty(), "its shape gone")
	await seconds(0.5)
	check(_controller.can_act() and _fired.is_empty(), "the charge kept")
	await _open()
	check(_strike.is_aiming(), "control: aiming again")
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "his dash closes it")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_DASH, 0)), 1, "by the dash")
	await seconds(0.5)
	check(_controller.can_act() and _fired.is_empty(), "the charge kept")
	check_eq(_strike.blows, 0, "no blow of the strike's")
	return true


func test_q_closes_it_and_fires_a_random_chamber() -> bool:
	_stage(&"stun")
	await physics_frames(3)
	await _open()
	check(_strike.is_aiming(), "control: aiming")
	check(_controller.dry_click(), "control: Q spun the drum and fired")
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "Q closes it")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_Q, 0)), 1, "by Q")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_LOST, 0)), 0, "none lost")
	check(_fired.size() == 1 and StringName(_fired[0].get("via", &"")) == DrumController.VIA_Q, "Q's shot at once, no aim of its own: %s" % [_fired])
	check_eq(_strike.blows, 0, "no strong blow with Q")
	return true


func test_the_knob_off_one_press_fires() -> bool:
	_stage(&"rail")
	Tuning.add_modifier(SOURCE, &"strike/aim_directed", Tuning.Op.SET, 0.0)
	var on_the_line := _enemy(AHEAD * 9.0)
	await physics_frames(3)
	_strike.press()
	await physics_frames(2)
	check(not _strike.is_aiming() and _strike.is_winding_up(), "`strike/aim_directed` 0: no aim, the windup at once")
	check(_shape().is_empty(), "no shape")
	await seconds(WINDUP_PASSED)
	check_eq(_modules_fired(), [&"rail"] as Array[StringName], "one press fired it, as in build task-50")
	check_eq(_strike.blows, 1, "with the blow")
	check_near(_lost(on_the_line), 40.0, "the beam's 40")
	check_eq(_strike.aims, 0, "no aim counted")
	return true


func test_a_chamber_with_no_direction_fires_at_once() -> bool:
	_stage(&"rail")
	_controller.drum.hammer = 0
	await physics_frames(3)
	check_eq(_controller.shot_under_hammer(), &"wave", "control: «Импульс Гарина» under the hammer")
	_strike.press()
	await physics_frames(2)
	check(not _strike.is_aiming() and _strike.is_winding_up(), "no aim: the windup at once")
	await seconds(WINDUP_PASSED)
	check_eq(_modules_fired(), [&"wave"] as Array[StringName], "one press fired it")
	check_eq(_strike.aims, 0, "no aim counted")
	return true


func test_not_charged_a_press_is_the_plain_strike() -> bool:
	_stage(&"rail")
	await physics_frames(3)
	_controller.strike_shot()
	_controller.drum.hammer = 1
	_fired.clear()
	await physics_frames(1)
	check(not _controller.can_act(), "control: recharging, «Гиперболоид» under the hammer")
	_strike.press()
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "not charged: no aim")
	check(_strike.is_winding_up() or _strike.blows > 0, "the plain uncharged strike")
	return true


## The beam: its strip the beam's own - 18 x 1.2 m, a reflashed one's 22.5 x 1.5 -
## through a wall; who stands in the strip is who the shot strikes.
func test_the_beam_s_strip_is_the_beam() -> bool:
	for reflashed: bool in [false, true]:
		_stage(&"rail", reflashed)
		var scale := AREA if reflashed else 1.0
		var inside := _enemy(AHEAD * (RAIL_LENGTH * scale - 0.6))
		var past := _enemy(AHEAD * (RAIL_LENGTH * scale + 1.2))
		var in_band := _enemy(AHEAD * 6.0 + RIGHT * (RAIL_WIDTH * scale * 0.5 + 0.3))
		var out_of_band := _enemy(AHEAD * 9.0 - RIGHT * (RAIL_WIDTH * scale * 0.5 + 0.6))
		_wall(Vector3(0.0, 1.0, -4.0), Vector3(6.0, 2.0, 0.5))
		await physics_frames(3)
		await _open()
		var shape := _shape()
		var note := "reflashed" if reflashed else "plain"
		check_eq(shape.get("kind", &""), AIM_SHAPE.STRIP, "%s: a strip" % note)
		check_near(float(shape.get("length", 0.0)), RAIL_LENGTH * scale, "%s: the beam's length, the wall no end to it" % note, 0.01)
		check_near(float(shape.get("width", 0.0)), RAIL_WIDTH * scale, "%s: the beam's width" % note, 0.01)
		check_eq(bool(shape.get("overclocked", not reflashed)), reflashed, "%s: by the chamber under the hammer" % note)
		await _fire()
		var damage := 40.0 * (1.5 if reflashed else 1.0)
		check_near(_lost(inside), damage, "%s: one inside the strip's end struck" % note)
		check_near(_lost(in_band), damage, "%s: one whose body the strip's side touches struck" % note)
		check_near(_lost(past), 0.0, "%s: one past the strip's end not" % note)
		check_near(_lost(out_of_band), 0.0, "%s: one beside the strip not" % note)
		await _unstage()
	return true


## The hook: its strip up to the first wall; with none its reach (14 m, 17.5 reflashed).
func test_the_hook_s_strip_ends_at_the_wall() -> bool:
	_stage(&"harpoon")
	_wall(Vector3(0.0, 1.0, -8.0), Vector3(6.0, 2.0, 0.5))
	var before_wall := _enemy(AHEAD * 5.0)
	var behind_wall := _enemy(AHEAD * 11.0)
	await physics_frames(3)
	await _open()
	var shape := _shape()
	check_eq(shape.get("kind", &""), AIM_SHAPE.STRIP, "a strip")
	check_near(float(shape.get("length", 0.0)), 7.75, "to the wall's face, not through it", 0.05)
	check_near(float(shape.get("width", 0.0)), HARPOON_WIDTH, "the hook's width", 0.01)
	_player.set_aim_override(RIGHT)
	await physics_frames(2)
	check_near(float(_shape().get("length", 0.0)), HARPOON_REACH, "no wall that way: the hook's reach", 0.01)
	_player.set_aim_override(AHEAD)
	await physics_frames(2)
	await _fire()
	await seconds(0.4)
	check_near(_lost(before_wall), 30.0, "the first on the strip: the hook's 30")
	check_near(_lost(behind_wall), 0.0, "past the strip's end (the wall): nothing")
	await _unstage()
	_stage(&"harpoon", true)
	await physics_frames(3)
	await _open()
	check_near(float(_shape().get("length", 0.0)), HARPOON_REACH * AREA, "reflashed: 17.5 m", 0.01)
	check_near(float(_shape().get("width", 0.0)), HARPOON_WIDTH * AREA, "and 1.25 m wide", 0.01)
	return true


## «Помеха»: its cone - 7 m and 90°, a reflashed one's 8.75 m.
func test_the_stun_s_cone_is_its_cone() -> bool:
	for reflashed: bool in [false, true]:
		_stage(&"stun", reflashed)
		var scale := AREA if reflashed else 1.0
		var in_cone := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(40.0)) * (STUN_RANGE * scale - 0.3))
		var beside := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(52.0)) * 4.0)
		var past := _enemy(AHEAD * (STUN_RANGE * scale + 0.4))
		await physics_frames(3)
		await _open()
		var shape := _shape()
		var note := "reflashed" if reflashed else "plain"
		check_eq(shape.get("kind", &""), AIM_SHAPE.CONE, "%s: a cone" % note)
		check_near(float(shape.get("reach", 0.0)), STUN_RANGE * scale, "%s: its reach" % note, 0.01)
		check_near(rad_to_deg(float(shape.get("half", 0.0))) * 2.0, STUN_CONE_DEG, "%s: its angle" % note, 0.01)
		await _fire()
		check(in_cone.is_stunned(), "%s: one inside the cone stunned" % note)
		check(not beside.is_stunned(), "%s: one beside it not" % note)
		check(not past.is_stunned(), "%s: one past its rim not" % note)
		await _unstage()
	return true


## «Таран-привод»: its cone - 4 m and 140° (a trophy: never reflashed).
func test_the_ram_drive_s_cone_is_its_swing() -> bool:
	_stage(&"ram_drive")
	var in_swing := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(60.0)) * 3.0)
	var behind := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(100.0)) * 3.0)
	var far := _enemy(AHEAD * 6.5)
	await physics_frames(3)
	await _open()
	var shape := _shape()
	check_eq(shape.get("kind", &""), AIM_SHAPE.CONE, "a cone")
	check_near(float(shape.get("reach", 0.0)), RAM_REACH, "the swing's reach", 0.01)
	check_near(rad_to_deg(float(shape.get("half", 0.0))) * 2.0, RAM_ARC_DEG, "the swing's arc", 0.01)
	await _fire()
	check(_lost(in_swing) >= 30.0, "one inside the cone struck by the swing (%.1f)" % _lost(in_swing))
	check_near(_lost(behind), 0.0, "one behind its side not")
	check_near(_lost(far), 0.0, "one past its rim not")
	return true


## «Сцепка»: its line from him through those the chain takes - three at most, the
## nearest in its lane; with none in the lane the lane's length ahead.
func test_the_coupling_s_line_runs_through_the_three_it_takes() -> bool:
	_stage(&"coupling")
	await physics_frames(3)
	await _open()
	var empty := _shape()
	check_eq(empty.get("kind", &""), AIM_SHAPE.LINES, "a line")
	var ahead: Array = empty.get("points", [])
	check(ahead.size() == 2 and (ahead[1] as Vector3).distance_to(AHEAD * COUPLING_LENGTH) < 0.01, "nobody in the lane: its 9 m ahead: %s" % [ahead])
	var taken: Array[Enemy] = [_enemy(AHEAD * 3.0), _enemy(AHEAD * 5.0 + RIGHT * 1.0), _enemy(AHEAD * 7.0 - RIGHT * 1.0)]
	var fourth := _enemy(AHEAD * 8.5)
	var aside := _enemy(AHEAD * 4.0 + RIGHT * 3.0)
	await physics_frames(3)
	var points: Array = _shape().get("points", [])
	check_eq(points.size(), 4, "from him through three: %s" % [points])
	for index in mini(points.size() - 1, taken.size()):
		check((points[index + 1] as Vector3).distance_to(Enemy.flat(taken[index].global_position)) < 0.05, "the line's point %d at the one it takes" % (index + 1))
	await _fire()
	await seconds(0.5)
	for enemy in taken:
		check(_lost(enemy) >= 20.0, "one on the line struck by the chain (%.1f)" % _lost(enemy))
	check_near(_lost(fourth), 0.0, "the fourth in the lane, off the line: nothing")
	check_near(_lost(aside), 0.0, "one beside the lane: nothing")
	return true


## «Стриж»: a line to where he lands by his target, the ring of the landing's splash
## there (2 m, a reflashed one's 2.5); nobody to fly to - the blind flight's end.
func test_the_lunge_s_line_ends_where_he_lands() -> bool:
	_stage(&"lunge")
	await physics_frames(3)
	await _open()
	var blind: Array = _shape().get("points", [])
	check_eq(_shape().get("kind", &""), AIM_SHAPE.LINES, "a line")
	check(blind.size() == 2 and (blind[1] as Vector3).distance_to(AHEAD * 6.0) < 0.01, "nobody ahead: the blind flight's 6 m: %s" % [blind])
	var target := _enemy(AHEAD * 7.0 + RIGHT * 1.0)
	await physics_frames(3)
	var shape := _shape()
	var points: Array = shape.get("points", [])
	check_eq(shape.get("targets", []), [target] as Array[Node3D], "its target: the one in the cone ahead")
	check_near(float(shape.get("ring", 0.0)), LUNGE_SPLASH, "the landing's splash round its end", 0.01)
	var to_target := Enemy.flat(target.global_position)
	var landing: Vector3 = points[1] if points.size() == 2 else Vector3.INF
	check(landing.distance_to(to_target) < 1.2 and landing.length() < to_target.length(), "the line ends before the target's body: %s" % landing)
	await _fire()
	await seconds(0.5)
	check(Enemy.flat(_player.global_position).distance_to(landing) < 0.35, "he lands where the line ended: %s" % _player.global_position)
	check(_lost(target) >= 55.0, "and strikes the target the line led to (%.1f)" % _lost(target))
	await _unstage()
	_stage(&"lunge", true)
	await physics_frames(3)
	await _open()
	check_near(float(_shape().get("ring", 0.0)), LUNGE_SPLASH * AREA, "reflashed: the splash 2.5 m", 0.01)
	return true


## In a fixer's field the shape grey with «ПОМЕХИ», as the throw's circle.
func test_in_a_fixer_s_field_grey_with_its_word() -> bool:
	_stage(&"stun")
	await physics_frames(3)
	await _open()
	check(_strike.is_aiming() and not bool(_shape().get("jammed", true)), "control: aiming, white")
	var zone := FixerZone.make(_player.global_position)
	add_node(zone)
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.15)
	check(_controller.is_jammed(), "control: in the field")
	check(_strike.is_aiming() and bool(_shape().get("jammed", false)), "grey: the shot a misfire there")
	var word := _effects.get_node_or_null("%s/Jammed" % AIM_SHAPE.NODE_NAME) as Label3D
	check(word != null and word.visible and word.text == Strings.of(ModuleEffects.JAMMED_TEXT), "«ПОМЕХИ» by it")
	check((word.modulate if word != null else Color.RED).is_equal_approx(Palette.GREY), "the word grey")
	zone.cancel()
	return true


## The record: the aims counted as the throws' are; a shot out of an open aim `aimed`.
func test_the_record_counts_the_aim_and_marks_the_shot() -> bool:
	_stage(&"rail")
	var director := DirectorStub.new()
	add_node(director)
	var log := RunLog.new()
	add_node(log)
	log.setup(director, _controller, _player)
	director.enter()
	await physics_frames(3)
	await _open()
	await _fire()
	# The next chamber («Импульс Гарина» after a turn of the hammer): one press, no aim.
	await seconds(Tuning.f(&"drum/cooldown", 6.0) + 0.3)
	_controller.drum.hammer = 0
	check(_controller.can_act(), "control: charged again")
	_strike.press()
	await seconds(WINDUP_PASSED)
	var rooms: Array = log.snapshot().get("rooms", [])
	var room: Dictionary = rooms[rooms.size() - 1] if not rooms.is_empty() else {}
	var aims: Dictionary = room.get("aims", {})
	check_eq(int(aims.get("opened", 0)), 1, "the record: one aim opened")
	check_eq(int(aims.get("thrown", 0)), 1, "and closed by its shot")
	var shots: Array = room.get("shots", [])
	check_eq(shots.size(), 2, "control: two shots: %s" % [shots])
	if shots.size() == 2:
		check(String(shots[0].get("module", "")) == "rail" and bool(shots[0].get("aimed", false)), "the beam out of the aim: aimed")
		check(String(shots[1].get("module", "")) == "wave" and not bool(shots[1].get("aimed", true)), "the wave at once: not aimed")
	log.free()
	return true


## A bot presses the button every other tick while the strike is ready and the drum
## charged (tests/soak/soak_bot.gd's _fight): the aim opens and the next press fires -
## it never stays in the open aim.
func test_a_bot_s_presses_fire_it() -> bool:
	_stage(&"rail")
	await physics_frames(3)
	var held_most := 0
	var held := 0
	for frame in 40:
		var press := _strike.is_ready() and _controller.is_ready() and frame % 2 == 0
		if press and not Input.is_action_pressed(&"grab"):
			Input.action_press(&"grab")
		elif not press and Input.is_action_pressed(&"grab"):
			Input.action_release(&"grab")
		await physics_frames(1)
		held = held + 1 if _strike.is_aiming() else 0
		held_most = maxi(held_most, held)
	Input.action_release(&"grab")
	check_eq(_modules_fired(), [&"rail"] as Array[StringName], "the bot's presses fired the beam")
	check(not _strike.is_aiming(), "no aim left open")
	check(held_most > 0 and held_most <= 4, "the aim open %d ticks between its two presses" % held_most)
	return true


## engineering.md §7.3: the shape is measured and drawn anew every tick while the aim
## is open - with a room's dozen enemies it takes a small share of a frame.
func test_the_shape_s_tick_is_cheap() -> bool:
	for id: StringName in [&"lunge", &"coupling", &"stun", &"harpoon"]:
		_stage(id)
		for index in 12:
			_enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(-55.0 + 10.0 * index)) * (3.0 + 0.5 * index))
		await physics_frames(3)
		await _open()
		var node := _effects.get_node_or_null(AIM_SHAPE.NODE_NAME) as AIM_SHAPE
		check(node != null and node.is_shown(), "control: `%s`'s shape shown" % id)
		if node != null:
			var started := Time.get_ticks_usec()
			for tick in TICKS:
				node.advance()
			var each_ms := float(Time.get_ticks_usec() - started) / 1000.0 / TICKS
			check(each_ms < TICK_MOST_MS, "`%s`: the shape's tick %.3f ms (most %.1f)" % [id, each_ms, TICK_MOST_MS])
			print("aim shape tick `%s`: %.3f ms" % [id, each_ms])
		await _unstage()
	return true
