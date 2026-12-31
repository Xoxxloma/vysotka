## The violinist, tier 4's shooter (the typist's place): the shooter's ways on violin/* keys, hiding behind the
## hall's columns in his pause. A phrase: a red arc warning `violin/aim`, then `violin/arcs` ArcWaves that hurt the
## hero alone; a hero's blow in it breaks the rest, as the welder's beam. Look: art/violinist_look.gd.
class_name Violinist
extends Shooter

const ROLE := &"violinist"
const ARC_WAVE := preload("res://enemies/arc_wave.gd")
const TUNING_OWN: Dictionary[StringName, float] = {
	&"violin/hp": 40.0,
	&"violin/speed": 4.5,
	&"violin/keep_min": 5.0,
	&"violin/keep_max": 7.0,
	&"violin/flee": 4.0,
	&"violin/first": 2.0,
	&"violin/aim": 0.6,
	&"violin/turn": 40.0,
	&"violin/arcs": 3.0,
	&"violin/arc_gap": 0.4,
	&"violin/reload": 3.0,
	&"violin/arc_damage": 11.0,
	&"violin/arc_width": 0.8,
	&"violin/arc_deg": 70.0,
	&"violin/arc_speed": 9.0,
	&"violin/arc_range": 8.0,
	&"violin/elite_arcs": 5.0,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"violin/hp": Knob.TIER_HP,
	&"violin/arc_damage": Knob.TIER_DAMAGE,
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

## His own sounds of his states; each arc's stroke is _fire()'s.
const STATE_SOUNDS_OWN: Dictionary[State, StringName] = {State.AIM: &"violin_aim"}

## Phrases begun, arcs sent, phrases broken (tests, the record).
var phrases: int = 0
var arcs_sent: int = 0
var phrases_broken: int = 0
## The stroke of the next arc began (the slash's windup up to its blow).
var _drawing_bow: bool = false
var _aim_clock: float = 0.0


func _init() -> void:
	super()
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
## short of him is no phrase. The last one of the room keeps no band (the shooter stands
## where he is): out of his arcs' reach he walks in, or he would stand there silent.
func _move(delta: float) -> bool:
	var reaches := distance_to_target() <= tune(&"violin/arc_range") - ARC_WAVE.BODY
	if not reaches and is_last_in_room():
		_walk(Flat.of(target.global_position), delta)
		return false
	return super._move(delta) and reaches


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


func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS_OWN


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
		Events.sfx.emit(&"violin_break", global_position)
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
	Events.sfx.emit(&"violin_stroke", global_position)
	var arc := ARC_WAVE.new()
	arc.setup(self, global_position, _aim_direction, tune(&"violin/arc_deg"), tune(&"violin/arc_speed"),
		tune(&"violin/arc_range"), tune(&"violin/arc_width"), tune(&"violin/arc_damage"), target)
	var parent := get_parent()
	if parent != null:
		parent.add_child(arc)
	var look := _look()
	if look != null:
		look.strike(tune(&"violin/arc_gap") * 0.5)
