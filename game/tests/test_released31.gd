## Task 31.13f (game-developer-3's find recording the Queue, tier 1, frames
## 452-523): a jumper that leapt before «СЛЕДУЮЩИЙ» landed on the hero and hit
## him while the enemies were leaving. An enemy whose target is taken from it
## mid-leap, or that the room let go (WaveDirector.release - the Queue's), lands
## on no one; a kamikaze lit as the room let it go blows on its way out harming
## no one. The controls: the same blows on a hero still fought hurt as ever.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const JUMPER_SCENE := preload("res://enemies/jumper.tscn")
const KAMIKAZE_SCENE := preload("res://enemies/kamikaze.tscn")
const SOURCE := &"test_released31"

var _player: Player
var _taken: float = 0.0
var _waves: WaveDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	if _waves != null and is_instance_valid(_waves):
		_waves.free()
	_waves = null
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	AttackTokens.clear()
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_taken = 0.0
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken += hit.amount)
	_waves = WaveDirector.new()


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(_player, null)
	enemy.position = at
	add_node(enemy)
	return enemy


## A jumper 7 m off leaps; once in the air `cut` is done to it; it lands on the
## hero standing where it aimed. The damage he took.
func _leap_then(cut: Callable) -> float:
	_begin()
	var jumper := _enemy(JUMPER_SCENE, Vector3(0.0, 0.0, -7.0)) as Jumper
	var waited := 0.0
	while not jumper.is_leaping() and waited < 3.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(jumper.is_leaping(), "control: it leaps")
	cut.call(jumper)
	waited = 0.0
	while jumper.is_leaping() and waited < 3.0:
		_player.global_position = jumper.aim_point()
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(jumper.is_stuck(), "control: landed")
	return _taken


func test_a_jumper_still_fighting_hurts_as_ever() -> bool:
	check(await _leap_then(func(_jumper: Jumper) -> void: pass) > 0.0, "control: landed on the hero, he is hurt")
	return true


func test_its_target_gone_mid_leap_it_lands_on_no_one() -> bool:
	# The Queue's «СЛЕДУЮЩИЙ»: every enemy's target taken (queue.gd _next).
	check_near(await _leap_then(func(jumper: Jumper) -> void: jumper.target = null), 0.0, "31.13f no target: no blow", 0.001)
	return true


func test_let_go_by_the_room_mid_leap_it_lands_on_no_one() -> bool:
	check_near(await _leap_then(func(jumper: Jumper) -> void: _waves.release(jumper)), 0.0, "31.13f released (its target kept): no blow", 0.001)
	return true


## A kamikaze lit 1 m from the hero; `released` - the room lets it go before its
## fuse runs out. The damage he took.
func _lit_kamikaze(released: bool) -> float:
	_begin()
	var kamikaze := _enemy(KAMIKAZE_SCENE, Vector3(1.0, 0.0, 0.0)) as Kamikaze
	await physics_frames(2)
	kamikaze.light()
	check(kamikaze.is_lit(), "control: lit")
	if released:
		_waves.release(kamikaze)
	var waited := 0.0
	while is_instance_valid(kamikaze) and waited < 4.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(not is_instance_valid(kamikaze) or kamikaze.health.is_dead(), "control: it blew")
	return _taken


func test_a_lit_kamikaze_still_fighting_hurts_as_ever() -> bool:
	check(await _lit_kamikaze(false) > 0.0, "control: its blast hurts the hero beside it")
	return true


func test_a_lit_kamikaze_let_go_blows_harming_no_one() -> bool:
	check_near(await _lit_kamikaze(true), 0.0, "31.13f released: its blast hurts no one", 0.001)
	return true


func test_the_mark() -> bool:
	_begin()
	var jumper := _enemy(JUMPER_SCENE, Vector3(0.0, 0.0, -7.0))
	check(not WaveDirector.is_released(jumper), "a room's enemy: not let go")
	_waves.release(jumper)
	check(WaveDirector.is_released(jumper), "released: marked")
	check(not WaveDirector.is_released(null), "none: not")
	return true
