## Task 71, S7 (design.md §8ях.5; the author, tasks/tier3.md: «строчит очередью
## букв из пишущей машинки, затем пауза — меняет ленту», «бить в паузе»): the
## typist. Health 40, 4.5 m/s; keeps 6-9 m, backs off nearer than 4 m; the first
## burst 2 s after she comes. A red aim line 0.6 s, then 8 letters 0.12 s apart
## at 15 m/s, 4 each, the line following the hero no faster than 40° a second.
## Then the ribbon: 3 s she stands where she is - no shot, no step back - the
## hero's window. A letter hits and is gone; its look a light paper-white letter
## (no blue, no teal). Numbers are the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const TYPIST_SCENE := preload("res://enemies/typist.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_typist71"
## §8ях.5.
const RULES: Dictionary[StringName, float] = {
	&"typist/hp": 40.0, &"typist/speed": 4.5, &"typist/keep_min": 6.0, &"typist/keep_max": 9.0,
	&"typist/flee": 4.0, &"typist/first": 2.0, &"typist/aim": 0.6, &"typist/burst": 8.0,
	&"typist/burst_gap": 0.12, &"typist/letter_speed": 15.0, &"typist/letter_damage": 4.0,
	&"typist/turn": 40.0, &"typist/reload": 3.0,
}
const HERO := Vector3(0.0, 0.0, 6.0)

var _arena: Arena
var _player: Player
var _letter_hits: Array[HitInfo] = []
var _letters_made: int = 0


func cleanup() -> void:
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	# Every letter counts: no i-frames after a hit; he lives through them all.
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"typist_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_letter_hits = []
	_letters_made = 0
	Events.player_hit.connect(_on_player_hit)
	tree.node_added.connect(_on_node_added)


func _on_player_hit(hit: HitInfo) -> void:
	if hit.source is Typist:
		_letter_hits.append(hit)


func _on_node_added(node: Node) -> void:
	if node is TypistLetter:
		_letters_made += 1


func _typist(at: Vector3, with_target: bool = true) -> Typist:
	var typist := TYPIST_SCENE.instantiate() as Typist
	typist.setup(_player if with_target else null, _arena.nav)
	typist.position = at
	add_node(typist)
	return typist


## Another enemy far off, with no target: she is not the room's last (§8яз: the
## last one keeps no distance).
func _company() -> void:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(-13.0, 0.0, -13.0)
	add_node(creep)


func _letters() -> Array[Node]:
	return tree.get_nodes_in_group(TypistLetter.LETTER_GROUP)


func _hold_player(at: Vector3 = HERO) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO


## Waits (holding the hero at `at`) till `condition`, `limit` s at most.
func _until(condition: Callable, limit: float, at: Vector3 = HERO) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		_hold_player(at)
		waited += 1.0 / 60.0
	return condition.call()


func test_the_numbers_are_the_rules() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0), false)
	await physics_frames(1)
	for key: StringName in RULES:
		check_near(Typist.TUNING_OWN[key], RULES[key], "§8ях.5 %s" % key)
		check_near(typist.tune(key), RULES[key], "read as %s" % key)
	check_near(typist.health.max_hp, 40.0, "§8ях.5 40 hp")
	check_eq(typist.role, &"typist", "her role")
	check(typist.get_node_or_null(^"Visual/Look") is TypistLook, "her look on the scene's root of typist.gd")
	return true


func test_a_burst_is_8_letters_after_a_red_line_of_0_6_s() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0))
	check(await _until(func() -> bool: return typist.state == Shooter.State.AIM, 3.0), "control: she aims")
	check(typist.telegraph.visible, "§8ях.5 the red line on the floor")
	var aimed := 0.0
	while typist.state == Shooter.State.AIM and aimed < 1.0:
		await physics_frames(1)
		_hold_player()
		aimed += 1.0 / 60.0
	check_near(aimed, 0.6, "§8ях.5 the aim 0.6 s", 0.04)
	var burst := 0.0
	while typist.state == Shooter.State.BURST and burst < 2.0:
		await physics_frames(1)
		_hold_player()
		burst += 1.0 / 60.0
	check_eq(_letters_made, 8, "§8ях.5 a burst of 8 letters")
	check_near(burst, 7.0 * 0.12, "§8ях.5 0.12 s apart: 0.84 s from the first to the last", 0.04)
	check_eq(typist.bursts, 1, "one burst")
	return true


func test_letters_hit_4_each_and_are_gone() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -7.0))
	check(await _until(func() -> bool: return typist.state == Shooter.State.RELOAD, 4.5), "control: a burst done")
	var hp_after_burst := _player.health.hp
	check(await _until(func() -> bool: return _letters().is_empty(), 1.0), "§8ях.5 every letter gone")
	check_eq(_letter_hits.size(), 8, "§8ях.5 all 8 hit a hero who stands")
	for hit in _letter_hits:
		check_near(hit.amount, 4.0, "§8ях.5 4 a letter", 0.001)
		check(hit.kind == HitInfo.KIND_CONTACT, "a letter's hit")
	check_near(1000.0 - _player.health.hp, 32.0, "32 for the burst", 0.01)
	check(_player.health.hp <= hp_after_burst, "nothing after they are gone")
	return true


func test_a_letter_stops_at_a_wall() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0))
	await physics_frames(1)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 0.4)
	shape.shape = box
	body.add_child(shape)
	body.position = HERO + Vector3(0.0, 1.5, -2.0)
	add_node(body)
	var letter := TypistLetter.new()
	var none: Array[RID] = []
	letter.setup(typist, HERO + Vector3(0.0, 1.25, -5.0), Vector3.BACK, 15.0, 4.0, none, null)
	add_node(letter)
	await seconds(0.5)
	check(not is_instance_valid(letter) or letter.is_queued_for_deletion(), "a letter is gone at the wall")
	check(_letter_hits.is_empty(), "and never reached him")
	return true


func test_the_ribbon_3_s_she_stands_and_shoots_not() -> bool:
	_begin()
	_company()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -7.0))
	check(await _until(func() -> bool: return typist.is_changing_ribbon(), 4.5), "control: the ribbon")
	var at := Enemy.flat(typist.global_position)
	# The hero walks up to her (nearer than her 4 m): she does not back off.
	var close := at + Vector3(0.0, 0.0, 2.0)
	var made := _letters_made
	var stood := 0.0
	var moved := 0.0
	while typist.is_changing_ribbon() and stood < 4.0:
		await physics_frames(1)
		_hold_player(close)
		stood += 1.0 / 60.0
		moved = maxf(moved, Enemy.flat(typist.global_position).distance_to(at))
	check_near(stood, 3.0, "§8ях.5 the ribbon 3 s", 0.06)
	check(moved < 0.05, "§8ях.5 she stands where she is: %.3f m" % moved)
	check_eq(_letters_made, made, "no letter in the pause")
	check(not typist.telegraph.visible, "no red line in the pause")
	# The window over: she backs off from him as ever.
	await seconds(0.5)
	_hold_player(close)
	check(Enemy.flat(typist.global_position).distance_to(at) > 0.3, "after the ribbon she backs off (he is within 4 m)")
	return true


func test_she_keeps_6_to_9_metres() -> bool:
	_begin()
	_company()
	var near := _typist(HERO + Vector3(-2.0, 0.0, -2.0))
	var far := _typist(HERO + Vector3(5.0, 0.0, -13.0))
	# No shots in the way of the walk: a second's wait for the first.
	await seconds(1.3)
	_hold_player()
	var near_distance := Enemy.flat_distance(near.global_position, HERO)
	var far_distance := Enemy.flat_distance(far.global_position, HERO)
	check(near_distance >= 5.5 and near_distance <= 7.5, "§8ях.5 nearer than 4 m: she backs off to about 6 m: %.2f" % near_distance)
	check(far_distance <= 9.2, "§8ях.5 farther than 9 m: she comes within 9: %.2f" % far_distance)
	return true


func test_the_line_turns_no_faster_than_40_a_second() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0))
	check(await _until(func() -> bool: return typist.state == Shooter.State.AIM, 3.0), "control: she aims")
	var was := typist.aim_direction()
	var aside := HERO + Vector3(6.0, 0.0, 0.0)
	_hold_player(aside)
	await physics_frames(18)
	_hold_player(aside)
	var turned := rad_to_deg(was.angle_to(typist.aim_direction()))
	check(turned > 9.0 and turned < 13.5, "§8ях.5 40° a second: %.1f° in 0.3 s" % turned)
	return true


func test_her_look_types_in_the_burst_and_the_ribbon() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0))
	var look := typist.get_node(^"Visual/Look") as TypistLook
	await physics_frames(2)
	check(look.has_model(), "control: her model")
	check(not look.is_attacking(), "moving: no typing")
	check(await _until(func() -> bool: return typist.state == Shooter.State.BURST, 3.0), "control: the burst")
	await physics_frames(2)
	check(look.is_attacking() and look.animation_player.current_animation == look.attack_name(), "the burst types (Typist_Typing)")
	check(await _until(func() -> bool: return typist.is_changing_ribbon(), 1.5), "control: the ribbon")
	await seconds(1.5)
	check(look.is_attacking(), "the ribbon is the typing's slow tail, still on at 1.5 s of 3")
	# The ribbon over, she aims again at once (ready, the token hers): the aim holds
	# her hands on the keys.
	check(await _until(func() -> bool: return typist.state == Shooter.State.AIM, 2.0), "control: the next aim")
	await physics_frames(2)
	check(look.is_attacking(), "the aim holds her hands on the keys")
	typist.stun(1.0)
	await physics_frames(2)
	check(typist.state == Shooter.State.MOVE and not look.is_attacking(), "stunned: the aim dropped, no typing")
	return true


## The lead after S7: the ribbon must read from above as «перезаряжается — бей». Her
## spools turn back, jump out of the machine and fall to the floor, the sockets dark,
## her right hand goes to them, the new ones drop in and wind on; then all is still.
func test_the_ribbon_the_spools_out_and_in() -> bool:
	_begin()
	_company()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -7.0))
	var look := typist.get_node(^"Visual/Look") as TypistLook
	await physics_frames(2)
	check(look.ribbon != null, "her spools on the machine's bone")
	check(look.spool_in(0) and look.spool_in(1), "both spools in before the ribbon")
	var still := look.spool_turn(0)
	check(await _until(func() -> bool: return typist.state == Shooter.State.BURST, 3.0), "control: the burst")
	check_near(look.spool_turn(0), still, "no turn of the spools in the aim and the burst", 0.001)
	var at := HERO + Vector3(0.0, 0.0, 2.0)
	check(await _until(func() -> bool: return typist.is_changing_ribbon(), 1.5), "control: the ribbon")
	await physics_frames(12)
	check(absf(angle_difference(still, look.spool_turn(0))) > 0.5, "0.2 s in: the spools wind back")
	check(await _until(func() -> bool: return not look.spool_in(0) and not look.spool_in(1), 1.2, at), "the old spools out of the machine, both sockets empty")
	var dropped := tree.get_nodes_in_group(TypistLook.DROPPED_GROUP)
	check(dropped.size() >= 2, "two old spools thrown out: %d" % dropped.size())
	check(await _until(func() -> bool: return look.reach_weight() > 0.3, 1.2, at), "her right hand goes to the spool")
	var landed := dropped.duplicate()
	check(await _until(func() -> bool: return landed.all(func(n: Variant) -> bool: return not is_instance_valid(n) or (n as Node3D).global_position.y < 0.1), 1.2, at), "they fall to the floor")
	check(await _until(func() -> bool: return look.spool_in(0) and look.spool_in(1), 1.5, at), "the new spools in")
	check(await _until(func() -> bool: return not typist.is_changing_ribbon(), 1.5, at), "control: the ribbon over")
	await physics_frames(2)
	check(look.spool_in(0) and look.spool_in(1) and look.reach_weight() < 0.01, "over: the spools in, her hand on the keys")
	var turn := look.spool_turn(0)
	await physics_frames(6)
	check_near(look.spool_turn(0), turn, "and still", 0.001)
	await seconds(1.6)
	check(dropped.all(func(n: Variant) -> bool: return not is_instance_valid(n) or (n as Node).is_queued_for_deletion()), "the old spools gone off the floor")
	return true


## An elite changes the ribbon in typist/elite_reload 2 s (§8ях.11а): the spools'
## change fits in it - out and back in before she aims again.
func test_an_elite_s_ribbon_fits_its_2_s() -> bool:
	_begin()
	_company()
	var typist := TYPIST_SCENE.instantiate() as Typist
	typist.setup(_player, _arena.nav)
	typist.position = HERO + Vector3(0.0, 0.0, -7.0)
	typist.make_elite()
	add_node(typist)
	var look := typist.get_node(^"Visual/Look") as TypistLook
	check(await _until(func() -> bool: return typist.is_changing_ribbon(), 6.0), "control: the elite's ribbon")
	await physics_frames(2)
	check_near(look.ribbon_length, 2.0, "the change takes her 2 s", 0.01)
	var at := HERO + Vector3(0.0, 0.0, 2.0)
	var started := Time.get_ticks_msec()
	check(await _until(func() -> bool: return not look.spool_in(0), 1.0, at), "the old spools out")
	check(await _until(func() -> bool: return look.spool_in(0) and look.spool_in(1), 1.2, at), "the new ones in")
	check(typist.is_changing_ribbon(), "the new spools in before her 2 s are over")
	return true


func test_a_letter_is_paper_white_never_blue_or_teal() -> bool:
	_begin()
	var typist := _typist(HERO + Vector3(0.0, 0.0, -8.0), false)
	var letter := TypistLetter.new()
	var none: Array[RID] = []
	letter.setup(typist, Vector3(0.0, 1.25, -20.0), Vector3.FORWARD, 0.0, 4.0, none, null)
	letter.glyph_index = 2
	add_node(letter)
	await physics_frames(1)
	var label := letter.get_node(^"Glyph") as Label3D
	check(label != null and label.text == TypistLetter.GLYPHS[2], "a typed letter, the burst's third")
	check(label.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "it faces the camera: read from above")
	var paper := label.modulate
	check(paper.get_luminance() > 0.9, "light: %s" % paper)
	check(paper.b <= paper.r and paper.b <= paper.g, "no blue, no teal: %s" % paper)
	var rim := label.outline_modulate
	check(rim.r > rim.g * 3.0 and rim.r > rim.b * 3.0, "its outline the ribbon's red (danger): %s" % rim)
	check(not (letter.get_node(^"Head") as Node3D).visible, "no rivet's head under it")
	return true
