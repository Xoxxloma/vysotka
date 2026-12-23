## The boss of tier 1, the Triple-Faced (§7а, D-043): one woman fused of three - the cook, the cleaner, the
## concierge - in three phases (§7а.5): her names, numbers, turns, changes, entrance and finale. Her signals
## and fields in boss_base.gd, her blows in boss_blows.gd and boss_tenants.gd, her death in boss_death.gd.
class_name Boss
extends "res://enemies/boss_blows.gd"

## LUNGE: the cook's «Выпад» (§8яц.6, BossCook; her walk to the hero gone with it).
enum State { IDLE, LUNGE, WINDUP, RECOVERY, GLITCH, FALLING, CHARGE }

const ROLE := &"boss"
const COOK := &"cook"
const CLEANER := &"cleaner"
const CONCIERGE := &"concierge"
const PERSONAS: Array[StringName] = [COOK, CLEANER, CONCIERGE]
## Rules §8н.13: keys of the strings table.
const TITLES: Dictionary[StringName, StringName] = {COOK: &"BOSS_COOK", CLEANER: &"BOSS_CLEANER", CONCIERGE: &"BOSS_CONCIERGE"}
const BOIL := &"boil"
const KNIVES := &"knives"
## The cook's base blow: a series of quick blows of the ladle, then one from above (SLAM) - the ladle sticks in
## the floor.
const LADLE := &"ladle"
const SLAM := &"slam"
const LUNGE := &"lunge"
## The cleaner: the sweep of the mop round her (wet zones after it), the collapse of the ceiling, the general
## cleaning (a charge across the room).
const MOP := &"mop"
const COLLAPSE := &"collapse"
const CHARGE := &"charge"
## The concierge: the keys thrown like a boomerang, the whistle (creeps through the doors), the check of
## documents (a wave of her own and her shield).
const KEYS := &"keys"
const WHISTLE := &"whistle"
const CHECK := &"check"
const ATTACKS: Dictionary[StringName, Array] = {
	COOK: [LADLE, BOIL, KNIVES], CLEANER: [MOP, COLLAPSE, CHARGE], CONCIERGE: [KEYS, WHISTLE, CHECK],
}
## The order of phase 1: the cook, the cleaner, the concierge, round again.
const ORDER: Array[StringName] = [COOK, CLEANER, CONCIERGE]
## The change of persona of §7а.7 is drawn over this long a glitch; a shorter
## one of a later phase draws it faster.
const ANIM_SEC := 1.75
## Her telegraph's outline, thicker than the enemies' (§7а.2).
const RING_WIDTH := 0.2
## Phase 3 draws its change by its own moments (§7а.7): the knob of phase 1 ->
## the knob of phase 3, in seconds of its glitch.
const PHASE3_AT: Dictionary[StringName, StringName] = {
	&"boss/anim_shudder_end": &"boss/anim3_shudder_end",
	&"boss/anim_tool_out": &"boss/anim3_shudder_end",
	&"boss/anim_turn_end": &"boss/anim3_turn_end",
	&"boss/anim_tool_in": &"boss/anim3_tool_in",
	&"boss/anim_eyes_end": &"boss/anim3_tool_in",
}
const REASON_START := &"start"
const REASON_HEALTH := &"health"
const REASON_TIMER := &"timer"
const BOIL_TAG := &"boil"
const LADLE_TAG := &"ladle"
const SLAM_TAG := &"slam"
const BOIL_PUDDLE_TAG := &"boil_puddle"
const WET_TAG := &"wet"
const TENANT_META := &"tenant"
const COMBO_RUN := preload("res://enemies/boss_combos.gd")
const BOILING := preload("res://enemies/boss_boil.gd")
## Her figure - head-drum, tools, animation, lines, voice (boss_figure.gd).
const FIGURE := preload("res://enemies/boss_figure.gd")
const DEATH := preload("res://enemies/boss_death.gd")
const COOK_MOVES := preload("res://enemies/boss_cook.gd")
const GUARDS := preload("res://enemies/boss_guards.gd")
const RUNS := preload("res://enemies/boss_runs.gd")
## Her signs: the word and line over her, the amber of her shield, its wave and her keys.
const SIGNS := preload("res://enemies/boss_signs_look.gd")
const CONCIERGE_MOVES := preload("res://enemies/boss_concierge.gd")  # §8яш.2: her walk and her close answer.

const TUNING: Dictionary[StringName, float] = {
	&"boss/hp": 2700.0,  # §8яу.11: her share of the cursed chamber's damage off.
	&"boss/speed": 3.2,
	## The phases (§7а.5): phase 1 is one turn of `boss/switch_sec_1` a persona in ORDER, a turn ended early at
	## `boss/phase_1_early` and `boss/phase_3_from` of her health; phase 2 - the next either of the other two, turns
	## of `switch_sec_2`; phase 3 at `phase_3_from`, no sooner than the end of phase 2's first turn (§8в.16г), turns
	## of `switch_sec_3_min`-`_max`, her first blow `after_change_3` after a change. Before a change the glitch of
	## psychosis on her body: `glitch_sec_<phase>` stunned, taking x`glitch_damage`. The drum's stun takes
	## `stun_cut` off the time to her change, once a turn, never in phase 1.
	&"boss/phase_1_early": 0.75,
	&"boss/phase_3_from": 0.35,
	&"boss/after_change_3": 0.3,
	&"boss/switch_sec_1": 15.0,
	&"boss/switch_sec_2": 20.0,
	&"boss/switch_sec_3_min": 10.0,
	&"boss/switch_sec_3_max": 12.0,
	&"boss/glitch_sec_1": 1.75,
	&"boss/glitch_sec_2": 1.5,
	&"boss/glitch_sec_3": 0.9,
	&"boss/glitch_damage": 1.5,
	&"boss/stun_cut": 5.0,
	&"boss/recover": 1.0,
	## The cook (§7а.3-4) - quick, presses close: her speed a share of the hero's walk; the ladle's series (3-4
	## blows in an arc before her) and its blow from above (a circle before her; the ladle stuck in the floor after:
	## the window); the boiling water (BossBoil's knobs) and the fan of knives.
	&"boss/cook/speed": 1.0,
	&"boss/cook/ladle_hits_min": 3.0,
	&"boss/cook/ladle_hits_max": 4.0,
	## §8яд.7: the series' first blow after 0.3 s, the rest 0.2 s apart, each with a step of 0.7 m on to the hero
	## (she turns to him between).
	&"boss/cook/ladle_windup": 0.3,
	&"boss/cook/ladle_between": 0.2,
	&"boss/cook/ladle_step": 0.7,
	&"boss/cook/ladle_damage": 5.0,
	&"boss/cook/ladle_arc": 90.0,
	&"boss/cook/ladle_range": 1.9,  # §8ян.8: to the x1.5 ladle's end (2.75 m from her middle)
	## §8ян.8: the ladle's model this many times, not her.
	&"boss/cook/ladle_scale": 1.5,
	&"boss/cook/slam_windup": 0.5,
	&"boss/cook/slam_damage": 10.0,
	&"boss/cook/slam_radius": 1.2,
	&"boss/cook/slam_stuck": 1.0,
	&"boss/cook/knives_windup": 0.5,
	&"boss/cook/knives_count": 7.0,
	&"boss/cook/knives_fan": 70.0,
	&"boss/cook/knives_damage": 6.0,
	&"boss/cook/knives_speed": 18.0,
	&"boss/cook/knives_recover": 0.8,
	## The cleaner (§7а.3-4) - heavy, rare strong blows over an area; a windup is a pair, phase 1 and `_late` for
	## phases 2-3: the sweep of the mop round her (and the wet zones it leaves: damage and a slow, till her change);
	## the collapse of the ceiling (shadows and dust first; a fallen chunk an obstacle for a while); the general
	## cleaning, a charge across the room (two in phases 2-3), stunned when she crashes. Her walk is read by no
	## fight of hers (she never walks).
	&"boss/cleaner/speed": 0.6,
	&"boss/cleaner/sweep_windup": 0.75,
	&"boss/cleaner/sweep_windup_late": 0.6,
	&"boss/cleaner/sweep_radius": 3.5,
	&"boss/cleaner/sweep_damage": 18.0,
	&"boss/cleaner/sweep_push": 12.0,
	&"boss/cleaner/sweep_recover": 0.6,
	&"boss/cleaner/wet_min": 2.0,
	&"boss/cleaner/wet_max": 3.0,
	&"boss/cleaner/wet_radius": 1.5,
	## Her wet zones keep the hero off less than the cook's boiling water (16/s).
	&"boss/cleaner/wet_damage": 4.0,
	&"boss/cleaner/wet_every": 0.5,
	&"boss/cleaner/wet_slow": 0.45,
	## No more wet zones on the floor than this: the oldest dries first.
	&"boss/cleaner/wet_cap": 6.0,
	&"boss/cleaner/collapse_windup": 0.9,
	&"boss/cleaner/collapse_windup_late": 0.8,
	&"boss/cleaner/collapse_min": 6.0,
	&"boss/cleaner/collapse_max": 10.0,
	&"boss/cleaner/collapse_aimed": 3.0,
	&"boss/cleaner/collapse_shadow": 0.6,
	&"boss/cleaner/collapse_every": 0.12,
	## A chunk from one cell of the floor to two or three: radius small or big, 2-3 big ones of them all.
	&"boss/cleaner/collapse_damage": 12.0,
	&"boss/cleaner/collapse_damage_big": 16.0,
	&"boss/cleaner/collapse_radius_min": 0.5,
	&"boss/cleaner/collapse_radius_max": 1.0,
	&"boss/cleaner/collapse_big_radius_min": 1.2,
	&"boss/cleaner/collapse_big_radius_max": 1.5,
	&"boss/cleaner/collapse_big_min": 2.0,
	&"boss/cleaner/collapse_big_max": 3.0,
	&"boss/cleaner/collapse_block": 2.0,  # §8ян.8: then it crumbles (FallingChunk)
	&"boss/cleaner/charge_windup": 0.7,
	&"boss/cleaner/charge_windup_late": 0.6,
	&"boss/cleaner/charge_rewindup": 0.35,
	&"boss/cleaner/charge_speed": 18.0,
	&"boss/cleaner/charge_damage": 20.0,
	&"boss/cleaner/charge_push": 10.0,
	&"boss/cleaner/charge_stun": 2.0,
	&"boss/cleaner/charge_max_sec": 4.0,
	## §8яд.7: her run no longer than 8 m - short of a wall she slips to a stop at its end (its last
	## SLIP_SLIDE_SEC slowing); §8яц.7: then turns to him (red strip, turn_windup) and runs again - charge_turns
	## runs a cleaning at most, the first counted; stunned charge_stun after the last.
	&"boss/cleaner/charge_reach": 8.0,
	&"boss/cleaner/turn_windup": 0.5,
	&"boss/cleaner/charge_turns": 4.0,
	## Mid-run she bends to him, °/s at most (boss_runs.gd).
	&"boss/cleaner/charge_steer": 60.0,
	## The concierge (§7а.3-4) - the most dangerous, fights with creeps:
	## her walk 0.8 of the hero's, keeping 6-8 m off him; the keys thrown like a
	## boomerang (not oftener than every 10 s while 4 of her creeps or more are
	## out, every 3-4 s with none); the whistle - 4-5 creeps through 2-3 doors
	## every 8-10 s while fewer than `boss/creeps_max` are out (the shield's wave
	## counted); the check of documents - her own wave of 4-6, her shield while
	## they live (not in the last 5 s before her change), broken by the wave dead
	## or by a creep flung into her at `boss/concierge/break_speed`: stunned then.
	## At her change her creeps go out through the doors in `leave_sec`.
	&"boss/creeps_max": 8.0,
	&"boss/concierge/speed": 0.8,
	&"boss/concierge/keep_min": 6.0,
	&"boss/concierge/keep_max": 8.0,
	&"boss/concierge/keys_windup": 0.7,
	&"boss/concierge/keys_windup_late": 0.5,
	&"boss/concierge/keys_reach": 9.0,
	&"boss/concierge/keys_speed": 14.0,
	&"boss/concierge/keys_damage": 8.0,
	&"boss/concierge/keys_crowd": 4.0,
	&"boss/concierge/keys_pause_crowd": 10.0,
	&"boss/concierge/keys_pause_min": 3.0,
	&"boss/concierge/keys_pause_max": 4.0,
	&"boss/concierge/whistle_windup": 0.7,
	&"boss/concierge/whistle_windup_late": 0.6,
	&"boss/concierge/whistle_min": 4.0,
	&"boss/concierge/whistle_max": 5.0,
	&"boss/concierge/whistle_doors_min": 2.0,
	&"boss/concierge/whistle_doors_max": 3.0,
	&"boss/concierge/whistle_every_min": 8.0,
	&"boss/concierge/whistle_every_max": 10.0,
	&"boss/concierge/check_windup": 0.7,
	&"boss/concierge/check_windup_late": 0.6,
	&"boss/concierge/check_min": 4.0,
	&"boss/concierge/check_max": 6.0,
	&"boss/concierge/check_first": 1.0,  # §7а.12: her first combo the round or the check
	&"boss/concierge/check_every": 14.0,
	&"boss/concierge/check_not_before_change": 5.0,
	&"boss/concierge/check_stun": 2.0,
	&"boss/concierge/break_speed": 6.0,
	&"boss/concierge/leave_sec": 2.0,
	&"boss/fall_glitch": 1.5,
	&"boss/death_sec": 1.45,  # Her fall onto her back after the finale's glitch (the clip's own pace).
	&"boss/fall_line_sec": 2.95,  # Her last words over her (BossDeath.last_words) - the glitch and the fall.
	## §7а.7, the change of persona within the glitch (1.75 s): the shudder of
	## the drum, its turn with an overshoot, the new eyes lighting; the finale.
	&"boss/anim_shudder_end": 0.3,
	&"boss/anim_shudder_deg": 10.0,
	&"boss/anim_shudder_count": 3.0,
	&"boss/anim_turn_end": 1.1,
	&"boss/anim_overshoot_deg": 135.0,
	&"boss/anim_eyes_end": 1.4,
	&"boss/anim_blink": 0.2,
	&"boss/anim_bend_deg": 14.0,
	&"boss/anim_spins": 3.0,  # It stops on the face it spun from.
	## On the model: the old tool goes onto her back with the first shock, the new one into her hand when she
	## straightens (empty hands in the glitch).
	&"boss/anim_tool_out": 0.3,
	&"boss/anim_tool_in": 1.4,
	## §7а.7, phase 3: the compressed change, in seconds of `boss/glitch_sec_3`:
	## one jerk of the drum to anim3_shudder_end, then it spins by itself (1-2
	## turns over the usual) and clicks onto the new face at anim3_turn_end, its
	## eyes then; the new tool in her hand at anim3_tool_in (empty hands before).
	&"boss/anim3_shudder_end": 0.1,
	&"boss/anim3_turn_end": 0.6,
	&"boss/anim3_tool_in": 0.75,
	&"boss/anim3_spins_min": 1.0,
	&"boss/anim3_spins_max": 2.0,
	## The model (§7а.6, notes.md): where each face of the drum looks, degrees
	## from the model's front towards its left (even_drum_faces.py: 120 apart).
	&"boss/face_angle_concierge": -3.0,
	&"boss/face_angle_cook": 117.0,
	&"boss/face_angle_cleaner": -123.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»): the cook's; the cleaner's and the concierge's.
const DEALT: Array[StringName] = [&"boss/cook/ladle_damage", &"boss/cook/slam_damage", &"boss/cook/knives_damage", &"boss/cook/boil_damage", &"boss/cook/boil_puddle_damage", &"boss/cook/lunge_damage", &"boss/cook/yank_damage",
	&"boss/cleaner/sweep_damage", &"boss/cleaner/wet_damage", &"boss/cleaner/collapse_damage", &"boss/cleaner/collapse_damage_big", &"boss/cleaner/charge_damage", &"boss/concierge/keys_damage", &"boss/concierge/rebuff_damage"]
## The clips of the model for her blows and her change (assets/characters/boss_triple/notes.md).
const CLIPS: Dictionary[StringName, String] = {
	LADLE: "extra2/Right_Hand_Sword_Slash", SLAM: "Heavy_Hammer_Swing", BOIL: "Axe_Spin_Attack", LUNGE: BossLook.LUNGE_CLIP, KNIVES: "Crouch_Pull_and_Throw",
	MOP: "Axe_Spin_Attack", COLLAPSE: "Heavy_Hammer_Swing", CHARGE: "extra3/Armature|Standard_Forward_Charge|baselayer",
	KEYS: "Over_Shoulder_Throw", WHISTLE: "Zombie_Scream", CHECK: "Zombie_Scream",
}
## A stun of hers: the augmentation shocks her, arms out. The glitch of a change and of the finale has no clip
## (§8г.17: her pose sticks, BossLook.stutter); her death after it has its own (BossLook.play_death).
const CLIP_SHOCK := "extra/Electrocution_Reaction"
const SHOCK_SEC := 0.8
## The tool each persona holds (BossLook.tool_transform).
const TOOL_IDS: Dictionary[StringName, StringName] = {COOK: &"ladle", CLEANER: &"mop", CONCIERGE: &"keys"}
## The keys hang from her fist, their ring in it (the other tools are always
## firm in the fist): while she is shocked this far off the vertical at least,
## swinging with the shocks (degrees).
const DANGLE_MIN_DEG := 20.0
const DANGLE_SWING_DEG := 12.0
## Where on the model her tools go, by the place of each (the hand, the belt, the back).
const TOOL_FLIGHT := 0.3
## The eyes on the model, in the units of its file.
const EYE_SIZE := 0.02
## A weak red light before the active face (the eyes read from above).
const EYE_LIGHT := 0.5
const EYE_LIGHT_REACH := 1.2
## The tenants come in this long (EntryPoint's walk in).
const TENANT_ENTRY_SEC := 1.2
const COLOR_GLITCH := Palette.GLITCH
const COLOR_WORD := Color(0.95, 0.95, 0.95)
const COLOR_THING := Color(0.55, 0.55, 0.58)
const KNIFE_HEIGHT := 1.3
## The knives fly from her front, this far beyond her body, each along its line of the fan - not from the
## ladle's hand, which her walk may hold behind her back (the edge knives were lost in a block behind her).
const KNIFE_FRONT := 0.2
## The cleaner: her wet zones stay till her change; how far her charge looks
## for its end; its clip, played again and again while she runs; the shakes.
const WET_FOREVER := 100000.0
const CHARGE_REACH := 40.0
## §8яд.7: the slip at a run's end - how long her slowing to a stop
## would take at the run's speed (its distance inside `boss/cleaner/charge_reach`).
const SLIP_SLIDE_SEC := 0.25
## The slip ends below this speed (m/s) or this short of the run's end (m).
const SLIP_STOP_SPEED := 0.6
const SLIP_STOP_LEFT := 0.05
## Not closer to the hero than this past their bodies (m): the ladle's step.
const LADLE_STEP_GAP := 0.35
const CHARGE_CLIP_SEC := 0.6
## A charge's first moment counts no crash (what the step before it touched).
const CHARGE_SETTLE := 0.05
const COLLAPSE_SHAKE := 0.45
const CRASH_SHAKE := 0.35
const BAR_NAME := &"NAME_TRIO"

## Her seed while the run has given her none (seed_with).
const DEFAULT_SEED := 2146

## The head: a drum of the three faces on her neck (HeadDrum: the bone of that
## name of the model takes its place), the active one forward; the eyes lit red
## on the active face alone (a material the code switches). In her hand the tool
## of the active persona, the other two at her belt and on her back (Tool_Ladle,
## Tool_Mop, Tool_Keys: the models take their places).
const HEAD_Y := 3.15
const FACE_OUT := 0.3
const PLACE_HAND := Vector3(0.6, 1.25, -0.45)
const MOP_LENGTH := 1.8
## The keys thrown at the lock fly there and back in this long.
## The concierge: her pause after a blow of hers (the amber on her shield, her keys and her wave -
## EliteShield.AMBER); how close to a door a leaving creep goes out; how soon she looks again for a
## blow when there is none.
const KEYS_RECOVER := 0.5
## Her lines: plain white, no signal colour.
const COLOR_LINE := Color(0.92, 0.93, 0.95)
const LEAVE_AT := 0.8
const LOOK_AGAIN_SEC := 0.25
## Her check's wait counted down to its first pick (check_first = her pause) within a frame's float.
const CHECK_SLACK := 0.01
## Her big blows: the pause after each is a window to punish her (§7а.2).
const WINDOW_BLOWS: Array[StringName] = [SLAM, BOIL, MOP, COLLAPSE, LUNGE]
## §7а.6, her lines: a caption over her for LINE_SEC at her change, when she calls creeps, when her shield is
## broken, in the finale.
const LINE_SEC := 1.5
const LINE_FADE := 0.3
const LINES_CHANGE: Dictionary[StringName, StringName] = {
	COOK: &"BOSS_SAYS_COOK", CLEANER: &"BOSS_SAYS_CLEANER", CONCIERGE: &"BOSS_SAYS_CONCIERGE",
}
const LINE_CALL := &"BOSS_SAYS_CALL"
const LINE_SHIELD := &"BOSS_SAYS_SHIELD"
## §7а.2: the sound of each persona (sfx_synth stand-ins) - the cook's pots and
## hiss, the cleaner's splash and crash, the concierge's whistle.
const VOICES: Dictionary[StringName, StringName] = {
	COOK: &"boss_cook", CLEANER: &"boss_cleaner", CONCIERGE: &"boss_whistle",
}
const SHIELD_META := &"boss_shield"
const LEAVING_META := &"boss_leaving"
const SPARK_SIZE := 0.07
## The static over the model in the glitch flickers between these, strong enough to read yet her body, drum and
## faces still seen through it.
const GLITCH_ALPHA := 0.2
const GLITCH_FLICKER := 0.1
const PLACE_BELT := Vector3(-0.75, 1.1, 0.0)
const PLACE_BACK := Vector3(0.0, 1.7, 0.85)
const TOOLS: Dictionary[StringName, String] = {COOK: "Tool_Ladle", CLEANER: "Tool_Mop", CONCIERGE: "Tool_Keys"}
const COLOR_FACE := Color(0.62, 0.55, 0.5)
const COLOR_EYE_OFF := Color(0.12, 0.08, 0.08)

## §8о.4: held by her entrance (BossIntro) - standing, no blow, no
## change of her own, nothing hurts her; her heads turned by intro_turn().
var held: bool = false
## The entrance's line of each head said (its key): her phase-1 captions are the
## heads' other lines (§8о.4), never the one said.
var intro_said: Dictionary[StringName, StringName] = {}
## The key of her last phase-1 caption of a head's line (§8о.4; &"" for a stand-in).
var line_key: StringName = &""
var _intro_left: float = 0.0
var _intro_sec: float = 0.0
var _intro_from: float = 0.0
var _intro_to: float = 0.0
## The captions' own draw: her fight's randomness (_rng, by the run's seed) untouched.
var _line_rng := RandomNumberGenerator.new()
## Phase 1's early change at `boss/phase_1_early` has come; the drum's stun has
## cut this turn's timer; what she took in this turn.
var _early_done: bool = false
var _early_low_done: bool = false
var _phase1_turns: int = 0  # §7а.5: phase 1's turns over - three, one a head, whatever head began.
var _phase2_turns: int = 0  # Rules §8в.16г: the turns of phase 2 over (phase 3 waits for the first).
var _stun_cut_done: bool = false
var _turn_damage: float = 0.0
## Her death where she stands (boss_death.gd).
var death: DEATH = DEATH.new(self)
## §8яц.8: the concierge's guards in her round's window; §8яш.2: her walk and her close answers.
var guarding: GUARDS = GUARDS.new(self)
var concierge_moves: CONCIERGE_MOVES = CONCIERGE_MOVES.new(self)
var _body_material: StandardMaterial3D
var _word: Label3D
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
static var _all_tuning: Dictionary[StringName, float] = {}
## The place of each tool now (&"hand", &"belt", &"back").
var _glitch_reason: StringName = REASON_TIMER



func _init() -> void:
	role = ROLE
	# Her body's traits (core/traits.gd, engineering §14 П10): what the systems ask of a body instead of her name.
	traits.assign([Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.STANDS_FIRM, Traits.NO_PULL,
		Traits.DECOY_PROOF, Traits.TROPHY_BOSS, Traits.MARK_PROOF, Traits.HITS_HEAVY, Traits.FIXED_BODY, Traits.NO_SQUEEZE])


func _ready() -> void:
	super._ready()
	if health == null:
		return
	telegraph = make_telegraph()
	_connect_parts()
	# §7а.2: the telegraph of the enemies, her outline thicker.
	telegraph.ring_width = RING_WIDTH
	health.pre_hit = _pre_hit
	# Never the clock: a run and a test replay (seed_with gives her the run's).
	_rng.seed = DEFAULT_SEED
	own_moves = tune(&"boss/own_moves") > 0.5
	var mesh := get_node_or_null(^"Visual/Mesh") as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		_body_material = (mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() if mesh.mesh.surface_get_material(0) != null else StandardMaterial3D.new()
		mesh.material_override = _body_material
		# After a hit flash Enemy puts back the material it found at its _ready:
		# hers, so her paint (and the glitch's static) stays.
		_normal_material = _body_material
	_word = SIGNS.word_label()
	add_child(_word)
	figure.line = SIGNS.line_label()
	figure.line.modulate = COLOR_LINE
	add_child(figure.line)
	look = get_node_or_null(^"Visual/Look") as BossLook
	if look != null and not look.has_model():
		look = null
	figure.build_look()
	# Phase 1 begins with the first of its order.
	var first := ORDER[0]
	figure.turn_head(first, true)
	_become(first, REASON_START)
	# §8яд: her big bar on the HUD, as the Brigade's.
	_bar_told = true
	health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	health.died.connect(func(_hit: HitInfo) -> void: _hide_bar())
	tree_entered.connect(_tell_bar)
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_hide_bar()


## §8яд, §8яд.5а: her bar at the bottom of
## the HUD - «Трёхликая», her health's share, the marks where her turn ends
## early (`boss/phase_1_early`) and phase 3 comes (`boss/phase_3_from`).
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if health.is_dead():
		_hide_bar()
		return
	var marks := PackedFloat32Array([tune(&"boss/phase_1_early"), tune(&"boss/phase_3_from")])
	Events.boss_bar_changed.emit(Strings.of(BAR_NAME), health.hp / maxf(health.max_hp, 1.0), false, marks)


func _hide_bar() -> void:
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func deals(key: StringName) -> bool:
	return DEALT.has(key)


## Her knobs with her combos' and her boiling water's (§7а.12).
func _tuning() -> Dictionary[StringName, float]:
	if _all_tuning.is_empty():
		for part: Dictionary in [TUNING, COMBO_RUN.TUNING, BOILING.TUNING, COOK_MOVES.TUNING, GUARDS.TUNING, CONCIERGE_MOVES.TUNING]:
			_all_tuning.merge(part)
	return _all_tuning


func _max_hp() -> float:
	return tune(&"boss/hp")


func push_scale() -> float: return 0.0


func stops_thrown() -> bool:
	return true


## §8яу.42: a boss's own body - the ladder's «Злые» only (Enemy.is_boss_body).
func is_boss_body() -> bool: return true


## §8яд: no bar over her head - her big bar is the HUD's.
func has_head_bar() -> bool: return false


## §8ял.3: the inspector's mark does not make her blow harder.
func takes_mark_boost() -> bool: return false


## §8г.22: her blows are heavy.
func hits_heavy() -> bool: return true


## Never put back out of walls (EnemyUnstuck): it stands where the room set it.
func is_fixed_body() -> bool: return true


## Her bodies' layers are her own (the charge, the finale): no squeeze through the others.
func squeezes() -> bool: return false


## The time to her next change in the phase now (phase 3: drawn between its
## min and max).
func _switch_seconds() -> float:
	if phase >= 3:
		var low := tune(&"boss/switch_sec_3_min")
		return _rng.randf_range(low, maxf(tune(&"boss/switch_sec_3_max"), low))
	return tune(StringName("boss/switch_sec_%d" % phase))


## The persona after `who`: in phase 1 the next of ORDER, later either of the
## other two (no repeat in a row).
func _next_after(who: StringName) -> StringName:
	if phase <= 1:
		return ORDER[(ORDER.find(who) + 1) % ORDER.size()]
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != who)
	return others[_rng.randi_range(0, others.size() - 1)]


## Starts blow `blow` now, its windup first (for the tests and the F1 panel): a blow alone, her combo and wave
## cut off.
func perform(blow: StringName) -> void:
	combos.cut(self)
	attack = blow
	windup(blow)


## Rules §8о.4: her head turned to `who` over `seconds` with no glitch - a
## change of persona (§8г) as the drum turns, a third of a turn a head; the
## fourth click (the concierge back to the cook) the whole turn's last third.
func intro_turn(who: StringName, seconds: float) -> void:
	_intro_from = figure.drum_angle()
	_become(who, REASON_START)
	_intro_to = figure.drum_angle()
	figure.set_drum(_intro_from)
	_intro_sec = maxf(seconds, 0.01)
	_intro_left = _intro_sec


## The head of the rules' lines (§8о.4: cook, cleaner, warden) for `who`.
static func intro_head(who: StringName) -> StringName:
	return &"warden" if who == CONCIERGE else who


## Her caption at a change in phase 1 (§8о.4): another line of the head's in
## docs/characters.md than the entrance said; the stand-in's after it.
func _change_line(who: StringName) -> String:
	if phase == 1:
		var head := intro_head(who)
		var pool: Array[StringName] = []
		for key in Dialogues.boss_lines(head):
			if key != intro_said.get(head, &""):
				pool.append(key)
		if not pool.is_empty():
			line_key = pool[_line_rng.randi_range(0, pool.size() - 1)]
			return tr(line_key)
	line_key = &""
	return tr(LINES_CHANGE[who]) if LINES_CHANGE.has(who) else ""


## Becomes persona `who` now, no glitch (for the tests and the F1 panel).
func become(who: StringName) -> void:
	_become(who, REASON_START)
	enter_state(State.RECOVERY, tune(&"boss/recover"))


## Her randomness (the first persona, the next one, her choice of blow) from
## the run's seed (RunDirector: the stream of the boss room), so a run replays
## by its seed; before her first blow or change she starts again as the persona
## it picks.
func seed_with(value: int) -> void:
	_rng.seed = value
	if _fresh and health != null and not health.is_dead():
		_become(persona, REASON_START)


## A change of persona now, to `to` (else either of the other two, §7а.3):
## for the viewer of her model (game/art_test/boss_view.gd).
func change_now(to: StringName = &"") -> void:
	if state == State.FALLING or state == State.GLITCH or health == null or health.is_dead():
		return
	_glitch(REASON_TIMER, to)


## The finale now (§7а.4): for the viewer of her model.
func fall_now() -> void:
	if state != State.FALLING and health != null and not health.is_dead():
		_begin_fall()


## A stun does not stun her: it brings her next change nearer (§7а.3).
func stun(seconds: float) -> void:
	if seconds <= 0.0 or health == null or health.is_dead() or state == State.FALLING or state == State.GLITCH:
		return
	# §7а.5: once a turn, never in phase 1 (the acquaintance keeps its pace).
	if phase >= 2 and not _stun_cut_done:
		_stun_cut_done = true
		_switch_left -= tune(&"boss/stun_cut")
		change_hastened.emit(tune(&"boss/stun_cut"))
	if state != State.WINDUP:
		figure.play_clip(CLIP_SHOCK, SHOCK_SEC)
		if look != null:
			figure.shake_loose(persona)


## Her say before damage: x`boss/glitch_damage` in the glitch; at 0 % she
## does not die but falls (the finale); nothing while she falls.
func _pre_hit(hit: HitInfo) -> bool:
	if state == State.FALLING:
		return false
	# §8о.4: her entrance - nothing hurts her.
	if held:
		return false
	# §7а.4: under her shield nothing hurts her.
	if shielded:
		return false
	if state == State.GLITCH:
		hit.amount *= tune(&"boss/glitch_damage")
	if hit.amount >= health.hp:
		hit.amount = maxf(health.hp - 0.01, 0.0)
		_begin_fall(hit.amount)
		return hit.amount > 0.0
	return true


func _on_hit_taken(hit: HitInfo) -> void:
	if hit != null:
		_turn_damage += hit.amount
	# §7а.5: in phase 1 a threshold (75 %, 35 %) only ends the turn early, to the
	# next in turn; phase 1 lasts till the concierge's turn is over. In phase 2,
	# 35 % brings phase 3. Either is a change, the timer set back.
	if state == State.FALLING:
		return
	var share := health.hp / maxf(health.max_hp, 1.0)
	if phase == 1:
		var crossed := false
		if not _early_done and share <= tune(&"boss/phase_1_early"):
			_early_done = true
			crossed = true
		if not _early_low_done and share <= tune(&"boss/phase_3_from"):
			_early_low_done = true
			crossed = true
		if crossed and state != State.GLITCH:
			_glitch(REASON_HEALTH)
		return
	# §8в.16г: below 35 % in the first turn of phase 2 phase 3 waits for its end.
	if phase == 2 and share <= tune(&"boss/phase_3_from") and _phase2_turns >= 1:
		enter_phase(3)
		if state != State.GLITCH:
			_glitch(REASON_HEALTH)


## §8о.4: her entrance - she stands, her head turning only.
func _tick_held(delta: float) -> void:
	move_velocity = Vector3.ZERO
	figure.tick_line(delta)
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - delta, 0.0)
		figure.set_drum(lerp_angle(_intro_from, _intro_to, ease(1.0 - _intro_left / _intro_sec, -2.0)))


## Each tick whatever she does: her clocks, her leaving creeps, her guards and answers, her line, tools, chunks,
## wet zones and pauses.
func _tick_parts(delta: float) -> void:
	_state_left -= delta
	_tick_leaving(delta)
	guarding.tick(delta)
	concierge_moves.tick(delta)
	figure.tick_line(delta)
	_dazed_left = maxf(_dazed_left - delta, 0.0)
	figure.fly_tools(delta)
	figure.tick_hold(delta)
	_tick_falls(delta)
	_tick_wet()
	_tick_waits(delta)


func enter_phase(next: int) -> void:
	if next <= phase:
		return
	phase = next
	phase_changed.emit(phase)


func _tick(delta: float) -> void:
	# §8о.4: her entrance - she stands, her head turning only.
	if held:
		_tick_held(delta)
		return
	_tick_parts(delta)
	match state:
		State.FALLING:
			_tick_fall(delta)
			return
		State.CHARGE, State.LUNGE:
			# Her turn's time runs in a charge (a lunge) too: a change cuts it off.
			_switch_left -= delta
			if _switch_left <= glitch_seconds():
				_glitch(REASON_TIMER)
			elif state == State.LUNGE:
				cook_moves.tick_lunge(delta, state_left())
			else:
				runs.tick(delta, state_left())
			return
		State.GLITCH:
			stop()
			figure.animate_change((_glitch_len - _state_left) * ANIM_SEC / maxf(_glitch_len, 0.01))
			_switch_left -= delta
			if _state_left <= 0.0:
				_become(_next_persona, _glitch_reason)
				# §7а.5: in phase 3 her first blow no sooner than after_change_3.
				enter_state(State.RECOVERY, tune(&"boss/after_change_3") if phase >= 3 else tune(&"boss/recover"))
			return
	_switch_left -= delta
	# The change comes every `boss/switch_sec_<phase>`; its glitch is the last
	# `boss/glitch_sec_<phase>` of that time.
	if _switch_left <= glitch_seconds():
		_glitch(REASON_TIMER)
		return
	if not has_live_target():
		stop()
		return
	match state:
		State.IDLE, State.RECOVERY:
			stop()
			face(direction_to_target())
			if persona == CONCIERGE:
				concierge_moves.walk(delta, walk_speed())
			cook_moves.tick_yank(delta)
			if _state_left <= 0.0 and not cook_moves.yanking() and not concierge_moves.answering():
				_next_move()
		State.WINDUP:
			if _step_left > 0.0:
				_tick_step(delta)
			else:
				stop()
			_draw_windup()
			if _state_left <= 0.0:
				_strike(attack)


## The persona `next`, from now on: its word, its thing, its timer.
func _become(next: StringName, reason: StringName) -> void:
	if reason != REASON_START and persona != &"":
		turn_ended.emit(persona, _turn_damage)
	_turn_damage = 0.0
	_stun_cut_done = false
	persona = next
	if persona == CONCIERGE:
		_whistle_wait = 0.0
		_keys_wait = 0.0
		_check_wait = tune(&"boss/concierge/check_first")
	_switch_left = _switch_seconds()
	_paint(false)
	_word.text = tr(TITLES[persona])
	figure.hold_tool(persona)
	figure.eyes_lit(persona)
	if state != State.GLITCH:
		figure.turn_head(persona, true)
	else:
		figure.set_drum(figure.head_to)
	if visual != null:
		visual.rotation.x = 0.0
	figure.sparks_off()
	if reason != REASON_START:
		figure.say(_change_line(persona))
		figure.play_voice()
	persona_changed.emit(persona, reason)


func _glitch(reason: StringName, to: StringName = &"") -> void:
	_fresh = false
	combos.cut(self)
	_dazed_left = 0.0
	_dry()
	if persona == CONCIERGE:
		_break_shield(&"change")
		_send_away()
	runs.cut()
	if state == State.LUNGE:
		cook_moves.body_back()
	# §7а.5: the third turn of phase 1 over (whatever head began) ends it, into phase 2 whatever her health
	# (§8в.16г); in phase 2 a change ends a turn, phase 3 by her health.
	_phase1_turns += 1 if phase == 1 else 0
	if phase == 1 and _phase1_turns >= ORDER.size():
		enter_phase(2)
	elif phase == 2:
		_phase2_turns += 1
		var share := health.hp / maxf(health.max_hp, 1.0) if health != null else 1.0
		if share <= tune(&"boss/phase_3_from"):
			enter_phase(3)
	_glitch_reason = reason
	attack = &""
	stop()
	_glitch_len = glitch_seconds()
	var extra_turns := 0
	if phase >= 3:
		var fewest := roundi(tune(&"boss/anim3_spins_min"))
		extra_turns = _rng.randi_range(fewest, maxi(roundi(tune(&"boss/anim3_spins_max")), fewest))
	enter_state(State.GLITCH, _glitch_len)
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != persona)
	_next_persona = to if others.has(to) else _next_after(persona)
	figure.begin_change(_next_persona, phase, extra_turns, _glitch_len)
	_paint(true)
	figure.play_sound(&"drum_glitch", &"trio_persona_change")
	# §8г.17: no clip of the library - the pose she was caught in
	# sticks, the noise bursts over her to anim_shudder_end.
	if look != null:
		look.stutter(true)
		look.noise_burst(figure.anim_at(&"boss/anim_shudder_end") * figure.anim_k())
	glitch_started.emit()


## The glitch's white on her body alone in the glitch (§7а.3), the enemy's red else.
func _paint(glitching: bool) -> void:
	if _body_material != null:
		_body_material.emission_enabled = true
		_body_material.emission = COLOR_GLITCH if glitching else Palette.DANGER.darkened(0.6)
		_body_material.emission_energy_multiplier = 0.9 if glitching else 0.4
	if _word != null:
		_word.modulate = COLOR_GLITCH if glitching else COLOR_WORD
		_word.text = tr(&"BOSS_GLITCH") if glitching else (tr(TITLES[persona]) if TITLES.has(persona) else "")


## Her fall begins (boss_death.gd): the red back on her body, her title over her head gone.
func _title_off() -> void:
	_paint(false)
	_word.visible = false


## Her parts' answers (engineering §14 П1): her pause after «Выпад» and after her cleaning, a run again, her answer's
## gap. Her body left lying keeps her own look: the hit flash off (death.body_left -> Enemy._end_flash).
func _connect_parts() -> void:
	cook_moves.landed.connect(func(recover: float) -> void: enter_state(State.RECOVERY, recover))
	runs.turned.connect(aim_along)
	runs.again.connect(_run_again)
	runs.ended.connect(_cleaning_over)
	runs.crashed.connect(crashed.emit)
	runs.slipped.connect(slipped.emit)
	concierge_moves.answered.connect(func() -> void: hold_state(tune(&"boss/combo_gap")))
	figure.said.connect(line_said.emit)
	death.fall_begun.connect(_title_off)
	death.body_left.connect(_end_flash)


## Her cleaning goes on: a run again, its windup along `way` (zero: at him).
func _run_again(way: Vector3) -> void:
	attack = CHARGE
	aim_way = way
	windup(CHARGE)


## Her cleaning over: stunned `charge_stun` - her window (§7а.4, §8яц.7). By a crash - stunned always (mid-wave the
## wave goes on after it); her last run with no crash - stunned only at a wave's end (or alone), mid-wave the next
## step straight on.
func _cleaning_over(by_crash: bool) -> void:
	attack = &""
	var stun_sec := tune(&"boss/cleaner/charge_stun")
	var dazed := by_crash or not combos.wave_goes_on()
	if dazed:
		figure.play_clip(CLIP_SHOCK, stun_sec)
	enter_state(State.RECOVERY, combos.after_run(self, by_crash, stun_sec))
	if dazed:
		dazed_for(stun_sec)


# --- the finale -----------------------------------------------------------------

## At 0 %: the glitch and the scream of all three, then her death where she stands (boss_death.gd).
## Her finale; `final_blow`: the damage of the blow that felled her (not yet
## counted in her turn's record).
func _begin_fall(final_blow: float = 0.0) -> void:
	if state == State.FALLING:
		return
	attack = &""
	stop()
	enter_state(State.FALLING, tune(&"boss/fall_glitch"))
	_paint(true)
	_word.text = "%s · %s · %s" % [tr(TITLES[COOK]), tr(TITLES[CLEANER]), tr(TITLES[CONCIERGE])]
	death.begin()
	_dry()
	_falls.clear()
	# The last turn's record (§7а.11): what she took in it, the blow that felled her too.
	turn_ended.emit(persona, _turn_damage + final_blow)
	_turn_damage = -final_blow
	figure.head_from = figure.drum_angle()
	# §8г.17: the finale's glitch as a change's, the pose stuck.
	if look != null:
		look.stutter(true)
		look.noise_burst(tune(&"boss/anim_shudder_end"))
	death.last_words()
	if look != null and figure.tool_place.get(persona, &"") == &"hand":
		# Empty hands in the finale too.
		figure.put_tool(persona, BossLook.rest_place(TOOL_IDS[persona]), false)
	figure.play_sound(&"drum_glitch")
	# No body from her last blow on: nothing of hers stands in the hero's way.
	var shape := get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred(&"disabled", true)
	glitch_started.emit()


func _tick_fall(delta: float) -> void:
	stop()
	if _state_left > 0.0:
		var into := tune(&"boss/fall_glitch") - _state_left
		figure.animate_finale(into)
		death.turn(into / maxf(tune(&"boss/fall_glitch"), 0.01))
		return
	if death.tick(delta):
		_fall_done()


func _fall_done() -> void:
	if health.is_dead():
		return
	telegraph.clear()
	fell.emit()
	if Events.has_signal(&"boss_fell"):
		Events.emit_signal(&"boss_fell", self)
	var last := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, null)
	last.true_damage = true
	health.apply_hit(last)


## Dead, her figure stays lying in the room as her body; she is gone.
func _die(_hit: HitInfo) -> void:
	death.leave_body()
	queue_free()


## Where her trophy lies - by her body, not in it (BossDeath.trophy_spot).
func trophy_spot(spot_of: Callable) -> Vector3:
	return death.trophy_spot(spot_of)


## Rules §8в.16г: the turns of phase 2 over.
func phase2_turns() -> int:
	return _phase2_turns


## The turn of her head-drum now, radians.
func drum_angle() -> float:
	return figure.drum_angle()


## True when the tool of `who` is in her hand (on the model or the stand-in).
func tool_in_hand(who: StringName) -> bool:
	return figure.tool_in_hand(who)
