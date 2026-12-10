## Task 10 (rules §8в.1-2): the strong strike on the grab's button with
## `grab/enabled` 0. The windup 0.25 s the hero stands, broken off by a blow on
## him; the arc 110° at 2.4 m measured to the body; 20 and 16 m/s, the brute
## x0.5; uncharged x0.6 and 1.2 s of its own; the drum asked once at the blow
## (charged, a carrying module). «Разгон» on offer only with it; the hints and
## the boss's sign say what the button does. The numbers are the rules'.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"dash", &"punch", &"grab",
]
const SOURCE := &"test"


## Stands in for game-developer2's DrumController.strike_shot (the seam of 10.1-10.2).
class FakeDrum:
	extends Node
	var answer: Dictionary = {"charged": true, "carries": false, "outcome": &"shot", "module": &"wave"}
	var asked: int = 0

	func _ready() -> void:
		add_to_group(Strike.DRUM_GROUP)

	func strike_shot() -> Dictionary:
		asked += 1
		return answer


var _player: Player
var _strike: Strike
var _grab: Grab


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


## `grab_off`: `grab/enabled` 0; `loop`: the drum's loop (preset 7), the drum asked.
func _begin(grab_off: bool = true, loop: bool = true) -> void:
	Tuning.remove_modifiers(SOURCE)
	for action in ACTIONS:
		Input.action_release(action)
	if grab_off:
		Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	if loop:
		Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	_strike = _player.weapon_mount.get_node(^"Strike") as Strike
	_grab = _player.weapon_mount.get_node(^"Grab") as Grab


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	for action in ACTIONS:
		Input.action_release(action)


## An enemy that stands where it is put: it has nobody to fight.
func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _at_angle(degrees: float, distance: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


## Presses the grab's button for two ticks.
func _press_button() -> void:
	Input.action_press(&"grab")
	await physics_frames(2)
	Input.action_release(&"grab")


## Starts a strike and waits for its blow (the windup and a tick).
func _strike_now() -> void:
	check(_strike.try_strike(), "the strike starts")
	await seconds(_strike.windup() + 0.05)


func test_the_numbers_come_from_the_rules() -> bool:
	_begin(false, false)
	await physics_frames(2)
	var expected: Dictionary[StringName, float] = {
		&"strike/windup": 0.25, &"strike/range": 2.4, &"strike/arc_deg": 110.0, &"strike/damage": 20.0,
		&"strike/knockback": 16.0, &"strike/brute_knockback_scale": 0.5, &"strike/uncharged_scale": 0.6,
		&"strike/uncharged_cooldown": 1.2, &"grab/enabled": 0.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "§8в.1-2 default of `%s`" % key)
	# Rules §8д.21 (task 13): the loop is the code's default, the grab off; this
	# file runs pinned to the old presets (pinned()), where the grab is on.
	check(not Strike.is_on(), "§8в: the grab in the old presets (pinned)")
	Upgrades.register()
	check_near(Upgrades.tuned(&"upgrade/windup"), 2.0 / 3.0, "§8в.1 «Разгон»: a third off")
	_end()
	return true


## The grab's button: the grab with `grab/enabled` 1, the strike with 0; in the
## loop (preset 7) the strike whatever the knob (R-46).
func test_the_button_is_the_grabs_or_the_strikes() -> bool:
	_begin(false, false)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	await _press_button()
	check(_grab.is_holding() and not _strike.is_winding_up(), "grab/enabled 1: RMB grabs, no strike")
	_grab.drop(Grab.REASON_BROKEN)
	await physics_frames(2)
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	await seconds(0.5)
	await _press_button()
	check(not _grab.is_holding(), "grab/enabled 0: RMB grabs nobody")
	check(_strike.is_winding_up(), "§8в.1 RMB winds up the strong strike")
	check(not _grab.try_grab(), "the grab does nothing at all")
	await seconds(0.35)
	check(creep.health.hp < creep.health.max_hp, "and the blow lands")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	await seconds(1.3)
	check(Strike.is_on() and not _grab.is_on(), "R-46 the loop with grab/enabled 1: the strike")
	await _press_button()
	check(not _grab.is_holding() and _strike.is_winding_up(), "R-46 RMB strikes in the loop")
	await seconds(0.35)
	_end()
	return true


## R-46: outside the loop the strike is whole (20 and 16 m/s), the drum never
## asked, and 1.2 s before the next (nothing else holds it, fb3dfe3).
func test_outside_the_loop_the_strike_is_whole() -> bool:
	_begin(true, false)
	var drum := FakeDrum.new()
	drum.answer = {"charged": false, "carries": false, "outcome": &"empty", "module": &""}
	add_node(drum)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var pushes: Array[float] = []
	var heard := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			pushes.append(hit.knockback)
	Events.enemy_hit.connect(heard)
	await physics_frames(3)
	await _strike_now()
	Events.enemy_hit.disconnect(heard)
	check_eq(drum.asked, 0, "R-46 the drum not asked")
	check_near(creep.health.max_hp - creep.health.hp, 20.0, "R-46 whole: 20")
	check_eq(pushes.size(), 1, "one hit")
	if pushes.size() == 1:
		check_near(pushes[0], 16.0, "R-46 whole: 16 m/s")
	check_near(_strike.cooldown_left(), 1.2, "1.2 s before the next (fb3dfe3)", 0.06)
	_end()
	return true


## §8в.1: 0.25 s the hero stands, then every enemy in the arc 110° within 2.4 m
## of the body takes 20 and a push of 16 m/s (about 4 m).
func test_the_windup_then_the_blow_over_the_arc() -> bool:
	_begin()
	add_node(FakeDrum.new())
	# Apart by more than `enemy/separation_radius`: nobody shoves anybody.
	var front := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var edge := _enemy(CREEP_SCENE, _at_angle(50.0, 1.9))
	var reach := _enemy(CREEP_SCENE, _at_angle(-30.0, 2.75))
	var side := _enemy(CREEP_SCENE, _at_angle(-80.0, 1.5))
	var far := _enemy(CREEP_SCENE, _at_angle(30.0, 3.4))
	await physics_frames(3)
	var start := _player.global_position
	check(_strike.try_strike(), "the strike starts")
	Input.action_press(&"move_right")
	await seconds(0.2)
	check_eq(front.health.hp, front.health.max_hp, "§8в.1 nothing lands in the windup")
	check(Enemy.flat(_player.global_position).distance_to(Enemy.flat(start)) < 0.05, "§8в.1 the hero stands in the windup")
	Input.action_release(&"move_right")
	await seconds(0.1)
	check(not _strike.is_winding_up(), "the windup is over")
	check_near(front.health.max_hp - front.health.hp, 20.0, "§8в.1 the damage 20")
	check_near(edge.health.max_hp - edge.health.hp, 20.0, "50° off the aim: inside the arc of 110°")
	check_near(reach.health.max_hp - reach.health.hp, 20.0, "2.75 m to the centre: 2.4 m to the body")
	check_eq(side.health.hp, side.health.max_hp, "80° off: outside the arc")
	check_eq(far.health.hp, far.health.max_hp, "3.4 m: out of reach")
	await seconds(0.6)
	var flown := Enemy.flat(front.global_position).distance_to(Vector3(0.0, 0.0, -1.5))
	check(flown > 3.4 and flown < 4.8, "§8в.1 16 m/s: about 4 m at the friction 30 (%.2f m)" % flown)
	_end()
	return true


## §8в.13: the strong strike is a blow of the fists - «Карепин» (fists/damage_scale) on it too.
func test_the_fists_upgrades_on_the_strike() -> bool:
	_begin(true, false)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	Tuning.add_modifier(SOURCE, &"fists/damage_scale", Tuning.Op.ADD, 0.15)
	await _strike_now()
	check_near(creep.health.max_hp - creep.health.hp, 23.0, "20 x 1.15")
	_end()
	return true


## §8в.2: no drum - an uncharged strike: x0.6 (12 and 9.6 m/s) and 1.2 s before the next.
func test_an_uncharged_strike_is_weaker_and_waits() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var pushes: Array[float] = []
	var heard := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == creep:
			pushes.append(hit.knockback)
	Events.enemy_hit.connect(heard)
	await physics_frames(3)
	await _strike_now()
	Events.enemy_hit.disconnect(heard)
	check_near(creep.health.max_hp - creep.health.hp, 12.0, "§8в.2 uncharged: 20 x 0.6 = 12")
	check_eq(pushes.size(), 1, "one hit")
	if pushes.size() == 1:
		check_near(pushes[0], 9.6, "§8в.2 uncharged: 16 x 0.6 = 9.6 m/s")
	check_near(_strike.cooldown_left(), 1.2, "§8в.2 its own pause 1.2 s", 0.06)
	check(not _strike.try_strike(), "no strike in the pause")
	await seconds(1.2)
	check(_strike.try_strike(), "after 1.2 s the next")
	_end()
	return true


## §8в.2, 6: the drum is asked once, at the blow; charged - the whole blow, no
## pause of its own; a carrying module («Стриж») strikes instead.
func test_the_drum_is_asked_at_the_blow() -> bool:
	_begin()
	var drum := FakeDrum.new()
	add_node(drum)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	check(_strike.try_strike(), "the strike starts")
	await seconds(0.1)
	check_eq(drum.asked, 0, "not asked at the press")
	await seconds(0.2)
	check_eq(drum.asked, 1, "§8в.6 asked once, at the blow")
	check_near(creep.health.max_hp - creep.health.hp, 20.0, "charged: the whole 20")
	check_near(_strike.cooldown_left(), 0.0, "§8в.2 charged: no pause of its own")
	check(_strike.try_strike(), "the next one may start at once")
	drum.answer = {"charged": true, "carries": true, "outcome": &"shot", "module": &"lunge"}
	var hp := creep.health.hp
	var carried: Array[bool] = []
	_strike.struck.connect(func(_hits: int, _kills: int, _charged: bool, by_module: bool) -> void: carried.append(by_module))
	await seconds(0.3)
	check_eq(drum.asked, 2, "asked again")
	check_eq(carried, [true], "§8в.6 a module that carries the hero strikes instead")
	check_eq(creep.health.hp, hp, "the strike's own blow does not land")
	check(_strike.try_strike(), "and no pause of its own")
	await seconds(0.3)
	drum.answer = {"charged": false, "carries": false, "outcome": &"misfire", "module": &"kinetic"}
	hp = creep.health.hp
	creep.health.reset()
	creep.position = Vector3(0.0, 0.0, -1.5)
	creep.clear_knockback()
	await physics_frames(2)
	await _strike_now()
	check_near(creep.health.max_hp - creep.health.hp, 12.0, "§8в.8 a passive's misfire: the uncharged blow")
	check_near(_strike.cooldown_left(), 1.2, "and its pause", 0.06)
	_end()
	return true


## §8в.1 with §8яд.5б (task 25): a light blow on the hero (a creep's, no push)
## hurts him and the windup goes on - the blow lands; a knocking one (a push
## of strike/break_push) and a stun break it off - «СОРВАН» beside him; his
## dash cancels it and keeps the press - the blow right after the dash.
func test_only_a_knocking_blow_breaks_the_windup_off() -> bool:
	_begin()
	var drum := FakeDrum.new()
	add_node(drum)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	var broken: Array[int] = [0]
	_strike.broken_off.connect(func() -> void: broken[0] += 1)
	check(_strike.try_strike(), "the strike starts")
	await seconds(0.1)
	_player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, creep, Vector3.BACK, 0.0))
	await seconds(0.3)
	check_eq(broken[0], 0, "§8яд.5б a creep's light blow: the windup goes on")
	check(creep.health.hp < creep.health.max_hp, "§8яд the blow came out")
	check_eq(drum.asked, 1, "the drum asked at it")
	await seconds(1.4)
	creep.health.reset()
	check(_strike.try_strike(), "a knocking blow next")
	await seconds(0.1)
	_player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_AREA, creep, Vector3.BACK, 8.0))
	await seconds(0.3)
	check_eq(broken[0], 1, "§8яд.5б a push of 8 m/s breaks it off")
	check_eq(creep.health.hp, creep.health.max_hp, "no blow")
	check_near(_strike.cooldown_left(), 0.0, "no pause for a broken one")
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(Strike.BROKEN_TEXT)), "§8яд «СОРВАН» beside him")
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
	_end()
	return true


## §8яд (task 25): the uncharged strike's pause 1.2 s - a press earlier than the
## buffer (0.2 s) is refused with a dry click (Events.strike_refused), never
## silence; a press within the buffer comes out as soon as the pause is over.
func test_the_pause_a_dry_click_then_the_buffer() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	var refused: Array[StringName] = []
	var heard := func(reason: StringName) -> void: refused.append(reason)
	Events.strike_refused.connect(heard)
	check(_strike.try_strike(), "control: an uncharged strike")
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


## §8в.1: in the windup the fists do not punch.
func test_no_punch_in_the_windup() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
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


## §8в.1: the brute is pushed by the strike x0.5 (8 m/s), not x0.25.
func test_the_brute_is_pushed_by_half() -> bool:
	_begin()
	var drum := FakeDrum.new()
	add_node(drum)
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
		check_near(pushes[0], 8.0, "§8в.1 16 x 0.5 = 8 m/s (its own x0.25 would be 4)", 0.01)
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
	_begin(true, false)
	_player.global_position = Vector3(-6.0, 0.0, 0.0)
	_player.set_aim_override(Vector3.LEFT)
	var creep := _enemy(CREEP_SCENE, Vector3(-7.5, 0.0, 0.0))
	var took: Array[StringName] = []
	var on_took := func(_enemy: Node3D, what: StringName) -> void: took.append(what)
	Events.env_took.connect(on_took)
	await physics_frames(3)
	await _strike_now()
	await seconds(0.4)
	Events.env_took.disconnect(on_took)
	check_eq(took, [EnvTarget.KIND_PANEL] as Array[StringName], "§8в.3 knocked into the switchboard at 16 m/s: it takes the creep")
	check(not is_instance_valid(creep) or creep.health.is_dead(), "out, as a thrown one")
	_end()
	return true


## §8в.4: a creep of the concierge's shield the strike knocks into her breaks it.
func test_a_creep_struck_into_the_concierge_breaks_her_shield() -> bool:
	_begin(true, false)
	var boss := (load("res://enemies/boss.tscn") as PackedScene).instantiate() as Boss
	# Her shield is looked at only while she has the hero to face.
	boss.setup(_player, null)
	boss.position = Vector3(0.0, 0.0, -4.0)
	add_node(boss)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var other := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, -6.0))
	for tenant: Enemy in [creep, other]:
		tenant.set_meta(Boss.TENANT_META, true)
		tenant.set_meta(Boss.SHIELD_META, true)
	await physics_frames(3)
	# As at her check of documents: the concierge stands under her shield.
	boss.persona = Boss.CONCIERGE
	boss._switch_left = 1000.0
	boss._raise_shield()
	boss._enter(Boss.State.RECOVERY, 1000.0)
	var causes: Array[StringName] = []
	boss.shield_broken.connect(func(cause: StringName) -> void: causes.append(cause))
	await physics_frames(2)
	check(boss.shielded, "control: her shield stands, its wave alive")
	await _strike_now()
	await seconds(0.3)
	check_eq(causes, [&"thrown"] as Array[StringName], "§8в.4 her creep knocked into her: the shield breaks")
	for tenant: Enemy in [creep, other]:
		if is_instance_valid(tenant):
			tenant.queue_free()
	_end()
	return true


## §8в.1 «Разгон»: on offer only with the strike; a third off the windup.
func test_windup_upgrade_only_with_the_strike() -> bool:
	_begin(false, false)
	await physics_frames(2)
	check(not Upgrades.candidates({}).has(Upgrades.WINDUP), "the grab on: no «Разгон» (§8б.12)")
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	check(Upgrades.candidates({}).has(Upgrades.WINDUP), "R-46 the loop: «Разгон» on offer")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	check(Upgrades.candidates({}).has(Upgrades.WINDUP), "§8в.1 the strike on: «Разгон» on offer")
	check(Upgrades.candidates({Upgrades.WINDUP: 1}).has(Upgrades.WINDUP) and not Upgrades.candidates({Upgrades.WINDUP: 2}).has(Upgrades.WINDUP), "44.5 twice a run")
	check_eq(Upgrades.line(Upgrades.WINDUP), "восстановление после третьего удара серии −37%", "the catalog's line (44.5: its effect dev1's)")
	Upgrades.apply({Upgrades.WINDUP: 1})
	check_near(_strike.windup(), 0.25 * 2.0 / 3.0, "§8в.1 a third off 0.25 s")
	Upgrades.clear()
	check_near(_strike.windup(), 0.25, "cleared with the run")
	_end()
	return true


## §8в.1, 4; catalog: the hints and the boss's sign say what the button does;
## «Рекуператор» says the catalog's line of task 10.
func test_the_words_follow_the_button() -> bool:
	_begin(false, false)
	check(GameHud.controls_text(true, false).contains("ПКМ — захват / бросок"), "the grab: as it was")
	check(PauseOverlay.controls_text(true, false).contains("ПКМ — захват / бросок"), "the pause too")
	check_eq(TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN)), Strings.of(TierPlan.BOSS_SIGN), "the boss's sign as it was")
	Tuning.add_modifier(SOURCE, Guards.PRESET_KEY, Tuning.Op.SET, float(Guards.LOOP_PRESET))
	check(GameHud.controls_text(true, false).contains("ПКМ — сильный удар / выстрел"), "§8в.16г, §8д.20 the loop: «ПКМ — сильный удар / выстрел»")
	check(GameHud.controls_text(true, false, true).contains("RT — сильный удар / выстрел"), "a gamepad's too")
	check(PauseOverlay.controls_text(true, false).contains("ПКМ — сильный удар / выстрел"), "the pause")
	check(TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN)).contains("отбрось в неё крипа"), "R-46 the loop: the sign")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, Strike.GRAB_KEY, Tuning.Op.SET, 0.0)
	var hud := GameHud.controls_text(true, false)
	check(hud.contains("ПКМ — сильный удар") and not hud.contains("захват"), "§8в.1 the hint: %s" % hud)
	check(GameHud.controls_text(true, false, true).contains("RT — сильный удар"), "a gamepad's too")
	check(PauseOverlay.controls_text(true, false).contains("ПКМ — сильный удар"), "the pause")
	var sign := TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN))
	check(sign.contains("Вахтёрша: крипы и щит — отбрось в неё крипа") and not sign.contains("швырни"), "§8в.4 the sign: %s" % sign)
	check_eq(Upgrades.line(Upgrades.RECUPERATOR), "усиливает зарядку кулаками: ещё −0,3 с за взмах с попаданием", "catalog: «Рекуператор» of task 10")
	# §8в.6, 9 (game-developer2's): the loop has no F and no R.
	var loop_hint := GameHud.controls_text(true, false, false, true, true)
	# §8д.20 (task 13): Q turns the chamber on.
	check(loop_hint.contains("Q — провернуть камору  ·  E — подобрать") and not loop_hint.contains("F —") and not loop_hint.contains("R —"), "the loop's line: %s" % loop_hint)
	check(GameHud.controls_text(true, false, true, true, true).contains("LB — провернуть камору  ·  Y — подобрать"), "a gamepad's")
	_end()
	return true
