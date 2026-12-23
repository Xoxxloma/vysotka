## The rewards' choices as offers (docs/engineering.md §14 П11): the cards of an upgrade's choice (§8б.13, its reroll
## §8л) and of an augmentation's, a boss's trophies (§8щ.1) and the storekeeper's exchange (§8ш.3) - each card in
## Upgrades.card's form, built by the run and only shown by the screen. No class_name:
## preload("res://run/director/reward_cards.gd").
extends RefCounted

const CARD_OFFER := preload("res://run/director/card_offer.gd")
const LINES := preload("res://drum/module_lines.gd")
## Rules §8б.7, §8б.9: the heading of the augmentations' cards and their «В ЛОМ».
const AUGMENT_TITLE := &"OVERLAY_AUGMENT_TITLE"
const AUGMENT_SCRAP_TEXT := &"OVERLAY_AUGMENT_SCRAP"
## §8щ: a boss's trophies - their title, their cards' notes.
const TROPHY_TITLE := &"OVERLAY_TROPHY_TITLE"
const TROPHY_NOTE := &"CARD_TROPHY_PASSIVE"
## Rules §8б.13: the heading of the upgrades' cards.
const UPGRADE_TITLE := &"OVERLAY_UPGRADE_TITLE"
## Rules §8л («Переброс»): the reroll under the upgrades' cards, the run's left in it.
const REROLL_TEXT := &"OVERLAY_REROLL"
## Rules §8ц.8: the house's guard against a module - its card's grey line (the guard's share in it).
const GUARD_KEY := "HOUSE_GUARD_CARD_%s"


## §8б.13: the choice of upgrades `ids` of `run` (`drum` for a psych card's «сразу перепрошьёт», null none);
## «Перебросить (N)» under them while the run has `rerolls` left (§8л).
static func upgrades(run: RunState, drum: Drum, ids: Array[StringName], rerolls: int) -> CARD_OFFER:
	var shown: Array[Dictionary] = []
	for id: StringName in ids:
		# Rules §8яс.2: its style and the path to it, «Стрелок 2/3» (upgrade/styles 1).
		shown.append(Upgrades.PSYCH_CARDS.noted(Styles.marked(Upgrades.card(run, id), run), run, drum))
	if rerolls > 0:
		return CARD_OFFER.new(Strings.of(UPGRADE_TITLE), shown, CARD_OFFER.REROLL, Strings.of(REROLL_TEXT) % rerolls)
	return CARD_OFFER.new(Strings.of(UPGRADE_TITLE), shown)


## Rules §8б.7-8: the container opened - the cards of augmentations `ids` («В ЛОМ» under them); `hot` those drawn
## overclocked (§8яу.5-6: rimmed with static), `guard` the house's guard of the run (§8ц.8), `drum` for a held one's
## level (null none); `exchange` the storekeeper's (§8ш.3: no «В ЛОМ» - a new one for the old, nothing for it; Esc
## declines). A boss's trophies (§8щ.4): their gears in cold white, «трофей · …».
static func augments(run: RunState, drum: Drum, ids: Array[StringName], hot: Array[StringName], guard: StringName, exchange: bool) -> CARD_OFFER:
	var shown: Array[Dictionary] = []
	var trophies := false
	for id: StringName in ids:
		var def := ModuleDb.get_def(id)
		var passive := def != null and def.passive
		var card := {
			"id": id, "kind": CardKind.PASSIVE if passive else CardKind.ACTIVE,
			"title": def.title if def != null else String(id), "line": LINES.augment_line(id),
			"guard": guard_line(id, guard),
			"overclocked": hot.has(id),
		}
		LINES.card_level(card, drum, id)
		if ModuleDb.is_trophy(id):
			trophies = true
			card["kind"] = CardKind.ELITE
			card["note"] = Strings.of(TROPHY_NOTE)
		shown.append(Styles.marked(card, run))
	var title := Strings.of(TROPHY_TITLE if trophies else AUGMENT_TITLE)
	if exchange:
		return CARD_OFFER.new(title, shown, &"", "", true)
	return CARD_OFFER.new(title, shown, CARD_OFFER.SCRAP, Strings.of(AUGMENT_SCRAP_TEXT) % roundi(TierRewards.tuned(&"reward/module_scrap")))


## Rules §8ц.8: module `module_id`'s grey line when it is the house's guard `guard` of the run; "" else.
static func guard_line(module_id: StringName, guard: StringName) -> String:
	if guard == &"" or guard != module_id:
		return ""
	return Strings.of(StringName(GUARD_KEY % String(module_id).to_upper())) % roundi(HouseGuard.tuned(HouseGuard.SHARE_KEY) * 100.0)
