## The boss of tier 1, the Triple-Faced (§7а, D-043): one woman fused of three - the cook, the cleaner, the
## concierge - in three phases (§7а.5): her names, numbers, turns, changes, her blows' windups and strikes,
## entrance and finale. Her parts (engineering §14, П1): the cook's ladle (boss_ladle.gd), the cleaner's floor
## (boss_floor.gd), the concierge's tenants (boss_tenants.gd), her combos, runs, lunge, walk, figure and death.
class_name Boss
extends Enemy

## Her blows' and her parts' news (§7а.11 the playtest's record, the HUD, her figure): her change of persona; her
## change's glitch begins; the concierge's shield raised and broken - `cause` &"wave", &"thrown", &"change" (no
## stun); her line over her head; a window to punish her, `seconds` long (§7а.2: a combo's end - `attack` its
## name, §7а.12 - a single blow's pause, the stun after a crash or a broken shield); the drum's stun brought her
## change `seconds` nearer (§7а.5); she fell; her charge ended in a crash (stunned) or slipped short of a wall
## (§8яд.7: open, not stunned); the fight's phase (2 or 3); a turn of `who` over and what she took in it.
signal persona_changed(persona: StringName, reason: StringName)
signal glitch_started
signal shield_raised
signal shield_broken(cause: StringName)
signal line_said(text: String)
signal window_opened(attack: StringName, seconds: float)
signal change_hastened(seconds: float)
signal fell
signal crashed
signal slipped
signal phase_changed(phase: int)
signal turn_ended(who: StringName, damage: float)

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
const REASON_START := &"start"
const REASON_HEALTH := &"health"
const REASON_TIMER := &"timer"
const BOIL_TAG := &"boil"
const BOIL_PUDDLE_TAG := &"boil_puddle"
const COMBO_RUN := preload("res://enemies/boss_combos.gd")
const BOILING := preload("res://enemies/boss_boil.gd")
## Her figure - head-drum, tools, animation, lines, voice (boss_figure.gd).
const FIGURE := preload("res://enemies/boss_figure.gd")
const DEATH := preload("res://enemies/boss_death.gd")
const SPOKEN := preload("res://text/spoken.gd")
const COOK_MOVES := preload("res://enemies/boss_cook.gd")
const GUARDS := preload("res://enemies/boss_guards.gd")
const RUNS := preload("res://enemies/boss_runs.gd")
## Her signs: the word and line over her, the amber of her shield, its wave and her keys.
const SIGNS := preload("res://enemies/boss_signs_look.gd")
const CONCIERGE_MOVES := preload("res://enemies/boss_concierge.gd")  # §8яш.2: her walk and her close answer.
const LADLE_PART := preload("res://enemies/boss_ladle.gd")
const FLOOR := preload("res://enemies/boss_floor.gd")
const TENANTS := preload("res://enemies/boss_tenants.gd")
const TURNS := preload("res://enemies/boss_turns.gd")
const PHASE_MARKS := preload("res://enemies/phase_marks.gd")
## Her blows' tags and her creeps' marks (her parts'), by her name too.
const LADLE_TAG := LADLE_PART.LADLE_TAG
const SLAM_TAG := LADLE_PART.SLAM_TAG
const WET_TAG := FLOOR.WET_TAG
const TENANT_META := TENANTS.TENANT_META
const SHIELD_META := TENANTS.SHIELD_META
const LEAVING_META := TENANTS.LEAVING_META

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
	## Her walk, a share of the hero's (§7а.3): the cook quick, presses close; the cleaner heavy (read by no fight of
	## hers: she never walks); the concierge keeps off him (boss_concierge.gd).
	&"boss/cook/speed": 1.0,
	&"boss/cleaner/speed": 0.6,
	&"boss/concierge/speed": 0.8,
	&"boss/fall_glitch": 1.5,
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
const COLOR_GLITCH := Palette.GLITCH
const COLOR_WORD := Color(0.95, 0.95, 0.95)
const BAR_NAME := &"NAME_TRIO"
## Her seed while the run has given her none (seed_with).
const DEFAULT_SEED := 2146
## The concierge: her pause after a blow of hers; how soon she looks again for a blow when there is none.
const KEYS_RECOVER := 0.5
const LOOK_AGAIN_SEC := 0.25
## Her big blows: the pause after each is a window to punish her (§7а.2).
const WINDOW_BLOWS: Array[StringName] = [SLAM, BOIL, MOP, COLLAPSE, LUNGE]
## §7а.6, her lines at her change (a head's set), when she calls creeps, when her shield is broken.
const LINES_CHANGE := "BOSS_SAYS_%s_%%d"
const LINE_CALL := &"BOSS_SAYS_CALL"
## The attempt her state begins (attack_tried): its word, and the blows whose hits carry another tag (the rest - their
## own name: boss_mop tried and boss_mop landed, RunLog.attack_of).
const TRIED: Dictionary[State, String] = {State.LUNGE: "lunge", State.WINDUP: "windup", State.CHARGE: "charge"}
const HIT_OF: Dictionary[StringName, String] = {KNIVES: "knife", COLLAPSE: "chunk"}
const LINE_SHIELD := &"BOSS_SAYS_SHIELD"
## The windup of her other blows: its knob (and its `_late` of phases 2-3 where there is one, §7а.4).
const WINDUPS: Dictionary[StringName, StringName] = {
	LUNGE: &"boss/cook/lunge_windup", BOIL: &"boss/cook/boil_windup", KNIVES: &"boss/cook/knives_windup",
	MOP: &"boss/cleaner/sweep_windup", COLLAPSE: &"boss/cleaner/collapse_windup", KEYS: &"boss/concierge/keys_windup",
	WHISTLE: &"boss/concierge/whistle_windup", CHECK: &"boss/concierge/check_windup",
}

var state: State = State.IDLE
var persona: StringName = COOK
var attack: StringName = &""
var telegraph: Telegraph
## The phase of the fight (1-3): her turns' (boss_turns.gd).
var phase: int:
	get:
		return turns.phase
	set(value):
		turns.phase = value
## §7а.12: her combos (BossCombos); false - no move of her own, perform() only (a
## test's); a way her next windup aims along (a combo's lead or turn), once.
var combos := COMBO_RUN.new()
var own_moves: bool = true
var aim_way: Vector3 = Vector3.ZERO
## Her general cleaning's runs (boss_runs.gd).
var runs: RUNS = RUNS.new(self)
## §8яц.6: the cook's «Выпад» and yank.
var cook_moves: COOK_MOVES = COOK_MOVES.new(self)
## The model's look (BossLook) when the art is there; null: the stand-in.
var look: BossLook
## Her figure (boss_figure.gd) - head-drum, tools, animation, lines, voice.
var figure: FIGURE = FIGURE.new(self)
## Her death where she stands (boss_death.gd).
var death: DEATH = DEATH.new(self)
## §8яц.8: the concierge's guards in her round's window; §8яш.2: her walk and her close answers.
var guarding: GUARDS = GUARDS.new(self)
var concierge_moves: CONCIERGE_MOVES = CONCIERGE_MOVES.new(self)
## Her turns and phases, the cook's ladle and knives, the cleaner's floor hazards (wet zones, falling chunks), the
## concierge's tenants: parts that see her as an Enemy.
var turns: TURNS
var ladle: LADLE_PART
var hazards: FLOOR
var tenants: TENANTS
## §8о.4: held by her entrance (BossIntro) - standing, no blow, no
## change of her own, nothing hurts her; her heads turned by intro_turn().
var held: bool = false
## The entrance's line of each head said (its key): her phase-1 captions are the
## heads' other lines (§8о.4), never the one said.
var intro_said: Dictionary[StringName, StringName] = {}
## The key of her last phase-1 caption of a head's line (§8о.4; &"" for a stand-in).
var line_key: StringName = &""
## Each head's line said last at her change.
var _change_said: Dictionary[StringName, StringName] = {}

var _rng := RandomNumberGenerator.new()
## The way she faces and strikes along (flat, unit).
var _aim: Vector3 = Vector3.FORWARD
## Her own stun of a crash or a broken shield (her tick goes on: the chunks fall, the zones dry); is_stunned().
var _dazed_left: float = 0.0
var _state_left: float = 0.0
## Her change now (_glitch): the persona it turns to, its length in seconds, why.
var _next_persona: StringName = &""
var _glitch_len: float = ANIM_SEC
var _glitch_reason: StringName = REASON_TIMER
## The length of the windup now (her telegraph grows over it).
var _windup_len: float = 1.0
## True until her first blow or change: seed_with() may still pick her first persona.
var _fresh: bool = true
var _intro_left: float = 0.0
var _intro_sec: float = 0.0
var _intro_from: float = 0.0
var _intro_to: float = 0.0
## The captions' own draw: her fight's randomness (_rng, by the run's seed) untouched.
var _line_rng := RandomNumberGenerator.new()
var _body_material: StandardMaterial3D
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
static var _all_tuning: Dictionary[StringName, float] = {}


func _init() -> void:
	role = ROLE
	# Her body's traits (core/traits.gd, engineering §14 П10): what the systems ask of a body instead of her name.
	traits.assign([Traits.BOSS_BODY, Traits.SLOWTIME_BOSS, Traits.DAZE_PROOF, Traits.STANDS_FIRM, Traits.NO_PULL,
		Traits.DECOY_PROOF, Traits.TROPHY_BOSS, Traits.MARK_PROOF, Traits.HITS_HEAVY, Traits.FIXED_BODY, Traits.NO_SQUEEZE])
	combos.rng = _rng
	turns = TURNS.new(self, _rng)
	ladle = LADLE_PART.new(self, _rng)
	hazards = FLOOR.new(self, _rng, runs.off_way)
	tenants = TENANTS.new(self, _rng, func() -> Node3D: return figure.tools.get(CONCIERGE), turns.late)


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
	figure.word = SIGNS.word_label()
	add_child(figure.word)
	figure.line = SIGNS.line_label()
	figure.line.modulate = FIGURE.COLOR_LINE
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


## Her parts' answers (engineering §14 П1): her pause after «Выпад» and after her cleaning, a run again, her aim
## bent mid-run, her answer's gap, her shield, her line; her body left lying keeps her own look (no hit flash).
func _connect_parts() -> void:
	cook_moves.landed.connect(func(recover: float) -> void: _enter_state(State.RECOVERY, recover))
	runs.turned.connect(aim_along)
	runs.again.connect(_run_again)
	runs.ended.connect(_cleaning_over)
	runs.crashed.connect(crashed.emit)
	runs.slipped.connect(slipped.emit)
	concierge_moves.answered.connect(func() -> void: _state_left = maxf(_state_left, tune(&"boss/combo_gap")))
	tenants.shield_raised.connect(shield_raised.emit)
	tenants.shield_broken.connect(_shield_down)
	figure.said.connect(line_said.emit)
	turns.phase_changed.connect(phase_changed.emit)
	death.fall_begun.connect(_title_off)
	death.body_left.connect(_end_flash)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_hide_bar()


func _exit_tree() -> void:
	hazards.let_go()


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


## Her knobs with her parts' (§7а.12).
func _tuning() -> Dictionary[StringName, float]:
	if _all_tuning.is_empty():
		for part: Dictionary in [TUNING, COMBO_RUN.TUNING, BOILING.TUNING, COOK_MOVES.TUNING, GUARDS.TUNING, CONCIERGE_MOVES.TUNING,
				LADLE_PART.TUNING, FLOOR.TUNING, TENANTS.TUNING, RUNS.TUNING, FIGURE.TUNING, DEATH.TUNING]:
			_all_tuning.merge(part)
	return _all_tuning


func _max_hp() -> float:
	return tune(&"boss/hp")


func push_scale() -> float: return 0.0


func stops_thrown() -> bool:
	return true


# --- her state ----------------------------------------------------------------

## The way she faces and strikes along (flat, unit); aim_along() turns it to `way`.
func aim() -> Vector3:
	return _aim


func aim_along(way: Vector3) -> void:
	_aim = way


## The time left of her state now, seconds; cut_state() ends it: her next tick goes on from it.
func state_left() -> float:
	return _state_left


func cut_state() -> void:
	_state_left = 0.0


func is_glitching() -> bool:
	return state == State.GLITCH


func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WINDUP else 0.0


func is_winding() -> bool: return windup_left() > 0.0


func is_falling() -> bool:
	return state == State.FALLING


## Stunned: the drum's stun does not stun her (stun()), her crash and her
## broken shield do (§7а.4).
func is_stunned() -> bool:
	return super.is_stunned() or _dazed_left > 0.0


## The attempt her state now begins (Actor.attack_tried, §8яж): named by the blow she winds up as its hit is.
func attack_tried() -> String:
	var word: String = TRIED.get(state, "")
	if word.is_empty() or attack == &"":
		return word
	return HIT_OF.get(attack, String(attack))


func _enter_state(next: State, seconds: float) -> void:
	Events.sfx_loop.emit(&"cleaner_charge_run_loop", self, next == State.CHARGE)
	cook_moves.cancel()
	state = next
	_state_left = seconds
	if next != State.WINDUP:
		telegraph.clear()
		combos.doubles.clear_look()


## The glitch of a change in the phase now, seconds.
func glitch_seconds() -> float:
	return turns.glitch_seconds()


## Her walk now: a share of the hero's (§7а.3), by her persona - of his base walk: «Тяга Кораблева» speeds him
## up, not her.
func walk_speed() -> float:
	var hero := Tuning.base(&"player/speed", 7.0)
	match persona:
		COOK:
			return tune(&"boss/cook/speed") * hero
		CLEANER:
			return tune(&"boss/cleaner/speed") * hero
		CONCIERGE:
			return tune(&"boss/concierge/speed") * hero
	return tune(&"boss/speed")


# --- her blows (§7а.4, §7а.12: BossCombos) -------------------------------------

func _next_move() -> void:
	var move: Dictionary = combos.next(self) if own_moves else {"wait": LOOK_AGAIN_SEC}
	if not move.has("blow"):
		var wait: float = move.get("wait", LOOK_AGAIN_SEC)
		_enter_state(State.RECOVERY, wait)
	else:
		attack = move["blow"]
		aim_way = move.get("aim", Vector3.ZERO)
		_windup(attack)
		var step: float = move.get("step", 0.0)
		if step > 0.0:
			ladle.step(_windup_len, step)


func _windup(blow: StringName) -> void:
	Events.sfx.emit(&"boss_windup", global_position)
	_fresh = false
	_aim = aim_way if aim_way != Vector3.ZERO else direction_to_target()
	aim_way = Vector3.ZERO
	face(_aim)
	var seconds := 1.0
	match blow:
		LADLE:
			seconds = ladle.ladle_windup()
			ladle.step(seconds / combos.phase_pace(self))
		SLAM:
			seconds = tune(&"boss/cook/slam_windup")
			ladle.step(seconds / combos.phase_pace(self), cook_moves.slam_step())  # §8яц.6: in its reach and a step of the series.
		CHARGE:
			# §8яц.7: a cleaning's first run, or a run again (a turn, after a crash).
			seconds = runs.windup_sec(_windup_knob(&"boss/cleaner/charge_windup"))
		_:
			if WINDUPS.has(blow):
				seconds = _windup_knob(WINDUPS[blow])
	_windup_len = seconds / combos.phase_pace(self)  # §7а.5: phase 3 quicker.
	_enter_state(State.WINDUP, _windup_len)
	figure.firm_for_windup(_windup_len)
	# The blow from above lands with its ladle on the floor in her circle (BossLook.play_slam).
	if blow == SLAM and look != null:
		look.play_slam(CLIPS[blow], _windup_len, combos.slam_hold(self))
	elif CLIPS.has(blow):
		figure.play_clip(CLIPS[blow], _windup_len + 0.4)
	combos.doubles.on_windup(self, blow)  # A double's throw with its blow.


## The windup of the knob `base` in the phase now (§7а.4): `base` in phase 1,
## `base`_late in phases 2-3 where there is one.
func _windup_knob(base: StringName) -> float:
	var late := StringName(String(base) + "_late")
	if phase >= 2 and _tuning().has(late):
		return tune(late)
	return tune(base)


## How far the windup is, 0..1 (the growing fill of her telegraph).
func _windup_share() -> float:
	return clampf(1.0 - _state_left / maxf(_windup_len, 0.01), 0.0, 1.0)


func _draw_windup() -> void:
	combos.doubles.draw(self)
	match attack:
		LADLE:
			ladle.draw_ladle(telegraph, _aim)
		SLAM:
			ladle.draw_slam(telegraph, _aim)
		KNIVES:
			ladle.draw_knives(telegraph, _aim)
		MOP:
			hazards.draw_sweep(telegraph, _windup_share())
		COLLAPSE:
			hazards.draw_collapse(telegraph, _windup_share())
		CHARGE:
			runs.draw(telegraph)
		LUNGE:
			# Her aim follows him over «Выпад»'s windup.
			if has_live_target():
				_aim = direction_to_target()
				face(_aim)
			cook_moves.draw_lunge(_windup_share())
		KEYS:
			tenants.draw_keys(telegraph, _aim)


func _strike(blow: StringName) -> void:
	combos.doubles.on_strike(self, blow)
	var recover := tune(&"boss/recover")
	figure.play_voice(blow, blow != LADLE or ladle.series_left() <= 1)
	match blow:
		LADLE:
			ladle.strike_ladle(_aim)
			# The series goes on, then its end by where he is (§8яц.6): no pause between.
			attack = LADLE if ladle.series_left() > 0 else cook_moves.series_end()
			_windup(attack)
			return
		SLAM:
			ladle.strike_slam(_aim)
			# The ladle stuck in the floor: the window (§8яц.6: its yank in it, below).
			recover = tune(&"boss/cook/slam_stuck")
		LUNGE:
			_enter_state(State.LUNGE, cook_moves.start_lunge())
			return
		BOIL:
			# §7а.12: thrown under the hero and on his way, not round her (BossBoil).
			BOILING.throw(self, BOILING.spots(self, _rng))
			recover = tune(&"boss/cook/boil_recover")
		KNIVES:
			ladle.throw_knives(_aim)
			recover = tune(&"boss/cook/knives_recover")
		MOP:
			hazards.sweep()
			recover = tune(&"boss/cleaner/sweep_recover")
		COLLAPSE:
			# Open while it falls (§7а.4): her pause lasts the fall.
			recover = hazards.collapse()
		CHARGE:
			_enter_state(State.CHARGE, runs.start())
			return
		KEYS:
			tenants.throw_keys(figure.weapon_point(), _aim, telegraph.clip_rect)
			recover = KEYS_RECOVER
		WHISTLE:
			tenants.whistle()
			figure.say(Strings.of(LINE_CALL))
			recover = KEYS_RECOVER
		CHECK:
			tenants.check_documents()
			figure.say(Strings.of(LINE_CALL))
			recover = KEYS_RECOVER
	attack = &""
	_enter_state(State.RECOVERY, combos.after(self, blow, recover * rest_scale()))
	if blow == SLAM:
		cook_moves.arm_yank()


## Her cleaning goes on: a run again, its windup along `way` (zero: at him).
func _run_again(way: Vector3) -> void:
	attack = CHARGE
	aim_way = way
	_windup(CHARGE)


## Her cleaning over: stunned `charge_stun` - her window (§7а.4, §8яц.7). By a crash - stunned always (mid-wave the
## wave goes on after it); her last run with no crash - stunned only at a wave's end (or alone), mid-wave the next
## step straight on.
func _cleaning_over(by_crash: bool) -> void:
	attack = &""
	var stun_sec := tune(&"boss/cleaner/charge_stun")
	var dazed := by_crash or not combos.wave_goes_on()
	if dazed:
		figure.play_clip(CLIP_SHOCK, stun_sec)
	_enter_state(State.RECOVERY, combos.after_run(self, by_crash, stun_sec))
	if dazed:
		_dazed_left = stun_sec


## Her shield down (boss_tenants.gd): by the wave or a flung creep she is stunned (the window); at her change it
## only falls.
func _shield_down(cause: StringName) -> void:
	shield_broken.emit(cause)
	if cause == &"change":
		return
	figure.say(Strings.of(LINE_SHIELD))
	attack = &""
	stop()
	var stun_sec := tune(&"boss/concierge/check_stun")
	figure.play_clip(CLIP_SHOCK, stun_sec)
	_enter_state(State.RECOVERY, stun_sec)
	_dazed_left = stun_sec
	window_opened.emit(CHECK, stun_sec)


# --- her turns and changes (§7а.5) ----------------------------------------------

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
	_windup(blow)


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
	if not DEATH.HEADS.has(who):
		return ""
	var last: StringName = _change_said.get(who, &"")
	var said := SPOKEN.other_than(last, LedBoard.numbered(LINES_CHANGE % DEATH.HEADS[who]), _line_rng)
	_change_said[who] = said
	return tr(said)


## Becomes persona `who` now, no glitch (for the tests and the F1 panel).
func become(who: StringName) -> void:
	_become(who, REASON_START)
	_enter_state(State.RECOVERY, tune(&"boss/recover"))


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
	if turns.cut_by_stun():
		change_hastened.emit(tune(&"boss/stun_cut"))
	if state != State.WINDUP:
		figure.play_clip(CLIP_SHOCK, SHOCK_SEC)
		if look != null:
			figure.shake_loose(persona)


## Her say before damage: x`boss/glitch_damage` in the glitch; no blow goes past a mark of her health that ends her
## turn (§7а.5); at 0 % she does not die but falls (the finale); nothing while she falls.
func _pre_hit(hit: HitInfo) -> bool:
	if state == State.FALLING:
		return false
	# §8о.4: her entrance - nothing hurts her.
	if held:
		return false
	# §7а.4: under her shield nothing hurts her.
	if tenants.shielded:
		tenants.hold_blow(hit)
		return false
	if state == State.GLITCH:
		hit.land_open(tune(&"boss/glitch_damage"))
	hit.amount = PHASE_MARKS.stop(hit.amount, health.hp, turns.marks())
	if hit.amount >= health.hp:
		hit.amount = maxf(health.hp - 0.01, 0.0)
		_begin_fall(hit.amount)
		return hit.amount > 0.0
	return true


## §7а.5: a mark of her health crossed ends her turn (boss_turns.gd) - a change, the timer set back.
func _on_hit_taken(hit: HitInfo) -> void:
	if hit != null:
		turns.took(hit.amount)
	if state != State.FALLING and turns.crossed(health.hp / maxf(health.max_hp, 1.0)) and state != State.GLITCH:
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
	tenants.tick_leaving(delta)
	guarding.tick(delta)
	concierge_moves.tick(delta)
	figure.tick_line(delta)
	_dazed_left = maxf(_dazed_left - delta, 0.0)
	figure.fly_tools(delta)
	figure.tick_hold(delta)
	hazards.tick_falls(delta)
	hazards.tick_wet()
	tenants.tick_waits(delta)
	tenants.tick_glass(delta)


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
			if turns.run(delta):
				_glitch(REASON_TIMER)
			elif state == State.LUNGE:
				cook_moves.tick_lunge(delta, state_left())
			else:
				runs.tick(delta, state_left())
			return
		State.GLITCH:
			stop()
			figure.animate_change((_glitch_len - _state_left) * ANIM_SEC / maxf(_glitch_len, 0.01))
			turns.run(delta)
			if _state_left <= 0.0:
				_become(_next_persona, _glitch_reason)
				# §7а.5: in phase 3 her first blow no sooner than after_change_3.
				_enter_state(State.RECOVERY, tune(&"boss/after_change_3") if phase >= 3 else tune(&"boss/recover"))
			return
	# The change comes every `boss/switch_sec_<phase>`; its glitch is the last
	# `boss/glitch_sec_<phase>` of that time.
	if turns.run(delta):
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
			if ladle.stepping():
				move_velocity = ladle.tick_step(delta, _aim)
			else:
				stop()
			_draw_windup()
			if _state_left <= 0.0:
				_strike(attack)


## The persona `next`, from now on: its word, its thing, its timer.
func _become(next: StringName, reason: StringName) -> void:
	var taken := turns.new_turn()
	if reason != REASON_START and persona != &"":
		turn_ended.emit(persona, taken)
	persona = next
	if persona == CONCIERGE:
		tenants.begin_turn()
	turns.start_timer()
	_paint(false)
	figure.word.text = tr(TITLES[persona])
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
		# Nobody to say it to over a dead hero: her word over him (§8ц.9) stays.
		if has_live_target():
			figure.say(_change_line(persona))
		figure.play_voice()
	persona_changed.emit(persona, reason)


func _glitch(reason: StringName, to: StringName = &"") -> void:
	_fresh = false
	combos.cut(self)
	_dazed_left = 0.0
	_dry()
	if persona == CONCIERGE:
		tenants.end_turn()
	runs.cut()
	if state == State.LUNGE:
		cook_moves.body_back()
	turns.turn_over(health.hp / maxf(health.max_hp, 1.0) if health != null else 1.0, ORDER.size())
	_glitch_reason = reason
	attack = &""
	stop()
	_glitch_len = glitch_seconds()
	var extra_turns := 0
	if phase >= 3:
		var fewest := roundi(tune(&"boss/anim3_spins_min"))
		extra_turns = _rng.randi_range(fewest, maxi(roundi(tune(&"boss/anim3_spins_max")), fewest))
	_enter_state(State.GLITCH, _glitch_len)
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


## Her wet zones go at her change (§7а.5) and when she falls; her boiling water too (§7а.12).
func _dry() -> void:
	BOILING.clear(self)
	hazards.dry()


## The glitch's white on her body alone in the glitch (§7а.3), the enemy's red else.
func _paint(glitching: bool) -> void:
	if _body_material != null:
		_body_material.emission_enabled = true
		_body_material.emission = COLOR_GLITCH if glitching else Palette.DANGER.darkened(0.6)
		_body_material.emission_energy_multiplier = 0.9 if glitching else 0.4
	if figure.word != null:
		figure.word.modulate = COLOR_GLITCH if glitching else COLOR_WORD
		figure.word.text = tr(&"BOSS_GLITCH") if glitching else (tr(TITLES[persona]) if TITLES.has(persona) else "")


## Her fall begins (boss_death.gd): the red back on her body, her title over her head gone.
func _title_off() -> void:
	_paint(false)
	figure.word.visible = false


# --- the finale -----------------------------------------------------------------

## At 0 %: the glitch and the scream of all three, then her death where she stands (boss_death.gd).
## Her finale; `final_blow`: the damage of the blow that felled her (not yet
## counted in her turn's record).
func _begin_fall(final_blow: float = 0.0) -> void:
	if state == State.FALLING:
		return
	attack = &""
	stop()
	_enter_state(State.FALLING, tune(&"boss/fall_glitch"))
	_paint(true)
	figure.word.text = "%s · %s · %s" % [tr(TITLES[COOK]), tr(TITLES[CLEANER]), tr(TITLES[CONCIERGE])]
	death.begin()
	_dry()
	hazards.cut_falls()
	# The last turn's record (§7а.11): what she took in it, the blow that felled her too.
	turn_ended.emit(persona, turns.fell(final_blow))
	figure.head_from = figure.drum_angle()
	# §8г.17: the finale's glitch as a change's, the pose stuck.
	if look != null:
		look.stutter(true)
		look.noise_burst(tune(&"boss/anim_shudder_end"))
	death.last_words()
	if look != null and figure.tool_place.get(persona, &"") == &"hand":
		# Empty hands in the finale too.
		figure.put_tool(persona, BossLook.rest_place(FIGURE.TOOL_IDS[persona]), false)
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
func _trophy_spot(spot_of: Callable) -> Vector3:
	return death.trophy_spot(spot_of)
