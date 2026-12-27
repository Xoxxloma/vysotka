## Acceptance, rules 8м: seven lasting purchases on the scale of 8л - «Броня» (the armour and the order of damage),
## «Сервопривод», «Пневмоудар», «Перестановка», «Серия», «Шлейф», «Подпитка» - their rows and prices, meta/price_scale,
## and the boss's door's three multipliers. Code markers «§8м-armor», «§8м-vent» in the game's files.
extends "res://tests/qa/qa_meta.gd"

const TEACHER_ROWS: Array[StringName] = [&"notebook", &"scouting", &"reroll", &"head_start", &"blat", &"tier_map", &"choice_four"]
## The knobs the rules name, with their numbers.
const KNOBS_8M := {
	&"meta/trail/sec": 1.5, &"meta/trail/slow": 0.5, &"meta/trail/immune": 2.0, &"meta/trail/life": 1.0,
	&"meta/trail/width": 1.2, &"meta/feed/kills": 15.0, &"meta/feed/heal": 3.0, &"meta/price_scale": 1.0,
}
const PALOV := 1.2
const INTERVAL := 0.28
const RECOVERY := 0.45
## The loop's strike (§8ящ, 30 and 0.8 s) by the steps of «Пневмоудар»: its damage alone.
const STRIKE_PAUSE := 0.8
const PNEUMO_DAMAGE := [30.0, 36.0, 42.0]
## The arcs of the fists.
const ARC := 110.0
const SERIES_ARC := 180.0
## «Подпитка».
const FEED_KILLS := 15
const FEED_HEAL := 3.0
const TRAIL_SLOW := 0.5
const TRAIL_IMMUNE := 2.0
const TRAIL_LIFE := 1.0
const TRAIL_WIDTH := 1.2
## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0})


func _price(id: StringName, step: int) -> int:
	return MetaPerks.price_of(id, step)


func _rows(who: StringName) -> Array:
	return MetaPerks.rows(who)


func _row(who: StringName, id: StringName) -> Dictionary:
	for row: Dictionary in _rows(who):
		if row.get("id", &"") == id:
			return row
	return {}


func _ids(who: StringName) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in _rows(who):
		out.append(String(row.get("id", &"")))
	return out


static func _strs(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		out.append(String(id))
	return out


## 1: the doctor's 10 rows, the engineer's 17, the teacher's 6 - by when they are sold (at
## once, tier 2, tiers 3-4), within that the task's tables; each of the seven at its own,
## its title, kind, steps and prices; the knobs the rules name.
func test_the_rows_by_when_they_are_sold() -> bool:
	_fresh()
	MetaPerks.register()
	check_eq(_ids(&"doctor"), _strs(DOCTOR_ROWS), "§8м.1 the doctor's 10 rows: at once, then tier 2 with «Подпитка» last of them, then tier 3")
	check_eq(_ids(&"engineer"), _strs(ENGINEER_ROWS), "§8м.1 x §8л.15 x §8яу.21 the engineer's 24 rows by the catalog: at once (each style's damage after «Кулаки», the modules, «Перестановка», «Длинный рывок», «Броня», «Сервопривод», «Пневмоудар», the psych's two), tier 2 («Прицельная планка» before «Шлейф», «Развёртка»), tiers 3-4")
	check_eq(_ids(&"teacher"), _strs(TEACHER_ROWS), "§8м.1 x §8яу.28 the teacher's 7: «Допуск» at tier 2")
	# By when they are sold: at tier 1 no row opens before the one above it.
	for who: StringName in [&"doctor", &"engineer", &"teacher"]:
		var last := 1
		for row: Dictionary in _rows(who):
			var opens := int(row.get("tier", 0)) if row.get("state", &"") == &"locked" else 1
			check(opens >= last, "§8м.1 the %s's «%s» (tier %d) below a row of tier %d" % [who, row.get("title", ""), opens, last])
			last = maxi(last, opens)
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		var row := _row(def[3], id)
		check(not row.is_empty(), "§8м «%s» sold by the %s" % [def[0], def[3]])
		check_eq(String(row.get("title", "")), String(def[0]), "§8м «%s»: its title" % def[0])
		check_eq(row.get("kind", &""), def[1], "§8м «%s»: %s" % [def[0], "сила" if def[1] == &"power" else "возможность"])
		check_eq(int(row.get("steps", -1)), (def[2] as Array).size(), "§8м «%s»: %d steps" % [def[0], (def[2] as Array).size()])
		check_eq(int(row.get("price", -1)), int(def[2][0]), "§8м «%s»: the first step %d" % [def[0], def[2][0]])
		if int(def[4]) == 2:
			check_eq([row.get("state", &""), int(row.get("tier", 0))], [&"locked", 2], "§8м «%s»: «ярус 2»" % def[0])
		# Each step's price: by buying it (test_the_seven_sold_and_given_back, the scrap taken).
		for i in (def[2] as Array).size():
			check(Tuning.has_key(StringName("meta/%s/price_%d" % [id, i + 1])), "§8м «%s» step %d: its price a knob" % [def[0], i + 1])
	for key: StringName in KNOBS_8M:
		check(Tuning.has_key(key), "§8м the knob %s registered (its number: qa_base.RULES)" % key)
	_gone()
	return true


## The seven sold a step at a time for the rules' prices: «Броня», «Сервопривод»,
## «Пневмоудар», «Перестановка» at once, «Серия», «Шлейф», «Подпитка» from tier 2; no step
## past the last; the engineer's reset gives back what was paid for them.
func test_the_seven_sold_and_given_back() -> bool:
	_fresh(10000)
	MetaPerks.register()
	var paid := 0
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		if int(def[4]) == 2:
			check(not _buy(id), "§8м, §8яг.4 «%s» not sold before tier 2 is reached" % def[0])
	MetaPerks.open_tier(2)
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		for i in (def[2] as Array).size():
			var before := MetaStore.scrap()
			check(_buy(id), "§8м «%s» step %d bought" % [def[0], i + 1])
			check_eq(before - MetaStore.scrap(), int(def[2][i]), "§8м «%s» step %d for %d" % [def[0], i + 1, def[2][i]])
			paid += int(def[2][i])
		check(not _buy(id), "§8м «%s»: no step past the %d" % [def[0], (def[2] as Array).size()])
		check_eq(MetaStore.steps(id), (def[2] as Array).size(), "§8м «%s» all bought" % def[0])
	var before_reset := MetaStore.scrap()
	var back := MetaPerks.reset()
	check_eq(back, paid, "§8м the reset gives back what the seven cost: %d" % paid)
	check_eq(MetaStore.scrap(), before_reset + paid, "§8м the scrap back")
	for id: StringName in SEVEN:
		check_eq(MetaStore.steps(id), 0, "§8м «%s» reset" % SEVEN[id][0])
	_gone()
	return true


## 6: every step's price is its knob x meta/price_scale, rounded - 0.9: «Броня» 90 and 126,
## «Здоровье» 18; 1.07: «Здоровье» 2 58.85 -> 59, «Броня» 3 288.9 -> 289, its knob 300 ->
## 321; the screens' rows show it; the reset gives back what was paid, not today's prices.
func test_the_price_scale() -> bool:
	_fresh(5000)
	MetaPerks.register()
	edit_base(&"meta/price_scale", 0.9)
	check_eq(_price(&"armor", 1), 90, "§8м.6 0.9: «Броня» 1 100 -> 90")
	check_eq(int(_row(&"engineer", &"armor").get("price", -1)), 90, "§8м.6 its row shows 90")
	check_eq(int(_row(&"engineer", &"servo").get("price", -1)), 59, "§8м.6 «Сервопривод» 65 -> 58.5 -> 59, rounded")
	var scrap := MetaStore.scrap()
	check(_buy(&"armor") and _buy(&"armor") and _buy(&"health"), "control: «Броня» 2 and «Здоровье» 1 bought")
	check_eq(scrap - MetaStore.scrap(), 90 + 126 + 18, "§8м.6 paid 90 + 126 + 18 (140 and 20 x 0.9)")
	edit_base(&"meta/price_scale", 1.07)
	check_eq(_price(&"health", 2), 59, "§8м.6 1.07: «Здоровье» 2 55 x 1.07 = 58.85 -> 59, rounded")
	check_eq(_price(&"armor", 3), 289, "§8м.6 «Броня» 3 270 x 1.07 = 288.9 -> 289")
	edit_base(&"meta/armor/price_3", 300.0)
	check_eq(_price(&"armor", 3), 321, "§8м.6 the knob of the price times the scale: 300 x 1.07 = 321")
	check_eq(int(_row(&"engineer", &"armor").get("price", -1)), 321, "§8м.6 its row shows 321")
	var back := MetaPerks.reset()
	check_eq(back, 90 + 126 + 18, "§8м.6 the reset gives back what was paid (234), whatever the scale is now")
	await finish()
	_gone()
	return true


# --- 2: the armour -------------------------------------------------------------------------

func _fists() -> Fists:
	return player.weapon_mount.get_node(^"Fists") as Fists


## One punch and the time till the fists may swing again.
func _swing_wait() -> float:
	await game_seconds(1.0)
	var fists := _fists()
	var count := swings.size()
	await tap(&"punch")
	var from := swings[count] if swings.size() > count else clock.now
	var until := clock.now + 1.0
	while not fists.is_ready_to_swing() and clock.now < until:
		await physics_frames(1)
	return clock.now - from


## «Сервопривод» +6 % a step: fists/interval 0.28 and fists/finisher_recovery 0.45 ÷ 1.06,
## 1.12, 1.18 - the knobs of «Рефлекс Палова», times it: «Палов» 1 ÷ 1.416, twice ÷ 1.699.
func test_servo_times_palov() -> bool:
	_fresh(1000)
	await _setup(18050)
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "control: the interval 0.28")
	check_near(await _swing_wait(), INTERVAL, "control: the next punch 0.28 s after", 0.034)
	for n in range(1, 4):
		await _bought(&"servo")
		var tempo := 1.0 + SERVO * n
		check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL / tempo, "§8м «Сервопривод» %d: the interval ÷ %.2f" % [n, tempo])
		check_near(Tuning.f(&"fists/finisher_recovery", 0.0), RECOVERY / tempo, "§8м «Сервопривод» %d: the finisher's recovery ÷ %.2f" % [n, tempo])
	for takes in range(1, 3):
		Upgrades.apply({&"reflex": takes})
		var both := 1.18 * (PALOV if takes == 1 else PALOV_2)
		check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL / both, "§8м «Сервопривод» 3 x «Палов» %d: ÷ %.3f" % [takes, both])
		check_near(Tuning.f(&"fists/finisher_recovery", 0.0), RECOVERY / both, "§8м and the finisher's recovery ÷ %.3f" % both)
	check_near(await _swing_wait(), INTERVAL / (1.18 * PALOV_2), "§8м in the game: the next punch 0.174 s after (ур. 2)", 0.034)
	Upgrades.clear()
	await finish()
	await _setup(18051, {&"meta/enabled": 0.0})
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м meta/enabled 0: the interval 0.28 though bought")
	await finish()
	_gone()
	return true


## RMB on `creep` and the strike's blow: {damage, push, pause}; pause the strike's own wait
## at the blow. Empty when no blow of the strike landed on it.
func _strike_on(creep: Enemy) -> Dictionary:
	creep.global_position = _ahead(1.5)
	creep.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var strike := _strike_node()
	var from := enemy_hits.size()
	Input.action_press(&"grab")
	for tick in 60:
		await physics_frames(1)
		if tick == 1:
			Input.action_release(&"grab")
		for hit: Dictionary in hits_on(creep, from):
			if hit["tag"] == &"strike":
				return {"damage": float(hit["amount"]), "push": float(hit["knockback"]), "pause": strike.cooldown_left()}
	Input.action_release(&"grab")
	return {}


## «Пневмоудар» (§8м): the loop's strike, the solo blow (30, 17 m/s, 0.8 s): its damage +20 % a step, its pause
## and its push as they were.
func test_pneumo_s_numbers() -> bool:
	_fresh(1000)
	await _setup(18060, {}, LOOP)
	var creep := await _enemy(&"creep", _ahead(1.5))
	for n in 3:
		if n > 0:
			await _bought(&"pneumo")
		await game_seconds(1.5)
		var got := await _strike_on(creep)
		check(not got.is_empty(), "control: «Пневмоудар» %d: the strike landed" % n)
		if got.is_empty():
			continue
		check_near(float(got["damage"]), PNEUMO_DAMAGE[n], "§8м «Пневмоудар» %d: the loop's strike %.0f" % [n, PNEUMO_DAMAGE[n]], 0.01)
		check_near(float(got["push"]), 17.0, "§8ящ.3 «Пневмоудар» %d: its push 17 m/s" % n, 0.01)
		check_near(float(got["pause"]), STRIKE_PAUSE, "§8м «Пневмоудар» %d: its pause as ever, %.2f s" % [n, STRIKE_PAUSE], 0.02)
	kill(creep)
	await finish()
	_gone()
	return true


## The three punches of a series on a creep at `degrees` off the aim, 1.3 m away: which
## of them hit it.
func _series_on(degrees: float) -> Array[bool]:
	await game_seconds(1.0)
	place_player(_centre)
	aim(Vector3.RIGHT)
	var creep := await _enemy(&"creep", _ahead(1.3, degrees))
	var out: Array[bool] = []
	for i in 3:
		var from := enemy_hits.size()
		await tap(&"punch")
		await game_seconds(0.3)
		out.append(not hits_on(creep, from).is_empty())
	kill(creep)
	await physics_frames(2)
	return out


## The strike out of a dash on a creep at `degrees` off the aim, 1.3 m away (the dash and
## its lunge stand still here): whether it hit.
func _dash_strike_on(degrees: float) -> bool:
	await game_seconds(1.0)
	place_player(_centre)
	aim(Vector3.RIGHT)
	var creep := await _enemy(&"creep", _ahead(1.3, degrees))
	var from := enemy_hits.size()
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	await tap(&"punch")
	await game_seconds(0.4)
	var hit := false
	for got in hits_on(creep, from):
		hit = hit or got["tag"] == Fists.DASH_STRIKE_TAG
	kill(creep)
	await physics_frames(2)
	return hit


## «Серия» (tier 2): the third punch of a series strikes an arc of 180° (its own knob fists/finisher_arc_deg),
## the first two and the strike out of a dash 110°: a creep at 70° - only the third with it, none without; at
## 100° none; at 30° all.
func test_series_180_for_the_third_only() -> bool:
	_fresh(1000)
	MetaPerks.open_tier(2)
	await _setup(18070, {&"player/dash_speed": 0.0, &"player/dash_strike_lunge": 0.0})
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "control: the third punch's arc 110 before")
	check_eq(await _series_on(70.0), [false, false, false] as Array[bool], "control: no «Серия» - a creep at 70° out of every punch")
	await _bought(&"series")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), SERIES_ARC, "§8м «Серия»: fists/finisher_arc_deg 180")
	check_near(Tuning.f(&"fists/arc_deg", 0.0), ARC, "§8м «Серия»: fists/arc_deg 110 for the first two")
	check_eq(await _series_on(70.0), [false, false, true] as Array[bool], "§8м «Серия»: a creep at 70° - the third punch only")
	check_eq(await _series_on(100.0), [false, false, false] as Array[bool], "§8м «Серия»: at 100° none (half of 180 is 90)")
	check_eq(await _series_on(30.0), [true, true, true] as Array[bool], "control: at 30° all three")
	check(not await _dash_strike_on(70.0), "§8м «Серия»: the strike out of a dash 110° as it was - not at 70°")
	check(await _dash_strike_on(30.0), "control: the strike out of a dash at 30°")
	await finish()
	_gone()
	return true


## The seven off: meta/enabled 0 - as if nothing were bought; the reset - gone.
func test_the_seven_off_with_meta_enabled_0_and_the_reset() -> bool:
	_fresh(0, {&"armor": 4, &"servo": 3, &"pneumo": 2, &"series": 1, &"feed": 2, &"trail": 1, &"reorder": 1})
	await _setup(18080, {&"meta/enabled": 0.0})
	check_near(_max_armor(), 0.0, "§8м meta/enabled 0: no armour")
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м meta/enabled 0: the interval 0.28")
	check_near(Tuning.f(&"strike/solo_cooldown", 0.0), STRIKE_PAUSE, "§8м meta/enabled 0: the strike's pause 0.8")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "§8м meta/enabled 0: the third punch 110°")
	await finish()
	_fresh(0, {&"armor": 4, &"servo": 3, &"pneumo": 2, &"series": 1})
	await _setup(18081)
	check_near(_max_armor(), _armor_total(4), "control: «Броня» 4 laid: 20")
	check_near(Tuning.f(&"strike/solo_cooldown", 0.0), STRIKE_PAUSE / (1.0 + 3.0 * SERVO), "control: §8ящ.7 «Сервопривод» 3 on the strike's pause")
	check_near(Tuning.f(&"strike/solo_damage", 0.0), PNEUMO_DAMAGE[2], "control: «Пневмоудар» 2 laid")
	MetaPerks.reset()
	await _lay()
	check_near(_max_armor(), 0.0, "§8м the reset: no armour")
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м the reset: the interval 0.28")
	check_near(Tuning.f(&"strike/solo_cooldown", 0.0), STRIKE_PAUSE, "§8м the reset: the strike's pause 0.8")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "§8м the reset: the third punch 110°")
	await finish()
	_gone()
	return true


# --- 5: «Подпитка» -------------------------------------------------------------------------

## An enemy down: a creep spawned and killed.
func _down(scene: PackedScene = null) -> void:
	var enemy: Enemy = _placed(scene, _ahead(3.0, 90.0)) if scene != null else spawn(&"creep", _ahead(3.0, 90.0))
	await physics_frames(2)
	kill(enemy)
	await physics_frames(2)


## 5: every 15th enemy down a run heals 3 a step (6 at two), not past the most, the health
## only; a phantom of psychosis not counted (not a resident); meta/enabled 0 none.
func test_feed_every_15th_enemy() -> bool:
	_fresh(0, {&"feed": 1, &"armor": 1})
	await _setup(18090)
	await _refill()
	var max_hp := player.health.max_hp
	player.health.hp = max_hp - 20.0
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _blow(5.0, source)
	check_near(_armor(), ARMOR_1 - 5.0, "control: the armour 3")
	var counted := director.feed_kills()
	var heals := healed.size()
	for i in FEED_KILLS - 1:
		await _down()
	check_eq(director.feed_kills() - counted, FEED_KILLS - 1, "control: 14 down counted")
	check_eq(healed.size(), heals, "§8м.5 14 down: no heal")
	await _down(Phantom.scene(false))
	check_eq(director.feed_kills() - counted, FEED_KILLS - 1, "§8м.5 a phantom of psychosis not counted (not a resident, f8c3991)")
	check_eq(healed.size(), heals, "§8м.5 so no heal for it")
	await _down()
	check_eq(Array(healed.slice(heals)), [FEED_HEAL], "§8м.5 the 15th: +3 (Events.player_healed)")
	check_near(player.health.hp, max_hp - 20.0 + FEED_HEAL, "§8м.5 the health +3")
	check_near(_armor(), ARMOR_1 - 5.0, "§8м.2 the heal of «Подпитка» to the health only")
	MetaStore.set_steps(&"feed", 2)
	await _lay()
	player.health.hp = max_hp - 10.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(Array(healed.slice(heals)), [2.0 * FEED_HEAL], "§8м.5 «Подпитка» 2: the 30th +6")
	check_near(player.health.hp, max_hp - 10.0 + 2.0 * FEED_HEAL, "§8м.5 the health +6")
	player.health.hp = max_hp - 2.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(Array(healed.slice(heals)), [2.0], "§8м.5 the 45th: +6, not past the most - 2 healed")
	check_near(player.health.hp, max_hp, "§8м.5 the health at its most")
	kill(source)
	await finish()
	_fresh(0, {&"feed": 2})
	await _setup(18091, {&"meta/enabled": 0.0})
	player.health.hp = player.health.max_hp - 20.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(healed.size(), heals, "§8м.5 meta/enabled 0: the 15th heals nothing")
	await finish()
	_gone()
	return true


# --- 2, 5, 8: a tier walked -----------------------------------------------------------------

func _trail() -> MetaTrail:
	return director.trail()


func _strips() -> Array:
	var trail := _trail()
	if trail == null:
		return []
	return trail.strips()


## A dash along +X from the centre; the game time it ended.
func _dash() -> float:
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(1)
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	return clock.now


## 4: a dash leaves a teal strip 1.2 m wide along its way for 1 s; an enemy on it is half as
## fast for 1.5 s, not renewed though it stands on the strip while it lives; 2 s after
## that no new strip takes it; one 1.6 m off the way, an elite and the boss never; one that
## steps on the strip 0.7 s after the dash slowed, 1.2 s after not; each charge its strip.
func test_the_trail_slows_by_half_for_1_5_s() -> bool:
	_fresh(0, {&"trail": 1})
	await _setup(18120, {&"player/dash_charges": 2.0})
	var on_way := await _enemy(&"creep", _ahead(1.75))
	var aside := await _enemy(&"creep", _ahead(1.75) + Vector3.BACK * 1.6)
	var elite := await _enemy(&"creep", _ahead(1.0) + Vector3.FORWARD * 0.2, true)
	var late := await _enemy(&"creep", _ahead(4.0, 180.0))
	var later := await _enemy(&"creep", _ahead(4.0, 140.0))
	check(bool(elite.get(&"is_elite")), "control: an elite creep")
	var ended := await _dash()
	await physics_frames(1)
	check_eq(_strips().size(), 1, "§8м.4 the dash left a strip")
	if not _strips().is_empty():
		var strip: Node = _strips()[0]
		check_near(float(strip.get(&"width")), TRAIL_WIDTH, "§8м.4 its width 1.2 m")
		check_near(float(strip.get(&"life")), TRAIL_LIFE, "§8м.4 it lives 1 s")
		var colour: Color = (strip.get(&"material_override") as StandardMaterial3D).albedo_color
		check(Color(colour, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "§8м.4 teal, the hero's trace (§8г.15): %s" % colour)
	check(on_way.is_slowed() and is_equal_approx(on_way.pace() * WorldTime.of(on_way), TRAIL_SLOW), "§8м.4 the enemy on the way half as fast: %.2f" % (on_way.pace() * WorldTime.of(on_way)))
	check(not aside.is_slowed(), "§8м.4 one 1.6 m off the way: not (0.6 + its body 0.4)")
	check(not elite.is_slowed(), "§8м.4 no elite (f8c3991)")
	await game_seconds(0.7 - (clock.now - ended))
	late.global_position = _ahead(1.2)
	await physics_frames(3)
	check(late.is_slowed(), "§8м.4 one that steps on the strip 0.7 s after the dash: slowed")
	await game_seconds(1.2 - (clock.now - ended))
	later.global_position = _ahead(2.4)
	await physics_frames(3)
	check(not later.is_slowed(), "§8м.4 1.2 s after: the strip gone, not slowed")
	check(_strips().is_empty(), "§8м.4 the strip gone after 1 s")
	await game_seconds(1.25 - (clock.now - ended))
	check(on_way.is_slowed(), "§8м.4 1.25 s after the dash still slowed")
	await game_seconds(1.6 - (clock.now - ended))
	check(not on_way.is_slowed(), "§8м.4 1.6 s after: free - the strip it stood on did not renew it (f8c3991)")
	var trail := _trail()
	var free_in := trail.free_in(on_way) if trail != null else -1.0
	check(free_in > TRAIL_IMMUNE - 0.4 and free_in <= TRAIL_IMMUNE + 0.001, "§8м.4 2 s from the slow's end no new strip takes it: %.2f left" % free_in)
	await game_seconds(0.4)
	on_way.global_position = _ahead(1.75)
	await _dash()
	await physics_frames(2)
	check(not on_way.is_slowed(), "§8м.4 a new strip within those 2 s: not slowed")
	await game_seconds(2.2)
	on_way.global_position = _ahead(1.75)
	await _dash()
	await physics_frames(2)
	check(on_way.is_slowed(), "§8м.4 after them a new strip slows it again")
	# Each charge its strip.
	await game_seconds(1.5)
	await _dash()
	await _dash()
	await physics_frames(1)
	check_eq(_strips().size(), 2, "§8м.4 two dashes, two strips")
	# No boss.
	var boss: Node = load("res://enemies/boss.tscn").instantiate()
	var slows: Variant = MetaPerks.strip_slows(boss as Enemy) if trail != null else true
	check(not bool(slows), "§8м.4 no boss (f8c3991)")
	boss.free()
	for enemy: Enemy in [on_way, aside, elite, late, later]:
		kill(enemy)
	await finish()
	_fresh(0, {&"trail": 1})
	await _setup(18121, {&"meta/enabled": 0.0})
	await _dash()
	await physics_frames(1)
	check(_strips().is_empty(), "§8м meta/enabled 0: no strip")
	await finish()
	_gone()
	return true
