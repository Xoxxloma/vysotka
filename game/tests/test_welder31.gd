## Rules §8ял.2 (the author after task 30: «дальник с горелкой вообще непонятно
## что стреляет»; his answer «луч, но читаемый»): the welder's warning a thick
## (~0.25 m) pulsing red line from the torch at the hero; its beam a thick
## white-blue core in an amber halo (no teal, no gold), sparks at the torch and
## at its end; the hero in it sparks and sizzles (Events.welder_burned); the
## floor under its end scorched - dark, gone in 2 s, no harm; 2 s between beams
## (was 3). The rest as before (test_welder24).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const WELDER_SCENE := preload("res://enemies/welder.tscn")
const SOURCE := &"test_welder31"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> Welder:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"welder_room"
	layout.size = Vector2(24.0, 30.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var welder := WELDER_SCENE.instantiate() as Welder
	welder.setup(_player, _arena.nav)
	welder.position = Vector3(0.0, 0.0, 5.0)
	add_node(welder)
	return welder


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## The telegraph's line: its strip's width (the decal's polygon) and alpha.
func _line_alphas(welder: Welder, frames_long: int) -> Array[float]:
	var out: Array[float] = []
	for i in frames_long:
		await physics_frames(1)
		if not welder.is_warning():
			break
		out.append(_drawn_alpha(welder.telegraph))
	return out


## The strongest alpha the telegraph draws now (its ImmediateMesh's colours).
func _drawn_alpha(telegraph: Telegraph) -> float:
	var most := 0.0
	var mesh := telegraph.mesh
	if mesh == null or not telegraph.visible:
		return most
	for surface in mesh.get_surface_count():
		var colours: Variant = mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		if colours is PackedColorArray:
			for colour in colours as PackedColorArray:
				most = maxf(most, colour.a)
	return most


func test_the_numbers() -> bool:
	check_near(Welder.TUNING_OWN[&"welder/cooldown"], 2.0, "§8ял.2 2 s between beams (was 3)")
	check_near(Welder.TUNING_OWN[&"welder/scorch_sec"], 2.0, "§8ял.2 the scorch gone in 2 s")
	check_near(Welder.WARN_WIDTH, 0.25, "§8ял.2 the warning line ~0.25 m")
	return true


func test_its_warning_thick_and_pulsing() -> bool:
	var welder := _begin()
	check(await _until(func() -> bool: return welder.is_warning(), 4.0), "control: its warning")
	check_near(welder.warn_width(), 0.25, "§8ял.2 0.25 m thick")
	var alphas := await _line_alphas(welder, 40)
	check(alphas.size() >= 20, "control: the warning's frames: %d" % alphas.size())
	if alphas.size() >= 20:
		check(alphas.max() - alphas.min() > 0.3, "§8ял.2 it pulses: alpha %.2f-%.2f" % [alphas.min(), alphas.max()])
	return true


func test_its_beam_white_blue_in_amber_sparks_at_both_ends() -> bool:
	var welder := _begin()
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	await physics_frames(2)
	var core := welder.get_node(^"Core") as MeshInstance3D
	var halo := welder.get_node(^"Arc") as MeshInstance3D
	var core_colour := ((core.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color
	var halo_colour := ((halo.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color
	check(core.visible and halo.visible, "§8ял.2 the core and its halo")
	check(core_colour.s < 0.35 and core_colour.v > 0.9 and core_colour.b >= core_colour.r, "§8ял.2 the core white-blue (no teal): %s" % core_colour)
	check(halo_colour.h < 0.1 and halo_colour.s > 0.6, "§8ял.2 the halo amber (orange, not gold): %s" % halo_colour)
	check(Welder.CORE_RADIUS >= 0.06 and Welder.ARC_RADIUS >= 0.15, "§8ял.2 thick")
	# Drawn along its aim, torch to end (it was stretched up in the world: a slab from the camera).
	var from: Vector3 = welder.call(&"_beam_from")
	var end := welder.beam_end()
	var reach := Vector2(end.x - from.x, end.z - from.z)
	for rod: MeshInstance3D in [core, halo]:
		var axis := rod.global_transform.basis.y
		check(absf(axis.y) < 0.05 * axis.length(), "§8ял.2 %s lies flat: %s" % [rod.name, axis])
		check_near(Vector2(axis.x, axis.z).length(), reach.length(), "§8ял.2 %s torch to end" % rod.name, 0.05)
		check(Vector2(axis.x, axis.z).normalized().dot(reach.normalized()) > 0.99, "§8ял.2 %s along its aim" % rod.name)
	for part: String in ["TorchSparks", "EndSparks"]:
		var sparks := welder.get_node(NodePath(part)) as CPUParticles3D
		check(sparks.emitting, "§8ял.2 %s while it burns" % part)
	var spark_colour := ((((welder.get_node(^"EndSparks") as CPUParticles3D).mesh) as BoxMesh).material as StandardMaterial3D).albedo_color
	check(spark_colour.s < 0.6, "the sparks a white amber, not our gold: %s" % spark_colour)
	await _until(func() -> bool: return not welder.is_beaming(), 3.0)
	await physics_frames(1)
	check(not (welder.get_node(^"EndSparks") as CPUParticles3D).emitting, "no sparks after it")
	return true


func test_the_hero_in_it_sparks_and_sizzles() -> bool:
	var welder := _begin()
	var sizzles: Array[Vector3] = []
	var heard := func(at: Vector3) -> void: sizzles.append(at)
	Events.welder_burned.connect(heard)
	check(await _until(func() -> bool: return welder.is_burning_hero(), 4.0), "control: the beam on him")
	await physics_frames(2)
	check((welder.get_node(^"HitSparks") as CPUParticles3D).emitting, "§8ял.2 he sparks")
	await seconds(1.0)
	Events.welder_burned.disconnect(heard)
	check(sizzles.size() >= 2 and sizzles.size() <= 4, "§8ял.2 he sizzles (every 0.35 s): %d in ~1 s" % sizzles.size())
	return true


func test_the_floor_scorched_dark_gone_in_2_s_no_harm() -> bool:
	var welder := _begin()
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	await seconds(0.5)
	check(welder.scorches_seen() >= 1, "§8ял.2 the floor under its end scorched: %d" % welder.scorches_seen())
	_player.teleport(Vector3(8.0, 0.0, -8.0))
	await _until(func() -> bool: return not welder.is_beaming(), 3.0)
	var hp := _player.health.hp
	for node in welder.find_children("Scorch*", "MeshInstance3D", false, false):
		var mark := node as MeshInstance3D
		if mark.visible:
			var colour := (mark.material_override as StandardMaterial3D).albedo_color
			check(colour.v < 0.5, "§8ял.2 dark: %s" % colour)
	await seconds(2.1)
	check_eq(welder.scorches_seen(), 0, "§8ял.2 gone in 2 s")
	check_near(_player.health.hp, hp, "no harm from it", 0.01)
	return true


func test_two_seconds_between_beams() -> bool:
	var welder := _begin()
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	check(await _until(func() -> bool: return not welder.is_beaming(), 3.0), "control: its end")
	var waited := 0
	while not welder.is_warning() and waited < 300:
		await physics_frames(1)
		waited += 1
	check_near(waited / 60.0, 2.0, "§8ял.2 its next warning 2 s after", 0.1)
	return true
