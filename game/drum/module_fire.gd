## The drum's fire (rules §8б, §8яб.4; task 46 T4 - out of module_effects.gd): the arson's
## strip before the hero and the canister's pool - zones that burn who stands in them
## each tick - and the afterburn they leave on an enemy. ModuleEffects holds it (_fire).
## No class_name: preload("res://drum/module_fire.gd").
extends RefCounted

var fx: ModuleEffects
var _zones: Array[ModuleEffects.FireZone] = []
## Enemies burning on after they left a fire zone: instance id ->
## {enemy, left (seconds), dps, tick (seconds to the next tick)}.
var _afterburn: Dictionary = {}


func _init(host: ModuleEffects) -> void:
	fx = host


## Removes the fire still burning (a new room).
func clear_zones() -> void:
	for zone in _zones:
		if is_instance_valid(zone):
			zone.queue_free()
	_zones.clear()


## Fire zones burning now.
func zone_count() -> int:
	return _zones.size()


## §8яб.4: «Керогаз»'s pool at `at` - a circle of mod/canister_radius, the
## presets' fire numbers (its ticks, its afterburn, its life).
func _pool(at: Vector3) -> void:
	var zone := ModuleEffects.FireZone.new()
	zone.name = "FirePool"
	zone.origin = ModuleEffects._flat(at)
	zone.radius = fx._tune(&"mod/canister_radius")
	zone.life = fx._preset_tune(&"module/arson/sec")
	zone.tick_sec = maxf(fx._preset_tune(&"module/arson/tick_sec"), 0.01)
	zone.tick_damage = fx._preset_tune(&"module/arson/tick_damage") * fx._cast_scale
	zone.afterburn_dps = fx._preset_tune(&"module/arson/afterburn_dps") * fx._cast_scale
	zone.afterburn_sec = fx._preset_tune(&"module/arson/afterburn_sec")
	zone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = zone.radius
	disc.bottom_radius = zone.radius
	disc.height = 0.04
	disc.radial_segments = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Rules §8яб.8 with §8яд.5в: the dark oil under a white-yellow flame on
	# noise, grey smoke over it.
	material.albedo_color = Color(ChamberFx.OIL, ModuleEffects.ZONE_ALPHA)
	zone.material = material
	var floor_mark := MeshInstance3D.new()
	floor_mark.name = "Floor"
	floor_mark.mesh = disc
	floor_mark.material_override = material
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(floor_mark)
	var flame := ChamberFx.flame_disc(zone.radius)
	zone.flame = flame.material_override as ShaderMaterial
	zone.add_child(flame)
	fx.add_child(zone)
	zone.global_transform = Transform3D(Basis.IDENTITY, zone.origin + Vector3(0.0, ModuleEffects.TRACE_HEIGHT, 0.0))
	ChamberFx.flames(zone, zone.origin, zone.radius, zone.life)
	_zones.append(zone)
	_burn_due(zone)


## A strip of fire before the player that burns enemies standing on it.
func _arson() -> void:
	_arson_zone(
		fx._tune(&"mod/arson_length"), fx._tune(&"mod/arson_width"), fx._tune(&"mod/arson_sec"),
		fx._tune(&"mod/arson_tick_damage"), fx._tune(&"mod/arson_tick_sec"), 0.0, 0.0
	)


## The arson with its numbers; with `afterburn_sec` one burnt by it burns on
## `afterburn_dps` after he leaves the strip (rules §3а).
func _arson_zone(length: float, width: float, life: float, tick_damage: float, tick_sec: float,
		afterburn_dps: float, afterburn_sec: float) -> void:
	var zone := ModuleEffects.FireZone.new()
	zone.name = "FireZone"
	zone.origin = ModuleEffects._flat(fx._player.global_position)
	zone.direction = fx._aim()
	zone.length = length
	zone.width = width
	zone.life = life
	zone.tick_sec = maxf(tick_sec, 0.01)
	# §8щ.3: a stronger shot's fire burns stronger (its ticks come after the cast).
	zone.tick_damage = tick_damage * fx._cast_scale
	zone.afterburn_dps = afterburn_dps * fx._cast_scale
	zone.afterburn_sec = afterburn_sec
	zone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box := BoxMesh.new()
	box.size = Vector3(zone.width, 0.04, zone.length)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Palette.ORANGE, ModuleEffects.ZONE_ALPHA)
	zone.material = material
	var floor_mark := MeshInstance3D.new()
	floor_mark.name = "Floor"
	floor_mark.mesh = box
	floor_mark.material_override = material
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mark.position = Vector3(0.0, 0.0, -zone.length * 0.5)
	zone.add_child(floor_mark)
	fx.add_child(zone)
	zone.global_transform = Transform3D(
		Basis.looking_at(zone.direction, Vector3.UP), zone.origin + Vector3(0.0, ModuleEffects.TRACE_HEIGHT, 0.0)
	)
	_zones.append(zone)
	Events.sfx_loop.emit(&"arson_fire", zone, true)  # Task 47.7b, No. 31: it burns (gone with it).
	# The first tick lands with the cast.
	_burn_due(zone)


func _advance_zones(delta: float) -> void:
	for i in range(_zones.size() - 1, -1, -1):
		var zone := _zones[i]
		if not is_instance_valid(zone):
			_zones.remove_at(i)
			continue
		zone.age += delta
		_burn_due(zone)
		var left := zone.life - zone.age
		if left <= 0.000001:
			_zones.remove_at(i)
			zone.queue_free()
		elif left < ModuleEffects.ZONE_FADE_SEC:
			zone.material.albedo_color.a = ModuleEffects.ZONE_ALPHA * left / ModuleEffects.ZONE_FADE_SEC
			if zone.flame != null:
				zone.flame.set_shader_parameter(&"fade", left / ModuleEffects.ZONE_FADE_SEC)


## Every tick that has come due by the zone's age: at 0, then every `tick_sec`
## while the zone lives.
func _burn_due(zone: ModuleEffects.FireZone) -> void:
	while zone.next_tick_at <= zone.age + 0.000001 and zone.next_tick_at < zone.life - 0.000001:
		zone.next_tick_at += zone.tick_sec
		zone.ticks += 1
		for enemy in fx._targets():
			if zone.covers(enemy.global_position):
				fx._strike(enemy, zone.tick_damage, Vector3.ZERO, 0.0, &"arson")
				if zone.afterburn_sec > 0.0 and not HouseGuard.against(enemy, &"arson"):
					_afterburn[enemy.get_instance_id()] = {
						"enemy": enemy, "left": zone.afterburn_sec, "dps": zone.afterburn_dps, "tick": zone.tick_sec,
					}


## Burning on after the fire (rules §3а): off the strips, `dps` in ticks of the
## zone's, until the time is out; back on a strip, the zone burns it instead.
func _advance_afterburn(delta: float) -> void:
	for id: int in _afterburn.keys():
		var burn: Dictionary = _afterburn[id]
		# Freed (killed and gone) since it was set alight: a typed variable must not
		# take it, nor a typed array be asked about it (Q-10); the entry just goes.
		var held: Variant = burn["enemy"]
		if not is_instance_valid(held) or not fx._targets().has(held):
			_afterburn.erase(id)
			continue
		var enemy := held as Node3D
		var in_fire := false
		for zone in _zones:
			if is_instance_valid(zone) and zone.covers(enemy.global_position):
				in_fire = true
				break
		if in_fire:
			continue
		var tick := maxf(fx._tune(&"mod/arson_tick_sec"), 0.01)
		burn["acc"] = float(burn.get("acc", 0.0)) + minf(delta, burn["left"])
		burn["left"] = float(burn["left"]) - delta
		while burn["acc"] >= tick - 0.000001:
			burn["acc"] -= tick
			fx._strike(enemy, float(burn["dps"]) * tick, Vector3.ZERO, 0.0, &"arson")
		if burn["left"] <= 0.000001:
			_afterburn.erase(id)


## Enemies burning on after the fire now.
func afterburn_count() -> int:
	return _afterburn.size()


## True while `enemy` burns on after the fire.
func is_afterburning(enemy: Node3D) -> bool:
	return enemy != null and _afterburn.has(enemy.get_instance_id())
