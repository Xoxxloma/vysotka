## Rules §8у.5: nothing stuns a worker of the Brigade, as any boss - the drum's shots, the third levels, a dash's landing,
## the trophies, a card, a body thrown or a worker pushed into it: it takes the blow, its formation goes on at its pace, its
## visor stays the enemy's red. Nor does a healer's popped aura (§8як.18) hold it.
extends "res://tests/qa/qa_base.gd"

const AT_IT := {
	&"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0, &"boss2/intro": 0.0, &"player/max_hp": 100000.0,
}

## The most workers seen stunned at once since the scene's start.
var _stunned: int = 0


## The Brigade in its hall, standing (held) by the hero.
func _to_it(run_seed: int) -> Brigade:
	await start_main(run_seed, AT_IT)
	no_hit_stop()
	var brigade: Brigade = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		brigade = tree.get_first_node_in_group(Brigade.GROUP) as Brigade
	check(brigade != null, "control: the Brigade in its hall")
	if brigade != null:
		brigade.held = true
		await physics_frames(3)
	return brigade


## `count` frames, the stunned workers counted in each.
func _watch(brigade: Brigade, count: int) -> void:
	for i in count:
		await physics_frames(1)
		_stunned = maxi(_stunned, brigade.workers.filter(func(w: BrigadeWorker) -> bool: return w.is_stunned()).size())


## The hero 2 m before the Brigade's first worker, aiming at it.
func _before(worker: BrigadeWorker) -> void:
	place_player(worker.global_position + Vector3(0.0, 0.0, 2.0))
	aim_at(worker.global_position)


func test_no_shot_of_the_drum_stuns_a_worker() -> bool:
	var brigade := await _to_it(12401)
	if brigade != null:
		var worker := brigade.workers[0]
		var bag := spawn(Roles.BRUTE, worker.global_position + Vector3(0.0, 0.0, 0.8))
		var bag_stunned := false
		var bar := brigade.health.hp
		for id in ModuleDb.module_ids():
			if ModuleDb.is_passive(id):
				continue
			_before(worker)
			await physics_frames(2)
			effects.cast(id)
			for i in 40:
				await _watch(brigade, 1)
				bag_stunned = bag_stunned or (is_instance_valid(bag) and bag.is_stunned())
		check(bag_stunned, "control: the same shots stun an enemy beside it")
		check(brigade.health.hp < bar, "§8у.13 the shots' damage goes to the bar")
		check_eq(_stunned, 0, "§8у.5 no shot stuns a worker")
	await finish()
	return true


func test_no_dash_trophy_or_push_stuns_a_worker() -> bool:
	var brigade := await _to_it(12402)
	if brigade != null:
		Upgrades.apply({&"hard_landing": 3})
		drum.take_trophy(&"ram_drive")
		drum.take_trophy(&"rubber_stamp")
		var worker := brigade.workers[0]
		var strike := player.get_node(^"WeaponMount/Strike") as Strike
		for i in 4:
			_before(worker)
			tap(&"dash")
			await _watch(brigade, 45)
			_before(worker)
			strike.try_strike()
			await _watch(brigade, 60)
			Events.wall_slammed.emit(worker, PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0))
			await _watch(brigade, 60)
		check(deaths.is_empty(), "control: nobody down")
		check(not enemy_hits.is_empty(), "control: his dash, strike and plate land")
		check_eq(_stunned, 0, "§8у.5 no landing, no strike's push into its neighbour, no trophy stuns a worker")
		Upgrades.clear()
	await finish()
	return true


func test_a_healer_s_popped_aura_holds_no_worker() -> bool:
	var brigade := await _to_it(12404)
	if brigade != null:
		var worker := brigade.workers[0]
		var healer := spawn(&"support", worker.global_position + Vector3(0.0, 0.0, 2.0)) as Support
		var creep := spawn(&"creep", worker.global_position + Vector3(1.5, 0.0, 1.5))
		await physics_frames(5)
		check(worker.in_aura() and creep.in_aura(), "control: the worker and a creep in the healer's aura")
		kill(healer)
		var creep_held := false
		var workers_held := 0
		for i in 20:
			await physics_frames(1)
			creep_held = creep_held or (is_instance_valid(creep) and creep.is_frozen())
			workers_held = maxi(workers_held, brigade.workers.filter(func(w: BrigadeWorker) -> bool: return w.is_frozen()).size())
		check(creep_held, "§8як.18 control: the creep stands frozen")
		check_eq(workers_held, 0, "§8у.5 no worker does")
	await finish()
	return true


## Two workers shot in a run formation: it goes on at its pace; the visors red.
func test_its_formation_goes_on_under_the_shots() -> bool:
	var brigade := await _to_it(12403)
	if brigade != null:
		brigade.next_override = Brigade.Form.LINE
		brigade.held = false
		var until := clock.now + 12.0
		while clock.now < until and not (brigade.running and brigade.form == Brigade.Form.LINE):
			await physics_frames(1)
		var pace := brigade.pace()
		for worker: BrigadeWorker in brigade.workers:
			worker.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_DRUM, player, Vector3.ZERO, 0.0))
			worker.stun(1.5)
		await _watch(brigade, 3)
		check_eq(_stunned, 0, "§8у.5 the stun of a shot takes on none of the five")
		check(brigade.running and brigade.form == Brigade.Form.LINE, "§8у.5 the formation goes on")
		check_near(brigade.pace(), pace, "§8у.5 at its pace")
		for worker: BrigadeWorker in brigade.workers:
			if worker.visor != null:
				var glow := worker.visor.material_override as StandardMaterial3D
				check(glow.albedo_color.is_equal_approx(Palette.DANGER), "§8у.1 the visor the enemy's red")
	await finish()
	return true


## Rules §8яяг.18: whom a shot cannot stun it slows for as long, and the formation keeps one time.
func test_a_shot_slows_the_formation_instead() -> bool:
	var brigade := await _to_it(12405)
	if brigade != null:
		_before(brigade.workers[0])
		await physics_frames(2)
		check_near(WorldTime.of(brigade), 1.0, "control: at its pace")
		effects.cast(&"rail")
		await physics_frames(2)
		check(brigade.workers.all(func(w: BrigadeWorker) -> bool: return w.is_slowed() and not w.is_stunned()), "all of them slowed, none stunned")
		check_near(WorldTime.of(brigade), 1.0 - preload("res://drum/shot_stuns.gd").tuned(&"module/stun_slow"), "by the drum's share")
	await finish()
	return true
