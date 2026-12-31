## Enemy health bars (§8яд, §8яд.5-5б): a thin bar over every enemy but a boss, its length by kind, red, a
## blow's white trail, the brute's armour cells, an elite's shield mark, faded over the hero's mark, the
## setting always / after a hit / off; a boss's big bar at the bottom with its name and phase marks.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_enemy_bars25"
const WOUNDS := preload("res://drum/wounds.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _hud: GameHud


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	_hud = GameHud.new()
	add_node(_hud)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _enemy(scene: PackedScene, at: Vector3, elite: bool = false, shield: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	if elite:
		enemy.make_elite()
	if shield:
		EliteShield.give(enemy)
	add_node(enemy)
	return enemy


func _bar(enemy: Enemy) -> EnemyHealthBar:
	return EnemyHealthBar.of(enemy)


func _hit(enemy: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(HitInfo.make(amount, kind, null, Vector3.ZERO, 0.0, tag))


func test_the_numbers_come_from_the_rules() -> bool:
	for key: StringName in EnemyHealthBar.TUNING:
		EnemyHealthBar.tuned(key)
	check_eq(Settings.health_bars(), Settings.BARS_ALWAYS, "section 10: «всегда» by default")
	check_eq(EnemyHealthBar.GROUP, &"enemy_health_bars", "the group QA's colour test reads")
	return true


## Every enemy with a HUD: a bar, its child, in the group; the lengths by kind; no boss's.
func test_every_enemy_a_bar_by_its_kind() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(-4.0, 0.0, -3.0))
	var shooter := _enemy(SHOOTER_SCENE, Vector3(-1.0, 0.0, -3.0))
	var healer := _enemy(SUPPORT_SCENE, Vector3(2.0, 0.0, -3.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(5.0, 0.0, -3.0))
	var elite := _enemy(CREEP_SCENE, Vector3(-4.0, 0.0, 3.0), true)
	await frames(3)
	for enemy: Enemy in [creep, shooter, healer, brute, elite]:
		var bar := _bar(enemy)
		check(bar != null and bar.get_parent() == enemy, "section 10: %s has its bar, its child" % enemy.role)
		check(bar != null and bar.is_in_group(EnemyHealthBar.GROUP), "in the group")
		check(bar != null and bar.visible, "seen")
	if _bar(creep) == null or _bar(shooter) == null or _bar(brute) == null or _bar(elite) == null or _bar(healer) == null:
		return true
	check(_bar(creep).length() < _bar(shooter).length(), "section 10: the creep's short, the shooter's middle")
	check_near(_bar(healer).length(), _bar(shooter).length(), "the healer's middle")
	check(_bar(shooter).length() < _bar(brute).length(), "the brute's long")
	check_near(_bar(elite).length(), _bar(brute).length(), "an elite's long (a creep's)")
	check(_bar(creep).global_position.y > creep.global_position.y + 1.5, "over its head: %.2f" % (_bar(creep).global_position.y - creep.global_position.y))
	var boss := _enemy(BOSS_SCENE, Vector3(0.0, 0.0, 8.0))
	await frames(3)
	check(_bar(boss) == null, "section 10: a boss none over her (the HUD's big one)")
	var harmless := CREEP_SCENE.instantiate() as Enemy
	harmless.traits.append(Traits.HARMLESS)
	add_node(harmless)
	await frames(3)
	check(_bar(harmless) == null, "a harmless body none: red is danger")
	return true


## Red; full dim, hurt bright; the part a blow took white, held 0.4 s, then gone.
func test_red_dim_when_full_and_the_white_trail() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await frames(3)
	var bar := _bar(creep)
	check(bar != null, "control: a bar")
	if bar == null:
		return true
	await seconds(0.3)
	var shown := bar.shown()
	check_eq(shown["color"], Palette.DANGER, "section 10: red")
	check_near(shown["alpha"], 0.35, "§8яд.5б full: its fill dim", 0.02)
	check_near(shown["fade"], 1.0, "its back seen whole", 0.02)
	var fill := bar.get_node(^"Fill") as MeshInstance3D
	check_near(fill.scale.x, bar.length(), "the fill as long as the bar", 0.001)
	var hp := creep.health.max_hp
	_hit(creep, hp * 0.3)
	await frames(2)
	shown = bar.shown()
	check_near(shown["share"], 0.7, "the bar at 70 %", 0.01)
	check_near(shown["trail"], 1.0, "section 10: the 30 % taken flashes white", 0.01)
	await seconds(0.25)
	check_near(bar.shown()["alpha"], 1.0, "§8яд.5б hurt: bright", 0.02)
	check_near(bar.shown()["trail"], 1.0, "still white at 0.25 s", 0.01)
	await seconds(0.45)
	check_near(bar.shown()["trail"], 0.7, "then slid away", 0.01)
	_hit(creep, hp * 2.0)
	await frames(2)
	check(not is_instance_valid(bar) or not bar.visible, "dead: gone")
	return true


## A phantom's bar the glitch's white while it glows; red as it stops (a breakdown).
func test_a_phantom_s_bar_is_the_glitch_s_while_it_glows() -> bool:
	_begin()
	var phantom := Phantom.scene(false).instantiate() as Enemy
	phantom.setup(null, null)
	phantom.position = Vector3(0.0, 0.0, -3.0)
	add_node(phantom)
	await seconds(0.2)
	var bar := _bar(phantom)
	var glow := phantom.get_node_or_null(^"Phantom") as Phantom
	check(bar != null and glow != null, "control: a phantom with a bar")
	if bar == null or glow == null:
		return true
	check(glow.is_glowing(), "control: it glows")
	check_eq(bar.shown()["color"], Palette.GLITCH, "section 10: a phantom's - the glitch's white")
	glow.set_process(false)
	glow.call(&"_show", false)
	await frames(2)
	check_eq(bar.shown()["color"], Palette.DANGER, "not glowing (a breakdown): red, as the real ones")
	return true


## The brute's armour: 10 cells, out by the count; a shot - all at once, the row gone.
func test_the_armour_s_ten_cells() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0)) as Brute
	await frames(3)
	var bar := _bar(brute)
	check(bar != null and brute.armor() != null, "control: an armoured brute with a bar")
	if bar == null or brute.armor() == null:
		return true
	check_eq(bar.shown()["cells"], 10, "§8яд.5 ten cells")
	check_eq(bar.shown()["cells_lit"], 10, "all lit")
	for i in 3:
		_hit(brute, 4.0)
		await frames(1)
	await frames(1)
	check_eq(bar.shown()["cells_lit"], 7, "§8яд.5 three blows: seven")
	_hit(brute, 12.0, HitInfo.KIND_MELEE, Strike.TAG)
	await frames(2)
	check_eq(bar.shown()["cells_lit"], 4, "a strong strike: three more out")
	_hit(brute, 10.0, HitInfo.KIND_DRUM, &"wave")
	await frames(2)
	check_eq(bar.shown()["cells_lit"], 0, "§8яд.5 a shot: all at once")
	await seconds(0.6)
	check_eq(bar.shown()["cells"], 0, "the row gone once broken")
	return true


## An elite's shield: its mark while it holds.
func test_an_elite_s_shield_mark() -> bool:
	_begin()
	var elite := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0), true, true)
	await frames(3)
	var bar := _bar(elite)
	check(bar != null and elite.guard_of(EliteShield) != null, "control: a shielded elite with a bar")
	if bar == null:
		return true
	check(bar.shown()["shield"], "section 10: the shield's mark")
	var mark := bar.get_node_or_null(^"Shield") as MeshInstance3D
	var material := mark.material_override as StandardMaterial3D if mark != null else null
	check(material != null and material.albedo_color.s < 0.15, "steel white, no signal colour: %s" % (material.albedo_color if material != null else Color()))
	_hit(elite, 5.0, HitInfo.KIND_DRUM, &"wave")
	await frames(2)
	check(not bar.shown()["shield"], "broken: no mark")
	return true


## The wound's drop is seen on `bar`.
func _bleeds(bar: EnemyHealthBar) -> bool:
	return (bar.get_node(^"Drop") as MeshInstance3D).is_visible_in_tree()


## A wound that bleeds marks the bar with one drop for as long as any of them lasts; a fire that clings marks nothing.
func test_a_drop_while_a_wound_bleeds_none_for_a_fire() -> bool:
	_begin()
	var elite := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, -3.0), true, true)
	var burnt := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, -3.0))
	await frames(3)
	var bar := _bar(elite)
	check(bar != null and _bar(burnt) != null, "control: bars")
	if bar == null or _bar(burnt) == null:
		return true
	check(not _bleeds(bar), "unhurt: no drop")
	var shot := Shot.new()
	WOUNDS.lay(burnt, &"fire", shot, 1.0, 5.0, WOUNDS.LOOK.Kind.FIRE)
	WOUNDS.lay(elite, &"fire", shot, 1.0, 5.0, WOUNDS.LOOK.Kind.FIRE)
	WOUNDS.lay(elite, &"cut", shot, 1.0, 0.6, WOUNDS.LOOK.Kind.TORN)
	WOUNDS.lay(elite, &"barbs", shot, 1.0, 1.2, WOUNDS.LOOK.Kind.TORN)
	await frames(2)
	check(burnt.wounded and not _bleeds(_bar(burnt)), "a fire alone: no drop")
	check(_bleeds(bar), "bleeding: its drop")
	var drop := bar.get_node(^"Drop") as MeshInstance3D
	var shield := bar.get_node(^"Shield") as MeshInstance3D
	check(drop.position.x > bar.length() * 0.5 and shield.position.x < -bar.length() * 0.5, "past the right end, the shield past the left")
	check((drop.material_override as StandardMaterial3D).albedo_color.s < 0.15, "pale, no signal colour")
	await seconds(0.9)
	check(_bleeds(bar), "the first wound over, the second bleeds: the same drop")
	await seconds(0.7)
	check(elite.wounded and not _bleeds(bar), "no wound left, the fire still on: no drop")
	return true


## «После урона»: shown 3 s after a hit, then gone; «выкл»: never.
func test_the_setting_after_a_hit_and_off() -> bool:
	_begin()
	Settings.set_health_bars(Settings.BARS_HURT)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await seconds(0.3)
	var bar := _bar(creep)
	check(bar != null, "control: a bar")
	if bar == null:
		return true
	check(not bar.shown()["shown"], "§8яд.5а after a hit: none before one")
	_hit(creep, 5.0)
	await seconds(0.3)
	check(bar.shown()["shown"], "a hit: shown")
	await seconds(2.4)
	check(bar.shown()["shown"], "still at 2.7 s")
	await seconds(0.9)
	check(not bar.shown()["shown"], "§8яд.5а gone after 3 s")
	Settings.set_health_bars(Settings.BARS_OFF)
	_hit(creep, 5.0)
	await seconds(0.2)
	check(not bar.shown()["shown"], "«выкл»: never")
	Settings.set_health_bars(Settings.BARS_ALWAYS)
	await seconds(0.3)
	check(bar.shown()["shown"], "«всегда» again")
	return true


## Hidden while it spawns.
func test_none_while_it_spawns() -> bool:
	_begin()
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, -3.0)
	add_node(creep)
	creep.spawn_in(0.8)
	await seconds(0.3)
	var bar := _bar(creep)
	check(bar != null and not bar.visible, "spawning: no bar")
	await seconds(0.8)
	check(bar != null and bar.visible, "in: its bar")
	return true


## Never over the hero's mark: faded to bars/cover_alpha while it stands over it.
func test_faded_over_the_hero_s_mark() -> bool:
	_begin()
	var hero := PLAYER_SCENE.instantiate() as Player
	add_node(hero)
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-55.0), 0.0, 0.0)), Vector3(0.0, 15.0, 10.5))
	camera.make_current()
	var mark := Node3D.new()
	mark.name = "ChamberMark"
	hero.add_child(mark)
	mark.top_level = true
	mark.global_position = Vector3(0.0, Drum.MARK_HEIGHT, 0.0)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -2.0))
	var aside := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, -3.0))
	await frames(3)
	var bar := _bar(creep)
	check(bar != null and _bar(aside) != null, "control: bars")
	if bar == null:
		return true
	# His mark where its bar is on the screen (an enemy right behind him).
	mark.global_position = bar.global_position + camera.global_basis.x * 0.2
	await seconds(0.4)
	check_near(bar.shown()["alpha"], EnemyHealthBar.TUNING[&"bars/cover_alpha"], "§8яд.5а over the hero's mark: faded", 0.03)
	check_near(_bar(aside).shown()["alpha"], 0.35, "one aside as it was", 0.03)
	return true


## A boss's bar at the bottom in the middle, its name, its phases' marks.
func test_the_boss_s_bar_at_the_bottom_with_her_name_and_marks() -> bool:
	_begin()
	var boss := _enemy(BOSS_SCENE, Vector3(0.0, 0.0, -4.0))
	await frames(3)
	check(_hud.is_boss_bar_shown(), "section 10: her big bar")
	var box := _hud.get_boss_bar().get_parent() as Control
	var title := box.get_child(0) as Label
	check_eq(title.text, "Трёхликая", "section 10: her name")
	check_eq(_hud.get_boss_marks(), PackedFloat32Array([0.75, 0.35]), "§8яд.5а the marks at 75 % and 35 %")
	var marks := _hud.get_boss_bar().get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Mark"))
	check_eq(marks.size(), 2, "two marks on it")
	var screen := _hud.get_global_rect().size
	var rect := _hud.get_boss_bar().get_global_rect()
	check(absf(rect.get_center().x - screen.x * 0.5) < 2.0, "§8яд.5а in the middle: %s of %s" % [rect, screen])
	check(rect.end.y <= screen.y - GameHud.BOSS_BAR_BOTTOM + 0.5 and rect.position.y > screen.y * 0.75, "at the bottom, over the hint's lines: %s" % rect)
	check(not rect.intersects(_hud.get_health_bar().get_global_rect()), "§8яд.5а not over the health")
	check(not rect.intersects(_hud.drum_widget.get_global_rect()), "§8яд.5а not over the drum")
	var hp := boss.health.max_hp
	var half := HitInfo.make(hp * 0.5, HitInfo.KIND_DRUM)
	half.true_damage = true
	boss.health.apply_hit(half)
	await frames(1)
	check_near(_hud.get_boss_bar().value, 50.0, "her share", 0.5)
	boss.queue_free()
	await frames(2)
	check(not _hud.is_boss_bar_shown(), "gone with her")
	return true


## Rules §8яд.7: the Brigade's entrance - its bar hidden with the bottom HUD while its talk's window is
## open, shown as it shuts.
func test_the_brigade_s_bar_hidden_while_its_entrance_talks() -> bool:
	var overlay := RunOverlay.new()
	add_node(overlay)
	var hero := HeroStub.new()
	add_node(hero)
	hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = hero
	add_node(brigade)
	await physics_frames(2)
	check(overlay.hud.is_boss_bar_shown(), "control: its bar before the talk")
	# Met before: its one short line.
	MetaStore.set_talk_value(BrigadeIntro.WHO, BrigadeIntro.MET_KEY, 1)
	var intro := BrigadeIntro.new()
	add_node(intro)
	intro.start(brigade, hero)
	await frames(2)
	check(overlay.talk_panel.visible, "control: its talk's window")
	check(not overlay.hud.is_boss_bar_shown(), "§8яд.7 its bar hidden while it talks")
	await seconds(intro.seconds() + 0.5)
	check(not intro.is_running() and not overlay.talk_panel.visible, "control: the talk over, the window shut")
	check(overlay.hud.is_boss_bar_shown(), "§8яд.7 its bar back after the talk")
	return true


## §8яд.7: the Trio's short entrance in the game (main.tscn, met before) - her
## bar hidden while she talks, shown as the window shuts.
func test_the_trio_s_bar_hidden_while_her_entrance_talks() -> bool:
	Tuning.remove_modifiers(SOURCE)
	for row: Array in [[&"run/basement", 0.0], [&"run/start_at_boss", 1.0], [&"boss/intro", 1.0], [&"story/intro", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	MetaStore.set_boss_met()
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2001)
	var scene: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(scene)
	await physics_frames(3)
	var overlay := scene.get(&"overlay") as RunOverlay
	var intro: BossIntro = null
	for i in 300:
		intro = _boss_intro()
		if intro != null and intro.boss != null:
			break
		await physics_frames(1)
	check(intro != null and intro.boss != null and not intro.full, "control: her short entrance")
	if intro == null or intro.boss == null:
		return true
	await physics_frames(2)
	check(overlay.talk_panel.visible and intro.is_running(), "control: her talk's window")
	check(overlay.hud.get_boss_bar() != null, "control: she told her bar")
	check(not overlay.hud.is_boss_bar_shown(), "§8яд.7 her bar hidden while she talks")
	var waited := 0
	while intro.is_running() and waited < 400:
		await physics_frames(1)
		waited += 1
	await physics_frames(2)
	check(not intro.is_running() and not overlay.talk_panel.visible, "control: the talk over, the window shut")
	check(overlay.hud.is_boss_bar_shown(), "§8яд.7 her bar back after the talk")
	return true


## §8яд with §8н.6: a room's boss built by the warm-up under the floor (the Chief, the Kadrovik, the Host) is no
## fight - it tells no big bar, and its going does not take the Trio's away. Built as EnemyWarmup builds a kind:
## its warm() builds each kind once a game, so a kind warmed by an earlier test would not be built again.
func test_a_warm_up_s_boss_leaves_the_boss_s_bar_alone() -> bool:
	_begin()
	_enemy(BOSS_SCENE, Vector3(0.0, 0.0, -4.0))
	await frames(3)
	var title := _hud.get_boss_bar().get_parent().get_child(0) as Label
	check(_hud.is_boss_bar_shown() and title.text == "Трёхликая", "control: her bar")
	var built: Array[Node3D] = []
	for path: String in [Roles.of(Roles.CHIEF).scene, Kadrovik.SCENE, Host.SCENE]:
		var node := (load(path) as PackedScene).instantiate() as Node3D
		(node as Actor).warmup = true
		node.process_mode = Node.PROCESS_MODE_DISABLED
		add_node(node)
		node.global_position = Vector3(float(built.size()) * EnemyWarmup.APART, -EnemyWarmup.DEPTH, 0.0)
		check(EnemyWarmup.is_warmup(node), "control: %s a warm-up's build" % node.name)
		built.append(node)
	await frames(EnemyWarmup.WARM_FRAMES)
	check(_hud.is_boss_bar_shown(), "her bar while they stand under the floor")
	check_eq(title.text, "Трёхликая", "hers, not theirs")
	for node in built:
		node.queue_free()
	await frames(2)
	check(_hud.is_boss_bar_shown(), "§8яд her bar after they went")
	check_near(_hud.get_boss_bar().value, 100.0, "her share", 0.5)
	return true


## Engineering §11.1: a StandardMaterial3D's shader goes with the last material of its kind, so a paint of the bars'
## kind outlives the last bar - an enemy coming into an empty room compiles none.
func test_the_bars_paint_is_kept_past_the_last_bar() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3.ZERO)
	await frames(2)
	var bar := _bar(creep)
	check(bar != null, "control: a bar")
	if bar == null:
		return true
	var kept: WeakRef = weakref(EnemyHealthBar.warm())
	for part_name: String in ["Back", "Trail", "Fill"]:
		var part: MeshInstance3D = bar.get_node(part_name)
		var paint: StandardMaterial3D = part.material_override
		# What makes a StandardMaterial3D's shader, as far as the bars set it.
		for key: String in ["shading_mode", "transparency", "no_depth_test", "cull_mode", "blend_mode", "billboard_mode"]:
			check_eq(paint.get(key), (kept.get_ref() as StandardMaterial3D).get(key), "%s: the kept paint's kind (%s)" % [part_name, key])
	creep.queue_free()
	await frames(3)
	check(tree.get_nodes_in_group(EnemyHealthBar.GROUP).is_empty(), "control: the last bar gone")
	check(kept.get_ref() != null, "the bars' paint kept past the last bar (its shader not compiled anew at the next enemy)")
	return true


## The setting's row in the settings screen.
func test_the_setting_s_row() -> bool:
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	var row := screen.control("HealthBars") as SettingsScreen.Choice
	check(row != null, "section 10: «Полоски здоровья» in the settings")
	if row == null:
		return true
	row.picked.emit(1)
	check_eq(Settings.health_bars(), Settings.BARS_HURT, "«после урона» picked")
	row.picked.emit(2)
	check_eq(Settings.health_bars(), Settings.BARS_OFF, "«выкл» picked")
	return true


## The Trio's entrance playing now (the stage's; null outside it).
func _boss_intro() -> BossIntro:
	var shows := STAGE_SHOWS.of(tree)
	return shows.entrance() as BossIntro if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
