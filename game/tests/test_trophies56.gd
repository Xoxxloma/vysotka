## Rules §8яф.18-21: the bosses' fourth trophies - «Рассинхрон» (a shot puts its targets out of sync, the
## hero's blows on them stronger for each flashed taking in the drum), «Горячий цех» (a phantom he killed throws a hot billet
## at the nearest real enemy) - and «Термоконтур»'s puddle divided among those in it, its sum capped.
extends TestCase

const SOURCE := &"test_trophies56"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _effects: ModuleEffects
## The hits the enemies took: [enemy, amount, tag, crit, trophy].
var _hits: Array[Array] = []


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Upgrades.clear()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	for group: StringName in [WaterPuddle.GROUP, HotBillet.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.queue_free()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit.amount, hit.tag, hit.crit, Trophies.of_hit(hit)])


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z; the loop's rewards' drum (the wave in its
## first chamber) as Stage.add_drum lays it, `ids` in their slots; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_trophies = rig.trophies
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 56
	_controller.setup(rng)
	_controller.combat_active = true
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	_hits = []
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)


## An enemy of `scene` at `at`, standing still (no walk, no attack; its hurtbox and
## health as ever).
func _enemy(at: Vector3, hp: float = 5000.0, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _phantom(at: Vector3, hp: float = 20.0) -> Enemy:
	return _enemy(at, hp, Phantom.scene(false))


## What `enemy` took in hits tagged `tag` since the stage (or the last _forget()).
func _took(enemy: Node3D, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	for hit in _hits:
		if hit[0] == enemy and hit[2] == tag:
			out.append(float(hit[1]))
	return out


func _sum(enemy: Node3D, tag: StringName) -> float:
	var all := 0.0
	for amount in _took(enemy, tag):
		all += amount
	return all


func _forget() -> void:
	_hits = []


## A blow of the hero's of `amount` on `enemy` (no crit, no push).
func _hero_hit(enemy: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(amount, kind, _player, Vector3.RIGHT, 0.0, tag))


## A punch of the hero's of `amount` on `enemy` as the fists deal it (Crit's own rule).
func _punch(enemy: Enemy, amount: float = 10.0) -> HitInfo:
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	enemy.hurtbox.take_hit(hit)
	return hit


## Fires the drum's first chamber (the wave) now.
func _fire() -> void:
	_controller.drum.hammer = Drum.OWN
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: the drum fired")


# --- «Термоконтур»: the puddle divided ---------------------------------------------

func test_thermo_loop_a_puddle_s_burn_is_divided_among_those_in_it() -> bool:
	_stage([&"thermo_loop"])
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # A sure crit past the cap.
	var alone := _enemy(Vector3(-6.0, 0.0, 0.0))
	var first := _enemy(Vector3(6.0, 0.0, 0.0))
	var second := _enemy(Vector3(6.8, 0.0, 0.5))
	await physics_frames(3)
	check_near(_punch(alone).amount, 20.0, "control: a crit of 20")
	# The second stands in the first's puddle; only the first was hit: one puddle for the two.
	_punch(first)
	check_eq(WaterPuddle.all(_player).size(), 2, "control: two puddles, one a crit")
	await seconds(3.3)
	check_near(_sum(alone, &"thermo_loop"), 6.0, "§8яф.21 one enemy in a puddle: over its 3 s all its 30 %% of the crit (20 -> 6)", 0.01)
	check_near(_sum(first, &"thermo_loop"), 3.0, "§8яф.21 two in a puddle: 15 %% each (the one hit)", 0.01)
	check_near(_sum(second, &"thermo_loop"), 3.0, "§8яф.21 and 15 %% the one beside it", 0.01)
	check(_sum(first, &"thermo_loop") + _sum(second, &"thermo_loop") <= 6.0 + 0.01, "§8яф.21 the sum over all in it never over 30 %% of the crit")
	check(WaterPuddle.all(_player).is_empty(), "control: 3 s, as ever")
	return true


func test_thermo_loop_two_puddles_over_one_another_give_each_its_own_portion() -> bool:
	_stage([&"thermo_loop"])
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # A sure crit past the cap.
	var first := _enemy(Vector3(6.0, 0.0, 0.0))
	var second := _enemy(Vector3(6.8, 0.0, 0.5))
	await physics_frames(3)
	# A crit on each: two puddles, each under its own, both enemies in both.
	_punch(first)
	_punch(second)
	var puddles := WaterPuddle.all(_player)
	check_eq(puddles.size(), 2, "§8яф.21 every crit its own puddle: the second is not poured into the first")
	for puddle in puddles:
		check(puddle.holds(first.global_position) and puddle.holds(second.global_position), "control: both stand in both")
		check_near(puddle.radius, 1.5, "§8яф.21 1.5 m, as ever")
	await seconds(3.3)
	var all := _sum(first, &"thermo_loop") + _sum(second, &"thermo_loop")
	check_near(all, 12.0, "§8яф.21 each puddle gives its own portion: two crits of 20 - 6 and 6 among the two", 0.01)
	check_near(_sum(first, &"thermo_loop"), 6.0, "each of the two half of either puddle: 3 + 3", 0.01)
	# Five in one puddle: a fifth each.
	_forget()
	var crowd: Array[Enemy] = []
	for index in 5:
		crowd.append(_enemy(Vector3(-6.0 + 0.5 * index, 0.0, 0.4 * (index % 2))))
	await physics_frames(3)
	_punch(crowd[2])
	await seconds(3.3)
	var given := 0.0
	for enemy in crowd:
		check_near(_sum(enemy, &"thermo_loop"), 1.2, "§8яф.21 five in a puddle: a fifth of its 6 each", 0.01)
		given += _sum(enemy, &"thermo_loop")
	check_near(given, 6.0, "the crowd multiplies nothing: 30 %% of the crit in all", 0.01)
	return true


# --- «Рассинхрон» -------------------------------------------------------------------

## The share «Рассинхрон» adds to a blow with `flashed` takings in the drum.
func _desync_share(flashed: int) -> float:
	return minf(Knob.default_of(&"trophy/desync/amp") * flashed, Knob.default_of(&"trophy/desync/most"))


func test_desync_a_shot_puts_those_it_hit_out_of_sync_with_a_flashed_card() -> bool:
	_stage([&"desync"])
	var near := _enemy(Vector3(2.0, 0.0, 0.0))
	var far := _enemy(Vector3(12.0, 0.0, 0.0))
	var seen: Array = []
	_trophies.desynced_one.connect(func(enemy: Node3D, seconds: float) -> void: seen.append([enemy, seconds]))
	await physics_frames(3)
	check(_controller.drum.overclock(&"wave"), "control: the wave overclocked, nothing flashed")
	_fire()
	_hero_hit(near, 100.0)
	_trophies.advance(0.02)
	check(not _took(near, &"wave").is_empty(), "control: the wave hit the near one")
	check(_trophies.desynced().is_empty() and seen.is_empty(), "§8яф.18 nothing flashed in the drum: nobody out of sync")
	check(_took(near, &"desync").is_empty(), "and no blow stronger")
	LoopDrum.flash(_controller, 1)
	_forget()
	_fire()
	check(not _took(near, &"wave").is_empty(), "control: the wave hit the near one again")
	check_eq(_trophies.desynced(), [near] as Array[Node3D], "§8яф.18 one flashed card: the one the shot hit is out of sync, the one it did not is not")
	check(_trophies.desynced_left(near) > 5.5 and _trophies.desynced_left(near) <= 6.0, "§8яф.18 for 6 s: %.2f left" % _trophies.desynced_left(near))
	check_near(_trophies.desynced_left(far), 0.0, "the far one in sync")
	check_eq(seen.size(), 1, "for its look: a word as one is put out of sync (Trophies.desynced_one)")
	_trophies.advance(0.05)
	check(_took(near, &"desync").is_empty(), "the shot that put it out of sync is not itself the stronger for it")
	# 6 s, then in sync again.
	_trophies.advance(6.0)
	check(_trophies.desynced().is_empty(), "§8яф.18 6 s, then in sync again")
	_forget()
	_hero_hit(near, 100.0)
	_trophies.advance(0.05)
	check(_took(near, &"desync").is_empty(), "and a blow on it is no stronger")
	return true


## The flashed takings of the whole drum count, one card's own ones too; past the limit more of them add nothing.
func test_desync_a_blow_is_stronger_for_each_flashed_taking_up_to_the_limit() -> bool:
	_stage([])
	LoopDrum.lay(_controller, [&"wave", &"wave_wide"])
	check(_controller.take_trophy(&"desync") >= 0, "control: the trophy in its slot")
	var near := _enemy(Vector3(2.0, 0.0, 0.0))
	await physics_frames(3)
	check(_controller.drum.flash(&"wave_wide") and _controller.drum.flash(&"wave_wide"), "control: a passive taken flashed twice")
	LoopDrum.flash(_controller, 1)
	for flashed: int in [3, 5, 12]:
		LoopDrum.flash(_controller, flashed - _controller.drum.flashed_total())
		check_eq(_controller.drum.flashed_total(), flashed, "control: so many takings")
		_hero_hit(near, 1.0, HitInfo.KIND_DRUM, &"wave")
		_trophies.advance(0.02)
		_forget()
		_hero_hit(near, 100.0)
		_trophies.advance(0.02)
		check_near(_sum(near, &"desync"), 100.0 * _desync_share(flashed), "§8яф.18 %d flashed: a blow stronger by its share" % flashed, 0.01)
	check(_desync_share(3) < _desync_share(5), "control: the limit is past three")
	check_near(_desync_share(12), Knob.default_of(&"trophy/desync/most"), "control: twelve are past the limit")
	return true


## A shot's blow is what the other trophies of a shot count: its repeat, «Рикошет», no resident's and no punch.
func test_desync_by_a_shot_s_blow_alone() -> bool:
	_stage([&"desync"])
	LoopDrum.flash(_controller, 3)
	await physics_frames(3)
	var at := Vector3(3.0, 0.0, 0.0)
	for tag: StringName in [&"wave", ShooterEffects.RICOCHET_TAG]:
		var struck := _enemy(at)
		_hero_hit(struck, 10.0, HitInfo.KIND_DRUM, tag)
		check(_trophies.desynced().has(struck), "§8яф.18 «%s»: out of sync" % tag)
		at.x += 2.0
	for row: Array in [[HitInfo.KIND_MELEE, &""], [HitInfo.KIND_DRUM, &"watch_code"], [HitInfo.KIND_DRUM, &"penalty"]]:
		var other := _enemy(at)
		_hero_hit(other, 10.0, row[0], row[1])
		check(not _trophies.desynced().has(other), "§8яф.18 %s: no shot's" % [row])
		at.x += 2.0
	return true


func test_desync_adds_a_blow_of_its_own_and_again_is_no_more() -> bool:
	_stage([&"desync"])
	LoopDrum.flash(_controller, 3)
	var share := _desync_share(3)
	var near := _enemy(Vector3(2.0, 0.0, 0.0))
	var other := _enemy(Vector3(12.0, 0.0, 0.0))
	await physics_frames(3)
	_fire()
	check(_trophies.desynced().has(near), "control: the near one out of sync")
	# A blow of the fists.
	_forget()
	_hero_hit(near, 100.0)
	check(_took(near, &"desync").is_empty(), "control: the added blow comes at the next step, not inside the blow")
	_trophies.advance(0.02)
	check_near(_sum(near, &"desync"), 100.0 * share, "§8яф.18 a blow of the fists on one out of sync: its share more", 0.01)
	_trophies.advance(0.02)
	check_eq(_took(near, &"desync").size(), 1, "§8яф.18 the added blow adds nothing to itself")
	for hit in _hits:
		if hit[2] == &"desync":
			check(not bool(hit[3]) and hit[4] == &"desync", "the added blow: no crit, the trophy's in the record")
	# A shot's blow.
	_forget()
	_hero_hit(near, 40.0, HitInfo.KIND_DRUM, &"stun")
	_trophies.advance(0.02)
	check_near(_sum(near, &"desync"), 40.0 * share, "§8яф.18 a shot's blow: its share more too", 0.01)
	# One in sync: nothing added.
	_forget()
	_hero_hit(other, 100.0)
	_trophies.advance(0.02)
	check(_took(other, &"desync").is_empty(), "one in sync takes the blow as it is")
	# A blow that is not the hero's: nothing added.
	near.hurtbox.take_hit(HitInfo.make(100.0, HitInfo.KIND_AREA, other, Vector3.RIGHT, 0.0, &"barrel"))
	_trophies.advance(0.02)
	check(_took(near, &"desync").is_empty(), "another's blow on one out of sync: nothing added")
	# The shot again: its 6 s again - and still one share, not two.
	_trophies.advance(3.0)
	var left := _trophies.desynced_left(near)
	check(left > 2.5 and left < 3.2, "control: half its time gone (%.2f s left)" % left)
	_fire()
	check(_trophies.desynced_left(near) > 5.5 and _trophies.desynced_left(near) <= 6.0, "§8яф.18 again: its 6 s again, not 6 on top (%.2f)" % _trophies.desynced_left(near))
	_trophies.advance(0.02)
	_forget()
	_hero_hit(near, 100.0)
	_trophies.advance(0.02)
	check_near(_sum(near, &"desync"), 100.0 * share, "§8яф.18 put out of sync twice: one share still", 0.01)
	return true


func test_desync_in_the_room_s_record() -> bool:
	_stage([&"desync"])
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	var near := _enemy(Vector3(2.0, 0.0, 0.0))
	await physics_frames(3)
	LoopDrum.flash(_controller, 3)
	_fire()
	_fire()
	_hero_hit(near, 100.0)
	_trophies.advance(0.02)
	var record: Dictionary = metrics.room_record().get("trophies", {})
	metrics.detach()
	check(record.has("desync"), "§8яф.18 «Рассинхрон» in the room's record: %s" % [record])
	if record.has("desync"):
		check_eq(int(record["desync"]["procs"]), 1, "§8яф.18 procs: the enemies put out of sync (one, though two shots hit it)")
		check_near(float(record["desync"]["damage"]), _sum(near, &"desync"), "§8яф.18 damage: what it added on those out of sync", 0.01)
		check(float(record["desync"]["damage"]) >= 100.0 * _desync_share(3) - 0.01, "control: the blow's share is in it")
	return true


# --- «Горячий цех» -------------------------------------------------------------------

func _billets() -> Array[HotBillet]:
	var out: Array[HotBillet] = []
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		if node is HotBillet and not node.is_queued_for_deletion():
			out.append(node as HotBillet)
	return out


func test_hot_shop_a_phantom_the_hero_killed_throws_a_billet_at_the_nearest_real_enemy() -> bool:
	_stage([&"hot_shop"])
	var phantom := _phantom(Vector3(10.0, 0.0, 0.0))
	check(Phantom.is_phantom(phantom), "control: a phantom")
	var target := _enemy(Vector3(10.0, 0.0, -5.0))
	var beside := _enemy(Vector3(11.2, 0.0, -5.0))
	var farther := _enemy(Vector3(10.0, 0.0, 7.0))
	var other_phantom := _phantom(Vector3(10.0, 0.0, -2.0), 5000.0)
	var health := _player.get_node(^"Health") as Health
	var thrown: Array[HotBillet] = []
	_trophies.billet_thrown.connect(func(billet: HotBillet) -> void: thrown.append(billet))
	await physics_frames(3)
	# The hero beside its target: his billet never burns him.
	_player.global_position = Vector3(9.0, 0.0, -5.0)
	var hero_hp := health.hp
	_hero_hit(phantom, 1000.0)
	check(phantom.health.is_dead(), "control: the hero killed the phantom")
	var billets := _billets()
	check_eq(billets.size(), 1, "§8яф.18 a phantom the hero killed throws a billet")
	if billets.is_empty():
		return true
	var billet := billets[0]
	check(Flat.distance(billet.at, target.global_position) < 0.01, "§8яф.18 at the nearest real enemy (a nearer phantom is none): %s" % billet.at)
	check(Flat.distance(billet.from, Vector3(10.0, 0.0, 0.0)) < 0.01, "from where the phantom fell")
	check_eq(thrown, [billet] as Array[HotBillet], "for its look: the throw's word (Trophies.billet_thrown)")
	check(billet.find_children("*", "Telegraph", true, false).is_empty() and billet.find_child("Telegraph", true, false) == null, "§8яф.18 the hero's billet: no red circle on the floor")
	var bar := billet.find_child("Bar", true, false) as MeshInstance3D
	var glow := bar.material_override as StandardMaterial3D if bar != null else null
	check(glow != null and glow.albedo_color == HotBillet.HOT and HotBillet.HOT != BrigadeBillet.HOT, "hot steel - white-hot, his own, not the Brigade's orange (task 58; test_trophy_look58)")
	check(_took(target, &"hot_shop").is_empty(), "control: on its way - nothing yet")
	await seconds(0.7)
	check(billet.is_landed(), "§8яф.18 0.6 s on its way")
	check_eq(_took(target, &"hot_shop"), [70.0] as Array[float], "§8яф.18 70 with nothing to inherit")
	check_eq(_took(beside, &"hot_shop"), [70.0] as Array[float], "§8яф.18 all within 2 m of its spot")
	check(_took(farther, &"hot_shop").is_empty(), "one outside its 2 m: nothing")
	check(beside.knockback_velocity().length() > 3.0, "§8яф.18 and a push out of its middle: %.1f m/s" % beside.knockback_velocity().length())
	check(beside.knockback_velocity().x > 0.0, "away from where it fell")
	check_near(health.hp, hero_hp, "never the hero standing by")
	check(other_phantom.health.hp == 5000.0, "control: the phantom 3 m off its spot untouched")
	for hit in _hits:
		if hit[2] == &"hot_shop":
			check_eq(hit[4], &"hot_shop", "the trophy's in the record")
	return true


func test_hot_shop_the_billet_strikes_with_the_fists_damage() -> bool:
	_stage([&"hot_shop"])
	Upgrades.apply({&"karepin": 1})
	var scale := Tuning.f(&"fists/damage_scale", 1.0)
	check(scale > 1.05, "control: «Карепин» on the fists' damage (%.2f)" % scale)
	var phantom := _phantom(Vector3(10.0, 0.0, 0.0))
	var target := _enemy(Vector3(10.0, 0.0, -5.0))
	await physics_frames(3)
	_hero_hit(phantom, 1000.0)
	await seconds(0.7)
	var took := _took(target, &"hot_shop")
	check(took.size() == 1 and absf(took[0] - 70.0 * scale) < 0.01, "§8яф.18 70 × the fists' damage: %s, wanted %.2f" % [took, 70.0 * scale])
	return true


func test_hot_shop_no_billet_for_one_killed_by_another_a_real_one_or_with_nobody_in_reach() -> bool:
	_stage([&"hot_shop"])
	var by_another := _phantom(Vector3(10.0, 0.0, 0.0))
	var real := _enemy(Vector3(10.0, 0.0, 2.0), 20.0)
	var target := _enemy(Vector3(10.0, 0.0, -5.0))
	await physics_frames(3)
	# A phantom another's blow killed (a barrel, a brute's own).
	by_another.hurtbox.take_hit(HitInfo.make(1000.0, HitInfo.KIND_AREA, target, Vector3.RIGHT, 0.0, &"barrel"))
	check(by_another.health.is_dead() and _billets().is_empty(), "§8яф.18 a phantom not the hero killed: no billet")
	# A real enemy the hero killed.
	_hero_hit(real, 1000.0)
	check(real.health.is_dead() and _billets().is_empty(), "§8яф.18 a real enemy killed: no billet")
	# A phantom the hero killed with nobody real within 8 m of it (a phantom is nobody).
	var lonely := _phantom(Vector3(-20.0, 0.0, 0.0))
	_phantom(Vector3(-18.0, 0.0, 0.0), 5000.0)
	await physics_frames(3)
	_hero_hit(lonely, 1000.0)
	check(lonely.health.is_dead() and _billets().is_empty(), "§8яф.18 no real enemy within 8 m of the phantom: no billet")
	# Without the trophy: nothing.
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	_controller.setup(rng)
	_controller.combat_active = true
	var plain := _phantom(Vector3(10.0, 0.0, -3.0))
	await physics_frames(3)
	_hero_hit(plain, 1000.0)
	check(plain.health.is_dead() and _billets().is_empty(), "no «Горячий цех» in the slots: no billet")
	return true


func test_hot_shop_a_billet_that_kills_a_phantom_throws_the_next_and_the_record_counts_them() -> bool:
	_stage([&"hot_shop"])
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	var first := _phantom(Vector3(10.0, 0.0, 0.0))
	var target := _enemy(Vector3(10.0, 0.0, -5.0))
	# A weak phantom by the target: the first billet kills it - by the hero's blow.
	var second := _phantom(Vector3(11.0, 0.0, -5.0), 20.0)
	# Its death as it comes (dead, it is soon freed).
	var died: Array[StringName] = []
	second.health.died.connect(func(hit: HitInfo) -> void: died.append(hit.tag))
	await physics_frames(3)
	_hero_hit(first, 1000.0)
	check_eq(_billets().size(), 1, "control: the first billet")
	await seconds(0.7)
	check_eq(died, [&"hot_shop"] as Array[StringName], "control: the billet killed the phantom by its target")
	check_eq(_billets().size(), 2, "§8яф.18 the billet's kill is the hero's: the next billet")
	await seconds(0.7)
	check_eq(_took(target, &"hot_shop"), [70.0, 70.0] as Array[float], "both at the real one")
	var record: Dictionary = metrics.room_record().get("trophies", {})
	metrics.detach()
	check(record.has("hot_shop"), "§8яф.18 «Горячий цех» in the room's record: %s" % [record])
	if record.has("hot_shop"):
		check_eq(int(record["hot_shop"]["procs"]), 2, "§8яф.18 procs: the billets thrown")
		check(float(record["hot_shop"]["damage"]) >= 140.0, "§8яф.18 damage: the billets' (%.0f)" % float(record["hot_shop"]["damage"]))
	return true
