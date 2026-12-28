## The heavyweight's cards about what the hero sends flying (rules §8б.11, §8яя.4): «Чапаев» - a body in flight knocks
## down the ones it touches, «Утилизатор» - one that died in the room's danger heals him, «Пятилетка» - one that hit a
## wall or another cuts the drum's recharge. The run says whether it holds each (RunState.has_card); Upgrades.apply lays
## their numbers by level (run/cards/heavy.gd). Game time only. No class_name: Stage makes it.
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"aug/chapaev/min_speed": 6.0,
	&"aug/chapaev/damage": 20.0,
	&"aug/chapaev/push": 8.0,
	&"aug/chapaev/down": 1.0,
	&"aug/utilizer/heal": 5.0,
	## Such a kill also gives this scrap (level 3; RunDirector's fight part pays it: the run's scrap is the director's).
	&"aug/utilizer/scrap": 0.0,
	## A slam's seconds off the drum's recharge ...
	&"aug/five_year/cut": 0.5,
	## ... and the most of them one deed of the hero's gives.
	&"aug/five_year/most": 1.5,
}
const CHAPAEV := &"chapaev"
const UTILIZER := &"utilizer"
const FIVE_YEAR := &"five_year"

var _controller: DrumController
var _player: Hero
## () -> RunState: the run whose cards these are.
var _run_of: Callable
## «Пятилетка»: the seconds this deed of the hero's may still cut.
var _five_year_left: float = 0.0
## «Чапаев»: instance id of an enemy in flight -> the ids it has knocked down.
var _flights: Dictionary[int, Dictionary] = {}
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
	Events.player_dashed.connect(_new_deed)
	Events.player_swung.connect(_new_deed)
	Events.strike_struck.connect(_new_deed)
	Events.drum_fired.connect(_new_deed.unbind(1))


func _physics_process(_delta: float) -> void:
	_fly()


func _holds(card: StringName) -> bool:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	return run != null and run.has_card(card)


## «Чапаев»: each enemy the hero sent flying fast knocks down the ones it touches, as a thrown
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


## Those `flyer` touches now, each once a flight.
func _knock_down(flyer: Enemy) -> void:
	var struck: Dictionary = _flights.get_or_add(flyer.get_instance_id(), {})
	var direction := flyer.knockback_velocity().normalized()
	for node in _enemies.nodes():
		var other := node as Enemy
		if other == null or other == flyer or struck.has(other.get_instance_id()) or other.health == null or other.health.is_dead():
			continue
		var gap := Vector2(other.global_position.x - flyer.global_position.x, other.global_position.z - flyer.global_position.z).length()
		if gap > flyer.body_radius + other.body_radius + Enemy.THROW_HIT_MARGIN:
			continue
		struck[other.get_instance_id()] = true
		other.hurtbox.take_hit(PlayerDamage.hit(tuned(&"aug/chapaev/damage"), HitInfo.KIND_THROW, _player, direction, tuned(&"aug/chapaev/push"), CHAPAEV))
		Events.sfx.emit(&"chapaev_hit", other.global_position)
		if not other.stops_thrown() and not other.health.is_dead():
			other.stun(tuned(&"aug/chapaev/down"))


## «Утилизатор»: the room's danger took an enemy the hero sent there.
func _on_enemy_died(_enemy: Actor, hit: HitInfo) -> void:
	if not _holds(UTILIZER) or not is_instance_valid(_player) or not utilizer_kill(hit, _player):
		return
	var health := _player.get_node_or_null(^"Health") as Health
	if health != null:
		health.heal(tuned(&"aug/utilizer/heal"))
		Events.sfx.emit(&"hero_heal", Vector3.INF)


## «Утилизатор»'s kill (§8б.11): the room's danger - a shaft, a pit, a hazard - took
## an enemy `hero` sent there by his blow, throw or a drum's shot.
static func utilizer_kill(hit: HitInfo, hero: Hero) -> bool:
	if hit == null or hero == null or hit.source != hero:
		return false
	if hit.tag != HitInfo.TAG_SHAFT and not EnvTarget.is_env_tag(hit.tag):
		return false
	return [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind)


## «Пятилетка»: a deed of the hero's begins - its seconds anew.
func _new_deed() -> void:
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
