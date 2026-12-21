## Task 105.10 (84.1; the critic's plan §2.2, docs/levels/tier4.md: arcs through the
## hall): the violinist, tier 4's shooter - the typist's place on tier 3 (task 71). The
## shooter's ways on his own numbers (its shooter/* keys read as violin/*): he keeps
## `violin/keep_min` 6 - `violin/keep_max` 9 m from the hero, backs off nearer than
## `violin/flee` 4 m, steps out to see him, hides behind the hall's columns in his
## pause; his first phrase `violin/first` 2 s after he comes; one ranged attack of the
## room's two at a time (the shot token, `ai/shot_tokens`).
## His attack, a phrase: the red arc at his feet `violin/aim` 0.6 s (his bow raised),
## then `violin/arcs` 3 arcs (ArcWave) `violin/arc_gap` 0.4 s apart, a stroke of the bow
## each - a red band `violin/arc_width` 0.8 m wide, a sector `violin/arc_deg` 100° round
## his aim, going out `violin/arc_speed` 9 m/s to `violin/arc_range` 11 m; each touches
## the hero once for `violin/arc_damage` 11; none hurts an enemy. His aim follows the
## hero no faster than `violin/turn` 40° a second. Then `violin/reload` 3 s he plays no
## phrase and hides (the hero's window). An elite's phrase is `violin/elite_arcs` 5.
## A blow of the hero's that reaches him in the phrase (fists, the strong strike, a
## throw, a drum's shot) breaks it, as the welder's beam: the arcs not yet sent are not
## sent, he goes to his pause. The arcs already out go on.
##
## His look (art/violinist_look.gd, 105.2): standing he plays (its idle); the aim raises
## the bow-blade (the slash up to its blow), each arc a stroke (the slash's blow on).
class_name Violinist
extends Shooter

const ROLE := &"violinist"
const ARC_WAVE := preload("res://enemies/arc_wave.gd")
const TUNING_OWN: Dictionary[StringName, float] = {
	&"violin/hp": 40.0,
	&"violin/speed": 4.5,
	&"violin/keep_min": 6.0,
	&"violin/keep_max": 9.0,
	&"violin/flee": 4.0,
	&"violin/first": 2.0,
	&"violin/aim": 0.6,
	&"violin/turn": 40.0,
	&"violin/arcs": 3.0,
	&"violin/arc_gap": 0.4,
	&"violin/reload": 3.0,
	&"violin/arc_damage": 11.0,
	&"violin/arc_width": 0.8,
	&"violin/arc_deg": 100.0,
	&"violin/arc_speed": 9.0,
	&"violin/arc_range": 11.0,
	&"violin/elite_arcs": 5.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"violin/arc_damage"]
## The shooter's keys its machinery reads, read as the violinist's.
const KEYS: Dictionary[StringName, StringName] = {
	&"shooter/hp": &"violin/hp", &"shooter/speed": &"violin/speed",
	&"shooter/keep_min": &"violin/keep_min", &"shooter/keep_max": &"violin/keep_max",
	&"shooter/flee_range": &"violin/flee", &"shooter/first_shot": &"violin/first",
	&"shooter/aim": &"violin/aim", &"shooter/turn_deg": &"violin/turn",
	&"shooter/burst": &"violin/arcs", &"shooter/burst_gap": &"violin/arc_gap",
	&"shooter/reload": &"violin/reload", &"shooter/rivet_damage": &"violin/arc_damage",
	&"shooter/rivet_speed": &"violin/arc_speed",
}
## What breaks a phrase: a blow of the hero's that reached him (the welder's).
const BREAKING: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## His warning: a thin red arc this far from his centre, this wide.
const WARN_RADIUS := 1.2
const WARN_WIDTH := 0.16

## Phrases begun, arcs sent, phrases broken (tests, the record).
var phrases: int = 0
var arcs_sent: int = 0
var phrases_broken: int = 0
## The stroke of the next arc began (the slash's windup up to its blow).
var _drawing_bow: bool = false
var _aim_clock: float = 0.0


func _init() -> void:
	role = ROLE


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Shooter.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The shooter's keys read as his own. His role is «violinist», his keys violin/*:
## Enemy.tune's elite and «Злые» scale (by the role's prefix) is put on here.
func tune(key: StringName) -> float:
	var own: StringName = KEYS.get(key, key)
	if is_elite and own == &"violin/arcs":
		own = &"violin/elite_arcs"
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"violin/hp")


## No bottle: his arcs alone.
func _mode() -> int:
	return MODE_RIVETS


## The shooter's band and sight, and the hero within his arcs' reach: an arc that dies
## short of him is no phrase (the last one of the room stands and waits for him).
func _move(delta: float) -> bool:
	var may := super._move(delta)
	return may and distance_to_target() <= tune(&"violin/arc_range") - ARC_WAVE.BODY


## True while he plays a phrase (its warning and its arcs): a blow breaks it.
func is_playing() -> bool:
	return state == State.AIM or state == State.BURST


func _tick(delta: float) -> void:
	if state == State.AIM:
		_aim_clock += delta
	super._tick(delta)
	# The next stroke drawn back in the second half of the gap (the slash to its blow).
	if state == State.BURST and _shots_left > 0 and not _drawing_bow and _state_left <= tune(&"violin/arc_gap") * 0.5:
		_drawing_bow = true
		var look := _look()
		if look != null:
			look.windup(maxf(_state_left, 0.05))


func _enter(next: State) -> void:
	var was := state
	if next == State.AIM:
		_aim_clock = 0.0
	if next == State.BURST:
		phrases += 1
	super._enter(next)
	_show(state, was)


## A blow of the hero's that reached him in the phrase breaks it: to his pause.
func _on_hit_taken(hit: HitInfo) -> void:
	super._on_hit_taken(hit)
	if is_playing() and BREAKING.has(hit.kind):
		phrases_broken += 1
		_enter(State.RELOAD)


## His look for the state he is in now (BURST may have gone on to RELOAD at once).
func _show(now: State, was: State) -> void:
	var look := _look()
	if look == null:
		return
	match now:
		State.AIM:
			look.windup(tune(&"violin/aim"))
		State.BURST:
			pass  # each arc's stroke (_fire)
		State.RELOAD:
			# The phrase's last stroke plays out; a broken one ends now.
			if was != State.BURST or _shots_left > 0:
				look.stop_attack()
		_:
			look.stop_attack()


func _look() -> Tier4Look:
	return visual.get_node_or_null(^"Look") as Tier4Look if visual != null else null


## His warning: the thin red arc at his feet round his aim, growing stronger through
## the aim, strong through the phrase.
func _draw_line() -> void:
	var lines := ARC_WAVE.warn_lines(global_position, _aim_direction, tune(&"violin/arc_deg"), WARN_RADIUS)
	var alpha := Telegraph.ALPHA_STRONG
	if state == State.AIM:
		alpha = lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, clampf(_aim_clock / maxf(tune(&"violin/aim"), 0.01), 0.0, 1.0))
	telegraph.show_lines(lines[0], lines[1], WARN_WIDTH, alpha)


## One arc along his aim as it points now, and the bow's stroke.
func _fire() -> void:
	_shots_left -= 1
	arcs_sent += 1
	_drawing_bow = false
	var arc := ARC_WAVE.new()
	arc.setup(self, global_position, _aim_direction, tune(&"violin/arc_deg"), tune(&"violin/arc_speed"),
		tune(&"violin/arc_range"), tune(&"violin/arc_width"), tune(&"violin/arc_damage"), target)
	var parent := get_parent()
	if parent != null:
		parent.add_child(arc)
	var look := _look()
	if look != null:
		look.strike(tune(&"violin/arc_gap") * 0.5)
