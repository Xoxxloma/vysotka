## Task 55, the final pass («Код вахты»; the lead: six residents ran into one
## figure and stood in a heap with no enemy; the call sounded on every shot of a
## fast drum): each resident keeps a place of its own - round its target, the
## hero's side left free, and round the hero with nobody to fight - with no
## physics between them and no blow lost to it; the call's sound no oftener than
## `trophy/watch_code/call_sound_every` (1.5 s) while a resident still comes on
## every shot.
extends TestCase

const SOURCE := &"test_watch_places55"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
## No two residents nearer than this (m): a figure is 0.7 across.
const APART := 0.6

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _sounds: Array[StringName] = []


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	if Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)
	for node in tree.get_nodes_in_group(WatchResident.GROUP):
		node.queue_free()


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_sounds.append(id)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin with the loop's rewards' drum, «Код вахты» in its slot, in a fight.
func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	(_player.get_node(^"Health") as Health).invulnerable = true
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_trophies = rig.trophies
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	_controller.setup(rng)
	_controller.combat_active = true
	check(_controller.take_trophy(&"watch_code") >= 0, "control: «Код вахты» in its slot")
	_sounds = []
	if not Events.sfx.is_connected(_on_sfx):
		Events.sfx.connect(_on_sfx)


## An enemy that stands where it is put (stunned for the test's length).
func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 100000.0
	enemy.health.reset()
	enemy.stun(60.0)
	return enemy


## The drum's first chamber (a module) fires now.
func _fire() -> void:
	_controller.drum.hammer = 0
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.spin_shot(), "control: the drum fired")


func _calls() -> int:
	return _sounds.count(&"watch_call")


## The least distance between two of `residents`.
static func _least_apart(residents: Array[WatchResident]) -> float:
	var least := INF
	for a in residents.size():
		for b in range(a + 1, residents.size()):
			least = minf(least, Enemy.flat(residents[a].global_position).distance_to(Enemy.flat(residents[b].global_position)))
	return least


func test_six_residents_stand_round_their_target_each_on_its_place() -> bool:
	_stage()
	var creep := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	for shot in 6:
		_fire()
	await physics_frames(1)
	var residents := _trophies.residents()
	check_eq(residents.size(), 6, "control: six shots, six residents")
	var places: Array[int] = []
	for resident in residents:
		check(not places.has(resident.place), "a place of its own: %d" % resident.place)
		places.append(resident.place)
	# They come to it (6 m off, 4.5 m/s) and take their places round it.
	await seconds(3.0)
	residents = _trophies.residents()
	check_eq(residents.size(), 6, "control: all six still standing")
	check(_least_apart(residents) >= APART, "no two of the six in one figure: the nearest two %.2f m apart (at least %.1f)" % [_least_apart(residents), APART])
	var centre := Enemy.flat(creep.global_position)
	var reach := WatchResident.BODY + creep.body_radius + WatchResident.REACH
	var to_hero := (Enemy.flat(_player.global_position) - centre).normalized()
	for resident in residents:
		var off := Enemy.flat(resident.global_position) - centre
		check(off.length() <= reach + 0.05, "place %d inside its blow's reach of the target: %.2f of %.2f m" % [resident.place, off.length(), reach])
		check(off.length() >= WatchResident.BODY, "place %d not inside the target: %.2f m" % [resident.place, off.length()])
		check(rad_to_deg(off.angle_to(to_hero)) >= WatchResident.HERO_GAP_DEG * 0.5 - 8.0, "place %d leaves the hero's side free: %.0f degrees off it" % [resident.place, rad_to_deg(off.angle_to(to_hero))])
		check(resident.blows() >= 1, "place %d strikes: %d blows" % [resident.place, resident.blows()])
	# No blow lost to the places: each strikes once a second from the moment it is in reach.
	var blows := 0
	for resident in residents:
		blows += resident.blows()
	check(blows >= 6 * 2, "the six struck %d blows in 3 s (two each at least)" % blows)
	check_near(100000.0 - creep.health.hp, 5.0 * blows, "each blow 5: %.0f" % (100000.0 - creep.health.hp), 0.01)
	return true


func test_the_first_two_flank_the_hero_s_side() -> bool:
	_stage()
	var creep := _creep(Vector3(0.0, 0.0, -6.0))
	await physics_frames(3)
	_fire()
	_fire()
	await seconds(2.0)
	var residents := _trophies.residents()
	check_eq(residents.size(), 2, "control: two residents")
	var centre := Enemy.flat(creep.global_position)
	var to_hero := (Enemy.flat(_player.global_position) - centre).normalized()
	var sides: Array[float] = []
	for resident in residents:
		var off := Enemy.flat(resident.global_position) - centre
		var turn := rad_to_deg(to_hero.signed_angle_to(off, Vector3.UP))
		sides.append(signf(turn))
		check(absf(turn) > 30.0 and absf(turn) < 100.0, "at the hero's flank, not in front of him nor behind the target: %.0f degrees" % turn)
	sides.sort()
	check_eq(sides, [-1.0, 1.0] as Array[float], "one at each flank")
	return true


func test_with_no_enemy_each_keeps_its_place_round_the_hero() -> bool:
	_stage()
	var creep := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	for shot in 6:
		_fire()
	await seconds(1.5)
	# The enemy gone: they come back to the hero - from one side, to places of their own.
	creep.queue_free()
	await seconds(3.0)
	var residents := _trophies.residents()
	check_eq(residents.size(), 6, "control: six residents with nobody to fight")
	check(_least_apart(residents) >= APART, "no heap by the hero: the nearest two %.2f m apart (at least %.1f)" % [_least_apart(residents), APART])
	var hero := Enemy.flat(_player.global_position)
	for resident in residents:
		var far := Enemy.flat(resident.global_position).distance_to(hero)
		check(far >= 1.0 and far <= WatchResident.KEEP_BY + 0.5, "place %d by the hero, not in him: %.2f m" % [resident.place, far])
		check(resident.velocity.length() < 0.1, "place %d stands still on its place" % resident.place)
	return true


func test_the_call_sounds_no_oftener_than_its_knob() -> bool:
	_stage()
	check_near(float(Trophies.TUNING[&"trophy/watch_code/call_sound_every"]), 1.5, "the lead's number: a call's sound once in 1.5 s at most")
	_fire()
	check_eq(_calls(), 1, "the first shot: the call sounds")
	_fire()
	_fire()
	await physics_frames(1)
	check_eq(_calls(), 1, "two more shots at once: no call's sound again")
	check_eq(_trophies.residents().size(), 3, "but a resident on every shot")
	await seconds(0.9)
	_fire()
	check_eq(_calls(), 1, "a shot 0.9 s later (the fastest drum's): still inside 1.5 s, silent")
	await seconds(0.7)
	_fire()
	check_eq(_calls(), 2, "past 1.5 s: the call sounds again")
	check_eq(_trophies.residents().size(), 5, "five shots, five residents")
	# The knob at 0: every shot sounds, as before.
	_knob(&"trophy/watch_code/call_sound_every", 0.0)
	await seconds(1.6)
	var before := _calls()
	_fire()
	_fire()
	check_eq(_calls() - before, 2, "the knob 0: every call sounds")
	return true
