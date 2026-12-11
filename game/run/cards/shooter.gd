## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the shooter's cards - dev3 (game-developer-3)'s.
## The contract: StyleCards. A row's text the catalog's line in the game, word for
## word, till line() builds it from the knobs.
## The rung ("rung": true): never offered, it comes with the style's third card;
## the power never grows it (the catalog).
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"caliber", "title": "Накал Корчатова", "style": &"shooter", "times": 2,
		"text": "урон модулей барабана +20%"},
	{"id": &"clip", "title": "Конденсатор", "style": &"shooter", "times": 1,
		"text": "+1 заряд барабана: второй копится своей перезарядкой"},
	{"id": &"long_range", "title": "Дальнобой", "style": &"shooter", "times": 1,
		"text": "дальность и ширина модулей +15%"},
	{"id": &"bolt", "title": "Барабанная дробь", "style": &"shooter", "times": 1,
		"text": "каждый выстрел ускоряет перезарядку на 5%, до 3 раз подряд; сброс, если 8 с без выстрела"},
	{"id": &"recoil", "title": "Отдача", "style": &"shooter", "times": 1,
		"text": "выстрел отталкивает всех в 2 м от героя"},
	{"id": &"cover", "title": "Периметр", "style": &"shooter", "times": 1,
		"text": "пока ближайший враг дальше 4 м, входящий урон −40%"},
	{"id": &"belt", "title": "Пулемётная лента", "style": &"shooter", "times": 1, "rung": true,
		"text": "перезарядка барабана −20%; перед каждым выстрелом барабан крутится рулеткой: стреляющие каморы и заряженная проклятая; курок и проворот не работают; психоз за выстрел ×0,4"},
]
## Its chambers (ModuleDb's PASSIVE_ROWS, "step" 2): their style.
const AUGMENTS: Dictionary[StringName, StringName] = {&"doubler": &"shooter", &"ricochet": &"shooter"}
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column: the matrix's ÷ 1.5 by
## the gain, POWERED); the whole ones (charges, stacks) and the rung's never grow.
## The flags (bolt/on, recoil/on, cover/on, belt/on, clip/spare) the cards set
## (apply); ShooterEffects reads them in the fight; module/damage_scale and
## module/reach_scale the drum's modules' (the shop's purchases add there too).
const TUNING: Dictionary[StringName, float] = {
	## Matrix 3.1 (the lead): +15 % in the game.
	&"upgrade/caliber": 0.1,
	&"upgrade/long_range": 0.1,
	&"upgrade/bolt": 1.0 - 0.05 / 1.5,
	&"upgrade/cover": 1.0 - 0.4 / 1.5,
	&"module/damage_scale": 1.0,
	&"module/reach_scale": 1.0,
	&"clip/charges": 1.0,
	&"clip/spare": 0.0,
	&"bolt/on": 0.0,
	&"bolt/stacks": 3.0,
	&"bolt/reset_sec": 8.0,
	&"recoil/on": 0.0,
	&"recoil/radius": 2.0,
	## The lead: 8 m/s.
	&"recoil/speed": 8.0,
	&"cover/on": 0.0,
	&"cover/distance": 4.0,
	&"belt/on": 0.0,
	&"belt/reload": 0.8,
	&"belt/psychosis": 0.4,
	## «Дублёр»: every this many modules fired (the lead: misfires and the cursed not),
	## at this share, this late.
	&"doubler/every": 4.0,
	&"doubler/scale": 0.5,
	&"doubler/delay": 0.5,
	## «Рикошет»: the nearest to the one killed within this (the lead: as the chain's jump), at this share.
	&"ricochet/radius": 5.0,
	&"ricochet/scale": 0.5,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/caliber": Upgrades.Gain.ADD, &"upgrade/long_range": Upgrades.Gain.ADD,
	&"upgrade/bolt": Upgrades.Gain.DOWN, &"upgrade/cover": Upgrades.Gain.DOWN,
}
const DAMAGE_KEY := &"module/damage_scale"
const REACH_KEY := &"module/reach_scale"
## The cards whose effect is a flag ShooterEffects reads.
const FLAGS: Dictionary[StringName, StringName] = {&"bolt": &"bolt/on", &"recoil": &"recoil/on", &"cover": &"cover/on"}


## The card's line by its knobs (the catalog's word for word: at power 1.5 its «в
## игре», at 1 its «сила 1»).
static func line(id: StringName) -> String:
	match id:
		&"caliber":
			return "урон модулей барабана +%d%%" % Upgrades._percent(Upgrades.powered(&"upgrade/caliber"))
		&"clip":
			return "+%d заряд барабана: второй копится своей перезарядкой" % roundi(Upgrades.tuned(&"clip/charges"))
		&"long_range":
			return "дальность и ширина модулей +%d%%" % Upgrades._percent(Upgrades.powered(&"upgrade/long_range"))
		&"bolt":
			return "каждый выстрел ускоряет перезарядку на %d%%, до %d раз подряд; сброс, если %s с без выстрела" % [
				Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/bolt")), roundi(Upgrades.tuned(&"bolt/stacks")),
				Upgrades._metres(Upgrades.tuned(&"bolt/reset_sec"))]
		&"recoil":
			return "выстрел отталкивает всех в %s м от героя" % Upgrades._metres(Upgrades.tuned(&"recoil/radius"))
		&"cover":
			return "пока ближайший враг дальше %s м, входящий урон −%d%%" % [
				Upgrades._metres(Upgrades.tuned(&"cover/distance")), Upgrades._percent(1.0 - Upgrades.powered(&"upgrade/cover"))]
		&"belt":
			return ("перезарядка барабана −%d%%; перед каждым выстрелом барабан крутится рулеткой: стреляющие каморы и заряженная проклятая; курок и проворот не работают; психоз за выстрел ×%s"
				% [Upgrades._percent(1.0 - Upgrades.tuned(&"belt/reload")), Upgrades._metres(Upgrades.tuned(&"belt/psychosis"))])
	return ""


## Its cards' modifiers (Upgrades.apply's `add`): «Накал Корчатова» and «Дальнобой» on the
## modules' scales, the flags, «Конденсатор»'s charges; «Лента» (the rung) the drum's
## recharge and a shot's psychosis (§8яс.12; with «Рулетка» the recharges multiply).
static func apply(taken: Dictionary, add: Callable) -> void:
	var caliber := int(taken.get(&"caliber", 0))
	if caliber > 0:
		add.call(DAMAGE_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/caliber") * caliber)
	var reach := int(taken.get(&"long_range", 0))
	if reach > 0:
		add.call(REACH_KEY, Tuning.Op.ADD, Upgrades.powered(&"upgrade/long_range") * reach)
	for id: StringName in FLAGS:
		if int(taken.get(id, 0)) > 0:
			add.call(FLAGS[id], Tuning.Op.SET, 1.0)
	var clip := int(taken.get(&"clip", 0))
	if clip > 0:
		add.call(&"clip/spare", Tuning.Op.SET, float(roundi(Upgrades.tuned(&"clip/charges")) * clip))
	if int(taken.get(&"belt", 0)) > 0:
		add.call(&"belt/on", Tuning.Op.SET, 1.0)
		add.call(&"drum/cooldown", Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/reload"), 0.0))
		for key: StringName in [&"psychosis/shot", &"psychosis/shot_handmade"]:
			add.call(key, Tuning.Op.MUL, maxf(Upgrades.tuned(&"belt/psychosis"), 0.0))


## What a card does to the run as it is taken (Styles.take, step 2): nothing of these.
static func on_take(_run: RunState, _id: StringName) -> void:
	pass
