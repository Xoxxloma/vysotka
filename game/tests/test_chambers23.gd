## Rules §8яб (task 23), slice A: the chambers' own actions in the presets'
## drum. «Синтез» - its core thrown to the aim draws the enemies 1.5 s (a brute
## half, none of the bosses, the Brigade's workers, the fused, the antennas, the
## core), then blasts there; the cursed one - a discharge at every enemy in the
## camera's frame, none off it, no push; «Керогаз» - a canister on an arc, its
## pool at the aim (10 m at most, short of a wall); «Таран-привод» - a wide
## swing, its floor wet: a push over it slides half as far again; the aim - the
## mouse's point (10 m at most), the stick's nearest group in its cone or 7 m;
## the landing's outline while the throw is under the hammer; a setup's recharge
## half. The old drum (preset -1) as it was.
## Slice B (§8яб.8): each chamber's own look (violet only the cursed one's, in
## the glitch's group), the cursed one's tear of the screen (a frame with the
## glitches off), each chamber's own shot's sound. §8яд.5в (task 25, the author:
## no hero's teal, no orange in the chambers' effects): every look in white,
## grey, steel or a white-yellow heat - «Разрядник» a white bolt with sparks,
## «Помеха» broken white arcs and static, «Панцирь» steel plates shattering,
## «Таран» a wet sheen with mist, «Керогаз» a heat flame and its canister's
## shards, «Сцепка» a steel chain.
extends TestCase

const SOURCE := &"test_chambers23"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _trophies: Trophies
var _psychosis: PsychosisLoop


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z (the mouse's point 5 m ahead); the
## rewards' drum of preset 3 with `ids` in chambers 2, 3 ... (a boss's trophy in
## its slot, §8яф.2); in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_knob(&"drum/cooldown", 6.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_trophies = rig.trophies
	_psychosis = rig.psychosis
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	var chamber := 1
	for id in ids:
		if ModuleDb.is_trophy(id):
			check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
		else:
			_controller.install(chamber, id)
			chamber += 1


## §8яф.7 (task 55): a strong strike now - its windup, its blow («Таран-привод» in
## its slot: a sweep). The grab's button the strike's.
func _strong_strike() -> void:
	_knob(&"grab/enabled", 0.0)
	var strike := _player.get_node(^"WeaponMount/Strike") as Strike
	check(strike.try_strike(), "control: the strong strike begins")
	await seconds(strike.windup() + 0.1)


func _enemy(scene: PackedScene, at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _fire(chamber: int) -> void:
	_controller.drum.hammer = chamber
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: chamber %d fired" % (chamber + 1))


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


func test_synth_s_core_draws_then_blasts_at_the_aim() -> bool:
	_stage([&"heartburst"])
	# The core lands 5 m ahead (the mouse's point): a creep and a brute 3.5 m
	# beside it, one more by it, one far.
	var landing := Vector3(0.0, 0.0, -5.0)
	var creep := _enemy(CREEP_SCENE, landing + Vector3(3.5, 0.0, 0.0))
	var brute := _enemy(BRUTE_SCENE, landing + Vector3(-3.5, 0.0, 0.0))
	var near := _enemy(CREEP_SCENE, landing + Vector3(0.0, 0.0, -1.5))
	var far := _enemy(CREEP_SCENE, landing + Vector3(0.0, 0.0, -9.0))
	await physics_frames(3)
	var landed: Array = []
	_effects.throw_landed.connect(func(kind: StringName, at: Vector3) -> void: landed.append([kind, at]))
	_fire(1)
	await seconds(0.55)
	check(landed.size() == 1 and landed[0][0] == ModuleEffects.THROW_CORE, "§8яб.2 the core thrown")
	if landed.is_empty():
		return true
	check(_flat(landed[0][1]).distance_to(landing) < 0.3, "§8яб.2 at the aim's point: %s" % landed[0][1])
	check_eq(_effects.cores(), 1, "it draws")
	var creep_from := _flat(creep.global_position).distance_to(landing)
	var brute_from := _flat(brute.global_position).distance_to(landing)
	await seconds(0.6)
	var creep_drawn := creep_from - _flat(creep.global_position).distance_to(landing)
	var brute_drawn := brute_from - _flat(brute.global_position).distance_to(landing)
	check(creep_drawn > 1.0, "§8яб.2 drawn to the core: %.2f m in 0.6 s" % creep_drawn)
	check(brute_drawn > 0.1 and brute_drawn < creep_drawn * 0.75, "§8яб.2 the brute half: %.2f vs %.2f" % [brute_drawn, creep_drawn])
	check_near(creep.health.hp, 1000.0, "§8яб.2 the pull hurts nobody")
	await seconds(1.0)
	check_eq(_effects.cores(), 0, "§8яб.2 1.5 s, then the blast")
	for enemy: Enemy in [creep, near]:
		check_near(1000.0 - enemy.health.hp, 60.0, "§8яб.2 the blast: 60 within 5 m of the core", 0.01)
	check_near(far.health.hp, 1000.0, "none 9 m off")
	# §8яб.2: they no core draws (bodies out of the tree: freed here, or they leak).
	var bodies: Array[Node] = [Boss.new(), BrigadeWorker.new(), Creep.new()]
	check(not ModuleEffects.drawn(bodies[0]), "not the boss")
	check(not ModuleEffects.drawn(bodies[1]), "not the Brigade's workers")
	check(ModuleEffects.drawn(bodies[2]), "a creep")
	for body in bodies:
		body.free()
	return true


## Rules §8яб.3 (the cursed shot's before §8яу.1; kept for «Срыв по заказу» and
## «Белый шум», §8яу.18-19): a screen's discharge strikes everyone in the frame.
func test_a_screen_s_discharge_strikes_everyone_in_the_frame_none_off_it() -> bool:
	_stage([])
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_node(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 10.0), Vector3.ZERO)
	camera.current = true
	var seen := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, -2.0))
	var seen_far := _enemy(CREEP_SCENE, Vector3(-6.0, 0.0, 2.0))
	var off := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 60.0))
	await physics_frames(3)
	var discharged := [0]
	_effects.screen_discharged.connect(func() -> void: discharged[0] += 1)
	_effects.discharge_screen(80.0, &"discharge")
	await physics_frames(1)
	check_eq(discharged[0], 1, "control: discharged")
	for enemy: Enemy in [seen, seen_far]:
		check_near(1000.0 - enemy.health.hp, 80.0, "§8яб.3 every enemy in the frame: its damage", 0.01)
		check(enemy.knockback_velocity().length() < 0.01, "§8яб.3 no push: a discharge")
	check_near(off.health.hp, 1000.0, "§8яб.3 none off the frame")
	return true


func test_the_canister_s_pool_at_the_aim_short_of_a_wall() -> bool:
	_stage([&"arson"])
	var landing := Vector3(0.0, 0.0, -5.0)
	var inside := _enemy(CREEP_SCENE, landing + Vector3(1.2, 0.0, 0.0))
	var outside := _enemy(CREEP_SCENE, landing + Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	_fire(1)
	await seconds(0.6)
	var pools := _effects.find_children("FirePool", "", true, false)
	check_eq(pools.size(), 1, "§8яб.4 the canister broke into its pool")
	if pools.is_empty():
		return true
	var pool := pools[0] as Node3D
	check(_flat(pool.global_position).distance_to(landing) < 0.3, "§8яб.4 at the aim's point: %s" % pool.global_position)
	check_near(float(pool.get(&"radius")), 2.0, "§8яб.4 4 m across")
	await seconds(1.0)
	check(inside.health.hp < 1000.0 - 10.0, "§8яб.4 one in it burns: %.0f" % (1000.0 - inside.health.hp))
	check_near(outside.health.hp, 1000.0, "one out of it not")
	return true


func test_the_throw_s_aim_mouse_ten_metres_stick_its_group_or_seven() -> bool:
	_stage([])
	await physics_frames(2)
	# The mouse's point, 5 m ahead (the override's reach).
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -5.0)) < 0.05, "§8яб.6 the mouse: the point under it")
	_knob(&"mod/throw_reach", 3.0)
	check_near(_flat(_effects.throw_point()).length(), 3.0, "§8яб.6 no farther than the reach (its knob)", 0.05)
	Tuning.remove_modifiers(SOURCE)
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	# The stick: no enemy in its cone - 7 m along it.
	_player.set(&"_gamepad", true)
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -7.0)) < 0.05, "§8яб.7а the stick, no enemies: 7 m")
	# A group in its cone: its middle; one aside of the cone counts nothing.
	_enemy(CREEP_SCENE, Vector3(-1.0, 0.0, -9.0))
	_enemy(CREEP_SCENE, Vector3(1.0, 0.0, -9.0))
	_enemy(CREEP_SCENE, Vector3(6.0, 0.0, -3.0))
	await physics_frames(3)
	check(_flat(_effects.throw_point()).distance_to(Vector3(0.0, 0.0, -9.0)) < 0.1, "§8яб.7а the nearest group in the cone: its middle (%s)" % _effects.throw_point())
	return true


func test_the_landing_s_outline_while_the_throw_is_under_the_hammer() -> bool:
	_stage([&"arson", &"kinetic"])
	await physics_frames(2)
	_controller.drum.hammer = 1
	_controller.advance(_controller.cooldown_left() + 0.01)
	await physics_frames(2)
	check(_effects.is_marker_shown(), "§8яб.6 the canister under the hammer, charged: its outline")
	check(_effects.marker_point().distance_to(_flat(_effects.throw_point())) < 0.05, "at the landing")
	_controller.combat_active = false
	await physics_frames(2)
	check(not _effects.is_marker_shown(), "no enemies to fight: none")
	_controller.combat_active = true
	_controller.drum.hammer = 2
	await physics_frames(2)
	check(not _effects.is_marker_shown(), "a passive under the hammer: none")
	return true


func test_ram_drive_s_swing_and_its_wet_floor() -> bool:
	# A wet floor a test before left lying (the hero's parent is the root here) is not this one's.
	for old in tree.get_nodes_in_group(WetFloor.GROUP):
		old.free()
	_stage([&"ram_drive"])
	var struck := _enemy(CREEP_SCENE, Vector3(0.6, 0.0, -3.3))
	# It stands where it is till the blow (a creep walks to the hero: inside 2.4 m it is a near one).
	struck.set_physics_process(false)
	var behind := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 3.0))
	await physics_frames(3)
	await _strong_strike()
	check_near(1000.0 - struck.health.hp, 10.0, "§8яф.13 the sweep: one past the strike's own 2.4 m - half the strong strike's 20", 0.01)
	check(struck.knockback_velocity().length() > 3.0, "and the strike's push")
	check_near(behind.health.hp, 1000.0, "none behind the hero")
	var wets := tree.get_nodes_in_group(WetFloor.GROUP)
	check_eq(wets.size(), 1, "§8яб.5 its floor wet")
	if wets.is_empty():
		return true
	var wet := wets[0] as WetFloor
	check(wet.covers(Vector3(0.0, 0.0, -3.0)) and not wet.covers(Vector3(0.0, 0.0, 3.0)), "the swing's sector")
	# The same push on the wet floor and off it: half as far again.
	var on := _enemy(CREEP_SCENE, Vector3(-1.0, 0.0, -1.0))
	var dry := _enemy(CREEP_SCENE, Vector3(-1.0, 0.0, 6.0))
	await physics_frames(3)
	var from_on := on.global_position
	var from_dry := dry.global_position
	on.apply_knockback(Vector3(0.0, 0.0, -1.0) * 10.0)
	dry.apply_knockback(Vector3(0.0, 0.0, 1.0) * 10.0)
	await seconds(1.0)
	var slid := _flat(on.global_position - from_on).length()
	var walked := _flat(dry.global_position - from_dry).length()
	check(walked > 0.5 and slid / walked > 1.3 and slid / walked < 1.7, "§8яб.5 slides half as far again: %.2f vs %.2f m" % [slid, walked])
	await seconds(4.0)
	check(tree.get_nodes_in_group(WetFloor.GROUP).is_empty(), "§8яб.5 dry after 5 s")
	return true


func test_a_setup_s_recharge_is_half() -> bool:
	_stage([&"stun"])
	await physics_frames(2)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	_fire(1)
	check_near(_controller.cooldown_left(), 3.0, "§8яб.7а after a setup («Помеха»): half the cooldown", 0.05)
	_fire(0)
	check_near(_controller.cooldown_left(), 6.0, "after the wave: the whole", 0.05)
	check(is_instance_valid(creep), "control")
	return true


func test_the_old_drum_keeps_the_old_ones() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", -1.0)
	DrumController.numbers_of = -99
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	rig.drum.setup(rng)
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	_effects.cast(&"heartburst")
	check(1000.0 - near.health.hp >= 59.9, "the old drum's «Синтез»: the blast round the hero at once")
	check_eq(_effects.cores(), 0, "no core thrown")
	var audio := AudioDirector.new()
	add_node(audio)
	await frames(2)
	check_eq(audio.shot_sound(&"chain"), &"shot_wave", "§8яб.8 the old drum: every shot the wave's sound")
	return true


# --- slice B: the looks (§8яб.8) ---------------------------------------------------

## The nodes under the hero's effects named `pattern` (they are renamed as they repeat).
func _fx(pattern: String) -> Array[Node]:
	return _effects.find_children(pattern, "", true, false)


## The colours of the plain materials under `node` (its own and its meshes').
func _colours(node: Node) -> Array[Color]:
	var out: Array[Color] = []
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "GeometryInstance3D", true, false))
	for item in nodes:
		var geometry := item as GeometryInstance3D
		if geometry == null:
			continue
		var material := geometry.material_override as StandardMaterial3D
		if material == null and geometry is MeshInstance3D and (geometry as MeshInstance3D).mesh != null:
			material = (geometry as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if material != null and not material.vertex_color_use_as_albedo:
			out.append(material.albedo_color)
	return out


## Amber of the technics: hue at most 0.09 (QA's gold of the elite is 0.1-0.16), warm.
static func _amber(colour: Color) -> bool:
	return colour.h <= 0.09 and colour.s >= 0.5 and colour.r > colour.b


static func _teal(colour: Color) -> bool:
	return absf(colour.h - Palette.HERO.h) < 0.03 and colour.s > 0.3


## Task 57: the glitch's white (its static's contour), no hue.
static func _glitch_white(colour: Color) -> bool:
	return Color(colour, 1.0).is_equal_approx(Palette.GLITCH) or (colour.s < 0.1 and colour.v > 0.85)


## §8яд.5в: the art bible's monochrome - white, grey, steel, a white-yellow heat at
## most (low saturation) or dark: no teal, no amber, no red, no violet.
static func _mono(colour: Color) -> bool:
	return colour.s < 0.35 or colour.v < 0.3


func test_each_chamber_s_own_look_in_its_colour() -> bool:
	_stage([&"ram_drive"])
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await physics_frames(3)
	# «Разрядник»: broken lightning with branches - §8яд.5в white, a pale glow
	# along it, sparks where it strikes.
	_effects.cast(&"chain")
	var bolts := _fx("FxBolt*")
	check_eq(bolts.size(), 1, "§8яб.8 «Разрядник»: its lightning to the creep")
	if not bolts.is_empty():
		check(bolts[0].get_child_count() > ChamberFx.BOLT_PIECES, "broken in pieces, branching: %d" % bolts[0].get_child_count())
		var colours := _colours(bolts[0])
		check(not colours.is_empty() and colours.all(_mono), "§8яд.5в white, no amber: %s" % [colours])
		check(not bolts[0].is_in_group(ChamberFx.GLITCH_GROUP), "no glitch's")
	check_eq(_fx("FxDischargeGlow*").size(), 1, "§8яд.5в its glow")
	check(_fx("FxSparkBurst*").size() >= 1, "§8яд.5в sparks where it strikes")
	# «Помеха»: arcs along the cone - §8яд.5в broken white ones, static over it.
	_effects.cast(&"stun")
	var radio := _fx("FxRadio*")
	check_eq(radio.size(), 1, "§8яб.8 «Помеха»: its arcs")
	if not radio.is_empty():
		check_eq(radio[0].find_children("Arc*", "", false, false).size(), 4, "four, running out")
		var colours := _colours(radio[0])
		check(not colours.is_empty() and colours.all(_mono) and not colours.any(_teal), "§8яд.5в white, no teal: %s" % [colours])
		check(radio[0].get_node_or_null(^"Static") is CPUParticles3D, "§8яд.5в static over the cone")
	# «Импульс»: the air bent along a ring (the shader of no colour) and dust.
	_effects.cast(&"wave")
	var shock := _fx("FxShock*")
	check_eq(shock.size(), 1, "§8яб.8 «Импульс»: its shock wave")
	if not shock.is_empty():
		var air := (shock[0].get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		check(air != null and air.shader == ChamberFx.AIR_SHOCK, "the air bent (air_shock.gdshader)")
	check_eq(_fx("FxDust*").size(), 1, "dust ringing out")
	# §8яд.5в (task 25): its debris flying, its cracks; no teal in it.
	check_eq(_fx("FxChips*").size(), 1, "§8яд.5в chips of the floor")
	check_eq(_fx("FxCracks*").size(), 1, "the floor cracked")
	for flash_node in _fx("FxFlash*"):
		var lamp := flash_node.get_child(0) as OmniLight3D
		check(lamp != null and lamp.light_color.s < 0.35, "§8яд.5в the fist's flash white: %s" % (lamp.light_color if lamp != null else Color()))
	# «Панцирь»: the plates, one gone with each blow - §8яд.5в steel, shattering.
	_effects.cast(&"casing")
	await frames(2)
	var plates := _fx("FxPlates*")
	check_eq(plates.size(), 1, "§8яб.8 «Панцирь»: its plates")
	if not plates.is_empty():
		var set_of := plates[0] as ChamberFx.Plates
		check_eq(set_of.shown(), _player.get_casing(), "as many as the blows it takes: %d" % _player.get_casing())
		var colours := _colours(set_of)
		check(not colours.is_empty() and colours.all(_mono), "§8яд.5в steel, no amber: %s" % [colours])
		_player.set_casing(maxi(_player.get_casing() - 1, 0))
		await frames(2)
		check_eq(set_of.shown(), _player.get_casing(), "one gone with a blow")
		check_eq(set_of.shattered, 1, "§8яд.5в it shattered")
		check(_fx("FxShatter*").size() >= 1, "its fragments flying")
		_player.set_casing(0)
		await frames(2)
		check(not is_instance_valid(set_of) or set_of.is_queued_for_deletion(), "gone with the last")
	# «Таран»: the swing and its splashes - §8яд.5в a wet sheen, mist (§8яф.7: his
	# strong strike's sweep).
	await _strong_strike()
	var swing := _fx("FxSwing*")
	check_eq(swing.size(), 1, "§8яб.8 «Таран»: its swing")
	if not swing.is_empty():
		var colours := _colours(swing[0])
		check(not colours.is_empty() and colours.all(_mono), "§8яд.5в grey-white, no amber: %s" % [colours])
	var splash := _fx("FxSplash*")
	check_eq(splash.size(), 1, "its splashes")
	if not splash.is_empty():
		check(splash[0].get_node_or_null(^"Mist") is CPUParticles3D, "§8яд.5в and their mist")
	check(is_instance_valid(creep), "control")
	return true


func test_synth_s_and_the_canister_s_looks() -> bool:
	_stage([&"heartburst", &"arson"])
	await physics_frames(3)
	_effects.cast(&"heartburst")
	await seconds(0.55)
	check_eq(_fx("FxFunnel*").size(), 1, "§8яб.8 «Синтез»: sparks drawn to the core")
	var blasts := [0]
	_effects.core_blasted.connect(func(_at: Vector3) -> void: blasts[0] += 1)
	for i in 150:
		if blasts[0] > 0:
			break
		await physics_frames(1)
	check_eq(blasts[0], 1, "its blast")
	check_eq(_fx("FxFlash*").size(), 1, "§8яб.8 its squeeze: a flash")
	var flash := _fx("FxFlash*")
	if not flash.is_empty():
		var light := flash[0].get_child(0) as OmniLight3D
		# §8яд.5в (task 25, the author): white, no orange.
		check(light != null and light.light_color.s < 0.35, "white, no orange: %s" % (light.light_color if light != null else Color()))
	check_eq(_fx("FxFireball*").size(), 1, "§8яд.5в its fireball")
	check(_fx("FxSmoke*").size() == 1 and _fx("FxChips*").size() >= 1, "its smoke column, its debris")
	check(_fx("FxShock*").size() >= 1, "and a wave")
	_effects.cast(&"arson")
	await seconds(0.55)
	var pools := _effects.find_children("FirePool*", "", false, false)
	check_eq(pools.size(), 1, "control: its pool")
	if pools.is_empty():
		return true
	check_eq(_fx("FxCanister*").size(), 1, "§8яд.5в its canister burst: shards, heat, sparks")
	var floor_mark := pools[0].get_node_or_null(^"Floor") as MeshInstance3D
	var oil := floor_mark.material_override as StandardMaterial3D if floor_mark != null else null
	check(oil != null and _mono(oil.albedo_color), "§8яд.5в its oil dark, no amber brown: %s" % (oil.albedo_color if oil != null else Color()))
	var flame := pools[0].get_node_or_null(^"Flame") as MeshInstance3D
	check(flame != null, "§8яб.8 «Керогаз»: flame on noise over the pool")
	if flame != null:
		var material := flame.material_override as ShaderMaterial
		check(material != null and material.shader == ChamberFx.FLAME_POOL, "flame_pool.gdshader")
		if material != null:
			for uniform: StringName in [&"flame_color", &"core_color"]:
				var colour: Color = material.get_shader_parameter(uniform)
				check(_mono(colour) and not _amber(colour), "§8яд.5в its %s a white-yellow heat, no orange: %s" % [uniform, colour])
	check_eq(pools[0].find_children("FxFlames*", "", false, false).size(), 1, "flames and smoke")
	return true


func test_a_screen_s_discharge_the_glitch_s_and_its_tear() -> bool:
	_stage([])
	var creep := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, -2.0))
	await physics_frames(3)
	check(_psychosis != null, "control: the loop's psychosis")
	_effects.discharge_screen(10.0, &"discharge")
	await frames(1)
	var bolts := _fx("FxBolt*")
	check_eq(bolts.size(), 1, "§8яб.8 a discharge of the glitch to the creep")
	if not bolts.is_empty():
		check(bolts[0].is_in_group(ChamberFx.GLITCH_GROUP), "the glitch's (QA: glitch_fx)")
		var colours := _colours(bolts[0])
		check(not colours.is_empty() and colours.all(_glitch_white), "task 57: the glitch's white: %s" % [colours])
		for piece in bolts[0].get_children():
			check(piece.is_in_group(ChamberFx.GLITCH_GROUP), "its pieces too")
	if _psychosis == null:
		return true
	check(_psychosis.is_bursting() and _psychosis.burst_level() == 2, "§8яб.3 the screen torn: the strong burst")
	check(_psychosis.stripes_shown() > 0, "its stripes")
	await seconds(0.6)
	check(not _psychosis.is_bursting(), "a moment")
	# The screen's glitches off (§8н.4): a still white frame, no stripes.
	_knob(&"psychosis/screen_glitch", 0.0)
	_effects.discharge_screen(10.0, &"discharge")
	await frames(1)
	check(_psychosis.is_tear_framed(), "§8яб.3 glitches off: the still white frame")
	check_eq(_psychosis.stripes_shown(), 0, "no stripes")
	await seconds(0.5)
	check(not _psychosis.get_frame().visible, "for a moment")
	check(is_instance_valid(creep), "control")
	return true


# --- slice C: the hero's clips (§8яб.7) ----------------------------------------------

func _hero_look() -> HeroLook:
	for node in _player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The art there (the hero's model, the clips): the look must have them.
func _art_there() -> bool:
	return ResourceLoader.exists(HeroLook.MIXAMO_DIR.path_join("jam_cast.fbx"))


func test_a_clip_mirrored_casts_with_the_drum_s_arm() -> bool:
	_stage([])
	await physics_frames(3)
	var look := _hero_look()
	if not _art_there():
		return true
	check(look != null and look.has_model(), "control: the hero's model with the clips there")
	if look == null or not look.has_model():
		return true
	var skeleton := look.skeleton
	var anim := look.animation_player
	var to_skeleton := anim.get_node(anim.root_node).get_path_to(skeleton)
	var raw := MixamoClip.retarget(load(HeroLook.MIXAMO_DIR.path_join("jam_cast.fbx")) as PackedScene, skeleton, ArtModel.to_root(skeleton, look.model), to_skeleton)
	var mirrored := MixamoClip.mirrored(raw, skeleton)
	var right: Array[String] = ["RightHand"]
	var left: Array[String] = ["LeftHand"]
	var raw_hit := MixamoClip.impact_of_hands(raw, skeleton, right)
	var hit := MixamoClip.impact_of_hands(mirrored, skeleton, left)
	check_near(hit, raw_hit, "§8яб.7 mirrored: the blow at the same second", 0.04)
	var chest := skeleton.find_bone("mixamorig_Spine2")
	var raw_pose := MixamoClip.pose_at(raw, skeleton, raw_hit)
	var pose := MixamoClip.pose_at(mirrored, skeleton, hit)
	var raw_hand: Vector3 = (raw_pose[skeleton.find_bone("mixamorig_RightHand")] as Transform3D).origin - (raw_pose[chest] as Transform3D).origin
	var hand: Vector3 = (pose[skeleton.find_bone("mixamorig_LeftHand")] as Transform3D).origin - (pose[chest] as Transform3D).origin
	check(raw_hand.z > 0.4, "control: «Помеха»'s clip casts with the right, %.2f m out" % raw_hand.z)
	check_near(hand.z, raw_hand.z, "§8яб.7 mirrored: the left - the drum's - out as far", 0.05)
	check_near(hand.x, -raw_hand.x, "on his other side", 0.08)
	check_near(hand.y, raw_hand.y, "as high", 0.05)
	var other: Vector3 = (pose[skeleton.find_bone("mixamorig_RightHand")] as Transform3D).origin - (pose[chest] as Transform3D).origin
	check(other.z < hand.z - 0.3, "the right hand back: %.2f" % other.z)
	return true


func test_the_chambers_clips_are_on_the_hero() -> bool:
	_stage([])
	await physics_frames(3)
	var look := _hero_look()
	if not _art_there():
		return true
	check(look != null and look.has_model(), "control: the hero's model with the clips there")
	if look == null or not look.has_model():
		return true
	var moves := HeroLook.CAST_MOVES.duplicate()
	# §8яф.7 (task 55): «Таран-привод»'s swing is the sweep's, no chamber's.
	moves[&"ram_drive"] = HeroLook.SWEEP_MOVE
	for module: StringName in moves:
		var move: StringName = moves[module]
		var clip := "%s/%s" % [HeroLook.MIXAMO_LIBRARY, move]
		check(look.animation_player.has_animation(clip), "§8яб.7 «%s»: its clip %s" % [module, clip])
		if not look.animation_player.has_animation(clip):
			continue
		var length := look.animation_player.get_animation(clip).length
		var hit := look.move_impact(move)
		check(hit > 0.2 and hit < length - 0.2, "%s: its blow inside the clip, %.2f of %.2f s" % [move, hit, length])
	# The blows where they are on the clips (measured on him): the fists into the
	# floor at 1.37 s; the cursed one's both hands out ahead at 1.0-1.6 s.
	check_near(look.move_impact(&"cast_wave"), 1.37, "«Импульс»: both fists lowest", 0.15)
	var cursed := look.move_impact(&"cast_cursed")
	check(cursed > 0.9 and cursed < 1.7, "the cursed one: both hands out together, %.2f s" % cursed)
	return true


func test_the_strong_strike_that_fires_a_chamber_plays_its_clip() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_knob(&"grab/enabled", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, &"stun")
	_controller.install(2, &"lunge")
	await physics_frames(3)
	var look := _hero_look()
	if not _art_there():
		return true
	check(look != null and look.has_model(), "control: the hero's model with the clips there")
	if look == null or not look.has_model():
		return true
	_controller.drum.hammer = 1
	check_eq(_controller.shot_under_hammer(), &"stun", "control: «Помеха» under the hammer, ready")
	look.call(&"_on_strike_windup")
	check_eq(look.current_action(), "%s/cast_stun" % HeroLook.MIXAMO_LIBRARY, "§8яб.7 the strike that fires «Помеху» plays its clip")
	_controller.drum.hammer = 2
	look.call(&"_on_strike_windup")
	check_eq(look.current_action(), "%s/strike" % HeroLook.MIXAMO_LIBRARY, "«Стриж»: the strike's, as before")
	_controller.drum.hammer = 1
	_controller.combat_active = false
	check_eq(_controller.shot_under_hammer(), ModuleDb.NONE, "no fight: nothing fires")
	look.call(&"_on_strike_windup")
	check_eq(look.current_action(), "%s/strike" % HeroLook.MIXAMO_LIBRARY, "an uncharged strike: the strike's")
	# §8яф.7 (task 55): a strike that goes as «Таран-привод»'s sweep plays its swing.
	check(_controller.take_trophy(&"ram_drive") == 0, "control: «Таран-привод» in its slot")
	var strike := _player.get_node(^"WeaponMount/Strike") as Strike
	check(strike.try_strike() and strike.is_sweeping(), "control: a windup of a sweep")
	check_eq(look.current_action(), "%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.SWEEP_MOVE], "§8яф.7 a sweep: the swing's clip")
	return true


## Rules §8яб.3 (the lead's reading): a discharge's flash (CursedFlash, §3а - the
## cursed shot's before §8яу.1) obeys the screen's glitches - full as it was, weak
## half, off none.
func test_the_discharge_s_flash_obeys_the_screen_glitches() -> bool:
	var flash := CursedFlash.new()
	add_node(flash)
	var cursed := func() -> void: tree.call_group(ModuleEffects.SCREEN_FLASH, &"flash")
	cursed.call()
	check_near(flash.edge_strength(), 1.0, "«полные»: the edges at full")
	check_near(flash.warp_strength(), 1.0, "and the warp")
	flash.advance(0.31)
	check(not flash.is_flashing(), "control: over")
	_knob(&"psychosis/screen_glitch", 0.5)
	cursed.call()
	check_near(flash.edge_strength(), 0.5, "«слабые»: the edges half")
	check_near(flash.warp_strength(), 0.5, "the warp half")
	flash.advance(0.26)
	check_near(flash.edge_strength(), 0.0, "as long as ever: the edges 0.25 s")
	check(flash.warp_strength() > 0.0, "the warp 0.3 s")
	flash.advance(0.05)
	Tuning.remove_modifiers(SOURCE)
	_knob(&"psychosis/screen_glitch", 0.0)
	cursed.call()
	check(not flash.is_flashing(), "«выкл»: no warp, no flicker")
	check_near(flash.warp_strength(), 0.0, "none")
	return true


## §8яд.5в (the lead): «Стриж»'s trail and its landing ring white, no teal.
func test_the_lunge_s_trail_and_landing_white() -> bool:
	_stage([&"lunge"])
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	await physics_frames(3)
	_effects.cast(&"lunge")
	# Every frame for a second: the trail as it flies, the ring as it lands. Their
	# own traces only: other looks lie under the effects too (the thorns' sign
	# warm, teal at alpha 0 - task 38.3).
	var all: Array[Color] = []
	var trail_seen := false
	var ring_seen := false
	for frame in 60:
		await physics_frames(1)
		for node in _effects.find_children("*", "MeshInstance3D", true, false):
			var trace := node as ModuleEffects.Trace
			if trace == null:
				continue
			var trail := trace.mesh is BoxMesh
			var ring := trace.mesh is TorusMesh
			trail_seen = trail_seen or trail
			ring_seen = ring_seen or ring
			if trail or ring:
				all.append_array(_colours(trace))
	check(trail_seen, "§8яд.5в «Стриж»: its trail")
	check(ring_seen, "and its landing ring")
	check(not all.is_empty() and all.all(_mono) and not all.any(_teal), "§8яд.5в white, no teal: %s" % [all.slice(0, 6)])
	return true


func test_coupling_s_chain_is_steel() -> bool:
	_stage([&"coupling"])
	var near := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.6))
	var far := _enemy(CREEP_SCENE, Vector3(0.6, 0.0, -2.8))
	near.set_physics_process(false)
	far.set_physics_process(false)
	await physics_frames(3)
	check(_player.dash_toward(AHEAD), "control: his dash through the two couples them (§8яф.13)")
	await seconds(0.3)
	var links := _effects.find_children("Coupling*", "MeshInstance3D", false, false)
	check_eq(links.size(), 1, "§8яф.14 «Сцепка»'s chain under the hero's effects: a link between the two coupled")
	for link in links:
		# Task 58 (the author: «цепи … не видно вообще»): links drawn by a shader - its colours its parameters.
		var look := (link as MeshInstance3D).material_override as ShaderMaterial
		var colours: Array[Color] = []
		if look != null:
			for key: StringName in [&"steel", &"sheen", &"ink_color"]:
				if look.get_shader_parameter(key) is Color:
					colours.append(look.get_shader_parameter(key))
		check(colours.size() == 3 and colours.all(_mono) and not colours.any(_teal), "§8яд.5в steel, no teal: %s" % [colours])
		# The lead (task 23's summary): it read near invisible from the camera.
		var wide := float(look.get_shader_parameter(&"width")) if look != null else 0.0
		check(wide >= 0.22, "thicker than the Brigade's links: %.2f m" % wide)
		check(colours.size() == 3 and Palette.luminance(colours[1]) > 0.8, "a cold white sheen down it")
	if links.is_empty():
		return true
	# One of the two moved (a push): the link follows both.
	var first := links[0] as Node3D
	var was := first.global_transform.basis.z.length()
	far.global_position += Vector3(0.0, 0.0, -2.0)
	await physics_frames(2)
	check(is_instance_valid(first) and absf(first.global_transform.basis.z.length() - was) > 0.3, "the link follows the ones coupled: %.2f -> %.2f m" % [was, first.global_transform.basis.z.length() if is_instance_valid(first) else 0.0])
	return true
