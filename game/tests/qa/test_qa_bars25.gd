## Acceptance, the author's task 25 §10 (tasks/25_bugs.md «У всех врагов полоски здоровья по разделу
## 10; броня громилы - 10 делений; у босса - большая полоска с фазами») with rules 8ya-d.5, 5a, 5b
## (game-developer-3's 3679b45), in the real game (main.tscn, the drum's loop, preset 7):
## 1. a bar over every enemy's head, turned to the camera, thin; its length by type - the creep
##    short, the shooter and the healer middle, the brute and an elite long; red; a full one dim,
##    a hurt one bright (5b); what a blow took white first, gone smoothly 0.4 s later;
## 2. a phantom's bar violet (while it glows);
## 3. the brute's armour - a steel row of 10 cells over its bar, a punch counted puts one out, a
##    shot all at once; an elite's shield mark by its bar while the shield holds;
## 4. the setting «всегда / после урона / выкл», default always; after a hit 3 s (5a);
## 5. the bars never cover the chamber mark over the hero (faded there);
## 6. the boss: a big bar at the bottom of the screen, centred, with her name «Трёхликая» and
##    marks at her phases' thresholds (rules §7a.5: 75 %, 35 %); no bar over her head.
## The code by name: EnemyHealthBar (of, length, shown), Settings (health_bars, set_health_bars,
## BARS_*), GameHud (is_boss_bar_shown, get_boss_bar, get_boss_marks), ChamberMark.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name EnemyHealthBar"
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 40.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"shooter/hp": 5000.0, &"support/hp": 5000.0,
	&"brute/damage": 0.0, &"brute/hp": 5000.0, &"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
}
## Section 10: the trail white 0.4 s, then gone smoothly (5b: the slide 0.2 s - a margin).
const TRAIL_HOLD := 0.4
const TRAIL_GONE := 0.8
## 5a: «после урона» - 3 s.
const HURT_SEC := 3.0
## 5b: full - dim (~35 %).
const DIM_MOST := 0.5
## Rules §7a.5: the Trio's thresholds - the early switch at 75 %, the breakdown under 35 %.
const TRIO_MARKS: Array[float] = [0.75, 0.35]
const TRIO_NAME := "Трёхликая"
## Rules 8ya-d.7 (game-developer-3's a0786df): the HUD keeps the bar a boss told while a talk is open.
const TALK_HIDES := "func is_talk_open"
const ARMOR_CELLS := 10
const PUNCH := 10.0

var _centre := Vector3.ZERO
var _bars_mode := -1


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [4.0, 3.0, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _teardown() -> void:
	if _bars_mode >= 0:
		Settings.set_health_bars(_bars_mode)
		_bars_mode = -1
	await finish()


## The point nearest the room's centre with `clear` m of floor round it (floor22's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


## An enemy of `role` (an elite, a shield) standing at `at`, stepped in.
func _enemy(role: StringName, at: Vector3, elite: bool = false, shield: bool = false) -> Enemy:
	var enemy: Enemy
	if shield:
		enemy = ROLE_SCENES[role].instantiate()
		enemy.setup(null, arena.nav)
		enemy.make_elite()
		enemy.call(&"give_shield")
		enemy.position = Vector3(at.x, 0.0, at.z)
		waves.add_child(enemy)
		waves.call(&"_track", enemy)
	else:
		enemy = spawn(role, at, false, elite)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(2)
	return enemy


func _spawn_path(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.call(&"_track", enemy)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(2)
	return enemy


## The bars that are `enemy`'s: its children in the group.
static func _bars_of(enemy: Node) -> Array:
	return enemy.get_children().filter(func(n: Node) -> bool: return n.is_in_group(EnemyHealthBar.GROUP))


static func _fill_color(bar: EnemyHealthBar) -> Color:
	return bar.shown().get("color", Color())


## Red / violet as test_qa_colors reads them.
static func _signal(color: Color) -> StringName:
	if color.s < 0.35 or color.v < 0.12:
		return &""
	if color.h < 0.04 or color.h > 0.96:
		return &"red"
	if color.h >= 0.68 and color.h <= 0.9:
		return &"violet"
	return &"other"


## The drum charged with «Импульс» under the hammer (the run's drum: it and empties).
func _charge() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)


## The drum out of charge for a while (the strike the fists' only).
func _uncharge() -> void:
	drum.call(&"_start_cooldown", 60.0)
	await physics_frames(2)


## A press of `action` on `enemy` stood `distance` m ahead (x), the hero at the centre.
func _press_on(enemy: Enemy, action: StringName, wait: float, distance: float = 1.6) -> void:
	enemy.global_position = _centre + Vector3(distance, 0.0, 0.0)
	enemy.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	await tap(action)
	await game_seconds(wait)


## 1: a bar over each enemy's head by its type, turned to the camera, thin, red; full dim, hurt
## bright; the trail white 0.4 s then gone.
func test_a_bar_over_each_enemy_by_its_type() -> bool:
	if not awaits_text(MARK, "task 25 §10: the enemies' bars"):
		return true
	await _setup(25301)
	var enemies := {
		&"creep": await _enemy(&"creep", _centre + Vector3(-4.0, 0.0, -3.0)),
		&"shooter": await _enemy(&"shooter", _centre + Vector3(-2.0, 0.0, -3.0)),
		&"support": await _enemy(&"support", _centre + Vector3(0.0, 0.0, -3.0)),
		&"brute": await _enemy(&"brute", _centre + Vector3(2.0, 0.0, -3.0)),
		&"elite": await _enemy(&"creep", _centre + Vector3(4.0, 0.0, -3.0), true),
	}
	await game_seconds(0.5)
	var camera := main.get_viewport().get_camera_3d()
	var lengths := {}
	for role: StringName in enemies:
		var enemy: Enemy = enemies[role]
		var bars := _bars_of(enemy)
		check_eq(bars.size(), 1, "§10 one bar over the %s" % role)
		var bar := EnemyHealthBar.of(enemy)
		if bar == null:
			continue
		var shown := bar.shown()
		check(bool(shown["shown"]), "§10 the %s's bar shown (always, the default)" % role)
		var over := bar.global_position - enemy.global_position
		check(over.y > 1.5 and Vector2(over.x, over.z).length() < 0.3, "§10 the %s's bar over its head: %s" % [role, over])
		check(bar.global_basis.z.normalized().dot(camera.global_basis.z.normalized()) > 0.99, "§10 the %s's bar turned to the camera" % role)
		var back := bar.get_node_or_null(^"Back") as MeshInstance3D
		if back != null and back.mesh is QuadMesh:
			var size := (back.mesh as QuadMesh).size * Vector2(back.scale.x, back.scale.y)
			check(size.y * 6.0 <= size.x, "§10 the %s's bar thin: %.2f x %.2f m" % [role, size.x, size.y])
		check_eq(_signal(_fill_color(bar)), &"red", "§10 the %s's bar red: %s" % [role, _fill_color(bar)])
		check(float(shown["alpha"]) <= DIM_MOST, "§8яд.5б the %s's full bar dim: %.2f" % [role, float(shown["alpha"])])
		lengths[role] = bar.length()
	if lengths.size() == 5:
		check(float(lengths[&"creep"]) < float(lengths[&"shooter"]), "§10 the creep's bar short, the shooter's middle: %s" % [lengths])
		check(is_equal_approx(float(lengths[&"shooter"]), float(lengths[&"support"])), "§10 the shooter's and the healer's the same: %s" % [lengths])
		check(float(lengths[&"shooter"]) < float(lengths[&"brute"]), "§10 the brute's long: %s" % [lengths])
		check(is_equal_approx(float(lengths[&"brute"]), float(lengths[&"elite"])), "§10 an elite's long as the brute's: %s" % [lengths])
	# A punch on the creep (40 hp, 10 a punch): bright, its share, the trail white then gone. The
	# healer gone first (it would heal the creep while the trail holds).
	kill(enemies[&"support"])
	await game_seconds(0.3)
	var creep: Enemy = enemies[&"creep"]
	var bar := EnemyHealthBar.of(creep)
	if bar == null:
		await _teardown()
		return true
	creep.global_position = _centre + Vector3(1.6, 0.0, 0.0)
	creep.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var hp := hp_of(creep)
	await tap(&"punch")
	var until := clock.now + 0.6
	while hp_of(creep) >= hp and clock.now < until:
		await physics_frames(1)
	var hit_at := clock.now
	check_near(hp - hp_of(creep), PUNCH, "control: the punch landed (10)", 0.01)
	await physics_frames(2)
	var shown := bar.shown()
	check_near(float(shown["share"]), hp_of(creep) / 40.0, "§10 the bar's share its health: %.2f" % float(shown["share"]), 0.01)
	check(float(shown["trail"]) > float(shown["share"]) + 0.2, "§10 what the blow took shown: the trail %.2f over %.2f" % [float(shown["trail"]), float(shown["share"])])
	var trail := bar.get_node_or_null(^"Trail") as MeshInstance3D
	var trail_color: Color = (trail.material_override as StandardMaterial3D).albedo_color if trail != null and trail.material_override is StandardMaterial3D else Color()
	check(trail != null and trail.visible and trail_color.s < 0.1 and trail_color.v > 0.9, "§10 the trail white: %s" % trail_color)
	await game_seconds(0.2)
	check(float(bar.shown()["alpha"]) > 0.9, "§8яд.5б hurt: bright %.2f" % float(bar.shown()["alpha"]))
	await game_seconds(maxf(TRAIL_HOLD - 0.05 - (clock.now - hit_at), 0.0))
	check(float(bar.shown()["trail"]) > float(bar.shown()["share"]) + 0.2, "§10 the trail held till 0.4 s (at %.2f s)" % (clock.now - hit_at))
	await game_seconds(TRAIL_GONE - (clock.now - hit_at))
	check_near(float(bar.shown()["trail"]), float(bar.shown()["share"]), "§10 the trail gone by %.1f s" % TRAIL_GONE, 0.01)
	await _teardown()
	return true


## 2: a phantom's bar violet while it glows.
func test_a_phantom_s_bar_violet() -> bool:
	if not awaits_text(MARK, "task 25 §10: the phantom's bar"):
		return true
	await _setup(25302, {&"creep/hp": 5000.0})
	var phantom := await _spawn_path(Phantom.SCENE_CREEP, _centre + Vector3(3.0, 0.0, -2.0))
	var real := await _enemy(&"creep", _centre + Vector3(-3.0, 0.0, -2.0))
	await game_seconds(0.3)
	var state := phantom.get_node_or_null(^"Phantom") as Phantom
	check(Phantom.is_phantom(phantom) and state != null and state.is_glowing(), "control: a glowing phantom")
	var bar := EnemyHealthBar.of(phantom)
	check(bar != null and bool(bar.shown()["shown"]), "§10 a phantom's bar shown")
	if bar != null:
		check_eq(_signal(_fill_color(bar)), &"violet", "§10 a phantom's bar violet: %s" % _fill_color(bar))
	var real_bar := EnemyHealthBar.of(real)
	check(real_bar != null and _signal(_fill_color(real_bar)) == &"red", "§10 a real creep's beside it red")
	await _teardown()
	return true


## 3: the brute's armour - 10 steel cells over its bar, a punch puts one out, a shot all; an
## elite's shield mark while the shield holds, gone once a shot breaks it.
func test_the_armour_s_cells_and_the_shield_s_mark() -> bool:
	if not awaits_text(MARK, "task 25 §10: the armour's cells"):
		return true
	await _setup(25303)
	var brute := await _enemy(&"brute", _centre + Vector3(1.6, 0.0, 0.0))
	var bar := EnemyHealthBar.of(brute)
	check(bar != null, "control: the brute's bar")
	if bar == null:
		await _teardown()
		return true
	check_eq(int(bar.shown()["cells"]), ARMOR_CELLS, "§10 the armour's row: 10 cells")
	check_eq(int(bar.shown()["cells_lit"]), ARMOR_CELLS, "§10 all 10 lit")
	for i in ARMOR_CELLS:
		var cell := bar.get_node_or_null(NodePath("Cell%d" % (i + 1))) as MeshInstance3D
		var steel: Color = (cell.material_override as StandardMaterial3D).albedo_color if cell != null and cell.material_override is StandardMaterial3D else Color(1, 0, 0)
		check(steel.s < 0.15, "§10 cell %d steel (no signal colour): %s" % [i + 1, steel])
	await _uncharge()
	await _press_on(brute, &"punch", 0.9)
	check_eq(int(bar.shown()["cells_lit"]), ARMOR_CELLS - 1, "§10 a punch counted: one cell out")
	await _charge()
	check_eq(drum.drum.module_at(drum.drum.shot_chamber(true)), &"wave", "control: «Импульс» under the hammer, charged")
	await _press_on(brute, &"grab", 0.8)
	check(not bool(_armor_intact(brute)), "control: the shot broke the armour")
	check_eq(int(bar.shown()["cells_lit"]), 0, "§10 a shot: all cells out at once")
	# The elite's shield (the brute out of the way).
	brute.global_position = _centre + Vector3(-3.5, 0.0, -3.0)
	brute.clear_knockback()
	var elite := await _enemy(&"creep", _centre + Vector3(1.6, 0.0, 2.5), true, true)
	var elite_bar := EnemyHealthBar.of(elite)
	check(elite_bar != null and bool(elite_bar.shown()["shield"]), "§10 the elite's shield mark by its bar")
	await game_seconds(1.5)
	await _charge()
	elite.face(Vector3.LEFT)
	await _press_on(elite, &"grab", 0.8)
	var shield: Node = elite.guard_of(EliteShield)
	check(shield == null or not bool(shield.call(&"is_intact")), "control: the shot broke the shield")
	check(elite_bar != null and not bool(elite_bar.shown()["shield"]), "§10 the shield broken: its mark gone")
	await _teardown()
	return true


func _armor_intact(brute: Node) -> bool:
	var armor: Node = brute.call(&"armor") if brute.has_method(&"armor") else null
	return armor != null and bool(armor.call(&"is_intact"))


## 4: the setting - always by default; after a hit: hidden till hit, shown 3 s then hidden; off:
## none even hit.
func test_the_setting_always_after_a_hit_off() -> bool:
	if not awaits_text(MARK, "task 25 §10: the bars' setting"):
		return true
	await _setup(25304, {&"creep/hp": 5000.0})
	_bars_mode = Settings.health_bars()
	check_eq(_bars_mode, Settings.BARS_ALWAYS, "§10 the default: always")
	var creep := await _enemy(&"creep", _centre + Vector3(1.6, 0.0, 0.0))
	var bar := EnemyHealthBar.of(creep)
	if bar == null:
		check(false, "control: the creep's bar")
		await _teardown()
		return true
	Settings.set_health_bars(Settings.BARS_HURT)
	await game_seconds(0.8)
	check(not bool(bar.shown()["shown"]), "§10 «после урона»: not shown before a hit")
	await _press_on(creep, &"punch", 0.3)
	check(bool(bar.shown()["shown"]), "§10 «после урона»: shown once hit")
	await game_seconds(HURT_SEC - 0.6)
	check(bool(bar.shown()["shown"]), "§8яд.5а still shown at %.1f s" % (HURT_SEC - 0.3))
	await game_seconds(1.2)
	check(not bool(bar.shown()["shown"]), "§8яд.5а gone after 3 s")
	Settings.set_health_bars(Settings.BARS_OFF)
	await _press_on(creep, &"punch", 0.3)
	check(not bool(bar.shown()["shown"]), "§10 «выкл»: none, even hit")
	Settings.set_health_bars(Settings.BARS_ALWAYS)
	await game_seconds(0.5)
	check(bool(bar.shown()["shown"]), "§10 «всегда»: shown again")
	await _teardown()
	return true


## 5: a bar standing over the chamber mark on the screen does not cover it (faded there); off it,
## whole again.
func test_the_bars_never_cover_the_chamber_mark() -> bool:
	if not awaits_text(MARK, "task 25 §10: the bars under the hero's mark"):
		return true
	await _setup(25305, {&"creep/hp": 5000.0})
	var creep := await _enemy(&"creep", _centre + Vector3(5.0, 0.0, 0.0))
	await game_seconds(0.4)
	var mark := player.get_node_or_null(NodePath(ChamberMark.NODE_NAME)) as Node3D
	var bar := EnemyHealthBar.of(creep)
	check(mark != null and mark.visible, "control: the chamber mark over the hero")
	if mark == null or bar == null:
		await _teardown()
		return true
	check(float(bar.shown()["fade"]) > 0.9, "control: off the mark the bar whole: %.2f" % float(bar.shown()["fade"]))
	# Where behind him its bar meets the mark on the screen.
	var camera := main.get_viewport().get_camera_3d()
	var height := bar.global_position.y - creep.global_position.y
	var mark_px := camera.unproject_position(mark.global_position)
	var best := Vector3.INF
	var best_px := INF
	for step in range(6, 60):
		var at := _centre + Vector3(0.0, 0.0, -0.1 * float(step))
		var px := camera.unproject_position(at + Vector3.UP * height).distance_to(mark_px)
		if px < best_px:
			best_px = px
			best = at
	creep.global_position = best
	creep.clear_knockback()
	place_player(_centre)
	await game_seconds(0.6)
	creep.global_position = best
	await physics_frames(2)
	var on_screen := camera.unproject_position(bar.global_position).distance_to(camera.unproject_position(mark.global_position))
	check(on_screen < 40.0, "control: its bar over the mark on the screen: %.0f px" % on_screen)
	check(float(bar.shown()["fade"]) <= 0.3, "§10 over the hero's mark the bar does not cover it: seen %.2f" % float(bar.shown()["fade"]))
	creep.global_position = _centre + Vector3(5.0, 0.0, 0.0)
	await game_seconds(0.6)
	check(float(bar.shown()["fade"]) > 0.9, "§10 off the mark whole again: %.2f" % float(bar.shown()["fade"]))
	await _teardown()
	return true


## 6: the Trio's big bar at the bottom of the screen, centred, her name, marks at 75 % and 35 %;
## no bar over her head.
func test_the_trio_s_big_bar_at_the_bottom() -> bool:
	if not awaits_text(MARK, "task 25 §10: the boss's bar"):
		return true
	await start_main(25306, LOOP.merged({&"run/start_at_boss": 1.0, &"boss/hp": 3000.0}, true))
	no_hit_stop()
	var boss: Enemy = null
	var until := clock.now + 12.0
	while clock.now < until and (boss == null or not overlay.hud.is_boss_bar_shown()):
		for node in waves.get_enemies():
			if node is Boss:
				boss = node
		await game_seconds(0.25)
	check(boss != null, "control: she is there")
	check(overlay.hud.is_boss_bar_shown(), "§10 her big bar shown")
	if boss == null or not overlay.hud.is_boss_bar_shown():
		await _teardown()
		return true
	check(EnemyHealthBar.of(boss) == null and _bars_of(boss).is_empty(), "§10 no small bar over her head")
	var big := overlay.hud.get_boss_bar()
	var title := ""
	for node in big.get_parent().get_children():
		if node is Label and (node as Label).visible:
			title += (node as Label).text
	check(title.contains(TRIO_NAME), "§10 her name over it: «%s»" % title)
	var rect := big.get_global_rect()
	var screen := big.get_viewport_rect().size
	check(absf(rect.get_center().x - screen.x * 0.5) <= screen.x * 0.02, "§10 centred: %.0f of %.0f" % [rect.get_center().x, screen.x])
	check(rect.end.y >= screen.y * 0.8, "§10 at the bottom of the screen: its bottom at %.0f of %.0f" % [rect.end.y, screen.y])
	check(rect.size.x >= screen.x * 0.25, "§10 big: %.0f px of %.0f" % [rect.size.x, screen.x])
	var marks := Array(overlay.hud.get_boss_marks())
	marks.sort()
	var wanted := TRIO_MARKS.duplicate()
	wanted.sort()
	check(marks.size() == wanted.size() and absf(float(marks[0]) - wanted[0]) < 0.005 and absf(float(marks[-1]) - wanted[-1]) < 0.005, "§10 marks at her phases' thresholds (75 %%, 35 %%): %s" % [marks])
	var shown := big.get_children().filter(func(n: Node) -> bool: return n is ColorRect and n.name.begins_with("Mark") and (n as ColorRect).visible)
	check_eq(shown.size(), wanted.size(), "§10 the marks drawn on the bar")
	await _teardown()
	return true


## Rules 8ya-d.7 (the critic's check of task 25; game-developer-3's a0786df): a boss's bar hides with
## the bottom HUD while a talk's window is open and comes back as it shuts - the Trio's short
## entrance (met before), on the screen: the window shown, her bar not; the talk over, her bar.
func test_the_trio_s_bar_hidden_while_her_entrance_talks() -> bool:
	if not awaits_text(TALK_HIDES, "rules 8ya-d.7: the boss's bar under a talk (GameHud.is_talk_open)"):
		return true
	MetaStore.set_boss_met()
	await start_main(25307, LOOP.merged({&"run/start_at_boss": 1.0, &"boss/intro": 1.0, &"boss/hp": 3000.0}, true))
	no_hit_stop()
	var intro: BossIntro = null
	var until := clock.now + 6.0
	while clock.now < until and (intro == null or intro.boss == null or not overlay.hud.is_talk_open()):
		intro = director.boss_intro()
		await physics_frames(1)
	check(intro != null and intro.boss != null and not intro.full, "control: her short entrance")
	check(overlay.hud.is_talk_open() and overlay.talk_panel.visible, "control: her talk's window on the screen")
	check(overlay.hud.get_boss_bar() != null, "control: she told her bar")
	check(not overlay.hud.is_boss_bar_shown(), "§8яд.7 her bar hidden while her talk's window is open")
	var bar := overlay.hud.get_boss_bar()
	check(bar == null or not bar.is_visible_in_tree(), "§8яд.7 not drawn under the window")
	until = clock.now + 10.0
	while clock.now < until and intro != null and intro.is_running():
		await physics_frames(1)
	await physics_frames(3)
	check(intro == null or not intro.is_running(), "control: her talk over")
	check(overlay.hud.is_boss_bar_shown(), "§8яд.7 her bar back as the window shuts")
	await _teardown()
	return true
