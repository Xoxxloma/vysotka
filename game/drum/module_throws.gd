## The drum's thrown modules (rules §8яб.2, §8яб.4; task 46 T4 - out of module_effects.gd):
## a canister or «Синтез»'s core on an arc to the aim (throw_point), its flight and
## landing, the canister's pool, the core's draw and blast; the aim's marker over the
## floor and its «заклинило» word. ModuleEffects holds it (_throws_part); its state
## here, the effects' own through the back reference. No class_name:
## preload("res://drum/module_throws.gd").
extends RefCounted

var b: ModuleEffects
## §8яб: the things in the air [{kind, from, to, age, flight, node}], the cores
## drawing [{at, left, scale, node}], the landing's marker.
var _throws: Array[Dictionary] = []
var _cores: Array[Dictionary] = []
var _jam_word: Label3D
## Task 51.8: the aim of a chamber with a direction - its shot's shape (aim_shape.gd).
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
var _aim_shape: AIM_SHAPE
## Task 64.4: the marks after the aim (aim_shape.gd's MARKS_NAME): the landing of what
## flies, the pool's rim, the echoes of aimed shots [{mark, left}].
var _marks: AIM_SHAPE
var _echoes: Array[Dictionary] = []
## An aimed shot's echo stays this long, fading.
const ECHO_SEC := 0.45


func _init(host: ModuleEffects) -> void:
	b = host


## Rules §8яб.6 with the critic's §8яб.7а: where a throw lands - the mouse: the
## point under it, mod/throw_reach at most; the stick: the middle of the group
## round the nearest enemy in its cone (mod/throw_pad_cone_deg) within the reach,
## mod/throw_pad_reach along it with none there. A wall on the way: short of it.
func throw_point() -> Vector3:
	if not b._player_alive():
		return Vector3.ZERO
	var here := ModuleEffects._flat(b._player.global_position)
	var aim := b._aim()
	var reach := b._tune(&"mod/throw_reach")
	var point := here + aim
	var pad: Variant = b._player.call(&"is_gamepad_mode") if b._player.has_method(&"is_gamepad_mode") else false
	if pad is bool and pad:
		var nearest: Node3D = null
		var best := INF
		var half := deg_to_rad(b._tune(&"mod/throw_pad_cone_deg")) * 0.5
		for enemy in b._targets():
			var to := ModuleEffects._flat(enemy.global_position) - here
			if to.length() > reach or to.length() < ModuleEffects.POINT_BLANK or aim.angle_to(to.normalized()) > half:
				continue
			if to.length() < best:
				best = to.length()
				nearest = enemy
		if nearest == null:
			point = here + aim * b._tune(&"mod/throw_pad_reach")
		else:
			var middle := Vector3.ZERO
			var count := 0
			for enemy in b._targets():
				if ModuleEffects._flat(enemy.global_position).distance_to(ModuleEffects._flat(nearest.global_position)) <= ModuleEffects.GROUP_REACH:
					middle += ModuleEffects._flat(enemy.global_position)
					count += 1
			point = middle / float(maxi(count, 1))
	elif b._player.has_method(&"get_aim_point"):
		var under: Vector3 = b._player.call(&"get_aim_point")
		var to := ModuleEffects._flat(under) - here
		point = here + (to.limit_length(reach) if to.length() > ModuleEffects.POINT_BLANK else aim)
	return _short_of_walls(here, point)


## `to` as reached from `from` along the floor: a wall or a thing in the way stops it short.
func _short_of_walls(from: Vector3, to: Vector3) -> Vector3:
	if not b.is_inside_tree() or not b._player_alive() or not b._player.is_inside_tree():
		return to
	var query := PhysicsRayQueryParameters3D.create(from + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), to + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0), Layers.WORLD)
	var hit: Dictionary = b._player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	var at: Vector3 = hit["position"]
	var way := ModuleEffects._flat(to - from)
	return ModuleEffects._flat(at) - (way.normalized() * ModuleEffects.WALL_SHORT if way.length() > ModuleEffects.POINT_BLANK else Vector3.ZERO)


## Throws `kind` from the hero to throw_point(): in the air `flight` s on a low arc.
func _throw(kind: StringName, flight: float) -> void:
	var from := ModuleEffects._flat(b._player.global_position)
	var to := throw_point()
	var body := MeshInstance3D.new()
	body.name = "Thrown_%s" % kind
	if kind == ModuleEffects.THROW_CORE:
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		body.mesh = sphere
	else:
		var can := CylinderMesh.new()
		can.top_radius = 0.14
		can.bottom_radius = 0.14
		can.height = 0.38
		body.mesh = can
	var material := StandardMaterial3D.new()
	material.albedo_color = ModuleEffects.THROW_COLOR.darkened(0.4)
	material.emission_enabled = true
	material.emission = ModuleEffects.THROW_COLOR
	material.emission_energy_multiplier = 1.5 if kind == ModuleEffects.THROW_CORE else 0.4
	if kind == ModuleEffects.THROW_CORE:
		# §8яд.5в (the author: no orange): the core white-hot, its steel dark.
		material.albedo_color = Color(0.3, 0.3, 0.32)
		material.emission = ChamberFx.HEAT
	else:
		# §8яд.5в: the canister dark tin, no glow of its own.
		material.albedo_color = Color(0.3, 0.31, 0.33)
		material.metallic = 0.6
		material.roughness = 0.4
		material.emission_enabled = false
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.top_level = true
	b.add_child(body)
	body.global_position = from + Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0)
	# §8яу.3: an overclocked cast's scale and metres go with the thing thrown.
	var record := {"kind": kind, "from": from, "to": to, "age": 0.0, "flight": maxf(flight, 0.05), "node": body, "scale": b._cast_scale, "reach": b._cast_reach}
	# §8яд section 2 (task 25): a delayed effect shows its point and time from the
	# throw - the core's blast circle and its timer, white (§8яд.5в).
	if kind == ModuleEffects.THROW_CORE:
		var timer := ModuleEffects.SynthTimer.make(to, b._tune(&"mod/synth_radius"), maxf(flight, 0.05) + b._tune(&"mod/synth_pull_sec"))
		b.add_child(timer)
		record["timer"] = timer
	_throws.append(record)


func _advance_throws(delta: float) -> void:
	for index in range(_throws.size() - 1, -1, -1):
		var throw := _throws[index]
		throw["age"] = float(throw["age"]) + delta
		var share := clampf(float(throw["age"]) / float(throw["flight"]), 0.0, 1.0)
		var from: Vector3 = throw["from"]
		var to: Vector3 = throw["to"]
		var node: Variant = throw["node"]
		if is_instance_valid(node):
			var height := lerpf(ModuleEffects.LINE_HEIGHT, 0.2, share) + ModuleEffects.ARC_PEAK * 4.0 * share * (1.0 - share)
			(node as Node3D).global_position = from.lerp(to, share) + Vector3(0.0, height, 0.0)
		if share < 1.0:
			continue
		_throws.remove_at(index)
		_land(throw)


## A throw down: the core starts drawing (its node left on the floor), the
## canister breaks into its pool.
func _land(throw: Dictionary) -> void:
	var reach_before := b._cast_reach
	b._cast_reach = float(throw.get("reach", 1.0))
	_land_at(throw)
	b._cast_reach = reach_before


func _land_at(throw: Dictionary) -> void:
	var at: Vector3 = throw["to"]
	var node: Variant = throw["node"]
	b.throw_landed.emit(throw["kind"], at)
	if throw["kind"] == ModuleEffects.THROW_CORE:
		if is_instance_valid(node):
			(node as Node3D).global_position = at + Vector3(0.0, 0.22, 0.0)
		_cores.append({"at": at, "left": b._tune(&"mod/synth_pull_sec"), "scale": throw["scale"], "reach": throw.get("reach", 1.0), "node": node, "timer": throw.get("timer")})
		b._ring(at, b._tune(&"mod/synth_pull_radius"), ChamberFx.FLASH_WHITE, ModuleEffects.TRACE_SEC, 1.0)
		# Rules §8яб.8, §8яд.5в: white streaks drawn into the core while it pulls.
		ChamberFx.funnel(b, at, b._tune(&"mod/synth_pull_radius"), b._tune(&"mod/synth_pull_sec"))
		return
	if is_instance_valid(node):
		(node as Node).queue_free()
	# §8яд.5в: the canister bursts - its shards, a gulp of heat, sparks.
	ChamberFx.canister_burst(b, at)
	var before := b._cast_scale
	b._cast_scale = float(throw["scale"])
	b._fire._pool(at)
	b._cast_scale = before


## §8яб.2: the cores drawing the enemies round them (stronger at the rim, a
## brute half, none of the bosses, the Brigade's workers, the fused, the antennas,
## the core of the house), then blasting.
func _advance_cores(delta: float) -> void:
	for index in range(_cores.size() - 1, -1, -1):
		var core := _cores[index]
		var reach_before := b._cast_reach
		b._cast_reach = float(core.get("reach", 1.0))
		_advance_core(index, core, delta)
		b._cast_reach = reach_before


func _advance_core(index: int, core: Dictionary, delta: float) -> void:
	core["left"] = float(core["left"]) - delta
	var at: Vector3 = core["at"]
	if float(core["left"]) > 0.0:
		_draw_to(at)
		_pulse(core)
		return
	_cores.remove_at(index)
	var node: Variant = core["node"]
	if is_instance_valid(node):
		(node as Node).queue_free()
	# §8яд: its timer goes with it.
	var timer: Variant = core.get("timer")
	if is_instance_valid(timer):
		(timer as Node).queue_free()
	var before := b._cast_scale
	b._cast_scale = float(core["scale"])
	_blast_at(at, &"heartburst", b._tune(&"mod/synth_radius"), b._tune(&"mod/synth_damage"), b._tune(&"mod/synth_knockback"))
	b._cast_scale = before
	# Rules §8яд.5в (task 25): its blast - a mini atomic one, white and grey.
	ChamberFx.synth_blast(b, at, b._tune(&"mod/synth_radius"))
	b.core_blasted.emit(at)


func _draw_to(at: Vector3) -> void:
	var reach := b._tune(&"mod/synth_pull_radius")
	for enemy in b._targets():
		if not enemy.has_method(&"pull") or not drawn(enemy):
			continue
		var to := ModuleEffects._flat(at) - ModuleEffects._flat(enemy.global_position)
		if to.length() > reach or to.length() < 0.3:
			continue
		var speed := b._tune(&"mod/synth_pull") * lerpf(0.33, 1.0, to.length() / maxf(reach, 0.01))
		if enemy is Brute:
			speed *= 0.5
		enemy.call(&"pull", to.normalized() * speed)


## §8яд.5в: the core pulses as it draws - faster and brighter as its blast nears.
func _pulse(core: Dictionary) -> void:
	var node: Variant = core["node"]
	if not is_instance_valid(node):
		return
	var mesh := node as MeshInstance3D
	var left := float(core["left"])
	var due := clampf(1.0 - left / maxf(b._tune(&"mod/synth_pull_sec"), 0.01), 0.0, 1.0)
	var beat := 0.5 + 0.5 * sin(b._clock * TAU * lerpf(4.0, 12.0, due))
	mesh.scale = Vector3.ONE * (1.0 + 0.25 * beat * (0.5 + due))
	var material := mesh.material_override as StandardMaterial3D
	if material != null:
		material.emission_energy_multiplier = lerpf(1.5, 5.0, due) * (0.6 + 0.4 * beat)


## §8яб.2: whether a core draws `enemy`.
static func drawn(enemy: Node) -> bool:
	return not (enemy is Boss or enemy is BrigadeWorker or enemy is Fused or enemy is RoofAntenna or enemy is HouseCore)


## The cores drawing now (tests).
func cores() -> int:
	return _cores.size()


## A blast at `centre`: everyone within `radius` hurt and thrown away from it.
func _blast_at(centre: Vector3, id: StringName, radius: float, damage: float, knockback: float) -> void:
	var middle := ModuleEffects._flat(centre)
	for enemy in b._targets():
		var offset := ModuleEffects._flat(enemy.global_position) - middle
		if offset.length() > radius:
			continue
		var away := b._aim() if offset.length() < ModuleEffects.POINT_BLANK else offset.normalized()
		b._strike(enemy, damage, away, knockback, id)
	b._ring(middle, radius, ChamberFx.FLASH_WHITE, ModuleEffects.TRACE_SEC, 0.2)


## §8яб.6 with §8яд section 2 and §8яд.5б-5в (task 25): the landing's outline at
## throw_point() under the cursor, thin white - grey with «ПОМЕХИ» in a fixer's
## field (the throw a misfire there). In the drum's loop only while the hero's
## aim of a throw chamber is open (Strike.is_aiming: the first press opened it;
## under the hammer alone nothing); in the presets that fire by F while the
## drum is charged with a throw under the hammer (as §8яб.6 had it).
## Task 51.8: a chamber with a direction under the hammer - its shot's own shape in
## the circle's place (aim_shape.gd, a child of the effects made here).
func _show_marker() -> void:
	if _aim_shape == null:
		_aim_shape = AIM_SHAPE.new()
		_aim_shape.fx = b
		b.add_child(_aim_shape)
		_marks = AIM_SHAPE.new(AIM_SHAPE.MARKS_NAME)
		_marks.fx = b
		b.add_child(_marks)
	_marks.draw_marks(_marks_now(b.get_physics_process_delta_time()))
	var due := false
	if _aim_shape.advance():
		pass
	elif is_instance_valid(b._controller) and b._preset_numbers() and b._controller.combat_active and b._player_alive():
		if b._controller.is_loop():
			var strike := b._player.get_node_or_null(ModuleEffects.STRIKE_PATH) as Strike
			due = strike != null and strike.is_aiming()
		elif b._controller.is_ready():
			var drum := b._controller.drum
			due = ModuleEffects.THROWN_MODULES.has(drum.module_at(drum.shot_chamber(b._controller.skip_empty())))
	if not due:
		if b._marker != null:
			b._marker.visible = false
		return
	if b._marker == null:
		b._marker = MeshInstance3D.new()
		b._marker.name = "ThrowMarker"
		b._marker.mesh = _marker_mesh()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo = true
		material.albedo_color = Color(ChamberFx.FLASH_WHITE, ModuleEffects.MARKER_ALPHA)
		b._marker.material_override = material
		b._marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b._marker.top_level = true
		b.add_child(b._marker)
		_jam_word = Label3D.new()
		_jam_word.name = "Jammed"
		_jam_word.text = Strings.of(ModuleEffects.JAMMED_TEXT)
		_jam_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_jam_word.no_depth_test = true
		_jam_word.pixel_size = 0.008
		_jam_word.font_size = 40
		_jam_word.outline_size = 10
		_jam_word.modulate = ModuleEffects.MARKER_JAMMED
		_jam_word.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
		_jam_word.top_level = true
		_jam_word.visible = false
		b.add_child(_jam_word)
	var drum := b._controller.drum
	var chamber := drum.shot_chamber(b._controller.skip_empty())
	var under := drum.module_at(chamber)
	# Task 64.4: a reflashed chamber's circle as wide as its cast (overclock/area, §8яу.3).
	var reach_before := b._cast_reach
	b._cast_reach = ModuleEffects.OVERCLOCK.scale(&"overclock/area", under) if drum.is_overclocked_chamber(chamber) and not ModuleDb.always_overclocked(under) else 1.0
	var radius := Decoy.tuned(&"decoy/radius") if under == &"decoy" else (b._tune(&"mod/synth_radius") if under == &"heartburst" else b._tune(&"mod/canister_radius"))
	b._cast_reach = reach_before
	var point := throw_point()
	b._marker.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(radius, 0.1, radius)), point + Vector3(0.0, ModuleEffects.TRACE_HEIGHT, 0.0))
	b._marker.visible = true
	var jammed := b._controller.is_jammed()
	(b._marker.material_override as StandardMaterial3D).albedo_color = Color(ModuleEffects.MARKER_JAMMED, ModuleEffects.MARKER_ALPHA) if jammed else Color(ChamberFx.FLASH_WHITE, ModuleEffects.MARKER_ALPHA)
	_jam_word.visible = jammed
	_jam_word.global_position = point + Vector3(0.0, 0.6, 0.0)


## Task 64.4: the marks after the aim now - each thing in the air, its landing (the
## canister's circle of its pool, the hero's teal point; the core its point only: its
## timer's circle is there from the throw); each pool burning, its rim; the echoes.
func _marks_now(delta: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for throw in _throws:
		var radius := 0.0
		if throw["kind"] == ModuleEffects.THROW_CANISTER:
			var before := b._cast_reach
			b._cast_reach = float(throw.get("reach", 1.0))
			radius = b._tune(&"mod/canister_radius")
			b._cast_reach = before
		out.append({"kind": AIM_SHAPE.RING, "at": throw["to"], "radius": radius, "point": true})
	for zone in b._fire._zones:
		if is_instance_valid(zone) and zone.radius > 0.0:
			var fade := clampf((zone.life - zone.age) / ModuleEffects.ZONE_FADE_SEC, 0.0, 1.0)
			out.append({"kind": AIM_SHAPE.RING, "at": zone.origin, "radius": zone.radius, "fill": false, "alpha": fade, "pool": true})
	for index in range(_echoes.size() - 1, -1, -1):
		var echo := _echoes[index]
		echo["left"] = float(echo["left"]) - delta
		if float(echo["left"]) <= 0.0:
			_echoes.remove_at(index)
	for echo in _echoes:
		var mark: Dictionary = (echo["mark"] as Dictionary).duplicate()
		mark["alpha"] = clampf(float(echo["left"]) / ECHO_SEC, 0.0, 1.0)
		out.append(mark)
	return out


## Task 64.4 (ModuleEffects.cast, `id` going off now): an aimed chamber that does not
## fly leaves its shape a moment where it went - a directed one's shape by his aim as
## cast, the decoy's circle and point at its spot. Q fires them at the cursor with no
## aim before; out of an aim it is the aim's last look, fading.
func echo(id: StringName) -> void:
	if not is_instance_valid(b._controller) or not b._controller.is_loop() or not b._player_alive():
		return
	var mark := {}
	if id == &"decoy":
		mark = {"kind": AIM_SHAPE.RING, "at": throw_point(), "radius": Decoy.tuned(&"decoy/radius"), "point": true}
	elif ModuleDb.DIRECTED.has(id) and _aim_shape != null:
		mark = _aim_shape.measure(id, b._cast_overclocked)
	if not mark.is_empty():
		_echoes.append({"mark": mark, "left": ECHO_SEC})


## Task 64.4: the circle before the throw, a unit one (scaled by its radius): its rim
## (MARKER_WIDTH of the radius), a dark stroke under the rim so it reads on a lit pale
## floor (as the directed aims', aim_shape.gd), the area's faint fill. Its colour the
## material's (white; grey with «ПОМЕХИ»).
static func _marker_mesh() -> ArrayMesh:
	var segments := 64
	var inner := 1.0 - ModuleEffects.MARKER_WIDTH
	var under := 0.025
	var colors := PackedColorArray()
	var vertices := PackedVector3Array()
	var white := Color(1.0, 1.0, 1.0, 1.0)
	var dark := Color(0.0, 0.0, 0.0, AIM_SHAPE.UNDER_ALPHA)
	var fill := Color(1.0, 1.0, 1.0, AIM_SHAPE.FILL_ALPHA / ModuleEffects.MARKER_ALPHA)
	for index in segments:
		var a := Vector3.FORWARD.rotated(Vector3.UP, TAU * index / segments)
		var c := Vector3.FORWARD.rotated(Vector3.UP, TAU * (index + 1) / segments)
		var low := Vector3(0.0, -0.1, 0.0)
		for quad: Array in [[1.0 + under, inner - under, dark, low], [1.0, inner, white, Vector3.ZERO]]:
			var outer_r: float = quad[0]
			var inner_r: float = quad[1]
			var color: Color = quad[2]
			var drop: Vector3 = quad[3]
			for point: Vector3 in [a * outer_r, c * outer_r, c * inner_r, a * outer_r, c * inner_r, a * inner_r]:
				vertices.append(point + drop)
				colors.append(color)
		for point: Vector3 in [Vector3.ZERO, a * inner, c * inner]:
			vertices.append(point + Vector3(0.0, -0.05, 0.0))
			colors.append(fill)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## True while the outline says «ПОМЕХИ» (a fixer's field; tests).
func is_marker_jammed() -> bool:
	return is_marker_shown() and _jam_word != null and _jam_word.visible


## True while the landing's outline shows (tests).
func is_marker_shown() -> bool:
	return b._marker != null and b._marker.visible


## Where the outline stands (tests).
func marker_point() -> Vector3:
	return ModuleEffects._flat(b._marker.global_position) if b._marker != null else Vector3.INF
