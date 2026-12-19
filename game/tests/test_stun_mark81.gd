## Task 81.2 (the author, 19 Dec 2026: «оглушение визуально ... никак не показывается»):
## a stunned enemy carries a mark over its head all through its stun and loses it as
## the stun ends; one mark for every enemy (EnemyBars puts it on, the bosses' too); it
## follows is_stunned() alone - a boss that a stun does not stun shows none, a dead
## enemy none. The author's pick (19 Dec, «круг из звездочек»): `fx/stun_mark` 3 - six
## stars round a circle, the default; on the screen the circle never touches its health
## bar (a brute's too). Sparks (1), a ring (2) and none (0) kept at the knob. The world's
## amber over a dark rim: none of the signals (red, teal, static), below the three's gold.
extends TestCase

const STUN_MARK := preload("res://art/stun_mark.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_stun_mark81"
const KEY := &"fx/stun_mark"


func _begin(look: int) -> void:
	Tuning.remove_modifiers(SOURCE)
	if look >= 0:
		Tuning.add_modifier(SOURCE, KEY, Tuning.Op.SET, float(look))
	add_node(GameHud.new())


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _shown(mark: Variant) -> bool:
	return is_instance_valid(mark) and bool((mark as Node3D).call(&"shown")) and (mark as Node3D).is_visible_in_tree()


func test_the_circle_of_stars_by_default_and_none_at_0() -> bool:
	check_eq(STUN_MARK.TUNING[KEY], float(STUN_MARK.LOOK_CIRCLE), "81.2: the author's pick, the circle of stars, by default")
	_begin(-1)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await frames(3)
	var mark := STUN_MARK.of(creep)
	check(mark != null and mark.get_parent() == creep, "every enemy with a HUD has its mark, its child")
	creep.stun(1.0)
	await frames(3)
	check(creep.is_stunned(), "control: stunned")
	check(_shown(mark), "by default: stunned - seen")
	check_eq(int(mark.call(&"look")), STUN_MARK.LOOK_CIRCLE, "the circle of stars")
	var stars := 0
	for part in mark.find_children("Lit", "MeshInstance3D", true, false):
		stars += 1 if (part as MeshInstance3D).is_visible_in_tree() else 0
	check(stars >= 5 and stars <= 6, "5-6 stars round it: %d" % stars)
	Tuning.add_modifier(SOURCE, KEY, Tuning.Op.SET, 0.0)
	await frames(2)
	check(not _shown(mark), "knob 0: stunned, no mark")
	return true


## On the screen of a camera as the game's (looking down 45 degrees) no star of the
## circle reaches up to the health bar: a creep's, a brute's.
func test_the_circle_under_the_health_bar() -> bool:
	_begin(STUN_MARK.LOOK_CIRCLE)
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.25), Vector3(0.0, 14.0, 11.0))
	camera.make_current()
	var creep := _enemy(CREEP_SCENE, Vector3(-2.0, 0.0, -3.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(2.0, 0.0, -3.0))
	await frames(3)
	for enemy: Enemy in [creep, brute]:
		enemy.stun(2.0)
	await frames(3)
	var up := camera.global_basis.y
	for enemy: Enemy in [creep, brute]:
		var bar := EnemyHealthBar.of(enemy)
		var mark := STUN_MARK.of(enemy)
		check(bar != null and _shown(mark), "control: %s - its bar, its mark seen" % enemy.role)
		if bar == null or mark == null:
			continue
		var bar_bottom := camera.unproject_position(bar.global_position - up * EnemyHealthBar.tuned(&"bars/thick") * 0.5).y
		for turn in 4:
			var top := INF
			for part in mark.find_children("Rim", "MeshInstance3D", true, false):
				var star := part as MeshInstance3D
				var reach := star.get_aabb().size.y * 0.5 * star.global_basis.get_scale().y
				top = minf(top, camera.unproject_position(star.global_position + up * reach).y)
			check(top > bar_bottom, "%s: its stars' top (%.1f px) under its bar (%.1f px)" % [enemy.role, top, bar_bottom])
			await seconds(0.13)
	return true


## Both looks: none before, seen over its head all its stun, gone as it ends; again
## on the next stun.
func test_seen_while_stunned_and_gone_with_it() -> bool:
	for look: int in [STUN_MARK.LOOK_SPARKS, STUN_MARK.LOOK_RING, STUN_MARK.LOOK_CIRCLE]:
		_begin(look)
		var creep := _enemy(CREEP_SCENE, Vector3(float(look) * 3.0, 0.0, -3.0))
		await frames(3)
		var mark := STUN_MARK.of(creep)
		check(mark != null, "look %d: a mark on it" % look)
		if mark == null:
			return true
		check(not _shown(mark), "look %d: not stunned - none" % look)
		creep.stun(0.5)
		await frames(2)
		check(_shown(mark), "look %d: stunned - seen" % look)
		check_eq(int(mark.call(&"look")), look, "look %d: the knob's look" % look)
		var over := mark.global_position - creep.global_position
		check(over.y > 1.0 and Vector2(over.x, over.z).length() < 0.01, "look %d: over its head: %s" % [look, over])
		await seconds(0.3)
		check(creep.is_stunned() and _shown(mark), "look %d: still stunned at 0.3 s - still seen" % look)
		await seconds(0.35)
		check(not creep.is_stunned(), "control: the 0.5 s stun is over")
		check(not _shown(mark), "look %d: the stun over - gone" % look)
		creep.stun(0.4)
		await frames(2)
		check(_shown(mark), "look %d: the next stun - seen again" % look)
		Tuning.remove_modifiers(SOURCE)
	return true


## The world's amber over a dark rim, never a signal's colour.
func test_amber_none_of_the_signals() -> bool:
	_begin(STUN_MARK.LOOK_SPARKS)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	await frames(3)
	creep.stun(1.0)
	await frames(2)
	var mark := STUN_MARK.of(creep)
	var lit := 0
	for part in mark.find_children("*", "MeshInstance3D", true, false):
		var material := (part as MeshInstance3D).material_override as StandardMaterial3D
		check(material != null, "a plain material")
		if material == null:
			continue
		var c := material.albedo_color
		if part.name == "Lit":
			lit += 1
			check(c.h > 0.04 and c.h < 0.1, "amber: not red, below the three's gold (hue %.3f)" % c.h)
		else:
			check(c.v < 0.1, "its rim dark")
		check(material.no_depth_test, "seen in the crowd: over bodies")
	check(lit == STUN_MARK.SPARKS, "three sparks lit: %d" % lit)
	return true


## Whoever can be stunned shows it, a brute alike; a boss that a stun does not stun
## (her change brought nearer, §7а.3) none; a dead enemy none.
func test_every_enemy_by_its_stun() -> bool:
	_begin(STUN_MARK.LOOK_RING)
	var brute := _enemy(BRUTE_SCENE, Vector3(-3.0, 0.0, -3.0))
	var boss := _enemy(BOSS_SCENE, Vector3(3.0, 0.0, 6.0))
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 3.0))
	await frames(3)
	check(STUN_MARK.of(boss) != null, "a boss has its mark too (no bar)")
	brute.stun(1.0)
	boss.stun(1.0)
	creep.stun(1.0)
	await frames(2)
	check(_shown(STUN_MARK.of(brute)), "the brute stunned - seen")
	check_eq(_shown(STUN_MARK.of(boss)), boss.is_stunned(), "the boss: as is_stunned() says")
	var mark := STUN_MARK.of(creep)
	check(_shown(mark), "control: the creep stunned - seen")
	creep.hurtbox.take_hit(HitInfo.make(creep.health.max_hp * 3.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0))
	await frames(2)
	check(not _shown(mark), "dead - none")
	return true
