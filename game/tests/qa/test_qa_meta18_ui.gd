## Acceptance, rules 8м: what the seven new purchases show - the shops' rows on one screen by keys and the cross,
## «Броня»'s grey armour on the HUD's plate, «Перестановка» in a rest (the drum's screen, two chambers swap, the
## hammer in its place, the record of each swap).
extends "res://tests/qa/qa_base.gd"

const META18 := preload("res://tests/qa/test_qa_meta18.gd")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const REORDER := "class_name ChamberReorderScreen"
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")
const ARMOR := "§8м-armor"
var META_PATH: String = qa_meta_path("meta18ui")

## The virtual screen 1280x720 is under canvas_items/expand.
const VIRTUAL := Vector2(1600.0, 900.0)
## The armour's bar right over the health's, at most this gap, px.
const GAP := 6.0
## Rules 8як.8: the HUD's panel - its psychosis arc the mark.
const PANEL := "class_name PsychosisArc"
const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")
const HINT_BOTH := "E — обменять улучшение или переставить пассивные"


func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


# --- 1: the screens ------------------------------------------------------------------------

func _shop() -> PerkShopScreen:
	return overlay.screen(ALLY_OFFER.KIND) as PerkShopScreen if overlay != null else null


func _places() -> Dictionary:
	var out := {}
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## Into a talk with `who` and E on its line: true when the screen opened.
func _open_shop(who: StringName) -> bool:
	var place: Node = _places().get(who)
	if place == null:
		return false
	place_player(TRIO.ask_place(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.5)
	# §8н.14: through the dialogue's lines to the choice.
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var screen := _shop()
	return screen != null and screen.is_open()


func _focused_row(screen: Node) -> String:
	var owner := screen.get_viewport().gui_get_focus_owner()
	if owner == null or not String(owner.name).begins_with("Row_"):
		return ""
	return String(owner.name).trim_prefix("Row_")


## The rows the focus passes going down from the first by `step` (a key or the cross).
func _walk_down(screen: PerkShopScreen, ids: Array[StringName], step: Callable) -> Array[String]:
	var first: Control = screen.row(ids[0])
	first.grab_focus()
	await frames(1)
	var seen: Array[String] = [_focused_row(screen)]
	for i in ids.size() + 2:
		await step.call()
		await frames(1)
		var now := _focused_row(screen)
		if now != "" and now != seen[-1]:
			seen.append(now)
	return seen


## 1: the engineer's 21 rows (the catalog's order: test_qa_meta18.ENGINEER_ROWS) and the doctor's 9 on one
## screen: the panel within the virtual 1600x900, every row inside it, nothing scrolls (a ScrollContainer may be
## there, its content fitting); S, ↓ and the cross go down through every row open to buy in the rules' order;
## Enter buys «Броня».
func test_the_17_rows_on_one_screen_by_keys_and_the_cross() -> bool:
	_fresh(100)
	MetaStore.reach_tier(2)
	await start_shelter(18201, {&"run/basement": 1.0, &"creep/damage": 0.0})
	await physics_frames(10)
	check(director.in_basement(), "control: in the shelter")
	for who: StringName in [&"engineer", &"doctor"]:
		var ids: Array[StringName] = META18.ENGINEER_ROWS if who == &"engineer" else META18.DOCTOR_ROWS
		check(await _open_shop(who), "control: the %s's screen" % who)
		var screen := _shop()
		if screen == null or not screen.is_open():
			continue
		var panel := screen.find_child("Panel", true, false) as Control
		check(panel != null, "control: the screen's Panel")
		if panel == null:
			continue
		check(panel.size.x <= VIRTUAL.x + 0.5 and panel.size.y <= VIRTUAL.y + 0.5, "§8м.1 the %s's screen fits 1280x720 (the virtual 1600x900): %s" % [who, panel.size])
		# §8м.1 «без прокрутки»: nothing scrolls - a ScrollContainer may be there (for strings longer than the
		# table's), its content fits it.
		for node in screen.find_children("*", "ScrollContainer", true, false):
			var scroll := node as ScrollContainer
			var down := scroll.get_v_scroll_bar()
			var across := scroll.get_h_scroll_bar()
			check(down.max_value - down.page <= 0.5 and across.max_value - across.page <= 0.5, "§8м.1 the %s's screen: nothing scrolls (%s: %.0f of %.0f down, %.0f of %.0f across)" % [who, scroll.name, down.max_value, down.page, across.max_value, across.page])
		var frame := panel.get_global_rect().grow(0.5)
		var open: Array[String] = []
		for id: StringName in ids:
			var row: Control = screen.row(id)
			check(row != null and row.is_visible_in_tree(), "§8м.1 the %s's «%s» shown" % [who, id])
			if row == null:
				continue
			check(frame.encloses(row.get_global_rect()), "§8м.1 the %s's «%s» inside the screen: %s in %s" % [who, id, row.get_global_rect(), frame])
			if row.focus_mode != Control.FOCUS_NONE:
				open.append(String(id))
		var locked := 0
		for id: StringName in ids:
			if not open.has(String(id)):
				locked += 1
		check(locked <= 2, "control: at tier 2 only tiers 3-4 shut to the focus: %d" % locked)
		var by_s := await _walk_down(screen, ids, func() -> void: await press_key(KEY_S))
		check_eq(by_s, open, "§8м.1 the %s's rows by S, down in the rules' order" % who)
		var by_arrow := await _walk_down(screen, ids, func() -> void: await press_key(KEY_DOWN))
		check_eq(by_arrow, open, "§8м.1 the %s's rows by ↓" % who)
		var by_cross := await _walk_down(screen, ids, func() -> void: await press_pad(JOY_BUTTON_DPAD_DOWN))
		check_eq(by_cross, open, "§8м.1 the %s's rows by the gamepad's cross" % who)
		if who == &"engineer":
			var armor: Control = screen.row(&"armor")
			armor.grab_focus()
			await frames(1)
			await press_key(KEY_ENTER)
			await frames(2)
			check_eq(MetaStore.steps(&"armor"), 1, "§8м.1 Enter on «Броня» buys it")
			check_eq(MetaStore.scrap(), 0, "§8м.1 for 100")
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	await finish()
	_gone()
	return true


# --- 2: the armour's bar -------------------------------------------------------------------

## 2: no armour, no bar; «Броня» 1: a grey bar (Palette.GREY) right over the health's, its
## left edge the health's, a point of it as wide as a point of health, «8» by it (§8яц.5); 5 off -
## «3»; 5.8 off - 2.2, «3» (up, as the health).
func test_the_armour_s_bar() -> bool:
	_fresh()
	await start_main(18210, META18.CALM)
	await stage()
	await physics_frames(3)
	var hud: GameHud = overlay.hud
	var bar: ProgressBar = hud.get_armor_bar()
	check(bar != null and not bar.is_visible_in_tree(), "§8м.2 no armour bought: no bar")
	await finish()
	_fresh(0, {&"armor": 1})
	await start_main(18211, META18.CALM)
	await stage()
	await physics_frames(3)
	hud = overlay.hud
	bar = hud.get_armor_bar()
	var health: ProgressBar = hud.get_health_bar()
	check(bar != null and bar.is_visible_in_tree(), "§8м.2 «Броня» bought: its bar shown")
	if bar == null or health == null:
		await finish()
		_gone()
		return true
	check_eq(hud.get_armor_text(), "8", "§8м.2 with §8яц.5 its number «8»")
	var fill := bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	# §8як.8: the armour steel - a light cold grey, no signal colour (#c9d2de).
	check(fill != null and fill.bg_color.s <= 0.2 and fill.bg_color.v >= 0.6, "§8як.8 the armour steel, a light grey, no colour: %s" % (str(fill.bg_color) if fill != null else "no fill"))
	# §8як.8: the armour steel plates round the health's arc - §8м.2's bar over the health's replaced; its
	# value, share, grey and number as before.
	player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD))
	await physics_frames(2)
	check_eq(hud.get_armor_text(), "3", "§8м.2 5 off: «3»")
	player.hurtbox.take_hit(HitInfo.make(0.8, HitInfo.KIND_MELEE, null, Vector3.FORWARD))
	await physics_frames(2)
	check_eq(hud.get_armor_text(), "3", "§8м.2 2.2 left: «3», up as the health's")
	await finish()
	_gone()
	return true


# --- 3: «Перестановка» ---------------------------------------------------------------------

func _hint() -> String:
	return overlay.rest_hint_text()


func _reorder() -> ChamberReorderScreen:
	return overlay.screen(REORDER_OFFER.KIND) as ChamberReorderScreen


func _events(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in (main.get(&"run_log") as RunLog).snapshot()["events"]:
		if String(event.get("type", "")) == type:
			out.append(event)
	return out


## Walks on room by room (fights cleared) till a room of `type`; false when none came.
func _walk_to(type: String, most: int = 30) -> bool:
	for step in most:
		if String(director.room_type()) == type:
			return true
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
		var door := _next_door()
		if door == null or not await walk_through(door.kind, 3.0):
			return false
		await physics_frames(5)
	return String(director.room_type()) == type


func _next_door() -> Door:
	RunSteps.answer_finds(director)
	for door in arena.get_doors():
		if door.is_open() and [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS].has(door.kind):
			return door
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST]:
		var door := door_of(kind)
		if door != null:
			return door
	return null


## 3: in a rest with «Перестановка» and «Перемена»: «E — обменять улучшение или переставить
## пассивные»; E asks which («Обменять улучшение», «Переставить пассивные»); the drum's screen,
## the game paused; a place by its key, then another - they swap (§8яяг.2: never the run's own
## chamber, which fires on as it did); Esc shuts it, free; the record of the swap; in the rest before
## the boss the hint again.
func test_reorder_in_a_rest() -> bool:
	_fresh(0, {&"reorder": 1})
	await start_main(18220, META18.WALK)
	no_hit_stop()
	await physics_frames(3)
	check_eq(_hint(), "", "§8м.3 in a fighting room no hint of the rest")
	# «Перемена» a rest's action (rest/swap_per_run 1) - an upgrade to give up is all it needs.
	director.grant_upgrade(&"karepin")
	drum.install(1, &"stun")
	drum.install(3, &"lunge")
	check(await _walk_to("rest"), "control: the walk came to a rest")
	await physics_frames(10)
	check_eq(_hint(), HINT_BOTH, "§8м.3 with «Перемена» too: «%s»" % HINT_BOTH)
	await tap(&"interact")
	await frames(3)
	var choice := overlay.screen(REST_OFFER.KIND) as RestChoiceScreen
	check(choice != null and choice.is_open(), "§8м.3 E with both: the choice")
	if choice != null and choice.is_open():
		var swap := choice.find_child("Row_swap", true, false) as Button
		var reorder := choice.find_child("Row_reorder", true, false) as Button
		check(swap != null and swap.text.contains("Обменять улучшение"), "§8м.3 «Обменять улучшение»")
		check(reorder != null and reorder.text.contains("Переставить пассивные"), "§8м.3 «Переставить пассивные»")
		if reorder != null:
			reorder.grab_focus()
			await frames(1)
			await press_key(KEY_ENTER)
			await frames(3)
	var screen := _reorder()
	check(screen != null and screen.is_open(), "§8м.3 «Переставить пассивные»: the drum's screen")
	if screen == null or not screen.is_open():
		await finish()
		_gone()
		return true
	check(tree.paused, "§8м.3 the game paused")
	var model: Drum = drum.drum
	var own := model.own_chamber()
	var hammer := model.hammer
	var loaded := -1
	var empty := -1
	for slot in model.slots():
		if slot.is_empty() and empty < 0:
			empty = slot.place
		if not slot.is_empty() and loaded < 0:
			loaded = slot.place
	check(own != ModuleDb.NONE and loaded >= 0 and empty >= 0, "control: the run's chamber, a place taken, an empty one")
	var held := model.module_at(loaded)
	check(not screen.pick(Drum.OWN) and screen.picked() == -1, "§8яяг.2 the run's own chamber stays where it is")
	await press_key(PLACE_KEYS.of(model, loaded))
	await frames(2)
	check_eq(screen.picked(), loaded, "§8м.3 a place picked by its key")
	await press_key(PLACE_KEYS.of(model, empty))
	await frames(2)
	check(model.module_at(empty) == held and model.module_at(loaded) == ModuleDb.NONE, "§8м.3 the two swapped: «%s» in the empty one" % held)
	check(model.own_chamber() == own and model.hammer == hammer, "§8яяг.2 the run's own chamber fires on")
	var swaps := _events("reorder")
	check(not swaps.is_empty(), "§8м.3 the swap in the record")
	if not swaps.is_empty():
		var last: Dictionary = swaps[-1]
		check_eq([int(last.get("a", 0)), int(last.get("b", 0))], [loaded + 1, empty + 1], "§8м.3 the record: which places")
		check_eq([String(last.get("a_held", "")), String(last.get("b_held", ""))], [String(held), ""], "§8м.3 the record: what they held")
	var ready := drum.is_ready()
	var cooldown := float(drum.cooldown_left())
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(not screen.is_open(), "§8м.3 Esc closes it")
	check(not tree.paused, "§8м.3 the game goes on")
	check_eq(drum.is_ready(), ready, "§8м.3 free: the drum as ready as it was")
	check_near(float(drum.cooldown_left()), cooldown, "§8м.3 and no pause of a turn")
	# Before the boss: the hint again.
	check(await _walk_to("rest_boss"), "control: the walk came to the rest before the boss")
	await physics_frames(10)
	check(_hint().contains("переставить пассивные"), "§8м.3 before the boss too: «%s»" % _hint())
	await finish()
	_gone()
	return true
