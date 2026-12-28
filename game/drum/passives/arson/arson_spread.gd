## The fire of «Керогаз» goes over (rules §8яяг): from one who dies burning it leaps to the nearest alive within
## `arson_spread/reach` m of him, no wall between, of two as near - to the one who does not burn: `arson_spread/damage` by
## the strength of the shot whose fire he burnt with, no crit, and the fire itself. Whom such a leap alone lit hands
## nothing on, and neither does one its blow killed (PassiveEffect.hear): a crowd does not burn down by itself.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const LOOK := preload("res://drum/passives/arson/fire_blast_look.gd")
const NEAR := preload("res://drum/near.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_spread/damage": 6.0,
	&"arson_spread/damage_l2": 9.0,
	&"arson_spread/damage_l3": 12.0,
	&"arson_spread/reach": 4.0,
}
## The chamber's own, its quietest: such deaths come one after another.
const SOUND := &"arson_fire"
const LEAP_SEC := 0.18
## Two whose distances differ by no more are as near, m.
const AS_NEAR := 0.1


## One who died burning: where, and the shot whose fire was on him.
class Burnt:
	extends RefCounted

	var at: Vector3 = Vector3.ZERO
	var fire: Shot


## The dead (their instance ids) whose fire leaps the next step, the blow that killed them all dealt.
var _due: Dictionary[int, Burnt] = {}
## The fires that came by a leap in this room, a shot of its own each: whom one of them lit last it is seen by.
var _leaps: Array[Shot] = []


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill)


func room_started() -> void:
	_due.clear()
	_leaps.clear()


func advance(_delta: float) -> void:
	var dead := _due.values()
	_due.clear()
	for burnt: Burnt in dead:
		_leap(burnt)


func _on_kill(enemy: Actor, _hit: HitInfo) -> void:
	var fire := ARSON.fire_on(enemy, chamber)
	if fire != null and not _leaps.has(fire):
		_burn_out(enemy, fire)


## The chamber's own blow: dead of the pool's first bite or of the canister, no fire has had time to cling to him.
func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if killed:
		_burn_out(enemy, shot)


func _burn_out(enemy: Actor, fire: Shot) -> void:
	if _due.has(enemy.get_instance_id()):
		return
	var burnt := Burnt.new()
	burnt.at = Shot.flat(enemy.global_position)
	burnt.fire = fire
	_due[enemy.get_instance_id()] = burnt


func _leap(burnt: Burnt) -> void:
	var heir := _heir(burnt)
	if heir == null:
		return
	var leap := port.shot_of(chamber)
	leap.scale = burnt.fire.scale
	leap.damage = burnt.fire.damage
	var to := Shot.flat(heir.global_position)
	LOOK.leap(port.room(), burnt.at, to, LEAP_SEC)
	Events.sfx.emit(SOUND, heir.global_position)
	strike(heir, tune(&"arson_spread/damage"), (to - burnt.at).normalized(), 0.0, leap)
	# One who burns already by another fire keeps it, its time anew: he hands it on as before.
	var own := ARSON.fire_on(heir, chamber)
	if own == null or _leaps.has(own):
		_leaps.append(leap)
		own = leap
	ARSON.ignite(heir, own)


## Whom the fire of `burnt` leaps to; null - nobody near.
func _heir(burnt: Burnt) -> Actor:
	var reach := burnt.fire.lengthened(tune(&"arson_spread/reach"))
	var open := port.targets().filter(func(enemy: Actor) -> bool: return NEAR.open(burnt.at, enemy))
	var nearest := NEAR.nearest(open, burnt.at, reach)
	if nearest == null or not ARSON.burns(nearest, chamber):
		return nearest
	var unlit := open.filter(func(enemy: Actor) -> bool: return not ARSON.burns(enemy, chamber))
	var gap := Flat.distance(nearest.global_position, burnt.at)
	var other := NEAR.nearest(unlit, burnt.at, minf(gap + AS_NEAR, reach))
	return other if other != null else nearest
