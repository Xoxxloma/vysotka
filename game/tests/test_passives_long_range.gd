extends TestCase
## Rules §8яяг.21: «Дальнобой» lengthens the metres of a chamber's own passives as it lengthens the chamber's, every one
## alike, under the common cap. For each: one between its metres without the card and with it is out of its reach without
## the card, within it with the card. On the game's defaults, the drum as the game rigs it.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SPOT := preload("res://drum/passives/arson/fire_spot.gd")
const SOURCE := &"test_passives_long_range"
const CARD := {&"long_range": 3}
const NO_CARD := {}
## Longer than a dash and than the longest flight.
const PAST := 0.7
## A canister thrown and landed.
const LANDED := 0.6
## The hook out to 6 m and its catch pulled back.
const BROUGHT := 0.7

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super()


## The drum anew with `chamber` and its `passive`, `cards` in the hero's hands, he at the origin, the bodies and the fires
## of before gone.
func _stage(chamber: StringName, passive: StringName, cards: Dictionary) -> void:
	if _rig == null:
		_rig = Rig.new(self, chamber, [])
	_rig.rig.effects.reset_history()
	Events.tier_room_started.emit(RoomInfo.new())
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(chamber, [])
	_rig.hold(chamber, [passive])
	Upgrades.apply(cards)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hero.give_dash_charges(1)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	_rig.hits.clear()
	await physics_frames(3)


## The knob `key` of `passive` and how far past it halfway to what the card makes of it.
func _between(passive: StringName, key: StringName) -> float:
	var own: float = PassiveEffect.of(passive).tuning[key]
	Upgrades.apply(CARD)
	var far := LEVELS.sizes().far
	Upgrades.clear()
	check(far > 1.1, "control: the card lengthens")
	return own * (1.0 + far) * 0.5


func _struck(enemy: Enemy, passive: StringName) -> int:
	return _rig.blows(enemy, passive).size()


func test_the_blast_at_the_end_of_the_chain() -> bool:
	var off := _between(&"chain_burst", &"chain_burst/radius")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"chain", &"chain_burst", cards)
		var last: Dummy = null
		for index in 5:
			last = _rig.dummy(Vector3(0.0, 0.0, -2.0 - 1.9 * index))
		var beside := _rig.dummy(last.position + Vector3(off, 0.0, 0.0))
		await physics_frames(2)
		_rig.fire(&"chain")
		check_eq(_struck(last, &"chain_burst"), 1, "control: the last bursts")
		check_eq(_struck(beside, &"chain_burst"), cards.size(), "«Перегруз», %s: one %.2f m from him" % [cards, off])
	return true


func test_the_spark_of_the_charged_fists() -> bool:
	var off := _between(&"chain_fists", &"chain_fists/radius")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"chain", &"chain_fists", cards)
		_rig.fire(&"chain")
		var struck := _rig.dummy(Vector3(0.0, 0.0, -1.4))
		var beside := _rig.dummy(Vector3(0.0, 0.0, -1.4 - off))
		await physics_frames(2)
		await _rig.punch()
		check_eq(_struck(beside, &"chain_fists"), cards.size(), "«Статика», %s: the spark goes %.2f m" % [cards, off])
		check_eq(_struck(struck, &"chain_fists"), 1 - cards.size(), "%s: nobody in reach - to him himself" % cards)
		await _rig.wait(PAST)
	return true


func test_a_dash_by_one_lets_the_bolt_off() -> bool:
	var off := _between(&"chain_touch", &"chain_touch/near")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"chain", &"chain_touch", cards)
		_rig.fire(&"chain")
		var beside := _rig.dummy(Vector3(off, 0.0, -2.0))
		await physics_frames(2)
		check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
		await _rig.wait(PAST)
		check_eq(_struck(beside, &"chain_touch"), cards.size(), "«Контакт», %s: one %.2f m off his way" % [cards, off])
		await _rig.wait(1.2)
	return true


func test_the_blow_stopped_throws_off() -> bool:
	var off := _between(&"lunge_guard", &"lunge_guard/radius")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"lunge", &"lunge_guard", cards)
		await _stopped()
		var beside := await _burst_on(off)
		check_eq(_struck(beside, &"lunge_guard"), cards.size(), "«Подушка безопасности», %s: one %.2f m from him" % [cards, off])
	return true


## All that lengthens a shot together: +module/size_most, a passive's metres too.
func test_a_passive_s_metres_stop_at_the_common_cap() -> bool:
	var own: float = PassiveEffect.of(&"lunge_guard").tuning[&"lunge_guard/radius"]
	var most := own * (1.0 + LEVELS.tuned(&"module/size_most"))
	Tuning.add_modifier(SOURCE, &"module/reach_scale", Tuning.Op.ADD, 2.0)
	for row: Array in [[most - 0.1, 1], [most + 0.1, 0]]:
		await _stage(&"lunge", &"lunge_guard", CARD)
		await _stopped()
		var beside := await _burst_on(row[0] as float)
		check_eq(_struck(beside, &"lunge_guard"), row[1] as int, "%.2f m, the cap %.2f" % [row[0], most])
	return true


## A flight of «Стриж», landed.
func _stopped() -> void:
	check(_rig.rig.drum.fire(), "control: F")
	await _rig.wait(PAST)


## One `off` m from the hero as «Подушка безопасности» stops a blow at him.
func _burst_on(off: float) -> Dummy:
	var beside := _rig.dummy(_rig.hero.global_position + Vector3(off, 0.0, 0.0))
	await physics_frames(2)
	check(not _rig.hero.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE)), "control: stopped")
	await _rig.wait(0.1)
	return beside


func test_the_dash_that_carries_the_fire() -> bool:
	var reach := _between(&"arson_trail", &"arson_trail/reach")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"arson", &"arson_trail", cards)
		_rig.fire(&"arson")
		await _rig.wait(LANDED)
		_rig.hero.teleport(Vector3.ZERO)
		var by := _rig.dummy(Vector3(1.5, 0.0, 0.0))
		by.position.z = by.body_radius + reach
		# He stands against the hero as he dashes off, right behind him.
		var behind := _rig.dummy(Vector3(-(by.body_radius + Hero.BODY_RADIUS), 0.0, 0.0))
		await physics_frames(2)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
		await _rig.wait(PAST)
		check_eq(_struck(by, &"arson_trail"), cards.size(), "«Дорожка», %s: his side %.2f m off the way" % [cards, reach])
		check_eq(_struck(behind, &"arson_trail"), 0, "%s: one he dashes off from is not on his way" % cards)
		await _rig.wait(1.2)
	return true


func test_the_strip_of_fire() -> bool:
	var half := _between(&"arson_trail", &"arson_trail/width") * 0.5
	for cards: Dictionary in [NO_CARD, CARD]:
		await _stage(&"arson", &"arson_trail", cards)
		_rig.fire(&"arson")
		await _rig.wait(LANDED)
		var pool := Vector3(0.0, 0.0, -5.0)
		_rig.hero.teleport(pool)
		await physics_frames(2)
		check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes out of the pool")
		await _rig.wait(PAST)
		var strip := _strip()
		check(strip != null and strip.covers(pool + Vector3(1.0, 0.0, 0.0)), "control: a strip lies")
		if strip != null:
			check_eq(strip.covers(pool + Vector3(1.0, 0.0, half)), cards == CARD, "«Дорожка», %s: %.2f m off its middle" % [cards, half])
		await _rig.wait(1.2)
	return true


func _strip() -> SPOT:
	for node in tree.root.find_children("*", "Node3D", true, false):
		if node is SPOT and not node.is_queued_for_deletion():
			return node as SPOT
	return null


func test_the_leash_reaches_farther() -> bool:
	var off := _between(&"harpoon_leash", &"harpoon_leash/near")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _leash(off, cards, cards.size())
	return true


func test_the_winch_reaches_farther() -> bool:
	var off := _between(&"harpoon_winch", &"harpoon_winch/radius")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _caught(&"harpoon_winch", cards)
		var beside := _rig.dummy(_rig.hero.global_position + Vector3(off, 0.0, 0.0))
		await physics_frames(2)
		await _rig.punch()
		await _rig.wait(PAST)
		check_eq(beside.global_position.distance_to(_rig.hero.global_position) < off - 1.0, cards == CARD, "«Лебёдка», %s: one %.2f m off" % [cards, off])
	return true


func test_the_second_pull_sweeps_wider() -> bool:
	var off := _between(&"harpoon_sling", &"harpoon_sling/reach")
	for cards: Dictionary in [NO_CARD, CARD]:
		await _second_pull(off, cards, cards.size())
	return true


## The hero's own measure, no metres of a shot: how near a caught one is to leave F to the drum.
func test_by_the_hero_is_as_near_with_the_card() -> bool:
	for cards: Dictionary in [NO_CARD, CARD]:
		for row: Array in [[2.4, false], [2.6, true]]:
			var hooked := await _caught(&"harpoon_sling", cards)
			hooked.global_position = Vector3(0.0, 0.0, -(row[0] as float))
			check_eq(_rig.rig.drum.fire(), row[1] as bool, "«Подсечка», %s: he is %.1f m off" % [cards, row[0]])
			await _rig.wait(BROUGHT)
	return true


func test_the_harpoon_s_metres_stop_at_the_common_cap() -> bool:
	var cap := 1.0 + LEVELS.tuned(&"module/size_most")
	var near: float = PassiveEffect.of(&"harpoon_leash").tuning[&"harpoon_leash/near"] * cap
	var reach: float = PassiveEffect.of(&"harpoon_sling").tuning[&"harpoon_sling/reach"] * cap
	Tuning.add_modifier(SOURCE, &"module/reach_scale", Tuning.Op.ADD, 2.0)
	for row: Array in [[-0.1, 1], [0.1, 0]]:
		await _leash(near + (row[0] as float), CARD, row[1] as int)
		await _second_pull(reach + (row[0] as float), CARD, row[1] as int)
	return true


## One «Гарпун» of `passive` brought to the hero.
func _caught(passive: StringName, cards: Dictionary) -> Enemy:
	await _stage(&"harpoon", passive, cards)
	var hooked := CREEP_SCENE.instantiate() as Enemy
	hooked.setup(null, null)
	hooked.position = Vector3(0.0, 0.0, -6.0)
	add_node(hooked)
	hooked.health.set_max_hp(Rig.TOUGH)
	hooked.health.reset()
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "control: F")
	await _rig.wait(BROUGHT)
	check(Shot.flat(hooked.global_position).length() < 2.0, "control: brought")
	return hooked


## The hero dashes with the caught one `off` m from him.
func _leash(off: float, cards: Dictionary, blows: int) -> void:
	var hooked := await _caught(&"harpoon_leash", cards)
	hooked.global_position = Vector3(0.0, 0.0, -off)
	await physics_frames(1)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: he dashes")
	await _rig.wait(PAST)
	check_eq(_struck(hooked, &"harpoon_leash"), blows, "«Поводок», %s: he is %.2f m off" % [cards, off])


## F again with one whose side is `off` m from the caught one's way.
func _second_pull(off: float, cards: Dictionary, blows: int) -> void:
	var hooked := await _caught(&"harpoon_sling", cards)
	hooked.global_position = Vector3(0.0, 0.0, -6.0)
	var by := _rig.dummy(Vector3(0.0, 0.0, -3.5))
	by.position.x = by.body_radius + off
	await physics_frames(1)
	check(_rig.rig.drum.fire(), "control: F again")
	await _rig.wait(BROUGHT)
	check_eq(_struck(hooked, &"harpoon_sling"), 1, "control: he is pulled")
	check_eq(_struck(by, &"harpoon_sling"), blows, "«Подсечка», %s: one %.2f m off his way" % [cards, off])
