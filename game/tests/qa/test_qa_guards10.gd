## Acceptance, rules 8c.13-14 (task 10, D-045; 58b3cbc, 3ab9ddb, df8b51d R-46):
## the enemies to be broken through, in the drum's loop (preset 7) only.
## With rules 8ya-d.5 and the critic's 8ya-d.5b (task 25 §5, game-developer-3's 6e7806a): 10
## counted blows of the fists break the armour too (a swing once on each it struck, the strong
## strike 3), the plates crack at 5 and 8; the loader's armour in front only (180°).
## 13: the brute's armour - the fists (punches and the strong strike) deal him x0.25
##     (`brute/armor_fist_scale`); a shot of the drum that touched him breaks it
##     (damage, stun or push; «Панцирь» on the hero does not), and so does a hazard
##     the hero knocked him into while he goes faster than 1.5 m/s (a switchboard, a
##     pipe, a barrel, a cylinder, an edge or a pit - though it does not hurt him);
##     a wall does not; broken, never back; plates on him that fly off.
## 14: a shield in front of `elite/shield_share` 0.5 of the elites - 120 deg: the
##     fists from there deal nothing and push nothing; a shot of the drum, a blow
##     from outside the arc or an enemy knocked into her faster than 6 m/s breaks it.
##
## The code (game-developer's slice 10.1, 2bc0cc4): Guards, BruteArmor (Brute.armor(),
## is_intact(), plates()), EliteShield (Enemy.guard_of, is_intact(), is_shown()),
## Enemy.give_shield(), face(), Events.guard_broken(enemy, guard, cause). Until the
## code holds `brute/armor_fist_scale`, PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
## The loop without the tier: the guards are the loop's (R-46).
const LOOP := {
	&"drum/preset": 7.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
	&"brute/hp": 5000.0, &"brute/damage": 0.0, &"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
	&"creep/hp": 5000.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
}
const ARMOR_SCALE := 0.25
## game-developer2's plates' models on the brute's bones (rules 8g.7).
const PLATES_ON_BONES := "const PLATES_MODEL := \"res://art/characters/brute/armor/plates.glb\""
## Rules 8g.7 (R-63, 2be45aa: the concept the author passed): five plates - the chest,
## the belly, both shoulders, the left forearm (Mixamo's bones).
const PLATE_BONES: Array[String] = ["mixamorig_Spine2", "mixamorig_Spine1", "mixamorig_LeftArm", "mixamorig_RightArm", "mixamorig_LeftForeArm"]
const PLATES_MIN := 5
const PLATES_MAX := 5
## Rules 8ya-d.5 (the author's task 25 §5): 10 blows of the fists counted break the armour, the
## strong strike counts 3, the cracks at 5 and 8; 8ya-d.5b: the loader's armour in front, 180°.
const ARMOR_HITS_KEY := "brute/armor_hits"
const ARMOR_ARC_KEY := "loader/armor_arc_deg"
const ARMOR_HITS := 10
const STRIKE_COUNTS := 3
const CRACK_2 := 8
const FISTS_CAUSE := &"fists"
const LOADER_SCENE := "res://enemies/loader.tscn"

var broken: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	broken = []
	if not Events.guard_broken.is_connected(_on_broken):
		Events.guard_broken.connect(_on_broken)
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _on_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	broken.append([enemy, guard, cause, clock.now])


func _teardown() -> void:
	if Events.guard_broken.is_connected(_on_broken):
		Events.guard_broken.disconnect(_on_broken)
	await finish()


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## An enemy of `role` at `at`, stepped in; `shield`: an elite with a shield.
func _enemy(role: StringName, at: Vector3, shield: bool = false) -> Enemy:
	var enemy: Enemy
	if shield:
		enemy = ROLE_SCENES[role].instantiate()
		enemy.setup(null, arena.nav)
		enemy.make_elite()
		enemy.call(&"give_shield")
		enemy.position = Vector3(at.x, 0.0, at.z)
		waves.add_child(enemy)
		waves.call(&"_track", enemy)
	else:
		enemy = spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## The nodes of `nodes` still there and drawn.
static func _seen(nodes: Array) -> Array:
	return nodes.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node3D).is_visible_in_tree())


## How the armour shows while it holds. Rules 8g.8 (task 12, game-developer2's
## d902c29; 8c.13 had steel plates on him): the stand-in plates hidden till the plates'
## models (8g.7), a metal sheen marks the armoured brute. Rules 8g.7 once the models are
## on his bones (game-developer2's line PLATES_ON_BONES; the models 90c1e0e): steel
## plates on the bones of his chest, shoulders and left forearm (the right is the
## piston), no sheen any more.
func _check_marked(armor: Node) -> void:
	var plates: Array = armor.call(&"plates")
	if code_holds(PLATES_ON_BONES):
		var bones: Dictionary = {}
		for plate: Node3D in plates:
			check(plate.is_visible_in_tree(), "§8g.7 the plate %s seen on him" % plate.name)
			var walker: Node = plate.get_parent()
			while walker != null and not walker is BoneAttachment3D:
				walker = walker.get_parent()
			check(walker != null, "§8g.7 the plate %s on a bone of his" % plate.name)
			if walker != null:
				bones[String((walker as BoneAttachment3D).bone_name)] = true
		check(plates.size() >= PLATES_MIN and plates.size() <= PLATES_MAX, "§8g.7 (R-63) %d-%d plates: %d" % [PLATES_MIN, PLATES_MAX, plates.size()])
		for bone: String in PLATE_BONES:
			check(bones.has(bone), "§8g.7 a plate on %s (the chest, the belly, the shoulders, the left forearm): %s" % [bone, bones.keys()])
		check(not bones.has("mixamorig_RightForeArm") and not bones.has("mixamorig_RightHand"), "§8g.7 none on the right forearm - the piston: %s" % [bones.keys()])
		check(not bool(armor.call(&"is_shining")) and _seen(armor.call(&"sheen")).is_empty(), "§8g.8 with the plates on, no sheen")
		return
	check(_seen(plates).is_empty(), "§8g.8 no stand-in plate is seen on him: %d of %d" % [_seen(plates).size(), plates.size()])
	check(bool(armor.call(&"is_shining")) and not _seen(armor.call(&"sheen")).is_empty(), "§8g.8 a metal sheen marks the armoured brute")


## The brute's model (his look's), or null.
static func _model_of(brute: Node) -> Node:
	for node in brute.find_children("*", "", true, false):
		if node is CharacterVisual:
			return (node as CharacterVisual).model
	return null


func _broken_of(enemy: Node3D) -> Array:
	return broken.filter(func(b: Array) -> bool: return b[0] == enemy)


func _armor(brute: Node) -> Node:
	return brute.call(&"armor") if brute.has_method(&"armor") else null


## Turns the hammer to the chamber of `module` (the loop's drum of step 3: the
## wave, the lunge, the stun, the chain, the arson, the casing) by Q, then charges it.
func _to_module(module: StringName) -> bool:
	for k in 8:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await physics_frames(1)
		if drum.drum.module_at(drum.drum.shot_chamber(true)) == module:
			return true
		await tap(&"drum_click")
		await game_seconds(0.45)
	return false


## The drum out of charge: Q with two chambers loaded (8c.9), its pause waited out.
func _uncharge() -> void:
	if not drum.is_ready():
		return
	await tap(&"drum_click")
	await game_seconds(0.45)


## 13: armoured, a punch 10 -> 2.5, the uncharged strike 12 -> 3; a push into a wall
## breaks nothing; a shot breaks it - then a punch is 10; plates, then none.
func test_the_armour_takes_the_fists_to_a_quarter_till_a_shot_breaks_it() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.13: the brute's armour"):
		return true
	await _setup(10301)
	var brute := await _enemy(&"brute", _ahead(1.7))
	var armor := _armor(brute)
	check(armor != null and bool(armor.call(&"is_intact")), "§8c.13 the brute comes armoured in the loop")
	if armor == null:
		await _teardown()
		return true
	_check_marked(armor)
	# The drum out of charge: a strike is the fists' only (the loop's drum of step 3 here).
	await _uncharge()
	check(not drum.is_ready(), "control: the drum out of charge")
	var hp := hp_of(brute)
	await tap(&"punch")
	await game_seconds(0.3)
	check_near(hp - hp_of(brute), 10.0 * ARMOR_SCALE, "§8c.13 a punch 10 x 0.25 = 2.5 on the armour", 0.001)
	await game_seconds(0.5)
	brute.global_position = _ahead(1.7)
	brute.clear_knockback()
	place_player(HERO)
	await physics_frames(2)
	hp = hp_of(brute)
	await tap(&"grab")
	await game_seconds(0.5)
	check_near(hp - hp_of(brute), 12.0 * ARMOR_SCALE, "§8c.13 the uncharged strike 12 x 0.25 = 3 on the armour", 0.001)
	# Task 25 §5 (8ya-d.5, game-developer-3's 6e7806a): 10 counted fist blows break it, the strong
	# strike counts 3 - a punch and a strike are 4 of 10: not yet.
	check(bool(armor.call(&"is_intact")), "§8c.13, §8яд.5 a punch and a strike (4 counted of 10) do not break it yet")
	# Into a wall (nobody's push, 6 m/s): the slam, the armour holds (df8b51d).
	var wall_at := Vector3(-3.0, 0.0, -6.0)
	var walls := player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(HERO + Vector3.UP, HERO + Vector3.UP + Vector3.FORWARD * 30.0, Layers.WORLD)
	var hit_wall := walls.intersect_ray(ray)
	if not hit_wall.is_empty():
		wall_at = Vector3(hit_wall["position"].x, 0.0, hit_wall["position"].z)
		brute.global_position = wall_at + Vector3.BACK * 1.5
		brute.clear_knockback()
		await physics_frames(2)
		brute.apply_knockback(Vector3.FORWARD * 24.0)
		await game_seconds(0.8)
		check(bool(armor.call(&"is_intact")), "§8c.13 (df8b51d) a wall does not break the armour")
	check(_broken_of(brute).is_empty(), "§8c.13 nothing broke it yet: %s" % [_broken_of(brute)])
	await _teardown()
	return true


## One press of `action` (the punch, or the grab's button for the strong strike) on `enemy`
## stood `distance` m ahead at `degrees`, the hero at HERO aiming at it; `wait` s after the
## press (a punch's series reset: past `fists/combo_window` 0.6). The damage it took.
func _press_on(enemy: Enemy, action: StringName, wait: float, distance: float = 1.7, degrees: float = 0.0) -> float:
	enemy.global_position = _ahead(distance, degrees)
	enemy.clear_knockback()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var hp := hp_of(enemy)
	await tap(action)
	await game_seconds(wait)
	return hp - hp_of(enemy)


func _hits(armor: Node) -> int:
	return int(armor.call(&"hits"))


## §8яд.5 (task 25 §5, game-developer-3's 6e7806a): 10 counted blows of the fists break the
## brute's armour (CAUSE_FISTS) - a punch 1, the strong strike 3 (uncharged: a charged one's
## shot breaks it anyway); x0.25 each, the 10th too, whole after; its cracks at 5 and 8 (and
## they spark); its bar's cells the blows it still holds. Real presses, the drum out of charge.
func test_ten_blows_of_the_fists_break_the_armour() -> bool:
	if not awaits(ARMOR_HITS_KEY, "rules 8ya-d.5: the armour broken by the fists"):
		return true
	await _setup(10311)
	var brute := await _enemy(&"brute", _ahead(1.7))
	var armor := _armor(brute)
	check(armor != null and bool(armor.call(&"is_intact")), "control: the brute armoured in the loop")
	if armor == null:
		await _teardown()
		return true
	check_eq(int(armor.call(&"cells_left")), ARMOR_HITS, "§8яд.5 its bar's 10 cells")
	await _uncharge()
	check(not drum.is_ready(), "control: the drum out of charge")
	var dealt := await _press_on(brute, &"grab", 0.8)
	check_near(dealt, 12.0 * ARMOR_SCALE, "§8яд.5 the uncharged strike x0.25 on the armour: 3", 0.001)
	check_eq(_hits(armor), STRIKE_COUNTS, "§8яд.5 the strong strike counts 3")
	check_eq(int(armor.call(&"crack_stage")), 0, "§8яд.5 three: no cracks")
	await _press_on(brute, &"punch", 0.9)
	check_eq(_hits(armor), STRIKE_COUNTS + 1, "§8яд.5 a punch counts 1: 4")
	check_eq(int(armor.call(&"crack_stage")), 0, "§8яд.5 four: no cracks")
	dealt = await _press_on(brute, &"punch", 0.9)
	check_near(dealt, 10.0 * ARMOR_SCALE, "§8яд.5 the 5th blow x0.25: 2.5", 0.001)
	check_eq(int(armor.call(&"crack_stage")), 1, "§8яд.5 five: the plates cracked")
	check(bool(armor.call(&"is_sparking")), "§8яд.5 the cracks spark")
	for i in 3:
		await _press_on(brute, &"punch", 0.9)
	check_eq(_hits(armor), CRACK_2, "control: 8 counted")
	check_eq(int(armor.call(&"crack_stage")), 2, "§8яд.5 eight: cracked more")
	await _press_on(brute, &"punch", 0.9)
	check(bool(armor.call(&"is_intact")), "§8яд.5 nine: it holds")
	check_eq(int(armor.call(&"cells_left")), 1, "§8яд.5 one cell left")
	check(_broken_of(brute).is_empty(), "§8яд.5 nothing broke it yet: %s" % [_broken_of(brute)])
	dealt = await _press_on(brute, &"punch", 0.9)
	check_near(dealt, 10.0 * ARMOR_SCALE, "§8яд.5 the 10th blow itself x0.25: 2.5", 0.001)
	check(not bool(armor.call(&"is_intact")), "§8яд.5 the 10th blow breaks it")
	check_eq(int(armor.call(&"cells_left")), 0, "§8яд.5 no cells left")
	var causes := _broken_of(brute).map(func(b: Array) -> StringName: return b[2])
	check_eq(causes, [FISTS_CAUSE], "§8яд.5 broken once, by the fists")
	dealt = await _press_on(brute, &"punch", 0.9)
	check_near(dealt, 10.0, "§8яд.5 broken: a punch whole", 0.001)
	await _teardown()
	return true


## §8яд.5: one swing that struck two brutes counts once on each.
func test_a_swing_counts_once_on_each_brute() -> bool:
	if not awaits(ARMOR_HITS_KEY, "rules 8ya-d.5: a swing counted once"):
		return true
	await _setup(10312)
	# Within the fists' 110° and 2.2 m, 1.35 m apart (their bodies clear of each other).
	var left := await _enemy(&"brute", _ahead(1.6, -25.0))
	var right := await _enemy(&"brute", _ahead(1.6, 25.0))
	left.global_position = _ahead(1.6, -25.0)
	right.global_position = _ahead(1.6, 25.0)
	left.clear_knockback()
	right.clear_knockback()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var hp := [hp_of(left), hp_of(right)]
	await tap(&"punch")
	await game_seconds(0.9)
	check(hp_of(left) < hp[0] and hp_of(right) < hp[1], "control: the swing struck both: %.1f, %.1f" % [hp[0] - hp_of(left), hp[1] - hp_of(right)])
	check_eq(_hits(_armor(left)), 1, "§8яд.5 one swing counts once on the one")
	check_eq(_hits(_armor(right)), 1, "§8яд.5 and once on the other")
	await _teardown()
	return true


## §8яд.5б (the critic): the loader's armour in front only - a punch from its front cut x0.25
## and counted; from behind whole and not counted. The loader without a target (it does not
## turn to the hero), turned by hand.
func test_the_loader_s_armour_in_front_only() -> bool:
	if not awaits_text("class_name Loader", "rules 8ya-d.5b: the loader's armour"):
		return true
	if not awaits(ARMOR_ARC_KEY, "rules 8ya-d.5b: the loader's armour in front only"):
		return true
	await _setup(10313)
	var loader := (load(LOADER_SCENE) as PackedScene).instantiate() as Enemy
	loader.setup(null, arena.nav)
	loader.position = _ahead(1.7)
	waves.add_child(loader)
	waves.call(&"_track", loader)
	var until := clock.now + 1.5
	while not loader.is_active() and clock.now < until:
		await physics_frames(1)
	var armor := _armor(loader)
	check(armor != null and bool(armor.call(&"is_intact")), "control: the loader armoured in the loop")
	if armor == null:
		await _teardown()
		return true
	loader.face(Vector3.LEFT)
	var dealt := await _press_on(loader, &"punch", 0.9)
	check(loader.facing.dot(Vector3.LEFT) > 0.7, "control: it faced the hero: %s" % loader.facing)
	check_near(dealt, 10.0 * ARMOR_SCALE, "§8яд.5б a punch from its front x0.25", 0.001)
	check_eq(_hits(armor), 1, "§8яд.5б and counted")
	loader.face(Vector3.RIGHT)
	dealt = await _press_on(loader, &"punch", 0.9)
	check(loader.facing.dot(Vector3.RIGHT) > 0.7, "control: its back to the hero: %s" % loader.facing)
	check_near(dealt, 10.0, "§8яд.5б a punch on its back whole", 0.001)
	check_eq(_hits(armor), 1, "§8яд.5б and not counted")
	check(bool(armor.call(&"is_intact")), "§8яд.5б its armour holds")
	await _teardown()
	return true


## 13: a shot that touched him breaks it - the wave (damage and push), the stun, the
## chain; «Панцирь» on the hero does not; broken, a punch deals 10 and it never comes
## back; the plates fly off and are gone.
func test_a_shot_of_the_drum_breaks_the_armour_the_casing_does_not() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.13: a shot breaks the armour"):
		return true
	for module: StringName in [&"casing", &"wave", &"stun", &"chain"]:
		await _setup(10302)
		var brute := await _enemy(&"brute", _ahead(3.5))
		var armor := _armor(brute)
		check(await _to_module(module), "control: «%s» under the hammer" % module)
		place_player(HERO)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		var shots := fired.size()
		var plates_on: Array = armor.call(&"plates") if armor != null else []
		var model_before := _model_of(brute)
		await tap(&"grab")
		await game_seconds(0.6)
		check(fired.size() > shots and fired[-1].get("module") == module, "control: «%s» fired with the strike" % module)
		if module == &"wave" and code_holds(PLATES_ON_BONES):
			# Rules 8g.7 (R-63): the plates leave his bones and fly as debris; he stays in
			# his own model; the debris gone in 3-4 s.
			check(not plates_on.is_empty(), "control: plates on him before the shot")
			var flown := plates_on.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not brute.is_ancestor_of(p) and (p as Node3D).is_visible_in_tree())
			check_eq(flown.size(), plates_on.size(), "§8g.7 every plate off his bones, flying, seen")
			check(_model_of(brute) == model_before and model_before != null, "§8g.7 he stays in his own model")
		if module == &"casing":
			check(armor != null and bool(armor.call(&"is_intact")), "§8c.13 «Панцирь» on the hero does not break the armour")
		else:
			check(armor != null and not bool(armor.call(&"is_intact")), "§8c.13 a shot that touched him breaks the armour: %s" % module)
			var cause: Array = _broken_of(brute)
			check(cause.size() == 1 and cause[0][1] == &"armor" and cause[0][2] == &"shot", "§8c.13/§8c.17 broken by the shot: %s" % [cause])
		if module == &"wave":
			await game_seconds(1.0)
			check(armor != null and (armor.call(&"plates") as Array).is_empty(), "§8c.13 the plates flew off and are gone")
			if armor != null:
				check(not bool(armor.call(&"is_shining")) and _seen(armor.call(&"sheen")).is_empty(), "§8g.8 broken, the metal sheen is gone too")
			if code_holds(PLATES_ON_BONES):
				await game_seconds(3.5)
				check(_seen(plates_on).is_empty(), "§8g.7 (R-63) the debris gone in 3-4 s: %d left" % _seen(plates_on).size())
			brute.global_position = _ahead(1.7)
			brute.clear_knockback()
			place_player(HERO)
			await physics_frames(2)
			var hp := hp_of(brute)
			await tap(&"punch")
			await game_seconds(0.3)
			check_near(hp - hp_of(brute), 10.0, "§8c.13 broken: a punch deals 10 whole", 0.001)
			await game_seconds(6.0)
			check(not bool(armor.call(&"is_intact")), "§8c.13 broken, it never comes back")
		await _teardown()
	return true


## A room with a switchboard (test_qa_hazards10's way).
func _room_with_panel() -> EnvTarget:
	for run_seed in range(3810, 3850):
		await _setup(run_seed, {&"env/count_min": 4.0, &"env/count_max": 4.0, &"env/pipe_period": 1000.0})
		for target in EnvTargets.targets(arena):
			if target.kind == EnvTarget.KIND_PANEL:
				return target
		await _teardown()
	return null


## 13 (58b3cbc): knocked by the hero into a switchboard while he goes faster than
## 1.5 m/s - broken by the hazard, though it does not hurt him; the first punch
## (0.75 m/s) does not; nobody's push (6 m/s on him) does not.
func test_a_hazard_the_hero_knocked_him_into_breaks_the_armour() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.13: a hazard breaks the armour"):
		return true
	for row: Array in [["punch", false], ["push", false], ["strike", true]]:
		var target := await _room_with_panel()
		check(target != null, "control: a room with a switchboard")
		if target == null:
			return true
		var inward := Vector3(target.inward.x, 0.0, target.inward.y).normalized()
		var spot := Vector3(target.global_position.x, 0.0, target.global_position.z)
		var brute := await _enemy(&"brute", spot + inward * 1.2)
		var armor := _armor(brute)
		await _uncharge()
		place_player(brute.global_position + inward * 1.8)
		aim(-inward)
		await physics_frames(2)
		var hits := hits_on(brute).size()
		match String(row[0]):
			"punch":
				await tap(&"punch")
			"strike":
				await tap(&"grab")
			"push":
				# Nobody's push of 6 m/s on him (24 x his 0.25): past the 1.5 m/s, not the hero's.
				brute.apply_knockback(-inward * 24.0)
		await game_seconds(0.8)
		check(String(row[0]) == "push" or hits_on(brute).size() > hits, "control: the %s landed" % row[0])
		check_eq(armor != null and not bool(armor.call(&"is_intact")), row[1], "§8c.13 (58b3cbc) the brute sent into the switchboard by %s: the armour %s" % [row[0], "broken" if row[1] else "holds"])
		if row[1]:
			var cause: Array = _broken_of(brute)
			check(cause.size() == 1 and cause[0][2] == &"hazard", "§8c.13/§8c.17 broken by the hazard: %s" % [cause])
		await _teardown()
	return true


## 14: a shielded elite facing the hero - a punch and the strike from in front and
## from 55 deg off deal nothing and push nothing; from 65 deg and from behind the blow
## lands and breaks the shield.
func test_the_elite_s_shield_holds_120_deg_in_front() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.14: the elite's shield"):
		return true
	for row: Array in [[0.0, "punch", true], [55.0, "punch", true], [0.0, "strike", true], [65.0, "punch", false], [180.0, "punch", false]]:
		await _setup(10303)
		var elite := await _enemy(&"creep", _ahead(1.5), true)
		var shield: Node = elite.call(&"guard_of", global_script(&"EliteShield"))
		check(shield != null and bool(shield.call(&"is_intact")) and bool(shield.call(&"is_shown")), "§8c.14 the elite has a shield, seen")
		await _uncharge()
		# The hero `row[0]` deg off the elite's front, 1.5 m away, aiming at her.
		var front := Vector3.LEFT
		elite.face(front)
		await physics_frames(1)
		var from := elite.global_position + front.rotated(Vector3.UP, deg_to_rad(float(row[0]))) * 1.5
		place_player(from)
		aim_at(elite.global_position)
		elite.face(front)
		await physics_frames(2)
		var hp := hp_of(elite)
		var at := elite.global_position
		await tap(&"punch" if row[1] == "punch" else &"grab")
		await game_seconds(0.5)
		var covered: bool = row[2]
		if covered:
			check_near(hp_of(elite), hp, "§8c.14 a %s %.0f deg off her front deals nothing" % [row[1], row[0]], 0.001)
			check(flat_distance(elite.global_position, at) < 0.05, "§8c.14 and pushes nothing (%.2f m)" % flat_distance(elite.global_position, at))
			check(shield != null and bool(shield.call(&"is_intact")), "§8c.14 the shield holds")
		else:
			check(hp_of(elite) < hp, "§8c.14 a %s %.0f deg off her front lands" % [row[1], row[0]])
			check(shield != null and not bool(shield.call(&"is_intact")), "§8c.14 and breaks the shield")
			var cause: Array = _broken_of(elite)
			check(cause.size() == 1 and cause[0][1] == &"shield" and cause[0][2] == &"behind", "§8c.14 broken from outside the arc: %s" % [cause])
			# Never back: from the front now the punch lands.
			await game_seconds(0.6)
			place_player(elite.global_position + front * 1.5)
			aim_at(elite.global_position)
			elite.face(front)
			await physics_frames(2)
			hp = hp_of(elite)
			await tap(&"punch")
			await game_seconds(0.4)
			check(hp_of(elite) < hp, "§8c.14 broken, a punch from the front lands")
		await _teardown()
	return true


## 14: a shot of the drum that touched her breaks it; a creep knocked into her
## faster than 6 m/s breaks it, slower not.
func test_a_shot_or_a_creep_knocked_into_her_breaks_the_shield() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.14: what breaks the shield"):
		return true
	for row: Array in [["shot", 0.0, true], ["knocked", 9.0, true], ["slow", 4.0, false]]:
		await _setup(10304)
		var elite := await _enemy(&"creep", _ahead(3.5), true)
		elite.face(Vector3.LEFT)
		var shield: Node = elite.call(&"guard_of", global_script(&"EliteShield"))
		if row[0] == "shot":
			check(await _to_module(&"wave"), "control: the wave under the hammer")
			place_player(HERO)
			aim(Vector3.RIGHT)
			await tap(&"grab")
			await game_seconds(0.6)
		else:
			var creep := await _enemy(&"creep", elite.global_position + Vector3.LEFT * (elite.body_radius + 0.4 + 0.9))
			creep.apply_knockback(Vector3.RIGHT * float(row[1]))
			await game_seconds(0.6)
		var broke: bool = row[2]
		check_eq(shield != null and not bool(shield.call(&"is_intact")), broke, "§8c.14 %s: the shield %s" % [row[0], "breaks" if broke else "holds"])
		if broke:
			var cause: Array = _broken_of(elite)
			check(cause.size() == 1 and cause[0][2] == (&"shot" if row[0] == "shot" else &"knocked"), "§8c.14 its cause: %s" % [cause])
		await _teardown()
	return true


## 14, R-46: `elite/shield_share` of the elites the waves bring are shielded - 0.5 of
## 160 (binomially), none at 0, all at 1, none outside the loop.
func test_half_the_elites_come_shielded_in_the_loop_only() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.14: the share of shields"):
		return true
	var scene: PackedScene = ROLE_SCENES[&"creep"]
	for row: Array in [[7.0, 0.5, 160], [7.0, 0.0, 40], [7.0, 1.0, 40], [1.0, 1.0, 40]]:
		await _setup(10305, {&"drum/preset": row[0], &"elite/shield_share": row[1]})
		var shielded := 0
		var shield_script := global_script(&"EliteShield")
		for i in int(row[2]):
			var enemy: Node = waves.call(&"_spawn_enemy", scene, _ahead(6.0, float(i % 12) * 30.0), true)
			if enemy != null:
				if enemy.call(&"guard_of", shield_script) != null:
					shielded += 1
				enemy.queue_free()
			if i % 20 == 19:
				await physics_frames(1)
		var share := float(shielded) / float(row[2])
		if row[0] == 7.0 and row[1] == 0.5:
			# 3.3 sigma of 160 draws: +-0.13.
			check(absf(share - 0.5) <= 0.13, "§8c.14 half the elites shielded: %d of %d" % [shielded, row[2]])
		elif row[0] == 7.0:
			check_near(share, float(row[1]), "§8c.14 elite/shield_share %.0f: %d of %d" % [row[1], shielded, row[2]])
		else:
			check_eq(shielded, 0, "§8c.14/R-46 outside the loop no elite is shielded")
		await _teardown()
	return true


## Rules 8g.8: the metal sheen marks the armoured brute - one without armour (outside
## the loop, R-46) shows none.
func test_a_brute_without_armour_has_no_sheen() -> bool:
	await _setup(10307, {&"drum/preset": 1.0})
	var brute := await _enemy(&"brute", _ahead(3.0))
	check(_armor(brute) == null, "control: outside the loop the brute has no armour")
	if code_holds(PLATES_ON_BONES):
		# Rules 8g.7: with the plates' models there is no sheen at all; the plates are the
		# armour's - none on a brute without armour.
		var plates := brute.find_children("plate_*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and (n as Node3D).is_visible_in_tree())
		check(plates.is_empty(), "§8g.7 no armour plates on a brute without armour: %d" % plates.size())
		await _teardown()
		return true
	var meta: StringName = global_script(&"BruteArmor").get_script_constant_map().get("SHEEN_META", &"")
	check(meta != &"", "control: the sheen's mark")
	var shining := brute.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and n.has_meta(meta) and (n as Node3D).is_visible_in_tree())
	check(shining.is_empty(), "§8g.8 no metal sheen on a brute without armour: %d" % shining.size())
	await _teardown()
	return true


## The point nearest the tier room's centre with `clear` m of floor round it.
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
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


## 17: the armour broken by the shot - in the room's record {guard armor, cause
## shot, role brute} and in the tier's counts guards.armor.shot.
func test_the_record_says_what_broke_the_armour() -> bool:
	if not awaits("brute/armor_fist_scale", "rules 8c.17: what broke the armour"):
		return true
	await _setup(10306, {&"run/rewards": 1.0, &"run/structure": 1.0})
	# The narrow rooms of the vent (game-developer2's vent_ducts, chambers of 6 x 6)
	# have no 3.5 m round a spot: the brute stands within what is clear.
	var spot := Vector3.INF
	var clear := 0.0
	for room: float in [4.5, 3.5, 2.5, 2.0]:
		spot = _open_spot(room)
		if spot.is_finite():
			clear = room
			break
	check(spot.is_finite(), "control: open floor in the tier's room")
	if not spot.is_finite():
		await _teardown()
		return true
	place_player(spot)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	# Within the wave's 5 m, inside the clear circle (its body 0.6 m).
	var brute := await _enemy(&"brute", spot + Vector3.RIGHT * minf(3.5, clear - 0.6))
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"grab")
	await game_seconds(0.6)
	var armor := _armor(brute)
	check(armor != null and not bool(armor.call(&"is_intact")), "control: the wave broke the armour")
	var log := main.get(&"run_log") as RunLog
	var rooms: Array = log.snapshot().get("rooms", [])
	var room: Dictionary = rooms[-1] if not rooms.is_empty() else {}
	var entries: Array = room.get("guards_broken", [])
	check(entries.size() == 1 and entries[0].get("guard") == "armor" and entries[0].get("cause") == "shot" and entries[0].get("role") == "brute",
		"§8c.17 the room's record: the brute's armour broken by a shot: %s" % [entries])
	var counts: Dictionary = log.tier_snapshot().get("guards", {})
	check_eq(int((counts.get("armor", {}) as Dictionary).get("shot", 0)), 1, "§8c.17 the tier's count: armour broken by a shot once: %s" % [counts])
	await _teardown()
	return true
