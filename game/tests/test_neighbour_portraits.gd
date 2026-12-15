## The neighbours' portraits in their talks (the author 10 Dec, 407cb2ac: one
## portrait each, assets/characters/<who>/portrait/portrait_v2_1.png; the lead):
## each speaker's picture in res://art/portraits/<who>/ - the neighbour's own voice,
## the queue's three by theirs; his line his portrait bright on the left and the
## hero's dimmed, the hero's line his bright and the neighbour's dimmed, as the
## three's in the basement; the stray thing as before (no portrait); the cat's
## picture there, said by nobody yet; the Brigade's foreman («foreman») still none.
extends TestCase

const IDS: Array[StringName] = [&"moonshiner", &"snitch", &"radio_ham", &"granny", &"pacesetter", &"storekeeper", &"lecturer", &"fixer", &"queue_oldman", &"queue_woman", &"queue_man"]


func test_each_neighbour_s_portrait_is_there() -> bool:
	for who: StringName in IDS:
		check(Dialogues.portrait(who, Dialogues.CALM) != null, "«%s»'s portrait in res://art/portraits" % who)
	for id: StringName in NeighbourTalks.TALKS:
		check(IDS.has(NeighbourTalks.portrait_of(id)), "%s speaks with a portrait: %s" % [id, NeighbourTalks.portrait_of(id)])
	check_eq(NeighbourTalks.portrait_of(ResidentEvents.QUEUE, NeighbourTalks.WOMAN), &"queue_woman", "the queue's woman her own")
	check_eq(NeighbourTalks.portrait_of(ResidentEvents.QUEUE, NeighbourTalks.MAN), &"queue_man", "the queue's man his own")
	check_eq(NeighbourTalks.portrait_of(ResidentEvents.QUEUE), &"queue_oldman", "«Крайний» the old man with the can")
	check_eq(NeighbourTalks.portrait_of(ResidentEvents.FOREMAN, NeighbourTalks.HERO), Dialogues.HERO, "the hero's lines his")
	check_eq(NeighbourTalks.portrait_of(ResidentEvents.STRAY_THING), &"", "the stray thing none")
	check(Dialogues.portrait(&"granny_cat", Dialogues.CALM) != null, "the cat's picture is there")
	check(not NeighbourTalks.PORTRAITS.values().has(&"granny_cat") and not NeighbourTalks.VOICES.values().has(&"granny_cat"), "said by nobody yet (the author says where)")
	check(Dialogues.portrait(&"foreman", Dialogues.CALM) == null, "the Brigade's foreman (BrigadeIntro.WHO) still none")
	var line := NeighbourTalks.opening(ResidentEvents.MOONSHINE, RandomNumberGenerator.new(), NeighbourTalks.GREET)
	check(not line.is_empty() and line[0].get("who", &"") == &"moonshiner", "each line says whose: %s" % [line])
	return true


func test_the_panel_bright_on_the_speaker() -> bool:
	var panel := TalkPanel.new()
	add_node(panel)
	await frames(1)
	panel.show_voice(&"snitch", &"snitch", false, "Стукач", "строка", -1, Color.WHITE)
	var shown := panel.portraits()
	check(String(shown["ally"]).contains("/snitch/"), "his line: his portrait: %s" % shown["ally"])
	check(shown["ally_bright"] and not shown["hero_bright"], "his bright, the hero's dimmed")
	panel.show_voice(&"snitch", Dialogues.HERO, true, "Рыжий", "строка", -1, Palette.HERO)
	shown = panel.portraits()
	check(String(shown["ally"]).contains("/snitch/") and String(shown["hero"]).contains("/hero/"), "the hero's line: the two")
	check(shown["hero_bright"] and not shown["ally_bright"], "the hero's bright, the snitch's dimmed")
	panel.show_voice(&"queue_oldman", &"queue_woman", false, "Женщина", "строка", -1, Color.WHITE)
	check(String(panel.portraits()["ally"]).contains("/queue_woman/"), "the queue's woman on the left")
	panel.show_voice(&"", &"", false, "Бродячая вещь", "строка", -1, Color.WHITE)
	check(not (panel.find_child("AllyFrame", true, false) as Control).visible and not (panel.find_child("HeroFrame", true, false) as Control).visible, "the stray thing: no frames, as before")
	return true


func test_the_talk_shows_its_speakers_portraits() -> bool:
	var panel := TalkPanel.new()
	add_node(panel)
	var talk := ResidentTalk.new()
	add_node(talk)
	await frames(1)
	talk.portrait = NeighbourTalks.portrait_of(ResidentEvents.QUEUE)
	var entries: Array[Dictionary] = [
		{"text": "раз", "name": "Женщина", "hero": false, "who": &"queue_woman"},
		{"text": "два", "name": "Рыжий", "hero": true, "who": Dialogues.HERO},
	]
	talk.start_lines("Крайний", entries, null)
	await frames(2)
	check(String(panel.portraits()["ally"]).contains("/queue_woman/"), "the first line the woman's: %s" % panel.portraits()["ally"])
	talk.index = 1
	talk.call(&"_show")
	var shown := panel.portraits()
	check(shown["hero_bright"] and String(shown["ally"]).contains("/queue_oldman/"), "the hero answers the queue: his bright, «Крайний» dimmed: %s" % [shown])
	talk.end()
	return true
