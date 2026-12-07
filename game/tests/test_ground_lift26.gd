## The plan 26 A1 sheet (the critic's frame with the floor's line, the lead): a
## model stands on its soles - the heavies' (the brute, the Brigade's worker, the
## loader, the Trio) were 8-14 cm in the floor as they stood, the Trio's walks
## 15. CharacterVisual measures each clip it moves by (its stand, walk, run) as
## its skin draws it (lift_of) and lifts the model by the clip it plays
## (ground_lift on the Flinch node).
extends TestCase

const SCENES := {
	"hero": "res://player/player.tscn",
	"creep": "res://enemies/creep.tscn",
	"brute": "res://enemies/brute.tscn",
	"brigade_worker": "res://enemies/brigade_worker.tscn",
	"loader": "res://enemies/loader.tscn",
	"boss": "res://enemies/boss.tscn",
	"shooter": "res://enemies/shooter.tscn",
}


func _look_of(host: Node) -> CharacterVisual:
	for node in host.find_children("*", "", true, false):
		if node is CharacterVisual:
			return node
	return null


func _stand(look: CharacterVisual) -> String:
	return look.idle_animation if look.animation_player.has_animation(look.idle_animation) else look.walk_animation


func _stage(who: String) -> CharacterVisual:
	var host := (load(SCENES[who]) as PackedScene).instantiate() as Node3D
	add_node(host)
	await frames(2)
	var look := _look_of(host)
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: %s's model with the art on" % who)
		return null
	# Standing still: nothing of it moves it but its look (no brain, no body).
	for node in [host] + host.find_children("*", "", true, false):
		if node != look and not look.is_ancestor_of(node):
			node.set_process(false)
			node.set_physics_process(false)
	if host is CharacterBody3D:
		(host as CharacterBody3D).velocity = Vector3.ZERO
	# The lift eased in (GROUND_LIFT_SPEED): a third of a second is plenty.
	await frames(24)
	return look


func test_the_heavies_lifted_out_of_the_floor() -> bool:
	var lifts := {}
	for who: String in SCENES:
		var look: CharacterVisual = await _stage(who)
		if look == null:
			continue
		var stand := _stand(look)
		lifts[who] = look.lift_of(stand)
		check(absf(lifts[who]) < CharacterVisual.GROUND_LIFT_MAX - 0.001, "%s: a lift within reason (%.3f in %s)" % [who, lifts[who], stand])
		# Standing, the model is lifted by its stand's.
		check_near(look.ground_lift, lifts[who], "§8яд A1: %s stands lifted by its stand's (%s)" % [who, stand], 0.005)
		check_near(look.get_node(CharacterVisual.FLINCH_NODE).position.y, look.ground_lift, "on its Flinch node", 0.001)
		look.get_parent().queue_free()
		await frames(2)
	if lifts.size() < SCENES.size():
		return true
	# The frame's floor line (the 5th percentile of their soles): the brute 11.8 cm
	# under, the Brigade's worker 9.5, the Trio 7.7, the hero 3.3. The shooter has no
	# stance: it stands in its walk's pose - its model's Unsteady_Walk was on the
	# floor; the hero's hurried walk on its skeleton (task 28, its walk since the
	# corrected planted_pace) is 6.5 cm under it, lifted.
	check(lifts["brute"] > 0.08, "§8яд A1: the brute out of the floor: %.3f" % lifts["brute"])
	check(lifts["brigade_worker"] > 0.06, "the Brigade's worker: %.3f" % lifts["brigade_worker"])
	check(lifts["boss"] > 0.05, "the Trio: %.3f" % lifts["boss"])
	check(lifts["hero"] > 0.015 and lifts["hero"] < 0.07, "the hero, a little: %.3f" % lifts["hero"])
	check(lifts["shooter"] > 0.03 and lifts["shooter"] < 0.09, "the shooter in the hero's hurried walk, lifted out of the floor: %.3f" % lifts["shooter"])
	return true


## The Trio's walks sink deeper than her stand (the critic: -15 cm against -8):
## each persona's walk its own lift.
func test_the_trio_s_walks_lifted_their_own() -> bool:
	var look := await _stage("boss") as BossLook
	if look == null:
		return true
	for persona: StringName in [&"cook", &"concierge", &"cleaner"]:
		look.set_persona(persona)
		var walk := look.walk_animation
		check(walk.ends_with("walk_%s" % persona), "control: %s walks her own clip" % persona)
		check(look.lift_of(walk) > 0.05, "§8яд A1: the %s's walk lifted out of the floor: %.3f" % [persona, look.lift_of(walk)])
	return true
