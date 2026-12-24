## «Шесть палочек» (rules §8яф.24, the Conductor's, a branch of the chrome): an overclocked shot lights `lit` of the six
## batons behind the hero, each adds `damage` to all he deals; a blow of an enemy that reached his health or his armour
## puts all of them out. They burn on from room to room, a new run begins with none. The set strikes nothing itself:
## its swing with an overclocked shot is a look.
extends TrophyEffect

const LOOK := preload("res://drum/trophies/six_batons_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"trophy/batons/lit": 3.0,
	&"trophy/batons/damage": 0.04,
}
const BATONS := 6

var _lit: int = 0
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
	_light(0)


func stop() -> void:
	_light(0)


func warm(parent: Node, at: Vector3) -> void:
	LOOK.warm(parent, at)


func advance(delta: float) -> void:
	if not held():
		_light(0)
		if is_instance_valid(_look):
			_look.queue_free()
		_look = null
		return
	if not is_instance_valid(_look):
		_look = LOOK.new()
		port.stage.add_child(_look)
		_look.show_lit(_lit)
	_look.follow(port.hero, delta)


func _on_drum_fired(result: ShotResult) -> void:
	if not held() or not result.overclocked or result.outcome != Drum.OUT_MODULE:
		return
	_light(mini(_lit + maxi(roundi(tune(&"trophy/batons/lit")), 0), BATONS))
	if is_instance_valid(_look):
		_look.swing()
	Events.trophy_worked.emit(id, PROC, 1.0)


func _on_hero_damaged(hit: HitInfo) -> void:
	if _lit <= 0 or not _by_enemy(hit):
		return
	var burned := _lit
	_light(0)
	if is_instance_valid(_look):
		_look.put_out(burned)
	Events.sfx.emit(&"trophy_batons_out", port.hero.global_position)


## An enemy's own blow, or a thing thrown from afar - his too when the shooter is gone by now. What has no striker (a pit,
## a machine, a pipe, a card's price) and a room's anomaly are none.
func _by_enemy(hit: HitInfo) -> bool:
	if hit.from_afar:
		return true
	return is_instance_valid(hit.source) and hit.source is Actor and hit.source != port.hero


func _light(count: int) -> void:
	if count == _lit:
		return
	_lit = count
	Tuning.remove_modifiers(_source)
	if _lit > 0:
		Tuning.add_modifier(_source, PlayerDamage.SCALE_KEY, Tuning.Op.MUL, 1.0 + float(_lit) * maxf(tune(&"trophy/batons/damage"), 0.0))
	if is_instance_valid(_look):
		_look.show_lit(_lit)
