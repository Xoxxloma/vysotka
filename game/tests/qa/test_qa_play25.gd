## Acceptance, the author's task 25 (tasks/25_bugs.md, «Готово, когда») with rules 8ya-d (D-077),
## what the player sees in the real game (main.tscn, the drum's loop, preset 7):
## - «Ампула по нажатию, с подсказками «Психоз на дне» и «Ампул нет»»: a press of C at the floor
##   spends nothing and says «Психоз на дне», with none left says «Ампул нет» - beside the hero
##   (8ya-d.5b: the captions at his side, one line; the mark over his head);
## - «Отдых показывает слив психоза»: a rest of the tier takes psychosis to the floor, the bar
##   drains in a second (not at once), «Отдых: психоз до дна» beside him;
## - «значок следующей каморы над героем»; «Осечку видно заранее (серый значок ...) и в момент
##   («ОСЕЧКА» ...)»: the mark over his head in the family's colour of 8ya-d.1 (teal «Импульс»,
##   «Стриж», «Помеха», «Сцепка»; amber «Синтез», «Керогаз», «Разрядник», «Панцирь», «Таран-привод»;
##   violet the cursed one; passive and empty grey, crossed), each chamber its own mark, dim while
##   recharging; at a shot the chamber's name beside him, at a misfire «ОСЕЧКА».
## The armour's 10 blows: test_qa_guards10; the serum: test_qa_rewards8; the strike's break and
## «СОРВАН»: test_qa_strike10, test_qa_loop10. The code by name: ChamberMark (NODE_NAME, shown),
## HeroCaption (of, said), PsychosisBar (is_draining, drawn_total), Events.psychosis_drained,
## DrumController (ampoules_left, raise_floor_to, set_psychosis_total, psychosis_total).
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"psychosis/floor_mode": 1.0,
	&"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"brute/hp": 100000.0, &"wave/spawn_telegraph": 0.0,
	&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0, &"fused/damage": 0.0,
}
## The author's words (tasks/25_bugs.md, rules 8ya-d.3: the scriptwriter's keys in strings.csv).
## §8яч.1 (task 62.3): the floor is «кобальт» to the player.
const AT_FLOOR := "Психоз на уровне кобальта"
const NO_AMPOULES := "Ампул нет"
const REST := "Отдых: психоз до уровня кобальта"
const MISFIRE := "ОСЕЧКА"
## Rules 8ya-d.1: the families by the chambers' names.
const TEAL_NAMES: Array[String] = ["Импульс", "Стриж", "Помеха", "Сцепка"]
const AMBER_NAMES: Array[String] = ["Синтез", "Керогаз", "Разрядник", "Панцирь", "Таран"]
## The bar drains in a second (tasks/25_bugs.md §6: «полоса сливается за секунду»).
const DRAIN_SEC := 1.0

var _centre := Vector3.ZERO


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = arena.to_global(Vector3.ZERO)
	for clear: float in [3.5, 2.5, 2.0]:
		var spot := _open_spot(clear)
		if spot.is_finite():
			_centre = spot
			break
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (floor22's).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


## A creep to fight (no chase), so the fight is on.
func _a_creep(at: Vector3) -> Enemy:
	var creep := spawn(&"creep", at)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		await physics_frames(1)
	creep.global_position = at
	creep.clear_knockback()
	await physics_frames(1)
	return creep


## The lines said beside the hero since `from` (HeroCaption.said), and whether the last is shown.
func _said(from: int = 0) -> Array[String]:
	var caption := HeroCaption.of(player)
	var lines: Array[String] = []
	if caption != null:
		for i in range(from, caption.said.size()):
			lines.append(caption.said[i])
	return lines


func _said_count() -> int:
	var caption := HeroCaption.of(player)
	return caption.said.size() if caption != null else 0


## Rules 8ya-d.5b: the caption at his side (not over his head), one line, no signal colour.
func _check_beside(what: String) -> void:
	var caption := HeroCaption.of(player)
	check(caption != null and caption.visible, "§8яд.5б «%s» shown" % what)
	if caption == null:
		return
	var offset := caption.global_position - player.global_position
	check(Vector2(offset.x, offset.z).length() >= 0.5, "§8яд.5б «%s» at his side, not over his head: %s" % [what, offset])
	check(not caption.text.contains("\n"), "§8яд.5б one line: %s" % caption.text.c_escape())
	check(caption.modulate.s < 0.35, "§8яд.5б «%s» of no signal colour: %s" % [what, caption.modulate])


## A press of C, then a few frames.
func _prick() -> void:
	await tap(&"ampoule")
	await physics_frames(3)


## «Ампула по нажатию, с подсказками «Психоз на дне» и «Ампул нет»»: one ampoule; at the floor a
## press spends nothing and says «Психоз на дне»; over the floor it pricks (control); none left -
## «Ампул нет», psychosis as it was.
func test_the_ampoule_says_why_it_did_nothing() -> bool:
	await _setup(25101, {&"psychosis/ampoules": 1.0})
	var _bag := await _a_creep(_centre + Vector3(6.0, 0.0, 0.0))
	await game_seconds(0.4)
	drum.call(&"raise_floor_to", 10.0)
	drum.call(&"set_psychosis_total", 10.0)
	await physics_frames(2)
	check_eq(int(drum.call(&"ampoules_left")), 1, "control: one ampoule")
	var from := _said_count()
	await _prick()
	check_eq(int(drum.call(&"ampoules_left")), 1, "§8яд §4 at the floor not spent")
	check(_said(from).has(AT_FLOOR), "§8яд §4 at the floor «%s» beside him: %s" % [AT_FLOOR, _said(from)])
	_check_beside(AT_FLOOR)
	await game_seconds(0.8)
	drum.call(&"set_psychosis_total", 50.0)
	await physics_frames(2)
	await _prick()
	check_eq(int(drum.call(&"ampoules_left")), 0, "control: over the floor a press pricks")
	await game_seconds(0.8)
	drum.call(&"set_psychosis_total", 40.0)
	await physics_frames(2)
	from = _said_count()
	await _prick()
	check(_said(from).has(NO_AMPOULES), "§8яд §4 none left: «%s» beside him: %s" % [NO_AMPOULES, _said(from)])
	_check_beside(NO_AMPOULES)
	check_near(float(drum.call(&"psychosis_total")), 40.0, "§8яд §4 none left: psychosis as it was", 0.001)
	await finish()
	return true


## A door that leads on: the rest's first, else a fight's or the next one.
func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_REST", "KIND_FIGHT", "KIND_NEXT", "KIND_VENT", "KIND_FLATS"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## «Отдых показывает слив психоза»: walking the tier to its first rest, psychosis 30 over the
## floor at its door; in it psychosis goes to the floor (Events.psychosis_drained), the bar draws
## it going down over DRAIN_SEC - not at once - and «Отдых: психоз до дна» beside him.
func test_a_rest_drains_psychosis_to_the_floor_seen() -> bool:
	await start_main(25102, LOOP)
	no_hit_stop()
	var drained: Array = []
	var heard := func(from: float, to: float) -> void: drained.append([from, to, clock.now])
	Events.psychosis_drained.connect(heard)
	var rested := false
	for room in 12:
		await physics_frames(3)
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
		var kind := _a_door()
		if kind == &"":
			break
		var floor_at := float(drum.call(&"psychosis_floor"))
		drum.call(&"set_psychosis_total", floor_at + 30.0)
		await physics_frames(2)
		drained.clear()
		var from := _said_count()
		if not await walk_through(kind):
			break
		await physics_frames(2)
		var type: StringName = director.call(&"room_type")
		if type != TierPlan.REST and type != TierPlan.REST_BOSS:
			continue
		rested = true
		var bar := overlay.hud.psychosis_bar
		check_eq(drained.size(), 1, "§8яд §6 the rest's drain told once (Events.psychosis_drained)")
		if not drained.is_empty():
			check_near(float(drained[0][0]), floor_at + 30.0, "§8яд §6 from what he carried in", 0.01)
			check_near(float(drained[0][1]), floor_at, "§8яд §6 to the floor", 0.01)
		check_near(float(drum.call(&"psychosis_total")), floor_at, "§8яд §6 psychosis at the floor", 0.01)
		check(bar.is_draining() and bar.drawn_total() > floor_at + 5.0, "§8яд §6 the bar draws it going down, not at once: %.1f" % bar.drawn_total())
		await game_seconds(DRAIN_SEC * 0.5)
		check(bar.drawn_total() > floor_at + 1.0 and bar.drawn_total() < floor_at + 29.0, "§8яд §6 half way at %.1f s: %.1f" % [DRAIN_SEC * 0.5, bar.drawn_total()])
		await game_seconds(DRAIN_SEC * 0.5 + 0.15)
		check(not bar.is_draining(), "§8яд §6 drained in %.1f s" % DRAIN_SEC)
		check_near(bar.drawn_total(), floor_at, "§8яд §6 the bar at the floor", 0.01)
		check(_said(from).has(REST), "§8яд §6 «%s» beside him: %s" % [REST, _said(from)])
		break
	Events.psychosis_drained.disconnect(heard)
	check(rested, "control: a rest of the tier reached")
	await finish()
	return true


## True while the mark goes by the chamber's type (question 44's default), not 8ya-d.1's family.
func _by_type() -> bool:
	return Tuning.f(&"chamber/mark_colors", 0.0) < 0.5


## The colour of the next chamber's mark: by its type (question 44) or by 8ya-d.1's family -
## &"teal", &"amber", &"grey" (§8яу.1: no cursed one's violet).
func _family(chamber: int) -> StringName:
	var cylinder: Drum = drum.drum
	var id := cylinder.module_at(chamber)
	if cylinder.is_passive_chamber(chamber) or cylinder.is_empty_chamber(chamber) or id == ModuleDb.NONE:
		return &"grey"
	if _by_type():
		return &"teal"
	var def := ModuleDb.get_def(id)
	var title := def.title if def != null else String(id)
	for name in TEAL_NAMES:
		if title.contains(name):
			return &"teal"
	for name in AMBER_NAMES:
		if title.contains(name):
			return &"amber"
	return &""


static func _family_of_color(color: Color) -> StringName:
	if color.s < 0.2:
		return &"grey"
	if color.h >= 0.42 and color.h <= 0.56 and color.s >= 0.35:
		return &"teal"
	if color.h >= 0.68 and color.h <= 0.9 and color.s >= 0.35:
		return &"violet"
	if color.h >= 0.05 and color.h <= 0.11 and color.s >= 0.5:
		return &"amber"
	return &"other"


## The hammer one loaded chamber on, no shot: Q draws at random since §8яу.12 (task 50), so the
## turn round the drum is by hand.
func _turn() -> void:
	var cylinder: Drum = drum.drum
	var from := cylinder.shot_chamber(true)
	for i in range(1, cylinder.chamber_count() + 1):
		var next := (from + i) % cylinder.chamber_count()
		if cylinder.module_at(next) != ModuleDb.NONE:
			cylinder.hammer = next
			break
	await physics_frames(2)


## Charged, on the next chamber: the drum's pause waited out.
func _charge() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(3)


## The mark over the hero: its node and what it shows.
func _mark() -> Dictionary:
	var mark := player.get_node_or_null(NodePath(ChamberMark.NODE_NAME)) as ChamberMark
	if mark == null:
		return {}
	var shown: Dictionary = mark.shown.duplicate()
	shown["height"] = mark.global_position.y - player.global_position.y
	shown["flat"] = Vector2(mark.global_position.x - player.global_position.x, mark.global_position.z - player.global_position.z).length()
	return shown


## «значок следующей каморы над героем»; «Осечку видно заранее (серый значок ...) и в момент
## («ОСЕЧКА» ...)»: round the drum - each chamber under the hammer its mark over his head in its
## family's colour, its own (three modules - three marks), a passive one grey and crossed;
## bright when charged, dim while recharging. A charged strike on a module: its name beside him;
## on a passive or empty one: «ОСЕЧКА».
func test_the_next_chamber_s_mark_and_the_misfire_seen() -> bool:
	await _setup(25103)
	var bag := await _a_creep(_centre + Vector3(1.6, 0.0, 0.0))
	await game_seconds(0.4)
	# The run's drum is «Импульс» and empties (the hammer jumps the empties): as the install
	# screen does, «Стриж» (teal), «Керогаз» (amber, aimed) and «Кинетик» (passive) put in.
	for row: Array in [[1, &"lunge"], [2, &"arson"], [3, &"kinetic"]]:
		drum.install(int(row[0]), row[1])
	await physics_frames(2)
	var marks: Dictionary = {}
	var grey_at := -1
	var module_at := -1
	var families: Dictionary = {}
	for k in 9:
		await _charge()
		var chamber: int = drum.drum.shot_chamber(true)
		var family := _family(chamber)
		var shown := _mark()
		check(not shown.is_empty() and bool(shown.get("visible", false)), "§8яд.1 the next chamber's mark over him (chamber %d)" % chamber)
		if shown.is_empty() or not bool(shown.get("visible", false)):
			break
		check(float(shown["height"]) > 1.8 and float(shown["flat"]) < 0.5, "§8яд.5б the mark over his head: %.2f m up, %.2f m aside" % [float(shown["height"]), float(shown["flat"])])
		check(bool(shown["bright"]), "§8яд.1 charged: the mark bright (chamber %d)" % chamber)
		var color: Color = shown["color"]
		check_eq(_family_of_color(color), family, "§8яд.1 chamber %d (%s) in its family's colour: %s" % [chamber, drum.drum.module_at(chamber), color])
		check_eq(bool(shown["crossed"]), family == &"grey", "§8яд §3 crossed only for a misfire ahead (chamber %d, %s)" % [chamber, family])
		families[family] = true
		if family == &"grey" and grey_at < 0:
			grey_at = k
		if (family == &"teal" or family == &"amber") and module_at < 0:
			module_at = k
		var id := drum.drum.module_at(chamber)
		if family != &"grey" and family != &"violet":
			var text := String(shown["text"])
			if marks.has(text) and marks[text] != id:
				check(false, "§8яд.1 each chamber its own mark: %s and %s both «%s»" % [marks[text], id, text])
			marks[text] = id
		await _turn()
	for family: StringName in ([&"teal", &"grey"] if _by_type() else [&"teal", &"amber", &"grey"]):
		check(families.has(family), "control: a %s chamber met round the drum: %s" % [family, families.keys()])
	check(marks.size() >= 3, "control: three modules' marks seen: %s" % [marks])
	# Question 44: the default by type; at chamber/mark_colors 1 «Керогаз»'s mark in 8ya-d.1's amber.
	check_eq(roundi(Tuning.f(&"chamber/mark_colors", -1.0)), 0, "question 44 the default: the mark by the chamber's type")
	knob(&"chamber/mark_colors", 1.0)
	var amber_seen := false
	for k in 7:
		await _charge()
		if drum.drum.module_at(drum.drum.shot_chamber(true)) == &"arson":
			var shown := _mark()
			amber_seen = not shown.is_empty() and _family_of_color(shown["color"]) == &"amber"
			check(amber_seen, "question 44 (chamber/mark_colors 1) «Керогаз»'s mark in its family's amber: %s" % [shown.get("color")])
			break
		await _turn()
	check(amber_seen, "control: «Керогаз» under the hammer with the families on")
	unknob(&"chamber/mark_colors")
	# The shot on a module (a teal one: the amber «Керогаз» aims first, §8яд.2): its name beside
	# him; then dim while recharging.
	var fired_name := false
	for k in 8:
		await _charge()
		var chamber: int = drum.drum.shot_chamber(true)
		# A module that fires at once - not «Керогаз» (it aims first), whatever its mark's colour.
		var id := drum.drum.module_at(chamber)
		if _family(chamber) != &"grey" and _family(chamber) != &"violet" and id != &"arson":
			var def := ModuleDb.get_def(id)
			bag.global_position = _centre + Vector3(1.6, 0.0, 0.0)
			bag.clear_knockback()
			place_player(_centre)
			aim(Vector3.RIGHT)
			var from := _said_count()
			await tap(&"drum_fire")  # §8ящ (task 65): F shoots
			await game_seconds(0.9)
			var said := _said(from)
			fired_name = def != null and (said.has(def.title) or (not def.short.is_empty() and said.has(def.short)))
			check(fired_name, "§8яд §2 the chamber's name beside him at the shot: %s (%s)" % [said, def.title if def != null else "?"])
			var after := _mark()
			check(not drum.is_ready(), "control: the drum recharging after the shot")
			if not drum.is_ready():
				check(not after.is_empty() and not bool(after.get("bright", true)), "§8яд.1 recharging: the mark dim")
			# Past the strike's own pause (R-48, 1.2 s): the next press is a strike, not a click.
			await game_seconds(0.5)
			break
		await _turn()
	check(fired_name, "control: a shot on a module")
	# The misfire: a passive or empty chamber under the hammer, charged - «ОСЕЧКА».
	var misfired := false
	for k in 9:
		await _charge()
		var chamber: int = drum.drum.shot_chamber(true)
		if _family(chamber) == &"grey":
			bag.global_position = _centre + Vector3(1.6, 0.0, 0.0)
			bag.clear_knockback()
			place_player(_centre)
			aim(Vector3.RIGHT)
			var from := _said_count()
			await tap(&"drum_fire")
			await game_seconds(0.9)
			misfired = true
			check(_said(from).has(MISFIRE), "§8яд §3 at the misfire «%s» beside him: %s" % [MISFIRE, _said(from)])
			break
		await _turn()
	check(misfired, "control: F on a passive or empty chamber")
	await finish()
	return true



## §8яу.6 with the lead's R-90 (task 50): the mark over him of an overclocked chamber wears the overclock's
## violet edge - an active one's («Стриж»); a plain one's none, a passive one's («Кинетик») none -
## task 64.5 (§8яу.4а, the author): a passive one is never overclocked.
func test_an_overclocked_chamber_s_mark_wears_its_edge() -> bool:
	await _setup(25104)
	var _bag := await _a_creep(_centre + Vector3(1.6, 0.0, 0.0))
	await game_seconds(0.4)
	for row: Array in [[1, &"lunge"], [2, &"kinetic"]]:
		drum.install(int(row[0]), row[1])
	await physics_frames(2)
	for row: Array in [[0, &"wave", false], [1, &"lunge", true], [2, &"kinetic", false]]:
		if bool(row[2]):
			check(drum.drum.overclock(row[1]), "control: %s overclocked" % row[1])
		elif row[1] == &"kinetic":
			check(not drum.drum.overclock(row[1]), "§8яу.4а a passive one is never overclocked")
		drum.drum.hammer = int(row[0])
		await _charge()
		var shown := _mark()
		check(not shown.is_empty() and bool(shown.get("visible", false)), "control: the mark of %s over him" % row[1])
		check_eq(bool(shown.get("edge", false)), bool(row[2]), "§8яу.6, R-90 %s's mark: the overclock's edge %s - %s" % [row[1], row[2], shown])
	await finish()
	return true
