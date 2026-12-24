## An enemy on a Tier3Look goes on its legs whenever it walks: what is left of its blow and a windup broken off
## never slide over the floor with it. A blow's own move (a lunge) keeps the blow's clip, and a blow struck
## standing is played on while its enemy stands.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const TRUMPETER_SCENE := preload("res://enemies/trumpeter.tscn")
const CORPS_SCENE := preload("res://enemies/corps_ballet.tscn")
const PIANO := preload("res://enemies/piano.gd")
const PIANO_SCENE := preload("res://enemies/piano.tscn")
## The seconds its look has to take to its legs.
const SOON := 0.1

var _arena: Arena
var _hero: Player


func cleanup() -> void:
	AttackTokens.clear()
	super()


func _room(size: Vector2, hero_at: Vector3) -> void:
	var layout := RoomLayout.new()
	layout.id = &"walk_room"
	layout.size = size
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_hero = PLAYER_SCENE.instantiate() as Player
	_hero.position = hero_at
	add_node(_hero)
	_hero.control_enabled = false


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(_hero, _arena.nav)
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func _look(enemy: Enemy) -> Tier3Look:
	var look := enemy.get_node_or_null(^"Visual/Look") as Tier3Look
	return look if look != null and look.has_model() else null


func _speed(enemy: Enemy) -> float:
	return Vector2(enemy.velocity.x, enemy.velocity.z).length()


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## Every role whose look is a Tier3Look: walking at the hero with a windup's pose held (its warning dropped).
## One that stands by its own rules here (a shooter alone in its room) has no walk to check.
func test_each_of_them_walks_on_its_legs() -> bool:
	_room(Vector2(50.0, 24.0), Vector3(20.0, 0.0, 0.0))
	var seen := 0
	for def: RoleDef in Roles.all():
		var enemy := _enemy(Roles.packed_scene_of(def.id), Vector3(-20.0, 0.0, 0.0))
		await frames(2)
		var look := _look(enemy)
		if look != null and await _until(func() -> bool: return _speed(enemy) > 1.0, 2.0):
			seen += 1
			look.windup(0.3)
			await seconds(SOON)
			check(_speed(enemy) > 0.5, "control: %s still walks" % def.id)
			check(not look.is_attacking(), "%s walks: its attack let go" % def.id)
			check_eq(look.current_animation(), look.run_animation, "%s walks: on its run" % def.id)
		enemy.queue_free()
		await frames(1)
	check(seen > 0, "control: some of them walked")
	return true


## The trumpeter's blast is played on while he stands his rest; off to his place he runs at once.
func test_the_trumpeter_runs_after_his_blast() -> bool:
	_room(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -6.0))
	var trumpeter := _enemy(TRUMPETER_SCENE, Vector3.ZERO) as Trumpeter
	await frames(2)
	var look := _look(trumpeter)
	if look == null:
		return true
	check(await _until(func() -> bool: return trumpeter.blasts > 0, 5.0), "he blasts")
	await seconds(SOON)
	check(look.is_attacking() and _speed(trumpeter) < 0.3, "the blast played on where he stands")
	# The hero gone off: he goes to a new place.
	_hero.global_position = Vector3(10.0, 0.0, 10.0)
	check(await _until(func() -> bool: return _speed(trumpeter) > 1.0, 3.0), "he goes to his place")
	await seconds(SOON)
	var slid := 0
	var gone := 0
	for _frame in 60:
		await physics_frames(1)
		if _speed(trumpeter) > 1.0:
			gone += 1
			slid += 1 if look.current_action() == look.attack_name() else 0
	check(gone > 20, "control: he goes on")
	check_eq(slid, 0, "not a frame of his walk in the blast's pose")
	return true


## His warning broken off with nobody to blast: the pose is not held.
func test_a_warning_broken_off_is_let_go() -> bool:
	_room(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -6.0))
	var trumpeter := _enemy(TRUMPETER_SCENE, Vector3.ZERO) as Trumpeter
	await frames(2)
	var look := _look(trumpeter)
	if look == null:
		return true
	check(await _until(func() -> bool: return trumpeter.is_warning(), 5.0), "he warns")
	await seconds(SOON)
	check(look.is_attacking(), "control: the warning's pose")
	trumpeter.target = null
	await seconds(SOON)
	check(not look.is_attacking(), "broken off: he stands as ever")
	return true


## A stun over one that stands: the sway ends with it, not with its next step.
func test_the_sway_ends_with_the_stun() -> bool:
	_room(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -6.0))
	var dancer := _enemy(CORPS_SCENE, Vector3.ZERO)
	dancer.target = null
	await frames(2)
	var look := _look(dancer)
	if look == null:
		return true
	var stand := look.idle_animation
	dancer.stun(0.3)
	await seconds(SOON)
	check(look.current_animation() != stand, "control: it sways")
	await seconds(0.4)
	check(not dancer.is_stunned(), "control: the stun is over")
	check_eq(look.current_animation(), stand, "back on its stand")
	return true


## A lunge is the blow's own move: the dancer's and the piano's keep the blow's clip to its end.
func test_a_lunge_keeps_the_blow_s_clip() -> bool:
	_room(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -2.0))
	var dancer := _enemy(CORPS_SCENE, Vector3.ZERO) as CorpsBallet
	await _lunges(dancer, func() -> bool: return dancer.state == Creep.State.LUNGE, "the dancer")
	dancer.queue_free()
	await frames(1)
	var piano := _enemy(PIANO_SCENE, Vector3.ZERO) as PIANO
	await _lunges(piano, func() -> bool: return piano.move == PIANO.Move.LUNGE, "the piano")
	return true


func _lunges(enemy: Enemy, lunging: Callable, who: String) -> void:
	await frames(2)
	var look := _look(enemy)
	if look == null:
		return
	check(await _until(lunging, 6.0), "%s lunges" % who)
	await physics_frames(2)
	var kept := 0
	var went := 0
	while lunging.call() and went < 120:
		if _speed(enemy) > 1.0:
			went += 1
			kept += 1 if look.current_action() == look.attack_name() else 0
		await physics_frames(1)
	check(went > 0, "control: %s moves in the lunge" % who)
	check_eq(kept, went, "%s: the lunge all in the blow's clip" % who)
