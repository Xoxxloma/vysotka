## The enemies' mix (rules §13.4): a dangerous windup heard over its blow, a step under it, none far from the hero; an
## enemy's id at once merges into one; short of voices the lowest priority gives way. Missing files stand
## in by the fist's (headless: the players keep their books).
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")

func cleanup() -> void:
	Tuning.set_value(&"audio/merge_sec", SfxPlayer.TUNING[&"audio/merge_sec"])
	super.cleanup()


func _files() -> SfxPlayer:
	var audio := AudioDirector.new()
	add_node(audio)
	return audio.files


## `ids` given the fist's hit as their files (they have none yet).
func _stand_in(files: SfxPlayer, ids: Array[StringName]) -> void:
	var streams: Dictionary = files.get(&"_streams")
	for id in ids:
		streams[id] = files.streams_of(&"fist_hit")


## By their classes' levels (audio/sfx_levels.gd: what each is brought to), no dip of their own.
func test_a_warning_no_quieter_than_its_blow_a_step_under_it() -> bool:
	var target: Dictionary = SfxPlayer.LEVEL_TABLE.TARGET
	var files := _files()
	var pairs := 0
	for id: StringName in SfxPlayer.ENEMY.WINDUP_OF:
		var blow: StringName = SfxPlayer.ENEMY.WINDUP_OF[id]
		check(not SfxPlayer.entry(blow).is_empty(), "control: %s's blow %s is a sound" % [id, blow])
		if target.has(id) and target.has(blow):
			pairs += 1
			var over := float(target[id]) + files.fight_db(id) - float(target[blow]) - files.fight_db(blow)
			if SfxPlayer.ENEMY.is_warning(id):
				# A boss's blow is one at a time and shakes the hall.
				var least := -3.0 if SfxPlayer.entry(blow)[5] == SfxPlayer.ENEMY.BOSSES else 0.0
				check(over >= least - 0.01, "§13.4 the warning %s %+.0f dB to its blow %s" % [id, over, blow])
			elif String(id).ends_with("_step"):
				check(over <= -6.0 + 0.01, "§13.4 the step %s %+.0f dB to %s" % [id, over, blow])
			else:
				check(over < 0.0, "§13.4 the common windup %s %+.0f dB to %s" % [id, over, blow])
	check(pairs >= 10, "control: the pairs with files (%d)" % pairs)
	check_near(SfxPlayer.ENEMY.WINDUP_DB, 0.0, "48.2 (the lead): no dip of their own", 0.0001)
	check(SfxPlayer.ENEMY.WINDUP_OF.has(&"creep_windup") and SfxPlayer.ENEMY.WINDUP_OF.has(&"brute_step"), "control: the creep's windup, the brute's step")
	return true


func test_an_enemy_s_id_at_once_merges_into_one() -> bool:
	var files := _files()
	await frames(1)
	_stand_in(files, [&"creep_hit"])
	check(files.play(&"creep_hit", Vector3(1.0, 0.0, 0.0)), "control: a creep's blow")
	check(not files.play(&"creep_hit", Vector3(2.0, 0.0, 0.0)), "§13.4 the same id at once: merged")
	await seconds(files.tune(&"audio/merge_sec") + 0.05)
	check(files.play(&"creep_hit", Vector3(2.0, 0.0, 0.0)), "after %.2f s: its own" % files.tune(&"audio/merge_sec"))
	# The 30 sounds with files keep §13.4's own limits (4 deaths of creeps at once).
	var deaths := 0
	for i in 6:
		if files.play(&"creep_death", Vector3(float(i), 0.0, 3.0)):
			deaths += 1
	check_eq(deaths, 4, "§13.4 the creeps' deaths: 4 at once, as before")
	return true


func test_no_windup_or_step_far_from_the_hero() -> bool:
	var hero := HeroStub.new()
	hero.add_to_group(Groups.PLAYER)
	add_node(hero)
	var files := _files()
	await frames(2)
	_stand_in(files, [&"bottle_wick", &"brute_step", &"bottle_throw"])
	var far := files.tune(&"audio/far_m")
	check_near(far, 12.0, "§13.4 12 m", 0.001)
	check(not files.play(&"bottle_wick", Vector3(far + 2.0, 0.0, 0.0)), "§13.4 a windup %.0f m off: not heard" % (far + 2.0))
	check(not files.play(&"brute_step", Vector3(0.0, 0.0, far + 1.0)), "nor a step")
	check(files.play(&"bottle_throw", Vector3(far + 2.0, 0.0, 0.0)), "its blow is")
	check(files.play(&"bottle_wick", Vector3(5.0, 0.0, 0.0)), "a windup near: heard")
	return true


func test_the_lowest_priority_gives_way() -> bool:
	var files := _files()
	await frames(1)
	Tuning.set_value(&"audio/merge_sec", 0.0)
	_stand_in(files, [&"creep_feint", &"bottle_wick", &"loader_hit"])
	check_eq([SfxPlayer.ENEMY.priority_of(&"creep_feint", &"blows"), SfxPlayer.ENEMY.priority_of(&"bottle_wick", &"blows"), SfxPlayer.ENEMY.priority_of(&"loader_hit", &"blows"), SfxPlayer.ENEMY.priority_of(&"cook_ladle", &"bosses")], [1, 4, 4, 5], "§13.4 small 1, a warning and a hit on the hero 4, a boss's 5")
	check(SfxPlayer.ENEMY.priority_of(&"creep_windup", &"blows") < SfxPlayer.ENEMY.priority_of(&"bottle_throw", &"blows"), "a common windup under a blow")
	var cap: int = SfxPlayer.GROUPS[&"blows"]
	for i in cap:
		check(files.play(&"creep_feint", Vector3(float(i), 0.0, 0.0)), "control: the blows' voices filled by the small (%d)" % i)
	check(files.play(&"bottle_wick", Vector3(1.0, 0.0, 1.0)), "§13.4 a windup takes a small one's voice")
	check_eq(files.playing(&"creep_feint"), cap - 1, "one small gave way")
	for i in cap:
		files.play(&"bottle_wick", Vector3(float(i), 0.0, 2.0))
	check_eq(files.playing(&"bottle_wick"), cap, "control: the windups hold them all")
	check(not files.play(&"creep_feint", Vector3(0.0, 0.0, 3.0)), "§13.4 a small one gives way itself: no voice for it")
	check(files.play(&"loader_hit", Vector3(0.0, 0.0, 4.0)), "a hit on the hero takes the oldest of its equals' voice")
	check_eq(files.playing(&"bottle_wick"), cap - 1, "one windup gave way")
	return true
