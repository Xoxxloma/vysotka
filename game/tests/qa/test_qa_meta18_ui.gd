## Acceptance, rules 8м (task 18, D-055; e2c0d57, f8c3991, 7d3e70d): what the seven new
## purchases show - game-developer2's part.
## 1: the engineer's 17 rows and the doctor's 9 on one screen at 1280x720 (the virtual
##    1600x900), no scrolling, every row open to the keys and the gamepad's cross; Enter
##    buys.
## 2: «Броня»'s grey bar (Palette.GREY) right over the health's, a point as wide as a point
##    of health, with its number; none without the armour.
## 3: «Перестановка» in a rest - «E — переставить каморы»; E: the drum on the screen, the
##    game paused; a chamber, then another - they swap what they hold; the cursed one not
##    picked and in its place; the hammer in its place - what came under it fires next; an
##    empty one under it at the close - on to the next loaded, free, no pause; with
##    «Перемена» E asks which; the record of each swap.
##
## The code, as game-developer2 named it (his letter, 5 December): «§8м.1» in
## res://ui/perk_shop_screen.gd (Row_<id> in RowBox_<id>, its Panel); overlay.hud
## get_armor_bar() (ProgressBar "Armor", its style "fill"), get_armor_text(),
## get_health_bar(); overlay.rest_hint_text(), overlay.rest_choice (RestChoiceScreen:
## is_open(), Row_swap, Row_reorder), overlay.reorder (ChamberReorderScreen: is_open(),
## picked(), pick(chamber), can_pick(chamber); keys 1-7, Esc); RunLog "reorder" {a, b,
## a_held, b_held}, "reorder_hammer" {from, to}. PENDING until each.
extends "res://tests/qa/qa_base.gd"

const META18 := preload("res://tests/qa/test_qa_meta18.gd")
const PERKS17 := preload("res://tests/qa/test_qa_perks17.gd")
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const SCREEN_PATH := "res://ui/perk_shop_screen.gd"
const HUD_PATH := "res://ui/game_hud.gd"
const SCREEN := "§8м.1"
const BAR := "func get_armor_bar"
const REORDER := "class_name ChamberReorderScreen"
const ARMOR := "§8м-armor"
var META_PATH: String = qa_meta_path("meta18ui")

## The virtual screen 1280x720 is under canvas_items/expand.
const VIRTUAL := Vector2(1600.0, 900.0)
## The armour's bar right over the health's, at most this gap, px.
const GAP := 6.0
## Rules 8як.8: the panel of hud_B4 (game-developer-3) - its psychosis arc the mark.
const PANEL := "class_name PsychosisArc"
const HINT_REORDER := "E — переставить каморы"
const HINT_BOTH := "E — обменять улучшение или переставить каморы"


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

func _shop() -> Node:
	return overlay.get(&"perk_shop") if overlay != null else null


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
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.5)
	# §8н.14: through the dialogue's lines to the choice.
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var screen := _shop()
	return screen != null and bool(screen.call(&"is_open"))


func _focused_row(screen: Node) -> String:
	var owner := screen.get_viewport().gui_get_focus_owner()
	if owner == null or not String(owner.name).begins_with("Row_"):
		return ""
	return String(owner.name).trim_prefix("Row_")


## The rows the focus passes going down from the first by `step` (a key or the cross).
func _walk_down(screen: Node, ids: Array[StringName], step: Callable) -> Array[String]:
	var first: Control = screen.call(&"row", ids[0])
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


## 1: the engineer's 17 rows and the doctor's 9 on one screen: the panel within the virtual
## 1600x900, every row inside it, nothing scrolls (a ScrollContainer may be there, its content
## fitting - dd3134a); S, ↓ and the cross go down through
## every row open to buy in the rules' order; Enter buys «Броня».
func test_the_17_rows_on_one_screen_by_keys_and_the_cross() -> bool:
	if not awaits_in(SCREEN_PATH, SCREEN, "rules 8m.1: the engineer's 17 rows (game-developer2's PerkShopScreen)"):
		return true
	_fresh(100)
	MetaStore.reach_tier(2)
	await start_main(18201, {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"meta/perks": 1.0})
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: in the shelter")
	for who: StringName in [&"engineer", &"doctor"]:
		var ids: Array[StringName] = META18.ENGINEER_ROWS if who == &"engineer" else META18.DOCTOR_ROWS
		check(await _open_shop(who), "control: the %s's screen" % who)
		var screen := _shop()
		if screen == null or not bool(screen.call(&"is_open")):
			continue
		var panel := screen.find_child("Panel", true, false) as Control
		check(panel != null, "control: the screen's Panel")
		if panel == null:
			continue
		check(panel.size.x <= VIRTUAL.x + 0.5 and panel.size.y <= VIRTUAL.y + 0.5, "§8м.1 the %s's screen fits 1280x720 (the virtual 1600x900): %s" % [who, panel.size])
		# §8м.1 «без прокрутки»: nothing scrolls - a ScrollContainer may be there (game-developer2's
		# dd3134a, the plan 26 A8: for strings longer than the table's), its content fits it.
		for node in screen.find_children("*", "ScrollContainer", true, false):
			var scroll := node as ScrollContainer
			var down := scroll.get_v_scroll_bar()
			var across := scroll.get_h_scroll_bar()
			check(down.max_value - down.page <= 0.5 and across.max_value - across.page <= 0.5, "§8м.1 the %s's screen: nothing scrolls (%s: %.0f of %.0f down, %.0f of %.0f across)" % [who, scroll.name, down.max_value, down.page, across.max_value, across.page])
		var frame := panel.get_global_rect().grow(0.5)
		var open: Array[String] = []
		for id: StringName in ids:
			var row: Control = screen.call(&"row", id)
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
			var armor: Control = screen.call(&"row", &"armor")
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
## left edge the health's, a point of it as wide as a point of health, «15» by it; 10 off -
## «5»; 10.8 off - 4.2, «5» (up, as the health).
func test_the_armour_s_bar() -> bool:
	if not awaits_in(HUD_PATH, BAR, "rules 8m.2: the armour's bar (game-developer2's GameHud)"):
		return true
	if not awaits_text(ARMOR, "rules 8m.2: the armour (game-developer's Health)"):
		return true
	_fresh()
	await start_main(18210, META18.CALM)
	await stage()
	await physics_frames(3)
	var hud: Node = overlay.get(&"hud")
	var bar: ProgressBar = hud.call(&"get_armor_bar")
	check(bar != null and not bar.is_visible_in_tree(), "§8м.2 no armour bought: no bar")
	await finish()
	_fresh(0, {&"armor": 1})
	await start_main(18211, META18.CALM)
	await stage()
	await physics_frames(3)
	hud = overlay.get(&"hud")
	bar = hud.call(&"get_armor_bar")
	var health: ProgressBar = hud.call(&"get_health_bar")
	check(bar != null and bar.is_visible_in_tree(), "§8м.2 «Броня» bought: its bar shown")
	if bar == null or health == null:
		await finish()
		_gone()
		return true
	check_eq(String(hud.call(&"get_armor_text")), "15", "§8м.2 its number «15»")
	var fill := bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	if code_holds(PANEL):
		# §8як.8 (hud_B4): the armour steel - a light cold grey, no signal colour (the mock-up's #c9d2de).
		check(fill != null and fill.bg_color.s <= 0.2 and fill.bg_color.v >= 0.6, "§8як.8 the armour steel, a light grey, no colour: %s" % (str(fill.bg_color) if fill != null else "no fill"))
	else:
		check(fill != null and fill.bg_color.is_equal_approx(Palette.GREY), "§8м.2 grey, Palette.GREY: %s" % (str(fill.bg_color) if fill != null else "no fill"))
	var max_hp := player.health.max_hp
	var a := bar.get_global_rect()
	var h := health.get_global_rect()
	# §8як.8 (task 27 §10, the author's hud_B4): the armour steel plates round the health's arc, on the
	# circle's square - §8м.2's bar over the health's bar (as wide a point, its left edge, right over
	# it) replaced; its value, share, grey and number as before.
	if code_holds(PANEL):
		pending("§8м.2 the armour's bar over the health's - replaced by §8як.8's plates round the health's arc")
	else:
		check_near(a.size.x / 15.0, h.size.x / max_hp, "§8м.2 a point of armour as wide as a point of health", 0.05)
		check_near(a.position.x, h.position.x, "§8м.2 its left edge the health's", 1.0)
		var gap := h.position.y - a.end.y
		check(gap >= -0.5 and gap <= GAP, "§8м.2 right over the health's bar: %.1f px between" % gap)
	player.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD))
	await physics_frames(2)
	check_eq(String(hud.call(&"get_armor_text")), "5", "§8м.2 10 off: «5»")
	player.hurtbox.take_hit(HitInfo.make(0.8, HitInfo.KIND_MELEE, null, Vector3.FORWARD))
	await physics_frames(2)
	check_eq(String(hud.call(&"get_armor_text")), "5", "§8м.2 4.2 left: «5», up as the health's")
	await finish()
	_gone()
	return true


# --- 3: «Перестановка» ---------------------------------------------------------------------

func _hint() -> String:
	return String(overlay.call(&"rest_hint_text"))


func _reorder() -> Node:
	return overlay.get(&"reorder")


func _events(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in (main.get(&"run_log") as RunLog).snapshot()["events"]:
		if String(event.get("type", "")) == type:
			out.append(event)
	return out


## Walks on room by room (fights cleared) till a room of `type`; false when none came.
func _walk_to(type: String, most: int = 30) -> bool:
	for step in most:
		if String(director.call(&"room_type")) == type:
			return true
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
		var door := _next_door()
		if door == null or not await walk_through(door.kind, 3.0):
			return false
		await physics_frames(5)
	return String(director.call(&"room_type")) == type


func _next_door() -> Door:
	for door in arena.get_doors():
		if door.is_open() and [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS].has(door.kind):
			return door
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST]:
		var door := door_of(kind)
		if door != null:
			return door
	return null


## The first loaded chamber after `from` round the drum: a module or a passive in it, or the
## cursed one unsealed.
func _next_loaded(from: int) -> int:
	var model: Drum = drum.drum
	var count: int = model.chamber_count()
	for i in range(1, count + 1):
		var chamber := (from + i) % count
		var loaded := not model.sealed if chamber == model.black_chamber() else model.module_at(chamber) != ModuleDb.NONE
		if loaded:
			return chamber
	return -1


## The key of chamber `chamber` (from 0): 1-7 of the top row.
static func _key(chamber: int) -> Key:
	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
	return keys[clampi(chamber, 0, keys.size() - 1)]


## 3: in a rest with «Перестановка» and «Перемена»: «E — обменять улучшение или переставить
## каморы»; E asks which («Обменять улучшение», «Переставить каморы»); the drum's screen,
## the game paused; a chamber by its key, then another - they swap; the cursed one not
## picked, in its place; the hammer in its place, what came under it the next shot; an
## empty one under it at Esc - on to the next loaded, free; the record of each; in the
## rest before the boss the hint again.
func test_reorder_in_a_rest() -> bool:
	if not awaits_text(REORDER, "rules 8m.3: «Перестановка» (game-developer2's ChamberReorderScreen)"):
		return true
	_fresh(0, {&"reorder": 1})
	await start_main(18220, META18.WALK.merged({&"drum/preset": 7.0, &"grab/enabled": 0.0}, true))
	no_hit_stop()
	await physics_frames(3)
	check_eq(_hint(), "", "§8м.3 in a fighting room no hint of the rest")
	director.grant_upgrade(&"karepin")
	director.grant_upgrade(TeacherTasks.PEREMENA)
	drum.install(1, &"stun")
	drum.install(3, &"lunge")
	check(await _walk_to("rest"), "control: the walk came to a rest")
	await physics_frames(10)
	check_eq(_hint(), HINT_BOTH, "§8м.3 with «Перемена» too: «%s»" % HINT_BOTH)
	await tap(&"interact")
	await frames(3)
	var choice: Node = overlay.get(&"rest_choice")
	check(choice != null and bool(choice.call(&"is_open")), "§8м.3 E with both: the choice")
	if choice != null and bool(choice.call(&"is_open")):
		var swap := choice.find_child("Row_swap", true, false) as Button
		var reorder := choice.find_child("Row_reorder", true, false) as Button
		check(swap != null and swap.text.contains("Обменять улучшение"), "§8м.3 «Обменять улучшение»")
		check(reorder != null and reorder.text.contains("Переставить каморы"), "§8м.3 «Переставить каморы»")
		if reorder != null:
			reorder.grab_focus()
			await frames(1)
			await press_key(KEY_ENTER)
			await frames(3)
	var screen := _reorder()
	check(screen != null and bool(screen.call(&"is_open")), "§8м.3 «Переставить каморы»: the drum's screen")
	if screen == null or not bool(screen.call(&"is_open")):
		await finish()
		_gone()
		return true
	check(tree.paused, "§8м.3 the game paused")
	var model: Drum = drum.drum
	var hammer := model.hammer
	var black := model.black_chamber()
	var held: Array[StringName] = []
	for c in model.chamber_count():
		held.append(model.module_at(c))
	var loaded := -1
	var empty := -1
	for c in model.chamber_count():
		if c == hammer or c == black:
			continue
		if held[c] != ModuleDb.NONE and loaded < 0:
			loaded = c
		if held[c] == ModuleDb.NONE and empty < 0:
			empty = c
	check(held[hammer] != ModuleDb.NONE and loaded >= 0 and empty >= 0, "control: a module under the hammer, another loaded, an empty one: %s, hammer %d" % [held, hammer])
	# The cursed one.
	check(not bool(screen.call(&"can_pick", black)), "§8м.3 the cursed chamber not to be picked")
	await press_key(_key(black))
	await frames(2)
	check_eq(int(screen.call(&"picked")), -1, "§8м.3 its key picks nothing")
	# The hammer's and a loaded one, by their keys.
	await press_key(_key(hammer))
	await frames(2)
	check_eq(int(screen.call(&"picked")), hammer, "§8м.3 a chamber picked by its key")
	await press_key(_key(loaded))
	await frames(2)
	check_eq(model.module_at(hammer), held[loaded], "§8м.3 the two swapped: «%s» under the hammer now" % held[loaded])
	check_eq(model.module_at(loaded), held[hammer], "§8м.3 and «%s» in chamber %d" % [held[hammer], loaded + 1])
	check_eq(model.hammer, hammer, "§8м.3 the hammer in its place")
	check_eq(model.shot_chamber(true), hammer, "§8м.3 what came under it fires next")
	check_eq(model.black_chamber(), black, "§8м.3 the cursed chamber in its place")
	var swaps := _events("reorder")
	check(not swaps.is_empty(), "§8м.3 the swap in the record")
	if not swaps.is_empty():
		var last: Dictionary = swaps[-1]
		check_eq([int(last.get("a", 0)), int(last.get("b", 0))], [hammer + 1, loaded + 1], "§8м.3 the record: which chambers")
		check_eq([String(last.get("a_held", "")), String(last.get("b_held", ""))], [String(held[hammer]), String(held[loaded])], "§8м.3 the record: what they held")
	# An empty one under the hammer at the close: on to the next loaded, free.
	await press_key(_key(hammer))
	await frames(2)
	await press_key(_key(empty))
	await frames(2)
	check_eq(model.module_at(hammer), ModuleDb.NONE, "control: the chamber under the hammer empty now")
	var ready := drum.is_ready()
	var cooldown := float(drum.cooldown_left())
	var next := _next_loaded(hammer)
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(not bool(screen.call(&"is_open")), "§8м.3 Esc closes it")
	check(not tree.paused, "§8м.3 the game goes on")
	check_eq(model.hammer, next, "§8м.3 an empty one under the hammer: on to the next loaded, chamber %d" % (next + 1))
	check_eq(drum.is_ready(), ready, "§8м.3 free: the drum as ready as it was")
	check_near(float(drum.cooldown_left()), cooldown, "§8м.3 and no pause of a turn")
	var settled := _events("reorder_hammer")
	check(not settled.is_empty() and int(settled[-1].get("from", 0)) == hammer + 1 and int(settled[-1].get("to", 0)) == next + 1, "§8м.3 the record of the hammer's move: %s" % [settled])
	# Before the boss: the hint again.
	check(await _walk_to("rest_boss"), "control: the walk came to the rest before the boss")
	await physics_frames(10)
	check(_hint().contains("переставить каморы"), "§8м.3 before the boss too: «%s»" % _hint())
	await finish()
	_gone()
	return true
