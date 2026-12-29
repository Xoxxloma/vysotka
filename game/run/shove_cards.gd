## The heavyweight's cards about what the hero sends flying (rules §8б.11, §8яя.4): «Чапаев» - a body in flight knocks
## down the ones it passes near, «Утилизатор» - one that died in the room's danger or of a slam heals him, «Пятилетка» -
## one that hit a wall or another cuts the drum's recharge. The run says whether it holds each (RunState.has_card);
## Upgrades.apply lays their numbers by level (run/cards/heavy.gd). Game time only. No class_name: Stage makes it.
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"aug/chapaev/min_speed": 6.0,
	&"aug/chapaev/damage": 40.0,
	## It knocks down those whose body is this near its own, m.
	&"aug/chapaev/reach": 1.0,
	&"aug/chapaev/push": 8.0,
	&"aug/chapaev/down": 1.0,
	&"aug/utilizer/heal": 5.0,
	## Such a kill also gives this scrap (level 3; RunDirector's fight part pays it: the run's scrap is the director's).
	&"aug/utilizer/scrap": 0.0,
	## One dead of a wall's blow or of another body's heals this ...
	&"aug/utilizer/slam_heal": 1.0,
	## ... and such deaths no more than this a room.
	&"aug/utilizer/slam_most": 4.0,
	## A slam's seconds off the drum's recharge ...
	&"aug/five_year/cut": 0.5,
	## ... and the most of them one deed of the hero's gives.
	&"aug/five_year/most": 1.5,
}
const CHAPAEV := &"chapaev"
const UTILIZER := &"utilizer"
const FIVE_YEAR := &"five_year"
const FLIGHT := preload("res://enemies/enemy_flight.gd")
## The blows a flight ends in: the wall's, another body's, «Чапаев»'s of a near one.
const SLAM_TAGS: Array[StringName] = [FLIGHT.WALL_TAG, FLIGHT.BUMP_TAG, FLIGHT.BUMPED_TAG, CHAPAEV]

var _controller: DrumController
var _player: Hero
## () -> RunState: the run whose cards these are.
var _run_of: Callable
## «Пятилетка»: the seconds this deed of the hero's may still cut.
var _five_year_left: float = 0.0
## «Утилизатор»: what the deaths of slams have healed in this room.
var _slams_healed: float = 0.0
## «Чапаев»: instance id of an enemy in flight -> the ids it has knocked down.
var _flights: Dictionary[int, Dictionary] = {}
## «Чапаев»: the ids it has hurt in this deed of the hero's.
var _hurt: Dictionary[int, bool] = {}
## «Чапаев»: the id of one that flies of its blow -> the id of the one the hero sent that began it: never hurt by it back.
var _sent: Dictionary[int, int] = {}
## The room's enemies, kept for the tick's reads (§11.2).
var _enemies: GroupList


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func setup(player: Hero, controller: DrumController, run_of: Callable) -> void:
	_player = player
	_controller = controller
	_run_of = run_of


func _ready() -> void:
	for key: StringName in TUNING:
		tuned(key)
	_enemies = GroupList.new(get_tree(), Groups.ENEMIES)
	Events.enemy_died.connect(_on_enemy_died)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.tier_room_started.connect(_on_room_started)
	Events.player_dashed.connect(_new_deed)
	Events.player_swung.connect(_new_deed)
	Events.strike_struck.connect(_new_deed)
	Events.drum_fired.connect(_new_deed.unbind(1))


func _physics_process(_delta: float) -> void:
	_fly()


func _holds(card: StringName) -> bool:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	return run != null and run.has_card(card)


## «Чапаев»: each enemy the hero sent flying fast knocks down the ones it passes near, as a thrown
## one does (§2.10); the brute is hurt, not knocked down.
func _fly() -> void:
	if not _holds(CHAPAEV) or not is_instance_valid(_player):
		_flights.clear()
		return
	var min_speed := tuned(&"aug/chapaev/min_speed")
	for node in _enemies.nodes():
		var flyer := node as Enemy
		if flyer == null:
			continue
		var speed := flyer.knockback_velocity().length()
		if flyer.health == null or flyer.health.is_dead() or speed < min_speed or flyer.pushed_by() != _player:
			_flights.erase(flyer.get_instance_id())
			continue
		_knock_down(flyer)


## Those within aug/chapaev/reach of `flyer` now, each once a flight - hurt once a deed of the hero's, pushed on by the
## others of it: its push makes a flyer of the struck one, and in a crowd all would hurt all.
func _knock_down(flyer: Enemy) -> void:
	var reach := maxf(tuned(&"aug/chapaev/reach"), 0.0)
	var struck: Dictionary = _flights.get_or_add(flyer.get_instance_id(), {})
	var direction := flyer.knockback_velocity().normalized()
	var sender: int = _sent.get(flyer.get_instance_id(), flyer.get_instance_id())
	for node in _enemies.nodes():
		var other := node as Enemy
		if other == null or other == flyer or struck.has(other.get_instance_id()) or other.health == null or other.health.is_dead():
			continue
		var gap := Vector2(other.global_position.x - flyer.global_position.x, other.global_position.z - flyer.global_position.z).length()
		if gap > flyer.body_radius + other.body_radius + reach:
			continue
		struck[other.get_instance_id()] = true
		if other.knockback_velocity().length() < tuned(&"aug/chapaev/min_speed"):
			_sent[other.get_instance_id()] = sender
		var hit := PlayerDamage.hit(tuned(&"aug/chapaev/damage"), HitInfo.KIND_THROW, _player, direction, tuned(&"aug/chapaev/push"), CHAPAEV)
		if _hurt.has(other.get_instance_id()) or other.get_instance_id() == sender:
			other.apply_knockback(direction * hit.knockback, _player, hit.kind)
		else:
			if other.hurtbox.take_hit(hit):
				_hurt[other.get_instance_id()] = true
			Events.sfx.emit(&"chapaev_hit", other.global_position)
		if not other.stops_thrown() and not other.health.is_dead():
			other.stun(tuned(&"aug/chapaev/down"))


## «Утилизатор»: an enemy the hero sent flying is dead, taken by the room's danger or by a slam (these heal so much a room
## at most: what they gave him back is counted, not what a whole hero did not take).
func _on_enemy_died(_enemy: Actor, hit: HitInfo) -> void:
	if not _holds(UTILIZER) or not is_instance_valid(_player):
		return
	if utilizer_kill(hit, _player):
		_heal(tuned(&"aug/utilizer/heal"))
	elif slam_kill(hit, _player):
		_slams_healed += _heal(minf(tuned(&"aug/utilizer/slam_heal"), tuned(&"aug/utilizer/slam_most") - _slams_healed))


## The hero healed by `amount`; what it gave him back.
func _heal(amount: float) -> float:
	var health := _player.get_node_or_null(^"Health") as Health
	if health == null or amount <= 0.0:
		return 0.0
	var before := health.hp
	health.heal(amount)
	if health.hp > before:
		Events.sfx.emit(&"hero_heal", Vector3.INF)
	return health.hp - before


func _on_room_started(_info: RoomInfo) -> void:
	_slams_healed = 0.0


## «Утилизатор»'s kill (§8б.11): the room's danger - a shaft, a pit, a hazard - took
## an enemy `hero` sent there by his blow, throw or a drum's shot.
static func utilizer_kill(hit: HitInfo, hero: Hero) -> bool:
	if hit == null or hero == null or hit.source != hero:
		return false
	if hit.tag != HitInfo.TAG_SHAFT and not EnvTarget.is_env_tag(hit.tag):
		return false
	return [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind)


## An enemy dead of a slam (SLAM_TAGS) `hero`'s push ended in: the one that flew or the one it flew into.
static func slam_kill(hit: HitInfo, hero: Hero) -> bool:
	return hit != null and hero != null and hit.source == hero and SLAM_TAGS.has(hit.tag)


## A deed of the hero's begins: «Пятилетка»'s seconds and «Чапаев»'s blows anew.
func _new_deed() -> void:
	_hurt.clear()
	_sent.clear()
	_five_year_left = maxf(tuned(&"aug/five_year/most"), 0.0)


## «Пятилетка»: an enemy he sent into a wall or another enemy - the drum's recharge cut,
## within this deed's seconds.
func _on_wall_slammed(_enemy: Actor, hit: HitInfo) -> void:
	if not _holds(FIVE_YEAR) or hit == null or hit.source != _player or _player == null or not is_instance_valid(_controller):
		return
	var seconds := minf(tuned(&"aug/five_year/cut"), _five_year_left)
	if seconds <= 0.0:
		return
	var cut := _controller.cut_cooldown(seconds)
	_five_year_left = maxf(_five_year_left - cut, 0.0)
	if cut > 0.0:
		Events.sfx.emit(&"five_year_stack", Vector3.INF)
