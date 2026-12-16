## Task 68.6 (the author, 16 Dec: «у громил с первого яруса удар вокруг — нужна
## другая анимация и чуть-чуть ускорить»): the tier 1 brute's circle - the hero
## behind it within its reach (rules «Громила задания 60.9», p. 1-2) - lands 0.65 s
## after its windup began (`brute/telegraph`, was 0.8), never under the 0.5 s floor
## of blows by area (§7а.2); its pause after the blow as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_brute_circle68"
const FRAME := 1.0 / 60.0
## Task 68.6: the windup, and the floor it keeps (§7а.2).
const WINDUP := 0.65
const AREA_FLOOR := 0.5

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin(hero: Vector3) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 1.0)
	# It stands where it is: the circle comes from its place, no charge, no walk.
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"brute_circle68_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _brute() -> Brute:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, _arena.nav)
	brute.position = Vector3.ZERO
	add_node(brute)
	return brute


func _until(condition: Callable, limit: float) -> float:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return waited


func test_its_windup_is_0_65_s_above_the_floor_of_blows_by_area() -> bool:
	check_near(Tuning.default_of(&"brute/telegraph"), WINDUP, "task 68.6: the circle's windup 0.65 s by default")
	check(Tuning.default_of(&"brute/telegraph") >= AREA_FLOOR, "§7а.2: no blow by area winds up under 0.5 s")
	return true


func test_the_circle_behind_it_lands_0_65_s_after_its_windup_began() -> bool:
	# The brute looks along -Z: 2 m on +Z is at its back, within 3 m x its height.
	_begin(Vector3(0.0, 0.0, 2.0))
	var brute := _brute()
	await _until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 1.0)
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the hero at its back - it winds up its circle")
	check(brute.telegraph.visible, "control: the circle is drawn")
	var hp := _player.health.hp
	var windup := await _until(func() -> bool: return brute.state != Brute.State.TELEGRAPH, 2.0)
	check_near(windup, WINDUP, "task 68.6: the circle lands 0.65 s after its windup began", 2.0 * FRAME)
	check(_player.health.hp < hp, "the circle hit him at its back")
	check_eq(brute.state, Brute.State.RECOVERY, "then its pause")
	var pause := await _until(func() -> bool: return brute.state != Brute.State.RECOVERY, 2.0)
	check_near(pause, Tuning.default_of(&"brute/recovery"), "its pause after the blow as before (`brute/recovery`)", 2.0 * FRAME)
	return true
