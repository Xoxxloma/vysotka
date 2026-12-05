## Acceptance of the kamikaze's look (ae93bb1, game-developer): the art bible (the Bottom's cast) - «раздутый
## камикадзе с самодельной бомбой 2091 года на животе», chosen by the author 3 December
## (concept 3); its notes: the bomb's batteries with red lights, a detonator held in the
## hand, nothing on the back (not to be taken for the shooter). Its fuse and blast (rules
## 7) are test_qa_specials10's: here the look follows them.
## - drawn as a model, the bomb and its lights on its belly, the detonator in its right hand
##   before it - on its front, the side it walks to, none of it on its back;
## - its look follows its fuse: walking unlit, lit when the hero comes within 2.5 m, its
##   lights blinking quicker; after the blast no body is left.
##
## The code: KamikazeLook (res://art/kamikaze_look.gd; Visual/Look of the kamikaze scene;
## mode, detonator, lights, bomb_at(), blink_period(), RIGHT_HAND, BELLY). By path only.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name KamikazeLook"
const KAMIKAZE := "res://enemies/kamikaze.tscn"
const LOOK := "res://art/kamikaze_look.gd"
const HERO := Vector3(-3.0, 0.0, 2.0)
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0, &"drum/preset": 1.0}


func _setup(run_seed: int) -> void:
	await start_main(run_seed, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	await physics_frames(2)


func _kamikaze(at: Vector3, chase: bool) -> Enemy:
	var enemy: Enemy = (load(KAMIKAZE) as PackedScene).instantiate()
	enemy.setup(player if chase else null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	return enemy


static func _look_of(enemy: Node) -> Node3D:
	for node in enemy.find_children("*", "Node3D", true, false):
		var script := node.get_script() as Script
		if script != null and script.resource_path == LOOK:
			return node
	return null


## The drawn place of bone `name` on the skeleton under `look` (after the modifiers ran).
static func _bone(look: Node3D, name: String) -> Vector3:
	for node in look.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		var index := skeleton.find_bone(name)
		if index >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(index).origin
	return Vector3.INF


func _skeleton(look: Node3D) -> Skeleton3D:
	var found := look.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


## Drawn as a model; the bomb and its lights on the belly, the detonator in the right hand
## before it, on its front (the side it walks to), none on its back.
func test_drawn_with_the_bomb_on_its_belly_the_detonator_in_hand() -> bool:
	if not awaits_text(MARK, "the kamikaze's look (ae93bb1)"):
		return true
	await _setup(15101)
	var kamikaze := await _kamikaze(HERO + Vector3.RIGHT * 9.0, true)
	# He walks at the hero a while, out of the fuse's reach.
	var until := clock.now + 3.0
	while clock.now < until and kamikaze.global_position.distance_to(player.global_position) > 4.5:
		await physics_frames(1)
	kamikaze.set(&"target", null)
	var look := _look_of(kamikaze)
	check(look != null, "the kamikaze drawn as its model (KamikazeLook)")
	if look == null:
		await finish()
		return true
	var skinned := look.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).skin != null or (m as MeshInstance3D).get_parent() is Skeleton3D)
	check(not skinned.is_empty(), "control: its skinned model")
	var skeleton := _skeleton(look)
	if skeleton != null:
		await skeleton.skeleton_updated
	var constants := (load(LOOK) as GDScript).get_script_constant_map()
	var belly := _bone(look, String(constants.get("BELLY", "mixamorig_Spine")))
	var hand := _bone(look, String(constants.get("RIGHT_HAND", "mixamorig_RightHand")))
	var to_hero := player.global_position - kamikaze.global_position
	to_hero.y = 0.0
	var front := to_hero.normalized()
	var bomb: Vector3 = look.call(&"bomb_at")
	check(belly != Vector3.INF and bomb.distance_to(belly) <= 0.45, "the bomb on its belly: %.2f m from it" % bomb.distance_to(belly))
	check((bomb - belly).dot(front) >= -0.02, "the bomb on its front, not its back")
	var lights: Array = look.get(&"lights")
	check(lights.size() >= 2, "the bomb's lights: %d" % lights.size())
	for light: MeshInstance3D in lights:
		check(light.global_position.distance_to(bomb) <= 0.4, "a light on the bomb: %.2f m off" % light.global_position.distance_to(bomb))
		check((light.global_position - belly).dot(front) >= -0.02, "the lights on its front")
	var detonator := look.get(&"detonator") as Node3D
	check(detonator != null and hand != Vector3.INF and detonator.global_position.distance_to(hand) <= 0.2, "the detonator in its right hand: %.2f m off" % (detonator.global_position.distance_to(hand) if detonator != null else -1.0))
	check(hand != Vector3.INF and (hand - belly).dot(front) > 0.1, "its right hand held out before its belly: %.2f m ahead" % (hand - belly).dot(front))
	await finish()
	return true


## Its look follows its fuse: walking and unlit at first; lit (mode LIT) when the hero
## comes within 2.5 m, its lights then blinking quicker; after the blast no body left.
func test_the_look_follows_its_fuse() -> bool:
	if not awaits_text(MARK, "the kamikaze's look follows its fuse"):
		return true
	await _setup(15102)
	var kamikaze := await _kamikaze(HERO + Vector3.RIGHT * 7.0, true)
	var look := _look_of(kamikaze)
	check(look != null, "control: its look")
	if look == null:
		await finish()
		return true
	var modes: Dictionary = (load(LOOK) as GDScript).get_script_constant_map().get("Mode", {})
	check_eq(int(look.get(&"mode")), int(modes.get("MOVE", -1)), "walking, unlit, at first")
	var calm := float(look.call(&"blink_period"))
	var lit_seen := false
	var quicker := false
	var until := clock.now + 6.0
	while clock.now < until and is_instance_valid(kamikaze):
		await physics_frames(1)
		if not is_instance_valid(kamikaze) or not is_instance_valid(look):
			break
		if bool(kamikaze.call(&"is_lit")):
			if int(look.get(&"mode")) == int(modes.get("LIT", -2)):
				lit_seen = true
				quicker = quicker or float(look.call(&"blink_period")) < calm * 0.5
	check(lit_seen, "lit as the hero comes within 2.5 m (mode LIT)")
	check(quicker, "its lights blink quicker while it burns: %.2f s calm" % calm)
	await game_seconds(2.0)
	check(not is_instance_valid(kamikaze) or kamikaze.is_queued_for_deletion() or not kamikaze.is_inside_tree(), "after the blast no body is left")
	await finish()
	return true
