## Task 77.2 (docs/tasks/77_playtest_task76.md, the author on task-76b: «курьеры
## СЛИШКОМ быстрые они много бегают и в целом почти ничего не делают / я оставил
## одного круьера так он бегал вокруг меня секунды 4 прежде чем попытаться ударить /
## а за счет того что он нереально быстрый ты его и догнать не можешь»). The
## courier circles no faster than the hero runs - a plain run catches him; he
## raids after about 1-1.5 s of his circle, the first one and the next ones; his
## raid's run along its red line is fast as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const COURIER_SCENE := preload("res://enemies/courier.tscn")
const SOURCE := &"test_courier77"
## The lead's task: «кружение до атаки примерно до 1–1.5 с» - with a frame's slack.
const CIRCLE_MOST := 1.6
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"courier_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2.ZERO
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.control_enabled = false
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))


func _courier(at: Vector3) -> Courier:
	var courier := COURIER_SCENE.instantiate() as Courier
	courier.setup(_player, _arena.nav)
	courier.position = at
	_arena.add_child(courier)
	return courier


func test_the_numbers() -> bool:
	# The hero's run as the game has it (its owner's table: no player here registers the key).
	var hero := Player.TUNING_DEFAULTS[&"player/speed"]
	check(Courier.TUNING[&"courier/speed"] <= hero, "77.2 his circle no faster than the hero's run: %s <= %s" % [Courier.TUNING[&"courier/speed"], hero])
	check(Courier.TUNING[&"courier/speed"] >= hero * 0.85, "77.2 only a little slower: %s" % Courier.TUNING[&"courier/speed"])
	check_near(Courier.TUNING[&"courier/raid_speed"], 13.0, "his raid's run as before")
	return true


## His feet while he circles and walks at the hero: never faster than the hero runs.
## On 4d8f2821: 13 m/s.
func test_a_plain_run_catches_him() -> bool:
	_begin()
	var courier := _courier(Vector3(0.0, 0.0, -5.0))
	var fastest := 0.0
	var circling := 0.0
	var this_circle := 0
	for i in 60 * 6:
		await physics_frames(1)
		this_circle = this_circle + 1 if courier.state == Courier.State.CIRCLE and not courier.is_stunned() else 0
		# Its first ticks carry the raid's run out (the run's last step).
		if this_circle > 3:
			circling += FRAME
			fastest = maxf(fastest, Flat.of(courier.velocity).length())
	check(circling > 1.0, "control: he circled %.1f s" % circling)
	check(fastest <= Tuning.f(&"player/speed", 7.0) + 0.05, "his circle at %.2f m/s, the hero runs %.1f" % [fastest, Tuning.f(&"player/speed", 7.0)])
	return true


## «он бегал вокруг меня секунды 4»: in front of a hero who never turns his back,
## the first raid and every next one after 1-1.5 s of his circle. On 4d8f2821: 2 s
## and more (courier/first 2, courier/gap 2, courier/patience 5).
func test_he_circles_about_1_to_1_5_s_before_a_raid() -> bool:
	_begin()
	var courier := _courier(Vector3(0.0, 0.0, -5.0))
	var circles: Array[float] = []
	var circle := 0.0
	var was := courier.state
	for i in 60 * 10:
		await physics_frames(1)
		if courier.state == Courier.State.CIRCLE or courier.state == Courier.State.IDLE:
			circle += FRAME
		if courier.state == Courier.State.WARN and was != Courier.State.WARN:
			circles.append(circle)
		if courier.state != Courier.State.CIRCLE and courier.state != Courier.State.IDLE:
			circle = 0.0
		was = courier.state
	check(circles.size() >= 3, "control: he raids again and again: %d in 10 s" % circles.size())
	for index in circles.size():
		check(circles[index] <= CIRCLE_MOST, "raid %d after %.2f s of his circle (1-1.5 s)" % [index + 1, circles[index]])
	check(courier.raids_hit >= 1, "his case finds the hero: %d" % courier.raids_hit)
	return true
