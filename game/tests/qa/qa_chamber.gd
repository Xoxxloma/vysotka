## The grey room of a played run where one chamber and one passive of its are tried (test_qa_chamber_perks,
## test_qa_chamber_perks_shots): who stands there, the shot by its key, what they lost, what came back of the recharge.
extends "res://tests/qa/qa_base.gd"

const BOSS := preload("res://enemies/boss.tscn")
## Nobody hurts the hero, nobody comes of himself, no crit of the fists by chance.
const CALM := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	&"crit/chance": 0.0, &"player/max_hp": 100000.0, &"boss/chair_damage": 0.0,
}
const HERO := Vector3(-3.0, 0.0, 0.75)
const TOUGH := 100000.0
const LEVELS: Array[int] = [1, 2, 3]
## A blow of the fists and what is left of its swing.
const BLOW := 0.45

## Those standing in the grey room now.
var _stood: Array[Enemy] = []


# --- the scene ------------------------------------------------------------------------------

## The run of `chamber` in the grey room, its waves away.
func _run(chamber: StringName, knobs: Dictionary = {}) -> void:
	await start_main(12900, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await open_room()
	if not drum.drum.module_ids().has(chamber):
		check(drum.drum.replace_start(maxi(drum.drum.shot_chamber(), 0), chamber), "control: «%s» in the drum" % chamber)
	Events.drum_changed.emit()
	_stood = []


## `chamber` with `id` at `level` beside it (0: alone), charged; the hero at his place, those `at` metres off him anew.
func _anew(chamber: StringName, id: StringName, level: int, at: Array[Vector3]) -> void:
	# Alone first: what the last scene left in the passive goes with it.
	drum.drum.setup_augments([chamber] as Array[StringName])
	Events.drum_changed.emit()
	if level > 0:
		drum.drum.setup_augments([chamber, id] as Array[StringName])
	while level > 0 and drum.drum.level_of(id) < level:
		if not drum.drum.raise_level(id, level):
			break
	check(level == 0 or drum.drum.level_of(id) == level, "control: `%s` at level %d" % [id, level])
	Events.drum_changed.emit()
	effects.reset_history()
	release_all()
	await game_seconds(0.6)
	place_player(HERO)
	aim(Vector3.RIGHT)
	var old := _stood
	_stood = []
	for each in at:
		_stood.append(_bag(spawn(&"creep", HERO + each)))
	for enemy in old:
		if is_instance_valid(enemy):
			enemy.free()
	await _charged()
	await _all_up()


func _bag(enemy: Enemy, hp: float = TOUGH) -> Enemy:
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _all_up() -> void:
	var until := clock.now + 3.0
	while clock.now < until and _stood.any(func(enemy: Enemy) -> bool: return not enemy.is_active()):
		await physics_frames(1)
	check(_stood.all(func(enemy: Enemy) -> bool: return enemy.is_active()), "control: all are up")


func _charged() -> void:
	drum.advance(drum.cooldown_left() + 0.01)
	await physics_frames(2)
	check(drum.is_ready(), "control: the drum is charged")


## The real boss of tier 1 `ahead` m before the hero, in the place of all others, past her entrance.
func _boss(ahead: float) -> Boss:
	var boss := BOSS.instantiate() as Boss
	boss.setup(null, arena.nav)
	boss.position = HERO + Vector3(ahead, 0.0, 0.0)
	waves.add_child(boss)
	waves.track(boss)
	for enemy in _stood:
		if is_instance_valid(enemy):
			enemy.free()
	_stood = [boss]
	var until := clock.now + 6.0
	while clock.now < until and (not boss.is_active() or boss.is_glitching()):
		await physics_frames(1)
	check(boss.is_active(), "control: she is up")
	boss.health.set_max_hp(TOUGH)
	boss.health.reset()
	boss.global_position = HERO + Vector3(ahead, 0.0, 0.0)
	return boss


func _fire(sec: float) -> void:
	var before := fired.size()
	await tap(&"drum_fire")
	check_eq(fired.size(), before + 1, "control: F fires")
	await game_seconds(sec)


static func _lost(enemy: Enemy) -> float:
	return enemy.health.max_hp - enemy.health.hp


## The amounts of the blows tagged `tag` on `enemy` since hit `from`.
func _blows(enemy: Enemy, tag: StringName, from: int = 0) -> Array[float]:
	var out: Array[float] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == tag:
			out.append(hit["amount"] as float)
	return out


func _first(blows: Array[float]) -> float:
	return blows[0] if not blows.is_empty() else 0.0


## The seconds of the recharge a shot had back `sec` after it, past those that ran.
func _back(sec: float) -> float:
	var at := fired_at[-1] if not fired_at.is_empty() else clock.now
	return drum.cooldown_total() - drum.cooldown_left() - (clock.now - at) if sec >= 0.0 else 0.0


static func _by(level: int, one: float, two: float, three: float) -> float:
	return [one, two, three][level - 1] as float


## What `enemy`, 1.5 m ahead of the hero, loses to a dash through him by the keys.
func _dash_through(enemy: Enemy) -> float:
	place_player(HERO)
	enemy.clear_knockback()
	enemy.global_position = HERO + Vector3(1.5, 0.0, 0.2)
	player.give_dash_charges(1)
	await physics_frames(2)
	var before := _lost(enemy)
	hold(&"move_right")
	await tap(&"dash")
	await game_seconds(0.5)
	release(&"move_right")
	check(player.global_position.x > HERO.x + 1.5, "control: he dashed through: %.1f m" % (player.global_position.x - HERO.x))
	await game_seconds(1.0)
	return _lost(enemy) - before


func _punch(enemy: Enemy, miss: bool = false) -> float:
	enemy.clear_knockback()
	enemy.global_position = player.global_position + (Vector3(0.0, 0.0, 6.0) if miss else Vector3(1.2, 0.0, 0.0))
	await physics_frames(2)
	var before := _lost(enemy)
	await tap(&"punch")
	await game_seconds(BLOW)
	return _lost(enemy) - before
