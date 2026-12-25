## Rules §8ян.3 - FusedRegroup: his aura empty `fused/regroup_sec`, he sinks and grows out by a wall or
## machine where his aura holds an enemy, nearest the hero but not within `fused/regroup_hero_min`, once in
## `fused/regroup_every`; untouchable under way. 0 - off. The run log keeps each room's fused.
extends TestCase

const SOURCE := &"test_fused_regroup33"
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
## The room 30 x 20: its walls' spots 1 m in (Fused.WALL_OFF).
const HALF := Vector2(15.0, 10.0)
## The hero's half-width on a route, and how far past the bodies his punch gets at least (m).
const HERO_RADIUS := 0.45
const PUNCH := 0.8
## The last two of a room fall to bare fists within this (s): walks, dodges and their healing each other in it.
const LAST_TWO := 30.0

var _arena: Arena
var _player: Player
var _flashes: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Input.action_release(&"punch")
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The room, the hero at `hero` (untouchable), the fused's close blow off, the
## creeps standing; each flash (a node added to the room's enemies' parent) counted.
func _room(hero: Vector3) -> void:
	_knob(&"fused/strike", 0.0)
	_knob(&"creep/speed", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"regroup_room"
	layout.size = HALF * 2.0
	layout.player_spawn = Vector2(0.0, 9.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	await physics_frames(2)
	_player.health.invulnerable = true
	_flashes = 0
	_arena.child_entered_tree.connect(func(node: Node) -> void:
		if node.name == AuraLook.BURST_NAME or String(node.name).begins_with("@Node3D"):
			_flashes += 1)


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, _arena.nav)
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func _on_a_wall(at: Vector3) -> bool:
	var inner := HALF - Vector2.ONE * Fused.WALL_OFF
	return is_equal_approx(absf(at.x), inner.x) or is_equal_approx(absf(at.z), inner.y)


func test_alone_he_grows_out_nearer_the_fight() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var creep := _enemy(CREEP_SCENE, Vector3(12.0, 0.0, -8.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	var was := fused.global_position
	check(Flat.distance(was, creep.global_position) > fused.aura_radius(), "control: the creep out of his aura")
	await seconds(3.5)
	check_eq(fused.regroup.moves, 0, "33.2 his aura empty 3.5 s: he stays")
	await seconds(0.75)
	check(fused.regroup.moving(), "33.2 empty 4 s: he goes - under way at 4.25 s")
	check_eq(fused.regroup.moves, 0, "33.2 not counted till he grows out at the new spot")
	check(fused.visual.position.y < -0.1, "33.2 he sinks into the floor: %.2f" % fused.visual.position.y)
	check(fused.health.invulnerable, "33.2 under way he is not hit")
	check(not fused.has_aura(), "33.2 under way his aura is out")
	await seconds(1.0)
	check(not fused.regroup.moving(), "33.2 up again by 5.25 s")
	check_eq(fused.regroup.moves, 1, "33.2 one move counted")
	check_near(fused.visual.position.y, 0.0, "33.2 his look back on the floor", 0.01)
	check(not fused.health.invulnerable, "33.2 hit again once up")
	var now := fused.global_position
	check(now.distance_to(was) > 1.0, "33.2 he moved: %s -> %s" % [was.snappedf(0.1), now.snappedf(0.1)])
	check(_on_a_wall(now), "33.2 by a wall (the room has no machine): %s" % now.snappedf(0.1))
	check(Flat.distance(now, creep.global_position) <= fused.aura_radius(), "33.2 his aura holds the creep from there: %.1f m" % Flat.distance(now, creep.global_position))
	check(Flat.distance(now, _player.global_position) >= 5.0 - 0.01, "33.2 no nearer the hero than 5 m: %.1f" % Flat.distance(now, _player.global_position))
	check(Flat.distance(now, _player.global_position) < Flat.distance(was, _player.global_position), "33.2 nearer the hero than before")
	check(Flat.distance(now, creep.global_position) >= creep.body_radius + fused.body_radius, "33.2 not on the creep")
	check(_flashes >= 2, "33.2 a flash as he went and as he came: %d" % _flashes)
	await physics_frames(2)
	check(fused.aura_members.has(creep), "33.2 his aura holds the creep")
	return true


## Once in 8 s at most; never nearer the hero than 5 m (the creep at the hero's side).
func test_once_in_eight_seconds_and_five_metres_off_the_hero() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var creep := _enemy(CREEP_SCENE, Vector3(10.8, 0.0, 4.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	await seconds(5.25)
	check_eq(fused.regroup.moves, 1, "control: the first move")
	var first := fused.global_position
	check(Flat.distance(first, _player.global_position) >= 5.0 - 0.01, "33.2 5 m off the hero at least, the creep at his side: %.1f" % Flat.distance(first, _player.global_position))
	# Alone again at once: the creep gone far off.
	creep.global_position = Vector3(-12.0, 0.0, 8.0)
	await seconds(5.0)
	check_eq(fused.regroup.moves, 1, "33.2 alone again 5 s, 9.25 s in: no second move within 8 s of the first")
	await seconds(4.0)
	check_eq(fused.regroup.moves, 2, "33.2 the second move after 8 s")
	return true


func test_he_stays_with_no_one_to_heal_and_by_its_knob() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	await seconds(6.0)
	check_eq(fused.regroup.moves, 0, "33.2 no enemy in the room: nowhere to go, he stays")
	return true


## §8т.7: only fused left - none of them has anyone to heal: they stay for the hero, never off to each other.
func test_the_last_ones_stay_for_the_hero() -> bool:
	await _room(Vector3(10.0, 0.0, 4.0))
	var near := _enemy(FUSED_SCENE, Vector3(12.0, 0.0, 9.0), _player) as Fused
	var far := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	check(Flat.distance(near.global_position, far.global_position) > near.aura_radius(), "control: out of each other's auras")
	await seconds(near.tune(&"fused/regroup_sec") + 2.0)
	check_eq(near.regroup.moves + far.regroup.moves, 0, "§8т.7 both where they stood")
	check(not near.health.invulnerable and not far.health.invulnerable, "§8т.7 both may be hit")
	return true


## §8т.7: the last two in each other's auras heal each other - bare fists still fell both on tier 2, the hero stepping
## out of every strike of theirs.
func test_the_last_two_fall_to_bare_fists() -> bool:
	await _room(Vector3(0.0, 0.0, 4.0))
	Tuning.remove_modifiers(SOURCE)
	Tiers.apply_numbers(2)
	var left: Array[Fused] = [
		_enemy(FUSED_SCENE, Vector3(-4.0, 0.0, -8.0), _player) as Fused, _enemy(FUSED_SCENE, Vector3(4.0, 0.0, -8.0), _player) as Fused]
	await physics_frames(5)
	check(left[0].aura_members.has(left[1]) and left[1].aura_members.has(left[0]), "control: each in the other's aura")
	var healed := 0.0
	var spent := 0.0
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	while not left.is_empty() and spent < LAST_TWO * 2.0:
		var him := left[0]
		var before := him.health.hp
		var gap := him.global_position - _player.global_position
		gap.y = 0.0
		var near := him.body_radius + HERO_RADIUS + PUNCH
		# He walks out of a strike that has begun, back in after it.
		var wanted := him.tune(&"fused/reach") + 1.0 if him.is_winding_up() else near
		var step := clampf(gap.length() - wanted, -1.0, 1.0) * Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]) * tick
		_player.global_position += gap.normalized() * step
		_player.set_aim_override(gap)
		if gap.length() <= near + 0.3 and roundi(spent / tick) % 2 == 0:
			Input.action_press(&"punch")
		else:
			Input.action_release(&"punch")
		await physics_frames(1)
		spent += tick
		healed += maxf(him.health.hp - before, 0.0) if is_instance_valid(him) else 0.0
		left.assign(left.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not (one as Fused).health.is_dead()))
	print("  the last two: %.1f s, %.0f healed" % [spent, healed])
	check(left.is_empty() and spent <= LAST_TWO, "§8т.7 both down by bare fists in %.1f s, %d left" % [spent, left.size()])
	return true


## §8т.7: the room waits for his death - the hero walks to within a punch of every spot he may grow out at.
func test_the_hero_walks_up_to_every_spot_of_his() -> bool:
	await _room(Vector3(10.0, 0.0, 4.0))
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	var near := fused.body_radius + HERO_RADIUS + PUNCH
	var rooms := 0
	var seen := 0
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.tier_pool(path, 2):
			for seed in 2:
				var layout := RoomTemplates.make(id, seed == 1, null, seed)
				Workshops.lay(layout, 3, seed, false)
				var nav := RoomNav.new(layout, HERO_RADIUS)
				var from := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
				var spots := fused.regroup.spots(layout)
				rooms += 1
				seen += spots.size()
				var out: Array[Vector2] = []
				for spot: Vector2 in spots:
					var way := nav.find_path(from, Vector3(spot.x, 0.0, spot.y))
					if way.is_empty() or Vector2(way[-1].x, way[-1].z).distance_to(spot) > near:
						out.append(spot)
				check(out.is_empty(), "§8т.7 %s seed %d: out of his reach %s" % [id, seed, out])
	check(rooms >= 10 and seen >= 100, "control: %d rooms, %d spots" % [rooms, seen])
	return true


func test_pinned_off_he_stays() -> bool:
	_knob(&"fused/regroup_sec", 0.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	_enemy(CREEP_SCENE, Vector3(12.0, 0.0, -8.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	check_near(fused.tune(&"fused/regroup_sec"), 0.0, "control: the knob 0")
	await seconds(6.0)
	check_eq(fused.regroup.moves, 0, "33.2 fused/regroup_sec 0: he stays")
	return true


## The run log's room record: each fused where he stood (x, z), the second he died in, his moves;
## -1 for one alive.
func test_the_log_keeps_the_fused() -> bool:
	await _room(Vector3(10.0, 0.0, 4.0))
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	metrics.begin_room()
	var dies := _enemy(FUSED_SCENE, Vector3(3.0, 0.0, -4.0), _player) as Fused
	var lives := _enemy(FUSED_SCENE, Vector3(-6.0, 0.0, 5.0), _player) as Fused
	await physics_frames(1)
	metrics.tick(1.0, true)
	metrics.tick(1.5, true)
	dies.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE, _player))
	metrics.tick(0.5, true)
	var record: Array = metrics.room_record().get("fused", [])
	metrics.detach()
	check_eq(record.size(), 2, "33.6 both in the room's record: %s" % [record])
	if record.size() == 2:
		check_eq(record[0]["at"], [3.0, -4.0], "33.6 where the first stood")
		check_near(float(record[0]["died_sec"]), 2.5, "33.6 the second he died in", 0.01)
		check_eq(record[1]["at"], [-6.0, 5.0], "33.6 where the second stood")
		check_near(float(record[1]["died_sec"]), -1.0, "33.6 alive: -1")
		check_eq(int(record[1]["moves"]), 0, "33.6 his moves (33.2)")
	check(is_instance_valid(lives), "control")
	return true
