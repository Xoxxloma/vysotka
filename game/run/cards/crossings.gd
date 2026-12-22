## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the crossings' cards - dev2 (game-developer2)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## A crossing comes into a choice of upgrades when the hero holds two cards of
## each of its pair (Styles.open_crossings), once on a place of its own; it counts
## to no style; the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"dash_ram", "title": "Наскок", "style": &"", "pair": [&"heavy", &"agile"],
		"text": "Удар из рывка отбрасывает, как сильный удар: 17 м/с — во врагов и в опасности."},
	{"id": &"armored", "title": "Вездеход", "style": &"", "pair": [&"heavy", &"agile"],
		"text": "+1 заряд рывка. Максимум здоровья +25."},
	{"id": &"spark", "title": "Искра", "style": &"", "pair": [&"agile", &"shooter"],
		"text": "Крит снимает 0,4 с перезарядки барабана."},
	{"id": &"execute", "title": "Добивание", "style": &"", "pair": [&"agile", &"shooter"],
		"text": "Удар по оглушённому — всегда крит."},
	{"id": &"buckshot", "title": "Картечь", "style": &"", "pair": [&"heavy", &"shooter"],
		"text": "Выстрел бьёт и всех в 3 м вокруг: 30 урона, отброс 17 м/с. Если враг ближе 2 м."},
	{"id": &"breach", "title": "Пробой", "style": &"", "pair": [&"heavy", &"shooter"],
		"text": "Кулак ломает броню и щит, как выстрел. 2 с после выстрела."},
	# Rules §8яу.20 (task 50): the fourth style's six (the author's names; PsychEffects acts).
	{"id": &"berserk", "title": "Инерция", "style": &"", "pair": [&"heavy", &"psych"],
		"text": "Удар по герою не сбивает замах сильного удара. При психозе от 60."},
	{"id": &"straitjacket", "title": "Центрифуга", "style": &"", "pair": [&"heavy", &"psych"],
		"text": "Срыв отбрасывает всех в 5 м на 16 м/с — во врагов и в опасности."},
	{"id": &"tremor", "title": "Тремор", "style": &"", "pair": [&"agile", &"psych"],
		"text": "Чем выше психоз, тем чаще крит: +1% за каждые 4 над кобальтом."},
	{"id": &"mania", "title": "Вечный двигатель", "style": &"", "pair": [&"agile", &"psych"],
		"text": "Рывок ранит всех на пути на 15 и заряжается вдвое быстрее. При психозе от 60."},
	{"id": &"overheat", "title": "Шунт", "style": &"", "pair": [&"shooter", &"psych"],
		"text": "Барабан стреляет и в срыве, только заряжается там вдвое медленнее."},
	{"id": &"double_count", "title": "Больше хрома", "style": &"", "pair": [&"shooter", &"psych"],
		"text": "С «Пулемётной лентой» перепрошитые каморы выпадают вдвое чаще."},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
## «Вездеход»: its dash charge and health; «Искра»: the drum's seconds a crit cuts.
const TUNING: Dictionary[StringName, float] = {
	&"upgrade/armored_dash": 1.0,
	&"upgrade/armored_hp": 25.0,
	&"upgrade/spark": 0.4,
	## «Тремор» (§8яу.20): the crit chance a unit over the floor (+1 % for 4).
	&"upgrade/tremor": 0.0025,
	## «Больше хрома» (task 53: «Эксцентрик» renamed, the author's word): the
	## overclocked chambers' weight in the belt's draw × this.
	&"upgrade/double_count": 2.0,
}
const POWERED: Dictionary[StringName, int] = {}
const SHOOTER := preload("res://run/cards/shooter.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")
const STYLE_EFFECTS := preload("res://run/style_effects.gd")


## The card's line by its knobs ("": the row's text - StyleCards.line).
static func line(id: StringName) -> String:
	if id == &"dash_ram":
		# Task 66: the strong strike's push as it is (the loop's solo blow 17, Strike.push).
		return "Удар из рывка отбрасывает, как сильный удар: %d м/с — во врагов и в опасности." % roundi(Strike.push())
	if id == &"double_count" and WHEEL.is_on():
		# Task 67: under the wheel its own deed - the click's.
		return "С «Пулемётной лентой» вертушка стоит на перепрошитой каморе %s дольше." % SHOOTER.times_word(Upgrades.tuned(&"upgrade/double_count"))
	if id == &"buckshot":
		# Task 67: the strong strike's blow as it is now (the loop's solo one, the fists' scale in it).
		return "Выстрел бьёт и всех в %s м вокруг: %d урона, отброс %d м/с. Если враг ближе %s м." % [
			Strings.decimal(STYLE_EFFECTS.tuned(&"style/buckshot_radius")), roundi(STYLE_EFFECTS.buckshot_damage()),
			roundi(Strike.push()), Strings.decimal(STYLE_EFFECTS.tuned(&"style/buckshot_near"))]
	return ""


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value): the
## switches of StyleEffects («Наскок», «Искра», «Картечь», «Пробой») and the
## crit's («Добивание»); «Вездеход»'s charge and health.
static func apply(taken: Dictionary, add: Callable) -> void:
	var has := func(id: StringName) -> bool: return int(taken.get(id, 0)) > 0
	if has.call(&"dash_ram"):
		add.call(&"style/dash_ram", Tuning.Op.SET, 1.0)
	if has.call(&"armored"):
		add.call(&"player/dash_charges", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/armored_dash"))
		add.call(&"player/max_hp", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/armored_hp"))
	if has.call(&"spark"):
		add.call(&"style/spark", Tuning.Op.SET, Upgrades.tuned(&"upgrade/spark"))
	if has.call(&"execute"):
		add.call(&"crit/stunned", Tuning.Op.SET, 1.0)
	if has.call(&"buckshot"):
		add.call(&"style/buckshot", Tuning.Op.SET, 1.0)
	if has.call(&"breach"):
		add.call(&"style/breach", Tuning.Op.SET, 1.0)
	# §8яу.20: the fourth style's - switches (PsychEffects', Strike's, the drum's); «Больше хрома» the draw's weight.
	var switches := {&"berserk": &"strike/berserk", &"straitjacket": &"psy/straitjacket", &"mania": &"psy/mania", &"overheat": &"drum/overheat"}
	for id: StringName in switches:
		if has.call(id):
			add.call(switches[id], Tuning.Op.SET, 1.0)
	if has.call(&"tremor"):
		add.call(&"psy/crit_per", Tuning.Op.ADD, Upgrades.tuned(&"upgrade/tremor"))
	if has.call(&"double_count"):
		add.call(&"decree/roulette_overclock_weight", Tuning.Op.MUL, Upgrades.tuned(&"upgrade/double_count"))
		# Task 67: under the wheel (no roulette on F) - with the belt the wheel stands on an
		# overclocked chamber this many times as long.
		if has.call(&"belt"):
			add.call(&"drum/wheel_overclock_hold", Tuning.Op.MUL, Upgrades.tuned(&"upgrade/double_count"))


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
