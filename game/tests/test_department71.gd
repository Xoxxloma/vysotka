## Task 71, S3 (rules §8ях.4; the author's `tasks/tier3.md`: «служащие ходят
## тройками и бьют одновременно: одна общая подготовка, удар с трёх сторон
## сразу»; the lead's 71: the shared windup 1.08 s, one attack token a squad).
## Three clerks in a room make one squad on one melee token; their windups begin
## in one frame and last 1.08 s, the blows land in one frame; a clerk struck in
## the windup does not strike, the others do; two dead - the third a creep; a
## pair strikes together.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const SOURCE := &"test_department71"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	DepartmentSquad.clear()
	super.cleanup()


func _hero() -> Player:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 100000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.control_enabled = false
	return player


## `count` clerks round the hero `radius` away, in this order.
func _clerks(count: int, radius: float, hero: Node3D) -> Array[Department]:
	var out: Array[Department] = []
	for i in count:
		var angle := 0.4 + PI * 0.5 * float(i) / float(maxi(count, 1))
		var clerk := DEPARTMENT_SCENE.instantiate() as Department
		clerk.setup(hero, null)
		clerk.position = Vector3(cos(angle), 0.0, sin(angle)) * radius
		add_node(clerk)
		out.append(clerk)
	return out


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


static func _in_windup(clerks: Array[Department]) -> int:
	var count := 0
	for clerk in clerks:
		if is_instance_valid(clerk) and clerk.state == Creep.State.WINDUP:
			count += 1
	return count


func test_the_numbers() -> bool:
	var numbers := {
		&"dept/windup": 1.08, &"dept/hp": 40.0, &"dept/damage": 10.0, &"dept/ring": 2.2,
		&"dept/gather": 2.5, &"dept/cooldown": 2.5,
	}
	for key: StringName in numbers:
		check_near(Department.TUNING_OWN[key], float(numbers[key]), "71 S3 %s" % key)
	var hero := _hero()
	var clerk := _clerks(1, 6.0, hero)[0]
	await physics_frames(1)
	check_near(clerk.health.max_hp, 40.0, "its health dept/hp")
	check_eq(clerk.squad_index(), 0, "the first of its squad")
	return true


func test_three_make_one_squad_on_one_token() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	await physics_frames(2)
	var squad := clerks[0].squad
	check(squad != null and clerks[1].squad == squad and clerks[2].squad == squad, "one squad of the three")
	check_eq([clerks[0].squad_index(), clerks[1].squad_index(), clerks[2].squad_index()], [0, 1, 2], "by the order they came")
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "they strike")
	check_eq(AttackTokens.taken(hero, AttackTokens.MELEE), 1, "one token for the three (the lead's 71)")
	check_eq(squad.strikes, 1, "one shared windup")
	return true


func test_six_make_two_squads() -> bool:
	var hero := _hero()
	var clerks := _clerks(6, 7.0, hero)
	await physics_frames(2)
	check(clerks[0].squad == clerks[2].squad and clerks[3].squad == clerks[5].squad, "threes")
	check(clerks[0].squad != clerks[3].squad, "two squads")
	return true


func test_the_windup_one_frame_1_08_s_the_blows_one_frame_30() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "control: a windup")
	check_eq(_in_windup(clerks), 3, "all three begin it in one frame")
	var hp := hero.health.hp
	var frames := 0
	while _in_windup(clerks) == 3 and frames < 200:
		await physics_frames(1)
		frames += 1
	check_eq(_in_windup(clerks), 0, "all three end it in one frame")
	check_near(float(frames) / 60.0, 1.08, "71: the windup 1.08 s (%d frames)" % frames, 1.5 / 60.0)
	await seconds(0.3)
	check_near(hp - hero.health.hp, 30.0, "three blows at once: 3 x 10", 0.01)
	return true


func test_one_cut_in_the_windup_does_not_strike_the_two_do() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	check(await _until(func() -> bool: return _in_windup(clerks) == 3, 5.0), "control: the windup")
	var hp := hero.health.hp
	clerks[1].hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, hero))
	await physics_frames(1)
	check(clerks[1].state != Creep.State.WINDUP and clerks[1].is_stunned(), "the one struck is cut")
	check_eq(_in_windup(clerks), 2, "the two go on")
	await seconds(1.4)
	check_near(hp - hero.health.hp, 20.0, "two blows: 2 x 10", 0.01)
	check_eq(clerks[1].squad_windups, 1, "control: it had begun with them")
	return true


func test_two_dead_the_third_a_creep() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	await physics_frames(2)
	clerks[0].health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check(clerks[2].in_squad(), "one dead: the two still a squad")
	clerks[1].health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	check(not clerks[2].in_squad(), "two dead: the third alone")
	check(await _until(func() -> bool: return clerks[2].state == Creep.State.WINDUP, 5.0), "it strikes")
	check(AttackTokens.holds(hero, AttackTokens.MELEE, clerks[2]), "on a token of its own, as a creep")
	check_near(clerks[2].windup_left(), 1.08, "its windup its own number", 0.05)
	return true


func test_a_pair_strikes_together() -> bool:
	var hero := _hero()
	var clerks := _clerks(2, 6.0, hero)
	await physics_frames(2)
	# The pair stays open (a wave's remainder): sealed once it gathers.
	check(clerks[0].in_squad() and clerks[0].squad == clerks[1].squad, "a pair is a squad")
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "they strike")
	check_eq(_in_windup(clerks), 2, "both in one frame")
	return true


func test_no_second_blow_before_the_cooldown() -> bool:
	var hero := _hero()
	var clerks := _clerks(3, 6.0, hero)
	check(await _until(func() -> bool: return _in_windup(clerks) > 0, 5.0), "control: a windup")
	var squad := clerks[0].squad
	check(await _until(func() -> bool: return not squad.is_striking(), 3.0), "the blow over")
	check_near(squad.cooldown_left(), 2.5, "dept/cooldown from the blow's end", 0.05)
	await seconds(2.0)
	check_eq(squad.strikes, 1, "none sooner")
	check(await _until(func() -> bool: return squad.strikes == 2, 4.0), "then the next")
	return true
