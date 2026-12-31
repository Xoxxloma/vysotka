## Rules §8яе.3: a copy's drum is the hero's as its wave begins; its shots in four classes, each with its
## red form first, the hero's control never taken; broken as the strong strike is; its icon white. The
## Host no target, presenting; the boards silent till the news, a news line whole, the room's line.
extends TestCase

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SOURCE := &"test_host27b"
const PLAYER_SCENE := preload("res://player/player.tscn")

var _scene: Node
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## A copy at `distance` before the hero (bare, no room), its drum of `layout`, charged.
func _copy(layout: Array[StringName], distance: float = 2.5, strength: float = 0.5) -> HostCopy:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	_player.health.max_hp = 100000.0
	_player.health.hp = 100000.0
	var copy := (load(HostCopy.SCENE) as PackedScene).instantiate() as HostCopy
	copy.strength = strength
	copy.setup(_player, null)
	add_node(copy)
	copy.global_position = Vector3(0.0, 0.0, -distance)
	var drum := CopyDrum.new()
	var fires := not layout.is_empty() and layout[0] != LoopDrum.EMPTY
	drum.drum.setup_augments(layout[0] if fires else ModuleDb.NONE, layout.slice(1))
	drum.cooldown_left = 0.0
	copy.drum = drum
	return copy


func _until_fired(copy: HostCopy, frames: int = 240) -> void:
	for i in frames:
		if not copy.fired.is_empty():
			return
		await physics_frames(1)


## §8яе.3: a copy's drum charged as the hero's loop - drum/cooldown, drum/charge_per_hit off it a blow.
func _check_charged_as_his_loop(drum: CopyDrum) -> void:
	check_near(drum.cooldown_total, Tuning.f(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"]), "charged as his loop: drum/cooldown")
	check_near(drum.charge_per_hit, Tuning.f(&"drum/charge_per_hit", DrumController.TUNING[&"drum/charge_per_hit"]), "a blow of its off the charge: drum/charge_per_hit")


func test_a_copy_s_drum_is_the_hero_s_as_its_wave_begins() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for row: Array in [[&"run/start_at_host", 1.0], [&"run/basement", 0.0], [&"story/intro", 0.0], [&"room/fade", 0.0], [&"player/max_hp", 100000.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2702)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	var director: RunDirector = _scene.get(&"director")
	for i in 180:
		if director.host() != null and not director.host().copies.is_empty():
			break
		await physics_frames(1)
	var host := director.host()
	if host == null or host.copies.is_empty():
		check(false, "control: the Host and his copy")
		return true
	var controller: DrumController = _scene.get(&"drum")
	var copy := host.copies[0]
	# The hero's fist glow never lights a copy (its own layer), the room's figure lights do.
	var copy_bit := 1 << (CopyLook.LAYER - 1)
	var look := copy.visual.get_node(^"Look") as CopyLook
	for mesh in look.body_meshes():
		check_eq(mesh.layers, copy_bit, "§8яе.3 the copy on its own layer: %s" % mesh.name)
	check(RoomKit.FIGURES_ONLY & copy_bit != 0 and RoomKit.PLAIN_LAMP_CULL & copy_bit == 0, "the figures' lights light it, the plain lamps not (as a figure)")
	var fist_lights := 0
	for light: OmniLight3D in (_scene.get(&"player") as Node).find_children("*", "OmniLight3D", true, false):
		if is_equal_approx(light.omni_range, DrumLoop.LIGHT_RANGE):
			fist_lights += 1
			check(light.light_cull_mask & copy_bit == 0, "§8яе.3 his fist's lamp leaves the copy out")
	check(fist_lights > 0, "control: his fists' lamps found")
	check(copy.drum != null, "§8яе.3 the copy's drum")
	check_eq(copy.drum.layout(), CopyDrum.of(controller.drum, 0.0, 0.0).layout(), "§8яе.3 «со сборкой игрока»: the same chambers in the same order")
	check_eq(copy.drum.drum.hammer, controller.drum.hammer, "the hammer where his stood")
	_check_charged_as_his_loop(copy.drum)
	# A snapshot: its shot leaves his drum as it was.
	var before := controller.drum.hammer
	copy.drum.cooldown_left = 0.0
	copy.drum.fire()
	check_eq(controller.drum.hammer, before, "his drum untouched by its shot")
	# The Host on his stage - a thing of the layout - is never «put back».
	var arena_node := _scene.get(&"arena") as Arena
	await physics_frames(Enemy.WALL_CHECK_FRAMES * 3)
	check_eq(host.wall_rescues, 0, "the walls' guard leaves the Host alone")
	check(Flat.distance(host.global_position, arena_node.to_global(Vector3(StudioRoom.HOST.x, 0.0, StudioRoom.HOST.y))) < 0.3, "still on his stage")
	# The Host no target - out of the enemies' group, the drum idle with no copy.
	check(not host.is_in_group(Groups.ENEMIES), "the Host not in the enemies' group (the drum's choices, the grab)")
	var effects := _scene.get(&"effects") as ModuleEffects
	check(effects != null and not effects.targets().has(host), "ModuleEffects._targets: no Host")
	for alive: HostCopy in host.copies.duplicate():
		var hit := HitInfo.make(alive.health.hp + 1.0, HitInfo.KIND_MELEE, null)
		hit.true_damage = true
		alive.health.apply_hit(hit)
	await physics_frames(3)
	check(not controller.combat_active, "between the waves the drum has no one (the Host holds the room, not the fight)")
	# The frames' fixes: the boards silent till the news, then a news line whole; «Студия».
	var arena := _scene.get(&"arena") as Arena
	var news := StudioLook.news_of(arena)
	check(news != null and news.still and (news.shown.is_empty() or news.fits(news.shown)), "the news board: silent or a line whole: «%s»" % (news.shown if news != null else ""))
	var hud := (_scene.get(&"overlay") as RunOverlay).hud
	check(hud.get_room_text().begins_with(Strings.of(&"PLACE_STUDIO")), "the room's line «Студия»: %s" % hud.get_room_text())
	var figure := host.find_child("Figure", true, false)
	if figure != null:
		var players := figure.find_children("*", "AnimationPlayer", true, false)
		check(not players.is_empty() and (players[0] as AnimationPlayer).is_playing(), "the Host presents (no T-pose)")
	return true


## ZONE: «Импульс» round it - the hero's damage x its strength, after the red ring 0.5 s.
func test_a_zone_shot_its_warning_and_damage() -> bool:
	var copy := _copy([&"wave"] as Array[StringName], 2.5, 0.75)
	var hp := _player.health.hp
	await physics_frames(2)
	check(copy.state == HostCopy.State.WARN, "§8яе.3 charged and the hero in reach: its warning")
	var warned_at := Time.get_ticks_msec()
	var frames := 0
	while copy.fired.is_empty() and frames < 120:
		await physics_frames(1)
		frames += 1
	check_near(frames / float(Engine.physics_ticks_per_second), Host.tuned(&"host/copy_warn"), "§8яе.3 the red warning 0.5 s", 0.05)
	check(not copy.fired.is_empty() and copy.fired[0]["class"] == "zone" and copy.fired[0]["inside"], "a zone shot, the hero in it: %s" % [copy.fired])
	check_near(hp - _player.health.hp, CopyCasts.number(&"module/wave/damage") * 0.75, "§8яе.3 the hero's damage x0.75", 0.5)
	check(warned_at >= 0, "control")
	return true


## «Керогаз» of a copy: the hero in its strip as it lands takes the canister's hit at once, its strength on it.
func test_a_copy_s_canister_hits_the_hero_in_its_strip() -> bool:
	var copy := _copy([&"arson"] as Array[StringName], 3.0, 0.75)
	var hp := _player.health.hp
	await _until_fired(copy)
	check(not copy.fired.is_empty() and copy.fired[0]["inside"], "control: the hero in its strip: %s" % [copy.fired])
	check_near(hp - _player.health.hp, CopyCasts.number(&"module/arson/hit") * 0.75, "§8яяг the canister's hit x0.75", 0.5)
	return true


## «Синтез»: its ring where he stood, 1.5 s; no pull.
func test_synth_s_ring_1_5_s() -> bool:
	var copy := _copy([&"heartburst"] as Array[StringName], 3.0)
	await physics_frames(2)
	check(copy.state == HostCopy.State.WARN and is_equal_approx(float(copy.shot.get("warn", 0.0)), 1.5), "§8яе.3 «Синтез»'s ring 1.5 s")
	return true


## SELF: «Панцирь» - plates take the next hits whole; «Стимулятор» heals its share.
func test_self_shots() -> bool:
	var copy := _copy([&"casing"] as Array[StringName], 2.5)
	await _until_fired(copy)
	check(copy.casing_left == roundi(CopyCasts.number(&"module/casing/hits")), "§8яе.3 «Панцирь»: its plates")
	var hp := copy.health.hp
	copy.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_MELEE, _player))
	check_near(copy.health.hp, hp, "a hit taken whole by a plate")
	var healer := _copy([&"stim"] as Array[StringName], 2.5)
	healer.health.hp = healer.health.max_hp * 0.5
	await _until_fired(healer)
	var share := CopyCasts.number(&"mod/stim_heal", 30.0) / Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"])
	check_near(healer.health.hp, healer.health.max_hp * (0.5 + share), "§8яе.3 «Стимулятор»: the hero's share of its health", 1.0)
	return true


## CONTROL never takes his control: «Помеха» jams his drum 3 s (no stun); «Сцепка» pulls.
func test_control_shots_never_take_his_control() -> bool:
	var jammer := _copy([&"stun"] as Array[StringName], 2.0)
	await _until_fired(jammer)
	check(FixerZone.holds_hero(), "§8яе.3 «Помеха»: his drum jammed («ПОМЕХИ»)")
	check(not _player.is_stunned(), "no stun: his control kept")
	await seconds(CopyCasts.JAM_SEC + 0.2)
	check(not FixerZone.jammed_by_copy(), "3 s, then free")
	# Rules §8яф.2: the bosses' trophies stand in the hero's slots, not in his chambers - a copy's drum has
	# no «Сцепка» to pull him with.
	return true


## MISFIRE: an empty chamber, «Перемотка» - nothing (§8яу.1: no cursed class any more).
func test_a_misfire() -> bool:
	var copy := _copy([LoopDrum.EMPTY, &"rewind"] as Array[StringName], 2.5)
	await _until_fired(copy)
	check(not copy.fired.is_empty() and copy.fired[0]["class"] == "misfire", "§8яе.3 an empty chamber: a misfire")
	check_eq(copy.mark().get("color"), Palette.GREY, "its icon grey, crossed: %s" % [copy.mark()])
	return true


## Broken as the hero's strong strike: a knock of 6 m/s in its warning - no shot, the charge kept.
func test_a_knock_breaks_its_shot() -> bool:
	var copy := _copy([&"wave"] as Array[StringName], 2.5)
	await physics_frames(2)
	check(copy.state == HostCopy.State.WARN, "control: its warning")
	copy.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, HostCopy.hero(&"strike/break_push") + 1.0))
	await physics_frames(2)
	check_eq(copy.broken_shots, 1, "§8яе.3 broken by the knock")
	check(copy.fired.is_empty(), "no shot")
	check(copy.drum.is_charged(), "the charge kept")
	return true


## Its series and its ram on the hero: the finisher and the ram throw him 12 m/s, whatever his own third punch does.
func test_its_finisher_and_its_ram_throw_the_hero() -> bool:
	var copy := _copy([], 1.8)
	copy.drum = null
	var pushes: Array[float] = []
	_player.health.damaged.connect(func(hit: HitInfo) -> void: pushes.append(hit.knockback))
	for i in 240:
		if copy.series_done > 0:
			break
		_player.global_position = Vector3.ZERO
		await physics_frames(1)
	check_eq(pushes.size(), HostCopy.BLOWS, "control: its series landed: %s" % [pushes])
	if pushes.size() == HostCopy.BLOWS:
		check(pushes[0] < Strike.TUNING[&"strike/break_push"], "its first blow only nudges: %.1f" % pushes[0])
		check_near(pushes[2], 12.0, "its finisher throws him 12 m/s")
	pushes.clear()
	copy.global_position = Vector3(0.0, 0.0, -4.0)
	copy.ram_to(Vector3(0.0, 0.0, 3.0), 20.0, 5.0)
	for i in 60:
		if not pushes.is_empty():
			break
		await physics_frames(1)
	check(not pushes.is_empty() and is_equal_approx(pushes[0], 12.0), "its ram throws him 12 m/s: %s" % [pushes])
	return true


## Its icon: its next chamber's letters, white - none of the family's colour, no teal.
func test_its_icon_white() -> bool:
	var copy := _copy([&"chain"] as Array[StringName], 20.0)
	await physics_frames(2)
	var shown := copy.mark()
	check_eq(shown.get("color"), Color.WHITE, "§8яе.3 white")
	check_eq(shown.get("text"), CopyDrum.letters({"kind": CopyDrum.SHOT, "module": &"chain"}), "its next chamber's letters")
	return true
