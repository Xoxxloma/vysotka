## Rules §8яу.32 (task 50; the critic's 50b, the author: «сразу делай»): the looks of
## the two long-range chambers, before their mechanics (game-developer's slice 2).
## «Гиперболоид» (`rail`, the rules' «Рельса»): a thin amber beam with a bright
## core and sparks along its line, up to
## 18 m, 1.2 m wide, at once, its trace on the floor 0.35 s. «Гарпун»: an amber
## cable with a hook - it flies to a point up to 14 m off, holds on and is seen
## while it pulls the enemy to the hero, then it is gone. Amber is the technics'
## (art bible §2.7), white the heat; no red, teal, violet or the three's gold.
## Engineering §7: every kind of material they draw is kept for the game.
extends TestCase

const RAIL := preload("res://drum/rail_look.gd")
const HARPOON := preload("res://drum/harpoon_look.gd")
const REACH_FX := preload("res://drum/reach_fx.gd")
const COLOURS := "res://tests/qa/test_qa_colors.gd"
## The rules' numbers (§8яу.32): the rail's length and width, the hook's reach, the pull.
const RAIL_LENGTH := 18.0
const RAIL_WIDTH := 1.2
const RAIL_WIDTH_OVERCLOCKED := 1.5
const RAIL_TRACE_SEC := 0.35
const HOOK_REACH := 14.0
const PULL_SPEED := 24.0

var _reached: Array[Vector3] = []


func _world() -> Node3D:
	var world := Node3D.new()
	world.name = "World"
	add_node(world)
	return world


func _on_reached(at: Vector3) -> void:
	_reached.append(at)


## The art bible's signal a colour reads as (QA's own bands), "" for none.
func _signal(color: Color) -> StringName:
	return (load(COLOURS) as GDScript).call(&"signal_of", color)


## An amber: the technics' orange (a hue of 0.05-0.11, saturated, lit) - QA's band.
static func _amber(color: Color) -> bool:
	return color.a >= 0.15 and color.s >= 0.5 and color.v >= 0.3 and color.h >= 0.05 and color.h <= 0.11


## Every colour drawn under `root`: its materials' albedo and emission, its
## particles' colours and ramps, its lights'.
func _colours(root: Node) -> Array[Color]:
	var out: Array[Color] = []
	for node in [root] + root.find_children("*", "", true, false):
		if node is GeometryInstance3D:
			var material := (node as GeometryInstance3D).material_override as BaseMaterial3D
			if material != null:
				out.append(Color(material.albedo_color, maxf(material.albedo_color.a, 1.0)))
				if material.emission_enabled:
					out.append(material.emission)
		if node is CPUParticles3D:
			var sparks := node as CPUParticles3D
			out.append(sparks.color)
			if sparks.color_ramp != null:
				for color in sparks.color_ramp.colors:
					out.append(Color(color, 1.0) if color.a > 0.0 else color)
		if node is Light3D:
			out.append((node as Light3D).light_color)
	return out


## What makes a material's shader (a StandardMaterial3D's modes and flags).
static func _kind(material: Material) -> String:
	var base := material as BaseMaterial3D
	if base == null:
		return material.get_class()
	return var_to_str([base.transparency, base.shading_mode, base.blend_mode, base.cull_mode, base.billboard_mode, base.vertex_color_use_as_albedo, base.albedo_texture != null, base.emission_enabled, base.disable_receive_shadows, base.metallic > 0.0])


func _materials(root: Node) -> Array[Material]:
	var out: Array[Material] = []
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var material := (node as GeometryInstance3D).material_override
		if material != null:
			out.append(material)
	return out


## §8яу.32: the beam runs from the hero's hand along his aim to its end (18 m), level
## at his fists' height; its trace lies on the floor over the whole hit width (1.2 m,
## 1.5 overclocked).
func test_the_rail_runs_from_the_hand_to_its_end() -> bool:
	var world := _world()
	var from := Vector3(2.0, 0.0, 1.0)
	var to := from + Vector3(0.6, 0.0, -0.8) * RAIL_LENGTH
	var holder := RAIL.spawn(world, from, to, RAIL_WIDTH)
	for part: String in ["Core", "Glow"]:
		var beam := holder.get_node_or_null(part) as Node3D
		check(beam != null, "the beam's %s is drawn" % part)
		if beam == null:
			continue
		var shape := beam.global_transform
		var far := shape.origin + shape.basis.z * 0.5
		var near := shape.origin - shape.basis.z * 0.5
		check(far.distance_to(Vector3(to.x, RAIL.HEIGHT, to.z)) < 0.05, "the %s reaches the aim's end 18 m off: %s" % [part, far])
		check(Vector2(near.x - from.x, near.z - from.z).length() <= 0.6, "the %s starts at the hero's hand: %s" % [part, near])
		check_near(far.y, near.y, "the %s runs level" % part, 0.01)
	var trace := holder.get_node_or_null(^"Trace") as Node3D
	check(trace != null, "its trace on the floor is drawn")
	if trace != null:
		check(trace.global_position.y < 0.2, "the trace lies on the floor: %.2f m" % trace.global_position.y)
		check_near(trace.global_basis.x.length(), RAIL_WIDTH, "the trace is the hit width across", 0.01)
		check(trace.global_basis.y.normalized().dot(Vector3.UP) > 0.99, "the trace lies flat")
	var wide := RAIL.spawn(world, from, to, RAIL_WIDTH_OVERCLOCKED)
	var wide_trace := wide.get_node_or_null(^"Trace") as Node3D
	if wide_trace != null:
		check_near(wide_trace.global_basis.x.length(), RAIL_WIDTH_OVERCLOCKED, "an overclocked rail's trace is its wider width", 0.01)
	return true


## §8яу.32: the shot is instant - the beam full at once, its core gone in a blink - and
## its afterglow, the trace on the floor, out in 0.35 s; then nothing is left.
func test_the_rail_is_instant_then_its_afterglow_fades() -> bool:
	var world := _world()
	var holder := RAIL.spawn(world, Vector3.ZERO, Vector3(0.0, 0.0, -RAIL_LENGTH), RAIL_WIDTH)
	var core := (holder.get_node(^"Core") as GeometryInstance3D).material_override as StandardMaterial3D
	var glow := (holder.get_node(^"Glow") as GeometryInstance3D).material_override as StandardMaterial3D
	var trace := (holder.get_node(^"Trace") as GeometryInstance3D).material_override as StandardMaterial3D
	check(core.albedo_color.a > 0.95, "at once: the core at its full: %.2f" % core.albedo_color.a)
	var full := glow.albedo_color.a
	check(full > 0.3, "at once: the glow is there: %.2f" % full)
	await seconds(0.2)
	check(core.albedo_color.a < 0.05, "0.2 s on: the core is gone: %.2f" % core.albedo_color.a)
	check(glow.albedo_color.a > 0.0 and glow.albedo_color.a < full * 0.6, "0.2 s on: the glow still there, fading: %.2f of %.2f" % [glow.albedo_color.a, full])
	check(trace.albedo_color.a > 0.0, "0.2 s on: the trace still on the floor: %.2f" % trace.albedo_color.a)
	await seconds(RAIL_TRACE_SEC - 0.2 + 0.06)
	check(glow.albedo_color.a < 0.01 and trace.albedo_color.a < 0.01, "past 0.35 s the glow and the trace are out: %.2f, %.2f" % [glow.albedo_color.a, trace.albedo_color.a])
	await seconds(0.6)
	check(not is_instance_valid(holder), "then nothing of it is left")
	return true


## §8яу.32: sparks along its line - the more of them the longer the beam; where it
## went through an enemy, a burst at the beam's height.
func test_the_rail_throws_sparks_along_its_line() -> bool:
	var world := _world()
	var long := RAIL.spawn(world, Vector3.ZERO, Vector3(0.0, 0.0, -RAIL_LENGTH), RAIL_WIDTH)
	var short := RAIL.spawn(world, Vector3.ZERO, Vector3(0.0, 0.0, -4.0), RAIL_WIDTH)
	var long_sparks := long.get_node_or_null(^"Sparks") as CPUParticles3D
	var short_sparks := short.get_node_or_null(^"Sparks") as CPUParticles3D
	check(long_sparks != null and short_sparks != null, "sparks off the beam")
	if long_sparks != null and short_sparks != null:
		check(long_sparks.amount > short_sparks.amount, "more sparks off a longer beam: %d against %d" % [long_sparks.amount, short_sparks.amount])
		check(long_sparks.emission_box_extents.z * 2.0 > RAIL_LENGTH * 0.9, "the sparks come off its whole line: %.1f m" % (long_sparks.emission_box_extents.z * 2.0))
		check(long_sparks.emitting, "they fly at once")
	var pierced := RAIL.pierce(world, Vector3(0.0, 0.0, -6.0))
	var burst := pierced.get_node_or_null(^"Burst") as CPUParticles3D
	check(burst != null and burst.emitting, "a burst where it went through an enemy")
	if burst != null:
		check(burst.global_position.distance_to(Vector3(0.0, RAIL.HEIGHT, -6.0)) < 0.05, "the burst at the beam's height on the enemy: %s" % burst.global_position)
	return true


## §8яу.32 and the art bible §2: amber with a white-hot core - no red (the enemies'),
## teal (the hero's), violet (the glitch's) or gold (the three's).
func test_the_rail_wears_amber_and_white_only() -> bool:
	var world := _world()
	RAIL.spawn(world, Vector3.ZERO, Vector3(0.0, 0.0, -RAIL_LENGTH), RAIL_WIDTH)
	RAIL.pierce(world, Vector3(0.0, 0.0, -5.0))
	var colours := _colours(world)
	check(colours.size() > 4, "control: its colours read: %d" % colours.size())
	var wrong := colours.filter(func(c: Color) -> bool: return _signal(c) != &"")
	check(wrong.is_empty(), "no signal's colour in the rail: %s" % [wrong.slice(0, 3)])
	check(colours.any(_amber), "the rail is amber")
	var core := ((world.find_child("Core", true, false) as GeometryInstance3D).material_override as StandardMaterial3D).albedo_color
	check(core.s < 0.2 and core.v > 0.9, "its core is a white heat: %s" % core)
	return true


## §8яу.32: the hook flies along the aim and stops where it was fired (the reach's end,
## a wall): it gets there in flight_sec() and says so once.
func test_the_hook_flies_out_and_stops_where_it_was_fired() -> bool:
	var world := _world()
	var hero := Node3D.new()
	world.add_child(hero)
	var point := Vector3(0.0, 0.0, -HOOK_REACH)
	_reached.clear()
	var look := HARPOON.fire(hero, point)
	look.connect(&"reached", _on_reached)
	check(look.get_parent() == world, "the look under the hero's world")
	var hand: Vector3 = look.call(&"hand_point")
	check((look.call(&"hook_position") as Vector3).distance_to(hand) < 0.05, "the hook leaves from the hand")
	check(hand.y > 0.8, "the hand is up at the fists: %.2f m" % hand.y)
	var flight := HARPOON.flight_sec(hand, point)
	check(flight > 0.05 and flight < 0.5, "it flies 14 m fast: %.2f s" % flight)
	await seconds(flight * 0.5)
	var half: Vector3 = look.call(&"hook_position")
	check(half.z < -2.0 and half.z > -HOOK_REACH + 1.0, "half way it is on its way: %s" % half)
	await seconds(flight * 0.5 + 0.04)
	check_eq(_reached.size(), 1, "it says once it got there")
	if not _reached.is_empty():
		check(Vector2(_reached[0].x - point.x, _reached[0].z - point.z).length() < 0.05, "it stopped where it was fired: %s" % _reached[0])
	var cable := look.get_node_or_null(^"Cable") as MeshInstance3D
	check(cable != null and cable.mesh != null and cable.mesh.get_surface_count() > 0, "the cable runs behind it")
	return true


## §8яу.32: a hook that hooked nobody does not stay: it comes back to the hand and is gone.
func test_a_hook_that_hooked_nobody_comes_back_and_is_gone() -> bool:
	var world := _world()
	var hero := Node3D.new()
	world.add_child(hero)
	var look := HARPOON.fire(hero, Vector3(0.0, 0.0, -10.0))
	await seconds(0.3)
	check(is_instance_valid(look) and bool(look.call(&"is_coming_back")), "having hooked nobody, it comes back")
	await seconds(0.5)
	check(not is_instance_valid(look), "back at the hand, it is gone")
	return true


## §8яу.32: hooked, it holds on to the enemy while it is pulled to the hero (24 m/s),
## the cable from the hand to the enemy all the way; let go, it is gone.
func test_hooked_it_holds_the_enemy_all_the_pull_then_goes() -> bool:
	var world := _world()
	var hero := Node3D.new()
	world.add_child(hero)
	var enemy := Node3D.new()
	world.add_child(enemy)
	enemy.global_position = Vector3(3.0, 0.0, -9.0)
	# As the mechanics are to use it (its header): typed by its preloaded script.
	var look := HARPOON.fire(hero, enemy.global_position) as HARPOON
	look.attach(enemy)
	check(look.is_flying(), "hooked at the shot: it still flies to it")
	await seconds(HARPOON.flight_sec(Vector3.ZERO, enemy.global_position) + 0.08)
	check(look.is_hooked(), "it holds on")
	var lag := 0.0
	var toward := -enemy.global_position.normalized()
	for _frame in 12:
		enemy.global_position += toward * PULL_SPEED / 60.0
		await physics_frames(1)
		lag = maxf(lag, (look.call(&"hook_position") as Vector3).distance_to(enemy.global_position + Vector3(0.0, HARPOON.ENEMY_HEIGHT, 0.0)))
	check(lag < PULL_SPEED / 60.0 * 1.6, "it keeps on the enemy as it is pulled: %.2f m behind at most" % lag)
	await physics_frames(3)
	check((look.call(&"hook_position") as Vector3).distance_to(enemy.global_position + Vector3(0.0, HARPOON.ENEMY_HEIGHT, 0.0)) < 0.05, "it is in the enemy's chest")
	check(bool(look.call(&"is_hooked")), "it holds all the pull")
	var cable := look.get_node(^"Cable") as MeshInstance3D
	check_eq(cable.mesh.get_surface_count(), 2, "the cable is drawn, its body and its glow")
	look.call(&"release")
	await seconds(0.3)
	check(not is_instance_valid(look), "let go, it is gone")
	return true


## An enemy gone while it is pulled lets the hook go; the hero gone takes the look with him.
func test_a_body_gone_ends_it() -> bool:
	var world := _world()
	var hero := Node3D.new()
	world.add_child(hero)
	var enemy := Node3D.new()
	world.add_child(enemy)
	enemy.global_position = Vector3(0.0, 0.0, -5.0)
	var look := HARPOON.fire(hero, enemy.global_position)
	look.call(&"attach", enemy)
	await seconds(0.15)
	check(bool(look.call(&"is_hooked")), "control: hooked")
	enemy.queue_free()
	await seconds(0.3)
	check(not is_instance_valid(look), "the enemy gone, it lets go")
	var other := HARPOON.fire(hero, Vector3(0.0, 0.0, -12.0))
	await physics_frames(2)
	hero.queue_free()
	await physics_frames(3)
	check(not is_instance_valid(other), "the hero gone, the look with him")
	return true


## §8яу.32 and the art bible §2: the cable amber, the hook steel - no signal's colour.
func test_the_harpoon_wears_amber_and_steel_only() -> bool:
	var world := _world()
	var hero := Node3D.new()
	world.add_child(hero)
	var enemy := Node3D.new()
	world.add_child(enemy)
	enemy.global_position = Vector3(0.0, 0.0, -4.0)
	var look := HARPOON.fire(hero, enemy.global_position)
	look.call(&"attach", enemy)
	await seconds(0.12)
	var colours := _colours(world)
	for surface in (look.get_node(^"Cable") as MeshInstance3D).mesh.get_surface_count():
		colours.append(Color(((look.get_node(^"Cable") as MeshInstance3D).mesh.surface_get_material(surface) as StandardMaterial3D).albedo_color, 1.0))
	check(colours.size() > 4, "control: its colours read: %d" % colours.size())
	var wrong := colours.filter(func(c: Color) -> bool: return _signal(c) != &"")
	check(wrong.is_empty(), "no signal's colour in the harpoon: %s" % [wrong.slice(0, 3)])
	check(colours.any(_amber), "its cable is amber")
	return true


## Engineering §7: whatever the two draw is of the kinds kept for the game (no shader
## made at a shot); warm() draws every kind once, out of sight.
func test_their_materials_are_of_the_kinds_kept() -> bool:
	var world := _world()
	var kept := REACH_FX.kept()
	var kinds := kept.map(func(m: Material) -> String: return _kind(m))
	for material in kept:
		check(material.get_rid().is_valid(), "a kept kind is compiled: %s" % _kind(material))
	var hero := Node3D.new()
	world.add_child(hero)
	RAIL.spawn(world, Vector3.ZERO, Vector3(0.0, 0.0, -RAIL_LENGTH), RAIL_WIDTH)
	RAIL.pierce(world, Vector3(0.0, 0.0, -3.0))
	var enemy := Node3D.new()
	world.add_child(enemy)
	enemy.global_position = Vector3(0.0, 0.0, -3.0)
	var look := HARPOON.fire(hero, enemy.global_position)
	look.call(&"attach", enemy)
	await seconds(0.1)
	var drawn := _materials(world)
	for surface in (look.get_node(^"Cable") as MeshInstance3D).mesh.get_surface_count():
		drawn.append((look.get_node(^"Cable") as MeshInstance3D).mesh.surface_get_material(surface))
	for node in world.find_children("*", "CPUParticles3D", true, false):
		drawn.append((node as CPUParticles3D).material_override)
	drawn = drawn.filter(func(m: Material) -> bool: return m is BaseMaterial3D)
	var strange := drawn.filter(func(m: Material) -> bool: return not kinds.has(_kind(m)))
	check(drawn.size() > 4, "control: their materials read: %d" % drawn.size())
	check(strange.is_empty(), "every material of theirs a kept kind: %s" % [strange.map(func(m: Material) -> String: return _kind(m)).slice(0, 2)])
	return true
