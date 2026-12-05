## Acceptance, rules 8c.16g (8451e03; the eye's pass: game-developer's 819f32d and
## 4cc7fc6, game-developer2's bbba7a7). The boss's phases are test_qa_boss's.
## - the blindness after the cursed shot: a dark of 0.85 (`glitch/blind_alpha`), not
##   black, the hero with his spot seen through it;
## - the charge on the hero: a halo of about 0.35 m round the fist, a flash as the drum
##   charges; the loop's hint «ПКМ — удар и выстрел»;
## - a blow on the armour or the shield: «БРОНЯ» / «ЩИТ» over the enemy 0.6 s, the
##   first time a run «БРОНЯ: бей выстрелом» / «ЩИТ: выстрел или сзади»;
## - the screen's stripes at 70+ half as thick (13 px, were 26); at the boss the
##   glitches x0.5;
## - the shot's line never on the boss's name.
##
## The code: BlindOverlay (color, hole()), DrumLoop (halos(), is_flaring()), Guards'
## words (Label3D over the enemy), PsychosisLoop (strength(), the stripes), ShotCaption
## (height_share()). Until the code holds `const HALO_RADIUS` (bbba7a7), PENDING.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 2.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"brute/hp": 100000.0,
	&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
}

var _centre := Vector3.ZERO


func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)


func _of(class_name_: StringName) -> Node:
	for node in main.find_children("*", "", true, false):
		if node.get_script() != null and node.get_script().get_global_name() == class_name_:
			return node
	return null


## The words over `enemy` shown now (its Label3D).
static func _words(enemy: Node) -> Array:
	var out: Array = []
	if not is_instance_valid(enemy):
		return out
	for node in enemy.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and label.text != "":
			out.append(label.text)
	return out


## The blindness of a cursed shot: 0.85 dark, the hole over the hero.
func test_the_blindness_lets_the_hero_through() -> bool:
	if not awaits_text("const HALO_RADIUS", "rules 8c.16g: the blindness"):
		return true
	await _setup(10901)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	drum.install(1, &"kinetic")
	await physics_frames(2)
	for k in 4:
		await _ready_drum()
		if drum.drum.shot_chamber(true) == 6:
			break
		await tap(&"drum_click")
		await game_seconds(0.5)
	await _ready_drum()
	check_eq(drum.drum.shot_chamber(true), 6, "control: the cursed chamber under the hammer")
	await tap(&"grab")
	await game_seconds(0.4)
	var blind := _of(&"BlindOverlay") as ColorRect
	check(blind != null and blind.visible, "§8c.11 the blindness after the cursed shot")
	if blind != null and blind.visible:
		check_near(blind.color.a, 0.85, "§8c.16g a dark of 0.85, not black", 0.005)
		var hole: Dictionary = blind.call(&"hole")
		var camera := player.get_viewport().get_camera_3d()
		var hero_at := camera.unproject_position(player.global_position + Vector3.UP * 0.8)
		var scale := blind.size / player.get_viewport().get_visible_rect().size
		var expect := hero_at * scale - blind.get_global_rect().position
		var radius := float(hole.get("radius", 0.0))
		check(radius > 0.0, "§8c.16g a hole in the dark: %s" % [hole])
		check((hole.get("at", Vector2.INF) as Vector2).distance_to(expect) <= maxf(radius * 0.25, 4.0), "§8c.16g the hole over the hero: %s, the hero at %s" % [hole, expect])
	await finish()
	return true


## The halo of the fist about 0.35 m, a flash as the drum charges; the loop's hint.
func test_the_halo_the_flash_and_the_hint() -> bool:
	if not awaits_text("const HALO_RADIUS", "rules 8c.16g: the halo and the hint"):
		return true
	await _setup(10902)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	drum.install(2, &"chain")
	await physics_frames(2)
	var loop := _of(&"DrumLoop")
	check(loop != null and loop.has_method(&"halos"), "control: the fists' halo")
	if loop != null and loop.has_method(&"halos"):
		var sizes: Array = []
		for halo: Node in loop.call(&"halos"):
			for mesh in ([halo] if halo is MeshInstance3D else halo.find_children("*", "MeshInstance3D", true, false)):
				var inst := mesh as MeshInstance3D
				if inst.mesh is QuadMesh:
					sizes.append((inst.mesh as QuadMesh).size.x * 0.5)
				elif inst.mesh != null:
					sizes.append(inst.mesh.get_aabb().size.x * 0.5)
		check(not sizes.is_empty() and sizes.all(func(r: float) -> bool: return absf(r - 0.35) <= 0.05), "§8c.16g a halo of about 0.35 m round each fist: %s" % [sizes])
		# Charge it: the flash with the drum's ready, gone in 0.3 s.
		await _ready_drum()
		await tap(&"drum_click")
		await game_seconds(0.5)
		check(not drum.is_ready(), "control: the drum recharges")
		drum.advance(drum.cooldown_left() + 0.001)
		await physics_frames(1)
		check(bool(loop.call(&"is_flaring")), "§8c.16g a flash as the drum charges")
		await game_seconds(0.4)
		check(not bool(loop.call(&"is_flaring")), "§8c.16g the flash short (0.3 s)")
	var texts := visible_texts(overlay)
	var hint := ""
	for text in texts:
		if text.contains("ПКМ"):
			hint = text
	# Rules 8d.20 (task 13) words it anew once its interface is in: «сильный удар / выстрел».
	var words := "ПКМ — сильный удар / выстрел" if code_holds("провернуть камору") else "ПКМ — удар и выстрел"
	check(hint.contains(words), "§8c.16g/§8d.20 the loop's hint «%s»: «%s»" % [words, hint])
	check(not hint.contains("захват"), "§8c.16g no grab in the loop's hint")
	await finish()
	return true


## A blow on the armour: «БРОНЯ: бей выстрелом» the first time a run, then «БРОНЯ»;
## 0.6 s. The shield: «ЩИТ: выстрел или сзади», then «ЩИТ».
func test_the_armour_and_the_shield_say_so() -> bool:
	if not awaits_text("const HALO_RADIUS", "rules 8c.16g: «БРОНЯ» / «ЩИТ»"):
		return true
	await _setup(10903)
	# The drum out of charge: the fists only.
	drum.install(2, &"chain")
	await _enemy(&"creep", _centre + Vector3.LEFT * 8.0)
	await _ready_drum()
	await tap(&"drum_click")
	await game_seconds(0.5)
	var brute := await _enemy(&"brute", _centre + Vector3.RIGHT * 1.7)
	var said: Array = []
	for i in 2:
		brute.global_position = _centre + Vector3.RIGHT * 1.7
		brute.clear_knockback()
		place_player(_centre)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		await tap(&"punch")
		var shown := -1.0
		var gone := -1.0
		var text := ""
		for tick in 90:
			await physics_frames(1)
			var words := _words(brute)
			if shown < 0.0 and not words.is_empty():
				shown = clock.now
				text = words[0]
			elif shown > 0.0 and words.is_empty():
				gone = clock.now
				break
		said.append(text)
		if shown > 0.0 and gone > 0.0:
			check_near(gone - shown, 0.6, "§8c.16g the word over him 0.6 s", 3.0 * TICK)
		await game_seconds(0.5)
	check_eq(said, ["БРОНЯ: бей выстрелом", "БРОНЯ"], "§8c.16g the first blow on the armour a run says what breaks it, then «БРОНЯ»")
	brute.queue_free()
	# The shield: an elite facing the hero.
	var elite: Enemy = ROLE_SCENES[&"creep"].instantiate()
	elite.setup(null, arena.nav)
	elite.make_elite()
	elite.call(&"give_shield")
	elite.position = _centre + Vector3.RIGHT * 1.5
	waves.add_child(elite)
	waves.call(&"_track", elite)
	var until := clock.now + 1.5
	while not elite.is_active() and clock.now < until:
		await physics_frames(1)
	var shield_said: Array = []
	for i in 2:
		elite.global_position = _centre + Vector3.RIGHT * 1.5
		elite.clear_knockback()
		elite.face(Vector3.LEFT)
		place_player(_centre)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		await tap(&"punch")
		var text := ""
		for tick in 40:
			await physics_frames(1)
			var words := _words(elite)
			if not words.is_empty():
				text = words[0]
				break
		shield_said.append(text)
		await game_seconds(0.8)
	check_eq(shield_said, ["ЩИТ: выстрел или сзади", "ЩИТ"], "§8c.16g the first blow on a shield a run says what breaks it, then «ЩИТ»")
	await finish()
	return true


## The stripes at 70+ no thicker than 13 px (were 26); at the boss the glitches x0.5.
func test_the_stripes_thinner_and_halved_at_the_boss() -> bool:
	if not awaits_text("const HALO_RADIUS", "rules 8c.16g: the stripes"):
		return true
	await _setup(10904)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	var loop := tree.get_first_node_in_group(&"psychosis_loop")
	drum.call(&"set_psychosis_total", 75.0)
	var thickest := 0.0
	var until := clock.now + 6.0
	while clock.now < until:
		await physics_frames(1)
		for node in loop.find_children("*", "ColorRect", true, false):
			var stripe := node as ColorRect
			if stripe.is_visible_in_tree() and stripe.size.y < 100.0:
				thickest = maxf(thickest, stripe.size.y)
	check(thickest > 0.0, "control: stripes at 75")
	check(thickest <= 13.0 + 0.01, "§8c.16g the stripes at 70+ half as thick: %.1f px at most 13" % thickest)
	var alone := float(loop.call(&"strength"))
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = _centre + Vector3.FORWARD * 6.0
	waves.add_child(boss)
	waves.call(&"_track", boss)
	await physics_frames(3)
	check_near(float(loop.call(&"strength")), alone * 0.5, "§8c.16g at the boss the glitches x0.5", 0.001)
	await finish()
	return true


## The shot's line off the boss's name: her name on the line's own height - the line
## goes elsewhere, 0.12 of the screen off her name.
func test_the_shot_caption_keeps_off_her_name() -> bool:
	if not awaits_text("const HALO_RADIUS", "rules 8c.16g: the caption and her name"):
		return true
	await _setup(10905)
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(null, arena.nav)
	boss.position = _centre + Vector3.FORWARD * 4.0
	waves.add_child(boss)
	waves.call(&"_track", boss)
	await physics_frames(5)
	var caption := _of(&"ShotCaption")
	check(caption != null, "control: the shot's line")
	if caption == null:
		await finish()
		return true
	var camera := player.get_viewport().get_camera_3d()
	var screen := player.get_viewport().get_visible_rect().size
	# Her name onto the line's own height (0.3): she is moved from north to south of
	# the hero till it is there.
	var name_share := -1.0
	for step in 64:
		boss.global_position = _centre + Vector3.FORWARD * (8.0 - step * 0.25)
		await physics_frames(1)
		var word := boss.get_node_or_null(^"Word") as Node3D
		var at := word.global_position if word != null else boss.global_position + Vector3.UP * 2.5
		name_share = camera.unproject_position(at).y / screen.y
		if absf(name_share - 0.3) < 0.03:
			break
	check(absf(name_share - 0.3) < 0.05, "control: her name at the line's height (%.2f)" % name_share)
	await _enemy(&"creep", _centre + Vector3.LEFT * 6.0)
	await _ready_drum()
	await tap(&"grab")
	await game_seconds(0.4)
	var share := float(caption.call(&"height_share"))
	check(absf(share - name_share) >= 0.12 - 0.001, "§8c.16g the shot's line off her name: the line at %.2f, her name at %.2f" % [share, name_share])
	check(share > name_share, "§8c.16g the line goes below her name (%.2f under %.2f)" % [share, name_share])
	await finish()
	return true
