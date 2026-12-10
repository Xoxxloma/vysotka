## Rules §8яс (task 44.5, step 1; the author 10 Dec: «нужно думать над типичными
## стилями»; docs/tasks/44_styles.md, the matrix 44_matrix.html): the styles of the
## run's cards - Тяжеловес, Ловкач, Стрелок. Each upgrade, augmentation, trophy and
## teacher's perk carries its style mark as data here (STYLE_OF - docs/catalog.md's
## «Стили» word for word; the neutral and the psychosis ones none). The cards taken
## (RunState.cards_taken, in order) make the leading style: most of them, a tie to
## the one taken last, none before the first. With `upgrade/styles` 1 every choice
## of upgrades and of augmentations (not the boss's container) holds one card of
## it while the pool has one (draw_one); a card says its style and how many of it
## are taken, «Стрелок 2/3» («Стрелок 3» from the third: step 1 has no rung). 0:
## the choices as before §8яс, no marks (the tests pin it).
class_name Styles
extends RefCounted

const HEAVY := &"heavy"
const AGILE := &"agile"
const SHOOTER := &"shooter"
const ORDER: Array[StringName] = [HEAVY, AGILE, SHOOTER]
const NAMES: Dictionary[StringName, String] = {HEAVY: "Тяжеловес", AGILE: "Ловкач", SHOOTER: "Стрелок"}
## The cards of a style its path counts to (its rung at step 2).
const STEP := 3
const KEY := &"upgrade/styles"
const TUNING: Dictionary[StringName, float] = {KEY: 1.0}

## The marks (docs/catalog.md, «Стили»; a3958667 with the critic's review 0fb311a1:
## «Помеха» the shooter's, «Манекен» the agile's, «Керогаз» the heavyweight's, «Панцирь»
## neutral). Not here: the neutral ones (serum, thrust, nanorem, servo; casing,
## slowtime, screen; dezhurny, peremena) and the psychosis ones (nobrakes, n7,
## heartburst, neverov_break; konspekt).
const STYLE_OF: Dictionary[StringName, StringName] = {
	# Тяжеловес: upgrades, augmentations, trophies, the teacher's perk.
	&"karepin": HEAVY, &"windup": HEAVY, &"hydraulics": HEAVY, &"damper": HEAVY,
	&"wave": HEAVY, &"arson": HEAVY, &"chapaev": HEAVY, &"utilizer": HEAVY, &"thorns": HEAVY,
	&"thermo_loop": HEAVY, &"ram_drive": HEAVY, &"smoke_break": HEAVY,
	&"shpargalka": HEAVY,
	# Ловкач.
	&"reflex": AGILE, &"synapse": AGILE, &"tupolin": AGILE, &"chronotrail": AGILE, &"hard_landing": AGILE,
	&"lunge": AGILE, &"decoy": AGILE, &"kinetic": AGILE, &"nozzle": AGILE, &"counter": AGILE,
	# Стрелок.
	&"tsiatim": SHOOTER, &"recuperator": SHOOTER,
	&"chain": SHOOTER, &"stun": SHOOTER, &"five_year": SHOOTER,
	&"watch_code": SHOOTER, &"coupling": SHOOTER, &"counter_plan": SHOOTER,
	&"otlichnik": SHOOTER,
}


static func on() -> bool:
	return Tuning.f(KEY, TUNING[KEY]) >= 0.5


## The style of card `id`, &"" for a neutral or a psychosis one.
static func style_of(id: StringName) -> StringName:
	return STYLE_OF.get(id, &"")


## The cards of each style among `ids` (all three keys).
static func count(ids: Array[StringName]) -> Dictionary:
	var out := {HEAVY: 0, AGILE: 0, SHOOTER: 0}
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


## Card `id` chosen in `run` (an upgrade, a teacher's perk, an augmentation, a trophy):
## its place in the order, its style or none. §8яс.3 (0fb311a1): the drum's starting
## module and a gift with no choice («Фора», the queue's) none of it - not chosen.
static func take(run: RunState, id: StringName) -> void:
	if run != null and id != &"":
		run.cards_taken.append(id)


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


## `card` (CardChoiceScreen's dictionary) with its «style» line in `run` when it has one.
static func marked(card: Dictionary, run: RunState) -> Dictionary:
	var text := label(StringName(card.get("id", &"")), run)
	if text.is_empty():
		return card
	var out := card.duplicate()
	out["style"] = text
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
