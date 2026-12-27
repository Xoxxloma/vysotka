## §8в.1-2, the strong strike on RMB: a 0.25 s windup standing, broken by a blow on him; a 110° arc at 2.4 m;
## the brute x0.5. In the loop (§8ящ) it is the solo blow - 30 and 17 m/s, 0.8 s after, never the drum's shot
## (test_strike_split65). The hints and the boss's sign say what the button does. Numbers the rules'.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch", &"grab",
]
const SOURCE := &"test"


var _player: Player
var _strike: Strike


## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
func pinned() -> Dictionary:
	return {&"upgrade/power": 1.0, &"meta/unlock_stage": 4.0}


## The hero aiming at -Z on the game's drum (the loop: the solo blow, §8ящ).
func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	for action in ACTIONS:
		Input.action_release(action)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	_strike = _player.weapon_mount.get_node(^"Strike") as Strike


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	for action in ACTIONS:
		Input.action_release(action)


## An enemy that stands where it is put: it has nobody to fight. `hp` over 0: its health
## (the solo blow's 30 would kill a creep of its own 30).
func _enemy(scene: PackedScene, at: Vector3, hp: float = 0.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	if hp > 0.0:
		enemy.health.max_hp = hp
		enemy.health.reset()
	return enemy


func _at_angle(degrees: float, distance: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


## Presses the grab's button for two ticks.
func _press_button() -> void:
	Input.action_press(&"grab")
	await physics_frames(2)
	Input.action_release(&"grab")


## Windups broken off by a blow on the hero so far (the record).
func _broken_by_blows() -> int:
	return _strike.broken_by[Strike.BREAK_HIT] if _strike.broken_by.has(Strike.BREAK_HIT) else 0


## Starts a strike and waits for its blow (the windup and a tick).
func _strike_now() -> void:
	check(_strike.try_strike(), "the strike starts")
	await seconds(_strike.windup() + 0.05)


func test_the_numbers_come_from_the_rules() -> bool:
	_begin()
	await physics_frames(2)
	# The numbers: qa_base.RULES (test_qa_numbers checks them in the running game).
	var expected: Array[StringName] = [&"strike/windup", &"strike/range", &"strike/arc_deg", &"strike/brute_knockback_scale"]
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
	_end()
	return true


## The grab's button is the strike's (§8в.1): RMB winds up the strong strike and its blow lands.
func test_the_button_is_the_strikes() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	await _press_button()
	check(_strike.is_winding_up(), "§8в.1 RMB winds up the strong strike")
	await seconds(0.35)
	check(creep.health.hp < creep.health.max_hp, "and the blow lands")
	_end()
	return true


## §8в.1, §8ящ: 0.25 s the hero stands, then every enemy in the arc 110° within 2.4 m
## of the body takes the solo blow's 30 and a push of 17 m/s (about 4.8 m).
func test_the_windup_then_the_blow_over_the_arc() -> bool:
	_begin()
	# Apart by more than `enemy/separation_radius`: nobody shoves anybody.
	var front := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	var edge := _enemy(CREEP_SCENE, _at_angle(50.0, 1.9), 1000.0)
	var reach := _enemy(CREEP_SCENE, _at_angle(-30.0, 2.75), 1000.0)
	var side := _enemy(CREEP_SCENE, _at_angle(-80.0, 1.5), 1000.0)
	var far := _enemy(CREEP_SCENE, _at_angle(30.0, 3.4), 1000.0)
	await physics_frames(3)
	var start := _player.global_position
	check(_strike.try_strike(), "the strike starts")
	Input.action_press(&"move_right")
	await seconds(0.2)
	check_eq(front.health.hp, front.health.max_hp, "§8в.1 nothing lands in the windup")
	check(Flat.of(_player.global_position).distance_to(Flat.of(start)) < 0.05, "§8в.1 the hero stands in the windup")
	Input.action_release(&"move_right")
	await seconds(0.1)
	check(not _strike.is_winding_up(), "the windup is over")
	check_near(front.health.max_hp - front.health.hp, 30.0, "§8ящ the solo blow's damage 30")
	check_near(edge.health.max_hp - edge.health.hp, 30.0, "50° off the aim: inside the arc of 110°")
	check_near(reach.health.max_hp - reach.health.hp, 30.0, "2.75 m to the centre: 2.4 m to the body")
	check_eq(side.health.hp, side.health.max_hp, "80° off: outside the arc")
	check_eq(far.health.hp, far.health.max_hp, "3.4 m: out of reach")
	await seconds(0.6)
	var flown := Flat.of(front.global_position).distance_to(Vector3(0.0, 0.0, -1.5))
	check(flown > 3.9 and flown < 5.4, "§8ящ 17 m/s: about 4.8 m at the friction 30 (%.2f m)" % flown)
	_end()
	return true


## §8в.13: the strong strike is a blow of the fists - «Карепин» (fists/damage_scale) on it too.
func test_the_fists_upgrades_on_the_strike() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	Tuning.add_modifier(SOURCE, &"fists/damage_scale", Tuning.Op.ADD, 0.15)
	await _strike_now()
	check_near(creep.health.max_hp - creep.health.hp, 34.5, "30 x 1.15")
	_end()
	return true


## §8в.1 with §8яд.5б: a light blow on the hero (a creep's, no push) hurts him and the windup goes on; a
## knocking one (a push of strike/break_push) and a stun break it off - «СОРВАН» beside him; his dash cancels
## it and keeps the press - the blow right after the dash.
func test_only_a_knocking_blow_breaks_the_windup_off() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	var broken: Array[int] = [0]
	_strike.broken_off.connect(func() -> void: broken[0] += 1)
	var told: Array[StringName] = []
	var tell := func(reason: StringName) -> void: told.append(reason)
	Events.strike_broken.connect(tell)
	check(_strike.try_strike(), "the strike starts")
	await seconds(0.1)
	_player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, creep, Vector3.BACK, 0.0))
	await seconds(0.3)
	check_eq(broken[0], 0, "§8яд.5б a creep's light blow: the windup goes on")
	check(creep.health.hp < creep.health.max_hp, "§8яд the blow came out")
	await seconds(1.4)
	creep.health.reset()
	check(_strike.try_strike(), "a knocking blow next")
	await seconds(0.1)
	_player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_AREA, creep, Vector3.BACK, 8.0))
	await seconds(0.3)
	check_eq(broken[0], 1, "§8яд.5б a push of 8 m/s breaks it off")
	check_eq(creep.health.hp, creep.health.max_hp, "no blow")
	check_near(_strike.cooldown_left(), 0.0, "no pause for a broken one")
	# «СОРВАН» beside him: the scene wires it (test_a_broken_strike_says_so_beside_him).
	check_eq(told, [Strike.BREAK_HIT] as Array[StringName], "§8яд the break told (Events.strike_broken): by a blow")
	await seconds(0.5)
	check(_strike.try_strike(), "a stun next")
	await physics_frames(2)
	_player.stun(0.2)
	await seconds(0.4)
	check_eq(broken[0], 2, "broken off by a stun")
	check_eq(int(_strike.broken_by.get(Strike.BREAK_HIT, 0)), 1, "the record: by a blow")
	check_eq(int(_strike.broken_by.get(Strike.BREAK_STUN, 0)), 1, "the record: by a stun")
	check(_strike.try_strike(), "a dash next")
	var blows := _strike.blows
	await physics_frames(2)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.6)
	check_eq(broken[0], 2, "§8яд his dash no break")
	check_eq(_strike.dash_cancels, 1, "it cancelled the windup")
	check_eq(_strike.blows, blows + 1, "§8яд the press kept: the blow right after the dash")
	Events.strike_broken.disconnect(tell)
	_end()
	return true


## §8яд: broken off by a knocking blow - «СОРВАН» beside him (the hero with the drum as a
## scene lays them, Stage.add_drum).
func test_a_broken_strike_says_so_beside_him() -> bool:
	_begin()
	var holder := Node.new()
	add_node(holder)
	Stage.add_drum(holder, _player)
	await physics_frames(3)
	check(_strike.try_strike(), "control: the windup begins")
	await seconds(0.1)
	_player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, null, Vector3.BACK, 8.0))
	await physics_frames(2)
	check(not _strike.is_winding_up(), "control: broken off")
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(&"STRIKE_BROKEN")), "§8яд «СОРВАН» beside him")
	_end()
	return true


## §8яу.20 («Инерция»: the card sets `strike/berserk` 1): from psychosis `strike/berserk_from`
## on no blow on the hero breaks the windup off - the blow lands; below it, or with no card,
## a knocking blow (8 m/s) does. The drum's psychosis as Stage.add_drum lays the drum.
func test_inertia_keeps_the_windup_from_its_psychosis() -> bool:
	_begin()
	var holder := Node.new()
	add_node(holder)
	var drum := Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	drum.setup(rng)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	var from := Tuning.f(&"strike/berserk_from", Strike.TUNING[&"strike/berserk_from"])
	# [the card's switch, psychosis, the windup broken off]
	var cases: Array = [[1.0, from, false], [1.0, from - 1.0, true], [0.0, from + 10.0, true]]
	for row: Array in cases:
		var card: float = row[0]
		var total: float = row[1]
		var breaks: bool = row[2]
		Tuning.add_modifier(SOURCE, &"strike/berserk", Tuning.Op.SET, card)
		drum.set_psychosis_total(total)
		check_near(drum.psychosis_total(), total, "control: psychosis %.0f" % total, 0.01)
		var broken := _broken_by_blows()
		var blows := _strike.blows
		check(_strike.try_strike(), "control: the windup begins")
		await seconds(0.1)
		_player.health.invulnerable = false
		_player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, creep, Vector3.BACK, 8.0))
		await seconds(0.3)
		var what := "§8яу.20 the card %s, psychosis %.0f" % ["on" if card > 0.5 else "off", total]
		check_eq(_broken_by_blows() - broken, 1 if breaks else 0, what + (": broken off" if breaks else ": kept"))
		check_eq(_strike.blows - blows, 0 if breaks else 1, what + (": no blow" if breaks else ": the blow lands"))
		Tuning.remove_modifiers(SOURCE)
		_player.health.reset()
		await seconds(Strike.TUNING[&"strike/solo_cooldown"] + 0.2)
	_end()
	return true


## §8яд, §8ящ: the strike's pause (the solo blow's `strike/solo_cooldown` in the loop) - a press earlier than the buffer
## (0.2 s) is refused with a dry click (Events.strike_refused), never silence; a press within the buffer
## comes out as soon as the pause is over.
func test_the_pause_a_dry_click_then_the_buffer() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	var refused: Array[StringName] = []
	var heard := func(reason: StringName) -> void: refused.append(reason)
	Events.strike_refused.connect(heard)
	check(_strike.try_strike(), "control: the loop's strike")
	await seconds(0.4)
	check(_strike.cooldown_left() > 0.5, "control: its pause: %.2f" % _strike.cooldown_left())
	_strike.press()
	await physics_frames(2)
	check_eq(refused.size(), 1, "§8яд a press early in the pause: the dry click")
	check_eq(_strike.refusals, 1, "the record counts it")
	check(not _strike.is_winding_up(), "nothing comes out of it")
	while _strike.cooldown_left() > 0.15:
		await physics_frames(1)
	var blows := _strike.blows
	_strike.press()
	await seconds(0.6)
	check_eq(refused.size(), 1, "§8яд within the buffer: no click")
	check_eq(_strike.blows, blows + 1, "§8яд the buffered press comes out as the pause ends")
	check_near(Strike.TUNING[&"strike/buffer"], 0.2, "§8яд the buffer 0.2 s", 0.0001)
	check(creep != null, "control")
	Events.strike_refused.disconnect(heard)
	_end()
	return true


## §8яд.5б: heavy blows with no push of theirs break it (the press); a shooter's rivet does not.
func test_the_heavy_tags_break_it_a_rivet_does_not() -> bool:
	check(Strike.breaks(HitInfo.make(40.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, MachinePress.TAG)), "§8яд.5б the press")
	check(Strike.breaks(HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, (load("res://enemies/boss_keys.gd") as GDScript).get_script_constant_map()["TAG"])), "the warden's keys")
	check(Strike.breaks(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.BACK, 6.0)), "a push of 6 m/s (the fused's sector)")
	check(not Strike.breaks(HitInfo.make(5.0, HitInfo.KIND_CONTACT, null, Vector3.BACK, 0.0, Rivet.TAG)), "§8яд.5б not a rivet")
	check(not Strike.breaks(HitInfo.make(8.0, HitInfo.KIND_MELEE, null, Vector3.BACK, 4.0)), "not a creep's (4 m/s)")
	check(not Strike.breaks(HitInfo.make(2.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Welder.BEAM_TAG)), "not the welder's beam")
	return true


## §2 п. 4а, §8ящ.8: RMB right after the third punch - the windup begins at once (its button pressed early in the
## pause of the series is not lost), the third punch lands all the same, then the strike; no dash in that pause.
func test_the_strike_comes_out_right_after_a_series() -> bool:
	_begin()
	# The enemy stays where it is put: the third punch's own push is not this rule's.
	Tuning.add_modifier(SOURCE, PlayerDamage.KNOCKBACK_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.0)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	var tags: Array[StringName] = []
	var heard := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			tags.append(hit.tag)
	Events.enemy_hit.connect(heard)
	await physics_frames(3)
	var fists := _player.fists
	for punch in Fists.SERIES:
		while not fists.is_ready_to_swing():
			await physics_frames(1)
		_player.fists.press()
		await physics_frames(1)
	check(fists.is_finisher(), "control: the third punch is out")
	var charges := _player.get_dash_charges()
	Input.action_press(&"grab")
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"grab")
	Input.action_release(&"dash")
	check(_strike.is_winding_up(), "§8ящ.8 RMB right after the third punch: the windup begins at once")
	await seconds(_strike.windup() + 0.05)
	Events.enemy_hit.disconnect(heard)
	check_eq(tags, [&"", &"", Fists.FINISHER_TAG, Strike.TAG] as Array[StringName], "the third punch lands and the strike after it")
	check_eq(_player.get_dash_charges(), charges, "§2 п. 4а no dash in the pause of the series")
	_end()
	return true


## §8в.1: in the windup the fists do not punch.
func test_no_punch_in_the_windup() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	await physics_frames(3)
	var fists := _player.weapon_mount.get_node(^"Fists") as Fists
	check(_strike.try_strike(), "the strike starts")
	await physics_frames(1)
	check(not fists.try_swing(), "§8в.1 no punch while it winds up")
	await seconds(0.3)
	check(fists.try_swing(), "after the blow the fists again")
	check(creep.health.hp < creep.health.max_hp, "control: the blow landed")
	_end()
	return true


## §8в.1: the brute is pushed by the strike x0.5 (8.5 m/s of the solo blow's 17), not x0.25.
func test_the_brute_is_pushed_by_half() -> bool:
	_begin()
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -1.8))
	await physics_frames(3)
	var pushes: Array[float] = []
	var heard := func(enemy: Node3D, _hit: HitInfo) -> void:
		if enemy == brute:
			pushes.append((enemy as Enemy).knockback_velocity().length())
	Events.enemy_hit.connect(heard)
	await _strike_now()
	Events.enemy_hit.disconnect(heard)
	check_eq(pushes.size(), 1, "the brute hit once")
	if pushes.size() == 1:
		check_near(pushes[0], 8.5, "§8в.1 17 x 0.5 = 8.5 m/s (its own x0.25 would be 4.25)", 0.01)
	_end()
	return true


## §8в.3: a creep the strike knocks into a switchboard sets it off, as a thrown one.
func test_a_creep_struck_into_a_hazard_sets_it_off() -> bool:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"strike_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(-6.0, 0.0)
	layout.panels = PackedVector2Array([Vector2(-10.0, 0.0)])
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	_begin()
	_player.global_position = Vector3(-6.0, 0.0, 0.0)
	_player.set_aim_override(Vector3.LEFT)
	var creep := _enemy(CREEP_SCENE, Vector3(-7.5, 0.0, 0.0), 1000.0)
	var took: Array[StringName] = []
	var on_took := func(_enemy: Node3D, what: StringName) -> void: took.append(what)
	Events.env_took.connect(on_took)
	await physics_frames(3)
	await _strike_now()
	await seconds(0.4)
	Events.env_took.disconnect(on_took)
	check_eq(took, [RoomLayout.HAZARD_PANEL] as Array[StringName], "§8в.3 knocked into the switchboard at 17 m/s: it takes the creep")
	check(not is_instance_valid(creep) or creep.health.is_dead(), "out, as a thrown one")
	_end()
	return true


## §8в.4: a creep of the concierge's shield the strike knocks into her breaks it.
func test_a_creep_struck_into_the_concierge_breaks_her_shield() -> bool:
	_begin()
	var boss := (load("res://enemies/boss.tscn") as PackedScene).instantiate() as Boss
	# Her shield is looked at only while she has the hero to face.
	boss.setup(_player, null)
	boss.position = Vector3(0.0, 0.0, -4.0)
	add_node(boss)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5), 1000.0)
	var other := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, -6.0), 1000.0)
	for tenant: Enemy in [creep, other]:
		tenant.set_meta(Boss.TENANT_META, true)
		tenant.set_meta(Boss.SHIELD_META, true)
	await physics_frames(3)
	# As at her check of documents: the concierge stands under her shield.
	boss.persona = Boss.CONCIERGE
	boss.turns.change_in(1000.0)
	boss.tenants.raise_shield()
	# No move of her own: she stands in her pause.
	boss.own_moves = false
	var causes: Array[StringName] = []
	boss.shield_broken.connect(func(cause: StringName) -> void: causes.append(cause))
	await physics_frames(2)
	check(boss.tenants.shielded, "control: her shield stands, its wave alive")
	await _strike_now()
	await seconds(0.3)
	check_eq(causes, [&"thrown"] as Array[StringName], "§8в.4 her creep knocked into her: the shield breaks")
	for tenant: Enemy in [creep, other]:
		if is_instance_valid(tenant):
			tenant.queue_free()
	_end()
	return true


## §8яс: «Разгон» no longer touches the strike's windup and is on offer.
func test_windup_upgrade_leaves_the_strike() -> bool:
	_begin()
	await physics_frames(2)
	check(Upgrades.candidates({}).has(&"windup"), "44.5 «Разгон» on offer")
	check(Upgrades.candidates({&"windup": 2}).has(&"windup") and not Upgrades.candidates({&"windup": 3}).has(&"windup"), "task 67: up to level 3")
	check_eq(Upgrades.line(&"windup"), "Пауза после третьего удара серии короче на 37%.", "the catalog's line (at power 1, the file's pin)")
	Upgrades.apply({&"windup": 2})
	check_near(_strike.windup(), 0.25, "44.5 the windup its own 0.25 s")
	Upgrades.clear()
	_end()
	return true


## §8в.1, 4; catalog: the hints and the boss's sign say what the button does; «Рекуператор» says the
## catalog's line.
func test_the_words_follow_the_button() -> bool:
	_begin()
	var loop_words := GameHud.controls_text(true).get_slice("\n", 0)
	check(loop_words.contains("ПКМ — сильный удар") and not loop_words.contains("выстрел"), "§8ящ the loop: «ПКМ — сильный удар», no shot on it: %s" % loop_words)
	check(GameHud.controls_text(true, true).contains("RT — сильный удар"), "a gamepad's too")
	check(PauseOverlay.controls_text(true).contains("ПКМ — сильный удар") and not PauseOverlay.controls_text(true).contains("ПКМ — сильный удар / выстрел"), "the pause")
	check(Strings.of(TierPlan.BOSS_SIGN).contains("отбрось в неё крипа"), "R-46 the loop: the sign")
	check_eq(Upgrades.line(&"recuperator"), "Каждый попавший взмах кулака снимает с перезарядки барабана ещё 0,2 с.", "catalog: «Рекуператор» ур. 1 (task 67; power 1)")
	# §8в.9: the loop has no R; §8ящ: F fires the chamber under the hammer, Q a random one.
	var loop_hint := GameHud.controls_text(true)
	check(loop_hint.contains("F — выстрел  ·  E — подобрать") and not loop_hint.contains("R —") and not loop_hint.contains("Q —"), "the loop's line: %s" % loop_hint)
	check(GameHud.controls_text(true, true).contains("RB — выстрел  ·  Y — подобрать"), "a gamepad's")
	_end()
	return true
