## Acceptance, rules §8с.14 (49.P3, playtest task-49, the author: «между ярусами предлагаю добавить
## комнату, назвать «Схрон» — там аптечка на 50 хп + лишняя карта улучшений»; «референс комнаты можешь
## склеить из того, что мы брали для комнаты соседей»; the medkit «сделай такую же модель, как у карты»;
## game-developer's 52f11169, rules ed4b3d74):
## - a room between the tiers: after the stairs (E at the way up), before the next tier's room 1; so
##   before the roof too. Its own room (type `stash`): no fight, no rest, no enemy, no heal of its own;
##   «Схрон» on the place line;
## - the medkit «Аптечка +50»: E gives +50 health (`stash/heal`), never over the maximum; one. Its look
##   the upgrade card's parcel (its light, ring, turn), «+50» on its hologram;
## - the card: one upgrade, the usual choice of three, as after a room's reward;
## - what is not taken goes with the room; its door in the north leads to room 1;
## - its look: a neighbour's room (6.5 x 5 m) of their props - the storekeeper's shelves by the north
##   wall, the storeroom's boxes by the west one, a parts bin in a corner, a warm lamp, the workshops'
##   concrete; the card by the shelves, the medkit in the south-east corner, over 3 m apart;
## - the run's record: its own type `stash`; `stash/on` 0 - no stash, the stairs to room 1.
## Not here: the bot takes the medkit and the card (the soak's steps of the full check).
## Read by the code's names: RunDirector.room_type() (Tiers.STASH), basement_exit(), get_rewards() (the
## medkit, RewardPickup), get_upgrade_pickups(), offered_upgrades(), taken_upgrades(), is_rest_room();
## the pickups' Find (Model, FloorRing, FloorLight, Holo.shows) and Title; the layout's obstacles by kind
## (kit:<name>), surface, the lamps of the room; RunLog.snapshot() rooms' tier_type.
extends "res://tests/qa/qa_base.gd"

const STASH := &"stash"
const NAME := "Схрон"
const HEAL := 50.0
const SIZE := Vector2(6.5, 5.0)
const APART := 3.0
## «у северной стены», «у западной», «в углу»: the kit's block this near the wall(s).
const BY_WALL := 0.6
## «Карта у стеллажа»: the card this near the shelves' block.
const BY_SHELVES := 1.6
const TIER2 := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"stash/on": 1.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}
const ROOF := {&"run/roof": 1.0, &"run/start_tier": 3.0, &"roof/intro": 0.0, &"player/max_hp": 100000.0}


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("stash49")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)
	MetaStore.set_breakthroughs(1)


func _start(run_seed: int, more: Dictionary = {}) -> void:
	_fresh_meta()
	var all := TIER2.duplicate()
	all.merge(more, true)
	await start_main(run_seed, all)
	no_hit_stop()
	await physics_frames(5)


func _done() -> void:
	await finish()
	# A reward's heal re-applies the run's rewards on its source: none into the next suite.
	Tuning.remove_modifiers(&"tier_rewards")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


## The hero's health set to `hp` (a test's setup, not a hit: no armour, dodge or hurt in the way).
func _hurt_to(hp: float) -> void:
	player.health.hp = hp
	player.health.changed.emit(player.health.hp, player.health.max_hp)


func _type() -> StringName:
	return director.call(&"room_type")


## E at the stairs' way up (standing in its doorway, as test_qa_tier2_21): true once the room after
## the stairs is built - the stash, or with it off the tier's room 1.
func _up_the_stairs() -> bool:
	check(bool(director.call(&"on_stairs")), "control: on the stairs: %s" % room_label())
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while bool(director.call(&"on_stairs")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
	return not bool(director.call(&"on_stairs"))


func _medkit() -> RewardPickup:
	var rewards: Array = director.call(&"get_rewards")
	return rewards[0] if rewards.size() == 1 else null


func _card() -> Node3D:
	var cards: Array = director.call(&"get_upgrade_pickups")
	return cards[0] if cards.size() == 1 else null


## The room's flat point of `node` (x, z of the arena).
func _local(node: Node3D) -> Vector2:
	var at := arena.to_local(node.global_position)
	return Vector2(at.x, at.z)


## The block of the layout's kit `name` (kit:<name>), or an empty rect.
func _kit(name: String) -> Rect2:
	var layout := arena.layout
	for index in mini(layout.obstacles.size(), layout.obstacle_kinds.size()):
		if String(layout.obstacle_kinds[index]) == "kit:" + name:
			return layout.obstacles[index]
	return Rect2()


static func _off(point: Vector2, rect: Rect2) -> float:
	var dx := maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0)
	var dy := maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)
	return Vector2(dx, dy).length()


## 1: E at the stairs' way up - the stash, its own room on tier 2 before its room 1: «Схрон» on the
## place line, no fight, rest or enemy, no heal of its own, one medkit and one card; the record's type
## `stash`; its one door in the north. Left untaken, both go with the room; that door - tier 2's room 1.
func test_after_the_stairs_the_stash_then_the_tier_s_room_1() -> bool:
	await _start(49301, {&"player/max_hp": 100.0})
	check(await _up_the_stairs(), "§8с.14 E at the stairs' way up: out of the stairs")
	check_eq(_type(), STASH, "§8с.14 after the stairs the stash, its own type")
	check(int(director.run.level) == 2 and int(director.run.room) == 0, "§8с.14 before tier 2's room 1: %s" % room_label())
	check_eq(overlay.hud.get_room_text(), NAME, "§8с.14 «Схрон» on the place line")
	check(director.state != RunDirector.State.FIGHT and waves.get_enemies().is_empty(), "§8с.14 no fight, no enemy")
	check(not bool(director.call(&"is_rest_room")), "§8с.14 no rest either")
	# No heal of its own: hurt in it, the hero stays hurt.
	_hurt_to(40.0)
	var hurt := player.health.hp
	await game_seconds(3.0)
	check_near(player.health.hp, hurt, "§8с.14 no heal of its own: %.0f after 3 s" % player.health.hp, 0.01)
	var medkit := _medkit()
	var card := _card()
	check(medkit != null, "§8с.14 one medkit: %d" % (director.call(&"get_rewards") as Array).size())
	check(card != null, "§8с.14 one card: %d" % (director.call(&"get_upgrade_pickups") as Array).size())
	var log := (main.get(&"run_log") as RunLog).snapshot()
	var rooms: Array = log.get("rooms", [])
	var last: Dictionary = rooms[-1] if not rooms.is_empty() else {}
	check_eq(String(last.get("tier_type", "")), String(STASH), "§8с.14 the record: its own type `stash` (kind %s)" % last.get("kind", "?"))
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check_eq(open.size(), 1, "§8с.14 one door on")
	if open.size() != 1:
		await _done()
		return true
	var door := open[0] as Door
	var at := arena.to_local(door.global_position)
	check(absf(at.z + arena.layout.size.y * 0.5) <= 0.3, "§8с.14 its door in the north wall: z %.2f of %.2f" % [at.z, -arena.layout.size.y * 0.5])
	check(await walk_through(door.kind), "control: through its door")
	await physics_frames(5)
	check(int(director.run.level) == 2 and int(director.run.room) == 1, "§8с.14 its door - tier 2's room 1: %s" % room_label())
	check(_type() != STASH, "§8с.14 out of the stash: %s" % _type())
	check(not is_instance_valid(medkit) or not medkit.is_inside_tree(), "§8с.14 the medkit not taken goes with the room")
	check(not is_instance_valid(card) or not card.is_inside_tree(), "§8с.14 the card not taken goes with the room")
	var left := tree.get_nodes_in_group(RewardPickup.GROUP).filter(func(n: Node) -> bool: return main.is_ancestor_of(n) and not n.is_queued_for_deletion())
	check(left.is_empty(), "§8с.14 no medkit in room 1: %d" % left.size())
	await _done()
	return true


## 2: the medkit by E: +50 (from 30 of 100 to 80); one - E again gives nothing; titled «Аптечка +50»,
## its look the card's (the same model, its ring, light and turn), «+50» on its hologram.
func test_the_medkit_50_by_e_one_and_the_card_s_look() -> bool:
	await _start(49302, {&"player/max_hp": 100.0})
	check(await _up_the_stairs() and _type() == STASH, "control: in the stash")
	var medkit := _medkit()
	var card := _card()
	check(medkit != null and card != null, "control: its medkit and card")
	if medkit == null or card == null:
		await _done()
		return true
	check_eq(medkit.title(), "Аптечка +50", "§8с.14 titled «Аптечка +50»")
	var title := medkit.get_node_or_null(^"Title") as Label3D
	check(title != null and title.text == "Аптечка +50", "§8с.14 «Аптечка +50» over it: %s" % (title.text if title != null else "none"))
	# Its look: the card's parcel.
	var mine := medkit.get_node_or_null(^"Find")
	var its := card.get_node_or_null(^"Find")
	check(mine != null and its != null, "§8с.14 the medkit a parcel as the card (Find)")
	if mine != null and its != null:
		var model_a := mine.get_node_or_null(^"Model") as Node3D
		var model_b := its.get_node_or_null(^"Model") as Node3D
		check(model_a != null and model_b != null and model_a.scene_file_path == model_b.scene_file_path and model_a.get_meta(&"find", "") == model_b.get_meta(&"find", ""), "§8с.14 the card's model: %s, %s" % [model_a.scene_file_path if model_a != null else "none", model_b.scene_file_path if model_b != null else "none"])
		for part: String in ["FloorRing", "FloorLight", "Holo"]:
			check(mine.get_node_or_null(NodePath(part)) != null, "§8с.14 the medkit's %s as the card's" % part)
		var light_a := mine.get_node_or_null(^"FloorLight") as OmniLight3D
		var light_b := its.get_node_or_null(^"FloorLight") as OmniLight3D
		check(light_a != null and light_b != null and light_a.light_color.is_equal_approx(light_b.light_color), "§8с.14 the card's light")
		var shows: Variant = mine.get_node_or_null(^"Holo").get(&"shows") if mine.get_node_or_null(^"Holo") != null else []
		check(shows is Array and (shows as Array).any(func(text: Variant) -> bool: return String(text).contains("+50")), "§8с.14 «+50» on its hologram: %s" % [shows])
		if model_a != null:
			var yaw := model_a.global_basis.get_euler().y
			await game_seconds(0.5)
			check(absf(angle_difference(model_a.global_basis.get_euler().y, yaw)) > 0.05, "§8с.14 it turns, as the card")
	check(_local(medkit).distance_to(_local(card)) > APART, "§8с.14 over 3 m apart: %.2f m" % _local(medkit).distance_to(_local(card)))
	# +50 by E, from 30 of 100.
	_hurt_to(30.0)
	check_near(player.health.max_hp, 100.0, "control: 30 of 100", 0.01)
	place_player(medkit.global_position + Vector3(0.0, 0.0, 0.8))
	await physics_frames(3)
	await tap(&"interact")
	await physics_frames(3)
	check_near(player.health.hp, 30.0 + HEAL, "§8с.14 E by the medkit: +50", 0.01)
	check((director.call(&"get_rewards") as Array).is_empty() and (not is_instance_valid(medkit) or medkit.is_queued_for_deletion() or not medkit.is_inside_tree()), "§8с.14 one: gone once taken")
	check(_card() != null, "§8с.14 the card stays (E by the medkit takes nothing else)")
	var hp := player.health.hp
	await tap(&"interact")
	await physics_frames(3)
	check_near(player.health.hp, hp, "§8с.14 one: E again gives nothing", 0.01)
	await _done()
	return true


## 3: +50 never over the maximum: from 80 of 100 to 100.
func test_the_medkit_never_over_the_maximum() -> bool:
	await _start(49303, {&"player/max_hp": 100.0})
	check(await _up_the_stairs() and _type() == STASH, "control: in the stash")
	var medkit := _medkit()
	check(medkit != null, "control: its medkit")
	if medkit != null:
		_hurt_to(80.0)
		check_near(player.health.max_hp, 100.0, "control: 80 of 100", 0.01)
		place_player(medkit.global_position + Vector3(0.0, 0.0, 0.8))
		await physics_frames(3)
		await tap(&"interact")
		await physics_frames(3)
		check_near(player.health.hp, 100.0, "§8с.14 +50 from 80 of 100: 100, never over the maximum", 0.01)
		check_near(player.health.max_hp, 100.0, "§8с.14 the maximum stays", 0.01)
	await _done()
	return true


## 4: the card by E: the usual choice of three different cards, the game paused; one taken - the
## stash goes on, no second card, the run holds it.
func test_one_card_the_usual_choice_of_three() -> bool:
	await _start(49304, {&"player/max_hp": 100.0})
	check(await _up_the_stairs() and _type() == STASH, "control: in the stash")
	var card := _card()
	check(card != null, "control: its card")
	if card != null:
		var before: Dictionary = director.call(&"taken_upgrades")
		var count := 0
		for id: StringName in before:
			count += int(before[id])
		place_player(card.global_position + Vector3(0.6, 0.0, 0.0))
		await physics_frames(2)
		await tap(&"interact")
		await physics_frames(3)
		var offered: Array = director.call(&"offered_upgrades")
		var distinct := {}
		for id: StringName in offered:
			distinct[id] = true
		check(director.state == RunDirector.State.CHOOSE, "§8с.14 E by the card: its choice")
		check(offered.size() == 3 and distinct.size() == 3, "§8с.14 the usual choice of three different: %s" % [offered])
		check(tree.paused and overlay.cards.is_open() and overlay.cards.cards().size() == 3, "§8с.14 as after a room's reward: three cards, the game still")
		# §8яь.3 (task 67): the stash after a boss is a risk's choice - its card a level higher: a held one +2,
		# a new one at 2, never past 3. The first card's level as its card says it.
		var first: StringName = (overlay.cards.cards()[0] as Dictionary).get("id", &"")
		var held := int(before.get(first, 0))
		var brings := int(Upgrades.card(first).get("level", 1))
		check_eq(brings, mini(held + 2, 3), "§8яь.3 the stash after a boss: «%s» held %d comes a level higher" % [Upgrades.title_of(first), held])
		await press_key(KEY_1)
		await physics_frames(3)
		var after: Dictionary = director.call(&"taken_upgrades")
		var now := 0
		for id: StringName in after:
			now += int(after[id])
		check(director.state == RunDirector.State.CLEARED and not tree.paused and _type() == STASH, "§8с.14 one taken: back in the stash")
		check_eq(now, count + brings - held, "§8с.14 one card taken (task 67: its levels, +%d)" % (brings - held))
		check((director.call(&"get_upgrade_pickups") as Array).is_empty(), "§8с.14 one card: no second")
	await _done()
	return true


## 5: its look - a neighbour's room 6.5 x 5 m of their props: the storekeeper's shelves by the north
## wall, the storeroom's boxes by the west one, a parts bin in a corner, a warm lamp, the workshops'
## concrete; the card by the shelves, the medkit in the south-east.
func test_its_room_a_neighbour_s_of_their_props() -> bool:
	await _start(49305)
	check(await _up_the_stairs() and _type() == STASH, "control: in the stash")
	var layout := arena.layout
	var box := layout.bounds()
	print("STASH %s %s, bounds %s" % [layout.id, layout.size, box])
	check(layout.size.is_equal_approx(SIZE), "§8с.14 a neighbour's room 6.5 x 5 m: %s" % layout.size)
	var shelves := _kit("nb_store_shelves")
	var boxes := _kit("nb_storeroom")
	var bin := _kit("parts_bin")
	print("STASH shelves %s, storeroom %s, parts bin %s" % [shelves, boxes, bin])
	check(shelves.has_area() and shelves.position.y - box.position.y <= BY_WALL, "§8с.14 the storekeeper's shelves by the north wall: %s" % shelves)
	check(boxes.has_area() and boxes.position.x - box.position.x <= BY_WALL, "§8с.14 the storeroom's boxes by the west wall: %s" % boxes)
	if bin.has_area():
		var to_x := minf(bin.position.x - box.position.x, box.end.x - bin.end.x)
		var to_z := minf(bin.position.y - box.position.y, box.end.y - bin.end.y)
		check(to_x <= BY_WALL and to_z <= BY_WALL, "§8с.14 a parts bin in a corner: %.2f, %.2f m off its walls" % [to_x, to_z])
	else:
		check(false, "§8с.14 a parts bin")
	check_eq(layout.surface, RoomLayout.SURFACE_CONCRETE, "§8с.14 the workshops' concrete")
	var warm := 0
	for node in arena.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.is_visible_in_tree() and String(light.name).contains("Lamp"):
			var colour := light.light_color
			if colour.r > colour.b + 0.1 and colour.h >= 0.03 and colour.h <= 0.17:
				warm += 1
			print("STASH lamp %s %s" % [light.name, colour.to_html(false)])
	check(warm >= 1, "§8с.14 a warm lamp")
	var card := _card()
	var medkit := _medkit()
	if card != null and shelves.has_area():
		check(_off(_local(card), shelves) <= BY_SHELVES, "§8с.14 the card by the shelves: %.2f m off them" % _off(_local(card), shelves))
	if medkit != null:
		var at := _local(medkit)
		print("STASH medkit at %s, %.2f m from the south-east corner" % [at, at.distance_to(box.end)])
		check(at.x > box.get_center().x and at.y > box.get_center().y, "§8с.14 the medkit in the south-east: %s" % at)
	await _done()
	return true


## 6: so before the roof: E at the roof's stairs' way up - the stash; its door the roof's room 1.
## ДЕФЕКТ Q-36 (§8с.14 «В строке места — «Схрон»»; 52f11169, game-developer): before the roof the
## place line says the roof's name (its line goes by the roof's level first), not «Схрон». Pinned as
## it is: when fixed, this check goes red - turn it to «Схрон».
func test_before_the_roof_too() -> bool:
	await _start(49306, ROOF)
	check(await _up_the_stairs(), "control: out of the roof's stairs")
	check_eq(_type(), STASH, "§8с.14 before the roof the stash too")
	var place := overlay.hud.get_room_text()
	print("NOTE ДЕФЕКТ Q-36: the stash before the roof, its place line «%s»" % place)
	check(place != NAME and place == Tiers.name_of(int(director.run.level)), "ДЕФЕКТ Q-36 (§8с.14): before the roof the place line the roof's name, not «Схрон»: «%s»" % place)
	check(_medkit() != null and _card() != null, "§8с.14 its medkit and card")
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	if open.size() == 1 and await walk_through((open[0] as Door).kind):
		await physics_frames(5)
		check(Tiers.is_roof(int(director.run.level)) and int(director.run.room) == 1, "§8с.14 its door - the roof's room 1: %s" % room_label())
	else:
		check(false, "§8с.14 its one door on: %d" % open.size())
	await _done()
	return true


## 7: `stash/on` 0 - the stairs' way up to the tier's room 1 at once; the rule's numbers the defaults.
func test_off_the_stairs_lead_to_room_1() -> bool:
	await _start(49307, {&"stash/on": 0.0})
	check_near(Tuning.default_of(&"stash/on"), 0.0, "§8с.14 (task 51: the author - «схрон как бы и не нужен») the stash off by default (stash/on 0)")
	check_near(Tuning.default_of(&"stash/heal"), HEAL, "§8с.14 stash/heal 50")
	check(await _up_the_stairs(), "control: out of the stairs")
	check(_type() != STASH and int(director.run.level) == 2 and int(director.run.room) == 1, "§8с.14 stash/on 0: the stairs to room 1: %s %s" % [room_label(), _type()])
	await _done()
	return true


## The Trio of the room (the enemy with a persona).
func _her() -> Node3D:
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy.get(&"persona") != null:
			return enemy
	return null


## She falls for real (her health to nought, her creeps killed), as test_qa_tier2_21: true at
## Events.boss_fell.
func _her_fall() -> bool:
	var fell_now: Array[bool] = [false]
	var on_fell := func(_boss: Node3D) -> void: fell_now[0] = true
	Events.boss_fell.connect(on_fell)
	var steps := 0
	while not fell_now[0] and steps < 60 * 25:
		var boss := _her()
		if boss != null and steps % 30 == 0:
			var health: Variant = boss.get(&"health")
			if not (health is Health) and boss.has_node(^"Health"):
				health = boss.get_node(^"Health")
			if health is Health and (health as Health).hp > 0.0:
				(health as Health).invulnerable = false
				(health as Health).apply_hit(HitInfo.make((health as Health).hp + 10000.0, HitInfo.KIND_MELEE, player))
		for enemy in waves.get_enemies():
			if enemy != boss and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
		steps += 1
	Events.boss_fell.disconnect(on_fell)
	await physics_frames(10)
	return fell_now[0]


## 8: the whole way, as a run goes - the Trio down, her door, the stairs (as they were), E at their
## way up: the stash; its door: tier 2's room 1.
func test_from_the_trio_s_fall_by_the_stairs_into_the_stash() -> bool:
	await _start(49308, {&"run/start_tier": 1.0, &"run/start_at_boss": 1.0, &"player/max_hp": 100000.0})
	check(await _her_fall(), "control: she fell")
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check(not open.is_empty() and await walk_through((open[0] as Door).kind), "control: out of her room by her door")
	await physics_frames(5)
	check(bool(director.call(&"on_stairs")), "§8с.14 her door - the stairs first: %s" % room_label())
	check(await _up_the_stairs(), "§8с.14 E at the stairs' way up: out of the stairs")
	check_eq(_type(), STASH, "§8с.14 after the stairs the stash")
	check(_medkit() != null and _card() != null, "§8с.14 its medkit and card")
	var doors := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	if doors.size() == 1 and await walk_through((doors[0] as Door).kind):
		await physics_frames(5)
		check(int(director.run.level) == 2 and int(director.run.room) == 1, "§8с.14 its door - tier 2's room 1: %s" % room_label())
	else:
		check(false, "§8с.14 its one door on: %d" % doors.size())
	await _done()
	return true
