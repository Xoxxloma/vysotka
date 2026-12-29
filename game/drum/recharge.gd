## The count of the drum's recharge from its knobs (rules §8ян.7, §8яб.7а): DrumController charges by it, a card's
## number is taken by it too (run/hero_numbers.gd). `rows` - the owner's defaults (DrumController.TUNING). No class_name:
## preload("res://drum/recharge.gd").
extends RefCounted

const COOLDOWN := &"drum/cooldown"
const SCALE := &"drum/cooldown_scale"
const SETUP := &"drum/setup_cooldown"
const GAP := &"drum/shot_gap"
## SCALE is never under this.
const SCALE_LEAST := 0.05


## The whole recharge, s, with `cards` of it left by the cards (`drum/cards_share`).
static func whole(cards: float, rows: Dictionary[StringName, float]) -> float:
	return Tuning.f(COOLDOWN, rows[COOLDOWN]) * maxf(Tuning.f(SCALE, rows[SCALE]), SCALE_LEAST) * cards


## The recharge a shot starts, s, with `cards` of it left by the cards: a `setup` chamber's a share of the whole one, none under the gap between
## two shots.
static func of_shot(cards: float, setup: bool, rows: Dictionary[StringName, float]) -> float:
	var share := clampf(Tuning.f(SETUP, rows[SETUP]), 0.0, 1.0) if setup else 1.0
	return maxf(whole(cards, rows) * share, Tuning.f(GAP, rows[GAP]))
