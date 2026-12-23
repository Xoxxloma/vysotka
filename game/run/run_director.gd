## Drives one run (rules §8а, §8с): the tiers from the first room to the boss, the stairs up, the roof last. It owns
## no visuals: main.gd builds the arena, the player and the wave director and hands them over with setup(), the drum
## with bind_drum() (without one everything about the drum is left out).
class_name RunDirector
extends "res://run/run_live.gd"

## The room is done and its doors are open: Door.KIND_* of each, in the order of the doors.
signal doors_opened(kinds: Array[StringName])
## Rules §8ц.8: the house's summary on its plate (the HUD's) - its lines; none, the plate hidden.
signal house_plate(lines: Array[String], low: bool)
## Death or victory: summary().
signal run_ended(summary: RunSummary)
## Rules §8н.3: the run left mid-way for the menu (quit_run()) - a death, but no
## noise and no summary; the playtest record ends as "quit".
signal run_quit(summary: RunSummary)
## Rules §8а.11: a module picked up in a cleared room, or bought before the climb, the game stands still - which
## chamber it goes into. Answer with install_carried(module_id, chamber) or scrap_carried().
signal module_choice_offered(module_ids: Array[StringName])
## Rules §8а.14а: before the first room, the one spend of scrap. Answer with
## buy_module(), buy_hp() or skip_shop().
signal before_climb_offered(scrap: int, module_price: int, hp_price: int)
## What was bought before the climb (&"module", &"hp" or &"none"), its price and
## the scrap there was (the playtest record).
signal climb_bought(what: StringName, price: int, scrap_before: int)
## Rules §8а.9: the things of a choice laid in the room, and how much each gives (the playtest record).
signal rewards_offered(kinds: Array[StringName], amounts: Array[float])
## Somebody asked for a new run: the scene that owns the run reloads itself with
## `run_seed` (0: a seed of its own choice).
signal restart_requested(run_seed: int)
## Rules §8б.13: the player took an upgrade lying in the room and the game stands still - the choice of these (up
## to three). Answer with take_upgrade(id).
signal upgrade_offered(ids: Array[StringName])
## The upgrade taken out of the choice of `offered` (the playtest record, §8б.24).
signal upgrade_taken(id: StringName, offered: Array[StringName])
## Rules §8б.7-8: the container of an elite opened - three augmentations to choose from.
signal augment_offered(ids: Array[StringName])
## §8ш.3: the storekeeper's exchange declined - nothing taken, nothing given.
signal augments_left(offered: Array[StringName])
## Rules §8б.17: the module bought before the climb goes into a chamber the
## player points at on the drum's circle (as an augmentation, §8б.9).
signal chamber_offered(module_id: StringName)
## Rules §8б.18: the path taken at a fork changed the run after it - `change`
## as TierPlan.edit_text writes it ("+2 skirmish", "fight>elite"; "" for nothing).
signal path_edited(path: StringName, change: String)
## Rules §8и.3: a talk in the basement began (`ally`), its panel's line changed (the same ally, after a purchase)
## or it ended (null).
signal talk_changed(ally: BasementAlly)
## The shelter's entry line said now: who says it and its text's key; `who` &"" - over.
signal bark_changed(who: StringName, text: StringName)
## Rules §8л.5: E in a talk opens the screen of `who` (BasementAlly.*).
signal ally_screen_asked(who: StringName)
## Rules §8л.1, 9: the purchases laid at the shelter's door (lay_meta), for the record.
signal meta_laid(laid: MetaExit)
## Rules §8ф.4: the Housekeeper's core fell - the pass counted (MetaStore.passes: `passes`), the roof's enemies down;
## the breakthroughs, the light's and the hatch's spots (roof_spots()). The run is won roof/fall_sec later unless
## hold_roof() was called (§8х); Events.roof_core_fell the same.
signal core_fell(passes: int, breakthroughs: int, light: Vector3, hatch: Vector3)
## Rules §8ч.1: a note left in a cleared room / picked up.
signal note_dropped(note: int)
signal note_picked(note: int)
## Rules §8щ.1: the boss down and the run going on - its trophy lies.
signal trophy_dropped(pickup: AugmentPickup)
## Rules §8ш.2: a resident's deals to choose (the overlay's EventChoiceScreen; choose_event): his name,
## [{id, text, on}] («Уйти» added).
signal event_offered(title: String, rows: Array[Dictionary])
## Rules §8ш.4: an event's choice made (the record): its id, the choice, what it
## cost and gave.
signal event_done(deal: EventDeal)
## Rules §8ш.3 (the off-shift's deal): the drum's circle to reorder, free (the
## overlay opens it).
signal reorder_offered
## «Фора» (§8л): the upgrades the run began with.
signal head_start_given(ids: Array[StringName])
## «Переброс» (§8л): the cards of the choice before, the new ones, rerolls left.
signal upgrades_rerolled(offered: Array[StringName], drawn: Array[StringName], left: int)
## «Перемена» (§8л.13): `id` given up at a rest or at the moonshiner's (`where`), at its `level`; swaps `left`.
signal upgrade_swapped(id: StringName, where: String, level: int, left: int)
## The moonshiner's swap open - the overlay shows the upgrades to give up.
signal swap_offered
## «Перестановка» (§8м.3): chambers `a` and `b` (0-based) traded what they held -
## `held_a` was in `a`, `held_b` in `b` (a module or augment id, &"" for nothing).
signal chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName)
## §8м.3: the reorder's screen shut with the hammer on an empty chamber - it went
## free from `left` to `now`.
signal hammer_settled(left: int, now: int)
## Rules §8ям: a decree began in the room in progress (at its start, or by F1's `decree/force` in it) - the board,
## the plate, the wave counter's sign.
signal decree_started(id: StringName)
## The room's decree ended (the room left, the run over, another forced).
signal decree_ended(id: StringName)
## Rules §8яс.11: `style`'s rung come by itself with its third card.
signal style_rung(style: StringName, rung: StringName)
## A show on the stage due (StageCue: a boss's entrance §8о.4, §8у.7, §8ф.5, a resident's talk §8ш.2): whoever
## plays it takes it (the story); the run goes on by its signals, at once when nobody took it.
signal stage_due(cue: STAGE_CUE)
## Rules §8з.3: a run begins in the shelter (a new game's first one plays the intro comic over it, §8н.7).
signal basement_begun

const STAGE_CUE := preload("res://core/stage_cue.gd")
## The run's services made and put together (their scripts' consts too: Services.RoomsPart.STAIRS_CARD, ...).
const Services := preload("res://run/director/services.gd")
## Rules §8л.12-13: the teacher's notebook in a run.
const TEACHER_RUN := preload("res://run/teacher_run.gd")

static var _default_scenes: Dictionary[StringName, PackedScene] = {}
## The two things before the climb (rules §8а.14а), by the knob of their price - the purchases' (director/purchases.gd).
const CLIMB_MODULE := Services.PurchasesPart.CLIMB_MODULE
const CLIMB_HP := Services.PurchasesPart.CLIMB_HP
const CLIMB_THINGS := Services.PurchasesPart.CLIMB_THINGS
const CAPTION_CARRIED := &"RUN_CAPTION_CARRIED"
## The tier boss's role; with no boss scene the last room is an elite brute with its retinue.
const BOSS := &"boss"
const LABEL_BOSS := &"RUN_LABEL_BOSS"
## Rules §8у.13: the engineer's «Стартовый выбор».
const START_PICK := &"start_pick"
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least.
const MACHINE_CLEAR := Services.RoomsPart.MACHINE_CLEAR
const CAPTION_TROPHY_LEFT := Services.DoorsPart.CAPTION_TROPHY_LEFT
## The one place where the defaults of these Tuning keys live.
const TUNING: Dictionary[StringName, float] = {
	## Health given back when a fight room is cleared, in a rest room.
	&"room/heal": 0.0,
	&"rest/heal": 0.0,
	## The chance that a dead elite drops a module: §8.10, 0 by §3а.
	&"loot/module_chance": 0.0,
	## Rules §8з.3: 1, a run of the tier begins in the basement (its door to the tier's first room, the purchases
	## before the climb at its bench and seat); 0, the screen «Перед подъёмом» (meta/shop) or the first room.
	&"run/basement": 1.0,
	## Rules §8н.9: 1, a new game's story - the shelter empty and the hall till the first return, the three there
	## after it; 0, the three there from the first start, no hall (tests that start in a clean user://).
	&"story/intro": 1.0,
	## 1, the breakthroughs, the wake and the stay as comics (StoryDirector.play_comic, where their file is); 0, the
	## scenes on the story's engine (tests).
	&"story/comics": 1.0,
	## Rules §8о.4: 1, the Trio's entrance as the fight in her arena begins (BossIntro); 0, the fight at once (tests).
	&"boss/intro": 1.0,
	## Rules §8о.4: 1, the full entrance every time (for F1); 0, the full one at the first meeting only (boss_met),
	## the short one after.
	&"boss/intro_full": 0.0,
	## Rules §8ю.4: the seconds of a door's dark (RoomFade) - half of it coming, the next room built in it, held over
	## its first frames, half going; 0, none: the room at once (tests).
	&"room/fade": 0.35,
	## 1, a run's start under that dark too, lifted once the scene is ready (RoomFade.cover), and the menu's
	## «Продолжить» / «Новая игра» through a loading screen (Boot); 0, the scene at once.
	&"room/start_cover": 1.0,
	## Rules §8ч.1: a cleared fight room of a tier leaves one of the teacher's notes this often (talks' NOTES_MAX a run;
	## 0 none - the tests).
	&"notes/chance": 0.15,
	## Rules §8щ.1: 1, a boss down and the run going on leaves its trophy; 0, none (the tests; TestCase pins 0).
	&"trophy/drop": 1.0,
	## Rules §8у: 1, tier 2's boss the Brigade; 0, the stand-in (the horde with the brigadier, §8с.1) - for the
	## stand-in's tests (TestCase pins 0).
	&"t2boss/brigade": 1.0,
	## Rules §8у.7: 1, the Brigade's entrance (BrigadeIntro); 0, the fight at once
	## (the tests).
	&"boss2/intro": 1.0,
	## Rules §8ф.4: the seconds from the core's fall to the run's win (the city going dark) - unless the choice of
	## §8х holds it (hold_roof).
	&"roof/fall_sec": 3.0,
	## Rules §8ф.5: 1, the roof's entrance (RoofIntro: the spire's board, the
	## Housekeeper's line) before its fight; 0, the fight at once (the tests).
	&"roof/intro": 1.0,
}
## The label of a door on to the next room (a Strings key).
const LABEL_NEXT := Services.DoorsPart.LABEL_NEXT

## The run's scene - the neighbours of setup() and bind_drum(), the enemies' scenes, the tier's plan, the house's
## count; the services read it as it is when asked.
var ctx: RunContext = RunContext.new()
## The run's services (made in _init on their ports; the nodes among them internal children: not in get_children(),
## freed with the director after its _exit_tree).
var services: Services
## Seconds of fighting so far.
var elapsed: float = 0.0

## Rules §8р.2: the house's reactions on the room's boards.
var _voice: HouseVoice
## §8ш.3: an elite in - the snitch's word spent on it (WaveDirector.bare_elites).
func _on_wave_enemy_spawned(enemy: Node3D) -> void:
	if run != null and run.bare_elites > 0 and is_instance_valid(enemy) and enemy.get(&"is_elite") == true:
		run.bare_elites -= 1
	services.fight.on_enemy_spawned(enemy)
	# Rules §8яе: the Host stood on his stage - his copies the studio's, his fall the arena's end.
	if enemy is Host and services.f1.host_arena:
		services.f1.on_host_spawned(enemy as Host)


# --- the Host's arena (rules §8яе) -----------------------------------------------

## The Host's arena now (§8яе); the Host (null outside it or before he stands).
func in_host_arena() -> bool:
	return services.f1.host_arena


func host() -> Host:
	return services.f1.stage_host()


func house_guard() -> StringName:
	return services.talks.house_guard()


func house_lines() -> Array[String]:
	return services.talks.house_lines()


func house_answers() -> Array[String]:
	return services.talks.house_answers()


## §8ш: the event the next event room has (tests, F1); drawn when "".
var next_event: StringName = &""
var _fists: Fists
## §8л: the teacher's tasks of the run.
var _teacher: TEACHER_RUN
## Rules §8м.4: «Шлейф»'s strips (setup).
var _trail: MetaTrail
## Rules §8н.7-9: the run began before the first return of a new game (the
## shelter empty, the hall on its way).
var _first_run: bool = false


func _init() -> void:
	decree_counters_source = _decree_counters
	# The run's services, made and put together on their ports (director/services.gd).
	services = Services.new(self, ctx, BOSS)
	_answer_ports()
	# П6: a run ends here only - the services tell it so.
	services.bosses.won.connect(_end_run.bind(true))
	services.f1.arena_won.connect(_end_run.bind(true))
	_pass_on_word()
	# The steps the director orders on the services' word: what follows a fight, the run's mark out of the shelter (the
	# rooms of the tiers before this one, §8ы.5), a swap's card raised first of all who hear of a card taken.
	services.decrees.room_released.connect(end_room)
	services.rooms.first_room_built.connect(_on_first_room_built)
	services.rooms.stairs_reached.connect(_on_stairs_reached)
	services.fight.elite_down.connect(_on_elite_down)
	services.purchases.left_shelter.connect(func() -> void: services.endings.mark_run(services.doors.rooms_before_tier))
	upgrade_taken.connect(services.purchases.on_upgrade_taken)


## The ports' answers that are the director's own past RunLive's: the story and the shelter's three, the stairs and the
## roof, the starting choice and the hall due, the purchases and rerolls left, the teacher, the event F1 forced.
func _answer_ports() -> void:
	var talks := services.talks.port
	talks.on_story_on = story_on
	talks.on_three_in_shelter = three_in_shelter
	talks.on_on_stairs = on_stairs
	talks.on_climb_left = climb_purchases_left
	var doors := services.doors.port
	doors.on_start_pick_due = start_pick_due
	doors.on_hall_due = hall_due
	var purchases := services.purchases.port
	purchases.on_rerolls_left = rerolls_left
	purchases.on_climb_purchases_left = climb_purchases_left
	purchases.on_teacher = teacher
	services.rewards.port.on_teacher = teacher
	services.bosses.port.on_on_roof = on_roof
	services.bosses.port.on_is_last_boss = is_last_boss
	services.events.port.on_take_next_event = func() -> StringName:
		var forced := next_event
		next_event = &""
		return forced


## The services' word to the run's listeners: the director's signals, in the same frame.
func _pass_on_word() -> void:
	var s := services
	s.rooms.room_started.connect(room_started.emit)
	s.doors.easter.room_started.connect(room_started.emit)
	s.f1.room_started.connect(room_started.emit)
	s.doors.doors_opened.connect(doors_opened.emit)
	s.doors.easter.doors_opened.connect(doors_opened.emit)
	s.doors.path_edited.connect(path_edited.emit)
	s.doors.climb_bought.connect(climb_bought.emit)
	s.decrees.decree_started.connect(decree_started.emit)
	s.decrees.decree_ended.connect(decree_ended.emit)
	s.rewards.style_rung.connect(style_rung.emit)
	s.rewards.rewards_offered.connect(rewards_offered.emit)
	s.rewards.upgrade_offered.connect(upgrade_offered.emit)
	s.rewards.upgrade_taken.connect(upgrade_taken.emit)
	s.rewards.augment_offered.connect(augment_offered.emit)
	s.rewards.augments_left.connect(augments_left.emit)
	s.rewards.augment_taken.connect(augment_taken.emit)
	s.purchases.before_climb_offered.connect(before_climb_offered.emit)
	s.purchases.bought.connect(climb_bought.emit)
	s.purchases.meta_laid.connect(meta_laid.emit)
	s.purchases.head_start_given.connect(head_start_given.emit)
	s.purchases.upgrades_rerolled.connect(upgrades_rerolled.emit)
	s.purchases.upgrade_offered.connect(upgrade_offered.emit)
	s.purchases.upgrade_swapped.connect(upgrade_swapped.emit)
	s.purchases.swap_offered.connect(swap_offered.emit)
	s.purchases.chambers_reordered.connect(chambers_reordered.emit)
	s.purchases.hammer_settled.connect(hammer_settled.emit)
	s.purchases.chamber_offered.connect(chamber_offered.emit)
	s.purchases.module_choice_offered.connect(module_choice_offered.emit)
	s.events.stage_due.connect(stage_due.emit)
	s.events.event_offered.connect(event_offered.emit)
	s.events.event_done.connect(event_done.emit)
	s.events.reorder_offered.connect(reorder_offered.emit)
	s.talks.house_plate.connect(house_plate.emit)
	s.talks.talk_changed.connect(talk_changed.emit)
	s.talks.bark_changed.connect(bark_changed.emit)
	s.talks.ally_screen_asked.connect(ally_screen_asked.emit)
	s.talks.module_choice_offered.connect(module_choice_offered.emit)
	s.talks.note_dropped.connect(note_dropped.emit)
	s.talks.note_picked.connect(note_picked.emit)
	s.bosses.stage_due.connect(stage_due.emit)
	s.bosses.core_fell.connect(core_fell.emit)
	s.bosses.trophy_dropped.connect(trophy_dropped.emit)


func _ready() -> void:
	add_to_group(Groups.RUN_DIRECTOR)
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		tuned(key)
	TierPlan.register()
	Tiers.register()
	# Rules §8ям.4: the decrees' knobs; F1's force in the room under way.
	Decree.register()
	Tuning.value_changed.connect(services.decrees.on_decree_knob)
	# Rules §8ц: the house's memory counts the runs.
	HouseMemory.register()
	if ctx.house == null:
		ctx.house = HouseMemory.new()
		ctx.house.name = "HouseMemory"
		add_child(ctx.house)
	TierRewards.register()
	Upgrades.register()
	MetaPerks.register()
	TEACHER_RUN.register()
	Events.player_died.connect(_on_player_died)
	services.fight.listen()
	Events.boss_fell.connect(services.bosses.on_boss_fell)
	Events.roof_core_fell.connect(_on_roof_core_fell)
	Events.meta_changed.connect(_on_meta_changed)


## Rules §8ч.2: the core's card at its fall.
func _on_roof_core_fell(_info: Dictionary) -> void:
	Archive.open_card(&"house_core")


func _exit_tree() -> void:
	# A scene reload in the middle of an install must not leave the next scene frozen.
	if state == State.INSTALL or state == State.CHOOSE:
		get_tree().paused = false
	# The run's upgrades go with it: the knobs as they were for whatever comes next;
	# the purchases too (§8л: they are laid again at the next shelter's door).
	Upgrades.clear()
	MetaPerks.clear()
	# Rules §8с.6: tier 2's numbers go with the run.
	Tiers.clear_numbers()
	# §8т.1: and no fixer's slow left on the hero.
	FixerZone.reset()
	# §8ям: and no decree's knob.
	services.decrees.end_decree()


func _physics_process(delta: float) -> void:
	if state == State.FIGHT:
		elapsed += delta
		# §8ям: the decree of the fight.
		if is_instance_valid(services.decrees.decree) and services.decrees.decree.is_begun():
			services.decrees.decree.tick(delta)
		if ctx.drum != null:
			services.endings.track_psychosis(ctx.drum.psychosis_total())
	services.fight.update_drum()
	services.talks.tick_house_plate(delta)
	services.fight.tick_nanorem(delta)


## `enemy_scenes` maps enemy roles to scenes; a role it does not name gets its scene of the registry (Roles).
func setup(
	arena: Arena, player: Node3D, waves: WaveDirector,
	enemy_scenes: Dictionary[StringName, PackedScene] = {}
) -> void:
	ctx.arena = arena
	ctx.hero = player as Hero
	ctx.waves = waves
	# The registry's scenes, loaded once a process (the warm-up of the roles).
	if _default_scenes.is_empty():
		for def: RoleDef in Roles.all():
			_default_scenes[def.id] = load(def.scene) as PackedScene
	ctx.enemy_scenes = _default_scenes.duplicate()
	ctx.enemy_scenes.merge(enemy_scenes, true)
	ctx.waves.cleared.connect(end_room)
	ctx.waves.enemy_spawned.connect(_on_wave_enemy_spawned)
	# Rules §8в.12: the loop's psychosis brings phantoms with each wave (by it as the wave comes).
	ctx.waves.extras = func(_index: int) -> Array[PackedScene]: return PsychosisLoop.phantoms_now(get_tree()) if is_inside_tree() else ([] as Array[PackedScene])
	# «Рекуператор» (§8б.16): a swing of the fists that touched anyone.
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	if _fists != null and not _fists.swing_resolved.is_connected(services.fight.on_swing_resolved):
		_fists.swing_resolved.connect(services.fight.on_swing_resolved)
	# Rules §8р.2: the house answers the intruder on its boards.
	if _voice == null:
		_voice = HouseVoice.new()
		_voice.name = "HouseVoice"
		add_child(_voice)
	_voice.setup(self, arena, player)
	# Rules §8л.12-13: the teacher's tasks and perks of the run.
	if _teacher == null:
		_teacher = TEACHER_RUN.new()
		add_child(_teacher)
	_teacher.setup(self, ctx.hero, plan)
	_teacher.bind_drum(ctx.drum)
	# Rules §8м.4 («Шлейф»): the dash's strip.
	if _trail == null:
		_trail = MetaTrail.new()
		add_child(_trail)
	_trail.setup(ctx.hero)


## Gives the run its drum: the director starts it with the run, tells it when
## there is a fight, takes psychosis off in a rest room and rolls loot against
## what it holds. Call before begin(); null takes the drum away.
func bind_drum(controller: DrumController) -> void:
	ctx.drum = controller
	if _teacher != null:
		_teacher.bind_drum(controller)


## Starts a new run: the tier's plan by the seed, its first room (or the basement before it).
func begin(run_seed: int) -> void:
	services.doors.cover_start()
	services.events.drop_resident()
	run = RunState.start(run_seed)
	# A new run: no tier's plan till it is laid below.
	ctx.plan = null
	services.talks.new_run()
	# Rules §8ц.2: the house's answers to this run, chosen as it begins - a boss's of the tiers it may reach.
	var reach := mini(Tiers.count(), MetaStore.tier_reached())
	run.house_answers = HouseMemory.answers(Tiers.count(), TierDef.boss_within(HouseMemory.last_boss(), reach))
	if ctx.house != null:
		ctx.house.begin_run()
		ctx.house.tier_now = Tiers.start_tier()
	# Rules §8н.6: the props' models and pictures asked of the loader's threads once a run of the game (none
	# headless): the rooms' builds find them in memory (PropPreload).
	PropPreload.start()
	if _voice != null:
		_voice.new_run()
	# A new run: the lasting rewards of the one before are gone (§8а.9), its upgrades (§8б.14), a soft room's fall (§8ят).
	services.rewards.clear_reward_modifiers()
	TierPlan.SOFT_START.clear()
	Upgrades.clear()
	services.rewards.drop_rewards()
	services.rewards.drop_upgrades()
	services.talks.drop_allies()
	services.doors.fork_edits = {}
	# Rules §8л.1: the purchases off the knobs till the shelter's door (lay_meta);
	# a run without the shelter lays them before its first room.
	MetaPerks.clear()
	services.purchases.new_run()
	services.fight.new_run()
	_first_run = story_on() and not MetaStore.has_returned()
	services.doors.rooms_before_tier = 0
	# Rules §8с.6: a run begins on tier 1's numbers (tier 2's on its stairs).
	Tiers.clear_numbers()
	FixerZone.reset()
	if _teacher != null:
		_teacher.reset()
	if _trail != null:
		_trail.reset()
	# Rules §8а: one tier from the first room to the boss; its first rooms on a
	# path of the seed's choosing, till the first fork.
	run.level = 1
	ctx.plan = TierPlan.build(run_seed)
	var first := RandomNumberGenerator.new()
	first.seed = hash([run_seed, &"path"])
	run.path = Tiers.PATHS[first.randi_range(0, Tiers.PATHS.size() - 1)]
	# Rules §8ям.1: the tier's decrees with its plan and first path.
	ctx.plan.lay_decrees(run_seed, run.path)
	elapsed = 0.0
	services.endings.new_run()
	# Rules §8в.16г: the guards' whole words once a run.
	Guards.new_run()
	if ctx.drum != null:
		ctx.drum.setup(run.rng(RunState.STREAM_DRUM))
	if services.f1.author_start():
		return
	if ctx.plan != null and tuned(&"run/basement") >= 0.5:
		# Rules §8з.3: the run begins in the basement.
		services.talks.start_basement()
		basement_begun.emit()
		return
	lay_meta()
	# Rules §8л.4: with the purchases of §8л no screen «Перед подъёмом».
	if ctx.plan != null and TierRewards.tuned(&"meta/shop") >= 0.5 and not MetaPerks.is_on():
		# Rules §8а.14а: before the first room, the screen «Перед подъёмом».
		if ctx.waves != null:
			ctx.waves.stop()
		services.purchases.offer_climb()
		return
	enter_room(true)


# --- the basement (rules §8з) ----------------------------------------------------


## True while the hall's way on is open.
func hall_open() -> bool:
	return state == State.HALL and ctx.arena.get_doors().any(func(door: Door) -> bool: return door.is_open())


## True while the run is in its basement (rules §8з).
func in_basement() -> bool:
	return state == State.BASEMENT or state == State.INSTALL and services.purchases.state_before_install == State.BASEMENT


func get_allies() -> Array[BasementAlly]:
	return services.talks.get_allies()


## The talk in the basement (rules §8и.3); null outside it.
func basement_talk() -> BasementTalk:
	return services.talks.basement_talk()


## The shelter's way out by E (rules §8к.5); null outside it.
func basement_exit() -> BasementExit:
	var talk := basement_talk()
	return talk.exit() if talk != null else null


## The ally the hero talks to now; null outside a talk.
func talking_ally() -> BasementAlly:
	var talk := basement_talk()
	return talk.talking_ally() if talk != null else null


## The line of `ally`'s purchase on the talk's panel, the key of the device in it.
func talk_offer(ally: BasementAlly) -> String:
	var talk := basement_talk()
	return talk.offer_text(ally) if talk != null else ally.offer_text()


# --- the lasting purchases (rules §8л) ---------------------------------------------
# §8л-run

func lay_meta() -> void:
	services.purchases.lay_meta()


## The active augmentations this run may draw (§8л.10), fixed at the shelter's door.
func run_augment_pool() -> Array[StringName]:
	return services.purchases.run_pool.duplicate()


## The teacher's perks in this run's pool of upgrades (§8л.12), fixed at the door.
func run_teacher_perks() -> Array[StringName]:
	return services.purchases.run_perks.duplicate()


## The teacher's tasks and perks of the run (run/teacher_run.gd; the notebook's rules TeacherTasks).
func teacher() -> TEACHER_RUN:
	return _teacher


## «Шлейф»'s strips of the run (§8м.4).
func trail() -> MetaTrail:
	return _trail


func grant_upgrade(id: StringName) -> void:
	services.purchases.grant_upgrade(id)


## The upgrades «Фора» gave this run.
func head_start_ids() -> Array[StringName]:
	return services.purchases.head_start.duplicate()


## «Переброс» (§8л): rerolls of the choice of an upgrade left this run.
func rerolls_left() -> int:
	return maxi(MetaPerks.steps_acting(&"reroll") - services.purchases.rerolls_used, 0)


func reroll_upgrades() -> bool:
	return services.purchases.reroll_upgrades()


func is_rest_room() -> bool:
	return services.doors.is_rest_room()


func swap_open() -> bool: return services.purchases.swap_open()


func swap_choices() -> Array[StringName]: return services.purchases.swap_choices()


func swap_upgrade(id: StringName) -> bool: return services.purchases.swap_upgrade(id)


func reorder_open() -> bool:
	return services.purchases.reorder_open()


func reorder_chambers(a: int, b: int) -> bool:
	return services.purchases.reorder_chambers(a, b)


func reorder_done() -> int:
	return services.purchases.reorder_done()


func scouted_rooms(path: StringName) -> Array[StringName]:
	return services.doors.scouted_rooms(path)


func scouted_decrees(path: StringName) -> Array[StringName]:
	return services.doors.scouted_decrees(path)


## The meta changed (a purchase, the reset, F1): the talk's lines say the scrap now.
func _on_meta_changed() -> void:
	if state == State.BASEMENT:
		services.talks.refresh_offers()


# --- before the climb (rules §8а.14а) -----------------------------------------------

func buy_module() -> bool:
	return services.purchases.buy_module()


func buy_hp() -> bool:
	return services.purchases.buy_hp()


func skip_shop() -> bool:
	return services.purchases.skip_shop()


## Rules §8в.16в: purchases left before the climb this run (`meta/purchases`, each thing once).
func climb_purchases_left() -> int:
	return maxi(maxi(roundi(TierRewards.tuned(&"meta/purchases")), 0) - services.purchases.climb_bought.size(), 0)


## What this run bought before the climb, in order: &"module", &"hp".
func climb_bought_items() -> Array[StringName]:
	return services.purchases.climb_bought.duplicate()


## A price knob (TierRewards), whole and not below 0.
func price(key: StringName) -> int:
	return maxi(roundi(TierRewards.tuned(key)), 0)


## Rules §8а: the plan of the tier under way (its rooms, forks, decrees); null with no run, or a run with no tier.
func plan() -> TierPlan:
	return ctx.plan


## True when the rewards of rules §8б hold for this run: a tier and `run/rewards` 1.
func rewards_on() -> bool:
	if run == null or ctx.plan == null:
		return false
	return TierRewards.rewards_on()


## The type of the room in progress in a tier (TierPlan.*; the stairs between the tiers
## Tiers.STAIRWAY, an easter's rooms §8яяа); empty with no run.
func room_type() -> StringName:
	if run == null or ctx.plan == null:
		return &""
	var told := _told_type()
	if services.doors.easter.active != &"" or (run.room == 0 and told == Tiers.STAIRWAY):
		return told
	return ctx.plan.type_of(run.room)


## The type the room in progress was told with (RoomInfo.type), &"" before the first.
func _told_type() -> StringName:
	var told := services.rooms.info()
	return told.type if told != null else &""


## Rules §8с.2: the run is on the stairs between the tiers (room 0 of tier 2).
func on_stairs() -> bool:
	return run != null and ctx.plan != null and run.room == 0 and not Tiers.def(run.level).base and _told_type() == Tiers.STAIRWAY


## Rules §8с.1: the tier the run is on; 0 with no run.
func tier_number() -> int:
	return run.level if run != null and ctx.plan != null else 0


## Rules §8с.1: the level whose boss ends the run - the last of all, as run/tiers and run/roof move it.
## §8яг.2: every tier and the roof open from the first run - the Trio's win always leads on to tier 2, the
## Brigade's to the roof, a whole pass in one run; a tier's «доступно: ярус N» in the shelter by the first arrival
## there (tier_reached, _start_stairs).
func last_tier() -> int:
	return Tiers.levels()


## Rules §8ф: the run is on the roof's level (its stairs or the roof).
func on_roof() -> bool:
	return run != null and ctx.plan != null and Tiers.is_roof(run.level)


## Rules §8с.1, §8с.7: the boss of the room in progress ends the run - the run's last boss only.
func is_last_boss() -> bool:
	return run != null and ctx.plan != null and run.level >= last_tier()


## The room in progress, as it was announced by room_started (a copy); null before the first.
func room_info() -> RoomInfo:
	var told := services.rooms.info()
	return told.copy() if told != null else null


## Asks the scene for a new run: with the same seed, or with a fresh one. Through the door's dark when the start is
## covered - the end screen not frozen while the scene reloads, the new one comes up under its own dark.
func request_restart(fresh_seed: bool) -> void:
	var next_seed := 0 if fresh_seed or run == null else run.run_seed
	if DisplayServer.get_name() == "headless" or tuned(&"room/fade") <= 0.0 or tuned(&"room/start_cover") < 0.5 or not is_inside_tree():
		restart_requested.emit(next_seed)
		return
	services.doors.fade_node().through(func() -> void: restart_requested.emit(next_seed), tuned(&"room/fade"))


## Rules §8яж: where the run's results come from - RunLog.end_stats (main gives it); none, no "stats" in the
## summary.
var stats_source: Callable = Callable()


## What the end screens show; §8яж: `stats`, the run's results (RunLog.end_stats).
func summary() -> RunSummary:
	var out := RunSummary.new()
	out.victory = state == State.VICTORY
	# Rules §8яг: a victory on the roof is a pass of the whole game (END_PASS).
	out.passed = out.victory and on_roof()
	# Rules §8яе.0: the Host's arena (F1): no shelter at its end.
	out.host = services.f1.host_arena
	out.level = run.level
	out.room = run.room
	out.rooms = ctx.plan.size() if ctx.plan != null else 0
	out.run_seed = run.run_seed
	out.killer = services.endings.killer
	out.time_sec = elapsed
	out.kills = run.kills
	out.scrap = run.scrap
	out.rest_taken = run.rests_taken
	out.hp_fight4 = run.hp_fight4  # Rules §8ят.6: the health entering tier 1's fourth fighting room (-1 not reached).
	# Rules §8н.8: the rooms done and the psychosis as the run ended (§8с.8: the rooms of every tier of the run).
	out.rooms_done = services.endings.rooms_done
	out.psychosis = services.endings.psychosis_at_end
	# Rules §8с.8: the tier it ended on (0 outside a tier) and its name («Цеха»).
	out.tier = tier_number()
	out.tier_name = Tiers.name_of(tier_number())
	# The run's cards ({id: times}, as taken) for the end's plate and screen.
	out.cards = taken_upgrades()
	# The stages the run opened (UnlockNote).
	var stages := Upgrades.LEVELS.summary(run)
	out.unlock_from = stages["unlock_from"]
	out.unlock_to = stages["unlock_to"]
	if stats_source.is_valid():
		out.stats = stats_source.call()
	return out


## True when the run has a drum and `drum/enabled` is on.
func has_drum() -> bool:
	return ctx.drum != null and ctx.drum.is_enabled()


func get_pickups() -> Array[ModulePickup]:
	return services.purchases.get_pickups()


# --- the install screen ----------------------------------------------------------

func offered_module() -> StringName:
	return services.purchases.offered_module()


func elites_ahead() -> int:
	return services.rooms.elites_ahead()


func install(chamber: int) -> bool:
	return services.purchases.install(chamber)


func scrap() -> bool:
	return services.purchases.scrap()


func leave() -> bool:
	return services.purchases.leave()


# --- rooms -------------------------------------------------------------------------

## The director's own knob (TUNING) now.
func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The step into the next room: a rest's armour, the warm-up before a fight, the house's stage, then start_room().
func enter_room(fight: bool) -> void:
	services.rooms.enter_room(fight)


## The room's waves are down (WaveDirector.cleared; a decree that held the room let it go): its heal, its rewards,
## its doors (П6: the services tell, the director orders what follows a fight).
func end_room() -> void:
	if state != State.FIGHT:
		return
	# §8ям: a decree that holds the room lets it go itself (decree_released); the others hear the fight is over.
	if services.decrees.fight_over():
		return
	set_state(State.CLEARED)
	# Rules §8ы.4-5: the autosave after a room cleared - the run's mark, what it has done.
	services.endings.mark_run(services.doors.rooms_before_tier + run.room)
	services.rooms.heal(tuned(&"room/heal"))
	# The boss falls down the chute (Events.boss_fell); its stand-in is won by clearing.
	if room_type() == Tiers.BOSS:
		services.bosses.win_tier()
		return
	# §8ш.3: the foreman's competition won.
	if room_type() == Tiers.EVENT:
		if services.events.foreman_fight:
			services.events.foreman_prize()
		else:
			open_doors()
		return
	if rewards_on():
		services.rewards.tier_room_rewards()
	else:
		services.rewards.offer_rewards()
	# §8ч: the fused switched off here - their card; a note.
	services.rooms.open_fused_cards()
	services.talks.maybe_drop_note()
	open_doors()


## The cleared room's doors open, each with where it leads.
func open_doors() -> void:
	services.doors.open_doors()


## The door's dark of §8ю.4 (null until the first with `room/fade` over 0).
func room_fade() -> RoomFade:
	return services.doors.fade


# --- what follows the room's course's word (docs/engineering.md §14 П6) -------------------------------------------

## §8ц.4: the run's room 1 built (the rooms' first_room_built) - the house's summary, once a run.
func _on_first_room_built() -> void:
	if not services.talks.house_told:
		services.talks.tell_house()


## Rules §8с.2, §8с.14: the stairs between the tiers built and rested on (the rooms' stairs_reached) - with the
## rewards on the card after a boss, the choice of three, lies on them and the leading style's rung comes; the way
## up shut, E at it.
func _on_stairs_reached() -> void:
	if rewards_on():
		services.rewards.lay_upgrades(1, Services.RoomsPart.STAIRS_CARD)
		services.rewards.grant_stairs_rung()
	services.talks.open_way_up()


## Rules §8б.7, §8б.10: an elite of the tier down with the rewards on (the fight's elite_down) - the first elites of the
## tier give an augmentation, the ones after them an upgrade when the room is cleared. §8ш.3: the foreman's man gives
## his event's prize (a card and an augmentation, the events' foreman_prize) and nothing else.
func _on_elite_down(enemy: Actor, hit: HitInfo) -> void:
	if services.events.foreman_fight:
		return
	if augment_due():
		services.rewards.elite_drop(enemy, hit)
	else:
		services.rewards.add_bonus_upgrade()


# --- the modules of the tier (rules §8а.10-12) --------------------------------------

func carried_modules() -> Array[StringName]:
	return services.purchases.carried_modules()


func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	return services.purchases.tier_module(rng, exclude)


func install_carried(module_id: StringName, chamber: int) -> bool:
	return services.purchases.install_carried(module_id, chamber)


func scrap_carried() -> bool:
	return services.purchases.scrap_carried()


## Scrap to the run and to the meta (reward/scavenger's share added).
func add_scrap(amount: int) -> void:
	services.purchases.add_scrap(amount)


# --- the tier (rules §8а) --------------------------------------------------------

func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	return services.doors.fork_paths(places, avoid)


func board_set() -> StringName:
	return services.doors.board_set()


## Rules §8р.2: the house's reactions (HouseVoice; null before setup).
func house_voice() -> HouseVoice:
	return _voice


## The tier's room `room` of the plan begins (0: run.room as it stands): its build, its waves, its decree.
func start_room(room: int = 0) -> void:
	if room > 0:
		run.room = room
	services.rooms.start_tier_room()


# --- the decrees (rules §8ям) --------------------------------------------------

## The decree of the room in progress, null for none.
func decree() -> Decree:
	return services.decrees.live_decree()


func decree_id() -> StringName:
	return services.decrees.decree_id()


## The room's decree's counters (decree_counters_source, the run's log).
func _decree_counters() -> Dictionary:
	var now := decree()
	return now.counters if now != null else {}


func start_decree(id: StringName) -> Decree:
	return services.decrees.start_decree(id)


func door_decrees(kind: StringName) -> Array[StringName]:
	return services.doors.door_decrees(kind)


## Rules §8у.13: «Стартовый выбор» (the engineer's, tier 3) acts and the run's starting chamber is not chosen yet.
func start_pick_due() -> bool:
	return ctx.drum != null and not services.talks.start_picked and MetaPerks.steps_acting(START_PICK) > 0


## True while the starting chamber's choice is open (ModuleChoiceScreen).
func is_start_pick() -> bool:
	return services.talks.start_pick_open


func roof_board() -> LedBoard:
	return services.bosses.roof_board()


func roof_alive() -> int:
	return services.bosses.roof_alive()


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return services.bosses.house_core()


## §8х: the core's fall does not end the run by itself - the choice or the scene on the roof does, with finish_roof.
func hold_roof() -> void:
	services.bosses.roof_held = true


func finish_roof(end: StringName) -> void:
	services.bosses.finish_roof(end)


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return services.bosses.roof_end()


func roof_spots() -> Dictionary:
	return services.bosses.roof_spots()


# --- the residents' events (rules §8ш) ---------------------------------------

## The room's resident (null with none).
func resident() -> Resident:
	return services.events.resident if services.events.resident != null and is_instance_valid(services.events.resident) else null


func event_rows() -> Array[Dictionary]:
	return services.events.event_rows()


func choose_event(choice: StringName) -> bool:
	return services.events.choose_event(choice)


## A boss's entrance playing now (§8о.4, §8у.7, §8ф.5: its call taken by the stage and still playing).
func entrance_running() -> bool:
	return services.bosses.entrance_running()


# --- the rewards of the tier (rules §8а.9) -----------------------------------------

func get_rewards() -> Array[RewardPickup]:
	return services.rewards.get_rewards()


# --- the rewards of rules §8б ------------------------------------------------------

func tier_scrap(value: float) -> float:
	return services.rewards.tier_scrap(value)


func get_upgrade_pickups() -> Array[UpgradePickup]:
	return services.rewards.get_upgrade_pickups()


func offered_upgrades() -> Array[StringName]: return services.rewards.offered_upgrades()


func taken_upgrades() -> Dictionary[StringName, int]: return services.rewards.taken_upgrades()


func taken_text() -> String: return services.rewards.taken_text()


func take_upgrade(id: StringName) -> bool: return services.rewards.take_upgrade(id)


func upgrade_spot(aim: Vector2) -> Vector2: return services.rewards.upgrade_spot(aim)


## True when an elite dying now gives an augmentation (§8б.7): fewer taken than aug/per_tier.
func augment_due() -> bool:
	return run != null and run.augments_taken < roundi(Tuning.f(&"aug/per_tier", 2.0))


# --- the drum, elites and loot ---------------------------------------------------


func trophy_pickup() -> AugmentPickup:
	return services.bosses.trophy_pickup()


func get_augment_pickups() -> Array[AugmentPickup]:
	return services.rewards.get_augment_pickups()


func offered_augments() -> Array[StringName]:
	return services.rewards.offered_augments()


## Rules §8яу.5-6: the augmentations on offer drawn overclocked (their cards violet).
func offered_overclocked() -> Array[StringName]:
	return services.rewards.offered_overclocked()


func augment_chambers(id: StringName) -> Array[int]:
	return services.rewards.augment_chambers(id)


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func is_augment_exchange() -> bool:
	return services.rewards.is_augment_exchange()


func take_augment(id: StringName, chamber: int) -> bool:
	return services.rewards.take_augment(id, chamber)


func scrap_augments() -> bool:
	return services.rewards.scrap_augments()


func leave_augments() -> bool:
	return services.rewards.leave_augments()


# --- the endings -------------------------------------------------------------------


## Rules §8н.9: the story of a new game is on (story/intro 1).
func story_on() -> bool:
	return tuned(&"story/intro") >= 0.5


## Rules §8н.9: the three are in the shelter - after the first return (or a save with progress made before the
## story), always with the story off.
func three_in_shelter() -> bool:
	return not story_on() or MetaStore.has_returned()


## Rules §8н.7: this run goes through the hall - a new game's first run only.
func hall_due() -> bool:
	return story_on() and _first_run


## The run's state now: the hero's control and calm by it, the drum's fight flag, state_changed.
func set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	# The player acts in a room, fought or cleared; every screen takes control away.
	if is_instance_valid(ctx.hero):
		var health := services.fight.player_health()
		var alive := health == null or not health.is_dead()
		# Rules §8з.3: the hero walks in the basement too; §8н.7, in the hall.
		ctx.hero.control_enabled = alive and (state == State.FIGHT or state == State.CLEARED or state == State.BASEMENT or state == State.HALL)
	# Rules §8к.7: calm in the shelter - no fight there; in a room by the state.
	if is_instance_valid(ctx.hero):
		ctx.hero.set_calm(in_basement() or state == State.HALL)
	services.fight.update_drum()
	state_changed.emit(state)


## In director/fight.gd; kept here for its callers.
func feed_kills() -> int:
	return services.fight.feed_kills()


# --- the run's end (docs/engineering.md §14 П6: the one place a run ends) -----------------------------------------

## Rules §8н.3: a run goes on - out of the shelter, not ended (a death, a victory, quit_run()). The pause asks before
## leaving it for the menu; from the shelter it leaves at once.
func is_mid_run() -> bool:
	if run == null or in_basement():
		return false
	return not [State.IDLE, State.DEAD, State.VICTORY, State.BASEMENT].has(state)


## Rules §8н.3: the pause's «Выйти в меню» mid-run - the run counts as a death: its modules, upgrades and psychosis go
## with it (the lasting rewards and the purchases' knobs off now; the next run begins clean), its scrap stays (banked
## as it came, MetaStore); no noise of death, no summary, no end screen; the playtest record's outcome "quit". The
## caller changes the scene right after. False when no run goes on (is_mid_run()).
func quit_run() -> bool:
	if not is_mid_run():
		return false
	services.endings.blame_nobody()
	if ctx.waves != null:
		ctx.waves.stop()
	_close_run(false)
	set_state(State.DEAD)
	run_quit.emit(summary())
	services.rewards.clear_reward_modifiers()
	Upgrades.clear()
	MetaPerks.clear()
	return true


## Rules §8ы.5: a run cut short by a crash counted as left for the menu (director/endings.gd).
static func recover_crashed_run() -> bool:
	return Services.EndingsPart.recover_crashed_run()


## The hero died (Events.player_died): the run lost, unless it is over already.
func _on_player_died(hit: HitInfo) -> void:
	if state == State.DEAD or state == State.VICTORY or run == null:
		return
	services.endings.blame(hit)
	ctx.waves.stop()
	_end_run(false)


## The run ends, won or lost - a death, the last boss down (the bosses' `won`), the Host's arena won (F1's
## `arena_won`): the run closed, its end state, run_ended with its summary.
func _end_run(victory: bool) -> void:
	_close_run(victory)
	set_state(State.VICTORY if victory else State.DEAD)
	run_ended.emit(summary())


## The steps of the run's close, in their order: the room's decree ends (§8ям), the run's mark goes (§8ы.5), its
## counters kept in the house's window (§8ц.1), what a boss's room keeps of its fight (the Brigade's formation), the
## end noted - the rooms done, the psychosis as it ended, a return counted (§8н.8-9).
func _close_run(victory: bool) -> void:
	services.decrees.end_decree()
	services.endings.unmark()
	if ctx.house != null:
		ctx.house.end_run()
	services.bosses.on_run_closed()
	services.endings.close_run(victory, state == State.FIGHT, services.doors.rooms_before_tier,
		ctx.drum.psychosis_total() if ctx.drum != null else 0.0)
