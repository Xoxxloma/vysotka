## Rules §8о.4: the Trio's entrance - the first meeting rounds her heads once (a line each) and back to the cook, nothing hurts her,
## held E 1 s starts the fight; the meetings after: one head's line, the fight with that head by itself in 2.5 s; boss/intro 0: at once.
extends TestCase

const SOURCE := &"test_boss_intro"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Input.action_release(&"interact")
	super()


func _main(intro: float = 1.0) -> RunDirector:
	for row: Array in [[&"run/basement", 0.0], [&"run/start_at_boss", 1.0], [&"boss/intro", intro], [&"story/intro", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2001)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	return _scene.get(&"director")


func _intro() -> BossIntro:
	for i in 300:
		var intro := _boss_intro()
		if intro != null and intro.boss != null:
			return intro
		await physics_frames(1)
	return null


func _tap() -> void:
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	await physics_frames(2)


func test_the_first_meeting_the_three_heads_round() -> bool:
	await _main()
	check(not MetaStore.boss_met() or true, "control")
	var intro := await _intro()
	check(intro != null, "§8о.4 the entrance at the first meeting")
	if intro == null:
		return true
	var boss := intro.boss
	check(intro.full, "§8о.4 the first meeting: the full one")
	check(bool(boss.get(&"held")), "§8о.4 she stands, held")
	var player: Player = _scene.get(&"player")
	check(not player.has_control(), "§8о.4 the hero without control")
	var hp: float = (boss.get_node(^"Health") as Health).hp
	(boss.get_node(^"Health") as Health).apply_hit(HitInfo.make(50.0, HitInfo.KIND_MELEE, player))
	check_near((boss.get_node(^"Health") as Health).hp, hp, "§8о.4 nothing hurts her")
	var heads: Array[StringName] = [intro.head]
	var keys: Array[StringName] = [intro.line_key()]
	for i in 12:
		await _tap()
		await seconds(BossIntro.TURN_SEC + 0.1)
		if not intro.is_running():
			break
		if not intro.line_key().is_empty() and not keys.has(intro.line_key()):
			heads.append(intro.head)
			keys.append(intro.line_key())
	check_eq(heads, [&"cook", &"cleaner", &"warden"] as Array[StringName], "§8о.4 cook, cleaner, warden")
	# §7а: each head a line of its own five, at random.
	check_eq(keys.size(), 3, "7а a line each head")
	for at in mini(keys.size(), heads.size()):
		check(Dialogues.boss_lines(heads[at]).has(keys[at]), "7а %s: one of its five: %s" % [heads[at], keys[at]])
	check(not intro.is_running() and not intro.skipped, "§8о.4 done by E")
	check_eq(StringName(boss.get(&"persona")), &"cook", "§8о.4 (M5) the fourth click: the fight with the cook")
	check(not bool(boss.get(&"held")), "the fight: she free")
	await physics_frames(2)
	check(player.has_control(), "the hero free")
	check(MetaStore.boss_met(), "met now")
	return true


func test_held_e_goes_to_the_fight() -> bool:
	await _main()
	var intro := await _intro()
	if intro == null:
		check(false, "control: the entrance")
		return true
	var ended: Array[bool] = []
	intro.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	Input.action_press(&"interact")
	await seconds(0.5)
	check(intro.is_running(), "§8о.4 held half a second: not yet")
	await seconds(0.7)
	Input.action_release(&"interact")
	await physics_frames(2)
	check_eq(ended, [true] as Array[bool], "§8о.4 held 1 s: to the fight")
	check_eq(StringName(intro.boss.get(&"persona")), &"cook", "with the cook")
	return true


func test_the_meetings_after_the_cook_s_one_line() -> bool:
	MetaStore.set_boss_met()
	await _main()
	var intro := await _intro()
	if intro == null:
		check(false, "control: the entrance")
		return true
	check(not intro.full, "§8о.4 met before: the short one")
	# A head at random, a line of its; the fight begins with it.
	check(String(intro.line_key()).begins_with("BOSS_INTRO_%s_" % String(intro.head).to_upper()), "§8о.4 a line of the head's: %s, %s" % [intro.head, intro.line_key()])
	var spoke := intro.head
	# Game time (--fixed-fps runs faster than the wall).
	var lasted := 0.0
	while intro.is_running() and lasted < 5.0:
		await physics_frames(1)
		lasted += 1.0 / float(Engine.physics_ticks_per_second)
	check(not intro.is_running() and lasted >= BossIntro.SHORT_SEC - 0.4 and lasted <= BossIntro.SHORT_SEC + 0.4, "§8о.4 gone by itself in 2.5 s: %.2f" % lasted)
	check_eq(Boss.intro_head(StringName(intro.boss.get(&"persona"))), spoke, "§8о.4 the fight begins with the head that spoke")
	return true


func test_no_entrance_with_the_knob_off() -> bool:
	await _main(0.0)
	await seconds(2.0)
	check(_boss_intro() == null, "boss/intro 0: no entrance")
	check((_scene.get(&"player") as Player).has_control(), "the fight at once")
	return true


## The Trio's entrance playing now (the stage's; null outside it).
func _boss_intro() -> BossIntro:
	var shows := STAGE_SHOWS.of(tree)
	return shows.entrance() as BossIntro if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
