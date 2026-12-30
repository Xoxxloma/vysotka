## The styles of the run's cards (rules §8яс, §8яу.17): each card's mark (card_marks.gd), the leading style of the
## cards taken, its place in a choice (`upgrade/style_share`; `upgrade/styles` 0 - no marks), the crossings and the
## rung on the stairs after a boss (step 2, §8яс.10-15; the stages of the opening, card_levels.gd).
class_name Styles
extends RefCounted

const HEAVY := &"heavy"
const AGILE := &"agile"
const SHOOTER := &"shooter"
## Rules §8яу.17: the fourth, its strength the psychosis over the floor.
const PSYCH := &"psych"
const ORDER: Array[StringName] = [HEAVY, AGILE, SHOOTER, PSYCH]
## The cards of a style its path counts to: the label's «Стрелок 2/3»; its rung comes
## to a leading style of this many cards.
const STEP := 3
const KEY := &"upgrade/styles"
## The style marks of the cards and the styles' step (a model under the drum: its choices read them).
const MARKS := preload("res://run/card_marks.gd")
## The chance a choice of upgrades keeps a place for the leading style (§8яс.4); past it every place is a random one.
const SHARE := &"upgrade/style_share"
const TUNING: Dictionary[StringName, float] = {KEY: 1.0, SHARE: 0.5}
## The record's word for a crossing taken (§8яс: it counts to no style).
const CROSSING := &"crossing"


## The player's name of `style`, STYLE_<ID> of the strings table (the codes and the rules' working words stay).
static func name_of(style: StringName) -> String:
	return Strings.word(Strings.key_of(&"STYLE", style))


static func on() -> bool:
	return Tuning.f(KEY, TUNING[KEY]) >= 0.5


static func share() -> float:
	return Tuning.f(SHARE, TUNING[SHARE])


## The style of card `id`, &"" for a neutral one or a crossing.
static func style_of(id: StringName) -> StringName:
	var mark := ModuleDb.style_of(id)
	return mark if mark != &"" else StyleCards.style_of(id)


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
## §8яс.19: a run of one style - that style from its first choice on.
static func leading(run: RunState) -> StringName:
	if run == null or not on():
		return &""
	if run.style_only != &"":
		return run.style_only
	return leading_of(run.cards_taken)


## Rules §8яс.17: the style the player chose for the coming runs (Settings, «Стиль забега»;
## &"" any, an unknown code too). The director fixes it in a run at the shelter's door.
static func chosen() -> StringName:
	var style := Settings.run_style()
	return style if ORDER.has(style) else &""


## §8яс.17: whether card `id` may come into a choice of `run` - any with no style
## chosen; else a neutral one or one of its style, a crossing only with it in its pair.
static func allowed(run: RunState, id: StringName) -> bool:
	if run == null or run.style_only == &"":
		return true
	if StyleCards.crossings().has(id):
		return StyleCards.pair(id).has(run.style_only)
	var style := style_of(id)
	return style == &"" or style == run.style_only


## Card `id` chosen in `run` (an upgrade, a teacher's perk, an augmentation; a boss's
## trophy is no card of the styles, §8яф.5 - the director does not call this for one):
## its place in the order, its style or none. §8яс.3: the drum's starting
## module and a gift with no choice («Фора», the queue's) none of it - not chosen.
## Step 2: its table's on_take. A level up is a take too (a choice made); the rung
## comes by rung_due, not with the third card.
static func take(run: RunState, id: StringName) -> void:
	if run == null or id == &"":
		return
	run.cards_taken.append(id)
	if MARKS.step() >= 2:
		StyleCards.on_take(run, id)


## The rung `run` is due on the stairs after a boss -
## the leading style's, with STEP of its cards taken, once a boss is won in the run, at
## step 2 and stage 2 of the opening (CardLevels.rungs_open); &"" none (or held).
static func rung_due(run: RunState) -> StringName:
	if run == null or MARKS.step() < 2 or run.bosses_won < 1 or not Upgrades.LEVELS.rungs_open():
		return &""
	var style := leading(run)
	var rung := StyleCards.rung_of(style)
	if style == &"" or rung == &"" or int(run.upgrades.get(rung, 0)) > 0:
		return &""
	return rung if int(count(run.cards_taken)[style]) >= STEP else &""


## §8яс.11: the crossings open in `run` - two cards of each of its pair taken, not
## taken itself; none below step 2 or below stage 4 of the opening.
static func open_crossings(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or MARKS.step() < 2 or not Upgrades.LEVELS.crossings_open():
		return out
	var counts := count(run.cards_taken)
	var held := StyleCards.held_back(run)
	for id in StyleCards.crossings():
		var both: Array = StyleCards.pair(id)
		if int(run.upgrades.get(id, 0)) > 0 or not allowed(run, id) or held.has(id) or StyleCards.row(id).get("shelved", false):
			continue
		if Upgrades.at_cap(id, 0):
			continue
		# §8яс.20: a run of one style - two of its own open it (the other's never come).
		var halves: Array = [run.style_only] if run.style_only != &"" else both
		if halves.all(func(style: StringName) -> bool: return int(counts.get(style, 0)) >= 2):
			out.append(id)
	return out


## An open crossing's place of its own - once, in the next choice of
## upgrades (then in the bag as any); &"" none due.
static func crossing_due(run: RunState) -> StringName:
	for id in open_crossings(run):
		if not run.crossings_shown.has(id):
			return id
	return &""


## The cards a draw in `run` holds back: §8яс.18 in a run of one style every card of
## another (allowed()); §8яь.3 on a tier with a limit of its own (CardLevels.tier_cap) the cards taken up to it - they
## come again past the tier; the cards that would give it nothing (CardTable.held_back). `_gift` is unused.
static func held_back(run: RunState, _gift: bool = false) -> Array[StringName]:
	var out: Array[StringName] = StyleCards.held_back(run) if run != null else [] as Array[StringName]
	var most := Upgrades.LEVELS.tier_cap(run)
	if run != null and most < Upgrades.LEVELS.TOP:
		for id: StringName in run.upgrades:
			if int(run.upgrades[id]) >= most and not out.has(id):
				out.append(id)
	if run != null and run.style_only != &"":
		var every: Array[StringName] = StyleCards.all_ids()
		every.append_array(ModuleDb.marked_ids())
		for id in every:
			if not allowed(run, id) and not out.has(id):
				out.append(id)
	return out


## A choice of upgrades in `run` by `rng` (Upgrades.draw with all the styles have):
## the teacher's perks `perks` and the open crossings in the bag, the leading
## style's place by its chance (_placed), a due crossing's place (marked shown), `exclude` and held_back out; `size`
## cards, 0 - a choice's (Upgrades.choice_size).
static func draw_upgrades(run: RunState, rng: RandomNumberGenerator, perks: Array[StringName] = [], exclude: Array[StringName] = [], size: int = 0) -> Array[StringName]:
	var extras: Array[StringName] = perks.duplicate()
	extras.append_array(open_crossings(run))
	var due := crossing_due(run)
	var out := exclude.duplicate()
	out.append_array(held_back(run))
	var ids := Upgrades.draw(run.upgrades, rng, extras, out, _placed(run, rng), due, size)
	if due != &"" and ids.has(due):
		run.crossings_shown.append(due)
	return ids


## §8яс.4: the style whose card has a place of its own in the choice `rng` draws - the leading one by
## `upgrade/style_share`, &"" none this time; a run of one style always its own (§8яс.19), nothing thrown.
static func _placed(run: RunState, rng: RandomNumberGenerator) -> StringName:
	var style := leading(run)
	if style == &"" or run.style_only != &"" or rng.randf() < share():
		return style
	return &""


## §8яс.2: what card `id` says of its style in `run` - «Стрелок 2/3», «Стрелок 3»
## from the third; "" off, or for a card of none.
static func label(id: StringName, run: RunState) -> String:
	var style := style_of(id)
	if not on() or style == &"" or run == null:
		return ""
	var taken := int(count(run.cards_taken)[style])
	if taken >= STEP:
		return "%s %d" % [name_of(style), taken]
	return "%s %d/%d" % [name_of(style), taken, STEP]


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
static func at_boss_room(run: RunState, info: RoomInfo) -> void:
	if run != null and run.cards_at_boss < 0 and info.type == Tiers.BOSS:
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
