## Acceptance, rules §8б.15, §8л: the choice of cards by the player's own keys - after a fight, «Переброс» in it, the
## next one: three cards each time, their pictures there in the frame the screen opens, no unfilled place in a word.
extends "res://tests/qa/qa_base.gd"

const SCREEN := preload("res://ui/card_choice_screen.gd")
const RUN_SEED := 1190
## §8б.15 «E — три на выбор».
const CARDS := 3

var _unfilled := RegEx.create_from_string("\\{\\w+|%[ds]")


func _screen() -> SCREEN:
	return overlay.find_child("CardChoiceScreen", true, false) as SCREEN


## The fight won, E at the upgrade: the screen of the choice open.
func _to_a_choice() -> bool:
	for _room: int in 4:
		await clear_room(60.0)
		await physics_frames(5)
		var lying := director.get_upgrade_pickups()
		if not lying.is_empty():
			place_player(lying[0].global_position)
			await physics_frames(2)
			await tap(&"interact")
			return _screen().visible
		if not await walk_through(next_door()):
			return false
	return false


func _check_cards(told: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var screen := _screen()
	check_eq(screen.cards().size(), CARDS, "§8б.15 %s: three cards" % told)
	for index: int in screen.cards().size():
		var id := StringName(str(screen.cards()[index].get("id", "")))
		ids.append(id)
		var poster := screen.card_poster(index)
		if SCREEN.poster_of(id) != null:
			check(poster != null and poster.is_visible_in_tree() and poster.texture == SCREEN.poster_of(id), "%s: «%s» with its picture" % [told, id])
		var words := visible_texts(screen.card_button(index))
		check(not "".join(words).strip_edges().is_empty(), "%s: «%s» has words" % [told, id])
	for word in visible_texts(screen):
		check(_unfilled.search(word) == null, "%s: no unfilled place: «%s»" % [told, word])
	return ids


func test_a_choice_after_a_fight_rerolled_and_the_next() -> bool:
	MetaStore.set_steps(&"reroll", 1)
	await start_main(RUN_SEED)
	no_hit_stop()
	player.health.invulnerable = true
	check_eq(director.rerolls_left(), 1, "control: «Переброс» bought")
	check(await _to_a_choice(), "the choice open at once")
	var first := _check_cards("the first")
	await press_key(KEY_X)
	await frames(2)
	check(_screen().visible, "§8л «Переброс»: the choice goes on")
	check_eq(director.rerolls_left(), 0, "§8л «Переброс»: spent")
	var second := _check_cards("rerolled")
	check(first != second, "§8л other cards: %s, %s" % [first, second])
	await press_key(KEY_1)
	await frames(3)
	check(not _screen().visible, "the choice made")
	check(director.taken_upgrades().has(StringName(second[0])), "«%s» taken" % second[0])
	check(await walk_through(next_door()), "on by the door")
	check(await _to_a_choice(), "the next choice open")
	_check_cards("the next")
	check(not _screen().extra_button().visible, "§8л no «Переброс» left")
	await press_key(KEY_2)
	await frames(3)
	check(not _screen().visible, "made too")
	await finish()
	return true
