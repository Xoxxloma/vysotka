## Soak bot, its fight: the nearest enemy punched, the drum fired, the strike struck; the danger read off
## the telegraphs (circles, strips, shots, a creep's windup) and the way out of it, with a dash or without.
extends "res://tests/soak/soak_bot_walk.gd"

## Rules §8ф.3: the seconds of the core's beam's sweep ahead it keeps out of.
const BEAM_AHEAD := 1.0
## The bot stops walking this close to its target: inside the reach of a punch.
const PUNCH_DISTANCE := 1.9
## The bot leaves a brute's circle when this much of its telegraph is left, at the latest.
const SLAM_FLEE_SEC := 0.55
## How far outside the circle it wants to be.
const SLAM_MARGIN := 0.8
## Time to spare over the walk out of a circle: when it leaves.
const FLEE_SPARE_SEC := 0.25
## A shooter's line pointing within this of the bot is aimed at it (D-039).
const SHOT_DODGE_DEG := 30.0
## How far ahead a run across a line is looked at: the floor there must be walkable.
const ACROSS_STEP := 1.5
## How far outside the strip of a brute's piston (D-038).
const STRIP_MARGIN := 0.6
## Directions tried for the way out of the circles, and the step along each.
const EXIT_DIRECTIONS := 16
const EXIT_STEP := 0.25
const EXIT_REACH := 9.0
## How far ahead a step is looked at: one that ends in a pending circle is not taken.
const NO_ENTRY_STEP := 0.5
## Room kept between the bot and an enemy's body it would walk past.
const BODY_GAP := 0.05
## A creep's windup is seen this long after it began (a person's reaction).
const REACTION_SEC := 0.25
## A creep winding up within its attack range plus this is answered: met or dodged.
const CREEP_DANGER_MARGIN := 0.6
## Time to spare over the walk to punching distance before a winding creep is met.
const MEET_SPARE_SEC := 0.1
## A hard creep (rules 2.4, task 2 step 3: its attack cut twice, a punch no longer
## cuts it) is left alone: the bot steps away from one this near, never meets its
## lunge with a punch and punches others first.
const POISED_KEEP := 2.5
## A dash is not made when it would end this near over a pit (rules §2.13, task 41).
const DASH_EDGE_MARGIN := 0.5
## The height the bot looks for a wall that stops its dash at: over the pits' rails.
const DASH_WALL_HEIGHT := 1.6
## Rules §8у.14: a biting chain of the Brigade is a strip this much wider each
## side than its reach (it comes on: seen before it is touched), always due.
const CHAIN_MARGIN := 1.0
const CHAIN_DUE := 0.2

## Instance id of a brute -> game seconds it has been telegraphing its slam.
var _telegraphs: Dictionary[int, float] = {}
## The one winding creep the bot steps up to and punches this tick; null: none (_danger).
var _meet: Creep = null
## The brutes' circles seen pending this tick: (x, z, radius with SLAM_MARGIN) and
## the seconds left of each (_danger).
var _circles: PackedVector3Array = PackedVector3Array()
var _circles_left: PackedFloat32Array = PackedFloat32Array()
## The pistons' strips seen pending this tick (grown by STRIP_MARGIN), the seconds
## left of each and the way each strikes (_danger).
var _strips: Array[PackedVector2Array] = []
var _strips_left: PackedFloat32Array = PackedFloat32Array()
var _strips_along: PackedVector3Array = PackedVector3Array()
## Instance id of a brute -> game seconds it has been winding up its piston.
var _pistons: Dictionary[int, float] = {}
## Instance id of a brute -> game seconds it has been winding up or running its charge.
var _charges: Dictionary[int, float] = {}
## Instance id of a brute -> game seconds it has been winding up its grab (task 4).
var _grabs_seen: Dictionary[int, float] = {}
## Instance id of a shooter -> game seconds the bot has seen it aim this time.
var _aims: Dictionary[int, float] = {}
## Instance id of a shooter -> the side (1 or -1) the bot runs to across its line.
var _across_sides: Dictionary[int, float] = {}
## True when the run this tick is out of a circle (it takes the dash); kept from
## tick to tick while the bot is in a pending circle (_danger).
var _fleeing_circle: bool = false
## Instance id of a creep -> game seconds the bot has seen it winding up; dropped
## when the windup is over. Counted by the bot, as a person would: the length of
## a windup is a knob that may change.
var _windups: Dictionary[int, float] = {}
## Instance id of a winding creep -> how the bot first answered this windup
## (&"met" or &"dodged"); dropped when the windup is over.
var _answers: Dictionary[int, StringName] = {}
## Windups met and dodged in the run in progress.
var _met: int = 0
var _dodged: int = 0


## Task 31 (rules §8ям): the run's director, the decree of the room in its fight.
var _director: RunDirector
## «Бег трусцой» (§8ям.11): the side the bot paces to, standing idle being harm.
var _jog_side: float = 1.0


## Task 31 (rules §8ям): the room's decree if it is `id`, null otherwise.
func _decree_now(id: StringName) -> Decree:
	var now: Decree = _director.decree() if is_instance_valid(_director) else null
	return now if now != null and now.id == id else null


## Rules §8в.1-2, §8ящ: every seed strikes whenever the strike is ready (its button
## the grab's action); F fires whenever the drum is ready.
func _fight(frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena, drum: DrumController) -> void:
	_set_action(&"interact", false)
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	if strike != null and strike.is_winding_up():
		# The strong strike winds up (the hero stands): nothing else till its blow.
		_set_action(&"punch", false)
		_set_action(&"dash", false)
		_set_action(&"grab", false)
		_set_move(Vector3.ZERO)
		return
	var target := _nearest_enemy(player, waves)
	# §8яэ.4: behind the Kadrovik's glass every blow and shot is lost - the strike and
	# the drum are kept for his window, as a player keeps them.
	var guarded := _behind_glass(target)
	# The drum whenever it is ready: pressed on even frames, so every press is a new press.
	var drum_ready := drum != null and drum.is_enabled() and drum.combat_active and drum.is_ready()
	_set_action(&"drum_fire", drum_ready and not guarded and frame % 2 == 0)
	var away := _danger(step, player, arena, waves)
	if _meet != null:
		# A creep winding up within reach of a few steps: up to it and punch, which breaks the lunge.
		_meet_creep(frame, player, arena, _meet)
		return
	if away != Vector3.ZERO:
		# Out of the blow first: run from it and dash, unless the dash is kept for a circle.
		_aim(player, away)
		_set_move(away)
		_set_action(&"punch", false)
		_set_action(&"grab", false)
		_set_action(&"dash", frame % 2 == 0 and _can_dash(player) and not _dash_falls(player, arena, away) and (_fleeing_circle or (_circles.is_empty() and _strips.is_empty())))
		return
	_set_action(&"dash", false)
	if target == null:
		_set_action(&"punch", false)
		_set_action(&"grab", false)
		# §8ям.11: never idle in «Бег трусцой» - a pace to and fro.
		if _decree_now(Decree.JOG) != null:
			if frame % 45 == 0:
				_jog_side = -_jog_side
			_set_move(_keep_out(player, Vector3(_jog_side, 0.0, 0.0)))
			return
		_set_move(Vector3.ZERO)
		return
	var to_target := _flat(target.global_position - player.global_position)
	var distance := to_target.length()
	var in_reach := distance <= PUNCH_DISTANCE and _clear_line(player, target)
	_aim(player, to_target)
	# Walk along the room's route; stand still once the fists reach.
	var move := Vector3.ZERO
	if not in_reach:
		move = _keep_out(player, _next_step(player, arena, _route(arena, player.global_position, target.global_position)))
	_set_move(move)
	# §8ящ: the strike never shoots - whenever it is ready (the drum fires on F above).
	var strikes := strike != null and strike.is_ready() and not guarded and distance <= PUNCH_DISTANCE + 0.3 and _clear_line(player, target)
	_set_action(&"grab", strikes and frame % 2 == 0)
	_set_action(&"punch", not strikes and not guarded and frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3 and _clear_line(player, target))


## True when `target` is the Kadrovik behind his glass (§8яэ.4 «ПРИЁМ ЗАКРЫТ»): no blow passes.
static func _behind_glass(target: Node3D) -> bool:
	return target is Kadrovik and (target as Kadrovik).glass_up


## How the bot answers the attacks it sees now. Returns which way to run, zero
## for nowhere; sets `_meet` to the one winding creep to step up to and punch
## instead (see the head of this file), or null.
func _danger(step: float, player: Node3D, arena: Arena, waves: WaveDirector) -> Vector3:
	var away := Vector3.ZERO
	var winding: Array[Creep] = []
	_meet = null
	var was_fleeing := _fleeing_circle
	_fleeing_circle = false
	_circles.clear()
	_circles_left.clear()
	_strips.clear()
	_strips_left.clear()
	_strips_along.clear()
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		if enemy is Brigade:
			_see_brigade(enemy as Brigade)
			continue
		var brute := enemy as Brute
		if brute != null:
			_see_piston(step, brute)
			_see_charge(step, brute)
			_see_grab(step, brute)
			if brute.state != Brute.State.TELEGRAPH:
				_telegraphs.erase(brute.get_instance_id())
				continue
			var shown: float = _telegraphs.get(brute.get_instance_id(), 0.0) + step
			_telegraphs[brute.get_instance_id()] = shown
			if shown >= REACTION_SEC:
				var centre := brute.slam_centre()
				_circles.append(Vector3(centre.x, centre.z, brute.tune(&"brute/slam_radius") + SLAM_MARGIN))
				_circles_left.append(brute.tune(&"brute/telegraph") - shown)
			continue
		var creep := enemy as Creep
		if creep == null:
			continue
		if creep.is_poised():
			var from_hard := _flat(player.global_position - creep.global_position)
			if from_hard.length() < POISED_KEEP:
				away += from_hard.normalized() if from_hard.length() > 0.05 else Vector3.RIGHT
		var id := creep.get_instance_id()
		if creep.state != Creep.State.WINDUP:
			_windups.erase(id)
			_answers.erase(id)
			continue
		var seen_for: float = _windups.get(id, 0.0) + step
		_windups[id] = seen_for
		var offset := _flat(player.global_position - creep.global_position)
		if seen_for >= REACTION_SEC and offset.length() < creep.tune(&"creep/attack_range") + CREEP_DANGER_MARGIN:
			winding.append(creep)
	_see_fire(player)
	# Rules §8с.12: the press's lit outline is a circle over its plate (its half
	# diagonal and the margin) to be out of by its blow.
	for node in _tree.get_nodes_in_group(MachinePress.GROUP):
		var press := node as MachinePress
		if press != null and press.is_inside_tree() and press.is_warning():
			var at := press.global_position
			_circles.append(Vector3(at.x, at.z, press.rect.size.length() * 0.5 + SLAM_MARGIN))
			_circles_left.append(press.time_to_blow())
	# Rules §8т.1-2: a fixer's zone in its telegraph and a fused's strike in its
	# telegraph are circles to be out of (the fused's sector by his whole reach).
	for node in _tree.get_nodes_in_group(FixerZone.GROUP):
		var zone := node as FixerZone
		if zone != null and zone.is_inside_tree() and zone.is_warning():
			_circles.append(Vector3(zone.global_position.x, zone.global_position.z, zone.radius + SLAM_MARGIN))
			_circles_left.append(maxf(zone.left, 0.0))
	# Rules §8ф.3 (task 21): the core's beam - the wedge it crosses in the next
	# second, a strip to be out of (or dashed through).
	for node in _tree.get_nodes_in_group(RoofBeam.GROUP):
		var beam := node as RoofBeam
		if beam != null and beam.is_inside_tree() and not beam.is_queued_for_deletion():
			_strips.append(beam.ahead(BEAM_AHEAD))
			_strips_left.append(beam.strike_left())
			_strips_along.append(RoofBeam._dir(beam.angle()))
	for enemy in waves.get_enemies():
		var fused := enemy as Fused
		if fused != null and is_instance_valid(fused) and fused.is_winding_up():
			_circles.append(Vector3(fused.global_position.x, fused.global_position.z, fused.tune(&"fused/reach") + SLAM_MARGIN))
			_circles_left.append(fused.windup_left())
		# Rules §8яе.3: a Host's copy warning of a zone shot - its red form (as far
		# as it reaches from its centre) a circle to be out of.
		var copy := enemy as HostCopy
		if copy != null and is_instance_valid(copy) and copy.state == HostCopy.State.WARN and copy.shot.get("class") == CopyCasts.ZONE:
			var centre: Vector3 = copy.shot["at"]
			var reach := 0.0
			for point: Vector3 in copy.shot["outline"]:
				reach = maxf(reach, Vector2(point.x - centre.x, point.z - centre.z).length())
			_circles.append(Vector3(centre.x, centre.z, reach + SLAM_MARGIN))
			_circles_left.append(copy.warn_left())
	# What the bot keeps of the enemies gone is dropped.
	for seen: Dictionary in [_telegraphs, _pistons, _grabs_seen, _charges, _answers, _windups]:
		for known: int in seen.keys():
			if not is_instance_id_valid(known):
				seen.erase(known)
	# A circle over the bot comes first: when it is time, out of every circle, and nothing else.
	var here := player.global_position
	var soonest := INF
	for index in _circles.size():
		if _in_circle(here, _circles[index]):
			soonest = minf(soonest, _circles_left[index])
	for index in _strips.size():
		if _in_strip(here, _strips[index]):
			soonest = minf(soonest, _strips_left[index])
	var under_circle := soonest < INF
	if under_circle:
		var route := _way_out(player, arena, waves)
		var speed := maxf(Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), 0.1)
		var walk := _route_length(here, route) / speed
		# Once on its way out it keeps going: the length of the way out changes from
		# tick to tick as bodies move, and a run that stopped and started again
		# sent its dash (fired on the tick after the press, along the keys held
		# then) back into the brute (raw seed 33).
		if was_fleeing or soonest <= maxf(SLAM_FLEE_SEC, walk + FLEE_SPARE_SEC):
			for creep in winding:
				_answer(creep, &"dodged")
			_fleeing_circle = true
			var out := _next_step(player, arena, route) if not route.is_empty() else Vector3.ZERO
			if out.length() > 0.05:
				return out.normalized()
			# Nowhere to go: straight away from the nearest centre, or across a strip.
			return _away_from_circles(here)
	# A shooter's line on the bot: across it, before any creep (D-039).
	var across := _across_lines(step, player, arena, waves)
	if across != Vector3.ZERO and not under_circle:
		for creep in winding:
			_answer(creep, &"dodged")
		return across
	if winding.size() == 1 and not under_circle and _can_meet(player, winding[0]):
		_meet = winding[0]
		_answer(_meet, &"met")
		return Vector3.ZERO
	var nearest_aside := Vector3.ZERO
	var nearest := INF
	for creep in winding:
		_answer(creep, &"dodged")
		# Sideways: the lunge goes straight along the line it was aimed on.
		var offset := _flat(player.global_position - creep.global_position)
		var aside := Vector3(-offset.z, 0.0, offset.x)
		aside = aside.normalized() if aside.length() > 0.05 else Vector3.RIGHT
		away += aside
		if offset.length() < nearest:
			nearest = offset.length()
			nearest_aside = aside
	if away.length() <= 0.05:
		# Two lunges whose sides cancel: aside from the nearer one.
		away = nearest_aside
	if away == Vector3.ZERO:
		return away
	away = away.normalized()
	# Not into a pending circle: the other side, or (both sides in one) no dodge at all.
	if _keep_out(player, away) != Vector3.ZERO:
		return away
	return -away if _keep_out(player, -away) != Vector3.ZERO else Vector3.ZERO


## Rules §8у.14 (the lead: the Brigade fought as a player would): its running
## ring a circle to be out of before its squeeze (the way out across the chain
## with a dash, as from any circle); each chain that bites a strip to keep out of
## (its reach and CHAIN_MARGIN each side: walking in is never, a dash across when
## it comes) - so its workers are hit in its breaks, when nothing bites.
## §8ял.8 (task 31): the ring laid from the walls holds the hall - its circle the
## one it squeezes (RING_TO round its middle), not all it holds while it comes in
## (the bot ran from the whole hall into its walls): the chain coming is a strip.
func _see_brigade(brigade: Brigade) -> void:
	if not brigade.is_active():
		return
	var squeeze := brigade.squeeze_in()
	if squeeze >= 0.0:
		var middle := brigade.middle()
		_circles.append(Vector3(middle.x, middle.z, minf(brigade.radius(), Brigade.RING_TO) + SLAM_MARGIN))
		_circles_left.append(squeeze)
	for chain in brigade.chains:
		if not is_instance_valid(chain) or not chain.is_biting():
			continue
		var ends := chain.ends()
		var along := Flat.of(ends[1] - ends[0])
		if along.length() < 0.05:
			continue
		var way := along.normalized()
		var side := Vector3(-way.z, 0.0, way.x)
		var wide := BrigadeChain.REACH + CHAIN_MARGIN
		var a := Flat.of(ends[0]) - way * wide
		var b := Flat.of(ends[1]) + way * wide
		_strips.append(PackedVector2Array([
			Vector2(a.x + side.x * wide, a.z + side.z * wide), Vector2(b.x + side.x * wide, b.z + side.z * wide),
			Vector2(b.x - side.x * wide, b.z - side.z * wide), Vector2(a.x - side.x * wide, a.z - side.z * wide),
		]))
		_strips_left.append(CHAIN_DUE)
		_strips_along.append(along.normalized())


## True when `point` is inside `circle` (x, z, radius).
static func _in_circle(point: Vector3, circle: Vector3) -> bool:
	return Vector2(point.x - circle.x, point.z - circle.y).length() < circle.z


## True when `point` is inside a pending circle or strip.
func _in_any_circle(point: Vector3) -> bool:
	for circle in _circles:
		if _in_circle(point, circle):
			return true
	for strip in _strips:
		if _in_strip(point, strip):
			return true
	return false


## True when `point` is inside `strip` (a polygon on XZ).
static func _in_strip(point: Vector3, strip: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), strip)


## `outline` (flat world points) on XZ, grown by `margin`.
static func _grown(outline: PackedVector3Array, margin: float) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point in outline:
		polygon.append(Vector2(point.x, point.z))
	var grown := Geometry2D.offset_polygon(polygon, margin)
	return grown[0] if not grown.is_empty() else polygon


## A brute winding up its piston: its strip is pending REACTION_SEC after the windup began.
func _see_piston(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if brute.state != Brute.State.PISTON:
		_pistons.erase(id)
		return
	var shown: float = _pistons.get(id, 0.0) + step
	_pistons[id] = shown
	if shown < REACTION_SEC:
		return
	var left := brute.tune(&"brute/piston_windup") - shown
	if brute.has_method(&"piston_left"):
		left = float(brute.call(&"piston_left"))
	_strips.append(_grown(brute.piston_outline(), STRIP_MARGIN))
	_strips_left.append(left)
	_strips_along.append(brute.piston_direction())


## The shooters' fire (D-040) as circles to keep out of: where a bottle lands,
## seen REACTION_SEC after it left the hand, and every burning puddle (now); the
## cook's boiling water (§7а.12) as the fire - its drop's red circle seen
## REACTION_SEC after it showed, her boiling puddles (now).
func _see_fire(player: Node3D) -> void:
	var flight := Shooter.tuned(&"shooter/bottle_flight")
	for node in player.get_tree().get_nodes_in_group(FireBottle.GROUP):
		var bottle := node as FireBottle
		if bottle == null or bottle.time_left() > flight - REACTION_SEC:
			continue
		_circles.append(Vector3(bottle.landing.x, bottle.landing.z, bottle.radius + SLAM_MARGIN))
		_circles_left.append(bottle.time_left())
	for node in player.get_tree().get_nodes_in_group(FirePuddle.GROUP):
		var puddle := node as FirePuddle
		if puddle == null or puddle.is_queued_for_deletion():
			continue
		_circles.append(Vector3(puddle.centre.x, puddle.centre.z, puddle.radius + SLAM_MARGIN))
		_circles_left.append(0.0)
	for node in player.get_tree().get_nodes_in_group(Boss.BOILING.DROP_GROUP):
		var boss := node.get(&"boss") as Boss
		var left := float(node.get(&"left"))
		if not is_instance_valid(boss) or left > boss.tune(&"boss/cook/boil_warn") - REACTION_SEC:
			continue
		var spot: Vector3 = node.get(&"spot")
		_circles.append(Vector3(spot.x, spot.z, boss.tune(&"boss/cook/boil_puddle_radius") + SLAM_MARGIN))
		_circles_left.append(left)
	for node in player.get_tree().get_nodes_in_group(WaterPuddle.GROUP):
		var water := node as WaterPuddle
		if water == null or water.is_queued_for_deletion() or water.is_wet() or water.source is not Boss:
			continue
		_circles.append(Vector3(water.centre.x, water.centre.z, water.radius + SLAM_MARGIN))
		_circles_left.append(0.0)


## A brute winding up its grab (task 4): the zone before its hands is pending
## REACTION_SEC after the windup began, STRIP_MARGIN wider, and left like a strip.
func _see_grab(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if brute.state != Brute.State.GRAB_WINDUP:
		_grabs_seen.erase(id)
		return
	var shown: float = _grabs_seen.get(id, 0.0) + step
	_grabs_seen[id] = shown
	if shown < REACTION_SEC:
		return
	_strips.append(_grown(brute.grab_outline(), STRIP_MARGIN))
	_strips_left.append(brute.grab_left())
	_strips_along.append((brute.grab_outline()[3] - brute.grab_outline()[0]).normalized())


## A brute winding up or running its charge (D-040): its path is pending
## REACTION_SEC after the windup began, at once while it runs.
func _see_charge(step: float, brute: Brute) -> void:
	var id := brute.get_instance_id()
	if not brute.is_charging():
		_charges.erase(id)
		return
	var shown: float = _charges.get(id, 0.0) + step
	_charges[id] = shown
	var running := brute.state == Brute.State.CHARGE
	if shown < REACTION_SEC and not running:
		return
	_strips.append(_grown(brute.charge_outline(), STRIP_MARGIN))
	_strips_left.append(0.0 if running else brute.charge_left())
	_strips_along.append(brute.charge_direction())


## Which way to run across the lines of the shooters aimed at the bot (seen
## REACTION_SEC after their aim began): across each, to the side kept for it;
## zero when none is aimed at it.
func _across_lines(step: float, player: Node3D, arena: Arena, waves: WaveDirector) -> Vector3:
	var run := Vector3.ZERO
	var here := _flat(player.global_position)
	var nav := arena.nav.with_radius(BODY_RADIUS)
	for enemy in waves.get_enemies():
		var shooter := enemy as Shooter
		if shooter == null or not is_instance_valid(shooter):
			continue
		var id := shooter.get_instance_id()
		if not shooter.is_aiming():
			_aims.erase(id)
			_across_sides.erase(id)
			continue
		var seen: float = _aims.get(id, 0.0) + step
		_aims[id] = seen
		if seen < REACTION_SEC:
			continue
		var to_bot := here - _flat(shooter.global_position)
		if to_bot.length() < 0.05 or rad_to_deg(shooter.aim_direction().angle_to(to_bot.normalized())) > SHOT_DODGE_DEG:
			continue
		var along := shooter.aim_direction()
		var across := Vector3(-along.z, 0.0, along.x)
		var side: float = _across_sides.get(id, 0.0)
		if side == 0.0:
			side = 1.0 if nav.is_walkable_line(here, here + across * ACROSS_STEP) else -1.0
		elif not nav.is_walkable_line(here, here + across * side * ACROSS_STEP):
			side = -side
		_across_sides[id] = side
		run += across * side
	for known: int in _aims.keys():
		if not is_instance_id_valid(known):
			_aims.erase(known)
			_across_sides.erase(known)
	return run.normalized() if run.length() > 0.05 else Vector3.ZERO


## The way to the nearest point outside every pending circle: a straight walk
## past the walls and the enemies' bodies; failing that, past the walls only;
## failing that, the room's route to the nearest such point it leads out to.
## Empty when there is none.
func _way_out(player: Node3D, arena: Arena, waves: WaveDirector) -> PackedVector3Array:
	var here := _flat(player.global_position)
	var nav := arena.nav.with_radius(BODY_RADIUS)
	var bodies := PackedVector3Array()
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Enemy:
			bodies.append(Vector3(enemy.global_position.x, enemy.global_position.z, (enemy as Enemy).body_radius))
	var clear := INF
	var clear_point := here
	var walkable := INF
	var walkable_point := here
	var outside: Array[Vector3] = []
	for index in EXIT_DIRECTIONS:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * index / EXIT_DIRECTIONS)
		var length := EXIT_STEP
		while length <= EXIT_REACH and _in_any_circle(here + direction * length):
			length += EXIT_STEP
		if length > EXIT_REACH:
			continue
		var point := here + direction * length
		outside.append(point)
		if not nav.is_walkable_line(here, point):
			continue
		if length < walkable:
			walkable = length
			walkable_point = point
		if length < clear and not _passes_a_body(here, point, bodies):
			clear = length
			clear_point = point
	if clear < INF:
		return PackedVector3Array([clear_point])
	if walkable < INF:
		return PackedVector3Array([walkable_point])
	# Cornered: along the room's route to the nearest point outside it leads to.
	var best := PackedVector3Array()
	var best_length := INF
	for point in outside:
		var route := nav.find_path(here, point)
		if route.is_empty() or _in_any_circle(route[route.size() - 1]):
			continue
		var length := _route_length(here, route)
		if length < best_length:
			best_length = length
			best = route
	return best


## True when a body walking from `from` to `to` would touch one of `bodies` (x, z, radius).
static func _passes_a_body(from: Vector3, to: Vector3, bodies: PackedVector3Array) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for body in bodies:
		var centre := Vector2(body.x, body.y)
		if centre.distance_to(a) < 0.05:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(centre, a, b)
		if closest.distance_to(centre) < body.z + BODY_RADIUS + BODY_GAP:
			return true
	return false


## Length of the walk along `route` from `from`.
static func _route_length(from: Vector3, route: PackedVector3Array) -> float:
	var length := 0.0
	var at := _flat(from)
	for point in route:
		length += at.distance_to(_flat(point))
		at = _flat(point)
	return length


## Across the line of a strip the bot stands in; otherwise away from the centre
## of the nearest pending circle.
func _away_from_circles(here: Vector3) -> Vector3:
	for index in _strips.size():
		if not _in_strip(here, _strips[index]):
			continue
		var middle := Vector2.ZERO
		for point in _strips[index]:
			middle += point / _strips[index].size()
		var along := _strips_along[index]
		var across := Vector3(-along.z, 0.0, along.x)
		var side := signf(Vector3(here.x - middle.x, 0.0, here.z - middle.y).dot(across))
		return across * (side if side != 0.0 else 1.0)
	var best := Vector3.BACK
	var nearest := INF
	for circle in _circles:
		var from_centre := Vector3(here.x - circle.x, 0.0, here.z - circle.y)
		if from_centre.length() < nearest and from_centre.length() > 0.05:
			nearest = from_centre.length()
			best = from_centre.normalized()
	return best


## `move` unless it steps from outside into a pending circle: then the bot waits
## at the edge until the blow has landed.
func _keep_out(player: Node3D, move: Vector3) -> Vector3:
	if move.length() < 0.01 or (_circles.is_empty() and _strips.is_empty()):
		return move
	var here := player.global_position
	var ahead := here + _flat(move).normalized() * NO_ENTRY_STEP
	for circle in _circles:
		if _in_circle(ahead, circle) and not _in_circle(here, circle):
			return Vector3.ZERO
	for strip in _strips:
		if _in_strip(ahead, strip) and not _in_strip(here, strip):
			return Vector3.ZERO
	return move


## True when what is left of the creep's windup lets the bot walk up to punching
## distance with MEET_SPARE_SEC to spare, and neither the creep nor the spot the
## bot would punch it from is inside a pending circle.
func _can_meet(player: Node3D, creep: Creep) -> bool:
	# A punch does not break the lunge of a hard creep: it is dodged.
	if creep.is_poised():
		return false
	var to_creep := _flat(creep.global_position - player.global_position)
	var distance := to_creep.length()
	var spot := player.global_position
	if distance > PUNCH_DISTANCE:
		spot = creep.global_position - to_creep / distance * PUNCH_DISTANCE
	if _in_any_circle(creep.global_position) or _in_any_circle(spot):
		return false
	var speed := maxf(Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), 0.1)
	return creep.windup_left() >= maxf(distance - PUNCH_DISTANCE, 0.0) / speed + MEET_SPARE_SEC


## Counts the first answer to a creep's windup.
func _answer(creep: Creep, how: StringName) -> void:
	var id := creep.get_instance_id()
	if _answers.has(id):
		return
	_answers[id] = how
	if how == &"met":
		_met += 1
	else:
		_dodged += 1


## Up to the winding creep and punch it (presses on even frames, as always).
func _meet_creep(frame: int, player: Node3D, arena: Arena, creep: Creep) -> void:
	var to_creep := _flat(creep.global_position - player.global_position)
	var distance := to_creep.length()
	var clear := _clear_line(player, creep)
	_aim(player, to_creep)
	_set_action(&"dash", false)
	_set_action(&"grab", false)
	var move := Vector3.ZERO
	if distance > PUNCH_DISTANCE or not clear:
		move = _keep_out(player, _next_step(player, arena, _route(arena, player.global_position, creep.global_position)))
	_set_move(move)
	_set_action(&"punch", frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3 and clear)


## True when a press of the dash key starts a dash now. A press without a charge
## is held by the player for player/dash_buffer and fires when the charge comes
## back, in whatever direction the bot walks then: pressed through a dodge, it
## sent the bot into the brute it had fled and left no dash for the circle that
## came next (raw seeds 33 and 35, the grabbing bot).
## True when a dash along `along` would end with the bot's centre over a pit (the
## shaft, a chute hatch, a fallen section, the gallery's edge) or within
## DASH_EDGE_MARGIN of its end over one: the hero falls there (rules §2.13 with
## task 41, df33de95: a dash that ends on the floor past a pit carries him over
## it). Its end where a wall of the room stops it short (DASH_WALL_HEIGHT, over
## the pits' low rails; a prop as tall, which the dash passes, is taken for a
## wall too - a rare guess short of its end).
func _dash_falls(player: Node3D, arena: Arena, along: Vector3) -> bool:
	var direction := _flat(along)
	if direction.length() < 0.001:
		return false
	direction = direction.normalized()
	var speed := Tuning.f(&"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"])
	var duration := Tuning.f(&"player/dash_duration", Player.TUNING_DEFAULTS[&"player/dash_duration"])
	var reach := speed * duration
	var from := _flat(player.global_position)
	var up := Vector3.UP * DASH_WALL_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from + up, from + up + direction * (reach + Player.BODY_RADIUS), Layers.WORLD)
	var exclude: Array[RID] = [(player as CollisionObject3D).get_rid()]
	query.exclude = exclude
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var wall: Vector3 = hit["position"]
		reach = maxf(_flat(wall - from).length() - Player.BODY_RADIUS, 0.0)
	var steps := ceili(2.0 * DASH_EDGE_MARGIN / 0.25)
	for i in steps + 1:
		var t := reach - DASH_EDGE_MARGIN + 2.0 * DASH_EDGE_MARGIN * float(i) / steps
		if t >= 0.0 and arena.over_pit(from + direction * t):
			return true
	return false


func _can_dash(player: Node3D) -> bool:
	# The pause after the finisher (rules 2.4a): no dash, and the bot sees it.
	var fists := player.get_node_or_null(^"WeaponMount/Fists") as Fists
	if fists != null and fists.finisher_lock_left() > 0.0:
		return false
	return int(player.call(&"get_dash_charges")) > 0 and not bool(player.call(&"is_dashing"))


## The nearest enemy that is past its spawn mark; with none, the nearest one of
## any kind. A shooter before anybody (D-039): it shoots while it lives and backs
## away slower than the bot. Not a support: while anybody else lives it keeps 6-9 m
## away and runs, and chasing it past a brute never ends (seed 1, room 1.6).
func _nearest_enemy(player: Node3D, waves: WaveDirector) -> Node3D:
	# Ranks: 0 a shooter (D-039), 1 unused, 2 anybody active, 3 under the
	# spawn mark or a hard creep (rules 2.4).
	# Rules §8ф.3 (task 21): a rank more - the roof's antennas and its open core
	# before anybody else active (the fight ends with them).
	var best: Array[Node3D] = [null, null, null, null, null]
	var best_distance: Array[float] = [INF, INF, INF, INF, INF]
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		# Rules §8т.2: his machine stalled after the room's last wave - no target.
		if enemy is Fused and not (enemy as Fused).powered:
			continue
		# Rules §8яе.2: the Host is no target - his copies are.
		if enemy is Host:
			continue
		# §8ф.3: the core no target while an antenna shields it.
		if enemy is HouseCore and (enemy as HouseCore).shielded():
			continue
		# Rules §8у (task 21): the Brigade is one enemy of the wave, its root the
		# formation's middle with no body - its workers are the targets, the
		# nearest standing one as anybody active.
		if enemy is Brigade:
			for worker in (enemy as Brigade).workers:
				if is_instance_valid(worker) and worker.is_active():
					var near := worker.global_position.distance_squared_to(player.global_position)
					if near < best_distance[3]:
						best_distance[3] = near
						best[3] = worker
			continue
		var distance := enemy.global_position.distance_squared_to(player.global_position)
		var rank := 3
		if enemy.has_method(&"is_active") and not enemy.call(&"is_active"):
			rank = 4
		elif enemy is RoofAntenna or enemy is HouseCore:
			rank = 2
		elif enemy is Creep and (enemy as Creep).is_poised():
			rank = 4
		elif enemy is Shooter or enemy is Fixer:
			rank = 0
		# §8як.9 (question 41, cadf11f): the fused is the workshops' healer, target
		# number one - his aura heals and enrages the room (was §8т.2's «no target,
		# he switches off»: every room with him waited for the wave's timeout).
		elif enemy is Fused:
			rank = 0
		# Rules §8яв.1 (task 24): marked «БРАК», the inspector first - a blow takes the
		# mark off (the loader's ram and the welder's beam it meets as the brute's
		# charge and the shooter's line: theirs are those classes').
		elif enemy is Inspector and Inspector.is_marked(player):
			rank = 0
		# §8яэ.4: the Kadrovik in his window before anybody (his clerks too: the
		# window is short); behind his glass after everybody else - his clerks are hit
		# while he cannot be, and the bot waits at his desk only when he is alone.
		elif enemy is Kadrovik:
			rank = 4 if _behind_glass(enemy) else 0
		if distance < best_distance[rank]:
			best_distance[rank] = distance
			best[rank] = enemy
	for found in best:
		if found != null:
			return found
	return null
