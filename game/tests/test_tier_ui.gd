## Rules §8а.16-18, the tier on the screen: the room line names this room's type and the next («Ярус 1 ·
## комната 4/11 · бой · волна 1/2 · дальше: элитка»); no corner of carried modules; the screen before the
## climb on the overlay; the hints over a fork's ways out are the rules' words.
extends TestCase

const Contracts := preload("res://tests/stubs/contracts.gd")
const CLIMB_OFFER := preload("res://run/director/climb_offer.gd")


func _overlay() -> RunOverlay:
	var overlay := RunOverlay.new()
	add_node(overlay)
	return overlay


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	director.run = RunState.start(1)
	return director


func _room(type: StringName, next_type: StringName, fight: bool = true) -> RoomInfo:
	return Contracts.room({
		"level": 1, "room": 4, "rooms": 11, "fight": fight, "layout": &"corridor_t", "waves": 2,
		"type": type, "next_type": next_type, "path": Tiers.STAIRS, "tier_room": 4, "tier_rooms": 11,
	})


func test_the_room_line_names_this_room_s_type_and_the_next() -> bool:
	var overlay := _overlay()
	overlay.bind_director(_director())
	var director: RunDirector = overlay.get(&"_director")
	director.room_started.emit(_room(Tiers.FIGHT, Tiers.ELITE))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · дальше: элитка", "§8а.16 the room of all, its type, the next one's")
	Events.wave_started.emit(0, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · волна 1/2 · дальше: элитка", "the wave in between")
	director.room_started.emit(Contracts.room({"level": 1, "room": 2, "rooms": 6, "fight": true, "layout": &"open", "waves": 2}))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 2/6", "a room of the old levels after it: no type, no next")
	director.room_started.emit(_room(Tiers.REST_BOSS, Tiers.BOSS, false))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · отдых · дальше: босс", "a rest, then the boss")
	director.room_started.emit(_room(Tiers.BOSS, &""))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · босс", "the boss: nothing after")
	var old := Contracts.room({"level": 2, "room": 1, "rooms": 6, "fight": true, "layout": &"open", "waves": 2})
	director.room_started.emit(old)
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "the old levels as they were")
	return true


## Rules §8а.18: no corner «В РУКАХ» - modules are not
## carried, they go into the drum at once (§8а.11).
func test_there_is_no_corner_of_the_modules_carried() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
	director.run.carried = [&"arson"] as Array[StringName]
	Events.module_picked.emit(&"arson")
	check(overlay.hud.get_carried().is_empty(), "§8а.18 picked up: no corner")
	var corner := overlay.hud.find_child("Carried", true, false) as Control
	check(corner == null or not corner.is_visible_in_tree(), "nothing in the top right corner")
	return true


## Rules §8а.14а: the screen before the climb is on the overlay, bound to the director.
func test_the_screen_before_the_climb_is_on_the_overlay() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
	var screen := overlay.screen(CLIMB_OFFER.KIND) as BeforeClimbScreen
	check(screen != null and not screen.visible, "there, closed")
	var none := func(_id: StringName) -> bool: return false
	director.offer_due.emit(CLIMB_OFFER.new(10, 40, 25, [] as Array[StringName], 25, 1, none))
	check(screen.visible, "opens on the director's offer")
	check(screen.module_button().disabled and screen.hp_button().disabled, "10 scrap: both grey")
	check(not screen.nothing_button().disabled, "nothing is always open")
	return true


func test_the_hints_over_a_fork_are_the_rules_words() -> bool:
	check_eq(TierPlan.hint_of(Tiers.STAIRS), "Лестница: толпа, больше лома", "§8а.5 the stairs")
	check_eq(TierPlan.hint_of(Tiers.VENT), "Вентиляция: тесно, засады, быстро", "the vents")
	check_eq(TierPlan.hint_of(Tiers.FLATS), "Квартиры: опасности, чаще награды", "the flats")
	return true
