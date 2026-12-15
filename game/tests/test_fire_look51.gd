## Task 51.6 (the author on build task-50: «огонь от бомбы дальнобойника крайне
## кривой и нереалистичный, его бы переработать»): the fire of the shooter's bottle
## on the floor as it is seen (FireLook) - burning fuel over the zone's own shape,
## tongues standing over it inside the zone, embers, smoke, its light; it flares as
## the bottle breaks, sinks over its last second and still burns, then dies out
## after its time: no puddle any more, a moment of embers and smoke, then nothing.
## The zone as it was: where it burns to the eye, it burns (the fuel's shape is the
## zone's outline; no tongue stands outside it). The danger's red-orange; no teal,
## no violet, no gold.
extends TestCase

const SOURCE := &"test_fire_look51"
const PLAYER_SCENE := preload("res://player/player.tscn")


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _arena() -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"pillars")
	add_node(arena)
	return arena


func _circle(at: Vector3, radius: float, cut_at: float = INF) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 48:
		var point := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 48.0) * radius
		# A wall across it `cut_at` east of its centre: the zone ends there.
		point.x = minf(point.x, at.x + cut_at)
		out.append(point)
	return out


func _puddle(arena: Arena, at: Vector3, outline: PackedVector3Array, radius: float) -> FirePuddle:
	var puddle := FirePuddle.new().setup(null, at, outline, radius, FirePuddle.room_of(arena.get_node(^"Geometry")))
	arena.add_child(puddle)
	return puddle


func _polygon(outline: PackedVector3Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in outline:
		out.append(Vector2(point.x, point.z))
	return out


## Warm (red to yellow-orange) and saturated; a yellow one hot, never the three's ochre.
func _fire(color: Color) -> bool:
	var gold := absf(color.h - Palette.ALLY.h) < 0.03 and color.v < 0.95
	return (color.h <= 0.125 or color.h >= 0.97) and color.s >= 0.5 and not gold


## Where it burns to the eye, it burns: the fuel's mesh ends on the zone's outline
## (a zone cut by a wall too), every tongue's foot stands inside the zone, and
## the tongues have height - they stand over the floor, no flat fill alone.
func test_its_fire_lies_on_its_zone_and_stands_inside_it() -> bool:
	var arena := _arena()
	await physics_frames(2)
	for cut: float in [INF, 0.6]:
		var at := Vector3(2.0, 0.0, 1.0) if cut == INF else Vector3(-4.0, 0.0, 2.0)
		var radius := 1.5
		var outline := _circle(at, radius, cut)
		var label := "the whole circle" if cut == INF else "a circle cut by a wall"
		var puddle := _puddle(arena, at, outline, radius)
		await physics_frames(2)
		var fire := puddle.look()
		check(fire != null, "%s: its look" % label)
		if fire == null:
			continue
		var polygon := _polygon(outline)
		var fuel := fire.get_node_or_null(^"Fuel") as MeshInstance3D
		check(fuel != null, "%s: its fuel on the floor" % label)
		if fuel != null:
			var box := fuel.global_transform * fuel.get_aabb()
			var zone := Rect2(polygon[0], Vector2.ZERO)
			for point in polygon:
				zone = zone.expand(point)
			check(absf(box.position.x - zone.position.x) < 0.02 and absf(box.position.z - zone.position.y) < 0.02 and absf(box.end.x - zone.end.x) < 0.02 and absf(box.end.z - zone.end.y) < 0.02, "%s: the fuel's shape the zone's own: %s over %s" % [label, box, zone])
			check(box.position.y > 0.0 and box.end.y < 0.1, "%s: lying on the floor" % label)
		var feet: PackedVector3Array = fire.call(&"tongue_feet")
		check(feet.size() >= 10, "%s: tongues standing over it: %d" % [label, feet.size()])
		var outside := 0
		for foot in feet:
			if not Geometry2D.is_point_in_polygon(Vector2(foot.x, foot.z), polygon):
				outside += 1
		check_eq(outside, 0, "%s: no tongue stands outside the zone" % label)
		var tall := 0
		for node in fire.get_children():
			if node is MeshInstance3D and String(node.name).begins_with("Tongue") and (node as MeshInstance3D).scale.y >= 0.8:
				tall += 1
		check(tall >= 8, "%s: the tongues have height (0.8 m and more): %d" % [label, tall])
		for name: String in ["Embers", "Smoke"]:
			var particles := fire.get_node_or_null(NodePath(name)) as CPUParticles3D
			check(particles != null and particles.emitting, "%s: its %s" % [label, name.to_lower()])
		check(fire.get_node_or_null(^"FuelLight") is OmniLight3D, "%s: its light on the floor" % label)
	return true


## Its colours: the danger's red-orange in the fuel and the tongues (how it sits
## on a light floor is a frame's matter: .logs/game-developer-3/t51/fire51.html).
func test_its_colours_the_danger_s() -> bool:
	var arena := _arena()
	await physics_frames(2)
	var at := Vector3(2.0, 0.0, 1.0)
	var puddle := _puddle(arena, at, _circle(at, 1.5), 1.5)
	await physics_frames(2)
	var fire := puddle.look()
	if fire == null:
		check(false, "control: its look")
		return true
	var materials: Array = fire.call(&"materials")
	check_eq(materials.size(), 2, "control: the fuel's and the tongues' materials")
	for material: ShaderMaterial in materials:
		for key: StringName in [&"core_color", &"fire_color", &"edge_color"]:
			var color: Color = material.get_shader_parameter(key)
			check(_fire(color), "%s the danger's red-orange: %s" % [key, color])
	var light := fire.get_node(^"FuelLight") as OmniLight3D
	check(_fire(light.light_color), "its light warm: %s" % light.light_color)
	# The hero's «Керогаз» keeps its own pool (the control: this look is not its).
	var disc := ChamberFx.flame_disc(1.5)
	check((disc.material_override as ShaderMaterial).shader == ChamberFx.FLAME_POOL, "control: «Керогаз»'s pool its own shader as it was")
	disc.free()
	return true


## Its life: a flare as the bottle breaks, burning, sinking over its last second
## (it still burns - a puddle, hurting), then out with its time: no puddle, nobody
## burnt, its loop silent - embers and smoke a moment, then nothing left.
func test_it_flares_burns_sinks_and_dies_out_after_its_time() -> bool:
	Tuning.add_modifier(SOURCE, &"shooter/puddle_sec", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"shooter/puddle_tick", Tuning.Op.SET, 0.5)
	Tuning.add_modifier(SOURCE, &"shooter/puddle_damage", Tuning.Op.SET, 4.0)
	var arena := _arena()
	await physics_frames(2)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(2.0, 0.0, 1.0)
	add_node(player)
	await physics_frames(2)
	var at := Vector3(2.0, 0.0, 1.0)
	var puddle := _puddle(arena, at, _circle(at, 1.5), 1.5)
	var look := FirePuddle.FIRE_LOOK
	await seconds(0.25)
	var fire := puddle.look()
	if fire == null:
		check(false, "control: its look")
		return true
	check(float(fire.call(&"burning")) > 1.1, "a flare as the bottle breaks: %.2f" % float(fire.call(&"burning")))
	await seconds(1.0)
	check_near(float(fire.call(&"burning")), 1.0, "burning", 0.08)
	# 2.6 s of its 3: sinking, and a puddle still.
	await seconds(1.35)
	var sunk := float(fire.call(&"burning"))
	check(sunk < 0.9 and sunk >= look.LOW - 0.02, "over its last second it sinks: %.2f" % sunk)
	check(puddle.is_in_group(FirePuddle.GROUP) and puddle.covers(at) and not puddle.is_out(), "and burns still: a puddle")
	var hp := player.health.hp
	await seconds(0.55)
	# 3.15 s: its last tick came with its end, and its time is over.
	check(player.health.hp < hp, "its last tick still hurts (hp %.0f -> %.0f)" % [hp, player.health.hp])
	check(puddle.is_out() and not puddle.is_in_group(FirePuddle.GROUP), "its time over: no puddle any more")
	check(not puddle.covers(at), "it covers nothing")
	check(bool(fire.call(&"is_out")), "its look dying out")
	hp = player.health.hp
	await seconds(look.OUT_SEC + 0.1)
	check_near(float(fire.call(&"burning")), 0.0, "its tongues gone %.1f s after" % look.OUT_SEC, 0.02)
	check(is_instance_valid(fire) and is_instance_valid(puddle), "embers and smoke a moment more")
	for name: String in ["Embers", "Smoke"]:
		check(not (fire.get_node(NodePath(name)) as CPUParticles3D).emitting, "its %s rise no more" % name.to_lower())
	await seconds(look.GONE_SEC)
	check(not is_instance_valid(fire) or fire.is_queued_for_deletion(), "then its look gone")
	check(not is_instance_valid(puddle) or puddle.is_queued_for_deletion(), "and its node")
	check_near(player.health.hp, hp, "nobody burnt after its time", 0.001)
	return true


## As it breaks: fuel splashed out inside the circle, a short glare - no ball of
## fire hanging over it (BottleBurst's flash and the look's fireball were two).
func test_as_it_breaks_fuel_splashes_inside_its_circle() -> bool:
	var arena := _arena()
	await physics_frames(2)
	var to := Vector3(2.0, 0.0, 1.0)
	var radius := 1.5
	var bottle := FireBottle.new().setup(null, Vector3(-4.0, 1.2, 0.0), to, _circle(to, radius), radius, 0.3, Rect2(-20.0, -20.0, 40.0, 40.0), FirePuddle.room_of(arena.get_node(^"Geometry")))
	arena.add_child(bottle)
	await seconds(0.36)
	var splash := arena.find_child("FxBottleSplash", true, false)
	check(splash != null, "its fuel splashed out")
	if splash != null:
		var drops := splash.get_node(^"Drops") as CPUParticles3D
		check(drops.initial_velocity_max * drops.lifetime <= radius, "no drop past its circle: %.2f m of %.2f" % [drops.initial_velocity_max * drops.lifetime, radius])
		check(_fire(drops.color_ramp.get_color(0)), "the drops burning: %s" % drops.color_ramp.get_color(0))
	check(arena.find_child("FxFireball", true, false) == null, "no ball of fire over it")
	var burst := arena.find_child("BottleBurst", true, false)
	check(burst != null, "control: its glass breaks")
	if burst != null:
		var glare := burst.get_node_or_null(^"Flash") as MeshInstance3D
		check(glare != null and glare.visible, "a glare as it breaks")
		await seconds(BottleBurst.GLARE_SEC + 0.05)
		check(glare != null and is_instance_valid(glare) and not glare.visible, "out in %.2f s" % BottleBurst.GLARE_SEC)
	return true
