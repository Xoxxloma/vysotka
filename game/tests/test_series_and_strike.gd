## Rules §2.2, §8ящ.3, 8 together: the series leaves a light enemy before the hero, the strong strike comes out after
## every series and reaches it; the third punch on a windup breaks it where the enemy stands, seen and heard.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_series_and_strike"
## An enemy's health that outlives every blow of a test.
const TOUGH := 100000.0
## The light ones: those who run at the hero and those who keep off him.
const LIGHT: Array[StringName] = [&"creep", &"shock", &"department", &"corps_ballet", &"shooter", &"typist"]
## Whose windup the third punch breaks (§2.4).
const CUT: Array[StringName] = [&"creep", &"shock", &"department", &"corps_ballet"]
## Series in a row.
const ROUNDS := 5
const TICKS_MAX := 240

var _player: Player
var _tags: Array[StringName] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## The hero alone in the open, not to be hurt: a blow on him would break his windup off (§8яд.5б).
func _begin() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	_player.health.invulnerable = true


## A live enemy of `role` at `distance` before the hero, his to fight.
func _enemy(role: StringName, distance: float) -> Enemy:
	var enemy := Roles.packed_scene_of(role).instantiate() as Enemy
	enemy.setup(_player, null)
	enemy.position = Vector3(0.0, 0.0, -distance)
	add_node(enemy)
	enemy.health.max_hp = TOUGH
	enemy.health.reset()
	return enemy


func _aim_at(enemy: Enemy) -> void:
	var way := Flat.of(enemy.global_position - _player.global_position)
	if way.length() > 0.05:
		_player.set_aim_override(way.normalized())


## LMB three times, each as soon as it may, then RMB on the next tick, the aim on `enemy`.
func _series_then_strike(enemy: Enemy) -> void:
	for punch in Fists.SERIES:
		for i in TICKS_MAX:
			if _player.fists.is_ready_to_swing():
				break
			_aim_at(enemy)
			await physics_frames(1)
		_aim_at(enemy)
		_player.fists.press()
		await physics_frames(1)
	_aim_at(enemy)
	_player.strike.press()


## The blows `enemy` takes from now on, by their tags.
func _listen(enemy: Enemy) -> void:
	_tags = []
	enemy.health.damaged.connect(func(hit: HitInfo) -> void: _tags.append(hit.tag))


func test_the_strong_strike_reaches_a_light_enemy_after_the_series() -> bool:
	for role: StringName in LIGHT:
		_begin()
		var enemy := _enemy(role, 1.6)
		_listen(enemy)
		await physics_frames(3)
		await _series_then_strike(enemy)
		check(_player.fists.is_finisher(), "control: %s: the third punch is out" % role)
		await seconds(_player.strike.windup() + 0.1)
		check(_tags.has(Fists.FINISHER_TAG), "control: %s: the third punch landed: %s" % [role, _tags])
		check(_tags.has(Strike.TAG), "%s: the strong strike after the series lands, it is %.1f m off" % [role, Flat.distance(enemy.global_position, _player.global_position)])
		enemy.queue_free()
		_player.queue_free()
		await physics_frames(2)
	return true


func test_the_strong_strike_comes_out_after_every_series() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	var enemy := _enemy(&"creep", 1.5)
	await physics_frames(3)
	for round_number in ROUNDS:
		await _series_then_strike(enemy)
	await seconds(_player.strike.windup() + 0.3)
	check_eq(_player.strike.blows, ROUNDS, "a strong strike after each series in a row")
	check_eq(_player.strike.refusals, 0, "none refused")
	return true


## The third punch in the windup: the attack is dropped where the enemy stands, its sound is told, its body
## jerks back and sways through the stagger.
func test_the_third_punch_breaks_a_windup_seen_and_heard() -> bool:
	for role: StringName in CUT:
		_begin()
		var enemy := _enemy(role, 1.6) as Creep
		for i in TICKS_MAX:
			if enemy.state == Creep.State.WINDUP:
				break
			await physics_frames(1)
		check_eq(enemy.state, Creep.State.WINDUP, "control: %s winds up" % role)
		var heard: Array[StringName] = []
		var ear := func(id: StringName, _at: Vector3) -> void: heard.append(id)
		Events.sfx.connect(ear)
		var from := enemy.global_position
		var way := Flat.of(from - _player.global_position).normalized()
		enemy.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, _player, way, _player.fists.tune(&"fists/finisher_knockback"), Fists.FINISHER_TAG))
		Events.sfx.disconnect(ear)
		check(enemy.is_stunned() and enemy.state != Creep.State.WINDUP, "%s: the attack is dropped" % role)
		check(heard.has(&"creep_broken"), "%s: heard: %s" % [role, heard])
		var look := enemy.visual.get_node(^"Look") as CharacterVisual
		var stand := look.idle_animation
		var jerk := 0.0
		var swayed := false
		for i in 12:
			await frames(1)
			jerk = maxf(jerk, Flat.distance(look.model.global_position, look.global_position))
			swayed = swayed or look.idle_animation != stand
		check(jerk > 0.05, "%s: its body jerks back: %.2f m" % [role, jerk])
		check(swayed, "%s: it sways while staggered" % role)
		check(Flat.distance(enemy.global_position, from) < 0.5, "%s: it stays before the hero" % role)
		enemy.queue_free()
		_player.queue_free()
		await physics_frames(2)
	return true
