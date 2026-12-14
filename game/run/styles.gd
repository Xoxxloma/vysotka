## Rules §8яс (task 44.5, step 1; the author 10 Dec: «нужно думать над типичными
## стилями»; docs/tasks/44_styles.md, the matrix 44_matrix.html): the styles of the
## run's cards - Тяжеловес, Ловкач, Стрелок and (§8яу.17, task 50) Псих; the player's
## names the author's (task 50, «Имена стилей»): NAMES, one place. Each upgrade,
## augmentation and teacher's perk carries its style mark as data here (a boss's
## trophy none since §8яф.5, task 55: it counts to no style and brings no rung)
## (STYLE_OF - docs/catalog.md's «Стили» word for word; the neutral ones none; the
## psychosis ones Псих's since §8яу.17). The cards taken
## (RunState.cards_taken, in order) make the leading style: most of them, a tie to
## the one taken last, none before the first. With `upgrade/styles` 1 every choice
## of upgrades and of augmentations (not the boss's container) holds one card of
## it while the pool has one (draw_one); a card says its style and how many of it
## are taken, «Стрелок 2/3» («Стрелок 3» from the third: step 1 has no rung). 0:
## the choices as before §8яс, no marks (the tests pin it).
## Step 2 (§8яс.10-15, `upgrade/styles_step` 2; the tests pin 1): the new cards
## (StyleCards' tables) in the pools, a style's rung coming by itself with its third
## card (take), the crossings in a choice of upgrades at 2 + 2 (open_crossings: once
## on a place of their own, then in the bag; they count to no style), «Заявка» two
## leading places in the next two choices (leading_slots).
class_name Styles
extends RefCounted

const HEAVY := &"heavy"
const AGILE := &"agile"
const SHOOTER := &"shooter"
## Rules §8яу.17 (task 50): the fourth, its strength the psychosis over the floor.
const PSYCH := &"psych"
const ORDER: Array[StringName] = [HEAVY, AGILE, SHOOTER, PSYCH]
## The player's names (the author, task 50: «Тяжеловес / Проныра / Стрелок / Любитель
## хрома»; the codes and the rules' working words stay) and their genitive (a rung's line).
const NAMES: Dictionary[StringName, String] = {HEAVY: "Тяжеловес", AGILE: "Проныра", SHOOTER: "Стрелок", PSYCH: "Любитель хрома"}
const GENITIVE: Dictionary[StringName, String] = {HEAVY: "Тяжеловеса", AGILE: "Проныры", SHOOTER: "Стрелка", PSYCH: "Любителя хрома"}
## «Заявка» (cards/neutral.gd, dev1's): two places of the leading style in the next choices.
const REQUEST := &"request"
const NEUTRAL := preload("res://run/cards/neutral.gd")
## The cards of a style its path counts to (its rung at step 2).
const STEP := 3
const KEY := &"upgrade/styles"
const STEP_KEY := &"upgrade/styles_step"
const TUNING: Dictionary[StringName, float] = {KEY: 1.0, STEP_KEY: 1.0}
## The record's word for a crossing taken (§8яс: it counts to no style).
const CROSSING := &"crossing"

## The marks (docs/catalog.md, «Стили»; a3958667 with the critic's review 0fb311a1:
## «Помеха» the shooter's, «Манекен» the agile's, «Керогаз» the heavyweight's, «Панцирь»
## neutral). Not here: the neutral ones (serum, thrust, nanorem, servo; casing,
## slowtime, screen; dezhurny, peremena). §8яу.17: the psychosis ones Псих's.
const STYLE_OF: Dictionary[StringName, StringName] = {
	# Тяжеловес: upgrades, augmentations, the teacher's perk.
	&"karepin": HEAVY, &"windup": HEAVY, &"hydraulics": HEAVY, &"damper": HEAVY,
	&"wave": HEAVY, &"arson": HEAVY, &"harpoon": HEAVY, &"chapaev": HEAVY, &"utilizer": HEAVY, &"thorns": HEAVY,
	&"shpargalka": HEAVY,
	# Ловкач.
	&"reflex": AGILE, &"synapse": AGILE, &"tupolin": AGILE, &"chronotrail": AGILE, &"hard_landing": AGILE,
	&"lunge": AGILE, &"decoy": AGILE, &"kinetic": AGILE, &"nozzle": AGILE, &"counter": AGILE,
	# Стрелок.
	&"tsiatim": SHOOTER, &"recuperator": SHOOTER,
	&"chain": SHOOTER, &"stun": SHOOTER, &"rail": SHOOTER, &"five_year": SHOOTER,
	&"otlichnik": SHOOTER,
	# Псих (§8яу.17, 19): the old psychosis cards, its augmentations, the teacher's perk.
	&"nobrakes": PSYCH, &"n7": PSYCH,
	&"heartburst": PSYCH, &"white_noise": PSYCH, &"neverov_break": PSYCH, &"vent": PSYCH, &"whisper": PSYCH,
	&"konspekt": PSYCH,
}


static func on() -> bool:
	return Tuning.f(KEY, TUNING[KEY]) >= 0.5


## §8яс.14: the step of the styles - 1 the marks and the choices; 2 the new cards,
## the rungs, the crossings, no caps (TierRewards).
static func step() -> int:
	return 2 if Tuning.f(STEP_KEY, TUNING[STEP_KEY]) >= 1.5 else 1


## The style of card `id`, &"" for a neutral one or a crossing.
static func style_of(id: StringName) -> StringName:
	return STYLE_OF.get(id, StyleCards.style_of(id))


## The record's style of card `id`: its style, CROSSING for a crossing, "" for none.
static func log_style(id: StringName) -> String:
	return String(CROSSING) if StyleCards.crossings().has(id) else String(style_of(id))


## The cards of each style among `ids` (all four keys).
static func count(ids: Array[StringName]) -> Dictionary:
	var out := {HEAVY: 0, AGILE: 0, SHOOTER: 0, PSYCH: 0}
	for id in ids:
		var style := style_of(id)
		if style != &"":
			out[style] = int(out[style]) + 1
	return out


## §8яс.3: the leading style of `ids` (taken in this order) - the most cards; a tie
## to the style of the one taken last; &"" before the first.
static func leading_of(ids: Array[StringName]) -> StringName:
	var counts := count(ids)
	var most := 0
	for style: StringName in ORDER:
		most = maxi(most, int(counts[style]))
	if most == 0:
		return &""
	for index in range(ids.size() - 1, -1, -1):
		var style := style_of(ids[index])
		if style != &"" and int(counts[style]) == most:
			return style
	return &""


## The run's leading style now; &"" with `upgrade/styles` 0 (no choice changes).
static func leading(run: RunState) -> StringName:
	if run == null or not on():
		return &""
	return leading_of(run.cards_taken)


## Card `id` chosen in `run` (an upgrade, a teacher's perk, an augmentation; a boss's
## trophy is no card of the styles, §8яф.5 - the director does not call this for one):
## its place in the order, its style or none. §8яс.3 (0fb311a1): the drum's starting
## module and a gift with no choice («Фора», the queue's) none of it - not chosen.
## Step 2: its table's on_take; a choice spends one of «Заявка»'s; the style's rung
## the third card of it brings - returned (&"" none; the director grants it).
static func take(run: RunState, id: StringName) -> StringName:
	if run == null or id == &"":
		return &""
	run.cards_taken.append(id)
	if step() < 2:
		return &""
	run.request_left = maxi(run.request_left - 1, 0)
	StyleCards.on_take(run, id)
	var style := style_of(id)
	var rung := StyleCards.rung_of(style)
	if style == &"" or rung == &"" or int(run.upgrades.get(rung, 0)) > 0:
		return &""
	return rung if int(count(run.cards_taken)[style]) >= STEP else &""


## §8яс.11: the crossings open in `run` - two cards of each of its pair taken, not
## taken itself; none below step 2.
static func open_crossings(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or step() < 2:
		return out
	var counts := count(run.cards_taken)
	for id in StyleCards.crossings():
		var both: Array = StyleCards.pair(id)
		if int(run.upgrades.get(id, 0)) <= 0 and int(counts.get(both[0], 0)) >= 2 and int(counts.get(both[1], 0)) >= 2:
			out.append(id)
	return out


## The lead: an open crossing's place of its own - once, in the next choice of
## upgrades (then in the bag as any); &"" none due.
static func crossing_due(run: RunState) -> StringName:
	for id in open_crossings(run):
		if not run.crossings_shown.has(id):
			return id
	return &""


## Task 45.1 (the author: «странная карта, будто баг»): the cards a draw in `run`
## holds back - «Заявка» while no style leads (§8яс.3: before the first card of
## one; it names that style), and from a gift (`gift`: «Фора», the queue's - not
## chosen, it would do nothing: no Styles.take).
static func held_back(run: RunState, gift: bool = false) -> Array[StringName]:
	var out: Array[StringName] = []
	if gift or leading(run) == &"":
		out.append(REQUEST)
	return out


## §8яс («Заявка», dev1's): the leading style's places in a choice - 2 while it lasts.
static func leading_slots(run: RunState) -> int:
	return 2 if run != null and step() >= 2 and run.request_left > 0 else 1


## A choice of upgrades in `run` by `rng` (Upgrades.draw with all the styles have):
## the teacher's perks `perks` and the open crossings in the bag, the leading
## style's places, a due crossing's place (marked shown), `exclude` and held_back out.
static func draw_upgrades(run: RunState, rng: RandomNumberGenerator, perks: Array[StringName] = [], exclude: Array[StringName] = []) -> Array[StringName]:
	var extras: Array[StringName] = perks.duplicate()
	extras.append_array(open_crossings(run))
	var due := crossing_due(run)
	var out := exclude.duplicate()
	out.append_array(held_back(run))
	var ids := Upgrades.draw(run.upgrades, rng, extras, out, leading(run), leading_slots(run), due)
	if due != &"" and ids.has(due):
		run.crossings_shown.append(due)
	return ids


## §8яс.4-5: one card of `style` out of `bag` (taken out of it), drawn by `rng`;
## &"" - and no draw - with no style or none of it in the bag.
static func draw_one(bag: Array[StringName], style: StringName, rng: RandomNumberGenerator) -> StringName:
	if style == &"":
		return &""
	var of_style: Array[StringName] = []
	for id in bag:
		if style_of(id) == style:
			of_style.append(id)
	if of_style.is_empty():
		return &""
	var picked := of_style[rng.randi_range(0, of_style.size() - 1)]
	bag.erase(picked)
	return picked


## §8яс.2: what card `id` says of its style in `run` - «Стрелок 2/3», «Стрелок 3»
## from the third; "" off, or for a card of none.
static func label(id: StringName, run: RunState) -> String:
	var style := style_of(id)
	if not on() or style == &"" or run == null:
		return ""
	var taken := int(count(run.cards_taken)[style])
	if taken >= STEP:
		return "%s %d" % [NAMES[style], taken]
	return "%s %d/%d" % [NAMES[style], taken, STEP]


## `card` (CardChoiceScreen's dictionary) with its «style» line in `run` when it has
## one; «Заявка»'s line with the leading style's name (task 45.1).
static func marked(card: Dictionary, run: RunState) -> Dictionary:
	var id := StringName(card.get("id", &""))
	var text := label(id, run)
	var lead := leading(run) if id == REQUEST else &""
	if text.is_empty() and lead == &"":
		return card
	var out := card.duplicate()
	if not text.is_empty():
		out["style"] = text
	if lead != &"":
		out["line"] = NEUTRAL.request_line(NAMES[lead])
	return out


## The first boss's room begun (Events.tier_room_started, its `info`): the cards
## taken by then marked (summary's leading at the first boss).
static func at_boss_room(run: RunState, info: Dictionary) -> void:
	if run != null and run.cards_at_boss < 0 and info.get("type", &"") == TierPlan.BOSS:
		run.cards_at_boss = run.cards_taken.size()


## §8яс.7: the run's record - the cards of each style, the leading one at the first
## boss and at the end ("" for none).
static func summary(run: RunState) -> Dictionary:
	if run == null:
		return {}
	var out := count(run.cards_taken)
	var before: Array[StringName] = run.cards_taken.slice(0, run.cards_at_boss) if run.cards_at_boss >= 0 else run.cards_taken
	out["leading_at_first_boss"] = String(leading_of(before))
	out["leading_at_end"] = String(leading_of(run.cards_taken))
	return out
