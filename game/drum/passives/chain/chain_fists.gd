## «Разрядник» charges the fists (rules §8яяг): for `chain_fists/sec` s after the shot each swing that hit sends a spark
## from the one struck - the nearest to the hero of those - to the nearest other within `chain_fists/radius` m of him,
## `chain_fists/damage` with the shot's scale; nobody there - `chain_fists/alone` to him himself. One a swing.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_fists/sec": 3.0,
	&"chain_fists/damage": 10.0,
	&"chain_fists/damage_l2": 13.0,
	&"chain_fists/damage_l3": 16.0,
	&"chain_fists/alone": 5.0,
	&"chain_fists/alone_l2": 7.0,
	&"chain_fists/alone_l3": 9.0,
	&"chain_fists/radius": 2.5,
}
const SOUND := &"shock_hit"
## The spark's bolt: seen this long, this high.
const SPARK_SEC := 0.2
const SPARK_Y := 1.1

## The last shot of the player's own, whose scales the spark has; the seconds the charge is on the fists yet.
var _shot: Shot
var _left: float = 0.0
## Whom the swing under way struck.
var _struck: Array[Actor] = []
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	if port.fists == null:
		return
	follow(port.fists.swing_started, _on_swing_started)
	follow(port.fists.hit_landed, _on_hit_landed)
	follow(port.fists.swing_resolved, _on_swing_resolved)


func stop() -> void:
	_left = 0.0
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_left = 0.0
	_struck.clear()
	if is_instance_valid(_look):
		_look.thin(0)


func advance(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)


func shot_started(shot: Shot) -> void:
	if not shot.repeated:
		_shot = shot
	_left = tune(&"chain_fists/sec")
	if not is_instance_valid(_look):
		_look = FISTS_LOOK.sparks(port.hero, port.stage)
	_look.show_for(_left)


func _on_swing_started() -> void:
	_struck.clear()


func _on_hit_landed(hurtbox: Hurtbox, _hit: HitInfo) -> void:
	var enemy := hurtbox.get_parent() as Actor
	if _left > 0.0 and enemy != null:
		_struck.append(enemy)


func _on_swing_resolved(_hits: int, _kills: int) -> void:
	if _struck.is_empty():
		return
	var struck := _nearest(_struck, port.hero.global_position, INF)
	_struck.clear()
	var others := port.targets()
	others.erase(struck)
	var at := struck.global_position
	var next := _nearest(others, at, tune(&"chain_fists/radius"))
	var to := next if next != null else struck
	var way := Shot.flat(to.global_position - (at if next != null else port.hero.global_position)).normalized()
	ChamberFx.discharge(port.room(), _look.hand_near(at), to.global_position, SPARK_SEC, SPARK_Y)
	Events.sfx.emit(SOUND, to.global_position)
	strike(to, tune(&"chain_fists/damage" if next != null else &"chain_fists/alone"), way, 0.0, _shot)


## The one of `among` nearest to `point`, no farther than `reach`; null - none.
static func _nearest(among: Array[Actor], point: Vector3, reach: float) -> Actor:
	var out: Actor = null
	var best := reach
	for enemy in among:
		var distance := Shot.flat(enemy.global_position - point).length()
		if distance <= best and (out == null or distance < best):
			best = distance
			out = enemy
	return out
