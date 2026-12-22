## An enemy's slow (in the hero's time, scaling walk, windup and blow; WorldTime.set_own) and its count of
## dazes; bosses, the mini-boss and elites resist the slow. No class_name: preload("res://enemies/enemy_daze.gd").
extends RefCounted

## The roles no slow takes, besides the bosses' bodies (Enemy.is_boss_body; by role here too:
## the Trio, the Brigade's workers, the Host, the core) - the Kadrovik at his desk, the chief.
const PROOF_ROLES: Array[StringName] = [&"boss", &"brigade_worker", &"host", &"house_core", &"kadr", &"chief"]
## The least share of its speed a slow leaves (its time never stands).
const SLOW_LEAST := 0.05

var e: Enemy
var count: int = 0
var _left: float = 0.0
var _share: float = 1.0


func _init(host: Enemy) -> void:
	e = host


## For `seconds` at `scale` of its speed (none on one that resists()).
func slow(seconds: float, scale: float) -> void:
	if seconds <= 0.0 or e.health == null or e.health.is_dead() or resists():
		return
	note()
	var share := clampf(scale, SLOW_LEAST, 1.0)
	_share = share if _left <= 0.0 else minf(_share, share)
	_left = maxf(_left, seconds)
	WorldTime.set_own(e, _share)


## A stun or a slow begins: a new stretch when it was neither.
func note() -> void:
	if not e.is_stunned() and not slowed():
		count += 1


func slowed() -> bool:
	return _left > 0.0


## The share of its speed the slow leaves it now (1: none).
func own() -> float:
	return _share if _left > 0.0 else 1.0


func resists() -> bool:
	return e.is_elite or PROOF_ROLES.has(e.role) or e.is_boss_body()


## Its tick (`step` the enemy's, WorldTime.delta): the slow runs in the hero's time.
func tick(step: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - step / maxf(WorldTime.of(e), 0.0001), 0.0)
	if _left <= 0.0:
		clear()


func clear() -> void:
	_left = 0.0
	_share = 1.0
	WorldTime.set_own(e, 1.0)
