## Rules §8ям.9 (task 31.14, the author's tasks/31_roomds.md §4): «Затопление».
## Ankle-deep water over the whole floor but the dry islands: the run of the
## hero and of the enemies `decree/flood_slow` 0.8 in it ([РЕШЕНИЕ] of the
## lead: one water for all). His dashes (31.14b, the author on question 45 -
## «на свой вкус»): in the water they come back at `decree/flood_water_recharge`
## 0.25 of their pace; on an island at their usual pace (task 51, the lead on the
## author's build task-50: the islands' refill - all of them full at once, not
## dashing - behind `decree/flood_island_refill`, 0 by default; 1 the rule before).
## The water stands while the room does: past the fight (the director's tick
## over) the hero's part goes on (_physics_process) - his run, his dashes' pace,
## the dashes counted; before task 51 his last state in the fight stayed on him
## till the next room and the record's `dashes` missed the ones after the fight.
## The islands - `decree/flood_islands` (3-5 by the room's draw) decks ~2.5 m
## square of ready props (crates, pallets, tables) standing out of the water,
## walked onto; the enemies go there too, part of the waves
## (`decree/flood_spawn_near` 0.5) come in by them. «Разрядник» in this room hits
## every enemy in the water as well (a link of its chain's damage). The water a
## plane with a shader (ripples, glints), splashes under his feet as he runs
## and from his dash; dark and murky - no teal, no red.
## The record: `island_share` (his time on the islands in the fight), `dashes`
## (all of the room's), `refills` (the charges an island gave back: the knob's).
extends Decree

const KNOBS := {
	&"decree/flood_slow": 0.8,
	&"decree/flood_water_recharge": 0.25,
	## Task 51: 1 - stepped onto an island, all his dashes full at once (the rule before).
	&"decree/flood_island_refill": 0.0,
	&"decree/flood_islands": 4.0,
	&"decree/flood_spawn_near": 0.5,
}
## The water's surface over the floor and the islands' tops over it.
const WATER_Y := 0.09
const DECK_TOP := 0.2
const ISLAND := 2.5
## The islands this far apart at least (their middles), clear of things by this.
const APART := 4.0
const CLEAR := 0.3
const WATER_COLOR := Color(0.05, 0.065, 0.06, 0.86)
## The decks lighter than the water (the frames of d899f60: a dark slab read
## as a hole in it), a pale dry rim round their tops; the prop's scale.
const DECK_COLOR_T1 := Color(0.5, 0.39, 0.26)
const DECK_COLOR_T2 := Color(0.47, 0.48, 0.5)
const RIM_COLOR := Color(0.82, 0.8, 0.72)
const RIM := 0.1
const PROP_SCALE := 0.75
## On a deck: a prop of the tier's at a corner (decor, no body).
const PROPS_T1: Array[String] = ["basement_crates", "junk_crates", "basement_table"]
const PROPS_T2: Array[String] = ["parts_pallet", "ingot_pallet", "store_crates"]
## The spawn points by the islands this clear of every thing (a loader's body
## 0.65 m and a margin; 31.14c: one stood inside a lathe of t2_lathe_hall).
const SPAWN_CLEAR := 0.8
## Splashes: a small one every SPLASH_EVERY s while he runs in the water, a big one as he dashes.
const SPLASH_EVERY := 0.22
const SPLASH_RUN := 2.5
const SPLASH_COLOR := Color(0.72, 0.76, 0.76, 0.9)
const CHAIN := &"chain"
const HERO_SOURCE := &"decree/flood:hero"

## The islands (the floor's rects).
var islands: Array[Rect2] = []

var _hero_wet: bool = false
var _time: float = 0.0
var _dry_time: float = 0.0
var _was_dashing: bool = false
var _splash_in: float = 0.0
var _splash_small: CPUParticles3D
var _splash_big: CPUParticles3D
## The water's node (Arena/Geometry/Flood): its loop's owner.
var _root: Node3D


func begin() -> void:
	islands = lay_islands()
	_draw()
	# Task 47.7b (No. 72): the water's loop over the room while it stands. Task 51.5
	# (the author on build task-50: «в комнатах соседей почему-то звук бега как по
	# воде, так же по движущимся лентам на заводе»): on the water's own node, gone
	# with it at end() - on the arena (the run's one, only its Geometry rebuilt) it
	# lapped on in every room after the flood's till the run's end.
	if is_instance_valid(_root) and _root.is_inside_tree():
		Events.sfx_loop.emit(&"flood_loop", _root, true)
	_spawns_by_islands()
	if not Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.connect(_on_drum_fired)
	counters["dashes"] = 0.0
	counters["refills"] = 0.0
	counters["island_share"] = 0.0


func tick(delta: float) -> void:
	_time += delta
	if not _wade(delta):
		_dry_time += delta
	counters["island_share"] = _dry_time / maxf(_time, 0.001)


## Task 51: the fight over (the director ticks no more), the water still stands.
func _physics_process(delta: float) -> void:
	if is_begun() and is_instance_valid(director) and director.state != RunDirector.State.FIGHT:
		_wade(delta)


## One frame of the water: the hero slower and his dashes slow to come back in it
## (on an island as ever), the enemies in the same water, his splashes and his
## dashes counted. True while he is in the water.
func _wade(delta: float) -> bool:
	var slow := knob(&"decree/flood_slow")
	var hero_wet := is_instance_valid(player) and in_water(player.global_position)
	if hero_wet != _hero_wet:
		_hero_wet = hero_wet
		Tuning.remove_modifiers(HERO_SOURCE)
		if hero_wet:
			Tuning.add_modifier(HERO_SOURCE, &"player/speed", Tuning.Op.MUL, slow)
	if is_instance_valid(player) and &"dash_recharge_rate" in player:
		player.set(&"dash_recharge_rate", knob(&"decree/flood_water_recharge") if hero_wet else 1.0)
	if is_instance_valid(player) and not hero_wet and knob(&"decree/flood_island_refill") >= 0.5:
		_refill()
	# The enemies: the same water.
	if is_instance_valid(waves):
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and is_instance_valid(enemy) and &"floor_pace" in enemy:
				enemy.set(&"floor_pace", slow if in_water(enemy.global_position) else 1.0)
	_splash(delta, hero_wet)
	return hero_wet


func end() -> void:
	if is_instance_valid(_root):
		Events.sfx_loop.emit(&"flood_loop", _root, false)
	Tuning.remove_modifiers(HERO_SOURCE)
	if is_instance_valid(player) and &"dash_recharge_rate" in player:
		player.set(&"dash_recharge_rate", 1.0)
	if is_instance_valid(waves):
		for node in waves.get_enemies():
			if is_instance_valid(node) and &"floor_pace" in node:
				node.set(&"floor_pace", 1.0)
		waves.spawn_points = []
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	super()


## True at `at` over the water - the floor, not an island.
func in_water(at: Vector3) -> bool:
	var point := Vector2(at.x, at.z)
	for rect in islands:
		if rect.has_point(point):
			return false
	return true


## On an island with `decree/flood_island_refill` 1 (31.14b; off since task 51):
## all his dashes full at once - not mid-dash (a dash over a deck is no step onto it).
func _refill() -> void:
	if not player.has_method(&"give_dash_charges") or not player.has_method(&"get_max_dash_charges"):
		return
	if player.has_method(&"is_dashing") and bool(player.call(&"is_dashing")):
		return
	var given := int(player.call(&"give_dash_charges", int(player.call(&"get_max_dash_charges"))))
	if given > 0:
		count("refills", given)


## The islands on the room's open floor: `decree/flood_islands` ±1 (3-5), each
## ISLAND square clear of every thing and pit, APART from each other - spread by
## the room's draw (the next one the farthest from those laid).
func lay_islands() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not is_instance_valid(arena) or arena.layout == null:
		return out
	var room := arena.layout
	var wanted := clampi(roundi(knob(&"decree/flood_islands")) + rng.randi_range(-1, 1), 3, 5)
	var free: Array[Vector2] = []
	var bounds := room.bounds().grow(-(ISLAND * 0.5 + 0.4))
	var y := bounds.position.y
	while y <= bounds.end.y:
		var x := bounds.position.x
		while x <= bounds.end.x:
			var rect := Rect2(Vector2(x, y) - Vector2.ONE * ISLAND * 0.5, Vector2.ONE * ISLAND)
			if _clear(rect, room):
				free.append(Vector2(x, y))
			x += 0.5
		y += 0.5
	if free.is_empty():
		return out
	var first := free[rng.randi_range(0, free.size() - 1)]
	var picked: Array[Vector2] = [first]
	while picked.size() < wanted:
		var best := Vector2.INF
		var best_far := 0.0
		for point in free:
			var near := INF
			for other in picked:
				near = minf(near, point.distance_to(other))
			if near >= APART and near + rng.randf() * 0.5 > best_far:
				best = point
				best_far = near
		if not best.is_finite():
			break
		picked.append(best)
	for point in picked:
		out.append(Rect2(point - Vector2.ONE * ISLAND * 0.5, Vector2.ONE * ISLAND))
	return out


func _clear(rect: Rect2, room: RoomLayout) -> bool:
	var grown := rect.grow(CLEAR)
	for other in room.obstacles:
		if grown.intersects(other):
			return false
	for list: Array in [room.belts, room.presses]:
		for item: Variant in list:
			var other: Rect2 = (item as Dictionary)["rect"] if item is Dictionary else item
			if grown.intersects(other):
				return false
	for corner in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y), rect.get_center()]:
		if arena.over_pit(Vector3(corner.x, 0.0, corner.y), 0.4):
			return false
	return true


## Part of the waves come in by the islands: their enemies stand up by a deck
## (out of the water's dark) instead of coming in by the ways.
func _spawns_by_islands() -> void:
	if not is_instance_valid(waves) or islands.is_empty():
		return
	var points := spawn_spots()
	if points.is_empty():
		return
	waves.spawn_points = points
	var share := knob(&"decree/flood_spawn_near")
	for index in range(maxi(waves.wave_index + 1, 1), waves.wave_count):
		var wave := waves.wave_def(index)
		if wave != null and rng.randf() < share:
			wave.from_world = false


## The spawn points by the islands: 0.9 m off each side of a deck, on the free
## floor (31.14c) - no thing, shaft, hatch or drop within SPAWN_CLEAR
## (RoomLayout.is_free), no belt or press, not over a pit.
func spawn_spots() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for rect in islands:
		var c := rect.get_center()
		for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var at := c + side * (ISLAND * 0.5 + 0.9)
			var point := Vector3(at.x, 0.0, at.y)
			if _free_spot(at) and not arena.over_pit(point, 0.6):
				points.append(point)
	return points


func _free_spot(at: Vector2) -> bool:
	if not arena.layout.is_free(at, SPAWN_CLEAR):
		return false
	for list: Array in [arena.layout.belts, arena.layout.presses]:
		for item: Variant in list:
			var other: Rect2 = (item as Dictionary)["rect"] if item is Dictionary else item
			if other.grow(SPAWN_CLEAR).has_point(at):
				return false
	return true


## «Разрядник» shot: every enemy in the water takes a link of its chain.
func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") != &"module" or result.get("module", &"") != CHAIN or not is_instance_valid(waves):
		return
	var damage := Tuning.f(&"mod/chain_damage", 35.0)
	var hit_count := 0
	for node in waves.get_enemies():
		var enemy := node as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead() or not in_water(enemy.global_position):
			continue
		var hit := HitInfo.new()
		hit.amount = damage
		hit.kind = HitInfo.KIND_DRUM
		hit.source = player
		hit.tag = &"flood_chain"
		enemy.health.apply_hit(hit)
		hit_count += 1
	count("chain_hits", hit_count)


func _splash(delta: float, wet: bool) -> void:
	if not is_instance_valid(player) or _splash_small == null:
		return
	var dashing := player.has_method(&"is_dashing") and bool(player.call(&"is_dashing"))
	var feet := Vector3(player.global_position.x, WATER_Y, player.global_position.z)
	if dashing and not _was_dashing:
		count("dashes")
		if wet:
			_splash_big.global_position = feet
			_splash_big.restart()
	_was_dashing = dashing
	_splash_in -= delta
	var moving := player is CharacterBody3D and Vector2((player as CharacterBody3D).velocity.x, (player as CharacterBody3D).velocity.z).length() > SPLASH_RUN
	if wet and moving and _splash_in <= 0.0:
		_splash_in = SPLASH_EVERY
		_splash_small.global_position = feet
		_splash_small.restart()


func _draw() -> void:
	var root := Node3D.new()
	root.name = "Flood"
	own(root)
	_root = root
	var bounds := arena.layout.bounds()
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = bounds.size
	plane.subdivide_width = 0
	plane.subdivide_depth = 0
	water.mesh = plane
	water.position = Vector3(bounds.get_center().x, WATER_Y, bounds.get_center().y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.material_override = _water_material()
	root.add_child(water)
	var tier := director.run.level if is_instance_valid(director) and director.run != null else 1
	var deck_material := StandardMaterial3D.new()
	deck_material.albedo_color = DECK_COLOR_T2 if tier >= 2 else DECK_COLOR_T1
	deck_material.roughness = 0.85
	deck_material.metallic = 0.3 if tier >= 2 else 0.0
	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = RIM_COLOR
	rim_material.roughness = 0.7
	var props := PROPS_T2 if tier >= 2 else PROPS_T1
	for index in islands.size():
		var rect := islands[index]
		var island := Node3D.new()
		island.name = "Island%d" % index
		island.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		root.add_child(island)
		var deck := MeshInstance3D.new()
		deck.name = "Deck"
		var box := BoxMesh.new()
		box.size = Vector3(rect.size.x, DECK_TOP, rect.size.y)
		deck.mesh = box
		deck.position.y = DECK_TOP * 0.5
		deck.material_override = deck_material
		island.add_child(deck)
		# A pale rim round its top: the dry edge read against the dark water.
		for side in 4:
			var rim := MeshInstance3D.new()
			var bar := BoxMesh.new()
			var along_x := side < 2
			bar.size = Vector3(rect.size.x if along_x else RIM, 0.02, RIM if along_x else rect.size.y)
			rim.mesh = bar
			var out := (rect.size.y * 0.5 - RIM * 0.5) * (1.0 if side % 2 == 0 else -1.0)
			var out_x := (rect.size.x * 0.5 - RIM * 0.5) * (1.0 if side % 2 == 0 else -1.0)
			rim.position = Vector3(0.0 if along_x else out_x, DECK_TOP + 0.01, out if along_x else 0.0)
			rim.material_override = rim_material
			island.add_child(rim)
		# A ready prop of the tier's at a corner (decor: dressed by Kit.make).
		var prop := Kit.make(props[index % props.size()], hash([rng.seed, index]), PROP_SCALE)
		if prop != null:
			prop.position = Vector3(rect.size.x * 0.27, DECK_TOP, -rect.size.y * 0.27)
			prop.rotation.y = rng.randf_range(-0.4, 0.4)
			island.add_child(prop)
	_splash_small = _splashes(10, 1.6, 0.35)
	_splash_big = _splashes(36, 3.2, 0.55)
	root.add_child(_splash_small)
	root.add_child(_splash_big)


func _splashes(amount: int, speed: float, life: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.amount = amount
	particles.lifetime = life
	particles.explosiveness = 0.9
	particles.direction = Vector3.UP
	particles.spread = 55.0
	particles.initial_velocity_min = speed * 0.6
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0.0, -9.8, 0.0)
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.25
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.0
	var drop := SphereMesh.new()
	drop.radius = 0.035
	drop.height = 0.07
	drop.radial_segments = 6
	drop.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = SPLASH_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = material
	particles.mesh = drop
	return particles


## The water (art/water.gdshader, task 47.5: one with the Triple-Faced's puddles;
## loaded with the game, no shader made at the decree's start).
func _water_material() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.as_normal_map = true
	texture.bump_strength = 6.0
	texture.noise = noise
	var material := ShaderMaterial.new()
	material.shader = WaterPuddle.WATER
	material.set_shader_parameter(&"water_color", WATER_COLOR)
	material.set_shader_parameter(&"ripples", texture)
	return material
