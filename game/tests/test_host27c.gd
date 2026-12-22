## Rules §8яе.4-5, 8 (the author's plan 26, step 11), slice C: the Host's three
## broadcast antennas - no target, no part of the room's count; broken by a copy
## flung into one (the copy stunned 1.5 s) or by three of the hero's strong
## strikes, never by his fists or the drum; while one stands a copy's icon may lie
## (host/fake_chance), switching to the truth with a glitch's violet and a violet
## line from the nearest antenna as its warning begins; all three down - no lie,
## the news board dark. The arena's record in the run's log.
extends TestCase

const SOURCE := &"test_host27c"
const PLAYER_SCENE := preload("res://player/player.tscn")

var _scene: Node
var _hero: Player
var _room: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _studio() -> RunDirector:
	Tuning.remove_modifiers(SOURCE)
	for row: Array in [[&"run/start_at_host", 1.0], [&"run/basement", 0.0], [&"story/intro", 0.0], [&"room/fade", 0.0],
			[&"host/news_sec", 0.3], [&"player/max_hp", 100000.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2703)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	var director: RunDirector = _scene.get(&"director")
	for i in 180:
		if director.host() != null and not director.host().copies.is_empty():
			break
		await physics_frames(1)
	return director


## The test's own room for its hero, Host, copies and antennas: a copy's shot
## leaves its effects in the copy's parent (the room, in the game), so they go
## with the test (task 38: the Impulse's floor chips left under the root flew on
## into the next file's scene).
func _in_room(node: Node) -> Node:
	if _room == null or not is_instance_valid(_room):
		_room = Node3D.new()
		_room.name = "Room"
		add_node(_room)
	_room.add_child(node)
	return node


func _antenna(at: Vector3) -> HostAntenna:
	if _hero == null or not is_instance_valid(_hero):
		_hero = PLAYER_SCENE.instantiate() as Player
		_in_room(_hero)
		_hero.global_position = Vector3(30.0, 0.0, 30.0)
	var antenna := (load(HostAntenna.SCENE_HOST) as PackedScene).instantiate() as HostAntenna
	antenna.setup(_hero, null)
	_in_room(antenna)
	antenna.global_position = at
	return antenna


func test_three_antennas_no_targets_no_count() -> bool:
	var director := await _studio()
	var host := director.host()
	if host == null:
		check(false, "control: the Host")
		return true
	check_eq(host.antennas.size(), 3, "§8яе.5 three antennas")
	var arena := _scene.get(&"arena") as Arena
	for index in host.antennas.size():
		var spot := StudioRoom.ANTENNAS[index]
		check(Enemy.flat_distance(host.antennas[index].global_position, arena.to_global(Vector3(spot.x, 0.0, spot.y))) < 0.3, "at the studio's spot %d" % index)
		check(not host.antennas[index].is_in_group(Groups.ENEMIES), "no target of the drum's choices")
	var counted := (_scene.get(&"waves") as WaveDirector).get_enemies()
	check(host.antennas.all(func(antenna: HostAntenna) -> bool: return not counted.has(antenna)), "no part of the room's count")
	check_eq(host.standing().size(), 3, "all standing")
	# §8яе.8: the record - wave 1 called, x0.5.
	var log := (_scene.get(&"run_log") as RunLog).snapshot().get("host", {}) as Dictionary
	check(not log.is_empty() and (log.get("waves", []) as Array).size() == 1 and is_equal_approx(float(log["waves"][0]["strength"]), 0.5), "§8яе.8 the arena's record in the log: %s" % [log])
	# All three down: no lie, the board dark, no news between the waves.
	for antenna in host.antennas:
		antenna.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_THROW, _scene.get(&"player")))
	await physics_frames(2)
	check(host.standing().is_empty(), "control: all three broken")
	check_eq(((_scene.get(&"run_log") as RunLog).snapshot()["host"]["antennas_broken"] as Array).size(), 3, "§8яе.8 the antennas broken in the record")
	var news := StudioRoom.news_of(arena)
	var told := host.news_shown.size()
	for copy: HostCopy in host.copies.duplicate():
		var hit := HitInfo.make(copy.health.hp + 1.0, HitInfo.KIND_MELEE, null)
		hit.true_damage = true
		copy.health.apply_hit(hit)
	for i in 60:
		if host.wave >= 2:
			break
		await physics_frames(1)
	check_eq(host.news_shown.size(), told, "§8яе.5 all antennas down: no more news")
	check(news != null and news.shown.is_empty(), "the news board dark")
	return true


## A copy flung into one: it breaks, the copy stunned 1.5 s.
func test_a_flung_copy_breaks_an_antenna() -> bool:
	var antenna := _antenna(Vector3.ZERO)
	var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
	copy.setup(null, null)
	_in_room(copy)
	copy.global_position = Vector3(0.0, 0.0, 2.5)
	await physics_frames(2)
	copy.apply_knockback(Vector3(0.0, 0.0, -14.0))
	for i in 60:
		if antenna.broken:
			break
		await physics_frames(1)
	check(antenna.broken and antenna.broken_by == "thrown", "§8яе.5 a flung copy breaks it: %s" % antenna.broken_by)
	check(copy.is_stunned(), "§8яе.5 the copy stunned")
	return true


## Three strong strikes break it; his fists and the drum never.
func test_three_strong_strikes_break_it() -> bool:
	var antenna := _antenna(Vector3.ZERO)
	await physics_frames(1)
	antenna.hurtbox.take_hit(HitInfo.make(50.0, HitInfo.KIND_MELEE, null))
	antenna.hurtbox.take_hit(HitInfo.make(80.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"wave"))
	check(not antenna.broken and antenna.strikes == 0, "§8яе.5 his fists, the drum: nothing")
	for i in 2:
		antenna.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, Strike.TAG))
	check(not antenna.broken and antenna.strikes == 2, "two strong strikes: standing")
	check_eq(antenna.health.hp, 1.0, "its bar counts the strikes down: one left of 3")
	antenna.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, Strike.TAG))
	check(antenna.broken and antenna.broken_by == "strikes", "§8яе.5 the third breaks it")
	return true


## The lie: only while an antenna stands; another chamber of its own drum; at its
## warning the truth with a glitch's violet and a violet line from the antenna.
func test_the_icon_lies_only_while_an_antenna_stands() -> bool:
	Tuning.add_modifier(SOURCE, &"host/fake_chance", Tuning.Op.SET, 1.0)
	var player := PLAYER_SCENE.instantiate() as Player
	_in_room(player)
	player.health.max_hp = 100000.0
	player.health.hp = 100000.0
	var host := (load(Host.SCENE) as PackedScene).instantiate() as Host
	host.setup(null, null)
	host.held = true
	_in_room(host)
	host.global_position = Vector3(0.0, 0.0, -20.0)
	var antenna := _antenna(Vector3(-3.0, 0.0, -2.0))
	host.add_antenna(antenna)
	var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
	copy.setup(player, null)
	_in_room(copy)
	copy.global_position = Vector3(0.0, 0.0, -2.5)
	var drum := CopyDrum.new()
	drum.drum.setup_chambers([&"wave", &"chain"] as Array[StringName])
	drum.cooldown_left = 99.0
	copy.drum = drum
	copy.host = host
	copy.decide_lie()
	check_eq(copy.lie.get("module"), &"chain", "§8яе.4 the icon lies: another chamber of its drum")
	check_eq(copy.mark().get("text"), CopyDrum.letters({"kind": CopyDrum.SHOT, "module": &"chain"}), "it shows the lie, white")
	# Its warning: the truth, violet, the line from the antenna.
	drum.cooldown_left = 0.0
	await physics_frames(2)
	check(copy.state == HostCopy.State.WARN, "control: its warning")
	check(copy.lie.is_empty() and copy.lies_told == 1, "§8яе.4 switched to the truth")
	check_eq(copy.mark().get("color"), Palette.GLITCH, "with a glitch's white (task 57)")
	check_eq(String(copy.shot.get("module")), "wave", "the red form true: «Импульс»")
	for i in 60:
		if not copy.fired.is_empty():
			break
		await physics_frames(1)
	check(not copy.fired.is_empty() and bool(copy.fired[0]["lied"]), "§8яе.8 the shot recorded as lied")
	check(not (host.record["shots"] as Array).is_empty() and bool(host.record["shots"][0]["lied"]), "and in the Host's record")
	# The antenna down: no lie any more.
	antenna.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_THROW, player))
	await physics_frames(1)
	copy.decide_lie()
	check(copy.lie.is_empty(), "§8яе.4 no antenna standing: no lie")
	return true


## The copies' draws are the Host's, and his are the run's (his seed_with): the same
## seed, the same lies of his first copy; another seed, other lies.
func test_the_copies_lie_by_the_host_s_seed() -> bool:
	Tuning.add_modifier(SOURCE, &"host/fake_chance", Tuning.Op.SET, 0.5)
	var first := await _first_copy_lies(2711)
	check(first.has(&"") and first.has(&"chain"), "control: at 0.5 it both lies and tells the truth: %s" % [first])
	check_eq(await _first_copy_lies(2711), first, "the same seed, the same lies")
	check(await _first_copy_lies(2712) != first, "another seed, other lies")
	return true


## The lies (the module shown, &"" for the truth) of a Host's first copy, 16 recharges.
func _first_copy_lies(host_seed: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var host := (load(Host.SCENE) as PackedScene).instantiate() as Host
	host.setup(null, null)
	host.held = true
	_in_room(host)
	host.global_position = Vector3(0.0, 0.0, -20.0)
	var antenna := _antenna(Vector3(-3.0, 0.0, -2.0))
	host.seed_with(host_seed)
	host.call_copies = _send_copies
	host.held = false
	for i in 30:
		if not host.copies.is_empty():
			break
		await physics_frames(1)
	check_eq(host.copies.size(), 1, "control: his first wave, one copy")
	if host.copies.is_empty():
		return out
	host.add_antenna(antenna)
	var copy := host.copies[0]
	var drum := CopyDrum.new()
	drum.drum.setup_chambers([&"wave", &"chain"] as Array[StringName])
	drum.cooldown_left = 99.0
	copy.drum = drum
	for i in 16:
		copy.decide_lie()
		out.append(copy.lie.get("module", &""))
	copy.queue_free()
	host.queue_free()
	antenna.queue_free()
	return out


## The director's part in a Host's wave: his copies, by the test's hero.
func _send_copies(strengths: Array[float]) -> Array:
	var out: Array = []
	for i in strengths.size():
		var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
		copy.strength = strengths[i]
		copy.setup(_hero, null)
		_in_room(copy)
		copy.global_position = Vector3(2.0 * i, 0.0, -2.5)
		out.append(copy)
	return out
