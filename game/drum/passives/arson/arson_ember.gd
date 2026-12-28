## One who burns with «Керогаз» and is sent into a wall or into another flares up (rules §8яяг): `arson_ember/damage` to him
## and to the one he met, those within `arson_ember/radius` m of him catch fire. A body flares no oftener than every
## `arson_ember/every` s. A boss, whom nothing sends anywhere, flares up under the strong strike.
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
	var other: Actor = null
	var best := INF
	for near in port.targets():
		var gap := Shot.flat(near.global_position).distance_to(at) - Shot.body_of(near)
		if near == enemy or gap > radius:
			continue
		ARSON.ignite(near, _shot)
		if gap < best:
			best = gap
			other = near
	BLAST_LOOK.blast(port.room(), at, radius)
	Events.sfx.emit(SOUND, enemy.global_position)
	_burst(enemy)
	if met and other != null and _may(other):
		_burst(other)


func _may(enemy: Actor) -> bool:
	return _clock >= _flares_at.get(enemy.get_instance_id(), 0.0)


func _burst(enemy: Actor) -> void:
	_flares_at[enemy.get_instance_id()] = _clock + tune(&"arson_ember/every")
	strike(enemy, tune(&"arson_ember/damage"), Vector3.ZERO, 0.0, _shot)
