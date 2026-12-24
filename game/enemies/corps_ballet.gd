## A corps de ballet dancer, tier 4's crowd (PalaceForce): the creep's body and lunge on its own numbers, aimed
## as «Отдел»'s (`corps/track`, `corps/lead`). After its lunge it hops back `corps/hop_m`; a punch in the windup's
## first half drops it `corps/caught`; a slowed one cannot hop; never an elite. Look: art/corps_ballet_look.gd.
class_name CorpsBallet
extends Creep

const ROLE := &"corps_ballet"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"corps/hp": 62.0,
	&"corps/speed": 7.0,
	&"corps/damage": 19.0,
	&"corps/windup": 0.42,
	&"corps/recovery": 0.2,
	&"corps/caught": 1.2,
	&"corps/hop_sec": 0.3,
	&"corps/hop_m": 2.5,
	&"corps/lead": 0.5,
	&"corps/track": 0.25,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"corps/hp": Knob.TIER_HP,
	&"corps/damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"corps/damage"]
## The creep's keys read as these (its body, its blow).
const KEY_MAP: Dictionary[StringName, StringName] = {
	&"creep/hp": &"corps/hp",
	&"creep/speed": &"corps/speed",
	&"creep/damage": &"corps/damage",
	&"creep/windup": &"corps/windup",
	&"creep/recovery": &"corps/recovery",
}

## Its own sounds of its states (its feint the creep's).
const STATE_SOUNDS_OWN: Dictionary[State, StringName] = {
	State.WINDUP: &"corps_windup", State.LUNGE: &"corps_lunge", State.FEINT: &"creep_feint",
}

## Its hops and its falls so far (the tests', the record's).
var hops: int = 0
var caught_count: int = 0
var _hop_left: float = 0.0


func _init() -> void:
	super()
	role = ROLE
	hit_sound = &"corps_hit"


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Creep.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The creep's keys as its own; the damage of its blow scaled as an enemy's own role's
## (Enemy.tune reads the role's prefix: «Злые», §8яу.39).
func tune(key: StringName) -> float:
	var own: StringName = KEY_MAP.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"corps/hp")


## Never an elite.
func make_elite() -> void:
	pass


## True while it springs back after its lunge.
func is_hopping() -> bool:
	return _hop_left > 0.0


func _tick(delta: float) -> void:
	# The windup follows the hero its first corps/track, as «Отдел»'s.
	if state == State.WINDUP and has_live_target() and windup_left() > tune(&"creep/windup") - tune(&"corps/track"):
		_aim_lunge()
	if _hop_left > 0.0:
		_hop_left -= delta
		if _hop_left <= 0.0 or state != State.RECOVERY:
			_hop_left = 0.0
			stop()
	var was := state
	super._tick(delta)
	if was == State.WINDUP and state == State.LUNGE:
		var look := visual.get_node_or_null(^"Look") as Tier3Look if visual != null else null
		if look != null:
			look.strike(tune(&"creep/lunge_duration"))


func _state_sounds() -> Dictionary[State, StringName]:
	return STATE_SOUNDS_OWN


func _enter(next: State) -> void:
	var from := state
	super._enter(next)
	_hop_left = 0.0
	if next == State.RECOVERY and from == State.LUNGE and not is_slowed():
		_hop()


## Springs back from the hero: `corps/hop_m` in `corps/hop_sec`, its pause at least that long.
func _hop() -> void:
	var away := -direction_to_target() if has_live_target() else -_attack_direction
	away.y = 0.0
	if away.length() < 0.05:
		away = -_attack_direction
	var sec := maxf(tune(&"corps/hop_sec"), 0.01)
	_hop_left = sec
	_state_left = maxf(_state_left, sec)
	move_velocity = away.normalized() * tune(&"corps/hop_m") / sec
	hops += 1


## Caught (a punch in the first half of the windup, not hard): down by him for
## `corps/caught` - no stagger, no hop; any other blow by the creep's rules.
func _on_hit_taken(hit: HitInfo) -> void:
	var caught := hit.kind == HitInfo.KIND_MELEE and state == State.WINDUP and plain_punch_cuts() and not is_poised()
	if not caught:
		super._on_hit_taken(hit)
		return
	last_hit_found_poised = false
	stun(tune(&"corps/caught"))
	_note_cut()
	caught_count += 1


## Where its windup aims the lunge: `corps/lead` of the way the hero goes till the middle of it.
func _windup_direction() -> Vector3:
	var here := Flat.of(target.global_position)
	var body := target as CharacterBody3D
	if body != null:
		var going := Vector3(body.velocity.x, 0.0, body.velocity.z)
		var ahead := maxf(windup_left(), 0.0) + tune(&"creep/lunge_duration") * 0.5
		here += going * ahead * clampf(tune(&"corps/lead"), 0.0, 1.5)
	var way := here - Flat.of(global_position)
	return way.normalized() if way.length() > 0.05 else direction_to_target()
