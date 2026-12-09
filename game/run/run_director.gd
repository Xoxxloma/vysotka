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
## Task 27, §8: a covered start lifts over this, and holds at most that long.
const START_COVER_LIFT := 0.4
const START_COVER_MAX_SEC := 6.0
const PICKUP_SCENE := preload("res://pickups/module_pickup.tscn")
## The two things before the climb (rules §8а.14а), by the knob of their price.
const CLIMB_MODULE := &"module"
const CLIMB_HP := &"hp"
const CLIMB_THINGS: Dictionary[StringName, StringName] = {&"meta/module_price": CLIMB_MODULE, &"meta/hp_price": CLIMB_HP}
## Rules §8з (task 15): the basement's room_info type.
const BASEMENT := &"basement"
## Rules §8н.7 (task 19): the hall's room type (room_info()).
const HALL := &"hall_intro"
## Rules §8и.5 (R-83): the line of a purchase on the talk's panel - the
## engineer's module, the doctor's health («E — купить модуль · 60 лома»;
## spent, short, no more purchases).
const OFFER_MODULE := &"RUN_OFFER_MODULE"
const OFFER_HP := &"RUN_OFFER_HP"
const OFFER_BUY := &"RUN_OFFER_BUY"
const OFFER_SPENT := &"RUN_OFFER_SPENT"
const OFFER_SHORT := &"RUN_OFFER_SHORT"
const OFFER_NO_MORE := &"RUN_OFFER_NO_MORE"
## Rules §8л.5: the talk's line with the purchases of §8л: «улучшения · лом N».
const OFFER_META := &"RUN_OFFER_META"
## Rules §8а.9: a thing of a choice stands this far ahead of the hero, the
## things of one choice this far apart.
const REWARD_AHEAD := 2.2
const REWARD_APART := 2.8
const CAPTION_REWARD := &"RUN_CAPTION_REWARD"
const CAPTION_SCRAP := &"RUN_CAPTION_SCRAP"
## Rules §8в.12 (3ab9ddb): the scrap of a room cleared at psychosis 40+ / 70+ in
## the loop says its multiplier: «ЛОМ ×2: +20», «ЛОМ ×1,5: +8».
const CAPTION_SCRAP_SCALED := &"RUN_CAPTION_SCRAP_SCALED"
## Rules §8а.10: the modules an elite of the tier drops - those of §3а and the
## heart burst; the ram, the uppercut, the stimulant, the rage and the rewind not yet.
const TIER_MODULES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst"]
const CAPTION_CARRIED := &"RUN_CAPTION_CARRIED"
## Streams of RunState.rng(): spawn points and loot are drawn per room, the drum
## has one generator for the whole run.
const STREAM_SPAWNS := 2
const STREAM_LOOT := 3
const STREAM_TIER := 4
## The boss's own choices of her personalities (Boss.seed_with, game-developer2).
const STREAM_BOSS := 5
const STREAM_DRUM := 10
## Task 8: the choices of the upgrades of a room, one stream each (the first at
## this, the second at this + 1...).
const STREAM_UPGRADE := 20
## Rules §8б.8: the draws of the augmentations' choices.
const STREAM_AUGMENT := 30
## Rules §8л: «Фора»'s draws, «Переброс»'s, «Перемена»'s (+ the room).
const STREAM_HEAD_START := 40
const STREAM_REROLL := 50
const STREAM_SWAP := 60
const CAPTION_HEAD_START := &"RUN_CAPTION_HEAD_START"
## The director is in this group: the pause menu asks it what the run has taken (§8б.22).
const GROUP := &"run_director"
const CAPTION_UPGRADE := &"RUN_CAPTION_UPGRADE"
## Two upgrades of one room (R-42) stand this far apart, m.
const UPGRADE_APART := 3.2
## Where an upgrade is looked for (upgrade_spot): this far around the centre, on
## a grid of this step, with this much free floor south of it (the camera's side), m.
const UPGRADE_SEARCH := 8.0
const UPGRADE_STEP := 0.5
const UPGRADE_SEEN := 2.5
## Free floor around the upgrade itself: an agent of the nav (RoomNav.agent_radius), m.
const UPGRADE_CLEAR := 0.45
## Task 6: the boss of the tier (game-developer2); while it is not there, the
## last room is an elite brute with its retinue.
const BOSS := &"boss"
const BOSS_SCENE_PATH := "res://enemies/boss.tscn"
const LABEL_BOSS := &"RUN_LABEL_BOSS"
## Rules §8с.1: the sign over the door to tier 2's boss (its stand-in, till the
## Brigade, §8у).
const TIER2_BOSS_SIGN := &"ROUTE_T2_BOSS"
## Rules §8с.1, §8с.12: the stand-in's brigadier, an elite brute, comes with
## the horde's third wave (index 2); the room is won when all are down.
const BRIGADIER_WAVE := 2
## Rules §8у.13: the engineer's «Стартовый выбор» and the module it stands for.
const START_PICK := &"start_pick"
const IMPULSE := &"wave"
## Rules §8с.1: «ЯРУС ПРОЙДЕН» as the run goes on past a tier's boss.
const CAPTION_TIER_DONE := &"END_VICTORY"
## Rules §8с.12: a thing lies this far off a belt or a press's plate at least.
const MACHINE_CLEAR := 0.5
## Rules §8ц.4: the house's summary stands this long (§8ц.8: a run with no
## shelter, over its room 1; at the shelter's door, while he stands there).
const HOUSE_SUMMARY_SEC := 6.0
## §8ш.2: the resident stands on free floor this wide round him.
const RESIDENT_CLEAR := 1.0
## §8ш.7: the stray thing's line after its leak.
const STRAY_AFTER_SEC := 0.5
## Rules §8а.11: E on a module before the room is cleared.
const CAPTION_AFTER_FIGHT := &"RUN_CAPTION_AFTER_FIGHT"
## Rules §8б.7 (e054673): E by a container while the room still fights.
const CAPTION_AUGMENT_AFTER_FIGHT := &"RUN_CAPTION_AUGMENT_AFTER_FIGHT"
const CAPTION_AUGMENT := &"RUN_CAPTION_AUGMENT"
const CAPTION_AUGMENT_SCRAP := &"RUN_CAPTION_AUGMENT_SCRAP"
## Rules §8щ: a trophy put in; the door out with the trophy still lying (once).
const CAPTION_TROPHY := &"RUN_CAPTION_TROPHY"
const CAPTION_TROPHY_LEFT := &"RUN_CAPTION_TROPHY_LEFT"
## The one place where the defaults of these Tuning keys live.
## Rules §8ч.1 (task 21): the notes a run leaves at most; a note this far in from
## its wall, its floor free this wide round it.
const NOTES_MAX := 2
const NOTE_FROM_WALL := 0.9
const NOTE_CLEAR := 0.5
## Rules §8ч.6: a note this far in from the door out (2-3 m); the stray thing's
## this far from the thing.
const NOTE_FROM_DOOR := 2.5
const NOTE_BY_THING := 0.8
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
const CAPTION_REST := &"RUN_CAPTION_REST"
## §8с.13: the rest's caption with the health healed, with both, with nothing.
const CAPTION_REST_HEAL := &"RUN_CAPTION_REST_HEAL"
const CAPTION_REST_BOTH := &"RUN_CAPTION_REST_BOTH"
const CAPTION_REST_PLAIN := &"RUN_CAPTION_REST_PLAIN"
## The name of the module that went to scrap because the install of the level is spent.
const CAPTION_LIMIT := &"RUN_CAPTION_LIMIT"
const CAPTION_KIND := &"info"
const ACTION_INSTALL := &"install"
const ACTION_SCRAP := &"scrap"
const ACTION_LEAVE := &"leave"
const ACTION_LIMIT := &"limit"
## A module of an enemy that fell down the shaft lies this far in front of its edge.
const RIM_GAP := 0.9

var state: State = State.IDLE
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
		_on_host_spawned(enemy as Host)


# --- the Host's arena (rules §8яе, the author's plan 26, step 11) -----------------

## The run is the Host's arena alone (run/start_at_host).
var _host_arena: bool = false
var _host: Host


## Rules §8яе.0: «Студия» alone (run/start_at_host 1, F1 «Арена Ведущего») - no
## tier and no shelter; the hero as he came (his drum, chambers, upgrades, F1's
## preset). The Host is its one wave (he stands at the studio's spawn, his stage);
## he calls his copies (_host_call_copies); his fall ends the arena (_on_host_fell).
## A new run - the studio again, as run/start_at_boss is the Trio's room again.
func _start_host() -> void:
	_host_arena = true
	_refill_armor()
	for zone in get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	var layout := RoomTemplates.make(StudioRoom.ID, false, run.assembly_picks, hash([run.run_seed, &"studio"]))
	_arena.build(layout)
	if _player.has_method(&"teleport"):
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	for role: StringName in [Host.ROLE, HostCopy.ROLE]:
		if not _enemy_scenes.has(role):
			_enemy_scenes[role] = load(Host.SCENE if role == Host.ROLE else HostCopy.SCENE) as PackedScene
	var wave := WaveDef.new().add(_enemy_scenes[Host.ROLE], 1, 0, false)
	wave.from_world = false
	_room_info = {
		"level": run.level, "room": 1, "rooms": 1, "levels": run.level, "fight": true, "kind": LevelTable.FIGHT,
		"choice": false, "layout": layout.id, "waves": 1, "type": Host.ROLE, "path": run.path, "place_path": run.path,
		"template": StudioRoom.ID, "mirrored": false, "tier_room": 1, "tier_rooms": 1, "second_half": false, "next_type": &"",
	}
	_loot_rng = run.rng(STREAM_LOOT)
	_set_state(State.FIGHT)
	room_started.emit(_room_info.duplicate())
	_waves.start([wave] as Array[WaveDef], _arena, _player, run.rng(STREAM_SPAWNS))
	_update_drum()


## The Host on his stage (the wave director stood him at the studio's spawn).
func _on_host_spawned(host: Host) -> void:
	_host = host
	host.global_position = _arena.to_global(Vector3(StudioRoom.HOST.x, 0.0, StudioRoom.HOST.y))
	host.face(Vector3.BACK)
	host.call_copies = _host_call_copies
	if not host.fell.is_connected(_on_host_fell):
		host.fell.connect(_on_host_fell)
	# §8яе.5: his three broadcast antennas - his, not the room's count.
	var scene := load(HostAntenna.SCENE_HOST) as PackedScene
	var parent: Node = _waves.spawn_parent if _waves.spawn_parent != null else _waves
	for spot in StudioRoom.ANTENNAS:
		var antenna := scene.instantiate() as HostAntenna if scene != null else null
		if antenna == null:
			continue
		var at := _arena.to_global(Vector3(spot.x, 0.0, spot.y))
		antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		antenna.setup(_player, _arena.nav)
		parent.add_child(antenna)
		host.add_antenna(antenna)


## Rules §8яе.2-3: copies of `strengths` sent in off the stage's ends, in the room's count.
func _host_call_copies(strengths: Array[float]) -> Array:
	var out: Array = []
	var scene: PackedScene = _enemy_scenes.get(HostCopy.ROLE)
	if scene == null or state != State.FIGHT:
		return out
	var parent: Node = _waves.spawn_parent if _waves.spawn_parent != null else _waves
	for index in strengths.size():
		var copy := scene.instantiate() as HostCopy
		copy.strength = strengths[index]
		var spot := StudioRoom.COPY_SPOTS[index % StudioRoom.COPY_SPOTS.size()]
		var at := _arena.to_global(Vector3(spot.x, 0.0, spot.y))
		copy.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		copy.setup(_player, _arena.nav)
		parent.add_child(copy)
		_waves.adopt(copy)
		out.append(copy)
	return out


## The Host's arena now (§8яе); the Host (null outside it or before he stands).
func in_host_arena() -> bool:
	return _host_arena


func host() -> Host:
	return _host if is_instance_valid(_host) else null


## §8яе.2: four copies down, the Host falls - the arena won, «ЭФИР ОКОНЧЕН»; no
## tier opened, no pass, no breakthrough counted.
func _on_host_fell(_fallen: Host) -> void:
	if state != State.FIGHT or not _host_arena:
		return
	# His copies are down already; the wave director's stop would free him too (his figure stays).
	_close_run(true)
	_set_state(State.VICTORY)
	run_ended.emit(summary())


## Rules §8ц (task 21, idea 8): the house's memory (its count of the run).
var _house: HouseMemory
var _house_told: bool = false
## §8ц.8: the plate on now, its time left over room 1, shown at the shelter's door this run.
var _house_plate_on: bool = false
var _house_plate_low: bool = false
var _house_plate_left: float = 0.0
var _house_plate_seen: bool = false


## Rules §8ц.4: the house's answers told - the amber summary over the room for
## HOUSE_SUMMARY_SEC, the same lines first on the room's boards. None, nothing.
func _tell_house() -> void:
	_house_told = true
	var lines := house_lines()
	if lines.is_empty():
		return
	# §8ц.8: on its plate - at the shelter's door; with no shelter, over room 1.
	if not _house_plate_seen:
		_house_plate_left = HOUSE_SUMMARY_SEC
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if _arena.is_ancestor_of(board) and board is LedBoard:
			var queue: Array[String] = (board as LedBoard).queue
			for index in range(lines.size() - 1, -1, -1):
				queue.push_front(lines[index])


## §8ц.2: the Trio's head the house remembers this run (her persona; &"" none).
func house_trio() -> StringName:
	if run == null:
		return &""
	for answer in run.house_answers:
		if answer["kind"] == HouseMemory.TRIO:
			return StringName(answer["head"])
	return &""


## §8ц.2: the Brigade's formation the house remembers this run (BREAK none).
func house_brigade() -> Brigade.Form:
	if run == null:
		return Brigade.Form.BREAK
	for answer in run.house_answers:
		if answer["kind"] == HouseMemory.BRIGADE:
			return Brigade.form_of(String(answer["form"]))
	return Brigade.Form.BREAK


## §8ц.1: the formation that hurt the hero most in the Brigade's fight, the
## house's flag (as it falls, or as the run ends in its fight).
func _keep_brigade(brigade: Node) -> void:
	if not HouseMemory.enabled() or not is_instance_valid(brigade) or brigade is not Brigade:
		return
	var worst := (brigade as Brigade).worst_form()
	if worst != "":
		HouseMemory.keep_brigade(worst)


## §8ц.3: the module the house guards against this run (&"" none).
func house_guard() -> StringName:
	if run == null:
		return &""
	for answer in run.house_answers:
		if answer["kind"] == HouseMemory.GUARD:
			return StringName(answer["module"])
	return &""


## §8ц.4: the summary's lines of the run's answers.
func house_lines() -> Array[String]:
	var out: Array[String] = []
	if run == null:
		return out
	for answer in run.house_answers:
		out.append(Strings.of(StringName(answer["line"])))
	return out


## §8ц.5: the run's answers for the record: [kind:what].
func house_answers() -> Array[String]:
	var out: Array[String] = []
	if run == null:
		return out
	for answer in run.house_answers:
		var what: Variant = answer.get("path", answer.get("module", answer.get("head", answer.get("form", ""))))
		out.append("%s:%s" % [answer["kind"], what])
	return out


## §8ц.8: the plate shown as the hero stands at the shelter's door (its
## «E — выйти» lit), or over room 1 with no shelter - HOUSE_SUMMARY_SEC.
## §8ц.8 (the critic's re-check): once lit it holds HOUSE_SUMMARY_SEC whatever
## happens - through the way out's dark and over room 1; in the shelter below the
## middle of the screen (at the top it lay on the door and its hint).
func _tick_house_plate(delta: float) -> void:
	if state == State.BASEMENT:
		var talk := basement_talk()
		if talk != null and talk.is_exit_hinted() and not house_lines().is_empty():
			_house_plate_seen = true
			_house_plate_left = HOUSE_SUMMARY_SEC
	var want := _house_plate_left > 0.0
	_house_plate_left = maxf(_house_plate_left - delta, 0.0)
	var lines: Array[String] = house_lines() if want else ([] as Array[String])
	var on := not lines.is_empty()
	var low := state == State.BASEMENT
	if on != _house_plate_on or (on and low != _house_plate_low):
		_house_plate_on = on
		_house_plate_low = low
		house_plate.emit(lines, low)


func house_plate_on() -> bool:
	return _house_plate_on


## §8ц.7-8: the path the house answered on this tier (&"" none, or shut already).
func _house_path_due() -> StringName:
	if run == null or run.tier == null or run.house_closed.has(run.level):
		return &""
	for answer in run.house_answers:
		if answer["kind"] == HouseMemory.PATH and int(answer["tier"]) == run.level:
			return StringName(answer["path"])
	return &""


## §8ц.7-8: the tier's first fork answers the favourite path, once a tier: with
## three doors its door is locked («ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ»); with two both
## went to the other paths (fork_paths); not offered at all, the same - and the
## room's boards say «… ЗАКРЫТА НА ПРОФИЛАКТИКУ» each time: the choice stays, the
## answer seen.
func _close_favourite(doors: Array[Door], kinds: Array[StringName]) -> void:
	var path := _house_path_due()
	if path == &"":
		return
	run.house_closed[run.level] = true
	var index := kinds.find(path)
	if index >= 0 and index < doors.size():
		doors[index].lock(path, HouseMemory.closed_sign(path, run.level))
	var line := Strings.of(HouseMemory.path_line(path, run.level))
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if _arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(line)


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
	_tick_house_plate(delta)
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
	_cover_start()
	_drop_resident()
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
	_clear_reward_modifiers()
	Upgrades.clear()
	_drop_rewards()
	_drop_upgrades()
	_drop_allies()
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
	if run.tier != null and TierPlan.tuned(&"run/start_at_host") >= 0.5:
		# Rules §8яе.0 (plan 26, step 11): the Host's arena alone; every new run there again.
		lay_meta()
		_start_host()
		return
	if run.tier != null and Tiers.start_tier() >= 2:
		# Rules §8с.1 (run/start_tier 2, the author's and the tests'): the run begins
		# on the stairs before tier 2's room 1 - with run/start_at_boss in its boss's room.
		lay_meta()
		_enter_tier(Tiers.start_tier(), TierPlan.tuned(&"run/start_at_boss") >= 0.5)
		return
	if run.tier != null and TierPlan.tuned(&"run/start_at_boss") >= 0.5:
		# The author's level of the boss alone: the run starts in her room, as the
		# tier's last; no screen before the climb. Every new run starts there again.
		run.room = _boss_room()
		lay_meta()
		_start_room(true)
		return
	if run.tier != null and _tuned(&"run/basement") >= 0.5:
		# Rules §8з.3 (task 15): the run begins in the basement.
		_start_basement()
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
		_offer_climb()
		return
	_start_room(true)


## The screen before the climb (again, after a purchase that left one, §8в.16в).
func _offer_climb() -> void:
	_set_state(State.PREPARE)
	get_tree().paused = true
	before_climb_offered.emit(MetaStore.scrap(), _price(&"meta/module_price"), _price(&"meta/hp_price"))


# --- the basement (task 15, rules §8з) ---------------------------------------------

## The basement: no fight, no waves; the hero at its spawn, its one door to the
## tier's first room - shut, E at it leads up (§8к.5, task 16: BasementExit); the
## three in it (§8и), the purchases before the climb (§8в.16в) in a talk to the
## engineer (the module) and the doctor (the health). Not a room of the tier: no
## room_started, no record of the run's log.
func _start_basement() -> void:
	if _waves != null:
		_waves.stop()
	get_tree().paused = false
	run.room = 0
	_arena.build(RoomTemplates.make(RoomTemplates.BASEMENT))
	# Plan 26, А7: the enemies' kinds warmed here while the hero stands, not in
	# the first fight room's build; task 27, §8: under a covered start, one a frame in the dark.
	_cover_waits_warm = _fade != null and _fade.is_covering()
	_warm_in_shelter.call_deferred()
	if _player.has_method(&"teleport"):
		# Rules §8н.8 (task 20; the author, 82c55c8): with the story he comes to in
		# the doctor's chair - every return and the first start; before it as before.
		if story_on() and _player.has_method(&"sit"):
			_player.call(&"teleport", _arena.to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y)))
			_player.call(&"sit", _arena.to_global(Vector3(Basement.HERO_SEAT.x, 0.0, Basement.HERO_SEAT.y)))
		else:
			_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	_room_info = {
		"type": BASEMENT, "room": 0, "level": run.level, "tier_room": 0,
		"tier_rooms": run.tier.size(), "template": RoomTemplates.BASEMENT, "mirrored": false,
		"path": run.path, "fight": false, "waves": 0,
	}
	_set_state(State.BASEMENT)
	for door in _arena.get_doors():
		# §8к.5: the way up, shut - no walk into it takes the hero; E does
		# (BasementTalk). Over it nothing (§8з.1), not even the door's sign.
		door.kind = Door.KIND_NEXT
		door.close()
	_place_allies()
	_update_drum()


## Rules §8н.7 (task 19): the hall - a new game's first run between the shelter
## and room 1 (story/hall_always 1: every run). No fight, no waves; the camera
## and the interface as in the shelter, «Холл»; its board over the way on runs
## the goal line (HallBoard); the way on, a door as a fight room's, opens once
## the line has passed once - at once when it was read in a run before.
func _start_hall() -> void:
	if _waves != null:
		_waves.stop()
	get_tree().paused = false
	run.room = 0
	_arena.build(RoomTemplates.make(RoomTemplates.LOBBY))
	if _player.has_method(&"teleport"):
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	_room_info = {
		"type": HALL, "room": 0, "level": run.level, "tier_room": 0,
		"tier_rooms": run.tier.size() if run.tier != null else 0, "template": RoomTemplates.LOBBY,
		"mirrored": false, "path": run.path, "fight": false, "waves": 0,
	}
	_set_state(State.HALL)
	for door in _arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if not door.entered.is_connected(_on_door_entered):
			door.entered.connect(_on_door_entered)
	var board := hall_board()
	if board == null or not _first_run:
		_open_hall()
	else:
		board.goal_passed.connect(_open_hall, CONNECT_ONE_SHOT)
	_update_drum()


## Rules §8н.7, 15б: the hall's board (HallBoard); null outside the hall.
func hall_board() -> HallBoard:
	if state != State.HALL or _arena == null:
		return null
	for node in _arena.find_children("HallBoard", "", true, false):
		if node is HallBoard and not node.is_queued_for_deletion():
			return node as HallBoard
	return null


## True while the hall's way on is open.
func hall_open() -> bool:
	return state == State.HALL and _arena.get_doors().any(func(door: Door) -> bool: return door.is_open())


func _open_hall() -> void:
	if state != State.HALL:
		return
	for door in _arena.get_doors():
		door.open(Door.KIND_NEXT, Strings.of(LABEL_NEXT))


## True while the run is in its basement (rules §8з).
func in_basement() -> bool:
	return state == State.BASEMENT or state == State.INSTALL and _state_before_install == State.BASEMENT


## The three in the basement (rules §8и): the teacher, the engineer, the doctor.
func get_allies() -> Array[BasementAlly]:
	var out: Array[BasementAlly] = []
	for ally in _allies:
		if is_instance_valid(ally):
			out.append(ally)
	return out


## The talk in the basement (rules §8и.3); null outside it.
func basement_talk() -> BasementTalk:
	return _talk if _talk != null and is_instance_valid(_talk) else null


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


func _place_allies() -> void:
	_drop_allies()
	# Rules §8н.7, 9: a new game's shelter is empty till the first return - the
	# same things and light, no three, no talk, no purchase; its way out by E.
	if three_in_shelter():
		for place: Array in Basement.ALLIES:
			var ally := BasementAlly.make(place[0], place[1], place[2], place[3])
			_arena.add_child(ally)
			_allies.append(ally)
	_talk = BasementTalk.new()
	_talk.name = "BasementTalk"
	_arena.add_child(_talk)
	# §8к.5: the way out by E, at the basement's one door.
	var way_out: BasementExit = null
	var doors := _arena.get_doors()
	if not doors.is_empty():
		way_out = BasementExit.make(doors[0])
		doors[0].add_child(way_out)
	_talk.setup(get_allies(), way_out)
	_talk.talk_changed.connect(_on_talk_changed)
	_talk.bark_changed.connect(bark_changed.emit)
	# Task 27 §2: with the story, the three speak as he comes back (ShelterTalks).
	if story_on() and not _allies.is_empty():
		_talk.begin_entry()
	_talk.buy_asked.connect(_on_buy_asked)
	_talk.exit_asked.connect(_on_exit_asked)
	_refresh_offers()


## Rules §8и.5: what the engineer and the doctor sell - the price, spent, short,
## no more; the engineer the module only with a drum; the teacher nothing.
## Rules §8л.5 (`meta/perks` 1): «E — улучшения · лом N» at each of the three
## (the teacher's «E — тетрадь · лом N», §8ч.3 «· новое K» with the archive's
## unread), E opens the screen.
func _refresh_offers() -> void:
	if MetaPerks.is_on():
		for ally in get_allies():
			var line := Strings.of(OFFER_META) % [MetaPerks.TALK_LINE.get(ally.who, ""), MetaStore.scrap()]
			# Rules §8ч.3: the teacher's - «E — тетрадь · лом N · новое K».
			if ally.who == BasementAlly.TEACHER and not Archive.new_line().is_empty():
				line += " · " + Archive.new_line()
			ally.set_offer(line, true, true)
		var screen_talk := basement_talk()
		if screen_talk != null:
			screen_talk.refresh()
		return
	for ally in get_allies():
		var key := &""
		var line := ""
		if ally.who == BasementAlly.ENGINEER and has_drum():
			key = &"meta/module_price"
			line = Strings.of(OFFER_MODULE) % _price(key)
		elif ally.who == BasementAlly.DOCTOR:
			key = &"meta/hp_price"
			line = Strings.of(OFFER_HP) % [roundi(TierRewards.tuned(&"meta/hp_bonus")), _price(key)]
		if key.is_empty():
			ally.set_offer("", false)
			continue
		var thing := _capitalized(line.get_slice(" ·", 0))
		if _climb_bought.has(CLIMB_THINGS[key]):
			ally.set_offer(Strings.of(OFFER_SPENT) % thing, false)
		elif climb_purchases_left() <= 0:
			ally.set_offer(Strings.of(OFFER_NO_MORE) % thing, false)
		elif MetaStore.scrap() < _price(key):
			ally.set_offer(Strings.of(OFFER_SHORT) % _capitalized(line), false)
		else:
			ally.set_offer(line, true)
	var talk := basement_talk()
	if talk != null:
		talk.refresh()


static func _capitalized(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func _on_talk_changed(ally: BasementAlly) -> void:
	talk_changed.emit(ally)


## E in a talk (§8и.5, R-83): the doctor's health - the talk goes on, its line
## changes; the engineer's module - its install screen, the talk ends.
func _on_buy_asked(ally: BasementAlly) -> void:
	if state != State.BASEMENT:
		return
	if MetaPerks.is_on():
		# Rules §8л.5: the screen of the three (game-developer2's); the talk goes on.
		ally_screen_asked.emit(ally.who)
		return
	if ally.who == BasementAlly.ENGINEER:
		if _can_buy(&"meta/module_price") and has_drum():
			_talk.end_talk()
			buy_module()
	elif ally.who == BasementAlly.DOCTOR:
		buy_hp()
	_refresh_offers()


## §8к.5: E at the shelter's door - out of it as through a door (_on_door_entered).
## Rules §8с.2: E at the stairs' far flight - up to tier 2's room 1.
func _on_exit_asked() -> void:
	if state == State.BASEMENT:
		_on_door_entered(Door.KIND_NEXT)
	elif state == State.CLEARED and on_stairs():
		_drop_allies()
		_on_door_entered(Door.KIND_NEXT)


func _drop_allies() -> void:
	var talk := basement_talk()
	if talk != null:
		talk.end_talk()
		var way_out := talk.exit()
		if way_out != null:
			way_out.queue_free()
		talk.queue_free()
	_talk = null
	for ally in _allies:
		if is_instance_valid(ally):
			ally.queue_free()
	_allies.clear()


## The number of the boss's room in the run's tier (its last).
func _boss_room() -> int:
	for room in range(1, run.tier.size() + 1):
		if run.tier.type_of(room) == TierPlan.BOSS:
			return room
	return run.tier.size()


# --- the lasting purchases (rules §8л, task 17) -------------------------------------
# §8л-run

## The shelter's door (§8л.1, 9): the purchases laid on the knobs, the run's
## pools fixed (the active augmentations, §8л.10; the teacher's perks of tasks
## done before, §8л.12), the tasks the run counts, the hero's health the new most
## in full, the record, and «Фора» drawn - once a run. A run without the shelter
## calls it before its first room.
func lay_meta() -> void:
	if run == null:
		return
	MetaPerks.apply()
	_run_pool = MetaPerks.augment_pool()
	_run_perks = TeacherTasks.perks_open()
	if _teacher != null:
		_teacher.begin_run()
	var health := _player_health()
	if health != null and not health.is_dead():
		health.heal(health.max_hp)
	# Rules §8м.2: «Броня» full as he leaves the shelter.
	_refill_armor()
	var first := not _meta_laid
	_meta_laid = true
	# Rules §8ы.5 (task 21): the run's mark - out of the shelter, a run on now.
	_mark_run(_rooms_before_tier)
	if not MetaPerks.is_on():
		return
	meta_laid.emit({
		"steps": MetaPerks.bought_now() if MetaPerks.is_on() else {},
		"tasks_done": MetaStore.tasks_done() if MetaPerks.is_on() else ([] as Array[StringName]),
		"tasks_counted": _teacher.counted() if _teacher != null else ([] as Array[StringName]),
		"augment_pool": _run_pool.duplicate(),
		"teacher_perks": _run_perks.duplicate(),
		"acting": MetaPerks.acts(),
	})
	if first:
		_give_head_start()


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


## Gives the run upgrade `id` with no choice («Фора»; the tests): on the knobs,
## the serum's heal and the psychosis of «Без тормозов» as a choice gives them.
func grant_upgrade(id: StringName) -> void:
	if run == null:
		return
	run.upgrades[id] = int(run.upgrades.get(id, 0)) + 1
	Upgrades.apply(run.upgrades)
	# §8яд (task 25): the serum is its +25 to player/max_hp alone (the hero heals by the gain).
	match id:
		Upgrades.NOBRAKES:
			_add_psychosis_flat(Upgrades.tuned(&"upgrade/nobrakes_psychosis"))
	if _teacher != null:
		_teacher.on_upgrade_taken(id)


## «Фора» (§8л): the run begins with one random upgrade of those a choice could
## give (two at the second step), each drawn after the one before is taken.
func _give_head_start() -> void:
	var count := MetaPerks.steps_acting(&"head_start")
	if count <= 0 or not rewards_on():
		return
	for index in count:
		var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_HEAD_START + index), _run_perks)
		if ids.is_empty():
			break
		grant_upgrade(ids[0])
		_head_start.append(ids[0])
	if not _head_start.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(_head_start.map(func(id: StringName) -> String: return "«%s»" % Upgrades.title_of(id))), CAPTION_KIND)
		head_start_given.emit(_head_start.duplicate())


## The upgrades «Фора» gave this run.
func head_start_ids() -> Array[StringName]:
	return _head_start.duplicate()


## «Переброс» (§8л): rerolls of the choice of an upgrade left this run.
func rerolls_left() -> int:
	return maxi(MetaPerks.steps_acting(&"reroll") - _rerolls_used, 0)


## «Перебросить» on the choice of an upgrade open now: three new cards, not
## those on it (fewer when fewer are left; false - nothing changes - without a
## reroll left, outside the choice or with nothing else to draw). The new cards
## come by upgrade_offered, as the first ones did.
func reroll_upgrades() -> bool:
	if state != State.CHOOSE or _upgrade_offer.is_empty() or rerolls_left() <= 0:
		return false
	var before := _upgrade_offer.duplicate()
	var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_REROLL + _rerolls_used), _run_perks, before)
	if ids.is_empty():
		return false
	_rerolls_used += 1
	_upgrade_offer = ids
	upgrades_rerolled.emit(before, ids.duplicate(), rerolls_left())
	upgrade_offered.emit(ids.duplicate())
	return true


## A rest of the tier - the middle one, the one before the boss, or the stairs
## between the tiers (rules §8с.2: as the middle one).
func is_rest_room() -> bool:
	var type := room_type()
	return type == TierPlan.REST or type == TierPlan.REST_BOSS or type == Tiers.STAIRWAY


## «Перемена» (§8л.13): in a rest room, with the perk taken, once a rest - an
## upgrade the run has taken can be given up for a choice of three.
func swap_open() -> bool:
	if run == null or run.tier == null or state != State.CLEARED or _swap_used:
		return false
	if not is_rest_room():
		return false
	return int(run.upgrades.get(TeacherTasks.PEREMENA, 0)) > 0 and not swap_choices().is_empty()


## What «Перемена» may give up: the upgrades taken, but itself.
func swap_choices() -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null:
		return out
	for id: StringName in run.upgrades:
		if int(run.upgrades[id]) > 0 and id != TeacherTasks.PEREMENA:
			out.append(id)
	return out


## Gives up one of `id` (swap_open, swap_choices) and opens the choice of three
## in its place (upgrade_offered; take_upgrade answers it), the one given up not
## on it. False - nothing changes - when it cannot be done now.
func swap_upgrade(id: StringName) -> bool:
	if not swap_open() or not swap_choices().has(id):
		return false
	var times := int(run.upgrades.get(id, 0)) - 1
	if times > 0:
		run.upgrades[id] = times
	else:
		run.upgrades.erase(id)
	Upgrades.apply(run.upgrades)
	_swap_used = true
	var given: Array[StringName] = [id]
	var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_SWAP + run.room), _run_perks, given)
	upgrade_swapped.emit(id)
	if ids.is_empty():
		return true
	_choosing = null
	_upgrade_offer = ids
	_set_state(State.CHOOSE)
	get_tree().paused = true
	upgrade_offered.emit(ids.duplicate())
	return true


## «Перестановка» (§8м.3, game-developer2's): in a rest room (and the one before
## the boss), the room open, with the purchase acting - the drum's chambers but
## the cursed one may trade places, as many times as the player likes.
func reorder_open() -> bool:
	if run == null or run.tier == null or state != State.CLEARED or _drum == null:
		return false
	# §8ш.3: the off-shift's, free in his room, the perk or not.
	if not _reorder_free and (not is_rest_room() or MetaPerks.steps_acting(&"reorder") <= 0):
		return false
	if not _drum.is_enabled():
		return false
	var movable := 0
	for chamber in _drum.drum.chamber_count():
		if _drum.drum.can_reorder(chamber):
			movable += 1
	return movable >= 2


## §8м.3: chambers `a` and `b` (0-based) trade what they hold; the record has it
## (chambers_reordered). False - nothing changes - when it cannot be done now.
func reorder_chambers(a: int, b: int) -> bool:
	if not reorder_open():
		return false
	var held_a := _drum.drum.module_at(a)
	var held_b := _drum.drum.module_at(b)
	if not _drum.swap_chambers(a, b):
		return false
	chambers_reordered.emit(a, b, held_a, held_b)
	return true


## §8м.3: the reorder's screen shut - the hammer off an empty chamber onto the
## next loaded one, free (DrumController.settle_hammer). The chamber it left,
## -1 when it stayed.
func reorder_done() -> int:
	_reorder_free = false
	if _drum == null:
		return -1
	var left := _drum.settle_hammer()
	if left >= 0:
		hammer_settled.emit(left, _drum.drum.hammer)
	return left


## «Разведка путей» (§8л): the types of the rooms of the segment `path` leads to
## at the fork open now (TierPlan.TITLES words them), in order, with the path's
## edit; empty without the purchase acting or off a fork.
func scouted_rooms(path: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or run.tier == null or MetaPerks.steps_acting(&"scouting") <= 0:
		return out
	if run.room < 1 or run.room > run.tier.size() or not run.tier.rooms[run.room - 1]["fork_after"]:
		return out
	var plan := TierPlan.new()
	plan.rooms = run.tier.rooms.duplicate(true)
	if _fork_edits.has(path):
		plan.apply_edit(_fork_edits[path])
	for index in plan.segment(run.room):
		out.append(plan.rooms[index]["type"])
	return out


## §8ям.2 with «Разведка путей»: the decrees of the rooms scouted_rooms(`path`)
## gives, in its order (&"" none) - the path's edit and its vents applied.
func scouted_decrees(path: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if scouted_rooms(path).is_empty():
		return out
	var plan := TierPlan.new()
	plan.number = run.tier.number
	plan.rooms = run.tier.rooms.duplicate(true)
	if _fork_edits.has(path):
		plan.apply_edit(_fork_edits[path])
	plan.fix_decrees(run.room, run.run_seed, path)
	for index in plan.segment(run.room):
		out.append(StringName(plan.rooms[index].get("decree", &"")))
	return out


## The meta changed (a purchase, the reset, F1): the talk's lines say the scrap now.
func _on_meta_changed() -> void:
	if state == State.BASEMENT:
		_refresh_offers()


# --- before the climb (rules §8а.14а) -----------------------------------------------

## Buys the starting module (meta/module_price of the meta file's scrap): one of
## the pool of §8а.10, put in as in §8а.11 once the first room is there. False
## outside the screen and when the scrap is short.
func buy_module() -> bool:
	if not _can_buy(&"meta/module_price") or not has_drum():
		return false
	var price := _price(&"meta/module_price")
	var before := MetaStore.scrap()
	# Rules §8б.17: an active augmentation of the pool of §8б.8, but the wave (the
	# drum starts with it).
	var exclude: Array[StringName] = []
	if rewards_on():
		exclude.append(&"wave")
	var id := tier_module(run.rng(STREAM_TIER + 3), exclude)
	if id == ModuleDb.NONE:
		return false
	MetaStore.add_scrap(-price)
	_climb_bought.append(CLIMB_MODULE)
	climb_bought.emit(CLIMB_MODULE, price, before)
	# Its install screen before the first room: once it is answered, the screen
	# again with a purchase left (§8в.16в), else the first room.
	run.carried = [id] as Array[StringName]
	# Rules §8в.16в: with `drum/unseal_bought` 0 it opens no cursed chamber.
	_drum.note_bought(id)
	_offer_install(State.BASEMENT if state == State.BASEMENT else State.PREPARE)
	return true


## Buys +meta/hp_bonus health for this run (meta/hp_price of the meta file's scrap).
func buy_hp() -> bool:
	if not _can_buy(&"meta/hp_price"):
		return false
	var price := _price(&"meta/hp_price")
	var before := MetaStore.scrap()
	MetaStore.add_scrap(-price)
	run.max_hp += TierRewards.tuned(&"meta/hp_bonus")
	_apply_reward_modifiers()
	_climb_bought.append(CLIMB_HP)
	climb_bought.emit(CLIMB_HP, price, before)
	_after_purchase()
	return true


## «Начать»: the climb begins (with nothing bought, climb_bought(none)).
func skip_shop() -> bool:
	if state != State.PREPARE:
		return false
	if _climb_bought.is_empty():
		climb_bought.emit(&"none", 0, MetaStore.scrap())
	_after_shop()
	return true


## Rules §8в.16в: purchases left before the climb this run (`meta/purchases`, each thing once).
func climb_purchases_left() -> int:
	return maxi(maxi(roundi(TierRewards.tuned(&"meta/purchases")), 0) - _climb_bought.size(), 0)


## What this run bought before the climb, in order: &"module", &"hp".
func climb_bought_items() -> Array[StringName]:
	return _climb_bought.duplicate()


## True on the screen before the climb (or in the basement, §8з.3) with the scrap
## for the price of `key`, a purchase left and that thing not bought yet.
func _can_buy(key: StringName) -> bool:
	return (state == State.PREPARE or state == State.BASEMENT) and _buyable(key)


## A purchase left, the thing of `key` not bought yet, the scrap for it.
func _buyable(key: StringName) -> bool:
	return climb_purchases_left() > 0 and not _climb_bought.has(CLIMB_THINGS[key]) and MetaStore.scrap() >= _price(key)


## After a purchase: the screen again while another can be bought, else the
## climb; in the basement its places say what is left (§8з.3), the door is open.
func _after_purchase() -> void:
	if in_basement():
		_refresh_offers()
		return
	if _buyable(&"meta/module_price") and has_drum() or _buyable(&"meta/hp_price"):
		_offer_climb()
		return
	_after_shop()


func _price(key: StringName) -> int:
	return maxi(roundi(TierRewards.tuned(key)), 0)


func _after_shop() -> void:
	get_tree().paused = false
	_start_room(true)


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
	_fade_node().through(func() -> void: restart_requested.emit(next_seed), _tuned(&"room/fade"))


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


## Modules lying in the room, in the order they fell.
func get_pickups() -> Array[ModulePickup]:
	var out: Array[ModulePickup] = []
	for pickup in _pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


# --- the install screen ----------------------------------------------------------

## The module the install screen is about; empty outside State.INSTALL.
func offered_module() -> StringName:
	if state != State.INSTALL:
		return &""
	if run != null and run.tier != null and not run.carried.is_empty():
		# The tier's screen (§8а.11): a picked module, or the one bought before the climb.
		return run.carried[0]
	return _offered.module_id if is_instance_valid(_offered) else &""


## True when a module was installed on this level: the next ones go to scrap.
func is_install_used() -> bool:
	return run != null and run.install_used


## Elites of this level the player has not killed yet (the install screen shows
## the number): the ones alive in the room now, the ones of its waves that have
## not come yet, and the ones of the rooms of this level still ahead. The room
## behind the two doors counts only once the player has gone into it. A dead
## elite, also one that has just dropped its module, is not counted.
func elites_ahead() -> int:
	if run == null:
		return 0
	if run.tier != null:
		return _tier_elites_ahead()
	var count := 0
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	# The waves of this room that are still to come; none once the waves are stopped.
	if _waves.wave_index >= 0:
		for index in range(_waves.wave_index + 1, _room_waves.size()):
			for enemy: Dictionary in _room_waves[index]:
				if enemy.get("elite", false):
					count += 1
	var elites := roundi(Tuning.f(ELITES_KEY, LevelTable.DEFAULTS[ELITES_KEY]))
	for slot in LevelTable.elite_slots(run.level, elites):
		var room: int = slot["room"]
		# Ahead and not behind the doors of a choice the player has not made yet.
		if room > run.room and not LevelTable.is_choice_room(room):
			count += 1
	return count


## Puts the offered module into `chamber` (0..5). The module it pushes out is
## scrap. False (and nothing changes) outside State.INSTALL and for a chamber
## the drum does not take the module in.
func install(chamber: int) -> bool:
	if state != State.INSTALL or _drum == null:
		return false
	if run.tier != null:
		# The tier's screen answered the old way (the gate's bot): the module on offer.
		return not run.carried.is_empty() and install_carried(run.carried[0], chamber)
	if not is_instance_valid(_offered):
		# The choice before the boss (task 6) answered the old way: the first carried module.
		return not run.carried.is_empty() and install_carried(run.carried[0], chamber)
	var id := _offered.module_id
	if not _drum.can_install(chamber, id):
		return false
	# Set first: the drum announces its change inside install().
	run.install_used = true
	var replaced := _drum.install(chamber, id)
	if replaced != ModuleDb.NONE:
		run.scrap += 1
	_resolve_offered(ACTION_INSTALL, chamber)
	return true


## Throws the offered module away: +1 scrap.
func scrap() -> bool:
	if state != State.INSTALL:
		return false
	if run.tier != null or not is_instance_valid(_offered):
		# The tier's screen: the module on offer is scrap.
		return scrap_carried()
	run.scrap += 1
	_resolve_offered(ACTION_SCRAP, -1)
	return true


## Closes the install screen and leaves the module where it lies: it can be
## picked up again until the player leaves the room.
func leave() -> bool:
	if state != State.INSTALL:
		return false
	if run.tier != null or not is_instance_valid(_offered):
		# A module of the tier is not carried (§8а.11): leaving it is its scrap.
		return scrap_carried()
	_end_install()
	return true


# --- rooms -------------------------------------------------------------------------

func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _start_room(fight: bool) -> void:
	# Rules §8м.2: «Броня» full as every room of the run starts - a fight, a
	# rest, the boss's.
	_refill_armor()
	if fight:
		# Rules §8н.6 (task 19): the kinds of enemy built once, before the fight.
		_warm_enemies.call_deferred()
	# §8н.6: what the loader's threads have finished, held (PropPreload).
	PropPreload.collect()
	if run.tier != null:
		_start_tier_room()
		return
	var elites := roundi(Tuning.f(ELITES_KEY, LevelTable.DEFAULTS[ELITES_KEY]))
	var row := LevelTable.room(run.level, run.room, fight, elites)
	var layout := RoomTemplates.make(row["template"], row["mirrored"])
	_arena.build(layout)
	_announce_intruder()
	if _player.has_method(&"teleport"):
		# The player's own hard cut: clears velocity, dash and interpolation.
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	_room_waves = row["waves"]
	var waves := _make_waves(_room_waves, row.get("wave_rules", []), row.get("scaled", true))
	for wave in waves:
		wave.from_world = row.get("from_world", false)
	var is_fight: bool = row["kind"] == LevelTable.FIGHT
	_room_info = {
		"level": run.level,
		"room": run.room,
		"rooms": LevelTable.room_count(),
		"levels": LevelTable.level_count(),
		"fight": is_fight,
		"kind": row["kind"],
		"choice": row["choice"],
		"layout": layout.id,
		"waves": waves.size(),
	}
	_loot_rng = run.rng(STREAM_LOOT)
	if is_fight:
		_set_state(State.FIGHT)
		room_started.emit(_room_info.duplicate())
		_waves.start(waves, _arena, _player, run.rng(STREAM_SPAWNS))
	else:
		_waves.stop()
		_set_state(State.CLEARED)
		room_started.emit(_room_info.duplicate())
		_rest()
	_update_drum()


## Rules §8н.6: one of each kind of the run's enemies (the boss has her own
## room's build) and the phantoms, under the floor where the hero stands - the
## first of a kind no more half a second of a fight (EnemyWarmup).
func _warm_enemies() -> void:
	if not is_inside_tree() or _player == null or not _player.is_inside_tree():
		return
	EnemyWarmup.warm(self, _warm_scenes(), _player.global_position)


## Plan 26, А7: the kinds warmed in the shelter, one a frame while the hero
## stands there (EnemyWarmup.warm_idle); not headless (the tests' frames as before).
func _warm_in_shelter() -> void:
	if not is_inside_tree() or _player == null or not _player.is_inside_tree() or DisplayServer.get_name() == "headless":
		_cover_waits_warm = false
		return
	if _cover_waits_warm and _warm_scenes().all(func(packed: PackedScene) -> bool: return EnemyWarmup.is_warmed(packed)):
		_cover_waits_warm = false
		return
	if _cover_waits_warm:
		# Task 27, §8: under the start's dark, one kind a frame (its bar breathing
		# between them), the dark held till the last is built.
		await EnemyWarmup.warm_idle(self, _warm_scenes(), _player, func() -> bool: return true, func() -> bool: return in_basement())
		_cover_waits_warm = false
		return
	var body := _player as CharacterBody3D
	EnemyWarmup.warm_idle(self, _warm_scenes(), _player,
		func() -> bool: return body == null or body.velocity.length() < 0.1,
		func() -> bool: return in_basement())


## Every kind of enemy a fight warms (EnemyWarmup), the phantoms too.
func _warm_scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for role: StringName in _enemy_scenes:
		# The bosses have their rooms' builds (the Brigade's workers are brutes, warmed).
		if role != BOSS and role != Brigade.ROLE:
			scenes.append(_enemy_scenes[role])
	scenes.append(Phantom.scene(false))
	scenes.append(Phantom.scene(true))
	return scenes


## One WaveDef per wave of the level table; a wave there is a list of {role,
## elite} (and in the task 2 set `delay`, `apart`), `rules` says for each wave
## when the next one comes, `scaled` false keeps `wave/count_scale` out.
func _make_waves(rows: Array, rules: Array = [], scaled: bool = true) -> Array[WaveDef]:
	var waves: Array[WaveDef] = []
	for index in rows.size():
		var wave := WaveDef.new()
		for enemy: Dictionary in rows[index]:
			var role: StringName = enemy["role"]
			var scene: PackedScene = _enemy_scenes.get(role)
			if scene == null:
				push_error("RunDirector: no scene for the enemy role `%s`" % role)
				continue
			wave.add(
				scene, 1, 1 if enemy.get("elite", false) else 0,
				scaled and not LevelTable.UNSCALED_ROLES.has(role), enemy.get("delay", 0.0), enemy.get("apart", false)
			)
		var rule: Dictionary = rules[index] if index < rules.size() else {}
		wave.next_share = rule.get("next_share", -1.0)
		wave.next_alive_max = rule.get("next_alive_max", -1)
		var without: Variant = rule.get("next_without")
		if without != null and _enemy_scenes.has(without):
			wave.next_without.append(_enemy_scenes[without])
		waves.append(wave)
	return waves


## Rules §8с.13 (the critic's play-review): the rest's caption says what it
## did - «ОТДЫХ: здоровье +N, психоз −N», a part of none left out, «ОТДЫХ» alone
## when it did nothing.
func _rest_caption(healed: float, taken: float) -> void:
	var health := roundi(healed)
	var psychosis := roundi(taken)
	var text := Strings.of(CAPTION_REST_PLAIN)
	if health > 0 and psychosis > 0:
		text = Strings.of(CAPTION_REST_BOTH) % [health, psychosis]
	elif health > 0:
		text = Strings.of(CAPTION_REST_HEAL) % health
	elif psychosis > 0:
		text = Strings.of(CAPTION_REST) % psychosis
	Events.caption_requested.emit(text, CAPTION_KIND)


## _heal(`amount`) and the health he really got.
func _heal_told(amount: float) -> float:
	var health := _player_health()
	var before := health.hp if health != null else 0.0
	_heal(amount)
	return maxf((health.hp if health != null else 0.0) - before, 0.0)


## A rest room: accumulated psychosis goes down, nobody is there, the door is open.
func _rest() -> void:
	run.rests_taken += 1
	var taken := _drum.relieve_rest() if _drum != null else 0.0
	_rest_caption(_heal_told(_tuned(&"rest/heal")), taken)
	_open_doors()


func _on_room_cleared() -> void:
	if state != State.FIGHT:
		return
	# Rules §8ям (task 31): a decree that holds the room (Очередь) lets it go
	# itself (decree_released); the others hear the fight is over.
	if is_instance_valid(_decree) and _decree.is_begun():
		if _decree.holds_clear():
			return
		_decree.cleared()
	_set_state(State.CLEARED)
	# Rules §8ы.4-5: the autosave after a room cleared - the run's mark, what it has done.
	_mark_run(_rooms_before_tier + run.room)
	_heal(_tuned(&"room/heal"))
	if run.tier != null:
		# The boss falls down the chute (Events.boss_fell); its stand-in is won by clearing.
		if room_type() == TierPlan.BOSS:
			_win_tier()
			return
		# §8ш.3: the foreman's competition won.
		if room_type() == TierPlan.EVENT:
			if _foreman_fight:
				_foreman_prize()
			else:
				_open_doors()
			return
		if rewards_on():
			_tier_room_rewards()
		else:
			_offer_rewards()
		# Rules §8ч (task 21): the fused switched off here - their card; a note.
		_open_fused_cards()
		_maybe_drop_note()
		_open_doors()
		return
	if run.level >= LevelTable.level_count() and run.room >= LevelTable.room_count():
		_close_run(true)
		_set_state(State.VICTORY)
		run_ended.emit(summary())
		return
	_open_doors()


## Gives the player `amount` of health back and tells what he really got.
func _heal(amount: float) -> void:
	var health := _player_health()
	if amount <= 0.0 or health == null or health.is_dead():
		return
	var before := health.hp
	health.heal(amount)
	if health.hp > before:
		Events.player_healed.emit(health.hp - before)


## One door further; two, to a rest and to a fight, in front of the choice room.
## In a tier (rules §8а.5): at a fork the ways of the building, a hint over each.
func _open_doors() -> void:
	var doors := _arena.get_doors()
	var kinds: Array[StringName] = [Door.KIND_NEXT]
	var labels: Array[String] = [Strings.of(LABEL_NEXT)]
	if run.tier != null:
		if run.tier.type_of(run.room + 1) == TierPlan.BOSS:
			# Rules §8а.12: the sign over the door to the boss, her three lines;
			# §8с.1: tier 2's, its stand-in's.
			labels = [TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN)) if run.level < 2 else Strings.of(TIER2_BOSS_SIGN)]
		elif run.tier.rooms[run.room - 1]["fork_after"] and doors.size() >= 2:
			kinds = fork_paths(doors.size(), _house_path_due())
			labels = []
			_fork_edits = {}
			if rewards_on():
				# Rules §8б.19: what each path does to the run after the fork first,
				# then the hints - each promises only that.
				_fork_edits = run.tier.plan_fork(run.room, kinds, run.rng(STREAM_TIER + 6), roundi(Tuning.f(&"aug/per_tier", 2.0)))
			for path in kinds:
				labels.append(TierPlan.hint_8b(_fork_edits[path], run.level) if _fork_edits.has(path) else TierPlan.hint_of(path, run.level))
	elif LevelTable.is_choice_room(run.room + 1) and has_drum() and doors.size() >= 2:
		var relief := Tuning.f(RELIEF_KEY, Psychosis.DEFAULTS[RELIEF_KEY])
		kinds = [Door.KIND_REST, Door.KIND_FIGHT]
		labels = [Strings.of(LABEL_REST) % [roundi(_tuned(&"rest/heal")), roundi(relief)], Strings.of(LABEL_FIGHT)]
	if doors.size() < kinds.size():
		push_error("RunDirector: the room `%s` has %d door places, %d needed" % [_arena.layout.id, doors.size(), kinds.size()])
		return
	for index in kinds.size():
		var door := doors[index]
		if not door.entered.is_connected(_on_door_entered):
			door.entered.connect(_on_door_entered)
		door.open(kinds[index], labels[index])
		# Rules §8ям.2 (task 31): the decrees of the way behind it, on its sign.
		door.set_decrees(door_decrees(kinds[index]))
	# §8ц.7: the tier's favourite path shut at the first fork it is offered at.
	if run.tier != null and kinds.size() >= 2:
		_close_favourite(doors, kinds)
	doors_opened.emit(kinds)


## The door of `kind` that let nobody through open again, its words kept.
func _reopen_door(kind: StringName) -> void:
	for door in _arena.get_doors():
		if door.kind == kind and not door.is_open() and not door.is_locked():
			door.open(kind, door.get_label())
			return


func _on_door_entered(kind: StringName) -> void:
	if state != State.CLEARED and state != State.BASEMENT and state != State.HALL:
		return
	# §8ю.4: while the dark comes, the room is left - another of its doors leads nowhere.
	if _fade != null and _fade.coming:
		return
	# Rules §8щ.1 (the lead): the boss's trophy still lying - the door says so,
	# once; pushed into again, it lets the hero go.
	if state == State.CLEARED and trophy_pickup() != null and not _trophy_told:
		_trophy_told = true
		Events.caption_requested.emit(Strings.of(CAPTION_TROPHY_LEFT), CAPTION_KIND)
		_reopen_door(kind)
		return
	# Rules §8у.13: «Стартовый выбор» bought - the starting chamber chosen first.
	if state == State.BASEMENT and start_pick_due():
		_offer_start_pick(kind)
		return
	if state == State.BASEMENT and hall_due():
		# Rules §8н.7: out of the shelter into the hall first; room 1 after it.
		_drop_allies()
		lay_meta()
		_through_dark(_start_hall)
		return
	if state == State.BASEMENT:
		# Out of the basement (§8з.3; by E, §8к.5): what was bought before the
		# climb is said, as «Начать» said it on the screen; the three stay behind.
		if _climb_bought.is_empty() and not MetaPerks.is_on():
			climb_bought.emit(&"none", 0, MetaStore.scrap())
		_drop_allies()
		# Rules §8л.1: what was bought in the shelter acts from its door on.
		lay_meta()
	Events.door_taken.emit(kind)
	_drop_pickups()
	_drop_rewards()
	_drop_upgrades()
	if run.tier != null:
		if room_type() == TierPlan.BOSS:
			# Rules §8с.1: out of the boss's room of a tier the run goes on from -
			# up the stairs to the next tier; its rooms counted for the summary (§8с.8).
			_rooms_before_tier += run.room
			_through_dark(_enter_tier.bind(run.level + 1))
			return
		if TierPlan.PATHS.has(kind):
			run.path = kind
			Events.path_chosen.emit(kind)
			if _fork_edits.has(kind):
				# Rules §8б.18: the path changes the run up to the next fork.
				var before: Array[Dictionary] = run.tier.rooms.duplicate(true)
				run.tier.apply_edit(_fork_edits[kind])
				path_edited.emit(kind, TierPlan.edit_text(_fork_edits[kind], before))
			# Rules §8ям.1: the path's decrees as many as before - none in the vents,
			# never two in a row.
			run.tier.fix_decrees(run.room, run.run_seed, kind)
		_fork_edits = {}
		run.room += 1
		_through_dark(_start_room.bind(true))
		return
	run.room += 1
	if run.room > LevelTable.room_count():
		run.room = 1
		run.level += 1
		run.install_used = false
		_heal(_tuned(&"level/heal"))
		# The install mark of the drum widget.
		Events.drum_changed.emit()
	# Not from inside the door's own physics callback: the room is rebuilt, the door with it.
	_through_dark(_start_room.bind(kind != Door.KIND_REST))


## Rules §8ю.4: the next room built in a door's dark (RoomFade, `room/fade`); at
## the end of this frame with 0, as before.
func _through_dark(then: Callable) -> void:
	var dark := _tuned(&"room/fade")
	if dark <= 0.0 and _fade == null:
		then.call_deferred()
		return
	_fade_node().through(then, dark)


## The dark of §8ю.4, made at its first use.
func _fade_node() -> RoomFade:
	if _fade == null:
		_fade = RoomFade.new()
		_fade.name = "RoomFade"
		add_child(_fade)
	return _fade


## Task 27, §8 («Продолжить» froze the picture 4 s, the scene's build): a run's
## start in the full dark - the scene built, its first frames drawn, the shelter's
## enemies warmed, the props' loads done (PropPreload) - lifted once all is ready
## (RoomFade.cover). Not headless (nothing drawn), not with `room/fade` 0 (the
## tests) or `room/start_cover` 0. Nothing paused, no input waited for.
func _cover_start() -> void:
	if DisplayServer.get_name() == "headless" or _tuned(&"room/fade") <= 0.0 or _tuned(&"room/start_cover") < 0.5:
		return
	if not is_inside_tree():
		return
	_fade_node().cover(_start_ready, START_COVER_LIFT, START_COVER_MAX_SEC)


## The covered start may lift: the loads done, the shelter's warm-up built.
func _start_ready() -> bool:
	return PropPreload.is_done() and not _cover_waits_warm


## The door's dark of §8ю.4 (null until the first with `room/fade` over 0).
func room_fade() -> RoomFade:
	return _fade


# --- the modules of the tier (rules §8а.10-12) --------------------------------------

## The modules carried now (rules §8а.11), in the order they were picked up.
func carried_modules() -> Array[StringName]:
	var out: Array[StringName] = []
	if run != null:
		out.append_array(run.carried)
	return out


## The module of a dead elite of the tier: one of TIER_MODULES that neither the
## drum, nor the floor of this room, nor the hero's hands have, nor `exclude`;
## NONE when none is left.
func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	var taken: Array[StringName] = exclude.duplicate()
	if _drum != null:
		taken.append_array(_drum.drum.module_ids())
	for lying in get_pickups():
		taken.append(lying.module_id)
	taken.append_array(run.carried)
	var free: Array[StringName] = []
	for id in TIER_MODULES:
		if not taken.has(id):
			free.append(id)
	return free[rng.randi_range(0, free.size() - 1)] if not free.is_empty() else ModuleDb.NONE


## Puts the module on offer into `chamber` (rules §8а.11: any but the cursed
## one, in place of what is there). False (nothing changes) outside the screen,
## for another module and a chamber the drum does not take it in.
func install_carried(module_id: StringName, chamber: int) -> bool:
	if _start_pick_open:
		return _take_start_pick(module_id)
	if state != State.INSTALL or _drum == null or not run.carried.has(module_id):
		return false
	if not _drum.can_install(chamber, module_id):
		return false
	_drum.install(chamber, module_id)
	# Out of the hands before anyone hears of it: the corner reads them on the event.
	run.carried.erase(module_id)
	Events.module_resolved.emit(module_id, ACTION_INSTALL, chamber)
	_scrap_carried_rest()
	return true


## Puts the module on offer in nowhere: scrap, +reward/module_scrap.
func scrap_carried() -> bool:
	if _start_pick_open:
		return _take_start_pick(&"")
	if state != State.INSTALL or run.carried.is_empty():
		return false
	_scrap_carried_rest()
	return true


func _scrap_carried_rest() -> void:
	# Out of the hands first (QA: the corner kept them), then scrap, one by one.
	var rest := run.carried.duplicate()
	run.carried.clear()
	for id in rest:
		_add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
		Events.module_resolved.emit(id, ACTION_SCRAP, -1)
	Events.drum_changed.emit()
	# The module that lay on the floor is gone with the screen.
	if is_instance_valid(_offered):
		_remove_pickup(_offered)
	_end_install()


## The screen of §8а.11 for run.carried (one module): the game stands still.
## `back_to`: the state the room goes on in after it.
func _offer_install(back_to: State) -> void:
	if run.carried.is_empty() or not has_drum():
		run.carried.clear()
		if back_to == State.PREPARE or back_to == State.BASEMENT:
			_after_purchase()
		return
	_state_before_install = back_to
	_set_state(State.INSTALL)
	get_tree().paused = true
	if rewards_on():
		# §8б.17: as an augmentation, into a chamber pointed at on the circle.
		chamber_offered.emit(run.carried[0])
		return
	module_choice_offered.emit(run.carried.duplicate())


## Scrap for the run and between the launches of the game (rules §8а.14).
func _add_scrap(amount: int) -> void:
	if amount <= 0:
		return
	run.scrap += amount
	MetaStore.add_scrap(amount)


# --- the tier (task 6, rules §8а) ------------------------------------------------

## The ways out of a fork with `places` door places: all three paths when there
## are three places, else two of them - drawn by the room's seed. R-57 (rules
## §8г.20): the vents only while their own places last the stretch after it.
func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	var paths: Array[StringName] = TierPlan.PATHS.duplicate()
	if run != null and run.tier != null and not run.tier.vent_fits(run.room, run.tier_used, rewards_on()):
		paths.erase(TierPlan.VENT)
	# Rules §8яв.2г: on tier 2 the vents only when drawn as the tier began (t2/vent_offer).
	if run != null and run.level >= 2 and not run.vent_offer:
		paths.erase(TierPlan.VENT)
	# §8ц.8: the house's favourite left out while two others still fill the places
	# (a fork of two: both doors the other paths); with three it is shut at its door.
	if avoid != &"" and paths.has(avoid) and paths.size() - 1 >= mini(maxi(places, 2), paths.size()):
		paths.erase(avoid)
	if places >= paths.size():
		return paths
	var rng := run.rng(STREAM_TIER + 1)
	while paths.size() > maxi(places, 2):
		paths.remove_at(rng.randi_range(0, paths.size() - 1))
	return paths


## Rules §8е.2 (task 13б): the hero came into the room - its LED boards say so
## first: «ЗАФИКСИРОВАН ПОСТОРОННИЙ · ЭТАЖ <level> · КОМНАТА <room>»; §8р.2 (task
## 21) in room 1 of a tier «ПОСТОРОННИЙ · ПОПЫТКА №<story/returns + 1>»; §8р.1
## their notices the place's (board_set()).
func _announce_intruder() -> void:
	if not is_inside_tree():
		return
	var notices := board_set()
	var attempt := MetaStore.story_returns() + 1 if run.tier != null and run.room == 1 else 0
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if _arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).use_set(notices)
			(board as LedBoard).intruder(run.level, run.room, attempt)


## Rules §8р.1: the notices' set of the room in progress - the stairs between
## the tiers (room 0 of tier 2), the boss's room by its tier, a tier's rooms (the
## old levels of §8: tier 1's).
func board_set() -> StringName:
	if run == null or run.tier == null:
		return LedBoard.T1
	if run.room == 0 and run.level >= 2:
		return LedBoard.STAIRS
	# Rules §8ф.3: the spire's board on the roof - the set ROOF.
	if on_roof():
		return LedBoard.ROOF
	if run.tier.type_of(run.room) == TierPlan.BOSS:
		return LedBoard.BOSS2 if run.level >= 2 else LedBoard.BOSS1
	return LedBoard.T2 if run.level >= 2 else LedBoard.T1


## Rules §8р.2: the house's reactions (HouseVoice; null before setup).
func house_voice() -> HouseVoice:
	return _voice


func _start_tier_room() -> void:
	# What the room before left lying is gone with it.
	_drop_rewards()
	_drop_resident()
	_drop_upgrades()
	_drop_augments()
	_upgrades_drawn = 0
	_bonus_upgrades = 0
	var slot: Dictionary = run.tier.rooms[run.room - 1]
	var type: StringName = slot["type"]
	var rng := run.rng(STREAM_TIER)
	var pick := {"template": LevelTable.REST_TEMPLATE, "mirrored": false, "path": run.path}
	# Rules §8ям (task 31): the room's decree (the plan's, or F1's), its own
	# places (Капремонт, Уплотнение) before the path's.
	_end_decree()
	var decree_id := _decree_for(slot, type)
	var decree_places: Array[StringName] = []
	if decree_id != &"":
		_decree = Decree.make(decree_id)
	if _decree != null:
		_decree.setup(self, _arena, _player, _waves, hash([run.run_seed, run.level, run.room, &"decree"]))
		decree_places = _decree.templates(run.path, run.tier.number)
	var met_before := true
	# §8ш.3: an event room takes the place the skirmish would have had.
	if TierPlan.FIGHTING.has(type) or type == TierPlan.EVENT:
		# Rules §8с.13 (the lead after f3c37c7): a room with no machines (the sewing
		# hall) only on an even fighting place - the odd ones keep their machines.
		var machines := run.level >= 2 and TierPlan.FIGHTING.has(type) and Workshops.machine_room(_fighting_ordinal())
		pick = TierPlan.pick_room(run.path, run.tier_used, rng, run.tier.number, machines, decree_places)
		if String(pick["template"]) == "":
			pick = {"template": LevelTable.REST_TEMPLATE, "mirrored": false, "path": run.path}
		run.tier_used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
	elif type == TierPlan.BOSS and on_roof():
		# Rules §8ф.2 (task 21, idea 6): the roof.
		pick["template"] = RoomTemplates.ROOF
	elif type == TierPlan.BOSS and run.level >= 2:
		# Rules §8с.1: tier 2's boss's stand-in - a horde with the brigadier; §8у.9
		# the Brigade's assembly hall with it.
		pick["template"] = AssemblyHall.ID if _tuned(&"t2boss/brigade") >= 0.5 else RoomTemplates.TIER2_BOSS
	elif type == TierPlan.BOSS:
		pick["template"] = _template_const(&"TIER_BOSS", LevelTable.REST_TEMPLATE)
		# Rules §8о.4: the first meeting read before this room marks her met.
		met_before = MetaStore.boss_met()
		# Rules §8а.12: met once, her lines stand on the install screen from then on.
		MetaStore.set_boss_met()
		# Rules §7а.11: the fights with her counted (the record: the attempt she fell on).
		MetaStore.add_boss_attempt()
	else:
		pick["template"] = _template_const(&"TIER_REST", LevelTable.REST_TEMPLATE)
		# Rules §8с.4: tier 2's rests are the rest room set as the workshops.
		if run.level >= 2:
			pick["template"] = StringName(RoomTemplates.T2_PREFIX + String(pick["template"]))
	# Task 13 (§8д.3-4, R-68): its assemblies by the run's picks and the room's seed.
	var layout := RoomTemplates.make(pick["template"], pick["mirrored"], run.assembly_picks, hash([run.run_seed, run.level, run.room, &"assemblies"]))
	# Task 13 (§8д.12): its neon by the run's path and the run's seed.
	layout.path = run.path
	layout.dress_seed = hash([run.run_seed, run.level, run.room, &"neon"])
	# Rules §8с.5, §8с.12: tier 2's machines - a belt or a press in every second
	# fighting room of the tier, in place of old hazards.
	# Rules §8т.4 (task 21, idea 4): tier 2's roles of the room - which, how many
	# fixers, where its fused stand (by its machines; three red sources at most).
	var roles := {}
	if run.level >= 2 and TierPlan.FIGHTING.has(type):
		var ordinal := _fighting_ordinal()
		# §8с.13: the sure pair from the second machine room on, till one is laid.
		var laid := Workshops.lay(layout, ordinal, hash([run.run_seed, run.level, run.room, &"machines"]), ordinal >= 3 and not run.pair_laid)
		if laid.get("pair", false):
			run.pair_laid = true
		# Rules §8яв.2г: the vents' rooms tier 1's tables - no worker, no role met there.
		if run.path != TierPlan.VENT:
			roles = _workshop_roles(type, layout, run.rng(STREAM_TIER + 9), bool(slot["second_half"]))
			layout.fused_spots = roles["fused_spots"]
	# Every zone of the room before goes with it.
	for zone in get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	if _decree != null:
		_decree.layout = layout
		_decree.shape(layout)
	_arena.build(layout)
	if _decree != null:
		_arena.get_node(^"Geometry").add_child(_decree)
	_announce_intruder()
	# §8ц.4: the house's summary as the run's first room begins.
	if run.room == 1 and not _house_told:
		_tell_house()
	# §8ц.8: the run reached the Brigade's hall - the boss the house will answer next.
	if _house != null and run.level >= 2 and run.tier != null and run.tier.type_of(run.room) == TierPlan.BOSS:
		_house.reach(HouseMemory.BRIGADE)
	if _player.has_method(&"teleport"):
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	var second: bool = slot["second_half"]
	var rules: Array = []
	var roof := type == TierPlan.BOSS and on_roof()
	var stand_in := type == TierPlan.BOSS and run.level >= 2 and not roof
	var brigade := stand_in and _tuned(&"t2boss/brigade") >= 0.5
	if roof:
		# Rules §8ф.3 with §8ф.7: the horde's first wave as the roof begins; the
		# core calls the others one at a time (_roof_call_wave).
		_roof_rows = _roof_waves(rng)
		_roof_wave = 1
		_room_waves = [_roof_rows[0]] if not _roof_rows.is_empty() else []
		rules = TierPlan.wave_rules(TierPlan.HORDE, _room_waves.size())
	elif brigade:
		_room_waves = _brigade_wave()
	elif stand_in:
		_room_waves = _brigade_waves(rng)
		rules = TierPlan.wave_rules(TierPlan.HORDE, _room_waves.size())
	elif type == TierPlan.BOSS:
		_room_waves = _boss_waves()
	elif TierPlan.FIGHTING.has(type):
		_room_waves = _tier_waves(type, second, rng, roles)
		# §8ш.3: the snitch's report - a wave more here, the last one again.
		if run.extra_waves > 0 and not _room_waves.is_empty():
			_room_waves.append((_room_waves[-1] as Array).duplicate(true))
			run.extra_waves -= 1
			# §8яв.1 (the critic): its copy keeps one inspector a room.
			if run.level >= 2:
				Workforce.one_inspector(_room_waves)
		# Rules §8а.2: the next wave of the horde comes at half of the one before;
		# §8в.15: the others at `tier/wave_next_share` of it killed.
		rules = TierPlan.wave_rules(type, _room_waves.size())
	else:
		_room_waves = []
	var waves := _make_waves(_room_waves, rules, false)
	for wave in waves:
		# Rules §8в.15: the next wave no later than `tier/wave_timeout` after this one came.
		if TierPlan.FIGHTING.has(type) or stand_in or roof:
			wave.timeout = TierPlan.tuned(&"tier/wave_timeout")
		# The boss stands at her arena's spawn point (game-developer2); the rest
		# come in by the ways in of the room (tier 2's stand-in's horde too).
		wave.from_world = type != TierPlan.BOSS or (stand_in and not brigade) or roof
		# Rules §8а.6: in the vents the creeps come out of ambush, nearer the hero.
		wave.ambush = run.path == TierPlan.VENT
	var is_fight := not _room_waves.is_empty()
	_room_info = {
		# Rules §8с.1: the tier (1; 2 the workshops) and how many the run may go through.
		"level": run.level,
		"room": run.room,
		"rooms": run.tier.size(),
		"levels": maxi(run.level, last_tier()),
		"fight": is_fight,
		"kind": LevelTable.FIGHT if is_fight else LevelTable.REST,
		"choice": false,
		"layout": layout.id,
		"waves": waves.size(),
		"type": type,
		# Rules §8а.8 (R-36): only the place is borrowed from a neighbour's pool;
		# the enemies, the rewards and the scrap go by the path the player chose.
		"path": run.path,
		"place_path": pick["path"],
		"template": pick["template"],
		"mirrored": pick["mirrored"],
		"tier_room": run.room,
		"tier_rooms": run.tier.size(),
		"second_half": second,
		# §8як.17: its number among the tier's fighting rooms (0 a rest, the boss).
		"ordinal": _fighting_ordinal(),
		# Rules §8ям (task 31): its decree's id, &"" none.
		"decree": decree_id if _decree != null else &"",
		# Rules §8а.16: the next room's type is known (a fork chooses its place, not
		# its type); with §8б a fork's path may change it (§8б.18): not said there.
		"next_type": &"" if slot["fork_after"] and rewards_on() else run.tier.type_of(run.room + 1),
	}
	_loot_rng = run.rng(STREAM_LOOT)
	Events.tier_room_started.emit(_room_info.duplicate())
	if is_fight:
		_set_state(State.FIGHT)
		room_started.emit(_room_info.duplicate())
		if roof and _tuned(&"roof/intro") >= 0.5:
			# §8ф.5: the entrance first - the core held, the hero still, no wave;
			# the fight (its first wave, the room's count) as it ends.
			_roof_waves_due = waves
			_start_roof_fight(false)
			_start_roof_intro()
		else:
			# §8ш.3: the snitch's word - the elites to come with no shield.
			_waves.bare_elites = run.bare_elites
			# §8ц.3: the house's guard of the run.
			_waves.house_guard = house_guard()
			_waves.start(waves, _arena, _player, run.rng(STREAM_SPAWNS))
			# §8т.2: the fused there from the first wave, at their spots.
			_place_fused(layout)
			# §8ям: the decree, its room built and its first wave on the way.
			_start_decree()
			# §8ф.3: the roof's core and its antennas, in the room's count.
			if roof:
				_start_roof_fight(true)
		if type == TierPlan.BOSS and not stand_in and not roof:
			_seed_boss()
			# Rules §8о.4 (task 20): her entrance before the fight - the full one at the
			# first meeting (or with boss/intro_full), the cook's one line after.
			if _tuned(&"boss/intro") >= 0.5:
				_start_boss_intro(not met_before or _tuned(&"boss/intro_full") >= 0.5)
	else:
		_waves.stop()
		_set_state(State.CLEARED)
		# §8ш.7: the room's event known as it is told (the stray thing's title).
		if type == TierPlan.EVENT:
			_pick_event()
		room_started.emit(_room_info.duplicate())
		if type == TierPlan.EVENT:
			_start_event(layout)
		else:
			_tier_rest()
	_update_drum()


# --- the decrees (rules §8ям, task 31) ------------------------------------------

## The decree of the room in progress, null for none.
func decree() -> Decree:
	return _decree if is_instance_valid(_decree) and not _decree.is_queued_for_deletion() else null


## The id of the room's decree, &"" for none.
func decree_id() -> StringName:
	var now := decree()
	return now.id if now != null else &""


## §8ям.4: the decree of the tier's room `slot` of `type` - F1's
## (`decree/force`, in any fighting room) or the plan's (`decree/enabled`);
## &"" none, or its script not there yet.
func _decree_for(slot: Dictionary, type: StringName) -> StringName:
	if not TierPlan.FIGHTING.has(type):
		return &""
	var forced := Decree.forced()
	if forced != &"":
		return forced if Decree.exists(forced) else &""
	if not Decree.enabled() or not Decree.fits(type):
		return &""
	var planned := StringName(slot.get("decree", &""))
	return planned if Decree.exists(planned) else &""


## `id`'s decree in the fighting room under way, the one there before ended
## (F1's force; a test's own start). Its places and shape() are the room's
## already. The decree, null outside a fight or with no script for `id`.
func start_decree(id: StringName) -> Decree:
	if state != State.FIGHT or _arena == null or run == null:
		return null
	_end_decree()
	_decree = Decree.make(id)
	if _decree == null:
		return null
	_decree.setup(self, _arena, _player, _waves, hash([run.run_seed, run.level, run.room, &"decree"]))
	_decree.layout = _arena.layout
	_arena.get_node(^"Geometry").add_child(_decree)
	_room_info["decree"] = id
	_start_decree()
	return _decree


func _start_decree() -> void:
	if not is_instance_valid(_decree) or _decree.is_begun() or not _decree.is_inside_tree():
		return
	_decree.start()
	# §8ям.3: the Housekeeper's line on the room's boards, first in their queue.
	_announce_decree(_decree.id)
	decree_started.emit(_decree.id)


## §8ям.3: one of `id`'s board lines (DECREE_<ID>_BOARD_<N>, by the room's
## seed) on the boards of the room, before whatever else they had to say.
func _announce_decree(id: StringName) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, run.level, run.room, &"decree_board"]) if run != null else 0
	var line := Decree.board_line(id, rng)
	if line.is_empty() or _arena == null:
		return
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and _arena.is_ancestor_of(board):
			(board as LedBoard).react(line)


## §8ям.2: the decrees behind a door of `kind` - a fork's path: its stretch as
## the path would make it (its edit, the vents' none); the one door on: the
## next room's. None with the plan's decrees off.
func door_decrees(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or run.tier == null or not Decree.enabled():
		return out
	if TierPlan.PATHS.has(kind):
		return run.tier.decrees_after(run.room, kind, _fork_edits.get(kind, {}), run.run_seed)
	var next := run.tier.decree_of(run.room + 1)
	if next != &"":
		out.append(next)
	return out


## The room's decree ended and gone (the next room, the stairs, the run's end).
func _end_decree() -> void:
	if _decree == null:
		return
	var was := _decree
	_decree = null
	if not is_instance_valid(was):
		return
	var told := was.is_begun()
	var gone_id := was.id
	was.finish()
	# Never unhooked first (a node out of the tree queued may outlive the run):
	# decree() skips one queued already.
	Decree.drop(was)
	if told:
		decree_ended.emit(gone_id)


## A decree that held the room (Decree.holds_clear) let it go: the room clears now.
func decree_released() -> void:
	if state == State.FIGHT and is_instance_valid(_decree) and not _decree.holds_clear():
		_on_room_cleared()


## §8ям.4: F1's `decree/force` turned to a decree - in the fight under way at once.
func _on_decree_knob(key: StringName, _value: float) -> void:
	if key != &"decree/force" or state != State.FIGHT or run == null or run.tier == null:
		return
	var forced := Decree.forced()
	if forced == &"" or forced == decree_id() or not TierPlan.FIGHTING.has(room_type()):
		return
	start_decree(forced)


## A constant of RoomTemplates by name (the boss's arena and the rest room of
## game-developer2), `fallback` while it is not there.
static func _template_const(name: StringName, fallback: StringName) -> StringName:
	var templates := load("res://rooms/room_templates.gd") as GDScript
	var constants := templates.get_script_constant_map() if templates != null else {}
	return StringName(str(constants[name])) if constants.has(name) else fallback


## The boss (rules §7а) in one wave - the scene setup() gave the role &"boss",
## else BOSS_SCENE_PATH; while there is none, an elite brute with four creeps
## stands in for it.
func _boss_waves() -> Array:
	if not _enemy_scenes.has(BOSS) and ResourceLoader.exists(BOSS_SCENE_PATH):
		_enemy_scenes[BOSS] = load(BOSS_SCENE_PATH) as PackedScene
	if _enemy_scenes.has(BOSS):
		return [[{"role": BOSS, "elite": false}]]
	var wave: Array = [{"role": BRUTE, "elite": true}]
	for i in 4:
		wave.append({"role": CREEP, "elite": false})
	return [wave]


## Rules §8у (task 21): the Brigade (Brigade) in one wave of one, at the arena's
## spawn point.
func _brigade_wave() -> Array:
	if not _enemy_scenes.has(Brigade.ROLE):
		_enemy_scenes[Brigade.ROLE] = load(Brigade.SCENE) as PackedScene
	if not _waves.enemy_spawned.is_connected(_on_brigade_spawned):
		_waves.enemy_spawned.connect(_on_brigade_spawned)
	return [[{"role": Brigade.ROLE, "elite": false}]]


## §8у.13: the Brigade's breaks in phases 2-3 let in its Stakhanovites (the
## role «shock», game-developer's; creeps while there is none) by the wave
## director's send_in (none without it).
func _on_brigade_spawned(enemy: Node3D) -> void:
	if enemy is Brigade:
		(enemy as Brigade).call_in = _brigade_call_in
		# Its draws the run's: the same seed, the same fight (QA, seed 21804).
		(enemy as Brigade).seed_rng(hash([run.run_seed, &"brigade"]))
		# Rules §8ц.2: the house remembers the formation that hurt most; §8ц.1
		# the one that hurts most this time kept as it falls.
		(enemy as Brigade).remembered = house_brigade()
		(enemy as Brigade).fell.connect(_keep_brigade.bind(enemy))
		# Rules §8ч.2 (task 21): its card at its fall.
		(enemy as Brigade).fell.connect(func() -> void: Archive.open_card(Brigade.ROLE))
		# Rules §8у.7: its entrance as it comes in.
		if _tuned(&"boss2/intro") >= 0.5:
			if _brigade_intro != null and is_instance_valid(_brigade_intro):
				_brigade_intro.queue_free()
			_brigade_intro = BrigadeIntro.new()
			add_child(_brigade_intro)
			_brigade_intro.start(enemy as Brigade, _player)


## Rules §8у.13 (task 21): «Стартовый выбор» (the engineer's, tier 3) acts and
## the run's starting chamber is not chosen yet.
func start_pick_due() -> bool:
	return _drum != null and not _start_picked and MetaPerks.steps_acting(START_PICK) > 0


## Its choice: the run's pool of actives as the meta gives it (never the cursed
## one), «Импульс Гарина» first; none the drum holds already.
func start_pick_pool() -> Array[StringName]:
	var out: Array[StringName] = [IMPULSE]
	var held: Array[StringName] = _drum.drum.module_ids() if _drum != null else ([] as Array[StringName])
	for id in MetaPerks.augment_pool():
		if not out.has(id) and not held.has(id):
			out.append(id)
	return out


## True while the starting chamber's choice is open (ModuleChoiceScreen).
func is_start_pick() -> bool:
	return _start_pick_open


func _offer_start_pick(door: StringName) -> void:
	_start_picked = true
	_start_pick_open = true
	_start_pick_door = door
	_set_state(State.INSTALL)
	module_choice_offered.emit(start_pick_pool())


## The chosen module in place of «Импульс Гарина» (its chamber; the first module
## chamber without it) - «Импульс» itself or none (Esc, scrap): as it was; then
## out of the shelter by the door it waited at.
func _take_start_pick(module_id: StringName) -> bool:
	if not _start_pick_open:
		return false
	_start_pick_open = false
	if module_id != &"" and module_id != IMPULSE and start_pick_pool().has(module_id):
		var chamber := _impulse_chamber()
		if chamber >= 0 and _drum.drum.replace_start(chamber, module_id):
			_drum.psychosis.fit(_drum.drum.module_ids())
			Events.drum_changed.emit()
	_set_state(State.BASEMENT)
	_on_door_entered(_start_pick_door)
	return true


func _impulse_chamber() -> int:
	var first := -1
	for chamber in _drum.drum.chamber_count():
		if _drum.drum.module_at(chamber) == IMPULSE:
			return chamber
		if first < 0 and chamber != _drum.drum.black_chamber():
			first = chamber
	return first


## Rules §8у.7: the Brigade's entrance playing now; null outside it.
func brigade_intro() -> BrigadeIntro:
	return _brigade_intro if _brigade_intro != null and is_instance_valid(_brigade_intro) and _brigade_intro.is_running() else null


func _brigade_call_in(count: int) -> void:
	var scene: PackedScene = _enemy_scenes.get(&"shock", _enemy_scenes.get(CREEP))
	if scene == null or not _waves.has_method(&"send_in"):
		return
	# §8у.14: no more than t2boss/extras_max of them alive or on their way in.
	var room := roundi(Brigade.tuned(&"t2boss/extras_max")) - brigade_extras()
	var scenes: Array[PackedScene] = []
	for i in mini(count, maxi(room, 0)):
		scenes.append(scene)
	_waves.call(&"send_in", scenes)


## §8у.14: the Brigade's Stakhanovites in the room - alive (under their mark too)
## or still to come in (everyone of the waves but the Brigade itself).
func brigade_extras() -> int:
	var count := _waves.pending_count()
	for enemy in _waves.get_enemies():
		if is_instance_valid(enemy) and not enemy is Brigade:
			count += 1
	return count


## Rules §8ф (task 21, idea 6, slice A): the roof's fight till the core's (slice
## B) - the horde's waves of tier 2 (its second half, the path's creeps, the
## workshops' shock-workers and a fixer, as §8ф.3 has the core call them).
func _roof_waves(rng: RandomNumberGenerator) -> Array:
	var rows := TierPlan.waves_of(TierPlan.HORDE, true, true, run.path, Workforce.elite_role(true, {Tiers.WELDER: true, Tiers.LOADER: true, Tiers.FIXER: true}, rng), [], 2)
	# §8яв.2: tier 2's workers, a fixer in the second wave.
	rows = Workforce.swap(rows)
	if rows.size() >= 2:
		(rows[1] as Array).append({"role": Tiers.FIXER, "elite": false})
	# §8ф.7: a wave no bigger than the roof holds (roof/alive_max).
	var most := roundi(Tuning.f(&"roof/alive_max", HouseCore.TUNING[&"roof/alive_max"]))
	for wave: Array in rows:
		if wave.size() > most:
			wave.resize(most)
	return rows


## Rules §8ф.3 (task 21, idea 6): the core at its kit's front, facing the roof,
## and its three antennas - all in the room's count (the drum works between the
## waves); it calls the waves and raises the antennas again through the director.
func _start_roof_fight(live: bool) -> void:
	# Rules §8яа.5: the roof's floor (the stage past the last tier).
	if _drum != null:
		_drum.raise_floor_to(PsychosisLoop.tuned(&"psychosis/floor_roof"))
	_roof_held = false
	_roof_end = &""
	_roof_live = live
	_roof_ticket += 1
	var parent: Node = _waves.spawn_parent if _waves.spawn_parent != null else _waves
	var scene := load(HouseCore.SCENE) as PackedScene
	_core = scene.instantiate() as HouseCore if scene != null else null
	if _core == null:
		return
	var at := _arena.to_global(Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y))
	_core.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	_core.setup(_player, _arena.nav)
	parent.add_child(_core)
	_core.face(Vector3.BACK)
	_core.call_wave = _roof_call_wave
	_core.raise_antenna = _raise_antenna
	_core.fell.connect(_on_core_fell)
	_core.held = not live
	if live:
		_waves.adopt(_core)
	for spot in RoofRoom.ANTENNAS:
		var spot_at := _arena.to_global(Vector3(spot.x, 0.0, spot.y))
		_core.antenna_spots.append(spot_at)
		_core.add_antenna(_raise_antenna(spot_at, 1.0))


## §8ф.3: an antenna at `at` (world, on the floor) with `share` of its health,
## in the room's count.
func _raise_antenna(at: Vector3, share: float) -> RoofAntenna:
	var scene := load(RoofAntenna.SCENE) as PackedScene
	var antenna := scene.instantiate() as RoofAntenna if scene != null else null
	if antenna == null:
		return null
	var parent: Node = _waves.spawn_parent if _waves.spawn_parent != null else _waves
	antenna.hp_share = share
	antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	antenna.setup(_player, _arena.nav)
	parent.add_child(antenna)
	if _roof_live:
		_waves.adopt(antenna)
	return antenna


## Rules §8ф.5 (task 21): the roof's entrance (RoofIntro) over the core held -
## the spire's board, the Housekeeper's line; the fight from its end.
func _start_roof_intro() -> void:
	if _roof_intro != null and is_instance_valid(_roof_intro):
		_roof_intro.queue_free()
	_roof_intro = RoofIntro.new()
	add_child(_roof_intro)
	var ticket := _roof_ticket
	_roof_intro.finished.connect(func(_skipped: bool) -> void: _begin_roof_fight(ticket))
	_roof_intro.start(_core, roof_board(), _player)


## §8ф.5: the entrance over - the roof's first wave, the core and its antennas
## into the room's count, the core let go, the board back to its notices.
func _begin_roof_fight(ticket: int) -> void:
	if ticket != _roof_ticket or state != State.FIGHT or not on_roof() or _roof_live:
		return
	_roof_live = true
	_waves.start(_roof_waves_due, _arena, _player, run.rng(STREAM_SPAWNS))
	_roof_waves_due = []
	if house_core() != null:
		_waves.adopt(_core)
		_core.held = false
		for antenna in _core.standing():
			_waves.adopt(antenna)
	var board := roof_board()
	if board != null:
		board.still = false
	_update_drum()


## §8ф.5: the roof's entrance playing now; null outside it.
func roof_intro() -> RoofIntro:
	return _roof_intro if _roof_intro != null and is_instance_valid(_roof_intro) and _roof_intro.is_running() else null


## §8ф.3 (game-developer2's): the spire's board on the roof; null elsewhere.
func roof_board() -> LedBoard:
	if _arena == null or _arena.layout == null or _arena.layout.id != RoofRoom.ID:
		return null
	return RoofLook.board_of(_arena)


## §8ф.7: the core's call - the next wave of the roof's horde, whole, through
## the ways in; none (0) while it would bring the roof's enemies past
## roof/alive_max (the core asks again soon). The enemies sent.
func _roof_call_wave() -> int:
	if _roof_rows.is_empty() or state != State.FIGHT:
		return 0
	var rows: Array = _roof_rows[_roof_wave % _roof_rows.size()]
	var scenes: Array[PackedScene] = []
	for enemy: Dictionary in rows:
		var scene: PackedScene = _enemy_scenes.get(enemy["role"])
		if scene != null:
			scenes.append(scene)
	if scenes.is_empty() or roof_alive() + scenes.size() > roundi(Tuning.f(&"roof/alive_max", HouseCore.TUNING[&"roof/alive_max"])):
		return 0
	_waves.send_in(scenes)
	_roof_wave += 1
	# §8ф.9: «Крыша · волна N» - the first wave 1, each call one more.
	Events.wave_started.emit(house_core().waves_called + 1 if house_core() != null else _roof_wave, -1)
	return scenes.size()


## §8ф.7: the roof's enemies alive (its waves', those on their way in too), the
## core and its antennas not counted.
func roof_alive() -> int:
	var count := _waves.pending_count()
	for enemy in _waves.get_enemies():
		if is_instance_valid(enemy) and not (enemy is HouseCore or enemy is RoofAntenna):
			count += 1
	return count


## The roof's core (null off the roof or before its fight).
func house_core() -> HouseCore:
	return _core if _core != null and is_instance_valid(_core) else null


## Rules §8ф.4 with §8х.10: the core fell - every enemy of the roof drops (no
## kill of the hero's, no scrap), the beams and the zones gone, the waves
## stopped; the pass counted; core_fell (and Events.roof_core_fell); the run
## won roof/fall_sec later unless held (hold_roof).
func _on_core_fell(core: HouseCore) -> void:
	if state != State.FIGHT or not on_roof():
		return
	_set_state(State.CLEARED)
	for enemy in _waves.get_enemies():
		if enemy == core or not is_instance_valid(enemy):
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and not health.is_dead():
			var drop := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, HouseCore.FALL_TAG)
			drop.true_damage = true
			health.apply_hit(drop)
	for beam in get_tree().get_nodes_in_group(RoofBeam.GROUP):
		(beam as RoofBeam).cancel()
	for zone in get_tree().get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	_waves.stop()
	_update_drum()
	# §8ф.4: the city goes dark from the spire, the board types «ПОРЯДОК…» and goes out.
	RoofLook.go_dark(_arena, _tuned(&"roof/fall_sec"))
	var passes := MetaStore.add_pass()
	var spots := roof_spots()
	var info := {
		"passes": passes, "breakthroughs": MetaStore.breakthroughs(),
		"light": spots.get("light", Vector3.ZERO), "hatch": spots.get("hatch", Vector3.ZERO),
	}
	_roof_held = false
	_roof_ticket += 1
	var ticket := _roof_ticket
	core_fell.emit(info.duplicate())
	Events.roof_core_fell.emit(info.duplicate())
	if _roof_held:
		return
	get_tree().create_timer(maxf(_tuned(&"roof/fall_sec"), 0.0), false).timeout.connect(func() -> void:
		if ticket == _roof_ticket and not _roof_held and state == State.CLEARED and on_roof():
			_win_tier())


## §8х (game-developer2's): the core's fall does not end the run by itself - the
## choice or the scene on the roof does, with finish_roof.
func hold_roof() -> void:
	_roof_held = true


## §8х: the roof's end - `end` (&"scene", &"wake", &"stay": game-developer2's);
## the run won now.
func finish_roof(end: StringName) -> void:
	if not on_roof() or state != State.CLEARED:
		return
	_roof_end = end
	_roof_ticket += 1
	_win_tier()


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return _roof_end


## §8х.10: the roof's two places (RoofRoom.spots): {light, hatch}; {} off the roof.
func roof_spots() -> Dictionary:
	if _arena == null or _arena.layout == null or _arena.layout.id != RoofRoom.ID:
		return {}
	return RoofRoom.spots(_arena)


# --- the residents' events (rules §8ш, task 21, idea 10) ---------------------

## §8ш.1-2: the event of this room (drawn among the tier's not met this run),
## its resident by his thing near the middle facing the way in; the door on
## open at once. No resident when every one is met.
## §8ш.1: the room's event drawn (among the tier's not met this run).
func _pick_event() -> void:
	_drop_resident()
	_event_id = ResidentEvents.pick(run.level, run.events_met, MetaStore.breakthroughs(), run.rng(STREAM_TIER + 11))
	if next_event != &"":
		_event_id = next_event
		next_event = &""
	_event_stray = ResidentEvents.STRAYS[run.rng(STREAM_TIER + 12).randi_range(0, ResidentEvents.STRAYS.size() - 1)]
	if _event_id != &"":
		_room_info["event"] = _event_id


func _start_event(layout: RoomLayout) -> void:
	_open_doors()
	if _event_id == &"":
		return
	var spot := _resident_spot(layout)
	var model: String = ResidentEvents.MODELS.get(_event_id, "creep_blades")
	var thing: Array = ResidentEvents.THINGS.get(_event_id, [])
	# §8ш.3: the stray thing alone - its prop, no one by it.
	if _event_id == ResidentEvents.STRAY_THING:
		model = ""
		thing = ResidentEvents.STRAY_PROPS.get(_event_stray, [])
	_resident = Resident.new().setup(_event_id, model, thing, _player)
	_resident.name = "Resident"
	_resident.position = Vector3(spot.x, 0.0, spot.y)
	# §8ш.7: his steps on free floor; his name over him from afar.
	_resident.layout = layout
	_resident.title = Strings.of(ResidentEvents.key(_event_id, "NAME", _event_stray))
	_arena.add_child(_resident)
	_resident.face(Vector3(layout.player_spawn.x - spot.x, 0.0, layout.player_spawn.y - spot.y))
	_resident.talk_asked.connect(_on_resident_talk)


## A point of free floor near the room's middle, a body and his thing wide.
func _resident_spot(layout: RoomLayout) -> Vector2:
	var aim := layout.player_spawn * 0.3
	for ring in range(0, 16):
		for step in 12:
			var angle := TAU * float(step) / 12.0
			var at := aim + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(at, RESIDENT_CLEAR) and layout.is_free(at + Vector2(Resident.THING_SIDE, 0.0), 0.6) and not layout.on_machine(at, RESIDENT_CLEAR):
				return at
	return aim


## The room's resident (null with none).
func resident() -> Resident:
	return _resident if _resident != null and is_instance_valid(_resident) else null


## The event of the room in progress (&"" with none).
func event_id() -> StringName:
	return _event_id if resident() != null else &""


## The resident's talk going on (null outside it).
func resident_talk() -> ResidentTalk:
	return _resident_talk if _resident_talk != null and is_instance_valid(_resident_talk) and _resident_talk.is_running() else null


func _drop_resident() -> void:
	_reorder_free = false
	_foreman_fight = false
	if _resident != null and is_instance_valid(_resident):
		_resident.queue_free()
	_resident = null
	if _resident_talk != null and is_instance_valid(_resident_talk):
		_resident_talk.end()
		_resident_talk.queue_free()
	_resident_talk = null
	_event_id = &""


## E by him: his lines, then the deals.
func _on_resident_talk() -> void:
	if resident() == null or resident().talked or resident_talk() != null:
		return
	if _resident_talk == null or not is_instance_valid(_resident_talk):
		_resident_talk = ResidentTalk.new()
		_resident_talk.name = "ResidentTalk"
		add_child(_resident_talk)
		_resident_talk.lines_done.connect(_offer_event)
	_resident_talk.start(Strings.of(ResidentEvents.key(_event_id, "NAME", _event_stray)), ResidentEvents.lines(_event_id, _event_stray), _player)


## The deals of the event: event_offered (the overlay opens the choice).
func _offer_event() -> void:
	event_offered.emit(Strings.of(ResidentEvents.key(_event_id, "NAME", _event_stray)), event_rows())


## §8ш.3 with §8ш.6: the rows of the event of the room - [{id, text, on}] (its
## options' texts with their numbers; «Уйти» the screen's own).
func event_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match _event_id:
		ResidentEvents.MOONSHINE:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/moonshine/heal")), roundi(ResidentEvents.tuned(&"event/moonshine/psychosis"))]))
		ResidentEvents.RADIO:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/radio/tune_hp")), roundi(ResidentEvents.tuned(&"event/radio/tune_psychosis"))]))
		ResidentEvents.RED_CORNER:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/red_corner/psychosis")), roundi(ResidentEvents.tuned(&"event/red_corner/scrap_share"))]))
		ResidentEvents.QUEUE:
			var price := roundi(ResidentEvents.tuned(&"event/queue/price"))
			rows.append(_event_row(&"opt_1", [price], run.scrap >= price))
		ResidentEvents.SNITCH:
			var price := roundi(ResidentEvents.tuned(&"event/snitch/price"))
			rows.append(_event_row(&"opt_1", [price], run.scrap >= price))
			rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/snitch/reward"))]))
		ResidentEvents.GRANNY:
			# The choice as many as it really is («Выбор из четырёх», §8у.13).
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/granny/hp")), Upgrades.choice_size()]))
		ResidentEvents.STOREKEEPER:
			# Task 30.1 (QA): the old drum (drum/preset -1, F1 only) has no chamber to exchange (Drum.can_exchange).
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/storekeeper/choice"))], not _augment_chambers_held().is_empty() and _drum.drum.is_preset_drum()))
		ResidentEvents.FOREMAN:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/foreman/scrap"))]))
		ResidentEvents.STRAY_THING:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/stray_thing/psychosis"))]))
		ResidentEvents.OFF_SHIFT:
			rows.append(_event_row(&"opt_1", [], _drum != null and _drum.is_enabled()))
			var room := _fists_room()
			if room <= 0.0001:
				rows.append(_event_row(&"opt_2", [], false, ResidentEvents.key(_event_id, "OPT_2_CAP")))
			else:
				rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/off_shift/hp")), roundi(minf(room, ResidentEvents.tuned(&"event/off_shift/fists") / 100.0) * 100.0)]))
	if _event_id == ResidentEvents.RADIO:
		rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/radio/wave_hp")), roundi(ResidentEvents.tuned(&"event/radio/wave_choice"))], not _passives_free().is_empty()))
	return rows


## §8ш.6: what the fists may still gain (a share) under reward/punch_max with the
## run's and this tier's.
func _fists_room() -> float:
	return maxf(TierRewards.tuned(&"reward/punch_max") - run.punch - run.punch_tier, 0.0)


## The drum's chambers holding an augmentation (the storekeeper takes one).
func _augment_chambers_held() -> Array[int]:
	var out: Array[int] = []
	if _drum == null:
		return out
	for chamber in _drum.drum.chamber_count():
		var id := _drum.drum.module_at(chamber)
		if id != ModuleDb.NONE and (ModuleDb.augment_actives().has(id) or ModuleDb.passive_ids().has(id)):
			out.append(chamber)
	return out


## The passive augmentations the drum has not got (the radio's wave).
func _passives_free() -> Array[StringName]:
	var out: Array[StringName] = []
	if _drum == null:
		return out
	var held := _drum.drum.module_ids()
	for id in ModuleDb.passive_ids():
		if not held.has(id) and id != Augments.NEVEROV_BREAK:
			out.append(id)
	return out


func _event_row(choice: StringName, numbers: Array, on: bool = true, text_key: StringName = &"") -> Dictionary:
	var k := text_key if text_key != &"" else ResidentEvents.key(_event_id, String(choice).to_upper(), _event_stray)
	var text := Strings.of(k)
	if text.count("%d") == numbers.size() and not numbers.is_empty():
		text = text % numbers
	return {"id": choice, "text": text, "on": on}


## §8ш.3: the choice `choice` of the event of the room (the screen's, the bot's,
## a test's) - its deal done, its line after it, the record; «Уйти» leaves it.
## False when there is no such open choice.
func choose_event(choice: StringName) -> bool:
	var who := resident()
	if who == null or who.talked:
		return false
	var row := {}
	for each in event_rows():
		if StringName(each["id"]) == choice:
			row = each
	if choice != ResidentEvents.LEAVE and (row.is_empty() or not bool(row["on"])):
		return false
	who.talked = true
	run.events_met[_event_id] = String(choice)
	var info := {"event": String(_event_id), "choice": String(choice), "hp_paid": 0.0, "psychosis": 0.0, "scrap": 0}
	if choice != ResidentEvents.LEAVE:
		_do_event(choice, info)
	event_done.emit(info)
	if choice == ResidentEvents.LEAVE:
		if _resident_talk != null and is_instance_valid(_resident_talk):
			_resident_talk.end()
		return true
	if _resident_talk != null and is_instance_valid(_resident_talk):
		var after := Strings.of(ResidentEvents.key(_event_id, "AFTER_" + String(choice).trim_prefix("opt_"), _event_stray))
		# §8ш.7: the stray thing's line waits for the leak a moment.
		if _event_id == ResidentEvents.STRAY_THING:
			var talk := _resident_talk
			get_tree().create_timer(STRAY_AFTER_SEC, false).timeout.connect(func() -> void:
				if is_instance_valid(talk):
					talk.after(after))
		else:
			_resident_talk.after(after)
	return true


## The deal `choice` of the room's event, written into `info` as it goes.
func _do_event(choice: StringName, info: Dictionary) -> void:
	match [_event_id, choice]:
		[ResidentEvents.MOONSHINE, &"opt_1"]:
			info["hp_gained"] = _heal_told(ResidentEvents.tuned(&"event/moonshine/heal"))
			_event_psychosis(ResidentEvents.tuned(&"event/moonshine/psychosis"), info)
		[ResidentEvents.RADIO, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/tune_hp"), info)
			_event_psychosis(-ResidentEvents.tuned(&"event/radio/tune_psychosis"), info)
		[ResidentEvents.QUEUE, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/queue/price")), info)
			var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_UPGRADE + 50 + _upgrades_drawn), _run_perks)
			_upgrades_drawn += 1
			if not ids.is_empty():
				grant_upgrade(ids[0])
				info["upgrade"] = String(ids[0])
				Events.caption_requested.emit(Strings.of(CAPTION_UPGRADE) % Upgrades.title_of(ids[0]), CAPTION_KIND)
		[ResidentEvents.SNITCH, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/snitch/price")), info)
			run.bare_elites += 1
		[ResidentEvents.SNITCH, &"opt_2"]:
			var reward := roundi(ResidentEvents.tuned(&"event/snitch/reward"))
			_add_scrap(reward)
			info["scrap"] = int(info["scrap"]) + reward
			run.extra_waves += 1
		[ResidentEvents.RADIO, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/wave_hp"), info)
			var passives := _passives_free()
			var rng := run.rng(STREAM_AUGMENT + 50 + _augments_drawn)
			_augments_drawn += 1
			var ids: Array[StringName] = []
			while ids.size() < roundi(ResidentEvents.tuned(&"event/radio/wave_choice")) and not passives.is_empty():
				ids.append(passives.pop_at(rng.randi_range(0, passives.size() - 1)))
			_offer_event_augments(ids, false)
		[ResidentEvents.GRANNY, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/granny/hp"), info)
			var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_UPGRADE + 50 + _upgrades_drawn), _run_perks)
			_upgrades_drawn += 1
			if not ids.is_empty():
				_upgrade_offer = ids
				_set_state(State.CHOOSE)
				get_tree().paused = true
				upgrade_offered.emit(ids.duplicate())
		[ResidentEvents.STOREKEEPER, &"opt_1"]:
			var ids := Augments.draw_offer(_drum.drum, _drum.unseal_at(), run.rng(STREAM_AUGMENT + 50 + _augments_drawn), roundi(ResidentEvents.tuned(&"event/storekeeper/choice")), _run_pool)
			_augments_drawn += 1
			_offer_event_augments(ids, true)
		[ResidentEvents.OFF_SHIFT, &"opt_1"]:
			_reorder_free = true
			reorder_offered.emit()
		[ResidentEvents.OFF_SHIFT, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/off_shift/hp"), info)
			var gain := minf(_fists_room(), ResidentEvents.tuned(&"event/off_shift/fists") / 100.0)
			run.punch_tier += gain
			info["fists"] = gain
			_apply_reward_modifiers()
		[ResidentEvents.FOREMAN, &"opt_1"]:
			# §8ш.3: the competition - after his line, one on one with an elite shock-worker.
			info["fight"] = true
			if _resident_talk != null and is_instance_valid(_resident_talk):
				_resident_talk.finished.connect(_start_foreman_fight, CONNECT_ONE_SHOT)
			else:
				_start_foreman_fight.call_deferred()
		[ResidentEvents.STRAY_THING, &"opt_1"]:
			_event_psychosis(ResidentEvents.tuned(&"event/stray_thing/psychosis"), info)
			# §8ш.3: a note from reality (game-developer2's §8ч; §8ч.6: at the thing,
			# at once), the board a leak.
			_drop_reality_note()
			info["reality_note"] = true
			var leaks := LedBoard.leaks_at(MetaStore.breakthroughs())
			if not leaks.is_empty():
				var text := Strings.of(leaks[run.rng(STREAM_TIER + 13).randi_range(0, leaks.size() - 1)])
				# §8ш.7: the board's line cut, the leak at once with its glitch.
				for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
					if _arena.is_ancestor_of(board) and board is LedBoard:
						(board as LedBoard).leak_now(text)
				info["leak"] = text
		[ResidentEvents.RED_CORNER, &"opt_1"]:
			_event_psychosis(-ResidentEvents.tuned(&"event/red_corner/psychosis"), info)
			_event_pay_scrap(roundi(float(run.scrap) * ResidentEvents.tuned(&"event/red_corner/scrap_share") / 100.0), info)


## §8ш.3: the foreman's competition - the room shut, an elite shock-worker
## through its way in; its fall (_on_room_cleared) the prize.
func _start_foreman_fight() -> void:
	if room_type() != TierPlan.EVENT or state != State.CLEARED or not _enemy_scenes.has(Tiers.SHOCK):
		return
	_foreman_fight = true
	for door in _arena.get_doors():
		door.close()
	var wave := WaveDef.new()
	wave.add(_enemy_scenes[Tiers.SHOCK], 1, 1)
	# §8ш.7: the elite keeps its shield (no snitch's word on it).
	_waves.bare_elites = 0
	_set_state(State.FIGHT)
	_waves.start([wave] as Array[WaveDef], _arena, _player, run.rng(STREAM_SPAWNS + 7))
	_update_drum()


## §8ш.3: the foreman's competition won - +event/foreman/scrap and a choice of
## upgrades; the doors open.
func _foreman_prize() -> void:
	_foreman_fight = false
	var scrap := roundi(ResidentEvents.tuned(&"event/foreman/scrap"))
	_add_scrap(scrap)
	_open_doors()
	event_done.emit({"event": String(ResidentEvents.FOREMAN), "choice": "won", "hp_paid": 0.0, "psychosis": 0.0, "scrap": scrap})
	var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_UPGRADE + 50 + _upgrades_drawn), _run_perks)
	_upgrades_drawn += 1
	if not ids.is_empty():
		_upgrade_offer = ids
		_set_state(State.CHOOSE)
		get_tree().paused = true
		upgrade_offered.emit(ids.duplicate())


## §8ш.3: a choice of augmentations `ids` from a deal (the radio's, the
## storekeeper's - `swap`: into a chamber holding one, nothing for the old one).
func _offer_event_augments(ids: Array[StringName], swap: bool) -> void:
	if ids.is_empty() or _drum == null:
		return
	_augment_swap = swap
	_augment_offer = ids
	_set_state(State.CHOOSE)
	get_tree().paused = true
	augment_offered.emit(ids.duplicate())


## A price in the run's scrap (it is banked as it comes: the save's goes too).
func _event_pay_scrap(amount: int, info: Dictionary) -> void:
	var cut := clampi(amount, 0, run.scrap)
	run.scrap -= cut
	MetaStore.add_scrap(-cut)
	info["scrap"] = int(info["scrap"]) - cut


## §8ш.3: a price in health that never kills (no lower than 1).
func _event_pay_hp(amount: float, info: Dictionary) -> void:
	var health := _player_health()
	if health == null or amount <= 0.0:
		return
	var before := health.hp
	var hit := HitInfo.make(amount, HitInfo.KIND_AREA, null)
	hit.true_damage = true
	hit.non_lethal = true
	health.apply_hit(hit)
	info["hp_paid"] = before - health.hp


## The loop's psychosis `amount` (up, or down with a minus), written into `info`.
func _event_psychosis(amount: float, info: Dictionary) -> void:
	if _drum == null:
		return
	if amount >= 0.0:
		_add_psychosis_flat(amount)
		info["psychosis"] = float(info["psychosis"]) + amount
	else:
		info["psychosis"] = float(info["psychosis"]) - _drum.relieve(-amount)


## Rules §8с.1, §8с.12: tier 2's boss's stand-in till the Brigade (§8у) - the
## horde's waves of the tier (its second half, the path's creeps, t2/density),
## the brigadier (an elite brute) in the third; won when all are down.
func _brigade_waves(rng: RandomNumberGenerator) -> Array:
	var rows := TierPlan.waves_of(TierPlan.HORDE, true, true, run.path, TierPlan.elite_role(true, rng), [], run.level)
	if rows.size() > BRIGADIER_WAVE:
		(rows[BRIGADIER_WAVE] as Array).push_front({"role": BRUTE, "elite": true})
	# §8яв.2: no tier 1's enemy on tier 2 - its workers (the brigadier a loader).
	return Workforce.swap(rows) if run.level >= 2 else rows


## Rules §8с.1-2: on to tier `tier` - its plan (TierPlan.build: tier 2's 8-9
## rooms, its fork), its places counted anew (the same forms, other places) and
## its augmentations (aug/per_tier: «the first elites of the tier»), its first
## path drawn by the seed, its numbers (Tiers.apply_numbers); its stairs first
## (room 0) - or its boss's room with `at_boss` (run/start_at_boss).
func _enter_tier(tier: int, at_boss: bool = false) -> void:
	if run == null:
		return
	run.level = tier
	if _house != null:
		_house.tier_now = tier
	run.tier = TierPlan.build(run.run_seed, tier)
	run.tier_used = {}
	run.augments_taken = 0
	# §8ш.3: the off-shift's fists last to the tier's end.
	if run.punch_tier > 0.0:
		run.punch_tier = 0.0
		_apply_reward_modifiers()
	_draw_tier_paths(tier)
	# Rules §8ям.1 (task 31): the tier's decrees with its plan and first path.
	run.tier.lay_decrees(run.run_seed, run.path)
	_fork_edits = {}
	Tiers.apply_numbers(tier)
	# Rules §8яа.5 (task 22): the tier's floor - raised to as it begins.
	if _drum != null:
		_drum.raise_floor_to(PsychosisLoop.tuned(StringName("psychosis/floor_t%d" % clampi(tier, 1, 5))))
	if at_boss:
		run.room = _boss_room()
		_start_room(true)
		return
	_start_stairs()


## The tier's first path drawn by the seed. Rules §8яв.2г: tier 2's first
## stretch the workshop or the store, never the vents; the vents at its fork's
## door with t2/vent_offer, drawn now (with R-57's places) - the guarantee of
## §8яв.2в counts by it (run.vent_offer).
func _draw_tier_paths(tier: int) -> void:
	var first := RandomNumberGenerator.new()
	first.seed = hash([run.run_seed, &"path", tier])
	run.path = TierPlan.PATHS[first.randi_range(0, TierPlan.PATHS.size() - 1)]
	run.vent_offer = false
	if tier < 2:
		return
	# Tier 2 and the roof (the lead, the critic's note: the roof is its own fight,
	# never the vents' 0.7 creeps) - the workshop or the store.
	var stretch: Array[StringName] = [TierPlan.STAIRS, TierPlan.FLATS]
	run.path = stretch[first.randi_range(0, stretch.size() - 1)]
	var offer := RandomNumberGenerator.new()
	offer.seed = hash([run.run_seed, &"vent_offer", tier])
	var forks := run.tier.forks()
	var drawn := offer.randf() < Tiers.tuned(&"t2/vent_offer")
	run.vent_offer = drawn and not forks.is_empty() and run.tier.vent_fits(forks[0], {}, rewards_on())


## Rules §8с.2: the stairs between the tiers (Stairway) - room 0 of tier 2, no
## fight; a rest as the one in the middle of the tier (§8м: «Перестановка»,
## «Перемена»; psychosis -½) healing t2/stair_heal (§8с.12); the way up shut,
## E at it (BasementExit, as the shelter's) - to tier 2's room 1.
func _start_stairs() -> void:
	_end_decree()
	_drop_resident()
	if _waves != null:
		_waves.stop()
	get_tree().paused = false
	_drop_rewards()
	_drop_upgrades()
	_drop_augments()
	_drop_pickups()
	run.room = 0
	_refill_armor()
	PropPreload.collect()
	# §8яг.2: the first arrival on the tier opens it in the shelter («доступно: ярус N»).
	MetaPerks.open_tier(run.level)
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	layout.path = run.path
	layout.dress_seed = hash([run.run_seed, run.level, run.room, &"neon"])
	_arena.build(layout)
	_announce_intruder()
	if _player.has_method(&"teleport"):
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	_room_waves = []
	_room_info = {
		"level": run.level, "room": 0, "rooms": run.tier.size(), "levels": maxi(run.level, last_tier()),
		"fight": false, "kind": LevelTable.REST, "choice": false, "layout": layout.id, "waves": 0,
		"type": Tiers.STAIRWAY, "path": run.path, "place_path": run.path,
		"template": RoomTemplates.STAIRWAY, "mirrored": false,
		"tier_room": 0, "tier_rooms": run.tier.size(), "second_half": false,
		"next_type": run.tier.type_of(1),
	}
	_loot_rng = run.rng(STREAM_LOOT)
	Events.tier_room_started.emit(_room_info.duplicate())
	_set_state(State.CLEARED)
	room_started.emit(_room_info.duplicate())
	run.rests_taken += 1
	# As the middle rest (§8с.2): the loop's psychosis -rest_share.
	var taken := _drum.relieve_rest(false) if _drum != null else 0.0
	_rest_caption(_heal_told(Tiers.tuned(&"t2/stair_heal")), taken)
	# The way up, shut: E at it (the shelter's way out, BasementTalk with nobody to talk to).
	_drop_allies()
	_talk = BasementTalk.new()
	_talk.name = "BasementTalk"
	_arena.add_child(_talk)
	var way_out: BasementExit = null
	for door in _arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if way_out == null:
			way_out = BasementExit.make(door)
			door.add_child(way_out)
	_talk.setup([] as Array[BasementAlly], way_out)
	_talk.exit_asked.connect(_on_exit_asked)
	_update_drum()


## The number of the room in progress among the fighting rooms of its tier
## (from 1; 0 for a rest or a boss): §8с.12's every second.
func _fighting_ordinal() -> int:
	if run == null or run.tier == null or not TierPlan.FIGHTING.has(room_type()):
		return 0
	var count := 0
	for index in mini(run.room, run.tier.size()):
		if TierPlan.FIGHTING.has(run.tier.rooms[index]["type"]):
			count += 1
	return count


## Rules §8с.12: a point of the floor for a thing to lie at - off the belts and
## the presses' plates (no free point): `at` itself when it is off them, else
## the nearest point round it that is free floor and off them.
func off_machines(at: Vector3) -> Vector3:
	var layout := _arena.layout if _arena != null else null
	if layout == null or (layout.belts.is_empty() and layout.presses.is_empty()):
		return at
	var local := _arena.to_local(at)
	var flat := Vector2(local.x, local.z)
	if not layout.on_machine(flat, MACHINE_CLEAR):
		return at
	for ring in range(1, 16):
		for step in 16:
			var angle := TAU * float(step) / 16.0
			var tried := flat + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(tried, MACHINE_CLEAR) and not layout.on_machine(tried, MACHINE_CLEAR):
				return _arena.to_global(Vector3(tried.x, at.y, tried.y))
	return at


## Rules §8т.4 (task 21, idea 4) with §8яв.2-2в (task 24): tier 2's roles of a
## fighting room of `type` (not the vents'), as it begins - {type, ordinal,
## assigned, fixers, fused, fused_spots}. The guarantee's roles first
## (Workforce.assign: the run's unmet ones this room must bring, by the
## fighting rooms of tier 2 left before the Brigade on the worst path still
## possible); then the shares (§8як.17: the fixers by the jumper's -
## TierPlan.jumper_room, 1..roles/jumper_max; the fused by the kamikaze's -
## TierPlan.kamikaze_room, roles/kamikaze_count where the room has the
## workshops' machines, one a rail) - a role the run has not met and this room
## was not assigned none of them (one new a room). §8т.7: the presses and the
## shares' fixers and fused no more than t2/red_max red sources - an assigned one
## never cut, the fused cut first, then the fixers (the lead). An assigned fused
## with no machine's spot stands at a wall (§8т.2).
func _workshop_roles(type: StringName, layout: RoomLayout, rng: RandomNumberGenerator, second_half: bool = false) -> Dictionary:
	var ordinal := _fighting_ordinal()
	var left := Workforce.rooms_left(run.tier, run.room, run.path, run.vent_offer)
	var machine_spots := Workshops.fused_spots(layout, 1, run.rng(STREAM_TIER + 11))
	var assigned := Workforce.assign(run.met_roles, ordinal, left, not machine_spots.is_empty())
	if Workforce.mix_on():
		return _mix_roles(type, layout, ordinal, left, assigned, not machine_spots.is_empty(), second_half)
	var fixers := 0
	var fused := 0
	# §8як.17: the fixer by the jumper's share, the fused by the kamikaze's.
	if TierPlan.jumper_room(ordinal):
		fixers = rng.randi_range(1, maxi(roundi(TierPlan.tuned(&"roles/jumper_max")), 1))
	if TierPlan.kamikaze_room(ordinal, second_half) and not Workshops.fused_machines(layout).is_empty():
		fused = maxi(roundi(TierPlan.tuned(&"roles/kamikaze_count")), 0)
	if not run.met_roles.has(Tiers.FIXER) and not assigned.has(Tiers.FIXER):
		fixers = 0
	if not run.met_roles.has(Tiers.FUSED) and not assigned.has(Tiers.FUSED):
		fused = 0
	# §8т.7: the red sources - the assigned ones first and never cut, the presses,
	# then the random fixers, then the random fused.
	var sure_fixers := 1 if assigned.has(Tiers.FIXER) else 0
	var sure_fused := 1 if assigned.has(Tiers.FUSED) else 0
	var red := maxi(roundi(Tiers.tuned(&"t2/red_max")) - layout.presses.size() - sure_fixers - sure_fused, 0)
	var more_fixers := mini(maxi(fixers - sure_fixers, 0), red)
	red -= more_fixers
	var more_fused := mini(maxi(fused - sure_fused, 0), red)
	fixers = sure_fixers + more_fixers
	fused = sure_fused + more_fused
	var spots := Workshops.fused_spots(layout, fused, run.rng(STREAM_TIER + 10))
	if spots.size() < sure_fused:
		spots.append_array(Workforce.wall_spots(layout, sure_fused - spots.size(), run.rng(STREAM_TIER + 12)))
	# The lead: no machine's spot, no wall's - he stays unmet and the next fighting
	# room is assigned him again; the last one before the Brigade any free floor.
	if spots.size() < sure_fused and left <= 1:
		spots.append_array(Workforce.floor_spots(layout, sure_fused - spots.size(), run.rng(STREAM_TIER + 13)))
	return {"type": type, "ordinal": ordinal, "assigned": assigned, "fixers": fixers, "fused": spots.size(), "fused_spots": spots}


## Rules §8яв.2б.1 (task 30.12, `t2/mix` 1) with §8як.9 (the fused the
## workshops' healer): the fixers and the fused of a fighting room of tier 2 -
## the met fused in every room, one (in the second half t2/fused_late 2), at a
## machine's spot (Workshops.fused_spots) or else at a wall (Workforce.wall_spots,
## the nearest the room's middle), apart; the met fixers t2/fixers_met; the
## guarantee's one of each (`assigned`) sure. Under t2/red_max: the guarantee's,
## the presses, the fused, the fixers - cut from the end. The guarantee's fused
## with neither spot in the last room before the Brigade on any free floor (§8т.2).
func _mix_roles(type: StringName, layout: RoomLayout, ordinal: int, left: int, assigned: Array[StringName], _spot_here: bool, second_half: bool) -> Dictionary:
	var sure_fixers := 1 if assigned.has(Tiers.FIXER) else 0
	var sure_fused := 1 if assigned.has(Tiers.FUSED) else 0
	var fused := sure_fused
	if sure_fused == 0 and run.met_roles.has(Tiers.FUSED):
		fused = maxi(roundi(Tiers.tuned(&"t2/fused_late")), 1) if second_half else 1
	var fixers := sure_fixers
	if run.met_roles.has(Tiers.FIXER) or sure_fixers > 0:
		fixers = maxi(roundi(Tiers.tuned(&"t2/fixers_met")), sure_fixers)
	var red := maxi(roundi(Tiers.tuned(&"t2/red_max")) - sure_fixers - sure_fused - layout.presses.size(), 0)
	var more_fused := mini(fused - sure_fused, red)
	red -= more_fused
	var more_fixers := mini(fixers - sure_fixers, red)
	fused = sure_fused + more_fused
	fixers = sure_fixers + more_fixers
	var spots := Workshops.fused_spots(layout, fused, run.rng(STREAM_TIER + 10))
	if spots.size() < fused:
		for at in Workforce.wall_spots(layout, (fused - spots.size()) * 4, run.rng(STREAM_TIER + 12)):
			if spots.size() >= fused:
				break
			var apart := true
			for taken in spots:
				apart = apart and taken.distance_to(at) >= Workshops.FUSED_APART
			if apart:
				spots.append(at)
	if spots.size() < sure_fused and left <= 1:
		spots.append_array(Workforce.floor_spots(layout, sure_fused - spots.size(), run.rng(STREAM_TIER + 13)))
	return {"type": type, "ordinal": ordinal, "assigned": assigned, "fixers": fixers, "fused": spots.size(), "fused_spots": spots, "second_half": second_half}


## The waves of a fighting room of `type` of the tier: its elite (§8яв.2в: on
## tier 2 of a met role only; the vents' of tier 1's), the late specials, the
## table (TierPlan.waves_of); on tier 2 but the vents with its workers and the
## roles of `roles` (_workshop_roles) - the director's and the tests' (the
## guarantee's 500 seeds) one way.
func _tier_waves(type: StringName, second: bool, rng: RandomNumberGenerator, roles: Dictionary) -> Array:
	var workers := not roles.is_empty()
	var elite_role := Workforce.elite_role(second, run.met_roles, rng, type == TierPlan.ELITE) if workers else TierPlan.elite_role(second, rng, mini(run.level, 1))
	# Rules §8в.15 (R-52): 1-2 kamikazes or jumpers in the last wave, drawn only with the knob on.
	var specials := TierPlan.late_specials(type, second, rng)
	# Rules §8ж.3 (task 14): the brute from the first fight on.
	var rows := TierPlan.waves_of(type, second, true, run.path, elite_role, specials, run.level, _late_density())
	# Rules §8як.17: the rare roles by their shares of the tier's fighting rooms (a
	# stream of their own: the room's other draws as they were); on tier 2's
	# workshops the healer's only (its inspector) - none with §8яв.2б.1's mix
	# (the inspector one a wave by its rule, Workforce.compose_mix).
	if not (workers and Workforce.mix_on()):
		rows = TierPlan.role_shares(rows, _fighting_ordinal(), second, run.rng(STREAM_TIER + 14), workers)
	if workers:
		rows = _with_workshop_roles(rows, roles)
	return rows


## §8ял.6 (the author after task 30: «врагов бы ещё чуть больше в конце»): the
## waves of a fighting room of tier 2 after the tier's first rest (the middle
## one: room 0's stairs are no room of the plan) t2/late_density times larger
## (TierPlan.waves_of); 1 elsewhere - tier 1, before that rest.
func _late_density() -> float:
	if run == null or run.level < 2 or run.tier == null:
		return 1.0
	for index in mini(run.room - 1, run.tier.size()):
		if run.tier.rooms[index]["type"] == TierPlan.REST:
			return Tiers.tuned(&"t2/late_density")
	return 1.0


## §8т.4 with §8яв.2-2в: the waves of `rows` with the workshops' roles of
## `roles` (_workshop_roles): tier 2's workers (Workforce.compose - the swap,
## the inspector's slot, the new roles not assigned shock-workers, the assigned
## put in), the fixers in the second wave (the first of one); the run has met
## them all now (the fused too).
func _with_workshop_roles(rows: Array, roles: Dictionary) -> Array:
	var assigned: Array[StringName] = roles.get("assigned", [] as Array[StringName])
	var fixers := int(roles.get("fixers", 0))
	if Workforce.mix_on():
		# §8яв.2б.1: the fixers and the fused in shock-workers' places, the share after.
		rows = Workforce.compose_mix(rows, int(roles.get("ordinal", 1)), run.met_roles, assigned, fixers, int(roles.get("fused", 0)))
		fixers = 0
	else:
		rows = Workforce.compose(rows, roles.get("type", TierPlan.FIGHT), int(roles.get("ordinal", 1)), run.met_roles, assigned)
	if fixers > 0 and not rows.is_empty():
		var wave: Array = rows[mini(1, rows.size() - 1)]
		for index in fixers:
			wave.append({"role": Tiers.FIXER, "elite": false})
	for role: StringName in Workforce.roles_of(rows):
		if Tiers.NEW_ROLES.has(role):
			run.met_roles[role] = true
	if int(roles.get("fused", 0)) > 0:
		run.met_roles[Tiers.FUSED] = true
	return rows


## §8т.2: the room's fused at their spots (RoomLayout.fused_spots), facing its
## middle - in the room's count from its first wave (WaveDirector.adopt).
func _place_fused(layout: RoomLayout) -> void:
	if layout.fused_spots.is_empty() or not _enemy_scenes.has(Tiers.FUSED):
		return
	var parent: Node = _waves.spawn_parent if _waves.spawn_parent != null else _waves
	for spot in layout.fused_spots:
		var fused := _enemy_scenes[Tiers.FUSED].instantiate() as Node3D
		if fused == null:
			continue
		var at := _arena.to_global(Vector3(spot.x, 0.0, spot.y))
		fused.position = (parent as Node3D).to_local(at) if parent is Node3D else at
		if fused.has_method(&"setup"):
			fused.call(&"setup", _player, _arena.nav)
		parent.add_child(fused)
		if fused.has_method(&"face"):
			fused.call(&"face", (Vector3.ZERO - Vector3(spot.x, 0.0, spot.y)).normalized())
		_waves.adopt(fused)


## The boss chooses her personalities by the run's seed (game-developer2's
## Boss.seed_with): the same seed, the same fight.
func _seed_boss() -> void:
	for enemy in _waves.get_enemies():
		if is_instance_valid(enemy) and enemy.has_method(&"seed_with"):
			enemy.call(&"seed_with", run.rng(STREAM_BOSS).randi())


## Rules §8о.4: the Trio's entrance (BossIntro) over the fight just begun - her
## held and standing, the hero still, no wave of others; the fight from its end.
func _start_boss_intro(full: bool) -> void:
	if _boss_intro != null and is_instance_valid(_boss_intro):
		_boss_intro.queue_free()
	_boss_intro = BossIntro.new()
	add_child(_boss_intro)
	_boss_intro.start(self, _player, _waves, full)


## Rules §8о.4: the Trio's entrance playing now; null outside it.
func boss_intro() -> BossIntro:
	return _boss_intro if _boss_intro != null and is_instance_valid(_boss_intro) and _boss_intro.is_running() else null


## A rest of the tier (rules §8а.2): psychosis taken off, `tier/rest_heal`, the door open.
func _tier_rest() -> void:
	run.rests_taken += 1
	# Rules §8в.12: in the loop the rest before the boss takes nothing.
	var taken := _drum.relieve_rest(room_type() == TierPlan.REST_BOSS) if _drum != null else 0.0
	_rest_caption(_heal_told(TierPlan.tuned(&"tier/rest_heal")), taken)
	_open_doors()


## Rules §8ч.1 (task 21, idea 9): a cleared fight room of a tier leaves a note
## with notes/chance, NOTES_MAX a run (the boss's and the event's rooms never
## come here); which: Archive.next_note - the tier's, the real ones after
## breakthrough 2 by psychosis (§8ч.6). Where: on the way out (_note_spot).
func _maybe_drop_note() -> void:
	if _arena == null or _arena.layout == null or run == null or _notes_dropped >= NOTES_MAX:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, &"note", run.level, run.room])
	if rng.randf() >= _tuned(&"notes/chance"):
		return
	var psychosis := _drum.psychosis.total(_drum.drum.module_ids()) if _drum != null else 0.0
	var note := Archive.next_note(run.level, rng, false, psychosis)
	if note <= 0:
		return
	_lay_note(note, _arena.to_global(_note_spot(rng)))
	_notes_dropped += 1


## Rules §8ш.3 with §8ч.6: the stray thing touched - a note from reality at
## once, on the floor by the thing (toward the hero), whatever the run's notes.
func _drop_reality_note() -> void:
	if _arena == null or run == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, &"reality_note", run.level, run.room])
	var at := _player.global_position if is_instance_valid(_player) else _arena.global_position
	if _resident != null and is_instance_valid(_resident):
		var thing := _resident.global_position
		var toward := Enemy.flat(at - thing)
		at = thing + (toward.normalized() * NOTE_BY_THING if toward.length() > 0.1 else Vector3(0.0, 0.0, NOTE_BY_THING))
	if _arena.nav != null:
		var open := _arena.nav.nearest_open(Vector2(at.x, at.z))
		at = Vector3(open.x, 0.0, open.y)
	_lay_note(Archive.real_note(rng), Vector3(at.x, 0.0, at.z))


## Note `note` on the floor at `at` (global): picked up with E (_on_note_taken).
func _lay_note(note: int, at: Vector3) -> void:
	var pickup := NotePickup.new()
	pickup.name = "Note"
	pickup.note = note
	_arena.add_child(pickup)
	pickup.global_position = at
	pickup.taken.connect(_on_note_taken)
	note_dropped.emit(note)


## Rules §8ч.6 (the critic's play review): on the way out - NOTE_FROM_DOOR in
## from the door the hero leaves by (one of a fork's), on free floor; failing
## that, by a wall (NOTE_FROM_WALL in), the room's middle at the last.
func _note_spot(rng: RandomNumberGenerator) -> Vector3:
	var layout := _arena.layout
	var doors := _exit_doors()
	if not doors.is_empty():
		var door := doors[rng.randi_range(0, doors.size() - 1)]
		var mouth := _arena.to_local(door.get_entry_point())
		var inward := Vector2(-mouth.x, -mouth.z)
		inward = inward.normalized() if inward.length() > 0.1 else Vector2.DOWN
		var across := Vector2(-inward.y, inward.x)
		for reach: float in [NOTE_FROM_DOOR, NOTE_FROM_DOOR - 0.5, NOTE_FROM_DOOR + 0.5]:
			for aside: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var at := Vector2(mouth.x, mouth.z) + inward * reach + across * aside
				if layout.is_free(at, NOTE_CLEAR) and not layout.on_machine(at, MACHINE_CLEAR):
					return Vector3(at.x, 0.0, at.y)
	var bounds := layout.bounds().grow(-NOTE_FROM_WALL)
	for attempt in 24:
		var along := rng.randf()
		var at: Vector2
		match rng.randi_range(0, 3):
			0:
				at = Vector2(lerpf(bounds.position.x, bounds.end.x, along), bounds.position.y)
			1:
				at = Vector2(lerpf(bounds.position.x, bounds.end.x, along), bounds.end.y)
			2:
				at = Vector2(bounds.position.x, lerpf(bounds.position.y, bounds.end.y, along))
			_:
				at = Vector2(bounds.end.x, lerpf(bounds.position.y, bounds.end.y, along))
		if layout.is_free(at, NOTE_CLEAR):
			return Vector3(at.x, 0.0, at.y)
	return Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)


## The doors the hero leaves the room by (its «дальше», a fork's), as _open_doors
## opens them.
func _exit_doors() -> Array[Door]:
	var doors := _arena.get_doors()
	var out: Array[Door] = []
	if doors.is_empty():
		return out
	var fork := run.tier != null and run.room >= 1 and run.room <= run.tier.rooms.size() and bool(run.tier.rooms[run.room - 1].get("fork_after", false))
	for index in (mini(doors.size(), 3) if fork and doors.size() >= 2 else 1):
		out.append(doors[index])
	return out


## A note picked up: in the archive (unread), «Записка: <title>» for 2 s.
func _on_note_taken(pickup: NotePickup) -> void:
	if not is_instance_valid(pickup):
		return
	Archive.find_note(pickup.note)
	var banner := get_tree().get_first_node_in_group(TaskBanner.GROUP) as TaskBanner
	if banner != null:
		banner.show_text(tr(Archive.NOTE_PICKED) % Archive.note_title(pickup.note))
	note_picked.emit(pickup.note)
	pickup.queue_free()


## Rules §8ч.2: a fused switched off at the room's end (no death of his) - his card.
func _open_fused_cards() -> void:
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Fused and not (node as Fused).powered:
			Archive.open_card(Fused.ROLE)
			return


func _on_boss_fell(_boss: Node3D) -> void:
	# Rules §8щ.1: her trophy where she fell.
	_boss_fell_at = _boss.global_position if is_instance_valid(_boss) else Vector3.INF
	# Rules §8ч.2 (task 21): the Trio's card.
	Archive.open_card(&"boss")
	# Rules §8ц.1: the head the Trio fell under, the house's flag.
	if HouseMemory.enabled() and is_instance_valid(_boss) and &"persona" in _boss:
		HouseMemory.keep_trio(String(_boss.get(&"persona")))
	if run != null and run.tier != null and room_type() == TierPlan.BOSS and state == State.FIGHT:
		_win_tier()


## Rules §8а.15: the boss is down the chute - «ЯРУС ПРОЙДЕН». Rules §8с.1: the
## run's last boss (is_last_boss) ends it; a boss before it opens its room's
## doors - up the stairs to the next tier (_on_door_entered).
func _win_tier() -> void:
	var last := is_last_boss()
	# Rules §8в.12 (R-51; §8с.7: at the run's last boss only): the boss dead, the
	# loop's accumulated psychosis is 0 - when the run goes on, it goes on with it.
	# §8яа.5 (the lead): with the floor every boss down - psychosis to the floor.
	if _drum != null and room_type() == TierPlan.BOSS and (last or _drum.floor_on()):
		_drum.clear_psychosis()
	# Rules §8л.3: the first win over the boss of tier 1 opens «ярус 2»; §8ф.8: the
	# last tier's opens the roof (none past the roof).
	if room_type() == TierPlan.BOSS and not on_roof():
		MetaPerks.open_tier(run.level + 1)
	_waves.stop()
	_drop_strays()
	if not last and room_type() == TierPlan.BOSS:
		_set_state(State.CLEARED)
		Events.caption_requested.emit(Strings.of(CAPTION_TIER_DONE), CAPTION_KIND)
		# Rules §8щ.1: the run goes on - the boss's trophy.
		_drop_trophy()
		_open_doors()
		return
	_close_run(true)
	_set_state(State.VICTORY)
	run_ended.emit(summary())


## The enemies of the room no wave brought (the Trio's own: her whistle's and
## her check's creeps, the phantoms with them - Boss._call_creeps): they go with
## the boss. Since §8с the run goes on after her fall; left there, they pinned
## the hero by the door to the stairs (QA's soak of 55bd096, step 3).
func _drop_strays() -> void:
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Boss or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		node.queue_free()


# --- the rewards of the tier (rules §8а.9) -----------------------------------------

## The things of the room's choice lying there now.
func get_rewards() -> Array[RewardPickup]:
	var out: Array[RewardPickup] = []
	for pickup in _rewards:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## A room of the tier is cleared: a skirmish off the flats pays scrap or nothing,
## as often; a choice of two (three on the stairs) after a fight and the horde,
## of two after a skirmish on the flats; an elite room nothing but its module.
func _offer_rewards() -> void:
	var type := room_type()
	# R-36: the rewards go by the path chosen, whatever pool the place came from.
	var path := run.path
	var rng := run.rng(STREAM_TIER + 2)
	var count := TierRewards.choice_size(type, path)
	if count == 0:
		if type == TierPlan.SKIRMISH and TierRewards.skirmish_pays(rng):
			_give(TierRewards.SCRAP, tier_scrap(TierRewards.amount(TierRewards.SCRAP, path)))
		return
	var psychosis := _drum.psychosis_total() if _drum != null else 0.0
	var kinds := TierRewards.draw(TierRewards.candidates(psychosis, run.punch, run.drum_cut, _drum_base_cooldown()), count, rng)
	var spots := _reward_spots(kinds.size())
	var amounts: Array[float] = []
	for index in kinds.size():
		var pickup := RewardPickup.new()
		pickup.name = "Reward%d" % index
		pickup.reward = kinds[index]
		pickup.amount = TierRewards.amount(kinds[index], path)
		if kinds[index] == TierRewards.SCRAP:
			pickup.amount = tier_scrap(pickup.amount)
		pickup.position = _arena.to_local(spots[index])
		_arena.add_child(pickup)
		pickup.taken.connect(_on_reward_taken)
		_rewards.append(pickup)
		amounts.append(pickup.amount)
	if not kinds.is_empty():
		rewards_offered.emit(kinds, amounts)


## Where the things of a choice stand: in a row across, ahead of the hero
## towards the middle of the room, each on free floor (else where he stands).
func _reward_spots(count: int) -> Array[Vector3]:
	var here := Enemy.flat(_player.global_position)
	var ahead := -here
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.5 else Vector3.FORWARD
	var across := ahead.cross(Vector3.UP)
	var out: Array[Vector3] = []
	for index in count:
		var side := across * (float(index) - float(count - 1) * 0.5) * REWARD_APART
		var spot := here
		for reach: float in [REWARD_AHEAD, REWARD_AHEAD * 0.5, 0.0]:
			var tried := here + ahead * reach + side
			# §8с.12: no thing of a choice on a belt or a press's plate.
			if _arena.layout == null or _arena.layout.is_free(Vector2(tried.x, tried.z), 0.6) and not _arena.layout.on_machine(Vector2(tried.x, tried.z), MACHINE_CLEAR):
				spot = tried
				break
		out.append(spot)
	return out


func _on_reward_taken(pickup: RewardPickup) -> void:
	if state != State.CLEARED or not _rewards.has(pickup):
		return
	_give(pickup.reward, pickup.amount)
	# Taken one, the others are gone (rules §8а.9).
	_drop_rewards()


## The reward of `kind` worth `value` on the hero and the run.
func _give(kind: StringName, value: float) -> void:
	var health := _player_health()
	var given := value
	match kind:
		TierRewards.HEAL:
			_heal(value)
		TierRewards.SCRAP:
			given = float(roundi(value))
			_add_scrap(roundi(value))
		TierRewards.MAX_HP:
			# On player/max_hp: the hero follows it and heals by the gain.
			run.max_hp += value
		TierRewards.PUNCH:
			var before := run.punch
			run.punch = TierRewards.punch_after(run.punch, value)
			given = run.punch - before
			# §8ш.6: the tier's fists give way: the cap is one for both.
			run.punch_tier = minf(run.punch_tier, maxf(TierRewards.tuned(&"reward/punch_max") - run.punch, 0.0))
		TierRewards.PSYCHOSIS:
			given = _drum.relieve(value) if _drum != null else 0.0
		TierRewards.DRUM:
			var before_cut := run.drum_cut
			run.drum_cut = TierRewards.drum_cut_after(run.drum_cut, value, _drum_base_cooldown())
			given = run.drum_cut - before_cut
	_apply_reward_modifiers()
	var text := Strings.of(CAPTION_SCRAP) % roundi(given) if kind == TierRewards.SCRAP else Strings.of(CAPTION_REWARD) % TierRewards.title(kind, value)
	Events.caption_requested.emit(text, CAPTION_KIND)
	Events.reward_taken.emit(kind, given)


## The lasting rewards of the run on the knobs: the fists (fists/damage_scale)
## and the drum's recharge (drum/cooldown), as modifiers of TierRewards.SOURCE.
func _apply_reward_modifiers() -> void:
	_clear_reward_modifiers()
	# §8ш.6: the off-shift's fists of this tier on top, within the same cap.
	if run.punch + run.punch_tier > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"fists/damage_scale", Tuning.Op.MUL, 1.0 + run.punch + run.punch_tier)
	if run.drum_cut > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"drum/cooldown", Tuning.Op.MUL, 1.0 - run.drum_cut)
	if run.max_hp > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"player/max_hp", Tuning.Op.ADD, run.max_hp)


func _clear_reward_modifiers() -> void:
	Tuning.remove_modifiers(TierRewards.SOURCE)


## The drum's recharge before the rewards, s.
func _drum_base_cooldown() -> float:
	return Tuning.base(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"])


## The player leaves the room: the things of a choice not taken are gone.
func _drop_rewards() -> void:
	for pickup in get_rewards():
		pickup.queue_free()
	_rewards.clear()


# --- the rewards of rules §8б (task 8) ---------------------------------------------

## A fighting room of the tier is cleared (§8б.17): its scrap (reward/scrap_*),
## an upgrade after every second (§8б.13), one more for each elite of the room
## past the augmentations of the tier (§8б.10, R-42: two choices then).
func _tier_room_rewards() -> void:
	var type := room_type()
	if not TierPlan.FIGHTING.has(type):
		return
	run.fighting_cleared += 1
	var scrap := roundi(tier_scrap(TierRewards.scrap_for(type)))
	# Rules §8в.12: in the loop with §8б x1.5 / x2 by psychosis as the room is cleared.
	var scale := _drum.scrap_scale() if _drum != null else 1.0
	if scrap > 0 and scale > 1.0 + 0.0001:
		_give_scaled_scrap(scrap, scale)
	elif scrap > 0:
		_give(TierRewards.SCRAP, scrap)
	var every := maxi(roundi(Upgrades.tuned(&"reward/upgrade_every")), 1)
	_lay_upgrades((1 if run.fighting_cleared % every == 0 else 0) + _bonus_upgrades)
	_bonus_upgrades = 0


## Rules §8с.6: a room's scrap on tier 2 t2/scrap times (rounded half up); as it is elsewhere.
func tier_scrap(value: float) -> float:
	if run == null or run.tier == null or run.level < 2:
		return value
	return float(floori(value * Tiers.tuned(&"t2/scrap") + 0.5))


## Rules §8в.12 (R-51): `scrap` times `scale`, rounded half up, and its
## caption with the multiplier («ЛОМ ×2: +20»).
func _give_scaled_scrap(scrap: int, scale: float) -> void:
	var amount := floori(float(scrap) * scale + 0.5)
	_add_scrap(amount)
	var times := ("%.1f" % scale).trim_suffix(".0").replace(".", ",")
	Events.caption_requested.emit(Strings.of(CAPTION_SCRAP_SCALED) % [times, amount], CAPTION_KIND)
	Events.reward_taken.emit(TierRewards.SCRAP, float(amount))


## The upgrades lying in the room now.
func get_upgrade_pickups() -> Array[UpgradePickup]:
	var out: Array[UpgradePickup] = []
	for pickup in _upgrade_pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The choice open now (CHOOSE); empty outside it.
func offered_upgrades() -> Array[StringName]:
	var out: Array[StringName] = []
	if state == State.CHOOSE:
		out.append_array(_upgrade_offer)
	return out


## The upgrades the run has taken: id -> times.
func taken_upgrades() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if run != null:
		out.merge(run.upgrades)
	return out


## What the run has taken, for the pause menu (§8б.22): a line per kind, empty when nothing.
## The augmentations are the drum's chambers, the passive ones said so.
func taken_text() -> String:
	var lines := PackedStringArray()
	var upgrades := Upgrades.list_text(taken_upgrades())
	if not upgrades.is_empty():
		lines.append(tr(&"RUN_TAKEN_UPGRADES") % upgrades)
	var augments := augments_text()
	if not augments.is_empty():
		lines.append(tr(&"RUN_TAKEN_AUGMENTS") % augments)
	return "\n".join(lines)


## The augmentations in the drum of the rewards (§8б.22), in chamber order:
## «Импульс Гарина» · «Кинетик» (пассивная); empty without the rewards' drum.
func augments_text() -> String:
	if _drum == null or not _drum.rewards():
		return ""
	var names := PackedStringArray()
	for id in _drum.drum.module_ids():
		var def := ModuleDb.get_def(id)
		if def == null:
			continue
		names.append("«%s»%s" % [def.title, tr(&"RUN_TAKEN_PASSIVE") if def.passive else ""])
	return " · ".join(names)


## Puts the choice open now to `id`: the upgrade on the knobs, the game goes on.
## False (nothing changes) outside the choice and for an upgrade not on offer.
func take_upgrade(id: StringName) -> bool:
	if state != State.CHOOSE or not _upgrade_offer.has(id):
		return false
	var offered := _upgrade_offer.duplicate()
	run.upgrades[id] = int(run.upgrades.get(id, 0)) + 1
	# On player/max_hp: the hero follows it and heals by the gain (the serum's +25).
	Upgrades.apply(run.upgrades)
	# §8яд (task 25): the serum is its +25 to player/max_hp alone (the hero heals by the gain).
	match id:
		Upgrades.NOBRAKES:
			_add_psychosis_flat(Upgrades.tuned(&"upgrade/nobrakes_psychosis"))
	if _teacher != null:
		_teacher.on_upgrade_taken(id)
	_upgrade_offer.clear()
	if is_instance_valid(_choosing):
		_upgrade_pickups.erase(_choosing)
		_choosing.queue_free()
	_choosing = null
	Events.caption_requested.emit(Strings.of(CAPTION_UPGRADE) % Upgrades.title_of(id), CAPTION_KIND)
	upgrade_taken.emit(id, offered)
	get_tree().paused = false
	_set_state(State.CLEARED)
	return true


## Lays `count` upgrades at the free point of the room nearest its centre
## (§8б.13): the centre may be a kitchen's island or a bearing cover.
func _lay_upgrades(count: int) -> void:
	for index in count:
		var aim := Vector2((float(index) - float(count - 1) * 0.5) * UPGRADE_APART, 0.0)
		var at := upgrade_spot(aim)
		var pickup := UpgradePickup.new()
		pickup.name = "Upgrade%d" % index
		pickup.position = Vector3(at.x, 0.0, at.y)
		_arena.add_child(pickup)
		pickup.taken.connect(_on_upgrade_pickup_taken)
		_upgrade_pickups.append(pickup)


## Where an upgrade aimed at `aim` (the room's centre) lies (§8б.13): the free
## point nearest it that the camera sees - no wall or cover in the way south of
## it, where the camera looks from (the centre of a kitchen is its partition: the
## point north of it was hidden behind it); without one, the free point of the nav
## nearest it.
func upgrade_spot(aim: Vector2) -> Vector2:
	var layout := _arena.layout
	if layout == null:
		return aim
	var best := Vector2.INF
	var steps := roundi(UPGRADE_SEARCH / UPGRADE_STEP)
	for row in range(-steps, steps + 1):
		for column in range(-steps, steps + 1):
			var point := aim + Vector2(column, row) * UPGRADE_STEP
			# §8с.12: no upgrade on a belt or a press's plate.
			if not layout.is_free(point, UPGRADE_CLEAR) or not _seen(layout, point) or layout.on_machine(point, MACHINE_CLEAR):
				continue
			var nearer := point.distance_squared_to(aim) < best.distance_squared_to(aim) - 0.0001
			var as_near := absf(point.distance_squared_to(aim) - best.distance_squared_to(aim)) <= 0.0001 and point.y > best.y
			if best == Vector2.INF or nearer or as_near:
				best = point
	if best != Vector2.INF:
		return best
	return _arena.nav.nearest_open(aim) if _arena.nav != null else aim


## True when nothing stands between `point` and the camera: free floor every
## UPGRADE_STEP for UPGRADE_SEEN south of it (a wall's height hides about 2 m behind it).
static func _seen(layout: RoomLayout, point: Vector2) -> bool:
	var steps := roundi(UPGRADE_SEEN / UPGRADE_STEP)
	for step in range(1, steps + 1):
		if not layout.is_free(point + Vector2(0.0, UPGRADE_STEP * step), 0.3):
			return false
	return true


## E by an upgrade in a cleared room: the choice of three, the game standing still.
func _on_upgrade_pickup_taken(pickup: UpgradePickup) -> void:
	if state != State.CLEARED or not _upgrade_pickups.has(pickup):
		return
	# Rules §8л.12: the teacher's perks of the run's pool join the draw.
	var ids := Upgrades.draw(run.upgrades, run.rng(STREAM_UPGRADE + _upgrades_drawn), _run_perks)
	_upgrades_drawn += 1
	if ids.is_empty():
		_upgrade_pickups.erase(pickup)
		pickup.queue_free()
		return
	_choosing = pickup
	_upgrade_offer = ids
	_set_state(State.CHOOSE)
	get_tree().paused = true
	upgrade_offered.emit(ids.duplicate())


## The player leaves the room: the upgrades not taken are gone.
func _drop_upgrades() -> void:
	for pickup in get_upgrade_pickups():
		pickup.queue_free()
	_upgrade_pickups.clear()
	_choosing = null
	_upgrade_offer.clear()


## An augmentation of an elite opened (taken or «В ЛОМ», §8б.7): the first
## aug/per_tier of the tier are augmentations, the elites after them upgrades.
func count_augment_taken() -> void:
	if run != null:
		run.augments_taken += 1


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
		_drum.call(&"cut_cooldown", Upgrades.tuned(&"upgrade/recuperator"), TierRewards.tuned(&"reward/drum_cooldown_min"))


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
	health.heal(minf(Upgrades.tuned(&"upgrade/nanorem_rate") * delta, cap - health.hp))
	run.nanorem_healed += health.hp - before


func _on_player_hit(_hit: HitInfo) -> void:
	_nanorem_pause = Upgrades.tuned(&"upgrade/nanorem_pause")


## Elites of the tier not killed yet: alive in the room, and one in every elite room ahead.
func _tier_elites_ahead() -> int:
	var count := 0
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var elite: Variant = enemy.get(&"is_elite")
		var health := enemy.get_node_or_null(^"Health") as Health
		if elite is bool and elite and (health == null or not health.is_dead()):
			count += 1
	for room in range(run.room + 1, run.tier.size() + 1):
		if run.tier.type_of(room) == TierPlan.ELITE:
			count += 1
	return count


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
	_roll_loot(enemy, hit)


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


## What an elite whose augmentation is due drops (§8б.7): the container of an
## augmentation where it died - in front of the shaft's edge when it went down
## (as a module, §8.9).
func _elite_drop(enemy: Node3D, hit: HitInfo) -> void:
	if not is_instance_valid(enemy) or not has_drum():
		return
	var pickup := AugmentPickup.new()
	pickup.name = "Augment%d" % _augment_pickups.size()
	pickup.position = _arena.to_local(_drop_point(enemy.global_position, hit))
	_arena.add_child(pickup)
	pickup.taken.connect(_on_augment_pickup_taken)
	_augment_pickups.append(pickup)


## Rules §8щ.1 (task 21, idea 11): the boss down and the run going on - its
## trophy (AugmentPickup.trophy, cold white, «ТРОФЕЙ») where it fell: the Trio's
## where she went down (by the shaft), the Brigade's by its foreman; on a spot
## of free floor the camera sees, off the machines (upgrade_spot). E - one of
## its three (ModuleDb.trophies_of_tier), then its chamber, as an augmentation.
func _drop_trophy() -> void:
	_trophy_told = false
	var fell := _boss_fell_at
	_boss_fell_at = Vector3.INF
	if _tuned(&"trophy/drop") < 0.5 or not has_drum() or not rewards_on():
		return
	if ModuleDb.trophies_of_tier(run.level).is_empty():
		return
	if fell == Vector3.INF:
		fell = _brigade_fell_at()
	var local := _arena.to_local(fell)
	var spot := upgrade_spot(Vector2(local.x, local.z))
	var pickup := AugmentPickup.new()
	pickup.trophy = true
	pickup.name = "Trophy"
	pickup.position = Vector3(spot.x, 0.0, spot.y)
	_arena.add_child(pickup)
	pickup.taken.connect(_on_augment_pickup_taken)
	_augment_pickups.append(pickup)
	trophy_dropped.emit(pickup)


## Where the Brigade fell: its foreman (the room's middle without it).
func _brigade_fell_at() -> Vector3:
	for node in get_tree().get_nodes_in_group(Brigade.GROUP):
		var brigade := node as Brigade
		if brigade == null or not _arena.is_ancestor_of(brigade):
			continue
		for worker in brigade.workers:
			if is_instance_valid(worker) and worker.foreman:
				return worker.global_position
		return brigade.global_position
	return _arena.global_position


## The boss's trophy lying in the room, not opened yet; null none.
func trophy_pickup() -> AugmentPickup:
	for pickup in get_augment_pickups():
		if pickup.trophy:
			return pickup
	return null


## The containers of augmentations lying in the room now.
func get_augment_pickups() -> Array[AugmentPickup]:
	var out: Array[AugmentPickup] = []
	for pickup in _augment_pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The augmentations on offer now (CHOOSE); empty outside it.
func offered_augments() -> Array[StringName]:
	var out: Array[StringName] = []
	if state == State.CHOOSE:
		out.append_array(_augment_offer)
	return out


## The chambers `id` may go into now (§8б.9): an empty one while there is one,
## else any but the cursed one. The storekeeper's exchange (§8ш.3): only a
## chamber holding an augmentation, empty ones left or not (Drum.can_exchange).
## The circle's screen shows these (RunOverlay._open_chambers).
func augment_chambers(id: StringName) -> Array[int]:
	var out: Array[int] = []
	if _drum == null:
		return out
	if _augment_swap:
		for chamber in _augment_chambers_held():
			if _drum.drum.can_exchange(chamber, id):
				out.append(chamber)
		return out
	for chamber in _drum.drum.chamber_count():
		if _drum.can_install(chamber, id):
			out.append(chamber)
	return out


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func is_augment_exchange() -> bool:
	return state == State.CHOOSE and _augment_swap and not _augment_offer.is_empty()


## Puts the augmentation on offer `id` into `chamber` (§8б.9); what it replaces
## goes to scrap (+reward/module_scrap). False (nothing changes) outside the
## choice, for one not on offer and a chamber it may not go into.
func take_augment(id: StringName, chamber: int) -> bool:
	if state != State.CHOOSE or not _augment_offer.has(id) or not augment_chambers(id).has(chamber):
		return false
	var offered := _augment_offer.duplicate()
	var replaced := _drum.exchange(chamber, id) if _augment_swap else _drum.install(chamber, id)
	# §8ш.3: the storekeeper's exchange - the old one his, no scrap for it.
	if replaced != ModuleDb.NONE and not _augment_swap:
		_add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
	var def := ModuleDb.get_def(id)
	var caption := CAPTION_TROPHY if ModuleDb.is_trophy(id) else CAPTION_AUGMENT
	Events.caption_requested.emit(Strings.of(caption) % (def.title if def != null else String(id)), CAPTION_KIND)
	_end_augment_choice()
	augment_taken.emit(id, offered, chamber, replaced)
	return true


## «В ЛОМ» (§8б.9): none of the three, +reward/module_scrap. False outside the
## choice - and in the storekeeper's exchange (§8ш.3: a new one for the old,
## nothing for it; the lead, task 30.1: no free scrap): leave_augments() there.
func scrap_augments() -> bool:
	if state != State.CHOOSE or _augment_offer.is_empty() or _augment_swap:
		return false
	var offered := _augment_offer.duplicate()
	var scrap := roundi(TierRewards.tuned(&"reward/module_scrap"))
	_add_scrap(scrap)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_SCRAP) % scrap, CAPTION_KIND)
	_end_augment_choice()
	augment_taken.emit(&"", offered, -1, ModuleDb.NONE)
	return true


## The storekeeper's exchange declined (Esc on its cards, §8ш.3): none taken,
## the drum's as it was, no scrap; the room goes on. False outside the exchange.
func leave_augments() -> bool:
	if not is_augment_exchange():
		return false
	var offered := _augment_offer.duplicate()
	_end_augment_choice()
	augments_left.emit(offered)
	return true


## E by a container (§8б.7): in a fight it waits; in a cleared room it is
## opened - one of the tier's augmentations spent, whatever is chosen - and the
## choice of three stands the game still.
func _on_augment_pickup_taken(pickup: AugmentPickup) -> void:
	if not _augment_pickups.has(pickup):
		return
	if state == State.FIGHT:
		Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_AFTER_FIGHT), CAPTION_KIND)
		return
	if state != State.CLEARED or _drum == null:
		return
	# Rules §8щ.1: a boss's trophy - its three (none the drum holds), no tier's
	# augmentation spent.
	if pickup.trophy:
		var held := _drum.drum.module_ids()
		var trophies: Array[StringName] = []
		for id in ModuleDb.trophies_of_tier(run.level):
			if not held.has(id):
				trophies.append(id)
		if trophies.is_empty():
			_augment_pickups.erase(pickup)
			pickup.queue_free()
			return
		_augment_choosing = pickup
		_augment_offer = trophies
		_set_state(State.CHOOSE)
		get_tree().paused = true
		augment_offered.emit(trophies.duplicate())
		return
	# Rules §8л.10: the active ones of the run's pool (fixed at the shelter's door).
	var ids := Augments.draw_offer(_drum.drum, _drum.unseal_at(),
		run.rng(STREAM_AUGMENT + _augments_drawn), 3, _run_pool)
	_augments_drawn += 1
	count_augment_taken()
	if ids.is_empty():
		_augment_pickups.erase(pickup)
		pickup.queue_free()
		return
	_augment_choosing = pickup
	_augment_offer = ids
	_set_state(State.CHOOSE)
	get_tree().paused = true
	augment_offered.emit(ids.duplicate())


func _end_augment_choice() -> void:
	_augment_offer.clear()
	_augment_swap = false
	if is_instance_valid(_augment_choosing):
		_augment_pickups.erase(_augment_choosing)
		_augment_choosing.queue_free()
	_augment_choosing = null
	get_tree().paused = false
	_set_state(State.CLEARED)


## The player leaves the room: the containers not opened are gone (§8б.7; not
## spent - the next elite gives the augmentation).
func _drop_augments() -> void:
	for pickup in get_augment_pickups():
		pickup.queue_free()
	_augment_pickups.clear()
	_augment_choosing = null
	_augment_offer.clear()


## A dead elite drops a module with the chance `loot/module_chance`: one of its
## role's that neither the drum nor the floor of this room has.
func _roll_loot(enemy: Node3D, hit: HitInfo) -> void:
	if not has_drum() or not is_instance_valid(enemy):
		return
	var elite: Variant = enemy.get(&"is_elite")
	if elite is not bool or not elite:
		return
	var id := ModuleDb.NONE
	if run.tier != null:
		# Rules §8а.10: every elite of the tier drops a module.
		id = tier_module(_loot_rng)
	else:
		if _loot_rng.randf() >= _tuned(&"loot/module_chance"):
			return
		var taken: Array[StringName] = []
		taken.append_array(_drum.drum.module_ids())
		for lying in get_pickups():
			taken.append(lying.module_id)
		var role: Variant = enemy.get(&"role")
		id = ModuleDb.loot_for(role if role is StringName else CREEP, taken, _loot_rng)
	if id == ModuleDb.NONE:
		return
	var pickup: ModulePickup = PICKUP_SCENE.instantiate()
	pickup.module_id = id
	pickup.position = _arena.to_local(_drop_point(enemy.global_position, hit))
	_arena.add_child(pickup)
	pickup.picked.connect(_on_picked)
	_pickups.append(pickup)
	Events.module_dropped.emit(pickup)


## Where the module (§8а) or the augmentation's container (§8б.7) of an enemy
## that died at `at` lies: there; in front of the edge of the shaft when it went
## down the shaft; and (§8б.7, 7ea37d3) over a pit, the gallery's edge or a
## chute hatch, or anywhere no foot reaches, at the nearest walkable point by
## the rim - a reward over a hole could be taken by nobody.
func _drop_point(at: Vector3, hit: HitInfo) -> Vector3:
	var shaft := _arena.get_shaft()
	var fell := hit != null and hit.tag == Enemy.SHAFT_TAG
	if shaft.has_area() and (fell or shaft.grow(0.3).has_point(Vector2(at.x, at.z))):
		var x := clampf(at.x, shaft.position.x + 0.5, shaft.end.x - 0.5)
		return Vector3(x, 0.0, shaft.end.y + RIM_GAP)
	var here := Vector3(at.x, 0.0, at.z)
	if _arena.nav == null:
		return here
	var over_hole := _arena.drop_at(here) or EnvTargets.hatch_at(_arena, here)
	if over_hole or not _arena.nav.is_walkable_line(here, here):
		var open := _arena.nav.nearest_open(Vector2(at.x, at.z))
		return off_machines(Vector3(open.x, 0.0, open.y))
	# Rules §8с.12: an elite's container, a module, never on a belt or a press.
	return off_machines(here)


func _on_picked(pickup: ModulePickup) -> void:
	if state != State.FIGHT and state != State.CLEARED:
		return
	if not is_instance_valid(pickup) or not _pickups.has(pickup):
		return
	if run.tier != null:
		# Rules §8а.11: put in at once, in a cleared room only (in a fight the
		# screen's pause would be a free breather); till then it lies and glows.
		if state != State.CLEARED:
			Events.caption_requested.emit(Strings.of(CAPTION_AFTER_FIGHT), CAPTION_KIND)
			return
		_offered = pickup
		run.carried = [pickup.module_id] as Array[StringName]
		Events.module_picked.emit(pickup.module_id)
		_offer_install(State.CLEARED)
		return
	if run.install_used:
		# The install of this level is spent: the module is scrap at once.
		run.scrap += 1
		Events.caption_requested.emit(Strings.of(CAPTION_LIMIT) % pickup.title(), CAPTION_KIND)
		_remove_pickup(pickup)
		Events.module_resolved.emit(pickup.module_id, ACTION_LIMIT, -1)
		return
	_offered = pickup
	_state_before_install = state
	_set_state(State.INSTALL)
	get_tree().paused = true
	install_offered.emit(pickup.module_id)


func _resolve_offered(action: StringName, chamber: int) -> void:
	var pickup := _offered
	_remove_pickup(pickup)
	_end_install()
	Events.module_resolved.emit(pickup.module_id, action, chamber)


func _end_install() -> void:
	_offered = null
	if _state_before_install == State.BASEMENT:
		# The module bought in the basement is answered: back in it (§8з.3).
		get_tree().paused = false
		_set_state(State.BASEMENT)
		_refresh_offers()
		return
	if _state_before_install == State.PREPARE:
		# The module bought before the climb is answered: the screen again with a
		# purchase left (§8в.16в), else the climb begins.
		_after_purchase()
		return
	get_tree().paused = false
	_set_state(_state_before_install)


func _remove_pickup(pickup: ModulePickup) -> void:
	_pickups.erase(pickup)
	if is_instance_valid(pickup):
		pickup.queue_free()


## The player leaves the room: what lies there is gone, and not as scrap.
func _drop_pickups() -> void:
	for pickup in get_pickups():
		Events.module_resolved.emit(pickup.module_id, ACTION_LEAVE, -1)
		pickup.queue_free()
	_pickups.clear()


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
	_clear_reward_modifiers()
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
