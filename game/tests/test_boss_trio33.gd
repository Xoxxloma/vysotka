## Rules §8ян.8 (task 33.10, the author after the Brigade: «камни, которые
## падают с потолка, должны исчезать достаточно быстро; пятна кипятка должны
## быть больше; черпак в руке сделать больше — касается только черпака»): the
## cleaner's collapse chunk lies 2 s, then crumbles to dust in 0.3 s (no body,
## no block); the cook's boiling puddles 1.5 m, their steam as thick; her ladle
## x boss/cook/ladle_scale 1.5 and not she nor her other tools; the visible
## ladle never reaches past its blows' telegraphs.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_boss_trio33"
const HERO := Vector3(0.0, 0.0, 6.0)
const AT := Vector3(0.0, 0.0, 2.0)
## How far past a telegraph a corner of the ladle's box may stand (a box's
## corner is past the model's own surface).
const BOX_SLACK := 0.12

var _arena: Arena
var _player: Player
var _taken: Dictionary = {}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	for group: StringName in [WaterPuddle.GROUP, BossChunk.GROUP, BossKnife.KNIFE_GROUP]:
		if tree != null:
			for node in tree.get_nodes_in_group(group):
				node.queue_free()
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Her room (test_boss's), the hero, and her.
func _begin() -> Boss:
	_knob(&"player/hurt_invuln", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_taken.clear()
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken[hit.tag] = float(_taken.get(hit.tag, 0.0)) + hit.amount)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = AT
	add_node(boss)
	await physics_frames(3)
	return boss


func _run(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.health.heal(1000.0)


## The world corners of the boxes of `tool`'s meshes.
static func _corners(tool: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node in tool.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box := mesh.get_aabb()
		for i in 8:
			out.append(mesh.global_transform * box.get_endpoint(i))
	return out


## `tool`'s length along its own line (its +Y, the grip's way out), in metres of the world.
static func _length(tool: Node3D) -> float:
	var axis := tool.global_basis.y.normalized()
	var low := INF
	var high := -INF
	for corner in _corners(tool):
		var along := (corner - tool.global_position).dot(axis)
		low = minf(low, along)
		high = maxf(high, along)
	return high - low if high > low else 0.0


## The ladle's point farthest from her middle on the floor, now.
static func _far(boss: Boss, tool: Node3D) -> Vector3:
	var here := Enemy.flat(boss.global_position)
	var best := here
	for corner in _corners(tool):
		var flat := Vector3(corner.x, 0.0, corner.z)
		if flat.distance_to(here) > best.distance_to(here):
			best = flat
	return best


func _ladle(boss: Boss) -> Node3D:
	return (boss.get(&"_tools") as Dictionary).get(Boss.COOK) as Node3D


func test_the_numbers() -> bool:
	var boss: Boss = await _begin()
	check_near(boss.tune(&"boss/cleaner/collapse_block"), 2.0, "§8ян.8 a chunk lies 2 s (was 5)")
	check_near(boss.tune(&"boss/cook/boil_puddle_radius"), 1.5, "§8ян.8 the boiling puddles 1.5 m (was 1.0)")
	check_near(boss.tune(&"boss/cook/ladle_scale"), 1.5, "§8ян.8 the ladle x1.5")
	check_near(BossChunk.CRUMBLE_SEC, 0.3, "§8ян.8 then to dust in 0.3 s")
	return true


## A chunk lies its 2 s in the way, then crumbles: no body, no block, out of
## the chunks at once, its heap sunk in 0.3 s, the node gone with its dust.
func test_a_chunk_crumbles_after_2_s() -> bool:
	var boss: Boss = await _begin()
	var block := boss.tune(&"boss/cleaner/collapse_block")
	var chunk := BossChunk.new().setup(boss, Vector3(5.0, 0.0, -4.0), 0.2, 0.0, 0.8, block)
	_arena.add_child(chunk)
	var waited := 0.0
	while waited < 1.0 and not chunk.is_lying():
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(chunk.is_lying(), "control: it fell")
	check_eq(_arena.layout.blocks.size(), 1, "control: in the way")
	await _run(block - 0.15)
	check(chunk.is_lying() and _arena.layout.blocks.size() == 1, "§8ян.8 still in the way at %.2f s" % (block - 0.15))
	await _run(0.2)
	check(not chunk.is_lying() and chunk.is_crumbling(), "§8ян.8 crumbling after %.1f s" % block)
	check(_arena.layout.blocks.is_empty(), "§8ян.8 no block once it crumbles")
	check(not chunk.is_in_group(BossChunk.GROUP), "out of the chunks at once")
	var body := chunk.get_node_or_null(^"Body")
	check(body == null or body.is_queued_for_deletion(), "its body gone")
	await _run(BossChunk.CRUMBLE_SEC)
	var piece := chunk.get_node_or_null(^"Piece") as Node3D
	check(piece == null or not piece.visible, "§8ян.8 the heap gone to dust in 0.3 s")
	await _run(1.0)
	check(not is_instance_valid(chunk), "the node gone with its dust")
	return true


## The cook's boiling water leaves puddles of 1.5 m, their steam spread over
## them and as thick a square metre as over the old 1.0 m ones (§7а.12: thrown,
## they fall `boil_warn` after her throw).
func test_the_boiling_puddles_are_1_5_m() -> bool:
	var boss: Boss = await _begin()
	_player.global_position = AT + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	boss.become(Boss.COOK)
	boss.own_moves = false
	boss.perform(Boss.BOIL)
	await _run(boss.tune(&"boss/cook/boil_windup") + boss.tune(&"boss/cook/boil_warn") + 0.05)
	var puddles := WaterPuddle.all(boss)
	check(not puddles.is_empty(), "control: her puddles")
	for puddle in puddles:
		check_near(puddle.radius, 1.5, "§8ян.8 a boiling puddle 1.5 m")
		var steam := puddle.get_node_or_null(^"Steam") as CPUParticles3D
		check(steam != null, "its steam")
		if steam != null:
			check_near(steam.emission_box_extents.x, puddle.radius * 0.6, "the steam over the whole of it", 0.001)
			check(steam.amount >= roundi(14.0 * 1.5 * 1.5) - 1, "§8ян.8 as thick as over 1 m: %d puffs" % steam.amount)
	return true


## Her ladle 1.5 times as long as at ladle_scale 1, held at its handle's end as
## ever; she, her mop and her keys as they were.
func test_the_ladle_x1_5_and_not_she() -> bool:
	_knob(&"boss/cook/ladle_scale", 1.0)
	var plain: Boss = await _begin()
	plain.become(Boss.COOK)
	await physics_frames(3)
	var tools: Dictionary = plain.get(&"_tools")
	var ladle_before := _length(tools[Boss.COOK])
	var others_before := {Boss.CLEANER: _length(tools[Boss.CLEANER]), Boss.CONCIERGE: _length(tools[Boss.CONCIERGE])}
	var her_before := plain.look.model_scale if plain.look != null else 0.0
	check(ladle_before > 0.3, "control: her ladle's model (%.2f m)" % ladle_before)
	plain.queue_free()
	_arena.queue_free()
	_player.queue_free()
	await physics_frames(2)
	Tuning.remove_modifiers(SOURCE)
	var boss: Boss = await _begin()
	boss.become(Boss.COOK)
	await physics_frames(3)
	tools = boss.get(&"_tools")
	var ladle := _length(tools[Boss.COOK])
	check_near(ladle / maxf(ladle_before, 0.001), 1.5, "§8ян.8 the ladle x1.5: %.2f m against %.2f" % [ladle, ladle_before], 0.03)
	for who: StringName in others_before:
		check_near(_length(tools[who]), float(others_before[who]), "§8ян.8 %s's tool as it was" % who, 0.01)
	if boss.look != null:
		check_near(boss.look.model_scale, her_before, "§8ян.8 she as she was", 0.0001)
	# Held at its handle's end: the fist round the end, the ladle all ahead of it.
	var grip := (tools[Boss.COOK] as Node3D)
	var axis := grip.global_basis.y.normalized()
	var behind := INF
	for corner in _corners(grip):
		behind = minf(behind, (corner - grip.global_position).dot(axis))
	check(behind > -0.15, "held at its handle's end as ever: %.2f m behind the fist" % behind)
	return true


## The visible ladle never past its blows (§8ян.8: the blows reach as far as
## the new ladle): its farthest point through the series and the blow from
## above inside the series' arc's reach (ladle_range + her body, grown to it:
## 1.9) and the circle's far edge (her body + twice slam_radius). (The blow
## from above lands as the ladle comes down - before it, the old ladle's too:
## the lead's to judge, not this size's.)
func test_the_ladle_s_end_inside_its_telegraphs() -> bool:
	var boss: Boss = await _begin()
	var hero := AT + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = hero
	boss.become(Boss.COOK)
	await physics_frames(3)
	var tool := _ladle(boss)
	check(tool != null and not _corners(tool).is_empty(), "control: her ladle in her hand")
	if tool == null:
		return true
	var reach := boss.tune(&"boss/cook/ladle_range") + boss.body_radius
	var series := boss.tune(&"boss/cook/ladle_windup") + boss.tune(&"boss/cook/ladle_between") * (boss.tune(&"boss/cook/ladle_hits_max") - 1.0)
	boss.perform(Boss.LADLE)
	var farthest := 0.0
	var at_slam := Vector3.INF
	var slammed := 0.0
	var waited := 0.0
	while waited < series + boss.tune(&"boss/cook/slam_windup") + 0.3:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = hero
		_player.health.heal(1000.0)
		var far := _far(boss, tool)
		farthest = maxf(farthest, far.distance_to(Enemy.flat(boss.global_position)))
		if at_slam == Vector3.INF and float(_taken.get(Boss.SLAM_TAG, 0.0)) > slammed:
			at_slam = far
			slammed = float(_taken[Boss.SLAM_TAG])
	check(farthest > boss.body_radius, "control: the ladle out of her body (%.2f m)" % farthest)
	check(farthest <= reach + BOX_SLACK, "§8ян.8 the ladle's farthest %.2f m - the series reaches %.2f m" % [farthest, reach])
	check(at_slam != Vector3.INF, "control: the blow from above landed")
	var circle := boss.body_radius + 2.0 * boss.tune(&"boss/cook/slam_radius")
	check(farthest <= circle + BOX_SLACK, "§8ян.8 the blow from above's circle reaches %.2f m, the ladle %.2f" % [circle, farthest])
	return true


## 33.10b (the lead on 33.10's finding: the blow from above landed while the
## ladle was still up - 4.1 m off its circle, the clip bringing it down at her
## right): her windup plays her clip from the ladle's rise to its touch of the
## floor (BossLook.SLAM_CLIP) in its 0.5 s, held through the stuck window, her
## model turned meanwhile - at the blow's hit the ladle lies on the floor in its
## circle; in the windup it was up; the model back as the window ends.
func test_the_blow_from_above_lands_with_the_ladle() -> bool:
	var boss: Boss = await _begin()
	var hero := AT + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = hero
	boss.become(Boss.COOK)
	# Her blow from above alone (§7а.12: no move of her own after it).
	boss.own_moves = false
	await physics_frames(3)
	var tool := _ladle(boss)
	check(tool != null and not _corners(tool).is_empty(), "control: her ladle in her hand")
	if tool == null:
		return true
	check_near(boss.tune(&"boss/cook/slam_windup"), 0.5, "§7а its windup 0.5 s as before")
	boss.perform(Boss.SLAM)
	var highest := 0.0
	var at_hit := {}
	var waited := 0.0
	while waited < boss.tune(&"boss/cook/slam_windup") + 0.5 and at_hit.is_empty():
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = hero
		_player.health.heal(1000.0)
		var lowest := Vector3.INF
		for corner in _corners(tool):
			if corner.y < lowest.y:
				lowest = corner
		if float(_taken.get(Boss.SLAM_TAG, 0.0)) > 0.0:
			at_hit = {"low": lowest.y - boss.global_position.y, "at": Vector3(lowest.x, 0.0, lowest.z), "centre": boss.call(&"_slam_centre")}
		else:
			var top := -INF
			for corner in _corners(tool):
				top = maxf(top, corner.y - boss.global_position.y)
			highest = maxf(highest, top)
	check(not at_hit.is_empty(), "control: the blow from above landed")
	check(highest > 1.2, "control: in its windup the ladle up (%.2f m)" % highest)
	if not at_hit.is_empty():
		check(float(at_hit["low"]) <= 0.15, "33.10b at the hit the ladle on the floor: %.2f m over it" % float(at_hit["low"]))
		var off := (at_hit["at"] as Vector3).distance_to(at_hit["centre"] as Vector3)
		check(off <= boss.tune(&"boss/cook/slam_radius") + BOX_SLACK, "33.10b its touch in the circle: %.2f m from its middle, %.2f round" % [off, boss.tune(&"boss/cook/slam_radius")])
	check_near(rad_to_deg(boss.look.slam_turn()), BossLook.SLAM_TURN_DEG, "33.10b her model turned through the blow", 1.0)
	var stuck := boss.tune(&"boss/cook/slam_stuck")
	await _run(stuck * 0.5)
	check_near(rad_to_deg(boss.look.slam_turn()), BossLook.SLAM_TURN_DEG, "still turned in the stuck window", 1.0)
	# Her move after the window turns her model back (§7а.12: her own moves on again).
	boss.own_moves = true
	await _run(stuck * 0.5 + BossLook.SLAM_TURN_SEC + 0.1)
	check_near(boss.look.slam_turn(), 0.0, "33.10b back as the window ends", 0.001)
	check_near(boss.look.model.rotation.y, PI, "its model as it was", 0.001)
	return true
