## The core's contracts of the extension points (docs/engineering.md §14 П3, П4, П9, П10, П11), by their rules: a
## body answers its role, name and traits; a boss's row is checked key by key; an offer is answered once and passes
## by when nobody takes it; the knobs' traits are names apart; the empty answers say nothing.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")


## A body of the fight with traits of its own (as a role's row or its script gives them).
class TraitBody:
	extends Actor

	func _init() -> void:
		traits = [Traits.METAL, Traits.NO_PULL]


## A boss's row with every key (BossDef.KEYS).
static func _boss_row() -> Dictionary:
	return {
		"id": &"probe_boss", "name_key": &"PROBE_BOSS", "role": &"probe_boss",
		"scene": "res://tests/extension/probe_boss.tscn", "room": "res://tests/extension/probe_boss_room.gd",
		"arena": &"probe_arena", "intro": "", "track": &"",
		"board": &"PROBE", "sign_key": &"PROBE_SIGN", "trophies": [&"probe_trophy"], "house_key": "probe_flag",
		"house_field": "probe", "house_line": &"PROBE_HOUSE",
	}


# --- П10: a body's traits --------------------------------------------------------------------------------

func test_a_body_has_the_traits_it_was_given_and_no_other() -> bool:
	var body := TraitBody.new()
	check(body.has_trait(Traits.METAL), "metal: given")
	check(body.has_trait(Traits.NO_PULL), "no pull: given")
	for kind: StringName in Traits.ALL.filter(func(k: StringName) -> bool: return k != Traits.METAL and k != Traits.NO_PULL):
		check(not body.has_trait(kind), "%s: not given" % kind)
	body.free()
	var plain := Actor.new()
	for kind: StringName in Traits.ALL:
		check(not plain.has_trait(kind), "a plain body (the hero's defaults): no %s" % kind)
	plain.free()
	return true


func test_each_trait_is_one_name() -> bool:
	var seen: Dictionary[StringName, bool] = {}
	for kind: StringName in Traits.ALL:
		check(kind != &"", "a trait has a name")
		check(not seen.has(kind), "%s: once" % kind)
		seen[kind] = true
	return true


# --- П3: a body's role and name ----------------------------------------------------------------------------

func test_a_body_keeps_its_role_and_name_when_packed() -> bool:
	var body := StubEnemy.make_scene(&"probe_role", "Пробник").instantiate() as Actor
	check(body != null, "the stand-in is an Actor")
	if body != null:
		check_eq(body.role, &"probe_role", "its role comes back from its scene")
		check_eq(body.display_name, "Пробник", "its name comes back from its scene")
		body.free()
	var plain := StubEnemy.make_scene().instantiate() as Actor
	if plain != null:
		check_eq(plain.role, &"", "no role given: none")
		check_eq(plain.display_name, "Заглушка", "no name given: the stand-in's own")
		plain.free()
	return true


# --- П4: a boss's row --------------------------------------------------------------------------------------

func test_a_boss_row_with_every_key_is_a_boss_and_its_fields_are_the_row() -> bool:
	var row := _boss_row()
	check_eq(BossDef.row_errors(row), PackedStringArray(), "a full row: nothing wrong")
	var boss := BossDef.from_row(row)
	check(boss != null, "a full row: a boss")
	if boss == null:
		return true
	check_eq(boss.id, &"probe_boss", "id")
	check_eq(boss.role, &"probe_boss", "its body's role")
	check_eq(boss.scene, "res://tests/extension/probe_boss.tscn", "its body's scene by path")
	check_eq(boss.room, "res://tests/extension/probe_boss_room.gd", "its room's rules by path")
	check_eq(boss.arena, &"probe_arena", "arena")
	check_eq(boss.intro, "", "no entrance")
	check_eq(boss.trophies, [&"probe_trophy"] as Array[StringName], "trophies")
	check_eq([boss.house_key, boss.house_field, boss.house_line], ["probe_flag", "probe", &"PROBE_HOUSE"], "the flag the house keeps of it")
	return true


func test_a_boss_row_missing_a_key_or_holding_one_more_is_no_boss() -> bool:
	var short := _boss_row()
	short.erase("arena")
	check_eq(BossDef.row_errors(short), PackedStringArray(["missing arena"]), "a missing key named")
	var long := _boss_row()
	long["hp"] = 900.0
	check_eq(BossDef.row_errors(long), PackedStringArray(["unknown hp"]), "an extra key named")
	return true


# --- П11: an offer -----------------------------------------------------------------------------------------

func test_an_offer_is_answered_once_by_an_offered_id() -> bool:
	var offer := Offer.new(&"probe_screen")
	offer.ids = [&"left", &"right"]
	var said: Array[StringName] = []
	var shut: Array[bool] = []
	offer.chosen.connect(func(id: StringName) -> void: said.append(id))
	offer.closed.connect(func() -> void: shut.append(true))
	check(not offer.answered(), "new: not answered")
	check(not offer.choose(&"middle"), "an id not offered: no answer")
	check(offer.choose(&"right"), "an offered id: the answer")
	check(not offer.choose(&"left"), "a second choice: not heard")
	offer.close()
	check_eq(said, [&"right"] as Array[StringName], "chosen once, the id chosen")
	check(shut.is_empty(), "answered: a close after it is not heard")
	check(offer.answered(), "answered")
	return true


func test_an_offer_nobody_takes_passes_by_to_its_fallback_or_closes() -> bool:
	var plain := Offer.new(&"probe_screen")
	plain.ids = [&"a"]
	var shut: Array[bool] = []
	plain.closed.connect(func() -> void: shut.append(true))
	check(not plain.taken(), "nobody took it")
	plain.pass_by()
	check_eq(shut.size(), 1, "no fallback: closed with no choice")
	var kept := Offer.new(&"probe_screen")
	kept.ids = [&"a", &"b"]
	kept.fallback = &"b"
	var said: Array[StringName] = []
	kept.chosen.connect(func(id: StringName) -> void: said.append(id))
	kept.pass_by()
	check_eq(said, [&"b"] as Array[StringName], "a fallback: chosen")
	var shown := Offer.new(&"probe_screen")
	shown.take()
	check(shown.taken(), "a screen took it")
	var shown_shut: Array[bool] = []
	shown.closed.connect(func() -> void: shown_shut.append(true))
	shown.after_sent()
	check(shown_shut.is_empty() and not shown.answered(), "sent and taken: it waits for its screen's answer")
	var sent := Offer.new(&"probe_screen")
	var sent_shut: Array[bool] = []
	sent.closed.connect(func() -> void: sent_shut.append(true))
	sent.after_sent()
	check_eq(sent_shut.size(), 1, "sent and taken by nobody: it passes by at once")
	return true


# --- П9: a knob's trait ------------------------------------------------------------------------------------

func test_each_knob_trait_is_one_name() -> bool:
	var seen: Dictionary[StringName, bool] = {}
	for kind: StringName in Knob.ALL:
		check(kind != Knob.NONE, "a trait is not NONE")
		check(not seen.has(kind), "%s: once" % kind)
		seen[kind] = true
	return true


# --- П3: the empty answers ---------------------------------------------------------------------------------

func test_an_answer_nobody_filled_says_nothing() -> bool:
	var room := RoomInfo.new()
	check_eq(room.decree, &"", "a room: no decree")
	check_eq(room.music_at, -1.0, "a room: no entry into a track")
	check(room.wave_line, "a room: the wave line shows")
	var shot := ShotResult.new()
	check_eq(shot.chamber, -1, "a shot: no chamber")
	check_eq(shot.misfire_reason, "", "a shot: no misfire")
	var summary := RunSummary.new()
	check_eq(summary.hp_fight4, -1.0, "§8ят.6: the fourth fighting room not reached")
	check(not summary.victory and not summary.passed, "a summary: no victory")
	check(summary.cards.is_empty() and summary.trophies.is_empty(), "a summary: nothing taken")
	return true
