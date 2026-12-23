## Rules §8яу.41, §8р.2: the house's «нестабильный» and «критический» reactions come with the ladder's
## «Двоение» and «Подмена», «Порог» moving them with the steps; `psychosis/ladder` 0 - two plain levels.
## §8яу.36: «Порог»'s line names the ladder's steps as the catalog row does.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const SOURCE := &"test_house_voice58"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _arena: Arena


## The two plain levels with no ladder (psychosis/ladder 0); a test that needs the ladder sets 1, the pin gives the base back.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])


func _voice() -> HouseVoice:
	Tuning.set_value(&"led/reactions", 1.0)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var player := HeroStub.new()
	add_node(player)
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
	_director.setup(_arena, player, waves, scenes)
	_director.begin(5858)
	var board := LedBoard.new()
	board.breakthroughs = 0
	_arena.add_child(board)
	var voice := _director.house_voice()
	if voice != null:
		voice.said.clear()
	return voice


## Psychosis to `total`: the kinds said in the run so far.
func _at(voice: HouseVoice, total: float) -> Array[StringName]:
	Events.psychosis_changed.emit(total, 0.0, total)
	return voice.said


func test_critical_with_the_ladder_at_60() -> bool:
	Tuning.set_value(&"psychosis/ladder", 1.0)
	var voice := _voice()
	await physics_frames(3)
	check(voice != null, "control: the director's voice")
	if voice == null:
		return true
	check(_at(voice, 39.0).is_empty(), "§8яу.41 39: not unstable yet")
	check_eq(_at(voice, 40.0), [HouseVoice.UNSTABLE] as Array[StringName], "§8яу.41 at 40 («Двоение»): unstable")
	check_eq(_at(voice, 59.0), [HouseVoice.UNSTABLE] as Array[StringName], "§8яу.41 59: not critical yet")
	check_eq(_at(voice, 60.0), [HouseVoice.UNSTABLE, HouseVoice.CRITICAL] as Array[StringName], "§8яу.41 at 60 («Подмена»): critical")
	_at(voice, 30.0)
	check_eq(_at(voice, 75.0).count(HouseVoice.CRITICAL), 1, "§8р.2 the first time in the run only")
	return true


func test_the_threshold_perk_moves_critical() -> bool:
	Tuning.set_value(&"psychosis/ladder", 1.0)
	MetaStore.set_steps(&"threshold", 1)
	var voice := _voice()
	await physics_frames(3)
	var shift := MetaPerks.threshold_shift()
	check(shift > 0.0, "control: «Порог» bought moves the thresholds (%.0f)" % shift)
	if voice == null:
		check(false, "control: the director's voice")
		return true
	check(_at(voice, 40.0 + shift - 1.0).is_empty(), "«Порог»: under «Двоение» moved (%.0f) not unstable" % (40.0 + shift))
	check_eq(_at(voice, 40.0 + shift), [HouseVoice.UNSTABLE] as Array[StringName], "«Порог»: at «Двоение» moved, unstable")
	check(not _at(voice, 60.0 + shift - 1.0).has(HouseVoice.CRITICAL), "«Порог»: under «Подмена» moved (%.0f) not critical" % (60.0 + shift))
	check(_at(voice, 60.0 + shift).has(HouseVoice.CRITICAL), "«Порог»: at «Подмена» moved, critical")
	return true


func test_no_ladder_critical_over_70() -> bool:
	check_eq(Tuning.f(&"psychosis/ladder", 1.0), 0.0, "control: pinned() keeps the ladder 0")
	var voice := _voice()
	await physics_frames(3)
	if voice == null:
		check(false, "control: the director's voice")
		return true
	check(_at(voice, 40.0).is_empty(), "`psychosis/ladder` 0: 40 is not over 40")
	check_eq(_at(voice, 41.0), [HouseVoice.UNSTABLE] as Array[StringName], "over 40: unstable, as before task 58")
	check(not _at(voice, 65.0).has(HouseVoice.CRITICAL), "`psychosis/ladder` 0: 65 not critical")
	check(not _at(voice, 70.0).has(HouseVoice.CRITICAL), "and 70 is not over 70")
	check(_at(voice, 71.0).has(HouseVoice.CRITICAL), "over 70: critical, as before task 58")
	return true


func test_the_threshold_line_says_the_ladder_s_steps() -> bool:
	Tuning.set_value(&"psychosis/ladder", 1.0)
	var first := MetaPerks.line(&"threshold", 1)
	var second := MetaPerks.line(&"threshold", 2)
	check_eq(first, "пороги психоза +5: ступени с 25, 45, 65 и 85", "§8яу.36 «Порог» 1: all four steps +5 (docs/catalog.md's row)")
	check_eq(second, "пороги психоза +5: ступени с 30, 50, 70 и 90", "«Порог» 2: +10")
	Tuning.set_value(&"psychosis/ladder", 0.0)
	check_eq(MetaPerks.line(&"threshold", 1), "пороги психоза +5: фантомы и глюки с 45 и 75", "`psychosis/ladder` 0: the old two levels")
	return true
