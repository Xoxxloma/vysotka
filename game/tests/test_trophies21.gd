## Rules §8щ (task 21, idea 11) as §8яф (task 55) and §8яф.12-17 (task 56) left
## them: the bosses' trophies. The twelve by the catalog (§8яф.22, task 101: the Kadrovik's four) (a boss's four by the tier,
## §8яф.18: one a style's branch; all passive; never an elite's offer; a gear in
## cold white on the cards); a boss down and the run going on - its container
## «ТРОФЕЙ» where it fell, the door saying «Трофей не взят» once, E - its four (the
## author: «все четыре»), the one taken into its boss's slot of the drum with no
## chamber chosen (one a boss); none at the run's last boss.
## «Перекур» (a quarter of a hit back once nobody is within 4 m inside 4 s),
## «Встречный план» (10 an enemy a shot or a resident killed, no top; a shot at 100
## and over - no cooldown, twice as strong, 100 off the plan), «Термоконтур» (a crit:
## a puddle under the enemy), «Сцепка» (a dash through enemies couples them, a blow
## on one shared), «Код вахты» (a shot calls a resident for 5 s, they add up). What
## they inherit of the hero's build, the numbers and the record: test_trophies55.gd;
## the fourth ones («Рассинхрон», «Горячий цех») and the divided puddle:
## test_trophies56.gd; the slots: test_trophy_slots55.gd.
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
## _build(): a run's record beside the director when asked for (before the run begins).
var _with_record: bool = false
var _record: RunLog


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	_with_record = false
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

func test_the_twelve_by_the_catalog() -> bool:
	check_eq(ModuleDb.trophy_ids(&"trio"), [&"thermo_loop", &"ram_drive", &"watch_code", &"desync"] as Array[StringName], "§8яф.18 the Trio's four")
	check_eq(ModuleDb.trophy_ids(&"brigade"), [&"coupling", &"counter_plan", &"smoke_break", &"hot_shop"] as Array[StringName], "§8яф.18 the Brigade's four")
	check_eq(ModuleDb.trophy_slot(&"desync"), 0, "§8яф.18 the Trio's fourth: her slot, the first")
	check_eq(ModuleDb.trophy_slot(&"hot_shop"), 1, "§8яф.18 the Brigade's fourth: its slot, the second")
	# §8яф.22 (task 101): the Kadrovik's four, tier 3's - the third slot.
	check_eq(ModuleDb.trophy_ids(&"kadrovik"), [&"flourish", &"rubber_stamp", &"penalty", &"personal_file"] as Array[StringName], "§8яф.22 the Kadrovik's four")
	for id in ModuleDb.trophy_ids(&"kadrovik"):
		check_eq(ModuleDb.trophy_slot(id), 2, "§8яф.22 %s: his slot, the third" % id)
	check_eq(ModuleDb.trophies_of_tier(1), ModuleDb.trophy_ids(&"trio"), "tier 1's boss: the Trio's")
	check_eq(ModuleDb.trophies_of_tier(2), ModuleDb.trophy_ids(&"brigade"), "tier 2's: the Brigade's")
	check_eq(ModuleDb.trophies_of_tier(3), ModuleDb.trophy_ids(&"kadrovik"), "§8яф.22 tier 3's: the Kadrovik's")
	check(ModuleDb.trophies_of_tier(4).is_empty(), "tier 4's (no boss yet) and the roof's: none")
	var titles := {&"thermo_loop": "Термоконтур", &"ram_drive": "Таран-привод", &"watch_code": "Код вахты", &"desync": "Рассинхрон",
		&"coupling": "Сцепка", &"counter_plan": "Встречный план", &"smoke_break": "Перекур", &"hot_shop": "Горячий цех",
		&"flourish": "Росчерк", &"rubber_stamp": "Штемпель", &"penalty": "Взыскание", &"personal_file": "Личное дело"}
	check_eq(ModuleDb.TROPHY_ROWS.size(), titles.size(), "twelve trophies in all")
	for id: StringName in titles:
		var def := ModuleDb.get_def(id)
		check(def != null and ModuleDb.has(id) and ModuleDb.is_trophy(id), "%s known" % id)
		if def == null:
			continue
		check_eq(def.title, titles[id], "§8щ the catalog's name")
		check_eq(def.category, ModuleDb.TROPHY, "a trophy's category")
		check(ModuleDb.is_passive(id) and def.passive, "§8яф.4 all passive: %s" % id)
		check(not ModuleDb.DIRECTED.has(id), "§8яф.4 no aim of its own: %s" % id)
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
		for id in Augments.draw_offer(_controller.drum, rng):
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


func test_a_trophy_takes_no_chamber_and_misfires_nothing() -> bool:
	_stage([])
	var drum := _controller.drum
	var held := drum.module_ids()
	var base := _controller.psychosis_base()
	_stage_trophy(&"counter_plan")
	_stage_trophy(&"ram_drive")
	check_eq(drum.module_ids(), held, "§8яф.2 the chambers as they were: a trophy takes none")
	for chamber in drum.chamber_count():
		check(not ModuleDb.is_trophy(drum.module_at(chamber)), "no chamber holds a trophy (chamber %d)" % (chamber + 1))
	check(_trophies.has(&"counter_plan") and _trophies.has(&"ram_drive"), "both at work from their slots")
	check_near(_controller.psychosis_base(), base, "no chamber: nothing added to the psychosis' base")
	# §8яф.4: «Таран-привод» fires nothing - every shot of the drum is a chamber's.
	var fired: Array = []
	var on_fired := func(result: Dictionary) -> void: fired.append(result.get("module", &""))
	Events.drum_fired.connect(on_fired)
	for i in 6:
		_controller.advance(_controller.cooldown_left() + 0.01)
		_controller.fire()
	Events.drum_fired.disconnect(on_fired)
	check(not fired.is_empty() and not fired.has(&"ram_drive") and not fired.has(&"counter_plan"), "§8яф.4 no shot and no misfire of a trophy's: %s" % [fired])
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
	if _with_record:
		_record = RunLog.new()
		add_node(_record)
		_record.setup(_director, _drum, _hero, _waves)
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
	# Task 35.8 (the author's file, the lead: amber under the ration and the case; its
	# cards keep §8щ.4's cold white): its case's light amber.
	check(glow != null and glow.light_color == FindLook.AMBER, "35.8 its case's light amber")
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


func test_her_four_then_her_slot_no_chamber() -> bool:
	_with_record = true
	await _build()
	var held := _drum.drum.module_ids()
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
	check_eq(_offers[0], ModuleDb.trophy_ids(&"trio"), "§8яф.19 her four, all of them offered")
	check_eq((_offers[0] as Array).size(), 4, "§8яф.19 (the author: «все четыре») four in the choice")
	check(_director.augment_chambers(&"watch_code").is_empty(), "§8яф.2 no chamber to choose for a trophy")
	var cards_before := _director.run.cards_taken.size()
	check(_director.take_augment(&"watch_code", -1), "§8яф.2 taken with no chamber")
	check_eq(_drum.trophy_slots(), [&"watch_code", &"", &"", &""] as Array[StringName], "§8яф.2 in the Trio's slot - tier 1's, the first")
	check_eq(_drum.drum.module_ids(), held, "the drum of six does not hold it: its chambers as they were")
	check_eq(_director.run.cards_taken.size(), cards_before, "§8яф.5 no card of a style: it counts to none")
	check(_captions.has("ТРОФЕЙ: «Код вахты»"), "«ТРОФЕЙ: «Код вахты»»: %s" % [_captions])
	check_eq(_director.state, RunDirector.State.CLEARED, "no chamber's choice after it: the room goes on")
	check(_director.trophy_pickup() == null and not tree.paused, "taken: gone, the game on")
	# §8яф.11: the record - its slot in place of a chamber.
	var choices: Array = _record.tier_snapshot().get("choices", [])
	check(not choices.is_empty() and str(choices[-1].get("taken", "")) == "watch_code", "the record: the trophy's choice: %s" % [choices])
	if not choices.is_empty():
		check_eq(int(choices[-1].get("slot", 0)), 1, "§8яф.11 the record says its slot (from 1)")
		check(not (choices[-1] as Dictionary).has("chamber"), "and no chamber")
		check_eq(str(choices[-1].get("style", "?")), "", "no style in the record")
	var door := _open_door()
	if door != null:
		door.entered.emit(door.kind)
		await physics_frames(4)
		check_eq(_director.run.level, 2, "nothing left behind: the door lets him go at once")
	return true


func test_the_brigade_s_trophy_on_tier_2() -> bool:
	await _build(2, true)
	await _boss_down(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "control: the run goes on to the roof")
	var trophy := _director.trophy_pickup()
	check(trophy != null, "§8щ.1 tier 2's boss down: its trophy")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await physics_frames(1)
	check(not _offers.is_empty() and _offers[0] == ModuleDb.trophy_ids(&"brigade"), "§8яф.19 the Brigade's four: %s" % [_offers])
	check(_director.scrap_augments(), "«В ЛОМ» as for an augmentation")
	check_eq(_drum.trophy_slots(), [&"", &"", &"", &""] as Array[StringName], "scrapped: no slot taken")
	return true


func test_the_brigade_s_trophy_in_the_second_slot_beside_the_trio_s() -> bool:
	await _build(2, true)
	check_eq(_drum.take_trophy(&"thermo_loop"), 0, "control: the Trio's taken on tier 1")
	await _boss_down(2)
	var trophy := _director.trophy_pickup()
	check(trophy != null, "control: the Brigade's trophy")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await physics_frames(1)
	check(_director.take_augment(&"smoke_break", -1), "§8яф.2 the Brigade's taken")
	check_eq(_drum.trophy_slots(), [&"thermo_loop", &"smoke_break", &"", &""] as Array[StringName], "§8яф.2 tier 2's boss: the second slot, the Trio's kept")
	return true


func test_one_trophy_a_boss_a_taken_slot_offers_nothing() -> bool:
	await _build(2, true)
	check_eq(_drum.take_trophy(&"coupling"), 1, "control: the Brigade's slot taken already")
	await _boss_down(2)
	var trophy := _director.trophy_pickup()
	check(trophy != null, "control: its trophy lies")
	if trophy == null:
		return true
	trophy.taken.emit(trophy)
	await physics_frames(2)
	check(_offers.is_empty(), "§8яф.3 one trophy a boss: nothing offered")
	check(_director.state == RunDirector.State.CLEARED and not tree.paused, "the room goes on")
	check(_director.trophy_pickup() == null, "the case gone")
	check_eq(_drum.trophy_slots()[1], &"coupling", "none replaced")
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
## it) with `ids` - an augmentation into chambers 2, 3 ..., a boss's trophy into
## its slot (§8яф.2); in a fight.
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
	var chamber := 1
	for id in ids:
		if ModuleDb.is_trophy(id):
			_stage_trophy(id)
		else:
			_controller.install(chamber, id)
			chamber += 1


func _stage_trophy(id: StringName) -> void:
	check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func test_smoke_break_a_quarter_of_a_hit_back_once_he_is_alone() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	var creep := _creep(Vector3(2.0, 0.0, 0.0))
	creep.set_physics_process(false)
	await physics_frames(3)
	health.hp = 60.0
	_trophies.advance(5.0)
	check_near(health.hp, 60.0, "§8яф.13 no hit taken: nothing to give back - no rate, no store")
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_CONTACT, creep))
	_trophies.advance(2.0)
	check_near(health.hp, 40.0, "§8яф.13 an enemy within 4 m: nothing yet")
	# §8щ.6: hitting allowed - and it is how he gets alone.
	creep.global_position = Vector3(4.4, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, 45.0, "§8яф.13 nobody within 4 m inside the 4 s: a quarter of the hit back", 0.01)
	_trophies.advance(6.0)
	check_near(health.hp, 45.0, "once: no more of it")
	# The 4 s over with an enemy near: lost. A door takes what is owed with it.
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_CONTACT, creep))
	_trophies.advance(4.1)
	creep.global_position = Vector3(8.0, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, 25.0, "§8яф.13 an enemy near all the 4 s: nothing back")
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	health.apply_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.door_taken.emit(Door.KIND_NEXT)
	creep.global_position = Vector3(8.0, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, 17.0, "a door: the last room's hit is owed for no longer")
	# The author, 14 Dec: in a fight only.
	health.apply_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	_controller.combat_active = false
	_trophies.advance(1.0)
	check_near(health.hp, 9.0, "«как только бой закончился хил не работает»: no fight, nothing back")
	return true


## A hit of the hero's that kills, as `kind` tagged `tag`.
func _kill(enemy: Enemy, kind: StringName, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(100000.0, kind, _player, Vector3.RIGHT, 0.0, tag))


## An enemy a module's blow switched off, as the bus says it (no body: the plan reads the blow).
func _shot_kill(tag: StringName = &"wave") -> void:
	Events.enemy_died.emit(null, HitInfo.make(50.0, HitInfo.KIND_DRUM, _player, Vector3.RIGHT, 0.0, tag))


func test_counter_plan_counts_those_a_shot_killed_and_not_the_fists() -> bool:
	_stage([&"counter_plan"])
	check_near(_trophies.plan(), 0.0, "control: the plan at 0")
	var by_fist := _creep(Vector3(6.0, 0.0, 0.0))
	var by_strike := _creep(Vector3(7.0, 0.0, 0.0))
	var by_puddle := _creep(Vector3(8.0, 0.0, 0.0))
	var by_passive := _creep(Vector3(9.0, 0.0, 0.0))
	var by_share := _creep(Vector3(10.0, 0.0, 0.0))
	var by_module := _creep(Vector3(6.0, 0.0, 2.0))
	var by_ricochet := _creep(Vector3(7.0, 0.0, 2.0))
	var by_resident := _creep(Vector3(8.0, 0.0, 2.0))
	await physics_frames(2)
	_kill(by_fist, HitInfo.KIND_MELEE)
	_kill(by_strike, HitInfo.KIND_MELEE, Strike.TAG)
	_kill(by_puddle, HitInfo.KIND_AREA, &"thermo_loop")
	_kill(by_passive, HitInfo.KIND_DRUM, &"kinetic")
	_kill(by_share, HitInfo.KIND_DRUM, &"coupling")
	Events.enemy_died.emit(null, null)
	check(by_fist.health.is_dead() and by_share.health.is_dead(), "control: they are dead")
	check_near(_trophies.plan(), 0.0, "§8яф.14 killed by the fists, the strong strike, a puddle, a passive's, «Сцепка»'s share, nobody's blow: no plan")
	_kill(by_module, HitInfo.KIND_DRUM, &"wave")
	check_near(_trophies.plan(), 10.0, "§8яф.13 killed by a module's blow: 10 %% of the plan")
	_kill(by_ricochet, HitInfo.KIND_DRUM, ShooterEffects.RICOCHET_TAG)
	check_near(_trophies.plan(), 20.0, "§8яф.13 by its repeat («Рикошет»): 10 more")
	_kill(by_resident, HitInfo.KIND_DRUM, WatchResident.TAG)
	check_near(_trophies.plan(), 30.0, "§8яф.13 by a resident of «Код вахты»: 10 more")
	check_near(float(_controller.trophy_slot(1)["plan"]), 30.0, "§8яф.6 the slot says the plan")
	return true


func test_counter_plan_a_resident_s_kill_comes_as_watch_code_s() -> bool:
	_stage([&"watch_code"])
	_stage_trophy(&"counter_plan")
	# Past the wave (4.5 m), near enough for the resident; weak enough for its first blow.
	var creep := _creep(Vector3(6.0, 0.0, 0.0), 3.0)
	creep.set_physics_process(false)
	var deaths: Array[StringName] = []
	var on_died := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep and hit != null:
			deaths.append(hit.tag)
	Events.enemy_died.connect(on_died)
	await physics_frames(3)
	_fire(0)
	for step in 240:
		await physics_frames(1)
		if not deaths.is_empty():
			break
	Events.enemy_died.disconnect(on_died)
	check_eq(deaths, [&"watch_code"] as Array[StringName], "a resident's kill is told as «Код вахты»'s (Events.enemy_died)")
	check_near(_trophies.plan(), 10.0, "§8яф.13 and fills the plan")
	return true


func test_counter_plan_no_top_a_shot_spends_a_hundred_two_free_shots_at_240() -> bool:
	_stage([&"counter_plan"])
	var full: Array[StringName] = []
	var on_sfx := func(id: StringName, _at: Vector3) -> void:
		if id == &"plan_full":
			full.append(id)
	Events.sfx.connect(on_sfx)
	for i in 24:
		_shot_kill()
	Events.sfx.disconnect(on_sfx)
	check_near(_trophies.plan(), 240.0, "§8яф.13 the plan has no top: 24 killed by shots - 240 %%")
	check_near(float(_controller.trophy_slot(1)["plan"]), 240.0, "§8яф.14 the slot says it over 100 too")
	check_eq(full.size(), 2, "its sound as each hundred is passed")
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	near.set_physics_process(false)
	await physics_frames(2)
	# The wave sits in chamber 1: the drum turned back to it and fired.
	var shots: Array[float] = []
	for shot in 3:
		near.health.reset()
		_controller.drum.hammer = 0
		if shot == 0:
			_controller.advance(_controller.cooldown_left() + 0.01)
		check(_controller.fire(), "control: the wave fired (shot %d) - no cooldown in its way" % (shot + 1))
		shots.append(1000.0 - near.health.hp)
		if shot < 2:
			check_near(_controller.cooldown_left(), 0.0, "§8яф.13 a plan's shot: no cooldown (shot %d)" % (shot + 1))
			check_near(_trophies.plan(), 140.0 - 100.0 * shot, "§8яф.13 a shot takes 100 off the plan, the rest kept")
	check(shots[2] > 0.0, "control: the wave hit")
	check_near(shots[0], shots[2] * 2.0, "§8яф.13 the first plan's shot twice as strong", 0.01)
	check_near(shots[1], shots[2] * 2.0, "§8яф.17 240 %%: the second free shot in a row, twice as strong too", 0.01)
	check_near(_trophies.plan(), 40.0, "the third is a plain one: the plan under 100 stays")
	check(_controller.cooldown_left() > 5.0, "and costs its cooldown")
	return true


func test_counter_plan_on_the_drum_s_circle() -> bool:
	_stage([&"kinetic"])
	var widget := DrumWidget.new()
	add_node(widget)
	widget.bind(_controller)
	await frames(2)
	check_eq(widget.plan_text(), "", "no «Встречный план» in the slots: no plan")
	_stage_trophy(&"counter_plan")
	await frames(1)
	check_eq(widget.plan_text(), "ПЛАН 0 %", "§8щ.3 the plan by the drum")
	for i in 7:
		_shot_kill()
	await frames(1)
	check_eq(widget.plan_text(), "ПЛАН 70 %", "its share")
	for i in 17:
		_shot_kill()
	await frames(1)
	check_eq(widget.plan_text(), "ПЛАН 240 %", "§8яф.14 the board says the plan over 100 too")
	return true


# --- slice B: «Термоконтур», «Сцепка» ----------------------------------------------

## Fires the drum's chamber `chamber` now (the hammer turned to it, the cooldown past).
func _fire(chamber: int) -> void:
	_controller.drum.hammer = chamber
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: chamber %d fired" % (chamber + 1))


func test_thermo_loop_a_crit_boils_the_enemies_not_the_hero() -> bool:
	_stage([&"thermo_loop"])
	var creep := _creep(Vector3(1.0, 0.0, 0.0))
	creep.set_physics_process(false)
	await physics_frames(2)
	var health := _player.get_node(^"Health") as Health
	var hero_hp := health.hp
	# The fists' blows as they deal them (Crit.apply): none a crit - no water.
	_knob(&"crit/chance", 0.0)
	for i in 4:
		var plain := PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0)
		Crit.apply(plain, creep.hurtbox)
		creep.hurtbox.take_hit(plain)
	check(tree.get_nodes_in_group(WaterPuddle.GROUP).is_empty(), "§8яф.13 four hits and no crit: no water (the fourth hit's puddle is no more)")
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
	var crit := PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0)
	Crit.apply(crit, creep.hurtbox)
	creep.hurtbox.take_hit(crit)
	var puddles := WaterPuddle.all(_player)
	check_eq(puddles.size(), 1, "§8яф.13 a crit: boiling water under the enemy")
	if puddles.is_empty():
		return true
	var puddle := puddles[0]
	check(puddle.burns_enemies_only(), "it burns the enemies, not the hero")
	check_near(puddle.radius, 1.5, "§8яф.13 1.5 m")
	check(puddle.find_child("Steam", true, false) != null, "with steam (not red)")
	var before := creep.health.hp
	await seconds(3.2)
	check_near(before - creep.health.hp, 6.0, "§8яф.13 30 %% of the crit's 20 over its 3 s", 0.01)
	check_near(health.hp, hero_hp, "never the hero standing in it")
	check(WaterPuddle.all(_player).is_empty(), "§8щ.2 gone after 3 s")
	return true


func test_coupling_his_dash_couples_those_it_passes_through() -> bool:
	_stage([&"coupling"])
	var near := _creep(Vector3(0.0, 0.0, -1.6))
	var mid := _creep(Vector3(0.7, 0.0, -2.6))
	var aside := _creep(Vector3(4.0, 0.0, -2.0))
	var beyond := _creep(Vector3(0.0, 0.0, -9.0))
	for creep: Enemy in [near, mid, aside, beyond]:
		creep.set_physics_process(false)
	await physics_frames(3)
	check(_trophies.coupled().is_empty(), "control: nobody coupled before his dash")
	check(_player.dash_toward(AHEAD), "control: his dash through the two")
	await seconds(0.3)
	var held := _trophies.coupled()
	check(held.has(near) and held.has(mid), "§8яф.13 those his dash passed through are coupled")
	check(not held.has(aside) and not held.has(beyond), "one aside, one beyond his dash: not")
	check_eq(tree.root.find_children("Coupling*", "MeshInstance3D", true, false).size(), 1, "§8яф.14 a link of the chain between the two")
	for creep: Enemy in [near, mid, aside, beyond]:
		check_near(creep.health.hp, 1000.0, "§8яф.14 no blow of the chain's, no pull")
		check(not creep.is_stunned(), "§8яф.14 and no stun")
	near.hurtbox.take_hit(PlayerDamage.hit(40.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0))
	check_near(1000.0 - mid.health.hp, 10.0, "§8яф.13 a blow on one: a quarter of it to the other", 0.01)
	check_near(aside.health.hp, 1000.0, "the one not coupled: nothing")
	_trophies.advance(4.1)
	check(_trophies.coupled().is_empty(), "§8яф.13 4 s, then free")
	check(tree.root.find_children("Coupling*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).is_empty(), "the chain gone")
	return true


# --- slice C: «Код вахты» ----------------------------------------------------------

func test_watch_code_a_shot_calls_a_resident_and_they_add_up() -> bool:
	_stage([&"watch_code"])
	var creep := _creep(Vector3(6.0, 0.0, -6.0))
	var health := _player.get_node(^"Health") as Health
	await physics_frames(3)
	var hero_hp := health.hp
	check(_trophies.residents().is_empty(), "control: nobody before a shot")
	_fire(0)
	await physics_frames(1)
	var residents := _trophies.residents()
	check_eq(residents.size(), 1, "§8яф.7 (the author: «понизить до 1 союзника») a shot of the drum: one resident")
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
	check(1000.0 - creep.health.hp >= 10.0, "§8щ.2 they fight the nearest enemy: %.0f" % (1000.0 - creep.health.hp))
	check_near(health.hp, hero_hp, "§8щ.2 never the hero")
	var blows := 0
	for resident in _trophies.residents():
		blows += resident.blows()
	check(blows >= 2, "blows of 5: %d" % blows)
	check_near(fmod(1000.0 - creep.health.hp, 5.0), 0.0, "§8яф.7 each blow 5 with nothing to inherit: %.0f" % (1000.0 - creep.health.hp), 0.01)
	var first := residents[0]
	_fire(0)
	await physics_frames(1)
	residents = _trophies.residents()
	check_eq(residents.size(), 2, "§8яф.7 they add up: the next shot one more beside the first")
	check(is_instance_valid(first) and first.life < 1.1, "the one standing keeps its own time, not begun again: %.2f s left" % (first.life if is_instance_valid(first) else -1.0))
	for resident in residents:
		if resident != first:
			check(resident.life > 4.9, "the new one its own 5 s")
	await seconds(1.2)
	check_eq(_trophies.residents().size(), 1, "§8яф.7 the first gone after its 5 s, the second still there")
	await seconds(4.0)
	check(_trophies.residents().is_empty(), "§8яф.7 5 s each, then gone")
	_fire(0)
	_fire(0)
	_fire(0)
	await physics_frames(1)
	check_eq(_trophies.residents().size(), 3, "three shots: three of them, no cap on how many")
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
