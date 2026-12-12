## Shared helpers of the acceptance suites (game/tests/qa/test_qa_*.gd).
##
## The suites check the assembled game (res://main.tscn: the real player, enemies,
## drum, run director) against the rules, docs/features/drum-brawl/design.md.
## Every number a suite expects comes from that document (RULES below is its
## Numbers table, written out by hand), never from a constant of the game code.
##
## Not a test file itself (the runner takes test_*.gd only); suites extend it by path.
##
## Rules of the house for every suite:
##  - start the scene with start_main(seed, knobs) and end with `await finish()`;
##  - knobs are set with knob() (a Tuning modifier of the suite's own), so
##    finish() takes every one of them off; base values are edited only through
##    edit_base(), which finish() puts back;
##  - input goes through Input.action_press(): tap(), hold(), release();
##  - finish() releases every action, unpauses the tree, restores time and
##    checks that the scene left no modifier behind.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const ROLE_SCENES: Dictionary[StringName, PackedScene] = {
	&"creep": preload("res://enemies/creep.tscn"),
	&"brute": preload("res://enemies/brute.tscn"),
	&"support": preload("res://enemies/support.tscn"),
	&"shooter": preload("res://enemies/shooter.tscn"),
}
const KNOB_PREFIX := "qa:"
const TICK := 1.0 / 60.0
## The brute never winds up its piston (rules 7, D-038: from 3 to 7 m): for the
## scenes that measure its walk and its circle. The piston has its own suite.
## And no charge across the room (rules 7, D-040: from beyond 7 m), which a brute
## walking in from afar would make; the charge has its suite too.
const LEGACY_PREFIX := "qa_legacy/"
## The waves and the brute before D-041: wave set 1, the close circle on; the run
## before D-043 (task 6): two levels of rooms, not the tier (`run/structure` 0).
const LEGACY_WAVES: Dictionary[StringName, float] = {&"level/waves_set": 1.0, &"brute/slam_close": 1.0, &"run/structure": 0.0}
const NO_PISTON := {&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0}
## Rules 8d.21 (task 13, R-68): the code's defaults of the drum's loop the acceptance
## written before runs without - the grab on, the bonus of psychosis 0.5.
const LEGACY_8D: Dictionary[StringName, float] = {&"grab/enabled": 1.0, &"psychosis/bonus_max": 0.5}
## Rules 8ya-a.1-5 (task 22, D-073): the psychosis with its floor by default - no base from the
## modules, rests and bosses down to the floor (a clean shot +3 before §8яу.7, task 50: none now). The acceptance written before runs on
## the old model whole (game-developer: psychosis/floor_mode 0 - rest_share, breakdown_after, the
## last boss's nought) and the old base 3 / 8 (its own knobs, 0 at any floor_mode); the tests of
## 8ya-a name them. Pinned once the code has the floor's knob.
const LEGACY_22: Dictionary[StringName, float] = {
	&"psychosis/floor_mode": 0.0, &"psychosis/base_normal": 3.0, &"psychosis/base_handmade": 8.0,
}
const PSY_22 := "&\"psychosis/floor_mode\":"
## Rules 8zh.4 (task 14): the brute's size as the acceptance before it measured him.
const LEGACY_14: Dictionary[StringName, float] = {&"brute/scale": 1.0, &"elite/brute_scale": 1.2}
const BRUTE_14 := "&\"elite/brute_scale\":"
## Rules 8z (task 15): the run's basement - game-developer2's line.
const BASEMENT_15 := "&\"run/basement\":"
## Rules 8л.4 (task 17): meta/perks 1 by default - the permanent purchases, no one-run buys,
## the pool of four; game-developer's marker. The acceptance of the one-run buys (it names
## their knobs) runs on 0, all as before 8л; so does a test with `legacy_perks` on.
const PERKS_17 := "§8л-data"
## Rules 8н.8-9 (task 19, D-056): a new game's first run opens in an empty basement and
## the hall (story/intro 1); a death goes into the basement with a summary, no end screen
## (run/end_screen 0). The acceptance written before runs on 0 and 1; pinned once the
## code names each knob. Rules 8о.4-5 (task 20, dcf0230): the Trio's entry before her fight
## (boss/intro 1) - the acceptance written before starts her fight at once (0).
const LEGACY_19: Dictionary[StringName, float] = {&"story/intro": 0.0, &"run/end_screen": 1.0, &"boss/intro": 0.0}
const ONE_RUN_BUYS: Array[StringName] = [&"meta/shop", &"meta/module_price", &"meta/hp_price", &"meta/purchases"]
## Every action a player can press in a fight (the host keys F1-F4 are out of scope).
const FIGHT_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin", &"interact",
]
const MOVES: Dictionary[StringName, Vector3] = {
	&"move_left": Vector3.LEFT, &"move_right": Vector3.RIGHT,
	&"move_up": Vector3.FORWARD, &"move_down": Vector3.BACK,
}
## The Numbers table of the rules (and the numbers of sections 1-8 it names).
const RULES: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/misfire_per_strong": 0.1,
	## 3 and 8 before 8ya-a.1 (task 22): 0 with the floor (test_qa_numbers reads RULES_22).
	&"psychosis/base_normal": 3.0,
	&"psychosis/base_handmade": 8.0,
	## §8яу.1 (task 50): no cursed chamber - psychosis/per_glitch and black_recharge_low/high gone.
	&"psychosis/glitch_mid": 40.0,
	&"psychosis/glitch_high": 70.0,
	## Rules 8d.21 and the Numbers table (task 13, fed4dcc): 0 by default (0.5 the old
	## presets', §5.4 - the acceptance written before keeps it, LEGACY_8D).
	&"psychosis/bonus_max": 0.0,
	&"rest/psychosis_relief": 25.0,
	&"level/elites": 3.0,
	&"loot/module_chance": 0.6,
	&"drum/start_modules": 3.0,
	&"drum/peek": 0.0,
	&"drum/mode": 0.0,
	&"drum/enabled": 1.0,
	&"player/max_hp": 120.0,  # 100 before task 32 T1 (the author's balance, §8в.15)
	&"player/speed": 7.0,
	## Rules 1.2 as 8g.13 (task 12, 78ea5df) changed it: 3.5 m in 0.2 s (was 22 and 0.16).
	&"player/dash_speed": 17.5,
	&"player/dash_duration": 0.2,
	&"player/dash_cooldown": 0.6,
	&"player/hurt_invuln": 0.0,
	&"player/casing_invuln": 0.6,
	&"room/heal": 0.0,
	&"level/heal": 25.0,
	&"rest/heal": 30.0,
	&"run/start_level": 1.0,
	&"fists/damage": 10.0,
	&"fists/finisher_damage": 15.0,
	&"fists/range": 2.2,
	&"fists/arc_deg": 110.0,
	&"fists/interval": 0.28,
	&"fists/combo_window": 0.6,
	&"fists/finisher_recovery": 0.45,
	&"fists/knockback": 3.0,
	&"fists/finisher_knockback": 12.0,
	&"grab/range": 2.2,
	&"grab/arc_deg": 160.0,
	&"grab/miss_cooldown": 0.4,
	&"grab/move_scale": 0.7,
	&"grab/hold_max": 2.5,
	&"grab/break_cooldown": 1.0,
	# D-040 (rules 2.9): the limits of the grab, on by default.
	&"grab/break_push": 6.0,
	&"grab/break_open": 0.4,
	&"grab/cooldown": 3.0,
	&"grab/hold_bar": 1.0,
	&"throw/damage": 25.0,
	&"throw/distance": 6.0,
	&"throw/speed": 18.0,
	&"throw/hit_knockback": 8.0,
	&"throw/knockdown": 1.0,
	&"shaft/min_speed": 6.0,
	&"enemy/knockback_friction": 30.0,
	&"drum/spin_cooldown": 3.0,
	&"psychosis/start_accumulated": 0.0,
	## §8яу.1: no blindness after the cursed shot (glitch/blind_sec gone).
	## §8яу.1 (task 50): the glitches' shock and rage gone with them (glitch/shock_*, glitch/enrage_*).
	&"creep/hp": 30.0,
	&"creep/speed": 6.6,
	&"creep/damage": 8.0,
	&"creep/attack_range": 2.0,
	&"creep/windup": 0.4,
	&"creep/lunge_speed": 12.0,
	&"creep/lunge_duration": 0.2,
	&"creep/hit_range": 1.6,
	&"creep/hit_arc_deg": 100.0,
	&"creep/recovery": 0.4,
	&"creep/stagger": 0.3,
	&"brute/hp": 120.0,
	## Rules 7 D-041: 0.9 of the creep's walk (was 5).
	&"brute/speed": 6.0,
	&"brute/damage": 25.0,
	&"brute/attack_range": 3.0,
	&"brute/telegraph": 0.8,
	&"brute/slam_radius": 3.2,
	&"brute/recovery": 0.8,
	&"brute/knockback_scale": 0.25,
	# The healer of D-039 (rules 7); its beam replaced by an aura (§8як.18, test_qa_aura28).
	&"support/hp": 35.0,
	&"support/speed": 4.9,
	&"support/keep_min": 6.0,
	&"support/keep_max": 9.0,
	&"elite/hp_scale": 2.0,
	## Rules 7 as task 6 changed it (D-043): x1.2 (was 1.15).
	&"elite/size_scale": 1.2,
	&"wave/timeout": 45.0,
	&"wave/spawn_telegraph": 0.7,
	&"mod/wave_radius": 4.5,
	&"mod/wave_damage": 30.0,
	&"mod/wave_knockback": 14.0,
	&"mod/ram_distance": 7.0,
	&"mod/ram_duration": 0.27,
	&"mod/ram_width": 1.6,
	&"mod/ram_damage": 30.0,
	&"mod/ram_knockback": 10.0,
	&"mod/uppercut_arc_deg": 120.0,
	&"mod/uppercut_range": 3.0,
	&"mod/uppercut_damage": 15.0,
	&"mod/uppercut_stun": 1.0,
	&"mod/chain_targets": 4.0,
	&"mod/chain_damage": 35.0,
	&"mod/chain_first_range": 7.0,
	&"mod/chain_jump_range": 5.0,
	&"mod/chain_stun": 0.3,
	&"mod/arson_length": 5.0,
	&"mod/arson_width": 3.0,
	&"mod/arson_sec": 3.0,
	&"mod/arson_tick_damage": 3.0,
	&"mod/arson_tick_sec": 0.25,
	&"mod/stim_heal": 30.0,
	&"mod/casing_hits": 2.0,
	&"mod/heartburst_radius": 7.0,
	&"mod/heartburst_damage": 60.0,
	&"mod/heartburst_knockback": 16.0,
	## §8яу.3 (task 50): «Синтез» overclocked always - its +10 is psychosis/overclock_shot's (mod/heartburst_psychosis gone).
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
	&"mod/rewind_sec": 3.0,
	## Rules 8g.15 (task 12): 60 ms and 100 ms (was 0.04 and 0.09).
	&"feel/punch_stop": 0.06,
	&"feel/finisher_stop": 0.10,
	&"feel/kill_stop": 0.09,
	&"feel/throw_hit_stop": 0.1,
	&"feel/drum_stop": 0.06,
	&"feel/player_hit_stop": 0.12,
	&"feel/punch_shake": 0.15,
	&"feel/finisher_shake": 0.35,
	&"feel/kill_shake": 0.3,
	&"feel/throw_hit_shake": 0.4,
	&"feel/drum_shake": 0.3,
	&"feel/glitch_shake": 0.5,
	&"feel/player_hit_shake": 0.5,
}
## Section 4: which modules are strong and which handmade.
const STRONG: Array[StringName] = [&"uppercut", &"heartburst", &"rage", &"rewind"]
const HANDMADE: Array[StringName] = [&"ram", &"arson", &"heartburst"]
## Section 4: the titles the caption shows.
const TITLES_4: Dictionary[StringName, String] = {
	&"wave": "Ударная волна", &"ram": "Таран", &"uppercut": "Апперкот",
	&"chain": "Цепной разряд", &"arson": "Поджог", &"stim": "Стимулятор",
	&"casing": "Кожух", &"heartburst": "Взрыв сердца", &"rage": "Ярость",
	&"rewind": "Перемотка",
}
## Rules 8b.23 (task 8) and the catalog: no working names - the seven modules of the
## pool by the catalog; the ram, the uppercut, the stim, the rage and the rewind keep
## theirs.
const TITLES_CATALOG: Dictionary[StringName, String] = {
	&"wave": "Импульс Гарина", &"lunge": "Стриж", &"stun": "Помеха",
	&"heartburst": "Синтез Корчатова", &"chain": "Разрядник", &"arson": "Керогаз",
	&"casing": "Панцирь", &"ram": "Таран", &"uppercut": "Апперкот",
	&"stim": "Стимулятор", &"rage": "Ярость", &"rewind": "Перемотка",
}
## The titles the game shows: the catalog's once the code names them (game-developer2's
## part A of task 8), section 4's till then.
var TITLES: Dictionary[StringName, String] = TITLES_CATALOG if _catalog_titles_in_code() else TITLES_4


## A test's own meta file (MetaStore.path) - one per process. user:// is one folder
## for every copy of the project (it is named by the project), and the gates of three
## sessions run the same suites at once: a fixed name let one run's file be rewritten
## by another's, and a purchase failed (task 12, test_qa_augments).
static func qa_meta_path(name: String) -> String:
	return "user://qa_meta_%s_%d.cfg" % [name, OS.get_process_id()]


static func _catalog_titles_in_code() -> bool:
	return FileAccess.get_file_as_string("res://drum/module_db.gd").contains("Импульс Гарина")


## Game time: the sum of the physics steps. Hit-stop slows it, a pause stops it.
class GameClock:
	extends Node

	var now: float = 0.0

	func _physics_process(delta: float) -> void:
		now += delta


var main: Node
var player: Player
var director: RunDirector
var waves: WaveDirector
var drum: DrumController
var effects: ModuleEffects
## The drum's glitches (§6) - nothing fires one since §8яу.1 (task 50); a Node, not its class, so this
## base compiles once the class is gone.
var glitches: Node
var arena: Arena
var overlay: RunOverlay
var clock: GameClock

## What the game announced during the test.
var captions: PackedStringArray = []
var fired: Array[Dictionary] = []
var denied: int = 0
var spun: int = 0
## Game time of every punch thrown.
var swings: PackedFloat64Array = []
## {enemy, amount, kind, tag, knockback, t} of every hit the player's side landed.
var enemy_hits: Array[Dictionary] = []
## {enemy, kind, tag, t} of every enemy death.
var deaths: Array[Dictionary] = []
## Untyped: they are asked about enemies that are freed by then.
var fell: Array = []
var player_hits: Array[HitInfo] = []
var grab_ends: PackedStringArray = []
var throw_hits: Array = []
var doors_taken: PackedStringArray = []
var healed: PackedFloat64Array = []
var resolved: PackedStringArray = []
var elites_spawned: Array = []

var _base_saved: Dictionary[StringName, float] = {}
var _listening: bool = false
## Base values of every registered key when the test began: the game itself
## edits base values (a session switch, «Сбросить»), finish() puts them back.
var _base_snapshot: Dictionary[StringName, float] = {}
## Static state of the scene's classes that outlives a scene and must not leak.
var _saved_label: String = ""
var _saved_config_path: String = ""
var _snapshot_taken: bool = false
## Seeds the run director asked to restart with (catch_restarts()).
var restarts: Array[int] = []
## start_main() sets `drum/preset` -1 (the drum as before) unless this is off or
## the knobs name a preset.
var legacy_drum := true
## start_main() sets wave set 1 and the brute's close circle unless this is off or
## the knobs name them.
var legacy_waves := true
## Rules 8d.21 (task 13): the game as it comes with no config - start_main() pins none
## of the values of the acceptance written before (the drum, the waves, the rewards,
## the grab); only the screen before the climb is skipped.
var code_defaults := false
## Rules 8л.4 (task 17): start_main() runs the test on meta/perks 0 - all as before 8л.
var legacy_perks := false


## Augments.draw_offer called by its parameters' names, whatever their order: task 50's shim (its
## second parameter, the cursed chamber's unseal count) gone or not. `named`: drum, rng, count,
## active_pool, leading, slots, overclock_chance, overclocked (all of them, typed as the method takes).
static func draw_offer(named: Dictionary) -> Array[StringName]:
	var script := load("res://drum/augments.gd") as GDScript
	var args: Array = []
	for method: Dictionary in script.get_script_method_list():
		if String(method["name"]) != "draw_offer":
			continue
		for param: Dictionary in method["args"]:
			# A parameter not named here is the old unseal count: no seal any more (§8яу.1).
			args.append(named.get(String(param["name"]), 0))
		break
	var out: Array[StringName] = []
	out.assign(script.callv(&"draw_offer", args))
	return out


# --- the scene ---------------------------------------------------------------------

## Starts res://main.tscn with `run_seed`; `knobs` are set before it is built.
func start_main(run_seed: int, knobs: Dictionary = {}) -> void:
	release_all()
	keyboard_device()
	var first_scene := not _snapshot_taken
	if first_scene:
		_snapshot_taken = true
		_saved_label = RunLog.player_label
		_saved_config_path = Tuning.config_path
	# Rules 3a: `drum/preset` 1 («Шаг 1») by default since the autonomous run 1;
	# -1 is the drum as before (drum/mode and drum/peek; the knobs' own numbers,
	# 10 s, 3 s, 0.6 since Q-15 was fixed in 9281b53). The acceptance written before
	# 3a runs on -1; a test of 3a sets its preset. The preset goes into the base
	# value, as the F1 panel puts it: the session line reads the base.
	if legacy_drum and not code_defaults and not knobs.has(&"drum/preset"):
		if not _base_saved.has(&"drum/preset"):
			_base_saved[&"drum/preset"] = Tuning.base(&"drum/preset", DrumController.TUNING[&"drum/preset"])
		Tuning.set_value(&"drum/preset", -1.0)
	# Rules 8 D-041: wave set 3 by default since the autonomous run 1 (set 1 before,
	# kept as it was); rules 7 D-041: the brute's close circle off (brute/slam_close
	# 0, 1 brings back D-038). The acceptance written before runs on set 1 and the
	# circle; the tests of D-041 name their set and their circle.
	if legacy_waves and not code_defaults:
		for key: StringName in LEGACY_WAVES:
			if not knobs.has(key):
				_legacy(key, LEGACY_WAVES[key])
	# Rules 8a.14a (918a409): a tier's run opens with the screen «Перед подъёмом» and
	# waits for an answer; the tests skip it unless they name `meta/shop` themselves.
	if not knobs.has(&"meta/shop"):
		_legacy(&"meta/shop", 0.0)
	# Rules 8л.4 (task 17): the one-run buys only on meta/perks 0.
	if not knobs.has(&"meta/perks") and code_holds(PERKS_17):
		var old := legacy_perks
		for key: StringName in ONE_RUN_BUYS:
			old = old or knobs.has(key)
		if old:
			_legacy(&"meta/perks", 0.0)
	# Rules 8z.3 (task 15, D-051): a run opens in the basement (run/basement 1), its door
	# up to room 1. The acceptance written before starts in room 1 (or «Перед подъёмом»
	# when it names meta/shop); the tests of 8z name run/basement. Pinned once the code
	# has the knob (game-developer2's line), whatever code_defaults says.
	if not knobs.has(&"run/basement") and code_holds(BASEMENT_15):
		_legacy(&"run/basement", 0.0)
	# Rules 8н.8-9 (task 19): in a clean user:// every test is a new game's first start -
	# the empty basement, the hall, no end screen. The acceptance written before keeps the
	# three there from the first start and its end screen; the tests of 8н name the knobs.
	# Whatever code_defaults says, as the basement.
	for key: StringName in LEGACY_19:
		if not knobs.has(key) and code_holds("\"%s\"" % key):
			_legacy(key, LEGACY_19[key])
	# Rules 8b (task 8): `run/rewards` 1 by default - the rewards, the augments and the
	# drum of 8b at the presets 3 and 4A. The acceptance written before runs on 0 (the
	# rewards of 8a and the drum of 3a as they were); the tests of 8b name it.
	if not knobs.has(&"run/rewards") and not code_defaults:
		_legacy(&"run/rewards", 0.0)
	# Rules 8d.21 (task 13, R-68): the drum's loop the code's default - the grab off
	# (`grab/enabled` 0), no bonus of psychosis (`psychosis/bonus_max` 0). The acceptance
	# written before runs with them as they were (1 and 0.5), not a hybrid nobody plays;
	# the tests of the loop and of 8d name them. Base values, as the drum's preset: the
	# F1 panel's edits in a test (edit_base) still take.
	if not code_defaults:
		for key: StringName in LEGACY_8D:
			if not knobs.has(key):
				_legacy_base(key, LEGACY_8D[key])
	# Rules 8zh.4 (task 14, D-050): the brute x1.2 by default and the elite brute x1.15
	# more, his body, paths and zones with his model. The acceptance written before
	# measures him at 1 (3.2 / 1.6 / 0.65) and his elite's model at x1.2 (D-043; his
	# body grows with it now - no knob keeps the old elite's body at 1); the tests of
	# 8zh name his scale. Pinned once the code has the knobs (game-developer2's line).
	if not code_defaults and code_holds(BRUTE_14):
		for key: StringName in LEGACY_14:
			if not knobs.has(key):
				_legacy_base(key, LEGACY_14[key])
	# Rules 8ya-a (task 22, D-073): the psychosis's floor the code's default; the acceptance
	# written before keeps the old model and base (LEGACY_22). Base values, as LEGACY_8D.
	if not code_defaults and code_holds(PSY_22):
		for key: StringName in LEGACY_22:
			if not knobs.has(key):
				_legacy_base(key, LEGACY_22[key])
	for key: StringName in knobs:
		knob(key, knobs[key])
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", run_seed)
	main = MAIN_SCENE.instantiate()
	add_node(main)
	if first_scene:
		# After the scene is in: its scripts have registered their keys by now.
		_base_snapshot = {}
		for key in Tuning.keys():
			_base_snapshot[key] = Tuning.base(key, 0.0)
	clock = GameClock.new()
	add_node(clock)
	player = main.get(&"player")
	director = main.get(&"director")
	waves = main.get(&"waves")
	drum = main.get(&"drum")
	effects = main.get(&"effects")
	glitches = main.get(&"glitches")
	arena = main.get(&"arena")
	overlay = main.get(&"overlay")
	_listen()
	await physics_frames(2)


## A value of the acceptance written before the autonomous run 1: under its own
## source, before the test's knobs, so a knob (the last SET) wins over it and
## unknob() does not take it away.
func _legacy(key: StringName, value: float) -> void:
	Tuning.add_modifier(StringName(LEGACY_PREFIX + String(key)), key, Tuning.Op.SET, value)


## A value of the acceptance written before, as a base value (the F1 panel's way);
## finish() puts the base back. A key nobody has read yet is registered with the
## code's own default (Tuning.base registers its fallback as the default).
func _legacy_base(key: StringName, value: float) -> void:
	if not _base_saved.has(key):
		_base_saved[key] = Tuning.base(key, _code_default(key))
	Tuning.set_value(key, value)


static func _code_default(key: StringName) -> float:
	if Grab.TUNING.has(key):
		return Grab.TUNING[key]
	if Psychosis.DEFAULTS.has(key):
		return Psychosis.DEFAULTS[key]
	# Rules 8ya-a (task 22): the floor's knobs (psychosis/floor_mode 1) - without this a key
	# nobody had read came back as 0 and stayed so for the tests after (game-developer's find).
	if PsychosisLoop.TUNING.has(key):
		return PsychosisLoop.TUNING[key]
	if DrumController.TUNING.has(key):
		return DrumController.TUNING[key]
	# The enemies' tables (the brute's scale, the elites'): read by name.
	for path: String in ["res://enemies/brute.gd", "res://enemies/enemy.gd"]:
		for value: Variant in (load(path) as GDScript).get_script_constant_map().values():
			if value is Dictionary and (value as Dictionary).has(key):
				return float((value as Dictionary)[key])
	return 0.0


## Rules 8n.15b, 8e.3: the hints follow the last input's device (Settings.last_device). A test
## that sends a gamepad's events leaves it «gamepad» for every test after it (game-developer's
## find: test_resident_events -> test_ui_overlay); each scene starts and ends on the keyboard.
func keyboard_device() -> void:
	var settings := tree.root.get_node_or_null(^"Settings")
	if settings != null and &"last_device" in settings:
		settings.set(&"last_device", &"keyboard")


## Ends a test: input released, the scene freed, knobs and the pause and time put back.
func finish() -> void:
	release_all()
	keyboard_device()
	_unlisten()
	tree.paused = false
	if is_instance_valid(main):
		main.queue_free()
	main = null
	await frames(2)
	Tuning.remove_modifiers_with_prefix(KNOB_PREFIX)
	Tuning.remove_modifiers_with_prefix(LEGACY_PREFIX)
	if _snapshot_taken:
		_snapshot_taken = false
		for key: StringName in _base_snapshot:
			if not is_equal_approx(Tuning.base(key, _base_snapshot[key]), _base_snapshot[key]):
				Tuning.set_value(key, _base_snapshot[key])
		RunLog.player_label = _saved_label
		Tuning.config_path = _saved_config_path
	# Last: a value edited before the first scene was in the snapshot already.
	for key: StringName in _base_saved:
		Tuning.set_value(key, _base_saved[key])
	_base_saved.clear()
	RunOverlay.pending_session_caption = ""
	DebugHud.panel_open = false
	Engine.time_scale = 1.0
	# Rules 5.6: psychosis and rage live in the run; a scene that is gone leaves nothing.
	for key: StringName in [&"player/damage_scale", &"player/damage_taken_scale", &"fists/damage_scale"]:
		check(not Tuning.has_modifiers(key), "§5.6 the finished run leaves no modifier on `%s`" % key)


## Sets `key` for this test (a Tuning modifier of its own); finish() takes it off.
func knob(key: StringName, value: float) -> void:
	var source := StringName(KNOB_PREFIX + String(key))
	Tuning.remove_modifiers(source)
	Tuning.add_modifier(source, key, Tuning.Op.SET, value)


func unknob(key: StringName) -> void:
	Tuning.remove_modifiers(StringName(KNOB_PREFIX + String(key)))


## Edits the base value the way the F1 panel does; finish() puts the old one back.
func edit_base(key: StringName, value: float) -> void:
	if not _base_saved.has(key):
		_base_saved[key] = Tuning.base(key, RULES.get(key, value))
	Tuning.set_value(key, value)


## Hit-stop off (rules 11, not under test here): game time runs with the frames.
func no_hit_stop() -> void:
	knob(&"feel/hit_stop_scale", 1.0)


# --- input -------------------------------------------------------------------------

func hold(action: StringName) -> void:
	Input.action_press(action)


func release(action: StringName) -> void:
	Input.action_release(action)


func release_all() -> void:
	for action in FIGHT_ACTIONS:
		Input.action_release(action)
	Input.action_release(&"pause")


## One press of `action`: seen by the game on the second tick, then let go.
## Rules 8н.14 (task 19): the dialogue's window - game-developer2's BasementTalk (the group
## &"basement_talk"). After the E that opened a talk: E through its lines (E on one still
## typing shows it whole) to the choice line «E — …»; true there, false when no talk or
## not reached. With no dialogue's window in the code (§8и.3's panel shows the choice at
## once), at once.
const TALK_19 := "func at_choice("


func to_the_choice(max_presses: int = 16) -> bool:
	if not code_holds(TALK_19):
		return true
	for i in max_presses:
		var talk := tree.get_first_node_in_group(&"basement_talk")
		if talk == null:
			return false
		if bool(talk.call(&"at_choice")):
			return true
		await tap(&"interact")
		await game_seconds(0.1)
	return false


func tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)


## The move key closest to `direction` (flat).
static func move_action(direction: Vector3) -> StringName:
	var best := &"move_up"
	var best_dot := -INF
	for action: StringName in MOVES:
		var dot := MOVES[action].dot(direction)
		if dot > best_dot:
			best_dot = dot
			best = action
	return best


func aim(direction: Vector3) -> void:
	player.set_aim_override(Vector3(direction.x, 0.0, direction.z))


func aim_at(point: Vector3) -> void:
	aim(point - player.global_position)


func place_player(at: Vector3) -> void:
	player.teleport(at)


## Ticks until `seconds` of game time have passed.
func game_seconds(seconds: float) -> void:
	var left := seconds - 0.0001
	var guard := 0
	while left > 0.0 and guard < 100000:
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
		guard += 1


## What a frame of a wait counts, from the clock's reading `was` before it: the clock's step - or, while the
## game is paused (a screen up: an event's choice, a cutscene, the comic, the ending; its clock stands), a
## frame's TICK, the screen's own time. Before 6a2902a such a wait ran to its guard (100000 frames: passed
## through the pause silently); 6a2902a failed it at its first frame (game-developer's chunk 1: ending21,
## event_swaps30, intro27).
func wait_step(was: float) -> float:
	var step := clock.now - was
	return step if step > 0.0 else (TICK if tree.paused else 0.0)


# --- enemies -----------------------------------------------------------------------

## Clears the room of its waves: no more waves come, the director stays in the fight.
func stage() -> void:
	waves.stop()
	await physics_frames(1)


## A real enemy of `role` at `at`. `chase`: it hunts the player; otherwise it has no
## target and stands (it still takes hits, knockback, stuns). It counts as a live
## enemy of the room, so the drum works while it lives.
func spawn(role: StringName, at: Vector3, chase: bool = false, elite: bool = false) -> Enemy:
	var enemy: Enemy = ROLE_SCENES[role].instantiate()
	enemy.setup(player if chase else null, arena.nav)
	if elite:
		enemy.make_elite()
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	else:
		failures.append("QA harness: WaveDirector._track() is gone, staged enemies are not counted")
	return enemy


func kill(enemy: Node3D, kind: StringName = HitInfo.KIND_MELEE) -> void:
	if not is_instance_valid(enemy):
		return
	var health := enemy.get_node(^"Health") as Health
	health.invulnerable = false
	health.apply_hit(HitInfo.make(health.hp + 10000.0, kind, player))


## Kills everything of the room that is past its spawn mark, wave after wave,
## until the room is no longer fought.
func clear_room(max_sec: float = 30.0) -> void:
	var left := max_sec
	while director.state == RunDirector.State.FIGHT and left > 0.0:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
	if director.state == RunDirector.State.FIGHT:
		failures.append("QA harness: the room %s was not cleared in %s s" % [room_label(), max_sec])


func room_label() -> String:
	if director == null or director.run == null:
		return "?"
	return "%d·%d" % [director.run.level, director.run.room]


## The open door of `kind`, or null.
func door_of(kind: StringName) -> Door:
	for door in arena.get_doors():
		if door.is_open() and door.kind == kind:
			return door
	return null


## Walks into the open door of `kind` with real input: stands in front of it and
## holds the move key that points into the wall until the door takes the player
## (at most `limit` seconds). True when the door was taken.
func walk_through(kind: StringName, limit: float = 2.0) -> bool:
	var door := door_of(kind)
	if door == null:
		failures.append("no open door `%s` in %s" % [kind, room_label()])
		return false
	var inward := door.global_basis.z
	place_player(door.get_entry_point() + inward * 1.5)
	await physics_frames(1)
	var taken_before := doors_taken.size()
	var action := move_action(-inward)
	hold(action)
	var left := limit
	while doors_taken.size() == taken_before and left > 0.0:
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
	release(action)
	# The next room is built a moment later (deferred).
	await physics_frames(3)
	if doors_taken.size() == taken_before:
		failures.append("the door `%s` of %s did not take the player in %s s" % [kind, room_label(), limit])
		return false
	return true


## True when a caption of `kind` was shown whose text starts with `head`. The
## head word is the rule («ОСЕЧКА», «СБОЙ», a module's name); what follows it
## («ОСЕЧКА · пусто») is detail the suites do not pin.
func has_caption(head: String, kind: StringName = &"", from: int = 0) -> bool:
	for i in range(from, captions.size()):
		var parts := captions[i].split("|")
		if parts[0].begins_with(head) and (kind == &"" or parts[parts.size() - 1] == String(kind)):
			return true
	return false


## True when a caption of `kind` was shown whose text contains every one of `parts`.
func has_caption_with(parts: PackedStringArray, kind: StringName = &"") -> bool:
	for entry in captions:
		var pieces := entry.split("|")
		if kind != &"" and pieces[pieces.size() - 1] != String(kind):
			continue
		var all := true
		for part in parts:
			all = all and pieces[0].contains(part)
		if all:
			return true
	return false


## The life of `enemy` as a number (0 when it is gone).
static func hp_of(enemy: Variant) -> float:
	if not is_instance_valid(enemy):
		return 0.0
	var node: Node = enemy
	return (node.get_node(^"Health") as Health).hp


## Hits landed on `enemy` since `from` (an index into enemy_hits).
func hits_on(enemy: Variant, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(from, enemy_hits.size()):
		if enemy_hits[i]["enemy"] == enemy:
			out.append(enemy_hits[i])
	return out


## Damage of the hits landed on `enemy` since `from`.
func damage_on(enemy: Variant, from: int = 0) -> float:
	var total := 0.0
	for hit in hits_on(enemy, from):
		total += hit["amount"]
	return total


## The bonus of psychosis by the rules (5.4): bonus_max * psychosis / 100.
static func rules_bonus(psychosis: float, bonus_max: float = 0.5) -> float:
	return bonus_max * psychosis / 100.0


## Psychosis base by the rules (5.2): 3 per ordinary module, 8 per handmade one.
static func rules_base(ids: Array[StringName]) -> float:
	var total := 0.0
	for id in ids:
		total += 8.0 if HANDMADE.has(id) else 3.0
	return total


static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the interface: real events ------------------------------------------------------

## Takes the restarts of the run away from the scene (it would reload the tree's
## current scene): the seeds asked for go to `restarts`; reload() plays the part
## of the scene reload.
## Whether a game script (not a test) holds `key` as a table entry `&"key":` -
## the knob's default where its code lives, not a mention (the F1 panel names
## knobs before their code comes). A test of rules whose code has not come yet
## asks awaits() first and, when no script holds its knob, says PENDING and ends
## green (QA convention for the autonomous run
## of 1.12.2026: the acceptance is written before the code). Not static: a
## script with a static variable is kept till the exit with all it preloads, and
## the gate's compile step reports the leak.
var _game_sources: Dictionary[String, String] = {}
## Rules 8н.13: the table of strings; 8н.15б: the loop's default keys its «{name}» show.
const STRINGS := "res://text/strings.csv"
const DEFAULT_KEYS := {
	"interact": "E", "punch": "ЛКМ", "grab": "ПКМ", "dash": "пробел", "drum_click": "Q",
	"drum_fire": "F", "drum_spin": "R", "pause": "Esc", "move": "WASD", "aim": "мышь",
}


func code_mentions(key: String) -> bool:
	return code_holds("&\"%s\":" % key)


## A knob's value as the game has it, NAN while the game has not read the key - never registering it:
## Tuning.f(key, fallback) on a key nobody read makes the fallback its default for the whole run
## (game-developer2, task 31: a test's Tuning.f(&"t2boss/speed", -1.0) before the Brigade read it ran the
## Brigade at 0.05).
static func game_knob(key: StringName) -> float:
	return Tuning.f(key, 0.0) if Tuning.has_key(key) else NAN


## Rules 8н.13 (task 19): a constant of the game's interface as the screen shows it - a key
## of the table of strings through game-developer2's Strings.of(), the text as it is
## while the code has no Strings (res://text/strings.gd).
const STRINGS_SCRIPT := "res://text/strings.gd"


static func ui_text(value: Variant) -> String:
	if value is StringName and ResourceLoader.exists(STRINGS_SCRIPT):
		return String((load(STRINGS_SCRIPT) as GDScript).call(&"of", value))
	return String(value) if value != null else ""


## Whether a game script (not a test) holds `text` as it is.
func code_holds(text: String) -> bool:
	if _game_sources.is_empty():
		var dirs: Array[String] = ["res://"]
		while not dirs.is_empty():
			var dir: String = dirs.pop_back()
			if dir.begins_with("res://tests") or dir.begins_with("res://.godot") or dir.begins_with("res://addons"):
				continue
			for sub in DirAccess.get_directories_at(dir):
				dirs.append(dir.path_join(sub))
			for file in DirAccess.get_files_at(dir):
				if file.ends_with(".gd"):
					var path := dir.path_join(file)
					_game_sources[path] = FileAccess.get_file_as_string(path)
		# Rules 8н.13 (task 19): the player's texts move into the table of strings - the
		# markers of the interface's words read there too; its «{interact} — …» as the
		# default keys show it (8н.15б's table).
		if FileAccess.file_exists(STRINGS):
			var table := FileAccess.get_file_as_string(STRINGS)
			_game_sources[STRINGS] = table
			for key: String in DEFAULT_KEYS:
				table = table.replace("{%s}" % key, DEFAULT_KEYS[key])
			_game_sources[STRINGS + " (default keys)"] = table
	for path in _game_sources:
		if _game_sources[path].contains(text):
			return true
	return false


## True when the game's code holds the knob `key`; else prints PENDING with `what`.
func awaits(key: String, what: String) -> bool:
	return awaits_text("&\"%s\":" % key, what)


## True when the game script at `path` holds `text`; else PENDING with `what`.
func awaits_in(path: String, text: String, what: String) -> bool:
	code_holds("")
	if _game_sources.get(path, "").contains(text):
		return true
	pending("%s - awaits `%s` in %s" % [what, text, path.get_file()])
	return false


## True when a game script holds `text`; else prints PENDING with `what` and
## makes its one check (the runner fails a test with none): the code lacks it.
func awaits_text(text: String, what: String) -> bool:
	if code_holds(text):
		return true
	pending("%s - awaits `%s` in the game's code" % [what, text])
	return false


## A test that cannot run yet: prints PENDING and makes one passing check.
func pending(why: String) -> void:
	print("PENDING %s" % why)
	check(true, "PENDING %s" % why)


func catch_restarts() -> void:
	restarts = []
	if director.restart_requested.is_connected(main.restart):
		director.restart_requested.disconnect(main.restart)
	director.restart_requested.connect(_on_restart_requested)


func _on_restart_requested(run_seed: int) -> void:
	restarts.append(run_seed)


## What main.restart() does, for a scene that is not the tree's current one: the
## scene goes, a new one comes with `run_seed`. Knobs, base values and the static
## state of the classes (a pending session caption, the player label) survive.
## A test that knobs a key the legacy pins hold names its `knobs` again: the pins
## are laid anew at each start and the last SET wins.
func reload(run_seed: int, knobs: Dictionary = {}) -> void:
	release_all()
	_unlisten()
	tree.paused = false
	if is_instance_valid(main):
		main.queue_free()
	main = null
	await frames(2)
	await start_main(run_seed, knobs)


## A key on the keyboard, pressed and let go (`physical` is the key's place).
func press_key(code: Key) -> void:
	key_event(code, true)
	await frames(1)
	key_event(code, false)
	await frames(1)


func key_event(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


## A gamepad button, pressed and let go.
func press_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await frames(1)


## Where the middle of `control` is in window coordinates.
static func screen_point(control: Control) -> Vector2:
	var in_viewport := control.get_global_transform_with_canvas() * (control.size * 0.5)
	return control.get_viewport().get_final_transform() * in_viewport


## A left click of the mouse on the middle of `control`.
func click(control: Control) -> void:
	var at := screen_point(control)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await frames(1)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(event)
		await frames(1)


## Texts of every visible Label and Button under `root`.
static func visible_texts(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node in root.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control is Label:
			out.append((control as Label).text)
		elif control is Button:
			out.append((control as Button).text)
	return out


# --- listening ---------------------------------------------------------------------

func _listen() -> void:
	captions = PackedStringArray()
	fired = []
	denied = 0
	spun = 0
	swings = PackedFloat64Array()
	enemy_hits = []
	deaths = []
	fell = []
	player_hits = []
	grab_ends = PackedStringArray()
	throw_hits = []
	doors_taken = PackedStringArray()
	healed = PackedFloat64Array()
	resolved = PackedStringArray()
	elites_spawned = []
	if _listening:
		return
	_listening = true
	Events.caption_requested.connect(_on_caption)
	Events.drum_fired.connect(_on_fired)
	Events.drum_denied.connect(_on_denied)
	Events.drum_spun.connect(_on_spun)
	Events.player_swung.connect(_on_swung)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_fell.connect(_on_enemy_fell)
	Events.player_hit.connect(_on_player_hit)
	Events.grab_ended.connect(_on_grab_ended)
	Events.throw_hit.connect(_on_throw_hit)
	Events.door_taken.connect(_on_door_taken)
	Events.player_healed.connect(_on_healed)
	Events.module_resolved.connect(_on_resolved)
	Events.elite_spawned.connect(_on_elite)


func _unlisten() -> void:
	if not _listening:
		return
	_listening = false
	Events.caption_requested.disconnect(_on_caption)
	Events.drum_fired.disconnect(_on_fired)
	Events.drum_denied.disconnect(_on_denied)
	Events.drum_spun.disconnect(_on_spun)
	Events.player_swung.disconnect(_on_swung)
	Events.enemy_hit.disconnect(_on_enemy_hit)
	Events.enemy_died.disconnect(_on_enemy_died)
	Events.enemy_fell.disconnect(_on_enemy_fell)
	Events.player_hit.disconnect(_on_player_hit)
	Events.grab_ended.disconnect(_on_grab_ended)
	Events.throw_hit.disconnect(_on_throw_hit)
	Events.door_taken.disconnect(_on_door_taken)
	Events.player_healed.disconnect(_on_healed)
	Events.module_resolved.disconnect(_on_resolved)
	Events.elite_spawned.disconnect(_on_elite)


func _now() -> float:
	return clock.now if is_instance_valid(clock) else 0.0


func _on_caption(text: String, kind: StringName) -> void:
	captions.append("%s|%s" % [text, kind])


func _on_fired(result: Dictionary) -> void:
	var entry := result.duplicate()
	entry["t"] = _now()
	fired.append(entry)


func _on_denied() -> void:
	denied += 1


func _on_spun() -> void:
	spun += 1


func _on_swung() -> void:
	swings.append(_now())


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	enemy_hits.append({
		"enemy": enemy, "amount": hit.amount, "kind": hit.kind, "tag": hit.tag,
		"knockback": hit.knockback, "t": _now(),
	})


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	# "id": who died, still readable once it is freed (two freed objects compare equal - task 31's queue test).
	deaths.append({"enemy": enemy, "id": enemy.get_instance_id() if is_instance_valid(enemy) else 0, "kind": hit.kind, "tag": hit.tag, "t": _now()})


func _on_enemy_fell(enemy: Node3D, _at: Vector3) -> void:
	fell.append(enemy)


func _on_player_hit(hit: HitInfo) -> void:
	player_hits.append(hit)


func _on_grab_ended(_enemy: Node3D, reason: StringName) -> void:
	grab_ends.append(String(reason))


func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	throw_hits.append(victim)


func _on_door_taken(kind: StringName) -> void:
	doors_taken.append(String(kind))


func _on_healed(amount: float) -> void:
	healed.append(amount)


func _on_resolved(id: StringName, action: StringName, chamber: int) -> void:
	resolved.append("%s:%s:%d" % [id, action, chamber])


func _on_elite(enemy: Node3D) -> void:
	elites_spawned.append(enemy)
