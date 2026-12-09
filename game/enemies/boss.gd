## The boss of tier 1, the Triple-Faced (rules §7а, D-043): a woman of the Bottom
## whose botched augmentation fused three people in her - the cook, the cleaner,
## the concierge. She cannot be killed: at 0 % she glitches and falls down the
## rubbish chute (Events.boss_fell), and waits for the next run.
##
## A stand-in for now with the design of the author (§7а.6): a capsule larger
## than the brute, her head a drum of the three faces that turns 120 degrees in
## the glitch (the active face forward, its eyes lit red), the tool of the active
## persona in her hand, the other two at her belt and on her back, the word over her.
##
## The fight goes in three phases (§7а.5): in phase 1 each persona has one turn
## of `boss/switch_sec_1`, strictly the cook, the cleaner, the concierge; at
## `boss/phase_1_early` and at `boss/phase_3_from` of her health the turn ends
## early (the next in order, the timer set back). Phase 1 is over with the
## concierge's turn: phase 2 - the next persona either of the other two, a turn
## of `boss/switch_sec_2` - and phase 3 at `boss/phase_3_from`, but no sooner
## than the end of the first turn of phase 2 (rules §8в.16г: with the loop a
## turn takes up to 1300, and phase 2 was gone). Phase 3: a turn of
## `boss/switch_sec_3_min`-`_max`, her first blow `boss/after_change_3` after a
## change at the soonest. Before a change, the violet glitch of psychosis, on
## her body alone: for `boss/glitch_sec_<phase>` she is stunned and takes
## `boss/glitch_damage` times the damage. A stun of the hero's drum does not
## stun her: it takes `boss/stun_cut` off the time to her next change, once a
## turn, never in phase 1 (a body thrown at her stops on her and only hurts).
##
## Her blows (§7а.4), each with its red telegraph on the floor and a pause after
## it (`boss/recover_*`); hitting her in her windup does not break it:
## - the cook: boiling water in a cone; a fan of knives; a hazard near the hero
##   set off (it goes off as when broken, §2а);
## - the cleaner: a wide sweep of the mop round her; water spilt in puddles; a
##   blow on the switchboard - the current through every puddle, on anyone in it;
## - the concierge: the tenants called through the room's doors (a scream first,
##   §7а: the alarm is only its sound), once a persona; a third of the room locked
##   off by a grate.
class_name Boss
extends Enemy

signal persona_changed(persona: StringName, reason: StringName)
signal glitch_started
## The concierge's shield (§7а.4, the check of documents): raised, and broken -
## by `cause` &"wave" (its creeps killed), &"thrown" (a creep flung into her),
## &"change" (her change came: no stun).
signal shield_raised
signal shield_broken(cause: StringName)
## Her line over her head (§7а.6): `text`, for LINE_SEC.
signal line_said(text: String)
## A window to punish her opens after a big blow (§7а.2), `seconds` long: the
## ladle stuck after the blow from above, the pause after the boiling water and
## the sweep, the fall of the collapse, the stun after a crash or a broken
## shield (the playtest's record, §7а.11).
signal window_opened(attack: StringName, seconds: float)
## The drum's stun brought her change `seconds` nearer (§7а.5).
signal change_hastened(seconds: float)
signal fell
## Her charge ended in a crash: she is stunned (the window, §7а.4).
signal crashed
## Task 25, section 7: her run's reach ended short of a wall - open, not stunned.
signal slipped
## The fight has gone into phase `phase` (2 or 3).
signal phase_changed(phase: int)
## A turn of `who` is over: what she took in it (the playtest's record, §7а.11).
signal turn_ended(who: StringName, damage: float)

enum State { IDLE, CHASE, WINDUP, RECOVERY, GLITCH, FALLING, CHARGE }

const ROLE := &"boss"
const COOK := &"cook"
const CLEANER := &"cleaner"
const CONCIERGE := &"concierge"
const PERSONAS: Array[StringName] = [COOK, CLEANER, CONCIERGE]
## Rules §8н.13: keys of the strings table.
const TITLES: Dictionary[StringName, StringName] = {COOK: &"BOSS_COOK", CLEANER: &"BOSS_CLEANER", CONCIERGE: &"BOSS_CONCIERGE"}
const BOIL := &"boil"
const KNIVES := &"knives"
## Task 7, the cook's base blow: a series of quick blows of the ladle, then one
## from above (SLAM) - the ladle sticks in the floor.
const LADLE := &"ladle"
const SLAM := &"slam"
## Task 7, the cleaner: the sweep of the mop round her (wet zones after it),
## the collapse of the ceiling, the general cleaning (a charge across the room).
const MOP := &"mop"
const COLLAPSE := &"collapse"
const CHARGE := &"charge"
## Task 7, the concierge: the keys thrown like a boomerang, the whistle (creeps
## through the doors), the check of documents (a wave of her own and her shield).
const KEYS := &"keys"
const WHISTLE := &"whistle"
const CHECK := &"check"
const ATTACKS: Dictionary[StringName, Array] = {
	COOK: [LADLE, BOIL, KNIVES], CLEANER: [MOP, COLLAPSE, CHARGE], CONCIERGE: [KEYS, WHISTLE, CHECK],
}
## The order of phase 1 (task 7): the cook, the cleaner, the concierge, round again.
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
const MOP_TAG := &"mop"
const WET_TAG := &"wet"
const CHARGE_TAG := &"charge"
const TENANT_META := &"tenant"

const TUNING: Dictionary[StringName, float] = {
	&"boss/hp": 3000.0,
	&"boss/speed": 3.2,
	## Task 7, the phases: where 2 and 3 begin (a share of her health); her change
	## every so many seconds in each (in 3 from min to max); the glitch of a change,
	## stunned and open, in each.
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
	## Task 7 (§7а.3-4), the cook - quick, presses close: her speed a share of
	## the hero's walk; the ladle's series (3-4 blows in an arc before her) and its
	## blow from above (a circle before her; the ladle stuck in the floor after:
	## the window); boiling water round her (360 degrees) and its puddles that burn
	## who steps in; the fan of knives.
	&"boss/cook/speed": 1.0,
	&"boss/cook/ladle_hits_min": 3.0,
	&"boss/cook/ladle_hits_max": 4.0,
	## Task 25, section 7: the series' first blow after 0.3 s, the rest 0.2 s
	## apart, each with a step of 0.7 m on to the hero (she turns to him between).
	&"boss/cook/ladle_windup": 0.3,
	&"boss/cook/ladle_between": 0.2,
	&"boss/cook/ladle_step": 0.7,
	&"boss/cook/ladle_damage": 6.0,
	&"boss/cook/ladle_arc": 90.0,
	&"boss/cook/ladle_range": 1.9,  # §8ян.8 (33.10): to the x1.5 ladle's end (2.75 m from her middle; was 1.6)
	## §8ян.8 (task 33.10, the author: «черпак в руке сделать больше»): the ladle's model this many times, not her.
	&"boss/cook/ladle_scale": 1.5,
	&"boss/cook/slam_windup": 0.5,
	&"boss/cook/slam_damage": 12.0,
	&"boss/cook/slam_radius": 1.2,
	&"boss/cook/slam_stuck": 1.0,
	&"boss/cook/boil_windup": 0.5,
	&"boss/cook/boil_radius": 2.5,
	&"boss/cook/boil_damage": 12.0,
	&"boss/cook/boil_recover": 0.6,
	&"boss/cook/boil_puddles_min": 3.0,
	&"boss/cook/boil_puddles_max": 4.0,
	&"boss/cook/boil_puddle_radius": 1.5,  # §8ян.8 (33.10): was 1.0
	&"boss/cook/boil_puddle_sec": 3.0,
	&"boss/cook/boil_puddle_damage": 8.0,
	&"boss/cook/boil_puddle_every": 0.5,
	&"boss/cook/knives_windup": 0.5,
	&"boss/cook/knives_count": 7.0,
	&"boss/cook/knives_fan": 70.0,
	&"boss/cook/knives_damage": 8.0,
	&"boss/cook/knives_speed": 18.0,
	&"boss/cook/knives_recover": 0.8,
	## Task 7 (§7а.3-4), the cleaner - heavy, rare strong blows over an area; a
	## windup is a pair, phase 1 and `_late` for phases 2-3: the sweep of the mop
	## round her (and the wet zones it leaves: damage and a slow, till her change);
	## the collapse of the ceiling (the shadows and dust first; a fallen chunk an
	## obstacle for a while); the general cleaning, a charge across the room (two
	## in phases 2-3), stunned when she crashes.
	&"boss/cleaner/speed": 0.6,
	&"boss/cleaner/sweep_windup": 0.9,
	&"boss/cleaner/sweep_windup_late": 0.7,
	&"boss/cleaner/sweep_radius": 3.5,
	&"boss/cleaner/sweep_damage": 22.0,
	&"boss/cleaner/sweep_push": 12.0,
	&"boss/cleaner/sweep_recover": 0.8,
	&"boss/cleaner/wet_min": 2.0,
	&"boss/cleaner/wet_max": 3.0,
	&"boss/cleaner/wet_radius": 1.5,
	&"boss/cleaner/wet_damage": 6.0,
	&"boss/cleaner/wet_every": 1.0,
	&"boss/cleaner/wet_slow": 0.6,
	## No more wet zones on the floor than this: the oldest dries first.
	&"boss/cleaner/wet_cap": 6.0,
	&"boss/cleaner/collapse_windup": 0.9,
	&"boss/cleaner/collapse_windup_late": 0.8,
	&"boss/cleaner/collapse_min": 6.0,
	&"boss/cleaner/collapse_max": 10.0,
	&"boss/cleaner/collapse_aimed": 3.0,
	&"boss/cleaner/collapse_shadow": 0.6,
	&"boss/cleaner/collapse_every": 0.12,
	## A chunk from one cell of the floor to two or three: radius small or big,
	## 2-3 big ones of them all (the author).
	&"boss/cleaner/collapse_damage": 15.0,
	&"boss/cleaner/collapse_damage_big": 20.0,
	&"boss/cleaner/collapse_radius_min": 0.5,
	&"boss/cleaner/collapse_radius_max": 1.0,
	&"boss/cleaner/collapse_big_radius_min": 1.2,
	&"boss/cleaner/collapse_big_radius_max": 1.5,
	&"boss/cleaner/collapse_big_min": 2.0,
	&"boss/cleaner/collapse_big_max": 3.0,
	&"boss/cleaner/collapse_block": 2.0,  # §8ян.8 (33.10): was 5, then crumbles (BossChunk)
	&"boss/cleaner/charge_windup": 0.9,
	&"boss/cleaner/charge_windup_late": 0.7,
	&"boss/cleaner/charge_rewindup": 0.35,
	&"boss/cleaner/charge_speed": 15.0,
	&"boss/cleaner/charge_damage": 25.0,
	&"boss/cleaner/charge_push": 10.0,
	&"boss/cleaner/charge_stun": 2.0,
	&"boss/cleaner/charge_max_sec": 4.0,
	## Task 25, section 7: her run no longer than 8 m - short of a wall she slips
	## to a stop at its end (its last SLIP_SLIDE_SEC slowing) and is open 1 s.
	&"boss/cleaner/charge_reach": 8.0,
	&"boss/cleaner/slip_open": 1.0,
	## Task 7 (§7а.3-4), the concierge - the most dangerous, fights with creeps:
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
	&"boss/concierge/keys_damage": 10.0,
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
	&"boss/concierge/check_first": 5.0,
	&"boss/concierge/check_every": 14.0,
	&"boss/concierge/check_not_before_change": 5.0,
	&"boss/concierge/check_stun": 2.0,
	&"boss/concierge/break_speed": 6.0,
	&"boss/concierge/leave_sec": 2.0,
	&"boss/fall_glitch": 1.5,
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
	&"boss/anim_spins": 2.5,
	## On the model: the old tool goes onto her back with the first shock, the new
	## one into her hand when she straightens (the author: empty hands in the glitch).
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
## The clips of the model for her blows and her change (assets/characters/boss_triple/notes.md).
const CLIPS: Dictionary[StringName, String] = {
	LADLE: "extra2/Right_Hand_Sword_Slash", SLAM: "Heavy_Hammer_Swing", BOIL: "Axe_Spin_Attack",
	KNIVES: "Crouch_Pull_and_Throw",
	MOP: "Axe_Spin_Attack", COLLAPSE: "Heavy_Hammer_Swing", CHARGE: "extra3/Armature|Standard_Forward_Charge|baselayer",
	KEYS: "Over_Shoulder_Throw", WHISTLE: "Zombie_Scream", CHECK: "Zombie_Scream",
}
## A stun of hers: the augmentation shocks her, arms out. The glitch of a
## change and of the finale has no clip since task 12 (rules §8г.17: her pose
## sticks, BossLook.stutter); the fall into the chute has its own.
const CLIP_SHOCK := "extra/Electrocution_Reaction"
const CLIP_FALL := "falling_down"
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
## The finale: how fast she is dragged to the chute, how long she sinks.
const FALL_SPEED := 7.0
const SINK_SEC := 0.8
## She comes this near the hero for a blow at hand.
const NEAR_SHARE := 0.8
## The tenants come in this long (EntryPoint's walk in).
const TENANT_ENTRY_SEC := 1.2
const COLOR_GLITCH := Palette.GLITCH
const COLOR_WORD := Color(0.95, 0.95, 0.95)
const COLOR_THING := Color(0.55, 0.55, 0.58)
const KNIFE_HEIGHT := 1.3
## QA Q-26: the knives fly from her front, this far beyond her body, each along
## its line of the fan - not from the ladle's hand, which her walk may hold
## behind her back (its edge knives were lost at once in a block behind her).
const KNIFE_FRONT := 0.2
## The cleaner: her wet zones stay till her change; how far her charge looks
## for its end; its clip, played again and again while she runs; the shakes.
const WET_FOREVER := 100000.0
const CHARGE_REACH := 40.0
## Task 25, section 7: the slip at a run's end - how long her slowing to a stop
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

var state: State = State.IDLE
var persona: StringName = COOK
## Rules §8о.4 (task 20): held by her entrance (BossIntro) - standing, no blow, no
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
var attack: StringName = &""
var telegraph: Telegraph
## The concierge: her shield stands; when her keys, whistle and check may come
## again; her creeps going out through the doors ({creep, door, left}).
var shielded: bool = false
var _keys_wait: float = 0.0
var _whistle_wait: float = 0.0
var _check_wait: float = 0.0
var _keys_out: bool = false
var _leaving: Array[Dictionary] = []
var _shield: MeshInstance3D
var _line: Label3D
var _line_left: float = 0.0
## Her own stun of a crash or a broken shield (her tick goes on: the chunks fall,
## the zones dry); is_stunned() tells it.
var _dazed_left: float = 0.0

var _state_left: float = 0.0
var _switch_left: float = 0.0
## The phase of the fight (1-3) and the length of the glitch running now.
var phase: int = 1
## Phase 1's early change at `boss/phase_1_early` has come; the drum's stun has
## cut this turn's timer; what she took in this turn.
var _early_done: bool = false
var _early_low_done: bool = false
## Rules §8в.16г: the turns of phase 2 over (phase 3 waits for the first).
var _phase2_turns: int = 0
var _stun_cut_done: bool = false
var _turn_damage: float = 0.0
var _glitch_len: float = ANIM_SEC
## The phase the running change belongs to, and the drum's turns over the usual in it.
var _glitch_phase: int = 1
var _extra_turns: int = 0
var _aim: Vector3 = Vector3.FORWARD
## Blows of the ladle's series still to come before the blow from above.
var _combo_left: int = 0
## The length of the windup now (her telegraph grows over it).
var _windup_len: float = 1.0
## Where the boiling puddles fall, chosen at the windup.
var _boil_spots: Array[Vector3] = []
## The cleaner: the chunks still to fall ({at, aimed, delay}); her charges left
## in this general cleaning, who her charge has hit, when to play its loop
## again; the hero slowed by her wet zones.
var _falls: Array[Dictionary] = []
var _charges_left: int = 0
var _charge_hit: Dictionary[int, bool] = {}
var _charge_clip_left: float = 0.0
var _charge_time: float = 0.0
## Where this run of hers began (the reach counted from it).
var _charge_from: Vector3 = Vector3.ZERO
## What is left of the ladle's step in this windup (m) and its speed.
var _step_left: float = 0.0
var _step_speed: float = 0.0
var _slowing: bool = false
var _fall_to: Vector3 = Vector3.INF
var _sinking: float = 0.0
var _body_material: StandardMaterial3D
var _word: Label3D
## §8яд: the HUD her bar is told to (GameHud; none in a test without one).
var _hud: Node
const BAR_NAME := &"NAME_TRIO"
var _rng := RandomNumberGenerator.new()
## True until her first blow or change: seed_with() may still pick her first persona.
var _fresh: bool = true
## The model's look (BossLook) when the art is there; null: the stand-in.
var look: BossLook
## The place of each tool now (&"hand", &"belt", &"back") and its flight there.
var _tool_place: Dictionary[StringName, StringName] = {}
var _tool_from: Dictionary[StringName, Transform3D] = {}
var _tool_left: Dictionary[StringName, float] = {}
var _tool_to: Dictionary[StringName, Transform3D] = {}
## The persona whose tool hangs from her fist now (&"": none), whether she is
## shocked, how long it has hung, how long the shock of a stun lasts yet.
var _dangling: StringName = &""
var _shocked: bool = false
var _dangle_time: float = 0.0
var _shock_left: float = 0.0
var _eye_lights: Dictionary[StringName, OmniLight3D] = {}
var _glitch_reason: StringName = REASON_TIMER
var _next_persona: StringName = &""
## The third of the room the grate closes (drawn in its windup).


## Her seed while the run has given her none (seed_with).
const DEFAULT_SEED := 2146


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	telegraph = make_telegraph()
	Events.throw_hit.connect(_on_throw_hit)
	# §7а.2: the telegraph of the enemies, her outline thicker.
	telegraph.ring_width = RING_WIDTH
	health.pre_hit = _pre_hit
	# Never the clock: a run and a test replay (seed_with gives her the run's).
	_rng.seed = DEFAULT_SEED
	var mesh := get_node_or_null(^"Visual/Mesh") as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		_body_material = (mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() if mesh.mesh.surface_get_material(0) != null else StandardMaterial3D.new()
		mesh.material_override = _body_material
		# After a hit flash Enemy puts back the material it found at its _ready:
		# hers, so her paint (and the glitch's violet) stays.
		_normal_material = _body_material
	_word = Label3D.new()
	_word.name = "Word"
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	_word.font_size = 64
	_word.outline_size = 12
	_word.pixel_size = 0.01
	_word.position = Vector3(0.0, 3.9, 0.0)
	add_child(_word)
	_line = Label3D.new()
	_line.name = "Line"
	_line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_line.no_depth_test = true
	_line.font_size = 52
	_line.outline_size = 12
	_line.pixel_size = 0.01
	_line.position = Vector3(0.0, 4.8, 0.0)
	_line.modulate = COLOR_LINE
	_line.visible = false
	add_child(_line)
	look = get_node_or_null(^"Visual/Look") as BossLook
	if look != null and not look.has_model():
		look = null
	_build_look()
	# Phase 1 begins with the first of its order (task 7).
	var first := ORDER[0]
	_turn_head(first, true)
	_become(first, REASON_START)
	# §8яд (task 25, section 10): her big bar on the HUD, as the Brigade's.
	_hud = get_tree().get_first_node_in_group(GameHud.GROUP)
	health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	health.died.connect(func(_hit: HitInfo) -> void: _hide_bar())
	tree_entered.connect(_tell_bar)
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_hide_bar()


## §8яд (the author's task 25, section 10; §8яд.5а): her bar at the bottom of
## the HUD - «Трёхликая», her health's share, the marks where her turn ends
## early (`boss/phase_1_early`) and phase 3 comes (`boss/phase_3_from`).
func _tell_bar() -> void:
	if not is_instance_valid(_hud) or health == null:
		return
	if health.is_dead():
		_hide_bar()
		return
	var marks := PackedFloat32Array([tune(&"boss/phase_1_early"), tune(&"boss/phase_3_from")])
	_hud.call(&"set_boss_bar", Strings.of(BAR_NAME), health.hp / maxf(health.max_hp, 1.0), false, marks)


func _hide_bar() -> void:
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"boss/hp")


func _knockback_scale() -> float:
	return 0.0


func can_be_grabbed() -> bool:
	return false


func stops_thrown() -> bool:
	return true


## Her weapon, the tool in her hand (§7а.6): where it is on the floor. Each blow
## comes from it.
func weapon_point() -> Vector3:
	var tool: Node3D = _tools.get(persona)
	if tool == null or not tool.is_inside_tree():
		return flat(global_position)
	return flat(tool.global_position)


## The glitch of a change in the phase now, seconds.
func glitch_seconds() -> float:
	return tune(StringName("boss/glitch_sec_%d" % phase))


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


## Seconds to her next change by the timer.
func switch_left() -> float:
	return maxf(_switch_left, 0.0)


func is_glitching() -> bool:
	return state == State.GLITCH


func glitch_left() -> float:
	return maxf(_state_left, 0.0) if state == State.GLITCH else 0.0


func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func is_falling() -> bool:
	return state == State.FALLING


## Starts blow `blow` now, its windup first (for the tests and the F1 panel).
func perform(blow: StringName) -> void:
	attack = blow
	_windup(blow)


## Rules §8о.4: her head turned to `who` over `seconds` with no glitch - a
## change of persona (§8г) as the drum turns, a third of a turn a head; the
## fourth click (the concierge back to the cook) the whole turn's last third.
func intro_turn(who: StringName, seconds: float) -> void:
	_intro_from = _drum()
	_become(who, REASON_START)
	_intro_to = _drum()
	_set_drum(_intro_from)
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
	_enter(State.RECOVERY, tune(&"boss/recover"))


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
		_clip(CLIP_SHOCK, SHOCK_SEC)
		if look != null:
			_hold_loose(persona, true)
			_shock_left = SHOCK_SEC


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
		_enter_phase(3)
		if state != State.GLITCH:
			_glitch(REASON_HEALTH)


func _enter_phase(next: int) -> void:
	if next <= phase:
		return
	phase = next
	phase_changed.emit(phase)



func _tick(delta: float) -> void:
	# §8о.4: her entrance - she stands, her head turning only.
	if held:
		move_velocity = Vector3.ZERO
		_tick_line(delta)
		if _intro_left > 0.0:
			_intro_left = maxf(_intro_left - delta, 0.0)
			_set_drum(lerp_angle(_intro_from, _intro_to, ease(1.0 - _intro_left / _intro_sec, -2.0)))
		return
	_state_left -= delta
	_tick_leaving(delta)
	_tick_line(delta)
	_dazed_left = maxf(_dazed_left - delta, 0.0)
	_fly_tools(delta)
	_tick_hold(delta)
	_tick_falls(delta)
	_tick_wet()
	match state:
		State.FALLING:
			_tick_fall(delta)
			return
		State.CHARGE:
			# Her turn's time runs in a charge too: a change cuts the charge off.
			_switch_left -= delta
			if _switch_left <= glitch_seconds():
				_glitch(REASON_TIMER)
				return
			_tick_charge(delta)
			return
		State.GLITCH:
			stop()
			_animate_change((_glitch_len - _state_left) * ANIM_SEC / maxf(_glitch_len, 0.01))
			_switch_left -= delta
			if _state_left <= 0.0:
				_become(_next_persona, _glitch_reason)
				# §7а.5: in phase 3 her first blow no sooner than after_change_3.
				_enter(State.RECOVERY, tune(&"boss/after_change_3") if phase >= 3 else tune(&"boss/recover"))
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
				_tick_concierge(delta)
			if _state_left <= 0.0:
				attack = _choose()
				if attack == &"":
					# Nothing now (the concierge waits her keys out): look again soon.
					_enter(State.RECOVERY, LOOK_AGAIN_SEC)
				else:
					_enter(State.CHASE, 0.0)
		State.CHASE:
			if _in_reach(attack):
				stop()
				_windup(attack)
			else:
				walk_to(target.global_position, _walk_speed() * pace(), delta)
				if move_velocity.length_squared() > 0.0001:
					face(move_velocity)
		State.WINDUP:
			if attack == LADLE and _step_left > 0.0:
				_tick_step(delta)
			else:
				stop()
			_draw_windup()
			if _state_left <= 0.0:
				_strike(attack)


func _enter(next: State, seconds: float) -> void:
	state = next
	_state_left = seconds
	if next != State.WINDUP:
		telegraph.clear()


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
	_hold(persona)
	_light_eyes(persona)
	if state != State.GLITCH:
		_turn_head(persona, true)
	else:
		_set_drum(_head_to)
	if visual != null:
		visual.rotation.x = 0.0
	if _sparks != null:
		_sparks.emitting = false
	if reason != REASON_START:
		say(_change_line(persona))
		_voice()
	persona_changed.emit(persona, reason)


func _glitch(reason: StringName, to: StringName = &"") -> void:
	_fresh = false
	_dazed_left = 0.0
	_dry()
	if persona == CONCIERGE:
		_break_shield(&"change")
		_send_away()
	_charges_left = 0
	if state == State.CHARGE:
		collision_mask |= Layers.ENEMY_BODY | Layers.PLAYER_BODY
	# §7а.5: the change after the concierge's turn ends phase 1 - into phase 2,
	# whatever her health (§8в.16г); a change in phase 2 ends one of its turns,
	# and phase 3 comes with it once her health is below its threshold.
	if phase == 1 and persona == ORDER[-1]:
		_enter_phase(2)
	elif phase == 2:
		_phase2_turns += 1
		var share := health.hp / maxf(health.max_hp, 1.0) if health != null else 1.0
		if share <= tune(&"boss/phase_3_from"):
			_enter_phase(3)
	_glitch_reason = reason
	attack = &""
	stop()
	_glitch_len = glitch_seconds()
	_glitch_phase = phase
	_extra_turns = 0
	if phase >= 3:
		var fewest := roundi(tune(&"boss/anim3_spins_min"))
		_extra_turns = _rng.randi_range(fewest, maxi(roundi(tune(&"boss/anim3_spins_max")), fewest))
	_enter(State.GLITCH, _glitch_len)
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != persona)
	_next_persona = to if others.has(to) else _next_after(persona)
	_turn_head(_next_persona, false)
	_anim_old_place = _tools[_next_persona].position
	_anim_old_turn = _tools[_next_persona].rotation
	_paint(true)
	_sound(&"drum_glitch")
	_anim_cues = 0
	# §8г.17 (task 12): no clip of the library - the pose she was caught in
	# sticks, the noise bursts over her to anim_shudder_end.
	if look != null:
		look.stutter(true)
		look.noise_burst(_anim_at(&"boss/anim_shudder_end") * _anim_k())
	glitch_started.emit()


## Violet on her body alone in the glitch (§7а.3), the enemy's red else.
func _paint(glitching: bool) -> void:
	if _body_material != null:
		_body_material.emission_enabled = true
		_body_material.emission = COLOR_GLITCH if glitching else Palette.DANGER.darkened(0.6)
		_body_material.emission_energy_multiplier = 0.9 if glitching else 0.4
	if _word != null:
		_word.modulate = COLOR_GLITCH if glitching else COLOR_WORD
		_word.text = tr(&"BOSS_GLITCH") if glitching else (tr(TITLES[persona]) if TITLES.has(persona) else "")


# --- her choice of blow -------------------------------------------------------

func _choose() -> StringName:
	var distance := distance_to_target()
	match persona:
		COOK:
			# Presses close: the ladle most, the boiling water when the hero is near,
			# the knives when he keeps away.
			if distance > tune(&"boss/cook/boil_radius") + 3.0 and _rng.randf() < 0.6:
				return KNIVES
			var roll := _rng.randf()
			if roll < 0.55:
				return LADLE
			return BOIL if roll < 0.85 else KNIVES
		CLEANER:
			# Rare and strong: the sweep when he is near, the collapse to reach
			# him wherever he is, the charge across the room.
			var roll := _rng.randf()
			if distance <= tune(&"boss/cleaner/sweep_radius") + 1.0:
				return MOP if roll < 0.55 else (COLLAPSE if roll < 0.8 else CHARGE)
			return COLLAPSE if roll < 0.5 else CHARGE
		_:
			# She fights with creeps: her whistle first, then her check; her keys
			# when they may fly; under her shield she does nothing but stand.
			if shielded:
				return &""
			var mine := _my_creeps().size()
			var room := roundi(tune(&"boss/creeps_max")) - mine
			if _whistle_wait <= 0.0 and room > 0 and not _doors().is_empty():
				return WHISTLE
			var late := _switch_left <= glitch_seconds() + tune(&"boss/concierge/check_not_before_change")
			if _check_wait <= 0.0 and not late and room >= roundi(tune(&"boss/concierge/check_min")) and not _doors().is_empty():
				return CHECK
			if _keys_wait <= 0.0 and not _keys_out and distance <= tune(&"boss/concierge/keys_reach") + 2.0:
				return KEYS
			return &""
	return KNIVES


func _in_reach(blow: StringName) -> bool:
	match blow:
		LADLE:
			return distance_to_target() <= tune(&"boss/cook/ladle_range") * NEAR_SHARE + body_radius
		BOIL:
			return distance_to_target() <= tune(&"boss/cook/boil_radius") * NEAR_SHARE
		MOP:
			return distance_to_target() <= tune(&"boss/cleaner/sweep_radius") * NEAR_SHARE
		KEYS:
			return distance_to_target() <= tune(&"boss/concierge/keys_reach")
	return true


func _windup(blow: StringName) -> void:
	_fresh = false
	_aim = direction_to_target()
	face(_aim)
	var seconds := 1.0
	match blow:
		LADLE:
			# Task 25, section 7: the full windup before the series' first only.
			seconds = tune(&"boss/cook/ladle_between")
			if _combo_left <= 0:
				_combo_left = _rng.randi_range(roundi(tune(&"boss/cook/ladle_hits_min")), roundi(tune(&"boss/cook/ladle_hits_max")))
				seconds = tune(&"boss/cook/ladle_windup")
			_ladle_step(seconds)
		SLAM:
			seconds = tune(&"boss/cook/slam_windup")
		BOIL:
			_boil_spots = _boil_puddle_spots()
			seconds = tune(&"boss/cook/boil_windup")
		KNIVES:
			seconds = tune(&"boss/cook/knives_windup")
		MOP:
			seconds = _windup_knob(&"boss/cleaner/sweep_windup")
		COLLAPSE:
			seconds = _windup_knob(&"boss/cleaner/collapse_windup")
		CHARGE:
			if _charges_left <= 0:
				_charges_left = 2 if phase >= 2 else 1
				seconds = _windup_knob(&"boss/cleaner/charge_windup")
			else:
				# The second charge of phases 2-3: a short turn to the hero.
				seconds = tune(&"boss/cleaner/charge_rewindup")
		KEYS:
			seconds = _windup_knob(&"boss/concierge/keys_windup")
		WHISTLE:
			seconds = _windup_knob(&"boss/concierge/whistle_windup")
		CHECK:
			seconds = _windup_knob(&"boss/concierge/check_windup")
	_windup_len = seconds
	_enter(State.WINDUP, seconds)
	if look != null and _dangling != &"" and _dangling != CONCIERGE:
		_shock_left = 0.0
		_hold_loose(&"", false)
	# 33.10b: the blow from above lands with its ladle on the floor in her circle (BossLook.play_slam).
	if blow == SLAM and look != null:
		look.play_slam(CLIPS[blow], seconds, tune(&"boss/cook/slam_stuck"))
	elif CLIPS.has(blow):
		_clip(CLIPS[blow], seconds + 0.4)


func _draw_windup() -> void:
	var here := flat(global_position)
	match attack:
		LADLE:
			telegraph.show_polygon(_ladle_outline(), Telegraph.ALPHA_ZONE)
		SLAM:
			telegraph.show_circle(_slam_centre(), tune(&"boss/cook/slam_radius"), 0.0)
		BOIL:
			telegraph.show_circle(here, tune(&"boss/cook/boil_radius"), 0.0)
		KNIVES:
			var starts := PackedVector3Array()
			var ends := PackedVector3Array()
			for direction in _knife_directions():
				var start := knife_start(direction)
				starts.append(start)
				ends.append(start + direction * 8.0)
			telegraph.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)
		MOP:
			telegraph.show_circle(here, tune(&"boss/cleaner/sweep_radius") + body_radius, _windup_share())
		COLLAPSE:
			telegraph.show_circle(here, body_radius + 0.8, _windup_share())
		CHARGE:
			telegraph.show_line(here, _charge_end(), body_radius * 2.0, Telegraph.ALPHA_ZONE)
		KEYS:
			# Out and back along her aim: red, it is about to strike.
			telegraph.show_line(here, here + _aim * tune(&"boss/concierge/keys_reach"), 0.9, Telegraph.ALPHA_ZONE)


func _strike(blow: StringName) -> void:
	var recover := tune(&"boss/recover")
	if blow != LADLE or _combo_left <= 1:
		_voice()
	match blow:
		LADLE:
			_ladle_hit()
			_combo_left -= 1
			# The series goes on, then the blow from above: no pause between.
			attack = LADLE if _combo_left > 0 else SLAM
			_windup(attack)
			return
		SLAM:
			_slam_hit()
			# The ladle stuck in the floor: the window.
			recover = tune(&"boss/cook/slam_stuck")
		BOIL:
			_boil()
			recover = tune(&"boss/cook/boil_recover")
		KNIVES:
			_throw_knives()
			recover = tune(&"boss/cook/knives_recover")
		MOP:
			_sweep()
			recover = tune(&"boss/cleaner/sweep_recover")
		COLLAPSE:
			# Open while it falls (§7а.4): her pause lasts the fall.
			recover = _collapse()
		CHARGE:
			_start_charge()
			return
		KEYS:
			_throw_keys()
			recover = KEYS_RECOVER
		WHISTLE:
			_whistle()
			say(Strings.of(LINE_CALL))
			recover = KEYS_RECOVER
		CHECK:
			_check_documents()
			say(Strings.of(LINE_CALL))
			recover = KEYS_RECOVER
	attack = &""
	_enter(State.RECOVERY, recover * rest_scale())
	if WINDOW_BLOWS.has(blow):
		window_opened.emit(blow, recover * rest_scale())


# --- the cook -------------------------------------------------------------------

## Her walk now: a share of the hero's (§7а.3), by her persona - of his base
## walk (task 8): «Тяга Кораблева» speeds him up, not her.
func _walk_speed() -> float:
	var hero := Tuning.base(&"player/speed", 7.0)
	match persona:
		COOK:
			return tune(&"boss/cook/speed") * hero
		CLEANER:
			return tune(&"boss/cleaner/speed") * hero
		CONCIERGE:
			return tune(&"boss/concierge/speed") * hero
	return tune(&"boss/speed")


## The windup of the knob `base` in the phase now (§7а.4): `base` in phase 1,
## `base`_late in phases 2-3 where there is one.
func _windup_knob(base: StringName) -> float:
	var late := StringName(String(base) + "_late")
	if phase >= 2 and TUNING.has(late):
		return tune(late)
	return tune(base)


## How far the windup is, 0..1 (the growing fill of her telegraph).
func _windup_share() -> float:
	return clampf(1.0 - _state_left / maxf(_windup_len, 0.01), 0.0, 1.0)


## Task 25, section 7: each blow of the series a step of `boss/cook/ladle_step`
## on to the hero over its windup - never into him (LADLE_STEP_GAP past bodies).
func _ladle_step(seconds: float) -> void:
	if not has_live_target():
		_step_left = 0.0
		return
	var room_left := distance_to_target() - body_radius - Player.BODY_RADIUS - LADLE_STEP_GAP
	_step_left = clampf(minf(tune(&"boss/cook/ladle_step"), room_left), 0.0, 10.0)
	_step_speed = _step_left / maxf(seconds, 0.05)


func _tick_step(delta: float) -> void:
	var move := minf(_step_speed * delta, _step_left)
	_step_left -= move
	move_velocity = _aim * (move / maxf(delta, 0.0001))


## The arc of a blow of the ladle before her.
func _ladle_outline() -> PackedVector3Array:
	var half := deg_to_rad(tune(&"boss/cook/ladle_arc") * 0.5)
	return Telegraph.sweep_outline(flat(global_position), _aim, tune(&"boss/cook/ladle_range") + body_radius, half, 0.0)


func _ladle_hit() -> void:
	var here := flat(global_position)
	var half := deg_to_rad(tune(&"boss/cook/ladle_arc") * 0.5)
	for found in player_hurtboxes_near(here, tune(&"boss/cook/ladle_range") + body_radius):
		var to := flat(found.global_position) - here
		if to.length_squared() < 0.0001 or absf(_aim.angle_to(to.normalized())) <= half:
			found.take_hit(HitInfo.make(tune(&"boss/cook/ladle_damage"), HitInfo.KIND_MELEE, self, to.normalized(), 0.0, LADLE_TAG))


## The circle the blow from above lands in, before her.
func _slam_centre() -> Vector3:
	return flat(global_position) + _aim * (body_radius + tune(&"boss/cook/slam_radius"))


func _slam_hit() -> void:
	var centre := _slam_centre()
	for found in player_hurtboxes_near(centre, tune(&"boss/cook/slam_radius")):
		var to := flat(found.global_position) - centre
		found.take_hit(HitInfo.make(tune(&"boss/cook/slam_damage"), HitInfo.KIND_MELEE, self, to.normalized() if to.length() > 0.01 else _aim, 0.0, SLAM_TAG))


## The boiling water round her (360 degrees), on the hero and on whoever else
## is in it; then its puddles where they were chosen.
func _boil() -> void:
	var here := flat(global_position)
	var radius := tune(&"boss/cook/boil_radius") + body_radius
	for found in player_hurtboxes_near(here, radius):
		var to := flat(found.global_position) - here
		found.take_hit(HitInfo.make(tune(&"boss/cook/boil_damage"), HitInfo.KIND_AREA, self, to.normalized() if to.length() > 0.01 else _aim, 0.0, BOIL_TAG))
	for other in enemies_in(Telegraph.circle_points(here, radius), here + Vector3(0.0, EYE_HEIGHT, 0.0)):
		other.hurtbox.take_hit(HitInfo.make(tune(&"boss/cook/boil_damage"), HitInfo.KIND_AREA, self, _aim, 0.0, BOIL_TAG))
	var room := Rivet.room_of(self)
	for spot in _boil_spots:
		var puddle := WaterPuddle.new().setup(self, spot, tune(&"boss/cook/boil_puddle_radius"), tune(&"boss/cook/boil_puddle_sec"))
		puddle.burns(tune(&"boss/cook/boil_puddle_damage"), tune(&"boss/cook/boil_puddle_every"), BOIL_PUDDLE_TAG)
		(room if room != null else get_parent()).add_child(puddle)


## 3-4 spots for the boiling puddles round her, on free floor of the room,
## apart from each other.
func _boil_puddle_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var wanted := _rng.randi_range(roundi(tune(&"boss/cook/boil_puddles_min")), roundi(tune(&"boss/cook/boil_puddles_max")))
	var radius := tune(&"boss/cook/boil_puddle_radius")
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	var here := flat(global_position)
	var start := _rng.randf() * TAU
	for tries in 24:
		if out.size() >= wanted:
			break
		var angle := start + TAU * float(tries) / maxf(float(wanted), 1.0) + _rng.randf_range(-0.4, 0.4)
		var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(1.6, tune(&"boss/cook/boil_radius") + 1.2)
		if arena != null and arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), radius * 0.5):
				continue
		var apart := true
		for other in out:
			apart = apart and other.distance_to(spot) >= radius * 1.6
		if apart:
			out.append(spot)
	return out


func _knife_directions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(tune(&"boss/cook/knives_count")), 1)
	var fan := deg_to_rad(tune(&"boss/cook/knives_fan"))
	for i in count:
		var share := 0.5 if count == 1 else float(i) / (count - 1)
		out.append(_aim.rotated(Vector3.UP, lerpf(-fan * 0.5, fan * 0.5, share)))
	return out


## Where on the floor the knife thrown along `direction` starts (QA Q-26): in
## front of her, KNIFE_FRONT beyond her body, on its own line of the fan.
func knife_start(direction: Vector3) -> Vector3:
	return flat(global_position) + direction * (body_radius + KNIFE_FRONT)


func _throw_knives() -> void:
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	# Snatched from her belt with her free hand, thrown out of her front.
	for direction in _knife_directions():
		var knife := BossKnife.new()
		knife.setup(self, knife_start(direction) + Vector3(0.0, KNIFE_HEIGHT, 0.0), direction, tune(&"boss/cook/knives_speed"), tune(&"boss/cook/knives_damage"), exclude, Rivet.room_of(self))
		get_parent().add_child(knife)


# --- the cleaner ----------------------------------------------------------------

## The sweep of the mop round her: the hero and her own creeps in it (§7а.4),
## pushed off; then 2-3 wet zones round her, till her change.
func _sweep() -> void:
	var here := flat(global_position)
	var radius := tune(&"boss/cleaner/sweep_radius") + body_radius
	for found in player_hurtboxes_near(here, radius):
		var away := (flat(found.global_position) - here)
		var direction := away.normalized() if away.length_squared() > 0.0001 else facing
		found.take_hit(HitInfo.make(tune(&"boss/cleaner/sweep_damage"), HitInfo.KIND_AREA, self, direction, tune(&"boss/cleaner/sweep_push"), MOP_TAG))
	for other in enemies_in(blast_outline(here, radius), here + Vector3(0.0, EYE_HEIGHT, 0.0)):
		var away := flat(other.global_position) - here
		other.hurtbox.take_hit(HitInfo.make(tune(&"boss/cleaner/sweep_damage"), HitInfo.KIND_AREA, self, away.normalized(), tune(&"boss/cleaner/sweep_push"), MOP_TAG))
	var room := Rivet.room_of(self)
	var count := _rng.randi_range(roundi(tune(&"boss/cleaner/wet_min")), roundi(tune(&"boss/cleaner/wet_max")))
	_dry_oldest(roundi(tune(&"boss/cleaner/wet_cap")) - count)
	for spot in _spots_round(count, body_radius + 1.0, radius, tune(&"boss/cleaner/wet_radius")):
		var puddle := WaterPuddle.new().setup(self, spot, tune(&"boss/cleaner/wet_radius"), WET_FOREVER)
		puddle.burns(tune(&"boss/cleaner/wet_damage"), tune(&"boss/cleaner/wet_every"), WET_TAG)
		puddle.wets(tune(&"boss/cleaner/wet_slow"))
		(room if room != null else get_parent()).add_child(puddle)


## `count` spots round her between `near` and `far`, on free floor of the room,
## `size` apart at least.
func _spots_round(count: int, near: float, far: float, size: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	var here := flat(global_position)
	var start := _rng.randf() * TAU
	for tries in 24:
		if out.size() >= count:
			break
		var angle := start + TAU * float(tries) / maxf(float(count), 1.0) + _rng.randf_range(-0.4, 0.4)
		var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(near, far)
		if arena != null and arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), size * 0.5):
				continue
		var apart := true
		for other in out:
			apart = apart and other.distance_to(spot) >= size * 1.6
		if apart:
			out.append(spot)
	# Task 25 (the cleaner's run now ends anywhere, often by a wall): short of
	# `count` on a cramped floor - a second, wider ring before giving up.
	for tries in 24:
		if out.size() >= count:
			break
		var angle := _rng.randf() * TAU
		var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(near, far * 1.6)
		if arena != null and arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), size * 0.5):
				continue
		var apart := true
		for other in out:
			apart = apart and other.distance_to(spot) >= size * 1.6
		if apart:
			out.append(spot)
	return out


## Her wet zones but the newest `keep`: the oldest dry first (the floor is no lake).
func _dry_oldest(keep: int) -> void:
	var wet := WaterPuddle.all(self).filter(func(puddle: WaterPuddle) -> bool: return puddle.source == self and puddle.is_wet())
	for i in maxi(wet.size() - maxi(keep, 0), 0):
		(wet[i] as WaterPuddle).queue_free()


## Her wet zones go at her change (§7а.5) and when she falls.
func _dry() -> void:
	for puddle in WaterPuddle.all(self):
		if puddle.source == self and puddle.is_wet():
			puddle.queue_free()


## The hero standing in a wet zone of hers walks slower (§7а.4).
func _tick_wet() -> void:
	var hero := target as Player
	if hero == null or not is_instance_valid(hero):
		return
	var slow := 1.0
	for puddle in WaterPuddle.all(self):
		if puddle.source == self and puddle.is_wet() and puddle.holds(hero.global_position):
			slow = minf(slow, puddle.slow_factor())
	if slow < 1.0:
		hero.speed_scale = slow
		_slowing = true
	elif _slowing:
		hero.speed_scale = 1.0
		_slowing = false


func _exit_tree() -> void:
	if _slowing and target is Player and is_instance_valid(target):
		(target as Player).speed_scale = 1.0


## The collapse (§7а.4): the building shakes, 6-10 chunks fall over the room,
## 3 of them aimed under the hero where he is when each starts to fall. Returns
## how long they fall: she is open that long.
func _collapse() -> float:
	Events.camera_shake_requested.emit(COLLAPSE_SHAKE)
	_falls.clear()
	var count := _rng.randi_range(roundi(tune(&"boss/cleaner/collapse_min")), roundi(tune(&"boss/cleaner/collapse_max")))
	var aimed := mini(roundi(tune(&"boss/cleaner/collapse_aimed")), count)
	var every := tune(&"boss/cleaner/collapse_every")
	# Which are aimed - all `aimed` of them, spread evenly through the fall (the
	# first, then every count/aimed) - and which are big (2-3 of them, at random).
	var aims: Array[bool] = []
	aims.resize(count)
	aims.fill(false)
	for k in aimed:
		aims[floori(float(k) * float(count) / float(aimed))] = true
	var order: Array[int] = []
	for i in count:
		order.append(i)
	for i in range(count - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep := order[i]
		order[i] = order[j]
		order[j] = keep
	var big := mini(_rng.randi_range(roundi(tune(&"boss/cleaner/collapse_big_min")), roundi(tune(&"boss/cleaner/collapse_big_max"))), count)
	var radii: Array[float] = []
	radii.resize(count)
	for k in count:
		var i := order[k]
		radii[i] = _rng.randf_range(tune(&"boss/cleaner/collapse_big_radius_min"), tune(&"boss/cleaner/collapse_big_radius_max")) if k < big 			else _rng.randf_range(tune(&"boss/cleaner/collapse_radius_min"), tune(&"boss/cleaner/collapse_radius_max"))
	# The others over the room, each free for its own size and apart from the rest.
	var free_radii: Array[float] = []
	for i in count:
		if not aims[i]:
			free_radii.append(radii[i])
	var spots := _room_spots(free_radii)
	var next := 0
	for i in count:
		var at := Vector3.ZERO
		if not aims[i]:
			at = spots[next]
			next += 1
		var is_big := radii[i] >= tune(&"boss/cleaner/collapse_big_radius_min")
		# A spot not found falls under the hero instead.
		_falls.append({"at": at, "aimed": at == Vector3.ZERO, "delay": every * i, "radius": radii[i],
			"damage": tune(&"boss/cleaner/collapse_damage_big") if is_big else tune(&"boss/cleaner/collapse_damage")})
	return tune(&"boss/cleaner/collapse_shadow") + every * count


## A free spot over the whole room for each of `sizes` (a chunk's radius): the
## room free around it that far, the spots as far apart as their two radii;
## Vector3.ZERO where none was found.
func _room_spots(sizes: Array[float]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(sizes.size())
	out.fill(Vector3.ZERO)
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null or arena.layout == null:
		return out
	var room := arena.layout.bounds().grow(-1.0)
	for index in sizes.size():
		for tries in 12:
			var local := Vector2(_rng.randf_range(room.position.x, room.end.x), _rng.randf_range(room.position.y, room.end.y))
			if not arena.layout.is_free(local, sizes[index]):
				continue
			var spot := arena.to_global(Vector3(local.x, 0.0, local.y))
			spot.y = 0.0
			var apart := true
			for other in index:
				apart = apart and (out[other] == Vector3.ZERO or out[other].distance_to(spot) >= sizes[other] + sizes[index])
			if apart:
				out[index] = spot
				break
	return out


## The chunks of the collapse start to fall when their time comes.
func _tick_falls(delta: float) -> void:
	if _falls.is_empty():
		return
	var room := Rivet.room_of(self)
	for fall in _falls.duplicate():
		fall["delay"] = float(fall["delay"]) - delta
		if float(fall["delay"]) > 0.0:
			continue
		_falls.erase(fall)
		var at: Vector3 = fall["at"]
		if bool(fall["aimed"]) and has_live_target():
			at = flat(target.global_position)
		var chunk := BossChunk.new().setup(self, at, tune(&"boss/cleaner/collapse_shadow"), float(fall["damage"]),
			float(fall["radius"]), tune(&"boss/cleaner/collapse_block"))
		(room if room != null else get_parent()).add_child(chunk)


## Where her charge would end: the first wall, column or chunk along her aim -
## no further than `boss/cleaner/charge_reach` (task 25, section 7).
func _charge_end() -> Vector3:
	var reach := minf(CHARGE_REACH, tune(&"boss/cleaner/charge_reach"))
	var from := flat(global_position) + Vector3(0.0, 0.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _aim * (reach + body_radius), Layers.WORLD | Layers.RAIL)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return flat(from + _aim * reach)
	return flat(hit["position"] as Vector3) - _aim * body_radius


## The general cleaning (§7а.4): she runs straight on at its speed through the
## hero and the creeps (each hit once, pushed off), till she crashes.
func _start_charge() -> void:
	_charge_hit.clear()
	_charge_time = 0.0
	_charge_clip_left = 0.0
	_charge_from = flat(global_position)
	collision_mask &= ~(Layers.ENEMY_BODY | Layers.PLAYER_BODY)
	_enter(State.CHARGE, tune(&"boss/cleaner/charge_max_sec"))


func _tick_charge(delta: float) -> void:
	# Task 25, section 7: no further than the reach - its last stretch a slip, her
	# speed falling evenly to a stop at its end (v = v0 * sqrt(left / slide)).
	var speed := tune(&"boss/cleaner/charge_speed")
	var left := tune(&"boss/cleaner/charge_reach") - flat(global_position).distance_to(_charge_from)
	var slide := speed * SLIP_SLIDE_SEC * 0.5
	if left < slide:
		speed *= sqrt(maxf(left, 0.0) / maxf(slide, 0.01))
		if speed < SLIP_STOP_SPEED or left <= SLIP_STOP_LEFT:
			_slip()
			return
	move_velocity = _aim * speed
	face(_aim)
	_charge_clip_left -= delta
	if _charge_clip_left <= 0.0:
		_charge_clip_left = CHARGE_CLIP_SEC
		_clip(CLIPS[CHARGE], CHARGE_CLIP_SEC)
	var here := flat(global_position)
	var reach := body_radius + 0.4
	for found in player_hurtboxes_near(here, reach):
		var id := found.get_instance_id()
		if _charge_hit.has(id):
			continue
		_charge_hit[id] = true
		found.take_hit(HitInfo.make(tune(&"boss/cleaner/charge_damage"), HitInfo.KIND_MELEE, self, _off_path(found.global_position), tune(&"boss/cleaner/charge_push"), CHARGE_TAG))
	for other in enemies_in(Telegraph.circle_points(here, reach), here + Vector3(0.0, EYE_HEIGHT, 0.0)):
		var id := other.get_instance_id()
		if _charge_hit.has(id):
			continue
		_charge_hit[id] = true
		other.hurtbox.take_hit(HitInfo.make(tune(&"boss/cleaner/charge_damage"), HitInfo.KIND_MELEE, self, _off_path(other.global_position), tune(&"boss/cleaner/charge_push"), CHARGE_TAG))
	_charge_time += delta
	# A crash is a wall, a column or a chunk met ahead in this run, not what a
	# step before it touched.
	if (_charge_time > CHARGE_SETTLE and _hit_ahead()) or _state_left <= 0.0:
		_crash()


## True when her last step met something ahead of her run.
func _hit_ahead() -> bool:
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		var flat_normal := Vector3(normal.x, 0.0, normal.z)
		if flat_normal.length() > 0.1 and flat_normal.normalized().dot(_aim) < -0.5:
			return true
	return false


## Off her path, to the side the point is on, and on ahead.
func _off_path(point: Vector3) -> Vector3:
	var to := flat(point) - flat(global_position)
	var side := to - _aim * to.dot(_aim)
	return (side.normalized() + _aim * 0.5).normalized() if side.length() > 0.05 else _aim


## Task 25, section 7: her run's reach ended short of a wall - she slipped to a
## stop: in phases 2-3 she turns and charges once more (as after a crash), then
## she stands open `boss/cleaner/slip_open` (not stunned: no shock, no daze).
func _slip() -> void:
	stop()
	collision_mask |= Layers.ENEMY_BODY | Layers.PLAYER_BODY
	_charges_left -= 1
	if _charges_left > 0:
		attack = CHARGE
		_aim = direction_to_target()
		_windup(CHARGE)
		return
	_charges_left = 0
	attack = &""
	slipped.emit()
	_enter(State.RECOVERY, tune(&"boss/cleaner/slip_open"))
	window_opened.emit(CHARGE, tune(&"boss/cleaner/slip_open"))


## She hits a wall, a column or a chunk: in phases 2-3 she turns and charges
## once more, then she is stunned (§7а.4: the window).
func _crash() -> void:
	stop()
	collision_mask |= Layers.ENEMY_BODY | Layers.PLAYER_BODY
	Events.camera_shake_requested.emit(CRASH_SHAKE)
	_charges_left -= 1
	if _charges_left > 0:
		attack = CHARGE
		_aim = direction_to_target()
		_windup(CHARGE)
		return
	_charges_left = 0
	attack = &""
	crashed.emit()
	_clip(CLIP_SHOCK, tune(&"boss/cleaner/charge_stun"))
	_enter(State.RECOVERY, tune(&"boss/cleaner/charge_stun"))
	_dazed_left = tune(&"boss/cleaner/charge_stun")
	window_opened.emit(CHARGE, tune(&"boss/cleaner/charge_stun"))


# --- the concierge --------------------------------------------------------------

## The room's doors of flats (EntryPoint doors): where her creeps come in and go.
func _doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null:
		return out
	for entry in arena.entry_points():
		if entry.get("kind", &"") == EntryPoint.KIND_DOOR:
			out.append(entry)
	return out


## Her creeps on the floor, not going away.
func _my_creeps() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(GROUP):
		var creep := node as Enemy
		if creep == null or creep == self or not creep.has_meta(TENANT_META) or creep.has_meta(LEAVING_META):
			continue
		if creep.health == null or creep.health.is_dead():
			continue
		out.append(creep)
	return out


## Each tick while she is the concierge: her waits run down, she keeps 6-8 m
## off the hero (but under her shield: she stands), her shield checks its wave
## and the creeps flung into her.
func _tick_concierge(delta: float) -> void:
	_keys_wait -= delta
	_whistle_wait -= delta
	_check_wait -= delta
	if shielded:
		_tick_shield()
		return
	if not has_live_target():
		return
	var distance := distance_to_target()
	var away := -direction_to_target()
	if distance < tune(&"boss/concierge/keep_min"):
		walk_to(global_position + away * 2.0, _walk_speed() * pace(), delta)
	elif distance > tune(&"boss/concierge/keep_max"):
		walk_to(target.global_position, _walk_speed() * pace(), delta)


## The keys out along her aim and back (BossKeysThrow); her hand empty till
## they are back. Then a pause: long while her creeps crowd the floor.
func _throw_keys() -> void:
	_keys_out = true
	var keys := BossKeysThrow.new().setup(self, weapon_point(), _aim, tune(&"boss/concierge/keys_reach"),
		tune(&"boss/concierge/keys_speed"), tune(&"boss/concierge/keys_damage"))
	get_parent().add_child(keys)
	var tool: Node3D = _tools.get(CONCIERGE)
	if tool != null:
		tool.visible = false
	if _my_creeps().size() >= roundi(tune(&"boss/concierge/keys_crowd")):
		_keys_wait = tune(&"boss/concierge/keys_pause_crowd")
	else:
		_keys_wait = _rng.randf_range(tune(&"boss/concierge/keys_pause_min"), tune(&"boss/concierge/keys_pause_max"))


## The keys back in her hand (BossKeysThrow calls it).
func _keys_back() -> void:
	_keys_out = false
	var tool: Node3D = _tools.get(CONCIERGE)
	if tool != null:
		tool.visible = true


## The whistle: 4-5 creeps through 2-3 doors, no more than the floor has room for.
func _whistle() -> void:
	var room := roundi(tune(&"boss/creeps_max")) - _my_creeps().size()
	var count := mini(_rng.randi_range(roundi(tune(&"boss/concierge/whistle_min")), roundi(tune(&"boss/concierge/whistle_max"))), room)
	# Rules §8в.12 (the critic's review): no waves at the boss - the phantoms of
	# the loop's psychosis come with her whistle, within her `boss/creeps_max`.
	var phantoms := PsychosisLoop.phantoms_now(get_tree())
	phantoms.resize(clampi(room - maxi(count, 0), 0, phantoms.size()))
	_call_creeps(count, false, phantoms)
	_whistle_wait = _rng.randf_range(tune(&"boss/concierge/whistle_every_min"), tune(&"boss/concierge/whistle_every_max"))


## The check of documents: her own wave of 4-6 with amber armbands; while they
## live her shield stands and she is out of reach.
func _check_documents() -> void:
	var room := roundi(tune(&"boss/creeps_max")) - _my_creeps().size()
	var count := mini(_rng.randi_range(roundi(tune(&"boss/concierge/check_min")), roundi(tune(&"boss/concierge/check_max"))), room)
	if count <= 0:
		return
	_call_creeps(count, true)
	_check_wait = tune(&"boss/concierge/check_every")
	_raise_shield()


## `count` creeps of hers through 2-3 of the room's doors; `shield`: the wave of
## her shield (an amber armband); `phantoms`: the scenes of the psychosis'
## phantoms coming after them (never with the shield's wave).
func _call_creeps(count: int, shield: bool, phantoms: Array[PackedScene] = []) -> void:
	var doors := _doors()
	if shield:
		phantoms = []
	if doors.is_empty() or count + phantoms.size() <= 0:
		return
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	var creep_scene := load("res://enemies/creep.tscn") as PackedScene
	var through := mini(_rng.randi_range(roundi(tune(&"boss/concierge/whistle_doors_min")), roundi(tune(&"boss/concierge/whistle_doors_max"))), doors.size())
	var first := _rng.randi_range(0, doors.size() - 1)
	for i in count + phantoms.size():
		var door: Dictionary = doors[(first + i % through) % doors.size()]
		var creep := (creep_scene if i < count else phantoms[i - count]).instantiate() as Enemy
		creep.setup(target, arena.nav if arena != null else null)
		creep.set_meta(TENANT_META, true)
		if shield:
			creep.set_meta(SHIELD_META, true)
			creep.add_child(_armband())
		get_parent().add_child(creep)
		creep.enter_from(door, TENANT_ENTRY_SEC + 0.3 * floori(float(i) / through))


## The amber band round a creep of her shield's wave (the Housekeeper's light,
## the art bible §2.7: no signal colour).
static func _armband() -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.46
	var amber := StandardMaterial3D.new()
	amber.albedo_color = COLOR_AMBER
	amber.emission_enabled = true
	amber.emission = COLOR_AMBER
	amber.emission_energy_multiplier = 1.5
	ring.material = amber
	var band := MeshInstance3D.new()
	band.name = "Armband"
	band.mesh = ring
	band.position = Vector3(0.0, 1.25, 0.0)
	band.scale = Vector3(1.0, 0.4, 1.0)
	return band


func _shield_wave() -> Array[Enemy]:
	return _my_creeps().filter(func(creep: Enemy) -> bool: return creep.has_meta(SHIELD_META))


func _raise_shield() -> void:
	shielded = true
	if _shield == null:
		var dome := SphereMesh.new()
		dome.radius = body_radius + 0.5
		dome.height = 3.4
		var amber := StandardMaterial3D.new()
		amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amber.albedo_color = Color(COLOR_AMBER, SHIELD_ALPHA)
		amber.cull_mode = BaseMaterial3D.CULL_DISABLED
		dome.material = amber
		_shield = MeshInstance3D.new()
		_shield.name = "Shield"
		_shield.mesh = dome
		_shield.position = Vector3(0.0, 1.5, 0.0)
		_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shield)
	_shield.visible = true
	_glow_keys(true)
	shield_raised.emit()


## Her shield stands while its wave lives; a creep flying into her at
## `break_speed` breaks it too.
func _tick_shield() -> void:
	if _shield_wave().is_empty():
		_break_shield(&"wave")
		return
	var here := flat(global_position)
	for node in get_tree().get_nodes_in_group(GROUP):
		var other := node as Enemy
		if other == null or other == self:
			continue
		var push := other._knockback
		if push.length() < tune(&"boss/concierge/break_speed"):
			continue
		var to_her := here - flat(other.global_position)
		if to_her.length() <= body_radius + other.body_radius + 0.3 and push.dot(to_her) > 0.0:
			_break_shield(&"thrown")
			return


func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	if victim == self and shielded:
		_break_shield(&"thrown")


## Her shield down: by the wave or a flung creep she is stunned (the window);
## at her change it only falls. Its wave are ordinary creeps from now on.
func _break_shield(cause: StringName) -> void:
	if not shielded:
		return
	shielded = false
	if _shield != null:
		_shield.visible = false
	_glow_keys(false)
	for creep in _shield_wave():
		creep.remove_meta(SHIELD_META)
		var band := creep.get_node_or_null(^"Armband")
		if band != null:
			band.queue_free()
	shield_broken.emit(cause)
	if cause == &"change":
		return
	say(Strings.of(LINE_SHIELD))
	attack = &""
	stop()
	_clip(CLIP_SHOCK, tune(&"boss/concierge/check_stun"))
	_enter(State.RECOVERY, tune(&"boss/concierge/check_stun"))
	_dazed_left = tune(&"boss/concierge/check_stun")
	window_opened.emit(CHECK, tune(&"boss/concierge/check_stun"))


## The keys in her hand glow amber while her shield stands.
func _glow_keys(on: bool) -> void:
	var tool: Node3D = _tools.get(CONCIERGE)
	if tool == null:
		return
	for node in tool.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if on:
			var amber := StandardMaterial3D.new()
			amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			amber.albedo_color = Color(COLOR_AMBER, 0.6)
			mesh.material_overlay = amber
		else:
			mesh.material_overlay = null


## At her change her creeps go out through the nearest doors (§7а.5); on the
## way they can be hit and grabbed.
func _send_away() -> void:
	var doors := _doors()
	for creep in _my_creeps():
		creep.set_meta(LEAVING_META, true)
		creep.target = null
		var door := flat(creep.global_position)
		var best := INF
		for entry in doors:
			var at: Vector3 = entry.get("at", Vector3.ZERO)
			var distance := flat(at).distance_to(flat(creep.global_position))
			if distance < best:
				best = distance
				door = flat(at)
		_leaving.append({"creep": creep, "door": door, "left": tune(&"boss/concierge/leave_sec")})


func _tick_leaving(delta: float) -> void:
	for going in _leaving.duplicate():
		# Checked before the cast: casting a freed one is itself an error (QA, soak).
		var held: Variant = going["creep"]
		if not is_instance_valid(held) or not held is Enemy:
			_leaving.erase(going)
			continue
		var creep := held as Enemy
		if creep.health == null or creep.health.is_dead():
			_leaving.erase(going)
			continue
		going["left"] = float(going["left"]) - delta
		var door: Vector3 = going["door"]
		var distance := flat(creep.global_position).distance_to(door)
		if float(going["left"]) <= 0.0 or distance <= LEAVE_AT:
			_leaving.erase(going)
			creep.queue_free()
			continue
		if creep.is_held() or creep.is_thrown():
			continue
		var speed := maxf(distance / maxf(float(going["left"]), 0.1), 3.0)
		creep.walk_to(door, speed, delta)


# --- her head-drum and her tools (§7а.6, the design of the author) ------------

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
## The concierge: her pause after a blow of hers; the amber of the
## Housekeeper's light (art bible §2.7) on her shield, her keys and her wave;
## how close to a door a leaving creep goes out; how soon she looks again for a
## blow when there is none.
const KEYS_RECOVER := 0.5
const COLOR_AMBER := Color(1.0, 0.55, 0.15)
## Her lines: plain white, no signal colour.
const COLOR_LINE := Color(0.92, 0.93, 0.95)
const SHIELD_ALPHA := 0.22
const LEAVE_AT := 0.8
const LOOK_AGAIN_SEC := 0.25
## Her big blows: the pause after each is a window to punish her (§7а.2).
const WINDOW_BLOWS: Array[StringName] = [SLAM, BOIL, MOP, COLLAPSE]
## §7а.6, her lines: a caption over her for LINE_SEC at her change, when she
## calls creeps, when her shield is broken, in the finale. Stand-ins till the
## texts come with the story (the author's three, the rest mine).
const LINE_SEC := 1.5
const LINE_FADE := 0.3
const LINES_CHANGE: Dictionary[StringName, StringName] = {
	COOK: &"BOSS_SAYS_COOK", CLEANER: &"BOSS_SAYS_CLEANER", CONCIERGE: &"BOSS_SAYS_CONCIERGE",
}
const LINE_CALL := &"BOSS_SAYS_CALL"
const LINE_SHIELD := &"BOSS_SAYS_SHIELD"
const LINE_FINALE := &"BOSS_SAYS_FINALE"
## §7а.2: the sound of each persona (sfx_synth stand-ins) - the cook's pots and
## hiss, the cleaner's splash and crash, the concierge's whistle.
const VOICES: Dictionary[StringName, StringName] = {
	COOK: &"boss_cook", CLEANER: &"boss_cleaner", CONCIERGE: &"boss_whistle",
}
const SHIELD_META := &"boss_shield"
const LEAVING_META := &"boss_leaving"
const SPARK_SIZE := 0.07
## The violet over the model in the glitch: her body still seen through it.
## The violet over the model in the glitch flickers between these (the lead's
## viewer: stronger, the drum and its faces went one violet blot).
const GLITCH_ALPHA := 0.2
const GLITCH_FLICKER := 0.1
const PLACE_BELT := Vector3(-0.75, 1.1, 0.0)
const PLACE_BACK := Vector3(0.0, 1.7, 0.85)
const TOOLS: Dictionary[StringName, String] = {COOK: "Tool_Ladle", CLEANER: "Tool_Mop", CONCIERGE: "Tool_Keys"}
const COLOR_FACE := Color(0.62, 0.55, 0.5)
const COLOR_EYE_OFF := Color(0.12, 0.08, 0.08)

var _head: Node3D
var _eyes: Dictionary[StringName, StandardMaterial3D] = {}
var _tools: Dictionary[StringName, Node3D] = {}
var _head_from: float = 0.0
var _head_to: float = 0.0


## The angle the drum turns to so the face of `who` looks forward: on the model
## its knob (boss/face_angle_*), on the stand-in a third of a turn each.
func _face_turn(who: StringName) -> float:
	if look != null:
		return deg_to_rad(_face_angle(CONCIERGE) - _face_angle(who))
	return -deg_to_rad(120.0) * PERSONAS.find(who)


## Where the face of `who` looks on the model, degrees (boss/face_angle_*).
func _face_angle(who: StringName) -> float:
	return tune(StringName("boss/face_angle_" + String(who)))


## The drum turned to `angle` (radians): the head bone on the model, the ring on the stand-in.
func _set_drum(angle: float) -> void:
	if look != null:
		look.drum_angle = angle
	elif _head != null:
		_head.rotation.y = angle


func _drum() -> float:
	if look != null:
		return look.drum_angle
	return _head.rotation.y if _head != null else 0.0


func _build_look() -> void:
	var holder := visual if visual != null else self
	if look != null:
		_build_on_model()
		return
	_head = Node3D.new()
	_head.name = "HeadDrum"
	_head.position = Vector3(0.0, HEAD_Y, 0.0)
	holder.add_child(_head)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_THING
	steel.metallic = 0.6
	steel.roughness = 0.45
	_head.add_child(_part(_cylinder(0.28, 0.5), steel, Vector3.ZERO, Vector3.ZERO))
	var skin := StandardMaterial3D.new()
	skin.albedo_color = COLOR_FACE
	for index in PERSONAS.size():
		var who := PERSONAS[index]
		var face := Node3D.new()
		face.name = "Face_%s" % String(who).capitalize()
		face.rotation.y = deg_to_rad(120.0) * index
		_head.add_child(face)
		face.add_child(_part(_box(Vector3(0.34, 0.42, 0.06)), skin, Vector3(0.0, 0.0, -FACE_OUT), Vector3.ZERO))
		var eye := StandardMaterial3D.new()
		eye.albedo_color = COLOR_EYE_OFF
		_eyes[who] = eye
		for side: float in [-1.0, 1.0]:
			face.add_child(_part(_sphere(0.035), eye, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.04), Vector3.ZERO))
		match who:
			COOK:
				# The cap of the cook.
				face.add_child(_part(_cylinder(0.14, 0.22), skin, Vector3(0.0, 0.3, -FACE_OUT + 0.05), Vector3.ZERO))
			CLEANER:
				# The kerchief of the cleaner.
				face.add_child(_part(_box(Vector3(0.38, 0.14, 0.12)), steel, Vector3(0.0, 0.2, -FACE_OUT + 0.02), Vector3.ZERO))
			_:
				# The glasses of the old concierge.
				for side: float in [-1.0, 1.0]:
					face.add_child(_part(_torus(0.06), steel, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.05), Vector3(PI * 0.5, 0.0, 0.0)))
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_THING
	material.roughness = 0.6
	for who in PERSONAS:
		var tool := Node3D.new()
		tool.name = TOOLS[who]
		match who:
			COOK:
				# A short ladle with a big bowl: seen from above.
				tool.add_child(_part(_cylinder(0.045, 0.7), material, Vector3(0.0, 0.3, 0.0), Vector3.ZERO))
				tool.add_child(_part(_sphere(0.27), steel, Vector3(0.0, -0.15, 0.0), Vector3.ZERO))
			CLEANER:
				# The mop: the model of the props when it is there.
				var mop := ObstacleLook.scene_of("mop")
				if mop != null:
					var model := mop.instantiate() as Node3D
					var box := ObstacleLook.bounds_of("mop")
					var scale := MOP_LENGTH / maxf(box.size.y, 0.001)
					model.scale = Vector3.ONE * scale
					model.position = Vector3(-box.get_center().x, -box.position.y - box.size.y * 0.5, -box.get_center().z) * scale
					tool.add_child(model)
				else:
					tool.add_child(_part(_cylinder(0.04, MOP_LENGTH), material, Vector3.ZERO, Vector3.ZERO))
					tool.add_child(_part(_box(Vector3(0.55, 0.16, 0.26)), material, Vector3(0.0, -MOP_LENGTH * 0.5, 0.0), Vector3.ZERO))
			_:
				# A big bunch of keys with its whistle.
				tool.add_child(_part(_torus(0.22), steel, Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0)))
				for i in 5:
					tool.add_child(_part(_box(Vector3(0.05, 0.3, 0.03)), material, Vector3(-0.16 + i * 0.08, -0.3, 0.0), Vector3(0.0, 0.0, -0.35 + i * 0.17)))
				tool.add_child(_part(_cylinder(0.05, 0.22), steel, Vector3(0.26, -0.12, 0.0), Vector3(0.0, 0.0, PI * 0.5)))
		holder.add_child(tool)
		_tools[who] = tool


## On the model (§7а.6): two glowing points of eyes on each face, children of
## its head bone, on the drum where each face looks, and a weak red light before
## the active one; the tools in her fist, at her belt, on her back.
func _build_on_model() -> void:
	var head := look.attachment(&"head")
	if head != null:
		for who in PERSONAS:
			var eye := StandardMaterial3D.new()
			eye.albedo_color = COLOR_EYE_OFF
			_eyes[who] = eye
			var angle := _face_angle(who)
			var glow := OmniLight3D.new()
			glow.name = "EyeLight_%s" % String(who).capitalize()
			glow.light_color = Palette.DANGER
			glow.light_energy = EYE_LIGHT
			glow.omni_range = EYE_LIGHT_REACH
			glow.position = look.eye_position(angle, 0.0, BossLook.EYES_AT + 0.12)
			glow.visible = false
			head.add_child(glow)
			_eye_lights[who] = glow
			for side: float in [-1.0, 1.0]:
				var point := _part(_sphere(EYE_SIZE), eye, look.eye_position(angle, side), Vector3.ZERO)
				point.name = "Eye_%s_%s" % [String(who).capitalize(), "L" if side < 0.0 else "R"]
				head.add_child(point)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.56, 0.58)
	steel.metallic = 0.6
	steel.roughness = 0.45
	for who in PERSONAS:
		var tool := Node3D.new()
		tool.name = TOOLS[who]
		_tool_parts(who, tool, steel)
		_tools[who] = tool
		look.attachment(&"hand").add_child(tool)


## The parts of the tool of `who`, held at its origin, going out along +Y (the
## keys hang along -Y), in metres of the world (stand-ins till the models
## come; the mop is the model of the props).
func _tool_parts(who: StringName, tool: Node3D, steel: Material) -> void:
	match who:
		COOK:
			var ladle := BossLook.held_model(&"ladle", tune(&"boss/cook/ladle_scale"))
			if ladle != null:
				tool.add_child(ladle)
				return
			tool.add_child(_part(_cylinder(0.022, 0.75), steel, Vector3(0.0, 0.3, 0.0), Vector3.ZERO))
			var bowl := SphereMesh.new()
			bowl.radius = 0.15
			bowl.height = 0.15
			bowl.is_hemisphere = true
			tool.add_child(_part(bowl, steel, Vector3(0.0, 0.72, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))
		CLEANER:
			var mop := BossLook.held_model(&"mop")
			if mop != null:
				tool.add_child(mop)
			else:
				tool.add_child(_part(_cylinder(0.025, MOP_LENGTH), steel, Vector3(0.0, MOP_LENGTH * 0.43, 0.0), Vector3.ZERO))
		_:
			var keys := BossLook.held_model(&"keys")
			if keys != null:
				tool.add_child(keys)
				return
			var ring := TorusMesh.new()
			ring.inner_radius = 0.1
			ring.outer_radius = 0.125
			tool.add_child(_part(ring, steel, Vector3(0.0, -0.11, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))
			for k in 6:
				tool.add_child(_part(_box(Vector3(0.03, 0.2, 0.012)), steel, Vector3(-0.09 + 0.036 * k, -0.32, 0.0), Vector3(0.0, 0.0, deg_to_rad(-20.0 + 8.0 * k))))
			tool.add_child(_part(_cylinder(0.025, 0.09), steel, Vector3(0.14, -0.24, 0.0), Vector3(0.0, 0.0, PI * 0.5)))


## On the model: puts `who`'s tool at `place` (&"hand" or its own place), at
## once or flying there in TOOL_FLIGHT; firm in the fist.
func _put_tool(who: StringName, place: StringName, at_once: bool) -> void:
	var tool: Node3D = _tools.get(who)
	var to := look.attachment(place) if look != null else null
	if tool == null or to == null:
		return
	if _dangling == who:
		_dangling = &""
	if tool.get_parent() != to:
		tool.reparent(to, true)
	_tool_place[who] = place
	_tool_to[who] = look.tool_transform(TOOL_IDS[who], place, tune(&"boss/cook/ladle_scale") if who == COOK else 1.0)
	if at_once:
		tool.transform = _tool_to[who]
		_tool_left.erase(who)
	else:
		_tool_from[who] = tool.transform
		_tool_left[who] = TOOL_FLIGHT


func _fly_tools(delta: float) -> void:
	for who: StringName in _tool_left.keys():
		_tool_left[who] -= delta
		var share := 1.0 - clampf(_tool_left[who] / TOOL_FLIGHT, 0.0, 1.0)
		var tool: Node3D = _tools[who]
		tool.transform = _tool_from[who].interpolate_with(_tool_to[who], share)
		if _tool_left[who] <= 0.0:
			_tool_left.erase(who)


## On the model: the keys of `who` hang from her fist (`shocked`: and swing
## with the shocks), or (&"") the ones hanging are held firm again; any other
## tool stays firm in the fist.
func _hold_loose(who: StringName, shocked: bool) -> void:
	if look == null:
		return
	if who != CONCIERGE:
		who = &""
	if _dangling != &"" and _dangling != who:
		_put_tool(_dangling, &"hand", true)
	_dangling = who
	_shocked = shocked and who != &""
	if who == &"":
		return
	var tool: Node3D = _tools.get(who)
	if tool == null:
		_dangling = &""
		return
	if tool.get_parent() != self:
		tool.reparent(self, true)
	_tool_place[who] = &"hand"
	_tool_left.erase(who)
	_dangle()


## The hanging tool follows her fist: down and a little outwards, off her body,
## never through the floor, swinging with the shocks (the keys hang ring up).
func _dangle() -> void:
	if look == null or _dangling == &"":
		return
	var tool: Node3D = _tools.get(_dangling)
	var hand := look.attachment(&"hand")
	if tool == null or hand == null:
		return
	var fist := hand.global_transform * look.grip_at()
	var outward := Vector3(fist.x - global_position.x, 0.0, fist.z - global_position.z)
	outward = outward.normalized() if outward.length() > 0.01 else Vector3.LEFT
	var id: StringName = TOOL_IDS[_dangling]
	var length: float = BossLook.TOOL_LENGTH[id] * (tune(&"boss/cook/ladle_scale") if _dangling == COOK else 1.0)
	var least := DANGLE_MIN_DEG if _shocked else 3.0
	var lean := maxf(least, rad_to_deg(acos(clampf((fist.y - global_position.y - 0.05) / length, -1.0, 1.0))))
	var t := _dangle_time
	lean += DANGLE_SWING_DEG * sin(t * 23.0) * sin(t * 7.0) if _shocked else 4.0 * sin(t * 2.5)
	var y := (Vector3.DOWN * cos(deg_to_rad(lean)) + outward * sin(deg_to_rad(lean))).normalized()
	var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.99 else Vector3.RIGHT
	tool.global_transform = Transform3D(Basis(x, y, x.cross(y)), fist)


## Each tick on the model: the hanging tool follows the fist; the shock of a
## stun wears off; the keys in her hand hang from it.
func _tick_hold(delta: float) -> void:
	if look == null:
		return
	_dangle_time += delta
	if _shock_left > 0.0:
		_shock_left -= delta
		if _shock_left <= 0.0 and state != State.GLITCH:
			_hold_loose(&"", false)
	if _dangling == &"" and state != State.GLITCH and _tool_place.get(CONCIERGE, &"") == &"hand" and not _tool_left.has(CONCIERGE):
		_hold_loose(CONCIERGE, false)
	var held := persona if state != State.GLITCH else _next_persona
	look.guard_wrist = held != CONCIERGE and _tool_place.get(held, &"") == &"hand" and not _tool_left.has(held)
	_dangle()


## True when the tool of `who` is in her hand (on the model or the stand-in).
func tool_in_hand(who: StringName) -> bool:
	if look != null:
		return _tool_place.get(who, &"") == &"hand" and not _tool_left.has(who)
	var tool: Node3D = _tools.get(who)
	return tool != null and tool.position.is_equal_approx(PLACE_HAND)


## The turn of her head-drum now, radians.
func drum_angle() -> float:
	return _drum()


## The moment `key` (a knob boss/anim_*) of the change now, in its drawn time
## of ANIM_SEC: phase 3 has its own moments (PHASE3_AT, in its seconds).
func _anim_at(key: StringName) -> float:
	if _glitch_phase >= 3 and PHASE3_AT.has(key):
		return tune(PHASE3_AT[key]) * ANIM_SEC / maxf(_glitch_len, 0.01)
	return tune(key)


## How much shorter the glitch now is than the change drawn in it (ANIM_SEC).
func _anim_k() -> float:
	return _glitch_len / ANIM_SEC


## Plays her clip `clip` over `seconds` on the model.
func _clip(clip: String, seconds: float) -> void:
	if look != null:
		look.play_action(clip, seconds)


## The tool of `who` in her hand, the other two at her belt and on her back.
func _hold(who: StringName) -> void:
	if look != null:
		_dangling = &""
		_shock_left = 0.0
		for face in PERSONAS:
			_put_tool(face, &"hand" if face == who else BossLook.rest_place(TOOL_IDS[face]), true)
		look.glitch_alpha = 0.0
		look.arm_spread = 1.0
		look.stutter(false)
		look.set_persona(who)
		return
	var others := PERSONAS.filter(func(p: StringName) -> bool: return p != who)
	_tools[who].position = PLACE_HAND
	_tools[who].rotation = Vector3.ZERO
	_tools[others[0]].position = PLACE_BELT
	_tools[others[0]].rotation = Vector3(0.0, 0.0, 0.4)
	_tools[others[1]].position = PLACE_BACK
	_tools[others[1]].rotation = Vector3(0.0, 0.0, 0.8)


## Red eyes on the active face only.
func _light_eyes(who: StringName) -> void:
	for face: StringName in _eyes:
		var eye := _eyes[face]
		eye.emission_enabled = face == who
		eye.emission = Palette.DANGER
		eye.emission_energy_multiplier = 3.0
		eye.albedo_color = Palette.DANGER if face == who else COLOR_EYE_OFF
	for face: StringName in _eye_lights:
		_eye_lights[face].visible = face == who


## The turn of the drum: to the face of `who`, over the glitch (or at once).
func _turn_head(who: StringName, at_once: bool) -> void:
	if _head == null and look == null:
		return
	_head_from = _drum()
	_head_to = _face_turn(who)
	if at_once:
		_set_drum(_head_to)


var _anim_old_place: Vector3 = Vector3.ZERO
var _anim_old_turn: Vector3 = Vector3.ZERO
var _anim_cues: int = 0
var _sparks: CPUParticles3D
var _audio: Node


## §7а.7, the change of persona `t` seconds into the glitch:
## - to anim_shudder_end the drum shudders on its place (+-anim_shudder_deg,
##   anim_shudder_count times), the old eyes blink out, violet sparks on her
##   body, she bends; a crackle;
## - to anim_turn_end it turns 120 degrees past to anim_overshoot_deg and back,
##   slowing at the end, all eyes dark, the old tool goes where the new one was;
##   a clank, the click of the lock;
## - to anim_eyes_end the new eyes light, blinking for anim_blink, the new tool
##   comes to her hand;
## - to the end she straightens up.
func _animate_change(t: float) -> void:
	if _head == null and look == null:
		return
	var shudder_end := _anim_at(&"boss/anim_shudder_end")
	var turn_end := _anim_at(&"boss/anim_turn_end")
	var eyes_end := _anim_at(&"boss/anim_eyes_end")
	var glitch := ANIM_SEC
	var turn := wrapf(_head_to - _head_from, -PI, PI)
	var over := deg_to_rad(tune(&"boss/anim_overshoot_deg")) / deg_to_rad(120.0)
	_sparks_on(t < turn_end)
	if look != null:
		look.glitch_alpha = GLITCH_ALPHA + GLITCH_FLICKER * sin(t * 40.0)
		# §8г.17: the tool goes from her hand and comes into it in the noise.
		if t >= _anim_at(&"boss/anim_tool_out") and _tool_place.get(persona, &"") == &"hand":
			look.noise_tool(_tools.get(persona))
			_put_tool(persona, BossLook.rest_place(TOOL_IDS[persona]), false)
		if t >= _anim_at(&"boss/anim_tool_in") and _tool_place.get(_next_persona, &"") != &"hand":
			_put_tool(_next_persona, &"hand", false)
			look.noise_tool(_tools.get(_next_persona))
	var bend := deg_to_rad(tune(&"boss/anim_bend_deg"))
	if visual != null and look == null:
		var leaning := clampf(t / maxf(shudder_end, 0.01), 0.0, 1.0)
		if t > eyes_end:
			leaning = 1.0 - clampf((t - eyes_end) / maxf(glitch - eyes_end, 0.01), 0.0, 1.0)
		visual.rotation.x = -bend * leaning
	if t < shudder_end:
		var count := 1.0 if _glitch_phase >= 3 else maxf(tune(&"boss/anim_shudder_count"), 1.0)
		var phase := t / maxf(shudder_end, 0.01) * count * TAU
		_set_drum(_head_from + deg_to_rad(tune(&"boss/anim_shudder_deg")) * sin(phase))
		var blinking := int(t / 0.06) % 2 == 0 and t < shudder_end * 0.7
		_eyes_lit(persona if blinking else &"")
		return
	if t < turn_end:
		# §8г.17: her body hangs in the glitch, the drum turns with its clicks.
		_cue(1, &"drum_spin")
		var share := (t - shudder_end) / maxf(turn_end - shudder_end, 0.01)
		var reach := 0.0
		if _extra_turns > 0:
			# Phase 3: it spins by itself, slowing to a click on the new face.
			var whole := turn + signf(turn if absf(turn) > 0.001 else -1.0) * TAU * _extra_turns
			_set_drum(_head_from + whole * (1.0 - (1.0 - share) * (1.0 - share)))
		elif share < 0.7:
			var a := share / 0.7
			reach = over * (a * a * (3.0 - 2.0 * a))
		else:
			var b := (share - 0.7) / 0.3
			reach = lerpf(over, 1.0, 1.0 - (1.0 - b) * (1.0 - b))
		if _extra_turns <= 0:
			_set_drum(_head_from + turn * reach)
		_eyes_lit(&"")
		if look != null:
			return
		var old_tool := _tools[persona]
		old_tool.position = PLACE_HAND.lerp(_anim_old_place, clampf(share * 1.3, 0.0, 1.0))
		old_tool.rotation = Vector3.ZERO.lerp(_anim_old_turn, clampf(share * 1.3, 0.0, 1.0))
		return
	_cue(2, &"drum_skip")
	_set_drum(_head_from + turn)
	var lit := t - turn_end
	var blink := tune(&"boss/anim_blink")
	_eyes_lit(_next_persona if lit >= blink or int(lit / 0.05) % 2 == 0 else &"")
	if look != null:
		if t >= eyes_end and _anim_cues < 3:
			_anim_cues = 3
			# §8г.17: the reboot - at a jerk into the new persona's stance, her
			# walk with it (§8г.22).
			look.set_persona(_next_persona)
			look.stutter(false)
			_hold_loose(&"", false)
		return
	if t < eyes_end:
		var share := (t - turn_end) / maxf(eyes_end - turn_end, 0.01)
		var new_tool := _tools[_next_persona]
		new_tool.position = _anim_old_place.lerp(PLACE_HAND, share)
		new_tool.rotation = _anim_old_turn.lerp(Vector3.ZERO, share)
		var old_tool := _tools[persona]
		old_tool.position = _anim_old_place
		old_tool.rotation = _anim_old_turn


## §7а.7, the finale: the drum spins on without a stop, anim_spins turns over
## the glitch, the eyes blink on the three faces in turn, the scream of all three.
func _animate_finale(t: float) -> void:
	if _head == null and look == null:
		return
	var share := clampf(t / maxf(tune(&"boss/fall_glitch"), 0.01), 0.0, 1.0)
	_set_drum(_head_from + TAU * tune(&"boss/anim_spins") * share)
	_sparks_on(true)
	_eyes_lit(PERSONAS[int(t / 0.12) % PERSONAS.size()])
	if look != null:
		look.glitch_alpha = GLITCH_ALPHA + 0.05 + GLITCH_FLICKER * sin(t * 40.0)
	if visual != null and look == null:
		visual.rotation.x = -deg_to_rad(tune(&"boss/anim_bend_deg")) * minf(share * 3.0, 1.0)


## The eyes of `who` lit, the others dark (none for &"").
func _eyes_lit(who: StringName) -> void:
	for face: StringName in _eyes:
		var on := face == who
		var eye := _eyes[face]
		eye.emission_enabled = on
		eye.emission = Palette.DANGER
		eye.emission_energy_multiplier = 3.0
		eye.albedo_color = Palette.DANGER if on else COLOR_EYE_OFF
	for face: StringName in _eye_lights:
		_eye_lights[face].visible = face == who


## The `index`-th sound of the change, once a glitch.
func _cue(index: int, sound: StringName) -> void:
	if _anim_cues >= index:
		return
	_anim_cues = index
	_sound(sound)
	# §8г.17: a click of the drum bursts the noise.
	if look != null:
		look.noise_burst()


## Stunned: the drum's stun does not stun her (stun()), her crash and her
## broken shield do (§7а.4).
func is_stunned() -> bool:
	return super.is_stunned() or _dazed_left > 0.0


## Says `text` over her head for LINE_SEC (§7а.6).
func say(text: String) -> void:
	if _line == null or text.is_empty():
		return
	_line.text = text
	_line.visible = true
	_line.modulate = COLOR_LINE
	_line_left = LINE_SEC
	line_said.emit(text)


func _tick_line(delta: float) -> void:
	if _line_left <= 0.0:
		return
	_line_left -= delta
	_line.modulate = Color(COLOR_LINE, clampf(_line_left / LINE_FADE, 0.0, 1.0))
	if _line_left <= 0.0:
		_line.visible = false


## The sound of her persona now (§7а.2).
func _voice() -> void:
	if VOICES.has(persona):
		_sound(VOICES[persona])


## A sound of the room's AudioDirector (stand-ins of sfx_synth, §7а.7).
func _sound(sound: StringName) -> void:
	if _audio == null or not is_instance_valid(_audio):
		_audio = null
		for node in get_tree().root.find_children("*", "Node", true, false):
			if node is AudioDirector:
				_audio = node
				break
	if _audio != null:
		(_audio as AudioDirector).play(sound)


## Violet sparks on her body alone (§7а.3).
func _sparks_on(on: bool) -> void:
	if _sparks == null:
		_sparks = CPUParticles3D.new()
		_sparks.name = "GlitchSparks"
		_sparks.amount = 40
		_sparks.lifetime = 0.35
		_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_sparks.emission_sphere_radius = 0.9
		_sparks.direction = Vector3.UP
		_sparks.spread = 180.0
		_sparks.initial_velocity_min = 0.6
		_sparks.initial_velocity_max = 2.0
		_sparks.gravity = Vector3.ZERO
		var spark := QuadMesh.new()
		# Small of itself: the particles' own scale is not to be trusted with a billboard.
		spark.size = Vector2(SPARK_SIZE, SPARK_SIZE)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		glow.albedo_color = COLOR_GLITCH
		spark.material = glow
		_sparks.mesh = spark
		_sparks.position = Vector3(0.0, 1.6, 0.0)
		_sparks.emitting = false
		(visual if visual != null else self).add_child(_sparks)
	_sparks.emitting = on


static func _part(mesh: PrimitiveMesh, material: Material, at: Vector3, turn: Vector3) -> MeshInstance3D:
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	return node


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _torus(radius: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.8
	mesh.outer_radius = radius
	return mesh


# --- the finale -----------------------------------------------------------------

## At 0 %: the glitch and the scream of all three, then dragged to the rubbish
## chute (the room's hatch nearest to her; where she stands when there is none)
## and down it.
## Her finale; `final_blow`: the damage of the blow that felled her (not yet
## counted in her turn's record).
func _begin_fall(final_blow: float = 0.0) -> void:
	if state == State.FALLING:
		return
	attack = &""
	stop()
	_enter(State.FALLING, tune(&"boss/fall_glitch"))
	_paint(true)
	_word.text = "%s · %s · %s" % [tr(TITLES[COOK]), tr(TITLES[CLEANER]), tr(TITLES[CONCIERGE])]
	_fall_to = _chute()
	_dry()
	_falls.clear()
	# The last turn's record (§7а.11): what she took in it, the blow that felled her too.
	turn_ended.emit(persona, _turn_damage + final_blow)
	_turn_damage = -final_blow
	_head_from = _drum()
	# §8г.17: the finale's glitch as a change's, the pose stuck.
	if look != null:
		look.stutter(true)
		look.noise_burst(tune(&"boss/anim_shudder_end"))
	say(Strings.of(LINE_FINALE))
	if look != null and _tool_place.get(persona, &"") == &"hand":
		# The author: empty hands in the finale too.
		_put_tool(persona, BossLook.rest_place(TOOL_IDS[persona]), false)
	_sound(&"drum_glitch")
	# No body while she is dragged to the chute: the rail round it would hold her.
	var shape := get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred(&"disabled", true)
	glitch_started.emit()


func _chute() -> Vector3:
	var arena := get_tree().get_first_node_in_group(ARENA_GROUP) as Arena
	if arena == null or arena.layout == null or arena.layout.hatches.is_empty():
		return flat(global_position)
	var best := Vector3.INF
	for hatch in arena.layout.hatches:
		var at := arena.to_global(Vector3(hatch.get_center().x, 0.0, hatch.get_center().y))
		if best == Vector3.INF or flat_distance(at, global_position) < flat_distance(best, global_position):
			best = flat(at)
	return best


func _tick_fall(delta: float) -> void:
	if _state_left > 0.0:
		stop()
		_animate_finale(tune(&"boss/fall_glitch") - _state_left)
		return
	stop()
	var to := _fall_to - flat(global_position)
	if to.length() > 0.05 and _sinking <= 0.0:
		# Dragged there straight, through whatever stands in the way (the
		# chute's own rail too): moved, not walked.
		var step := minf(FALL_SPEED * delta, to.length())
		global_position += to.normalized() * step
		return
	if _sinking <= 0.0:
		if look != null:
			look.stutter(false)
		_clip(CLIP_FALL, SINK_SEC)
		if look != null:
			look.glitch_alpha = 0.0
			_eyes_lit(&"")
	_sinking += delta
	if visual != null:
		visual.position.y = -3.0 * clampf(_sinking / SINK_SEC, 0.0, 1.0)
	if _sinking >= SINK_SEC:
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
