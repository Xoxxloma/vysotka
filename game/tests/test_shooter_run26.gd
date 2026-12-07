## The plan 26 A1 sheet (the critic: «замедленная съёмка»; the lead; §8яд.6's
## window x0.8-1.4 for every role): the shooter's run fits its speed - its
## clip's own pace (the planted foot's, MixamoClip.planted_pace) at most 1.4 and
## at least 0.8 of the way under its speed - for the shooter, and for the fixer
## who wears its look (the welder on its own look since task 28: test_welder_look28).
extends TestCase

const SCENES := {
	"shooter": ["res://enemies/shooter.tscn", &"shooter/speed"],
	"fixer": ["res://enemies/fixer.tscn", &"fixer/speed"],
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
		var run := "%s/%s" % [ShooterLook.RUN_LIBRARY, ShooterLook.RUN_NAME]
		check(look.animation_player.has_animation(run), "§8яд A1: %s has Mixamo's Run Forward" % who)
		var speed := float(host.call(&"tune", SCENES[who][1]))
		var pace := ShooterLook._run_pace * look.model_scale
		check(pace > 3.0 and pace < 5.0, "%s: its run's pace as measured (4.64 by the foot flat on the floor, task 28; 3.88 before): %.2f m/s" % [who, pace])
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
		check_eq(look.animation_player.assigned_animation, StringName(run), "%s at full speed plays its run" % who)
		check_near(look.animation_player.speed_scale, clampf(rate, 0.5, 2.5), "%s at its pace" % who, 0.02)
		host.velocity = Vector3.ZERO
		host.queue_free()
		await frames(2)
	return true


## The lead after ab3a185: its walk played x1.92 at 2.7 m/s - three gaits, the
## walk, the hero's jog and the run, each handing over where both clips sit in
## their windows (x0.8-1.4 of their own paces) or, past a gap between them, in
## the gap's middle (each out by as little: within 15 % of its window).
func test_its_walk_jog_and_run_by_the_speed() -> bool:
	var host := (load(SCENES["shooter"][0]) as PackedScene).instantiate() as CharacterBody3D
	add_node(host)
	await frames(3)
	var look := _look_of(host) as ShooterLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: its model with the art on")
		return true
	var bounds := look.gait_bounds()
	check(bounds.x < bounds.y and bounds.y < INF, "control: the jog between the walk and the run: %s" % bounds)
	if bounds.y == INF:
		return true
	var paces := {
		look.walk_animation: look.natural_walk_speed,
		"%s/%s" % [ShooterLook.RUN_LIBRARY, ShooterLook.JOG_NAME]: ShooterLook._jog_pace * look.model_scale,
		"%s/%s" % [ShooterLook.RUN_LIBRARY, ShooterLook.RUN_NAME]: ShooterLook._run_pace * look.model_scale,
	}
	for node in [host] + host.find_children("*", "", true, false):
		if node != look and not look.is_ancestor_of(node):
			node.set_process(false)
			node.set_physics_process(false)
	var speed := float(host.call(&"tune", &"shooter/speed"))
	for share: float in [0.25, 0.3, 0.45, 0.6, 0.75, 1.0]:
		var at := speed * share
		for i in 8:
			host.velocity = Vector3.RIGHT * at
			await frames(1)
		var clip := String(look.animation_player.assigned_animation)
		check(paces.has(clip), "%.1f m/s plays one of its three gaits: %s" % [at, clip])
		if not paces.has(clip):
			continue
		var rate: float = at / float(paces[clip])
		var off := maxf(rate / 1.4, 0.8 / rate)
		check(off <= 1.15, "§8яд.6 at %.1f m/s %s plays x%.2f of its pace (out of x0.8-1.4 by %.0f %% at most 15)" % [at, clip.get_file(), rate, (off - 1.0) * 100.0])
		check_near(look.animation_player.speed_scale, clampf(rate, 0.5, 2.5), "at that pace", 0.02)
	host.velocity = Vector3.ZERO
	return true
