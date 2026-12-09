## Drives one run (rules, section 8): two levels of six rooms. A room is its
## waves, then +`room/heal`, then the doors in the far wall open and the player
## leaves by himself; after the third room there are two doors, to a rest and to
## a fight. After the sixth room of the first level comes the second level
## (+`level/heal`, the install of the level is free again); after the sixth room
## of the second one the run is won. Death ends it.
##
## An elite that dies may drop a drum module. Picking it up pauses the game for
## the install screen: the interface listens to install_offered() and answers
## with install(), scrap() or leave(). One install per level; after it a module
## that is picked up goes to scrap.
##
## It owns no visuals. The scene that composes the game (main.gd) creates the
## arena, the player and the wave director and hands them over with setup(), and
## the drum with bind_drum(). Without a drum everything about the drum is left out.
class_name RunDirector
extends Node

signal state_changed(state: State)
## A room begins. Keys of `info`: level, room (both from 1), rooms (in a level),
## levels, fight (false for a rest), kind (&"fight" / &"rest"), choice (the room
## behind the two doors), layout (the id of its RoomLayout), waves (how many).
signal room_started(info: Dictionary)
## The room is done and its doors are open: Door.KIND_* of each, in the order of the doors.
signal doors_opened(kinds: Array[StringName])
## Rules §8ц.8 (task 21): the house's summary on its plate (the HUD's) - its
## lines; none, the plate hidden.
signal house_plate(lines: Array[String], low: bool)
## The player picked a module up and the game stands still: answer with
## install(chamber), scrap() or leave().
signal install_offered(module_id: StringName)
## Death or victory. See summary() for the keys.
signal run_ended(summary: Dictionary)
## Rules §8н.3: the run left mid-way for the menu (quit_run()) - a death, but no
## noise and no summary; the playtest record ends as "quit".
signal run_quit(summary: Dictionary)
## Task 6 (rules §8а.11, the author's review): a module picked up in a cleared
## room, or bought before the climb, the game stands still - which chamber it
## goes into. Answer with install_carried(module_id, chamber) or scrap_carried().
signal module_choice_offered(module_ids: Array[StringName])
## Rules §8а.14а: before the first room, the one spend of scrap. Answer with
## buy_module(), buy_hp() or skip_shop().
signal before_climb_offered(scrap: int, module_price: int, hp_price: int)
## What was bought before the climb (&"module", &"hp" or &"none"), its price and
## the scrap there was (the playtest record).
signal climb_bought(what: StringName, price: int, scrap_before: int)
## Task 6 (rules §8а.9): the things of a choice laid in the room, and how much
## each gives (the playtest record).
signal rewards_offered(kinds: Array[StringName], amounts: Array[float])
## Somebody asked for a new run: the scene that owns the run reloads itself with
## `run_seed` (0: a seed of its own choice).
signal restart_requested(run_seed: int)
## Task 8 (rules §8б.13): the player took an upgrade lying in the room and the
## game stands still - the choice of these (up to three). Answer with take_upgrade(id).
signal upgrade_offered(ids: Array[StringName])
## The upgrade taken out of the choice of `offered` (the playtest record, §8б.24).
signal upgrade_taken(id: StringName, offered: Array[StringName])
## Rules §8б.7-8: the container of an elite opened - three augmentations to choose from.
signal augment_offered(ids: Array[StringName])
## Rules §8б.9: the choice answered - `id` into `chamber` (0..6) in place of
## `replaced` (ModuleDb.NONE for an empty one); `id` empty and `chamber` -1
## for «В ЛОМ».
signal augment_taken(id: StringName, offered: Array[StringName], chamber: int, replaced: StringName)
## §8ш.3 (task 30.1): the storekeeper's exchange declined - nothing taken, nothing given.
signal augments_left(offered: Array[StringName])
## Rules §8б.17: the module bought before the climb goes into a chamber the
## player points at on the drum's circle (as an augmentation, §8б.9).
signal chamber_offered(module_id: StringName)
## Rules §8б.18: the path taken at a fork changed the run after it - `change`
## as TierPlan.edit_text writes it ("+2 skirmish", "fight>elite"; "" for nothing).
signal path_edited(path: StringName, change: String)
## Rules §8и.3 (task 15): a talk in the basement began (`ally`), its panel's line
## changed (the same ally, after a purchase) or it ended (null).
signal talk_changed(ally: BasementAlly)
## Task 27 §2: the shelter's entry line said now ({who, text, cond}), {} over.
signal bark_changed(line: Dictionary)
## Rules §8л.5 (task 17): E in a talk opens the screen of `who` (BasementAlly.*).
signal ally_screen_asked(who: StringName)
## Rules §8л.1, 9: the purchases laid at the shelter's door (lay_meta), for the
## record: {steps, tasks_done, tasks_counted, augment_pool, teacher_perks}.
signal meta_laid(info: Dictionary)
## Rules §8ф.4 (task 21, idea 6): the Housekeeper's core fell - the pass counted
## (MetaStore.passes), the roof's enemies down; {passes, breakthroughs, light,
## hatch} (roof_spots()). The run is won roof/fall_sec later unless hold_roof()
## was called (game-developer2's choice, §8х); Events.roof_core_fell the same.
signal core_fell(info: Dictionary)
## Rules §8ч.1 (task 21, idea 9): a note left in a cleared room / picked up.
signal note_dropped(note: int)
signal note_picked(note: int)
## Rules §8щ.1 (task 21, idea 11): the boss down and the run going on - its trophy lies.
signal trophy_dropped(pickup: AugmentPickup)
## Rules §8ш.2 (task 21, idea 10): a resident's deals to choose (the overlay's
## EventChoiceScreen; choose_event): his name, [{id, text, on}] («Уйти» added).
signal event_offered(title: String, rows: Array[Dictionary])
## Rules §8ш.4: an event's choice made (the record): its id, the choice, what it
## cost and gave.
signal event_done(info: Dictionary)
## Rules §8ш.3 (the off-shift's deal): the drum's circle to reorder, free (the
## overlay opens it).
signal reorder_offered
## «Фора» (§8л): the upgrades the run began with.
signal head_start_given(ids: Array[StringName])
## «Переброс» (§8л): the cards of the choice before, the new ones, rerolls left.
signal upgrades_rerolled(offered: Array[StringName], drawn: Array[StringName], left: int)
## «Перемена» (§8л.13): an upgrade given up in a rest room for a choice of three.
signal upgrade_swapped(id: StringName)
## «Перестановка» (§8м.3): chambers `a` and `b` (0-based) traded what they held -
## `held_a` was in `a`, `held_b` in `b` (a module or augment id, &"" for nothing).
signal chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName)
## §8м.3: the reorder's screen shut with the hammer on an empty chamber - it went
## free from `left` to `now`.
signal hammer_settled(left: int, now: int)
## Rules §8ям (task 31): a decree began in the room in progress (at its start,
## or by F1's `decree/force` in it) - the board, the plate, the wave counter's sign.
signal decree_started(id: StringName)
## The room's decree ended (the room left, the run over, another forced).
signal decree_ended(id: StringName)

## PREPARE (task 6, §8а.14а): the screen before the climb, before the first room.
## CHOOSE (task 8, §8б.13): a screen of cards, the game standing still.
## BASEMENT (task 15, rules §8з): the run's start in the basement, its door to the
## tier's first room, the purchases before the climb in a talk to the engineer
## and the doctor (§8и.5).
## HALL (task 19, rules §8н.7): the hall between the shelter and room 1, a new
## game's first run - no fight, the way on opens when its board's line has passed.
enum State { IDLE, FIGHT, CLEARED, INSTALL, DEAD, VICTORY, PREPARE, CHOOSE, BASEMENT, HALL }

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
const SHOOTER := &"shooter"
## The scenes of the roles; setup() may replace any of them.
const DEFAULT_SCENES: Dictionary[StringName, PackedScene] = {
	CREEP: preload("res://enemies/creep.tscn"),
	BRUTE: preload("res://enemies/brute.tscn"),
	SUPPORT: preload("res://enemies/support.tscn"),
	SHOOTER: preload("res://enemies/shooter.tscn"),
	# Rules §8в.15 (task 10): the tier's late specials, grey capsules by §7.
	LevelTable.JUMPER: preload("res://enemies/jumper.tscn"),
	LevelTable.KAMIKAZE: preload("res://enemies/kamikaze.tscn"),
	# Rules §8т (task 21, idea 4): the workshops' roles.
	Tiers.FIXER: preload("res://enemies/fixer.tscn"),
	Tiers.FUSED: preload("res://enemies/fused.tscn"),
	Tiers.SHOCK: preload("res://enemies/shock.tscn"),
	# Rules §8яв.1 (task 24): tier 2's own three.
	Tiers.LOADER: preload("res://enemies/loader.tscn"),
	Tiers.WELDER: preload("res://enemies/welder.tscn"),
	Tiers.INSPECTOR: preload("res://enemies/inspector.tscn"),
}
const PICKUP_SCENE := preload("res://pickups/module_pickup.tscn")
## The two things before the climb (rules §8а.14а), by the knob of their price.
const CLIMB_MODULE := &"module"
const CLIMB_HP := &"hp"
const CLIMB_THINGS: Dictionary[StringName, StringName] = {&"meta/module_price": CLIMB_MODULE, &"meta/hp_price": CLIMB_HP}
## Rules §8з (task 15): the basement's room_info type.
const BASEMENT := &"basement"
## Rules §8н.7 (task 19): the hall's room type (room_info()).
const HALL := &"hall_intro"
const OFFER_HP := &"RUN_OFFER_HP"
const OFFER_BUY := &"RUN_OFFER_BUY"
## Rules §8а.10: the modules an elite of the tier drops - those of §3а and the
## heart burst; the ram, the uppercut, the stimulant, the rage and the rewind not yet.
const TIER_MODULES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst"]
const CAPTION_CARRIED := &"RUN_CAPTION_CARRIED"
## Streams of RunState.rng(): spawn points and loot are drawn per room, the drum
## has one generator for the whole run.
const STREAM_SPAWNS := 2
const STREAM_LOOT := 3
const STREAM_TIER := 4
const STREAM_DRUM := 10
## Task 8: the choices of the upgrades of a room, one stream each (the first at
## this, the second at this + 1...).
const STREAM_UPGRADE := 20
## Rules §8б.8: the draws of the augmentations' choices.
const STREAM_AUGMENT := 30
## The director is in this group: the pause menu asks it what the run has taken (§8б.22).
const GROUP := &"run_director"
const CAPTION_UPGRADE := &"RUN_CAPTION_UPGRADE"
## Where an upgrade is looked for (upgrade_spot): this far around the centre, on
## a grid of this step, with this much free floor south of it (the camera's side), m.
const UPGRADE_SEARCH := 8.0
const UPGRADE_SEEN := 2.5
## Task 6: the boss of the tier (game-developer2); while it is not there, the
## last room is an elite brute with its retinue.
const BOSS := &"boss"
const BOSS_SCENE_PATH := "res://enemies/boss.tscn"
const LABEL_BOSS := &"RUN_LABEL_BOSS"
## Rules §8с.1, §8с.12: the stand-in's brigadier, an elite brute, comes with
## the horde's third wave (index 2); the room is won when all are down.
const BRIGADIER_WAVE := 2
## Rules §8у.13: the engineer's «Стартовый выбор» and the module it stands for.
const START_PICK := &"start_pick"
const IMPULSE := &"wave"
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least.
const MACHINE_CLEAR := 0.5
## Rules §8ц.4: the house's summary stands this long (§8ц.8: a run with no
## shelter, over its room 1; at the shelter's door, while he stands there).
const HOUSE_SUMMARY_SEC := 6.0
## Rules §8а.11: E on a module before the room is cleared.
const CAPTION_AFTER_FIGHT := &"RUN_CAPTION_AFTER_FIGHT"
## Rules §8б.7 (e054673): E by a container while the room still fights.
const CAPTION_AUGMENT_AFTER_FIGHT := &"RUN_CAPTION_AUGMENT_AFTER_FIGHT"
const CAPTION_TROPHY_LEFT := &"RUN_CAPTION_TROPHY_LEFT"
## The one place where the defaults of these Tuning keys live.
## Rules §8ч.1 (task 21): the notes a run leaves at most; a note this far in from
## its wall, its floor free this wide round it.
const NOTES_MAX := 2
const TUNING: Dictionary[StringName, float] = {
	## Health given back when a fight room is cleared, on entering the second level, in a rest room.
	&"room/heal": 0.0,
	&"level/heal": 25.0,
	&"rest/heal": 30.0,
	## The chance that a dead elite drops a module.
	## §8.10; the drum presets put 0 on it as they begin (rules §3а, Q-15).
	&"loot/module_chance": 0.6,
	## The level a run starts on: 1 or 2.
	&"run/start_level": 1.0,
	## Rules §8з.3 (task 15): 1, a run of the tier begins in the basement (its door
	## to the tier's first room, the purchases before the climb at its bench and
	## seat); 0, as before: the screen «Перед подъёмом» (meta/shop) or the first room.
	&"run/basement": 1.0,
	## Rules §8н.9 (task 19): 1, a new game's story - the shelter empty and the hall
	## till the first return, the three there after it; 0, as before §8н: the
	## three there from the first start, no hall (the old tests: every one a first
	## start in a clean user://).
	&"story/intro": 1.0,
	## Rules §8н.7: 1, the hall in every run (the author's comparison); 0, in the
	## first run of a new game only.
	&"story/hall_always": 0.0,
	## Rules §8н.8: 0, a death's violet noise into the shelter and the summary over
	## it; 1, the end screen of before (§8з.3) - for the old tests.
	&"run/end_screen": 0.0,
	## The author's plan 26, А2: 1, the breakthroughs, the wake and the stay as
	## comics (StoryDirector.play_comic, where their file is); 0, the scenes on the
	## engine of task 19 (the old tests).
	&"story/comics": 1.0,
	## Rules §8о.4 (task 20): 1, the Trio's entrance as the fight in her arena
	## begins (BossIntro); 0, the fight at once (the old tests).
	&"boss/intro": 1.0,
	## Rules §8о.4: 1, the full entrance every time (the author's F1); 0, the full one
	## at the first meeting only (boss_met), the short one after.
	&"boss/intro_full": 0.0,
	## Rules §8ю.4 (task 21): the seconds of a door's dark (RoomFade) - half of
	## it coming, the next room built in it, held over its first frames, half
	## going; 0, none: the room at once, as before (the tests).
	&"room/fade": 0.35,
	## Task 27, §8: 1, a run's start under that dark too, lifted once the scene is
	## ready (RoomFade.cover) and the menu's «Продолжить» / «Новая игра» through a
	## loading screen (Boot); 0, off - the scene at once, as before.
	&"room/start_cover": 1.0,
	## Rules §8ч.1 (task 21, idea 9): a cleared fight room of a tier leaves one
	## of the teacher's notes this often (NOTES_MAX a run; 0 none - the tests).
	&"notes/chance": 0.15,
	## Rules §8щ.1 (task 21, idea 11): 1, a boss down and the run going on leaves
	## its trophy; 0, none (the tests; TestCase pins 0).
	&"trophy/drop": 1.0,
	## Rules §8у (task 21, game-developer2's): 1, tier 2's boss the Brigade;
	## 0, game-developer's stand-in (the horde with the brigadier, §8с.1) - the
	## tests of the stand-in (TestCase pins 0).
	&"t2boss/brigade": 1.0,
	## Rules §8у.7: 1, the Brigade's entrance (BrigadeIntro); 0, the fight at once
	## (the tests).
	&"boss2/intro": 1.0,
	## Rules §8ф.4 (task 21): the seconds from the core's fall to the run's win
	## (the city going dark) - unless the choice of §8х holds it (hold_roof).
	&"roof/fall_sec": 3.0,
	## Rules §8ф.5: 1, the roof's entrance (RoofIntro: the spire's board, the
	## Housekeeper's line) before its fight; 0, the fight at once (the tests).
	&"roof/intro": 1.0,
}
## Keys other scripts own the defaults of.
const ELITES_KEY := &"level/elites"
const RELIEF_KEY := &"rest/psychosis_relief"
const LABEL_NEXT := &"RUN_LABEL_NEXT"
const LABEL_FIGHT := &"RUN_LABEL_FIGHT"
## Rules §8.4 (D-038): the rest door says it heals (`rest/heal`) and how much
## psychosis it takes (`rest/psychosis_relief`).
const LABEL_REST := &"RUN_LABEL_REST"
const CAPTION_KIND := &"info"


## Task 32 T2: the director's steps by theme, res://run/director/*.gd (no
## class_name): each holds steps, the state stays here. Its internal children
## (not in get_children()), made with it, freed with it after its _exit_tree.
const RoomsPart := preload("res://run/director/rooms.gd")
const BossesPart := preload("res://run/director/bosses.gd")
const F1Part := preload("res://run/director/f1.gd")
const DoorsPart := preload("res://run/director/doors.gd")
const RewardsPart := preload("res://run/director/rewards.gd")
const PurchasesPart := preload("res://run/director/purchases.gd")
const DecreesPart := preload("res://run/director/decrees.gd")
const TalksPart := preload("res://run/director/talks.gd")
const EventsPart := preload("res://run/director/events.gd")

var state: State = State.IDLE
var _rooms_part: RoomsPart = RoomsPart.new(self)
var _bosses_part: BossesPart = BossesPart.new(self)
var _f1_part: F1Part = F1Part.new(self)
var _doors_part: DoorsPart = DoorsPart.new(self)
var _rewards_part: RewardsPart = RewardsPart.new(self)
var _purchases_part: PurchasesPart = PurchasesPart.new(self)
var _decrees_part: DecreesPart = DecreesPart.new(self)
var _talks_part: TalksPart = TalksPart.new(self)
var _events_part: EventsPart = EventsPart.new(self)
var run: RunState
## Seconds of fighting so far.
var elapsed: float = 0.0

var _arena: Arena
var _player: Node3D
var _waves: WaveDirector
var _enemy_scenes: Dictionary[StringName, PackedScene] = {}
var _drum: DrumController
var _killer: String = ""
var _room_info: Dictionary = {}
## Rules §8ям (task 31): the decree of the room in progress (null none).
var _decree: Decree
## Rules §8ю.4: the door's dark (made at the first with `room/fade` over 0).
var _fade: RoomFade
## Task 27, §8: the covered start waits for the shelter's warm-up (every kind
## in the dark, one a frame).
var _cover_waits_warm: bool = false
## Rules §8р.2: the house's reactions on the room's boards.
var _voice: HouseVoice
## Rules §8у.7: the Brigade's entrance.
var _brigade_intro: BrigadeIntro
## Rules §8ф (task 21): the roof's core, the horde's waves it calls in turn and
## the next of them; the run's end held (hold_roof) and how it ended (finish_roof).
var _core: HouseCore
var _roof_rows: Array = []
var _roof_wave: int = 0
## Rules §8ч.1: the notes left this run (NOTES_MAX at most).
var _notes_dropped: int = 0
## Rules §8щ.1: where the Trio fell (her trophy there); the door told of it once.
var _boss_fell_at: Vector3 = Vector3.INF
var _trophy_told: bool = false
var _roof_held: bool = false
var _roof_end: StringName = &""
var _roof_ticket: int = 0
## Rules §8ш (task 21): the room's resident, his talk, his event, the stray
## thing's (its text) of the room.
var _resident: Resident
var _resident_talk: ResidentTalk
var _event_id: StringName = &""
var _event_stray: StringName = &""
## §8ш.3: an elite in - the snitch's word spent on it (WaveDirector.bare_elites).
func _on_wave_enemy_spawned(enemy: Node3D) -> void:
	if run != null and run.bare_elites > 0 and is_instance_valid(enemy) and enemy.get(&"is_elite") == true:
		run.bare_elites -= 1
	# Rules §8яе: the Host stood on his stage - his copies the studio's, his fall the arena's end.
	if enemy is Host and _host_arena:
		_f1_part._on_host_spawned(enemy as Host)


# --- the Host's arena (rules §8яе, the author's plan 26, step 11) -----------------

## The run is the Host's arena alone (run/start_at_host).
var _host_arena: bool = false
var _host: Host


func _host_call_copies(strengths: Array[float]) -> Array:
	return _f1_part._host_call_copies(strengths)


## The Host's arena now (§8яе); the Host (null outside it or before he stands).
func in_host_arena() -> bool:
	return _host_arena


func host() -> Host:
	return _host if is_instance_valid(_host) else null


func _on_host_fell(_fallen: Host) -> void:
	_f1_part._on_host_fell(_fallen)


## Rules §8ц (task 21, idea 8): the house's memory (its count of the run).
var _house: HouseMemory
var _house_told: bool = false
## §8ц.8: the plate on now, its time left over room 1, shown at the shelter's door this run.
var _house_plate_on: bool = false
var _house_plate_low: bool = false
var _house_plate_left: float = 0.0
var _house_plate_seen: bool = false


func house_trio() -> StringName:
	return _talks_part.house_trio()


func _keep_brigade(brigade: Node) -> void:
	_bosses_part._keep_brigade(brigade)


func house_guard() -> StringName:
	return _talks_part.house_guard()


func house_lines() -> Array[String]:
	return _talks_part.house_lines()


func house_answers() -> Array[String]:
	return _talks_part.house_answers()


## §8ш: the event the next event room has (the tests, the author's F1); drawn when "".
var next_event: StringName = &""
## §8ш.3: the off-shift's reorder open in his room (free, till its screen shuts);
## the storekeeper's exchange (the augmentation goes into a chamber holding one).
var _reorder_free: bool = false
var _augment_swap: bool = false
## §8ш.3: the foreman's competition on in his room.
var _foreman_fight: bool = false
## §8ф.5: the roof's entrance, its waves waiting for its end, the fight begun
## (the core and the antennas in the room's count).
var _roof_intro: RoofIntro
var _roof_waves_due: Array[WaveDef] = []
var _roof_live: bool = false
## Rules §8у.13: «Стартовый выбор» - its choice open at the shelter's door, made
## this run, the door it waits at.
var _start_pick_open: bool = false
var _start_picked: bool = false
var _start_pick_door: StringName = &"" 
## The waves of the room in progress as LevelTable.room() made them: each a list
## of {role, elite}. Empty in a rest room.
var _room_waves: Array = []
var _loot_rng: RandomNumberGenerator
## Modules lying in the room.
var _pickups: Array[ModulePickup] = []
## The module the install screen is about; null outside State.INSTALL.
var _offered: ModulePickup
var _state_before_install: State = State.FIGHT
## What this run bought before the climb (rules §8в.16в: `meta/purchases` of the two).
var _climb_bought: Array[StringName] = []
## Rules §8и (task 15): the three in the basement and the talk to them.
var _allies: Array[BasementAlly] = []
var _talk: BasementTalk
## The things of the room's choice (rules §8а.9).
var _rewards: Array[RewardPickup] = []
## Task 8 (rules §8б.13): the upgrades lying in the room, the one whose choice is
## open and what it offers, the choices drawn in this room so far, and the elites
## of the room past the augmentations of the tier (each an upgrade more, §8б.10).
var _upgrade_pickups: Array[UpgradePickup] = []
var _choosing: UpgradePickup
var _upgrade_offer: Array[StringName] = []
## Rules §8б.7: the containers of augmentations lying in the room.
var _augment_pickups: Array[AugmentPickup] = []
var _augment_choosing: AugmentPickup
var _augment_offer: Array[StringName] = []
var _augments_drawn: int = 0
var _upgrades_drawn: int = 0
var _bonus_upgrades: int = 0
## «Нанорем» (rules §8ж.5): seconds of its pause after a hit still to go.
var _nanorem_pause: float = 0.0
## Rules §8б.19: what each way out of the fork open now does (TierPlan.plan_fork).
var _fork_edits: Dictionary = {}
var _fists: Fists
## Rules §8л (task 17): the teacher's tasks and perks in the run; the pools fixed
## at the shelter's door (the active augmentations, the teacher's perks); the
## purchases laid, «Фора» given, the rerolls spent, «Перемена» spent in this rest.
var _teacher: TeacherTasks
## Rules §8м.4: «Шлейф»'s strips (setup).
var _trail: MetaTrail
var _run_pool: Array[StringName] = []
var _run_perks: Array[StringName] = []
var _meta_laid: bool = false
var _head_start: Array[StringName] = []
var _rerolls_used: int = 0
var _swap_used: bool = false
## Rules §8м.5 («Подпитка», §8м-feed): enemies down this run, phantoms not counted.
var _feed_kills: int = 0
## Rules §8н.7-9: the run began before the first return of a new game (the
## shelter empty, the hall on its way); the rooms done and the psychosis as the
## run ended (§8н.8, R-85: the summary's).
var _first_run: bool = false
var _story: StoryDirector
## Rules §8о.4: the Trio's entrance playing (null outside it).
var _boss_intro: BossIntro
var _rooms_done: int = 0
var _psychosis_at_end: float = 0.0
## Task 27 §3 (ShelterTalks): the run's highest psychosis (0..100) and what
## killed the hero (_killer_kind), for the three's lines as he comes back.
var _psychosis_peak: float = 0.0
var _killer_kind: String = ""
## Rules §8с.8: the rooms done on the tiers before this one (the summary's
## «комнат N» counts the whole run's).
var _rooms_before_tier: int = 0


func _init() -> void:
	for part: Node in [_rooms_part, _bosses_part, _f1_part, _doors_part, _rewards_part, _purchases_part, _decrees_part, _talks_part, _events_part]:
		add_child(part, false, INTERNAL_MODE_BACK)


func _ready() -> void:
	add_to_group(GROUP)
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		_tuned(key)
	TierPlan.register()
	Tiers.register()
	# Rules §8ям.4 (task 31): the decrees' knobs; F1's force in the room under way.
	Decree.register()
	Tuning.value_changed.connect(_on_decree_knob)
	ResidentEvents.register()
	# Rules §8ц (task 21, idea 8): the house's memory counts the runs.
	HouseMemory.register()
	if _house == null:
		_house = HouseMemory.new()
		_house.name = "HouseMemory"
		add_child(_house)
	TierRewards.register()
	Upgrades.register()
	MetaPerks.register()
	TeacherTasks.register()
	Events.player_died.connect(_on_player_died)
	Events.enemy_died.connect(_on_enemy_died)
	Events.boss_fell.connect(_on_boss_fell)
	# Rules §8ч.2 (task 21): the core's card at its fall.
	Events.roof_core_fell.connect(func(_info: Dictionary) -> void: Archive.open_card(&"house_core"))
	Events.player_hit.connect(_on_player_hit)
	Events.meta_changed.connect(_on_meta_changed)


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
	_end_decree()


func _physics_process(delta: float) -> void:
	if state == State.FIGHT:
		elapsed += delta
		# §8ям: the decree of the fight.
		if is_instance_valid(_decree) and _decree.is_begun():
			_decree.tick(delta)
		if _drum != null:
			_psychosis_peak = maxf(_psychosis_peak, _drum.psychosis_total())
	_update_drum()
	_talks_part._tick_house_plate(delta)
	_tick_nanorem(delta)


## `enemy_scenes` maps enemy roles to scenes; a role it does not name gets its DEFAULT_SCENES one.
func setup(
	arena: Arena, player: Node3D, waves: WaveDirector,
	enemy_scenes: Dictionary[StringName, PackedScene] = {}
) -> void:
	_arena = arena
	_player = player
	_waves = waves
	_enemy_scenes = DEFAULT_SCENES.duplicate()
	_enemy_scenes.merge(enemy_scenes, true)
	_waves.cleared.connect(_on_room_cleared)
	_waves.enemy_spawned.connect(_on_wave_enemy_spawned)
	# Rules §8в.12: the loop's psychosis brings phantoms with each wave (by it as the wave comes).
	_waves.extras = func(_index: int) -> Array[PackedScene]: return PsychosisLoop.phantoms_now(get_tree()) if is_inside_tree() else ([] as Array[PackedScene])
	# «Рекуператор» (§8б.16): a swing of the fists that touched anyone.
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	if _fists != null and not _fists.swing_resolved.is_connected(_on_swing_resolved):
		_fists.swing_resolved.connect(_on_swing_resolved)
	# Rules §8р.2 (task 21): the house answers the intruder on its boards.
	if _voice == null:
		_voice = HouseVoice.new()
		_voice.name = "HouseVoice"
		add_child(_voice)
	_voice.setup(self, arena, player)
	# Rules §8л.12-13: the teacher's tasks and perks of the run.
	if _teacher == null:
		_teacher = TeacherTasks.new()
		add_child(_teacher)
	_teacher.setup(self, player)
	_teacher.bind_drum(_drum)
	# Rules §8м.4 («Шлейф», game-developer2's): the dash's strip.
	if _trail == null:
		_trail = MetaTrail.new()
		add_child(_trail)
	_trail.setup(player)
	# Rules §8н.8-12 (task 19): the story's ends of a run - the noise, the summary, the scenes.
	if _story == null:
		_story = StoryDirector.new()
		add_child(_story)
		_story.setup(self)


## Gives the run its drum: the director starts it with the run, tells it when
## there is a fight, takes psychosis off in a rest room and rolls loot against
## what it holds. Call before begin(); null takes the drum away.
func bind_drum(controller: DrumController) -> void:
	_drum = controller
	if _teacher != null:
		_teacher.bind_drum(controller)


## Starts a new run in the first room of `start_level` (0: the level of `run/start_level`).
func begin(run_seed: int, start_level: int = 0) -> void:
	_doors_part._cover_start()
	_events_part._drop_resident()
	run = RunState.start(run_seed)
	_notes_dropped = 0
	# Rules §8ц.2: the house's answers to this run, chosen as it begins.
	run.house_answers = HouseMemory.answers(Tiers.count(), Tiers.count() >= 2 and MetaStore.tier_reached() >= 2)
	_house_told = false
	_house_plate_left = 0.0
	_house_plate_seen = false
	if _house != null:
		_house.begin_run()
		_house.tier_now = Tiers.start_tier()
	# Rules §8н.6 (task 19): the props' models and pictures asked of the
	# loader's threads once a run of the game (none headless): the rooms' builds
	# find them in memory (PropPreload).
	PropPreload.start()
	if _voice != null:
		_voice.new_run()
	_start_pick_open = false
	_start_picked = false
	# A new run: the lasting rewards of the one before are gone (rules §8а.9),
	# and its upgrades (§8б.14).
	_rewards_part._clear_reward_modifiers()
	Upgrades.clear()
	_drop_rewards()
	_rewards_part._drop_upgrades()
	_talks_part._drop_allies()
	_fork_edits = {}
	# Rules §8л.1: the purchases off the knobs till the shelter's door (lay_meta);
	# a run without the shelter lays them before its first room.
	MetaPerks.clear()
	_meta_laid = false
	_run_pool.clear()
	_run_perks.clear()
	_head_start.clear()
	_rerolls_used = 0
	_swap_used = false
	_feed_kills = 0
	_first_run = story_on() and not MetaStore.has_returned()
	_rooms_done = 0
	_rooms_before_tier = 0
	_psychosis_at_end = 0.0
	# Rules §8с.6: a run begins on tier 1's numbers (tier 2's on its stairs).
	Tiers.clear_numbers()
	FixerZone.reset()
	if _teacher != null:
		_teacher.reset()
	if _trail != null:
		_trail.reset()
	var level := start_level if start_level > 0 else roundi(_tuned(&"run/start_level"))
	run.level = clampi(level, 1, LevelTable.level_count())
	if is_tier():
		# Task 6: one tier from the first room to the boss; its first rooms on a
		# path of the seed's choosing, till the first fork.
		run.level = 1
		run.tier = TierPlan.build(run_seed)
		var first := RandomNumberGenerator.new()
		first.seed = hash([run_seed, &"path"])
		run.path = TierPlan.PATHS[first.randi_range(0, TierPlan.PATHS.size() - 1)]
		# Rules §8ям.1 (task 31): the tier's decrees with its plan and first path.
		run.tier.lay_decrees(run_seed, run.path)
	elapsed = 0.0
	_killer = ""
	_killer_kind = ""
	_psychosis_peak = 0.0
	_climb_bought.clear()
	# Rules §8в.16г: the guards' whole words once a run.
	Guards.new_run()
	if _drum != null:
		_drum.setup(run.rng(STREAM_DRUM))
	_host_arena = false
	_host = null
	if _f1_part._author_start():
		return
	if run.tier != null and _tuned(&"run/basement") >= 0.5:
		# Rules §8з.3 (task 15): the run begins in the basement.
		_talks_part._start_basement()
		# Task 27 §1, §3: a new game's first start - the intro comic over it first.
		if _first_run and _story != null and StoryDirector.intro_due():
			_story.play_intro.call_deferred()
		return
	lay_meta()
	# Rules §8л.4: with the purchases of §8л no screen «Перед подъёмом».
	if run.tier != null and TierRewards.tuned(&"meta/shop") >= 0.5 and not MetaPerks.is_on():
		# Rules §8а.14а: before the first room, the screen «Перед подъёмом».
		if _waves != null:
			_waves.stop()
		_purchases_part._offer_climb()
		return
	_start_room(true)


# --- the basement (task 15, rules §8з) ---------------------------------------------


func _start_hall() -> void:
	_talks_part._start_hall()


func hall_board() -> HallBoard:
	return _talks_part.hall_board()


## True while the hall's way on is open.
func hall_open() -> bool:
	return state == State.HALL and _arena.get_doors().any(func(door: Door) -> bool: return door.is_open())


func _open_hall() -> void:
	_talks_part._open_hall()


## True while the run is in its basement (rules §8з).
func in_basement() -> bool:
	return state == State.BASEMENT or state == State.INSTALL and _state_before_install == State.BASEMENT


func get_allies() -> Array[BasementAlly]:
	return _talks_part.get_allies()


## The talk in the basement (rules §8и.3); null outside it.
func basement_talk() -> BasementTalk:
	return _talk if _talk != null and is_instance_valid(_talk) else null


func basement_exit() -> BasementExit:
	return _talks_part.basement_exit()


func talking_ally() -> BasementAlly:
	return _talks_part.talking_ally()


func talk_offer(ally: BasementAlly) -> String:
	return _talks_part.talk_offer(ally)


func _on_talk_changed(ally: BasementAlly) -> void:
	talk_changed.emit(ally)


func _on_buy_asked(ally: BasementAlly) -> void:
	_talks_part._on_buy_asked(ally)


func _on_exit_asked() -> void:
	_talks_part._on_exit_asked()


# --- the lasting purchases (rules §8л, task 17) -------------------------------------
# §8л-run

func lay_meta() -> void:
	_purchases_part.lay_meta()


## The active augmentations this run may draw (§8л.10), fixed at the shelter's door.
func run_augment_pool() -> Array[StringName]:
	return _run_pool.duplicate()


## The teacher's perks in this run's pool of upgrades (§8л.12), fixed at the door.
func run_teacher_perks() -> Array[StringName]:
	return _run_perks.duplicate()


## The teacher's tasks and perks of the run (TeacherTasks).
func teacher() -> TeacherTasks:
	return _teacher


## «Шлейф»'s strips of the run (§8м.4).
func trail() -> MetaTrail:
	return _trail


func grant_upgrade(id: StringName) -> void:
	_purchases_part.grant_upgrade(id)


## The upgrades «Фора» gave this run.
func head_start_ids() -> Array[StringName]:
	return _head_start.duplicate()


## «Переброс» (§8л): rerolls of the choice of an upgrade left this run.
func rerolls_left() -> int:
	return maxi(MetaPerks.steps_acting(&"reroll") - _rerolls_used, 0)


func reroll_upgrades() -> bool:
	return _purchases_part.reroll_upgrades()


func is_rest_room() -> bool:
	return _doors_part.is_rest_room()


func swap_open() -> bool:
	return _purchases_part.swap_open()


func swap_choices() -> Array[StringName]:
	return _purchases_part.swap_choices()


func swap_upgrade(id: StringName) -> bool:
	return _purchases_part.swap_upgrade(id)


func reorder_open() -> bool:
	return _purchases_part.reorder_open()


func reorder_chambers(a: int, b: int) -> bool:
	return _purchases_part.reorder_chambers(a, b)


func reorder_done() -> int:
	return _purchases_part.reorder_done()


func scouted_rooms(path: StringName) -> Array[StringName]:
	return _doors_part.scouted_rooms(path)


func scouted_decrees(path: StringName) -> Array[StringName]:
	return _doors_part.scouted_decrees(path)


## The meta changed (a purchase, the reset, F1): the talk's lines say the scrap now.
func _on_meta_changed() -> void:
	if state == State.BASEMENT:
		_talks_part._refresh_offers()


# --- before the climb (rules §8а.14а) -----------------------------------------------

func buy_module() -> bool:
	return _purchases_part.buy_module()


func buy_hp() -> bool:
	return _purchases_part.buy_hp()


func skip_shop() -> bool:
	return _purchases_part.skip_shop()


## Rules §8в.16в: purchases left before the climb this run (`meta/purchases`, each thing once).
func climb_purchases_left() -> int:
	return maxi(maxi(roundi(TierRewards.tuned(&"meta/purchases")), 0) - _climb_bought.size(), 0)


## What this run bought before the climb, in order: &"module", &"hp".
func climb_bought_items() -> Array[StringName]:
	return _climb_bought.duplicate()


func _price(key: StringName) -> int:
	return maxi(roundi(TierRewards.tuned(key)), 0)


## True when the run is the tier of task 6 (`run/structure` 1, rules §8а).
func is_tier() -> bool:
	return roundi(TierPlan.tuned(&"run/structure")) == 1


## True when the rewards of rules §8б hold for this run (task 8): a tier, the
## drum preset of the run «Шаг 3» or «Наган 4А», `run/rewards` 1.
func rewards_on() -> bool:
	if run == null or run.tier == null:
		return false
	var preset := _drum.preset() if _drum != null else DrumPresets.of(Tuning.f(&"drum/preset", DrumController.TUNING[&"drum/preset"]))
	return TierRewards.rewards_on(preset)


## The type of the room in progress in a tier (TierPlan.*; the stairs between
## the tiers Tiers.STAIRWAY); empty on the old levels.
func room_type() -> StringName:
	if run == null or run.tier == null:
		return &""
	if on_stairs():
		return Tiers.STAIRWAY
	return run.tier.type_of(run.room)


## Rules §8с.2: the run is on the stairs between the tiers (room 0 of tier 2).
func on_stairs() -> bool:
	return run != null and run.tier != null and run.room == 0 and run.level >= 2 and _room_info.get("type", &"") == Tiers.STAIRWAY


## Rules §8с.1: the tier the run is on (1, 2); 0 outside a tier (run/structure 0,
## whose level 2 is a level of tier 1).
func tier_number() -> int:
	return run.level if run != null and run.tier != null else 0


## Rules §8с.1 (the lead: one function for the run's last tier, as run/tiers and
## later run/roof move it): the level whose boss ends the run - the last of all.
## §8яг.2 (225a740, f56600d; the author: «прорыв это ПРОХОД ВСЕЙ ИГРЫ»): every
## tier and the roof open from the first run - the Trio's win always leads on
## to tier 2, the Brigade's to the roof, a whole pass in one run (§8ф.8 as was:
## a level opened by its boss gone); a tier's «доступно: ярус N» in the shelter
## by the first arrival there (tier_reached, _start_stairs).
func last_tier() -> int:
	return Tiers.levels()


## Rules §8ф (task 21, idea 6): the run is on the roof's level (its stairs or the roof).
func on_roof() -> bool:
	return run != null and run.tier != null and Tiers.is_roof(run.level)


## Rules §8с.1, §8с.7 (R-51 at the run's last boss only): the boss of the room
## in progress ends the run.
func is_last_boss() -> bool:
	return run != null and run.tier != null and run.level >= last_tier()


## The room in progress, as it was announced by room_started.
func room_info() -> Dictionary:
	return _room_info.duplicate()


## Asks the scene for a new run: with the same seed, or with a fresh one. Task 27,
## §8: through the door's dark when the start is covered - the end screen not
## frozen while the scene reloads, the new one comes up under its own dark.
func request_restart(fresh_seed: bool) -> void:
	var next_seed := 0 if fresh_seed or run == null else run.run_seed
	if DisplayServer.get_name() == "headless" or _tuned(&"room/fade") <= 0.0 or _tuned(&"room/start_cover") < 0.5 or not is_inside_tree():
		restart_requested.emit(next_seed)
		return
	_doors_part._fade_node().through(func() -> void: restart_requested.emit(next_seed), _tuned(&"room/fade"))


## Rules §8яж (A6): where the run's results come from - RunLog.end_stats (main
## gives it); none, no "stats" in the summary.
var stats_source: Callable = Callable()


## What the end screens show; §8яж: "stats", the run's results (RunLog.end_stats).
func summary() -> Dictionary:
	var out := _summary()
	if stats_source.is_valid():
		out["stats"] = stats_source.call()
	return out


func _summary() -> Dictionary:
	return {
		"victory": state == State.VICTORY,
		# Rules §8яг: a victory on the roof is a pass of the whole game (END_PASS).
		"pass": state == State.VICTORY and on_roof(),
		# Rules §8яе.0: the Host's arena (its end screen «ЭФИР ОКОНЧЕН», END_HOST).
		"host": _host_arena,
		"level": run.level,
		"room": run.room,
		"rooms": run.tier.size() if run.tier != null else LevelTable.room_count(),
		"seed": run.run_seed,
		"killer": _killer,
		"time_sec": elapsed,
		"kills": run.kills,
		"scrap": run.scrap,
		"rest_taken": run.rests_taken,
		# Rules §8н.8 (R-85): the rooms done and the psychosis as the run ended
		# (§8с.8: the rooms of every tier of the run).
		"rooms_done": _rooms_done,
		"psychosis": _psychosis_at_end,
		# Rules §8с.8: the tier it ended on (0 outside a tier) and its name («Цеха»).
		"tier": tier_number(),
		"tier_name": Tiers.name_of(tier_number()),
	}


## True when the run has a drum and `drum/enabled` is on.
func has_drum() -> bool:
	return _drum != null and _drum.is_enabled()


func get_pickups() -> Array[ModulePickup]:
	return _purchases_part.get_pickups()


# --- the install screen ----------------------------------------------------------

func offered_module() -> StringName:
	return _purchases_part.offered_module()


## True when a module was installed on this level: the next ones go to scrap.
func is_install_used() -> bool:
	return run != null and run.install_used


func elites_ahead() -> int:
	return _rooms_part.elites_ahead()


func install(chamber: int) -> bool:
	return _purchases_part.install(chamber)


func scrap() -> bool:
	return _purchases_part.scrap()


func leave() -> bool:
	return _purchases_part.leave()


# --- rooms -------------------------------------------------------------------------

func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _start_room(fight: bool) -> void:
	_rooms_part._start_room(fight)


func _warm_enemies() -> void:
	_rooms_part._warm_enemies()


## Plan 26, А7: the kinds warmed in the shelter, one a frame while the hero
## stands there (EnemyWarmup.warm_idle); not headless (the tests' frames as before).
func _warm_in_shelter() -> void:
	if not is_inside_tree() or _player == null or not _player.is_inside_tree() or DisplayServer.get_name() == "headless":
		_cover_waits_warm = false
		return
	if _cover_waits_warm and _rooms_part._warm_scenes().all(func(packed: PackedScene) -> bool: return EnemyWarmup.is_warmed(packed)):
		_cover_waits_warm = false
		return
	if _cover_waits_warm:
		# Task 27, §8: under the start's dark, one kind a frame (its bar breathing
		# between them), the dark held till the last is built.
		await EnemyWarmup.warm_idle(self, _rooms_part._warm_scenes(), _player, func() -> bool: return true, func() -> bool: return in_basement())
		_cover_waits_warm = false
		return
	var body := _player as CharacterBody3D
	EnemyWarmup.warm_idle(self, _rooms_part._warm_scenes(), _player,
		func() -> bool: return body == null or body.velocity.length() < 0.1,
		func() -> bool: return in_basement())


func _make_waves(rows: Array, rules: Array = [], scaled: bool = true) -> Array[WaveDef]:
	return _rooms_part._make_waves(rows, rules, scaled)


func _on_room_cleared() -> void:
	_rooms_part._on_room_cleared()


func _heal(amount: float) -> void:
	_rooms_part._heal(amount)


func _open_doors() -> void:
	_doors_part._open_doors()


func _on_door_entered(kind: StringName) -> void:
	_doors_part._on_door_entered(kind)


## The covered start may lift: the loads done, the shelter's warm-up built.
func _start_ready() -> bool:
	return PropPreload.is_done() and not _cover_waits_warm


## The door's dark of §8ю.4 (null until the first with `room/fade` over 0).
func room_fade() -> RoomFade:
	return _fade


# --- the modules of the tier (rules §8а.10-12) --------------------------------------

func carried_modules() -> Array[StringName]:
	return _purchases_part.carried_modules()


func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	return _purchases_part.tier_module(rng, exclude)


func install_carried(module_id: StringName, chamber: int) -> bool:
	return _purchases_part.install_carried(module_id, chamber)


func scrap_carried() -> bool:
	return _purchases_part.scrap_carried()


func _offer_install(back_to: State) -> void:
	_purchases_part._offer_install(back_to)


func _add_scrap(amount: int) -> void:
	_purchases_part._add_scrap(amount)


# --- the tier (task 6, rules §8а) ------------------------------------------------

func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	return _doors_part.fork_paths(places, avoid)


func _announce_intruder() -> void:
	_doors_part._announce_intruder()


func board_set() -> StringName:
	return _doors_part.board_set()


## Rules §8р.2: the house's reactions (HouseVoice; null before setup).
func house_voice() -> HouseVoice:
	return _voice


func _start_tier_room() -> void:
	_rooms_part._start_tier_room()


# --- the decrees (rules §8ям, task 31) ------------------------------------------

## The decree of the room in progress, null for none.
func decree() -> Decree:
	return _decree if is_instance_valid(_decree) and not _decree.is_queued_for_deletion() else null


func decree_id() -> StringName:
	return _decrees_part.decree_id()


func start_decree(id: StringName) -> Decree:
	return _decrees_part.start_decree(id)


func door_decrees(kind: StringName) -> Array[StringName]:
	return _decrees_part.door_decrees(kind)


func _end_decree() -> void:
	_decrees_part._end_decree()


func decree_released() -> void:
	_decrees_part.decree_released()


func _on_decree_knob(key: StringName, _value: float) -> void:
	_decrees_part._on_decree_knob(key, _value)


func _on_brigade_spawned(enemy: Node3D) -> void:
	_bosses_part._on_brigade_spawned(enemy)


## Rules §8у.13 (task 21): «Стартовый выбор» (the engineer's, tier 3) acts and
## the run's starting chamber is not chosen yet.
func start_pick_due() -> bool:
	return _drum != null and not _start_picked and MetaPerks.steps_acting(START_PICK) > 0


## True while the starting chamber's choice is open (ModuleChoiceScreen).
func is_start_pick() -> bool:
	return _start_pick_open


func _impulse_chamber() -> int:
	return _talks_part._impulse_chamber()


func _brigade_call_in(count: int) -> void:
	_bosses_part._brigade_call_in(count)


func brigade_extras() -> int:
	return _bosses_part.brigade_extras()


func _raise_antenna(at: Vector3, share: float) -> RoofAntenna:
	return _bosses_part._raise_antenna(at, share)


## §8ф.5: the roof's entrance playing now; null outside it.
func roof_intro() -> RoofIntro:
	return _roof_intro if _roof_intro != null and is_instance_valid(_roof_intro) and _roof_intro.is_running() else null


func roof_board() -> LedBoard:
	return _bosses_part.roof_board()


func _roof_call_wave() -> int:
	return _bosses_part._roof_call_wave()


func roof_alive() -> int:
	return _bosses_part.roof_alive()


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return _core if _core != null and is_instance_valid(_core) else null


func _on_core_fell(core: HouseCore) -> void:
	_bosses_part._on_core_fell(core)


## §8х (game-developer2's): the core's fall does not end the run by itself - the
## choice or the scene on the roof does, with finish_roof.
func hold_roof() -> void:
	_roof_held = true


func finish_roof(end: StringName) -> void:
	_bosses_part.finish_roof(end)


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return _roof_end


func roof_spots() -> Dictionary:
	return _bosses_part.roof_spots()


# --- the residents' events (rules §8ш, task 21, idea 10) ---------------------


## The room's resident (null with none).
func resident() -> Resident:
	return _resident if _resident != null and is_instance_valid(_resident) else null


## The resident's talk going on (null outside it).
func resident_talk() -> ResidentTalk:
	return _resident_talk if _resident_talk != null and is_instance_valid(_resident_talk) and _resident_talk.is_running() else null


func _on_resident_talk() -> void:
	_events_part._on_resident_talk()


## The deals of the event: event_offered (the overlay opens the choice).
func _offer_event() -> void:
	event_offered.emit(Strings.of(ResidentEvents.key(_event_id, "NAME", _event_stray)), event_rows())


func event_rows() -> Array[Dictionary]:
	return _events_part.event_rows()


func _augment_chambers_held() -> Array[int]:
	return _events_part._augment_chambers_held()


func choose_event(choice: StringName) -> bool:
	return _events_part.choose_event(choice)


func _start_foreman_fight() -> void:
	_events_part._start_foreman_fight()


func _enter_tier(tier: int, at_boss: bool = false) -> void:
	_rooms_part._enter_tier(tier, at_boss)


func _draw_tier_paths(tier: int) -> void:
	_doors_part._draw_tier_paths(tier)


func _fighting_ordinal() -> int:
	return _rooms_part._fighting_ordinal()


func _workshop_roles(type: StringName, layout: RoomLayout, rng: RandomNumberGenerator, second_half: bool = false) -> Dictionary:
	return _rooms_part._workshop_roles(type, layout, rng, second_half)


func _mix_roles(type: StringName, layout: RoomLayout, ordinal: int, left: int, assigned: Array[StringName], _spot_here: bool, second_half: bool) -> Dictionary:
	return _rooms_part._mix_roles(type, layout, ordinal, left, assigned, _spot_here, second_half)


func _tier_waves(type: StringName, second: bool, rng: RandomNumberGenerator, roles: Dictionary) -> Array:
	return _rooms_part._tier_waves(type, second, rng, roles)


func _late_density() -> float:
	return _rooms_part._late_density()


func _with_workshop_roles(rows: Array, roles: Dictionary) -> Array:
	return _rooms_part._with_workshop_roles(rows, roles)


## Rules §8о.4: the Trio's entrance playing now; null outside it.
func boss_intro() -> BossIntro:
	return _boss_intro if _boss_intro != null and is_instance_valid(_boss_intro) and _boss_intro.is_running() else null


func _drop_reality_note() -> void:
	_talks_part._drop_reality_note()


func _on_note_taken(pickup: NotePickup) -> void:
	_talks_part._on_note_taken(pickup)


func _on_boss_fell(_boss: Node3D) -> void:
	_bosses_part._on_boss_fell(_boss)


func _win_tier() -> void:
	_bosses_part._win_tier()


# --- the rewards of the tier (rules §8а.9) -----------------------------------------

func get_rewards() -> Array[RewardPickup]:
	return _rewards_part.get_rewards()


func _on_reward_taken(pickup: RewardPickup) -> void:
	_rewards_part._on_reward_taken(pickup)


func _give(kind: StringName, value: float) -> void:
	_rewards_part._give(kind, value)


func _drop_rewards() -> void:
	_rewards_part._drop_rewards()


# --- the rewards of rules §8б (task 8) ---------------------------------------------


func tier_scrap(value: float) -> float:
	return _rewards_part.tier_scrap(value)


func get_upgrade_pickups() -> Array[UpgradePickup]:
	return _rewards_part.get_upgrade_pickups()


func offered_upgrades() -> Array[StringName]:
	return _rewards_part.offered_upgrades()


func taken_upgrades() -> Dictionary[StringName, int]:
	return _rewards_part.taken_upgrades()


func taken_text() -> String:
	return _rewards_part.taken_text()


func take_upgrade(id: StringName) -> bool:
	return _rewards_part.take_upgrade(id)


func upgrade_spot(aim: Vector2) -> Vector2:
	return _rewards_part.upgrade_spot(aim)


static func _seen(layout: RoomLayout, point: Vector2) -> bool:
	return RewardsPart._seen(layout, point)


func _on_upgrade_pickup_taken(pickup: UpgradePickup) -> void:
	_rewards_part._on_upgrade_pickup_taken(pickup)


## True when an elite dying now gives an augmentation (§8б.7): fewer taken than aug/per_tier.
func augment_due() -> bool:
	return run != null and run.augments_taken < roundi(Tuning.f(&"aug/per_tier", 2.0))


## Psychosis + `amount` as it is (no psychosis/gain_scale): «Без тормозов».
func _add_psychosis_flat(amount: float) -> void:
	if _drum == null or not _drum.has_method(&"add_psychosis"):
		return
	if _drum.get_method_argument_count(&"add_psychosis") >= 2:
		_drum.call(&"add_psychosis", amount, false)
	else:
		_drum.call(&"add_psychosis", amount)


## «Рекуператор» (§8б.15-16): a swing that touched anyone cuts the drum's
## recharge, never so that it is ready sooner than reward/drum_cooldown_min after the shot.
func _on_swing_resolved(hits: int, _kills: int) -> void:
	if hits <= 0 or run == null or int(run.upgrades.get(Upgrades.RECUPERATOR, 0)) <= 0:
		return
	if _drum != null and _drum.has_method(&"cut_cooldown"):
		_drum.call(&"cut_cooldown", Upgrades.powered(&"upgrade/recuperator"), TierRewards.tuned(&"reward/drum_cooldown_min"))


## «Нанорем» (rules §8ж.5, task 14; the heal for kills of §8б.16 is gone): taken,
## it gives back upgrade/nanorem_rate health a second while the hero's is under
## its threshold of the most (Upgrades.nanorem_threshold: 30 %, taken twice 50 %),
## up to it and no further; upgrade/nanorem_pause after a hit it waits. In any
## room of the run, never for the dead; what it gave goes to run.nanorem_healed.
func _tick_nanorem(delta: float) -> void:
	_nanorem_pause = maxf(_nanorem_pause - delta, 0.0)
	if run == null or _nanorem_pause > 0.0:
		return
	var threshold := Upgrades.nanorem_threshold(int(run.upgrades.get(Upgrades.NANOREM, 0)))
	var health := _player_health()
	if threshold <= 0.0 or health == null or health.is_dead():
		return
	var cap := health.max_hp * threshold
	if health.hp >= cap:
		return
	var before := health.hp
	health.heal(minf(Upgrades.powered(&"upgrade/nanorem_rate") * delta, cap - health.hp))
	run.nanorem_healed += health.hp - before


func _on_player_hit(_hit: HitInfo) -> void:
	_nanorem_pause = Upgrades.tuned(&"upgrade/nanorem_pause")


# --- the drum, elites and loot ---------------------------------------------------

## The drum works while there is somebody to use it on (rules, section 3.2) and
## its keys are read while the player fights.
func _update_drum() -> void:
	if _drum == null or _waves == null:
		return
	var fighting := state == State.FIGHT
	# §8ш.7: the foreman's duel on fists - the drum off while it lasts.
	if _foreman_fight:
		fighting = false
	# Rules §8яе (the critic): in the studio the Host holds the room, not the fight -
	# between the waves (the news) no live enemy for the drum.
	var standing := 1 if _host_arena and host() != null and not host().is_fallen() else 0
	_drum.combat_active = fighting and _waves.alive_count() - standing > 0
	_drum.input_enabled = fighting and _player_acts()


func _player_acts() -> bool:
	if not is_instance_valid(_player):
		return false
	var health := _player_health()
	if health != null and health.is_dead():
		return false
	var control: Variant = _player.get(&"control_enabled")
	if control is bool and not control:
		return false
	return not (_player.has_method(&"is_stunned") and _player.call(&"is_stunned"))


func _player_health() -> Health:
	if not is_instance_valid(_player):
		return null
	return _player.get_node_or_null(^"Health") as Health


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	# §8ф.4: the ones the core's fall drops are no kills of the hero's.
	if hit != null and hit.tag == HouseCore.FALL_TAG:
		return
	# Rules §8ч.2 (task 21): its role's card at its first switching off.
	Archive.open_for(enemy)
	_feed(enemy)
	if state != State.FIGHT or run == null:
		return
	run.kills += 1
	if rewards_on() and is_instance_valid(enemy) and enemy.get(&"is_elite") is bool and enemy.get(&"is_elite"):
		# Rules §8б.7, §8б.10: the first elites of the tier give an augmentation,
		# the ones after them an upgrade when the room is cleared.
		if augment_due():
			_elite_drop(enemy, hit)
		else:
			_bonus_upgrades += 1
		return
	_purchases_part._roll_loot(enemy, hit)


## «Подпитка» (rules §8м.5, f8c3991, §8м-feed): every enemy down in the run counts, by
## whatever - fists, drum, hazard, a kamikaze's blast; the boss is one, the
## warden's creeps count; a phantom of psychosis is not a resident and does not.
## Every MetaPerks.feed_every()-th heals MetaPerks.feed_heal() (no higher than
## the most), with the flash of healing (Events.player_healed).
func _feed(enemy: Node3D) -> void:
	if run == null or state == State.BASEMENT or state == State.IDLE:
		return
	if not is_instance_valid(enemy) or Phantom.is_phantom(enemy):
		return
	_feed_kills += 1
	var every := MetaPerks.feed_every()
	if every <= 0 or _feed_kills % every != 0:
		return
	var health := _player_health()
	if health == null or health.is_dead():
		return
	var before := health.hp
	_heal(MetaPerks.feed_heal())
	run.feed_healed += health.hp - before


## The enemies down this run that «Подпитка» counts (§8м.5).
func feed_kills() -> int:
	return _feed_kills


## «Броня» full (rules §8м.2): as the hero leaves the shelter and as every room starts.
func _refill_armor() -> void:
	if is_instance_valid(_player) and _player.has_method(&"refill_armor"):
		_player.call(&"refill_armor")


func _elite_drop(enemy: Node3D, hit: HitInfo) -> void:
	_rewards_part._elite_drop(enemy, hit)


func trophy_pickup() -> AugmentPickup:
	return _bosses_part.trophy_pickup()


func get_augment_pickups() -> Array[AugmentPickup]:
	return _rewards_part.get_augment_pickups()


func offered_augments() -> Array[StringName]:
	return _rewards_part.offered_augments()


func augment_chambers(id: StringName) -> Array[int]:
	return _rewards_part.augment_chambers(id)


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func is_augment_exchange() -> bool:
	return state == State.CHOOSE and _augment_swap and not _augment_offer.is_empty()


func take_augment(id: StringName, chamber: int) -> bool:
	return _rewards_part.take_augment(id, chamber)


func scrap_augments() -> bool:
	return _rewards_part.scrap_augments()


func leave_augments() -> bool:
	return _rewards_part.leave_augments()


func _on_augment_pickup_taken(pickup: AugmentPickup) -> void:
	_rewards_part._on_augment_pickup_taken(pickup)


func _drop_point(at: Vector3, hit: HitInfo) -> Vector3:
	return _purchases_part._drop_point(at, hit)


func _on_picked(pickup: ModulePickup) -> void:
	_purchases_part._on_picked(pickup)


func _drop_pickups() -> void:
	_purchases_part._drop_pickups()


# --- the endings -------------------------------------------------------------------

## Rules §8н.3: a run goes on - out of the shelter, not ended (a death, a
## victory, quit_run()). The pause asks before leaving it for the menu; from the
## shelter it leaves at once.
func is_mid_run() -> bool:
	if run == null or in_basement():
		return false
	return not [State.IDLE, State.DEAD, State.VICTORY, State.BASEMENT].has(state)


## Rules §8н.3: the pause's «Выйти в меню» mid-run - the run counts as a death:
## its modules, upgrades and psychosis go with it (the lasting rewards and the
## purchases' knobs off now; the next run begins clean), its scrap stays (banked
## as it came, MetaStore); no noise of death, no summary, no end screen; the
## playtest record's outcome "quit". The caller changes the scene right after.
## False when no run goes on (is_mid_run()).
func quit_run() -> bool:
	if not is_mid_run():
		return false
	_killer = ""
	if _waves != null:
		_waves.stop()
	_close_run(false)
	_set_state(State.DEAD)
	run_quit.emit(summary())
	_rewards_part._clear_reward_modifiers()
	Upgrades.clear()
	MetaPerks.clear()
	return true


## The run ends (a death, a victory, the menu): the rooms done (R-85: a death in
## room 3 - 2), the psychosis now, and a return to the shelter counted (§8н.9).
## Rules §8ы.5: the run's mark kept - `rooms` cleared, its scrap, the house's count.
func _mark_run(rooms: int) -> void:
	if run == null:
		return
	MetaStore.set_run_in_progress({
		"rooms": rooms,
		"scrap": run.scrap,
		"house": _house.counting.duplicate(true) if _house != null else {},
	})


## Rules §8ы.5: the game started with a run's mark (it crashed or was shut mid-
## run) - the run counted as left for the menu (§8н.3): its scrap stays (banked
## as it came), no summary, story/returns +1, the last run's note, the house's
## window its count. The mark goes first (a crash in here never counts it twice).
## True when there was one.
static func recover_crashed_run() -> bool:
	var info := MetaStore.run_in_progress()
	if info.is_empty():
		return false
	MetaStore.clear_run_in_progress()
	MetaStore.add_story_return()
	MetaStore.note_run_end("death", int(info.get("rooms", 0)), int(info.get("scrap", 0)))
	var house: Variant = info.get("house", {})
	if HouseMemory.enabled() and house is Dictionary and not (house as Dictionary).is_empty():
		HouseMemory.keep_run(house as Dictionary)
	push_warning("RunDirector: the last run was cut short (run/in_progress) - counted as left for the menu")
	return true


func _close_run(victory: bool) -> void:
	# Rules §8ям: the room's decree ends with the run.
	_end_decree()
	# Rules §8ы.5: the run ends - its mark gone.
	MetaStore.clear_run_in_progress()
	# Rules §8ц.1: the run's counters kept in the house's window; the Brigade's
	# formation if the run ends in its fight.
	if _house != null:
		_house.end_run()
	for brigade in get_tree().get_nodes_in_group(Brigade.GROUP):
		if is_instance_valid(brigade) and (brigade as Brigade).is_active():
			_keep_brigade(brigade)
	_rooms_done = _rooms_before_tier + maxi(run.room - (0 if victory or state != State.FIGHT else 1), 0)
	_psychosis_at_end = _drum.psychosis_total() if _drum != null else 0.0
	_psychosis_peak = maxf(_psychosis_peak, _psychosis_at_end)
	MetaStore.add_story_return()
	# Rules §8о.2 (the critic's review): what the run was, for the lines that must
	# be true; task 27 §3: how it ended, for the three's lines (ShelterTalks).
	MetaStore.note_run_end("victory" if victory else "death", _rooms_done, run.scrap, {
		"killer": "" if victory else _killer_kind, "reach": _reach(), "psy": ShelterTalks.psy_of(_psychosis_peak),
		"place": "%d:%d" % [tier_number(), run.room],
	})


## Task 27 §3: how far the run went - tier 2 and on "t2", the Trio's room "trio",
## the rest of tier 1 "t1"; "" outside the tiers.
func _reach() -> String:
	var tier := tier_number()
	if tier >= 2:
		return "t2"
	if tier == 1:
		return "trio" if room_type() == TierPlan.BOSS else "t1"
	return ""


## Rules §8н.8-12: the story's ends of a run (StoryDirector).
func story() -> StoryDirector:
	return _story


## Rules §8н.9: the story of a new game is on (story/intro 1).
func story_on() -> bool:
	return _tuned(&"story/intro") >= 0.5


## Rules §8н.9: the three are in the shelter - after the first return (R-88: or a
## save with progress from before), always with the story off.
func three_in_shelter() -> bool:
	return not story_on() or MetaStore.has_returned()


## Rules §8н.7: this run goes through the hall - a new game's first run, or every
## run with story/hall_always 1.
func hall_due() -> bool:
	return story_on() and (_first_run or _tuned(&"story/hall_always") >= 0.5)


func _on_player_died(hit: HitInfo) -> void:
	if state == State.DEAD or state == State.VICTORY or run == null:
		return
	_killer = _killer_name(hit)
	_killer_kind = _kind_of_killer(hit)
	_waves.stop()
	_close_run(false)
	_set_state(State.DEAD)
	run_ended.emit(summary())


## Task 27 §3 (ShelterTalks): what killed the hero - "fall" (a pit), "breakdown"
## (the drum's glitch), "brigade" (tier 2's boss: its chain or one of its men;
## the author through the lead), "works" (any other enemy of tier 2 and on, the
## lead: one condition till the author asks for each), "trio" (the boss of tier
## 1), else the enemy's role (creep, brute, shooter...); "" with nobody to blame.
func _kind_of_killer(hit: HitInfo) -> String:
	if hit.tag == Player.FALL_TAG:
		return "fall"
	if hit.kind == HitInfo.KIND_GLITCH:
		return "breakdown"
	if is_instance_valid(hit.source) and (hit.source is Brigade or hit.source is BrigadeWorker or hit.source is BrigadeChain):
		return "brigade"
	if not is_instance_valid(hit.source) or hit.source is not Enemy:
		return ""
	if tier_number() >= 2:
		return "works"
	if hit.source is Boss:
		return "trio"
	return String((hit.source as Enemy).role)


## The name of whoever landed the hit; the kind of the hit when nobody is to blame.
func _killer_name(hit: HitInfo) -> String:
	if is_instance_valid(hit.source):
		var shown: Variant = hit.source.get(&"display_name")
		if shown is String and not (shown as String).is_empty():
			return shown
	return String(hit.kind)


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	# The player acts in a room, fought or cleared; every screen takes control away.
	if is_instance_valid(_player) and &"control_enabled" in _player:
		var health := _player_health()
		var alive := health == null or not health.is_dead()
		# Rules §8з.3: the hero walks in the basement too; §8н.7, in the hall.
		_player.set(&"control_enabled", alive and (state == State.FIGHT or state == State.CLEARED or state == State.BASEMENT or state == State.HALL))
	# Rules §8к.7 (R-84): calm in the shelter - no fight there; as before in a room.
	if is_instance_valid(_player) and &"calm" in _player:
		_player.set(&"calm", in_basement() or state == State.HALL)
	_update_drum()
	state_changed.emit(state)
