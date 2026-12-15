## Rules §8л.15 (task 44.6; the author delegated the shop to the lead with the
## critic; docs/catalog.md by the critic's catalog_shop.patch): the shelter's shop
## by style - the engineer's new prices, «Отдых» 60/130/280, «Броня» +15/+5/+5/+5;
## «Прицел» (the fists' crit chance), «Калибровка» (the modules' damage), «Прицельная
## планка» (their reach and width, tier 2) - shares added to the cards' knobs
## (crit/chance, module/damage_scale, module/reach_scale), upgrade/power never grows
## them; «Разрядник» 150 at once; «Манекен» out of the start's pool, sold at once for 150.
extends TestCase

const SOURCE := &"test_meta_shop44"
## The catalog's prices (§8л.15).
const PRICES: Dictionary[StringName, Array] = {
	&"rest": [60, 130, 280], &"fists": [50, 80, 180], &"cock": [85, 135, 300], &"long_dash": [65, 105],
	&"servo": [65, 95, 215], &"pneumo": [115, 170], &"series": [270], &"armor": [100, 140, 270, 540],
	&"mod_chain": [150], &"mod_decoy": [150], &"aim": [55, 85, 195], &"calibration": [75, 125, 285],
	&"sight_bar": [320],
}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	MetaPerks.clear()
	super()


func test_the_catalog_s_prices_lines_and_tiers() -> bool:
	for id: StringName in PRICES:
		var prices: Array = PRICES[id]
		for step in prices.size():
			check_eq(MetaPerks.price_of(id, step + 1), int(prices[step]), "§8л.15 «%s» step %d: %d" % [MetaPerks.DEFS[id][0], step + 1, prices[step]])
		check_eq(int(MetaPerks.DEFS[id][3]), prices.size(), "«%s» its steps" % MetaPerks.DEFS[id][0])
	check_eq(MetaPerks.line(&"aim", 1), "шанс крита кулаком +10 %", "«Прицел» 1")
	check_eq(MetaPerks.line(&"aim", 2), "шанс крита кулаком +5 %", "«Прицел» 2")
	check_eq(MetaPerks.line(&"calibration", 1), "урон модулей барабана +10 %", "«Калибровка» 1")
	check_eq(MetaPerks.line(&"calibration", 3), "урон модулей барабана +5 %", "«Калибровка» 3")
	check_eq(MetaPerks.line(&"sight_bar", 1), "дальность и ширина модулей +10 %", "«Прицельная планка»")
	check_eq(MetaPerks.line(&"mod_decoy", 1), "модуль в выборе аугментаций", "«Модуль «Манекен»»")
	check_eq(MetaPerks.line(&"armor", 2), "броня +4: серая полоска над здоровьем, полная на каждом отдыхе", "§8яц.5 «Броня» 2: +4")
	MetaStore.add_scrap(5000)
	for id: StringName in [&"mod_chain", &"mod_decoy", &"aim", &"calibration"]:
		check_eq(MetaPerks.state(id), MetaPerks.BUY, "«%s» sold at once" % MetaPerks.DEFS[id][0])
	check_eq(MetaPerks.state(&"sight_bar"), MetaPerks.LOCKED, "«Прицельная планка» from tier 2")
	MetaPerks.open_tier(2)
	check_eq(MetaPerks.state(&"sight_bar"), MetaPerks.BUY, "and sold there")
	var ids: Array = MetaPerks.ROWS[MetaPerks.ENGINEER]
	var last_now := -1
	for index in ids.size():
		if int(MetaPerks.DEFS[ids[index]][2]) == 1:
			last_now = index
	for index in last_now + 1:
		check_eq(int(MetaPerks.DEFS[ids[index]][2]), 1, "§8м.1 the rows sold at once first: «%s»" % MetaPerks.DEFS[ids[index]][0])
	return true


## §8яц.5 (task 59.6, the author's numbers): 8, then +4 a step - 20 on four.
func test_the_armour_8_then_4() -> bool:
	for steps in [1, 2, 3, 4]:
		MetaStore.set_steps(&"armor", steps)
		MetaPerks.apply()
		check_near(Tuning.f(&"player/max_armor", 0.0), 8.0 + 4.0 * (steps - 1), "§8яц.5 «Броня» %d" % steps)
	return true


func test_the_decoy_bought_into_the_pool() -> bool:
	check(not MetaPerks.augment_pool().has(&"decoy"), "§8л.15 «Манекен» not at the start")
	check(MetaPerks.augment_pool().has(&"wave") and MetaPerks.augment_pool().has(&"lunge") and MetaPerks.augment_pool().has(&"stun"), "control: «Импульс», «Стриж», «Помеха» at the start")
	MetaStore.add_scrap(150)
	check(MetaPerks.buy(&"mod_decoy"), "bought for 150")
	check(MetaPerks.augment_pool().has(&"decoy"), "and in the pool")
	MetaStore.add_scrap(150)
	check(MetaPerks.buy(&"mod_chain"), "«Разрядник» at once for 150")
	check(MetaPerks.augment_pool().has(&"chain"), "in the pool")
	return true


func test_the_three_add_to_the_cards_knobs() -> bool:
	# A card's own share on the same knob («Глазомер», «Калибр», «Дальнобой»): the sums.
	Tuning.add_modifier(SOURCE, MetaPerks.CRIT, Tuning.Op.ADD, 0.15)
	Tuning.add_modifier(SOURCE, MetaPerks.MODULE_DAMAGE, Tuning.Op.ADD, 0.2)
	Tuning.add_modifier(SOURCE, MetaPerks.MODULE_REACH, Tuning.Op.ADD, 0.15)
	MetaStore.set_steps(&"aim", 3)
	MetaStore.set_steps(&"calibration", 3)
	MetaStore.set_steps(&"sight_bar", 1)
	for power: float in [1.0, 1.5]:
		Tuning.add_modifier(&"test_meta_shop44_power", Upgrades.POWER, Tuning.Op.SET, power)
		MetaPerks.apply()
		check_near(Tuning.f(MetaPerks.CRIT, 0.0), 0.15 + 0.2, "§8л.15 «Прицел» 3 +0.20 with the card's 0.15 (power %s)" % power)
		check_near(Tuning.f(MetaPerks.MODULE_DAMAGE, 1.0), 1.0 + 0.2 + 0.2, "«Калибровка» 3 +0.20 with the card's 0.20")
		check_near(Tuning.f(MetaPerks.MODULE_REACH, 1.0), 1.0 + 0.15 + 0.1, "«Прицельная планка» +0.10 with the card's 0.15")
		Tuning.remove_modifiers(&"test_meta_shop44_power")
	return true
