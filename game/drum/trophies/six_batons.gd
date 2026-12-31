## «Шесть палочек» (rules §8яф.24, the Conductor's, a branch of the chrome): each shot of the drum adds `step` to all the
## hero deals for every flashed taking in it, `most` together at most; a blow of an enemy that reached his health or his
## armour takes all of it. It is kept from room to room, a new run begins with none. The six batons behind him show how
## much of the most he has; the set strikes nothing itself: its swing with a shot is a look.
extends TrophyEffect

const LOOK := preload("res://drum/trophies/six_batons_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"trophy/batons/step": 0.02,
	&"trophy/batons/most": 0.16,
}

## What the shots have added to his damage.
var _more: float = 0.0
var _look: LOOK
## Its name among the modifiers: each hero's trophies their own.
var _source: StringName


func _init() -> void:
	tuning = TUNING
	_source = StringName("trophy_batons_%d" % get_instance_id())


func listen() -> void:
	Events.drum_fired.connect(_on_drum_fired)
	if port.hero != null and port.hero.health != null:
		port.hero.health.damaged.connect(_on_hero_damaged)


## They go through the door with him.
func leave_room() -> void:
	pass


func start_run() -> void:
	_gather(0.0)


func stop() -> void:
	_gather(0.0)


func warm(parent: Node, at: Vector3) -> void:
	LOOK.warm(parent, at)


func advance(delta: float) -> void:
	if not held():
		_gather(0.0)
		if is_instance_valid(_look):
			_look.queue_free()
		_look = null
		return
	if not is_instance_valid(_look):
		_look = LOOK.new()
		port.stage.add_child(_look)
		_look.show_lit(_lit())
	_look.follow(port.hero, delta)


func _on_drum_fired(result: ShotResult) -> void:
	if not held() or result.outcome != Drum.OUT_MODULE or port.flashed() <= 0:
		return
	_gather(minf(_more + maxf(tune(&"trophy/batons/step"), 0.0) * port.flashed(), _most()))
	if is_instance_valid(_look):
		_look.swing()
	Events.trophy_worked.emit(id, PROC, 1.0)


func _on_hero_damaged(hit: HitInfo) -> void:
	if _more <= 0.0 or not _by_enemy(hit):
		return
	var burned := _lit()
	_gather(0.0)
	if is_instance_valid(_look):
		_look.put_out(burned)
	Events.sfx.emit(&"trophy_batons_out", port.hero.global_position)


## An enemy's own blow, or a thing thrown from afar - his too when the shooter is gone by now. What has no striker (a pit,
## a machine, a pipe, a card's price) and a room's anomaly are none.
func _by_enemy(hit: HitInfo) -> bool:
	if hit.from_afar:
		return true
	return is_instance_valid(hit.source) and hit.source is Actor and hit.source != port.hero


func _gather(more: float) -> void:
	if is_equal_approx(more, _more):
		return
	_more = more
	Tuning.remove_modifiers(_source)
	if _more > 0.0:
		Tuning.add_modifier(_source, PlayerDamage.SCALE_KEY, Tuning.Op.MUL, 1.0 + _more)
	if is_instance_valid(_look):
		_look.show_lit(_lit())


func _most() -> float:
	return maxf(tune(&"trophy/batons/most"), 0.0)


## The batons that burn: his part of the most in sixths, one begun is lit.
func _lit() -> int:
	return clampi(ceili(LOOK.BATONS * _more / maxf(_most(), 0.001) - 0.001), 0, LOOK.BATONS)
