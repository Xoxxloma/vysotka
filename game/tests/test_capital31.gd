## Rules §8ям.6 (task 31.11; the lead's 093642f): «Капремонт» in the real scene -
## its own rooms (two a tier, CapitalRooms); the floor's sections
## (decree/capital_cell 4 m, a size's rest to the edges), none by a door or a
## way in or under a thing; a fall by the clock (decree/capital_period 10-12 s)
## or sooner by the kills (1/N of the room's enemies), never within
## decree/capital_gap; its warning decree/capital_warn 3 s (a red outline,
## cracks, dust; the enemies walk off it, a stunned one stays); fallen, a pit:
## a flung enemy falls, one on it falls with it, the hero never - set out beside
## it, its edge a wall to him in a dash too; the floor stays joined to the doors,
## ~decree/capital_keep 40 % of it at most down... left; its look no black
## hole; the record's counters.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_capital31"
const CAPITAL := preload("res://run/decrees/capital.gd")

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


## The scene gone (between a test's runs; its checks and knobs kept).
func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on `tier`, «Капремонт» forced (decree/force 1).
func _run(tier: int = 1, seed: int = 31110) -> void:
	_knob(&"decree/force", 1.0)
	_knob(&"run/tiers", float(maxi(tier, 1)))
	_knob(&"run/start_tier", float(tier))
	_knob(&"wave/spawn_telegraph", 0.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)


## Into the tier's first fighting room: its decree (null without one).
func _fight() -> Decree:
	for index in _director.plan().size():
		if Decree.fits(_director.plan().type_of(index + 1)):
			_director.run.room = index + 1
			_director.start_room()
			await physics_frames(3)
			return _director.decree()
	return null


func _player() -> Player:
	return _scene.get(&"player") as Player


## Quick falls for the mechanics' tests (their numbers by their own knobs), a
## section a fall and none down at the start (31.11d's pair and start: their own test).
func _quick() -> void:
	_single()
	_knob(&"decree/capital_period", 2.0)
	_knob(&"decree/capital_period_spread", 0.0)
	_knob(&"decree/capital_gap", 1.0)
	_knob(&"decree/capital_warn", 0.6)


## One section a fall, none down as the room is entered, the first by the clock
## (the tests of before 31.11d).
func _single() -> void:
	_knob(&"decree/capital_group", 1.0)
	_knob(&"decree/capital_start", 0.0)
	_knob(&"decree/capital_first", -1.0)


func _until(what: Callable, most: float) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / 60.0
	return what.call()


func test_its_rooms_and_their_sections() -> bool:
	for tier: int in [1, 2]:
		await _run(tier)
		var decree := await _fight()
		check(decree != null and decree.id == Decree.CAPITAL, "control: tier %d's fight «Капремонт»" % tier)
		if decree == null:
			_close()
			continue
		var layout := _director.ctx.arena.layout as RoomLayout
		var ids: Array[StringName] = CapitalRooms.TIER_1 if tier == 1 else CapitalRooms.TIER_2
		var place := StringName(String(layout.id).trim_suffix(AssemblyPicks.MIRRORED))
		check(ids.has(place), "§8ям.6 tier %d: one of its own rooms (%s)" % [tier, layout.id])
		var sections: Array[Rect2] = decree.get(&"sections")
		var can_fall: Array[bool] = decree.get(&"can_fall")
		check(sections.size() >= 12, "control: its sections (%d)" % sections.size())
		var area := 0.0
		for rect in sections:
			area += rect.get_area()
			check(rect.size.x >= 1.6 and rect.size.y >= 1.6, "§8ям.6 no section narrower than 1.6 m (R-55): %s" % rect)
		check_near(area, layout.bounds().get_area(), "§8ям.6 its sections the whole floor", 0.01)
		for index in sections.size():
			if not can_fall[index]:
				continue
			for door in layout.doors:
				check(not sections[index].grow(2.0).has_point(door), "§8ям.6 none falls within 2 m of a door")
			for way in layout.entry_points:
				check(not sections[index].grow(2.0).has_point(way), "§8ям.6 none falls within 2 m of a way in")
			for obstacle in layout.obstacles:
				check(not obstacle.intersects(sections[index]), "§8ям.6 none falls under a thing or a column")
		var due := int(decree.get(&"falls_due"))
		check(due >= 4, "control: falls due %d of %d (%d may)" % [due, sections.size(), can_fall.count(true)])
		check(float(sections.size() - due) / float(sections.size()) >= Decree.knobs_of(Decree.CAPITAL)[&"decree/capital_keep"] - 0.05, "§8ям.6 ~40 %% of the floor kept: %d of %d" % [sections.size() - due, sections.size()])
		check(float(sections.size() - due) / float(sections.size()) <= 0.5, "§8ям.6 down to ~40 %%, not far over: %d of %d kept" % [sections.size() - due, sections.size()])
		_close()
	# A size's rest goes to its edge cells.
	var cuts: Array[float] = CAPITAL._cuts(0.0, 22.0, 4.0)
	check_eq(cuts, [0.0, 5.0, 9.0, 13.0, 17.0, 22.0] as Array[float], "§8ям.6 22 m in 4 m cells: the 2 m rest to the edges")
	return true


func test_a_fall_its_warning_its_pit() -> bool:
	_quick()
	await _run(1)
	var decree := await _fight()
	check(decree != null, "control: the decree")
	if decree == null:
		return true
	_player().health.invulnerable = true
	var arena := _director.ctx.arena as Arena
	check(await _until(func() -> bool: return int(decree.get(&"warned")) >= 0, 4.0), "§8ям.6 a section warned by the clock")
	var index := int(decree.get(&"warned"))
	var rect: Rect2 = (decree.get(&"sections") as Array)[index]
	await physics_frames(2)
	check(arena.layout.blocks.has(rect), "§8ям.6 warned, its floor off the enemies' ways")
	check(arena.find_child("CapitalCracks", true, false) != null, "§8ям.6 its cracks")
	var telegraph := arena.find_child("CapitalTelegraph", true, false) as Telegraph
	check(telegraph != null and telegraph.visible, "§8ям.6 its red outline (a danger's telegraph)")
	var frames := 2
	while not (decree.get(&"fallen") as Array)[index] and frames < 120:
		await physics_frames(1)
		frames += 1
	check_near(float(frames) / 60.0, 0.6, "§8ям.6 it falls decree/capital_warn after its warning", 0.05)
	check(arena.layout.drops.has(rect), "§8ям.6 fallen, a pit: a flung enemy falls there")
	check(not arena.layout.blocks.has(rect), "control: its block become a drop")
	check(arena.find_child("CapitalRail%d" % index, true, false) != null, "§8ям.6 a rail to the walkers, the hero too")
	check(arena.find_child("CapitalEdge%d" % index, true, false) == null, "§2.13 (task 41) no wall of the hero's own over it: a dash carries him over")
	var pit := arena.find_child("CapitalPit%d" % index, true, false)
	check(pit != null and (pit.get_node(^"Well") as MeshInstance3D).material_override is ShaderMaterial, "§8ям.6 its look the shaft of a floor down (no black hole)")
	check_eq(int(decree.counters.get("sections", 0.0)), 1, "§8ям.5 the record counts it")
	return true


func test_the_enemies_walk_off_one_stunned_falls() -> bool:
	_quick()
	_knob(&"decree/capital_warn", 2.5)
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	_player().health.invulnerable = true
	var arena := _director.ctx.arena as Arena
	var waves := _director.ctx.waves as WaveDirector
	check(await _until(func() -> bool: return waves.get_enemies().size() >= 2, 6.0), "control: two enemies in")
	check(await _until(func() -> bool: return int(decree.get(&"warned")) >= 0, 4.0), "control: a section warned")
	var index := int(decree.get(&"warned"))
	var rect: Rect2 = (decree.get(&"sections") as Array)[index]
	var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	var enemies := waves.get_enemies()
	var walker := enemies[0] as Enemy
	var stunned := enemies[1] as Enemy
	walker.global_position = middle + Vector3(-0.6, 0.0, 0.0)
	stunned.global_position = middle + Vector3(0.6, 0.0, 0.0)
	stunned.stun(10.0)
	var fell := [0]
	Events.enemy_fell.connect(func(_e: Node3D, _at: Vector3) -> void: fell[0] = int(fell[0]) + 1)
	await _until(func() -> bool: return (decree.get(&"fallen") as Array)[index], 4.0)
	await physics_frames(2)
	check(is_instance_valid(walker) and not walker.health.is_dead() and not rect.has_point(Vector2(arena.to_local(walker.global_position).x, arena.to_local(walker.global_position).z)), "§8ям.6 an enemy walks off the cracked section")
	check(not is_instance_valid(stunned) or stunned.health.is_dead(), "§8ям.6 a stunned one on it falls with it")
	check(int(fell[0]) >= 1 and float(decree.counters.get("fell", 0.0)) >= 1.0, "§8ям.5 its fall counted: %d" % int(decree.counters.get("fell", 0.0)))
	return true


## The melee enemies in the room (creeps, brutes and theirs).
func _melee(waves: WaveDirector) -> Array[Enemy]:
	var melee: Array[Enemy] = []
	for node in waves.get_enemies():
		if node is Creep or node is Brute:
			melee.append(node as Enemy)
	return melee


## 31.11b (QA's test_qa_decree_capital31, seed 30601: a creep standing with no
## target mid-section was nudged 1.99 m in the 3 s and fell 1 cm short): the
## cracked section a telegraph - one standing with no target in the middle of a
## section (decree/capital_cell 4 m: its way off 2 m) walks off at its own run
## within the warning (its default decree/capital_warn 3 s), alive on the floor
## that stays; one after the hero in the middle of the next walks off too and
## keeps him. Nobody near either (a neighbour's push is no walk). Red on 6a2902a:
## the standing one nudged short of the edge, down with the section.
func test_one_standing_mid_section_walks_off_in_time() -> bool:
	# No fall by the clock or the kills: the test cracks its own sections.
	_single()
	_knob(&"decree/capital_period", 120.0)
	_knob(&"decree/capital_period_spread", 0.0)
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	_player().health.invulnerable = true
	var arena := _director.ctx.arena as Arena
	var waves := _director.ctx.waves as WaveDirector
	# Two melee ones (a ranged one aiming as the floor cracks stays by the rule).
	check(await _until(func() -> bool: return _melee(waves).size() >= 2, 6.0), "control: two melee enemies in")
	var melee := _melee(waves)
	if melee.size() < 2:
		return true
	check_eq(int(decree.get(&"warned")), -1, "control: no section cracked yet")
	# Two sections that may fall, the farthest apart.
	var sections: Array = decree.get(&"sections")
	var can_fall: Array = decree.get(&"can_fall")
	var pair := [-1, -1]
	var apart := 0.0
	for a in sections.size():
		for b in sections.size():
			var gap := (sections[a] as Rect2).get_center().distance_to((sections[b] as Rect2).get_center())
			if can_fall[a] and can_fall[b] and gap > apart:
				apart = gap
				pair = [a, b]
	if pair[0] < 0:
		check(false, "control: two sections that may fall")
		return true
	var fell := [0]
	Events.enemy_fell.connect(func(_e: Node3D, _at: Vector3) -> void: fell[0] = int(fell[0]) + 1)
	var idle := melee[0]
	var hunter := melee[1]
	idle.target = null
	for step: Array in [[idle, pair[0], "one standing with no target"], [hunter, pair[1], "one after the hero"]]:
		var enemy: Enemy = step[0]
		var index: int = step[1]
		var rect: Rect2 = sections[index]
		check_near(float(decree.call(&"_distance_off", rect, rect.get_center())), 2.0, "control: %s: its way off from the middle 2 m" % step[2], 0.01)
		var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
		enemy.global_position = Vector3(middle.x, enemy.global_position.y, middle.z)
		await physics_frames(2)
		decree.call(&"_warn", index)
		check_near(float(decree.get(&"warn_left")), 3.0, "control: its warning the default 3 s", 0.001)
		await _until(func() -> bool: return (decree.get(&"fallen") as Array)[index], 4.0)
		await physics_frames(2)
		check((decree.get(&"fallen") as Array)[index], "control: %s: the section fell" % step[2])
		var alive := is_instance_valid(enemy) and not enemy.health.is_dead()
		var local := arena.to_local(enemy.global_position) if is_instance_valid(enemy) else Vector3.ZERO
		var off := rect.get_center().distance_to(Vector2(local.x, local.z))
		check(alive and not rect.has_point(Vector2(local.x, local.z)), "§8ям.6 %s walks off the cracked section in its 3 s (%.2f m off its middle)" % [step[2], off])
		if not alive:
			return true
	check_eq(int(fell[0]), 0, "§8ям.6 nobody fell")
	check(hunter.target == _player(), "§8ям.6 its target kept through the walk off")
	check(not hunter.has_method(&"is_walking_off") or not bool(hunter.call(&"is_walking_off")), "its walk off over once the section is down")
	return true


## 31.11d (rules 197daa4, a3e06f3; the critic's measure after 31.11c: the
## author's rooms 12-35 s, 94 % of the floor left at the last wave): by its own
## knobs (decree/capital_group, decree/capital_start, decree/capital_first) the
## room comes in with its start's sections down - pits from its first frame,
## quiet (no fall counted, nobody down them), none by a door, the floor joined -
## its first crack decree/capital_first after the first wave is in (the clock's
## period 60 s here), and a fall takes decree/capital_group sections joined side
## by side in a line under one crack: one outline, all warned the same 3 s, all
## down at once, the record + their count.
func test_a_fall_takes_a_line_the_room_comes_in_part_fallen() -> bool:
	_knob(&"decree/capital_period", 60.0)
	_knob(&"decree/capital_period_spread", 0.0)
	var knobs := Decree.knobs_of(Decree.CAPITAL)
	var group := int(knobs[&"decree/capital_group"])
	var first := float(knobs[&"decree/capital_first"])
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	_player().health.invulnerable = true
	var layout := (_director.ctx.arena as Arena).layout
	var sections: Array = decree.get(&"sections")
	var can_fall: Array = decree.get(&"can_fall")
	var start: Array = decree.get(&"fallen_at_start")
	check_eq(start.size(), int(knobs[&"decree/capital_start"]), "§8ям.6 (31.11d) the room comes in with decree/capital_start sections down")
	check_eq((decree.get(&"fallen") as Array).count(true), start.size(), "§8ям.6 only those down at the start")
	for index: int in start:
		check(can_fall[index], "§8ям.6 one down at the start may fall (none by a door, a way in, a thing): %d" % index)
		check(layout.drops.has(sections[index]), "§8ям.6 a pit from the first frame (the layout's drops): %d" % index)
	check(bool(decree.call(&"_keeps_floor_joined", -1)), "§8ям.6 the floor joined with them down")
	check_eq(int(decree.counters.get("sections", -1.0)), 0, "§8ям.5 the start's sections no fall of the fight")
	check_eq(int(decree.counters.get("fell", -1.0)), 0, "§8ям.6 nobody down them at the start")
	# The first fall of the fight: decree/capital_first after the first wave is in.
	var waves := _director.ctx.waves as WaveDirector
	check(await _until(func() -> bool: return not waves.get_enemies().is_empty(), 6.0), "control: the first wave in")
	var waited := 0.0
	while (decree.get(&"cracked") as Array).is_empty() and waited < 6.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(waited <= first + 0.2, "§8ям.6 (31.11d) the first crack %.1f s after the first wave in (decree/capital_first %.1f, not the clock's 60): %.2f s" % [first, first, waited])
	var pair: Array = (decree.get(&"cracked") as Array).duplicate()
	check_eq(pair.size(), group, "§8ям.6 (31.11d) a fall takes decree/capital_group sections")
	for k in range(1, pair.size()):
		var a: Rect2 = sections[pair[k - 1]]
		var b: Rect2 = sections[pair[k]]
		var joint := a.grow(0.01).intersection(b.grow(0.01))
		check(joint.has_area() and maxf(joint.size.x, joint.size.y) >= minf(minf(a.size.x, a.size.y), minf(b.size.x, b.size.y)) - 0.05, "§8ям.6 joined by a whole side, in a line: %s, %s" % [a, b])
	check_near(float(decree.get(&"warn_left")), 3.0, "§8ям.6 all under one crack, its 3 s", 0.05)
	var frames := 0
	while not (decree.get(&"cracked") as Array).is_empty() and frames < 240:
		await physics_frames(1)
		frames += 1
	var fallen: Array = decree.get(&"fallen")
	for index: int in pair:
		check(fallen[index], "§8ям.6 all down at once: %d" % index)
	check_near(float(frames) / 60.0, 3.0, "§8ям.6 down 3 s after the crack", 0.1)
	check_eq(int(decree.counters.get("sections", -1.0)), pair.size(), "§8ям.5 the record counts them all")
	return true


## 31.11e (the critic's T0 on 0e899af, seed 2, room 1.6 capital_flat_mirrored:
## 276 644 falls of 25 in 300 s - his safe point left inside a section that
## fell, each fall put him back over the pit): §8ям.6 a section's fall never drops
## the hero - set out beside a section falling under him. By its own knobs: with
## the start's sections down as he comes in; on a line as it falls; by the edge of
## a section that falls with his safe point on it (the critic's loop: red on
## 0e899af). Task 41 (§2.13; its edge a wall to him before): knocked back over a
## pit, the push ending over it - one fall, back on the floor, no loop.
func test_its_falls_never_drop_him_a_push_ending_over_one_does() -> bool:
	_knob(&"decree/capital_period", 120.0)
	_knob(&"decree/capital_period_spread", 0.0)
	_knob(&"decree/capital_first", -1.0)
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	var hero := _player()
	hero.health.invulnerable = true
	var arena := _director.ctx.arena as Arena
	var sections: Array = decree.get(&"sections")
	var falls := [0]
	Events.player_fell.connect(func(_from: Vector3) -> void: falls[0] = int(falls[0]) + 1)
	await physics_frames(60)
	check(not (decree.get(&"fallen_at_start") as Array).is_empty(), "control: the start's sections down")
	check_eq(int(falls[0]), 0, "§8ям.6 (31.11e) no fall as he comes in with the start's pits")
	# On a line as it falls.
	var line: Array[int] = decree.call(&"next_group")
	if line.is_empty():
		check(false, "control: a line to fall")
		return true
	var under: Rect2 = sections[line[0]]
	hero.teleport(arena.to_global(Vector3(under.get_center().x, 0.0, under.get_center().y)))
	await physics_frames(3)
	decree.call(&"warn_group", line)
	decree.call(&"fall_group", line)
	await physics_frames(30)
	check_eq(int(falls[0]), 0, "§8ям.6 (31.11e) no fall with a line down under him")
	check(not arena.over_pit(hero.global_position, Player.BODY_RADIUS), "§8ям.6 set out on the floor beside it: %s" % hero.global_position)
	# By the edge of one that falls with his safe point on it.
	var stale := _stale_safe_point_spot(decree, arena)
	if stale.is_empty():
		check(false, "control: a section with a standing neighbour")
		return true
	var a: int = stale[0]
	hero.teleport(arena.to_global(Vector3(sections[a].get_center().x, 0.0, sections[a].get_center().y)))
	await physics_frames(3)
	var safe := hero.safe_point()
	check(sections[a].has_point(Vector2(arena.to_local(safe).x, arena.to_local(safe).z)), "control: his safe point on the section")
	hero.global_position = stale[1]
	decree.call(&"_fall", a)
	await physics_frames(30)
	check_eq(int(falls[0]), 0, "§8ям.6 (31.11e) no fall by the edge of a section down with his safe point on it")
	check(not arena.over_pit(hero.global_position, Player.BODY_RADIUS - Player.OVER_EDGE), "§8ям.6 on the floor: %s" % hero.global_position)
	# Knocked back over a pit (task 41): the push as fast as ends it over the pit's
	# middle (his push ends at his walk + PUSH_MARGIN, his friction slowing it).
	if not is_instance_valid(decree):
		return true
	var by_pit := _stale_safe_point_spot(decree, arena, true)
	check(not by_pit.is_empty(), "control: a fallen section with a standing neighbour")
	if not by_pit.is_empty():
		hero.teleport(by_pit[1])
		await physics_frames(3)
		var out_of_it: Vector2 = by_pit[3]
		var wide := (sections[by_pit[0]] as Rect2).size.dot(out_of_it.abs())
		var ends := float(Player.TUNING_DEFAULTS[&"player/speed"]) + Player.PUSH_MARGIN
		var speed := sqrt(2.0 * float(Player.TUNING_DEFAULTS[&"player/friction"]) * (1.5 + wide * 0.5) + ends * ends)
		hero.apply_knockback(by_pit[2] * speed)
		await physics_frames(40)
		check_eq(int(falls[0]), 1, "§2.13 (task 41) knocked %.1f m/s back over a pit %.1f m wide, the push ending over it: he falls" % [speed, wide])
		check(not arena.over_pit(hero.global_position, Player.BODY_RADIUS), "§2.13 back on the floor: %s" % hero.global_position)
		var spot: Vector3 = by_pit[1]
		check(Vector2(hero.global_position.x - spot.x, hero.global_position.z - spot.z).length() <= 1.55, "§2.13 back on his last safe point, on the way he was knocked (from %s): %s" % [spot, hero.global_position])
		await physics_frames(60)
		check_eq(int(falls[0]), 1, "§8ям.6 (31.11e) once: no loop of falls")
	return true


## A section with a neighbour on the floor (31.11e's test): [its index, a spot
## on the neighbour 0.2 m past their joint (his body over its edge)]; `fallen`
## true: a fallen one's - [index, a spot 1.5 m out on a standing neighbour, the
## way back to the pit] - [] none; last, the way out of it (room space).
func _stale_safe_point_spot(decree: Decree, arena: Arena, fallen: bool = false) -> Array:
	var sections: Array = decree.get(&"sections")
	var down: Array = decree.get(&"fallen")
	var can_fall: Array = decree.get(&"can_fall")
	for a in sections.size():
		if bool(down[a]) != fallen or (not fallen and not can_fall[a]):
			continue
		var rect: Rect2 = sections[a]
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var edge := rect.get_center() + way * (rect.size * 0.5).dot(way.abs())
			var past := 1.5 if fallen else 0.2
			var at := edge + way * past
			var world := arena.to_global(Vector3(at.x, 0.0, at.y))
			if arena.over_pit(world, 0.6) or not arena.layout.is_free(at, Player.BODY_RADIUS):
				continue
			if not fallen and not bool(decree.call(&"_keeps_floor_joined", a)):
				continue
			var back := arena.to_global(Vector3(-way.x, 0.0, -way.y)) - arena.to_global(Vector3.ZERO)
			return [a, world, back.normalized(), way]
	return []


## §8ям.6: the hero on a section as it falls set out beside it, alive; walking at
## its pit its rail holds him; task 41 (§2.13; its edge a wall to him before): a
## dash at it is not stopped at its edge - it carries him in, and he falls as it
## ends there (or carries him over, on the floor past it).
func test_on_it_set_out_walking_held_a_dash_carried_in() -> bool:
	_quick()
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	var hero := _player()
	hero.health.invulnerable = true
	var arena := _director.ctx.arena as Arena
	check(await _until(func() -> bool: return int(decree.get(&"warned")) >= 0, 4.0), "control: a section warned")
	var index := int(decree.get(&"warned"))
	var rect: Rect2 = (decree.get(&"sections") as Array)[index]
	hero.teleport(arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y)))
	await _until(func() -> bool: return (decree.get(&"fallen") as Array)[index], 3.0)
	await physics_frames(2)
	var at := arena.to_local(hero.global_position)
	check(not rect.has_point(Vector2(at.x, at.z)), "§8ям.6 the hero on it as it falls set out beside it: %s" % at)
	check(not hero.health.is_dead(), "§8ям.6 he never falls")
	var falls := [0]
	var on_fell := func(_from: Vector3) -> void: falls[0] = int(falls[0]) + 1
	Events.player_fell.connect(on_fell)
	# Walking at it (at his walk, no push): its rail holds him.
	var way := Vector3(rect.get_center().x - at.x, 0.0, rect.get_center().y - at.z).normalized()
	var world_way := (arena.to_global(way) - arena.to_global(Vector3.ZERO)).normalized()
	var inside := 0
	for frame in 40:
		hero.velocity = world_way * float(Player.TUNING_DEFAULTS[&"player/speed"])
		await physics_frames(1)
		var now := arena.to_local(hero.global_position)
		if rect.grow(-0.05).has_point(Vector2(now.x, now.z)):
			inside += 1
	check_eq(inside, 0, "§2.13 walking at it, its rail holds him")
	check_eq(int(falls[0]), 0, "§2.13 walking, no fall")
	# A dash at it from its edge: carried in past the edge, down as it ends there.
	await physics_frames(2)
	var from := hero.global_position
	var ended := [Vector3.INF]
	var on_ended := func() -> void: ended[0] = hero.global_position
	Events.player_dash_ended.connect(on_ended)
	check(hero.dash_toward(world_way), "control: a dash")
	await physics_frames(int(ceil(hero.dash_duration() * 60.0)) + 4)
	Events.player_dash_ended.disconnect(on_ended)
	Events.player_fell.disconnect(on_fell)
	var end: Vector3 = ended[0]
	check(end.is_finite(), "control: the dash ended")
	if end.is_finite():
		# From the rail (his centre his radius off the edge) his centre past the edge.
		check((end - from).length() > Player.BODY_RADIUS + 0.3, "§2.13 (task 41) the dash not stopped at the edge: %.2f m, it ended at %s" % [(end - from).length(), arena.to_local(end)])
		check_eq(int(falls[0]), 1 if arena.over_pit(end) else 0, "§2.13 down as it ended over the pit, carried over as it ended past it")
		check(not arena.over_pit(hero.global_position, Player.BODY_RADIUS - Player.OVER_EDGE), "§2.13 on the floor after: %s" % hero.global_position)
	return true


func test_kills_bring_the_next_sooner_never_within_the_gap() -> bool:
	_single()
	_knob(&"decree/capital_period", 60.0)
	_knob(&"decree/capital_period_spread", 0.0)
	_knob(&"decree/capital_gap", 4.0)
	_knob(&"decree/capital_warn", 0.6)
	await _run(1)
	var decree := await _fight()
	if decree == null:
		check(false, "control: the decree")
		return true
	_player().health.invulnerable = true
	await physics_frames(10)
	check_eq(int(decree.get(&"warned")), -1, "control: no fall by the clock (60 s)")
	# The room's 1/N enemies down: the next warned (not before the gap from the room's start).
	var due := int(decree.get(&"falls_due"))
	var total := int(decree.get(&"_enemies_total"))
	var need := ceili(float(total) / float(due))
	for _k in need:
		decree.call(&"_on_enemy_died", null, null)
	check(await _until(func() -> bool: return int(decree.get(&"warned")) >= 0, 5.0), "§8ям.6 1/N of the room's enemies down (%d of %d): the next sooner" % [need, total])
	await _until(func() -> bool: return (decree.get(&"fallen") as Array).has(true), 2.0)
	# Another 1/N at once: not before the gap.
	for _k in need:
		decree.call(&"_on_enemy_died", null, null)
	var frames := 0
	while int(decree.get(&"warned")) < 0 and frames < 600:
		await physics_frames(1)
		frames += 1
	check(float(frames) / 60.0 + 0.6 >= 4.0 - 0.1, "§8ям.6 never within decree/capital_gap 4 s of the last: %.2f s" % (float(frames) / 60.0 + 0.6))
	return true


func test_the_floor_stays_joined_to_the_doors() -> bool:
	_quick()
	_knob(&"decree/capital_period", 0.5)
	_knob(&"decree/capital_gap", 0.6)
	_knob(&"decree/capital_warn", 0.2)
	for tier: int in [1, 2]:
		await _run(tier, 31120 + tier)
		var decree := await _fight()
		if decree == null:
			check(false, "control: the decree")
			continue
		_player().health.invulnerable = true
		var due := int(decree.get(&"falls_due"))
		await _until(func() -> bool: return (decree.get(&"fallen") as Array).count(true) >= due or (int(decree.get(&"warned")) < 0 and int(decree.call(&"next_section")) < 0), 40.0)
		var fallen: Array = decree.get(&"fallen")
		check(fallen.count(true) >= 3, "control: tier %d: falls (%d of %d due)" % [tier, fallen.count(true), due])
		# The floor left walkable from the doors (its things in the way, 31.11c).
		check(bool(decree.call(&"_keeps_floor_joined", -1)), "§8ям.6 tier %d: the floor left joined to the doors (%d down)" % [tier, fallen.count(true)])
		_close()
	return true


## 31.11c (the critic's soak 31.19: tier 2's t2_capital_shop, 4 runs of 4 stuck
## till room_limit - its back corner behind a lathe cut off by falls the
## sections' shared sides called joined; rules b5fcb23): in every fighting room
## of tiers 1 and 2 on two seeds (every template of CapitalRooms among them),
## the room come in with its start's sections down (31.11d) - every way in's
## walk end reached by the hero's body (0.45) and the widest of the room's waves
## - then its falls by pairs (31.11d) by its own order one by one: after each,
## every spot of the standing floor (five a section) and every way in's walk end
## that either body reached from the hero's spawn as the room began it reaches
## still, by the room's nav (RoomNav.with_radius); the spots under a pit's edge
## aside.
func test_every_fall_leaves_the_floor_walkable_from_the_door() -> bool:
	var seen := {}
	var cut: Array[String] = []
	var tally := {"falls": 0, "sections": 0, "starts": 0, "widest": 0.0}
	for tier: int in [1, 2]:
		for seed: int in [1, 2]:
			await _run(tier, seed)
			_player().health.invulnerable = true
			for room in _director.plan().size():
				if not Decree.fits(_director.plan().type_of(room + 1)):
					continue
				_director.run.room = room + 1
				_director.start_room()
				await physics_frames(2)
				var decree := _director.decree()
				if decree == null or decree.id != Decree.CAPITAL:
					continue
				var template := StringName(_director.room_info().template)
				seen[template] = true
				var place := "tier %d seed %d room %d %s%s" % [tier, seed, room + 1, template, " mirrored" if _director.room_info().mirrored else ""]
				_walk_its_falls(decree, place, (CapitalRooms.TIER_1 + CapitalRooms.TIER_2).has(template), cut, tally)
			_close()
	print("test_capital31: %d falls (%d sections), %d down at the starts, %d cut, the widest body %.2f" % [tally["falls"], tally["sections"], tally["starts"], cut.size(), tally["widest"]])
	for template: StringName in CapitalRooms.TIER_1 + CapitalRooms.TIER_2:
		check(seen.has(template), "control: %s among the rooms" % template)
	check(int(tally["falls"]) >= 20, "control: falls %d" % tally["falls"])
	check(int(tally["sections"]) > int(tally["falls"]), "control: §8ям.6 (31.11d) the falls by pairs: %d sections in %d" % [tally["sections"], tally["falls"]])
	check(int(tally["starts"]) > 0, "control: rooms came in part fallen: %d sections" % tally["starts"])
	check(float(tally["widest"]) >= 0.7, "control: a brute's body among the waves (%.2f)" % tally["widest"])
	check(cut.is_empty(), "§8ям.6 no fall cuts the floor off the door: %d cut, first %s" % [cut.size(), cut.slice(0, 3)])
	return true


## One room of the decree's (the test above): the bodies by its waves, its spots
## (five a section, its ways' walk ends) reached from the hero's spawn as it came
## in; its ways reached with its start's sections down (`own_room`: the ways on
## its outer walls; a forced decree's corridors have theirs on inner ones); its
## falls by its own order one by one, every reached spot reached still - each
## miss into `cut`, the counts into `tally`.
func _walk_its_falls(decree: Decree, place: String, own_room: bool, cut: Array[String], tally: Dictionary) -> void:
	var arena := _director.ctx.arena as Arena
	var waves := _director.ctx.waves as WaveDirector
	var layout := arena.layout
	var widest := 0.0
	for index in waves.wave_count:
		for entry in waves.wave_def(index).entries:
			if entry != null and entry.scene != null:
				widest = maxf(widest, waves.body_width(entry.scene, entry.elite > 0))
	tally["widest"] = maxf(float(tally["widest"]), widest)
	var navs: Array[RoomNav] = [arena.nav.with_radius(0.45)]
	if widest + Enemy.NAV_MARGIN > 0.46:
		navs.append(arena.nav.with_radius(widest + Enemy.NAV_MARGIN))
	var from := layout.player_spawn
	var spots: Array[Vector2] = []
	for rect: Rect2 in decree.get(&"sections") as Array:
		var quarter := rect.size * 0.25
		for offset in [Vector2.ZERO, Vector2(-quarter.x, -quarter.y), Vector2(quarter.x, -quarter.y), Vector2(-quarter.x, quarter.y), Vector2(quarter.x, quarter.y)]:
			spots.append(rect.get_center() + offset)
	for way in layout.entry_points:
		spots.append(_way_end(layout, way))
	var reached: Array = []
	for nav in navs:
		var ok: Array[bool] = []
		for spot in spots:
			ok.append(layout.is_free(spot, nav.agent_radius) and _walks(nav, from, spot))
		reached.append(ok)
	tally["starts"] = int(tally["starts"]) + (decree.get(&"fallen_at_start") as Array).size()
	for n in navs.size() if own_room else 0:
		for way in layout.entry_points:
			if not _walks(navs[n], from, _way_end(layout, way)):
				cut.append("%s: at the start (%s down): the way in %s cut off for a body of %.2f" % [place, decree.get(&"fallen_at_start"), way, navs[n].agent_radius])
	for fall in int(decree.get(&"falls_due")):
		var next: Array[int] = decree.call(&"next_group")
		if next.is_empty():
			break
		decree.call(&"warn_group", next)
		decree.call(&"fall_group", next)
		tally["falls"] = int(tally["falls"]) + 1
		tally["sections"] = int(tally["sections"]) + next.size()
		for n in navs.size():
			for s in spots.size():
				if reached[n][s] and layout.is_free(spots[s], navs[n].agent_radius) and not _walks(navs[n], from, spots[s]):
					cut.append("%s: fall %d (sections %s): %s cut off for a body of %.2f" % [place, fall + 1, next, spots[s], navs[n].agent_radius])


## 31.11c (rules 8яи, EntryPoints.walk_clear: a way in's line clear for the
## widest body for 4 m; the soak's creeps came in by t2_capital_shop's east way
## into the corner its cabinet shut): every way in of every room of the decree,
## mirrored too, is clear for EntryPoints.WIDE_BODY, and from its walk's end a
## body of the hero's 0.45, a brute's 0.83 and an elite brute's 0.95 walks to
## the hero's spawn.
func test_its_ways_in_clear_and_joined() -> bool:
	for form: StringName in CapitalRooms.TIER_1 + CapitalRooms.TIER_2:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(form, mirrored)
			var room_name := "%s%s" % [form, " mirrored" if mirrored else ""]
			check(layout.entry_points.size() >= 3, "control: %s: its ways in" % room_name)
			for way in layout.entry_points:
				var inward := _inward(layout, way)
				check(EntryPoints.walk_clear(layout, way, inward), "§8яи %s: the way in %s clear for %.2f (to %.2f of %.2f m)" % [room_name, way, EntryPoints.WIDE_BODY, EntryPoints.clear_reach(layout, way, inward), EntryPoints.line_end()])
				for radius: float in [0.45, 0.83, 0.95]:
					var nav := RoomNav.new(layout, radius)
					check(_walks(nav, _way_end(layout, way), layout.player_spawn), "§8ям.6 %s: from the way in %s a body of %.2f walks to the hero" % [room_name, way, radius])
	return true


## The way in's inward direction (its wall's).
func _inward(layout: RoomLayout, way: Vector2) -> Vector2:
	var room := layout.bounds()
	if absf(way.x - room.position.x) < 0.01:
		return Vector2.RIGHT
	if absf(way.x - room.end.x) < 0.01:
		return Vector2.LEFT
	if absf(way.y - room.end.y) < 0.01:
		return Vector2.UP
	return Vector2.DOWN


## Where the walk in by `way` ends (EntryPoints.walk_end).
func _way_end(layout: RoomLayout, way: Vector2) -> Vector2:
	return EntryPoints.walk_end(way, _inward(layout, way))


## True when a body of `nav`'s reaches `to` from `from` (its route's end there).
func _walks(nav: RoomNav, from: Vector2, to: Vector2) -> bool:
	var route := nav.find_path(Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y))
	return not route.is_empty() and Vector2(route[-1].x, route[-1].z).distance_to(to) < 0.3
