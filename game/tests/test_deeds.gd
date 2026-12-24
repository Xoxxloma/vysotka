## Rules §8л.3а: «Усилитель» and «Тактовая частота» act on the psychosis over the cobalt alone, so the shop sells them to
## one whose run has stood that high over it once; sold, they say what they need. Through the game's own scene and drum.
extends "res://tests/qa/qa_base.gd"

const DEEDS := preload("res://run/deeds.gd")
const ROWS: Array[StringName] = [&"booster", &"clock"]
const SEED := 11301


func _info(id: StringName) -> Dictionary:
	for row: Dictionary in MetaPerks.rows(MetaPerks.ENGINEER):
		if row["id"] == id:
			return row
	return {}


func _states() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ROWS:
		out.append(MetaPerks.state(id))
	return out


## A run in its first fight, its psychosis brought to `over` the floor, the run left for the menu.
func _run_at(over: float) -> void:
	await start_main(SEED)
	check(drum != null and director.state == RunDirector.State.FIGHT, "control: a fight with the drum")
	drum.raise_floor_to(10.0)
	drum.add_psychosis(over - drum.psychosis_over_floor())
	await physics_frames(3)
	check_near(drum.psychosis_over_floor(), over, "control: over the cobalt", 0.5)
	check(director.quit_run(), "control: the run over")
	await finish()


func test_the_psychosis_rows_wait_for_a_run_on_psychosis() -> bool:
	MetaStore.add_scrap(1000)
	var goal := Knob.default_of(&"deed/psychosis_over")
	check_eq(_states(), [MetaPerks.LOCKED, MetaPerks.LOCKED], "a new game: both locked")
	for id in ROWS:
		check(str(_info(id)["note"]).contains(str(roundi(goal))), "«%s» says how far: %s" % [id, _info(id)["note"]])
		check(not MetaPerks.buy(id), "and is not sold")
	await _run_at(goal - 5.0)
	check_eq(_states(), [MetaPerks.LOCKED, MetaPerks.LOCKED], "a run short of it: still locked, its psychosis in all past the number")
	await _run_at(goal + 1.0)
	check_eq(_states(), [MetaPerks.BUY, MetaPerks.BUY], "a run that high: both sold")
	for id in ROWS:
		check_eq(_info(id)["mark"], Strings.of(&"SHOP_MARK_PSYCHOSIS"), "«%s» says what it needs" % id)
	check_eq(_info(&"fists")["mark"], "", "a row that always acts says nothing")
	MetaStore.new_game()
	check_eq(_states(), [MetaPerks.LOCKED, MetaPerks.LOCKED], "a new game: locked again")
	return true


## On the screen: the mark stands with the state of a row open, a locked one says only what it waits for.
func test_the_mark_on_the_screen() -> bool:
	MetaStore.add_scrap(1000)
	var screen := PerkShopScreen.new()
	add_node(screen)
	await physics_frames(1)
	var said := Strings.of(&"SHOP_MARK_PSYCHOSIS")
	for open: bool in [false, true]:
		if open:
			DEEDS.do_all()
		screen.show_offer(preload("res://run/director/ally_offer.gd").new({"who": PerkShopScreen.ENGINEER, "title": "Инженер",
			"scrap": MetaStore.scrap(), "rows": MetaPerks.rows(MetaPerks.ENGINEER)}))
		await physics_frames(2)
		for id in ROWS:
			check_eq(screen.row_text(id).contains(said), open, "«%s», open %s: %s" % [id, open, screen.row_text(id)])
		screen.close()
	return true
