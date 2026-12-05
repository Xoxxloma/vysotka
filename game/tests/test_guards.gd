## Task 10 (rules §8в.13-14, only in the drum's loop, `drum/preset` 7): the
## brute's armour - the fists x0.25 while it holds; broken by a shot of the drum
## (not a passive's own effect) or by a hazard, an edge or a pit the hero knocked
## it into faster than 1.5 m/s; grey plates that fly off. An elite's shield in
## front - 120°: the fists from the front nothing, no push; broken by a shot, a
## blow from behind or an enemy knocked into it at 6 m/s; half the elites.
## Outside the loop the brute and the elites are as they were.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_guards"
## A room of 20 x 20 m: a switchboard on the west wall at z 0.
const PANEL := Vector2(-10.0, 0.0)


## Stands in for game-developer2's DrumController.strike_shot: always charged.
class FakeDrum:
	extends Node

	func _ready() -> void:
		add_to_group(Strike.DRUM_GROUP)

	func strike_shot() -> Dictionary:
		return {"charged": true, "carries": false, "outcome": &"shot", "module": &"wave"}


var _player: Player
var _broken: Array = []


func _begin(loop: bool = true) -> void:
	Tuning.remove_modifiers(SOURCE)
	# Outside the loop, a preset without it (the code's default is the loop, 24ae9b3:
	# left to it, the test held only after one that left another preset's base).
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET) if loop else 1.0)
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	_broken = []
	Events.guard_broken.connect(_on_broken)
	# A new run, as RunDirector.begin: the guards' whole words once again.
	Guards.new_run()


func _end() -> void:
	Events.guard_broken.disconnect(_on_broken)
	Tuning.remove_modifiers(SOURCE)


func _on_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	_broken.append([enemy, guard, cause])


func _hero(at: Vector3, aim: Vector3) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = at
	add_node(_player)
	_player.set_aim_override(aim)


func _enemy(scene: PackedScene, at: Vector3, elite: bool = false, shield: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	if elite:
		enemy.make_elite()
	if shield:
		enemy.give_shield()
	add_node(enemy)
	return enemy


func _arena(drops: Array[Rect2] = []) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"guard_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.panels = PackedVector2Array([PANEL])
	layout.drops = drops
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _hit(enemy: Enemy, amount: float, kind: StringName, tag: StringName = &"", from: Node = null) -> float:
	var before := enemy.health.hp
	enemy.hurtbox.take_hit(HitInfo.make(amount, kind, from, Vector3.ZERO, 0.0, tag))
	return before - enemy.health.hp


func test_the_numbers_come_from_the_rules() -> bool:
	Guards.register()
	var expected: Dictionary[StringName, float] = {
		&"brute/armor_fist_scale": 0.25, &"elite/shield_share": 0.5,
		&"elite/shield_arc_deg": 120.0, &"elite/shield_break_speed": 6.0,
	}
	for key: StringName in expected:
		check_near(Tuning.default_of(key), expected[key], "§8в.13-14 default of `%s`" % key)
	check_eq(Guards.LOOP_PRESET, 7, "§8в: the loop is the preset 7")
	return true


## Outside the loop (the code's defaults): no armour, no shield, no draw.
func test_outside_the_loop_as_they_were() -> bool:
	_begin(false)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0))
	var elite := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, -3.0), true)
	await physics_frames(2)
	check(brute.guards.is_empty() and (brute as Brute).armor() == null, "no armour")
	check_near(_hit(brute, 10.0, HitInfo.KIND_MELEE), 10.0, "a punch whole")
	check(elite.guards.is_empty(), "no shield")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state := rng.state
	check(not Guards.shield_drawn(rng), "no shield drawn")
	check_eq(rng.state, state, "and the room's draws untouched")
	_end()
	return true


## §8в.13: the fists x0.25 while it holds (the punch, the finisher, the strike
## out of a dash, the strong strike); a shot breaks it, a passive's wave does not.
func test_the_armour_takes_the_fists_and_a_shot_breaks_it() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -3.0)) as Brute
	await physics_frames(2)
	var armor := brute.armor()
	check(armor != null and armor.is_intact(), "§8в.13 in the loop it comes armoured")
	check_eq(armor.plates().size(), 5, "§8г.7 (R-63) five plates on it")
	check(not armor.is_word_shown(), "no word before a blow")
	_hit(brute, 4.0, HitInfo.KIND_MELEE)
	check_eq(armor.word_text(), "БРОНЯ: бей выстрелом", "§8в.16г the first time a run: what breaks it")
	for tag: StringName in [&"", Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, Strike.TAG]:
		check_near(_hit(brute, 20.0, HitInfo.KIND_MELEE, tag), 5.0, "§8в.13 the fists x0.25: «%s»" % tag)
	check_eq(armor.word_text(), "БРОНЯ", "§8в.16г after it «БРОНЯ»")
	await seconds(Guards.WORD_SEC + 0.1)
	check(not armor.is_word_shown(), "for 0.6 s")
	Guards.new_run()
	_hit(brute, 4.0, HitInfo.KIND_MELEE)
	check_eq(armor.word_text(), "БРОНЯ: бей выстрелом", "a new run: the whole word again")
	check_near(_hit(brute, 20.0, HitInfo.KIND_MELEE, Enemy.WALL_TAG), 20.0, "the wall's blow is no fist")
	check_near(_hit(brute, 20.0, HitInfo.KIND_THROW), 20.0, "a throw whole")
	check_near(_hit(brute, 10.0, HitInfo.KIND_DRUM, &"kinetic"), 10.0, "«Кинетик»'s wave whole")
	check(armor.is_intact() and _broken.is_empty(), "a passive's wave is no shot: it holds")
	check_near(_hit(brute, 10.0, HitInfo.KIND_DRUM, &"wave"), 10.0, "the shot's own damage whole")
	check(not armor.is_intact(), "§8в.13 a shot of the drum breaks it")
	check_eq(_broken, [[brute, Guards.ARMOR, Guards.CAUSE_SHOT]], "Events.guard_broken: armour, shot")
	check_near(_hit(brute, 10.0, HitInfo.KIND_MELEE), 10.0, "broken: the fists whole")
	await seconds(0.2)
	check(armor.plates().is_empty(), "the plates flew off")
	check_eq(_broken.size(), 1, "broken once, never back")
	_end()
	return true


## §8в.13: knocked by the hero's strong strike (8 m/s) into a switchboard - the
## armour breaks, the board does not take it (§2.17); a push of nobody's does not.
func test_a_hazard_the_hero_knocked_it_into_breaks_the_armour() -> bool:
	_begin()
	_arena()
	add_node(FakeDrum.new())
	var took: Array[StringName] = []
	var on_took := func(_enemy: Node3D, what: StringName) -> void: took.append(what)
	Events.env_took.connect(on_took)
	var brute := _enemy(BRUTE_SCENE, Vector3(-8.0, 0.0, 0.0)) as Brute
	_hero(Vector3(-6.2, 0.0, 0.0), Vector3.LEFT)
	await physics_frames(3)
	# A push of nobody's into the board (8 m/s, as the strike's): nothing.
	brute.apply_knockback(Vector3.LEFT * 32.0)
	await seconds(0.3)
	check(brute.knockback_velocity().is_zero_approx() and brute.global_position.x < -8.7, "control: it rode up to the board")
	check(brute.armor().is_intact(), "§8в.13 a push not the hero's: it holds")
	# The hero's push slower than 1.5 m/s at the board: a punch's 4 x 0.25 = 1 m/s.
	brute.clear_knockback()
	brute.global_position = Vector3(-8.8, 0.0, 0.0)
	await physics_frames(2)
	brute.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, _player, Vector3.LEFT, 4.0))
	await seconds(0.2)
	check(brute.armor().is_intact(), "§8в.13 slower than the wall's threshold 1.5 m/s: it holds")
	brute.clear_knockback()
	brute.global_position = Vector3(-8.0, 0.0, 0.0)
	await physics_frames(2)
	var strike := _player.weapon_mount.get_node(^"Strike") as Strike
	check(strike.try_strike(), "the strike starts")
	await seconds(0.7)
	Events.env_took.disconnect(on_took)
	check(not brute.armor().is_intact(), "§8в.13 knocked into the board: broken")
	check_eq(_broken, [[brute, Guards.ARMOR, Guards.CAUSE_HAZARD]], "Events.guard_broken: armour, hazard")
	check(took.is_empty() and not brute.health.is_dead(), "§2.17 the board does not take the brute")
	_end()
	return true


## §8в.13: the edge of a pit - the point of its body along the push over it.
func test_the_edge_of_a_pit_breaks_the_armour() -> bool:
	_begin()
	_arena([Rect2(-10.0, -3.0, 1.2, 6.0)] as Array[Rect2])
	add_node(FakeDrum.new())
	var brute := _enemy(BRUTE_SCENE, Vector3(-7.3, 0.0, 0.0)) as Brute
	_hero(Vector3(-5.5, 0.0, 0.0), Vector3.LEFT)
	await physics_frames(3)
	brute.global_position = Vector3(-7.3, 0.0, 0.0)
	await physics_frames(1)
	var strike := _player.weapon_mount.get_node(^"Strike") as Strike
	check(strike.try_strike(), "the strike starts")
	await seconds(0.7)
	check(not brute.armor().is_intact(), "§8в.13 at the pit's edge: broken")
	check_eq(_broken.size(), 1, "once")
	if _broken.size() == 1:
		check_eq(_broken[0][2], Guards.CAUSE_HAZARD, "by the hazard")
	_end()
	return true


## §8в.14: from the front the fists nothing and no push; from behind the blow
## lands and breaks it; a shot breaks it; an enemy knocked into it breaks it.
func test_the_shield_in_front() -> bool:
	_begin()
	_hero(Vector3.ZERO, Vector3.FORWARD)
	var elite := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), true, true)
	await physics_frames(2)
	elite.face(Vector3.BACK)
	var shield := elite.guard_of(EliteShield) as EliteShield
	check(shield != null and shield.is_intact() and shield.is_shown(), "§8в.14 a shield")
	var hp := elite.health.hp
	elite.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 12.0, Fists.FINISHER_TAG))
	check_eq(elite.health.hp, hp, "§8в.14 a blow from the front: no damage")
	check(elite.knockback_velocity().is_zero_approx(), "and no push")
	check_eq(shield.word_text(), "ЩИТ: выстрел или сзади", "§8в.16г the first time a run: what breaks it")
	elite.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 12.0))
	check_eq(shield.word_text(), "ЩИТ", "after it «ЩИТ»")
	elite.hurtbox.take_hit(PlayerDamage.hit(20.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 16.0, Strike.TAG))
	check_eq(elite.health.hp, hp, "the strong strike neither")
	check_near(_hit(elite, 10.0, HitInfo.KIND_AREA), 10.0, "not a blow of the fists: whole")
	check(shield.is_intact(), "it holds")
	# 50° off its facing: inside the arc of 120°.
	_player.global_position = elite.global_position + Vector3(sin(deg_to_rad(50.0)), 0.0, cos(deg_to_rad(50.0))) * 1.5
	hp = elite.health.hp
	elite.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	check_eq(elite.health.hp, hp, "50° off: still the front")
	# From behind.
	_player.global_position = elite.global_position + Vector3(0.0, 0.0, -1.5)
	elite.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	check_near(hp - elite.health.hp, 10.0, "§8в.14 from behind the blow lands")
	check(not shield.is_intact(), "and breaks it")
	check_eq(_broken, [[elite, Guards.SHIELD, Guards.CAUSE_BEHIND]], "Events.guard_broken: shield, behind")
	await seconds(0.4)
	check(not shield.is_shown(), "the band is gone")
	_player.global_position = elite.global_position + Vector3(0.0, 0.0, 1.5)
	hp = elite.health.hp
	elite.hurtbox.take_hit(PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	check_near(hp - elite.health.hp, 10.0, "broken: the front too, never back")
	_end()
	return true


func test_a_shot_or_a_knocked_enemy_breaks_the_shield() -> bool:
	_begin()
	_hero(Vector3(0.0, 0.0, 6.0), Vector3.FORWARD)
	var shot := _enemy(CREEP_SCENE, Vector3(-4.0, 0.0, -2.0), true, true)
	var knocked := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, -2.0), true, true)
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 1.0))
	await physics_frames(2)
	check_near(_hit(shot, 10.0, HitInfo.KIND_DRUM, &"kinetic"), 10.0, "«Кинетик»: its damage")
	check((shot.guard_of(EliteShield) as EliteShield).is_intact(), "but no shot: it holds")
	_hit(shot, 10.0, HitInfo.KIND_DRUM, &"stun")
	check(not (shot.guard_of(EliteShield) as EliteShield).is_intact(), "§8в.14 a shot breaks it")
	# A creep knocked slower than 6 m/s: nothing; faster: broken.
	creep.global_position = Vector3(4.0, 0.0, -0.9)
	creep.apply_knockback(Vector3.FORWARD * 5.0)
	await seconds(0.3)
	check((knocked.guard_of(EliteShield) as EliteShield).is_intact(), "5 m/s: it holds")
	creep.global_position = Vector3(4.0, 0.0, -0.6)
	creep.clear_knockback()
	creep.apply_knockback(Vector3.FORWARD * 9.0)
	await seconds(0.2)
	check(not (knocked.guard_of(EliteShield) as EliteShield).is_intact(), "§8в.14 a creep knocked into it at 9 m/s breaks it")
	check_eq(_broken, [[shot, Guards.SHIELD, Guards.CAUSE_SHOT], [knocked, Guards.SHIELD, Guards.CAUSE_KNOCKED]], "the causes")
	_end()
	return true


## §8в.14: half the elites, by the room's draws.
func test_half_the_elites_are_shielded() -> bool:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2146
	var shielded := 0
	for i in 1000:
		if Guards.shield_drawn(rng):
			shielded += 1
	check(shielded > 450 and shielded < 550, "§8в.14 elite/shield_share 0.5: %d of 1000" % shielded)
	_end()
	return true


## The lead (task 12): a word over an enemy by the screen's edge slides along it
## instead of leaving the screen; over one in the middle it stays as it was.
func test_a_word_by_the_screen_edge_stays_on_the_screen() -> bool:
	var camera := Camera3D.new()
	add_node(camera)
	camera.global_position = Vector3(0.0, 14.0, 9.0)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	# Its transform is the camera's from the next frame on.
	await frames(1)
	var rect := camera.get_viewport().get_visible_rect().grow(-ScreenWord.MARGIN_PX)
	for side: float in [-1.0, 1.0]:
		var host := Node3D.new()
		add_node(host)
		# Where the enemy's centre is at the screen's edge.
		var x := 0.0
		while absf(camera.unproject_position(Vector3(x, Guards.WORD_HEIGHT, 0.0)).x - rect.get_center().x) < rect.size.x * 0.5 and absf(x) < 60.0:
			x += side * 0.1
		host.global_position = Vector3(x, 0.0, 0.0)
		var word := Guards.make_word(host, Strings.of(Guards.ARMOR_FIRST)) as ScreenWord
		check(word != null, "the word keeps itself on the screen")
		if word == null:
			return true
		word.visible = true
		check(word.keep_on_screen(), "it measured itself")
		var units := word.pixel_size
		var shifted := word.global_position + camera.global_basis.x * word.offset.x * units + camera.global_basis.y * word.offset.y * units
		var at := camera.unproject_position(shifted)
		var per_metre := (camera.unproject_position(shifted + camera.global_basis.x) - at).length()
		var half := word.text_size().x * 0.5 * units * per_metre
		check(at.x - half >= rect.position.x - 1.0 and at.x + half <= rect.end.x + 1.0, "side %d: the whole word on the screen: %.0f..%.0f of %.0f..%.0f" % [side, at.x - half, at.x + half, rect.position.x, rect.end.x])
		check(word.offset.x * side < 0.0, "side %d: slid inward" % side)
	var middle := Node3D.new()
	add_node(middle)
	var plain := Guards.make_word(middle, Strings.of(Guards.SHIELD_FIRST)) as ScreenWord
	plain.visible = true
	plain.keep_on_screen()
	check_eq(plain.offset, Vector2.ZERO, "in the middle it stays over its enemy")
	return true
