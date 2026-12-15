## Rules §8яш.1 (task 64.10, the author: «если столкновение скажем со стеной наносило бы урон
## это была бы еще одна из стратегий - толкать врагов в стены»; his pick 1+2, the lead's
## numbers): the wall's blow grows with the speed into the wall - 30 at 6 m/s, +1 a m/s
## over it, 45 at most - and stuns 1 s, once a push. An enemy flown into another at 6 m/s
## or faster (against the other's own push) hits both by that speed, each once, stunned;
## the one hit is not pushed on. A boss is no part of it. Seen and heard: dust, cracks and
## crumbs on the floor at the wall's foot (task 65.2), the number (smaller, 65.1), a
## hit-stop of 0.06 s, the body's sound; counted in the record (the profile's slams, a
## kill «wall»). Numbers are the task's, not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const FLIGHT := preload("res://enemies/enemy_flight.gd")
const LOOK := preload("res://art/wall_slam_look.gd")
const SOURCE := &"test_wall_slam64"
## A 20 x 20 m room, its walls' inner faces at x = ±10 and z = ±10.
const CREEP_RADIUS := 0.4
const CREEP_HP := 500.0
const THRESHOLD := 6.0
const BASE := 30.0
const PER_SPEED := 1.0
const MOST := 45.0
const STUN := 1.0
const STOP := 0.06

var _arena: Arena
var _player: Player
var _slams: Array[HitInfo] = []
var _slammed: Array[Node3D] = []


func _begin(size: Vector2 = Vector2(20.0, 20.0)) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, CREEP_HP)
	var layout := RoomLayout.new()
	layout.id = &"wall_slam64_room"
	layout.size = size
	layout.player_spawn = Vector2(0.0, 8.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(8.0, 0.0, 8.0)
	add_node(_player)
	_slams = []
	_slammed = []
	Events.wall_slammed.connect(_on_slammed)


func cleanup() -> void:
	if Events.wall_slammed.is_connected(_on_slammed):
		Events.wall_slammed.disconnect(_on_slammed)
	Tuning.remove_modifiers(SOURCE)
	super()


func _on_slammed(enemy: Node3D, hit: HitInfo) -> void:
	_slammed.append(enemy)
	_slams.append(hit)


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


## A plain 1 of the hero's that pushes along `direction` at `speed`.
func _punch(enemy: Enemy, direction: Vector3, speed: float) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, direction.normalized(), speed))


static func _want(speed: float) -> float:
	return minf(BASE + PER_SPEED * maxf(speed - THRESHOLD, 0.0), MOST)


func _tagged(tag: StringName) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for hit in _slams:
		if hit.tag == tag:
			out.append(hit)
	return out


func test_the_knobs_of_the_task() -> bool:
	_begin()
	var creep := _creep(Vector3.ZERO)
	await physics_frames(1)
	var want := {&"enemy/wall_slam_speed": THRESHOLD, &"enemy/wall_slam_damage": BASE, &"enemy/wall_slam_per_speed": PER_SPEED,
		&"enemy/wall_slam_max": MOST, &"enemy/wall_slam_stun": STUN}
	for key: StringName in want:
		check_near(creep.tune(key), float(want[key]), "§8яш.1 `%s`" % key)
	var feel := FeelDirector.new()
	check_near(float(feel.TUNING_DEFAULTS[&"feel/wall_slam_stop"]), STOP, "§8яш.1 a hit-stop of 0.06 s")
	feel.free()
	return true


## 2 cm off a wall the push meets it at its own speed: 6.5, 10, 16 and 30 m/s - 30.5, 34,
## 40 and 45 (the most); the strong strike's 16 m/s - «about 40».
func test_the_blow_grows_with_the_speed_to_45() -> bool:
	_begin()
	var rows := [[6.5, Vector3(10.0 - CREEP_RADIUS - 0.02, 0.0, -6.0), Vector3.RIGHT],
		[10.0, Vector3(-10.0 + CREEP_RADIUS + 0.02, 0.0, -6.0), Vector3.LEFT],
		[16.0, Vector3(-4.0, 0.0, -10.0 + CREEP_RADIUS + 0.02), Vector3.FORWARD],
		[30.0, Vector3(4.0, 0.0, 10.0 - CREEP_RADIUS - 0.02), Vector3.BACK]]
	var creeps: Array[Enemy] = []
	for row: Array in rows:
		creeps.append(_creep(row[1]))
	await physics_frames(3)
	for index in rows.size():
		_punch(creeps[index], rows[index][2], rows[index][0])
	await seconds(0.3)
	for index in rows.size():
		var speed: float = rows[index][0]
		check_near(CREEP_HP - 1.0 - creeps[index].health.hp, _want(speed), "§8яш.1 %.1f m/s into the wall: %.1f" % [speed, _want(speed)], 0.6)
	check_eq(_tagged(Enemy.WALL_TAG).size(), 4, "one wall's blow each")
	return true


## Stunned 1 s by the wall (was 0.6 s).
func test_the_wall_stuns_1_s() -> bool:
	_begin()
	var creep := _creep(Vector3(10.0 - CREEP_RADIUS - 0.02, 0.0, 0.0))
	await physics_frames(3)
	_punch(creep, Vector3.RIGHT, 12.0)
	await physics_frames(2)
	check_eq(_slams.size(), 1, "control: slammed at once")
	check(creep.is_stunned(), "§8яш.1 stunned")
	await seconds(STUN - 0.15)
	check(creep.is_stunned(), "§8яш.1 still at 0.85 s")
	await seconds(0.3)
	check(not creep.is_stunned(), "§8яш.1 and up after 1 s")
	return true


## One flown into another at 12 m/s: both take 30 + 6 = 36 (by the push against the
## other's), both stunned 1 s, once each; the one hit is not pushed on; the flier is
## spent - no wall's blow later in the same push.
func test_a_body_flown_into_another_hits_both() -> bool:
	_begin()
	var flier := _creep(Vector3(0.0, 0.0, 0.0))
	var hit := _creep(Vector3(2.0 * CREEP_RADIUS + 0.12, 0.0, 0.0))
	await physics_frames(3)
	var from := hit.global_position
	_punch(flier, Vector3.RIGHT, 12.0)
	await physics_frames(3)
	var bumps := _tagged(FLIGHT.BUMP_TAG)
	var bumped := _tagged(FLIGHT.BUMPED_TAG)
	check_eq(bumps.size(), 1, "§8яш.1 the flier's blow, once")
	check_eq(bumped.size(), 1, "§8яш.1 the blow of the one it flew into, once")
	check(_slammed.has(flier) and _slammed.has(hit), "both named")
	if bumps.size() == 1 and bumped.size() == 1:
		check(bumps[0].amount >= BASE + 4.5 and bumps[0].amount <= _want(12.0) + 0.01, "§8яш.1 by the speed at the bump (about 36): %.1f" % bumps[0].amount)
		check_near(bumped[0].amount, bumps[0].amount, "§8яш.1 the same formula on both", 0.01)
		check(bumps[0].source == _player and bumped[0].source == _player, "of the one who pushed")
	check(flier.is_stunned() and hit.is_stunned(), "§8яш.1 both stunned")
	await seconds(0.5)
	check(hit.knockback_velocity().length() < 0.01, "§8яш.1 the one hit is not pushed on")
	# The flier's body leans on it as its push fades (no knock of its own): under a metre.
	check(Enemy.flat_distance(hit.global_position, from) < 1.0, "§8яш.1 nor carried off: %.2f m" % Enemy.flat_distance(hit.global_position, from))
	check(hit.is_stunned(), "§8яш.1 stunned at 0.5 s")
	await seconds(0.7)
	check(not hit.is_stunned() and not flier.is_stunned(), "§8яш.1 for 1 s")
	check_eq(_slams.size(), 2, "§8яш.1 once a push: nothing more")
	return true


## Under 6 m/s nothing; two pushed together along the same way (a finisher's arc) do not
## hit each other; flown into one of a wall - the flier is spent on the body.
func test_too_slow_or_together_no_bump() -> bool:
	_begin()
	var slow := _creep(Vector3(-6.0, 0.0, 0.0))
	var slow_target := _creep(Vector3(-6.0 + 2.0 * CREEP_RADIUS + 0.05, 0.0, 0.0))
	var one := _creep(Vector3(0.0, 0.0, 4.0))
	var two := _creep(Vector3(2.0 * CREEP_RADIUS + 0.05, 0.0, 4.0))
	await physics_frames(3)
	_punch(slow, Vector3.RIGHT, 5.0)
	_punch(one, Vector3.RIGHT, 12.0)
	_punch(two, Vector3.RIGHT, 12.0)
	await seconds(0.3)
	check(not _slammed.has(slow) and not _slammed.has(slow_target), "§8яш.1 5 m/s: no bump")
	check(not _slammed.has(one) and not _slammed.has(two), "§8яш.1 flying together at 12 m/s: no bump")
	return true


## A creep flown into the Triple-Faced: no new harm of a boss's - neither hers nor the
## creep's (her shield's rule is her own, §7а.4).
func test_no_bump_with_a_boss() -> bool:
	_begin(Vector2(24.0, 18.0))
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"boss/own_moves", Tuning.Op.SET, 0.0)
	_player.global_position = Vector3(0.0, 0.0, 7.0)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = Vector3(4.0, 0.0, -4.0)
	add_node(boss)
	await physics_frames(3)
	var creep := _creep(boss.global_position + Vector3.LEFT * (boss.body_radius + CREEP_RADIUS + 0.15))
	await physics_frames(3)
	var hp := boss.health.hp
	_punch(creep, Vector3.RIGHT, 14.0)
	await seconds(0.3)
	check_near(boss.health.hp, hp, "§8яш.1 the boss takes nothing", 0.01)
	check(_slams.is_empty(), "§8яш.1 nor the creep a body's blow: %s" % [_slams.map(func(h: HitInfo) -> String: return "%s %.1f" % [h.tag, h.amount])])
	return true


## Seen (task 65.2: the star on the wall's face was not seen from the fight's camera):
## at the wall's foot a mark on the floor - dark cracks and pale crumbs, neutral grey
## (no red, no teal), out into the room past the body; it stays after the stun's 1 s
## and is gone by 4 s. The dust larger than a common puff, some of it darker. The
## number white, at most half a crit's (65.1, the author: «цифры слишком большие»).
func test_seen_dust_cracks_and_the_number() -> bool:
	_begin()
	var creep := _creep(Vector3(10.0 - CREEP_RADIUS - 0.02, 0.0, 2.0))
	await physics_frames(3)
	# Marks of the cases before (they stay 3.5 s) are not this one's.
	var earlier := get_tree_nodes(LOOK.CRACK_GROUP)
	_punch(creep, Vector3.RIGHT, 16.0)
	await physics_frames(2)
	var cracks := get_tree_nodes(LOOK.CRACK_GROUP).filter(func(node: Node) -> bool: return not earlier.has(node))
	check_eq(cracks.size(), 1, "§8яш.1 the mark at the wall")
	if cracks.size() == 1:
		var mark := cracks[0] as Node3D
		check_near(mark.global_position.x, 10.0, "at the wall's foot", 0.15)
		check_near(mark.global_position.z, 2.0, "where it hit", 0.3)
		var top := -INF
		var reach := 0.0
		var dark := 0
		var pale := 0
		for piece in mark.find_children("*", "MeshInstance3D", true, false):
			var mesh := piece as MeshInstance3D
			var box := mesh.global_transform * mesh.get_aabb()
			top = maxf(top, box.end.y)
			reach = maxf(reach, 10.0 - box.position.x)
			var colour := (mesh.material_override as StandardMaterial3D).albedo_color
			check(absf(colour.r - colour.b) < 0.06 and absf(colour.g - colour.b) < 0.06, "§8яш.1 grey, no signal colour: %s" % colour)
			if colour.get_luminance() < 0.3:
				dark += 1
			elif colour.get_luminance() > 0.5:
				pale += 1
		check(top < 0.06, "65.2 flat on the floor (not on the wall's face): top %.3f m" % top)
		check(reach >= 1.0, "65.2 out past the body into the room: %.2f m" % reach)
		check(dark >= 3 and pale >= 3, "65.2 dark cracks and pale crumbs (one reads on any floor): %d, %d" % [dark, pale])
	var numbers := get_tree_nodes(LOOK.NUMBER_GROUP)
	check_eq(numbers.size(), 1, "§8яш.1 the blow's number")
	if numbers.size() == 1 and not _slams.is_empty():
		var label := numbers[0] as Label3D
		check_eq(label.text, "%d" % roundi(_slams[0].amount), "its amount")
		check(Color(label.modulate, 1.0).is_equal_approx(Color.WHITE), "white like a crit's")
		var crit := Crit.show_number(creep, 2.0)
		var crit_high := crit.font_size * crit.pixel_size
		check(label.font_size * label.pixel_size <= crit_high * 0.5 + 0.001, "65.1 at most half a crit's: %.2f m against %.2f m" % [label.font_size * label.pixel_size, crit_high])
		crit.queue_free()
	var clouds := creep.get_parent().get_children().filter(func(node: Node) -> bool: return node is DustCloud)
	check(not clouds.is_empty(), "§8яш.1 a puff of dust")
	if not clouds.is_empty():
		_check_large_dust(clouds[0] as DustCloud)
	await seconds(2.2)
	check(cracks.size() == 1 and is_instance_valid(cracks[0]), "65.2 the mark stays after the stun (2.2 s)")
	await seconds(1.6)
	check(cracks.size() == 1 and not is_instance_valid(cracks[0]), "§8яш.1 short: the mark gone in 4 s")
	return true


## A bump: the same larger dust between the two (no wall: no mark).
func test_a_bump_raises_large_dust() -> bool:
	_begin()
	var flier := _creep(Vector3(0.0, 0.0, 0.0))
	_creep(Vector3(2.0 * CREEP_RADIUS + 0.12, 0.0, 0.0))
	await physics_frames(3)
	_punch(flier, Vector3.RIGHT, 12.0)
	await physics_frames(3)
	check_eq(_tagged(FLIGHT.BUMP_TAG).size(), 1, "control: the bump")
	var clouds := flier.get_parent().get_children().filter(func(node: Node) -> bool: return node is DustCloud)
	check_eq(clouds.size(), 1, "§8яш.1 a puff of dust where they met")
	if clouds.size() == 1:
		_check_large_dust(clouds[0] as DustCloud)
	check(get_tree_nodes(LOOK.CRACK_GROUP).all(func(node: Node) -> bool: return Enemy.flat_distance((node as Node3D).global_position, flier.global_position) > 3.0), "no wall, no mark")
	return true


## 65.2: larger than a common puff, and some of its puffs darker than the common grey.
func _check_large_dust(cloud: DustCloud) -> void:
	check(cloud.global_transform.basis.get_scale().x >= 1.4, "65.2 larger than a common puff: x%.2f" % cloud.global_transform.basis.get_scale().x)
	var darker := 0
	for puff in cloud.find_children("*", "MeshInstance3D", true, false):
		var colour := ((puff as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
		if colour.get_luminance() < Color(DustCloud.COLOR).get_luminance() - 0.2:
			darker += 1
	check(darker >= 1, "65.2 some puffs darker (seen on a light floor): %d" % darker)


## Heard: the body on concrete for the wall, the bodies colliding once for a bump; felt: 0.06 s.
func test_heard_and_felt() -> bool:
	_begin()
	var audio := AudioDirector.new()
	add_node(audio)
	var creep := _creep(Vector3.ZERO)
	var other := _creep(Vector3(1.0, 0.0, 0.0))
	await physics_frames(2)
	var thuds := audio.files.play_count(&"wall_slam")
	Events.wall_slammed.emit(creep, HitInfo.make(30.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 0.0, Enemy.WALL_TAG))
	check_eq(audio.files.play_count(&"wall_slam"), thuds + 1, "§8яш.1 the wall: a body on concrete")
	var knocks := audio.files.play_count(&"bodies_collide")
	Events.wall_slammed.emit(creep, HitInfo.make(36.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 0.0, FLIGHT.BUMP_TAG))
	Events.wall_slammed.emit(other, HitInfo.make(36.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, FLIGHT.BUMPED_TAG))
	check_eq(audio.files.play_count(&"bodies_collide"), knocks + 1, "§8яш.1 a bump: the bodies colliding, once for the two")
	check_eq(audio.files.play_count(&"wall_slam"), thuds + 1, "and no wall's thud")
	var feel := FeelDirector.new()
	add_node(feel)
	Events.wall_slammed.emit(creep, HitInfo.make(30.0, HitInfo.KIND_AREA, null, Vector3.LEFT, 0.0, Enemy.WALL_TAG))
	check(feel.is_hit_stopped(), "§8яш.1 a hit-stop")
	check(feel.hit_stop_left() <= STOP + 0.001 and feel.hit_stop_left() > STOP * 0.5, "§8яш.1 of 0.06 s: %.3f" % feel.hit_stop_left())
	feel.queue_free()
	await physics_frames(1)
	Engine.time_scale = 1.0
	return true


## Counted: the profile's slams by tag (count, damage) and a row each; a kill by a bump is «wall».
func test_counted_in_the_record() -> bool:
	_begin()
	var creep := _creep(Vector3.ZERO)
	await physics_frames(2)
	var host := RunLog.new()
	add_node(host)
	var profile: RefCounted = host.get(&"_profile")
	Events.wall_slammed.emit(creep, HitInfo.make(32.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 0.0, Enemy.WALL_TAG))
	Events.wall_slammed.emit(creep, HitInfo.make(36.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 0.0, FLIGHT.BUMP_TAG))
	Events.wall_slammed.emit(creep, HitInfo.make(36.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, FLIGHT.BUMPED_TAG))
	var slams: Dictionary = profile.call(&"room_record")["slams"]
	check_eq(slams.get("wall"), [1, 32.0], "§8яш.1 the walls: count and damage")
	check_eq(slams.get("bump"), [1, 36.0], "§8яш.1 the fliers")
	check_eq(slams.get("bumped"), [1, 36.0], "§8яш.1 the ones flown into")
	check_eq((profile.get(&"_rows")["slam"] as Array).size(), 3, "§8яш.1 a row each")
	for tag: StringName in [Enemy.WALL_TAG, FLIGHT.BUMP_TAG, FLIGHT.BUMPED_TAG]:
		check_eq(FightMetrics.kill_method(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0, tag)), "wall", "§8яш.1 a kill by %s: «wall»" % tag)
	host.queue_free()
	return true


func get_tree_nodes(group: StringName) -> Array[Node]:
	return _arena.get_tree().get_nodes_in_group(group) if is_instance_valid(_arena) else [] as Array[Node]
