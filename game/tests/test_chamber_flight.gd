## Rules §8яъ: a chamber that carries the hero («Стриж») counts as his dash - every card and trophy of a dash answers
## the flight with its own numbers, no charge of the dash is spent; the shot with less than module/flight_least of way
## before him is refused, its charge kept; each start of a dash told has one end, a dash cut by the flight too - cut
## inside a machine by a wall, he flies out of the machine, never into the wall.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const DASH_UPS := preload("res://run/dash_upgrades.gd")
const PSYCH := preload("res://run/psych_effects.gd")
const STYLE_EFFECTS := preload("res://run/style_effects.gd")
const SOURCE := &"test_chamber_flight"
const HP := 100000.0
const START := Vector3(-8.0, 0.0, 0.0)
const AHEAD := Vector3.RIGHT
## Longer than the flight of module/lunge/lane at its speed.
const FLIGHT_SEC := 0.5
## A row of machines along the far wall (its face at z -12), 0.2 m off it, as the Brigade's hall has them.
const WALL_Z := -12.0
const MACHINES := Rect2(-14.0, -11.8, 24.0, 1.6)
## Of his body in a wall that a touch may be, m.
const TOUCH := 0.1

var _room: FIGHT
var _hero: Player
var _rig: Stage.DrumRig
var _holder: Node
var _run := RunState.new()
var _dashes: int = 0
var _ends: int = 0
var _denied: int = 0
## The drum's and the cards' blows as the bus tells them: [enemy, hit].
var _hits: Array[Array] = []


## The cards' and the modules' numbers at the game's own stage of the opening: every level and crossing open.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0}


func cleanup() -> void:
	super()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	for row: Array in _heard():
		if (row[0] as Signal).is_connected(row[1] as Callable):
			(row[0] as Signal).disconnect(row[1] as Callable)
	if _room != null:
		_room.close()
		_room = null


func _heard() -> Array[Array]:
	return [[Events.player_dashed, _on_dashed], [Events.player_dash_ended, _on_ended],
		[Events.drum_denied, _on_denied], [Events.enemy_hit, _on_hit]]


func _on_dashed() -> void:
	_dashes += 1


func _on_ended() -> void:
	_ends += 1


func _on_denied() -> void:
	_denied += 1


func _on_hit(enemy: Actor, hit: HitInfo) -> void:
	_hits.append([enemy, hit])


## The hero at START of a wide room (its `drops`, its `things`), aiming along AHEAD, «Стриж» under the hammer and `ids`
## after it.
func _stage(ids: Array[StringName] = [], drops: Array[Rect2] = [], first: StringName = &"lunge", things: Array[Rect2] = []) -> void:
	var layout := RoomLayout.new()
	layout.id = &"chamber_flight"
	layout.size = Vector2(40.0, 24.0)
	layout.drops = drops
	layout.obstacles = things
	_room = FIGHT.new(self, START, Vector2.ZERO, layout)
	_hero = _room.hero
	_hero.control_enabled = true
	_hero.set_aim_override(AHEAD)
	_holder = Node.new()
	add_node(_holder)
	_run = RunState.new()
	_rig = Stage.add_drum(_holder, _hero, func() -> RunState: return _run)
	var layout_ids: Array[StringName] = [first]
	LoopDrum.start(_rig.drum, 5, layout_ids + ids)
	_dashes = 0
	_ends = 0
	_denied = 0
	_hits = []
	for row: Array in _heard():
		(row[0] as Signal).connect(row[1] as Callable)


func _take(taken: Dictionary) -> void:
	_run.upgrades.assign(taken)
	Upgrades.apply(taken)


## One that stands where it is put and never dies.
func _still(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = HP
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _wound_up(at: Vector3) -> Enemy:
	var enemy := _still(at)
	var mark := Telegraph.new()
	enemy.add_child(mark)
	mark.visible = true
	return enemy


## The blows tagged `tag` that `enemy` took.
func _took(enemy: Enemy, tag: StringName) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for row in _hits:
		var hit := row[1] as HitInfo
		if row[0] == enemy and hit.tag == tag:
			out.append(hit)
	return out


## F, then till the flight is over.
func _fly() -> void:
	check(_rig.drum.fire(), "control: «Стриж» goes off")
	await seconds(FLIGHT_SEC)


func test_a_flight_is_told_as_one_dash_and_spends_no_charge() -> bool:
	_stage()
	await physics_frames(2)
	var charges := _hero.get_dash_charges()
	check(_rig.drum.fire(), "control: F")
	await physics_frames(2)
	check(_hero.is_launching() and _hero.is_dashing(), "§8яъ in flight he is in a dash for all that asks")
	check(_hero.flying_as_dash, "and it is told from a dash of his own")
	check(not _hero.is_dash_invulnerable(), "«Росчерк» asks for his own dash: the flight is none")
	check(_hero.health.invulnerable, "nothing hurts him in it")
	check(not _hero.seize(_still(Vector3(0.0, 0.0, 8.0)), 1.0), "no grab takes him")
	check_eq([_dashes, _ends], [1, 0], "its start told once, no end yet")
	await seconds(FLIGHT_SEC)
	check_eq([_dashes, _ends], [1, 1], "one start, one end")
	check(not _hero.is_dashing() and _hero.time_since_dash_end() < FLIGHT_SEC, "over: his last dash ended just now")
	check_eq(_hero.get_dash_charges(), charges, "§8яъ no charge of the dash spent")
	return true


func test_a_longer_dash_makes_no_longer_flight() -> bool:
	_stage()
	Tuning.add_modifier(SOURCE, &"player/dash_speed", Tuning.Op.MUL, 2.0)
	await physics_frames(2)
	await _fly()
	var lane := Tuning.f(&"module/lunge/lane", 0.0)
	check_near(_hero.global_position.distance_to(START), lane, "§8яъ as far as module/lunge/lane, whatever his dash is", 0.3)
	return true


## Rules §8яяг.21: the card carries him farther as fast as ever, so longer, nothing hurting him to the end; his mark on
## the floor as long.
func test_long_range_carries_him_farther() -> bool:
	_stage()
	var before := 0.0
	for level: int in [0, 1, 3]:
		LoopDrum.start(_rig.drum, 5, [&"lunge"] as Array[StringName])
		_take({&"long_range": level} if level > 0 else {})
		_hero.teleport(START)
		await physics_frames(2)
		var lane := Tuning.f(&"module/lunge/lane", 0.0) * Tuning.f(ShooterEffects.REACH_KEY, 1.0)
		check(lane > before, "control: level %d lengthens" % level)
		before = lane
		check(_rig.drum.fire(), "control: F")
		await physics_frames(1)
		check_near(_strip_length(), lane, "level %d: the mark as long as the flight" % level, 0.05)
		var safe := 0
		while _hero.health.invulnerable and safe < Engine.physics_ticks_per_second:
			safe += 1
			await physics_frames(1)
		check_near(_hero.global_position.distance_to(START), lane, "level %d: he lands %.2f m off" % [level, lane], 0.1)
		var sec := lane / Tuning.f(&"module/lunge/speed", 1.0)
		check_near(float(safe) / Engine.physics_ticks_per_second, sec, "level %d: untouchable the %.2f s he flies" % [level, sec], 0.04)
	return true


## The length of «Стриж»'s last mark on the floor (the one before it may still fade); -1 none.
func _strip_length() -> float:
	var node := _rig.effects.get_node_or_null(AIM_SHAPE.MARKS_NAME) as AIM_SHAPE
	var length := -1.0
	for mark in node.marks():
		if mark.get("kind", &"") == AIM_SHAPE.STRIP:
			length = mark["length"]
	return length


## Rules §8яъ: a pit and a wall past the landing of a flight without the card, short of the one with it.
func test_a_longer_flight_stops_at_a_wall_and_at_a_pit() -> bool:
	var edge := START.x + 10.8
	_stage([], [Rect2(edge, -2.0, 3.0, 4.0)] as Array[Rect2])
	_take({&"long_range": 3})
	await physics_frames(3)
	await _fly()
	var at := _hero.global_position
	check(at.x > START.x + 9.3 and at.x < edge, "short of the pit, past the old 9 m: x %.2f" % at.x)
	check(absf(at.y) < 0.1, "he stands on the floor")
	LoopDrum.start(_rig.drum, 5, [&"lunge"] as Array[StringName])
	_hero.teleport(START)
	_hero.set_aim_override(Vector3.FORWARD)
	await physics_frames(2)
	await _fly()
	check(absf(_hero.global_position.z - WALL_Z) < 1.0 and _hero.global_position.z > WALL_Z, "the wall 12 m off: he stops at it, z %.2f" % _hero.global_position.z)
	return true


func test_the_passives_and_the_wave_of_a_dash_answer_the_flight_with_their_own_numbers() -> bool:
	_stage([&"nozzle", &"counter"])
	_take({&"kinetic": 1})
	var behind := _still(START + Vector3(-1.6, 0.0, 0.0))
	var winding := _wound_up(START + Vector3(4.0, 0.0, 1.15))
	var calm := _still(START + Vector3(6.0, 0.0, -1.4))
	await physics_frames(3)
	var speed := Tuning.f(&"player/speed", 0.0)
	# A shot twice as strong: what the dash sets off keeps its card's number (§8яу.60а).
	_rig.effects.next_scale = 2.0
	await _fly()
	var kinetic := _took(behind, &"kinetic")
	check_eq(kinetic.size(), 1, "«Кинетик»: its wave where he took off, once")
	if not kinetic.is_empty():
		check_near(kinetic[0].amount, Tuning.f(&"aug/kinetic/damage", 0.0) * PlayerDamage.scale(), "its own damage, not the shot's twice")
	check(Tuning.f(&"player/speed", 0.0) > speed, "«Сопло Кораблева»: faster after the flight")
	check(winding.is_stunned(), "«Встречный»: one winding up by his way stunned")
	check(not calm.is_stunned(), "one that is not winding up is not")
	return true


func test_the_cards_of_a_dash_answer_the_flight() -> bool:
	_stage()
	_take({&"chronotrail": 1, &"hard_landing": 1, &"tupolin": 1, &"opening": 1, &"mania": 1})
	_rig.drum.add_psychosis(90.0, false)
	check(_rig.trophies != null and _rig.drum.take_trophy(&"coupling") >= 0, "control: «Сцепка» in its slot")
	var on_way := _still(START + Vector3(4.0, 0.0, 0.5))
	var by_end := _still(START + Vector3(9.0, 0.0, 1.6))
	await physics_frames(3)
	var style: STYLE_EFFECTS = null
	for node in _holder.get_children():
		if node is STYLE_EFFECTS:
			style = node as STYLE_EFFECTS
	await _fly()
	check_eq(_took(on_way, DASH_UPS.TUPOLIN_TAG).size(), 1, "«Туполинский разгон»: one he flies through, once")
	check_eq(_took(on_way, PSYCH.MANIA_TAG).size(), 1, "«Вечный двигатель»: the same, once")
	check(_rig.trophies.coupled_left(on_way) > 0.0, "«Сцепка»: one he touched is coupled")
	check_eq(_took(by_end, DASH_UPS.LANDING_TAG).size(), 1, "«Жёсткая посадка»: its blow where he lands, once")
	var strips := _rig.dash_ups.strips()
	check_eq(strips.size(), 1, "«Хронослед»: one strip along the flight")
	if not strips.is_empty():
		check_near(strips[0].from.distance_to(strips[0].to), _hero.global_position.distance_to(START), "over its whole way", 0.6)
	await seconds(0.3)
	check(not _took(on_way, DASH_UPS.TRAIL_TAG).is_empty(), "and it hurts who stands in it")
	check(style != null and style.lunge_due(), "«Выпад»: the first blow after the flight is a sure crit")
	return true


func test_the_strike_out_of_a_flight_is_the_strike_out_of_a_dash() -> bool:
	_stage()
	_take({&"dash_ram": 1})
	var ahead := _still(START + Vector3(11.0, 0.0, 0.0))
	await physics_frames(3)
	check(_rig.drum.fire(), "control: F")
	await physics_frames(4)
	check(not _hero.fists.try_swing(), "no punch out of the flight")
	_hero.fists.press()
	await seconds(FLIGHT_SEC)
	var struck := _took(ahead, HitInfo.TAG_DASH_STRIKE)
	check_eq(struck.size(), 1, "a press in the flight waits for its end and strikes as out of a dash")
	check(not struck.is_empty() and struck[0].strike_push, "«Наскок»: pushed as the strong strike pushes")
	return true


## Red before the flight told the dash it cuts of its end: «Встречный» stunned from a plain walk till the next dash.
func test_f_in_a_dash_ends_the_dash_it_cuts() -> bool:
	_stage([&"counter"])
	await physics_frames(2)
	check(_hero.dash_toward(Vector3.BACK), "control: a dash")
	await physics_frames(3)
	check(_hero.is_dashing() and _rig.drum.fire(), "control: F in the dash")
	await seconds(FLIGHT_SEC)
	check_eq(_ends, _dashes, "each start told has its end")
	var winding := _wound_up(_hero.global_position + Vector3(1.2, 0.0, 0.0))
	await physics_frames(4)
	check(not winding.is_stunned(), "«Встречный»: one winding up by him as he only stands is not stunned")
	return true


## Red before the flight kept the dash's way through the machine he was in: solid round him again, it threw him out by
## its nearest side - into the wall and out of the room behind it (a fight with the Brigade never ended).
func test_f_in_a_dash_inside_a_machine_by_a_wall_flies_out_of_it() -> bool:
	await _flights_begun_in_the_machines(&"lunge")
	return true


## The same of a flight that is no dash: «Таран».
func test_a_ram_begun_in_a_dash_inside_a_machine_flies_out_of_it() -> bool:
	await _flights_begun_in_the_machines(&"ram")
	return true


## A dash into MACHINES cut inside them, near the wall, by `chamber`'s flight: off the wall, along it, and aslant.
func _flights_begun_in_the_machines(chamber: StringName) -> void:
	_stage([], [], chamber, [MACHINES] as Array[Rect2])
	for aim: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3(-1.0, 0.0, 1.0).normalized()]:
		LoopDrum.start(_rig.drum, 5, [chamber] as Array[StringName])
		_hero.teleport(Vector3(START.x, 0.0, MACHINES.end.y + 1.0))
		_hero.set_aim_override(aim)
		await physics_frames(2)
		check(_hero.dash_toward(Vector3.FORWARD), "control: a dash into the machines")
		while _hero.is_dashing() and _hero.global_position.z > MACHINES.position.y + 0.6:
			await physics_frames(1)
		var told := "%s, aim %s" % [chamber, aim.snappedf(0.1)]
		check(_hero.is_dashing() and _rig.drum.fire(), "control: F inside them (%s)" % told)
		var deepest := INF
		for tick in ceili(FLIGHT_SEC * Engine.physics_ticks_per_second):
			await physics_frames(1)
			deepest = minf(deepest, _hero.global_position.z)
		check(deepest > WALL_Z + Hero.BODY_RADIUS - TOUCH, "%s: never into the wall, z %.2f" % [told, deepest])
		var at := _hero.global_position
		check(at.z > MACHINES.end.y and not _hero.body_blocked_at(at), "§8г.9 %s: he ends on the free floor: %s" % [told, at.snappedf(0.01)])
		check(_hero.passing().is_empty(), "%s: the machines solid for him again" % told)
		_hero.give_dash_charges(1)


func test_a_door_or_a_teleport_in_a_flight_ends_it() -> bool:
	_stage()
	await physics_frames(2)
	check(_rig.drum.fire(), "control: F")
	await physics_frames(3)
	_hero.teleport(START)
	check_eq([_dashes, _ends], [1, 1], "put elsewhere: its end told")
	check(not _hero.is_dashing(), "and he is in none")
	return true


func test_a_flight_of_no_chamber_of_his_is_no_dash() -> bool:
	_stage([], [], &"ram")
	await physics_frames(2)
	_hero.launch(AHEAD, 3.0, 0.2)
	await physics_frames(2)
	check(_hero.is_launching() and not _hero.is_dashing(), "a body carried is in no dash")
	await seconds(0.3)
	check(_rig.drum.fire(), "control: the ram goes off")
	await seconds(FLIGHT_SEC)
	check(_hero.global_position.distance_to(START) > 6.0, "control: it carried him")
	check_eq(_dashes, 0, "neither is told as a dash")
	return true


func test_with_no_way_before_him_the_shot_is_refused_and_kept() -> bool:
	# A pit behind him, a wall right before him, open floor aside.
	_stage([], [Rect2(START.x - 3.0, -2.0, 1.8, 4.0)] as Array[Rect2])
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.0, 4.0)
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = START + Vector3(1.4, 1.5, 0.0)
	await physics_frames(3)
	for way: Vector3 in [AHEAD, -AHEAD]:
		_denied = 0
		_hero.set_aim_override(way)
		await physics_frames(1)
		check(not _rig.drum.fire(), "§8яъ refused with nowhere to fly: %s" % way)
		check_eq(_denied, 1, "as an uncharged drum is")
		check(_rig.drum.is_ready(), "its charge kept")
		await physics_frames(3)
		check(_hero.global_position.distance_to(START) < 0.05 and not _hero.is_launching(), "he stands")
	_hero.set_aim_override(Vector3.BACK)
	await physics_frames(1)
	check(_rig.drum.fire(), "open floor aside: it goes off")
	return true
