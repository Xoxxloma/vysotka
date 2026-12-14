## Rules §8яф.7-8, §8яф.11 (task 55; the author: «перки которые мы получаем с боссов
## должны коррелировать с нашими перками», «урон который повышает героя
## распространяется и на призванного крипа», «сделать все перки боссов пассивными»):
## what the six trophies do from their slots and what they inherit of the hero's
## build - «Таран-привод» (the strong strike goes as a sweep once in 4 s: its arc,
## its reach, the blow's damage x1.5, its floor wet; the fists' damage and his crit
## with it), «Термоконтур» (the puddle burns as the fist that splashed it: its scale,
## its crit), «Код вахты» (one resident a shot, they add up - six at once neither
## hinder one another nor cost a frame; a resident's blow: the fists' damage, his crit,
## the modules' damage, the strength of the shot that called it - x2 at most), «Сцепка»
## (once in 6 s, nobody in the lane spends nothing; the fists' damage, his crit),
## «Перекур» (its store a share of his most health), and the room's record of them.
extends TestCase

const SOURCE := &"test_trophies55"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _effects: ModuleEffects
var _strike: Strike
## The hits the enemies took: [enemy, amount, tag, crit, trophy].
var _hits: Array[Array] = []
## The sounds asked for (Events.sfx).
var _sounds: Array[StringName] = []


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	Upgrades.clear()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	if Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)
	# What the trophies left in the room goes with the test.
	for group: StringName in [WetFloor.GROUP, WaterPuddle.GROUP, WatchResident.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.queue_free()


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_sounds.append(id)


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit.amount, hit.tag, hit.crit, Trophies.of_hit(hit)])


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming at -Z; the loop's rewards' drum (the wave in its
## first chamber) as Stage.add_drum lays it, `ids` in their slots; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_strike = _player.get_node(^"WeaponMount/Strike") as Strike
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_trophies = rig.trophies
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	_controller.setup(rng)
	_controller.combat_active = true
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	_hits = []
	_sounds = []
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)
	if not Events.sfx.is_connected(_on_sfx):
		Events.sfx.connect(_on_sfx)


func _creep(at: Vector3, hp: float = 5000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## The wet floors lying now (not one a test before left to be freed).
func _wets() -> Array[WetFloor]:
	var out: Array[WetFloor] = []
	for node in tree.get_nodes_in_group(WetFloor.GROUP):
		if not node.is_queued_for_deletion():
			out.append(node as WetFloor)
	return out


## What `enemy` took in hits tagged `tag` since the stage (or the last _forget()).
func _took(enemy: Node3D, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	for hit in _hits:
		if hit[0] == enemy and hit[2] == tag:
			out.append(float(hit[1]))
	return out


func _forget() -> void:
	_hits = []


## A strong strike now: its windup, its blow.
func _strike_now() -> void:
	check(_strike.try_strike(), "control: the strong strike begins")
	await seconds(_strike.windup() + 0.12)


## A point `metres` from the hero, `degrees` off his aim.
static func _off_aim(metres: float, degrees: float) -> Vector3:
	return AHEAD.rotated(Vector3.UP, deg_to_rad(degrees)) * metres


# --- «Таран-привод» ------------------------------------------------------------------

func test_ram_drive_the_strong_strike_goes_as_a_sweep_once_in_four_seconds() -> bool:
	_stage([&"ram_drive"])
	# No push: the same enemies where they stood for every strike.
	_knob(&"strike/knockback", 0.0)
	# No live enemies for the drum: the strike is uncharged - 20 x 0.6 = 12.
	_controller.combat_active = false
	var near := _creep(Vector3(0.0, 0.0, -1.8))
	var wide := _creep(_off_aim(3.4, 62.0))
	var behind := _creep(Vector3(0.0, 0.0, 3.0))
	var far := _creep(Vector3(0.0, 0.0, -6.5))
	await physics_frames(3)
	check_near(float(_controller.trophy_slot(0)["ready"]), 1.0, "§8яф.6 ready before the first sweep")
	await _strike_now()
	check_eq(_took(near, Strike.TAG), [18.0] as Array[float], "§8яф.7 the sweep: the blow's damage x1.5 (an uncharged 12 -> 18)")
	check_eq(_took(wide, Strike.TAG), [18.0] as Array[float], "§8яф.7 140 degrees and 4 m: one the strike's own arc (110, 2.4 m) never reached")
	check(_took(behind, Strike.TAG).is_empty() and _took(far, Strike.TAG).is_empty(), "none behind him, none past 4 m")
	var wets := _wets()
	check_eq(wets.size(), 1, "§8яф.7 the sweep's floor wet")
	if not wets.is_empty():
		var wet := wets[0]
		check(wet.covers(Vector3(0.0, 0.0, -3.5)) and wet.covers(_off_aim(3.4, 62.0)) and not wet.covers(Vector3(0.0, 0.0, 3.0)), "the sweep's sector")
		check_near(wet.time_left(), 5.0, "§8яф.7 wet 5 s", 0.6)
	check(float(_controller.trophy_slot(0)["ready"]) < 0.2, "§8яф.6 the slot says the pause began: %.2f" % float(_controller.trophy_slot(0)["ready"]))
	check_eq(_sounds.count(&"ram_shot"), 1, "the sweep's own sound, once")
	# The next strong strike, inside the 4 s: the strike's own.
	_forget()
	await seconds(1.3)
	await _strike_now()
	check_eq(_took(near, Strike.TAG), [12.0] as Array[float], "§8яф.7 inside the pause: the plain strike, 12")
	check(_took(wide, Strike.TAG).is_empty(), "its own arc: the wide one untouched")
	check_eq(_wets().size(), 1, "no new wet floor")
	var share := float(_controller.trophy_slot(0)["ready"])
	check(share > 0.3 and share < 0.8, "§8яф.6 the pause on its way: %.2f" % share)
	# 4 s gone by: a sweep again.
	_forget()
	await seconds(1.3)
	_trophies.advance(4.0)
	check_near(float(_controller.trophy_slot(0)["ready"]), 1.0, "ready again after 4 s")
	await _strike_now()
	check_eq(_took(wide, Strike.TAG), [18.0] as Array[float], "§8яф.7 once in 4 s: the sweep again")
	return true


func test_ram_drive_a_charged_strike_sweeps_too_and_pushes_as_the_strike() -> bool:
	_stage([&"ram_drive"])
	var wide := _creep(_off_aim(3.4, -62.0))
	await physics_frames(3)
	check(_controller.can_act(), "control: the drum charged, live enemies")
	await _strike_now()
	check_eq(_took(wide, Strike.TAG), [30.0] as Array[float], "§8яф.7 charged: 20 x1.5 in the sweep")
	check(not _took(wide, &"wave").is_empty(), "control: the chamber fired with the blow, as ever")
	for hit in _hits:
		if hit[0] == wide and hit[2] == Strike.TAG:
			check_eq(hit[4], &"ram_drive", "§8яф.11 the sweep's blow is the trophy's in the record")
	check(wide.knockback_velocity().length() > 3.0, "§8яф.7 the blow's own push: %.1f m/s" % wide.knockback_velocity().length())
	return true


func test_ram_drive_inherits_the_fists_damage_and_the_crit() -> bool:
	_stage([&"ram_drive"])
	_knob(&"strike/knockback", 0.0)
	_controller.combat_active = false
	Upgrades.apply({Upgrades.KAREPIN: 1})
	var scale := Tuning.f(&"fists/damage_scale", 1.0)
	check(scale > 1.05, "control: «Карепин» on the fists' damage (%.2f)" % scale)
	var wide := _creep(_off_aim(3.4, 62.0))
	await physics_frames(3)
	await _strike_now()
	var took := _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 18.0 * scale) < 0.01, "§8яф.8 «Карепин» makes the sweep stronger: %s, wanted %.2f" % [took, 18.0 * scale])
	# His crit: the sweep is his strong strike.
	_knob(&"crit/chance", 1.0)
	_forget()
	await seconds(1.3)
	_trophies.advance(4.0)
	await _strike_now()
	took = _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 18.0 * scale * 2.0) < 0.01, "§8яф.8 a crit of the sweep: x2 - %s" % [took])
	return true


func test_ram_drive_s_sweep_carries_torsion_s_gain() -> bool:
	_stage([&"ram_drive"])
	_knob(&"strike/knockback", 0.0)
	# «Торсион» (§8яс.11а): +50 % once 4 s have gone by - whole in a fresh room.
	_knob(&"strike/torsion", 0.5)
	_controller.combat_active = false
	var wide := _creep(_off_aim(3.4, 62.0))
	await physics_frames(3)
	await _strike_now()
	var took := _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 27.0) < 0.01, "§8яф.8 the sweep is his strong strike: «Торсион»'s gain in it (12 x1.5 x1.5 = 27): %s" % [took])
	return true


func test_ram_drive_no_sweep_without_the_trophy_and_none_spent_by_a_windup_broken_off() -> bool:
	_stage([])
	_knob(&"strike/knockback", 0.0)
	_controller.combat_active = false
	var wide := _creep(_off_aim(3.4, 62.0))
	await physics_frames(3)
	await _strike_now()
	check(_took(wide, Strike.TAG).is_empty() and _wets().is_empty(), "no «Таран-привод»: the strike's own arc, no wet floor")
	check(_controller.take_trophy(&"ram_drive") == 0, "control: taken now")
	await seconds(1.3)
	check(_strike.try_strike(), "control: a windup begins")
	check(_strike.is_sweeping(), "§8яф.7 the windup of a sweep")
	_strike.enabled = false
	await physics_frames(2)
	_strike.enabled = true
	check(not _strike.is_winding_up(), "control: the windup dropped")
	check_near(_trophies.ready_share(&"ram_drive"), 1.0, "§8яф.7 no blow came out: the pause not begun")
	await _strike_now()
	check_eq(_took(wide, Strike.TAG).size(), 1, "the next strike sweeps")
	return true


# --- «Термоконтур» -------------------------------------------------------------------

## Four hitting swings of the fists (the fourth's hit a crit with `crit`): the puddle.
func _splash_by_fists(crit: bool) -> void:
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	for i in 4:
		if crit and i == 3:
			var hit := HitInfo.make(10.0, HitInfo.KIND_MELEE, _player)
			hit.crit = true
			fists.hit_landed.emit(null, hit)
		fists.swing_resolved.emit(1, 0)


func test_thermo_loop_s_puddle_burns_as_the_fist_that_splashed_it() -> bool:
	_stage([&"thermo_loop"])
	var creep := _creep(Vector3(1.0, 0.0, 0.0))
	await physics_frames(3)
	_splash_by_fists(false)
	await seconds(0.7)
	var plain := _took(creep, &"thermo_loop")
	check(not plain.is_empty() and absf(plain[0] - 4.0) < 0.01, "§8яф.7 with nothing to inherit: 8 a second (4 a tick): %s" % [plain])
	await seconds(3.0)
	check(tree.get_nodes_in_group(WaterPuddle.GROUP).is_empty(), "control: the first puddle gone")
	# «Карепин»: the fists' damage - the puddle's.
	Upgrades.apply({Upgrades.KAREPIN: 1})
	var scale := Tuning.f(&"fists/damage_scale", 1.0)
	_forget()
	_splash_by_fists(false)
	await seconds(0.7)
	var stronger := _took(creep, &"thermo_loop")
	check(not stronger.is_empty() and absf(stronger[0] - 4.0 * scale) < 0.01, "§8яф.8 «Карепин» makes the puddle burn harder: %s, wanted %.2f" % [stronger, 4.0 * scale])
	await seconds(3.0)
	# The swing that splashed it a crit: the puddle burns as a crit.
	_forget()
	_splash_by_fists(true)
	await seconds(0.7)
	var crit := _took(creep, &"thermo_loop")
	check(not crit.is_empty() and absf(crit[0] - 4.0 * scale * 2.0) < 0.01, "§8яф.8 splashed by a crit: x2 - %s" % [crit])
	for hit in _hits:
		check(not bool(hit[3]), "its ticks are no crits of his (no «Искра» fed)")
	return true


# --- «Код вахты» ---------------------------------------------------------------------

## Fires the drum's first chamber (the wave) now.
func _fire() -> void:
	_controller.drum.hammer = 0
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.spin_shot(), "control: the drum fired")


## The residents' first blow at `creep` after a shot: its amount (-1 none in 3 s).
func _first_blow(creep: Enemy) -> float:
	_forget()
	_fire()
	for step in 180:
		await physics_frames(1)
		var took := _took(creep, &"watch_code")
		if not took.is_empty():
			return took[0]
	return -1.0


func test_watch_code_s_residents_inherit_the_fists_the_modules_and_the_shot() -> bool:
	_stage([&"watch_code"])
	# Far from the wave (4.5 m), near enough for the residents to come.
	var creep := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	check_near(Tuning.default_of(&"trophy/watch_code/damage"), 5.0, "the rule (the lead, 14 Dec): a resident's blow 5")
	check_near(await _first_blow(creep), 5.0, "§8яф.7 a resident's blow: 5", 0.01)
	Upgrades.apply({Upgrades.KAREPIN: 1})
	var fist := Tuning.f(&"fists/damage_scale", 1.0)
	check_near(await _first_blow(creep), 5.0 * fist, "§8яф.8 «Карепин» makes the residents strike harder", 0.01)
	# The modules' damage («Накал Корчатова», «Калибровка»).
	_knob(&"module/damage_scale", 1.5)
	check_near(await _first_blow(creep), 5.0 * fist * 1.5, "§8яф.8 and the modules' damage with it", 0.01)
	return true


func test_watch_code_a_reflashed_shot_calls_them_half_as_strong_again() -> bool:
	_stage([&"watch_code"])
	var creep := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	check(_controller.drum.overclock(&"wave"), "control: the wave reflashed")
	check_near(await _first_blow(creep), 7.5, "§8яф.8 a reflashed shot calls the residents x1.5: 5 -> 7.5", 0.01)
	for resident in _trophies.residents():
		check_near(resident.called, 1.5, "called with the shot's strength")
	# The next shot plain: its resident its own strength, the first keeps its x1.5.
	check(_controller.drum.install(1, &"stun") == ModuleDb.NONE, "control: a plain chamber beside the reflashed one")
	_controller.drum.hammer = 1
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(bool(_controller.strike_shot().get("charged", false)), "control: the plain chamber fired")
	await physics_frames(1)
	var strengths: Array[float] = []
	for resident in _trophies.residents():
		strengths.append(resident.called)
	strengths.sort()
	check_eq(strengths, [1.0, 1.5] as Array[float], "§8яф.7 each resident the strength of its own shot")
	return true


func test_watch_code_all_it_inherits_is_twice_at_most() -> bool:
	_stage([&"watch_code"])
	var creep := _creep(Vector3(6.0, 0.0, 0.0))
	await physics_frames(3)
	_knob(&"fists/damage_scale", 2.0)
	_knob(&"module/damage_scale", 2.0)
	_knob(&"crit/chance", 1.0)
	check_near(Tuning.default_of(&"trophy/watch_code/most"), 2.0, "the rule (the lead, the author's words of 14 Dec): the cap x2")
	check_near(await _first_blow(creep), 10.0, "§8яф.8 x2 x2 and a crit x2 - x2 at most: 5 -> 10", 0.01)
	check_near(Trophies.resident_scale(1.5, 1.0), 2.0, "a reflashed shot on top: still x2")
	_knob(&"fists/damage_scale", 1.0)
	_knob(&"module/damage_scale", 1.0)
	check_near(Trophies.resident_scale(1.0, 2.0), 2.0, "a crit alone: x2")
	check_near(Trophies.resident_scale(2.0, 2.0), 2.0, "«Встречный план»'s shot and a crit: x2, no more")
	check_near(Trophies.resident_scale(1.5, 1.0), 1.5, "under the cap a reflashed shot is its x1.5")
	for hit in _hits:
		check(not bool(hit[3]), "§8яф.8 a resident's crit is no crit of his (no «Искра» fed)")
	return true


## The author, 14 Dec: «стрелок будет спавнить союзников … чуть ли не каждую секунду» - six
## standing at once: none of them a body anybody runs into, their blows on one enemy in one
## frame all counted, their tick a small share of a frame (engineering.md §7.3).
func test_watch_code_six_at_once_hinder_nobody_and_cost_no_frame() -> bool:
	_stage([&"watch_code"])
	var creep := _creep(Vector3(-2.0, 0.0, 0.0))
	for index in 11:
		_creep(Vector3(-8.0 + 1.5 * index, 0.0, -9.0))
	await physics_frames(3)
	for shot in 6:
		_fire()
	await physics_frames(1)
	var residents := _trophies.residents()
	check_eq(residents.size(), 6, "§8яф.7 six shots inside 5 s: six residents, no cap")
	var spots: Array[Vector3] = []
	for resident in residents:
		check(resident.collision_layer == 0, "no body of a resident's is in anybody's way (no layer)")
		check(resident.find_children("*", "Hurtbox", true, false).is_empty() and resident.find_children("*", "Area3D", true, false).is_empty(), "no hurtbox, no area")
		for spot in spots:
			check(spot.distance_to(resident.global_position) > 0.5, "called to places of their own round the hero, not one spot")
		spots.append(resident.global_position)
	# The hero walks through where one stands.
	var hero_from := _player.global_position
	_player.global_position = residents[0].global_position - Vector3(0.5, 0.0, 0.0)
	_player.velocity = Vector3(6.0, 0.0, 0.0)
	for step in 12:
		_player.move_and_slide()
		check(_player.get_slide_collision_count() == 0, "the hero runs into none of them (step %d)" % step)
	check(_player.global_position.x > residents[0].global_position.x, "and comes out past it")
	_player.global_position = hero_from
	# All six strike the one enemy in one frame: six hits, six times its blow.
	_forget()
	creep.health.reset()
	for resident in residents:
		resident.call(&"_strike", creep, Vector3.RIGHT)
	var took := _took(creep, &"watch_code")
	check_eq(took.size(), 6, "§8яф.7 six blows in one frame: all six counted")
	check_near(5000.0 - creep.health.hp, 30.0, "six times 5", 0.01)
	# Their tick: six residents among a dozen enemies.
	var ticks := 200
	var started := Time.get_ticks_usec()
	for tick in ticks:
		for resident in residents:
			if is_instance_valid(resident) and not resident.is_queued_for_deletion():
				resident.life = 5.0
				resident._physics_process(1.0 / 60.0)
	var each_ms := float(Time.get_ticks_usec() - started) / 1000.0 / ticks
	check(each_ms < 1.0, "§7.3 six residents' tick %.3f ms a frame (most 1.0)" % each_ms)
	print("watch_code: six residents' tick %.3f ms" % each_ms)
	return true


# --- «Сцепка» ------------------------------------------------------------------------

func test_coupling_once_in_six_seconds_and_nobody_in_the_lane_spends_nothing() -> bool:
	_stage([&"coupling"])
	check(_player.dash_toward(AHEAD), "control: a dash with nobody in its lane")
	await seconds(0.5)
	check_eq(_trophies.pulls(), 0, "§8яф.7 nobody in the lane: no chain")
	check(tree.root.find_children("Coupling*", "MeshInstance3D", true, false).is_empty(), "none drawn")
	check_near(float(_controller.trophy_slot(1)["ready"]), 1.0, "§8яф.7 and the pause not begun")
	var here := Enemy.flat(_player.global_position)
	var creep := _creep(here + Vector3(0.0, 0.0, -4.0))
	await seconds(1.0)
	check(_player.dash_toward(AHEAD), "control: his dash at the creep")
	check_eq(_trophies.pulls(), 1, "§8яф.7 the chain thrown")
	check(float(_controller.trophy_slot(1)["ready"]) < 0.1, "§8яф.6 the slot says the pause began")
	await seconds(0.5)
	check_eq(_took(creep, &"coupling"), [15.0] as Array[float], "§8яф.7 its blow: 15")
	check_eq(_sounds.count(&"coupling_shot"), 1, "the chain's own sound, once (none for the dash with nobody in the lane)")
	# Inside the 6 s another dash throws nothing.
	_forget()
	creep.global_position = Enemy.flat(_player.global_position) + Vector3(0.0, 0.0, -4.0)
	await seconds(1.0)
	check(_player.dash_toward(AHEAD), "control: a dash inside the pause")
	await seconds(0.5)
	check(_took(creep, &"coupling").is_empty() and _trophies.pulls() == 0, "§8яф.7 once in 6 s: no chain")
	# The pause over.
	creep.global_position = Enemy.flat(_player.global_position) + Vector3(0.0, 0.0, -4.0)
	_trophies.advance(6.0)
	check_near(float(_controller.trophy_slot(1)["ready"]), 1.0, "ready again after 6 s")
	await seconds(1.0)
	check(_player.dash_toward(AHEAD), "control: a dash after the pause")
	await seconds(0.5)
	check_eq(_took(creep, &"coupling").size(), 1, "the chain again")
	return true


func test_coupling_s_blow_inherits_the_fists_damage_and_the_crit() -> bool:
	_stage([&"coupling"])
	Upgrades.apply({Upgrades.KAREPIN: 1})
	var fist := Tuning.f(&"fists/damage_scale", 1.0)
	_knob(&"module/damage_scale", 2.0)
	var creep := _creep(Vector3(0.0, 0.0, -4.0))
	await physics_frames(3)
	check(_player.dash_toward(AHEAD), "control: his dash")
	await seconds(0.5)
	var took := _took(creep, &"coupling")
	check(took.size() == 1 and absf(took[0] - 15.0 * fist) < 0.01, "§8яф.8 «Карепин» makes its blow stronger (the modules' damage does not): %s, wanted %.2f" % [took, 15.0 * fist])
	_knob(&"crit/chance", 1.0)
	_forget()
	creep.global_position = Enemy.flat(_player.global_position) + Vector3(0.0, 0.0, -4.0)
	_trophies.advance(6.0)
	await seconds(1.0)
	check(_player.dash_toward(AHEAD), "control: his dash again")
	await seconds(0.5)
	took = _took(creep, &"coupling")
	check(took.size() == 1 and absf(took[0] - 15.0 * fist * 2.0) < 0.01, "§8яф.8 a crit by his chance: x2 - %s" % [took])
	return true


# --- «Перекур» -----------------------------------------------------------------------

func test_smoke_break_s_store_grows_with_his_most_health() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	health.max_hp = 200.0
	health.hp = 20.0
	for i in 40:
		_trophies.advance(1.0)
	check_near(_trophies.smoked(), 40.0, "§8яф.8 a fifth of his most health: 200 -> 40", 0.01)
	check_near(health.hp, 60.0, "healed that much, no more", 0.01)
	check_near(_trophies.smoke_most(), 40.0, "its most")
	return true


# --- the record ----------------------------------------------------------------------

func test_the_room_s_record_tells_the_trophies_apart() -> bool:
	_stage([&"thermo_loop", &"smoke_break"])
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	check_eq(metrics.room_record().get("trophy_slots", []), ["thermo_loop", "smoke_break", "", ""] as Array[String], "§8яф.11 the room says which trophies stand in the slots")
	check_eq(metrics.room_record().get("trophies", {"?": 0}), {}, "nothing done yet")
	var creep := _creep(Vector3(1.0, 0.0, 0.0))
	await physics_frames(3)
	_splash_by_fists(false)
	await seconds(1.2)
	var health := _player.get_node(^"Health") as Health
	health.hp = 20.0
	for i in 5:
		_trophies.advance(1.0)
	var record: Dictionary = metrics.room_record().get("trophies", {})
	metrics.detach()
	check(record.has("thermo_loop") and record.has("smoke_break"), "§8яф.11 both in the room's record: %s" % [record])
	if not record.has("thermo_loop") or not record.has("smoke_break"):
		return true
	var burnt := 0.0
	for amount in _took(creep, &"thermo_loop"):
		burnt += amount
	check(burnt > 0.0, "control: the puddle burnt the creep")
	check_near(float(record["thermo_loop"]["damage"]), burnt, "§8яф.11 the puddle's damage is the trophy's", 0.11)
	check_eq(int(record["thermo_loop"]["procs"]), 1, "one puddle")
	check_near(float(record["smoke_break"]["healed"]), health.hp - 20.0, "§8яф.11 what «Перекур» healed", 0.11)
	check(float(record["smoke_break"]["healed"]) > 0.0 and int(record["smoke_break"]["procs"]) >= 1, "a break taken")
	check_near(float(record["smoke_break"]["damage"]), 0.0, "it deals nothing")
	return true
