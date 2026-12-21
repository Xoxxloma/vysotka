## Acceptance, rules 8yas.10-16 - the styles' step 2 (task 44.5; the framework e5434572, the cards b3e908d2,
## e3752f4a, 9c8f375d; the matrix v3 docs/tasks/44_matrix.html, its «Максимальная сборка»):
##   10, 14: no caps at upgrade/styles_step 2 - the fists' damage over reward/punch_max, the drum's recharge
##       under reward/drum_cooldown_min; at step 1 both hold as before;
##   11: a style's rung comes by itself with its third card, its caption «СТУПЕНЬ», counted as no card; a
##       crossing at 2 + 2 cards of its pair once in the next choice of upgrades, counted to no style;
##   15: the maximal builds (the meta bought out, the style's cards at their «Раз», the game's power 1.5) -
##       the shooter's shot no oftener than once in 0.9 s, the incoming damage in each style's best window not
##       under −66 % (the heavy standing x0.40, the agile after a dash x0.34, the shooter far off x0.50).
## The numbers the rules' and the catalog's; the shooter's hits a second the matrix's model (h 0.7, the author's
## logs: tools/balance_model.py) - its recharge and its charge a hit the game's, measured.
extends "res://tests/qa/qa_base.gd"

const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 7.0, &"upgrade/styles": 1.0,
}
const STEP_2 := {&"upgrade/styles_step": 2.0}
## The game's power and the loop's recharge (§8ян.7) for the maximal builds.
const GAME := {&"upgrade/power": 1.5, &"drum/cooldown_scale": 0.75, &"drum/preset": 7.0, &"meta/perks": 1.0, &"meta/enabled": 1.0}
const PERKS_PATH := "res://run/meta_perks.gd"
var META_PATH: String = qa_meta_path("step2_44")
const FIRST_BLOW := 10.0
const CREEP_RADIUS := 0.4
## The catalog at the power 1 (8b.16, §8яс): «Карепин» +15 %, «Циатим» x0.867.
const KAREPIN := 0.15
const TSIATIM_AT_1 := 0.867
## In the game (the power 1.5): «Циатим» x0.8005, «Лента» x0.9 (§8яу.15, task 50: belt/reload; x0.8 by §8яс.12 before;
## not by the power), «Барабанная дробь»
## -5 % a shot up to 3, «Рекуператор» +0.45 s a hit; «Взвод» 3 -1.2 s; the drum's base 6 s, the loop's x0.75.
const TSIATIM := 1.0 - (1.0 - TSIATIM_AT_1) * 1.5
## Task 67 (game-developer): «Циатим-46» ур. 2 - −28 % in the game (at power 1 ×(1 − 0.28 / 1.5)); its two copies gone.
const TSIATIM_2 := 1.0 - 0.28
const TSIATIM_2_AT_1 := 1.0 - 0.28 / 1.5
const BELT := 0.9
const BOLT := 0.95
const VZVOD := 1.2
const BASE := 6.0
const LOOP := 0.75
const CHARGE := 0.4
const RECUPERATOR := 0.45
## The matrix's model: the shooter's hits a second (the author's logs) x his tempo; the limit of §8яс.15.
const SHOOTER_HITS := 0.7
const SHOT_LEAST := 0.9
## §8яс.15: incoming damage in the own style not under -66 %; the matrix's three windows (in the game): «Демпфер»
## x0.775², «Неваляшка» x0.8, «Защита» 3 x0.84; «Периметр» x0.6.
const MOST_CUT := 66
const DAMPER := 0.775
## Task 67: «Демпфер» ур. 2 - −35 % in the game.
const DAMPER_2 := 0.65
const TUMBLER := 0.8
const GUARD := 0.84
const COVER := 0.6


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


func _fresh(steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	for id: StringName in steps:
		load("res://run/meta_store.gd").call(&"set_steps", id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


func _apply(taken: Dictionary) -> void:
	director.run.upgrades.clear()
	for id: StringName in taken:
		director.run.upgrades[id] = int(taken[id])
	Upgrades.apply(director.run.upgrades)
	await physics_frames(2)


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy


func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## A first punch's damage on a creep before him.
func _first_blow() -> float:
	await game_seconds(0.7)
	var ahead := _inward()
	var creep := await _enemy(&"creep", player.global_position + ahead * (1.0 + CREEP_RADIUS))
	aim(ahead)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.25)
	var got := hits_on(creep, from)
	kill(creep)
	await physics_frames(2)
	return float(got[0]["amount"]) if not got.is_empty() else -1.0


## A shot by F (preset 3) once the drum is ready: its recharge.
func _shot_recharge() -> float:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(1)
	return drum.cooldown_total()


# --- 10, 14: the caps ---------------------------------------------------------------------------------------

## The caps lowered by their knobs (the fists' +15 %, the drum's floor 5.5 s): at step 1 two «Карепин» stop at
## 11.5 and two «Циатим» at 5.5 s, as before; at step 2 no caps - 13.0 and 6 x 0.867² = 4.51 s.
func test_no_caps_at_step_2_and_step_1_as_before() -> bool:
	for step: int in [1, 2]:
		await _start(44611 + step, {&"upgrade/styles_step": float(step), &"reward/punch_max": 0.15, &"reward/drum_cooldown_min": 5.5})
		await _apply({&"karepin": 2})
		var blow := await _first_blow()
		var want := FIRST_BLOW * (1.0 + KAREPIN) if step == 1 else FIRST_BLOW * (1.0 + 2.0 * KAREPIN)
		check_near(blow, want, "§8яс.10/14 step %d: two «Карепин» under the cap +15 %%: %.2f" % [step, want], 0.02)
		await _apply({&"tsiatim": 2})
		var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
		await physics_frames(3)
		var recharge := await _shot_recharge()
		var floor_want := 5.5 if step == 1 else BASE * TSIATIM_2_AT_1
		check_near(recharge, floor_want, "§8яс.10/14 step %d: «Циатим» ур. 2 against the floor 5.5 s: %.2f" % [step, floor_want], 0.01)
		kill(creep)
		await finish()
	return true


# --- 11: the rung and the crossing ---------------------------------------------------------------------------

## E by the room's first upgrade once it is cleared (an upgrade after every fighting room): its offer, or [].
func _an_offer() -> Array:
	await clear_room(120.0)
	await physics_frames(5)
	for pickup: Node3D in director.call(&"get_upgrade_pickups"):
		place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
		await physics_frames(2)
		await tap(&"interact")
		await physics_frames(3)
		if director.state == RunDirector.State.CHOOSE:
			return director.call(&"offered_upgrades")
	return []


## Picks `id` of the offer by its key.
func _pick(offer: Array, id: StringName) -> void:
	await press_key([KEY_1, KEY_2, KEY_3, KEY_4][mini(maxi(offer.find(id), 0), 3)])
	await physics_frames(3)


## Two cards of the heavyweight taken: a third of it chosen - task 67 (game-developer): no rung with it (the rung
## comes on the stairs after the run's first boss, test_card_levels67); no rung ever on offer.
func test_the_rung_comes_with_the_third_card() -> bool:
	await start_main(44621, CALM.merged(STEP_2.merged({&"reward/upgrade_every": 1.0}, true), true))
	no_hit_stop()
	var run: RunState = director.run
	var two: Array[StringName] = [&"karepin", &"damper"]
	run.cards_taken = two
	await _apply({&"karepin": 1, &"damper": 1})
	var rung := StyleCards.rung_of(Styles.HEAVY)
	check(rung != &"", "control: the heavyweight's rung (%s)" % rung)
	var offer := await _an_offer()
	check(not offer.is_empty(), "control: a choice of upgrades")
	var third := &""
	for id: StringName in offer:
		check(not StyleCards.is_rung(id), "§8яс.11 no rung on offer: %s" % id)
		if third == &"" and Styles.style_of(id) == Styles.HEAVY:
			third = id
	check(third != &"", "§8яс.4 the leading heavyweight's card on offer: %s" % [offer])
	if third != &"":
		var said := captions.size()
		await _pick(offer, third)
		check_eq(int(run.upgrades.get(rung, 0)), 0, "task 67 the third card «%s» brings no rung «%s» (the stairs after a boss)" % [third, rung])
		check(not has_caption("СТУПЕНЬ", &"", said), "task 67 no caption «СТУПЕНЬ» with it")
		check(not run.cards_taken.has(rung), "§8яс.11 the rung no card of the order: %s" % [run.cards_taken])
		check_eq(int(Styles.count(run.cards_taken)[Styles.HEAVY]), 3, "§8яс.11 the heavyweight's three cards")
	await finish()
	return true


## Two heavyweight's and two agile's cards: the next choice holds a crossing of the pair (once, the lead); taken,
## it counts to no style.
func test_a_crossing_at_2_and_2_once_in_the_choice() -> bool:
	await start_main(44631, CALM.merged(STEP_2.merged({&"reward/upgrade_every": 1.0}, true), true))
	no_hit_stop()
	var run: RunState = director.run
	var four: Array[StringName] = [&"karepin", &"damper", &"reflex", &"synapse"]
	run.cards_taken = four
	await _apply({&"karepin": 1, &"damper": 1, &"reflex": 1, &"synapse": 1})
	var pair: Array[StringName] = []
	for id: StringName in StyleCards.crossings():
		var both: Array = StyleCards.pair(id)
		if both.has(Styles.HEAVY) and both.has(Styles.AGILE):
			pair.append(id)
	check(pair.size() == 2, "control: the heavyweight and the agile's two crossings: %s" % [pair])
	var offer := await _an_offer()
	var crossing := &""
	for id: StringName in offer:
		if pair.has(id):
			crossing = id
	check(crossing != &"", "§8яс.11 at 2 + 2 a crossing of the pair in the next choice: %s" % [offer])
	if crossing != &"":
		var before := Styles.count(run.cards_taken)
		await _pick(offer, crossing)
		check(int(run.upgrades.get(crossing, 0)) == 1, "control: «%s» taken" % crossing)
		check_eq(Styles.style_of(crossing), &"", "§8яс.11 a crossing counts to no style")
		check_eq(Styles.count(run.cards_taken), before, "§8яс.11 the styles' counts as before it")
	await finish()
	return true


# --- 15: the maximal builds ------------------------------------------------------------------------------

## The shooter bought out and full (§8яс.15, the matrix): «Взвод» 3, «Сервопривод» 3, two «Циатим», «Лента»,
## «Барабанная дробь», «Рекуператор» at the power 1.5 in the loop - the recharge (6 - 1.2) x 0.75 x 0.8² x 0.9 x
## 0.95³ = 1.78 s by the shots (§8яу.15: «Лента» x0.9), a hit's charge 0.4 + 0.45; his shot by the matrix's hits (0.7 x his tempo) no
## oftener than once in 0.9 s.
func test_the_shooter_s_shot_no_oftener_than_0_9_s() -> bool:
	_fresh({&"cock": 3, &"servo": 3})
	await _start(44641, GAME.merged(STEP_2, true))
	load(PERKS_PATH).call(&"apply")
	# Task 67: «Рекуператор» ур. 2 - its 0.45 s at 1.5.
	await _apply({&"tsiatim": 2, &"belt": 1, &"bolt": 1, &"recuperator": 2})
	var keeper := await _enemy(&"creep", player.global_position - _inward() * 9.0)
	# A bag before him for the strikes; another at his side, out of the strike's arc (110°), for the punch.
	var bag := await _enemy(&"creep", player.global_position + _inward() * (1.0 + CREEP_RADIUS))
	var side := _inward().cross(Vector3.UP).normalized()
	var target := await _enemy(&"creep", player.global_position + side * (1.0 + CREEP_RADIUS))
	aim(_inward())
	var least := INF
	for shot in 5:
		check(await _loop_shot(), "control: shot %d fired" % (shot + 1))
		least = minf(least, drum.cooldown_total())
	var want := (BASE - VZVOD) * LOOP * TSIATIM_2 * BELT * pow(BOLT, 3)
	check_near(least, want, "§8яс.15, §8яу.15 the shooter's recharge by the shots: (6 - 1.2) x 0.75 x 0.72 x 0.9 x 0.95³ = %.2f s (task 67 «Циатим» ур. 2)" % want, 0.02)
	# A hit's charge: punches at the bag at his side in the recharge after the last shot (the strike's own pause
	# first) - the first that lands, what it took off the recharge.
	# (The strikes stepped him on: the bag set beside him again.)
	target.global_position = player.global_position + side * (1.0 + CREEP_RADIUS)
	# §8ящ: F's shots come at once - the last one's push still on it (it flew into a wall).
	target.clear_knockback()
	await physics_frames(2)
	aim(target.global_position - player.global_position)
	var charge := -1.0
	var until := clock.now + 1.0
	while charge < 0.0 and clock.now < until and not drum.is_ready():
		var left := drum.cooldown_left()
		var at := clock.now
		var from := enemy_hits.size()
		await tap(&"punch")
		await game_seconds(0.1)
		if not hits_on(target, from).is_empty():
			charge = left - drum.cooldown_left() - (clock.now - at)
	check(charge >= 0.0, "control: a punch landed in the recharge")
	check_near(charge, CHARGE + RECUPERATOR, "§8яс.15 a hit's charge 0.4 + «Рекуператор» 0.45", 0.03)
	var tempo := float(game_knob(&"fists/interval")) / maxf(Tuning.f(&"fists/interval", 0.28), 0.01)
	var interval := least / (1.0 + charge * SHOOTER_HITS * tempo)
	check(interval >= SHOT_LEAST - 0.005, "§8яс.15 the shooter's shot no oftener than once in 0.9 s: %.3f s (hits %.2f a second)" % [interval, SHOOTER_HITS * tempo])
	kill(target)
	kill(bag)
	kill(keeper)
	await finish()
	_gone()
	return true


## A blow of 100 on him: what he takes.
func _taken(source: Node3D) -> float:
	var hp := player.health.hp
	player.health.invulnerable = false
	player.hurtbox.take_hit(HitInfo.make(100.0, HitInfo.KIND_MELEE, source, Vector3.FORWARD))
	await physics_frames(1)
	return hp - player.health.hp


## §8яс.15: each style's best window, the meta's «Защита» 3, the style's cards at their «Раз», the power 1.5 -
## the heavyweight standing x0.40, the shooter with the nearest enemy past 4 m x0.50; none cut by more than 66 %
## (whole per cent). Task 67.2: «Уклон» cuts no damage any more (F's recharge instead) - no agile's row.
func test_the_incoming_damage_in_each_style_not_under_minus_66() -> bool:
	var rows: Array = [
		[Styles.HEAVY, {&"damper": 2, &"tumbler": 1}, DAMPER_2 * TUMBLER * GUARD, "the heavyweight standing («Демпфер» ур. 2)"],
		[Styles.SHOOTER, {&"cover": 1}, COVER * GUARD, "the shooter far off"],
	]
	for row: Array in rows:
		_fresh({&"guard": 3})
		await _start(44651 + rows.find(row), GAME.merged(STEP_2.merged({&"drum/preset": 7.0}, true), true))
		load(PERKS_PATH).call(&"apply")
		await _apply(row[1])
		var far := await _enemy(&"creep", player.global_position + _inward() * 6.0)
		await game_seconds(0.8)
		if row[0] == Styles.AGILE:
			await tap(&"dash")
			await game_seconds(0.3)
		var taken := await _taken(far)
		var cut := roundi((1.0 - taken / 100.0) * 100.0)
		check_near(taken, 100.0 * float(row[2]), "§8яс.15 %s: x%.2f of a blow of 100" % [row[3], float(row[2])], 0.6)
		check(cut <= MOST_CUT, "§8яс.15 %s: cut %d %%, not over 66 %%" % [row[3], cut])
		kill(far)
		await finish()
		_gone()
	return true


## A shot in the drum's loop: F (§8ящ, task 65 - the strong strike no longer shoots), the drum
## charged first; true once Events.drum_fired came (1.5 s at most).
func _loop_shot() -> bool:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"drum_fire")
	var until := clock.now + 1.5
	while fired.size() <= count and clock.now < until:
		await physics_frames(1)
	return fired.size() > count
