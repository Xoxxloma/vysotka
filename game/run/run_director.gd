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
## Rules §8л.12-13: the teacher's notebook in a run.
const TEACHER_RUN := preload("res://run/teacher_run.gd")

static var _default_scenes: Dictionary[StringName, PackedScene] = {}
## The two things before the climb (rules §8а.14а), by the knob of their price - the purchases' (director/purchases.gd).
const CLIMB_MODULE := RunContext.PurchasesPart.CLIMB_MODULE
const CLIMB_HP := RunContext.PurchasesPart.CLIMB_HP
const CLIMB_THINGS := RunContext.PurchasesPart.CLIMB_THINGS
const CAPTION_CARRIED := &"RUN_CAPTION_CARRIED"
## The tier boss's role; with no boss scene the last room is an elite brute with its retinue.
const BOSS := &"boss"
const LABEL_BOSS := &"RUN_LABEL_BOSS"
## Rules §8с.1, §8с.12: the stand-in's brigadier, an elite brute, comes with
## the horde's third wave (index 2); the room is won when all are down.
const BRIGADIER_WAVE := 2
## Rules §8у.13: the engineer's «Стартовый выбор».
const START_PICK := &"start_pick"
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least.
const MACHINE_CLEAR := RunContext.RoomsPart.MACHINE_CLEAR
const CAPTION_TROPHY_LEFT := RunContext.DoorsPart.CAPTION_TROPHY_LEFT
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
const LABEL_NEXT := RunContext.DoorsPart.LABEL_NEXT

## What the parts share - the neighbours of setup() and bind_drum(), the parts themselves (made in
## _init, internal children: not in get_children(), freed with the director after its _exit_tree).
var ctx: RunContext = RunContext.new()
## Seconds of fighting so far.
var elapsed: float = 0.0

## Rules §8р.2: the house's reactions on the room's boards.
var _voice: HouseVoice
## §8ш.3: an elite in - the snitch's word spent on it (WaveDirector.bare_elites).
func _on_wave_enemy_spawned(enemy: Node3D) -> void:
	if run != null and run.bare_elites > 0 and is_instance_valid(enemy) and enemy.get(&"is_elite") == true:
		run.bare_elites -= 1
	ctx.fight.on_enemy_spawned(enemy)
	# Rules §8яе: the Host stood on his stage - his copies the studio's, his fall the arena's end.
	if enemy is Host and ctx.f1.host_arena:
		ctx.f1.on_host_spawned(enemy as Host)


# --- the Host's arena (rules §8яе) -----------------------------------------------

## The Host's arena now (§8яе); the Host (null outside it or before he stands).
func in_host_arena() -> bool:
	return ctx.f1.host_arena


func host() -> Host:
	return ctx.f1.stage_host()




func house_trio() -> StringName:
	return ctx.talks.house_trio()


func house_guard() -> StringName:
	return ctx.talks.house_guard()


func house_lines() -> Array[String]:
	return ctx.talks.house_lines()


func house_answers() -> Array[String]:
	return ctx.talks.house_answers()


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
	# The services of the run, by their kinds: the room's course,
	_make_room_course()

	# what the run gives and sells,
	ctx.rewards = RunContext.RewardsPart.new(RunContext.RewardsPort.new())
	ctx.purchases = RunContext.PurchasesPart.new(RunContext.PurchasesPort.new())
	ctx.events = RunContext.EventsPart.new(RunContext.EventsPort.new())
	_wire_rewards(ctx.rewards.port)
	_wire_purchases(ctx.purchases.port)
	_wire_events(ctx.events.port)

	# the shelter and its talks, F1's starts, the bosses and the roof (each on its port),
	ctx.talks = RunContext.TalksPart.new(_talks_port())
	ctx.f1 = RunContext.F1Part.new(_f1_port())
	ctx.bosses = RunContext.BossesPart.new(_bosses_port())

	# the run's endings.
	var endings_port := RunContext.EndingsPort.new()
	endings_port.live = self
	endings_port.on_tier = tier_number
	endings_port.on_room_type = room_type
	endings_port.on_house = func() -> HouseMemory: return ctx.house
	ctx.endings = RunContext.EndingsPart.new(endings_port)
	for part: Node in [ctx.rooms, ctx.bosses, ctx.f1, ctx.doors, ctx.rewards, ctx.purchases, ctx.decrees, ctx.talks, ctx.events, ctx.fight]:
		add_child(part, false, INTERNAL_MODE_BACK)
	# П6: a run ends here only - the services tell it so.
	ctx.bosses.won.connect(_end_run.bind(true))
	ctx.f1.arena_won.connect(_end_run.bind(true))
	# The shelter's, F1's and the bosses' word to the run's listeners: the director's signals, in the same frame.
	ctx.talks.house_plate.connect(house_plate.emit)
	ctx.talks.talk_changed.connect(talk_changed.emit)
	ctx.talks.bark_changed.connect(bark_changed.emit)
	ctx.talks.ally_screen_asked.connect(ally_screen_asked.emit)
	ctx.talks.module_choice_offered.connect(module_choice_offered.emit)
	ctx.talks.note_dropped.connect(note_dropped.emit)
	ctx.talks.note_picked.connect(note_picked.emit)
	ctx.f1.room_started.connect(room_started.emit)
	ctx.bosses.stage_due.connect(stage_due.emit)
	ctx.bosses.core_fell.connect(core_fell.emit)
	ctx.bosses.trophy_dropped.connect(trophy_dropped.emit)
	_wire_room_course()


# --- the ports of the shelter's talks, F1's starts and the bosses: the scene's things asked as they are (setup() and
# bind_drum() lay them after _init), the director's answers, the neighbours' calls -------------------------------

func _talks_port() -> RunContext.TalksPort:
	var port := RunContext.TalksPort.new()
	port.live = self
	port.next_label = LABEL_NEXT
	port.machine_clear = MACHINE_CLEAR
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_waves = func() -> WaveDirector: return ctx.waves
	port.on_drum = func() -> DrumController: return ctx.drum
	port.on_plan = plan
	port.on_to_state = set_state
	port.on_tuned = tuned
	port.on_story_on = story_on
	port.on_three_in_shelter = three_in_shelter
	port.on_in_basement = in_basement
	port.on_on_stairs = on_stairs
	port.on_has_drum = has_drum
	port.on_price = price
	port.on_climb_left = climb_purchases_left
	port.on_buy_module = buy_module
	port.on_buy_hp = buy_hp
	port.on_resident = resident
	port.on_covering = func() -> bool: return ctx.doors.fade != null and ctx.doors.fade.is_covering()
	port.on_climb_spent = func(key: StringName) -> bool: return ctx.purchases.climb_bought.has(CLIMB_THINGS[key])
	port.on_can_buy = ctx.purchases.can_buy
	port.on_set_info = ctx.rooms.set_info
	port.on_warm_scenes = ctx.rooms.warm_scenes
	port.on_update_drum = ctx.fight.update_drum
	port.on_exit_doors = ctx.doors.exit_doors
	port.on_door_entered = ctx.doors.on_door_entered
	return port


func _f1_port() -> RunContext.F1Port:
	var port := RunContext.F1Port.new()
	port.live = self
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_waves = func() -> WaveDirector: return ctx.waves
	port.on_house = func() -> HouseMemory: return ctx.house
	port.on_plan = plan
	port.on_set_plan = func(tier_plan: TierPlan) -> void: ctx.plan = tier_plan
	port.on_scene = func(role: StringName) -> PackedScene: return ctx.enemy_scenes.get(role)
	port.on_warm = ctx.warm_scene
	port.on_to_state = set_state
	port.on_room_info = room_info
	port.on_lay_meta = lay_meta
	port.on_enter_room = enter_room
	port.on_refill_armor = ctx.fight.refill_armor
	port.on_player_health = ctx.fight.player_health
	port.on_update_drum = ctx.fight.update_drum
	port.on_set_info = ctx.rooms.set_info
	port.on_enter_tier = ctx.rooms.enter_tier
	port.on_boss_room = ctx.rooms.boss_room
	port.on_reseed_loot = ctx.purchases.reseed_loot
	port.on_apply_reward_modifiers = ctx.rewards.apply_reward_modifiers
	port.on_draw_tier_paths = ctx.doors.draw_tier_paths
	return port


func _bosses_port() -> RunContext.BossesPort:
	var port := RunContext.BossesPort.new()
	port.live = self
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_waves = func() -> WaveDirector: return ctx.waves
	port.on_drum = func() -> DrumController: return ctx.drum
	port.on_house = func() -> HouseMemory: return ctx.house
	port.on_plan = plan
	port.on_scenes = func() -> Dictionary[StringName, PackedScene]: return ctx.enemy_scenes
	port.on_warm = ctx.warm_scene
	port.on_to_state = set_state
	port.on_tuned = tuned
	port.on_room_type = room_type
	port.on_on_roof = on_roof
	port.on_is_last_boss = is_last_boss
	port.on_has_drum = has_drum
	port.on_rewards_on = rewards_on
	port.on_open_doors = open_doors
	port.on_upgrade_spot = upgrade_spot
	port.on_augment_pickups = get_augment_pickups
	port.on_tier_scrap = ctx.rewards.tier_scrap
	port.on_give = ctx.rewards.give
	port.on_pickup_taken = ctx.rewards.on_augment_pickup_taken
	port.on_add_pickup = ctx.rewards.add_augment_pickup
	port.on_trophy_dropped = ctx.doors.trophy_dropped
	port.on_update_drum = ctx.fight.update_drum
	return port


func _ready() -> void:
	add_to_group(Groups.RUN_DIRECTOR)
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		tuned(key)
	TierPlan.register()
	Tiers.register()
	# Rules §8ям.4: the decrees' knobs; F1's force in the room under way.
	Decree.register()
	Tuning.value_changed.connect(ctx.decrees.on_decree_knob)
	ResidentEvents.register()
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
	ctx.fight.listen()
	Events.boss_fell.connect(ctx.bosses.on_boss_fell)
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
	ctx.decrees.end_decree()


func _physics_process(delta: float) -> void:
	if state == State.FIGHT:
		elapsed += delta
		# §8ям: the decree of the fight.
		if is_instance_valid(ctx.decrees.decree) and ctx.decrees.decree.is_begun():
			ctx.decrees.decree.tick(delta)
		if ctx.drum != null:
			ctx.endings.track_psychosis(ctx.drum.psychosis_total())
	ctx.fight.update_drum()
	ctx.talks.tick_house_plate(delta)
	ctx.fight.tick_nanorem(delta)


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
	if _fists != null and not _fists.swing_resolved.is_connected(ctx.fight.on_swing_resolved):
		_fists.swing_resolved.connect(ctx.fight.on_swing_resolved)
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
	ctx.doors.cover_start()
	ctx.events.drop_resident()
	run = RunState.start(run_seed)
	# A new run: no tier's plan till it is laid below.
	ctx.plan = null
	ctx.talks.new_run()
	# Rules §8ц.2: the house's answers to this run, chosen as it begins.
	run.house_answers = HouseMemory.answers(Tiers.count(), Tiers.count() >= 2 and MetaStore.tier_reached() >= 2)
	if ctx.house != null:
		ctx.house.begin_run()
		ctx.house.tier_now = Tiers.start_tier()
	# Rules §8н.6: the props' models and pictures asked of the loader's threads once a run of the game (none
	# headless): the rooms' builds find them in memory (PropPreload).
	PropPreload.start()
	if _voice != null:
		_voice.new_run()
	# A new run: the lasting rewards of the one before are gone (§8а.9), its upgrades (§8б.14), a soft room's fall (§8ят).
	ctx.rewards.clear_reward_modifiers()
	TierPlan.SOFT_START.clear()
	Upgrades.clear()
	ctx.rewards.drop_rewards()
	ctx.rewards.drop_upgrades()
	ctx.talks.drop_allies()
	ctx.doors.fork_edits = {}
	# Rules §8л.1: the purchases off the knobs till the shelter's door (lay_meta);
	# a run without the shelter lays them before its first room.
	MetaPerks.clear()
	ctx.purchases.new_run()
	ctx.fight.new_run()
	_first_run = story_on() and not MetaStore.has_returned()
	ctx.doors.rooms_before_tier = 0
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
	ctx.endings.new_run()
	# Rules §8в.16г: the guards' whole words once a run.
	Guards.new_run()
	if ctx.drum != null:
		ctx.drum.setup(run.rng(RunState.STREAM_DRUM))
	if ctx.f1.author_start():
		return
	if ctx.plan != null and tuned(&"run/basement") >= 0.5:
		# Rules §8з.3: the run begins in the basement.
		ctx.talks.start_basement()
		basement_begun.emit()
		return
	lay_meta()
	# Rules §8л.4: with the purchases of §8л no screen «Перед подъёмом».
	if ctx.plan != null and TierRewards.tuned(&"meta/shop") >= 0.5 and not MetaPerks.is_on():
		# Rules §8а.14а: before the first room, the screen «Перед подъёмом».
		if ctx.waves != null:
			ctx.waves.stop()
		ctx.purchases.offer_climb()
		return
	enter_room(true)


# --- the basement (rules §8з) ----------------------------------------------------


## True while the hall's way on is open.
func hall_open() -> bool:
	return state == State.HALL and ctx.arena.get_doors().any(func(door: Door) -> bool: return door.is_open())


## True while the run is in its basement (rules §8з).
func in_basement() -> bool:
	return state == State.BASEMENT or state == State.INSTALL and ctx.purchases.state_before_install == State.BASEMENT


func get_allies() -> Array[BasementAlly]:
	return ctx.talks.get_allies()


## The talk in the basement (rules §8и.3); null outside it.
func basement_talk() -> BasementTalk:
	return ctx.talks.basement_talk()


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

## The purchases' port (§14 П1: the director's answers and the neighbours' asks) and what they tell: the director's
## signals of theirs passed on, the run's mark as it leaves the shelter, a swap's card raised first of all who hear of
## a card taken.
func _wire_purchases(port: RunContext.PurchasesPort) -> void:
	port.live = self
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_drum = func() -> DrumController: return ctx.drum
	port.on_plan = plan
	port.on_to_state = set_state
	port.on_enter_room = enter_room
	port.on_tuned = tuned
	port.on_price = price
	port.on_has_drum = has_drum
	port.on_rewards_on = rewards_on
	port.on_rerolls_left = rerolls_left
	port.on_climb_purchases_left = climb_purchases_left
	port.on_in_basement = in_basement
	port.on_is_rest_room = is_rest_room
	port.on_teacher = teacher
	port.on_player_health = ctx.fight.player_health
	port.on_refill_armor = ctx.fight.refill_armor
	port.on_off_machines = ctx.rooms.off_machines
	port.on_refresh_offers = func() -> void: ctx.talks.refresh_offers()
	port.on_start_pick_open = func() -> bool: return ctx.talks.start_pick_open
	port.on_take_start_pick = func(module_id: StringName) -> bool: return ctx.talks.take_start_pick(module_id)
	port.on_offered_upgrades = ctx.rewards.offered_upgrades
	port.on_offer_upgrades = ctx.rewards.offer_upgrades
	port.on_roll_levels = ctx.rewards.roll_levels
	port.on_open_upgrade_choice = ctx.rewards.open_upgrade_choice
	port.on_caption_overclocked = ctx.rewards.caption_overclocked
	port.on_apply_reward_modifiers = ctx.rewards.apply_reward_modifiers
	var purchases := ctx.purchases
	purchases.before_climb_offered.connect(before_climb_offered.emit)
	purchases.bought.connect(climb_bought.emit)
	purchases.meta_laid.connect(meta_laid.emit)
	purchases.head_start_given.connect(head_start_given.emit)
	purchases.upgrades_rerolled.connect(upgrades_rerolled.emit)
	purchases.upgrade_offered.connect(upgrade_offered.emit)
	purchases.upgrade_swapped.connect(upgrade_swapped.emit)
	purchases.swap_offered.connect(swap_offered.emit)
	purchases.chambers_reordered.connect(chambers_reordered.emit)
	purchases.hammer_settled.connect(hammer_settled.emit)
	purchases.chamber_offered.connect(chamber_offered.emit)
	purchases.module_choice_offered.connect(module_choice_offered.emit)
	# Rules §8ы.5: out of the shelter, the run's mark - the rooms of the tiers before this one.
	purchases.left_shelter.connect(func() -> void: ctx.endings.mark_run(ctx.doors.rooms_before_tier))
	upgrade_taken.connect(purchases.on_upgrade_taken)


func lay_meta() -> void:
	ctx.purchases.lay_meta()


## The active augmentations this run may draw (§8л.10), fixed at the shelter's door.
func run_augment_pool() -> Array[StringName]:
	return ctx.purchases.run_pool.duplicate()


## The teacher's perks in this run's pool of upgrades (§8л.12), fixed at the door.
func run_teacher_perks() -> Array[StringName]:
	return ctx.purchases.run_perks.duplicate()


## The teacher's tasks and perks of the run (run/teacher_run.gd; the notebook's rules TeacherTasks).
func teacher() -> TEACHER_RUN:
	return _teacher


## «Шлейф»'s strips of the run (§8м.4).
func trail() -> MetaTrail:
	return _trail


func grant_upgrade(id: StringName) -> void:
	ctx.purchases.grant_upgrade(id)


## The upgrades «Фора» gave this run.
func head_start_ids() -> Array[StringName]:
	return ctx.purchases.head_start.duplicate()


## «Переброс» (§8л): rerolls of the choice of an upgrade left this run.
func rerolls_left() -> int:
	return maxi(MetaPerks.steps_acting(&"reroll") - ctx.purchases.rerolls_used, 0)


func reroll_upgrades() -> bool:
	return ctx.purchases.reroll_upgrades()


func is_rest_room() -> bool:
	return ctx.doors.is_rest_room()


func swap_open() -> bool: return ctx.purchases.swap_open()


func swap_choices() -> Array[StringName]: return ctx.purchases.swap_choices()


func swap_upgrade(id: StringName) -> bool: return ctx.purchases.swap_upgrade(id)


func reorder_open() -> bool:
	return ctx.purchases.reorder_open()


func reorder_chambers(a: int, b: int) -> bool:
	return ctx.purchases.reorder_chambers(a, b)


func reorder_done() -> int:
	return ctx.purchases.reorder_done()


func scouted_rooms(path: StringName) -> Array[StringName]:
	return ctx.doors.scouted_rooms(path)


func scouted_decrees(path: StringName) -> Array[StringName]:
	return ctx.doors.scouted_decrees(path)


## The meta changed (a purchase, the reset, F1): the talk's lines say the scrap now.
func _on_meta_changed() -> void:
	if state == State.BASEMENT:
		ctx.talks.refresh_offers()


# --- before the climb (rules §8а.14а) -----------------------------------------------

func buy_module() -> bool:
	return ctx.purchases.buy_module()


func buy_hp() -> bool:
	return ctx.purchases.buy_hp()


func skip_shop() -> bool:
	return ctx.purchases.skip_shop()


## Rules §8в.16в: purchases left before the climb this run (`meta/purchases`, each thing once).
func climb_purchases_left() -> int:
	return maxi(maxi(roundi(TierRewards.tuned(&"meta/purchases")), 0) - ctx.purchases.climb_bought.size(), 0)


## What this run bought before the climb, in order: &"module", &"hp".
func climb_bought_items() -> Array[StringName]:
	return ctx.purchases.climb_bought.duplicate()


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
	if ctx.doors.easter.active != &"" or (run.room == 0 and told == Tiers.STAIRWAY):
		return told
	return ctx.plan.type_of(run.room)


## The type the room in progress was told with (RoomInfo.type), &"" before the first.
func _told_type() -> StringName:
	var told := ctx.rooms.info()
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
	var told := ctx.rooms.info()
	return told.copy() if told != null else null


## Asks the scene for a new run: with the same seed, or with a fresh one. Through the door's dark when the start is
## covered - the end screen not frozen while the scene reloads, the new one comes up under its own dark.
func request_restart(fresh_seed: bool) -> void:
	var next_seed := 0 if fresh_seed or run == null else run.run_seed
	if DisplayServer.get_name() == "headless" or tuned(&"room/fade") <= 0.0 or tuned(&"room/start_cover") < 0.5 or not is_inside_tree():
		restart_requested.emit(next_seed)
		return
	ctx.doors.fade_node().through(func() -> void: restart_requested.emit(next_seed), tuned(&"room/fade"))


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
	out.host = ctx.f1.host_arena
	out.level = run.level
	out.room = run.room
	out.rooms = ctx.plan.size() if ctx.plan != null else 0
	out.run_seed = run.run_seed
	out.killer = ctx.endings.killer
	out.time_sec = elapsed
	out.kills = run.kills
	out.scrap = run.scrap
	out.rest_taken = run.rests_taken
	out.hp_fight4 = run.hp_fight4  # Rules §8ят.6: the health entering tier 1's fourth fighting room (-1 not reached).
	# Rules §8н.8: the rooms done and the psychosis as the run ended (§8с.8: the rooms of every tier of the run).
	out.rooms_done = ctx.endings.rooms_done
	out.psychosis = ctx.endings.psychosis_at_end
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
	return ctx.purchases.get_pickups()


# --- the install screen ----------------------------------------------------------

func offered_module() -> StringName:
	return ctx.purchases.offered_module()


func elites_ahead() -> int:
	return ctx.rooms.elites_ahead()


func install(chamber: int) -> bool:
	return ctx.purchases.install(chamber)


func scrap() -> bool:
	return ctx.purchases.scrap()


func leave() -> bool:
	return ctx.purchases.leave()


# --- rooms -------------------------------------------------------------------------

## The director's own knob (TUNING) now.
func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The step into the next room: a rest's armour, the warm-up before a fight, the house's stage, then start_room().
func enter_room(fight: bool) -> void:
	ctx.rooms.enter_room(fight)


## The room's waves are down (WaveDirector.cleared; a decree that held the room let it go): its heal, its rewards,
## its doors (П6: the services tell, the director orders what follows a fight).
func end_room() -> void:
	if state != State.FIGHT:
		return
	# §8ям: a decree that holds the room lets it go itself (decree_released); the others hear the fight is over.
	if ctx.decrees.fight_over():
		return
	set_state(State.CLEARED)
	# Rules §8ы.4-5: the autosave after a room cleared - the run's mark, what it has done.
	ctx.endings.mark_run(ctx.doors.rooms_before_tier + run.room)
	ctx.rooms.heal(tuned(&"room/heal"))
	# The boss falls down the chute (Events.boss_fell); its stand-in is won by clearing.
	if room_type() == Tiers.BOSS:
		ctx.bosses.win_tier()
		return
	# §8ш.3: the foreman's competition won.
	if room_type() == Tiers.EVENT:
		if ctx.events.foreman_fight:
			ctx.events.foreman_prize()
		else:
			open_doors()
		return
	if rewards_on():
		ctx.rewards.tier_room_rewards()
	else:
		ctx.rewards.offer_rewards()
	# §8ч: the fused switched off here - their card; a note.
	ctx.rooms.open_fused_cards()
	ctx.talks.maybe_drop_note()
	open_doors()


## The cleared room's doors open, each with where it leads.
func open_doors() -> void:
	ctx.doors.open_doors()


## The door's dark of §8ю.4 (null until the first with `room/fade` over 0).
func room_fade() -> RoomFade:
	return ctx.doors.fade


# --- the room's course: its services on their ports (docs/engineering.md §14 П1, П6) -----------------------------

## The services of the room's course made on their ports (RoomCourse: the rooms, the doors with the easter rooms, the
## decrees, the fight; the answers they give one another), the ports' answers that are the director's own. The run's
## scene is asked as it is (setup() and bind_drum() come later).
func _make_room_course() -> void:
	var scene := RunContext.ScenePort.new()
	scene.on_arena = func() -> Arena: return ctx.arena if is_instance_valid(ctx.arena) else null
	scene.on_hero = func() -> Hero: return ctx.hero if is_instance_valid(ctx.hero) else null
	scene.on_waves = func() -> WaveDirector: return ctx.waves if is_instance_valid(ctx.waves) else null
	scene.on_drum = func() -> DrumController: return ctx.drum if is_instance_valid(ctx.drum) else null
	scene.on_plan = func() -> TierPlan: return ctx.plan
	scene.on_set_plan = func(plan_now: TierPlan) -> void: ctx.plan = plan_now
	scene.on_house = func() -> HouseMemory: return ctx.house if is_instance_valid(ctx.house) else null
	scene.on_enemy_scenes = func() -> Dictionary[StringName, PackedScene]: return ctx.enemy_scenes
	scene.boss_role = BOSS
	var course := RunContext.RoomCourse.new(self, scene)
	ctx.rooms = course.rooms
	ctx.doors = course.doors
	ctx.decrees = course.decrees
	ctx.fight = course.fight
	var rooms := ctx.rooms.port
	rooms.on_to_state = set_state
	rooms.on_tuned = tuned
	rooms.on_room_type = room_type
	rooms.on_rewards_on = rewards_on
	rooms.on_last_tier = last_tier
	rooms.on_house_guard = house_guard
	rooms.on_open_doors = open_doors
	var doors := ctx.doors.port
	doors.on_tuned = tuned
	doors.on_rewards_on = rewards_on
	doors.on_room_type = room_type
	doors.on_trophy_pickup = trophy_pickup
	doors.on_start_pick_due = start_pick_due
	doors.on_hall_due = hall_due
	doors.on_lay_meta = lay_meta
	doors.on_enter_room = enter_room
	doors.on_bought_before_climb = climb_bought_items
	var easter := ctx.doors.easter.port
	easter.on_to_state = set_state
	easter.on_room_info = room_info
	easter.on_last_tier = last_tier
	easter.on_tier_scrap = tier_scrap
	ctx.decrees.port.on_room_type = room_type
	var fight := ctx.fight.port
	fight.on_rewards_on = rewards_on
	fight.on_add_scrap = add_scrap
	fight.on_host_arena = in_host_arena
	fight.on_host = host


## The room's course wired to the run's other services (made after it): the ports' answers that are theirs, and what
## the course's services tell - the director's signals passed on, the next steps ordered here.
func _wire_room_course() -> void:
	var rooms := ctx.rooms.port
	rooms.on_drop_rewards = ctx.rewards.drop_rewards
	rooms.on_drop_upgrades = ctx.rewards.drop_upgrades
	rooms.on_drop_augments = ctx.rewards.drop_augments
	rooms.on_new_room = ctx.rewards.new_room
	rooms.on_apply_reward_modifiers = ctx.rewards.apply_reward_modifiers
	rooms.on_drop_resident = ctx.events.drop_resident
	rooms.on_event_room = ctx.events.event_room
	rooms.on_event_id = func() -> StringName: return ctx.events.event_id
	rooms.on_drop_pickups = ctx.purchases.drop_pickups
	rooms.on_reseed_loot = ctx.purchases.reseed_loot
	rooms.on_open_boss_room = ctx.bosses.open_room
	var doors := ctx.doors.port
	doors.on_house_path_due = ctx.talks.house_path_due
	doors.on_close_favourite = ctx.talks.close_favourite
	doors.on_drop_allies = ctx.talks.drop_allies
	doors.on_cover_waits_warm = func() -> bool: return ctx.talks.cover_waits_warm
	doors.on_drop_pickups = ctx.purchases.drop_pickups
	doors.on_drop_rewards = ctx.rewards.drop_rewards
	doors.on_drop_upgrades = ctx.rewards.drop_upgrades
	var easter := ctx.doors.easter.port
	easter.on_drop_allies = ctx.talks.drop_allies
	easter.on_drop_pickups = ctx.purchases.drop_pickups
	easter.on_reseed_loot = ctx.purchases.reseed_loot
	easter.on_drop_rewards = ctx.rewards.drop_rewards
	easter.on_drop_upgrades = ctx.rewards.drop_upgrades
	easter.on_drop_augments = ctx.rewards.drop_augments
	easter.on_make_upgrade_pickup = ctx.rewards.make_upgrade_pickup
	easter.on_add_upgrade_pickup = ctx.rewards.add_upgrade_pickup
	easter.on_upgrade_pickups = ctx.rewards.get_upgrade_pickups
	easter.on_upgrade_pickup_taken = ctx.rewards.on_upgrade_pickup_taken
	easter.on_add_reward = ctx.rewards.add_reward
	easter.on_rewards = ctx.rewards.get_rewards
	easter.on_give = ctx.rewards.give
	ctx.fight.port.on_foreman_fight = func() -> bool: return ctx.events.foreman_fight
	# What they tell: the director's signals passed on in their order.
	ctx.rooms.room_started.connect(room_started.emit)
	ctx.doors.easter.room_started.connect(room_started.emit)
	ctx.doors.doors_opened.connect(doors_opened.emit)
	ctx.doors.easter.doors_opened.connect(doors_opened.emit)
	ctx.doors.path_edited.connect(path_edited.emit)
	ctx.doors.climb_bought.connect(climb_bought.emit)
	ctx.decrees.decree_started.connect(decree_started.emit)
	ctx.decrees.decree_ended.connect(decree_ended.emit)
	# And the next steps, ordered here.
	ctx.decrees.room_released.connect(end_room)
	ctx.rooms.first_room_built.connect(_on_first_room_built)
	ctx.rooms.event_room_reached.connect(ctx.events.start_event)
	ctx.rooms.stairs_reached.connect(_on_stairs_reached)
	ctx.doors.start_pick_asked.connect(ctx.talks.offer_start_pick)
	ctx.doors.hall_reached.connect(ctx.talks.start_hall)
	ctx.doors.tour_reached.connect(ctx.f1.start_tour)
	ctx.fight.elite_down.connect(_on_elite_down)
	ctx.fight.loot_due.connect(ctx.purchases.roll_loot)


## §8ц.4: the run's room 1 built (the rooms' first_room_built) - the house's summary, once a run.
func _on_first_room_built() -> void:
	if not ctx.talks.house_told:
		ctx.talks.tell_house()


## Rules §8с.2, §8с.14: the stairs between the tiers built and rested on (the rooms' stairs_reached) - with the
## rewards on the card after a boss, the choice of three, lies on them and the leading style's rung comes; the way
## up shut, E at it.
func _on_stairs_reached() -> void:
	if rewards_on():
		ctx.rewards.lay_upgrades(1, RunContext.RoomsPart.STAIRS_CARD)
		ctx.rewards.grant_stairs_rung()
	ctx.talks.open_way_up()


## Rules §8б.7, §8б.10: an elite of the tier down with the rewards on (the fight's elite_down) - the first elites of the
## tier give an augmentation, the ones after them an upgrade when the room is cleared. §8ш.3: the foreman's man gives
## his event's prize (a card and an augmentation, the events' foreman_prize) and nothing else.
func _on_elite_down(enemy: Actor, hit: HitInfo) -> void:
	if ctx.events.foreman_fight:
		return
	if augment_due():
		ctx.rewards.elite_drop(enemy, hit)
	else:
		ctx.rewards.add_bonus_upgrade()


# --- the modules of the tier (rules §8а.10-12) --------------------------------------

func carried_modules() -> Array[StringName]:
	return ctx.purchases.carried_modules()


func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	return ctx.purchases.tier_module(rng, exclude)


func install_carried(module_id: StringName, chamber: int) -> bool:
	return ctx.purchases.install_carried(module_id, chamber)


func scrap_carried() -> bool:
	return ctx.purchases.scrap_carried()


## Scrap to the run and to the meta (reward/scavenger's share added).
func add_scrap(amount: int) -> void:
	ctx.purchases.add_scrap(amount)


# --- the tier (rules §8а) --------------------------------------------------------

func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	return ctx.doors.fork_paths(places, avoid)


func board_set() -> StringName:
	return ctx.doors.board_set()


## Rules §8р.2: the house's reactions (HouseVoice; null before setup).
func house_voice() -> HouseVoice:
	return _voice


## The tier's room `room` of the plan begins (0: run.room as it stands): its build, its waves, its decree.
func start_room(room: int = 0) -> void:
	if room > 0:
		run.room = room
	ctx.rooms.start_tier_room()


# --- the decrees (rules §8ям) --------------------------------------------------

## The decree of the room in progress, null for none.
func decree() -> Decree:
	return ctx.decrees.live_decree()


func decree_id() -> StringName:
	return ctx.decrees.decree_id()


## The room's decree's counters (decree_counters_source, the run's log).
func _decree_counters() -> Dictionary:
	var now := decree()
	return now.counters if now != null else {}


func start_decree(id: StringName) -> Decree:
	return ctx.decrees.start_decree(id)


func door_decrees(kind: StringName) -> Array[StringName]:
	return ctx.doors.door_decrees(kind)


## Rules §8у.13: «Стартовый выбор» (the engineer's, tier 3) acts and the run's starting chamber is not chosen yet.
func start_pick_due() -> bool:
	return ctx.drum != null and not ctx.talks.start_picked and MetaPerks.steps_acting(START_PICK) > 0


## True while the starting chamber's choice is open (ModuleChoiceScreen).
func is_start_pick() -> bool:
	return ctx.talks.start_pick_open


func brigade_extras() -> int:
	return ctx.bosses.brigade_extras()


func roof_board() -> LedBoard:
	return ctx.bosses.roof_board()


func roof_alive() -> int:
	return ctx.bosses.roof_alive()


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return ctx.bosses.house_core()


## §8х: the core's fall does not end the run by itself - the choice or the scene on the roof does, with finish_roof.
func hold_roof() -> void:
	ctx.bosses.roof_held = true


func finish_roof(end: StringName) -> void:
	ctx.bosses.finish_roof(end)


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return ctx.bosses.roof_end()


func roof_spots() -> Dictionary:
	return ctx.bosses.roof_spots()


# --- the residents' events (rules §8ш) ---------------------------------------

## The events' port (§14 П1: the director's answers and the neighbours' asks) and the director's signals of theirs
## passed on.
func _wire_events(port: RunContext.EventsPort) -> void:
	port.live = self
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_drum = func() -> DrumController: return ctx.drum
	port.on_plan = plan
	port.on_waves = func() -> WaveDirector: return ctx.waves
	port.on_enemy_scene = func(role: StringName) -> PackedScene: return ctx.enemy_scenes.get(role)
	port.on_to_state = set_state
	port.on_room_type = room_type
	port.on_open_doors = open_doors
	port.on_take_next_event = func() -> StringName:
		var forced := next_event
		next_event = &""
		return forced
	port.on_told_room = ctx.rooms.info
	port.on_add_scrap = add_scrap
	port.on_heal_told = ctx.rooms.heal_told
	port.on_player_health = ctx.fight.player_health
	port.on_refill_armor = ctx.fight.refill_armor
	port.on_update_drum = ctx.fight.update_drum
	port.on_add_psychosis_flat = ctx.fight.add_psychosis_flat
	port.on_drop_reality_note = func() -> void: ctx.talks.drop_reality_note()
	port.on_grant_upgrade = grant_upgrade
	port.on_swap_choices = swap_choices
	port.on_next_upgrade_draw = ctx.rewards.next_upgrade_draw
	port.on_next_augment_draw = ctx.rewards.next_augment_draw
	port.on_roll_levels = ctx.rewards.roll_levels
	port.on_open_upgrade_choice = ctx.rewards.open_upgrade_choice
	port.on_open_augment_choice = ctx.rewards.open_augment_choice
	port.on_overclock_chance = ctx.rewards.overclock_chance
	port.on_apply_reward_modifiers = ctx.rewards.apply_reward_modifiers
	port.on_run_perks = func() -> Array[StringName]: return ctx.purchases.run_perks
	port.on_run_pool = func() -> Array[StringName]: return ctx.purchases.run_pool
	port.on_open_moonshine_swap = ctx.purchases.open_moonshine_swap
	port.on_set_free_reorder = ctx.purchases.set_free_reorder
	var events := ctx.events
	events.stage_due.connect(stage_due.emit)
	events.event_offered.connect(event_offered.emit)
	events.event_done.connect(event_done.emit)
	events.reorder_offered.connect(reorder_offered.emit)


## The room's resident (null with none).
func resident() -> Resident:
	return ctx.events.resident if ctx.events.resident != null and is_instance_valid(ctx.events.resident) else null


func event_rows() -> Array[Dictionary]:
	return ctx.events.event_rows()


func choose_event(choice: StringName) -> bool:
	return ctx.events.choose_event(choice)


## A boss's entrance playing now (§8о.4, §8у.7, §8ф.5: its call taken by the stage and still playing).
func entrance_running() -> bool:
	return ctx.bosses.entrance_running()


# --- the rewards of the tier (rules §8а.9) -----------------------------------------

func get_rewards() -> Array[RewardPickup]:
	return ctx.rewards.get_rewards()


# --- the rewards of rules §8б ------------------------------------------------------

## The rewards' port (§14 П1: the director's answers and the neighbours' asks) and the director's signals of theirs
## passed on.
func _wire_rewards(port: RunContext.RewardsPort) -> void:
	port.live = self
	port.machine_clear = MACHINE_CLEAR
	port.easter_exit = RunContext.DoorsPart.EasterPart.EXIT
	port.on_arena = func() -> Arena: return ctx.arena
	port.on_hero = func() -> Hero: return ctx.hero
	port.on_drum = func() -> DrumController: return ctx.drum
	port.on_plan = plan
	port.on_to_state = set_state
	port.on_room_type = room_type
	port.on_has_drum = has_drum
	port.on_teacher = teacher
	port.on_add_scrap = add_scrap
	port.on_heal = ctx.rooms.heal
	port.on_player_health = ctx.fight.player_health
	port.on_run_perks = func() -> Array[StringName]: return ctx.purchases.run_perks
	port.on_run_pool = func() -> Array[StringName]: return ctx.purchases.run_pool
	port.on_rerolls_used = func() -> int: return ctx.purchases.rerolls_used
	port.on_drop_point = ctx.purchases.drop_point
	port.on_chambers_held = ctx.events.augment_chambers_held
	var rewards := ctx.rewards
	rewards.style_rung.connect(style_rung.emit)
	rewards.rewards_offered.connect(rewards_offered.emit)
	rewards.upgrade_offered.connect(upgrade_offered.emit)
	rewards.upgrade_taken.connect(upgrade_taken.emit)
	rewards.augment_offered.connect(augment_offered.emit)
	rewards.augments_left.connect(augments_left.emit)
	rewards.augment_taken.connect(augment_taken.emit)


func tier_scrap(value: float) -> float:
	return ctx.rewards.tier_scrap(value)


func get_upgrade_pickups() -> Array[UpgradePickup]:
	return ctx.rewards.get_upgrade_pickups()


func offered_upgrades() -> Array[StringName]: return ctx.rewards.offered_upgrades()


func taken_upgrades() -> Dictionary[StringName, int]: return ctx.rewards.taken_upgrades()


func taken_text() -> String: return ctx.rewards.taken_text()


func take_upgrade(id: StringName) -> bool: return ctx.rewards.take_upgrade(id)


func upgrade_spot(aim: Vector2) -> Vector2: return ctx.rewards.upgrade_spot(aim)


## True when an elite dying now gives an augmentation (§8б.7): fewer taken than aug/per_tier.
func augment_due() -> bool:
	return run != null and run.augments_taken < roundi(Tuning.f(&"aug/per_tier", 2.0))


# --- the drum, elites and loot ---------------------------------------------------


func trophy_pickup() -> AugmentPickup:
	return ctx.bosses.trophy_pickup()


func get_augment_pickups() -> Array[AugmentPickup]:
	return ctx.rewards.get_augment_pickups()


func offered_augments() -> Array[StringName]:
	return ctx.rewards.offered_augments()


## Rules §8яу.5-6: the augmentations on offer drawn overclocked (their cards violet).
func offered_overclocked() -> Array[StringName]:
	return ctx.rewards.offered_overclocked()


func augment_chambers(id: StringName) -> Array[int]:
	return ctx.rewards.augment_chambers(id)


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func is_augment_exchange() -> bool:
	return ctx.rewards.is_augment_exchange()


func take_augment(id: StringName, chamber: int) -> bool:
	return ctx.rewards.take_augment(id, chamber)


func scrap_augments() -> bool:
	return ctx.rewards.scrap_augments()


func leave_augments() -> bool:
	return ctx.rewards.leave_augments()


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
		var health := ctx.fight.player_health()
		var alive := health == null or not health.is_dead()
		# Rules §8з.3: the hero walks in the basement too; §8н.7, in the hall.
		ctx.hero.control_enabled = alive and (state == State.FIGHT or state == State.CLEARED or state == State.BASEMENT or state == State.HALL)
	# Rules §8к.7: calm in the shelter - no fight there; in a room by the state.
	if is_instance_valid(ctx.hero):
		ctx.hero.set_calm(in_basement() or state == State.HALL)
	ctx.fight.update_drum()
	state_changed.emit(state)


## In director/fight.gd; kept here for its callers.
func feed_kills() -> int:
	return ctx.fight.feed_kills()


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
	ctx.endings.blame_nobody()
	if ctx.waves != null:
		ctx.waves.stop()
	_close_run(false)
	set_state(State.DEAD)
	run_quit.emit(summary())
	ctx.rewards.clear_reward_modifiers()
	Upgrades.clear()
	MetaPerks.clear()
	return true


## Rules §8ы.5: a run cut short by a crash counted as left for the menu (director/endings.gd).
static func recover_crashed_run() -> bool:
	return RunContext.EndingsPart.recover_crashed_run()


## The hero died (Events.player_died): the run lost, unless it is over already.
func _on_player_died(hit: HitInfo) -> void:
	if state == State.DEAD or state == State.VICTORY or run == null:
		return
	ctx.endings.blame(hit)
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
	ctx.decrees.end_decree()
	ctx.endings.unmark()
	if ctx.house != null:
		ctx.house.end_run()
	ctx.bosses.on_run_closed()
	ctx.endings.close_run(victory, state == State.FIGHT, ctx.doors.rooms_before_tier,
		ctx.drum.psychosis_total() if ctx.drum != null else 0.0)
