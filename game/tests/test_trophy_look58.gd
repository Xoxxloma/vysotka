## Task 58 (task 56's tail; the author after build task-55: «цепи которая связывает
## врагов не видно вообще», of the rule «по механике ок»): how the trophies are seen.
## - «Сцепка» (§8яф.14: links of steel with a cold white sheen between the coupled, a
##   flare on each a share landed on): a link between each two coupled ones, a cuff of
##   links on the floor round every coupled one - one alone too - showing its time
##   left; a share flares the ones that took it, not the one struck; steel, white and
##   a dark ink only (no red, teal or violet); the materials kept for the game.
## - «Горячий цех» (§8яф.18: the hero's billet, no red circle): white-hot, not the
##   Brigade's orange, nowhere red; a thin cold white ring of its blow's 2 m where it
##   lands; sparks trailing it in flight, none once it lies.
## - «Перекур» (§8яф.14: the owed share a pale stretch on the health bar): the stretch
##   past his health as long as what is owed, gone when paid or lost; given back,
##   the stretch it filled flares.
## - The sounds from those there are (no new files): the billet's throw, the glitch
##   of «Рассинхрон».
## - Engineering §7: the chain's and the billet's materials drawn once under the
##   floor by the room's build (warm()), the same ones the fight then wears.
extends TestCase

const SOURCE := &"test_trophy_look58"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CHAIN := preload("res://drum/coupling_look.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _effects: ModuleEffects
var _sounds: Array[StringName] = []


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	Upgrades.clear()
	if Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		node.queue_free()


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_sounds.append(id)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z; the rewards' drum as Stage.add_drum lays it,
## `ids` in their slots; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_trophies = rig.trophies
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 58
	_controller.setup(rng)
	_controller.combat_active = true
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	_sounds = []
	if not Events.sfx.is_connected(_on_sfx):
		Events.sfx.connect(_on_sfx)


func _creep(at: Vector3, hp: float = 5000.0, scene: PackedScene = CREEP_SCENE) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _dash() -> void:
	check(_player.dash_toward(AHEAD), "control: his dash")
	await seconds(0.3)


func _chain() -> Node:
	return _trophies.find_child("ChainLook", false, false)


func _links() -> Array[Node]:
	return _effects.find_children("Coupling*", "MeshInstance3D", false, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


## No signal colour in `color`: not red (the enemies'), not teal (the hero's), not
## violet (the glitch's) - grey, white, the dark, or a hue far from them.
func _no_signal(color: Color, what: String) -> void:
	var grey := color.s < 0.2 or color.v < 0.15
	var red := color.h < 0.06 or color.h > 0.94
	var teal := color.h > 0.42 and color.h < 0.55
	var violet := color.h > 0.7 and color.h < 0.88
	check(grey or not (red or teal or violet), "%s: no red, teal or violet - %s (h %.2f s %.2f)" % [what, color, color.h, color.s])


func test_coupling_one_alone_wears_a_cuff_two_a_link_between_them() -> bool:
	_stage([&"coupling"])
	var first := _creep(Vector3(0.0, 0.0, -1.6))
	var far := _creep(Vector3(0.0, 0.0, -9.0))
	await physics_frames(3)
	await _dash()
	check_eq(_trophies.coupled(), [first] as Array[Node3D], "control: one coupled")
	var chain := _chain()
	check(chain != null, "«Сцепка»'s look under the trophies")
	if chain == null:
		return true
	check(_links().is_empty(), "§8яф.14 one alone: no link")
	var cuff := chain.call(&"cuff_of", first) as MeshInstance3D
	check(cuff != null and cuff.is_inside_tree(), "task 58: one alone is seen coupled all the same - a cuff of links round it")
	check(chain.call(&"cuff_of", far) == null, "the one not coupled: none")
	if cuff != null:
		await physics_frames(2)
		check(Enemy.flat_distance(cuff.global_position, first.global_position) < 0.05 and cuff.global_position.y < 0.2, "the cuff on the floor under it: %s" % cuff.global_position)
		var left := float(cuff.get_instance_shader_parameter(&"left"))
		check(left > 0.6 and left <= 1.0, "its ring drawn over its time left - most of the 4 s: %.2f" % left)
		_trophies.advance(2.0)
		await physics_frames(1)
		var later := float(cuff.get_instance_shader_parameter(&"left"))
		check(later < left - 0.3 and later > 0.2, "two seconds on: half of it - %.2f" % later)
	# A second one: a link between the two, a cuff each (his dash back first).
	var second := _creep(Vector3(0.4, 0.0, -1.6))
	_player.global_position = Vector3.ZERO
	await seconds(0.8)
	await _dash()
	check_eq(_trophies.coupled().size(), 2, "control: two coupled")
	await physics_frames(2)
	var links := _links()
	check_eq(links.size(), 1, "§8яф.14 a link between the two")
	check(chain.call(&"cuff_of", second) != null, "a cuff on the second too")
	if links.size() == 1:
		var link := links[0] as MeshInstance3D
		var middle := (Enemy.flat(first.global_position) + Enemy.flat(second.global_position)) * 0.5
		check(Enemy.flat_distance(link.global_position, middle) < 0.05, "the link between them: %s, their middle %s" % [link.global_position, middle])
		# The author on the sheet: «цепь очень большая - ее уменьшить бы процентов на 25-30» (0.9 m, 0.42 m before).
		check(link.global_position.y > 0.55 and link.global_position.y < 0.75, "low, about 0.65 m: %.2f m" % link.global_position.y)
		var wide := float((link.material_override as ShaderMaterial).get_shader_parameter(&"width"))
		check(wide > 0.26 and wide < 0.34, "about 0.3 m across, a quarter and more under the 0.42 the author found too big: %.2f" % wide)
		check(link.material_override == CHAIN.link_material(), "the links' one material")
	# The trophy gone: all gone.
	Events.door_taken.emit(Door.KIND_NEXT)
	await physics_frames(2)
	check(_links().is_empty() and chain.call(&"cuff_of", first) == null and chain.call(&"cuff_of", second) == null, "a door: no link, no cuff")
	return true


func test_coupling_a_share_flares_those_that_took_it_not_the_one_struck() -> bool:
	_stage([&"coupling"])
	var first := _creep(Vector3(0.0, 0.0, -1.6))
	var second := _creep(Vector3(0.6, 0.0, -2.6))
	var third := _creep(Vector3(-0.6, 0.0, -3.2))
	await physics_frames(3)
	await _dash()
	check_eq(_trophies.coupled().size(), 3, "control: three coupled")
	var chain := _chain()
	if chain == null:
		check(false, "«Сцепка»'s look under the trophies")
		return true
	check_near(float(chain.call(&"surge_of", second)), 0.0, "control: no flare before a blow")
	first.hurtbox.take_hit(PlayerDamage.hit(100.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, &""))
	check(float(chain.call(&"surge_of", second)) > 0.9 and float(chain.call(&"surge_of", third)) > 0.9, "§8яф.14 a flare on each a share landed on")
	check_near(float(chain.call(&"surge_of", first)), 0.0, "not on the one struck: it took the blow itself")
	await physics_frames(2)
	var cuff := chain.call(&"cuff_of", second) as MeshInstance3D
	check(cuff != null and float(cuff.get_instance_shader_parameter(&"surge")) > 0.3, "its cuff flares white")
	await seconds(0.5)
	check_near(float(chain.call(&"surge_of", second)), 0.0, "the flare is short", 0.01)
	return true


func test_coupling_steel_white_and_ink_no_signal_colour_and_its_materials_kept() -> bool:
	for material: ShaderMaterial in [CHAIN.link_material(), CHAIN.cuff_material()]:
		for key: StringName in [&"steel", &"sheen", &"ink_color"]:
			var color: Variant = material.get_shader_parameter(key)
			check(color is Color, "control: its %s a colour" % key)
			if color is Color:
				_no_signal(color as Color, "the chain's %s" % key)
	var sheen := CHAIN.link_material().get_shader_parameter(&"sheen") as Color
	var ink := CHAIN.link_material().get_shader_parameter(&"ink_color") as Color
	check(Palette.luminance(sheen) > 0.8 and Palette.luminance(ink) < 0.08, "a white sheen to read on a dark floor, a dark ink on a light one: %.2f / %.2f" % [Palette.luminance(sheen), Palette.luminance(ink)])
	check(CHAIN.link_material().shader == CHAIN.cuff_material().shader, "the links and cuffs one shader - one compile")
	check(CHAIN.link_material() == CHAIN.link_material(), "engineering §7: the material kept, not made a link")
	return true


func test_hot_shop_the_billet_reads_as_his_white_hot_a_white_ring_sparks_trailing() -> bool:
	_stage([&"hot_shop"])
	var target := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	var billet := HotBillet.new().setup(_player, Vector3(2.0, 0.0, 0.0), target.global_position, 0.6, 2.0, 70.0, 8.0)
	add_node(billet)
	await physics_frames(2)
	var bar := billet.find_child("Bar", true, false) as MeshInstance3D
	var glow := bar.material_override as StandardMaterial3D if bar != null else null
	check(glow != null, "control: its bar")
	if glow != null:
		_no_signal(glow.albedo_color, "the billet's steel")
		check(glow.albedo_color != BrigadeBillet.HOT, "§8яф.18 not the Brigade's orange bar: his own")
		check(glow.albedo_color.h > 0.08 and glow.albedo_color.h < 0.18 and glow.albedo_color.s < 0.4, "white-hot: a pale yellow-white, far from red - %s" % glow.albedo_color)
		check(glow.emission_energy_multiplier > 1.5, "glowing")
	check(billet.find_child("Telegraph", true, false) == null, "§8яф.18 no red circle")
	var ring := billet.find_child("Ring", true, false) as Node3D
	check(ring != null, "task 58: a ring on the floor where it lands")
	if ring != null:
		check(Enemy.flat_distance(ring.global_position, target.global_position) < 0.05 and ring.global_position.y < 0.2, "at its spot, on the floor: %s" % ring.global_position)
		for part in ring.get_children():
			var mesh := part as MeshInstance3D
			var torus := mesh.mesh as TorusMesh if mesh != null else null
			var look := mesh.material_override as StandardMaterial3D if mesh != null else null
			check(torus != null and look != null, "control: its ring %s" % part.name)
			if torus != null and look != null:
				_no_signal(look.albedo_color, "the ring's %s" % part.name)
				check(absf((torus.outer_radius + torus.inner_radius) * 0.5 - 2.0) < 0.15, "its %s round its blow's 2 m: %.2f-%.2f" % [part.name, torus.inner_radius, torus.outer_radius])
		var line := ring.find_child("Line", false, false) as MeshInstance3D
		if line != null:
			check(Palette.luminance((line.material_override as StandardMaterial3D).albedo_color) > 0.8, "its line cold white")
			check(line.transparency < 0.9, "seen while it flies: %.2f" % line.transparency)
	var trail := billet.find_child("Trail", true, false) as CPUParticles3D
	check(trail != null and trail.emitting, "sparks trailing it in flight")
	await seconds(0.75)
	check(billet.is_landed(), "control: landed")
	check(trail == null or not trail.emitting, "lying: no more trail")
	return true


func test_sounds_of_the_throw_and_the_glitch_from_files_there_are() -> bool:
	for id: StringName in [&"hot_shop_throw", &"desync_hit"]:
		var paths := SfxPlayer.paths_of(id)
		var there := 0
		for path in paths:
			if ResourceLoader.exists(path):
				there += 1
		check(there >= 2, "task 58: %s sounds by files there are (%d of %s)" % [id, there, paths])
		check(SfxPlayer.LEVEL_TABLE.LEVELS.has(id), "%s has its level (tools/audio/levels.py)" % id)
		check(SfxPlayer.entry(id)[2] == AudioBuses.WORLD, "%s the hero's thing in the world: the world's bus" % id)
	# The throw sounds as a phantom's billet goes.
	_stage([&"hot_shop"])
	var phantom := _creep(Vector3(6.0, 0.0, 0.0), 20.0, Phantom.scene(false))
	_creep(Vector3(6.0, 0.0, -4.0))
	await physics_frames(3)
	check(Phantom.is_phantom(phantom), "control: a phantom")
	phantom.hurtbox.take_hit(PlayerDamage.hit(100000.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, &""))
	check(phantom.health.is_dead(), "control: the hero killed it")
	check_eq(_sounds.count(&"hot_shop_throw"), 1, "§8яф.18 the billet thrown: its sound")
	return true


func test_smoke_break_the_owed_share_a_pale_stretch_on_the_health_arc() -> bool:
	_stage([&"smoke_break"])
	var arc := HudDial.HealthArc.new()
	arc.size = Vector2(HudDial.SIDE, HudDial.SIDE)
	add_node(arc)
	var health := _player.get_node(^"Health") as Health
	arc.max_value = health.max_hp
	arc.value = health.hp
	var creep := _creep(Vector3(2.0, 0.0, 0.0))
	await physics_frames(3)
	check_near(arc.owed_share(), 0.0, "control: nothing owed, no stretch")
	health.apply_hit(HitInfo.make(40.0, HitInfo.KIND_CONTACT))
	arc.value = health.hp
	await physics_frames(2)
	check_near(arc.owed, 10.0, "§8яф.14 the arc knows what is owed: a quarter of 40")
	check_near(arc.owed_share(), 10.0 / health.max_hp, "the stretch past his health as long as what is owed")
	check(arc.owed_left > 3.0 and arc.owed_left <= 4.0, "and its 4 s: %.2f left" % arc.owed_left)
	# Everybody away: it comes back - the stretch it filled flares, the stretch gone.
	creep.global_position = Vector3(6.0, 0.0, 0.0)
	_trophies.advance(0.1)
	arc.value = health.hp
	await physics_frames(2)
	check_near(arc.owed_share(), 0.0, "paid: no stretch left")
	check(arc.flare() > 0.5, "given back, the stretch flares")
	check(arc.returned.y - arc.returned.x > 9.9 and arc.returned.y <= health.hp + 0.01, "the stretch the health filled: %s" % arc.returned)
	await seconds(0.6)
	check_near(arc.flare(), 0.0, "for a moment")
	# Lost: gone with no flare.
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_CONTACT))
	for step in 41:
		_trophies.advance(0.1)
	await physics_frames(2)
	check_near(arc.owed_share(), 0.0, "lost: gone")
	check_near(arc.flare(), 0.0, "and nothing flares")
	return true


func test_warm_draws_the_chain_and_the_billet_once_under_the_floor() -> bool:
	_stage([])
	var holder := Node3D.new()
	add_node(holder)
	# The once-a-game flag reset for the test (a run before may have warmed them).
	(CHAIN as GDScript).set(&"_warmed", false)
	(load("res://drum/hot_billet.gd") as GDScript).set(&"_warmed", false)
	CHAIN.warm(holder, Vector3.ZERO)
	HotBillet.warm(holder, Vector3.ZERO)
	var chain_warm := holder.find_child("ChainWarmup", false, false) as Node3D
	var billet_warm := holder.find_child("BilletWarmup", false, false) as Node3D
	check(chain_warm != null and billet_warm != null, "engineering §7: both drawn by the room's build")
	if chain_warm == null or billet_warm == null:
		return true
	check(chain_warm.global_position.y < -3.0 and billet_warm.global_position.y < -3.0, "under the floor")
	var worn: Array[Material] = []
	for node in chain_warm.find_children("*", "GeometryInstance3D", true, false) + billet_warm.find_children("*", "GeometryInstance3D", true, false):
		worn.append((node as GeometryInstance3D).material_override)
	check(worn.has(CHAIN.link_material()) and worn.has(CHAIN.cuff_material()), "the chain's materials the fight wears")
	check(worn.has(HotBillet.hot_material()), "the billet's hot steel the fight's")
	CHAIN.warm(holder, Vector3.ZERO)
	check_eq(holder.find_children("ChainWarmup*", "", false, false).size(), 1, "once a game")
	await seconds(0.3)
	check(not is_instance_valid(chain_warm) or chain_warm.is_queued_for_deletion(), "gone after its frames")
	return true


## «Таран-привод» (§8яф.13: the sweep's floor wet 5 s): a strong strike as often as it
## goes lays its sweeps one over another - the water must not darken to black where
## they lie over each other (task 58, frames in a window: six at once read as a black
## fan). A newer one round about the same spot takes over the look; the older still
## wets its floor. One elsewhere keeps its own.
func test_ram_drive_wet_floors_one_over_another_do_not_darken() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	var first := WetFloor.new().setup(Vector3.ZERO, Vector3.FORWARD, 4.0, 140.0, 5.0)
	holder.add_child(first)
	var aside := WetFloor.new().setup(Vector3(12.0, 0.0, 0.0), Vector3.FORWARD, 4.0, 140.0, 5.0)
	holder.add_child(aside)
	await physics_frames(2)
	check(first.is_look_shown() and aside.is_look_shown(), "control: two apart, both seen")
	var second := WetFloor.new().setup(Vector3(0.4, 0.0, 0.0), Vector3.RIGHT, 4.0, 140.0, 5.0)
	holder.add_child(second)
	await seconds(0.3)
	check(not first.is_look_shown() and first.seen() < 0.01, "the older one under the newer: unseen (%.2f)" % first.seen())
	check(second.is_look_shown() and second.seen() > 0.99, "the newer one seen whole")
	check(aside.is_look_shown() and aside.seen() > 0.99, "one elsewhere keeps its own")
	check(first.covers(Vector3(0.0, 0.0, -2.0)) and WetFloor.friction_scale(tree, Vector3(0.0, 0.0, -2.0)) < 0.99, "§8яф.13 the older still wets its floor")
	var water := first.get_node(^"Water") as MeshInstance3D
	var water_2 := second.get_node(^"Water") as MeshInstance3D
	check(water.material_override == water_2.material_override and water.material_override == WetFloor.water_material(), "engineering §7: one water material for all of them")
	return true
