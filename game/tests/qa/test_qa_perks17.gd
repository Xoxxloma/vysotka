## Acceptance, rules 8л (task 17, D-054; 11e5f79, the lead's answers a51baba, ac608fd, the
## critic's review 9730ca5): the permanent upgrades - scrap buys steps from the three in
## the shelter, for good.
## 1: the steps are the hero's base, a source of its own (`meta`) under the run's
##    upgrades, laid at the exit from the shelter (bought there - this run; the health
##    then full at the new max); the fists' cap of +30 % counts «Карепин» only («Кулаки»
##    past it); «Взвод» outside the floor of «Циатим»: (6 - «Взвод») x 0.867^«Циатимы» (0.8
##    before §8яс), then (6 - «Взвод») x the floor's share at least (2/3 in the game).
## 1а: the steps of one purchase add up, one modifier: «Защита» x0.84 at three, «Привод»
##    x1.12, «Длинный рывок» x1.30 at two, «Храповик» x0.7 at two, «Стабилизатор» x0.64
##    at three (x0.76 at two since 8ya-a.7, task 22); the fists add to «Карепин», the rest
##    multiply with the run's upgrades.
## 3: «ярус 2» opens with the first win over the boss; tiers 3-4 seen locked.
## 4: no one-run purchases (meta/perks 0 brings back all as before 8л).
## 5-6: the screens of the three («E — улучшения · лом N»), a step at a time for its
##    price; the engineer's free reset gives back exactly what was spent, but «Тетрадь»:
##    its pages stay.
## 7: no test or bot gets another run's purchases.
## 8: meta/enabled 0 - a run as if nothing were bought (the pool of four).
## 10: the pool of actives at the start - «Импульс Гарина», «Стриж», «Помеха», «Синтез
##    Корчатова»; «Керогаз», «Панцирь», «Разрядник» only bought.
## The doctor's and the engineer's tables: prices and effects from the rules.
##
## The code, as its authors named it (their letters, 5 December): game-developer's
## MetaStore.steps/set_steps/tier_reached/tasks_done, MetaPerks.buy/spent/reset/open_tier/
## wipe/augment_pool, the source MetaPerks.SOURCE &"meta", the knobs meta/<id>/price_<n>;
## the markers «§8л-data», «§8л-effects», «§8л-pool» in res://run/meta_perks.gd, the
## isolation «meta_test_» in res://tests/test_case.gd. game-developer2's PerkShopScreen
## (res://ui/perk_shop_screen.gd, «§8л.5»): RunOverlay.perk_shop, is_open(), who(), row(id),
## row_info(id) {title, line, bought, steps, price, state, state_text}, pips_text(id),
## scrap_text(), the reset's ask/confirm/cancel; TalkPanel.offer_text(). Each part PENDING
## until its marker.
extends "res://tests/qa/qa_base.gd"

const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const PERKS_PATH := "res://run/meta_perks.gd"
const DATA := "§8л-data"
const ISOLATION := "meta_test_"
## game-developer's MetaPerks.apply(): the meta's effects laid again by the steps now (the
## door's director.lay_meta() lays them, fixes the run's pools, fills the health).
const LAY := &"apply"
var META_PATH: String = qa_meta_path("perks17")

## The prices of each step, in order (the rules' tables; task 44.6 - the catalog of f8aafce0: «Отдых», «Кулаки»,
## «Взвод», «Длинный рывок», «Разрядник» 150 at once; «Прицел», «Калибровка», «Манекен» new).
const PRICES := {
	&"health": [40, 55, 90, 150, 240],
	&"rest": [60, 130, 280],
	&"guard": [80, 120, 260],
	&"stabilizer": [70, 100, 230],
	&"purge": [270],
	&"threshold": [170, 410],
	&"profit": [200, 510],
	&"fists": [50, 80, 180],
	&"aim": [55, 85, 195],
	&"calibration": [75, 125, 285],
	&"drive": [50, 75, 160],
	&"cock": [85, 135, 300],
	&"mod_arson": [150],
	&"mod_decoy": [150],
	&"long_dash": [65, 105],
	&"mod_casing": [200],
	## §8яу.16 (task 50): one step, 180 (180 / 290 before).
	&"ratchet": [180],
	&"mod_chain": [150],
	&"dash_charge": [610],
	&"notebook": [40, 60],
	&"scouting": [170],
	&"reroll": [270, 680],
	&"head_start": [480, 1140],
}
const DOCTOR: Array[StringName] = [&"health", &"rest", &"guard", &"stabilizer", &"purge", &"threshold", &"profit"]
const ENGINEER: Array[StringName] = [&"fists", &"aim", &"calibration", &"drive", &"cock", &"mod_arson", &"mod_decoy", &"mod_chain", &"long_dash", &"mod_casing", &"ratchet", &"dash_charge"]
const TEACHER: Array[StringName] = [&"notebook", &"scouting", &"reroll", &"head_start"]
## «Доступно: ярус 2».
## («Разрядник» at once since task 44.6.)
## Task 80.2: «Вторая попытка» at tier 2 (meta/second_wind/tier), after the first win over the Trio.
const TIER_2: Array[StringName] = [&"purge", &"threshold", &"profit", &"second_wind", &"mod_casing", &"ratchet", &"dash_charge", &"reroll", &"head_start"]
## Tiers 3-4: seen with a lock, not sold in this pass - whose and which tier.
const LATER := {&"revive_hp": [&"doctor", 3], &"start_pick": [&"engineer", 3], &"second_module": [&"engineer", 4], &"tier_map": [&"teacher", 3], &"choice_four": [&"teacher", 3]}
## The effects.
const HEALTH_STEP := 10.0
const REST_STEP := 10.0
const GUARD := [0.08, 0.04, 0.04]
const STABILIZER := 0.12
const FISTS := [0.10, 0.05, 0.05]
const DRIVE := [0.06, 0.03, 0.03]
const COCK := [0.6, 0.3, 0.3]
const LONG_DASH := 0.15
## §8яу.16: «Храповик» - a misfire through Q half the charge (drum/q_misfire_cost 0.5).
const Q_MISFIRE_COST := 0.5
## «Порог»: the levels of §8в.12 (psychosis/glitch_mid, glitch_high) - the phantoms, the
## screen's glitches, the bar and the scrap's multipliers - move as one.
const THRESHOLDS := [Vector2(40, 70), Vector2(45, 75), Vector2(50, 80)]
## §8яу.10 (task 50): the scrap by psychosis x1.25 / x1.5, «Навар» x1.4 / x1.8 and x1.5 / x2
## (x1.5 / x2, x1.75 / x2.25, x2 / x2.5 before).
const PROFIT := [Vector2(1.25, 1.5), Vector2(1.4, 1.8), Vector2(1.5, 2.0)]
## The run's upgrades they meet (§8б.16): «Карепин» +0.15 a time under the cap +0.30,
## «Циатим-46» x0.867 (§8яс, on both steps; x0.8 before), «Тяга Кораблева» x1.1 (task 51; x1.15 before), «Демпфер» x0.85, the floor 4 s.
const KAREPIN := 0.15
const PUNCH_CAP := 0.30
const TSIATIM := 0.867
const THRUST := 1.1
const DAMPER := 0.85
const BASE_COOLDOWN := 6.0
## «Циатим»'s floor: reward/drum_cooldown_min / 6 of the base with «Взвод» - raised to 5 / 6 for the floor's test
## (§8яс: two «Циатим» of 0.867 make 0.75 and no longer reach the game's 4 / 6 = 2/3).
const FLOOR_MIN := 5.0
const FLOOR_SHARE := FLOOR_MIN / BASE_COOLDOWN
## Rules 1.1-1.2, 2.1: the hero's run, his dash, a first blow on a creep.
const SPEED := 7.0
const DASH := 3.5
const BLOW := 10.0
const CREEP_RADIUS := 0.4
const SHELTER_WALK := 1.75
## §8л.10: the pool's actives at the start and the three the engineer opens.
## With rules 8yao (task 34: «в выбор аугментаций - с яруса 1»): «Манекен» and «Четвёртое измерение» at the start too.
## Task 44.6 (§8л.15): «Манекен» (decoy) no longer at the start - bought («Модуль «Манекен»», 150).
## §8яу.32 (task 50): «Гиперболоид» (rail) and «Гарпун» (harpoon) in the choice from tier 1 - at the start too; §8яу.21:
## «Белый шум» bought («Модуль «Белый шум»», 150).
const ACTIVES_AT_START: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"slowtime", &"rail", &"harpoon"]
const OPENED_BY := {&"mod_arson": &"arson", &"mod_casing": &"casing", &"mod_chain": &"chain", &"mod_decoy": &"decoy", &"mod_white_noise": &"white_noise"}
const ALL_ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"heartburst", &"arson", &"casing", &"chain", &"decoy", &"slowtime",
	&"rail", &"harpoon", &"white_noise"]
## No harm and no bonus: the numbers are the purchases' and the upgrades' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 3.0, &"meta/perks": 1.0,
}
const SHELTER := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"meta/perks": 1.0}


# --- the code ------------------------------------------------------------------------------

func _perks() -> Script:
	return load(PERKS_PATH) as Script if ResourceLoader.exists(PERKS_PATH) else null


## MetaStore as a script: its new calls (steps, set_steps, tier_reached) through call().
static func _store() -> Script:
	return load("res://run/meta_store.gd")


static func _global(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _steps(id: StringName) -> int:
	return int(_store().call(&"steps", id))


func _buy(id: StringName) -> bool:
	return bool(_perks().call(&"buy", id))


func _spent() -> int:
	return int(_perks().call(&"spent"))


## A step of `id` bought and the meta laid again, as the shelter's door lays it (§8л.1):
## the effects of a step measured one at a time without a new run.
func _bought(id: StringName) -> void:
	check(_buy(id), "control: «%s» step %d bought" % [id, _steps(id)])
	_perks().call(LAY)
	await physics_frames(2)


func _apply(taken: Dictionary) -> void:
	_global(&"Upgrades").call(&"apply", taken)


func _clear() -> void:
	_global(&"Upgrades").call(&"clear")


## This test's own meta, empty, with `scrap` and the steps `steps` set (no scrap spent).
func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		_store().call(&"set_steps", id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


## The prices of `id`'s steps as the rules now have them (8ya-a.7: «Стабилизатор» 2 with the ampoule).
func _prices(id: StringName) -> Array:
	var prices: Array = PRICES[id]
	if id == &"stabilizer":
		return prices.slice(0, 2)
	return prices


## The sum of the prices of the first `count` steps of `id`.
static func _cost(id: StringName, count: int) -> int:
	var sum := 0
	for i in count:
		sum += int(PRICES[id][i])
	return sum


static func _sum(steps: Array, count: int) -> float:
	var sum := 0.0
	for i in count:
		sum += float(steps[i])
	return sum


# --- measures (as test_qa_upgrades) ---------------------------------------------------------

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


## Of the four ways the move keys go, the one with the most open floor ahead of the hero's
## body (three rays, his middle and 0.35 m to each side): a prop in the way slowed the run
## to 2.6 m/s on seed 17070 (game-developer's run).
func _open_way() -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.FORWARD
	var farthest := -1.0
	for way: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var side := way.cross(Vector3.UP)
		var free := 8.0
		for offset: float in [-0.35, 0.0, 0.35]:
			var from := player.global_position + Vector3.UP * 0.5 + side * offset
			var query := PhysicsRayQueryParameters3D.create(from, from + way * 8.0)
			query.exclude = [player.get_rid()]
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				free = minf(free, from.distance_to(hit["position"]))
		if free > farthest:
			farthest = free
			best = way
	return best


func _run_speed() -> float:
	await game_seconds(0.5)
	var start := player.global_position
	var action := move_action(_open_way())
	hold(action)
	await game_seconds(0.3)
	var from := player.global_position
	await game_seconds(0.3)
	var speed := flat_distance(player.global_position, from) / 0.3
	release(action)
	await game_seconds(0.3)
	place_player(start)
	await physics_frames(2)
	return speed


func _dash_length() -> float:
	await game_seconds(1.0)
	var start := player.global_position
	aim(_open_way())
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	var way := flat_distance(player.global_position, start)
	await game_seconds(0.3)
	place_player(start)
	await physics_frames(2)
	return way


## A shot's cooldown: the drum fired ready, its whole wait after it.
func _cooldown() -> float:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(1)
	return drum.cooldown_total()


## What a blow of 8 takes off the hero.
func _harm(source: Node3D) -> float:
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, source, Vector3.FORWARD))
	await physics_frames(1)
	var took := hp - player.health.hp
	player.health.hp = player.health.max_hp
	await game_seconds(0.7)
	return took


## The psychosis an overclocked shot brings (§8яу.4: the cursed shot's before §8яу.1) - the
## overclocked chamber `chamber` fired by F; -1 when it did not fire.
func _overclocked_psychosis(chamber: int) -> float:
	var before := drum.psychosis_accumulated()
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	if fired.size() > count and bool(fired[count].get("overclocked", false)):
		var got := drum.psychosis_accumulated() - before
		await game_seconds(1.2)
		return got
	return -1.0


# --- 7: the isolation ---------------------------------------------------------------------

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

## 1, 1а (the lead's mutation): «Кулаки» add to «Карепин» past its cap - three steps and two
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


## 1 (the key rule, 9730ca5): «Взвод» outside «Циатим»'s floor - (6 - «Взвод») x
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
	check_near(await _cooldown(), BASE_COOLDOWN, "control: a shot's cooldown 6 s", 0.001)
	_apply({&"tsiatim": 2})
	check_near(await _cooldown(), BASE_COOLDOWN * FLOOR_SHARE, "control: no «Взвод», «Циатим» twice 4.51 held at the floor 5 s", 0.001)
	_clear()
	await _bought(&"cock")
	check_near(await _cooldown(), BASE_COOLDOWN - 0.6, "§8л «Взвод» 1: 5.4 s", 0.001)
	_apply({&"tsiatim": 1})
	check_near(await _cooldown(), (BASE_COOLDOWN - 0.6) * TSIATIM, "§8л.1 «Взвод» 1 and «Циатим» 1: 5.4 x 0.867 = 4.68 s (not 4.6)", 0.001)
	_clear()
	await _bought(&"cock")
	check_near(await _cooldown(), BASE_COOLDOWN - 0.9, "§8л «Взвод» 2: 5.1 s", 0.001)
	await _bought(&"cock")
	var base := BASE_COOLDOWN - 1.2
	check_near(await _cooldown(), base, "§8л «Взвод» 3: 4.8 s", 0.001)
	_apply({&"tsiatim": 1})
	check_near(await _cooldown(), base * TSIATIM, "§8л.1 «Взвод» 3 and «Циатим» 1: 4.16 s, past the floor's 6 x 5/6 = 5", 0.001)
	_apply({&"tsiatim": 2})
	check_near(await _cooldown(), base * FLOOR_SHARE, "§8л.1 «Взвод» 3 and «Циатим» twice: 3.61 held at 5/6 of 4.8 = 4.0 s", 0.001)
	_clear()
	check_near(await _cooldown(), base, "§8л.1 the upgrades off, the purchase stays: 4.8 s", 0.001)
	kill(creep)
	await finish()
	_gone()
	return true


# --- 10: the pool ---------------------------------------------------------------------------

func _pool() -> Array[String]:
	var out: Array[String] = []
	for id: Variant in _perks().call(&"augment_pool"):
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
	for id: Variant in director.call(&"run_augment_pool"):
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


## 1 (9730ca5): bought in the shelter, it acts this run - through the door the effect laid,
## the health full at the new max, the run's pool fixed with the module bought.
func test_bought_in_the_shelter_acts_this_run() -> bool:
	_fresh(300)
	await start_main(17035, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: the run opens in the shelter")
	var base := Tuning.default_of(&"player/max_hp")
	check(_buy(&"health") and _buy(&"mod_arson"), "control: «Здоровье» 1 and «Керогаз» bought in the shelter")
	check(await _out(), "control: through the door to room 1")
	check_near(player.health.max_hp, base + HEALTH_STEP, "§8л.1 bought in the shelter, this run: the max health +10")
	check_near(player.health.hp, player.health.max_hp, "§8л.1 the health full at the new max")
	check(_run_pool().has("arson"), "§8л.1 the run's pool fixed at the door with «Керогаз»: %s" % [_run_pool()])
	await finish()
	_gone()
	return true


func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## E by the shelter's door: true when the tier's room 1 came within 3 s.
func _out() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while bool(director.call(&"in_basement")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not bool(director.call(&"in_basement")) and int(director.run.room) == 1


# --- 3, 5, 6: buying and the reset ---------------------------------------------------------

## 5, 3: each knob of price the rules' price; a step at a time, in order, for its price;
## short of scrap nothing; «ярус 2» rows not sold before the first win, sold after;
## tiers 3-4 never; kept in meta.cfg for the next run.
func test_steps_bought_in_order_for_their_price() -> bool:
	for id: StringName in PRICES:
		var prices := _prices(id)
		for i in prices.size():
			var key := StringName("meta/%s/price_%d" % [id, i + 1])
			check_near(Tuning.default_of(key), float(prices[i]), "§8л the price of «%s» step %d: %d" % [id, i + 1, prices[i]])
	_fresh(700)
	await _setup(17040)
	var scrap := MetaStore.scrap()
	for i in 5:
		check(_buy(&"health"), "§8л «Здоровье» step %d bought" % (i + 1))
		check_eq(scrap - MetaStore.scrap(), int(PRICES[&"health"][i]), "§8л «Здоровье» step %d costs %d" % [i + 1, PRICES[&"health"][i]])
		scrap = MetaStore.scrap()
	check(not _buy(&"health"), "§8л «Здоровье» has five steps, no sixth")
	check_eq(MetaStore.scrap(), scrap, "§8л nothing taken for it")
	check_eq(_spent(), _cost(&"health", 5), "§8л spent: %d" % _cost(&"health", 5))
	# Short of scrap (task 80.3's prices): 700 - 575 = 125 left; «Отдых» 1 for 60, then 65 short of its 130.
	check(_buy(&"rest"), "control: «Отдых» 1 bought")
	var left := MetaStore.scrap()
	check(left < int(PRICES[&"rest"][1]), "control: short of scrap for «Отдых» 2: %d" % left)
	check(not _buy(&"rest"), "§8л.5 short of scrap: not bought")
	check_eq(MetaStore.scrap(), left, "§8л.5 and nothing taken")
	# Tier 2 and later.
	MetaStore.add_scrap(5000)
	# §8яг.4 (59b961d): «ярус 2» opens at the Trio's fall (tier_reached 2), not with a breakthrough.
	check_eq(int(_store().call(&"tier_reached")), 1, "§8л.3, §8яг.4 tier 1 reached: tier 2 not yet")
	for id in TIER_2:
		check(not _buy(id), "§8л.3, §8яг.4 «%s» (ярус 2) not sold before tier 2 is reached" % id)
	for id: StringName in LATER:
		check(not _buy(id), "§8л.14 «%s» (ярус %d) not sold in this pass" % [id, LATER[id][1]])
	_perks().call(&"open_tier", 2)
	check_eq(int(_store().call(&"tier_reached")), 2, "§8л.8 F1 «открыть ярус 2»")
	for id in TIER_2:
		check(_buy(id), "§8л.3 «%s» sold at tier 2" % id)
	for id: StringName in LATER:
		check(not _buy(id), "§8л.14 «%s» still not sold at tier 2" % id)
	await finish()
	# Kept for good: the next run reads them.
	await _setup(17041)
	check_eq(_steps(&"health"), 5, "§8л.7 «Здоровье» 5 kept in meta.cfg")
	check_eq(int(_store().call(&"tier_reached")), 2, "§8л.7 the tier reached kept")
	check(ConfigFile.new().load(MetaStore.file()) == OK, "control: the meta file %s" % MetaStore.file())
	await finish()
	_gone()
	return true


## 6: the engineer's reset gives back exactly what was spent at the three - at the prices
## paid, though a price changed in F1 - but «Тетрадь»: its pages stay open (9730ca5); the
## steps go, their effects with them. F1 «сбросить мету» wipes the purchases and the tier
## and keeps the scrap.
func test_the_reset_gives_back_what_was_spent() -> bool:
	_fresh(1000)
	await _setup(17050)
	var before := MetaStore.scrap()
	for id: StringName in [&"health", &"health", &"fists", &"drive", &"notebook"]:
		check(_buy(id), "control: «%s» bought" % id)
	_perks().call(LAY)
	await physics_frames(2)
	var paid := _cost(&"health", 2) + _cost(&"fists", 1) + _cost(&"drive", 1)
	var notebook := _cost(&"notebook", 1)
	check_eq(before - MetaStore.scrap(), paid + notebook, "control: paid %d" % (paid + notebook))
	check_near(player.health.max_hp, Tuning.default_of(&"player/max_hp") + 2.0 * HEALTH_STEP, "control: «Здоровье» 2 laid")
	edit_base(&"meta/health/price_1", 999.0)
	var back := int(_perks().call(&"reset"))
	check_eq(back, paid, "§8л.6 the reset gives back what was spent but «Тетрадь»: %d, a price changed or not" % paid)
	check_eq(MetaStore.scrap(), before - notebook, "§8л.6 the scrap as before the buys, less the notebook's %d" % notebook)
	for id: StringName in [&"health", &"fists", &"drive"]:
		check_eq(_steps(id), 0, "§8л.6 «%s» reset" % id)
	check_eq(_steps(&"notebook"), 1, "§8л.6 «Тетрадь» not in the reset: its page stays")
	check_eq(_spent(), 0, "§8л.6 nothing left for a reset to give")
	_perks().call(LAY)
	await physics_frames(2)
	check_near(player.health.max_hp, Tuning.default_of(&"player/max_hp"), "§8л.6 laid after it, the effects go: the max health as its knob")
	# F1 «сбросить мету».
	edit_base(&"meta/health/price_1", float(PRICES[&"health"][0]))
	_perks().call(&"open_tier", 2)
	check(_buy(&"health"), "control: «Здоровье» bought again")
	var scrap := MetaStore.scrap()
	_perks().call(&"wipe")
	check_eq(_steps(&"health"), 0, "§8л.8 «сбросить мету» wipes the purchases")
	check_eq(int(_store().call(&"tier_reached")), 1, "§8л.8 and the tier")
	check_eq(MetaStore.scrap(), scrap, "§8л.8 the scrap untouched")
	await finish()
	_gone()
	return true


# --- the doctor's and the engineer's effects -----------------------------------------------

## The doctor: «Здоровье» +10 a step; «Защита» -8/-4/-4 % (x0.84 at three), with «Демпфер»
## multiplied; «Отдых» +10 heal a step; «Стабилизатор» - in the old model (floor_mode 0,
## LEGACY_22) an overclocked shot's psychosis -12 % a step (the cursed shot's before §8яу.1); at tier 2 «Сброс» 2/3, «Порог» the levels of psychosis 45/75 and
## 50/80 (psychosis/glitch_mid, glitch_high: the phantoms, the glitches, the bar and the
## scrap as one), «Навар» the scrap's multipliers x1.4 / x1.8, x1.5 / x2 (§8яу.10).
func test_the_doctor_s_steps() -> bool:
	_fresh(20000)
	_perks().call(&"open_tier", 2)
	await _setup(17060)
	var source := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	var max_hp := player.health.max_hp
	check_near(max_hp, Tuning.default_of(&"player/max_hp"), "control: the max health as its knob")
	for i in 5:
		await _bought(&"health")
		check_near(player.health.max_hp - max_hp, HEALTH_STEP * (i + 1), "§8л «Здоровье» %d: +%.0f" % [i + 1, HEALTH_STEP * (i + 1)])
	check_near(await _harm(source), 8.0, "control: a blow of 8 takes 8", 0.01)
	for i in 3:
		await _bought(&"guard")
		check_near(await _harm(source), 8.0 * (1.0 - _sum(GUARD, i + 1)), "§8л.1а «Защита» %d: x%.2f" % [i + 1, 1.0 - _sum(GUARD, i + 1)], 0.01)
	_apply({&"damper": 1})
	check_near(await _harm(source), 8.0 * 0.84 * DAMPER, "§8л.1а «Защита» 3 x «Демпфер»: 8 x 0.84 x 0.85 = 5.71", 0.01)
	_clear()
	var heal := Tuning.f(&"tier/rest_heal", 0.0)
	for i in 3:
		await _bought(&"rest")
		check_near(Tuning.f(&"tier/rest_heal", 0.0) - heal, REST_STEP * (i + 1), "§8л «Отдых» %d: the rest heals +%.0f" % [i + 1, REST_STEP * (i + 1)])
	check_near(Tuning.f(&"psychosis/rest_share", 0.0), 0.5, "control: a rest takes half the psychosis")
	await _bought(&"purge")
	check_near(Tuning.f(&"psychosis/rest_share", 0.0), 2.0 / 3.0, "§8л «Сброс»: two thirds", 0.001)
	for i in 3:
		if i > 0:
			await _bought(&"threshold")
		var want: Vector2 = THRESHOLDS[i]
		check_near(Tuning.f(&"psychosis/glitch_mid", 0.0), want.x, "§8л «Порог» %d: the first level at %.0f" % [i, want.x])
		check_near(Tuning.f(&"psychosis/glitch_high", 0.0), want.y, "§8л «Порог» %d: the second at %.0f" % [i, want.y])
	for i in 3:
		if i > 0:
			await _bought(&"profit")
		var want: Vector2 = PROFIT[i]
		check_near(Tuning.f(&"scrap/psychosis_40", 0.0), want.x, "§8л «Навар» %d: the scrap x%.2f at the first level" % [i, want.x])
		check_near(Tuning.f(&"scrap/psychosis_70", 0.0), want.y, "§8л «Навар» %d: x%.2f at the second" % [i, want.y])
	# «Стабилизатор»: in the old model (psychosis/floor_mode 0, LEGACY_22) the psychosis of an overclocked
	# shot x0.88 a step (§8яу.1: the cursed shot it cut is gone; game-developer's e3eb534b); 8ya-a.7 cut it to
	# 2 steps (its new effect, the ampoule's floor +4/+3, is task 22's acceptance's).
	drum.install(2, &"stun", true)
	var hot := await _overclocked_psychosis(2)
	check_near(hot, 10.0, "§8яу.4 control: an overclocked shot brings 10", 0.01)
	for i in _prices(&"stabilizer").size():
		await _bought(&"stabilizer")
		var share := 1.0 - STABILIZER * (i + 1)
		check_near(await _overclocked_psychosis(2), hot * share, "§8л.1а «Стабилизатор» %d: an overclocked shot's psychosis x%.2f" % [i + 1, share], 0.01)
	kill(source)
	await finish()
	_gone()
	return true


## The engineer: «Привод» +6/+3/+3 % (x1.12), with «Тяга» multiplied, the shelter's walk as
## it was; «Длинный рывок» +15 % a step (x1.30 at two); «Храповик» (§8яу.16, task 50) one step - a
## misfire through Q half the charge (drum/ratchet 1, drum/q_misfire_cost 0.5); «Второй заряд рывка» +1, with two «Синапс» 4.
func test_the_engineer_s_steps() -> bool:
	_fresh(20000)
	_perks().call(&"open_tier", 2)
	await _setup(17070)
	check_near(await _run_speed(), SPEED, "control: the hero runs 7 m/s", 0.15)
	for i in 3:
		await _bought(&"drive")
		check_near(await _run_speed(), SPEED * (1.0 + _sum(DRIVE, i + 1)), "§8л.1а «Привод» %d: x%.2f" % [i + 1, 1.0 + _sum(DRIVE, i + 1)], 0.15)
	_apply({&"thrust": 1})
	check_near(await _run_speed(), SPEED * 1.12 * THRUST, "§8л.1а «Привод» 3 x «Тяга»: 7 x 1.12 x 1.1 = 8.62", 0.2)
	_clear()
	check_near(await _dash_length(), DASH, "control: a dash 3.5 m", 0.15)
	for i in 2:
		await _bought(&"long_dash")
		check_near(await _dash_length(), DASH * (1.0 + LONG_DASH * (i + 1)), "§8л.1а «Длинный рывок» %d: x%.2f" % [i + 1, 1.0 + LONG_DASH * (i + 1)], 0.15)
	check_near(Tuning.f(&"drum/ratchet", 0.0), 0.0, "control: no «Храповик» yet")
	check_near(Tuning.f(&"drum/q_misfire_cost", 0.0), Q_MISFIRE_COST, "§8яу.16 drum/q_misfire_cost 0.5")
	await _bought(&"ratchet")
	check_near(Tuning.f(&"drum/ratchet", 0.0), 1.0, "§8яу.16 «Храповик» bought: on (drum/ratchet 1)")
	check(not _buy(&"ratchet"), "§8яу.16 «Храповик» has one step, no second")
	var charges := Tuning.f(&"player/dash_charges", 0.0)
	await _bought(&"dash_charge")
	check_near(Tuning.f(&"player/dash_charges", 0.0) - charges, 1.0, "§8л «Второй заряд рывка»: +1")
	_apply({&"synapse": 2})
	check_near(Tuning.f(&"player/dash_charges", 0.0), charges + 3.0, "§8л with two «Синапс» up to 4: %.0f" % Tuning.f(&"player/dash_charges", 0.0))
	_clear()
	await finish()
	# The shelter's walk as it was, «Привод» 3 laid.
	await start_main(17071, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: in the shelter")
	_perks().call(LAY)
	await physics_frames(2)
	# «Привод» leaves the shelter's walk as it is - the knob's (1.75, 2.6 since §8яд.6).
	var shelter_walk := Tuning.f(&"hero/shelter_speed", SHELTER_WALK)
	check_near(await _shelter_walk(), shelter_walk, "§8л «Привод» 3 laid: in the shelter the walk as it was, %.2f m/s (hero/shelter_speed)" % shelter_walk, 0.1)
	await finish()
	_gone()
	return true


## The hero's walk in the shelter: in from its door, the fastest of 0.5 s.
func _shelter_walk() -> float:
	var door := _door()
	if door == null:
		return -1.0
	var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
	place_player(door.get_entry_point() + inward * 1.4)
	await physics_frames(3)
	var action := move_action(inward)
	hold(action)
	var fastest := 0.0
	for i in 30:
		await physics_frames(1)
		fastest = maxf(fastest, Vector2(player.velocity.x, player.velocity.z).length())
	release(action)
	await physics_frames(5)
	return fastest


# --- 4, 5: the screens of the three --------------------------------------------------------

func _screen() -> Node:
	return overlay.get(&"perk_shop") if overlay != null else null


func _panel() -> Node:
	for node in tree.get_nodes_in_group(&"talk_panel"):
		if main.is_ancestor_of(node):
			return node
	return null


func _offer() -> String:
	var panel := _panel()
	return String(panel.call(&"offer_text")) if panel != null else ""


func _places() -> Dictionary:
	var out := {}
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## Into a talk with `who` and E on its line: the screen open; false when it did not.
func _open_shop(who: StringName) -> bool:
	var place: Node = _places().get(who)
	if place == null:
		return false
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.5)
	# §8н.14: through the dialogue's lines to the choice.
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var screen := _screen()
	return screen != null and bool(screen.call(&"is_open"))


func _row(id: StringName) -> Dictionary:
	return _screen().call(&"row_info", id)


## Moves the focus to `id`'s row by S (W from below) as a player would and presses Enter.
func _press_row(id: StringName) -> void:
	var row: Control = _screen().call(&"row", id)
	for i in 30:
		if row.has_focus():
			break
		await press_key(KEY_S)
		await frames(1)
	check(row.has_focus(), "control: S brings the focus to «%s»" % id)
	if not row.has_focus():
		return
	await press_key(KEY_ENTER)
	await frames(2)


## 4-5: in a talk with the doctor and the engineer «E — улучшения · лом N», with the teacher
## «E — тетрадь · лом N» (9730ca5); E opens his screen and pauses the game; the rows his, by the rules' tables,
## each with its title, the next step's line, its steps (●○), price and state; tier 2's
## «откроется после победы над Трёхликой», tiers 3-4 «откроется на ярусе 3/4»; the scrap;
## a step bought by Enter as a player would, for its price; short of scrap «мало лома»;
## all bought «всё куплено»; Esc closes it and the talk goes on; no one-run buys.
func test_the_three_sell_on_their_screens() -> bool:
	_fresh(150)
	await start_main(17080, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: in the shelter")
	var rows := {&"doctor": DOCTOR, &"engineer": ENGINEER, &"teacher": TEACHER}
	for who: StringName in [&"doctor", &"engineer", &"teacher"]:
		var place: Node = _places().get(who)
		check(place != null, "control: the %s" % who)
		if place == null:
			continue
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		var line := "%s · лом %d" % ["E — тетрадь" if who == &"teacher" else "E — улучшения", MetaStore.scrap()]
		check_eq(_offer(), line, "§8л.5 talking to the %s: «%s»" % [who, line])
		check(not _offer().contains("купить"), "§8л.4 no one-run buy: %s" % _offer())
		await tap(&"interact")
		await frames(3)
		var screen := _screen()
		check(screen != null and bool(screen.call(&"is_open")), "§8л.5 E opens the %s's screen" % who)
		if screen == null or not bool(screen.call(&"is_open")):
			continue
		check_eq(screen.call(&"who"), who, "§8л.5 his screen")
		check(tree.paused, "§8л.5 the game paused")
		check_eq(String(screen.call(&"scrap_text")), "Лом: %d" % MetaStore.scrap(), "§8л.5 the scrap on it")
		for id: StringName in rows[who]:
			var info := _row(id)
			check(String(info.get("title", "")) != "" and String(info.get("line", "")) != "", "§8л.5 «%s»: a title and the next step's line: %s" % [id, info])
			check_eq(int(info.get("steps", -1)), 5 if id == &"notebook" else _prices(id).size(), "§8л.5 «%s» its steps" % id)
			check_eq(int(info.get("price", -1)), int(PRICES[id][0]), "§8л.5 «%s» the first step's price" % id)
			if TIER_2.has(id):
				check_eq(String(info.get("state_text", "")), "откроется после победы над Трёхликой", "§8л.3 «%s» locked till the first win" % id)
		for id: StringName in LATER:
			if LATER[id][0] == who:
				var info := _row(id)
				check_eq(String(info.get("state", "")), "locked", "§8л.14 «%s» seen locked" % id)
				check_eq(String(info.get("state_text", "")), "откроется на ярусе %d" % LATER[id][1], "§8л.14 «%s» «откроется на ярусе %d»" % [id, LATER[id][1]])
		check(not _talking_ended(), "control: the talk goes on under the screen")
		await press_key(KEY_ESCAPE)
		await frames(3)
		check(not bool(screen.call(&"is_open")), "§8л.5 Esc closes the screen")
		check(not tree.paused, "§8л.5 the game goes on")
		check(director.call(&"talking_ally") != null, "§8л.5 and the talk goes on")
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	# Buying at the doctor's: 150 of scrap - «Здоровье» 40, 55, then 90 short (task 80.3).
	check(await _open_shop(&"doctor"), "control: the doctor's screen")
	var screen := _screen()
	if screen != null and bool(screen.call(&"is_open")):
		check_eq(String(_row(&"health").get("state", "")), "buy", "§8л.5 «Здоровье» «купить»")
		check_eq(String(_row(&"health").get("state_text", "")), "купить", "§8л.5 its text")
		await press_key(KEY_SPACE)
		await frames(2)
		check_eq(_steps(&"health"), 0, "§8л.5 the space does not buy")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 1, "§8л.5 Enter on the row buys a step")
		check_eq(MetaStore.scrap(), 110, "§8л.5 for 40")
		check_eq(String(screen.call(&"pips_text", &"health")), "●○○○○", "§8л.5 its steps ●○○○○")
		check_eq(int(_row(&"health").get("price", -1)), 55, "§8л.5 the next step 55")
		check_eq(String(screen.call(&"scrap_text")), "Лом: 110", "§8л.5 the scrap on the screen")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 2, "§8л.5 the second step")
		check_eq(String(_row(&"health").get("state", "")), "short", "§8л.5 55 left for 90: «мало лома»")
		check_eq(String(_row(&"health").get("state_text", "")), "мало лома", "§8л.5 its text")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 2, "§8л.5 short of scrap: Enter buys nothing")
		check_eq(MetaStore.scrap(), 55, "§8л.5 and takes nothing")
		# All bought.
		MetaStore.add_scrap(1000)
		screen.call(&"buy", &"health")
		screen.call(&"buy", &"health")
		screen.call(&"buy", &"health")
		await frames(2)
		check_eq(String(_row(&"health").get("state", "")), "done", "§8л.5 five steps: «всё куплено»")
		check_eq(String(_row(&"health").get("state_text", "")), "всё куплено", "§8л.5 its text")
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	# The engineer's reset: «Сбросить всё — вернуть N лома», asked, Esc back, then yes.
	check(await _open_shop(&"engineer"), "control: the engineer's screen")
	screen = _screen()
	if screen != null and bool(screen.call(&"is_open")):
		var spent := _spent()
		var reset := screen.find_child("Reset", true, false) as Button
		check(reset != null and reset.text == "Сбросить всё — вернуть %d лома" % spent, "§8л.6 the reset's line: %s" % (reset.text if reset != null else "none"))
		var scrap := MetaStore.scrap()
		screen.call(&"ask_reset")
		await frames(2)
		check(bool(screen.call(&"is_asking_reset")), "§8л.6 the reset asks first")
		await press_key(KEY_ESCAPE)
		await frames(2)
		check(not bool(screen.call(&"is_asking_reset")) and bool(screen.call(&"is_open")), "§8л.6 Esc steps back to the list")
		check_eq(_steps(&"health"), 5, "§8л.6 nothing reset by «Отмена»")
		screen.call(&"ask_reset")
		await frames(2)
		await press_key(KEY_ENTER)
		await frames(3)
		check_eq(_steps(&"health"), 0, "§8л.6 yes: the doctor's steps reset at the engineer's")
		check_eq(MetaStore.scrap(), scrap + spent, "§8л.6 %d back" % spent)
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	await finish()
	_gone()
	return true


func _talking_ended() -> bool:
	return director.call(&"talking_ally") == null


## 4 (meta/perks 1, the default): no screen «Перед подъёмом», the old lines of the one-run
## buys gone. meta/perks 0: as before 8л - the old line at the engineer's.
func test_no_one_run_buys() -> bool:
	_fresh(200)
	await start_main(17090, SHELTER.merged({&"meta/shop": 1.0}, true))
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "§8л.4 the run opens in the shelter, not «Перед подъёмом»")
	var place: Node = _places().get(&"engineer")
	if place != null:
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		check(not _offer().contains("купить"), "§8л.4 no module for 60: %s" % _offer())
	await finish()
	await start_main(17091, SHELTER.merged({&"meta/perks": 0.0, &"meta/module_price": 60.0}, true))
	await physics_frames(10)
	place = _places().get(&"engineer")
	if place != null:
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		check(_offer().begins_with("E — купить"), "§8л.4 meta/perks 0: the one-run buy as before: %s" % _offer())
		check(_screen() == null or not bool(_screen().call(&"is_open")), "§8л.4 and no screen of purchases")
	await finish()
	_gone()
	return true


## Rules 8yao (task 34): its new chambers in a list once the game has them (its module rows or its augments'
## actives) - «Четвёртое измерение» comes in its own commit; the older ones always.
const TASK_34: Array[StringName] = [&"decoy", &"slowtime", &"thorns"]


static func _have(ids: Array[StringName]) -> Array[StringName]:
	var known: Array = ModuleDb.ids() + Array(ModuleDb.AUGMENT_ACTIVES)
	var out: Array[StringName] = []
	for id in ids:
		if not TASK_34.has(id) or known.has(id):
			out.append(id)
	return out
