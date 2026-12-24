## The test build's «Открыть всё»: one press lays in the save everything the meta gives, with no
## scrap paid (apply()). Shown in the main menu and F1 «Мета» only with `meta/test_unlock_all` 1
## (a test build's tuning.cfg). No class_name: preload("res://run/meta_unlock.gd").
extends RefCounted

const KEY := &"meta/test_unlock_all"
const TUNING: Dictionary[StringName, float] = {
	## 1: «Открыть всё» in the main menu and F1 «Мета» (a test build); 0 none.
	KEY: 0.0,
}
## The top tier a run goes through (Tiers.count()'s ceiling, run/tiers 1-4).
const TOP_TIER := 4
const PRESETS := preload("res://run/meta_presets.gd")
const CARD_LEVELS := preload("res://run/card_levels.gd")
## Its words in F1 «Мета» (the panel's own, no strings table).
const F1_TEXT := "мета: открыть всё"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True with `meta/test_unlock_all` 1: the button is shown.
static func shown() -> bool:
	return tuned(KEY) >= 0.5


## The tier everything opens to: TOP_TIER, or a made row's higher tier (its knob).
static func top_tier() -> int:
	var out := TOP_TIER
	for id: StringName in MetaPerks.DEFS:
		if bool(MetaPerks.DEFS[id][5]):
			out = maxi(out, MetaPerks.opens_on(id))
	return out


## Lays it all in the save; Events.meta_changed once more after. Every step of every shelter
## row made and sold (MetaPresets 100, its file copy kept as for F1's presets); the tier reached
## up to top_tier(), so the rows of the tiers below stand bought, not locked; the teacher's tasks
## of the pages sold done, the deeds its rows wait for too; the breakthroughs at MetaStore.BREAKTHROUGHS_MAX; a win over every
## tier's boss counted (CardLevels.WINS: the cards' stage the top; the tiers' alarms as they were). The scrap, the knobs, the story's
## other keys stay.
static func apply() -> void:
	PRESETS.apply(100)
	MetaStore.reach_tier(top_tier())
	for row: Dictionary in TeacherTasks.TASKS:
		if int(row["page"]) <= TeacherTasks.PAGES_SOLD:
			MetaStore.add_task_done(row["id"])
	MetaPerks.DEEDS.do_all()
	MetaStore.set_breakthroughs(MetaStore.BREAKTHROUGHS_MAX)
	var wins := {}
	for tier in range(1, CARD_LEVELS.STAGE_TOP + 1):
		var key: String = CARD_LEVELS.WINS % tier
		wins[key] = maxi(MetaStore.count(key), 1)
	MetaStore.set_counts(wins)
	Events.meta_changed.emit()


## F1 «Мета»'s button, after the presets: [text, action] (debug_hud's grid).
static func f1_action() -> Array:
	return [F1_TEXT, func() -> void: apply()]


## True when the save holds all apply() lays (the menu's note).
static func is_done() -> bool:
	if PRESETS.name_now() != "100" or MetaStore.tier_reached() < top_tier():
		return false
	if MetaStore.breakthroughs() < MetaStore.BREAKTHROUGHS_MAX:
		return false
	return CARD_LEVELS.wins_stage() >= CARD_LEVELS.STAGE_TOP
