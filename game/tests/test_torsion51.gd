## Rules §8яс.11а (task 51, point 9; the author: «еще довесок и конденсатор имеют
## очень схожие механики ты не находишь?»; the lead's decision over the critic's
## patch: «Молот»'s ring is counted from the blow without the gain): «Торсион» in
## «Довесок»'s place - «чем дольше без сильного удара, тем он тяжелее: за 4 с — до
## +100% урона».
##   The count: the time since his last strong strike that came out (§8ящ, task 65:
##     in the loop the solo blow, 30, charged drum or not; its pause 1 s); the blow's damage in the arc grows evenly from 0 to
##     `strike/torsion` in `strike/torsion_sec` 4 s and stands; the blow spends it
##     whole; whole as he comes into a room.
##   None spent by: F's shot (a throw, «Синтез»; «Стриж»), Q's shot, a windup
##     broken off or cancelled by his dash.
##   «Молот»'s ring: its share of the blow without the gain. The push as ever.
##   The power and the levels (task 67, the critic's table): +60 % at level 1 (the
##     power 1.5), +100 % at 2, +120 % at 3 over 3 s (the rarity gone).
##   The sign: a blow with half the gain and over - its arc held twice as long, a
##     crit's hit-stop when it lands; the hero's teal.
##   The record: the room's strike.torsion_blows and strike.torsion_sum.
##   «Довесок» is gone with its knobs: no second uncharged strike in the pause.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_torsion51"
const AHEAD := Vector3(0.0, 0.0, -1.0)
## The rule's numbers: the loop's strong strike, the solo blow (§8ящ.3, `strike/solo_damage`),
## the gain's seconds, the gain in the game (the power 1.5), the blow's pause (`strike/solo_cooldown`).
const SOLO := 30.0
const SEC := 4.0
const GAIN := 0.6
const PAUSE := 1.0
## The strike's windup (0.25 s) and a little more.
const WINDUP_PASSED := 0.4
## The arc's seconds (§8г.15) and a tick's slack of a measured wait, in damage of a blow of 30.
const ARC_SEC := 0.12
const SLACK := 0.75
const ROOM := {"fight": true, "type": Tiers.FIGHT}
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")


## What the run director is to the log (the record's test).
class DirectorStub:
	extends Node

	signal room_started(info: Dictionary)
	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)
	signal state_changed(state: int)

	var run: RunState
	var info: Dictionary = {}

	func enter() -> void:
		run = RunState.start(51)
		run.level = 1
		run.room = 1
		info = {"level": 1, "room": 1, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight", "choice": false, "layout": &"open", "waves": 2}
		room_started.emit(info.duplicate())

	func room_info() -> Dictionary:
		return info.duplicate()

	func elites_ahead() -> int:
		return 0


var _player: Player
var _controller: DrumController
var _strike: Strike
var _creep: Enemy
## The strong strike's own hits (its arc's, Strike.TAG) and the fists' other ones («Молот»'s ring).
var _arc_hits: Array[float] = []
var _ring_hits: Array[float] = []
var _fired: Array[Dictionary] = []
var _stops: Array[float] = []


func cleanup() -> void:
	for action: StringName in [&"punch", &"dash", &"grab"]:
		Input.action_release(action)
	for pair: Array in [[Events.drum_fired, _on_fired], [Events.enemy_hit, _on_hit], [Events.hit_stop_requested, _on_stop]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super()


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _on_hit(_enemy_hit: Node3D, hit: HitInfo) -> void:
	if hit.tag == Strike.TAG:
		_arc_hits.append(hit.amount)
	elif hit.kind == HitInfo.KIND_MELEE and hit.tag == &"":
		_ring_hits.append(hit.amount)


func _on_stop(sec: float) -> void:
	_stops.append(sec)


## The hero at the origin aiming AHEAD in the loop, its drum charged: «Импульс Гарина»
## in chamber 0, `id` in chamber 1; a creep that stands 1.5 m ahead. `windup`: the
## strike's (0: the blow at the press - the waits of a test are the rule's seconds);
## `push`: the hero's push on the enemies (0: the creep stays where it is put).
func _stage(id: StringName = &"heartburst", windup: float = 0.0, push: float = 0.0) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	for pin: Array in [[&"run/rewards", 1.0], [&"player/hurt_invuln", 0.0], [CardMarks.STEP_KEY, 2.0],
			[Upgrades.POWER, 1.5], [PlayerDamage.KNOCKBACK_KEY, push], [&"strike/windup", windup], [&"drum/cooldown", 1.0]]:
		Tuning.add_modifier(SOURCE, pin[0], Tuning.Op.SET, pin[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, id)
	_strike = _player.find_child("Strike", true, false) as Strike
	_creep = _enemy(AHEAD * 1.5)
	_arc_hits.clear()
	_ring_hits.clear()
	_fired.clear()
	_stops.clear()
	Events.drum_fired.connect(_on_fired)
	Events.enemy_hit.connect(_on_hit)
	Events.hit_stop_requested.connect(_on_stop)
	await physics_frames(3)


func _enemy(at: Vector3, hp: float = 100000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## The creep back in the strike's arc after a push or a shot moved it (the space
## knows its place a tick later).
func _put_back() -> void:
	_creep.global_position = AHEAD * 1.5
	_creep.velocity = Vector3.ZERO
	await physics_frames(2)


## A strong strike now (the windup 0: the blow at the press); `charged`: with the
## drum's chamber 0 or with none. Its arc's hit on the creep, -1 with none.
func _blow(charged: bool, label: String) -> float:
	_controller.combat_active = charged
	_controller.drum.hammer = 0
	_arc_hits.clear()
	_ring_hits.clear()
	check_eq(_controller.can_act(), charged, "%s: control - the drum %s" % [label, "charged" if charged else "not charged"])
	check(_strike.try_strike(), "%s: the strike comes out" % label)
	return _arc_hits[0] if not _arc_hits.is_empty() else -1.0


func _modules_fired() -> Array[StringName]:
	var out: Array[StringName] = []
	for result in _fired:
		if result.get("outcome", &"") == Drum.OUT_MODULE:
			out.append(StringName(result.get("module", &"")))
	return out


func test_the_card_and_its_knobs() -> bool:
	await _stage()
	check(StyleCards.has(&"torsion") and not StyleCards.has(&"second_swing"), "§8яс.11а «Торсион» in «Довесок»'s place")
	check_eq([StyleCards.title(&"torsion"), StyleCards.style_of(&"torsion")], ["Торсион", Styles.HEAVY], "the heavyweight's")
	check(Upgrades.LEVELS.has_levels(&"torsion"), "task 67: it has levels")
	# F1 lists the cards' knobs as the run director registers them at its start (Upgrades.register);
	# this file's process may have had no director before it.
	Upgrades.register()
	check_near(Tuning.default_of(&"upgrade/torsion"), 0.4, "task 67: `upgrade/torsion` 0,4 (+60 % in the game)")
	check_near(Tuning.default_of(&"upgrade/torsion_sec"), SEC, "`upgrade/torsion_sec` 4")
	check_near(Tuning.default_of(&"strike/torsion"), 0.0, "`strike/torsion` 0: off without the card")
	check_near(Tuning.default_of(&"strike/torsion_sec"), SEC, "`strike/torsion_sec` 4")
	for key: StringName in [&"strike/torsion", &"strike/torsion_sec", &"upgrade/torsion", &"upgrade/torsion_sec"]:
		check(Tuning.keys().has(key), "`%s` listed in F1" % key)
	for key: StringName in [&"strike/uncharged_charges", &"upgrade/second_swing"]:
		check(not Tuning.keys().has(key), "«Довесок»'s `%s` gone" % key)
	Upgrades.apply({&"torsion": 1})
	check_near(Tuning.f(&"strike/torsion", 0.0), GAIN, "taken at the power 1.5: +60 %", 0.001)
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), SEC, "over 4 s")
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, 1.0)
	Upgrades.apply({&"torsion": 1})
	check_near(Tuning.f(&"strike/torsion", 0.0), 0.4, "at the power 1: +40 %", 0.001)
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), SEC, "the seconds not the power's")
	return true


func test_the_uncharged_blow_grows_with_the_time() -> bool:
	await _stage()
	check_near(_blow(false, "no card"), SOLO, "control: the uncharged blow without the card - 30", 0.01)
	Upgrades.apply({&"torsion": 1})
	await seconds(SEC * 0.5)
	check_near(_blow(false, "2 s"), SOLO * (1.0 + GAIN * 0.5), "§8яс.11а 2 s after his last strong strike: half the gain (45)", SLACK)
	await seconds(SEC)
	check_near(_blow(false, "4 s"), SOLO * (1.0 + GAIN), "4 s after: the gain whole (60)", 0.01)
	await seconds(SEC + 1.5)
	check_near(_blow(false, "5.5 s"), SOLO * (1.0 + GAIN), "later: it stands (60)", 0.01)
	check(not _strike.try_strike(), "«Довесок» gone: no second uncharged strike in the pause")
	await seconds(PAUSE + 0.05)
	check_near(_blow(false, "the pause"), SOLO * (1.0 + GAIN * (PAUSE + 0.05) / SEC), "as soon as the pause lets him: 1.05 s of the gain (37.5)", SLACK)
	# The pause pinned 0 (the running one let out first): a blow right after a blow.
	Tuning.add_modifier(SOURCE, &"strike/solo_cooldown", Tuning.Op.SET, 0.0)
	await seconds(PAUSE + 0.05)
	_blow(false, "one more")
	check_near(_blow(false, "at once"), SOLO, "a blow right after a blow: as without the card (30)", 0.01)
	return true


## §8ящ: the drum charged or not, the loop's strike is the same blow - no shot with it.
func test_the_charged_drum_changes_nothing() -> bool:
	await _stage()
	check_near(_blow(true, "no card"), SOLO, "§8ящ.3 the drum charged: the blow 30 as ever", 0.01)
	check(_modules_fired().is_empty(), "§8ящ.1 no chamber fired with it")
	Upgrades.apply({&"torsion": 1})
	await seconds(SEC + 0.2)
	check_near(_blow(true, "4 s"), SOLO * (1.0 + GAIN), "4 s after: whole (60)", 0.01)
	check(_modules_fired().is_empty(), "control: still no shot")
	return true


func test_a_throw_and_q_spend_none() -> bool:
	await _stage(&"heartburst")
	Upgrades.apply({&"torsion": 1})
	_blow(false, "the first")
	check_near(_strike.torsion_share(), 0.0, "control: the blow spent the gain", 0.01)
	await seconds(1.0)
	# The throw («Синтез» under the hammer): F throws it at the cursor (§8ящ.2) - no fist.
	_controller.combat_active = true
	_controller.drum.hammer = 1
	_fired.clear()
	check(_controller.fire(), "control: F")
	await physics_frames(2)
	check_eq(_modules_fired(), [&"heartburst"] as Array[StringName], "control: «Синтез» thrown")
	check_eq(_strike.blows, 1, "control: no blow of the fist")
	check(_strike.torsion_share() >= 0.25, "§8яс.11а a throw spends none (%.2f)" % _strike.torsion_share())
	# Q's shot, the drum charged again (its recharge pinned 1 s).
	await seconds(1.1)
	_fired.clear()
	check(_controller.dry_click(), "control: Q fired")
	check(_fired.size() == 1 and StringName(_fired[0].get("via", &"")) == DrumController.VIA_Q, "control: Q's shot")
	check(_strike.blows == 1 and _strike.torsion_share() >= 0.5, "Q's shot spends none (%.2f)" % _strike.torsion_share())
	# Q holds the hero `drum/skip_lock`; then the blow.
	await seconds(Tuning.f(&"drum/skip_lock", 0.0) + 0.1)
	await _put_back()
	check(_blow(false, "after them") >= SOLO * (1.0 + GAIN * 0.5), "the next blow carries all the time since the last blow")
	return true


func test_a_windup_broken_or_cancelled_and_a_carry_spend_none() -> bool:
	await _stage(&"lunge", Strike.TUNING[&"strike/windup"])
	Upgrades.apply({&"torsion": 1})
	_blow(false, "the first")
	await seconds(WINDUP_PASSED + PAUSE)
	check_eq(_strike.blows, 1, "control: the first blow out")
	var before := _strike.torsion_share()
	check(before > 0.25 and before < 0.5, "control: a part of the gain back (%.2f)" % before)
	check(_strike.try_strike(), "a windup")
	_player.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 8.0))
	check(not _strike.is_winding_up() and _strike.blows == 1, "control: broken off, no blow")
	check(_strike.torsion_share() >= before, "§8яс.11а a windup broken off spends none")
	await physics_frames(2)
	check(_strike.try_strike(), "a windup again")
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	check_eq(_strike.dash_cancels, 1, "control: his dash cancelled it")
	check(_strike.blows == 1 and _strike.torsion_share() >= before, "cancelled by his dash: none spent")
	# The press kept by the dash comes out after it - a blow, which spends it; then F's «Стриж» carries him.
	await seconds(1.0 + PAUSE)
	var blows := _strike.blows
	before = _strike.torsion_share()
	check(blows == 2 and before > 0.2 and before < 1.0, "control: the kept press's blow spent it (%d blows, %.2f)" % [blows, before])
	_player.global_position = Vector3.ZERO
	_controller.combat_active = true
	_controller.drum.hammer = 1
	_fired.clear()
	check(_controller.fire(), "F with «Стриж» under the hammer (§8ящ.2)")
	await seconds(WINDUP_PASSED)
	check_eq(_modules_fired(), [&"lunge"] as Array[StringName], "control: «Стриж» carried him")
	check_eq(_strike.blows, blows, "control: no strong strike with it")
	check(_strike.torsion_share() >= before, "F's carry (no blow of the fist) spends none")
	return true


func test_hammer_s_ring_of_the_blow_without_the_gain() -> bool:
	await _stage()
	var behind := _enemy(Vector3(0.0, 0.0, 2.0))
	await physics_frames(3)
	Upgrades.apply({&"torsion": 1, &"hammer": 1})
	check_near(_blow(false, "whole"), SOLO * (1.0 + GAIN), "control: the arc's - the blow with the gain whole (60)", 0.01)
	check_eq(_ring_hits.size(), 1, "control: «Молот»'s ring struck the one behind")
	if not _ring_hits.is_empty():
		check_near(_ring_hits[0], SOLO * 0.25, "§8яс.11а (the lead): the ring's 25 % of the blow without the gain (7.5, not 15)", 0.01)
	check_near(behind.health.max_hp - behind.health.hp, SOLO * 0.25, "the one behind lost that much", 0.01)
	return true


func test_the_push_is_not_the_gain_s() -> bool:
	await _stage(&"heartburst", 0.0, 1.0)
	var pushes: Array[float] = []
	var heard := func(_enemy_hit: Node3D, hit: HitInfo) -> void:
		if hit.tag == Strike.TAG:
			pushes.append(hit.knockback)
	Events.enemy_hit.connect(heard)
	_blow(false, "no card")
	Upgrades.apply({&"torsion": 1})
	await seconds(SEC + 0.2)
	await _put_back()
	check_near(_blow(false, "whole"), SOLO * (1.0 + GAIN), "control: the gain whole on the damage", 0.01)
	Events.enemy_hit.disconnect(heard)
	check_eq(pushes.size(), 2, "control: two blows landed")
	if pushes.size() == 2:
		check_near(pushes[1], pushes[0], "§8яс.11а the push the same with the gain whole (%.1f m/s)" % pushes[0], 0.001)
	return true


## Task 67: its levels (the rarity gone) - +60 / +100 / +120 %, the seconds 4 / 4 / 3.
func test_the_levels_and_a_new_room() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"strike/solo_cooldown", Tuning.Op.SET, 0.0)
	check_eq([Upgrades.line(&"torsion", 1), Upgrades.line(&"torsion", 2), Upgrades.line(&"torsion", 3)], [
		"Сильный удар копит урон, пока им не бьют: за 4 с — до +60%. По оглушённому — ×1,5.",
		"Сильный удар копит урон, пока им не бьют: за 4 с — до +100%. По оглушённому — ×1,75.",
		"Сильный удар копит урон, пока им не бьют: за 3 с — до +120%. По оглушённому — ×2."], "task 67: +60 / +100 / +120 %, 4 / 4 / 3 s; 81.3 ×1.5 / ×1.75 / ×2 on a stunned one")
	Upgrades.apply({&"torsion": 1})
	check_near(_blow(false, "he has just come"), SOLO * 1.6, "§8яс.11а as the hero appears: the gain whole (48)", 0.01)
	check_near(_blow(false, "at once"), SOLO, "control: spent", 0.01)
	Events.tier_room_started.emit(ROOM)
	check_near(_blow(false, "a new room"), SOLO * 1.6, "he comes into a room: whole again (48)", 0.01)
	Upgrades.apply({&"torsion": 2})
	Events.tier_room_started.emit(ROOM)
	check_near(_blow(false, "level 2"), SOLO * 2.0, "level 2: +100 % (60)", 0.01)
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), SEC, "its 4 s the same")
	Upgrades.apply({&"torsion": 3})
	Events.tier_room_started.emit(ROOM)
	check_near(_blow(false, "level 3"), SOLO * 2.2, "level 3: +120 % (66, the critic's cap)", 0.01)
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), 3.0, "over 3 s at level 3")
	return true


func test_the_sign_on_a_heavy_blow() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"strike/solo_cooldown", Tuning.Op.SET, 0.0)
	Upgrades.apply({&"torsion": 1})
	_controller.combat_active = false
	var flash := _strike.get_node(^"StrikeFlash") as MeshInstance3D
	# At the air (he turns from the creep): no hit-stop holds the arc's clock.
	_player.set_aim_override(-AHEAD)
	check(_strike.try_strike(), "a whole blow at the air")
	await seconds(ARC_SEC * 1.5)
	check(flash.visible, "§8яс.11а a blow with half the gain and over: its arc held past its 0.12 s")
	var shown := (flash.material_override as StandardMaterial3D).albedo_color
	check(Color(shown, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "the hero's teal, no new colour")
	await seconds(ARC_SEC)
	check(not flash.visible, "gone after twice its time (0.24 s)")
	check(_strike.try_strike(), "a light blow at the air")
	await seconds(ARC_SEC * 1.5)
	check(not flash.visible, "a blow with less: the arc's 0.12 s as ever")
	check(_stops.is_empty(), "at the air: no hit-stop asked")
	_player.set_aim_override(AHEAD)
	check_near(_blow(false, "light"), SOLO, "control: a light blow landed (0.2 s of the gain)", 2.5)
	check(_stops.is_empty(), "a light blow landed: no hit-stop of the card's")
	await seconds(0.5)
	Events.tier_room_started.emit(ROOM)
	check_near(_blow(false, "whole"), SOLO * (1.0 + GAIN), "control: a whole blow landed", 0.01)
	check_eq(_stops.size(), 1, "a heavy blow landed: one hit-stop asked")
	if not _stops.is_empty():
		check_near(_stops[0], Tuning.default_of(&"crit/stop"), "a crit's (`crit/stop` 0.14 s)")
	await seconds(0.5)
	return true


func test_the_record_counts_its_blows_and_shares() -> bool:
	await _stage()
	var director := DirectorStub.new()
	add_node(director)
	var log := RunLog.new()
	add_node(log)
	log.setup(director, _controller, _player)
	director.enter()
	await physics_frames(2)
	_blow(false, "no card")
	var room := _room_of(log)
	check_eq(int((room.get("strike", {}) as Dictionary).get("blows", 0)), 1, "control: the record's blow")
	check_eq(int((room.get("strike", {}) as Dictionary).get("torsion_blows", -1)), 0, "§8яс.11а the record: no card - no blow of the card's")
	Upgrades.apply({&"torsion": 1})
	await seconds(SEC * 0.5)
	_blow(false, "half")
	await seconds(SEC + 0.2)
	_blow(true, "whole, charged")
	var strike: Dictionary = _room_of(log).get("strike", {})
	check_eq([int(strike.get("blows", 0)), int(strike.get("charged", 0))], [3, 0], "control: three blows; §8ящ none charged in the loop, the drum charged or not")
	check_eq(int(strike.get("torsion_blows", 0)), 2, "the record: two blows with the card")
	check_near(float(strike.get("torsion_sum", 0.0)), 1.5, "the sum of their shares: a half and a whole one", 0.03)
	log.free()
	return true


func _room_of(log: RunLog) -> Dictionary:
	var rooms: Array = log.snapshot().get("rooms", [])
	return rooms[rooms.size() - 1] if not rooms.is_empty() else {}


## Task 81.3 (design «Общие механики»): on a stunned one the strong strike ×1.5 at level 1
## (×1.75 at 2, ×2 at 3), the gain or none; a calm one as ever; without the card - as ever.
func test_on_a_stunned_one() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"strike/solo_cooldown", Tuning.Op.SET, 0.0)
	_creep.stun(9.0)
	Upgrades.apply({&"torsion": 1})
	check_near(Tuning.f(&"strike/torsion_stunned", 1.0), 1.5, "taken at the power 1.5: ×1.5", 0.001)
	check_near(_blow(false, "whole, stunned"), SOLO * 1.6 * 1.5, "81.3 the gain whole on a stunned one: ×1.6 ×1.5", 0.01)
	check_near(_blow(false, "spent, stunned"), SOLO * 1.5, "81.3 the gain spent: ×1.5 alone", 0.01)
	Upgrades.apply({&"torsion": 2})
	check_near(_blow(false, "level 2, stunned"), SOLO * 1.75, "81.3 level 2: ×1.75", 0.01)
	Upgrades.apply({&"torsion": 3})
	check_near(_blow(false, "level 3, stunned"), SOLO * 2.0, "81.3 level 3: ×2", 0.01)
	Upgrades.clear()
	check_near(_blow(false, "no card"), SOLO, "81.3 control: no card - a stunned one as ever", 0.01)
	return true
