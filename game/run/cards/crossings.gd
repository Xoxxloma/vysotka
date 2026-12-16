## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the crossings' cards - dev2 (game-developer2)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## A crossing comes into a choice of upgrades when the hero holds two cards of
## each of its pair (Styles.open_crossings), once on a place of its own; it counts
## to no style; the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"dash_ram", "title": "Наскок", "style": &"", "times": 1, "pair": [&"heavy", &"agile"],
		"text": "удар из рывка отбрасывает, как сильный удар: 17 м/с, во врагов и в опасности"},
	{"id": &"armored", "title": "Вездеход", "style": &"", "times": 1, "pair": [&"heavy", &"agile"],
		"text": "+1 заряд рывка и +25 к максимуму здоровья"},
	{"id": &"spark", "title": "Искра", "style": &"", "times": 1, "pair": [&"agile", &"shooter"],
		"text": "крит снимает 0,4 с перезарядки барабана"},
	{"id": &"execute", "title": "Добивание", "style": &"", "times": 1, "pair": [&"agile", &"shooter"],
		"text": "удар по оглушённому — всегда крит"},
	{"id": &"buckshot", "title": "Картечь", "style": &"", "times": 1, "pair": [&"heavy", &"shooter"],
		"text": "выстрел в упор, до 2 м, ещё и бьёт по кругу 3 м вокруг героя: урон и отброс заряженного сильного удара"},
	{"id": &"breach", "title": "Пробой", "style": &"", "times": 1, "pair": [&"heavy", &"shooter"],
		"text": "2 с после выстрела удар кулаком бьёт броню и щит, как выстрел"},
	# Rules §8яу.20 (task 50): the fourth style's six (the author's names; PsychEffects acts).
	{"id": &"berserk", "title": "Инерция", "style": &"", "times": 1, "pair": [&"heavy", &"psych"],
		"text": "на психозе 60 и выше удар по герою не срывает замах сильного удара"},
	{"id": &"straitjacket", "title": "Центрифуга", "style": &"", "times": 1, "pair": [&"heavy", &"psych"],
		"text": "срыв отбрасывает всех в 5 м на 16 м/с — во врагов и в опасности"},
	{"id": &"tremor", "title": "Тремор", "style": &"", "times": 1, "pair": [&"agile", &"psych"],
		"text": "шанс крита кулаком +1% за каждые 4 единицы психоза выше кобальта"},
	{"id": &"mania", "title": "Вечный двигатель", "style": &"", "times": 1, "pair": [&"agile", &"psych"],
		"text": "на психозе 60 и выше рывок ранит всех на пути на 15 и перезаряжается вдвое быстрее"},
	{"id": &"overheat", "title": "Шунт", "style": &"", "times": 1, "pair": [&"shooter", &"psych"],
		"text": "в срыве барабан стреляет, но заряжается вдвое медленнее"},
	{"id": &"double_count", "title": "Больше хрома", "style": &"", "times": 1, "pair": [&"shooter", &"psych"],
		"text": "на «Пулемётной ленте» перепрошитые каморы выпадают вдвое чаще"},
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


## The card's line by its knobs ("": the row's text - StyleCards.line).
static func line(id: StringName) -> String:
	if id == &"dash_ram":
		# Task 66: the strong strike's push as it is (the loop's solo blow 17, Strike.push).
		return "удар из рывка отбрасывает, как сильный удар: %d м/с, во врагов и в опасности" % roundi(Strike.push())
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


## What a card does to the run as it is taken (Styles.take, step 2).
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
