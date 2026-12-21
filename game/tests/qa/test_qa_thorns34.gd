## Acceptance, rules 8yao.3 (task 34.3, D-082; game-developer's b5b97bb8): «Колючка» (thorns, a passive) - whoever
## hits the hero from close takes thorns/share 20 % of that damage back; shots and beams do not count.
## A chamber of the drum of the rewards (Step 3), as test_qa_passives sets its passives: a creep's blows on the
## hero from close - each answered with 20 % of it (the answer's hit tagged thorns on the creep); a shooter's
## rivets from afar - none; a welder's beam from 1.5 m - none (a beam, close or not); without «Колючка» none.
## Read by its hit's tag only. PENDING till the game has thorns/share. Task 67.2/67.3б (levels.csv): level 1's
## share 30 % (was 20 %), its striker thrown off 8 m/s too (test_dead_cards67).
extends "res://tests/qa/qa_base.gd"

const SHARE := 0.3
const CALM := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0, &"player/max_hp": 100000.0,
	&"brute/damage": 0.0, &"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	&"psychosis/bonus_max": 0.0, &"creep/hp": 100000.0, &"shooter/hp": 100000.0, &"module/lunge/speed": 1000.0,
}
const THORNS := &"thorns"
const WELDER := "res://enemies/welder.tscn"

var _keeper: Enemy


## A creep at the hero's side hitting him for 8 s: each of its blows answered with 20 % of it; the same without
## «Колючка»: none.
func test_a_blow_from_close_takes_a_fifth_back() -> bool:
	for armed: bool in [true, false]:
		if not await _setup(34301, armed):
			return true
		if armed:
			check_near(Tuning.default_of(&"thorns/share"), SHARE, "67.3б thorns/share 0.3 (level 1) in the game", 0.001)
		var creep := await _enemy(&"creep", player.global_position + _inward() * 1.2, true)
		var hits_from := player_hits.size()
		var back_from := enemy_hits.size()
		await game_seconds(8.0)
		var taken := 0.0
		for n in range(hits_from, player_hits.size()):
			if player_hits[n].source == creep:
				taken += player_hits[n].amount
		var back := _back_on(creep, back_from)
		check(taken > 0.0, "control: the creep hit the hero from close (%.1f)" % taken)
		if armed:
			check_near(back, taken * SHARE, "§8яо.3 «Колючка»: a fifth of the creep's %.1f back on it" % taken, 0.05)
		else:
			check_eq(back, 0.0, "§8яо.3 without «Колючка» nothing back")
		kill(creep)
		await _done()
	return true


## A shooter's rivets from 7 m - none back; a welder's beam from 1.5 m - none back (a beam, close or not).
func test_shots_and_beams_take_nothing_back() -> bool:
	if not await _setup(34302, true, {&"shooter/rivet_damage": 6.0}):
		return true
	var shooter := await _enemy(&"shooter", player.global_position + _inward() * 7.0, true)
	var hits_from := player_hits.size()
	var back_from := enemy_hits.size()
	var until := clock.now + 10.0
	var rivets := 0
	while clock.now < until and rivets == 0:
		await physics_frames(1)
		for n in range(hits_from, player_hits.size()):
			if player_hits[n].source == shooter:
				rivets += 1
	check(rivets > 0, "control: a rivet hit the hero")
	check_eq(_back_on(shooter, back_from), 0.0, "§8яо.3 a shot takes nothing back")
	kill(shooter)
	var welder := (load(WELDER) as PackedScene).instantiate() as Enemy
	welder.setup(null, arena.nav)
	welder.position = player.global_position + _inward() * 1.5
	waves.add_child(welder)
	waves.call(&"_track", welder)
	await physics_frames(5)
	back_from = enemy_hits.size()
	player.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_AREA, welder, -_inward(), 0.0, Welder.BEAM_TAG))
	await physics_frames(3)
	check_eq(_back_on(welder, back_from), 0.0, "§8яо.3 a welder's beam from 1.5 m takes nothing back")
	kill(welder)
	await _done()
	return true


## The damage `enemy` took tagged thorns since `from` (enemy_hits).
func _back_on(enemy: Node, from: int) -> float:
	var out := 0.0
	for n in range(from, enemy_hits.size()):
		if enemy_hits[n]["enemy"] == enemy and StringName(enemy_hits[n].get("tag", &"")) == THORNS:
			out += float(enemy_hits[n]["amount"])
	return out


## The room's own waves stopped, a keeper far off (the fight goes on), «Колючка» in chamber 1 when `armed`;
## false (and PENDING) while the game has no thorns/share.
func _setup(run_seed: int, armed: bool, knobs: Dictionary = {}) -> bool:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	if Tuning.default_of(&"thorns/share") <= 0.0:
		pending("§8яо.3 «Колючка» - awaits thorns/share in the game")
		await finish()
		return false
	_keeper = spawn(&"creep", player.global_position + _inward() * 11.0)
	await physics_frames(3)
	if armed:
		drum.install(1, THORNS)
	await physics_frames(2)
	return true


func _done() -> void:
	if is_instance_valid(_keeper):
		kill(_keeper)
	await finish()


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


func _enemy(role: StringName, at: Vector3, chase: bool = false) -> Enemy:
	var enemy := spawn(role, at, chase)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy
