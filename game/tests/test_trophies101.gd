## Rules §8яф.22 (task 101; the author: «трофеи кадровика давай возьмем по рекомендации»; the
## critic's cards of task 97; the lead: the third slot open now, the stamp and the sheets cold
## white with «ИСПОЛНЕНО», the Heavy's trophy silent at bosses): the Kadrovik's four.
## «Росчерк»: a blow his dash's i-frames took - the one that struck, within 8 m, takes 4 × the
## third blow of a series (60) and a stun of 0.5 s; once a dash; not a hit's grace, not far.
## «Штемпель»: an enemy he slammed - 0.3 s on, a plate of 2.2 m: 40 % of the slam's blow and a
## stun of 0.5 s to every enemy on it, no push; nothing for a slam not his; «ИСПОЛНЕНО», no red.
## «Взыскание»: every third hit of a shot on one enemy hits again as much (its own count; a
## resident's, a trophy's, the fists' never count); one or two strokes over it.
## «Личное дело»: 10 psychosis gained in a fight - a sheet (none out of a fight; no more than
## (100 - the floor) / 10); the ampoule or a breakdown throws them all at the nearest, 80
## each; nobody near - kept. The case after the Kadrovik: only once he is gone, by his desk;
## his four offered, the one taken in the third slot.
extends TestCase

const SOURCE := &"test_trophies101"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const PLATE := preload("res://drum/trophy_stamp.gd")

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _effects: ModuleEffects
## The hits the enemies took: [enemy, amount, tag].
var _hits: Array[Array] = []


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	Tiers.clear_numbers()
	KadrSeal.clear()
	Upgrades.clear()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit.amount, hit.tag])


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin; the loop's rewards' drum (the wave in its first chamber) as
## Stage.add_drum lays it, `ids` in their slots; in a fight; no crit.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_knob(&"crit/chance", 0.0)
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
	rng.seed = 101
	_controller.setup(rng)
	_controller.combat_active = true
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	_hits = []
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)


## A creep at `at`, standing still (no walk, no attack; its hurtbox and health as ever).
func _enemy(at: Vector3, hp: float = 5000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _sum(enemy: Node3D, tag: StringName) -> float:
	var all := 0.0
	for hit in _hits:
		if hit[0] == enemy and hit[2] == tag:
			all += float(hit[1])
	return all


func _count(tag: StringName) -> int:
	var all := 0
	for hit in _hits:
		if hit[2] == tag:
			all += 1
	return all


## A blow of the hero's of `amount` on `enemy` (no crit, no push).
func _hero_hit(enemy: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(amount, kind, _player, Vector3.RIGHT, 0.0, tag))


# --- the numbers ------------------------------------------------------------------------

func test_the_rule_s_numbers() -> bool:
	for pair: Array in [[&"trophy/sign/blow", 4.0], [&"trophy/sign/stun", 0.5], [&"trophy/sign/boss", 0.5], [&"trophy/sign/reach", 8.0],
			[&"trophy/stamp/delay", 0.3], [&"trophy/stamp/size", 2.2], [&"trophy/stamp/share", 0.4], [&"trophy/stamp/stun", 0.5],
			[&"trophy/penalty/every", 3.0], [&"trophy/penalty/more", 1.0], [&"trophy/case/per", 10.0], [&"trophy/case/damage", 80.0]]:
		check_near(float(Trophies.TUNING.get(StringName(pair[0]), -1.0)), pair[1], "§8яф.22 `%s` %s" % [pair[0], pair[1]])
	check_eq(ModuleDb.slot_boss(2), &"kadrovik", "§8яф.22 the third slot the Kadrovik's")
	check_eq(ModuleDb.slot_boss(3), &"", "§8яф.3 the fourth closed still")
	check_eq(PLATE.text(), "ИСПОЛНЕНО", "the lead: «ИСПОЛНЕНО» on the print (strings.csv)")
	return true


# --- «Росчерк» --------------------------------------------------------------------------

func test_flourish_answers_the_one_whose_blow_his_dash_took() -> bool:
	_stage([&"flourish"])
	var near := _enemy(Vector3(3.0, 0.0, 0.0))
	var far := _enemy(Vector3(-9.0, 0.0, 0.0))
	var health := _player.get_node(^"Health") as Health
	await physics_frames(3)
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	await physics_frames(1)
	check(_player.is_dash_invulnerable() and health.invulnerable, "control: in the dash's i-frames")
	var hp := health.hp
	health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, near))
	health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, far))
	check_near(health.hp, hp, "control: both blows dodged")
	check_near(_sum(near, &"flourish"), 0.0, "never from inside the enemy's own strike: at the next step")
	await physics_frames(2)
	check_near(_sum(near, &"flourish"), 60.0, "§8яф.22 the one that struck: 4 × the third blow of a series - 60", 0.01)
	check(near.is_stunned(), "§8яф.22 and stunned")
	check_near(_sum(far, &"flourish"), 0.0, "§8яф.22 9 m away (over 8): no answer")
	# The same one again in this dash: once a dash.
	if _player.is_dash_invulnerable():
		health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, near))
		await physics_frames(2)
		check_near(_sum(near, &"flourish"), 60.0, "once an attacker a dash")
	# Out of the dash: a blow his grace after a hit takes - no answer.
	for i in 60:
		if not _player.is_dash_invulnerable():
			break
		await physics_frames(1)
	_player.invulnerable_for(1.0)
	check(health.invulnerable and not _player.is_dash_invulnerable(), "control: a hit's grace, no dash")
	health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, near))
	await physics_frames(2)
	check_near(_sum(near, &"flourish"), 60.0, "§8яф.22 a hit's grace is no dash: no answer")
	return true


# --- «Штемпель» -------------------------------------------------------------------------

func _plates() -> Array[Node]:
	return tree.root.find_children("TrophyStamp*", "", true, false)


func test_rubber_stamp_a_plate_on_the_slam_s_spot() -> bool:
	_stage([&"rubber_stamp"])
	var slammed := _enemy(Vector3(5.0, 0.0, 0.0))
	var beside := _enemy(Vector3(5.8, 0.0, 0.4))
	var off := _enemy(Vector3(5.0, 0.0, 3.0))
	await physics_frames(3)
	# Not his slam (an enemy pushed another): no plate.
	Events.wall_slammed.emit(slammed, HitInfo.make(50.0, HitInfo.KIND_MELEE, off, Vector3.RIGHT, 0.0))
	await physics_frames(2)
	check(_plates().is_empty(), "§8яф.22 a slam not the hero's: no plate")
	Events.wall_slammed.emit(slammed, PlayerDamage.hit(50.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0))
	await physics_frames(2)
	check_eq(_plates().size(), 1, "§8яф.22 his slam: a plate")
	check_near(_sum(slammed, &"rubber_stamp"), 0.0, "§8яф.22 it falls 0.3 s on, not at once")
	await seconds(0.35)
	check_near(_sum(slammed, &"rubber_stamp"), 20.0, "§8яф.22 40 %% of the slam's blow (50 -> 20)", 0.01)
	check_near(_sum(beside, &"rubber_stamp"), 20.0, "§8яф.22 all on the plate of 2.2 m", 0.01)
	check_near(_sum(off, &"rubber_stamp"), 0.0, "§8яф.22 one off the plate: nothing")
	check(slammed.is_stunned() and beside.is_stunned() and not off.is_stunned(), "§8яф.22 a stun on the plate")
	check(not slammed.is_knocked() and not beside.is_knocked(), "§8яф.22 no push: no new slam")
	# Its look: the print «ИСПОЛНЕНО», cold white; no red anywhere.
	var plates := _plates()
	if not plates.is_empty():
		var word := plates[0].find_child("Word", true, false) as Label3D
		check(word != null and word.text == "ИСПОЛНЕНО", "the lead: the print «ИСПОЛНЕНО»")
		for node in plates[0].find_children("*", "GeometryInstance3D", true, false):
			var colour := Color.WHITE
			if node is Label3D:
				colour = (node as Label3D).modulate
			elif (node as GeometryInstance3D).material_override is StandardMaterial3D:
				colour = ((node as GeometryInstance3D).material_override as StandardMaterial3D).albedo_color
			check(not ((colour.h < 0.05 or colour.h > 0.93) and colour.s > 0.35), "no red on the hero's stamp: %s %s" % [node.name, colour])
	await seconds(2.2)
	check(_plates().is_empty(), "§8яф.22 the print 2 s, then gone")
	return true


# --- «Взыскание» ------------------------------------------------------------------------

func test_penalty_every_third_hit_of_a_shot_on_one_enemy_twice() -> bool:
	_stage([&"penalty"])
	var one := _enemy(Vector3(4.0, 0.0, 0.0))
	var other := _enemy(Vector3(-4.0, 0.0, 0.0))
	await physics_frames(3)
	_hero_hit(one, 30.0, HitInfo.KIND_DRUM, &"wave")
	await physics_frames(1)
	var marks := one.get_node_or_null(^"PenaltyMarks") as Label3D
	check(marks != null and marks.text == "I", "§8яф.22 one stroke over it")
	_hero_hit(one, 30.0, HitInfo.KIND_DRUM, &"wave")
	_hero_hit(other, 30.0, HitInfo.KIND_DRUM, &"wave")
	# Not a shot's: the fists, a resident's, a trophy's.
	_hero_hit(one, 30.0)
	_hero_hit(one, 30.0, HitInfo.KIND_DRUM, &"watch_code")
	_hero_hit(one, 30.0, HitInfo.KIND_DRUM, &"hot_shop")
	await physics_frames(1)
	check(marks != null and is_instance_valid(marks) and marks.text == "II", "two strokes: only the shot's hits count")
	check_near(_sum(one, &"penalty"), 0.0, "control: no penalty yet")
	_hero_hit(one, 30.0, HitInfo.KIND_DRUM, ShooterEffects.RICOCHET_TAG)
	await physics_frames(2)
	check_near(_sum(one, &"penalty"), 30.0, "§8яф.22 the third («Рикошет»'s counts): the hit again", 0.01)
	check(one.get_node_or_null(^"PenaltyMarks") == null, "its count begun anew: no stroke")
	check_near(_sum(other, &"penalty"), 0.0, "§8яф.22 each enemy its own count")
	for i in 3:
		_hero_hit(one, 30.0, HitInfo.KIND_DRUM, &"wave")
	await physics_frames(2)
	check_near(_sum(one, &"penalty"), 60.0, "§8яф.22 every third, again", 0.01)
	check_eq(_count(&"penalty"), 2, "a blow of its own each time")
	return true


# --- «Личное дело» ----------------------------------------------------------------------

func test_personal_file_sheets_by_psychosis_in_a_fight_thrown_by_the_ampoule() -> bool:
	_knob(&"psychosis/ampoules", 3.0)
	_stage([&"personal_file"])
	await physics_frames(3)
	var slot := ModuleDb.trophy_slot(&"personal_file")
	check_eq(slot, 2, "control: the third slot")
	_controller.combat_active = false
	_controller.add_psychosis(30.0, false)
	check_eq(_trophies.sheets(), 0, "§8яф.22 psychosis out of a fight: no sheet")
	_controller.combat_active = true
	_controller.add_psychosis(25.0, false)
	check_eq(_trophies.sheets(), 2, "§8яф.22 25 gained in a fight: two sheets")
	var info := _controller.trophy_slot(slot)
	check_eq(int(info.get("count", -1)), 2, "§8яф.22 the slot says the sheets")
	var most := floori((Psychosis.MAX - _controller.psychosis_floor()) / 10.0 + 0.001)
	check_eq(int(info.get("count_most", -1)), most, "§8яф.22 the most: (100 - the floor) / 10")
	# No enemy near: the ampoule throws nothing, the file keeps them.
	check(_controller.use_ampoule(), "control: the ampoule pricked")
	await physics_frames(2)
	check_eq(_trophies.sheets(), 2, "§8яф.22 nobody near: the sheets kept")
	var nearest := _enemy(Vector3(3.0, 0.0, 0.0))
	var farther := _enemy(Vector3(-6.0, 0.0, 0.0))
	await physics_frames(2)
	_controller.add_psychosis(5.0, false)
	check_eq(_trophies.sheets(), 3, "control: three sheets (the 5 left over and 5)")
	check(_controller.use_ampoule(), "control: the ampoule pricked again")
	check_eq(_trophies.sheets(), 0, "§8яф.22 the ampoule: all thrown")
	await seconds(1.0)
	check_near(_sum(nearest, &"personal_file"), 160.0, "§8яф.22 one each on the nearest, round again: two on the nearest, 80 each", 0.01)
	check_near(_sum(farther, &"personal_file"), 80.0, "§8яф.22 one on the next", 0.01)
	# The cap: no more than the file holds.
	_controller.add_psychosis(Psychosis.MAX, false)
	await physics_frames(2)
	check(_trophies.sheets() <= _trophies.sheets_most(), "§8яф.22 never more than (100 - the floor) / 10")
	return true


func test_personal_file_a_breakdown_throws_them() -> bool:
	_stage([&"personal_file"])
	var enemy := _enemy(Vector3(4.0, 0.0, 0.0))
	await physics_frames(3)
	_controller.add_psychosis(20.0, false)
	check_eq(_trophies.sheets(), 2, "control: two sheets")
	var before := _count(&"personal_file")
	_controller.set_psychosis_total(Psychosis.MAX)
	check(PsychosisLoop.breaking(tree), "control: a breakdown")
	check_eq(_trophies.sheets(), 0, "§8яф.22 a breakdown throws the file")
	await seconds(1.0)
	check(_count(&"personal_file") - before >= 2, "§8яф.22 its sheets struck: %d" % (_count(&"personal_file") - before))
	check(_sum(enemy, &"personal_file") >= 160.0 - 0.01, "80 each")
	return true


# --- the case after the Kadrovik --------------------------------------------------------

## Any Kadrovik still in the tree.
func _kadrovik_here() -> bool:
	for node in tree.root.find_children("*", "CharacterBody3D", true, false):
		if node is Kadrovik and not node.is_queued_for_deletion():
			return true
	return false


func test_his_case_only_once_he_is_gone_by_his_desk_his_four_in_the_third_slot() -> bool:
	for pair: Array in [[&"run/structure", 1.0], [&"run/rewards", 1.0], [&"run/tiers", 3.0], [&"run/roof", 1.0], [&"run/start_tier", 3.0],
			[&"run/start_at_boss", 1.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0], [&"trophy/drop", 1.0]]:
		_knob(pair[0], pair[1])
	Tuning.set_value(&"drum/preset", float(DrumPresets.STEP_3))
	MetaStore.reach_tier(3)
	var arena := Arena.new()
	add_node(arena)
	var hero := CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	hero.add_child(health)
	add_node(hero)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, hero, waves, scenes)
	var drum := DrumController.new()
	add_node(drum)
	director.bind_drum(drum)
	var offers: Array = []
	director.augment_offered.connect(func(ids: Array[StringName]) -> void: offers.append(ids))
	director.begin(10101)
	await physics_frames(3)
	var kadr: Kadrovik = null
	for enemy in waves.get_enemies():
		if enemy is Kadrovik:
			kadr = enemy as Kadrovik
	check(kadr != null, "control: the Kadrovik came")
	if kadr == null:
		return true
	kadr.section = 3
	kadr.open_window(Kadrovik.PAD, 5.0)
	kadr.health.apply_hit(HitInfo.make(kadr.health.hp + 100.0, HitInfo.KIND_MELEE, hero, Vector3.FORWARD, 3.0))
	var cleared_with_him := false
	var trophy: AugmentPickup = null
	for i in 600:
		await physics_frames(1)
		if director.state == RunDirector.State.CLEARED and _kadrovik_here() and director.trophy_pickup() != null:
			cleared_with_him = true
		trophy = director.trophy_pickup()
		if trophy != null and not _kadrovik_here():
			break
	check(not cleared_with_him, "§8яф.22 no case while he is still there (his fall takes all of his)")
	check(trophy != null, "§8щ.1 his trophy after his fall")
	if trophy == null:
		return true
	check(not _kadrovik_here(), "control: he is gone")
	await physics_frames(5)
	check(is_instance_valid(trophy) and trophy.is_inside_tree(), "the case is not his: it stays")
	var desk := arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y))
	check(Enemy.flat_distance(trophy.global_position, desk) < 4.0, "§8щ.1 by his desk: %.1f m" % Enemy.flat_distance(trophy.global_position, desk))
	trophy.taken.emit(trophy)
	await physics_frames(1)
	check(not offers.is_empty() and offers[0] == ModuleDb.trophy_ids(&"kadrovik"), "§8яф.22 his four offered: %s" % [offers])
	check(director.take_augment(&"personal_file", -1), "taken, no chamber")
	check_eq(drum.trophy_slots(), [&"", &"", &"personal_file", &""] as Array[StringName], "§8яф.22 in the third slot")
	return true
