## Rules §8яе (the author's plan 26, step 11; D-078), slice A: the Host's arena
## «Студия» by the knob run/start_at_host and F1 «Арена Ведущего»; the Host on his
## stage behind the ramp - nothing of the hero's hurts him, his «РЕЙТИНГ» the
## boss's bar marked in four, each copy killed -25, four copies (1 + 1 + 2) his
## fall, «ЭФИР ОКОНЧЕН»; the news between the waves; the copies - strength 0.5 /
## 0.75 of the hero's blows, health 500 / 750, the windup 0.4 s before a series of
## the hero's three blows; the ramp holds the dash and a flung copy; no teal on a copy.
extends TestCase

const SOURCE := &"test_host27"
const PLAYER_SCENE := preload("res://player/player.tscn")

var _scene: Node


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _studio() -> RunDirector:
	Tuning.remove_modifiers(SOURCE)
	for row: Array in [[&"run/start_at_host", 1.0], [&"run/basement", 0.0], [&"story/intro", 0.0], [&"room/fade", 0.0],
			[&"host/news_sec", 0.3], [&"player/max_hp", 100000.0]]:
		_knob(row[0], row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2701)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	await physics_frames(5)
	var director: RunDirector = _scene.get(&"director")
	for i in 120:
		if director.host() != null and not director.host().copies.is_empty():
			break
		await physics_frames(1)
	return director


func _kill(copy: HostCopy) -> void:
	var hit := HitInfo.make(copy.health.hp + 1.0, HitInfo.KIND_MELEE, null)
	hit.true_damage = true
	copy.health.apply_hit(hit)


func test_the_numbers_come_from_the_rules() -> bool:
	for key: StringName in Host.TUNING:
		Host.tuned(key)
	check_near(Host.tuned(&"host/copy_damage"), 25.0, "§8яе.2 a copy killed: -25 of the rating")
	check_near(Host.tuned(&"host/rating"), 100.0, "§8яе.2 the rating 100")
	check_eq(Host.WAVES, [1, 1, 2] as Array[int], "§8яе.2 the waves: 1 + 1 + 2")
	check_near(Host.wave_strength(1), 0.5, "§8яе.3 wave 1: x0.5")
	check_near(Host.wave_strength(2), 0.75, "§8яе.3 wave 2: x0.75")
	check_near(Host.wave_strength(3), 0.75, "§8яе.3 wave 3: two x0.75")
	check_near(Host.tuned(&"host/copy_windup"), 0.4, "§8яе.3 the windup 0.4 s")
	for strength: float in [0.5, 0.75]:
		var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
		copy.strength = strength
		copy.setup(null, null)
		add_node(copy)
		check_near(copy.health.max_hp, 1000.0 * strength, "§8яе.3 a boss's health: %.0f at x%.2f" % [1000.0 * strength, strength])
		check_near(copy.blow_numbers(0).x, HostCopy.hero(&"fists/damage") * strength, "§8яе.3 its blow: the hero's x%.2f" % strength)
		check_near(copy.blow_numbers(2).x, HostCopy.hero(&"fists/finisher_damage") * strength, "its finisher: the hero's x%.2f" % strength)
		check_near(copy.blow_numbers(2).y, HostCopy.hero(&"fists/finisher_knockback"), "its finisher throws as his")
	return true


## The arena by the knob: the studio, the Host on his stage, his bar; nothing of
## the hero's hurts him; each copy killed -25, the news between the waves; four
## down - his fall, the arena won: «ЭФИР ОКОНЧЕН» (no shelter, no pass counted).
func test_the_studio_the_host_his_rating_and_his_fall() -> bool:
	var passes := MetaStore.passes()
	var director := await _studio()
	check(director.in_host_arena(), "§8яе.0 run/start_at_host: the Host's arena")
	var arena := _scene.get(&"arena") as Arena
	check_eq(arena.layout.id, StudioRoom.ID, "§8яе.1 «Студия»")
	var host := director.host()
	check(host != null, "§8яе.2 the Host")
	if host == null:
		return true
	var stage := arena.to_global(Vector3(StudioRoom.HOST.x, 0.0, StudioRoom.HOST.y))
	check(Enemy.flat_distance(host.global_position, stage) < 0.3, "§8яе.1 on his stage: %s" % host.global_position)
	var hud := (_scene.get(&"overlay") as RunOverlay).hud
	check(hud.is_boss_bar_shown(), "§8яе.2 his bar")
	check_eq(hud.get_boss_marks(), PackedFloat32Array([0.75, 0.5, 0.25]), "§8яе.2 marked in four")
	check_eq(String((hud.get_boss_bar().get_parent() as Control).get_child(0).get(&"text")), Strings.of(Host.BAR_TITLE), "§8яе.2 «РЕЙТИНГ»")
	# Nothing of the hero's: a blow, a shot, straight on his hurtbox or his health.
	var rating := host.health.hp
	host.hurtbox.take_hit(HitInfo.make(500.0, HitInfo.KIND_MELEE, _scene.get(&"player")))
	host.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_DRUM, _scene.get(&"player")))
	check_near(host.health.hp, rating, "§8яе.2 the hero's blows and shots: no damage")
	check_eq(host.hurtbox.collision_layer, 0, "§8яе.2 no hurtbox in the world: blows go through")
	check_eq(host.wave, 1, "§8яе.2 wave 1")
	check_eq(host.copies.size(), 1, "one copy")
	check_near(host.copies[0].strength, 0.5, "§8яе.3 x0.5")
	var news := StudioRoom.news_of(arena)
	var counts: Array[int] = []
	for wave in 3:
		var alive := host.copies.duplicate()
		counts.append(alive.size())
		for copy: HostCopy in alive:
			_kill(copy)
		await physics_frames(2)
		if wave < 2:
			check(news != null and not news.shown.is_empty(), "§8яе.2 the news after wave %d: «%s»" % [wave + 1, news.shown if news != null else ""])
			for i in 120:
				if host.wave == wave + 2:
					break
				await physics_frames(1)
	check_eq(counts, [1, 1, 2] as Array[int], "§8яе.2 the copies 1 + 1 + 2")
	check_eq(host.killed, 4, "four killed")
	await physics_frames(3)
	check(host.is_fallen(), "§8яе.2 four copies: his fall")
	check_eq(director.state, RunDirector.State.VICTORY, "the arena won")
	await seconds(0.3)
	var end_screen := (_scene.get(&"overlay") as RunOverlay).end_screen
	check(end_screen.is_open() and end_screen.get_text().contains(Strings.of(EndScreen.TITLE_HOST)), "§8яе «ЭФИР ОКОНЧЕН» (no shelter): %s" % end_screen.get_text().get_slice("\n", 0))
	check_eq(MetaStore.passes(), passes, "no pass counted")
	return true


## The rating: each copy killed -25 of it.
func test_a_copy_killed_takes_25_off_the_rating() -> bool:
	var director := await _studio()
	var host := director.host()
	if host == null or host.copies.is_empty():
		check(false, "control: the Host and his copy")
		return true
	_kill(host.copies[0])
	await physics_frames(2)
	check_near(host.health.hp, 75.0, "§8яе.2 -25")
	check_near((_scene.get(&"overlay") as RunOverlay).hud.get_boss_bar().value, 75.0, "the bar 75 %")
	return true


## A copy at the hero: the windup 0.4 s (a red sweep), then the hero's three
## blows at his interval, his damage x its strength.
func test_a_copy_s_windup_and_series() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.global_position = Vector3.ZERO
	var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
	copy.strength = 0.75
	copy.setup(player, null)
	add_node(copy)
	copy.global_position = Vector3(0.0, 0.0, -1.5)
	await physics_frames(2)
	var hp := player.health.hp
	var taken: Array[float] = []
	player.health.damaged.connect(func(hit: HitInfo) -> void: taken.append(hit.amount))
	for i in 120:
		if copy.series_done >= 1:
			break
		await physics_frames(1)
	check_near(copy.first_blow_after, 0.4, "§8яе.3 the windup 0.4 s", 0.05)
	check_eq(taken.size(), 3, "§8яе.3 the hero's three blows")
	if taken.size() == 3:
		check_near(taken[0], HostCopy.hero(&"fists/damage") * 0.75, "his damage x0.75")
		check_near(taken[2], HostCopy.hero(&"fists/finisher_damage") * 0.75, "his finisher x0.75")
	check(player.health.hp < hp, "control: hurt")
	return true


## §8яе.1: the ramp is a wall of the world - the hero's dash and a flung copy stop at it.
func test_the_ramp_holds_the_dash_and_a_flung_copy() -> bool:
	var director := await _studio()
	var arena := _scene.get(&"arena") as Arena
	var player: Player = _scene.get(&"player")
	var front := StudioRoom.RAMP.end.y
	player.call(&"teleport", arena.to_global(Vector3(2.0, 0.0, front + 1.2)))
	await physics_frames(2)
	player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	Input.action_press(&"move_up")
	Input.action_press(&"dash")
	await physics_frames(3)
	Input.action_release(&"dash")
	await physics_frames(30)
	Input.action_release(&"move_up")
	var local := arena.to_local(player.global_position)
	check(local.z < front + 0.7, "control: he came up to the ramp: z %.2f" % local.z)
	check(local.z > front - 0.05, "§8яе.1 the dash held by the ramp: z %.2f, the ramp's front %.2f" % [local.z, front])
	var host := director.host()
	if host != null and not host.copies.is_empty():
		var copy := host.copies[0]
		copy.global_position = arena.to_global(Vector3(-2.0, 0.0, front + 1.0))
		copy.apply_knockback(Vector3(0.0, 0.0, -16.0))
		await physics_frames(40)
		var copy_z := arena.to_local(copy.global_position).z
		check(copy_z < front + 0.7, "control: the copy flew up to it: z %.2f" % copy_z)
		check(copy_z > front - 0.05, "§8яе.1 a flung copy held by it: z %.2f" % copy_z)
	return true


## F1 «Арена Ведущего»: the knob on, a new run asked.
func test_f1_s_button_starts_the_arena() -> bool:
	var director := RunDirector.new()
	add_node(director)
	var asked: Array[int] = []
	director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	var hud := DebugHud.new()
	add_node(hud)
	await frames(1)
	hud.host_arena()
	check_near(Tuning.f(&"run/start_at_host", 0.0), 1.0, "§8яе.0 the knob on")
	check_eq(asked.size(), 1, "a new run asked")
	Tuning.set_value(&"run/start_at_host", 0.0)
	return true


## The lead (§8яе.3): no teal on a copy anywhere - its model flat cold white, an
## enemy's spot; nothing under it in the hero's colour.
func test_no_teal_on_a_copy() -> bool:
	var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
	copy.setup(null, null)
	add_node(copy)
	await frames(2)
	var look := copy.visual.get_node(^"Look") as CopyLook
	# The art's guard must not hide a broken look: with the hero's model there, it is on.
	if ArtModel.models_on() and ResourceLoader.exists(ArtModel.character_path(&"hero")):
		check(look.has_model(), "control: the hero's model on the copy")
	if look.has_model():
		check(not look.whites.is_empty(), "control: its own whites")
		for white in look.whites:
			check_eq(white.get_shader_parameter(&"use_texture"), false, "§8яе.3 no texture: none of his teal")
			var colour: Color = white.get_shader_parameter(&"albedo_color")
			check(colour.s < 0.15, "a cold white: %s" % colour)
		check(look.spot_color == CharacterVisual.SPOT_COLOR_ENEMY, "an enemy's spot")
	var teal := Palette.HERO
	for node in copy.find_children("*", "", true, false):
		var colours: Array[Color] = []
		if node is Decal:
			colours.append((node as Decal).modulate)
		if node is MeshInstance3D and (node as MeshInstance3D).material_override is StandardMaterial3D:
			colours.append(((node as MeshInstance3D).material_override as StandardMaterial3D).albedo_color)
		if node is Light3D:
			colours.append((node as Light3D).light_color)
		for colour in colours:
			var near_teal := absf(colour.h - teal.h) < 0.06 and colour.s > 0.3
			check(not near_teal, "§8яе.3 no teal: %s %s" % [node.name, colour])
	return true
