## The look of the hero (D-037): it walks and runs on its clips; the punches of a
## series are three parts of Punch_Combo_1 (it has four blows: left, right, then
## left and right together for the finisher), the dash is a vanish with a trail
## (rules §8г.12, DashVanish: no roll), the strike out of a dash is the
## finisher's double blow toward the aim (rules §8г.11). The grab
## holds a frame with the left arm out; letting go (the throw) shoves with the right.
## Punching, it faces where it aims; moving, where it goes.
##
## Rules §8г.15-16 (task 12): running and punching, the legs go on the run and
## the body and the arms on the blow (LegsFromRun); a teal trail behind the
## fists on a swing and a teal flash where a blow lands (PunchMarks); the blows
## faster with the fists («Рефлекс Палова»). Each blow's clip comes from its
## move: the author's Mixamo clip of the move (MIXAMO_FILES in MIXAMO_DIR, put on
## his skeleton by MixamoClip, into the library MIXAMO_LIBRARY), else its part
## of Punch_Combo_1. A Mixamo blow lands its frame when the game's blow lands
## (the hit-stop and the sound): the clip's windup plays in the game's time
## before the hit, its blow and return in the time after (_play_move).
class_name HeroLook
extends CharacterVisual

## The hero is never lost in a crowd (the critic's review of the run 1): where
## an enemy's body (anything) stands between him and the camera, his silhouette
## shows through in his teal (art bible §2: teal is his alone), drawn over the
## floor's red telegraphs too; where he is in plain sight nothing is added.
## A copy of each mesh of his model with XRAY_SHADER, which draws only where the
## scene's depth is nearer the camera than his body - and (§8яд.5г, task 25) not
## on his own pixels (his mask, MASK_REF): his own parts hiding each other laid
## teal over his whole body (the author's «мешанина»).
const XRAY_COLOR := Color(Palette.HERO, 0.9)
const XRAY_PRIORITY := 120
## The x-ray drawn only over his floor by this much (metres).
const XRAY_FLOOR := 0.01
const XRAY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled;
stencil_mode read, compare_not_equal, 2;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 0.75);
// The floor he stands on (the world's y): what is under it is the floor's to hide.
uniform float floor_y = -1000.0;
void fragment() {
	// The plan 26 A1 sheet: a foot dipping under the floor flickered teal through
	// it - never drawn under his own floor.
	if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < floor_y) {
		discard;
	}
	// Forward+ keeps a reversed depth: nearer is larger. Something nearer than his
	// body here hides him: only there the silhouette is drawn.
	float scene = texture(depth_texture, SCREEN_UV).r;
	if (scene <= FRAGCOORD.z + 0.00002) {
		discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.55 + 0.45 * rim);
}
"""
## Rules §8яд.5г (task 25, section 9; the author: «давай контур только по
## силуэту»): in a fight a thin teal line round his silhouette only - no ink
## line, no ink on his inner edges. His toon (still TOON_SHADER) is followed by
## MASK_SHADER, which marks his pixels in the stencil (MASK_REF, his alone: the
## others' toons write none), then OUTLINE_SHADER - an inverted hull OUTLINE_PX
## wide drawn only off his mask: the line never crosses his own body. Both in
## the transparent pass after every body (their priorities under the x-ray's,
## over the floor's telegraphs).
const MASK_REF := 2
## §8як.11 (the critic): 116, so the red seen through a column (SeeThrough, 117)
## lies after his mask - never on his body in front of it - and under his line.
const MASK_PRIORITY := 116
const OUTLINE_PRIORITY := 119
const OUTLINE_COLOR := Palette.HERO
const OUTLINE_PX := 2.0
const MASK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode write, compare_always, 2;
void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// A hair nearer than his drawn body (a reversed depth: nearer is larger), so
	// every pixel of his passes and is marked.
	POSITION.z += 0.0004 * POSITION.w;
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""
const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;
stencil_mode read, compare_not_equal, 2;
uniform vec4 line_color : source_color = vec4(0.32, 0.78, 0.76, 1.0);
uniform float width_px = 2.0;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 view_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 on_screen = (PROJECTION_MATRIX * vec4(view_normal, 0.0)).xy * VIEWPORT_SIZE;
	float length_px = length(on_screen);
	if (length_px > 1e-5) {
		clip.xy += on_screen / length_px * width_px * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}
void fragment() {
	ALBEDO = line_color.rgb;
	ALPHA = line_color.a;
}
"""
## §8яд.5г: under his feet a thin sharp teal ring with a dark edge (RING_*),
## not the soft spot; the aim's arrow on the floor (AimPivot/FloorArrow, its
## node kept: the shelter and the dash hide it as before) a small flat triangle
## at the ring (ARROW_*). The spot stays made, hidden.
const RING_RADIUS := 0.62
const RING_WIDTH := 0.05
const RING_EDGE := 0.11
const RING_HEIGHT := 0.03
const RING_EDGE_COLOR := Color(0.02, 0.03, 0.04)
const ARROW_FROM := 0.68
const ARROW_LENGTH := 0.26
const ARROW_WIDTH := 0.2
const ARROW_EDGE := 0.035
const RING_NAME := "HeroRing"
## §8яд.7 (the lead, after 21f93d2): the ring and its arrow over the enemies' red
## telegraphs - in a zone of a blow he must see where he stands, and the red
## fill laid over the ring turned it red-brown (red is the enemies' and the
## danger's only). Drawn in the transparent pass after the floor's telegraphs
## (Telegraph: priority 0) and under the punches' flashes (PunchMarks, 20), the
## depth test kept (bodies still hide it); its teal over its edge. On the
## characters' layer: the floor's decals (the enemies' spots, cull mask 1) tint
## nothing of it.
const RING_PRIORITY := 10
const RING_LAYERS := 1 << (CHARACTER_LAYER - 1)
## His spot is larger and brighter than an enemy's: he is found in the crowd by it.
const HERO_SPOT_RADIUS := 1.0
const HERO_SPOT_STRENGTH := 0.85
const HERO_SPOT_GLOW := 1.4

var _xray: Array[MeshInstance3D] = []
## Their one material (its floor_y follows his floor: _drive).
var _xray_material: ShaderMaterial
## §8к.7: calm (the shelter) as he was last told (Player.calm); his fight's walk,
## stance and walk speed kept while he is calm; the calm walk's own speed.
var _calm: bool = false
var _fight_moves: Array = []
var _calm_walk_speed: float = 0.0
## §8яд.6: his fight run's own speed, its planted foot's (_calm_run): 0 till read.
var _calm_run_speed: float = 0.0
## §8к.10 (the author, 5 December 2026): calm he wears no outline. His meshes ->
## what they wore in a fight ([material_override, then each surface's]) while
## they wear copies of their toon materials without the ink; those copies, made
## once (his toon -> its copy).
var _inked: Dictionary = {}
var _uninked: Dictionary = {}
## §8яд.5г: his toons' copies with the silhouette line (his toon -> its copy).
var _lined: Dictionary = {}
static var _mask: ShaderMaterial
var _ring: MeshInstance3D

const PUNCH := "Punch_Combo_1"
## Seconds of Punch_Combo_1 for each punch of the series: from x to y. The blow
## lands near the start of each: the fists hit `fists/windup` after the press.
const PUNCHES: Array[Vector2] = [Vector2(0.50, 0.75), Vector2(0.82, 1.0), Vector2(1.02, 1.6)]
const PUNCH_SEC := 0.22
## The strike out of a dash: the double blow, quicker.
const DASH_STRIKE := Vector2(1.02, 1.45)
const DASH_STRIKE_SEC := 0.3
## The strong strike plays the same double blow over its windup and this after it.
const STRIKE_BLOW_SEC := 0.15
## §8яд.5а: the throw of an aim chamber - its clip's release this soon after the press.
const THROW_RELEASE_SEC := 0.1
## The left arm stretched out (held while the hands are full), and the shove of the throw.
const ARM_OUT_AT := 0.62
const THROW := Vector2(1.25, 1.45)
const THROW_SEC := 0.18
## The blows by move (rules §8г.16): the series' jab, cross and hook, the strong
## strike, the strike out of a dash.
const JAB := &"jab"
const CROSS := &"cross"
const HOOK := &"hook"
const STRIKE := &"strike"
const DASH_STRIKE_MOVE := &"dash_strike"
const SERIES_MOVES: Array[StringName] = [JAB, CROSS, HOOK]
## The author's clips: the library in the model's player and the folder they
## are loaded from (a .glb or .fbx named by the move, «Without Skin»).
const MIXAMO_LIBRARY := &"mixamo"
const MIXAMO_DIR := "res://art/characters/hero/anims/mixamo"
## The lead's choice (assets/characters/hero/anims/mixamo/README.md): the file of
## each move; hook_lead and cross_alt lie by as spares. The strong strike is
## the long hook (its wide swing is the strike's arc of 110 degrees, he never
## turns his back on the aim); the uppercut, turning him round 100 degrees, is
## its other clip by the knob STRIKE_CLIP_KEY - the author chooses at the playtest.
const STRIKE_UPPERCUT := &"strike_uppercut"
const MIXAMO_FILES: Dictionary[StringName, String] = {
	&"jab": "jab.fbx", &"cross": "cross.fbx", &"hook": "hook.fbx",
	&"strike": "hook_long.fbx", &"strike_uppercut": "uppercut.fbx", &"dash_strike": "elbow_step.fbx",
	&"idle": "idle_boxing.fbx", &"hurt_small": "hurt_small.fbx", &"hurt_large": "hurt_large.fbx",
	&"death_knee": "death_knee.fbx", &"death_flyback": "death_flyback.fbx",
	&"grab_fall": "death_flyback.fbx",
	&"jog_forward": "jog_forward.fbx", &"idle_calm": "idle_breathing.fbx",
	# Rules §8н.8 (the author, 82c55c8): he comes to seated in the doctor's chair -
	# a seated clip of the doctor's (Mixamo, the three's: a path of its own).
	&"seated": "res://art/characters/doctor/anims/mixamo/hands_thighs.fbx",
	# Rules §8яб.7 (task 23): the chambers' own clips (CAST_MOVES).
	&"cast_wave": "pulse_ground.fbx", &"cast_cursed": "cursed_cast.fbx", &"cast_stun": "jam_cast.fbx",
	&"cast_chain": "bolt_cast.fbx", &"cast_casing": "casing_brace.fbx", &"cast_heartburst": "synth_throw.fbx",
	&"cast_arson": "canister_throw.fbx", &"cast_ram_drive": "ram_swing.fbx",
	# Task 25, section 8: the legs under a blow (LEGS_MOVES).
	&"walk_back": "walk_back.fbx", &"run_back": "run_back.fbx",
	&"strafe_left": "strafe_left.fbx", &"strafe_right": "strafe_right.fbx",
}
## Rules §8яб.7 (task 23): the strong strike that fires a chamber plays its
## clip (the lead's table) - module (DrumController.shot_under_hammer) -> move;
## «Стриж» keeps the strike's, as before. Played as the strike's: its blow on the
## strike's, its tail no longer. SWEEP_MOVE (§8яф.7, task 55): a strong strike that
## goes as «Таран-привод»'s sweep (Strike.is_sweeping) plays its swing, whatever fires.
const CAST_MOVES: Dictionary[StringName, StringName] = {
	&"wave": &"cast_wave", &"white_noise": &"cast_cursed", &"stun": &"cast_stun", &"chain": &"cast_chain",
	&"casing": &"cast_casing", &"heartburst": &"cast_heartburst", &"arson": &"cast_arson",
}
const SWEEP_MOVE := &"cast_ram_drive"
## The README of the clips: «the arm with the drum by the clip; a clip that
## casts with the other hand - mirror it». The drum is on his left forearm
## (DrumArm); these cast or throw with the right (measured on him: the right
## hand out 0.45-0.62 m at the blow), so they are mirrored (MixamoClip.mirrored).
const CAST_MIRRORED: Array[StringName] = [&"cast_stun", &"cast_chain", &"cast_casing", &"cast_heartburst", &"cast_arson", &"cast_ram_drive"]
## A cast's blow: the left hand furthest out ahead (the mirrored ones, the drum's
## arm); both hands out ahead together (an area cast: the cursed one's before
## §8яу.1, «Белый шум»'s, §8яу.19); both hands
## lowest (the fists into the floor of «Импульс»).
const CAST_BOTH_AHEAD: Array[StringName] = [&"cast_cursed"]
const CAST_LOW: Array[StringName] = [&"cast_wave"]
## Rules §8г.22 (task 12): the moves that are no blows - the stance standing
## (round), a light hurt as a layer over the body (the legs run on), a heavy one
## (a brute, the boss, a blast) with the whole body, the deaths (on a knee; from
## a heavy blow flying back). Their hips: the stance and the heavy hurt keep
## their rise and fall, the deaths their way to the floor.
const IDLE := &"idle"
const HURT_SMALL := &"hurt_small"
const HURT_LARGE := &"hurt_large"
const DEATH_KNEE := &"death_knee"
const DEATH_FLYBACK := &"death_flyback"
## The flight back from a heavy blow needs this much free beyond it, the ray
## at this height (over the floor's litter, under a prop's top).
const FLY_MARGIN := 0.4
const FLY_RAY_Y := 0.5
const BLOWS: Array[StringName] = [&"jab", &"cross", &"hook", &"strike", &"strike_uppercut", &"dash_strike"]
## Rules §8к.7 (task 16): calm in the shelter (Player.calm) he walks and stands
## on these (the lead's picks, in place - the game moves him; idle_breathing
## «Breathing Idle»), no fight stance; his walk's speed the knob
## hero/shelter_speed, the clip played at it over the speed its planted foot
## goes back at (_stance_speed): the feet do not slide. §8к.10 (the author: at
## least twice as fast, 1.75 m/s): walk_hurried_long_quick - Mixamo's «Male
## Hurried Walk» at Stride 100 and Speed 75 - 1.51 m/s of its own on him (played
## x1.16, 2.3 steps a second). Spares in assets/, on him: walk_hurried_long
## (Stride 100: 1.37, x1.28), walk_hurried (1.24: x1.41, 3.3 steps a second),
## walk_calm «Male Standard Walk» (0.81: x2.15, 3.5 steps a second, a
## fast-forward), walk_forward (1.29, hunched, his right fist up before him: a
## fight's pose) and jog. §8яд.6 (2.6 m/s, the lead's pick for the author, plan 26):
## jog_forward - Mixamo's «Jog Forward» (a soccer jog, arms low, 14 degrees
## forward), 1.98 m/s of its own on him (steps of 0.82 m): x1.31 at 2.6, 3.15
## steps a second. The other candidates (.logs/lead/shelter_clips): slow_run
## (2.30: x1.13, the hips bounce), run_sad (2.09: x1.24, head down),
## run_unarmed (2.05: x1.27), slow_jog (1.58: x1.64, mincing).
const WALK_CALM := &"jog_forward"
## Rules §8яд.6 (the author, 6 December: «добавь ещё скорости передвижения в
## убежище где-нибудь на 50 %» - hero/shelter_speed 2.6): the calm clip played
## no faster than this over its own speed - the jog's x1.31 at 2.6 within it.
## Past it (a knob over 2.77 m/s) his fight run plays in the shelter, slowed to
## his speed (Running, 4.98 m/s of its own on him: x0.56 at 2.77) - no sliding
## beats fussy steps. The brisk walk before it (walk_hurried_long_quick, 1.51)
## went x1.72 at 2.6, so the slowed run played there (x0.52: «slow motion»).
## Mixamo's «Jogging» (jog.fbx) on him goes 1.2 m/s (x2.1) - no use.
const CALM_WALK_MAX_RATE := 1.4
const SHELTER_SPEED_KEY := &"hero/shelter_speed"
const IDLE_CALM := &"idle_calm"
## Rules §8н.8: seated in the doctor's chair, held at this second of its clip.
const SEATED := &"seated"
const SEATED_AT := 1.0
## The calm walk read at this many moments a round; a foot this low (m, his
## size) over its lowest stands on the floor.
const STANCE_SAMPLES := 60
const FOOT_LOW := 0.03
const HIPS_OF: Dictionary[StringName, int] = {
	&"jog_forward": MixamoClip.HIPS_HEIGHT, &"idle_calm": MixamoClip.HIPS_HEIGHT,
	&"walk_back": MixamoClip.HIPS_HEIGHT, &"run_back": MixamoClip.HIPS_HEIGHT,
	&"strafe_left": MixamoClip.HIPS_HEIGHT, &"strafe_right": MixamoClip.HIPS_HEIGHT,
	&"idle": MixamoClip.HIPS_HEIGHT, &"hurt_large": MixamoClip.HIPS_HEIGHT,
	&"death_knee": MixamoClip.HIPS_ALL, &"death_flyback": MixamoClip.HIPS_ALL,
	# Thrown back in the brute's hands and down: the flight's fall without its
	# way over the floor (he lands where it slams him).
	&"grab_fall": MixamoClip.HIPS_HEIGHT,
	# Seated: the clip's hips where it has them (on its chair).
	&"seated": MixamoClip.HIPS_ALL,
}
## A light hurt plays this long and no sooner than HURT_EVERY after the last; a
## heavy one this long; a hit with this much knockback or more is heavy too.
const HURT_SMALL_SEC := 0.4
const HURT_EVERY := 0.35
const HURT_LARGE_SEC := 0.75
## The lead (rules §8г.22, the brute's grab on grab_slam; his choice of two,
## task 12): in its hands he hangs in GRAB_FALL's frame GRAB_HELD_SEC - his
## body thrown back 31-43 degrees (the heavy hurt leans back 10, he hung
## straight) - the slam (R-65): the brute's hands bring him down, he drops to
## the floor in GRAB_DROP_SEC (the clip on to his hips down), no death, lies
## GRAB_DOWN_SEC from the slam and is up in his stance GRAB_RISE_SEC after (the
## stance blending in over it, the end of the action); let go unhurt, the stance.
const GRAB_FALL := &"grab_fall"
const GRAB_HELD_SEC := 0.14
const GRAB_DROP_SEC := 0.05
const GRAB_DOWN_SEC := 0.15
const GRAB_RISE_SEC := 0.4
## Lying after the slam, a step faster than this (m/s) gets him up at once.
const RISE_ON_MOVE := 0.5
## The second of GRAB_FALL his hips are down on the floor (once a process).
static var _touch_second: float = -1.0
const HEAVY_KNOCKBACK := 10.0
## The strong strike's clip: 0 the long hook, 1 the uppercut.
const STRIKE_CLIP_KEY := &"anim/strike_clip"
## Where the blow of each move points, the model's space (+Z ahead): the
## uppercut's fist goes up as much as ahead, the others' ahead.
const UPPERCUT_REACH := Vector3(0.0, 0.6, 0.8)
## How much of a clip before its blow and after it is played: the windup is
## pressed into the game's time before the hit, the return into the rest.
const CLIP_WINDUP_SEC := 0.3
const CLIP_RETURN_SEC := 0.4
## The clips put on his skeleton once a process: move -> [Animation, the second
## its blow lands].
static var _retargeted: Dictionary = {}
## The legs take the run over a blow in this time, and give it back.
const LEGS_BLEND_SEC := 0.12
## Moving against where he faces this much (the cosine), the run goes backwards
## (without the clips of LEGS_MOVES only).
const BACKWARD_DOT := -0.3
## Task 25, section 8 (the author: «ноги героя сзади при медленной ходьбе»: under a
## blow the walk played backwards dragged his legs behind him): the legs walk the
## way he goes against where he faces - within 45° of his front his walk or run,
## within 45° of his back Mixamo's backwards walk or run, else a side step; each
## at the body's speed over its own (its planted foot's, any way: _ground_speed).
const WALK_BACK := &"walk_back"
const RUN_BACK := &"run_back"
const STRAFE_LEFT := &"strafe_left"
const STRAFE_RIGHT := &"strafe_right"
const LEGS_MOVES: Array[StringName] = [WALK_BACK, RUN_BACK, STRAFE_LEFT, STRAFE_RIGHT]
## The cosine of 45°: the front's and the back's sectors.
const SECTOR_DOT := 0.7071
## The legs' clip plays no slower than this over its own speed (0.5 slid the feet
## at a slow step).
const LEGS_RATE_MIN := 0.3
const LEGS_RATE_MAX := 2.5

var _fists: Fists
var _grab: Grab
var _strike: Strike
var _was_dashing: bool = false
var _was_holding: bool = false
## The dash's vanish and trail (rules §8г.12).
var _vanish: DashVanish
## The lean of the dash's pose is held now (a blow out of it takes its place).
var _dash_pose: bool = false
## Rules §8г.15: the legs on the run under a blow; the trails and the flashes.
var _legs: LegsFromRun
var _legs_phase: float = 0.0
## Task 25, section 8: each legs' clip's own speed (m/s, _ground_speed), read once.
var _legs_speeds: Dictionary = {}
var _marks: PunchMarks
## A Mixamo blow playing: game seconds to its hit, the clip's speed after it.
var _to_hit: float = -1.0
var _after_hit_speed: float = 1.0
## move -> the second of its clip the blow lands (the author's clips only).
var _impacts: Dictionary = {}
## Rules §8г.22: a heavy hurt plays with the whole body (no legs' layer); the
## last light one; dead.
var _whole_body: bool = false
var _since_hurt: float = INF
var _dead: bool = false
## Who holds him (Events.player_seized) while he hangs in its hands; hanging,
## a flag of its own (a holder killed and freed that frame reads null).
var _holder: Node3D = null
var _hanging: bool = false
## The slam's lying is over: up into his stance next (R-65).
var _rise_next: bool = false


func _ready() -> void:
	spot_radius = maxf(spot_radius, HERO_SPOT_RADIUS)
	spot_strength = maxf(spot_strength, HERO_SPOT_STRENGTH)
	spot_glow = maxf(spot_glow, HERO_SPOT_GLOW)
	super._ready()
	_build_xray()
	_build_ring()
	# §8яд.5г: in a fight his silhouette line from the start.
	_set_outline(true)
	_vanish = DashVanish.new()
	_vanish.name = "DashVanish"
	_vanish.look = self
	add_child(_vanish)
	_marks = PunchMarks.new()
	_marks.name = "PunchMarks"
	_marks.look = self
	add_child(_marks)
	if skeleton != null:
		_legs = LegsFromRun.new()
		_legs.name = "LegsFromRun"
		skeleton.add_child(_legs)
	Tuning.f(STRIKE_CLIP_KEY, 0.0)
	if has_model():
		_load_mixamo()
		# His stance and walks came with the Mixamo clips: their lifts (A1 sheet).
		_ground()
	if host == null:
		return
	Events.enemy_hit.connect(_on_enemy_hit)
	_fists = host.get_node_or_null(^"WeaponMount/Fists") as Fists
	_grab = host.get_node_or_null(^"WeaponMount/Grab") as Grab
	if _fists != null:
		_fists.swing_started.connect(_on_swing_started)
	_strike = host.get_node_or_null(^"WeaponMount/Strike") as Strike
	if _strike != null:
		_strike.windup_started.connect(_on_strike_windup)
		_strike.aim_closed.connect(_on_aim_closed)
	var health := host.get_node_or_null(^"Health") as Health
	if health != null:
		health.changed.connect(_on_health_changed)
	Events.player_seized.connect(_on_seized)


func _drive(delta: float) -> void:
	if _xray_material != null and host != null:
		_xray_material.set_shader_parameter(&"floor_y", host.global_position.y + XRAY_FLOOR)
	var player := host as Player
	if player != null and player.calm != _calm:
		_set_calm(player.calm)
	_since_hurt += delta
	if _whole_body and current_action() != _clip_name(HURT_LARGE) and current_action() != _clip_name(GRAB_FALL):
		_whole_body = false
	if _dead:
		return
	if _hanging:
		if player != null and player.is_seized():
			if is_instance_valid(_holder):
				face(_holder.global_position - player.global_position)
			return
		# Let go unhurt (the brute stunned or dead): back to his stance.
		_hanging = false
		_holder = null
		if current_action() == _clip_name(GRAB_FALL):
			end_action()
	if _rise_next and player != null and current_action() == _clip_name(GRAB_FALL):
		# The lead (R-65): he moves from the slam on - a step while he lies gets
		# him up at once (the legs from the run), a dash takes him up itself; the
		# model never slides over the floor lying.
		if player.is_dashing():
			_rise_next = false
		elif Vector2(player.velocity.x, player.velocity.z).length() > RISE_ON_MOVE:
			end_action()
	if player != null and has_model():
		var dashing := player.is_dashing()
		if dashing and not _was_dashing:
			_begin_dash(player)
		elif _was_dashing and not dashing:
			_end_dash()
		_was_dashing = dashing
		var holding := _grab != null and _grab.is_holding()
		if holding and not _was_holding:
			hold_pose(PUNCH, ARM_OUT_AT)
		elif _was_holding and not holding:
			play_action(PUNCH, THROW_SEC, THROW.x, THROW.y)
		_was_holding = holding
		if holding:
			face(_fists.aim_direction() if _fists != null else player.velocity)
		_drive_legs(player, delta)
		_marks.recording = is_blow_playing()
		_tick_blow(delta)
	super._drive(delta)


## The hit of a Mixamo blow has come: its blow and return at their own speed.
func _tick_blow(delta: float) -> void:
	if _to_hit < 0.0:
		return
	if not current_action().begins_with(String(MIXAMO_LIBRARY) + "/"):
		_to_hit = -1.0
		return
	_to_hit -= delta
	if _to_hit <= 0.0:
		_to_hit = -1.0
		animation_player.speed_scale = _after_hit_speed


## Rules §8г.15: a blow (not the dash's pose, not the arm held out) plays now.
func is_blow_playing() -> bool:
	var action := current_action()
	if action.is_empty() or _dash_pose:
		return false
	return not (_grab != null and _grab.is_holding())


## Rules §8г.15: moving under an action, the legs run (walk) at the body's
## speed, backwards when he goes against where he faces.
func _drive_legs(player: Player, delta: float) -> void:
	if _legs == null:
		return
	var flat := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var speed := flat.length()
	var layered := not current_action().is_empty() and not _dash_pose and not _whole_body and speed > MOVE_FROM
	_legs.weight = move_toward(_legs.weight, 1.0 if layered else 0.0, delta / LEGS_BLEND_SEC)
	if _legs.weight <= 0.0 or speed <= MOVE_FROM:
		return
	var running := speed > run_from
	var clip_name := run_animation if running and animation_player.has_animation(run_animation) else walk_animation
	var natural := natural_run_speed if running else natural_walk_speed
	var way := 1.0
	var facing := -global_basis.z
	facing = Vector3(facing.x, 0.0, facing.z).normalized()
	var going := flat.normalized()
	var ahead := going.dot(facing)
	# Task 25, section 8: back or aside, its own clip where he has it.
	var own := legs_move_for(ahead, going.dot(facing.cross(Vector3.UP)), running)
	if own != &"" and animation_player.has_animation(_clip_name(own)):
		clip_name = _clip_name(own)
		natural = _legs_speed(clip_name)
	elif ahead < BACKWARD_DOT:
		way = -1.0
	if not animation_player.has_animation(clip_name) or natural <= 0.0:
		return
	var clip := animation_player.get_animation(clip_name)
	_legs_phase = fposmod(_legs_phase + way * delta * clampf(speed / natural, LEGS_RATE_MIN, LEGS_RATE_MAX) / maxf(clip.length, 0.01), 1.0)
	_legs.clip = clip
	_legs.time = _legs_phase * clip.length


## Task 25, section 8: the legs' clip of LEGS_MOVES for a way `ahead` (its cosine
## to his front) and `right` (to his right) - &"" within 45° of his front.
static func legs_move_for(ahead: float, right: float, running: bool) -> StringName:
	if ahead >= SECTOR_DOT:
		return &""
	if ahead <= -SECTOR_DOT:
		return RUN_BACK if running else WALK_BACK
	return STRAFE_RIGHT if right > 0.0 else STRAFE_LEFT


## The legs' clip's own speed (its planted foot's, read once).
func _legs_speed(clip_name: String) -> float:
	if not _legs_speeds.has(clip_name):
		_legs_speeds[clip_name] = _ground_speed(animation_player.get_animation(clip_name))
	return float(_legs_speeds[clip_name])


func legs() -> LegsFromRun:
	return _legs


func punch_marks() -> PunchMarks:
	return _marks


## Rules §8г.15: a blow of his landed - the flash there.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.source != host or hit.kind != HitInfo.KIND_MELEE or not is_instance_valid(enemy):
		return
	var heavy := hit.tag == Fists.FINISHER_TAG or hit.tag == Fists.DASH_STRIKE_TAG or hit.tag == Strike.TAG
	_marks.flash_at(PunchMarks.hit_point(enemy, host.global_position), heavy)


## Rules §8г.12: one pose of the run leaning forward, then the vanish.
func _begin_dash(player: Player) -> void:
	face(player.velocity)
	if hold_pose(run_animation, DashVanish.RUN_POSE_AT * _clip_length(run_animation)):
		_dash_pose = true
		model.rotation.x = DashVanish.LEAN
	_vanish.begin(player.dash_duration())


## The dash is over: he appears. A blow out of it may have taken the pose already.
func _end_dash() -> void:
	_vanish.finish()
	if _dash_pose:
		_drop_dash_pose()
		end_action()


func _drop_dash_pose() -> void:
	_dash_pose = false
	if model != null:
		model.rotation.x = 0.0


func _clip_length(clip: String) -> float:
	return animation_player.get_animation(clip).length if animation_player.has_animation(clip) else 0.0


## True from the start of a dash to its end (rules §8г.13: unseen all the dash).
func is_vanished() -> bool:
	return _vanish != null and _vanish.is_vanished()


func dash_vanish() -> DashVanish:
	return _vanish


func _on_swing_started() -> void:
	if not has_model():
		return
	_drop_dash_pose()
	if _fists.is_dash_striking():
		# Toward the aim, not along the dash (rules §8г.11).
		face(_fists.aim_direction())
		# Its blow lands at the end of its lunge.
		_play_move(DASH_STRIKE_MOVE, DASH_STRIKE_SEC / attack_speed(), Fists.DASH_STRIKE_LUNGE_SEC)
		return
	face(_fists.aim_direction())
	var step := clampi(_fists.combo_step(), 0, SERIES_MOVES.size() - 1)
	# The finisher's own pause, which «Рефлекс Палова» shortens already.
	var duration := _fists.tune(&"fists/finisher_recovery") if _fists.is_finisher() else PUNCH_SEC / attack_speed()
	_play_move(SERIES_MOVES[step], duration, _fists.tune(&"fists/windup"))


## Rules §8г.16: how much faster the fists swing than by default («Рефлекс
## Палова» shortens `fists/interval`): the clips of the blows play this faster.
func attack_speed() -> float:
	if _fists == null:
		return 1.0
	var now := _fists.tune(&"fists/interval")
	return Fists.TUNING[&"fists/interval"] / now if now > 0.0 else 1.0


## The clip of `move` and its part: [name, from, to] (to -1: to its end). An
## author's clip: from CLIP_WINDUP_SEC before its blow to CLIP_RETURN_SEC after.
func move_clip(move: StringName) -> Array:
	move = _which(move)
	var own := "%s/%s" % [MIXAMO_LIBRARY, move]
	if has_model() and animation_player.has_animation(own):
		var length := animation_player.get_animation(own).length
		var hit: float = _impacts.get(move, -1.0)
		if hit < 0.0:
			return [own, 0.0, -1.0]
		return [own, maxf(hit - CLIP_WINDUP_SEC, 0.0), minf(hit + CLIP_RETURN_SEC, length)]
	match move:
		JAB:
			return [PUNCH, PUNCHES[0].x, PUNCHES[0].y]
		CROSS:
			return [PUNCH, PUNCHES[1].x, PUNCHES[1].y]
		HOOK:
			return [PUNCH, PUNCHES[2].x, PUNCHES[2].y]
	return [PUNCH, DASH_STRIKE.x, DASH_STRIKE.y]


## The second of the author's clip of `move` its blow lands; -1 for none.
func move_impact(move: StringName) -> float:
	return _impacts.get(_which(move), -1.0)


## The clip a move plays now: the strong strike's by STRIKE_CLIP_KEY.
func _which(move: StringName) -> StringName:
	if move == STRIKE and Tuning.f(STRIKE_CLIP_KEY, 0.0) >= 0.5 and _impacts.has(STRIKE_UPPERCUT):
		return STRIKE_UPPERCUT
	return move


## Plays `move` over `duration`; the game's blow lands `hit_after` seconds in.
## An author's clip reaches its blow's frame right then: its windup is played
## to fit the time before, its blow and return the time after.
func _play_move(move: StringName, duration: float, hit_after: float) -> void:
	var clip := move_clip(move)
	_to_hit = -1.0
	if not play_action(clip[0], duration, clip[1], clip[2]):
		return
	var hit := move_impact(move)
	var from: float = clip[1]
	var to: float = clip[2]
	if hit < 0.0 or to < 0.0 or hit_after <= 0.0 or hit_after >= duration:
		return
	animation_player.speed_scale = maxf(hit - from, 0.001) / hit_after
	_after_hit_speed = maxf(to - hit, 0.001) / (duration - hit_after)
	_to_hit = hit_after


## Rules §8г.16: puts `clip` (the author's Mixamo clip, its tracks on this
## model's skeleton) into the library as `move`'s: the blow plays it from now
## on, its blow `impact` seconds in (< 0: unknown, the whole clip at one speed).
func add_move_clip(move: StringName, clip: Animation, impact: float = -1.0) -> void:
	if not has_model() or clip == null:
		return
	if impact >= 0.0:
		_impacts[move] = impact
	else:
		_impacts.erase(move)
	var library: AnimationLibrary
	if animation_player.has_animation_library(MIXAMO_LIBRARY):
		library = animation_player.get_animation_library(MIXAMO_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(MIXAMO_LIBRARY, library)
	clip.loop_mode = Animation.LOOP_NONE
	if library.has_animation(move):
		library.remove_animation(move)
	library.add_animation(move, clip)


## The author's clips (MIXAMO_FILES), put on his skeleton by MixamoClip once a
## process, each with the second its blow lands (the elbow strike by the elbow).
func _load_mixamo() -> void:
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	for move: StringName in MIXAMO_FILES:
		if not _retargeted.has(move):
			var file := MIXAMO_FILES[move]
			var path := file if file.begins_with("res://") else MIXAMO_DIR.path_join(file)
			if not ResourceLoader.exists(path):
				continue
			var clip := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, HIPS_OF.get(move, MixamoClip.HIPS_NONE))
			if clip == null:
				continue
			var hit := -1.0
			if BLOWS.has(move):
				var reach := UPPERCUT_REACH.normalized() if move == STRIKE_UPPERCUT else Vector3.BACK
				hit = MixamoClip.impact_of(clip, skeleton, move == DASH_STRIKE_MOVE, reach)
			elif CAST_MOVES.values().has(move) or move == SWEEP_MOVE:
				if CAST_MIRRORED.has(move):
					clip = MixamoClip.mirrored(clip, skeleton)
				hit = _cast_impact(move, clip)
			_retargeted[move] = [clip, hit]
		var made: Array = _retargeted[move]
		add_move_clip(move, made[0], made[1])
	# Task 25, section 8: the legs' clips round.
	for legs_move: StringName in LEGS_MOVES:
		if animation_player.has_animation(_clip_name(legs_move)):
			animation_player.get_animation(_clip_name(legs_move)).loop_mode = Animation.LOOP_LINEAR
	# Rules §8к.7: his calm walk and stance, round; the walk's own speed.
	for calm_move: StringName in [WALK_CALM, IDLE_CALM]:
		if animation_player.has_animation(_clip_name(calm_move)):
			animation_player.get_animation(_clip_name(calm_move)).loop_mode = Animation.LOOP_LINEAR
	if animation_player.has_animation(_clip_name(WALK_CALM)):
		_calm_walk_speed = _stance_speed(animation_player.get_animation(_clip_name(WALK_CALM)))
	# Rules §8г.22: standing, his boxing stance, round.
	if animation_player.has_animation(_clip_name(IDLE)):
		animation_player.get_animation(_clip_name(IDLE)).loop_mode = Animation.LOOP_LINEAR
		idle_animation = _clip_name(IDLE)
		# The look stood him on a frame of the walk before the clip came.
		if current_action().is_empty():
			_apply_movement(true)


func _clip_name(move: StringName) -> String:
	return "%s/%s" % [MIXAMO_LIBRARY, move]


## Rules §8яб.7: the second a chamber's clip lands (CAST_LOW, CAST_BOTH_AHEAD,
## else the left hand - the drum's - out ahead).
func _cast_impact(move: StringName, clip: Animation) -> float:
	if CAST_LOW.has(move):
		return MixamoClip.impact_low(clip, skeleton)
	# Not by a ternary: a typed array loses its type through one.
	var hands: Array[String] = ["LeftHand"]
	if CAST_BOTH_AHEAD.has(move):
		hands.append("RightHand")
	return MixamoClip.impact_of_hands(clip, skeleton, hands)


## Rules §8яб.7: the clip of the chamber the strong strike will fire, if it
## has one and it is loaded; empty otherwise (the strike's own).
func cast_move() -> StringName:
	if not is_inside_tree():
		return &""
	var controller := get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController
	if controller == null:
		return &""
	var move: StringName = CAST_MOVES.get(controller.shot_under_hammer(), &"")
	return move if move != &"" and _impacts.has(move) else &""


## Rules §8г.22: a hit of a brute or the boss, a blast, or one that throws him
## hard is heavy (his whole body takes it, and a death by it throws him back).
static func is_heavy(hit: HitInfo) -> bool:
	if hit == null:
		return false
	if hit.source is Brute or hit.source is Boss or hit.tag == Kamikaze.BLAST_TAG:
		return true
	return hit.knockback >= HEAVY_KNOCKBACK


## Rules §8г.22: a hit taken - the flash, and a heavy one with the whole body,
## a light one as a layer over it (the legs run on) unless a blow of his plays.
func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if _dead or not has_model() or (host != null and host.get_node_or_null(^"Health") != null and (host.get_node(^"Health") as Health).is_dead()):
		return
	if hit != null and hit.tag == Brute.GRAB_TAG and _hanging:
		# The slam: down from the frame he hung in to the floor, lying, then up.
		_hanging = false
		_holder = null
		play_action(_clip_name(GRAB_FALL), GRAB_DROP_SEC, GRAB_HELD_SEC, touch_second(), GRAB_DOWN_SEC - GRAB_DROP_SEC)
		_rise_next = true
		_whole_body = true
		return
	if _hanging:
		# Hit while he hangs: the flash only, the hold's pose stays.
		return
	if is_heavy(hit) and animation_player.has_animation(_clip_name(HURT_LARGE)):
		_drop_dash_pose()
		_to_hit = -1.0
		play_action(_clip_name(HURT_LARGE), HURT_LARGE_SEC)
		_whole_body = true
		return
	if is_blow_playing() and not current_action().begins_with(_clip_name(&"hurt")):
		return
	if _since_hurt < HURT_EVERY or not animation_player.has_animation(_clip_name(HURT_SMALL)):
		return
	_since_hurt = 0.0
	play_action(_clip_name(HURT_SMALL), HURT_SMALL_SEC)


## Rules §8г.22: his death - on a knee, or flying back from a heavy blow; the
## clip at its own pace, its last frame held (no corpse: the run is over). The
## eye pass (task 12): a heavy blow turns him to it, so he flies along it; with
## a wall or a prop nearer behind him than the flight (and FLY_MARGIN) he falls
## on a knee instead - he flew through the wall; the aim's arrow goes.
func _on_died(hit: HitInfo) -> void:
	if not has_model():
		return
	var heavy := is_heavy(hit)
	if heavy and hit != null and Vector2(hit.direction.x, hit.direction.z).length() > 0.01:
		face(-hit.direction)
	var move := DEATH_FLYBACK if heavy and _room_to_fly() else DEATH_KNEE
	if not animation_player.has_animation(_clip_name(move)):
		return
	_dead = true
	_holder = null
	_hanging = false
	_rise_next = false
	_whole_body = true
	_to_hit = -1.0
	_drop_dash_pose()
	if _legs != null:
		_legs.weight = 0.0
	_show_arrow(false)
	play_action(_clip_name(move), -1.0, 0.0, -1.0, INF)


## The flight back fits: nothing of the world (walls, props) on its way, from
## his hips' place at rest to theirs at its last frame and FLY_MARGIN beyond.
func _room_to_fly() -> bool:
	var clip_name := _clip_name(DEATH_FLYBACK)
	if not animation_player.has_animation(clip_name) or host == null or not is_inside_tree():
		return false
	var clip := animation_player.get_animation(clip_name)
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	if hips < 0:
		return true
	var start: Transform3D = MixamoClip.pose_at(clip, skeleton, 0.0)[hips]
	var end: Transform3D = MixamoClip.pose_at(clip, skeleton, clip.length)[hips]
	var way := skeleton.global_basis * (end.origin - start.origin)
	way.y = 0.0
	if way.length() < 0.05:
		return true
	var from := host.global_position + Vector3(0.0, FLY_RAY_Y, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + way + way.normalized() * FLY_MARGIN, Layers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Seized (the brute's grab): he hangs in its hands, turned to it, his body
## thrown back - the heavy hurt's frame held, the legs' run off.
func _on_seized(by: Node3D) -> void:
	if _dead or not has_model() or host == null or by == null:
		return
	var clip := _clip_name(GRAB_FALL)
	if not animation_player.has_animation(clip):
		return
	_holder = by
	_hanging = true
	_rise_next = false
	_drop_dash_pose()
	_to_hit = -1.0
	if _legs != null:
		_legs.weight = 0.0
	face(by.global_position - host.global_position)
	hold_pose(clip, GRAB_HELD_SEC)
	_whole_body = true


## The second of GRAB_FALL after GRAB_HELD_SEC his hips first come within 0.1 m
## of their lowest (down on the floor); -1 without the model.
func touch_second() -> float:
	if _touch_second >= 0.0:
		return _touch_second
	var clip_name := _clip_name(GRAB_FALL)
	if not has_model() or not animation_player.has_animation(clip_name):
		return -1.0
	var clip := animation_player.get_animation(clip_name)
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	if hips < 0:
		return clip.length
	var steps := maxi(int(clip.length * MixamoClip.SAMPLE_FPS), 1)
	var heights: Array[float] = []
	for step in steps + 1:
		heights.append((MixamoClip.pose_at(clip, skeleton, clip.length * step / steps)[hips] as Transform3D).origin.y)
	var lowest: float = heights.min()
	_touch_second = clip.length
	for step in steps + 1:
		var time := clip.length * step / steps
		if time > GRAB_HELD_SEC and heights[step] <= lowest + 0.1:
			_touch_second = time
			break
	return _touch_second


## Who holds him now; null when no one does.
func holder() -> Node3D:
	return _holder if _hanging and is_instance_valid(_holder) else null


## The slam's lying over: his stance blends in over GRAB_RISE_SEC as an action
## of its own (R-65: up in his stance 0.4 s after) - then the movement.
func _end_action() -> void:
	if _rise_next and not _dead and has_model() and animation_player.has_animation(idle_animation):
		_rise_next = false
		blend_next(GRAB_RISE_SEC)
		play_action(idle_animation, GRAB_RISE_SEC, 0.0, GRAB_RISE_SEC)
		return
	_rise_next = false
	super._end_action()


## Getting up after the slam (the stance blending in).
func is_rising() -> bool:
	return not _hanging and not _rise_next and current_action() == idle_animation


## Back to life (the playground stands him up, health reset): his look too.
func _on_health_changed(hp: float, _max_hp: float) -> void:
	if not _dead or hp <= 0.0:
		return
	_dead = false
	_whole_body = false
	_show_arrow(true)
	_end_action()


## Rules §8к.7 (the shelter, Player.calm): no teal spot under him and no aim
## arrow on the floor (no fight to aim in), his calm walk and stance; back as
## they were in a fight room. §8к.10: and no outline.
func _set_calm(on: bool) -> void:
	_calm = on
	if spot != null:
		spot.visible = not on and _ring == null
	if _ring != null:
		_ring.visible = not on
	_show_arrow(not on)
	_set_outline(not on)
	if not has_model():
		return
	if on:
		_fight_moves = [walk_animation, idle_animation, natural_walk_speed]
		if animation_player.has_animation(_clip_name(WALK_CALM)) and _calm_walk_speed > 0.0:
			walk_animation = _clip_name(WALK_CALM)
			natural_walk_speed = _calm_walk_speed
			# §8яд.6: past the brisk walk's pace, his fight run slowed to his speed.
			var run := _calm_run()
			if run > 0.0 and Tuning.f(SHELTER_SPEED_KEY, Player.TUNING_DEFAULTS[SHELTER_SPEED_KEY]) > _calm_walk_speed * CALM_WALK_MAX_RATE:
				walk_animation = run_animation
				natural_walk_speed = run
		if animation_player.has_animation(_clip_name(IDLE_CALM)):
			idle_animation = _clip_name(IDLE_CALM)
	elif _fight_moves.size() == 3:
		walk_animation = _fight_moves[0]
		idle_animation = _fight_moves[1]
		natural_walk_speed = _fight_moves[2]
		_fight_moves = []
	if current_action().is_empty():
		_apply_movement(true)


## Rules §8яд.6: his fight run's own speed (its planted foot's), read once.
func _calm_run() -> float:
	if _calm_run_speed <= 0.0 and animation_player.has_animation(run_animation):
		_calm_run_speed = _stance_speed(animation_player.get_animation(run_animation))
	return _calm_run_speed


## The clip he walks on now and the one he stands on (§8к.7: calm, his calm ones).
func walk_clip() -> String:
	return walk_animation


func stance_clip() -> String:
	return idle_animation


## The speed (m/s, his size) the planted foot of in-place walk `clip` goes back
## at: the speed the game must move him at for his feet to stand on the floor.
## A foot low (within FOOT_LOW of its lowest) and going back is a planted one; a
## low one still going forward is a swing landing (walk_hurried's heel comes down
## 1-2 cm over the floor at up to 2.8 m/s forward: its flat speed took it for
## 1.41 m/s, planted it goes 1.24). 0 when none is found.
func _stance_speed(clip: Animation) -> float:
	var feet: Array[int] = []
	for side in ["Left", "Right"]:
		var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Foot")
		if bone >= 0:
			feet.append(bone)
	if feet.is_empty() or clip.length <= 0.0:
		return 0.0
	var to_look := model.transform * ArtModel.to_root(skeleton, model)
	var step := clip.length / STANCE_SAMPLES
	# Plain arrays: a packed one in an Array is a value, append() would go to a copy.
	var tracks: Array[Array] = []
	for foot in feet:
		tracks.append([])
	for sample in STANCE_SAMPLES + 1:
		var pose := MixamoClip.pose_at(clip, skeleton, minf(sample * step, clip.length))
		for index in feet.size():
			tracks[index].append(to_look * (pose[feet[index]] as Transform3D).origin)
	var total := 0.0
	var count := 0
	for track: Array in tracks:
		var lowest := INF
		for at: Vector3 in track:
			lowest = minf(lowest, at.y)
		for index in track.size() - 1:
			var here: Vector3 = track[index]
			var next: Vector3 = track[index + 1]
			if here.y > lowest + FOOT_LOW or next.y > lowest + FOOT_LOW:
				continue
			# His front is -Z of the look (CharacterVisual): planted, a foot goes +Z.
			var back := (next.z - here.z) / step
			if back <= 0.0:
				continue
			total += back
			count += 1
	return total / count if count > 0 else 0.0


## Task 25, section 8: the speed (m/s, his size) the planted foot of in-place clip
## `clip` goes along the floor, any way (a backwards walk's goes forward, a side
## step's aside): the median of a low foot's speed between samples (a landing
## foot's fast frames left out by the median). 0 when none is found.
func _ground_speed(clip: Animation) -> float:
	var feet: Array[int] = []
	for side in ["Left", "Right"]:
		var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Foot")
		if bone >= 0:
			feet.append(bone)
	if feet.is_empty() or clip.length <= 0.0:
		return 0.0
	var to_look := model.transform * ArtModel.to_root(skeleton, model)
	var step := clip.length / STANCE_SAMPLES
	var tracks: Array[Array] = []
	for foot in feet:
		tracks.append([])
	for sample in STANCE_SAMPLES + 1:
		var pose := MixamoClip.pose_at(clip, skeleton, minf(sample * step, clip.length))
		for index in feet.size():
			tracks[index].append(to_look * (pose[feet[index]] as Transform3D).origin)
	var speeds: Array[float] = []
	for track: Array in tracks:
		var lowest := INF
		for at: Vector3 in track:
			lowest = minf(lowest, at.y)
		for index in track.size() - 1:
			var here: Vector3 = track[index]
			var next: Vector3 = track[index + 1]
			if here.y > lowest + FOOT_LOW or next.y > lowest + FOOT_LOW:
				continue
			speeds.append(Vector2(next.x - here.x, next.z - here.z).length() / step)
	if speeds.is_empty():
		return 0.0
	speeds.sort()
	return speeds[speeds.size() / 2]


## Rules §8к.10 (the author, 5 December 2026): in the shelter no teal outline on
## him - no line round him, no ink along his inner edges (as the allies, §8к.6)
## and no teal silhouette (_xray: drawn where his own parts hid each other too,
## it laid teal over his whole body - the author's teal outline and glow; the
## frame .logs/game-developer/shelter/rim). §8яд.5г (task 25): in a fight his
## silhouette line (_lined_copy: no ink, MASK_SHADER then OUTLINE_SHADER), and
## the x-ray only where something not his hides him. The teal of his lenses and
## drum is their paint and stays. His toon materials are his model's own (the
## crowd's shared ones); he wears copies, not them changed: a hero freed calm (a
## test) would leave the next one without his look.
func _set_outline(on: bool) -> void:
	for ghost in _xray:
		ghost.visible = on
	if not has_model():
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _xray.has(mesh):
			continue
		if not _inked.has(mesh):
			var kept: Array = [mesh.material_override]
			for surface in mesh.mesh.get_surface_count():
				kept.append(mesh.get_surface_override_material(surface))
			_inked[mesh] = kept
		var worn: Array = _inked[mesh]
		mesh.material_override = _lined_copy(worn[0]) if on else _without_ink(worn[0])
		for surface in mesh.mesh.get_surface_count():
			var material: Material = worn[surface + 1] if surface + 1 < worn.size() else null
			mesh.set_surface_override_material(surface, _lined_copy(material) if on else _without_ink(material))
	if not Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.connect(_on_tuning)


## His toon material without its ink line and inner ink (its copy, made once);
## anything else as it is. The figures' key light as it is now.
func _without_ink(material: Material) -> Material:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return material
	if not _uninked.has(toon):
		var copy := toon.duplicate() as ShaderMaterial
		copy.next_pass = null
		copy.set_shader_parameter(&"ink_rim", 0.0)
		_uninked[toon] = copy
	var bare: ShaderMaterial = _uninked[toon]
	bare.set_shader_parameter(&"key_energy", Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY))
	return bare


## §8яд.5г: his toon material with the silhouette line - no ink inside (no inner
## edges, no strokes of the paint), then his mask, then the line (its copy, made
## once); anything else as it is.
func _lined_copy(material: Material) -> Material:
	var toon := material as ShaderMaterial
	if toon == null or toon.shader != ArtToon.TOON_SHADER:
		return material
	if not _lined.has(toon):
		var copy := toon.duplicate() as ShaderMaterial
		copy.set_shader_parameter(&"ink_rim", 0.0)
		copy.set_shader_parameter(&"ink_lines", 0.0)
		copy.next_pass = silhouette_passes()
		_lined[toon] = copy
	var lined: ShaderMaterial = _lined[toon]
	lined.set_shader_parameter(&"key_energy", Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY))
	return lined


## His mask then his line (MASK_SHADER -> OUTLINE_SHADER), made once for every hero.
static func silhouette_passes() -> ShaderMaterial:
	if _mask == null:
		var mask_shader := Shader.new()
		mask_shader.code = MASK_SHADER
		_mask = ShaderMaterial.new()
		_mask.shader = mask_shader
		_mask.render_priority = MASK_PRIORITY
		var line_shader := Shader.new()
		line_shader.code = OUTLINE_SHADER
		var line := ShaderMaterial.new()
		line.shader = line_shader
		line.render_priority = OUTLINE_PRIORITY
		line.set_shader_parameter(&"line_color", OUTLINE_COLOR)
		line.set_shader_parameter(&"width_px", OUTLINE_PX)
		_mask.next_pass = line
	return _mask


## The figures' key (light/figure_key, F1) live on his copies too.
func _on_tuning(key: StringName, value: float) -> void:
	if key == ArtToon.KEY_ENERGY_KEY:
		for copy: ShaderMaterial in _uninked.values() + _lined.values():
			copy.set_shader_parameter(&"key_energy", value)


## §8к.10: his outline drawn now - the ink line on his toon materials and his
## see-through silhouette shown.
func is_outlined() -> bool:
	if not has_model():
		return false
	for ghost in _xray:
		if not ghost.visible:
			return false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _xray.has(mesh):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and toon.next_pass != silhouette_passes():
				return false
	return true


func _show_arrow(shown: bool) -> void:
	var arrow := host.get_node_or_null(DashVanish.ARROW) as Node3D if host != null else null
	if arrow != null:
		arrow.visible = shown


func is_dead_look() -> bool:
	return _dead


## The strong strike (rules §8в.1): its clip over the windup, its blow landing
## as the windup ends, and STRIKE_BLOW_SEC after it.
func _on_strike_windup() -> void:
	if not has_model():
		return
	_drop_dash_pose()
	face(_strike.aim_direction())
	# Rules §8яб.7 (task 23): a strike that fires a chamber plays its clip; §8яф.7: a sweep its swing.
	var cast := SWEEP_MOVE if _strike.is_sweeping() and _impacts.has(SWEEP_MOVE) else cast_move()
	_play_move(cast if cast != &"" else STRIKE, _strike.windup() + STRIKE_BLOW_SEC, _strike.windup())


## Rules §8яд.5а (task 25): the aim chamber's throw on the second press plays
## its chamber's clip (synth_throw, canister_throw), with no windup of the
## strike's - the release at once (THROW_RELEASE_SEC), then the clip's follow
## through. The aim closes as thrown before the drum fires: the chamber is still
## under the hammer here.
func _on_aim_closed(how: StringName) -> void:
	if how != Strike.AIM_THROWN or not has_model():
		return
	var cast := cast_move()
	if cast == &"":
		return
	_drop_dash_pose()
	face(_strike.aim_direction())
	_play_move(cast, THROW_RELEASE_SEC + STRIKE_BLOW_SEC, THROW_RELEASE_SEC)


## The silhouette through the crowd: a copy of every mesh of the model, on the
## same skeleton, drawn only where something hides him.
func _build_xray() -> void:
	if not has_model():
		return
	var shader := Shader.new()
	shader.code = XRAY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"color", XRAY_COLOR)
	material.render_priority = XRAY_PRIORITY
	_xray_material = material
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var ghost := mesh.duplicate() as MeshInstance3D
		ghost.name = "%sXray" % mesh.name
		ghost.material_override = material
		ghost.material_overlay = null
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.get_parent().add_child(ghost)
		ghost.transform = mesh.transform
		_xray.append(ghost)


## §8яд.5г: the ring under his feet (with his model: the capsule keeps its
## spot-less look and the old arrow) and the aim's arrow at it; the spot hidden.
func _build_ring() -> void:
	if not has_model() or host == null:
		return
	_ring = MeshInstance3D.new()
	_ring.name = RING_NAME
	var mesh := ArrayMesh.new()
	_add_band(mesh, RING_EDGE, 0.0, _flat_material(RING_EDGE_COLOR, RING_PRIORITY))
	_add_band(mesh, RING_WIDTH, 0.004, _flat_material(Palette.HERO, RING_PRIORITY + 1))
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.layers = RING_LAYERS
	_ring.position = Vector3(0.0, RING_HEIGHT, 0.0)
	# Under the host a frame later (its children still being set up now) - by a
	# call of the look's own: freed before it (a test's free() in the frame he is
	# built), the call goes with it and the ring is freed with it (PREDELETE), not
	# left an orphan (QA's --verbose of chunk 2 on 4fa7801: «HeroRing», its mesh,
	# its two materials).
	_attach_ring.call_deferred()
	if spot != null:
		spot.visible = false
	var arrow := host.get_node_or_null(DashVanish.ARROW) as MeshInstance3D
	if arrow != null:
		var tip := ArrayMesh.new()
		_add_arrow(tip, ARROW_EDGE, 0.0, _flat_material(RING_EDGE_COLOR, RING_PRIORITY))
		_add_arrow(tip, 0.0, 0.006, _flat_material(Palette.HERO, RING_PRIORITY + 1))
		arrow.mesh = tip
		arrow.material_override = null
		arrow.layers = RING_LAYERS
		arrow.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, RING_HEIGHT + 0.005, 0.0))


func _attach_ring() -> void:
	if is_instance_valid(_ring) and _ring.get_parent() == null and is_instance_valid(host) \
			and not host.is_queued_for_deletion():
		host.add_child(_ring)


func _notification(what: int) -> void:
	# Freed before its ring was under the host: the ring too (no one else has it).
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring) and _ring.get_parent() == null:
		_ring.free()
		_ring = null


## The ring under his feet (tests); null without his model.
func ring() -> MeshInstance3D:
	return _ring


## A flat unshaded colour in the transparent pass at `priority` (RING_PRIORITY:
## over the telegraphs), solid (alpha 1), the depth test kept.
static func _flat_material(colour: Color, priority: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(colour, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = priority
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## A flat band round his feet, `width` wide at RING_RADIUS, `lift` over the ring.
static func _add_band(mesh: ArrayMesh, width: float, lift: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 96
	for step in steps:
		var a := TAU * float(step) / float(steps)
		var b := TAU * float(step + 1) / float(steps)
		var inner_a := Vector3(cos(a), 0.0, sin(a)) * (RING_RADIUS - width * 0.5) + Vector3(0.0, lift, 0.0)
		var outer_a := Vector3(cos(a), 0.0, sin(a)) * (RING_RADIUS + width * 0.5) + Vector3(0.0, lift, 0.0)
		var inner_b := Vector3(cos(b), 0.0, sin(b)) * (RING_RADIUS - width * 0.5) + Vector3(0.0, lift, 0.0)
		var outer_b := Vector3(cos(b), 0.0, sin(b)) * (RING_RADIUS + width * 0.5) + Vector3(0.0, lift, 0.0)
		for corner: Vector3 in [inner_a, outer_a, outer_b, inner_a, outer_b, inner_b]:
			tool.add_vertex(corner)
	tool.set_material(material)
	tool.commit(mesh)


## A flat triangle at the ring, its tip ARROW_LENGTH out along -Z (the aim's
## forward on AimPivot), grown by `grow` (its dark edge), `lift` over the floor.
static func _add_arrow(mesh: ArrayMesh, grow: float, lift: float, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0.0, lift, 0.0)
	tool.add_vertex(Vector3(ARROW_WIDTH * 0.5 + grow, 0.0, -(ARROW_FROM - grow)) + up)
	tool.add_vertex(Vector3(0.0, 0.0, -(ARROW_FROM + ARROW_LENGTH + grow * 1.6)) + up)
	tool.add_vertex(Vector3(-ARROW_WIDTH * 0.5 - grow, 0.0, -(ARROW_FROM - grow)) + up)
	tool.set_material(material)
	tool.commit(mesh)


## The copies that draw his silhouette through the crowd.
func xray_meshes() -> Array[MeshInstance3D]:
	return _xray
