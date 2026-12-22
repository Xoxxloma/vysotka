## Task 78.2-78.3 (docs/tasks/78_difficulty_length.md, «Что решено»; the counterweight
## 67.5): the house grows with its stage (task 80.4: the wins' alone, test_lives_house80;
## set here by `meta/unlock_stage`, over both stages) - enemies' and bosses' health
## ×(1 + `stage/hp_step` 0.1 × stage), the waves `wave/count_scale` +
## `stage/count_step` × stage, the next wave sooner by `stage/overlap_step` × stage.
## Stage 0 - the game as it was. The run's first fighting room is the introduction
## (none of the growth), tier 1's next ones grow into it over `stage/ramp_rooms` 3;
## the stage adds no step at a tier's door. TestCase pins the steps 0: they are set here.
extends TestCase

const SOURCE := &"test_house_stage78"
const HOUSE_STAGE := preload("res://run/house_stage.gd")
const SEEDS := 30
## The task's numbers: the health step (the critic's 5, agreed by the author), the
## author's stage 2 and his wave cut 0.85.
const HP_STEP := 0.1
const AUTHOR_STAGE := 2
const CUT := 0.85
## Where the health keys' defaults live (read from there: a fallback of our own would
## become the key's default for every later test).
const BOSS_SCRIPTS: Array[String] = ["res://enemies/boss.gd", "res://enemies/brigade.gd", "res://enemies/chief.gd", "res://enemies/house_core.gd"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	HOUSE_STAGE.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The steps at their defaults (TestCase pins 0), the author's cut, stage `stage`.
func _on(stage: int) -> void:
	for key: StringName in HOUSE_STAGE.TUNING:
		_knob(key, HOUSE_STAGE.TUNING[key])
	_knob(&"wave/count_scale", CUT)
	_knob(&"meta/unlock_stage", float(stage))


func _director(run_seed: int, tier: int) -> RunDirector:
	var director := RunDirector.new()
	director.run = RunState.start(run_seed)
	director.run.level = tier
	director.run.tier = TierPlan.build(run_seed, tier)
	director.run.path = Tiers.FLATS
	return director


## Key `key`'s default as its script holds it.
func _default(key: StringName) -> float:
	var paths: Array[String] = []
	for def: RoleDef in Roles.all():
		if not def.boss:
			paths.append(def.script_path)
	paths.append_array(BOSS_SCRIPTS)
	for path in paths:
		var constants: Dictionary = (load(path) as GDScript).get_script_constant_map()
		for name: String in ["TUNING", "TUNING_OWN", "TUNING_N", "TUNING_C"]:
			var table: Variant = constants.get(name, {})
			if table is Dictionary and (table as Dictionary).has(key):
				return float(table[key])
	failures.append("no default of %s" % key)
	return 1.0


func _size(rows: Array) -> int:
	var out := 0
	for wave: Array in rows:
		out += wave.size()
	return out


## The planned enemies of every fighting room of tier `tier` for `run_seed`, by ordinal (from 1).
func _rooms(run_seed: int, tier: int) -> Array[int]:
	var out: Array[int] = []
	var director := _director(run_seed, tier)
	for room in range(1, director.run.tier.size() + 1):
		var type := director.run.tier.type_of(room)
		if not Tiers.FIGHTING.has(type):
			continue
		director.run.room = room
		var second: bool = director.run.tier.rooms[room - 1]["second_half"]
		out.append(_size(director.call(&"_tier_waves", type, second, director.run.rng(RunDirector.STREAM_TIER), {})))
	director.free()
	return out


func test_the_knobs() -> bool:
	HOUSE_STAGE.register()
	for key: StringName in HOUSE_STAGE.TUNING:
		check(Tuning.has_key(key), "`%s` registered" % key)
		check_near(Tuning.default_of(key), HOUSE_STAGE.TUNING[key], "%s: its default in F1 its system's" % key)
	check_near(HOUSE_STAGE.TUNING[&"stage/hp_step"], HP_STEP, "78.3 health +0.1 a stage")
	check(HOUSE_STAGE.TUNING[&"stage/count_step"] > 0.0, "78.2 the waves grow by the stage")
	check(CUT + HOUSE_STAGE.TUNING[&"stage/count_step"] * AUTHOR_STAGE >= 1.0, "78.2 the author's stage 2: the waves full at least (%.3f)" % (CUT + HOUSE_STAGE.TUNING[&"stage/count_step"] * AUTHOR_STAGE))
	return true


## Stage 0: nothing laid - health, the waves' scale, the next wave as they were.
func test_stage_zero_is_the_game_as_it_was() -> bool:
	_on(0)
	var hp := Tuning.f(&"creep/hp", _default(&"creep/hp"))
	var next := TierPlan.tuned(&"tier/wave_next_share")
	for ordinal in [0, 1, 2, 5]:
		HOUSE_STAGE.enter(1, ordinal)
		check_near(Tuning.f(&"creep/hp", _default(&"creep/hp")), hp, "stage 0 room %d: the creep's health" % ordinal)
		check_near(TierPlan.tuned(&"tier/wave_next_share"), next, "stage 0 room %d: the next wave" % ordinal)
		check_near(HOUSE_STAGE.count_scale(2, ordinal), CUT, "stage 0 room %d: the waves' cut" % ordinal)
	var plain: Array = []
	for run_seed in range(1, SEEDS + 1):
		plain.append(_rooms(run_seed, 1))
	_knob(&"stage/count_step", 0.0)
	_knob(&"stage/hp_step", 0.0)
	for run_seed in range(1, SEEDS + 1):
		check_eq(_rooms(run_seed, 1), plain[run_seed - 1], "seed %d: stage 0's rooms with the steps on as with them off" % run_seed)
	return true


## The coefficients by the stage: health ×(1 + 0.1 s) on the roles and the bosses,
## the waves' scale + step × s, the next wave sooner.
func test_the_coefficients_by_the_stage() -> bool:
	var keys: Array[StringName] = [&"creep/hp", &"shock/hp", &"dept/hp", &"brute/hp", &"loader/hp", &"nomen/hp", &"boss/hp", &"t2boss/hp", &"chief/hp", &"roof/core_hp"]
	var base := {}
	for key in keys:
		base[key] = Tuning.f(key, _default(key))
	var step: float = HOUSE_STAGE.TUNING[&"stage/count_step"]
	var overlap: float = HOUSE_STAGE.TUNING[&"stage/overlap_step"]
	for stage in [1, 2, 3, 4]:
		_on(stage)
		HOUSE_STAGE.enter(2, 3)
		for key in keys:
			check_near(Tuning.f(key, _default(key)) / float(base[key]), 1.0 + HP_STEP * stage, "stage %d: %s ×%.1f" % [stage, key, 1.0 + HP_STEP * stage])
		check(Tuning.has_modifiers(&"kadr/hp") and HOUSE_STAGE.hp_keys().has(&"kadr/hp"), "stage %d: the Kadrovik's health grows too" % stage)
		check_near(HOUSE_STAGE.count_scale(2, 3), CUT + step * stage, "stage %d: the waves' scale" % stage)
		var rules := TierPlan.wave_rules(Tiers.FIGHT, 3)
		check_near(float(rules[0]["next_share"]), 1.0 - (TierPlan.TUNING[&"tier/wave_next_share"] - overlap * stage), "stage %d: the next wave sooner" % stage)
		HOUSE_STAGE.clear()
		check_near(Tuning.f(&"creep/hp", _default(&"creep/hp")), float(base[&"creep/hp"]), "stage %d: cleared, the health back" % stage)
	return true


## The author's stage: tier 1's first fighting room is the introduction - as at
## stage 0, never 2-3 enemies; the next ones grow into the stage; past the ramp
## the rooms are larger by the stage's scale.
func test_the_first_room_lighter_than_the_next() -> bool:
	_on(0)
	var zero: Array = []
	for run_seed in range(1, SEEDS + 1):
		zero.append(_rooms(run_seed, 1))
	_on(AUTHOR_STAGE)
	var ramp := roundi(HOUSE_STAGE.TUNING[&"stage/ramp_rooms"])
	check_near(HOUSE_STAGE.share(1, 1), 0.0, "the first fighting room: none of the growth")
	for ordinal in range(2, ramp + 2):
		check(HOUSE_STAGE.share(1, ordinal) > HOUSE_STAGE.share(1, ordinal - 1), "room %d grows on room %d" % [ordinal, ordinal - 1])
	check_near(HOUSE_STAGE.share(1, ramp + 1), 1.0, "after the ramp all of it")
	var firsts := 0
	var late := [0, 0, 0]
	for run_seed in range(1, SEEDS + 1):
		var rooms := _rooms(run_seed, 1)
		var before: Array = zero[run_seed - 1]
		check_eq(rooms[0], before[0], "seed %d: the first room as at stage 0" % run_seed)
		check(rooms[0] >= 6, "seed %d: the first room not 2-3 enemies (%d)" % [run_seed, rooms[0]])
		firsts += rooms[0]
		for ordinal in range(ramp + 1, rooms.size()):
			late[0] += before[ordinal]
			late[1] += rooms[ordinal]
			late[2] += 1
	var wanted := (CUT + HOUSE_STAGE.TUNING[&"stage/count_step"] * AUTHOR_STAGE) / CUT
	var ratio := float(late[1]) / maxf(float(late[0]), 1.0)
	check(absf(ratio - wanted) < 0.08, "past the ramp the rooms ×%.3f (the stage's ×%.3f)" % [ratio, wanted])
	var first_mean := float(firsts) / SEEDS
	var late_mean := float(late[1]) / maxf(float(late[2]), 1.0)
	check(first_mean < late_mean, "the first room lighter than the later ones: %.1f against %.1f" % [first_mean, late_mean])
	return true


## No step at a tier's door: the stage's growth of tier 1's last fighting room is
## tier 2's first's and tier 3's first's (all of it), and tier 2's first room grows
## by the stage as much as tier 1's last - no more.
func test_no_jump_at_a_tier_s_door() -> bool:
	_on(AUTHOR_STAGE)
	for run_seed in range(1, 6):
		var plan := TierPlan.build(run_seed, 1)
		var total := plan.rooms.filter(func(room: Dictionary) -> bool: return Tiers.FIGHTING.has(room["type"])).size()
		check_near(HOUSE_STAGE.share(1, total), 1.0, "seed %d: tier 1's last fighting room all of the growth" % run_seed)
	for tier in [2, 3]:
		check_near(HOUSE_STAGE.share(tier, 1), 1.0, "tier %d's first fighting room: the same growth, no step" % tier)
		check_near(HOUSE_STAGE.count_scale(tier, 1), HOUSE_STAGE.count_scale(1, 9), "tier %d's first room's scale is tier 1's last's" % tier)
	var sums := {}
	for stage in [0, AUTHOR_STAGE]:
		_on(stage)
		var last := 0
		var first := 0
		for run_seed in range(1, SEEDS + 1):
			last += _rooms(run_seed, 1)[-1]
			first += _rooms(run_seed, 2)[0]
		sums[stage] = [last, first]
	var grew_last := float(sums[AUTHOR_STAGE][0]) / maxf(float(sums[0][0]), 1.0)
	var grew_first := float(sums[AUTHOR_STAGE][1]) / maxf(float(sums[0][1]), 1.0)
	check(grew_first <= grew_last + 0.08, "tier 2's first room grows ×%.3f, tier 1's last ×%.3f" % [grew_first, grew_last])
	check(sums[AUTHOR_STAGE][1] <= sums[AUTHOR_STAGE][0], "tier 2's first room no larger than tier 1's last at stage 2 (%d / %d)" % [sums[AUTHOR_STAGE][1], sums[AUTHOR_STAGE][0]])
	return true
