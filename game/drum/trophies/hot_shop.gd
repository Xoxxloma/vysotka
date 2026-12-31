## «Горячий цех» (rules §8яф.18, the Brigade's, a branch of the psychosis): every `every`-th enemy the hero kills, whatever
## he killed him with, throws a white-hot billet (HotBillet) at the nearest one there is; its blow is the psychosis of that
## moment as it is, no scale of the hero's blows on it. A phantom is no enemy, the billet's own kills are not counted. Its
## slot is full when the next kill throws. With no psychosis, or nobody within `reach` of the killed one, nothing flies
## and the count stays full: the kill after it throws.
extends TrophyEffect

const TUNING: Dictionary[StringName, float] = {
	&"trophy/hot_shop/every": 5.0,
	## All within this of its spot (m), a target within `reach` m of the killed one, a push (m/s), `flight` s on its way.
	&"trophy/hot_shop/radius": 2.0,
	&"trophy/hot_shop/reach": 8.0,
	&"trophy/hot_shop/push": 8.0,
	&"trophy/hot_shop/flight": 0.6,
}

## The kills since the last billet.
var _kills: int = 0


func _init() -> void:
	tuning = TUNING


## The blow of a billet thrown in `tree` now; 0 - none flies.
static func blow_in(tree: SceneTree) -> float:
	return PsychosisLive.shown_total_in(tree)


func counted() -> Vector2i:
	return Vector2i(_kills, _full())


func listen() -> void:
	Events.enemy_died.connect(_on_enemy_died)


func start_run() -> void:
	super()
	_kills = 0


func warm(parent: Node, at: Vector3) -> void:
	HotBillet.warm(parent, at)


## The kills that make the next one throw.
func _full() -> int:
	return maxi(roundi(tune(&"trophy/hot_shop/every")), 1) - 1


func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	if not held() or not port.by_hero(hit) or hit.maker() == id or Phantom.is_phantom(enemy):
		return
	if _kills < _full():
		_kills += 1
	elif _throw(Flat.of(enemy.global_position)):
		_kills = 0


## A billet from where the killed one fell; false - it has no blow or nobody to fly at.
func _throw(from: Vector3) -> bool:
	if not port.is_live():
		return false
	var blow := blow_in(port.stage.get_tree())
	var target := _nearest(from)
	if blow <= 0.0 or target == null:
		return false
	port.room().add_child(HotBillet.new().setup(port.hero, from, target.global_position, tune(&"trophy/hot_shop/flight"),
		tune(&"trophy/hot_shop/radius"), blow, tune(&"trophy/hot_shop/push")))
	# The throw's sound, the Brigade's billet's toss (its landing hot_bar_land).
	Events.sfx.emit(&"hot_shop_throw", from)
	Events.trophy_worked.emit(id, PROC, 1.0)
	return true


func _nearest(from: Vector3) -> Actor:
	var best := tune(&"trophy/hot_shop/reach")
	var out: Actor = null
	for enemy in port.targets():
		var far := Flat.distance(enemy.global_position, from)
		if far <= best and not Phantom.is_phantom(enemy):
			best = far
			out = enemy
	return out
