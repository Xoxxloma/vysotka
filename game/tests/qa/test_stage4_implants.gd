## Stage 4 spot check: one implant of each group on the real playground scene
## (real player, weapons and dummies), driven by key and mouse events.
## Rules: docs/features/implants/design.md.
extends "res://tests/qa/stage1_case.gd"


## Applies an implant the way RunState.take() does.
func _take(id: StringName) -> ImplantDef:
	var implant := ImplantDb.find(id)
	if implant == null:
		failures.append("there is no implant `%s`" % id)
		return null
	implant.apply()
	return implant


## Presses dash and reports whether a dash started within `ticks`.
func _dash_starts(ticks: int = 4) -> bool:
	press(&"dash")
	var started := false
	for i in ticks:
		await physics_frames(1)
		if i == 1:
			release(&"dash")
		if player.is_dashing():
			started = true
			break
	release(&"dash")
	return started


func _wait_dash_end() -> void:
	for i in 120:
		if not player.is_dashing():
			return
		await physics_frames(1)


func test_extended_magazine_adds_room_but_no_rounds() -> bool:
	if not await start_game():
		return true
	var reported: Array[Vector2i] = []
	listen(Events.ammo_changed, func(current: int, maximum: int) -> void: reported.append(Vector2i(current, maximum)))
	check_eq(gun.ammo, 6, "control: six rounds before the implant")
	if _take(&"extended_mag") == null:
		return true
	await physics_frames(2)
	check_eq(gun.max_ammo(), 9, "the magazine holds three more")
	check_eq(gun.ammo, 6, "but no round is handed out")
	check(not reported.is_empty() and reported.back() == Vector2i(6, 9), "the change is announced as 6/9, got %s" % [reported])

	# The extra room is real: a melee hit fills the seventh round.
	var target := dummies[1]
	await place_player(target.global_position.x, target.global_position.z + 1.5)
	if not await aim_at(target.global_position):
		return true
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 2)
	check_eq(gun.ammo, 7, "a melee hit fills the new room")
	return true


func test_subdermal_armour_adds_two_hp_and_heals_by_two() -> bool:
	if not await start_game():
		return true
	check_near(player.health.max_hp, 6.0, "control: six hp before the implant")
	check(player_hit(2.0), "control: the player took two damage")
	check_near(player.health.hp, 4.0, "control: four hp left")
	var implant := _take(&"subdermal")
	if implant == null:
		return true
	await physics_frames(2)
	check_near(player.health.max_hp, 8.0, "rule 7: the maximum grows by two")
	check_near(player.health.hp, 6.0, "rule 7: and the player is healed by the same two")
	check(not player.health.is_dead(), "the player is alive")
	implant.remove()
	await physics_frames(2)
	check_near(player.health.max_hp, 6.0, "without the implant the maximum is six again")
	check(player.health.hp <= 6.0, "and hp does not stay above it (%s)" % player.health.hp)
	return true


func test_second_wind_gives_two_dashes_in_a_row() -> bool:
	if not await start_game():
		return true
	await place_player(-8.0, 3.0)
	if not await aim_at(Vector3(8.0, 0.0, 3.0)):
		return true
	check_eq(player.get_max_dash_charges(), 1, "control: one dash charge before the implant")
	if _take(&"second_wind") == null:
		return true
	await physics_frames(2)
	check_eq(player.get_max_dash_charges(), 2, "the implant gives a second charge")
	check_eq(player.get_dash_charges(), 2, "and it is ready")

	check(await _dash_starts(), "the first dash starts")
	await _wait_dash_end()
	check(await _dash_starts(), "the second dash starts right after the first, without the cooldown")
	await _wait_dash_end()
	check_eq(player.get_dash_charges(), 0, "both charges are spent")
	check(not await _dash_starts(), "a third dash right away does not start")
	# One charge comes back per cooldown.
	await physics_frames(ticks_for(tuned(&"player/dash_cooldown")))
	check(player.get_dash_charges() >= 1, "a charge comes back after player/dash_cooldown")
	check(await _dash_starts(), "and can be used")
	check(is_inside_room(player.global_position), "the player is still inside the room")
	return true


func test_blade_dash_goes_through_an_enemy_cuts_it_and_returns_a_round() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(3):
		return true
	var target := dummies[1]
	await place_player(target.global_position.x, target.global_position.z + 1.6)
	if not await aim_at(target.global_position):
		return true
	if _take(&"blade_dash") == null:
		return true
	var cuts: Array[HitInfo] = []
	listen(Events.enemy_hit, func(_enemy: Node3D, hit: HitInfo) -> void: cuts.append(hit))
	var player_hp := player.health.hp
	check(await _dash_starts(), "control: the dash starts")
	await _wait_dash_end()
	await physics_frames(2)
	check(player.global_position.z < target.global_position.z - BODY_RADIUS, "the dash goes through the enemy (player z %s, enemy z %s)" % [player.global_position.z, target.global_position.z])
	check_eq(cuts.size(), 1, "rule 8: one hit on the enemy for one dash")
	if cuts.size() == 1:
		check_eq(cuts[0].kind, HitInfo.KIND_DASH, "the hit is a dash hit")
	check_near(target.health.hp, tuned(&"dummy/hp") - 2.0, "the dash deals two damage")
	check_eq(gun.ammo, 4, "rule 8: and returns a round like a melee hit")
	check_near(player.health.hp, player_hp, "the player is not hurt")
	check(not player.health.invulnerable, "the dash i-frames are over")

	# The body is solid again after the dash: walking back into the dummy stops at it.
	var gap_after_dash := flat(player.global_position).distance_to(flat(target.global_position))
	check(gap_after_dash >= BODY_RADIUS * 2.0 - WALL_SLACK, "the dash does not end inside the enemy (gap %s)" % gap_after_dash)
	press(&"move_down")
	await physics_frames(60)
	release_all()
	check(player.global_position.z < target.global_position.z, "after the dash the enemy body blocks walking again")
	return true


## A cutting dash into an enemy that stands against a wall cannot come out on the
## other side: the player ends at the wall and the enemy is pushed out in front
## of it. Whatever happens, nobody is left stuck or inside the other.
func test_blade_dash_into_an_enemy_at_the_wall_leaves_the_player_free() -> bool:
	if not await start_game():
		return true
	if _take(&"blade_dash") == null:
		return true
	var target := dummies[1]
	var bounds := arena.get_bounds()
	target.global_position = Vector3(0.0, 0.0, bounds.position.y + BODY_RADIUS + 0.05)
	target.reset_physics_interpolation()
	await physics_frames(2)
	await place_player(0.0, target.global_position.z + 2.0)
	if not await aim_at(target.global_position):
		return true
	check(await _dash_starts(), "control: the dash starts")
	await _wait_dash_end()
	await physics_frames(10)
	check(not player.is_dashing(), "the dash ends")
	check(player.global_position.is_finite() and is_inside_room(player.global_position), "the player is inside the room, at %s" % player.global_position)
	check(is_inside_room(target.global_position), "the dummy is inside the room, at %s" % target.global_position)
	check_eq(player.collision_layer, Layers.PLAYER_BODY, "the body of the player is solid again")
	var gap := flat(player.global_position).distance_to(flat(target.global_position))
	check(gap >= BODY_RADIUS * 2.0 - WALL_SLACK, "the two bodies do not stay inside each other (gap %s)" % gap)
	check_near(target.health.hp, tuned(&"dummy/hp") - 2.0, "the enemy was cut once")
	# Not stuck: the player walks away along the wall.
	var from := player.global_position
	press(&"move_left")
	await physics_frames(60)
	release_all()
	check(player.global_position.x < from.x - 3.0, "the player can walk away (moved %s m)" % (from.x - player.global_position.x))
	return true
