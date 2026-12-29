## The fire of «Керогаз» goes over (rules §8яяг): from one who dies burning it leaps to the `arson_spread/most`
## nearest who do not burn within `arson_spread/reach` m of him, no wall between; too few of them there - to the nearest
## who burn in their place: `arson_spread/damage` to each, once, by the strength of the shot whose fire he burnt with, no
## crit, and the fire itself. Whom such a leap alone lit hands nothing on, and neither does one its blow killed
## (PassiveEffect.hear): a crowd does not burn down by itself.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const LOOK := preload("res://drum/passives/arson/fire_blast_look.gd")
const NEAR := preload("res://drum/near.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_spread/damage": 5.0,
	&"arson_spread/damage_l2": 7.0,
	&"arson_spread/damage_l3": 10.0,
	&"arson_spread/reach": 4.0,
	&"arson_spread/most": 2.0,
}
## The chamber's own, its quietest: such deaths come one after another.
const SOUND := &"arson_fire"
const LEAP_SEC := 0.18


## One who died burning: where, and the shot whose fire was on him.
class Burnt:
	extends RefCounted

	var at: Vector3 = Vector3.ZERO
	var fire: Shot


## The dead (their instance ids) whose fire leaps the next step, the blow that killed them all dealt.
var _due: Dictionary[int, Burnt] = {}
## The fires that came by leaps in this room, a shot of its own for each of the dead: whom one of them lit last it is seen by.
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
	var heirs := _heirs(burnt)
	if heirs.is_empty():
		return
	var leap := port.shot_of(chamber)
	leap.scale = burnt.fire.scale
	leap.damage = burnt.fire.damage
	_leaps.append(leap)
	Events.sfx.emit(SOUND, heirs[0].global_position)
	for heir in heirs:
		var to := Shot.flat(heir.global_position)
		LOOK.leap(port.room(), burnt.at, to, LEAP_SEC)
		strike(heir, tune(&"arson_spread/damage"), (to - burnt.at).normalized(), 0.0, leap)
		# One who burns already by another fire keeps it, its time anew: he hands it on as before.
		var own := ARSON.fire_on(heir, chamber)
		ARSON.ignite(heir, leap if own == null or _leaps.has(own) else own)


## Whom the fire of `burnt` leaps to: those who do not burn first, the nearest first; [] - nobody near.
func _heirs(burnt: Burnt) -> Array[Actor]:
	var reach := burnt.fire.lengthened(tune(&"arson_spread/reach"))
	var most := roundi(tune(&"arson_spread/most"))
	var open := port.targets().filter(func(enemy: Actor) -> bool: return NEAR.open(burnt.at, enemy))
	var unlit := open.filter(func(enemy: Actor) -> bool: return not ARSON.burns(enemy, chamber))
	var heirs := NEAR.several(unlit, burnt.at, reach, most)
	var lit := open.filter(func(enemy: Actor) -> bool: return not unlit.has(enemy))
	heirs.append_array(NEAR.several(lit, burnt.at, reach, most - heirs.size()))
	return heirs
