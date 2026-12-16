## The plan 26 A1 sheet (the author: «наверное клипы бега»): each persona of the
## Trio moves at a share of the hero's speed - the cook 7.0, the cleaner 4.2,
## the concierge 5.6 m/s - and her walk played x2.5 (its cap) and slid. Each has
## her own Mixamo run (BossLook.RUN_FILES), its pace her planted foot's: at her
## speed it plays her run at x0.8-1.4 of it (§8яд.6; the cook's Fast Run x1.44,
## 3 % past it - the lead takes it, COOK_MOST), at that speed_scale; under
## run_from her walk.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const COOK_MOST := 1.45


func _begin() -> Boss:
	var layout := RoomLayout.new()
	layout.id = &"trio_run_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 6.0)
	add_node(player)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(player, arena.nav)
	boss.position = Vector3(0.0, 0.0, -4.0)
	add_node(boss)
	return boss


func _look(boss: Boss) -> BossLook:
	for node in boss.find_children("*", "Node3D", true, false):
		if node is BossLook:
			return node as BossLook
	return null


## Her look driven by `speed` along +X for a few frames, her own mind still.
func _move(boss: Boss, look: BossLook, speed: float) -> void:
	for i in 10:
		boss.velocity = Vector3.RIGHT * speed
		await physics_frames(1)


func test_each_persona_runs_her_own_run_at_her_speed() -> bool:
	if not ArtModel.models_on() or not ResourceLoader.exists(ArtModel.character_path(&"boss_triple")):
		return true
	var boss := _begin()
	await physics_frames(3)
	var look := _look(boss)
	check(look != null and look.has_model(), "control: the Trio on her model")
	if look == null or not look.has_model():
		return true
	for persona: StringName in [Boss.COOK, Boss.CLEANER, Boss.CONCIERGE]:
		boss.become(persona)
		await physics_frames(2)
		var speed := float(boss.call(&"_walk_speed"))
		# Her mind still (her velocity ours), her look on; put back as it was after.
		var frozen := {}
		for node in [boss] + boss.find_children("*", "", true, false):
			if node != look and not look.is_ancestor_of(node):
				frozen[node] = [node.is_processing(), node.is_physics_processing()]
				node.set_process(false)
				node.set_physics_process(false)
		# Her change of persona plays a blow of hers (Crouch_Pull_and_Throw); her mind
		# still, nothing ends it: its end now, her movement on.
		if not look.current_action().is_empty():
			look.call(&"_end_action")
		var run := "%s/run_%s" % [BossLook.MIXAMO_LIBRARY, persona]
		check_eq(look.run_animation, run, "A1: the %s runs her own run (%s)" % [persona, BossLook.RUN_FILES[persona]])
		var rate := speed / look.natural_run_speed
		# 68.4: the cleaner at 0.8 (5.6 m/s) x1.44 too, as the cook - and her fight has no walk (44.3).
		var most := COOK_MOST if persona == Boss.COOK or persona == Boss.CLEANER else BossLook.PACE_HI
		check(rate >= BossLook.PACE_LO and rate <= most, "§8яд.6 the %s at her %.1f m/s plays her run x%.2f of its pace (x%.1f-%.2f)" % [persona, speed, rate, BossLook.PACE_LO, most])
		check(look.run_from < speed, "the %s's run takes over under her speed: from %.2f m/s" % [persona, look.run_from])
		await _move(boss, look, speed)
		check_eq(String(look.animation_player.assigned_animation), run, "the %s moving at her speed plays her run" % persona)
		check_near(look.animation_player.speed_scale, rate, "at that pace", 0.02)
		# Under run_from her walk.
		var slow := look.run_from * 0.9
		await _move(boss, look, slow)
		check_eq(String(look.animation_player.assigned_animation), look.walk_animation, "the %s under %.2f m/s walks" % [persona, look.run_from])
		boss.velocity = Vector3.ZERO
		for node: Node in frozen:
			if is_instance_valid(node):
				node.set_process(frozen[node][0])
				node.set_physics_process(frozen[node][1])
	return true
