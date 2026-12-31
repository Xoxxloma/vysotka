extends TestCase
## Rules §8яяг: what a chamber's passive keeps for the hero's next deed is seen on him while it waits and only then - at
## his feet the next dash, on his drum the next shot, a line round him the next blow at him; a new room shows nothing of it.
## The enemies' red marks lie over the fire of «Керогаз» (art bible: danger reads over everything).

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const FEET := preload("res://drum/passives/feet_look.gd")
const HANDS := preload("res://drum/passives/fists_look.gd")
const POOL := preload("res://drum/fire_pool_look.gd")
const GUARD := preload("res://drum/passives/guard_look.gd")
const AHEAD := Vector3(0.0, 0.0, -3.0)
## Longer than any flight, pull or landing.
const OVER_SEC := 0.7

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super()


## `chamber` with `id` alone in the drum, one tough enemy ahead, one shot fired and over.
func _shot_over(chamber: StringName, id: StringName) -> Dummy:
	_rig = Rig.new(self, chamber, [id])
	var enemy := _rig.dummy(AHEAD)
	await physics_frames(3)
	check(not _at_the_feet() and not _on_the_hands() and not _round_him(), "%s: nothing waits yet" % id)
	check(_rig.rig.drum.fire(), "control: %s fired" % chamber)
	await _rig.wait(OVER_SEC)
	return enemy


func _seen(kind: Script) -> bool:
	return tree.root.find_children("*", "Node3D", true, false).any(
		func(node: Node) -> bool: return node.get_script() == kind and (node as Node3D).is_visible_in_tree())


func _at_the_feet() -> bool:
	return _seen(FEET)


func _on_the_hands() -> bool:
	return _seen(HANDS)


func _round_him() -> bool:
	return _rig.hero.find_children("*", "MeshInstance3D", true, false).any(
		func(node: Node) -> bool: return node.has_meta(GUARD.META) and (node as Node3D).visible)


func _new_room() -> void:
	Events.tier_room_started.emit(RoomInfo.new())
	await physics_frames(2)


func test_the_next_dash_is_seen_at_the_feet() -> bool:
	var chambers: Dictionary[StringName, StringName] = {&"lunge_after": &"lunge", &"harpoon_leash": &"harpoon", &"chain_touch": &"chain"}
	for id: StringName in chambers:
		var enemy := await _shot_over(chambers[id], id)
		check(_at_the_feet(), "%s: the dash is charged" % id)
		enemy.global_position = _rig.hero.global_position + Vector3(0.9, 0.0, 0.0)
		await physics_frames(2)
		check(_rig.hero.dash_toward(Vector3.BACK), "control: he dashes")
		await physics_frames(2)
		check(not _at_the_feet(), "%s: spent" % id)
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
		_rig.hero.teleport(Vector3.ZERO)
		enemy.global_position = AHEAD
		await physics_frames(2)
		check(_rig.rig.drum.fire(), "control: fired again")
		await _rig.wait(OVER_SEC)
		check(_at_the_feet(), "%s: charged anew" % id)
		await _new_room()
		check(not _at_the_feet(), "%s: a new room takes it" % id)
		_drop()
	return true


func _drop() -> void:
	_rig.close()
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	check(not _at_the_feet() and not _on_the_hands(), "given up, it leaves nothing on him")
	_rig = null


func test_the_next_shot_is_seen_on_the_drum() -> bool:
	await _shot_over(&"lunge", &"lunge_clean")
	check(_on_the_hands(), "«Чистый полёт»: a clean landing gathered")
	_rig.hero.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(not _on_the_hands(), "hurt: gone")
	_drop()
	_rig = Rig.new(self, &"rail", [&"rail_back"])
	await physics_frames(3)
	check(_rig.hero.dash_toward(Vector3.BACK), "control: he dashes")
	await _rig.wait(OVER_SEC)
	check(_on_the_hands(), "«Отражатель»: the beam is charged")
	check(_rig.rig.drum.fire(), "control: fired")
	await physics_frames(2)
	check(not _on_the_hands(), "spent")
	_drop()
	_rig = Rig.new(self, &"rail", [&"rail_focus"])
	var enemy := _rig.dummy(AHEAD)
	await physics_frames(3)
	var crit := HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero)
	crit.crit = true
	Events.enemy_hit.emit(enemy, crit)
	await physics_frames(1)
	check(_on_the_hands(), "«Фокус»: a crit gathered")
	await _new_room()
	check(not _on_the_hands(), "a new room takes it")
	return true


## The strike's charge too: on both fists.
func test_the_next_strike_is_seen_on_the_fists() -> bool:
	await _shot_over(&"wave", &"wave_strike")
	check(_on_the_hands(), "the strong strike is charged")
	await _new_room()
	check(not _on_the_hands(), "a new room takes it")
	return true


## The swings a hook charged: seen till the last of them.
func test_the_next_swings_are_seen_on_the_fists() -> bool:
	for id: StringName in [&"harpoon_winch", &"harpoon_flesh"]:
		var enemy := await _shot_over(&"harpoon", id)
		check(_on_the_hands(), "%s: charged" % id)
		await _new_room()
		check(not _on_the_hands(), "%s: a new room takes it" % id)
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
		enemy.global_position = AHEAD
		await physics_frames(2)
		check(_rig.rig.drum.fire(), "control: fired again")
		await _rig.wait(OVER_SEC)
		for swing in 3:
			check(_on_the_hands() or (id == &"harpoon_flesh" and swing > 0), "%s: %d spent" % [id, swing])
			enemy.clear_knockback()
			enemy.global_position = AHEAD * 0.45
			await _rig.punch()
			await _rig.wait(0.4)
		check(not _on_the_hands(), "%s: all spent" % id)
		_drop()
	return true


## «Накачка»: seen on the drum from the first swing that hit till the shot.
func test_the_pumped_wave_is_seen_on_the_drum() -> bool:
	_rig = Rig.new(self, &"wave", [&"wave_pump"])
	_rig.dummy(AHEAD * 0.4)
	await physics_frames(3)
	check(not _on_the_hands(), "no swing yet: nothing")
	for spent_by: StringName in [&"shot", &"room"]:
		await _rig.punch()
		await _rig.wait(0.4)
		check(_on_the_hands(), "a swing hit: charged")
		if spent_by == &"room":
			await _new_room()
		else:
			check(_rig.rig.drum.fire(), "control: fired")
			await physics_frames(2)
		check(not _on_the_hands(), "gone with the %s" % spent_by)
	return true


func test_the_shield_is_seen_round_him() -> bool:
	await _shot_over(&"harpoon", &"harpoon_shield")
	check(_round_him(), "the next blow at him goes to the hooked one")
	_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	await physics_frames(1)
	check(not _round_him(), "it did: the line is gone")
	return true


func test_the_red_marks_lie_over_the_fire() -> bool:
	var zone := Node3D.new()
	add_node(zone)
	var pool := POOL.Pool.dress(zone, 2.0, true)
	var red := Telegraph.shared_material().render_priority
	for part: Material in [pool.oil, pool.flame, pool.tongues, pool.tar]:
		check(part.render_priority < red, "the fire is drawn before the enemies' zones")
		check(part.render_priority < EnemyHealthBar.PRIORITY, "and before their bars")
	return true
