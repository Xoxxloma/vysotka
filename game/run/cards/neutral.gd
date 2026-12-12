## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; docs/catalog.md): the neutral cards - dev1 (game-developer)'s.
## The contract: StyleCards.
##   «Старьёвщик» - all the scrap the hero gets in a run +`reward/scavenger` of it (the
##     director's _add_scrap: the rooms' rewards, the ones picked up, the events,
##     the modules scrapped; its fraction carried to the next, RunState.scavenger_carry).
##   «Заявка» - the leading style's two places in the next two choices of upgrades
##     and augmentations (run.request_left, Styles.leading_slots; a reroll the same choice).
##     Task 45.1 (the author: «странная карта, будто баг»): in a choice only once a
##     style leads, its name on the card (Styles.held_back, Styles.marked); never a gift.
extends RefCounted

const ROWS: Array[Dictionary] = [
	{"id": &"scavenger", "title": "Старьёвщик", "style": &"", "times": 1,
		"text": "лом за комнату +20%"},
	{"id": &"request", "title": "Заявка", "style": &"", "times": 1,
		"text": "следующие 2 выбора — по 2 карты ведущего стиля"},
	# Rules §8яу.28 (task 50; the author's name for «Доработка»): one taken card a
	# rarity step up, picked on the taken cards' screen as «Перемена»'s (the director's
	# refine_choices / refine_upgrade; no rarity of its own).
	{"id": &"refine", "title": "Модернизация", "style": &"", "times": 1,
		"text": "одна взятая карта — на ступень редкости выше"},
]
## Its knobs at upgrade/power 1 (the catalog's «сила 1» column); POWERED: their
## Upgrades.Gain (a whole one - charges, blows - none, or WHOLE).
const TUNING: Dictionary[StringName, float] = {
	## «Старьёвщик»: the scrap more, a share (+20 % in the game).
	&"upgrade/scavenger": 0.2 / 1.5,
	## «Заявка»: the choices with two cards of the leading style.
	&"upgrade/request_choices": 2.0,
}
const POWERED: Dictionary[StringName, int] = {
	&"upgrade/scavenger": Upgrades.Gain.ADD,
}


## The card's line by its knobs: the catalog's «в игре» at power 1.5, «сила 1» at 1.
static func line(id: StringName) -> String:
	match id:
		&"scavenger":
			return "лом за комнату +%d%%" % Upgrades._percent(Upgrades.powered(&"upgrade/scavenger"))
		&"request":
			return request_line()
	return ""


## «Заявка»'s line: in a choice `style` the leading style's name («стиля «Ловкач»»,
## task 45.1); "" the catalog's, «ведущего стиля».
static func request_line(style: String = "") -> String:
	var choices := roundi(Upgrades.tuned(&"upgrade/request_choices"))
	var few := choices % 10 >= 2 and choices % 10 <= 4 and not (choices % 100 >= 12 and choices % 100 <= 14)
	var next := "следующий выбор" if choices == 1 else "следующие %d %s" % [choices, "выбора" if few else "выборов"]
	return "%s — по 2 карты %s" % [next, "стиля «%s»" % style if not style.is_empty() else "ведущего стиля"]


## Its cards' modifiers on the knobs (Upgrades.apply's `add`: key, op, value).
static func apply(taken: Dictionary, add: Callable) -> void:
	if int(taken.get(&"scavenger", 0)) > 0:
		add.call(&"reward/scavenger", Tuning.Op.SET, Upgrades.powered(&"upgrade/scavenger"))


## What a card does to the run as it is taken (Styles.take, step 2): «Заявка» -
## its choices to come.
static func on_take(run: RunState, id: StringName) -> void:
	if id == &"request" and run != null:
		run.request_left = roundi(Upgrades.tuned(&"upgrade/request_choices"))
