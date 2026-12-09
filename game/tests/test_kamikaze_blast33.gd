## Task 33.12a (rules §8ян.11; the author's pick of the critic's frames: «свечение
## + взрыв, без писка; сейчас вообще непонятно, что он взрывается», and of 33.12b
## the sparks, the parts and the warm fireball): lit, the bomb swells into a
## red-orange ball of light 0.28 → 0.68 m across (the critic's sketch the author saw), beating 4 → 12 times a second,
## its warm light on the floor, sparks off it; a hit's flinch 0.15 s at most; its
## ring cut by what its blast cannot pass (Telegraph.show_blast); the blast warm -
## no white flash, no hit-stop - its fireball red-orange, the shock ring, the dust,
## the scorch, its own sound; its tanks, detonator and scraps flung 3-4 m, lying
## there.
extends TestCase

const KAMIKAZE_SCENE := preload("res://enemies/kamikaze.tscn")
const SOURCE := &"test_kamikaze_blast33"
const TICK := 1.0 / 60.0
## A wall of a block east of the kamikaze: its near face this far off.
const WALL_AT := 1.5

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## A room's floor and walls (and, `walled`, a long block WALL_AT east), the
## kamikaze in its middle with nobody to run at.
func _kamikaze(walled: bool = false) -> Kamikaze:
	var layout := Arena.default_layout()
	if walled:
		layout.obstacles.append(Rect2(WALL_AT, -6.0, 1.0, 12.0))
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(layout)
	var kamikaze := KAMIKAZE_SCENE.instantiate() as Kamikaze
	kamikaze.setup(null, null)
	add_node(kamikaze)
	return kamikaze


func _look(kamikaze: Kamikaze) -> KamikazeLook:
	return kamikaze.get_node_or_null(^"Visual/Look") as KamikazeLook


## The glow's size across without its beat's swell (the beat at most GLOW_BEAT more).
static func _across(look: KamikazeLook) -> Vector2:
	var drawn := look.glow.scale.x
	return Vector2(drawn / (1.0 + KamikazeLook.GLOW_BEAT), drawn)


func test_lit_the_bomb_glows_beats_faster_and_spits_sparks() -> bool:
	Tuning.add_modifier(SOURCE, &"kamikaze/fuse", Tuning.Op.SET, 3.0)
	var kamikaze := _kamikaze()
	await physics_frames(3)
	var look := _look(kamikaze)
	check(look != null and look.has_model(), "control: its look with its model")
	if look == null or not look.has_model():
		return true
	check(look.glow != null and not look.glow.visible and not look.glow_light.visible and not look.sparks.emitting, "33.12a not lit: no glow, no light, no sparks")
	kamikaze.light()
	await physics_frames(2)
	check(look.glow.visible and look.glow_light.visible and look.sparks.emitting, "33.12a lit: the glow, its light, the sparks")
	var early := _across(look)
	check(early.x <= 0.28 + 0.02 and early.y >= 0.28 - 0.02, "33.12a as it is lit: 0.28 m across (%.3f-%.3f)" % [early.x, early.y])
	var color := (look.glow.material_override as StandardMaterial3D).albedo_color
	check(color.r > 1.0 and color.g < color.r * 0.4 and color.b < color.g, "33.12a red-orange, glowing: %s" % color)
	check(look.glow_light.light_color.r > look.glow_light.light_color.g and look.glow_light.light_color.g > look.glow_light.light_color.b, "33.12a its light warm")
	var early_beats := await _beats(look, 0.6)
	var energy := look.glow_light.light_energy
	while kamikaze.fuse_left() > 0.75:
		await physics_frames(1)
	var late_beats := await _beats(look, 0.6)
	var late := _across(look)
	check(late.y >= 0.6 and late.x <= 0.68 + 0.01, "33.12a near the blast: 0.68 m across (%.3f-%.3f)" % [late.x, late.y])
	check(late_beats >= early_beats + 3, "33.12a it beats faster to the blast: %d then %d in 0.6 s" % [early_beats, late_beats])
	check(early_beats >= 2 and early_beats <= 3 and late_beats >= 6 and late_beats <= 8, "33.12a ~4 a second lit, ~11 near the blast: %d, %d in 0.6 s" % [early_beats, late_beats])
	check(look.glow_light.omni_range > 3.0 and look.glow_light.light_energy >= energy * 0.6, "33.12a its light over the floor of the ring: %.1f m" % look.glow_light.omni_range)
	return true


## The glow's beats over `seconds` (its swell's peaks).
func _beats(look: KamikazeLook, seconds: float) -> int:
	var sizes: Array[float] = []
	for frame in roundi(seconds / TICK):
		await physics_frames(1)
		sizes.append(look.glow.scale.x)
	var peaks := 0
	for i in range(1, sizes.size() - 1):
		peaks += 1 if sizes[i] > sizes[i - 1] and sizes[i] >= sizes[i + 1] else 0
	return peaks


func test_a_hit_is_a_short_flinch() -> bool:
	var kamikaze := _kamikaze()
	await physics_frames(3)
	var look := _look(kamikaze)
	if look == null or not look.has_model():
		check(false, "control: its look with its model")
		return true
	look.flash()
	await physics_frames(1)
	check_eq(look.current_action(), KamikazeLook.HURT, "control: a hit on it - its flinch")
	var frames := 0
	while look.current_action() == KamikazeLook.HURT and frames < 60:
		await physics_frames(1)
		frames += 1
	check(float(frames) * TICK <= 0.15 + 2.0 * TICK, "33.12a the flinch 0.15 s at most: %.2f s" % (float(frames) * TICK))
	return true


func test_its_ring_stops_where_its_blast_does() -> bool:
	var kamikaze := _kamikaze(true)
	await physics_frames(3)
	kamikaze.light()
	await physics_frames(2)
	var points: PackedVector3Array = kamikaze.telegraph.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var east := -INF
	for point in points:
		east = maxf(east, kamikaze.telegraph.to_global(point).x)
	check(not points.is_empty(), "control: its ring drawn")
	check(east <= WALL_AT + 0.05, "33.12a its ring cut by the block %.1f m east: it reaches %.2f m" % [WALL_AT, east])
	return true


func test_its_blast_warm_with_its_parts_and_sound() -> bool:
	var kamikaze := _kamikaze()
	await physics_frames(3)
	var parent := kamikaze.get_parent()
	var heard: Array[Vector3] = []
	var on_blast := func(at: Vector3) -> void: heard.append(at)
	Events.kamikaze_blasted.connect(on_blast)
	var stops := [0]
	var on_stop := func(_seconds: float) -> void: stops[0] += 1
	Events.hit_stop_requested.connect(on_stop)
	var centre := Kamikaze.flat(kamikaze.global_position)
	kamikaze.light()
	kamikaze.blow()
	await physics_frames(1)
	Events.kamikaze_blasted.disconnect(on_blast)
	Events.hit_stop_requested.disconnect(on_stop)
	check_eq(heard.size(), 1, "33.12a its own sound once (Events.kamikaze_blasted)")
	check_eq(stops[0], 0, "33.12a no hit-stop: that is «Синтез»'s")
	var flash := parent.get_node_or_null(^"FxFlash")
	var light := flash.get_child(0) as OmniLight3D if flash != null and flash.get_child_count() > 0 else null
	check(light != null and light.light_color.b < light.light_color.g and light.light_color.g < light.light_color.r * 0.6, "33.12a its flash warm, not white: %s" % (light.light_color if light != null else Color.BLACK))
	var ball := parent.get_node_or_null(^"FxFireball/Ball") as MeshInstance3D
	var material := ball.material_override as ShaderMaterial if ball != null else null
	check(material != null, "control: its fireball")
	if material != null:
		var core: Color = material.get_shader_parameter(&"core_color")
		var fire: Color = material.get_shader_parameter(&"fire_color")
		check(fire.g < fire.r * 0.6 and fire.b < fire.g, "33.12a the fireball red-orange, not «Синтез»'s white-amber: %s" % fire)
		check(core.b < 0.7, "33.12a its core hot, not white: %s" % core)
		# Not set: the shader's own light grey (0.22).
		var smoke: Variant = material.get_shader_parameter(&"smoke_color")
		check(smoke == null or (smoke as Color).r >= 0.18, "33.12a its smoke light, not soot: %s" % [smoke])
	for part: String in ["FxShock", "FxDust", "FxScorch"]:
		check(parent.get_node_or_null(NodePath(part)) != null, "33.12a its %s" % part)
	var pile := _arena.get_node_or_null(^"Geometry/KamikazeParts")
	check(pile != null and pile.get_children().filter(func(n: Node) -> bool: return n is RigidBody3D).size() == 3 + 4, "33.12a its parts in the room: two tanks, the detonator, four scraps")
	if pile == null:
		return true
	await seconds(4.5)
	for body in pile.get_children():
		var part := body as RigidBody3D
		if part == null:
			continue
		var off := Vector2(part.global_position.x - centre.x, part.global_position.z - centre.z).length()
		check(part.freeze and part.global_position.y < 0.5, "33.12a %s lies on the floor" % part.name)
		check(off >= 2.0 and off <= 5.0, "33.12a %s flung 3-4 m: %.1f m" % [part.name, off])
		print("NOTE 33.12a part at %.2f m" % off)
	await seconds(2.0)
	check(is_instance_valid(pile) and pile.get_child_count() == 7, "33.12a they lie there on")
	return true
