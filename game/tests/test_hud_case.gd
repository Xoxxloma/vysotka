## Rules §8як.8: the HUD's one case - the run's chamber in its own round with a cartridge a shot (DrumLive.stock), the
## drum's places by their number, the plan's and the jam's line, the parts inside the case and clear of the lamp's corner.
extends TestCase

const CASE := preload("res://ui/hud_case.gd")
const CHAMBER := preload("res://ui/hud_chamber.gd")


## A drum that says the stock the test gives it.
class SaidDrum:
	extends DrumLive

	var most := 1
	var full := 1
	var fill := 0.0
	var held := 0.0
	var jammed := false
	var seal := false

	func is_enabled() -> bool:
		return true

	func is_jammed() -> bool:
		return jammed

	func is_sealed() -> bool:
		return seal

	func stock() -> STOCK:
		var out := STOCK.new()
		out.most = most
		out.ready = full
		out.fill = fill
		out.held = held
		return out


var _drum: SaidDrum
var _widget: DrumWidget


## The HUD's widget of a drum with «Импульс» its own chamber and `places` empty places.
func _stage(places: int = 5) -> void:
	_drum = SaidDrum.new()
	add_node(_drum)
	var layout: Array[StringName] = [&"wave"]
	for index in places:
		layout.append(Drum.EMPTY)
	_drum.drum.setup_augments(layout)
	_drum.combat_active = true
	_widget = DrumWidget.new()
	add_node(_widget)
	_widget.size = Vector2.ONE * HudDial.SIDE * HudDial.DRUM_SHARE
	_widget.bind(_drum)


func _fills() -> Array[float]:
	_widget.own.advance(0.0)
	var out: Array[float] = []
	for index in _widget.own.shots():
		out.append(snappedf(_widget.own.shot_fill(index), 0.01))
	return out


func test_a_cartridge_a_shot() -> bool:
	_stage()
	check_eq(_fills(), [1.0] as Array[float], "one shot: one cartridge, full")
	_drum.most = 3
	_drum.full = 3
	check_eq(_fills(), [1.0, 1.0, 1.0] as Array[float], "three shots: three")
	_drum.full = 1
	_drum.fill = 0.5
	check_eq(_fills(), [1.0, 0.5, 0.0] as Array[float], "one left: the next fills, the last waits")
	_drum.full = 0
	_drum.held = 0.4
	check_eq(_fills(), [0.5, 0.4, 0.0] as Array[float], "none left: the spare's half stands while the drum's own fills")
	check_eq(_widget.own.ready_shots(), 0, "and none to fire")
	_drum.fill = 0.9999
	check_eq(_widget.own.ready_shots(), 0, "a nearly full one is no ready one")
	return true


## The cartridges stand under the round, in the case's plate, however many.
func test_the_cartridges_keep_to_their_plate() -> bool:
	_stage()
	for most: int in [1, 2, 3]:
		_drum.most = most
		_fills()
		var row := _widget.own.shot_rect(0)
		for index in most:
			row = row.merge(_widget.own.shot_rect(index))
		var on_panel := Rect2(row.position + CHAMBER.PLACE.position, row.size)
		check(CASE.SHOTS.encloses(on_panel), "%d shots: %s in %s" % [most, on_panel, CASE.SHOTS])
		check_near(on_panel.get_center().x, CASE.CHAMBER_AT.x, "%d shots: centred under the chamber" % most, 0.01)
	return true


func test_a_ready_shot_flashes_a_new_place_does_not() -> bool:
	_stage()
	_drum.most = 2
	_fills()
	check(not _widget.own.is_flashing(), "a card gave one more shot: no flash")
	_drum.full = 2
	_fills()
	check(_widget.own.is_flashing(), "it charged: a flash")
	return true


## §8т.8: the word on the drum, the drum and the chamber grey; §8щ.3: the plan's line between the places at the foot.
func test_the_line_between_the_places() -> bool:
	_stage()
	check_eq(_widget.line_text(), "", "no plan, no jam: no words on the drum")
	_drum.slot_say = func(info: Dictionary) -> void: info["plan"] = 70.0
	_widget.advance(0.0)
	check_eq(_widget.line_text(), "ПЛАН 70 %", "§8щ.3 the plan")
	_drum.jammed = true
	_widget.advance(0.0)
	_widget.own.advance(0.0)
	check_eq(_widget.line_text(), "ПОМЕХИ", "§8т.8 the jam before it")
	check(_widget.is_jammed() and _widget.own.is_jammed(), "the drum and the chamber in the jam")
	return true


## §8яэ.4: under the Kadrovik's seal F fires nothing - the chamber grey as in a jam, no word of a jam; taken off, itself.
func test_the_sealed_chamber_is_grey() -> bool:
	_stage()
	_fills()
	check(not _widget.own.is_jammed(), "control: itself before")
	_drum.seal = true
	_widget.advance(0.0)
	_widget.own.advance(0.0)
	check(_widget.own.is_jammed(), "sealed: grey")
	check_eq(_widget.line_text(), "", "no word of a jam")
	_drum.seal = false
	_widget.own.advance(0.0)
	check(not _widget.own.is_jammed(), "the seal off: itself at once")
	return true


func test_the_places_stand_by_their_number() -> bool:
	for count: int in [5, 6]:
		_stage(count)
		check_eq(_widget.places().size(), count, "%d places" % count)
		var first := _widget.place_center(0)
		var last := _widget.place_center(count - 1)
		check_near(first.y, last.y, "%d places: two level on top" % count, 1.0)
		check(first.x > last.x, "%d places: the first on the right" % count)
	return true


## Everything stands on the case, the lamp's corner free of it all.
func test_the_parts_stand_on_the_case() -> bool:
	var body := CASE.outline()
	var lamp := PackedVector2Array([CASE.LAMP.position, Vector2(CASE.LAMP.end.x, CASE.LAMP.position.y), CASE.LAMP.end, Vector2(CASE.LAMP.position.x, CASE.LAMP.end.y)])
	for point in lamp:
		check(Geometry2D.is_point_in_polygon(point, body), "the lamp's corner on the case: %s" % point)
	check(CASE.LAMP.get_center().distance_to(HudDial.CENTRE) - CASE.LAMP.size.x * 0.5 > HudDial.PSY_MARK_OUT + 4.0, "clear of the psychosis arc")
	check(CASE.LAMP.get_center().distance_to(CASE.CHAMBER_AT) - CASE.LAMP.size.x * 0.5 > CHAMBER.RADIUS + 4.0, "clear of the chamber")
	check(CASE.LAMP.end.y < HudDial.PLATE_AT.y, "over the numbers")
	for at: Vector2 in [HudDial.CENTRE, CASE.CHAMBER_AT, CASE.SHOTS.get_center(), HudDial.PLATE_AT + HudDial.PLATE_SIZE * 0.5]:
		check(Geometry2D.is_point_in_polygon(at, body), "on the case: %s" % at)
	return true


## §8к.8: the shelter - no case; its talks' drum - the case with it, no numbers of the body.
func test_the_case_with_what_stands_on_it() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	var case := hud.get_node(^"Case") as Control
	var plate := case.get_node(^"Plate") as Control
	check(case.visible and plate.visible, "in a run: both")
	hud.set_shelter(true)
	check(not case.visible, "the shelter: none")
	hud.set_shelter_drum(true)
	check(case.visible and not plate.visible, "its talk's drum: the case, no health's numbers")
	hud.set_shelter(false)
	check(case.visible and plate.visible, "out of it: both again")
	hud.set_talk_open(true)
	check(not case.visible, "a talk's window in a room: none")
	return true
