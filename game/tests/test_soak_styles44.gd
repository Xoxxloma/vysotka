## Rules §8яс.15 (task 44.5, «бот проходит ярус 1 каждым стилем»): the soak bot's
## choice of cards by the style it leads with (tests/soak/soak_styles.gd) - its own
## style's first, then the crossings with it, then the neutral ones, another
## style's last, each rank as offered; no style - as offered.
extends TestCase

const SOAK_STYLES := preload("res://tests/soak/soak_styles.gd")


func test_its_own_style_then_its_crossing_then_the_neutral() -> bool:
	# karepin heavy, keen_eye agile, dash_ram heavy + agile, serum neutral, clip shooter.
	var offered: Array[StringName] = [&"serum", &"clip", &"dash_ram", &"keen_eye", &"karepin"]
	check_eq(Styles.style_of(&"karepin"), Styles.HEAVY, "control: «Карепин» the heavyweight's")
	check(StyleCards.pair(&"dash_ram").has(Styles.AGILE), "control: «Наскок» a crossing with the agile")
	check_eq(SOAK_STYLES.by_style(offered, Styles.AGILE), [&"keen_eye", &"dash_ram", &"serum", &"clip", &"karepin"] as Array[StringName], "§8яс.15 the agile: its own, its crossing, the neutral, the rest as offered")
	check_eq(SOAK_STYLES.by_style(offered, Styles.HEAVY), [&"karepin", &"dash_ram", &"serum", &"clip", &"keen_eye"] as Array[StringName], "§8яс.15 the heavyweight")
	check_eq(SOAK_STYLES.by_style(offered, Styles.SHOOTER), [&"clip", &"serum", &"dash_ram", &"keen_eye", &"karepin"] as Array[StringName], "§8яс.15 the shooter: no crossing of its here - the neutral, then the rest")
	check_eq(SOAK_STYLES.by_style(offered, &""), offered, "no style: as offered (the first card)")
	return true


func test_augmentations_by_their_marks() -> bool:
	# wave heavy, kinetic agile, casing («Панцирь») neutral.
	var offered: Array[StringName] = [&"wave", &"casing", &"kinetic"]
	check_eq(SOAK_STYLES.by_style(offered, Styles.AGILE), [&"kinetic", &"casing", &"wave"] as Array[StringName], "§8яс.15 an augmentation of its own first")
	return true
