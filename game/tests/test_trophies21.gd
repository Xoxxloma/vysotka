## Rules §8щ (task 21, idea 11): the bosses' trophies. Slice A: the six by the
## catalog (a boss's three by the tier; a passive one misfires; never an elite's
## offer; a gear in cold white on the cards and the circle); a boss down and the
## run going on - its container «ТРОФЕЙ» where it fell, the door saying «Трофей не
## взят» once, E - its three, then its chamber; none at the run's last boss.
## «Перекур» (2 s with no damage taken in a fight, hitting allowed - 3 a second,
## 30 a room) and «Встречный план» (7 a switching off; full - a shot with no
## cooldown, twice as strong) - §8щ.6.
extends TestCase

const SOURCE := &"test_trophies21"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const KEEP_OUT_TEAL := Vector2(0.42, 0.56)
const KEEP_OUT_VIOLET := Vector2(0.7, 0.86)

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _hero: CharacterBody3D
var _drum: DrumController
var _offers: Array = []
var _captions: Array[String] = []
var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _effects: ModuleEffects


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


# --- the six -----------------------------------------------------------------------

func test_the_six_by_the_catalog() -> bool:
	check_eq(ModuleDb.trophy_ids(&"trio"), [&"thermo_loop", &"ram_drive", &"watch_code"] as Array[StringName], "§8щ.2 the Trio's three")
	check_eq(ModuleDb.trophy_ids(&"brigade"), [&"coupling", &"counter_plan", &"smoke_break"] as Array[StringName], "§8щ.3 the Brigade's three")
	check_eq(ModuleDb.trophies_of_tier(1), ModuleDb.trophy_ids(&"trio"), "tier 1's boss: the Trio's")
	check_eq(ModuleDb.trophies_of_tier(2), ModuleDb.trophy_ids(&"brigade"), "tier 2's: the Brigade's")
	check(ModuleDb.trophies_of_tier(3).is_empty(), "the roof's: none")
	var titles := {&"thermo_loop": "Термоконтур", &"ram_drive": "Таран-привод", &"watch_code": "Код вахты",
		&"coupling": "Сцепка", &"counter_plan": "Встречный план", &"smoke_break": "Перекур"}
	var passive := {&"thermo_loop": true, &"ram_drive": false, &"watch_code": true,
		&"coupling": false, &"counter_plan": true, &"smoke_break": true}
	for id: StringName in titles:
		var def := ModuleDb.get_def(id)
		check(def != null and ModuleDb.has(id) and ModuleDb.is_trophy(id), "%s known" % id)
		if def == null:
			continue
		check_eq(def.title, titles[id], "§8щ the catalog's name")
		check_eq(def.category, ModuleDb.TROPHY, "a trophy's category")
		check_eq(ModuleDb.is_passive(id), bool(passive[id]), "§8щ.1 %s: %s" % [id, "passive - a misfire" if passive[id] else "active - it fires"])
		check(not ModuleDb.passive_ids().has(id) and not ModuleDb.augment_actives().has(id) and not ModuleDb.ids().has(id), "not an elite's augment, not loot: %s" % id)
		check(not def.text.is_empty(), "its line")
		var line := def.text.trim_suffix(".")
		line = line.substr(0, 1).to_lower() + line.substr(1)
		check_eq(_catalog_line(def.title), line, "§8щ.5 its card's line the catalog's: «%s»" % def.title)
	# Never in an elite's offer.
	_stage([])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 200:
		for id in Augments.draw_offer(_controller.drum, 4, rng):
			check(not ModuleDb.is_trophy(id), "§8щ.1 an elite's offer has no trophy: %s" % id)
	# A gear in cold white: no signal's colour.
	var white := CardFrame.color_of(CardFrame.ELITE)
	check(white == ModuleDb.TROPHY_COLOR, "§8щ.4 the trophy's frame cold white")
	var teal := white.h >= KEEP_OUT_TEAL.x and white.h <= KEEP_OUT_TEAL.y and white.s >= 0.35
	var violet := white.h >= KEEP_OUT_VIOLET.x and white.h <= KEEP_OUT_VIOLET.y and white.s >= 0.3
	var red := (white.h < 0.03 or white.h > 0.95) and white.s > 0.5
	check(not teal and not violet and not red and white.v > 0.9, "a white, no signal's: %s" % white)
	return true


## The effect of «`title`» in docs/catalog.md's trophies' tables ("" none).
static func _catalog_line(title: String) -> String:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var inside := false
	for row in text.split("\n"):
		if row.begins_with("## "):
			inside = row.strip_edges() == "## Элитные аугментации — трофеи боссов"
			continue
		if inside and row.begins_with("| «%s» |" % title):
			return row.split("|")[4].strip_edges()
	return ""


func test_a_trophy_s_chamber_its_frame_and_its_misfire() -> bool:
	_stage([&"counter_plan", &"ram_drive"])
	var drum := _controller.drum
	check_eq(ChamberChoiceScreen.frame_kind(drum, 1), CardFrame.ELITE, "§8щ.4 the passive trophy's chamber: the gear")
	check_eq(ChamberChoiceScreen.frame_kind(drum, 2), CardFrame.ELITE, "the active one's too")
	check(drum.is_passive_chamber(1) and not drum.is_passive_chamber(2), "§8щ.1 the passive one's chamber misfires, the active one's fires")
	check_eq(Psychosis.base([&"counter_plan"] as Array[StringName]), Psychosis.base([&"kinetic"] as Array[StringName]), "the psychosis base: as an augment")
	return true


# --- the boss down --------------------------------------------------------------

## The director with stand-in enemies and the rewards' drum (test_tier_augments');
## `tiers` and the roof as asked.
func _build(tiers: int = 2, roof: bool = false) -> void:
	tree.paused = false
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", float(DrumPresets.STEP_3))
	_knob(&"run/rewards", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"run/tiers", float(tiers))
	_knob(&"run/roof", 1.0 if roof else 0.0)
	_knob(&"trophy/drop", 1.0)
	MetaStore.reach_tier(3)
	_arena = Arena.new()
	add_node(_arena)
	_hero = CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	_hero.add_child(health)
	add_node(_hero)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE, RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _hero, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_offers = []
	_captions = []
	_director.augment_offered.connect(func(ids: Array[StringName]) -> void: _offers.append(ids))
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	_director.begin(8011)
	await physics_frames(3)


## Tier `tier`'s boss room; the boss down (the Trio's fall; a cleared room for
## tier 2's).
func _boss_down(tier: int) -> void:
	_director.call(&"_enter_tier", tier, true)
	await physics_frames(4)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: tier %d's boss room" % tier)
	if tier == 1:
		Events.boss_fell.emit(null)
	else:
		for step in 600:
			if _director.state != RunDirector.State.FIGHT:
				break
			for enemy in _waves.get_enemies():
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
			await physics_frames(2)
	await physics_frames(2)


func _open_door() -> Door:
	for door in _arena.get_doors():
		if door.is_open():
			return door
	return null


func test_the_trio_down_her_trophy_and_the_door_says_so_once() -> bool:
	await _build()
	var dropped: Array = []
	_director.trophy_dropped.connect(func(pickup: AugmentPickup) -> void: dropped.append(pickup))
	await _boss_down(1)
	check_eq(_director.state, RunDirector.State.CLEARED, "control: the run goes on")
	var trophy := _director.trophy_pickup()
	check(trophy != null and dropped.size() == 1 and dropped[0] == trophy, "§8щ.1 her trophy lies")
	if trophy == null:
		return true
	var title := trophy.find_child("Title", true, false) as Label3D
	check(title != null and title.text == "ТРОФЕЙ", "«ТРОФЕЙ» over it")
	var glow := trophy.find_child("Glow", true, false) as OmniLight3D
	check(glow != null and glow.light_color == ModuleDb.TROPHY_COLOR, "§8щ.4 cold white")
	var door := _open_door()
	check(door != null, "control: the door to the stairs open")
	if door == null:
		return true
	door.entered.emit(door.kind)
	await physics_frames(2)
	check(_captions.has(Strings.of(RunDirector.CAPTION_TROPHY_LEFT)), "§8щ.1 (the lead) «Трофей не взят»")
	check(_director.run.level == 1 and _director.state == RunDirector.State.CLEARED, "the hero still in her room")
	check(door.is_open(), "the door open again")
	door.entered.emit(door.kind)
	await physics_frames(4)
	check_eq(_director.run.level, 2, "once: pushed into again, the door lets him go - the trophy left behind")
	return true


func test_her_three_then_the_chamber() -> bool:
	await _build()
	await _boss_down(1)
	var trophy := _director.trophy_pickup()
	check(trophy != null, "control: her trophy")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await physics_frames(1)
	check_eq(_director.state, RunDirector.State.CHOOSE, "§8щ.1 E: the choice")
	check(tree.paused, "the game still")
	check_eq(_offers.size(), 1, "one offer")
	if _offers.is_empty():
		return true
	check_eq(_offers[0], ModuleDb.trophy_ids(&"trio"), "§8щ.2 her three")
	var chambers := _director.augment_chambers(&"watch_code")
	check(not chambers.is_empty(), "a chamber for it")
	check(_director.take_augment(&"watch_code", chambers[0]), "§8щ.1 then its chamber")
	check(_drum.drum.module_ids().has(&"watch_code"), "in the drum")
	check(_captions.has("ТРОФЕЙ: «Код вахты»"), "«ТРОФЕЙ: «Код вахты»»: %s" % [_captions])
	check(_director.trophy_pickup() == null and not tree.paused, "taken: gone, the game on")
	var door := _open_door()
	if door != null:
		door.entered.emit(door.kind)
		await physics_frames(4)
		check_eq(_director.run.level, 2, "nothing left behind: the door lets him go at once")
	return true


func test_the_brigade_s_three_on_tier_2() -> bool:
	await _build(2, true)
	await _boss_down(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "control: the run goes on to the roof")
	var trophy := _director.trophy_pickup()
	check(trophy != null, "§8щ.1 tier 2's boss down: its trophy")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await physics_frames(1)
	check(not _offers.is_empty() and _offers[0] == ModuleDb.trophy_ids(&"brigade"), "§8щ.3 the Brigade's three: %s" % [_offers])
	check(_director.scrap_augments(), "«В ЛОМ» as for an augmentation")
	return true


func test_none_at_the_run_s_last_boss_nor_with_the_knob_off() -> bool:
	await _build(1)
	await _boss_down(1)
	check_eq(_director.state, RunDirector.State.VICTORY, "control: her fall ends the run")
	check(_director.trophy_pickup() == null, "§8щ.1 the run ends there: no trophy")
	await _build(2)
	_knob(&"trophy/drop", 0.0)
	await _boss_down(1)
	check(_director.trophy_pickup() == null, "trophy/drop 0: none")
	return true


# --- «Перекур», «Встречный план» -------------------------------------------------

## The hero at the origin aiming at -Z; the rewards' drum (as Stage.add_drum lays
## it) with `ids` put into chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_knob(&"drum/cooldown", 6.0)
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
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func test_smoke_break_two_quiet_seconds_three_a_second_thirty_a_room() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	health.hp = 20.0
	_trophies.advance(1.5)
	check_near(health.hp, 20.0, "§8щ.3 under 2 s quiet: nothing")
	_trophies.advance(0.5)
	_trophies.advance(1.0)
	check_near(health.hp, 23.0, "§8щ.3 2 s quiet: 3 a second", 0.01)
	health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	var hurt := health.hp
	_trophies.advance(1.9)
	check_near(health.hp, hurt, "damage taken: the quiet begins again")
	_trophies.advance(0.1)
	for i in 30:
		_trophies.advance(1.0)
	check_near(_trophies.smoked(), 30.0, "§8щ.3 30 a room at most", 0.01)
	var capped := health.hp
	_trophies.advance(5.0)
	check_near(health.hp, capped, "no more this room")
	Events.door_taken.emit(Door.KIND_NEXT)
	_trophies.advance(3.0)
	check(health.hp > capped, "a new room: again")
	_controller.combat_active = false
	var calm := health.hp
	_trophies.advance(5.0)
	check_near(health.hp, calm, "no fight: no break to take")
	return true


func test_smoke_break_hitting_allowed() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	health.hp = 20.0
	_trophies.advance(1.8)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	fists.swing_resolved.emit(1, 0)
	_trophies.advance(1.2)
	check_near(health.hp, 23.0, "§8щ.6 hitting allowed: 2 s with no damage heal on", 0.01)
	return true


func test_counter_plan_seven_a_switching_off_full_a_free_double_shot() -> bool:
	_stage([&"counter_plan"])
	check_near(_trophies.plan(), 0.0, "control: the plan at 0")
	for i in 14:
		Events.enemy_died.emit(null, null)
	check_near(_trophies.plan(), 98.0, "§8щ.6 7 a switching off")
	Events.enemy_died.emit(null, null)
	check_near(_trophies.plan(), 100.0, "to 100")
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	# The wave sits in chamber 1: the drum turned back to it and fired.
	_controller.drum.hammer = 0
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: the wave fired")
	var plan_hit := 1000.0 - near.health.hp
	check_near(_controller.cooldown_left(), 0.0, "§8щ.3 full: no cooldown")
	check_near(_trophies.plan(), 0.0, "the plan back to 0")
	near.health.reset()
	_controller.drum.hammer = 0
	check(_controller.fire(), "control: fired again at once")
	var plain_hit := 1000.0 - near.health.hp
	check(plain_hit > 0.0, "control: the wave hit")
	check_near(plan_hit, plain_hit * 2.0, "§8щ.3 the plan's shot twice as strong", 0.01)
	check(_controller.cooldown_left() > 5.0, "the next one costs its cooldown")
	return true


func test_counter_plan_on_the_drum_s_circle() -> bool:
	_stage([&"kinetic"])
	var widget := DrumWidget.new()
	add_node(widget)
	widget.bind(_controller)
	await frames(2)
	check_eq(widget.plan_text(), "", "no «Встречный план» in the drum: no plan")
	_controller.install(2, &"counter_plan")
	await frames(1)
	check_eq(widget.plan_text(), "ПЛАН 0 %", "§8щ.3 the plan by the drum")
	for i in 10:
		Events.enemy_died.emit(null, null)
	await frames(1)
	check_eq(widget.plan_text(), "ПЛАН 70 %", "its share")
	return true


# --- slice B: «Термоконтур», «Таран-привод», «Сцепка» -----------------------------

## Fires the drum's chamber `chamber` now (the hammer turned to it, the cooldown past).
func _fire(chamber: int) -> void:
	_controller.drum.hammer = chamber
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: chamber %d fired" % (chamber + 1))


func test_thermo_loop_every_fourth_hit_boils_the_enemies_not_the_hero() -> bool:
	_stage([&"thermo_loop"])
	var creep := _creep(Vector3(1.0, 0.0, 0.0))
	await physics_frames(2)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	var health := _player.get_node(^"Health") as Health
	var hero_hp := health.hp
	for i in 3:
		fists.swing_resolved.emit(1, 0)
	fists.swing_resolved.emit(0, 0)
	check(tree.get_nodes_in_group(WaterPuddle.GROUP).is_empty(), "§8щ.2 three hits and a miss: no water yet")
	fists.swing_resolved.emit(1, 0)
	var puddles := tree.get_nodes_in_group(WaterPuddle.GROUP)
	check_eq(puddles.size(), 1, "§8щ.2 the fourth hit: boiling water round the hero")
	if puddles.is_empty():
		return true
	var puddle := puddles[0] as WaterPuddle
	check(puddle.burns_enemies_only(), "it burns the enemies, not the hero")
	check_near(puddle.radius, 2.0, "§8щ.2 2 m round him")
	check(puddle.find_child("Steam", true, false) != null, "with steam (not red)")
	await seconds(1.05)
	var burnt := 1000.0 - creep.health.hp
	check(burnt >= 8.0 - 0.01 and burnt <= 12.0 + 0.01, "§8щ.2 8 a second to the enemy in it: %.1f in 1 s" % burnt)
	check_near(health.hp, hero_hp, "never the hero standing in it")
	await seconds(2.2)
	check(tree.get_nodes_in_group(WaterPuddle.GROUP).is_empty(), "§8щ.2 gone after 3 s")
	return true


func test_ram_drive_drags_and_a_wall_stuns_for_two_seconds() -> bool:
	_stage([&"ram_drive"])
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 3.0, 0.6)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, -6.5)
	add_node(wall)
	var creep := _creep(Vector3(0.0, 0.0, -2.0))
	var slams: Array = []
	var on_slam := func(enemy: Node3D, _hit: HitInfo) -> void:
		if enemy == creep:
			slams.append(Time.get_ticks_msec())
	Events.wall_slammed.connect(on_slam)
	await physics_frames(3)
	_fire(1)
	var stunned_at := -1.0
	for frame in 90:
		await physics_frames(1)
		if not slams.is_empty() and stunned_at < 0.0:
			stunned_at = 0.0
			check(_effects.was_dragged(creep), "§8щ.2 dragged by it")
			break
	Events.wall_slammed.disconnect(on_slam)
	check(1000.0 - creep.health.hp >= 30.0 - 0.01, "§8щ.2 struck by the ram: %.1f" % (1000.0 - creep.health.hp))
	check(not slams.is_empty(), "§8щ.2 dragged into the wall 4.5 m on: slammed")
	if slams.is_empty():
		return true
	await seconds(1.6)
	check(creep.is_stunned(), "§8щ.2 still stunned 1.6 s after (a wall's own stun is 0.6 s)")
	await seconds(0.6)
	check(not creep.is_stunned(), "2 s, then free")
	return true


func test_coupling_pulls_three_in_the_lane_together() -> bool:
	_stage([&"coupling"])
	var near := _creep(Vector3(0.0, 0.0, -3.0))
	var mid := _creep(Vector3(1.0, 0.0, -5.0))
	var far := _creep(Vector3(-1.0, 0.0, -7.0))
	var fourth := _creep(Vector3(0.0, 0.0, -8.5))
	var aside := _creep(Vector3(4.0, 0.0, -4.0))
	var beyond := _creep(Vector3(0.0, 0.0, -12.0))
	await physics_frames(3)
	var spread := near.global_position.distance_to(far.global_position)
	_fire(1)
	check_eq(_trophies.pulls(), 1, "§8щ.3 the chain thrown")
	var links := tree.root.find_children("Coupling*", "MeshInstance3D", true, false)
	check_eq(links.size(), 3, "its chain from the hero through the three")
	await seconds(0.45)
	for creep: Enemy in [near, mid, far]:
		check_near(1000.0 - creep.health.hp, 20.0, "§8щ.3 the three in the lane: collided, 20", 0.01)
		check(creep.is_stunned(), "§8щ.3 and stunned")
	check(near.global_position.distance_to(far.global_position) < spread - 1.0, "§8щ.3 pulled together: %.1f -> %.1f m" % [spread, near.global_position.distance_to(far.global_position)])
	for creep: Enemy in [fourth, aside, beyond]:
		check_near(creep.health.hp, 1000.0, "the fourth in the lane, one aside, one beyond: untouched")
	await seconds(1.0)
	check(not near.is_stunned(), "§8щ.3 1 s stunned")
	check(tree.root.find_children("Coupling*", "MeshInstance3D", true, false).is_empty(), "the chain gone")
	return true


# --- slice C: «Код вахты» ----------------------------------------------------------

func test_watch_code_two_residents_fight_for_the_hero() -> bool:
	_stage([&"watch_code"])
	var creep := _creep(Vector3(6.0, 0.0, -6.0))
	var health := _player.get_node(^"Health") as Health
	await physics_frames(3)
	var hero_hp := health.hp
	_fire(1)
	await physics_frames(1)
	check(_trophies.residents().is_empty(), "§8щ.2 its own chamber misfires: nobody called")
	_fire(0)
	await physics_frames(1)
	var residents := _trophies.residents()
	check_eq(residents.size(), 2, "§8щ.2 a shot of the drum: two residents")
	for resident in residents:
		check(resident.find_children("*", "Hurtbox", true, false).is_empty(), "no hurtbox: no enemy strikes it")
		check(resident.look != null and resident.look.model_name == WatchResident.MODEL, "the creep's model")
		if resident.look != null and resident.look.has_model():
			var rimmed := 0
			for node in resident.look.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				for surface in (mesh.mesh.get_surface_count() if mesh.mesh != null else 0):
					var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
					if toon != null and toon.next_pass is ShaderMaterial:
						var rim := toon.next_pass as ShaderMaterial
						check_eq(rim.get_shader_parameter(&"ink_color"), Palette.ALLY, "§8щ.2 our ochre rim, not the enemies' red")
						rimmed += 1
			check(rimmed > 0, "its rim on its materials")
	await seconds(4.0)
	check(1000.0 - creep.health.hp >= 20.0, "§8щ.2 they fight the nearest enemy: %.0f" % (1000.0 - creep.health.hp))
	check_near(health.hp, hero_hp, "§8щ.2 never the hero")
	var blows := 0
	for resident in _trophies.residents():
		blows += resident.blows()
	check(blows >= 2, "blows of 10: %d" % blows)
	_fire(0)
	await physics_frames(1)
	residents = _trophies.residents()
	check_eq(residents.size(), 2, "§8щ.2 no more than two at once")
	for resident in residents:
		check(resident.life > 7.9, "a new shot: their time again")
	await seconds(8.2)
	check(_trophies.residents().is_empty(), "§8щ.2 8 s, then gone")
	_fire(0)
	await physics_frames(1)
	check_eq(_trophies.residents().size(), 2, "called again")
	Events.door_taken.emit(Door.KIND_NEXT)
	await physics_frames(1)
	check(_trophies.residents().is_empty(), "a door: they stay behind")
	return true


## The lead (И11's frames): a trophy's name inside its gear's inner ring - a
## long word's letters smaller, no word wider than the ring.
func test_a_trophy_s_name_fits_its_gear() -> bool:
	for title: String in ["«Термоконтур»", "«Таран-привод»", "«Встречный план»"]:
		var label := UiStyle.label(title, UiStyle.FONT_BODY)
		add_node(label)
		CardChoiceScreen.fit_words(label, CardChoiceScreen.NAME_WIDTH_GEAR)
		var size := label.get_theme_font_size(&"font_size")
		var font := label.get_theme_font(&"font")
		for word in title.split(" ", false):
			var width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			check(width <= CardChoiceScreen.NAME_WIDTH_GEAR, "%s: «%s» %.0f px in %.0f at %d" % [title, word, width, CardChoiceScreen.NAME_WIDTH_GEAR, size])
		check(size >= CardChoiceScreen.NAME_FONT_MIN, "%s: no smaller than %d" % [title, CardChoiceScreen.NAME_FONT_MIN])
	return true
