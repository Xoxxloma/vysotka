## Rules §8б.11, §8яя.4: the heavyweight's cards about what the hero sends flying - «Чапаев», «Утилизатор», «Пятилетка» -
## by their levels. They are the run's cards: they work with none of them in the drum.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const ShoveCards := preload("res://run/shove_cards.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_shove_cards"

var _player: Player
var _controller: DrumController
## What the drum and the cards' systems hang on; the enemies put out.
var _holder: Node
var _enemies: Array[Enemy] = []
var _run := RunState.new()
## «Чапаев»'s blows: an enemy -> the damage it took of them.
var _knocked: Dictionary[Node3D, float] = {}
## The slams of the bodies in flight, by their tags.
var _slammed_by: Array[StringName] = []
## The kinds of those slams: whose push the run's record says they were.
var _slam_kinds: Array[StringName] = []
var _heal_sounds: int = 0


func cleanup() -> void:
	super()
	_enemies.clear()
	_slammed_by.clear()
	_slam_kinds.clear()
	_heal_sounds = 0
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	if Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_heal_sounds += int(id == &"hero_heal")


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit.tag == Enemy.FLIGHT.BUMP_TAG or hit.tag == Enemy.FLIGHT.BUMPED_TAG:
		_slammed_by.append(hit.tag)
		_slam_kinds.append(hit.kind)
	if hit.tag == ShoveCards.CHAPAEV:
		_knocked[enemy] = _knock(enemy) + hit.amount


## What `enemy` took of «Чапаев»'s blows.
func _knock(enemy: Node3D) -> float:
	return _knocked.get(enemy, 0.0)


## The hero at the origin aiming at -Z, the wave alone in the rewards' drum, the run holding `taken` (id -> level).
func _stage(taken: Dictionary) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_holder = Node.new()
	add_node(_holder)
	_run = RunState.new()
	_controller = Stage.add_drum(_holder, _player, func() -> RunState: return _run).drum
	LoopDrum.start(_controller, 5, [&"wave"])
	_knocked.clear()
	Events.enemy_hit.connect(_on_enemy_hit)
	_take(taken)


func _take(taken: Dictionary) -> void:
	_run.upgrades.assign(taken)
	Upgrades.apply(taken)


func _enemy(at: Vector3, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	_enemies.append(enemy)
	return enemy


func _push(enemy: Enemy, direction: Vector3, by: Node = _player, speed: float = 12.0) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, by, direction, speed))


## The stage of one case of a test's row gone, for the next one's.
func _unstage() -> void:
	Events.enemy_hit.disconnect(_on_enemy_hit)
	for node: Variant in [_player, _holder] + _enemies:  # The dead may be gone already.
		if is_instance_valid(node):
			(node as Node).queue_free()
	_enemies.clear()
	await physics_frames(2)
	_slammed_by.clear()
	_slam_kinds.clear()


func test_chapaev_a_flung_enemy_knocks_down_whom_it_hits_once() -> bool:
	_stage({ShoveCards.CHAPAEV: 1})
	check_eq(_controller.drum.module_ids(), [&"wave"] as Array[StringName], "control: nothing of it in the drum")
	var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
	var victim := _enemy(Vector3(4.2, 0.0, 0.0))
	var brute := _enemy(Vector3(3.0, 0.0, 2.6), BRUTE_SCENE)
	await physics_frames(2)
	_push(flyer, Vector3.RIGHT)
	await physics_frames(30)
	check_near(_knock(victim), 40.0, "level 1: 40 to the one it ran into, once", 0.5)
	check(victim.is_stunned() or victim.knockback_velocity().length() > 0.0, "knocked down and pushed")
	var calm := _enemy(Vector3(-3.0, 0.0, 0.0))
	var beside := _enemy(Vector3(-4.2, 0.0, 0.0))
	await physics_frames(2)
	_push(calm, Vector3.LEFT, brute)
	await physics_frames(30)
	check(not _knocked.has(beside), "not the hero's push: nothing")
	var second := _enemy(Vector3(3.0, 0.0, 4.0))
	await physics_frames(2)
	_push(second, Vector3.FORWARD)
	await physics_frames(30)
	check(_knock(brute) > 0.0, "the brute is hurt")
	return true


## 40 / 60 / 80 to each whose body is within 1 m of the flying one's, touched or passed by;
## to one farther - nothing.
func test_chapaev_strikes_those_within_a_metre_of_the_flight() -> bool:
	for level: int in [1, 2, 3]:
		_stage({ShoveCards.CHAPAEV: level})
		var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
		var apart := flyer.body_radius * 2.0
		var passed := _enemy(Vector3(3.5, 0.0, apart + 0.8))
		var farther := _enemy(Vector3(3.5, 0.0, -apart - 1.3))
		await physics_frames(2)
		_push(flyer, Vector3.RIGHT)
		await physics_frames(30)
		check_near(_knock(passed), 20.0 + 20.0 * level, "level %d: 0.8 m off its way" % level, 0.5)
		check_eq(_knock(farther), 0.0, "level %d: 1.3 m off it - nothing" % level)
		await _unstage()
	return true


## A crowd of five, 1.2 m apart, the first of them sent alone or all at once.
func _crowd(level: int, all: bool) -> Array[Enemy]:
	_stage({ShoveCards.CHAPAEV: level})
	var crowd: Array[Enemy] = []
	for at: Vector3 in [Vector3(3.0, 0.0, 0.0), Vector3(4.2, 0.0, 0.0), Vector3(3.0, 0.0, 1.2), Vector3(3.0, 0.0, -1.2), Vector3(4.2, 0.0, 1.2)]:
		crowd.append(_enemy(at))
	await physics_frames(2)
	for i in (crowd.size() if all else 1):
		_push(crowd[i], Vector3.RIGHT)
	await physics_frames(30)
	return crowd


## In a tight crowd each takes one blow a deed of the hero's; the one he sent, none of those it sends.
func test_chapaev_hurts_each_once_a_deed() -> bool:
	for level: int in [1, 3]:
		var blow := 20.0 + 20.0 * level
		for all: bool in [false, true]:
			var crowd := await _crowd(level, all)
			for i in crowd.size():
				var due := blow if all or i > 0 else 0.0
				check_near(_knock(crowd[i]), due, "level %d, %s sent, body %d" % [level, "all" if all else "one", i], 0.5)
			await _unstage()
	return true


## Two sent side by side, the first past a brute, which no blow of the card sends flying: the brute spares it none of the
## second's.
func test_chapaev_a_brute_by_the_way_spares_no_one() -> bool:
	_stage({ShoveCards.CHAPAEV: 1})
	var brute := _enemy(Vector3(3.0, 0.0, -1.6), BRUTE_SCENE)
	var first := _enemy(Vector3(3.0, 0.0, 0.0))
	var second := _enemy(Vector3(3.0, 0.0, 1.2))
	await physics_frames(2)
	for enemy: Enemy in [first, second]:
		_push(enemy, Vector3.RIGHT)
	await physics_frames(30)
	check_near(_knock(brute), 40.0, "the brute", 0.5)
	check_near(_knock(first), 40.0, "the one by the brute", 0.5)
	check_near(_knock(second), 40.0, "the other", 0.5)
	return true


## The next deed of his strikes them again.
func test_chapaev_strikes_anew_with_the_next_deed() -> bool:
	var crowd := await _crowd(1, true)
	await physics_frames(60)
	check_near(_knock(crowd[1]), 40.0, "control: the first deed's", 0.5)
	Events.player_swung.emit()
	for enemy in crowd:
		_push(enemy, Vector3.RIGHT)
	await physics_frames(30)
	check_near(_knock(crowd[1]), 80.0, "a new swing: one more", 0.5)
	return true


## Those it spares the blow are pushed on as ever; the slams of these pushes stay a thrown body's, not the drum's.
func test_chapaev_spares_the_blow_not_the_push() -> bool:
	var crowd := await _crowd(1, false)
	check(_slammed_by.size() >= 2, "control: bodies slammed")
	check(not _slam_kinds.has(HitInfo.KIND_DRUM), "none of them the drum's: %s" % [_slam_kinds])
	check(crowd[0].is_stunned(), "the one he sent is down among them")
	return true


## The card's blow and push, given before the bodies touch, leave the two their slam into each other.
func test_chapaev_leaves_the_slam_of_the_two() -> bool:
	for level: int in [1, 2, 3]:
		for speed: float in [12.0, 17.0]:
			_stage({ShoveCards.CHAPAEV: level})
			var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
			var victim := _enemy(Vector3(5.0, 0.0, 0.0))
			await physics_frames(2)
			_push(flyer, Vector3.RIGHT, _player, speed)
			await physics_frames(40)
			check(_slammed_by.has(Enemy.FLIGHT.BUMP_TAG), "level %d at %.0f m/s: the flying one's slam" % [level, speed])
			check(_slammed_by.has(Enemy.FLIGHT.BUMPED_TAG), "level %d at %.0f m/s: the struck one's" % [level, speed])
			check(_knock(victim) > 0.0, "control: «Чапаев» struck")
			await _unstage()
	return true


func test_without_the_card_a_flung_enemy_knocks_nobody() -> bool:
	_stage({})
	var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
	_enemy(Vector3(4.2, 0.0, 0.0))
	await physics_frames(2)
	_push(flyer, Vector3.RIGHT)
	await physics_frames(30)
	check(_knocked.is_empty(), "no card: no blow of its kind")
	return true


func test_utilizer_heals_for_a_kill_by_the_danger_the_hero_sent_to() -> bool:
	_stage({ShoveCards.UTILIZER: 1})
	var health := _player.health
	health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	await seconds(0.7)
	check(health.hp < health.max_hp, "control: he was hurt")
	var creep := _enemy(Vector3(3.0, 0.0, 0.0))
	for tag: StringName in [HitInfo.TAG_SHAFT, EnvTarget.TAGS[RoomLayout.HAZARD_PIPE], EnvTarget.TAGS[RoomLayout.HAZARD_EDGE], EnvTarget.TAGS[RoomLayout.HAZARD_HATCH]]:
		var before := health.hp
		Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_THROW, _player, Vector3.ZERO, 0.0, tag))
		check_near(health.hp - before, 5.0, "level 1, the danger `%s`: +5" % tag)
	var after := health.hp
	Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, HitInfo.TAG_SHAFT))
	Events.enemy_died.emit(creep, HitInfo.make(10.0, HitInfo.KIND_MELEE, creep, AHEAD, 0.0, HitInfo.TAG_SHAFT))
	check_near(health.hp, after, "a fist's kill, nobody's danger, one another sent there: nothing")
	return true


## A creep of 1 health sent by the hero into another of 1 health: both die of it.
func _slam_two_dead() -> void:
	var flyer := _enemy(Vector3(3.0, 0.0, 0.0))
	var victim := _enemy(Vector3(4.2, 0.0, 0.0))
	flyer.health.hp = 2.0
	victim.health.hp = 1.0
	await physics_frames(2)
	_push(flyer, Vector3.RIGHT)
	await physics_frames(30)
	for enemy: Variant in [flyer, victim]:
		check(not is_instance_valid(enemy) or (enemy as Enemy).health.is_dead(), "control: dead of the slam")


## A death of the slam heals 1 / 2 / 3, 4 / 7 / 10 a room at most.
func test_utilizer_heals_for_a_death_of_a_slam() -> bool:
	for level: int in [0, 1, 2, 3]:
		_stage({ShoveCards.UTILIZER: level} if level > 0 else {})
		_player.health.hp = 40.0
		await _slam_two_dead()
		check_near(_player.health.hp - 40.0, 2.0 * level, "level %d: two dead of one slam" % level)
		await _unstage()
	return true


func test_utilizer_s_slams_heal_so_much_a_room() -> bool:
	for level: int in [1, 2, 3]:
		var most: float = [4.0, 7.0, 10.0][level - 1]
		_stage({ShoveCards.UTILIZER: level})
		var health := _player.health
		var creep := _enemy(Vector3(3.0, 0.0, 0.0))
		var die := func(tag: StringName) -> void: Events.enemy_died.emit(creep, HitInfo.make(99.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0, tag))
		health.reset()
		_heal_sounds = 0
		if not Events.sfx.is_connected(_on_sfx):
			Events.sfx.connect(_on_sfx)
		die.call(Enemy.WALL_TAG)
		check_near(health.hp, health.max_hp, "control: a whole hero")
		check_eq(_heal_sounds, 0, "level %d: no heal, no sound of it" % level)
		health.hp = 40.0
		die.call(HitInfo.TAG_SHAFT)
		check_eq(_heal_sounds, 1, "level %d: a heal sounds" % level)
		health.hp = 40.0
		for i in 12:
			die.call(Enemy.WALL_TAG)
		check_near(health.hp - 40.0, most, "level %d: the most a room, none of it spent on a whole hero" % level)
		die.call(HitInfo.TAG_SHAFT)
		var shaft: float = [5.0, 8.0, 10.0][level - 1]
		check_near(health.hp - 40.0, most + shaft, "level %d: the shaft's heal is not under it" % level)
		health.hp = 40.0
		Events.tier_room_started.emit(RoomInfo.new())
		for i in 12:
			die.call(Enemy.WALL_TAG)
		check_near(health.hp - 40.0, most, "level %d: the next room - as much again" % level)
		await _unstage()
	return true


## Level 3 gives the run a scrap too; the director's fight part pays it (test_levels_wired67).
func test_utilizer_scrap_only_at_level_3() -> bool:
	_stage({})
	for row: Vector3 in [Vector3(1.0, 5.0, 0.0), Vector3(2.0, 8.0, 0.0), Vector3(3.0, 10.0, 1.0)]:  # Level, heal, scrap.
		var level := int(row.x)
		_take({ShoveCards.UTILIZER: level})
		check_near(ShoveCards.tuned(&"aug/utilizer/heal"), row.y, "level %d: its heal" % level)
		check_near(ShoveCards.tuned(&"aug/utilizer/scrap"), row.z, "level %d: its scrap" % level)
	return true


func _slam(enemy: Enemy, source: Node) -> void:
	Events.wall_slammed.emit(enemy, HitInfo.make(30.0, HitInfo.KIND_MELEE, source, Vector3.RIGHT, 0.0, Enemy.WALL_TAG))


## A slam of an enemy he sent cuts the drum's recharge 0.5 s (1 s at level 3), no more than 1.5 s for one deed of his (a
## shot, a punch, the strong strike, a dash); a slam not of his push - nothing.
func test_five_year_slams_cut_the_drum_within_a_deed() -> bool:
	_stage({ShoveCards.FIVE_YEAR: 1})
	var creep := _enemy(Vector3(3.0, 0.0, 0.0))
	check(_controller.fire(), "control: a shot, the recharge goes")
	var left := _controller.cooldown_left()
	_slam(creep, _player)
	check_near(left - _controller.cooldown_left(), 0.5, "a slam of his push: −0.5 s", 0.001)
	for i in 3:
		_slam(creep, _player)
	check_near(left - _controller.cooldown_left(), 1.5, "one deed: 1.5 s at most", 0.001)
	left = _controller.cooldown_left()
	_slam(creep, null)
	check_near(_controller.cooldown_left(), left, "a slam of nobody's push - nothing", 0.001)
	Events.player_swung.emit()
	_slam(creep, _player)
	check_near(left - _controller.cooldown_left(), 0.5, "a punch - a new deed: −0.5 s again", 0.001)
	_take({ShoveCards.FIVE_YEAR: 3})
	Events.strike_struck.emit()
	left = _controller.cooldown_left()
	_slam(creep, _player)
	check_near(left - _controller.cooldown_left(), 1.0, "level 3: −1 s a slam", 0.001)
	return true
