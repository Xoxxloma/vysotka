## Acceptance, task 51 point 8 (docs/tasks/51_playtest_task50.md; rules §8яд.2а), the author of 14
## December: «сейчас перки что имеют направленность стреляют просто по кнопке, что может быть неудобно /
## может мы сделаем так же как с синтезом? / при нажатии первый раз появляется вектор и при нажатии
## второй раз по текущему вектору стреляет перк / если действие конусом то появляется конус и тд и тп».
## In the real game (main.tscn, the drum's loop), by real presses:
## 1. the first RMB with the drum charged and a directed chamber under the hammer - «Гиперболоид»,
##    «Гарпун», «Стриж», «Помеха» (rules §8яф.4, task 55: «Таран-привод» and «Сцепка» are passive
##    trophies now, no shot and no aim) - opens the aim: no blow, no shot, the charge
##    kept, the hero walks; on the floor the shot's own shape (a strip for the beam and the hook, a cone
##    for «Помеха», a line for «Стриж»), white, turning with his aim;
## 2. the second RMB fires along the aim as it is then, with the strong strike's fist (the throws'
##    second press has no fist); the aim closes as its windup begins (the record's `thrown`), the shape
##    stays till the blow; the shot's record says `aimed`;
## 3. LMB, the dash and Q close the aim, the charge kept (Q at its own cost: its random shot);
## 4. at once, with no aim: a chamber with no direction («Импульс Гарина»), the shot on Q, the shot by
##    lot («Русская рулетка», «Пулемётная лента»); `strike/aim_directed` 0 - a directed one too;
## 5. the pad: the trigger opens the aim, the right stick turns the shape, the trigger again fires there.
## The numbers of the shapes: §8яу.32 («Гиперболоид» 18 x 1.2 m through the walls; «Гарпун» up to 14 m,
## 1 m wide, to the first wall). Read by the code's names: Strike (is_aiming), ModuleEffects' child
## «AimShape» (shape(): kind, aim, length, width), the room's record «aims», a shot's `aimed`.
extends "res://tests/qa/qa_fight51.gd"

const DIRECTED := {
	&"rail": &"strip", &"harpoon": &"strip", &"lunge": &"lines",
	&"stun": &"cone",
}
const RAIL_LENGTH := 18.0
const RAIL_WIDTH := 1.2
const RAIL_DAMAGE := 40.0
const HARPOON_REACH := 14.0
const HARPOON_WIDTH := 1.0


## The aim's shape on the floor now; {} with none.
func _shape() -> Dictionary:
	var node := effects.get_node_or_null(^"AimShape")
	return node.call(&"shape") if node != null and node.has_method(&"shape") else {}


func _shape_node() -> Node3D:
	return effects.get_node_or_null(^"AimShape") as Node3D


func _aims_of(how: String) -> int:
	return int((_room_record().get("aims", {}) as Dictionary).get(how, 0))


## The colours the shape is drawn with: its material's and its mesh's vertices' (ImmediateMesh).
func _shape_colors() -> Array[Color]:
	var colors: Array[Color] = []
	var node := _shape_node()
	if node == null:
		return colors
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] != null:
				for color: Color in arrays[Mesh.ARRAY_COLOR]:
					if not colors.has(color):
						colors.append(color)
	return colors


## 1-2 with the mouse: «Гиперболоид» under the hammer, charged - the first RMB opens the aim (the beam's
## strip 18 x 1.2 m along the cursor, white; no blow, nothing fired, the charge kept, he walks, the
## strip turns after the cursor); the second fires along the aim of that moment with the fist's blow.
func test_the_first_rmb_aims_the_second_strikes_and_fires_along_the_cursor() -> bool:
	await _setup(51801)
	var way := _open_way(7.0)
	check(way != Vector3.ZERO, "control: 7 m of open floor from the centre")
	if _strike == null or way == Vector3.ZERO:
		await finish()
		return true
	var side := way.cross(Vector3.UP).normalized()
	var by_him := await _enemy(&"creep", _centre + way * 1.6)
	var down_the_line := await _enemy(&"creep", _centre + way * 6.0)
	var aside := await _enemy(&"creep", _centre + side * 5.0)
	drum.install(1, &"rail")
	await physics_frames(2)
	check(await _to(&"rail"), "control: «Гиперболоид» under the hammer, charged")
	place_player(_centre)
	player.clear_aim_override()
	await _mouse_over(_centre + side * 5.0)
	check(_shape().is_empty() and not _strike.is_aiming(), "task 51.8 under the hammer, charged: no shape, no aim yet")
	var shots := fired.size()
	var from := enemy_hits.size()
	await tap(&"grab")
	await physics_frames(2)
	check(_strike.is_aiming(), "task 51.8 the first RMB: the aim open")
	await _mouse_over(_centre + side * 5.0)
	var shape := _shape()
	check_eq(StringName(shape.get("kind", &"")), &"strip", "task 51.8 the beam's shape on the floor: a strip")
	check_near(float(shape.get("length", 0.0)), RAIL_LENGTH, "task 51.8 / §8яу.32 the strip the beam's own length: 18 m (through the walls)", 0.05)
	check_near(float(shape.get("width", 0.0)), RAIL_WIDTH, "task 51.8 / §8яу.32 and its width: 1.2 m", 0.02)
	check((shape.get("aim", Vector3.ZERO) as Vector3).dot(side) > 0.97, "task 51.8 along the cursor: %s against %s" % [shape.get("aim"), side])
	check(not effects.is_marker_shown(), "task 51.8 no throw's circle with it")
	var colors := _shape_colors()
	check(not colors.is_empty(), "control: the shape's colours read")
	for color in colors:
		check(color.s < 0.15, "task 51.8 the shape white (over a dark stroke), no signal colour: %s" % color)
	check(colors.any(func(c: Color) -> bool: return c.v > 0.8), "task 51.8 the shape white: %s" % [colors])
	await game_seconds(0.5)
	check(enemy_hits.size() == from, "task 51.8 the first press: no blow, nobody hurt")
	check_eq(fired.size(), shots, "task 51.8 the first press: nothing fired")
	check(drum.is_ready(), "task 51.8 the charge kept")
	# He walks with the aim open.
	var stood := player.global_position
	hold(move_action(-way))
	await game_seconds(0.4)
	release(move_action(-way))
	await physics_frames(2)
	check(flat_distance(stood, player.global_position) > 0.8, "task 51.8 the hero walks while aiming: %.2f m" % flat_distance(stood, player.global_position))
	check(_strike.is_aiming(), "task 51.8 the aim still open after the walk")
	# The cursor turns to the two on the line: the shape after it; the second press fires there.
	place_player(_centre)
	await physics_frames(2)
	await _mouse_over(_centre + way * 6.0)
	await _mouse_over(_centre + way * 6.0)
	check((_shape().get("aim", Vector3.ZERO) as Vector3).dot(way) > 0.97, "task 51.8 the shape turns after the cursor: %s against %s" % [_shape().get("aim"), way])
	await tap(&"grab")
	await physics_frames(1)
	check(not _strike.is_aiming(), "task 51.8 the second RMB: the aim closed as the windup begins")
	check_eq(fired.size(), shots, "task 51.8 the shot comes with the blow, not before it")
	check(not _shape().is_empty(), "task 51.8 the shape stays through the windup")
	await game_seconds(STRIKE_OUT)
	var beams := _shots_of(&"rail", shots)
	check_eq(beams.size(), 1, "task 51.8 the second RMB: «Гиперболоид» fired: %s" % [fired.slice(shots)])
	check_eq(_strike_hits(by_him, from).size(), 1, "task 51.8 with the strong strike's fist on the one by him")
	# §8яш.1 (task 64.10): the strong strike flies the one by him down the line into this one - a body's
	# blow of its own (tags bump / bumped, 30 + the m/s over 6); the beam's hits apart.
	var beam_hits := hits_on(down_the_line, from).filter(func(h: Dictionary) -> bool: return h["tag"] != &"bump" and h["tag"] != &"bumped")
	check(beam_hits.size() == 1 and is_equal_approx(float(beam_hits[0]["amount"]), RAIL_DAMAGE), "§8яу.32 the beam's 40 to the one 6 m down the aim: %s" % [beam_hits.map(func(h: Dictionary) -> float: return h["amount"])])
	check(hits_on(aside, from).is_empty(), "task 51.8 by the aim of the second press: the one where the aim was first untouched")
	check(_shape().is_empty(), "task 51.8 the shape gone with the shot")
	check_eq(_aims_of("opened"), 1, "task 51.8 the record: an aim opened")
	check_eq(_aims_of("thrown"), 1, "task 51.8 the record: closed by its shot (`thrown`)")
	var record_shots: Array = _room_record().get("shots", [])
	var last: Dictionary = record_shots[-1] if not record_shots.is_empty() else {}
	check(String(last.get("module", "")) == "rail" and bool(last.get("aimed", false)), "task 51.8 the record: the shot `aimed`: %s" % [last])
	await finish()
	return true


## 1, 3: each of the directed chambers - the first RMB opens the aim with the shot's own kind of
## shape, nothing fired; LMB (and for the first the dash) closes it, the charge kept. «Гарпун»: its
## strip 1 m wide, no longer than 14 m, ending at the first wall on its way.
func test_each_directed_chamber_aims_with_its_own_shape() -> bool:
	await _setup(51802)
	var way := _open_way(5.0)
	if _strike == null or way == Vector3.ZERO:
		check(false, "control: the strike and 5 m of open floor")
		await finish()
		return true
	# The keeper of the fight behind him, out of every shape's way.
	var _keeper := await _enemy(&"creep", _centre - way * 3.0)
	var first := true
	for id: StringName in DIRECTED:
		check(await _put(1, id), "control: «%s» in chamber 1" % id)
		check(await _to(id), "control: «%s» under the hammer, charged" % id)
		place_player(_centre)
		aim(way)
		await physics_frames(2)
		var shots := fired.size()
		await tap(&"grab")
		await physics_frames(2)
		check(_strike.is_aiming(), "task 51.8 `%s`: the first RMB opens the aim" % id)
		var shape := _shape()
		check_eq(StringName(shape.get("kind", &"")), DIRECTED[id], "task 51.8 `%s`: its own shape" % id)
		check_eq(StringName(shape.get("module", &"")), id, "task 51.8 `%s`: the shape of the chamber under the hammer" % id)
		check((shape.get("aim", Vector3.ZERO) as Vector3).dot(way) > 0.97, "task 51.8 `%s`: along his aim" % id)
		if id == &"harpoon":
			check_near(float(shape.get("width", 0.0)), HARPOON_WIDTH, "§8яу.32 the hook's strip 1 m wide", 0.02)
			var length := float(shape.get("length", 0.0))
			check(length > 1.0 and length <= HARPOON_REACH + 0.01, "§8яу.32 the hook's strip no longer than its 14 m: %.2f" % length)
			var space := player.get_world_3d().direct_space_state
			var query := PhysicsRayQueryParameters3D.create(_centre + Vector3.UP * 0.6, _centre + way * HARPOON_REACH + Vector3.UP * 0.6, Layers.WORLD)
			query.exclude = [player.get_rid()]
			var wall := space.intersect_ray(query)
			if not wall.is_empty():
				var to_wall := flat_distance(wall["position"], _centre)
				check(absf(length - to_wall) <= 0.6, "task 51.8 the hook's strip ends at the first wall: %.2f m, the wall %.2f m off" % [length, to_wall])
		await game_seconds(0.3)
		check_eq(fired.size(), shots, "task 51.8 `%s`: nothing fired by the first press" % id)
		var closes: Array = [[&"punch", "lmb"], [&"dash", "dash"]] if first else [[&"punch", "lmb"]]
		for row: Array in closes:
			if not _strike.is_aiming():
				await _charge()
				await tap(&"grab")
				await physics_frames(2)
				check(_strike.is_aiming(), "control: `%s`: the aim open again before %s" % [id, row[1]])
			var closed := _aims_of(row[1])
			await tap(row[0])
			await game_seconds(0.5)
			check(not _strike.is_aiming() and _shape().is_empty(), "task 51.8 `%s`: %s closes the aim, the shape gone" % [id, row[1]])
			check(drum.is_ready(), "task 51.8 `%s`: %s - the charge kept" % [id, row[1]])
			check_eq(fired.size(), shots, "task 51.8 `%s`: %s - nothing fired" % [id, row[1]])
			check_eq(_aims_of(row[1]) - closed, 1, "task 51.8 the record: closed by %s" % row[1])
			place_player(_centre)
			aim(way)
			await game_seconds(0.5)
		first = false
	await finish()
	return true


## 3-4: Q with the aim open closes it and fires at once (its random shot, no fist, at Q's cost); Q with
## no aim open fires a directed chamber at once; a chamber with no direction («Импульс Гарина») fires
## by one RMB; `strike/aim_directed` 0 - a directed one fires by one RMB, as in build task-50.
func test_q_the_wave_and_the_knob_fire_at_once() -> bool:
	await _setup(51803)
	var way := _open_way(5.0)
	if _strike == null or way == Vector3.ZERO:
		check(false, "control: the strike and 5 m of open floor")
		await finish()
		return true
	var target := await _enemy(&"creep", _centre + way * 4.0)
	# «Импульс Гарина» under the hammer (the loop's own chamber 0): one press.
	check(await _to(&"wave"), "control: «Импульс Гарина» under the hammer, charged")
	aim(way)
	await physics_frames(2)
	var shots := fired.size()
	await tap(&"grab")
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "task 51.8 a chamber with no direction: no aim, no shape")
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(&"wave", shots).size(), 1, "task 51.8 «Импульс Гарина» fired by the one press: %s" % [fired.slice(shots)])
	check_eq(_aims_of("opened"), 0, "task 51.8 the record: no aim counted")
	# Only directed chambers in the drum: «Гиперболоид» in the wave's place.
	check(await _put(0, &"rail"), "control: «Гиперболоид» in the wave's chamber")
	check(await _to(&"rail"), "control: «Гиперболоид» under the hammer, charged")
	place_player(_centre)
	aim(way)
	target.global_position = _centre + way * 4.0
	target.clear_knockback()
	await physics_frames(2)
	# Q, no aim open: its shot at once.
	shots = fired.size()
	var from := enemy_hits.size()
	await tap(&"drum_click")
	await game_seconds(0.3)
	check(not _strike.is_aiming(), "§8яу.13 Q opens no aim")
	check_eq(_shots_of(&"rail", shots).size(), 1, "§8яу.13 / task 51.8 Q fires the directed chamber at once: %s" % [fired.slice(shots)])
	check(hits_on(target, from).size() == 1 and _strike_hits(target, from).is_empty(), "§8яу.12 Q's shot along the aim, no fist: %s" % [hits_on(target, from).map(func(h: Dictionary) -> float: return h["amount"])])
	check_eq(_aims_of("opened"), 0, "task 51.8 the record: Q's shot no aim")
	# The aim open, then Q: closed, Q's shot.
	await game_seconds(0.5)
	check(await _to(&"rail"), "control: charged again")
	await tap(&"grab")
	await physics_frames(2)
	check(_strike.is_aiming(), "control: the aim open before Q")
	shots = fired.size()
	await tap(&"drum_click")
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "task 51.8 Q closes the aim, the shape gone")
	check_eq(_shots_of(&"rail", shots).size(), 1, "task 51.8 and fires what Q fires")
	check(not drum.is_ready(), "task 51.8 at Q's own cost: the charge spent")
	await game_seconds(0.5)
	check_eq(_aims_of("q"), 1, "task 51.8 the record: closed by Q")
	check_near(Tuning.default_of(&"strike/aim_directed"), 1.0, "task 51.8 `strike/aim_directed` 1 by default")
	# The knob 0: one press fires.
	knob(&"strike/aim_directed", 0.0)
	check(await _to(&"rail"), "control: charged again")
	place_player(_centre)
	aim(way)
	target.global_position = _centre + way * 4.0
	target.clear_knockback()
	await physics_frames(2)
	shots = fired.size()
	var opened := _aims_of("opened")
	await tap(&"grab")
	await physics_frames(2)
	check(not _strike.is_aiming() and _shape().is_empty(), "task 51.8 `strike/aim_directed` 0: no aim")
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(&"rail", shots).size(), 1, "task 51.8 `strike/aim_directed` 0: one press fires it")
	check_eq(_aims_of("opened"), opened, "task 51.8 `strike/aim_directed` 0: no aim counted")
	unknob(&"strike/aim_directed")
	await finish()
	return true


## 4: a shot by lot - the chamber is not known, the shape would lie: under «Русская рулетка» (the
## decree) and under «Пулемётная лента» (the shooter's rung) a directed chamber fires by one RMB, with
## the fist, no aim opened.
func test_by_lot_a_directed_chamber_fires_at_once() -> bool:
	for lot: String in ["roulette", "belt"]:
		await _setup(51804 if lot == "roulette" else 51805)
		var way := _open_way(5.0)
		if _strike == null or way == Vector3.ZERO:
			check(false, "control: the strike and 5 m of open floor")
			await finish()
			continue
		var target := await _enemy(&"creep", _centre + way * 1.6)
		# Every loaded chamber a directed one: whatever the lot draws aims by the rule without it.
		check(await _put(0, &"rail") and await _put(1, &"harpoon"), "control: the two directed chambers loaded, no other")
		if lot == "roulette":
			var decree: Object = director.call(&"start_decree", &"roulette")
			check(decree != null, "control: «Русская рулетка» on in the room")
		else:
			Upgrades.apply({&"belt": 1})
		await game_seconds(0.5)
		check(drum.is_drawn(), "control: %s - the shot's chamber drawn by lot" % lot)
		await _charge()
		place_player(_centre)
		aim(way)
		target.global_position = _centre + way * 1.6
		target.clear_knockback()
		await physics_frames(2)
		var shots := fired.size()
		var from := enemy_hits.size()
		await tap(&"grab")
		await physics_frames(2)
		check(not _strike.is_aiming() and _shape().is_empty(), "task 51.8 %s: by lot no aim, no shape" % lot)
		await game_seconds(STRIKE_OUT)
		var out := _shots_of(&"rail", shots).size() + _shots_of(&"harpoon", shots).size()
		check_eq(out, 1, "task 51.8 %s: the directed chamber fired by the one press: %s" % [lot, fired.slice(shots)])
		check_eq(_strike_hits(target, from).size(), 1, "task 51.8 %s: with the fist's blow" % lot)
		check_eq(_aims_of("opened"), 0, "task 51.8 %s: the record - no aim" % lot)
		Upgrades.clear()
		await finish()
	return true


## 5 the pad: the right trigger opens the aim of «Гиперболоид», the right stick turns its strip to the
## stick's side, the trigger again fires there (the one on that side takes the beam's 40).
func test_the_pad_s_stick_turns_the_shape_the_trigger_fires_there() -> bool:
	await _setup(51806)
	var way := _open_way(6.0)
	if _strike == null or way == Vector3.ZERO:
		check(false, "control: the strike and 6 m of open floor")
		await finish()
		return true
	var side := way.cross(Vector3.UP).normalized()
	var on_the_side := await _enemy(&"creep", _centre + side * 5.0)
	var on_the_way := await _enemy(&"creep", _centre + way * 5.0)
	drum.install(1, &"rail")
	await physics_frames(2)
	check(await _to(&"rail"), "control: «Гиперболоид» under the hammer, charged")
	place_player(_centre)
	player.clear_aim_override()
	await physics_frames(2)
	var shots := fired.size()
	_pad(PAD_TRIGGER, true)
	await physics_frames(2)
	_pad(PAD_TRIGGER, false)
	await physics_frames(2)
	check(bool(player.call(&"is_gamepad_mode")), "control: the pad's mode")
	check(_strike.is_aiming(), "task 51.8 the pad's trigger: the aim open")
	check_eq(fired.size(), shots, "task 51.8 the pad's first press: nothing fired")
	for stick: Vector3 in [way, side]:
		_pad(["axis", JOY_AXIS_RIGHT_X, stick.x], true)
		_pad(["axis", JOY_AXIS_RIGHT_Y, stick.z], true)
		await physics_frames(4)
		var shape := _shape()
		check_eq(StringName(shape.get("kind", &"")), &"strip", "task 51.8 the pad: the beam's strip shown")
		check((shape.get("aim", Vector3.ZERO) as Vector3).dot(stick) > 0.95, "task 51.8 the right stick turns the shape to %s: it points %s" % [stick, shape.get("aim")])
	var from := enemy_hits.size()
	_pad(PAD_TRIGGER, true)
	await physics_frames(2)
	_pad(PAD_TRIGGER, false)
	await game_seconds(STRIKE_OUT)
	for axis: JoyAxis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_pad(["axis", axis, 0.0], false)
	check(not _strike.is_aiming(), "task 51.8 the trigger again: the aim closed")
	check_eq(_shots_of(&"rail", shots).size(), 1, "task 51.8 the trigger again: «Гиперболоид» fired: %s" % [fired.slice(shots)])
	var took := hits_on(on_the_side, from).filter(func(h: Dictionary) -> bool: return is_equal_approx(float(h["amount"]), RAIL_DAMAGE))
	check_eq(took.size(), 1, "task 51.8 fired where the stick turned the shape: the one on that side takes the beam's 40")
	check(hits_on(on_the_way, from).is_empty(), "task 51.8 the one where the stick pointed first untouched")
	keyboard_device()
	await finish()
	return true
