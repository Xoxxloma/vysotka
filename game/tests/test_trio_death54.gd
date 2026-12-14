## Task 54 (docs/tasks/54_trio_death.md; the author, 14 Dec 2026: «сейчас трехликая убегает -
## давай сделаем что она просто умирает на месте, добавим ей анимацию смерти и все»; rules
## §7а.9). In the real game (main.tscn, her room by run/start_at_boss):
## - her last blow: she stays where she stood (to task 53 she was dragged to the room's chute -
##   every check of her place here is red on that code), nothing of hers hurts the hero from
##   then on (her boiling water under him dried, her blow in its windup never lands), her body's
##   shape off;
## - down: she is no live enemy of the room, her figure lies in the room as her body - on the
##   floor, with no body or area of physics in it - till the room goes; behind her a wall, she
##   falls another way, her head in the room;
## - her trophy by her body, not in it; the door open, the tier won, as before;
## - the next room and the next run have no body of hers.
## Read by the code's names: Boss (is_falling, perform, tune), boss_death.gd's BODY_GROUP,
## RunDirector.trophy_pickup(), Door.is_open().
extends "res://tests/qa/qa_base.gd"

const DEATH := preload("res://enemies/boss_death.gd")
## «Не больше чем на шаг» (the lead's task): her place at her fall off the one she stood on.
const A_STEP := 0.5
## Her lying figure: its head no higher than this over the floor (standing: 2.5 m).
const LYING_HEAD := 1.0
## Her trophy off every part of her body (m) and no further from where she stood.
const TROPHY_OFF := 0.8
const TROPHY_NEAR := 4.0
const RUN := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"run/start_tier": 1.0, &"run/start_at_boss": 1.0, &"boss/intro": 0.0,
	&"boss/own_moves": 0.0, &"boss/switch_sec_1": 1000.0,
	&"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"env/count_max": 0.0, &"player/max_hp": 5000.0, &"player/hurt_invuln": 0.0, &"trophy/drop": 1.0,
}

var _fell_at: Array[Vector3] = []


func _start(run_seed: int) -> Boss:
	MetaStore.path = qa_meta_path("death54")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)
	await start_main(run_seed, RUN)
	no_hit_stop()
	await physics_frames(5)
	_fell_at.clear()
	if not Events.boss_fell.is_connected(_on_fell):
		Events.boss_fell.connect(_on_fell)
	return _her()


func _done() -> void:
	if Events.boss_fell.is_connected(_on_fell):
		Events.boss_fell.disconnect(_on_fell)
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _on_fell(boss: Node3D) -> void:
	_fell_at.append(boss.global_position if is_instance_valid(boss) else Vector3.INF)


func _her() -> Boss:
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Boss:
			return enemy as Boss
	return null


func _bodies() -> Array:
	return tree.get_nodes_in_group(DEATH.BODY_GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


## Her last blow, then the game goes on until she is down (Events.boss_fell) and a moment more.
func _fall(boss: Boss) -> void:
	kill(boss)
	var until := clock.now + boss.tune(&"boss/fall_glitch") + boss.tune(&"boss/death_sec") + 2.0
	while _fell_at.is_empty() and clock.now < until:
		await physics_frames(1)
	await physics_frames(10)


## The parts of her lying figure the model has places for (head, hands, hips, back), the world.
func _parts(body: Node) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node in body.find_children("At_*", "BoneAttachment3D", true, false):
		out.append((node as Node3D).global_position)
	return out


func test_her_last_blow_she_stays_and_hurts_no_more() -> bool:
	var boss := await _start(54001)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await _done()
		return true
	place_player(boss.global_position + Vector3(0.0, 0.0, 3.0))
	await physics_frames(3)
	# Her boiling water: he stands in a puddle of it, it burns him while she lives.
	boss.perform(Boss.BOIL)
	await game_seconds(boss.tune(&"boss/cook/boil_windup") + boss.tune(&"boss/cook/boil_warn") + 0.3)
	var puddles := WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.source == boss and not puddle.is_wet())
	check(not puddles.is_empty(), "control: her boiling water on the floor")
	if puddles.is_empty():
		await _done()
		return true
	var in_puddle := (puddles[0] as Node3D).global_position
	place_player(in_puddle)
	var burnt_from := player_hits.size()
	await game_seconds(1.2)
	check(player_hits.size() - burnt_from >= 2, "control: her boiling water burns him as he stands in it: %d hits" % (player_hits.size() - burnt_from))
	# Her blow from above in its windup, he before her, in its circle.
	boss.global_position = in_puddle + Vector3(0.0, 0.0, -1.8)
	boss.reset_physics_interpolation()
	await physics_frames(3)
	place_player(in_puddle)
	var stood := boss.global_position
	boss.perform(Boss.SLAM)
	await physics_frames(3)
	kill(boss)
	var hits_before := player_hits.size()
	check(is_instance_valid(boss) and boss.is_falling() and not boss.health.is_dead(), "§7а.9 her last blow: the finale's glitch first")
	await physics_frames(3)
	var shape := boss.get_node(^"CollisionShape3D") as CollisionShape3D
	check(shape.disabled, "task 54 from her last blow her body's shape is off: nothing of hers pushes him")
	var furthest := 0.0
	var until := clock.now + boss.tune(&"boss/fall_glitch") + boss.tune(&"boss/death_sec") + 2.0
	while _fell_at.is_empty() and clock.now < until:
		if is_instance_valid(boss):
			furthest = maxf(furthest, flat_distance(boss.global_position, stood))
		await physics_frames(1)
	check_eq(_fell_at.size(), 1, "§7а.9 she is down, told once")
	check(furthest < A_STEP, "task 54 she never leaves the spot through her finale: %.2f m at most" % furthest)
	if not _fell_at.is_empty():
		check(flat_distance(_fell_at[0], stood) < A_STEP, "task 54 down where she stood: %.2f m off" % flat_distance(_fell_at[0], stood))
	await game_seconds(3.0)
	check_eq(player_hits.size(), hits_before, "task 54 nothing of hers hurts him from her last blow on: %d hits more" % (player_hits.size() - hits_before))
	await _done()
	return true


func test_her_body_lies_in_the_room_no_enemy_and_no_obstacle() -> bool:
	var boss := await _start(54002)
	if boss == null:
		check(false, "control: the Trio in her room")
		await _done()
		return true
	var stood := boss.global_position
	place_player(stood + Vector3(0.0, 0.0, 3.5))
	await physics_frames(3)
	check(_bodies().is_empty(), "control: no body while she lives")
	await _fall(boss)
	check(not is_instance_valid(boss) or boss.is_queued_for_deletion() or boss.health.is_dead(), "she herself is gone, as every dead enemy")
	var live := tree.get_nodes_in_group(Enemy.GROUP).filter(func(node: Node) -> bool: return node is Boss and not node.is_queued_for_deletion())
	check(live.is_empty() and _her() == null, "task 54 she is no live enemy of the room")
	var bodies := _bodies()
	check_eq(bodies.size(), 1, "task 54 her body lies in the room")
	if bodies.size() != 1:
		await _done()
		return true
	var body := bodies[0] as Node3D
	check(body.is_inside_tree() and arena.is_ancestor_of(body), "in the room's own tree (it goes with the room)")
	check(body.is_in_group(CharacterVisual.CORPSES_GROUP), "a corpse, as every body left")
	check(flat_distance(body.global_position, stood) < A_STEP, "task 54 where she stood: %.2f m off" % flat_distance(body.global_position, stood))
	check(body.find_children("*", "CollisionObject3D", true, false).is_empty(), "task 54 no body or area of physics in it: it holds and hurts nobody")
	var parts := _parts(body)
	check(parts.size() >= 4, "control: her model's places in her body: %d" % parts.size())
	for part in parts:
		check(part.y < LYING_HEAD, "task 54 she lies: a part of her %.2f m over the floor" % part.y)
	var shown := body.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return (node as MeshInstance3D).is_visible_in_tree())
	check(not shown.is_empty(), "task 54 her figure is drawn: %d meshes" % shown.size())
	# The hero walks through where she lies: nothing stops him.
	var across := stood + Vector3(0.0, 0.0, -1.0)
	place_player(stood + Vector3(-2.5, 0.0, -1.0))
	await physics_frames(2)
	hold(move_action(Vector3.RIGHT))
	await game_seconds(1.2)
	release_all()
	check(player.global_position.x > across.x + 1.0, "task 54 he walks across her body: from x %.1f to %.1f" % [across.x - 2.5, player.global_position.x])
	# As before: the tier won, her trophy, the door.
	check_eq(director.state, RunDirector.State.CLEARED, "§8с.1 the run goes on")
	var trophy: AugmentPickup = director.trophy_pickup()
	check(trophy != null, "§8щ.1 her trophy lies")
	if trophy != null:
		check(flat_distance(trophy.global_position, stood) <= TROPHY_NEAR, "task 54 by her body: %.2f m from where she stood" % flat_distance(trophy.global_position, stood))
		for part in parts:
			check(flat_distance(trophy.global_position, part) >= TROPHY_OFF, "task 54 not in her body: %.2f m from a part of her" % flat_distance(trophy.global_position, part))
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check(not open.is_empty(), "§8с.1 her door open")
	# The next room has no body of hers.
	if not open.is_empty() and await walk_through((open[0] as Door).kind):
		await physics_frames(5)
		check(_bodies().is_empty(), "task 54 her body goes with her room: %d left on %s" % [_bodies().size(), room_label()])
	await _done()
	return true


func test_a_wall_behind_her_she_falls_another_way() -> bool:
	var boss := await _start(54003)
	if boss == null:
		check(false, "control: the Trio in her room")
		await _done()
		return true
	# By the far wall, the hero on the room's side of her: away from him is the wall.
	var half := arena.layout.size * 0.5
	var spot := Vector2.INF
	var x := -half.x + 2.0
	while x <= half.x - 2.0 and spot == Vector2.INF:
		var at := Vector2(x, -half.y + 1.3)
		if arena.layout.is_free(at, 1.0) and arena.layout.is_free(at + Vector2(0.0, 3.5), 0.6):
			spot = at
		x += 0.5
	check(spot != Vector2.INF, "control: a free spot by the far wall")
	if spot == Vector2.INF:
		await _done()
		return true
	boss.global_position = arena.to_global(Vector3(spot.x, 0.0, spot.y))
	boss.reset_physics_interpolation()
	place_player(boss.global_position + Vector3(0.0, 0.0, 3.5))
	await physics_frames(3)
	var stood := boss.global_position
	await _fall(boss)
	var bodies := _bodies()
	check_eq(bodies.size(), 1, "control: her body")
	if bodies.size() == 1:
		var parts := _parts(bodies[0])
		check(parts.size() >= 4, "control: her model's places in her body: %d" % parts.size())
		var room := Rect2(-half, arena.layout.size).grow(-0.2)
		for part in parts:
			var local := arena.to_local(part)
			check(room.has_point(Vector2(local.x, local.z)), "task 54 no part of her in the wall: %s (the room %s)" % [Vector2(local.x, local.z), room])
		check(flat_distance((bodies[0] as Node3D).global_position, stood) < A_STEP, "and still where she stood")
	await _done()
	return true


func test_the_next_run_has_no_body_of_hers() -> bool:
	var boss := await _start(54004)
	if boss == null:
		check(false, "control: the Trio in her room")
		await _done()
		return true
	await _fall(boss)
	check_eq(_bodies().size(), 1, "control: her body lies")
	_fell_at.clear()
	await reload(54005, RUN)
	no_hit_stop()
	await physics_frames(5)
	check(_bodies().is_empty(), "task 54 a new run in the same tree: no body of the run before")
	var again := _her()
	check(again != null and not again.is_falling() and not again.health.is_dead(), "and she stands in her room again")
	await _done()
	return true


func test_her_fall_has_its_knob_and_its_clip() -> bool:
	var boss := await _start(54006)
	if boss == null or boss.look == null:
		check(boss != null, "control: the Trio in her room")
		await _done()
		return true
	check_near(Tuning.default_of(&"boss/death_sec"), 1.45, "task 54 `boss/death_sec` 1.45: her fall at the clip's own pace")
	check_near(Tuning.default_of(&"boss/fall_glitch"), 1.5, "§7а.9 the finale's glitch as it was")
	check(boss.look.animation_player.has_animation(BossLook.DEATH_CLIP), "task 54 her death's clip on her skeleton")
	kill(boss)
	await game_seconds(boss.tune(&"boss/fall_glitch") + 0.3)
	check(is_instance_valid(boss) and String(boss.look.current_action()) == BossLook.DEATH_CLIP, "task 54 the glitch over, she plays her death: %s" % (boss.look.current_action() if is_instance_valid(boss) else "gone"))
	await _done()
	return true


## How far her hips go over the floor through her death's window in `clip`, m.
func _hips_way(look: BossLook, clip: Animation) -> float:
	var hips := look.skeleton.find_bone(BossLook.HIPS)
	var from: Vector3 = (MixamoClip.pose_at(clip, look.skeleton, BossLook.DEATH_WINDOW.x)[hips] as Transform3D).origin
	var to: Vector3 = (MixamoClip.pose_at(clip, look.skeleton, BossLook.DEATH_WINDOW.y)[hips] as Transform3D).origin
	var way := look.skeleton.global_transform.basis * (to - from)
	return Vector2(way.x, way.z).length()


## Her soles stay where she stood, her body falls back from them - whoever was made before her.
## A healer's look pins the hips of the clip the cache holds (her death is borrowed from the
## healer's file): read from the cache, her soles slid and her lying body was dragged back in a
## run, but not in her room alone (the probe's frames, .logs/game-developer-3/t54/d54).
func test_her_death_s_clip_is_the_same_after_a_healer_was_made() -> bool:
	var boss := await _start(54007)
	if boss == null or boss.look == null:
		check(boss != null, "control: the Trio in her room")
		await _done()
		return true
	var look := boss.look
	var to_model := ArtModel.to_root(look.skeleton, look.model)
	var to_skeleton := look.animation_player.get_node(look.animation_player.root_node).get_path_to(look.skeleton)
	var alone := _hips_way(look, look._death_clip(to_model, to_skeleton))
	var healer := spawn(&"support", boss.global_position + Vector3(6.0, 0.0, 4.0))
	await physics_frames(3)
	check(is_instance_valid(healer), "control: a healer made")
	var cached := MixamoClip.retarget(load(BossLook.DEATH_FILE) as PackedScene, look.skeleton, to_model, to_skeleton, MixamoClip.HIPS_ALL, BossLook.DEATH_SOURCE)
	var after := _hips_way(look, look._death_clip(to_model, to_skeleton))
	check(alone > 1.0, "task 54 her hips land a step and more behind her soles: %.2f m" % alone)
	check_near(after, alone, "task 54 the same after a healer was made", 0.01)
	check(_hips_way(look, cached) < alone - 0.3, "control: the cache's clip is pinned by the healer's look: %.2f m against %.2f" % [_hips_way(look, cached), alone])
	await _done()
	return true

