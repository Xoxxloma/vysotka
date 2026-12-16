## Acceptance of batch 58, stage 1, in a fight of the real game (main.tscn, the drum's loop, keys):
## - task 57 (CLAUDE.md, the art bible §2, design.md's note atop it, 14 Dec: «возьмем Д»): the
##   glitch and psychosis are running black-and-white static in a steady white contour; violet is
##   nobody's. The psychosis' arc, an overclocked chamber on the drum and over the hero, a
##   phantom's body (its red outline an enemy's still), «Рассинхрон»'s mark on the enemies it
##   knocked out of step (§8яф.18: 6 s), the breakdown - static; the grain harsher with psychosis;
##   no violet anywhere in the scene, in a fight at 75 or in the breakdown.
## - task 56's tail (§8яф.14, §8яф.17, §8яф.18 with batch 58's lines):
##   «Сцепка» - a dash through one enemy couples it 4 s and it is seen alone too: a cuff of links
##   on the floor under it, drawn by its time left; two coupled - a link between them, 0.30 m
##   across (0.42 made 28 % smaller, c381c2b2: the author «уменьшить бы процентов на 25-30»);
##   its slot held all along (no trophy has a pause: no waiting state);
##   «Перекур» - a quarter of a hit (4 s, 4 m) a pale stretch of the health arc past his health;
##   everybody 4 m off - it comes back and that stretch flares; the window run out - gone; the last
##   enemy dead - nothing back;
##   «Горячий цех» - a phantom the hero's fist killed throws a billet at the nearest real enemy
##   within 8 m: 70 to it, where it stood at the throw; the billet his - no red anywhere on it, no
##   red circle; a thin cold white ring of its 2 m with a dark ink where it lands; its throw's sound.
## Read by the code's names: art/static_look.gd (KEY, wears, ui_material, phantom_material,
## desync_material, picture_material), Trophies (of, coupled, owed, desynced), the chain's look
## (ChainLook: cuff_of, links), DesyncLook (marked, shells_of), HotBillet (group hot_billets, Ring),
## HudDial.HealthArc (owed_share, flare, returned), ChamberMark (shown, its Overclock sprite).
extends "res://tests/qa/qa_fight51.gd"

const STATIC := preload("res://art/static_look.gd")
const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const PSY := {
	&"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
}
## §8яу.4: an overclocked shot's psychosis.
const SHOT_PSY := 10.0
## §8яф.18: «Рассинхрон» - 6 s out of step.
const DESYNC_SEC := 6.0
## §8яф.14: «Сцепка» - coupled 4 s; batch 58: links 0.30 m across (0.42 made 28 % smaller, c381c2b2).
const COUPLED_SEC := 4.0
const LINK_WIDTH := 0.3
## §8яф.14: «Перекур» - a quarter of a hit back, 4 s, nobody within 4 m.
const SMOKE_BACK := 0.25
const SMOKE_SEC := 4.0
const SMOKE_AWAY := 4.0
const HP := 300.0
## §8яф.18: «Горячий цех» - 70, a blow of 2 m, the nearest real enemy within 8 m.
const BILLET := 70.0
const BILLET_RADIUS := 2.0
const BILLET_REACH := 8.0

var _sounds: Array[StringName] = []


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_sounds.append(id)


func _listen_sfx(on: bool) -> void:
	if on and not Events.sfx.is_connected(_on_sfx):
		Events.sfx.connect(_on_sfx)
	elif not on and Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)


func _done() -> void:
	_listen_sfx(false)
	STATIC.set_power(0.0)
	await finish()


func _trophies() -> Trophies:
	return Trophies.of(drum)


## A colour reader over the live scene (test_qa_colors' samples).
func _reader() -> Object:
	var reader: Object = COLORS.new()
	reader.set(&"main", main)
	reader.set(&"overlay", overlay)
	reader.set(&"player", player)
	reader.set(&"tree", tree)
	return reader


## Every visible colour of the scene of the violet hue (test_qa_colors.signal_of): "<path> <source> <colour>".
func _violet() -> PackedStringArray:
	var out := PackedStringArray()
	var found: Array = _reader().call(&"samples", main)
	for sample: Dictionary in found:
		if COLORS.signal_of(sample["color"]) == COLORS.VIOLET:
			out.append("%s %s %s" % [sample["path"], sample["source"], sample["color"]])
	return out


## The signals the scene's samples under `under` wear.
func _signals_under(under: Node) -> Array[StringName]:
	var out: Array[StringName] = []
	var found: Array = _reader().call(&"samples", main)
	for sample: Dictionary in found:
		var node: Node = sample["node"]
		if node == null or not is_instance_valid(under) or not (node == under or under.is_ancestor_of(node)):
			continue
		var worn := COLORS.signal_of(sample["color"])
		if worn != &"" and not out.has(worn):
			out.append(worn)
	return out


## The overclocked «Импульс Гарина» fired by F (§8ящ, task 65; charged first): the psychosis it added.
func _overclocked_shot(way: Vector3) -> float:
	check(await _to(&"wave"), "control: the overclocked «Импульс Гарина» under the hammer, charged")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	var before := drum.psychosis_total()
	var shots := fired.size()
	await tap(&"drum_fire")
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(&"wave", shots).size(), 1, "control: the overclocked chamber fired by F")
	return drum.psychosis_total() - before


func _mark() -> ChamberMark:
	var marks := player.find_children("*", "ChamberMark", true, false)
	if marks.is_empty():
		marks = main.find_children("*", "ChamberMark", true, false)
	return marks[0] as ChamberMark if not marks.is_empty() else null


## A phantom (the creep's) standing at `at`, past its spawn mark, with `hp`.
func _phantom(at: Vector3, hp: float) -> Enemy:
	var enemy := Phantom.scene(false).instantiate() as Enemy
	enemy.setup(null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	enemy.health.max_hp = hp
	enemy.health.reset()
	await physics_frames(Phantom.MODEL_WAIT_FRAMES + 2)
	return enemy


# --- task 57: the static --------------------------------------------------------------------------

## The psychosis' arc, the overclocked chamber (the drum, the mark over the hero), «Рассинхрон»'s
## mark (6 s), a phantom - static; the grain harsher with psychosis; no violet in the scene at 75
## nor in the breakdown.
func test_the_glitch_is_static_in_a_fight_and_violet_is_nobody_s() -> bool:
	# The glitch's colours, which the older acceptance tests (board13, bossglitch12, neon12, holo13,
	# bars25, film49) now compare with: the static's white, its pale captions - a steady cold white,
	# no hue; its black.
	for pair: Array in [["GLITCH", Palette.GLITCH], ["GLITCH_PALE", Palette.GLITCH_PALE], ["GLITCH_HOT", Palette.GLITCH_HOT]]:
		var white: Color = pair[1]
		check(white.s < 0.15 and white.v > 0.85 and white.b >= white.r, "art bible §2, task 57: Palette.%s a cold white, no hue: %s" % [pair[0], white])
	check(Palette.GLITCH_DEEP.v < 0.08, "task 57: the static's black: %s" % Palette.GLITCH_DEEP)
	await _setup(58101, PSY)
	var way := _open_way(4.0)
	check(way != Vector3.ZERO, "control: 4 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	var creep := await _enemy(&"creep", _centre + way * 2.0)
	check(int(drum.take_trophy(&"desync")) >= 0, "control: «Рассинхрон» in its slot")
	check(await _put(0, &"wave", true), "control: «Импульс Гарина» overclocked in its chamber")
	await _to(&"wave")
	await physics_frames(3)
	# The overclocked chamber next: its edge on the drum's dial and over the hero - static.
	var widget := overlay.hud.drum_widget
	check(widget.is_overclocked(0), "§8яу.6 the overclocked chamber wears its edge on the drum")
	var mark := _mark()
	check(mark != null, "control: the mark over the hero")
	if mark != null:
		check(bool(mark.shown.get("edge", false)), "§8яу.6 the overclocked chamber next: its edge round the mark over the hero")
		var edge := mark.get_node_or_null(^"Overclock") as Sprite3D
		check(edge != null and edge.is_visible_in_tree() and edge.material_override == STATIC.picture_material(edge.texture), "task 57: the mark's edge in the world's static (a white contour, a dark rim)")
	# The shot: +10, the creep it hit out of step - in static for 6 s.
	var bar: Control = overlay.hud.psychosis_bar
	check_near(await _overclocked_shot(way), SHOT_PSY, "§8яу.4 the overclocked shot: +10 of psychosis", 0.01)
	var desync := main.find_child("DesyncLook", true, false)
	check(desync != null, "control: «Рассинхрон»'s look in the game")
	var trophies := _trophies()
	check(trophies != null and trophies.desynced().has(creep), "control: §8яф.18 the creep the overclocked shot hit out of step")
	if desync != null:
		await physics_frames(2)
		var shells: Array = desync.call(&"shells_of", creep)
		check(not shells.is_empty() and (desync.call(&"marked") as Array).has(creep), "§8яф.18, task 57: the one out of step wears the static over its body")
		for shell: MeshInstance3D in shells:
			check(shell.is_visible_in_tree() and shell.material_override == STATIC.desync_material(), "§8яф.18: its %s the static's" % shell.name)
		# The shot's blow landed in the strike's 0.6 s: about 5 s of the 6 on here.
		await game_seconds(DESYNC_SEC - 1.4)
		check((desync.call(&"marked") as Array).has(creep), "§8яф.18 the static on it while it is out of step (about 5 s of 6)")
		await game_seconds(1.5)
		check(not (desync.call(&"marked") as Array).has(creep) and (desync.call(&"shells_of", creep) as Array).is_empty(), "§8яф.18 6 s on: in step again, no static")
	# The psychosis' arc: static at any height, its grain harsher at 75 than at 10.
	check(STATIC.wears(bar) and bar.call(&"fill_color") == STATIC.KEY, "task 57: the psychosis' arc static")
	var calm := float(STATIC.ui_material().get_shader_parameter(&"power"))
	drum.add_psychosis(65.0)
	await physics_frames(3)
	check_near(drum.psychosis_total(), 75.0, "control: psychosis 75", 0.5)
	var harsh := float(STATIC.ui_material().get_shader_parameter(&"power"))
	check(harsh > calm + 0.2, "art bible §2: the grain harsher with psychosis - at 75 %.2f, at 10 %.2f" % [harsh, calm])
	check(STATIC.wears(bar) and bar.call(&"fill_color") == STATIC.KEY, "task 57: the arc static at 75 too")
	# A phantom: its body in static, its red outline an enemy's over it.
	var phantom := await _phantom(_centre - way * 3.0, 100000.0)
	var ghost := phantom.get_node_or_null(^"Phantom") as Phantom
	check(ghost != null and ghost.is_glowing() and not ghost.rims().is_empty(), "control: §8в.12 the phantom glows")
	if ghost != null:
		for rim in ghost.rims():
			check(rim.material_override == STATIC.phantom_material(), "§8в.12, task 57: the phantom's %s in static" % rim.name)
	check(_signals_under(phantom).has(COLORS.RED), "art bible §2: the enemies' red outline over the static - the phantom an enemy still")
	check(_signals_under(player).has(COLORS.TEAL), "control: the colour reader reads the scene (the hero's teal)")
	var violet := _violet()
	check(violet.is_empty(), "task 57: no violet in the fight at 75 (%d): %s" % [violet.size(), violet.slice(0, 6)])
	# The breakdown: the calm static over the world, no violet.
	drum.add_psychosis(30.0)
	await physics_frames(5)
	check(PsychosisLoop.breaking(tree), "control: §8в.12 the breakdown at 100")
	violet = _violet()
	check(violet.is_empty(), "task 57: no violet in the breakdown (%d): %s" % [violet.size(), violet.slice(0, 6)])
	await _done()
	return true


# --- «Сцепка» ------------------------------------------------------------------------------------

## One coupled: a cuff on the floor under it, seen by the camera, drawn by its time left (4 s), gone
## after; two: a link between them 0.30 m across; the slot held all along.
func test_coupling_one_alone_is_seen_two_a_link_between() -> bool:
	await _setup(58102, {})
	var way := _open_way(5.0, 90)
	check(way != Vector3.ZERO, "control: 5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	var slot := int(drum.take_trophy(&"coupling"))
	check(slot >= 0, "control: «Сцепка» in its slot")
	var first := await _enemy(&"creep", _centre + way * 1.6)
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	await tap(&"dash")
	await game_seconds(0.4)
	var trophies := _trophies()
	check(trophies != null and trophies.coupled() == ([first] as Array[Node3D]), "control: §8яф.14 his dash through it coupled it")
	var chain := trophies.find_child("ChainLook", false, false) if trophies != null else null
	check(chain != null, "control: «Сцепка»'s look")
	if chain == null:
		await _done()
		return true
	await physics_frames(2)
	var cuff := chain.call(&"cuff_of", first) as MeshInstance3D
	check(cuff != null and cuff.is_visible_in_tree(), "§8яф.14 (batch 58): one coupled alone is seen - a cuff of links under it")
	check((chain.call(&"links") as Array).is_empty(), "§8яф.14 one alone: no link")
	if cuff != null:
		check(flat_distance(cuff.global_position, first.global_position) < 0.1 and cuff.global_position.y < 0.2, "the cuff on the floor under it: %s" % cuff.global_position)
		var camera := main.get_viewport().get_camera_3d()
		check(camera != null and camera.is_position_in_frustum(cuff.global_position), "the cuff in the game's camera")
		var left := float(cuff.get_instance_shader_parameter(&"left"))
		var coupled := trophies.coupled_left(first)
		check_near(left, coupled / COUPLED_SEC, "its ring drawn by its time left of 4 s (%.2f s left)" % coupled, 0.05)
		await game_seconds(2.0)
		var later := float(cuff.get_instance_shader_parameter(&"left")) if is_instance_valid(cuff) else -1.0
		check_near(later, trophies.coupled_left(first) / COUPLED_SEC, "two seconds on: its ring by the time left", 0.05)
		check(later < left - 0.4, "two seconds on: half of 4 s gone off its ring: %.2f -> %.2f" % [left, later])
	check_eq(widget_state(slot), &"held", "§8яф.17 the slot held while it works (no trophy has a pause)")
	await game_seconds(COUPLED_SEC)
	check(trophies.coupled().is_empty(), "control: §8яф.14 4 s on: uncoupled")
	check(chain.call(&"cuff_of", first) == null, "4 s on: no cuff")
	# Two: a dash through both - a link between them.
	var second := await _enemy(&"creep", _centre + way * 2.4)
	first.global_position = _centre + way * 1.4
	first.clear_knockback()
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	await tap(&"dash")
	await game_seconds(0.4)
	check_eq(trophies.coupled().size(), 2, "control: §8яф.14 a dash through two couples both")
	await physics_frames(2)
	var links: Array = chain.call(&"links")
	check_eq(links.size(), 1, "§8яф.14 a link between the two")
	if links.size() == 1:
		var link := links[0] as MeshInstance3D
		var middle := (flat(first.global_position) + flat(second.global_position)) * 0.5
		check(link.is_visible_in_tree() and flat_distance(link.global_position, middle) < 0.1, "the link between them: %s, their middle %s" % [link.global_position, middle])
		var material := link.material_override as ShaderMaterial
		check(material != null and is_equal_approx(float(material.get_shader_parameter(&"width")), LINK_WIDTH), "§8яф.14 (batch 58, c381c2b2): its links 0.30 m across: %s" % [material.get_shader_parameter(&"width") if material != null else null])
	check(chain.call(&"cuff_of", first) != null and chain.call(&"cuff_of", second) != null, "a cuff under each")
	check_eq(widget_state(slot), &"held", "§8яф.17 the slot held")
	await _done()
	return true


func widget_state(slot: int) -> StringName:
	return StringName(overlay.hud.drum_widget.trophy_slot_state(slot))


# --- «Перекур» -----------------------------------------------------------------------------------

## The hit he took (`amount`) from `by`.
func _hit_hero(amount: float, by: Enemy) -> void:
	player.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, by, Vector3.FORWARD))
	await physics_frames(2)


## A quarter of a hit a pale stretch of the arc past his health; nobody within 4 m - back, that
## stretch flares; 4 s with an enemy near - gone; the last enemy dead - nothing back, the stretch
## waits its window (between waves) and goes.
func test_smoke_break_the_owed_quarter_on_the_health_arc() -> bool:
	await _setup(58103, {&"player/max_hp": HP})
	var way := _open_way(6.5)
	check(way != Vector3.ZERO, "control: 6.5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	check(int(drum.take_trophy(&"smoke_break")) >= 0, "control: «Перекур» in its slot")
	var creep := await _enemy(&"creep", _centre + way * 2.0)
	var arc := overlay.hud.get_health_bar() as HudDial.HealthArc
	check(arc != null, "control: the HUD's health arc")
	if arc == null:
		await _done()
		return true
	await physics_frames(2)
	check_near(arc.owed_share(), 0.0, "control: nothing owed, no stretch")
	# A hit of 40: 10 owed, a stretch of 10 past his health.
	await _hit_hero(40.0, creep)
	var hp := player.health.hp
	check_near(hp, HP - 40.0, "control: the hit took 40")
	check_near(arc.lit_share(), hp / HP, "control: the arc lit to his health")
	check_near(arc.owed_share(), 40.0 * SMOKE_BACK / HP, "§8яф.14 the quarter owed a stretch past his health: %.4f of the arc" % arc.owed_share(), 0.001)
	await game_seconds(2.0)
	check_near(player.health.hp, hp, "§8яф.14 an enemy within 4 m: nothing back yet")
	check(arc.owed_share() > 0.0, "the stretch there while the 4 s run")
	# Everybody 4 m off: back, the stretch it fills flares.
	creep.global_position = _centre + way * (SMOKE_AWAY + 2.0)
	creep.clear_knockback()
	await physics_frames(3)
	check_near(player.health.hp, hp + 40.0 * SMOKE_BACK, "§8яф.14 nobody within 4 m: a quarter back")
	check_near(arc.owed_share(), 0.0, "paid: no stretch")
	check(arc.flare() > 0.0, "given back, the stretch flares")
	check(absf(arc.returned.x - hp) < 0.5 and absf(arc.returned.y - player.health.hp) < 0.5, "the stretch that flares is the one owed: %s" % arc.returned)
	await game_seconds(1.0)
	check_near(arc.flare(), 0.0, "the flare short")
	# 4 s with an enemy near: gone, nothing back.
	creep.global_position = _centre + way * 2.0
	creep.clear_knockback()
	await physics_frames(2)
	await _hit_hero(20.0, creep)
	hp = player.health.hp
	check(arc.owed_share() > 0.0, "control: owed again")
	await game_seconds(SMOKE_SEC + 0.2)
	check_near(arc.owed_share(), 0.0, "§8яф.14 the 4 s run out: the stretch gone")
	check_near(player.health.hp, hp, "nothing back")
	check_near(arc.flare(), 0.0, "nothing flares")
	# The last enemy dead inside the window: gone, nothing back.
	await _hit_hero(40.0, creep)
	hp = player.health.hp
	check(arc.owed_share() > 0.0, "control: owed again")
	kill(creep)
	await game_seconds(0.5)
	check_near(player.health.hp, hp, "§8яф.14 the last enemy's death gives nothing back")
	# §8яф.14: «между волнами доля ждёт своё окно» (the waves stopped here: no room_cleared) - then lost.
	await game_seconds(SMOKE_SEC)
	check_near(player.health.hp, hp, "§8яф.14 nobody came: nothing back through its window")
	check_near(arc.owed_share(), 0.0, "its window run out: the stretch gone")
	check_near(arc.flare(), 0.0, "nothing flares")
	await _done()
	return true


# --- «Горячий цех» -------------------------------------------------------------------------------

## A phantom his fist kills throws a billet at the nearest real enemy within 8 m: no red on it nor
## round it, a thin cold white ring of its 2 m with a dark ink where the target stood, 70 to it.
func test_hot_shop_the_billet_is_his_no_red() -> bool:
	await _setup(58104, {})
	var way := _open_way(6.0)
	check(way != Vector3.ZERO, "control: 6 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	check(int(drum.take_trophy(&"hot_shop")) >= 0, "control: «Горячий цех» in its slot")
	var target := await _enemy(&"creep", _centre + way * 5.5)
	var farther := await _enemy(&"creep", _centre - way * 5.0)
	var phantom := await _phantom(_centre + way * 1.6, 5.0)
	_sounds.clear()
	_listen_sfx(true)
	var stood := target.global_position
	var from := enemy_hits.size()
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	await tap(&"punch")
	var billet: HotBillet = null
	var until := clock.now + 1.0
	while billet == null and clock.now < until:
		await physics_frames(1)
		var all := tree.get_nodes_in_group(HotBillet.GROUP)
		billet = all[0] as HotBillet if not all.is_empty() else null
	check(not is_instance_valid(phantom) or phantom.health.is_dead(), "control: his fist killed the phantom")
	check(billet != null, "§8яф.18 the phantom he killed threw a billet")
	if billet == null:
		await _done()
		return true
	check_eq(_sounds.count(&"hot_shop_throw"), 1, "§8яф.18 (batch 58) its throw's sound")
	check(flat_distance(billet.at, stood) < 0.05, "§8яф.18 at the nearest real enemy within 8 m, where it stood: %s, it %s" % [billet.at, stood])
	# In flight: no red on it or round it, no red circle; its ring a thin cold white with a dark ink.
	await physics_frames(3)
	var worn := _signals_under(billet)
	check(not worn.has(COLORS.RED), "§8яф.18 the billet his: no red on it in flight - %s" % [worn])
	check(billet.find_child("Telegraph", true, false) == null, "§8яф.18 no red circle")
	var ring := billet.find_child("Ring", true, false) as Node3D
	check(ring != null and ring.is_visible_in_tree(), "§8яф.18 (batch 58) a ring where it lands, seen in flight")
	if ring != null:
		check(flat_distance(ring.global_position, stood) < 0.05 and ring.global_position.y < 0.2, "the ring on the floor at the spot: %s" % ring.global_position)
		var lights := 0
		var inks := 0
		for part in ring.find_children("*", "MeshInstance3D", true, false):
			var torus := (part as MeshInstance3D).mesh as TorusMesh
			var look := (part as MeshInstance3D).material_override as StandardMaterial3D
			if torus == null or look == null:
				continue
			check(absf((torus.inner_radius + torus.outer_radius) * 0.5 - BILLET_RADIUS) < 0.15, "§8яф.18 the ring its blow's 2 m: %.2f-%.2f" % [torus.inner_radius, torus.outer_radius])
			check(torus.outer_radius - torus.inner_radius <= 0.25, "a thin ring: %.2f m" % (torus.outer_radius - torus.inner_radius))
			var colour := look.albedo_color
			if Palette.luminance(colour) > 0.75 and colour.s < 0.15:
				lights += 1
			elif Palette.luminance(colour) < 0.1:
				inks += 1
			check(COLORS.signal_of(colour) == &"", "the ring no signal colour: %s" % colour)
		check(lights >= 1 and inks >= 1, "(batch 58) a cold white line with a dark ink: %d white, %d ink" % [lights, inks])
	var landed := false
	until = clock.now + 1.5
	while is_instance_valid(billet) and not billet.is_landed() and clock.now < until:
		await physics_frames(1)
	landed = is_instance_valid(billet) and billet.is_landed()
	check(landed, "control: landed")
	await physics_frames(2)
	if is_instance_valid(billet):
		worn = _signals_under(billet)
		check(not worn.has(COLORS.RED), "§8яф.18 no red as it lies - %s" % [worn])
	var blows := hits_on(target, from).filter(func(hit: Dictionary) -> bool: return hit["tag"] == HotBillet.TAG)
	check(blows.size() == 1 and absf(float(blows[0]["amount"]) - BILLET) < 0.01, "§8яф.18 70 to the one it was thrown at: %s" % [blows.map(func(hit: Dictionary) -> float: return hit["amount"])])
	check(hits_on(farther, from).is_empty(), "the farther one untouched")
	await _done()
	return true
