## The Trio's shared body (the base of boss.gd's chain): her signals, the fields her parts share, her pause
## between blows (enter_state); boss_tenants.gd and boss_blows.gd build on it, Boss on them; her names are Boss's.
extends Enemy

@warning_ignore_start("unused_signal")
signal persona_changed(persona: StringName, reason: StringName)
signal glitch_started
## The concierge's shield (§7а.4, the check of documents): raised, and broken -
## by `cause` &"wave" (its creeps killed), &"thrown" (a creep flung into her),
## &"change" (her change came: no stun).
signal shield_raised
signal shield_broken(cause: StringName)
## Her line over her head (§7а.6): `text`, for LINE_SEC.
signal line_said(text: String)
## A window to punish her opens (§7а.2), `seconds` long: a combo's end (`attack`
## its name, §7а.12), a single blow's pause after it, the stun after a crash or a
## broken shield (the playtest's record, §7а.11).
signal window_opened(attack: StringName, seconds: float)
## The drum's stun brought her change `seconds` nearer (§7а.5).
signal change_hastened(seconds: float)
signal fell
## Her charge ended in a crash: she is stunned (the window, §7а.4).
signal crashed
## §8яд.7: her run's reach ended short of a wall - open, not stunned.
signal slipped
## The fight has gone into phase `phase` (2 or 3).
signal phase_changed(phase: int)
## A turn of `who` is over: what she took in it (the playtest's record, §7а.11).
signal turn_ended(who: StringName, damage: float)
@warning_ignore_restore("unused_signal")

var state: Boss.State = Boss.State.IDLE
var persona: StringName = Boss.COOK
var attack: StringName = &""
var telegraph: Telegraph
## The concierge's shield stands (boss_tenants.gd).
var shielded: bool = false
## Her own stun of a crash or a broken shield (her tick goes on: the chunks fall,
## the zones dry); is_stunned() tells it.
var _dazed_left: float = 0.0

var _state_left: float = 0.0
var _switch_left: float = 0.0
## The phase of the fight (1-3).
var phase: int = 1
var _aim: Vector3 = Vector3.FORWARD
## §7а.12: her combos (BossCombos); false - no move of her own, perform() only (a
## test's); a way her next windup aims along (a combo's lead or turn), once.
var combos := Boss.COMBO_RUN.new()
var own_moves: bool = true
var aim_way: Vector3 = Vector3.ZERO
## Her general cleaning's runs (boss_runs.gd).
var runs: Boss.RUNS = Boss.RUNS.new(_boss())
## §8яц.6: the cook's «Выпад» and yank.
var cook_moves: Boss.COOK_MOVES = Boss.COOK_MOVES.new(_boss())
var _rng := RandomNumberGenerator.new()
## The model's look (BossLook) when the art is there; null: the stand-in.
var look: BossLook
## Her figure (boss_figure.gd) - head-drum, tools, animation, lines, voice.
var figure: Boss.FIGURE = Boss.FIGURE.new(_boss())


## Her change now (Boss._glitch): the persona it turns to, its length in seconds.
var _next_persona: StringName = &""
var _glitch_len: float = Boss.ANIM_SEC


## Herself as the Boss her parts take: boss.gd is the end of this chain.
func _boss() -> Boss:
	return self as Boss


## Her weapon, the tool in her hand (§7а.6): where it is on the floor. Each blow
## comes from it.
func weapon_point() -> Vector3:
	var tool: Node3D = figure.tools.get(persona)
	if tool == null or not tool.is_inside_tree():
		return Flat.of(global_position)
	return Flat.of(tool.global_position)


## The glitch of a change in the phase now, seconds.
func glitch_seconds() -> float:
	return tune(StringName("boss/glitch_sec_%d" % phase))


func next_persona() -> StringName:
	return _next_persona


func glitch_len() -> float:
	return _glitch_len


## Seconds to her next change by the timer.
func switch_left() -> float:
	return maxf(_switch_left, 0.0)


## Her change by the timer comes in `seconds`.
func change_in(seconds: float) -> void:
	_switch_left = seconds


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


## Her state now lasts `seconds` at least (her next move no sooner).
func hold_state(seconds: float) -> void:
	_state_left = maxf(_state_left, seconds)


## Her own stun for `seconds` (is_stunned()): her crash, her broken shield.
func dazed_for(seconds: float) -> void:
	_dazed_left = seconds


func is_glitching() -> bool:
	return state == Boss.State.GLITCH


func glitch_left() -> float:
	return maxf(_state_left, 0.0) if state == Boss.State.GLITCH else 0.0


func windup_left() -> float:
	return maxf(_state_left, 0.0) if state == Boss.State.WINDUP else 0.0


func is_winding() -> bool: return windup_left() > 0.0


func is_falling() -> bool:
	return state == Boss.State.FALLING


func enter_state(next: Boss.State, seconds: float) -> void:
	Events.sfx_loop.emit(&"cleaner_charge_run_loop", self, next == Boss.State.CHARGE)
	cook_moves.cancel()
	state = next
	_state_left = seconds
	if next != Boss.State.WINDUP:
		telegraph.clear()
		combos.doubles.clear_look()


func rng() -> RandomNumberGenerator:
	return _rng


## Her walk now: a share of the hero's (§7а.3), by her persona - of his base walk: «Тяга Кораблева» speeds him
## up, not her.
func walk_speed() -> float:
	var hero := Tuning.base(&"player/speed", 7.0)
	match persona:
		Boss.COOK:
			return tune(&"boss/cook/speed") * hero
		Boss.CLEANER:
			return tune(&"boss/cleaner/speed") * hero
		Boss.CONCIERGE:
			return tune(&"boss/concierge/speed") * hero
	return tune(&"boss/speed")


## True when her last step met something ahead of her run.
func hit_ahead() -> bool:
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		var flat_normal := Vector3(normal.x, 0.0, normal.z)
		if flat_normal.length() > 0.1 and flat_normal.normalized().dot(_aim) < -0.5:
			return true
	return false


## Off her path, to the side the point is on, and on ahead.
func off_path(point: Vector3) -> Vector3:
	var to := Flat.of(point) - Flat.of(global_position)
	var side := to - _aim * to.dot(_aim)
	return (side.normalized() + _aim * 0.5).normalized() if side.length() > 0.05 else _aim


## Stunned: the drum's stun does not stun her (stun()), her crash and her
## broken shield do (§7а.4).
func is_stunned() -> bool:
	return super.is_stunned() or _dazed_left > 0.0
