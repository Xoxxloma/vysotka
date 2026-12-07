## The plan 26 A1 sheet (the critic: «замедленная съёмка»; the lead; §8яд.6's
## window x0.8-1.4 for every role): the shooter's run fits its speed - its
## clip's own pace (the planted foot's, MixamoClip.planted_pace) at most 1.4 and
## at least 0.8 of the way under its speed - for the shooter, and for the fixer
## and the welder who wear its look.
extends TestCase

const SCENES := {
	"shooter": ["res://enemies/shooter.tscn", &"shooter/speed"],
	"fixer": ["res://enemies/fixer.tscn", &"fixer/speed"],
	"welder": ["res://enemies/welder.tscn", &"welder/speed"],
}


func _look_of(host: Node) -> CharacterVisual:
	for node in host.find_children("*", "", true, false):
		if node is CharacterVisual:
			return node
	return null


func test_their_run_fits_their_speed() -> bool:
	for who: String in SCENES:
		var host := (load(SCENES[who][0]) as PackedScene).instantiate() as CharacterBody3D
		add_node(host)
		await frames(3)
		var look := _look_of(host)
		if look == null or not look.has_model():
			check(not ArtModel.models_on(), "control: %s's model with the art on" % who)
			host.queue_free()
			continue
		check_eq(look.run_animation, "%s/%s" % [ShooterLook.RUN_LIBRARY, ShooterLook.RUN_NAME], "§8яд A1: %s runs Mixamo's Run Forward" % who)
		var speed := float(host.call(&"tune", SCENES[who][1]))
		var pace := look.natural_run_speed
		check(pace > 3.0 and pace < 5.0, "%s: its run's pace as measured (3.88 on the sheet): %.2f m/s" % [who, pace])
		var rate := speed / pace
		check(rate >= 0.8 and rate <= 1.4, "§8яд.6 %s runs at x%.2f of its run's pace (%.1f m/s over %.2f)" % [who, rate, speed, pace])
		# Running it plays that run at that rate: nothing but its look moving it.
		for node in [host] + host.find_children("*", "", true, false):
			if node != look and not look.is_ancestor_of(node):
				node.set_process(false)
				node.set_physics_process(false)
		for i in 6:
			host.velocity = Vector3.RIGHT * speed
			await frames(1)
		check_eq(look.animation_player.assigned_animation, StringName(look.run_animation), "%s running plays its run" % who)
		check_near(look.animation_player.speed_scale, clampf(rate, 0.5, 2.5), "%s at its pace" % who, 0.02)
		host.velocity = Vector3.ZERO
		host.queue_free()
		await frames(2)
	return true
