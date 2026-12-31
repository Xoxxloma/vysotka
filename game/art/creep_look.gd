## The look of the creep with blades: its clips follow its states (Thrust_Slash's parts for windup, lunge and
## way back; a stun knocks it down or, standing, it sways - StunSway). Rules §8г.22: each creep runs out of
## step (its run, phase and pace by its seed); the Mixamo runs join its own only when MIXAMO_ON.
class_name CreepLook
extends CharacterVisual

enum Mode { MOVE, WINDUP, LUNGE, RECOVERY, STUN, FEINT }

const ATTACK := "Thrust_Slash"
const HIT := "BeHit_FlyUp"
## Thrust_Slash: the blade is drawn back by WINDUP_END, the thrust is done by
## LUNGE_END, the creep is back on guard by RECOVERY_END (seconds of the clip).
const WINDUP_END := 0.65
const LUNGE_END := 0.95
const RECOVERY_END := 1.35
## BeHit_FlyUp: up in the air till FALL_FROM, on the floor by DOWN_AT.
const FALL_FROM := 0.55
const DOWN_AT := 0.75
## A feint: the end of the windup, played fast.
const FEINT_FROM := 0.3
const FALL_SEC := 0.2
## The way back after the lunge, when the creep's own rest is shorter or longer.
const RECOVERY_SEC := 0.35
## Rules §8г.22: the windup is attack_horizontal - the blade drawn back and aside - up to WINDUP_SHARE of the
## way to its blow, over the whole telegraph; the lunge carries it through the blow; the rest of the clip is
## the way back. Its blow is found on the creep's own skeleton. Without the clip, Thrust_Slash: drawn back in
## DRAW_SHARE of the telegraph (at most DRAW_SEC) and held.
const SWING := "attack_horizontal"
const SWING_LIBRARY := "creep_attacks"
const WINDUP_SHARE := 0.85
const BLOW_AFTER := 0.15
const DRAW_SHARE := 0.3
const DRAW_SEC := 0.15

## The runs a creep picks from: its model's own and the Mixamo ones (RUNS_DIR).
const OWN_RUN := "Lean_Forward_Sprint"
const MIXAMO_RUNS: Array[String] = ["run_drunk", "run_fast", "run_injured", "run_intent", "run_mutant", "run_weighted"]
const MIXAMO_ON := true
## The seven a creep picks from (its own first).
const RUNS: Array[String] = [OWN_RUN, "run_drunk", "run_fast", "run_injured", "run_intent", "run_mutant", "run_weighted"]
const RUNS_DIR := "res://art/characters/creep_blades/anims/mixamo"
const RUN_LIBRARY := "creep_runs"
const RUN_SPREAD := 0.1
const STUN_SWAY := preload("res://art/stun_sway.gd")

## The runs ("model|run") and the swing with its blow's second (by the model) put on a model's skeleton, once a process.
static var _runs: Dictionary[String, Animation] = {}
static var _swings: Dictionary[StringName, Animation] = {}
static var _swing_blows: Dictionary[StringName, float] = {}

var mode: Mode = Mode.MOVE
## Its run (runs()), its clip's pace (1 +- RUN_SPREAD), its phase (0-1).
var run_name: String = OWN_RUN
var run_pace: float = 1.0
## Its swing ("" without the clip: Thrust_Slash) and the seconds it is cut at.
var swing_clip: String = ""
var swing_blow: float = -1.0
var sway: STUN_SWAY = STUN_SWAY.new(self)


func _ready() -> void:
	super._ready()
	if has_model():
		_pick_run()
		_load_swing()


## §8г.22: the run by the creep's seed (its name in its wave: the same in every
## run of the same seed), its phase and pace.
func _pick_run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(host.name) if host != null else String(name), 7])
	var choice := _own_runs()
	run_name = choice[rng.randi_range(0, choice.size() - 1)]
	anim_phase = rng.randf()
	run_pace = rng.randf_range(1.0 - RUN_SPREAD, 1.0 + RUN_SPREAD)
	var clip := run_name if run_name == OWN_RUN else _run_clip(run_name)
	if not clip.is_empty() and animation_player.has_animation(clip):
		run_animation = clip
	# The same speed on the floor: the clip's feet keep pace times faster.
	natural_run_speed /= run_pace
	_apply_movement(true)


## §8г.22: attack_horizontal on this creep's skeleton, its blow found.
func _load_swing() -> void:
	var path := RUNS_DIR.path_join(SWING + ".fbx")
	if not _swings.has(model_name):
		if not ResourceLoader.exists(path):
			return
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		var made := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
		if made == null:
			return
		_swings[model_name] = made
		# Its blow in the skeleton's own frame (MixamoClip.frame_of: the creep's
		# armature is turned, the clip's front is the skeleton's).
		_swing_blows[model_name] = MixamoClip.impact_of(made, skeleton)
	if _swing_blows[model_name] <= 0.0:
		return
	var library: AnimationLibrary
	if animation_player.has_animation_library(SWING_LIBRARY):
		library = animation_player.get_animation_library(SWING_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(SWING_LIBRARY, library)
	if not library.has_animation(SWING):
		library.add_animation(SWING, _swings[model_name])
	swing_clip = "%s/%s" % [SWING_LIBRARY, SWING]
	swing_blow = _swing_blows[model_name]


## The runs a creep picks from now.
static func runs() -> Array[String]:
	return RUNS.duplicate() if MIXAMO_ON else [OWN_RUN] as Array[String]


## The runs this body picks from (a body of another stride keeps to those its feet hold the floor in).
func _own_runs() -> Array[String]:
	return runs()


func _gaits() -> Array[String]:
	var out := super._gaits()
	for move in _own_runs():
		out.append(move if move == OWN_RUN else _run_clip(move))
	return out


## The Mixamo run `move` on this creep's skeleton ("" without its file).
func _run_clip(move: String) -> String:
	var path := RUNS_DIR.path_join(move + ".fbx")
	var key := "%s|%s" % [model_name, move]
	if not _runs.has(key):
		if not ResourceLoader.exists(path):
			return ""
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		var made := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
		if made == null:
			return ""
		made.loop_mode = Animation.LOOP_LINEAR
		_runs[key] = made
	var library: AnimationLibrary
	if animation_player.has_animation_library(RUN_LIBRARY):
		library = animation_player.get_animation_library(RUN_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(RUN_LIBRARY, library)
	if not library.has_animation(move):
		library.add_animation(move, _runs[key])
	return "%s/%s" % [RUN_LIBRARY, move]


func _drive(delta: float) -> void:
	var creep := host as Creep
	sway.tick(delta)
	if creep != null:
		var next := _mode_of(creep)
		if next != mode or sway.falls_now():
			mode = next
			_enter(creep)
	super._drive(delta)


func _mode_of(creep: Creep) -> Mode:
	if creep.is_stunned():
		return Mode.STUN
	match creep.state:
		Creep.State.WINDUP:
			return Mode.WINDUP
		Creep.State.LUNGE:
			return Mode.LUNGE
		Creep.State.RECOVERY:
			return Mode.RECOVERY
		Creep.State.FEINT:
			return Mode.FEINT
	return Mode.MOVE


func _enter(creep: Creep) -> void:
	match mode:
		Mode.WINDUP:
			var windup := creep.windup_left()
			var telegraph := windup if windup > 0.0 else creep.tune(&"creep/windup")
			if not swing_clip.is_empty():
				play_action(swing_clip, telegraph, 0.0, swing_blow * WINDUP_SHARE, INF)
			else:
				play_action(ATTACK, minf(telegraph * DRAW_SHARE, DRAW_SEC), 0.0, WINDUP_END, INF)
		Mode.LUNGE:
			if not swing_clip.is_empty():
				play_action(swing_clip, creep.tune(&"creep/lunge_duration"), swing_blow * WINDUP_SHARE, swing_blow + BLOW_AFTER, INF)
			else:
				play_action(ATTACK, creep.tune(&"creep/lunge_duration"), WINDUP_END, LUNGE_END, INF)
		Mode.RECOVERY:
			if not swing_clip.is_empty():
				play_action(swing_clip, RECOVERY_SEC, swing_blow + BLOW_AFTER, -1.0)
			else:
				play_action(ATTACK, RECOVERY_SEC, LUNGE_END, RECOVERY_END)
		Mode.FEINT:
			# The blade drawn back in a hurry, and dropped: a bluff.
			play_action(ATTACK, Creep.FEINT_HOP_SEC + Creep.FEINT_BACK_SEC, FEINT_FROM, WINDUP_END)
		Mode.STUN:
			if not sway.begin():
				play_action(HIT, FALL_SEC, FALL_FROM, DOWN_AT, INF)
		Mode.MOVE:
			end_action()
