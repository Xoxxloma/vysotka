## Acceptance, autonomous run 2 (docs/tasks/autonomous-2.md, A2; rules design.md §8ящ), carried into the game's
## rule by task 65 (`[АВТОР]` 16.12: «удар точно должен быть отдельно»; game-developer: no `strike/mode` any more,
## the probe's mode 1 is the rule): in the real game (main.tscn, the drum's loop, preset 7), by real presses -
## where the developers' test (test_strike_split65) does not look: the shot on F beside the other buttons.
## §8ящ: «ПКМ — только сильный удар, барабан не спрашивается, выстрела нет никогда… Выстрел каморой под курком —
## F: сразу, без замаха и без удара… Q — случайная камора, как §8яу.12… F … не задевает Q, R, рывок (пробел) и
## ампулу (C)». The solo blow 30.
## The other rules the buttons keep: §8яу.12 (Q at a charged drum: one random charged chamber fires, the charge
## its price), §9 (R - the spin - only in the old presets: nothing in the loop), §1.2 (the dash 3.5 m, a charge
## spent), §8яа.3 / §8яу.8 (the ampoule: psychosis to the floor, the floor +5, one spent; the floor's model as the
## game has it, `psychosis/floor_mode` 1 - qa_base pins the old one unless a test names it).
## Read by the code's names: DrumController (is_ready, cooldown_left, drum.hammer, ampoules_left,
## psychosis_total / _floor, raise_floor_to, set_psychosis_total), Player.get_dash_charges, the shots' event.
extends "res://tests/qa/qa_fight51.gd"

## §8ящ.3: the solo blow's damage.
const SOLO_DAMAGE := 30.0
## §1.2: the dash's length.
const DASH := 3.5
## §8яа.3: the ampoule lifts the floor +5.
const AMPOULE_FLOOR := 5.0


func _module_shots(from: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(from, fired.size()):
		if StringName(fired[i].get("outcome", &"")) == Drum.OUT_MODULE:
			out.append(fired[i])
	return out


## The hits on `enemy` since `from` that are not a body's blow into a wall or another (§8яш.1).
func _own_hits(enemy: Node3D, from: int) -> Array[Dictionary]:
	return hits_on(enemy, from).filter(func(h: Dictionary) -> bool: return h["tag"] != &"bump" and h["tag"] != &"bumped")


## F fires the hammer's chamber at once, with no blow; Q at a charged drum still fires one charged
## chamber at random for the charge; R does nothing in the loop; RMB is the solo blow alone - no shot, the
## charge kept.
func test_f_fires_and_q_r_rmb_keep_their_own() -> bool:
	await _setup(64141)
	var way := _open_way(6.0)
	check(way != Vector3.ZERO, "control: 6 m of open floor from the centre")
	if _strike == null or way == Vector3.ZERO:
		await finish()
		return true
	var by_him := await _enemy(&"creep", _centre + way * 1.6)
	var _far := await _enemy(&"creep", _centre + way.cross(Vector3.UP) * 5.0)
	check(await _put(0, &"wave"), "control: «Импульс Гарина» in chamber 1")
	check(await _put(1, &"stun"), "control: «Помеха» in chamber 2")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	check(await _to(&"wave"), "control: «Импульс Гарина» under the hammer, charged")
	# F: the shot at once, no windup and no blow.
	var shots := fired.size()
	var from := enemy_hits.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	check_eq(_shots_of(&"wave", shots).size(), 1, "§8ящ.2 F: the hammer's chamber fired at once: %s" % [fired.slice(shots)])
	check(not drum.is_ready(), "§8ящ.2 F: the charge spent")
	check(_strike_hits(by_him, from).is_empty(), "§8ящ.2 F: no strong strike's blow with it")
	# Q with the charge spent: nothing (§8яу.12 its price is the charge).
	shots = fired.size()
	await tap(&"drum_click")
	await game_seconds(0.5)
	check(_module_shots(shots).is_empty(), "§8яу.12 Q with no charge after F's shot: no shot: %s" % [fired.slice(shots)])
	# Q charged: one charged chamber at random fires, the charge its price.
	await _charge()
	shots = fired.size()
	await tap(&"drum_click")
	await game_seconds(0.5)
	var q_shots := _module_shots(shots)
	check_eq(q_shots.size(), 1, "§8яу.12 Q charged: one chamber fired: %s" % [fired.slice(shots)])
	if q_shots.size() == 1:
		check([&"wave", &"stun"].has(StringName(q_shots[0].get("module", &""))), "§8яу.12 Q: one of the charged chambers: %s" % q_shots[0].get("module"))
	check(not drum.is_ready(), "§8яу.12 Q: the charge spent")
	# R charged: nothing in the loop (§9).
	await _charge()
	var hammer := drum.drum.hammer
	shots = fired.size()
	await tap(&"drum_spin")
	await game_seconds(0.6)
	check(_module_shots(shots).is_empty(), "§9 R in the loop: no shot after F: %s" % [fired.slice(shots)])
	check(drum.is_ready(), "§9 R in the loop: the charge kept")
	check_eq(drum.drum.hammer, hammer, "§9 R in the loop: the hammer where it was")
	# RMB charged: the solo blow alone - no shot, the charge kept.
	place_player(_centre)
	aim(way)
	by_him.global_position = _centre + way * 1.6
	by_him.clear_knockback()
	await physics_frames(2)
	shots = fired.size()
	from = enemy_hits.size()
	await tap(&"grab")
	await game_seconds(STRIKE_OUT)
	var blows := _strike_hits(by_him, from)
	check_eq(blows.size(), 1, "§8ящ.1 RMB: the strong strike's blow lands: %s" % [_own_hits(by_him, from)])
	if blows.size() == 1:
		check_near(float(blows[0]["amount"]), SOLO_DAMAGE, "§8ящ.3 the solo blow 30", 0.5)
	check(_module_shots(shots).is_empty(), "§8ящ.1 RMB: no shot ever: %s" % [fired.slice(shots)])
	check(drum.is_ready(), "§8ящ.1 RMB: the charge kept")
	# And F right after the blow still fires.
	await _charge()
	check(await _to(&"wave"), "control: «Импульс Гарина» under the hammer again")
	shots = fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	check_eq(_shots_of(&"wave", shots).size(), 1, "§8ящ.2 F after the RMB's blow: the shot")
	await finish()
	return true


## F spends no dash and no ampoule; the dash after F goes its 3.5 m for one charge; the ampoule after
## F's shot takes psychosis to the floor and lifts it +5, one spent.
func test_f_leaves_the_dash_and_the_ampoule() -> bool:
	await _setup(64142, {&"psychosis/ampoules": 2.0, &"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0})
	var way := _open_way(6.0, 90)
	check(way != Vector3.ZERO, "control: 6 m of open floor along a key")
	if _strike == null or way == Vector3.ZERO:
		await finish()
		return true
	var _bag := await _enemy(&"creep", _centre - way * 5.0)
	check(await _put(0, &"wave"), "control: «Импульс Гарина» in chamber 1")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	check(await _to(&"wave"), "control: charged, «Импульс Гарина» under the hammer")
	drum.call(&"raise_floor_to", 10.0)
	drum.call(&"set_psychosis_total", 50.0)
	await physics_frames(2)
	var dashes := player.get_dash_charges()
	var ampoules := int(drum.call(&"ampoules_left"))
	check(dashes >= 1 and ampoules >= 1, "control: a dash (%d) and an ampoule (%d) to spend" % [dashes, ampoules])
	var shots := fired.size()
	await tap(&"drum_fire")
	await physics_frames(3)
	check_eq(_shots_of(&"wave", shots).size(), 1, "control: F fired")
	check_eq(player.get_dash_charges(), dashes, "§8ящ.2 F spends no dash")
	check_eq(int(drum.call(&"ampoules_left")), ampoules, "§8ящ.2 F spends no ampoule")
	check(float(drum.call(&"psychosis_total")) > 10.0 + 0.5, "control: psychosis over the floor after the shot: %.1f" % float(drum.call(&"psychosis_total")))
	# The dash right after F.
	place_player(_centre)
	await physics_frames(2)
	var stood := player.global_position
	var key := move_action(way)
	hold(key)
	await physics_frames(1)
	await tap(&"dash")
	await game_seconds(0.25)
	release(key)
	await physics_frames(1)
	var moved := flat_distance(stood, player.global_position)
	check(moved >= DASH - 0.3, "§1.2 the dash after F: %.2f m (3.5 m of the dash and the walk's start)" % moved)
	check_eq(player.get_dash_charges(), dashes - 1, "§1.2 the dash after F: one charge spent")
	# The ampoule right after (C, a plain press).
	await tap(&"ampoule")
	await physics_frames(3)
	check_eq(int(drum.call(&"ampoules_left")), ampoules - 1, "§8яа.3 the ampoule after F: one spent")
	check_near(float(drum.call(&"psychosis_floor")), 10.0 + AMPOULE_FLOOR, "§8яа.3 the ampoule after F: the floor +5", 0.01)
	check_near(float(drum.call(&"psychosis_total")), 10.0 + AMPOULE_FLOOR, "§8яа.3 the ampoule after F: psychosis to the floor", 0.01)
	# F again once charged, past the ampoule's 0.5 s with no action (§8яа.9): the ampoule and the dash did not
	# touch it.
	await game_seconds(0.6)
	await _charge()
	shots = fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	check_eq(_shots_of(&"wave", shots).size(), 1, "§8ящ.2 F after the dash and the ampoule: the shot")
	await finish()
	return true
