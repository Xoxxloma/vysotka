## Acceptance, the author's task 25 §2 (tasks/25_bugs.md) with rules 8ya-d.2, the critic's 8ya-d.5b
## and 8ya-d.5v (game-developer's 52c9c2f): the aim chambers («Синтез», «Керогаз»), in the real game
## (main.tscn, the drum's loop, preset 7), by real presses:
## 1. a throw chamber under the hammer, charged - no circle, no aim (the bug: the circle at once);
## 2. the first RMB (charged) - the aim: a circle under the cursor, following it; no blow; the hero
##    walks; the charge kept;
## 3. the second RMB - the throw at the point: the chamber fired, the throw lands there, no fist
##    (8ya-d.2: the throw alone; 5a: the hero's clip synth_throw); «Синтез» from the throw: the
##    blast's 5 m circle on the floor and its timer ring, gone at the blast;
## 4. LMB, the dash cancel it - the charge kept; Q (5b, de63b62) closes it and does what Q does, at
##    Q's own cost - since §8яу.12-13 (task 50) its random shot (an aim chamber drawn goes at the
##    cursor at once);
## 5. not charged - RMB is the plain uncharged strong strike, no aim;
## 6. the pad: the trigger aims, the right stick leads the circle, the trigger again throws;
## the circle thin white (8ya-d.5v); the room's record counts the aims and their ends (5b).
## The fixer's grey «ПОМЕХИ» circle (5b) is game-developer's test_aim25 (a tier-2 field).
## The code by name: Strike (WeaponMount/Strike: is_aiming), ModuleEffects (is_marker_shown,
## marker_point, is_marker_jammed, «ThrowMarker», «SynthTimer»: circle_radius, share), the room's
## record «aims».
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}
## Rules 8ya-b.2 (task 23): «Синтез»'s blast 5 m; 8ya-b.6: a throw reaches 10 m.
const SYNTH_RADIUS := 5.0
const THROW_REACH := 10.0
## The uncharged strong strike's blow (rules 8c.1).
const STRIKE_DAMAGE := 12.0
const PAD_TRIGGER := ["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0]

var _centre := Vector3.ZERO
var _strike: Strike


func _setup(run_seed: int) -> void:
	await start_main(run_seed, LOOP)
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [4.0, 3.0, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	_strike = player.get_node_or_null(^"WeaponMount/Strike") as Strike
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (floor22's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


## The direction of `length` m of open floor from the centre (chambers23's), or ZERO.
func _open_way(length: float) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	for degrees in range(0, 360, 15):
		var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(degrees)))
		var to := _centre + way * length
		var query := PhysicsRayQueryParameters3D.create(_centre + Vector3.UP * 0.6, to + Vector3.UP * 0.6, Layers.WORLD)
		query.exclude = [player.get_rid()]
		if space.intersect_ray(query).is_empty() and arena.layout.is_free(Vector2(arena.to_local(to).x, arena.to_local(to).z), 0.6):
			return way
	return Vector3.ZERO


## A creep standing (no chase) at `at`, so the fight is on.
func _a_creep(at: Vector3) -> Enemy:
	var creep := spawn(&"creep", at)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = at
	creep.clear_knockback()
	await physics_frames(1)
	return creep


## The mouse over `target` (test_qa_controls' way): the hero's aim point under it.
func _mouse_over(target: Vector3) -> void:
	var camera := main.get_viewport().get_camera_3d()
	var at := tree.root.get_final_transform() * camera.unproject_position(target)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await physics_frames(2)


## A pad's control (test_qa_controls' events): ["axis", axis, value] or ["button", index].
func _pad(spec: Array, pressed: bool) -> void:
	var event: InputEvent
	if spec[0] == "button":
		var button := InputEventJoypadButton.new()
		button.button_index = spec[1]
		button.pressed = pressed
		button.pressure = 1.0 if pressed else 0.0
		event = button
	else:
		var motion := InputEventJoypadMotion.new()
		motion.axis = spec[1]
		motion.axis_value = float(spec[2]) if pressed else 0.0
		event = motion
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Charged (the drum's pause waited out).
func _charge() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)


## The hammer put on `id`'s chamber, charged (Q draws at random since §8яу.12: it no longer steps);
## the throw chamber under the hammer charged is checked for no circle and no aim (§2.1).
func _to(id: StringName) -> bool:
	for chamber in drum.drum.chamber_count():
		if drum.drum.module_at(chamber) == id:
			drum.drum.hammer = chamber
			await _charge()
			check(not effects.is_marker_shown(), "§2.1 «%s» under the hammer, charged: no circle yet" % id)
			check(_strike == null or not _strike.is_aiming(), "§2.1 «%s» under the hammer: no aim yet" % id)
			return drum.drum.module_at(drum.drum.shot_chamber(true)) == id
	return false


## The shots of `id` fired so far (the module's outcome: Q's turn reports the chamber it left).
func _thrown(id: StringName) -> int:
	return fired.filter(func(f: Dictionary) -> bool: return StringName(f.get("outcome", &"")) == Drum.OUT_MODULE and StringName(f.get("module", &"")) == id).size()


## The room's record (test_qa_augments'): the room the hero is in.
func _room_record() -> Dictionary:
	var rooms: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
	return rooms[-1] if not rooms.is_empty() else {}


func _aims_of(record: Dictionary, how: String) -> int:
	return int((record.get("aims", {}) as Dictionary).get(how, 0))


func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The materials' colours of the circle (StandardMaterial3D's albedo; a shader's colour uniforms).
func _marker_colors() -> Array[Color]:
	var colors: Array[Color] = []
	var marker := effects.find_child("ThrowMarker", true, false)
	if marker == null:
		return colors
	var meshes: Array = marker.find_children("*", "MeshInstance3D", true, false)
	if marker is MeshInstance3D:
		meshes.append(marker)
	for mesh: MeshInstance3D in meshes:
		var materials: Array[Material] = [mesh.material_override]
		if mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				materials.append(mesh.get_active_material(surface))
		for material in materials:
			if material is StandardMaterial3D:
				colors.append((material as StandardMaterial3D).albedo_color)
			elif material is ShaderMaterial:
				for uniform: Dictionary in (material as ShaderMaterial).shader.get_shader_uniform_list():
					var value: Variant = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
					if value is Color:
						colors.append(value)
	return colors


## §2.1-3 with the mouse: «Синтез» (and «Керогаз» passed on the way) under the hammer - no circle;
## the first RMB - the aim, the circle under the mouse, following it, white, no blow, the charge
## kept, the hero walks; the second RMB - «Синтез» thrown where the mouse is, no fist, the throw's
## clip, its 5 m circle and its timer from the throw, gone at the blast; the record: opened, thrown.
func test_the_first_rmb_aims_the_second_throws_at_the_mouse() -> bool:
	await _setup(25201)
	check(_strike != null, "control: the strong strike on the hero")
	var way := _open_way(7.0)
	check(way != Vector3.ZERO, "control: 7 m of open floor from the centre")
	if _strike == null or way == Vector3.ZERO:
		await finish()
		return true
	var side := way.cross(Vector3.UP).normalized()
	var creep := await _a_creep(_centre + way * 1.6)
	drum.install(1, &"arson")
	drum.install(2, &"heartburst")
	await physics_frames(2)
	check(await _to(&"heartburst"), "control: «Синтез» under the hammer")
	place_player(_centre)
	player.clear_aim_override()
	creep.global_position = _centre + way * 1.6
	creep.clear_knockback()
	var target := _centre + way * 5.0
	await _mouse_over(target)
	await physics_frames(2)
	check(not effects.is_marker_shown(), "§2.1 under the hammer, charged: no circle")
	var shots := fired.size()
	var from := enemy_hits.size()
	await tap(&"grab")
	await physics_frames(2)
	check(_strike.is_aiming(), "§2.2 the first RMB: the aim open")
	check(effects.is_marker_shown(), "§2.2 the circle shown")
	# The cursor put over the target again with the camera as it stands now (it eases after the hero).
	await _mouse_over(target)
	check(flat_distance(effects.marker_point(), target) <= 0.5, "§2.2 the circle under the cursor: %.2f m off" % flat_distance(effects.marker_point(), target))
	check(not effects.is_marker_jammed(), "§8яд.5в out of a fixer's field: not the grey «ПОМЕХИ»")
	var colors := _marker_colors()
	check(not colors.is_empty(), "control: the circle's colours read")
	for color in colors:
		check(color.s < 0.15 and color.v > 0.6, "§8яд.5в the circle white: %s" % color)
	await game_seconds(0.5)
	check(hits_on(creep, from).is_empty(), "§2.2 no blow: the creep in front untouched")
	check_eq(fired.size(), shots, "§2.2 nothing fired")
	check(drum.is_ready(), "§2.2 the charge kept")
	# The circle follows the cursor.
	var aside := _centre + way * 4.0 + side * 2.0
	await _mouse_over(aside)
	check(flat_distance(effects.marker_point(), aside) <= 0.5, "§2.2 the circle follows the cursor: %.2f m off" % flat_distance(effects.marker_point(), aside))
	# He walks while aiming.
	var stood := player.global_position
	hold(&"move_down")
	await game_seconds(0.5)
	release(&"move_down")
	await physics_frames(2)
	check(flat_distance(stood, player.global_position) > 0.8, "§2.2 the hero walks while aiming: %.2f m" % flat_distance(stood, player.global_position))
	check(_strike.is_aiming(), "§2.2 the aim still open after the walk")
	# The second RMB: the throw where the cursor is.
	await _mouse_over(target)
	check(flat_distance(effects.marker_point(), target) <= 0.5, "control: the circle at the target again")
	var landed := [Vector3.INF, -1.0]
	effects.throw_landed.connect(func(_kind: StringName, at: Vector3) -> void:
		landed[0] = at
		landed[1] = clock.now, CONNECT_ONE_SHOT)
	from = enemy_hits.size()
	var look := _look()
	var clips: Array[String] = []
	await tap(&"grab")
	var until := clock.now + 1.2
	while clock.now < until and landed[1] < 0.0:
		if look != null:
			# The base clip and the action played over it (a blow's, a cast's: play_action).
			for clip: String in [look.current_animation(), String(look.call(&"current_action")) if look.has_method(&"current_action") else ""]:
				if not clip.is_empty() and not clips.has(clip):
					clips.append(clip)
		await physics_frames(1)
	check(not _strike.is_aiming(), "§2.3 the second RMB: the aim closed")
	check(fired.size() == shots + 1 and StringName(fired[-1].get("module", &"")) == &"heartburst", "§2.3 «Синтез» fired: %s" % [fired.slice(shots)])
	check(landed[1] > 0.0 and flat_distance(landed[0], target) <= 0.5, "§2.3 thrown where the cursor is: %s against %s" % [landed[0], target])
	check(hits_on(creep, from).filter(func(h: Dictionary) -> bool: return h["kind"] != HitInfo.KIND_DRUM).is_empty(), "§8яд.2 the throw alone, no fist on the creep in front")
	check(clips.any(func(c: String) -> bool: return c.contains("synth_throw") or c.contains("cast_heartburst")), "§8яд.5а the hero's clip the throw (synth_throw): %s" % [clips])
	# «Синтез» from the throw: its point and its time seen.
	var timer := effects.find_child("SynthTimer", true, false)
	check(timer != null, "§2 «Синтез»: its timer from the throw")
	if timer != null:
		check_near(float(timer.call(&"circle_radius")), SYNTH_RADIUS, "§2 its blast's circle on the floor: 5 m", 0.05)
		var circle := timer.find_child("BlastCircle", true, false) as Node3D
		check(circle != null and flat_distance(circle.global_position, target) <= 0.6, "§2 the circle where the core fell: %s" % [circle.global_position if circle != null else "none"])
		var share := float(timer.call(&"share"))
		await game_seconds(0.5)
		check(is_instance_valid(timer) and float(timer.call(&"share")) < share, "§2 the timer runs down")
		await game_seconds(2.0)
		check(not is_instance_valid(timer) or timer.is_queued_for_deletion(), "§2 the timer gone at the blast")
	var record := _room_record()
	check_eq(_aims_of(record, "opened"), 1, "§8яд.5б the record: an aim opened")
	check_eq(_aims_of(record, "thrown"), 1, "§8яд.5б the record: thrown")
	await finish()
	return true


## §2.4 with 8ya-d.5b: LMB and the dash close the aim, the charge kept; Q closes it and turns the
## chamber at Q's own cost (de63b62: no free turn); §2.5 not charged: RMB the plain uncharged
## strong strike, no aim; the record counts them.
func test_lmb_dash_and_q_cancel_the_charge_kept_uncharged_a_strike() -> bool:
	await _setup(25202)
	if _strike == null:
		check(false, "control: the strong strike on the hero")
		await finish()
		return true
	var creep := await _a_creep(_centre + Vector3(1.6, 0.0, 0.0))
	drum.install(1, &"arson")
	await physics_frames(2)
	check(await _to(&"arson"), "control: «Керогаз» under the hammer")
	for row: Array in [[&"punch", "lmb"], [&"dash", "dash"]]:
		await _charge()
		place_player(_centre)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		check_eq(drum.drum.module_at(drum.drum.shot_chamber(true)), &"arson", "control: «Керогаз» under the hammer before %s" % row[1])
		var shots := _thrown(&"arson")
		await tap(&"grab")
		await physics_frames(2)
		check(_strike.is_aiming(), "control: the aim open before %s" % row[1])
		await tap(row[0])
		await game_seconds(0.5)
		check(not _strike.is_aiming(), "§2.4 %s closes the aim" % row[1])
		check(not effects.is_marker_shown(), "§2.4 the circle gone after %s" % row[1])
		check(drum.is_ready(), "§2.4, §8яд.5б %s: the charge kept" % row[1])
		check_eq(_thrown(&"arson"), shots, "§2.4 %s: «Керогаз» not thrown" % row[1])
		check_eq(_aims_of(_room_record(), row[1]), 1, "§8яд.5б the record: closed by %s" % row[1])
		await game_seconds(0.8)
	# §8яд.5б (de63b62) with §8яу.12-13: Q with the aim open closes it and does what Q does - its
	# random shot among the loaded (the wave, «Керогаз»), at the charge's cost (no free turn); «Керогаз»
	# drawn goes at once, at the cursor.
	check(await _to(&"arson"), "control: «Керогаз» under the hammer again")
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var thrown := _thrown(&"arson")
	await tap(&"grab")
	await physics_frames(2)
	check(_strike.is_aiming(), "control: the aim open before Q")
	var shots := fired.size()
	await tap(&"drum_click")
	await physics_frames(2)
	check(not _strike.is_aiming(), "§8яд.5б Q closes the aim")
	check(not effects.is_marker_shown(), "§8яд.5б the circle gone after Q")
	check_eq(fired.size() - shots, 1, "§8яу.12 Q fires a loaded chamber")
	var drawn: StringName = StringName(fired[shots].get("module", &"")) if fired.size() > shots else &""
	if fired.size() > shots:
		check_eq(fired[shots].get("via"), &"q", "§8яу.33 the shot's record says Q")
		check(drawn == &"wave" or drawn == &"arson", "§8яу.12 the drawn one is a loaded chamber: %s" % drawn)
	check_eq(_thrown(&"arson") - thrown, 1 if drawn == &"arson" else 0, "§8яу.13 «Керогаз» goes only when Q drew it (drew %s)" % drawn)
	check(not drum.is_ready() and float(drum.cooldown_total()) > 0.0, "§8яд.5б at Q's own cost - the charge spent, no free turn")
	await game_seconds(0.5)
	check_eq(_aims_of(_room_record(), "q"), 1, "§8яд.5б the record: closed by q: %s (drew %s)" % [_room_record().get("aims"), drawn])
	if drawn == &"arson":
		# Its fire (3 s, rules 3a) out before the plain strike's blow is counted.
		await game_seconds(3.0)
	# Not charged, «Керогаз» under the hammer: the plain strike.
	check(await _to(&"arson"), "control: «Керогаз» under the hammer again")
	drum.call(&"_start_cooldown", 60.0)
	await physics_frames(2)
	check(not drum.is_ready(), "control: the drum recharging")
	creep.global_position = _centre + Vector3(1.6, 0.0, 0.0)
	creep.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await game_seconds(1.3)
	var from := enemy_hits.size()
	await tap(&"grab")
	await physics_frames(2)
	check(not _strike.is_aiming(), "§2.5 not charged: no aim")
	await game_seconds(0.8)
	var blows := hits_on(creep, from)
	check(blows.size() == 1 and is_equal_approx(float(blows[0]["amount"]), STRIKE_DAMAGE), "§2.5 the uncharged strong strike's blow (12): %s" % [blows.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	return true


## §2.6 the pad: the right trigger opens the aim, the right stick leads the circle (to the stick's
## side), the trigger again throws there.
func test_the_pad_trigger_aims_the_stick_leads_the_trigger_throws() -> bool:
	await _setup(25203)
	if _strike == null:
		check(false, "control: the strong strike on the hero")
		await finish()
		return true
	var way := _open_way(6.0)
	check(way != Vector3.ZERO, "control: 6 m of open floor from the centre")
	var side := way.cross(Vector3.UP).normalized()
	# The creep behind him, out of the stick's way (the pad's throw goes to enemies in its cone).
	var _bag := await _a_creep(_centre - way * 3.0)
	drum.install(1, &"heartburst")
	await physics_frames(2)
	check(await _to(&"heartburst"), "control: «Синтез» under the hammer")
	place_player(_centre)
	player.clear_aim_override()
	await physics_frames(2)
	_pad(PAD_TRIGGER, true)
	await physics_frames(2)
	_pad(PAD_TRIGGER, false)
	await physics_frames(2)
	check(bool(player.call(&"is_gamepad_mode")), "control: the pad's mode")
	check(_strike.is_aiming(), "§2.6 the trigger: the aim open")
	var points: Array[Vector3] = []
	for stick: Vector3 in [way, side]:
		_pad(["axis", JOY_AXIS_RIGHT_X, stick.x], true)
		_pad(["axis", JOY_AXIS_RIGHT_Y, stick.z], true)
		await physics_frames(4)
		var to := effects.marker_point() - player.global_position
		to.y = 0.0
		check(effects.is_marker_shown() and to.length() > 1.0 and to.normalized().dot(stick) > 0.9, "§2.6 the right stick leads the circle %s: it is %s off him" % [stick, to])
		points.append(effects.marker_point())
	var landed := [Vector3.INF]
	effects.throw_landed.connect(func(_kind: StringName, at: Vector3) -> void: landed[0] = at, CONNECT_ONE_SHOT)
	var shots := fired.size()
	_pad(PAD_TRIGGER, true)
	await physics_frames(2)
	_pad(PAD_TRIGGER, false)
	for axis: JoyAxis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_pad(["axis", axis, 0.0], false)
	await game_seconds(1.2)
	check(not _strike.is_aiming(), "§2.6 the trigger again: the aim closed")
	check(fired.size() == shots + 1 and StringName(fired[-1].get("module", &"")) == &"heartburst", "§2.6 «Синтез» thrown: %s" % [fired.slice(shots)])
	check(landed[0].is_finite() and flat_distance(landed[0], points[-1]) <= 0.6, "§2.6 where the stick led the circle: %s against %s" % [landed[0], points[-1]])
	keyboard_device()
	await finish()
	return true
