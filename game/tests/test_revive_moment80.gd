## Task 80.6 (docs/tasks/80_extra_lives.md; the author 20.12: «сейчас непонятно что герой
## умирает / анимация есть но надо как то это улучшить»): a life lost is a moment before
## the revive's scene -
##   1. the killing blow stops the world about 0.3 s (the hit-stop's share), then a short
##      slow back to its pace; never the tree's pause;
##   2. the screen grey with darker edges, the hero alone in colour, the grey gone by the
##      rise;
##   3. «ЖИЗНИ ×N» loses one before his eyes (the old number a beat, a flash, the new
##      one), «−1 ЖИЗНЬ» rises over him;
##   4. then the scene as it was (its seconds of the game unchanged).
## Only a life lost: the last death (no life) is left as it was.
extends TestCase

const SOURCE := &"test_revive_moment80"
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LIVES_MARK := preload("res://ui/lives_mark.gd")
## The task's freeze and slow (seconds on the wall), pinned.
const MOMENT: Dictionary[StringName, float] = {
	&"revive/freeze_sec": 0.3, &"revive/slow_sec": 0.5, &"revive/slow_scale": 0.3,
	&"revive/fall_sec": 0.6, &"revive/shot_sec": 0.9, &"revive/rise_sec": 0.6,
	&"revive/shot_at": 0.5, &"revive/wave_at": 0.5,
}
const FREEZE_SEC := 0.3
const SLOW_SEC := 0.5
## The scene's seconds of the game (as test_revive80): the needle at 1.05, the wave 1.8.
const SCENE_SEC := 2.1
const WAVE_SEC := 1.8
const LINE := "−1 ЖИЗНЬ"

var _director: RunDirector
var _player: Player
var _hud: GameHud


func cleanup() -> void:
	super.cleanup()
	Engine.time_scale = 1.0
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"meta/perks", MetaPerks.TUNING[&"meta/perks"])
	Tuning.set_value(&"meta/enabled", MetaPerks.TUNING[&"meta/enabled"])


## A run with the real hero and director, the HUD and a camera; `lives` laid at the door.
func _run(lives: int) -> void:
	MetaStore.set_steps(&"second_wind", lives)
	for key: StringName in MOMENT:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, MOMENT[key])
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	_hud = GameHud.new()
	add_node(_hud)
	var arena := Arena.new()
	add_node(arena)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 12.0, 8.0)
	add_node(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(arena, _player, waves, scenes)
	_director.begin(8086)
	await physics_frames(3)


func _lethal() -> HitInfo:
	var hit := HitInfo.make(_player.health.hp + 50.0, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 0.0)
	hit.true_damage = true
	return hit


## Seconds on the wall (the world's slow does not stretch them).
func _wall(duration: float) -> void:
	await tree.create_timer(duration, true, false, true).timeout


func _chip() -> Label:
	return _hud.find_child("Lives", true, false) as Label


func _moment() -> Node:
	var look := _player.get_node_or_null(^"Look") as HeroLook
	if look == null or not look.has_model():
		return null
	return look.find_child("ReviveMoment", true, false)


## 1: the blow stops the world (the hit-stop's share) for `revive/freeze_sec`, then it
## comes back over `revive/slow_sec`; the tree never paused; the scene keeps its seconds.
func test_the_blow_stops_the_world_then_slows() -> bool:
	await _run(1)
	check_near(Engine.time_scale, 1.0, "the world at its pace before")
	_player.health.apply_hit(_lethal())
	check(_player.revive.is_playing(), "the scene starts")
	var stop := Tuning.f(&"feel/hit_stop_scale", FeelDirector.TUNING_DEFAULTS[&"feel/hit_stop_scale"])
	check(Engine.time_scale <= stop + 0.001, "80.6: the killing blow stops the world: %.3f" % Engine.time_scale)
	check(not tree.paused, "80.6: never the tree's pause")
	check(_player.revive.is_freezing(), "the freeze on")
	await _wall(FREEZE_SEC * 0.6)
	check(Engine.time_scale <= stop + 0.001, "80.6: still stopped at %.2f s on the wall: %.3f" % [FREEZE_SEC * 0.6, Engine.time_scale])
	check(_player.revive.elapsed() < 0.1, "the scene barely moved in the freeze: %.3f s" % _player.revive.elapsed())
	await _wall(FREEZE_SEC * 0.4 + SLOW_SEC * 0.3)
	check(Engine.time_scale > stop + 0.01 and Engine.time_scale < 0.95, "80.6: the slow after the freeze: %.3f" % Engine.time_scale)
	await _wall(SLOW_SEC * 0.7 + 0.15)
	check_near(Engine.time_scale, 1.0, "80.6: the world at its pace after %.1f s on the wall" % (FREEZE_SEC + SLOW_SEC))
	check(not _player.revive.is_freezing(), "the freeze over")
	check(_player.revive.is_playing(), "the scene goes on after the freeze")
	await seconds(SCENE_SEC + 0.1 - _player.revive.elapsed())
	check(not _player.revive.is_playing(), "the scene over at its %.1f s of the game" % SCENE_SEC)
	# The last death: no life, no freeze.
	await seconds(2.2)
	_player.health.apply_hit(_lethal())
	await physics_frames(1)
	check(_player.health.is_dead(), "with no life left a death")
	check(not _player.revive.is_freezing(), "80.6: the last death is left as it was (no freeze)")
	check_near(Engine.time_scale, 1.0, "the world's pace untouched by the last death")
	return true


## 3: «ЖИЗНИ ×2» holds a beat, flashes and drops to ×1; at the last life ×1 drops to ×0,
## then the chip goes.
func test_the_counter_loses_a_life_before_his_eyes() -> bool:
	await _run(2)
	var chip := _chip()
	check(chip != null and chip.visible and chip.text == "ЖИЗНИ ×2", "the HUD: ЖИЗНИ ×2: %s" % (chip.text if chip != null else "none"))
	if chip == null:
		return true
	var flash := chip.get_node_or_null(NodePath(LIVES_MARK.NODE_NAME))
	check(flash != null, "the chip's flash")
	if flash == null:
		return true
	_player.health.apply_hit(_lethal())
	check(chip.visible and chip.text == "ЖИЗНИ ×2", "80.6: the old count held a beat: %s" % chip.text)
	check(flash.call(&"flashing"), "80.6: the flash on")
	await _wall(LIVES_MARK.HOLD_SEC + LIVES_MARK.FLASH_IN * 0.5 + 0.05)
	check_eq(chip.text, "ЖИЗНИ ×1", "80.6: the number one less")
	check(chip.modulate.r > 1.2 or chip.scale.x > 1.1, "80.6: the chip flashes and swells: %s %s" % [chip.modulate, chip.scale])
	await _wall(LIVES_MARK.FLASH_OUT + 0.2)
	check(chip.visible and not flash.call(&"flashing"), "×1 stays, the flash over")
	check(chip.modulate.is_equal_approx(Color.WHITE) and chip.scale.is_equal_approx(Vector2.ONE), "the chip as it was: %s %s" % [chip.modulate, chip.scale])
	await seconds(SCENE_SEC + 2.3)
	_player.health.apply_hit(_lethal())
	check(not _player.health.is_dead(), "the second life")
	check(chip.visible and chip.text == "ЖИЗНИ ×1", "80.6: the last life: ×1 held a beat: %s" % chip.text)
	await _wall(LIVES_MARK.HOLD_SEC + 0.1)
	check(chip.visible and chip.text == "ЖИЗНИ ×0", "80.6: ×0 seen: %s" % chip.text)
	await _wall(LIVES_MARK.FLASH_IN + LIVES_MARK.FLASH_OUT + LIVES_MARK.ZERO_HOLD + LIVES_MARK.FADE_SEC + 0.2)
	check(not chip.visible, "80.6: then the chip goes")
	check_eq(_hud.get_lives_text(), "", "no lives text after")
	return true


## 2 and 3: «−1 ЖИЗНЬ» over him; the grey on in the freeze (his toon marking his
## pixels), gone by the wave on the rise and off at the scene's end.
func test_the_grey_and_the_line() -> bool:
	await _run(1)
	var moment := _moment()
	if moment == null:
		print("test_the_grey_and_the_line: no hero model in this run - his look not checked")
		return true
	var shown: Dictionary = moment.call(&"shown")
	check(not shown["pop"] and float(shown["grey"]) <= 0.0, "nothing before: %s" % shown)
	_player.health.apply_hit(_lethal())
	await _wall(0.2)
	shown = moment.call(&"shown")
	check(shown["pop"], "80.6: the line shown over him")
	check_eq(shown["pop_text"], LINE, "80.6: its words (strings.csv REVIVE_LIFE_LOST)")
	check(float(shown["grey"]) > 0.95, "80.6: the world grey in the freeze: %.2f" % float(shown["grey"]))
	check(shown["quad"], "80.6: the grey's quad shown")
	check(int(shown["marked"]) > 0, "80.6: his toon marks his pixels (he keeps his colour)")
	var pop := moment.find_child("LifeLost", true, false) as Label3D
	check(pop != null and pop.global_position.y > _player.global_position.y + 2.0, "80.6: over his head")
	check(pop != null and pop.modulate.r < 0.5 and pop.modulate.g > 0.6, "80.6: in his teal, no red: %s" % (pop.modulate if pop != null else Color()))
	await _wall(FREEZE_SEC + SLOW_SEC)
	await seconds(WAVE_SEC + 0.05 - _player.revive.elapsed())
	check(_player.revive.is_playing(), "the scene on at the wave")
	shown = moment.call(&"shown")
	check(float(shown["grey"]) <= 0.001, "80.6: the grey gone by the rise's wave: %.3f" % float(shown["grey"]))
	await seconds(SCENE_SEC + 0.1 - _player.revive.elapsed())
	await frames(2)
	shown = moment.call(&"shown")
	check(not shown["quad"] and int(shown["marked"]) == 0, "80.6: off at the scene's end: %s" % shown)
	check(not shown["pop"], "the line gone")
	return true
