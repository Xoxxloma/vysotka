## One who burns with «Керогаз» and is sent into a wall or into another flares up (rules §8яяг): `arson_ember/damage` to him
## and to the one he met, those within `arson_ember/radius` m of him catch fire. A body flares no oftener than every
## `arson_ember/every` s, nor sooner than that after a flare has lit it: of one flight two flare, however many were met. A
## boss, whom nothing sends anywhere, flares up under the strong strike.
extends PassiveEffect

const ARSON := preload("res://drum/effects/arson.gd")
const BLAST_LOOK := preload("res://drum/passives/arson/fire_blast_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"arson_ember/damage": 20.0,
	&"arson_ember/damage_l2": 27.0,
	&"arson_ember/damage_l3": 34.0,
	&"arson_ember/radius": 1.5,
	&"arson_ember/every": 0.5,
}
const SOUND := &"barrel_blast"

## The last shot of the player's own: its scales are the blow's.
var _shot: Shot
var _clock: float = 0.0
## When each body (its instance id) may flare up again.
var _flares_at: Dictionary[int, float] = {}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WALL, _on_wall)
	# A boss's stand-in for the wall: the row says WALL alone.
	follow(port.facts.strike_landed, _on_strike)


func room_started() -> void:
	_flares_at.clear()


func advance(delta: float) -> void:
	_clock += delta


func shot_started(shot: Shot) -> void:
	if not shot.repeated:
		_shot = shot


func _on_strike(enemy: Actor, _hit: HitInfo) -> void:
	if enemy.has_trait(Traits.DAZE_PROOF):
		_flare(enemy, false)


func _on_wall(enemy: Actor, hit: HitInfo) -> void:
	_flare(enemy, hit.tag != Enemy.WALL_TAG)


## `met`: he was sent into another, the nearest by him - it flares with him.
func _flare(enemy: Actor, met: bool) -> void:
	if _shot == null or not ARSON.burns(enemy, chamber) or not _may(enemy):
		return
	var at := Shot.flat(enemy.global_position)
	var radius := _shot.lengthened(tune(&"arson_ember/radius"))
	var by_him := _by(enemy, radius)
	var flared: Array[Actor] = [enemy]
	if met and not by_him.is_empty() and _may(by_him[0]):
		flared.append(by_him[0])
	for near in by_him:
		if not ARSON.burns(near, chamber):
			_rest(near)
		ARSON.ignite(near, _shot)
	BLAST_LOOK.blast(port.room(), at, radius)
	Events.sfx.emit(SOUND, enemy.global_position)
	for body in flared:
		_rest(body)
		strike(body, tune(&"arson_ember/damage"), Vector3.ZERO, 0.0, _shot)


## The others within `radius` m of `enemy`, the nearest first.
func _by(enemy: Actor, radius: float) -> Array[Actor]:
	var at := Shot.flat(enemy.global_position)
	var gap := func(other: Actor) -> float: return Shot.flat(other.global_position).distance_to(at) - Shot.body_of(other)
	var out := port.targets().filter(func(other: Actor) -> bool: return other != enemy and gap.call(other) <= radius)
	out.sort_custom(func(a: Actor, b: Actor) -> bool: return gap.call(a) < gap.call(b))
	return out


func _may(enemy: Actor) -> bool:
	return _clock >= _flares_at.get(enemy.get_instance_id(), 0.0)


## No flare of `enemy`'s for a while.
func _rest(enemy: Actor) -> void:
	_flares_at[enemy.get_instance_id()] = _clock + tune(&"arson_ember/every")
