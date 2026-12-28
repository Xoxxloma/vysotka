## Her turns and phases (§7а.5): the phase of the fight, the time to her next change, her health's marks that end a
## turn early in phase 1 and bring phase 3, the phases her turns bring, the drum's stun cutting a turn once, what she
## took in a turn (§7а.11). The Boss holds it (turns) and changes her persona by its answers; it sees her as an Enemy
## (her knobs, her health) (engineering §14, П1). No class_name.
extends RefCounted

## The fight has gone into phase `phase` (2 or 3).
signal phase_changed(phase: int)

## The phase of the fight (1-3).
var phase: int = 1
var _body: Enemy
var _rng: RandomNumberGenerator
var _switch_left: float = 0.0
## Phase 1's early change at `boss/phase_1_early` (and at `boss/phase_3_from`) has come; the drum's stun has cut
## this turn's timer; what she took in this turn.
var _early_done: bool = false
var _early_low_done: bool = false
var _phase1_turns: int = 0  # §7а.5: phase 1's turns over - three, one a head, whatever head began.
var _phase2_turns: int = 0  # Rules §8в.16г: the turns of phase 2 over (phase 3 waits for the first).
var _stun_cut_done: bool = false
var _turn_damage: float = 0.0


func _init(body: Enemy, rng: RandomNumberGenerator) -> void:
	_body = body
	_rng = rng


## Seconds to her next change by the timer.
func switch_left() -> float:
	return maxf(_switch_left, 0.0)


## Her change by the timer comes in `seconds`.
func change_in(seconds: float) -> void:
	_switch_left = seconds


## Rules §8в.16г: the turns of phase 2 over.
func phase2_turns() -> int:
	return _phase2_turns


func enter_phase(next: int) -> void:
	if next <= phase:
		return
	phase = next
	phase_changed.emit(phase)


## The glitch of a change in the phase now, seconds.
func glitch_seconds() -> float:
	return _body.tune(StringName("boss/glitch_sec_%d" % phase))


## A new turn: what she took in the last one (it begins at nothing), the drum's stun may cut it again, its timer
## set (phase 3: drawn between its min and max).
func new_turn() -> float:
	var taken := _turn_damage
	_turn_damage = 0.0
	_stun_cut_done = false
	return taken


func start_timer() -> void:
	if phase >= 3:
		var low := _body.tune(&"boss/switch_sec_3_min")
		_switch_left = _rng.randf_range(low, maxf(_body.tune(&"boss/switch_sec_3_max"), low))
		return
	_switch_left = _body.tune(StringName("boss/switch_sec_%d" % phase))


## Her turn's time runs `delta`; true when the glitch of her change is due (its last `boss/glitch_sec_<phase>`).
func run(delta: float) -> bool:
	_switch_left -= delta
	return _switch_left <= glitch_seconds()


## Her turn's last `slack` seconds before her change's glitch.
func late(slack: float) -> bool:
	return _switch_left <= glitch_seconds() + slack


## The drum's stun brings her change `boss/stun_cut` nearer - once a turn, never in phase 1 (the acquaintance keeps
## its pace): true when it did.
func cut_by_stun() -> bool:
	if phase < 2 or _stun_cut_done:
		return false
	_stun_cut_done = true
	_switch_left -= _body.tune(&"boss/stun_cut")
	return true


## A blow of `amount` on her, counted in her turn.
func took(amount: float) -> void:
	_turn_damage += amount


## The marks of her health (hp) a turn may still end at: both in phase 1, phase 3's own in phase 2.
func marks() -> Array[float]:
	var out: Array[float] = []
	var most := _body.health.max_hp
	if phase == 1:
		out.append(most * _body.tune(&"boss/phase_1_early"))
	if phase < 3:
		out.append(most * _body.tune(&"boss/phase_3_from"))
	return out


## Her health at `share` of the most: true when it ends her turn - in phase 1 a mark (75 %, 35 %) crossed, to the
## next in turn (phase 1 lasts till its third turn is over); in phase 2 at 35 % phase 3, no sooner than the end of
## phase 2's first turn (§8в.16г).
func crossed(share: float) -> bool:
	if phase == 1:
		var crossed_now := false
		if not _early_done and share <= _body.tune(&"boss/phase_1_early"):
			_early_done = true
			crossed_now = true
		if not _early_low_done and share <= _body.tune(&"boss/phase_3_from"):
			_early_low_done = true
			crossed_now = true
		return crossed_now
	if phase == 2 and share <= _body.tune(&"boss/phase_3_from") and _phase2_turns >= 1:
		enter_phase(3)
		return true
	return false


## A turn over at her change, her health at `share`: the third turn of phase 1 (whatever head began) ends it, into
## phase 2 whatever her health (§8в.16г); in phase 2 a change ends a turn, phase 3 by her health.
func turn_over(share: float, turns_in_phase1: int) -> void:
	_phase1_turns += 1 if phase == 1 else 0
	if phase == 1 and _phase1_turns >= turns_in_phase1:
		enter_phase(2)
	elif phase == 2:
		_phase2_turns += 1
		if share <= _body.tune(&"boss/phase_3_from"):
			enter_phase(3)


## Her fall: her last turn's record - what she took in it and `final_blow`, the blow that felled her; the blow is
## then counted off what she takes after.
func fell(final_blow: float) -> float:
	var taken := _turn_damage + final_blow
	_turn_damage = -final_blow
	return taken
