## Acceptance, task 64 (the author's playtest of build task-60), the points with only isolated developer
## tests - here in the real game (main.tscn through the director, the real boss rooms):
## - §8яш.2 А (64.11, 7fd84329; the author: «она сейчас в форме вахтерши не имеет ближней атаки и просто
##   стоит и получает урон»): the concierge in her arena; the hero within rebuff_near 2.5 m of her for
##   rebuff_hold 0.5 s on end (68.3, the author 16.12; was 1) - her red circle, rebuff_windup_1 0.7 s (phase 1), then her keys round her:
##   15 and a push of 10 m/s away from her. Standing 4 m off - nothing.
## - §8яц.2 (64.13, 95632768; the author: «попробуй ослабь цепь бригады да»): the Brigade in its hall of
##   tier 2, in its star, the hero standing 3 m from the foreman where the rays sweep (one every 0.375 s at
##   240°/s): the chain bites him at most once in t2boss/chain_rehit 0.8 s.
## Numbers from the rules, not from the code.
extends "res://tests/qa/qa_base.gd"

## §8яш.2 А.
const REBUFF_NEAR := 2.5
const REBUFF_HOLD := 0.5
const REBUFF_WINDUP_1 := 0.7
const REBUFF_DAMAGE := 12.0  # Task 85.3: was 15
const REBUFF_PUSH := 10.0
const REBUFF_TAG := &"rebuff"
## §8яц.2 (64.13).
const CHAIN_REHIT := 0.8

const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0, &"creep/hp": 500.0}
const AT_BRIGADE := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"player/hurt_invuln": 0.0,
}


## The Trio in her arena (as test_qa_boss_concierge), turned to the concierge for good.
func _concierge(run_seed: int) -> Enemy:
	# Her check of documents off (as test_qa_boss_concierge's NO_CHECK): under her shield she never answers (§8яш.2).
	await start_main(run_seed, CALM.merged({&"boss/switch_sec_1": 1.0, &"boss/concierge/check_first": 1000.0, &"boss/concierge/check_every": 1000.0}, true))
	no_hit_stop()
	await stage()
	arena.build(RoomTemplates.make(RoomTemplates.TIER_BOSS, false))
	await physics_frames(3)
	var middle := arena.get_bounds().get_center()
	var hero_at := Vector3(middle.x - 3.0, 0.0, middle.y)
	place_player(hero_at)
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = hero_at + Vector3(7.0, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 6.0
	while clock.now < until and boss.get(&"persona") != &"cleaner":
		await physics_frames(1)
	knob(&"boss/switch_sec_1", 1000.0)
	until = clock.now + 6.0
	while clock.now < until and (boss.get(&"persona") != &"concierge" or bool(boss.call(&"is_glitching"))):
		await physics_frames(1)
	return boss


func _rebuffs(from: int = 0) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for n in range(from, player_hits.size()):
		if player_hits[n].tag == REBUFF_TAG:
			out.append(player_hits[n])
	return out


## The hero `away` m from her on the side he stands, put there each frame for `seconds`; the first
## rebuff's hit then, or null.
func _stand_by(boss: Enemy, away: float, seconds: float, from: int) -> HitInfo:
	var side := flat(player.global_position - boss.global_position)
	side = side.normalized() if side.length() > 0.1 else Vector3.LEFT
	var until := clock.now + seconds
	while clock.now < until:
		place_player(flat(boss.global_position) + side * away)
		player.health.heal(1000.0)
		await physics_frames(1)
		var got := _rebuffs(from)
		if not got.is_empty():
			return got[0]
	return null


## §8яш.2 А: 4 m off for 4 s nothing; then 1.5 m off - her keys after 0.5 s close (68.3) and her 0.7 s windup:
## 15 and 10 m/s away from her.
func test_64_11_her_keys_answer_1_s_close() -> bool:
	var boss := await _concierge(64111)
	check_eq(boss.get(&"persona"), &"concierge", "control: the Trio is the concierge")
	if boss.get(&"persona") != &"concierge":
		await finish()
		return true
	var far := await _stand_by(boss, REBUFF_NEAR + 1.5, 4.0, player_hits.size())
	check(far == null, "§8яш.2 А: the hero 4 m off (past 2.5 m) - no keys round her")
	var from := player_hits.size()
	var came := clock.now
	var hit := await _stand_by(boss, 1.5, 8.0, from)
	check(hit != null, "§8яш.2 А: the hero 1.5 m off - her keys round her within 8 s")
	if hit != null:
		var took := clock.now - came
		# Her keys may be out (a boomerang) when he comes: then later, never sooner.
		check(took >= REBUFF_HOLD + REBUFF_WINDUP_1 - 3.0 * TICK, "§8яш.2 А: not before 0.5 s close (68.3) and her 0.7 s windup: %.2f s" % took)
		check_near(hit.amount, REBUFF_DAMAGE, "§8яш.2 А: 12 (rebuff_damage, 85.3)", 0.01)
		check_near(hit.knockback, REBUFF_PUSH, "§8яш.2 А: a push of 10 m/s (rebuff_push)", 0.01)
		var away := flat(player.global_position - boss.global_position).normalized()
		check(hit.direction.dot(away) > 0.9, "§8яш.2 А: the push away from her: %s vs %s" % [hit.direction, away])
	await finish()
	return true


func _brigade() -> Node:
	for node in tree.get_nodes_in_group(&"brigades"):
		if main.is_ancestor_of(node):
			return node
	return null


## §8яц.2 (64.13): in the real star the chain bites the hero standing in its sweep at most once in 0.8 s.
func test_64_13_the_chain_bites_once_in_0_8_s() -> bool:
	MetaStore.reach_tier(2)
	await start_main(64131, AT_BRIGADE)
	no_hit_stop()
	var brigade: Node = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		brigade = _brigade()
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	brigade.set(&"next_override", Brigade.Form.STAR)
	var bites: Array[float] = []
	var star_sec := 0.0
	var seen := 0
	until = clock.now + 30.0
	while clock.now < until and star_sec < 6.0:
		var workers: Array = brigade.get(&"workers")
		var foreman: Node3D = workers[workers.size() / 2] if workers.size() > 0 and is_instance_valid(workers[workers.size() / 2]) else null
		var star := int(brigade.get(&"form")) == int(Brigade.Form.STAR)
		if star and foreman != null:
			# 3 m from the foreman, the rays (6 m) sweep through him; kept there each frame.
			place_player(flat(foreman.global_position) + Vector3(3.0, 0.0, 0.0))
			star_sec += TICK
		player.health.heal(100000.0)
		await physics_frames(1)
		for n in range(seen, player_hits.size()):
			if player_hits[n].tag == BrigadeChain.TAG:
				bites.append(clock.now)
		seen = player_hits.size()
	check(star_sec >= 3.0, "control: the star ran with the hero in it: %.1f s" % star_sec)
	check(bites.size() >= 2, "control: the chain bit him in its star (%d bites)" % bites.size())
	var least := 1000.0
	for n in range(1, bites.size()):
		least = minf(least, bites[n] - bites[n - 1])
	check(least >= CHAIN_REHIT - TICK, "§8яц.2 64.13: the chain bites at most once in 0.8 s - the least gap %.3f s (%d bites)" % [least, bites.size()])
	await finish()
	return true
