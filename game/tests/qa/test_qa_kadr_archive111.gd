## Acceptance, rules §8яэ.4 «Кадровик», «Архив кольцом» (the soak bot's ENEMYCHECK enemy_inside_kadr by
## Geometry/BossChunk/Body in t3_boss_hall, tier 3, seed 1), in the real game: res://main.tscn, tier 3's last
## room as the director builds it (run/start_tier 3, run/start_at_boss 1).
##   - he sits at his desk and never moves; his body is the desk with him (radius 1.4): the hero punches him from
##     its edge;
##   - «кольцом» - kadr/archive_ring 6 piles on kadr/archive_ring_radius 2.8 m round the hero, its gap towards
##     the desk (the pull's way through it).
## The hero where a player stands in a window - at the desk's edge (his body's radius and the hero's) - and at
## Kadrovik.desk_front(): the ring's piles as they land, none of them lies in his body.
extends "res://tests/qa/qa_base.gd"

## §8яэ.4: his body (the desk with him) 1.4; kadr/archive_radius 0.9; kadr/archive_warn 0.65 s.
const BODY := 1.4
const PILE_RADIUS := 0.9
const WARN := 0.65
## §1: the hero's body (0.4 m across the rules' «герой (0,8 м)»).
const HERO_BODY := 0.4
const HOUSE_STAGE := preload("res://run/house_stage.gd")
const T3_BOSS := {
	&"run/tiers": 3.0, &"run/roof": 1.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"roof/intro": 0.0, &"boss2/intro": 0.0,
	&"run/start_tier": 3.0, &"run/start_at_boss": 1.0,
}


func _start(run_seed: int) -> Kadrovik:
	MetaStore.path = qa_meta_path("kadr_archive111")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(3)
	code_defaults = true
	await start_main(run_seed, T3_BOSS)
	no_hit_stop()
	var until := clock.now + 3.0
	while clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(Groups.ENEMIES):
			if node is Kadrovik and main.is_ancestor_of(node):
				return node
	return null


func _done() -> void:
	await finish()
	Tuning.remove_modifiers(HOUSE_STAGE.SOURCE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## His ring with the hero held at `at`: [piles laid, piles whose footprint (BossChunk.FOOTPRINT) cuts his body].
func _ring(kadr: Kadrovik, at: Vector3) -> Array[int]:
	place_player(at)
	await physics_frames(3)
	var before: Array[Node] = tree.get_nodes_in_group(BossChunk.GROUP)
	kadr.moves.call(&"cancel")
	kadr.moves.call(&"run", &"archive_ring", 15.0)
	var piles: Array[BossChunk] = []
	var until := clock.now + WARN + 0.3
	while clock.now < until:
		place_player(at)
		await physics_frames(1)
		for node in tree.get_nodes_in_group(BossChunk.GROUP):
			if not before.has(node) and not piles.has(node):
				piles.append(node as BossChunk)
	var seat := Flat.of(kadr.global_position)
	var inside := 0
	for pile in piles:
		var half := PILE_RADIUS * BossChunk.FOOTPRINT * 0.5
		var near := Vector2(clampf(seat.x, pile.at.x - half, pile.at.x + half), clampf(seat.z, pile.at.z - half, pile.at.z + half))
		if near.distance_to(Vector2(seat.x, seat.z)) < BODY - 0.05:
			inside += 1
	return [piles.size(), inside]


func test_his_archive_ring_lays_no_pile_on_his_desk() -> bool:
	var kadr := await _start(7511)
	check(kadr != null, "§8яэ.4 tier 3's boss room has the Kadrovik")
	if kadr == null:
		await _done()
		return true
	var seat := Flat.of(kadr.global_position)
	var edge := seat + kadr.facing * (BODY + HERO_BODY + 0.05)
	# ДЕФЕКТ Q-45: the rule - none in his body (he never moves, the ring's gap towards his desk). The game
	# (KadrMoves._archive_ring) lays the ring round the hero with no look at his body: at the desk's edge the two
	# piles beside the gap (±30°, 2.8 m) lie 1.5 m from his centre; at desk_front() the gap's way is none (angle
	# 0) and one pile lies 0.6 m from it. Rooted, he stays in them (BossChunk._set_out). When fixed: 0 and 0.
	for row: Array in [[edge, 2], [kadr.desk_front(), 1]]:
		var at: Vector3 = row[0]
		var now_in: int = row[1]
		var counts := await _ring(kadr, at)
		var away := Flat.distance(at, seat)
		check_eq(counts[0], 6, "§8яэ.4 hero %.2f m before him: the ring's 6 piles" % away)
		check_eq(counts[1], now_in, "ДЕФЕКТ Q-45 hero %.2f m before him: the ring's piles in his body (rule: none)" % away)
		await game_seconds(2.5)
	await _done()
	return true
