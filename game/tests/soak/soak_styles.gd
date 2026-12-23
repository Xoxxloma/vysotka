## Rules §8яс.15 (task 44.5, «бот проходит ярус 1 каждым стилем»; the lead): the
## soak bot's choice of cards by the style it leads with - its own style's cards
## first (upgrades and augmentations), then the crossings with it, then the neutral
## ones (no mark), the rest last; within a rank as they were offered. No style:
## the cards as offered (the first card, as the bot took before).
## No class_name: preload("res://tests/soak/soak_styles.gd").
extends RefCounted

const NOTE_OFFER := preload("res://run/director/note_offer.gd")


## `cards` in the order the bot leading with `style` would take them.
static func by_style(cards: Array[StringName], style: StringName) -> Array[StringName]:
	if style == &"":
		return cards
	var out: Array[StringName] = []
	for rank in 4:
		for id in cards:
			if rank_of(id, style) == rank:
				out.append(id)
	return out


## 0 its own style, 1 a crossing with it, 2 a neutral one, 3 another style's.
static func rank_of(id: StringName, style: StringName) -> int:
	if Styles.style_of(id) == style:
		return 0
	if StyleCards.pair(id).has(style):
		return 1
	return 2 if Styles.log_style(id) == "" else 3


## §8яс.15: the run's line for the lead's table - the style, the outcome, the Trio
## reached or beaten, the health as he came to her, her health taken (of her max;
## all when beaten), her last phase, her fight's seconds, the damage he took in the
## run (healed runs: what he would have lost), the cards taken in order. The first
## boss's room is hers (tier 1; run/roof 0 for a tier-1 run). Read off `scene`
## (main) as the run ends, before it goes.
static func report(scene: Node, run_seed: int, style: StringName) -> String:
	var log := scene.get(&"run_log") as RunLog
	var director := scene.get(&"director") as RunDirector
	if log == null or director == null or director.run == null:
		return "STYLE seed %d %s: no record" % [run_seed, style]
	var record := log.snapshot()
	var room: Dictionary = {}
	var hurt := 0.0
	for each: Dictionary in record.get("rooms", []):
		hurt += float(each.get("damage_taken", 0.0))
		if room.is_empty() and str(each.get("tier_type", "")) == String(Tiers.BOSS):
			room = each
	var boss: Dictionary = (record.get("tier", {}) as Dictionary).get("boss", {})
	var taken := "-"
	for node in scene.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node is Boss and (node as Boss).health != null:
			var health := (node as Boss).health
			taken = "%d/%d" % [roundi(health.max_hp - health.hp), roundi(health.max_hp)]
	var outcome := str((record.get("result", {}) as Dictionary).get("outcome", "?"))
	if outcome == "victory":
		taken = "all"
	var reached := "won" if outcome == "victory" else ("reached" if not room.is_empty() else "no")
	return "STYLE seed %d %s: %s, trio %s, hp in %d, trio damage %s, phase %d, trio sec %d, run damage taken %d, cards %s" % [
		run_seed, style, outcome, reached, roundi(float(room.get("hp_enter", 0.0))), taken,
		int(boss.get("phase_reached", 0)), roundi(float(room.get("duration_sec", 0.0))), roundi(hurt), director.run.cards_taken,
	]


## Task 51 (seeds 1, 2 in one process: the second run stood in room 2.0 for ever): a
## note the bot's E picked up beside another thing opens its window (task 48.6: the
## game stands under it) - shut by E's event, as a key's (the window reads no polled
## action, the bot's E never reached it). True while the window is open.
static func shut_note(tree: SceneTree, frame: int) -> bool:
	var overlay := tree.root.find_child("RunOverlay", true, false) as RunOverlay
	if overlay == null or overlay.screen(NOTE_OFFER.KIND) == null or not overlay.screen(NOTE_OFFER.KIND).is_open():
		return false
	if frame % 30 < 2:
		var event := InputEventAction.new()
		event.action = &"interact"
		event.pressed = frame % 30 == 0
		Input.parse_input_event(event)
	return true
