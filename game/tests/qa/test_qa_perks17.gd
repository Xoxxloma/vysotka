## Acceptance, rules 8л: the permanent upgrades - scrap buys steps from the three in the shelter, for good: the
## steps a source of their own under the run's upgrades (1, 1а), tiers opened by wins (3), no one-run buys (4),
## the three's screens and the engineer's reset (5-6), tests isolated (7), meta/enabled 0 (8), the pool (10).
extends "res://tests/qa/qa_perks.gd"

const ISOLATION := "meta_test_"
const FISTS := [0.10, 0.05, 0.05]
## The run's upgrades they meet (§8б.16): «Карепин» +0.15 a time under the cap +0.30, «Циатим-46» x0.867
## (§8яс, on both steps), «Тяга Кораблева» x1.1, «Демпфер» x0.85, the floor 4 s.
const KAREPIN := 0.15
const PUNCH_CAP := 0.30
const TSIATIM := 0.867
const BASE_COOLDOWN := 6.0
## «Циатим»'s floor: reward/drum_cooldown_min / 6 of the base with «Взвод» - raised to 5 / 6 for the floor's test
## (§8яс: two «Циатим» of 0.867 make 0.75 and no longer reach the game's 4 / 6 = 2/3).
const FLOOR_MIN := 5.0
const FLOOR_SHARE := FLOOR_MIN / BASE_COOLDOWN
const BLOW := 10.0
const CREEP_RADIUS := 0.4
## §8л.10: the pool's actives at the start and the three the engineer opens; rules 8yao: «Четвёртое измерение»
## at the start too; §8л.15: «Манекен» bought; §8яу.32: «Гиперболоид» and «Гарпун» at the start; §8яу.21:
## «Белый шум» bought.
const ACTIVES_AT_START: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"slowtime", &"rail", &"harpoon"]
const ALL_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"arson", &"casing", &"chain", &"decoy", &"slowtime",
	&"rail", &"harpoon", &"white_noise"]
## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0}).merged({&"upgrade/styles_step": 1.0})


## §8ян.7: the loop's recharge `base` x `drum/cooldown_scale` (the floors of §8б.15 count from the base, the
## scale goes over them).
static func _loop(base: float) -> float:
	return base * Tuning.f(&"drum/cooldown_scale", DrumController.TUNING[&"drum/cooldown_scale"])


func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy


## The first blow of a series on a creep 1 m ahead: its damage, -1 for none.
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


## A shot's cooldown: the drum fired ready, its whole wait after it.
func _cooldown() -> float:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(1)
	return drum.cooldown_total()


## 7: a test buys «Здоровье» in the runner's meta of its own...
func test_isolation_1_a_test_buys() -> bool:
	check(MetaStore.file().contains(ISOLATION) and MetaStore.file() != MetaStore.HEADLESS_PATH, "§8л.7 a test's meta is a file of its own: %s" % MetaStore.file())
	check_eq(MetaStore.scrap(), 0, "§8л.7 it starts empty: no scrap")
	MetaStore.add_scrap(100)
	check(_buy(&"health"), "control: «Здоровье» bought")
	check_eq(_steps(&"health"), 1, "control: one step of «Здоровье»")
	return true


## ...and the next test sees none of it: no steps, nothing spent, no scrap, the hero's
## health as the rules give it.
func test_isolation_2_the_next_test_sees_none() -> bool:
	check(MetaStore.file().contains(ISOLATION), "§8л.7 a test's meta of its own: %s" % MetaStore.file())
	check_eq(_steps(&"health"), 0, "§8л.7 the test before bought «Здоровье»: none of it here")
	check_eq(_spent(), 0, "§8л.7 nothing spent")
	check_eq(MetaStore.scrap(), 0, "§8л.7 no scrap of the test before")
	await start_main(17001, CALM)
	await physics_frames(3)
	check_near(player.health.max_hp, Tuning.default_of(&"player/max_hp"), "§8л.7 the hero's max health as the knob's default")
	await finish()
	return true


# --- 1: the key rules -----------------------------------------------------------------------

## 1, 1а: «Кулаки» add to «Карепин» past its cap - three steps and two
## «Карепин» 1 + 0.20 + 0.30 = x1.50 (in the cap it would be x1.30); a step at a time
## +10 / +5 / +5 %; the purchase stays when the run's upgrades go; meta/enabled 0 - none.
func test_the_fists_past_karepin_s_cap() -> bool:
	_fresh(1000)
	await _setup(17010)
	check_near(await _first_blow(), BLOW, "control: a first blow is 10, nothing bought", 0.01)
	for step in 3:
		await _bought(&"fists")
		var want := BLOW * (1.0 + _sum(FISTS, step + 1))
		check_near(await _first_blow(), want, "§8л «Кулаки» at %d: %.1f" % [step + 1, want], 0.01)
	_apply({&"karepin": 1})
	check_near(await _first_blow(), BLOW * (1.0 + 0.20 + KAREPIN), "§8л.1а «Кулаки» 3 and «Карепин»: 10 x 1.35", 0.01)
	_apply({&"karepin": 2})
	check_near(await _first_blow(), BLOW * (1.0 + 0.20 + PUNCH_CAP), "§8л.1 «Кулаки» past the cap: 3 steps and «Карепин» twice 10 x 1.50, not 13", 0.01)
	_clear()
	check_near(await _first_blow(), BLOW * 1.20, "§8л.1 the run's upgrades taken off, the purchase stays: 12", 0.01)
	await finish()
	await _setup(17011, {&"meta/enabled": 0.0})
	check_eq(_steps(&"fists"), 3, "control: the steps kept")
	check_near(await _first_blow(), BLOW, "§8л.8 meta/enabled 0: a run as if nothing were bought, 10", 0.01)
	_apply({&"karepin": 2})
	check_near(await _first_blow(), BLOW * (1.0 + PUNCH_CAP), "§8л.8 meta/enabled 0 and «Карепин» twice: 13", 0.01)
	_clear()
	await finish()
	_gone()
	return true


## 1 (the key rule): «Взвод» outside «Циатим»'s floor - (6 - «Взвод») x
## 0.867^«Циатимы», then (6 - «Взвод») x the floor's share at least. The floor raised to 5 s
## (share 5/6: two «Циатим» x0.75 meet it): «Взвод» 1 and «Циатим» 1 5.4 x 0.867 = 4.68 (not
## 6 x 0.867 - 0.6 = 4.6); «Взвод» 3 alone 4.8, with «Циатим» 4.16, twice 4.0 (not 3.61, not
## 5); no «Взвод», «Циатим» twice 5 held.
func test_vzvod_outside_tsiatim_s_floor() -> bool:
	_fresh(1000)
	await _setup(17020)
	knob(&"reward/drum_cooldown_min", FLOOR_MIN)
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	check_near(await _cooldown(), _loop(BASE_COOLDOWN), "control: a shot's cooldown 6 s", 0.001)
	_apply({&"tsiatim": 2})
	check_near(await _cooldown(), _loop(BASE_COOLDOWN * FLOOR_SHARE), "control: no «Взвод», «Циатим» twice 4.51 held at the floor 5 s", 0.001)
	_clear()
	await _bought(&"cock")
	check_near(await _cooldown(), _loop(BASE_COOLDOWN - 0.6), "§8л «Взвод» 1: 5.4 s", 0.001)
	_apply({&"tsiatim": 1})
	check_near(await _cooldown(), _loop((BASE_COOLDOWN - 0.6) * TSIATIM), "§8л.1 «Взвод» 1 and «Циатим» 1: 5.4 x 0.867 = 4.68 s (not 4.6)", 0.001)
	_clear()
	await _bought(&"cock")
	check_near(await _cooldown(), _loop(BASE_COOLDOWN - 0.9), "§8л «Взвод» 2: 5.1 s", 0.001)
	await _bought(&"cock")
	var base := BASE_COOLDOWN - 1.2
	check_near(await _cooldown(), _loop(base), "§8л «Взвод» 3: 4.8 s", 0.001)
	_apply({&"tsiatim": 1})
	check_near(await _cooldown(), _loop(base * TSIATIM), "§8л.1 «Взвод» 3 and «Циатим» 1: 4.16 s, past the floor's 6 x 5/6 = 5", 0.001)
	_apply({&"tsiatim": 2})
	check_near(await _cooldown(), _loop(base * FLOOR_SHARE), "§8л.1 «Взвод» 3 and «Циатим» twice: 3.61 held at 5/6 of 4.8 = 4.0 s", 0.001)
	_clear()
	check_near(await _cooldown(), _loop(base), "§8л.1 the upgrades off, the purchase stays: 4.8 s", 0.001)
	kill(creep)
	await finish()
	_gone()
	return true


# --- 10: the pool ---------------------------------------------------------------------------

func _pool() -> Array[String]:
	var out: Array[String] = []
	for id: StringName in MetaPerks.augment_pool():
		out.append(String(id))
	out.sort()
	return out


static func _names(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	out.sort()
	return out


## The run's pool, fixed at the exit from the shelter (director.run_augment_pool()).
func _run_pool() -> Array[String]:
	var out: Array[String] = []
	for id: StringName in director.run_augment_pool():
		out.append(String(id))
	out.sort()
	return out


## 10: the pool of actives at the start - the four; «Керогаз» bought joins the run's pool at
## the next exit (lay_meta), not in the run it was bought in; meta/enabled 0 - the four
## though bought; meta/perks 0 - the seven as before 8л.
func test_the_pool_of_four_actives_at_the_start() -> bool:
	_fresh(2000)
	await _setup(17030)
	var at_start := _names(_have(ACTIVES_AT_START))
	check_eq(_run_pool(), at_start, "§8л.10/§8яо/§8яу.32 the run's pool at the start: «Импульс Гарина», «Стриж», «Помеха», «Синтез Корчатова», «Четвёртое измерение», «Гиперболоид», «Гарпун» («Манекен» bought since 44.6)")
	check_eq(_pool(), at_start, "§8л.10 so would an exit give")
	check(_buy(&"mod_arson"), "control: «Керогаз» bought")
	check(not _run_pool().has("arson"), "§8л.1 the run's pool fixed at its exit: «Керогаз» bought in the run not in it: %s" % [_run_pool()])
	check(_pool().has("arson"), "§8л.10 an exit now would give it: %s" % [_pool()])
	await finish()
	await _setup(17031)
	check(_run_pool().has("arson") and _run_pool().size() == at_start.size() + 1, "§8л.10 the next run: the start's and «Керогаз»: %s" % [_run_pool()])
	await finish()
	await _setup(17032, {&"meta/enabled": 0.0})
	check_eq(_run_pool(), at_start, "§8л.8 meta/enabled 0: the start's, «Керогаз» bought or not")
	await finish()
	await _setup(17033, {&"meta/perks": 0.0})
	check_eq(_run_pool(), _names(_have(ALL_ACTIVES)), "§8л.4 meta/perks 0: all of them as before (and task 34's)")
	await finish()
	_gone()
	return true


## 1: bought in the shelter, it acts this run - through the door the effect laid,
## the health full at the new max, the run's pool fixed with the module bought.
func test_bought_in_the_shelter_acts_this_run() -> bool:
	_fresh(300)
	await start_shelter(17035, SHELTER)
	await physics_frames(10)
	check(director.in_basement(), "control: the run opens in the shelter")
	var base := Tuning.default_of(&"player/max_hp")
	check(_buy(&"health") and _buy(&"mod_arson"), "control: «Здоровье» 1 and «Керогаз» bought in the shelter")
	check(await _out(), "control: through the door to room 1")
	check_near(player.health.max_hp, base + HEALTH_STEP, "§8л.1 bought in the shelter, this run: the max health +10")
	check_near(player.health.hp, player.health.max_hp, "§8л.1 the health full at the new max")
	check(_run_pool().has("arson"), "§8л.1 the run's pool fixed at the door with «Керогаз»: %s" % [_run_pool()])
	await finish()
	_gone()
	return true


## E by the shelter's door: true when the tier's room 1 came within 3 s.
func _out() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while director.in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not director.in_basement() and int(director.run.room) == 1


# --- 3, 5, 6: buying and the reset ---------------------------------------------------------

## 4 (meta/perks 1, the default): no screen «Перед подъёмом», the old lines of the one-run
## buys gone. meta/perks 0: as before 8л - the old line at the engineer's.
func test_no_one_run_buys() -> bool:
	_fresh(200)
	await start_shelter(17090, SHELTER.merged({&"meta/shop": 1.0}, true))
	await physics_frames(10)
	check(director.in_basement(), "§8л.4 the run opens in the shelter, not «Перед подъёмом»")
	var place: Node = _places().get(&"engineer")
	if place != null:
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		check(not _offer().contains("купить"), "§8л.4 no module for 60: %s" % _offer())
	await finish()
	await start_shelter(17091, SHELTER.merged({&"meta/perks": 0.0, &"meta/module_price": 60.0}, true))
	await physics_frames(10)
	place = _places().get(&"engineer")
	if place != null:
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		check(_offer().begins_with("E — купить"), "§8л.4 meta/perks 0: the one-run buy as before: %s" % _offer())
		check(_screen() == null or not (_screen() as PerkShopScreen).is_open(), "§8л.4 and no screen of purchases")
	await finish()
	_gone()
	return true


## Rules 8yao: its new chambers in a list once the game has them (its module rows or its augments' actives);
## the older ones always.
const TASK_34: Array[StringName] = [&"decoy", &"slowtime", &"thorns"]


static func _have(ids: Array[StringName]) -> Array[StringName]:
	var known: Array = ModuleDb.ids() + Array(ModuleDb.augment_actives())
	var out: Array[StringName] = []
	for id in ids:
		if not TASK_34.has(id) or known.has(id):
			out.append(id)
	return out
