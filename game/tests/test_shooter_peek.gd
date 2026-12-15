## The shooter peeks out and hides (rules §7, task 5): for the rivets it waits
## behind its cover till it may shoot, steps out onto the hero's line to aim, and
## the reload takes it back behind the cover. Behind a row with two ends it does
## not pace between them (the probe of the run 1: picked afresh every frame, the
## spot to step out to flipped from one end of a row of chairs to the other).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_shooter_peek"
const HERO := Vector3(0.0, 0.0, 6.0)
## A row of chairs across the line from the hero: the shooter's cover.
const ROW := Rect2(-2.0, -1.0, 4.0, 0.9)
## Its spot behind the row, seen from the hero (Shooter._cover_spot).
const BEHIND := Vector3(0.0, 0.0, -1.9)

var _arena: Arena
var _player: Player


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"shooter/attack_mode", Tuning.Op.SET, float(Shooter.MODE_RIVETS))
	var layout := RoomLayout.new()
	layout.id = &"peek_room"
	layout.size = Vector2(30.0, 24.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.obstacles = [ROW] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)


## Runs until `done` says so or `most` seconds pass, the hero held in place and
## unhurt; the seconds it took (`most` when it never did).
func _until(shooter: Shooter, done: Callable, most: float) -> float:
	var waited := 0.0
	while waited < most and not done.call(shooter):
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		_player.health.heal(1000.0)
	return waited


func _hidden(shooter: Shooter) -> bool:
	return not shooter.line_is_clear(shooter.muzzle_towards_target(), _player.global_position)


func test_it_waits_behind_the_row_steps_out_to_aim_and_hides_to_reload() -> bool:
	_begin()
	var shooter := SHOOTER_SCENE.instantiate() as Shooter
	shooter.setup(_player, _arena.nav)
	shooter.position = Vector3(2.0, 0.0, -3.0)
	add_node(shooter)
	# §8яз: a creep far off is its company - the room's last keeps no cover.
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(13.0, 0.0, 10.0)
	add_node(creep)
	# It may aim `shooter/aim` before its first burst; till then it keeps behind the row.
	var ready := shooter.tune(&"shooter/first_shot") - shooter.tune(&"shooter/aim")
	await _until(shooter, func(_s: Shooter) -> bool: return false, ready - 0.2)
	check_eq(shooter.state, Shooter.State.MOVE, "control: not aiming before its first shot")
	check(Shooter.flat_distance(shooter.global_position, BEHIND) < 0.6, "§7 it waits behind its cover: %s" % shooter.global_position)
	check(_hidden(shooter), "§7 the row hides it from the hero")
	# Then it steps out onto the hero's line and aims, without pacing.
	var out := await _until(shooter, func(s: Shooter) -> bool: return s.state == Shooter.State.AIM, 4.0)
	check(out < 2.0, "§7 it steps out and aims in under 2 s: %.2f s" % out)
	check(not _hidden(shooter), "§7 it aims in the open, the hero sees it")
	check(Shooter.flat_distance(shooter.global_position, BEHIND) > 1.0, "§7 out from behind the row: %s" % shooter.global_position)
	# The burst over, the reload takes it back behind the row.
	await _until(shooter, func(s: Shooter) -> bool: return s.state == Shooter.State.RELOAD, 4.0)
	check_eq(shooter.state, Shooter.State.RELOAD, "control: it reloads")
	var back := await _until(shooter, func(s: Shooter) -> bool: return _hidden(s), shooter.reload_left())
	check(_hidden(shooter), "§7 it is back behind the row before its reload ends: %.2f s" % back)
	_end()
	return true
