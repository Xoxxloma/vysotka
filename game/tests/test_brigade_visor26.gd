## Rules §8яд.7 (the critic's check of tier 2 against task 25): a Brigade worker
## that can't be stunned (stunned t2boss/stun_sec, then t2boss/stun_immune not)
## wears its red visor dark grey; lit red again as it may be. A drum's shot
## on it while it can't - the steel's dull clang (brute_armor_hit at it); a shot
## that stuns it - none.
extends TestCase

var _hero: Node3D


func _brigade() -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


func _shot() -> HitInfo:
	return HitInfo.make(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"blast")


func test_the_visor_dark_while_it_can_t_be_stunned_and_the_clang() -> bool:
	var audio := AudioDirector.new()
	add_node(audio)
	var brigade := _brigade()
	await physics_frames(2)
	var worker := brigade.workers[0]
	if worker.visor == null:
		check(not ArtModel.models_on(), "control: its visor with the art on")
		return true
	var glow := worker.visor.material_override as StandardMaterial3D
	check(worker.can_be_stunned(), "control: it may be stunned")
	check(glow.albedo_color.is_equal_approx(BrigadeWorker.VISOR_LIT), "§8яд.7 lit red while it may be stunned")
	var clangs := audio.files.play_count(&"brute_armor_hit")
	worker.health.apply_hit(_shot())
	worker.stun(0.5)
	await frames(1)
	check(not worker.clanged, "§8яд.7 a shot that stuns it: no clang")
	check_eq(audio.files.play_count(&"brute_armor_hit"), clangs, "no steel's sound for it")
	await physics_frames(2)
	check(worker.is_stunned() and not worker.can_be_stunned(), "control: stunned")
	check(glow.albedo_color.is_equal_approx(BrigadeWorker.VISOR_DARK), "§8яд.7 stunned: the visor dark grey")
	await seconds(Brigade.tuned(&"t2boss/stun_sec") + 0.2)
	check(not worker.is_stunned() and not worker.can_be_stunned(), "control: up again, not to be stunned yet")
	check(glow.albedo_color.is_equal_approx(BrigadeWorker.VISOR_DARK), "§8яд.7 still dark grey")
	worker.health.apply_hit(_shot())
	worker.stun(0.5)
	await frames(1)
	check(not worker.is_stunned(), "control: the shot stunned nothing")
	check(worker.clanged, "§8яд.7 a shot on it now: the clang")
	check_eq(audio.files.play_count(&"brute_armor_hit"), clangs + 1, "§8яд.7 the steel's dull clang at it")
	await seconds(Brigade.tuned(&"t2boss/stun_immune") + 0.2)
	await physics_frames(2)
	check(worker.can_be_stunned(), "control: it may be stunned again")
	check(glow.albedo_color.is_equal_approx(BrigadeWorker.VISOR_LIT), "§8яд.7 the visor lit again (red, the author's)")
	# (The author, 7 December: the enemy's red - it was the one without its signal.)
	check(glow.albedo_color.is_equal_approx(Palette.DANGER), "red, the enemy's signal: %s" % glow.albedo_color)
	return true
