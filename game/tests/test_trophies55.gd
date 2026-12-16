## Rules §8яф.7-8, §8яф.11 (task 55) with §8яф.12-17 (task 56; the author: «перки
## которые мы получаем с боссов должны коррелировать с нашими перками», «сделать все
## перки боссов пассивными»; of the five but «Код вахты»: «будто бы они вообще никакой
## связи с нашими ветками прокачек не имеют»): what the six trophies do from their
## slots, each by an action a branch pays for, with no timer and no cap of its own -
## «Таран-привод» (every strong strike a sweep: those the strike's own arc takes the
## blow whole, the far ones half of it and its whole push; its floor wet), «Термоконтур»
## (a crit leaves a puddle under the one it hit burning 30 % of that blow among those
## in it; no crit, no puddle; +5 % to the crit's chance while in its slot - the
## author's word; the puddle's division: test_trophies56), «Код вахты»
## (one resident a shot, they add up; a resident's blow inherits the fists', his crit,
## the modules' damage, the shot's strength - x2 at most), «Сцепка» (a dash through an
## enemy couples it 4 s; a quarter of a blow on a coupled one divided among the
## others), «Перекур» (a quarter of a hit back once, inside 4 s, nobody stands within
## 4 m - in a fight only: the author's word), and the room's record of them. «Встречный
## план»: test_trophies21, test_trophy_words55.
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


## `enemy` standing still from now on: no walk, no attack, no push moves it (its
## hurtbox and health as ever).
func _still(enemy: Enemy) -> Enemy:
	enemy.set_physics_process(false)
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

func test_ram_drive_every_strong_strike_a_sweep_the_far_ones_half_and_the_whole_push() -> bool:
	_stage([&"ram_drive"])
	# §8ящ.3 (task 65): the loop's strike is the solo blow, 30, the drum asked or not.
	_controller.combat_active = false
	check_near(Tuning.default_of(&"trophy/ram/far"), 0.5, "the rule: `trophy/ram/far` 0.5")
	var near := _still(_creep(Vector3(0.0, 0.0, -1.8)))
	var wide := _still(_creep(_off_aim(3.4, 62.0)))
	var long := _still(_creep(Vector3(0.0, 0.0, -3.4)))
	var aside := _still(_creep(_off_aim(1.8, -62.0)))
	var behind := _still(_creep(Vector3(0.0, 0.0, 3.0)))
	var beyond := _still(_creep(Vector3(0.0, 0.0, -6.5)))
	await physics_frames(3)
	check_near(float(_controller.trophy_slot(0)["ready"]), 1.0, "§8яф.17 the slot ready: no pause of its own")
	await _strike_now()
	check_eq(_took(near, Strike.TAG), [30.0] as Array[float], "§8яф.13 one the strike's own arc and reach take: the blow whole, as with no trophy")
	check_eq(_took(wide, Strike.TAG), [15.0] as Array[float], "§8яф.13 140 degrees: one outside the strike's own 110 - half the blow")
	check_eq(_took(long, Strike.TAG), [15.0] as Array[float], "§8яф.13 4 m: one past the strike's own 2.4 m - half the blow")
	check_eq(_took(aside, Strike.TAG), [15.0] as Array[float], "near but outside the strike's own arc: a far one too")
	check(_took(behind, Strike.TAG).is_empty() and _took(beyond, Strike.TAG).is_empty(), "none behind him, none past 4 m")
	for hit in _hits:
		if hit[2] == Strike.TAG:
			check_eq(hit[4], &"" if hit[0] == near else &"ram_drive", "§8яф.14 the trophy's in the record: the far ones' blows, not the near one's")
	var wets := _wets()
	check_eq(wets.size(), 1, "§8яф.13 the sweep's floor wet")
	if not wets.is_empty():
		var wet := wets[0]
		check(wet.covers(Vector3(0.0, 0.0, -3.5)) and wet.covers(_off_aim(3.4, 62.0)) and not wet.covers(Vector3(0.0, 0.0, 3.0)), "the sweep's sector")
		check_near(wet.time_left(), 5.0, "§8яф.13 wet 5 s", 0.6)
	check_near(float(_controller.trophy_slot(0)["ready"]), 1.0, "§8яф.17 ready after it too: the slot never waits")
	check_eq(_sounds.count(&"ram_shot"), 1, "the sweep's own sound, once")
	# The next strong strike, as soon as the strike's own pause lets it: a sweep again.
	for again in 2:
		_forget()
		await seconds(1.3)
		await _strike_now()
		check_eq(_took(wide, Strike.TAG), [15.0] as Array[float], "§8яф.13 every strong strike a sweep, no pause of the trophy's (strike %d)" % (again + 2))
		check_eq(_took(near, Strike.TAG), [30.0] as Array[float], "and the near one its whole blow")
	check_eq(_sounds.count(&"ram_shot"), 3, "three strikes: three sweeps")
	return true


func test_ram_drive_the_far_ones_take_the_blow_s_whole_push() -> bool:
	_stage([&"ram_drive"])
	_controller.combat_active = false
	var near := _creep(Vector3(0.0, 0.0, -1.8))
	var wide := _creep(_off_aim(3.4, 62.0))
	await physics_frames(3)
	check(_strike.try_strike(), "control: the strong strike begins")
	await seconds(_strike.windup() + 0.05)
	var pushed_near := near.knockback_velocity().length()
	var pushed_wide := wide.knockback_velocity().length()
	check(pushed_near > 3.0, "control: the near one pushed (%.1f m/s)" % pushed_near)
	check(absf(pushed_wide - pushed_near) < 1.0, "§8яф.13 half the damage, the whole push: the far one %.1f m/s, the near one %.1f" % [pushed_wide, pushed_near])
	return true


func test_ram_drive_a_charged_strike_sweeps_too() -> bool:
	_stage([&"ram_drive"])
	var wide := _creep(_off_aim(3.4, -62.0))
	await physics_frames(3)
	check(_controller.can_act(), "control: the drum charged, live enemies")
	await _strike_now()
	check_eq(_took(wide, Strike.TAG), [15.0] as Array[float], "§8яф.13 the drum charged: a far one half of 30 (§8ящ.3)")
	check(_took(wide, &"wave").is_empty(), "§8ящ.1 no chamber fired with the blow")
	for hit in _hits:
		if hit[0] == wide and hit[2] == Strike.TAG:
			check_eq(hit[4], &"ram_drive", "§8яф.11 the sweep's blow on a far one is the trophy's in the record")
	check(wide.knockback_velocity().length() > 3.0, "§8яф.13 the blow's own push: %.1f m/s" % wide.knockback_velocity().length())
	return true


func test_ram_drive_inherits_the_fists_damage_the_crit_and_torsion() -> bool:
	_stage([&"ram_drive"])
	_knob(&"strike/knockback", 0.0)
	_knob(&"strike/solo_knockback", 0.0)  # §8ящ.3: the loop's strike pushes by its own knob
	_controller.combat_active = false
	Upgrades.apply({Upgrades.KAREPIN: 1})
	var scale := Tuning.f(&"fists/damage_scale", 1.0)
	check(scale > 1.05, "control: «Карепин» on the fists' damage (%.2f)" % scale)
	var wide := _creep(_off_aim(3.4, 62.0))
	await physics_frames(3)
	await _strike_now()
	var took := _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 15.0 * scale) < 0.01, "§8яф.8 «Карепин» makes the sweep stronger: %s, wanted %.2f" % [took, 15.0 * scale])
	# His crit: the sweep is his strong strike.
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
	_forget()
	await seconds(1.3)
	await _strike_now()
	took = _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 15.0 * scale * 2.0) < 0.01, "§8яф.8 a crit of the sweep: x2 - %s" % [took])
	# «Торсион» (§8яс.11а): +50 % once 4 s have gone by since the last strong strike.
	_knob(&"crit/chance", 0.0)
	_knob(&"strike/torsion", 0.5)
	_forget()
	await seconds(4.1)
	await _strike_now()
	took = _took(wide, Strike.TAG)
	check(took.size() == 1 and absf(took[0] - 15.0 * scale * 1.5) < 0.01, "§8яф.15 the sweep is his strong strike: «Торсион»'s gain in it - %s" % [took])
	return true


func test_ram_drive_no_sweep_without_the_trophy_nor_by_a_windup_broken_off() -> bool:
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
	check(_strike.is_sweeping(), "§8яф.14 the windup of a sweep")
	_strike.enabled = false
	await physics_frames(2)
	_strike.enabled = true
	check(not _strike.is_winding_up(), "control: the windup dropped")
	check(_wets().is_empty() and _took(wide, Strike.TAG).is_empty(), "§8яф.14 a windup broken off: no sweep")
	await _strike_now()
	check_eq(_took(wide, Strike.TAG).size(), 1, "the next strike sweeps")
	return true


# --- «Термоконтур» -------------------------------------------------------------------

## A punch of the hero's of `amount` on `enemy` as the fists deal it: a crit by
## Crit's own rule (crit/chance), landed through its hurtbox.
func _punch(enemy: Enemy, amount: float = 10.0) -> HitInfo:
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	enemy.hurtbox.take_hit(hit)
	return hit


func _puddles() -> Array[WaterPuddle]:
	return WaterPuddle.all(_player)


func test_thermo_loop_a_crit_leaves_a_puddle_under_the_enemy_burning_a_share_of_the_blow() -> bool:
	_stage([&"thermo_loop"])
	check_near(Tuning.default_of(&"trophy/thermo_loop/share"), 0.3, "the rule: `trophy/thermo_loop/share` 0.3")
	check_near(Tuning.default_of(&"trophy/thermo_loop/radius"), 1.5, "the rule: `radius` 1.5")
	var struck := _still(_creep(Vector3(3.0, 0.0, 0.0)))
	var beside := _still(_creep(Vector3(3.8, 0.0, 0.5)))
	var away := _still(_creep(Vector3(-3.0, 0.0, 0.0)))
	var health := _player.get_node(^"Health") as Health
	await physics_frames(3)
	# A punch that is no crit: nothing.
	_knob(&"crit/chance", 0.0)
	check(not _punch(struck).crit, "control: no crit")
	check(_puddles().is_empty(), "§8яф.17 a blow that is no crit: no puddle")
	# A crit: the puddle under the one it hit.
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
	_forget()
	var crit := _punch(struck)
	check(crit.crit and absf(crit.amount - 20.0) < 0.001, "control: a crit of 20")
	var puddles := _puddles()
	check_eq(puddles.size(), 1, "§8яф.13 a crit: a puddle")
	if puddles.is_empty():
		return true
	var puddle := puddles[0]
	check(puddle.burns_enemies_only(), "it burns the enemies, not the hero")
	check_near(puddle.radius, 1.5, "§8яф.13 1.5 m")
	check(Enemy.flat_distance(puddle.centre, struck.global_position) < 0.01, "§8яф.13 under the enemy the crit hit, not round the hero: %s" % puddle.centre)
	check(puddle.find_child("Steam", true, false) != null, "with steam (not red)")
	check_eq(_sounds.count(&"thermo_splash"), 1, "its splash, once")
	# The hero steps into it: never burnt.
	_player.global_position = Vector3(2.4, 0.0, 0.0)
	var hero_hp := health.hp
	await seconds(3.3)
	var burnt := 0.0
	for amount in _took(struck, &"thermo_loop"):
		burnt += amount
	var beside_burnt := 0.0
	for amount in _took(beside, &"thermo_loop"):
		beside_burnt += amount
	check_near(burnt + beside_burnt, 6.0, "§8яф.13 over its 3 s the puddle gives 30 %% of that blow: 20 -> 6 (%s)" % [_took(struck, &"thermo_loop")], 0.01)
	check_near(beside_burnt, burnt, "§8яф.21 (the author) in equal parts among those standing in it", 0.01)
	check(_took(away, &"thermo_loop").is_empty(), "one outside it: nothing")
	check_near(health.hp, hero_hp, "never the hero standing in it")
	check(_puddles().is_empty(), "§8яф.13 gone after 3 s - and its burns, no crits, left no puddle of their own")
	for hit in _hits:
		if hit[2] == &"thermo_loop":
			check(not bool(hit[3]), "its ticks are no crits of his (no «Искра» fed)")
	return true


func test_thermo_loop_the_puddle_is_of_the_blow_itself_once() -> bool:
	_stage([&"thermo_loop"])
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
	# Everything the hero deals x2 (the psychosis's): in the blow already, not laid on the puddle again.
	_knob(&"player/damage_scale", 2.0)
	var struck := _still(_creep(Vector3(3.0, 0.0, 0.0)))
	var other := _still(_creep(Vector3(-3.0, 0.0, 0.0)))
	var weak := _still(_creep(Vector3(0.0, 0.0, 5.0), 5.0))
	await physics_frames(3)
	var crit := _punch(struck)
	check_near(crit.amount, 40.0, "control: 10 x2 the hero's scale x2 the crit")
	# One swing's crits on two: two puddles; a crit that kills leaves its puddle.
	_punch(other)
	_punch(weak)
	check(weak.health.is_dead(), "control: the crit killed the weak one")
	check_eq(_puddles().size(), 3, "§8яф.14 a puddle a crit - on two, two; the killing crit's stays")
	await seconds(3.3)
	var burnt := 0.0
	for amount in _took(struck, &"thermo_loop"):
		burnt += amount
	check_near(burnt, 12.0, "§8яф.14 30 %% of the blow as it landed (40 -> 12), the hero's damage scale not laid twice", 0.01)
	return true


func test_thermo_loop_adds_five_per_cent_to_the_crit_s_chance_while_in_its_slot() -> bool:
	_stage([])
	check_near(Tuning.default_of(&"trophy/thermo_loop/crit"), 0.05, "the author's word: `trophy/thermo_loop/crit` 0.05")
	check_near(Crit.tuned(&"crit/chance"), 0.0, "control: no chance of a crit with no card")
	check(_controller.take_trophy(&"thermo_loop") == 0, "control: «Термоконтур» into its slot")
	check_near(Crit.tuned(&"crit/chance"), 0.05, "the author, 14 Dec: its own crit chance, +5 %% - at once as it is taken")
	# Added as «Глазомер»'s and «Прицел»'s are: the shares add up.
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.ADD, 0.15)
	_trophies.advance(0.1)
	check_near(Crit.tuned(&"crit/chance"), 0.2, "added to the build's chance: 15 %% + 5 %%")
	# Another trophy holds none of it; a new run empties the slots - the chance with them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 56
	_controller.setup(rng)
	check_near(Crit.tuned(&"crit/chance"), 0.15, "a new run, the slot empty: its 5 %% gone")
	check(_controller.take_trophy(&"ram_drive") == 0, "control: another of the Trio's")
	_trophies.advance(0.1)
	check_near(Crit.tuned(&"crit/chance"), 0.15, "another trophy adds none")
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
	check(bool(_controller.loop_shot().get("charged", false)), "control: the plain chamber fired")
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
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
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

## A blow of the hero's of `amount` on `enemy` (no crit, no push).
func _hero_hit(enemy: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE, tag: StringName = &"") -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(amount, kind, _player, Vector3.RIGHT, 0.0, tag))


## His dash along -Z from where he stands, to its end.
func _dash() -> void:
	check(_player.dash_toward(AHEAD), "control: his dash")
	await seconds(0.3)


func test_coupling_a_dash_through_two_and_a_blow_on_one_gives_the_other_a_quarter() -> bool:
	_stage([&"coupling"])
	check_near(Tuning.default_of(&"trophy/coupling/share"), 0.25, "the rule: `trophy/coupling/share` 0.25")
	check_near(Tuning.default_of(&"trophy/coupling/sec"), 4.0, "the rule: `trophy/coupling/sec` 4")
	var first := _still(_creep(Vector3(0.0, 0.0, -1.6)))
	var second := _still(_creep(Vector3(0.6, 0.0, -3.0)))
	var aside := _still(_creep(Vector3(4.0, 0.0, -2.0)))
	await physics_frames(3)
	_hero_hit(first, 100.0)
	check(_took(second, &"coupling").is_empty(), "control: nobody coupled before a dash - nothing shared")
	var coupled_seen: Array = []
	var shared_seen: Array = []
	_trophies.coupled_one.connect(func(enemy: Node3D, seconds: float) -> void: coupled_seen.append([enemy, seconds]))
	_trophies.shared.connect(func(from: Node3D, to: Array[Node3D], each: float) -> void: shared_seen.append([from, to, each]))
	await _dash()
	var held := _trophies.coupled()
	check(held.has(first) and held.has(second) and not held.has(aside), "§8яф.13 the two his body passed through are coupled, the one aside is not: %s" % [held])
	check(_trophies.coupled_left(first) > 3.5 and _trophies.coupled_left(first) <= 4.0, "§8яф.13 coupled 4 s: %.2f left" % _trophies.coupled_left(first))
	check_eq(coupled_seen.size(), 2, "for its look: a word a coupled one (Trophies.coupled_one)")
	check_eq(_sounds.count(&"coupling_shot"), 1, "the chain's sound once a dash")
	check_near(float(_controller.trophy_slot(1)["ready"]), 1.0, "§8яф.17 the slot ready: no pause")
	var links := _effects.find_children("Coupling*", "MeshInstance3D", false, false)
	check_eq(links.size(), 1, "§8яф.14 a link of the chain between the two coupled")
	# A blow of his on one of them: a quarter of it to the other.
	_forget()
	_hero_hit(first, 100.0)
	check_eq(_took(second, &"coupling"), [25.0] as Array[float], "§8яф.13 25 %% of the blow on one to the other")
	check(_took(first, &"coupling").is_empty(), "§8яф.14 what was shared is not shared on: nothing back to the first")
	check(_took(aside, &"coupling").is_empty(), "the one not coupled: nothing")
	check_eq(shared_seen.size(), 1, "for its look: the share's word (Trophies.shared)")
	if not shared_seen.is_empty():
		check(shared_seen[0][0] == first and (shared_seen[0][1] as Array).has(second) and absf(float(shared_seen[0][2]) - 25.0) < 0.001, "from whom, to whom, how much: %s" % [shared_seen[0]])
	for hit in _hits:
		if hit[2] == &"coupling":
			check(not bool(hit[3]) and hit[4] == &"coupling", "the share: no crit, the trophy's in the record")
	check(second.knockback_velocity().length() < 0.01, "§8яф.14 no push with the share")
	# Any blow of the hero's: a shot of the drum's too. Not another's.
	_forget()
	_hero_hit(second, 40.0, HitInfo.KIND_DRUM, &"wave")
	check_eq(_took(first, &"coupling"), [10.0] as Array[float], "§8яф.14 a shot's blow is shared too")
	_forget()
	first.hurtbox.take_hit(HitInfo.make(100.0, HitInfo.KIND_AREA, aside, Vector3.RIGHT, 0.0, &"barrel"))
	check(_took(second, &"coupling").is_empty(), "a blow that is not the hero's: nothing shared")
	return true


func test_coupling_the_share_is_divided_among_the_others_not_given_to_each() -> bool:
	_stage([&"coupling"])
	var first := _still(_creep(Vector3(0.0, 0.0, -1.6)))
	var second := _still(_creep(Vector3(0.6, 0.0, -2.6)))
	var third := _still(_creep(Vector3(-0.6, 0.0, -3.2)))
	await physics_frames(3)
	await _dash()
	check_eq(_trophies.coupled().size(), 3, "control: three coupled by one dash")
	check_eq(_effects.find_children("Coupling*", "MeshInstance3D", false, false).size(), 2, "§8яф.14 three coupled: two links")
	_forget()
	_hero_hit(first, 100.0)
	check_eq(_took(second, &"coupling"), [12.5] as Array[float], "§8яф.13 the quarter divided in equal parts among the others: 12.5")
	check_eq(_took(third, &"coupling"), [12.5] as Array[float], "and 12.5 - never 25 each")
	var shared := 0.0
	for hit in _hits:
		if hit[2] == &"coupling":
			shared += float(hit[1])
	check_near(shared, 25.0, "§8яф.13 no more than 25 %% of a blow, however many are coupled")
	return true


func test_coupling_one_alone_shares_nothing_and_its_time_runs_out() -> bool:
	_stage([&"coupling"])
	var first := _still(_creep(Vector3(0.0, 0.0, -1.6)))
	var far := _still(_creep(Vector3(0.0, 0.0, -9.0)))
	await physics_frames(3)
	await _dash()
	check_eq(_trophies.coupled(), [first] as Array[Node3D], "control: one coupled")
	check(_effects.find_children("Coupling*", "MeshInstance3D", false, false).is_empty(), "one alone: no link")
	_forget()
	_hero_hit(first, 100.0)
	check(_took(far, &"coupling").is_empty() and _took(first, &"coupling").is_empty(), "§8яф.14 one coupled: nobody to share with")
	# A second dash, through the other: no pause of the trophy's - two coupled now.
	far.global_position = Enemy.flat(_player.global_position) + Vector3(0.0, 0.0, -1.6)
	await seconds(0.5)
	await _dash()
	check_eq(_trophies.coupled().size(), 2, "§8яф.13 the next dash couples at once: no pause")
	var left := _trophies.coupled_left(first)
	check(left > 2.5 and left < 3.6, "the first keeps its own time: %.2f s left" % left)
	# The first's 4 s run out: one left, nothing shared.
	_trophies.advance(left + 0.05)
	check_eq(_trophies.coupled(), [far] as Array[Node3D], "§8яф.13 4 s each: the first no longer coupled")
	_forget()
	_hero_hit(far, 100.0)
	check(_took(first, &"coupling").is_empty(), "and takes no share")
	# A dash through one coupled already: its 4 s again.
	check(_trophies.coupled_left(far) < 1.5, "control: the other's time well on its way (%.2f s left)" % _trophies.coupled_left(far))
	_player.global_position = Enemy.flat(far.global_position) + Vector3(0.0, 0.0, 1.6)
	await seconds(0.5)
	await _dash()
	check(_trophies.coupled_left(far) > 3.5, "§8яф.13 a new dash through it: 4 s again (%.2f)" % _trophies.coupled_left(far))
	Events.door_taken.emit(Door.KIND_NEXT)
	check(_trophies.coupled().is_empty(), "a door: nobody coupled")
	return true


# --- «Перекур» -----------------------------------------------------------------------

## A blow of `amount` on the hero.
func _hurt(amount: float) -> void:
	(_player.get_node(^"Health") as Health).apply_hit(HitInfo.make(amount, HitInfo.KIND_CONTACT))


func test_smoke_break_a_quarter_back_once_nobody_is_within_four_metres() -> bool:
	_stage([&"smoke_break"])
	check_near(Tuning.default_of(&"trophy/smoke_break/back"), 0.25, "the rule: `trophy/smoke_break/back` 0.25")
	check_near(Tuning.default_of(&"trophy/smoke_break/window"), 4.0, "the rule: `window` 4")
	check_near(Tuning.default_of(&"trophy/smoke_break/away"), 4.0, "the rule: `away` 4")
	var health := _player.get_node(^"Health") as Health
	var creep := _still(_creep(Vector3(2.0, 0.0, 0.0)))
	await physics_frames(3)
	_hurt(20.0)
	var hurt := health.hp
	check_near(_trophies.owed(), 5.0, "§8яф.13 a quarter of what the hit took is owed him")
	_trophies.advance(1.0)
	check_near(health.hp, hurt, "an enemy within 4 m: nothing yet")
	# Everybody thrown past 4 m inside the 4 s: it comes back.
	creep.global_position = Vector3(4.5, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, hurt + 5.0, "§8яф.17 the hit, then nobody within 4 m: a quarter back")
	check_near(_trophies.owed(), 0.0, "paid once")
	check_eq(_sounds.count(&"smoke_break"), 1, "its sound")
	_trophies.advance(5.0)
	check_near(health.hp, hurt + 5.0, "no more: no rate, no store")
	# An enemy near all the 4 s: nothing.
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	_hurt(20.0)
	hurt = health.hp
	for step in 41:
		_trophies.advance(0.1)
	check_near(_trophies.owed(), 0.0, "§8яф.13 the 4 s over: lost")
	creep.global_position = Vector3(8.0, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, hurt, "§8яф.17 an enemy near all the 4 s: nothing back, not afterwards either")
	return true


func test_smoke_break_each_hit_its_own_time_and_the_armour_s_part_aside() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	var creep := _still(_creep(Vector3(2.0, 0.0, 0.0)))
	await physics_frames(3)
	_hurt(20.0)
	_trophies.advance(3.0)
	_hurt(40.0)
	check_near(_trophies.owed(), 15.0, "control: two hits owed for - 5 and 10")
	_trophies.advance(1.5)
	check_near(_trophies.owed(), 10.0, "§8яф.14 each hit its own 4 s: the first's ran out, the second's still owed")
	var hurt := health.hp
	creep.global_position = Vector3(6.0, 0.0, 0.0)
	_trophies.advance(0.1)
	check_near(health.hp, hurt + 10.0, "the second's quarter back")
	# The armour's part is no health lost.
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	health.set_max_armor(8.0)
	health.refill_armor()
	_hurt(20.0)
	check_near(_trophies.owed(), 3.0, "§8яф.14 the health the hit took in fact: 20 less the armour's 8 -> a quarter of 12")
	return true


## The author, 14 Dec: «хил нужно учитывать только в бою, как только бой закончился хил не работает».
func test_smoke_break_in_a_fight_only_the_last_enemy_s_death_gives_nothing_back() -> bool:
	_stage([&"smoke_break"])
	var health := _player.get_node(^"Health") as Health
	var last := _still(_creep(Vector3(2.0, 0.0, 0.0), 50.0))
	await physics_frames(3)
	_hurt(20.0)
	var hurt := health.hp
	# The last enemy dies inside the 4 s: nobody within 4 m - and no fight.
	_hero_hit(last, 1000.0)
	check(last.health.is_dead(), "control: the last enemy dead")
	_trophies.advance(0.1)
	check_near(health.hp, hurt, "the last enemy dead, the director not told yet: nothing back")
	_controller.combat_active = false
	_trophies.advance(0.5)
	check_near(health.hp, hurt, "the fight over: nothing back")
	check_near(_trophies.owed(), 5.0, "control: still owed till the room is cleared or its time runs out")
	Events.room_cleared.emit()
	check_near(_trophies.owed(), 0.0, "the room cleared: what was owed is lost")
	_trophies.advance(1.0)
	check_near(health.hp, hurt, "and nothing after the fight")
	# A hit with no fight on (a trap of a cleared room, a rest): nothing back.
	_hurt(20.0)
	hurt = health.hp
	for step in 45:
		_trophies.advance(0.1)
	check_near(health.hp, hurt, "no fight: «Перекур» heals nothing")
	# The fight on, a neighbour dies while another lives far off: it comes back.
	_controller.combat_active = true
	var neighbour := _still(_creep(Vector3(2.0, 0.0, 0.0), 50.0))
	var far := _still(_creep(Vector3(9.0, 0.0, 0.0)))
	await physics_frames(3)
	_hurt(20.0)
	hurt = health.hp
	_trophies.advance(0.1)
	check_near(health.hp, hurt, "control: the neighbour near - nothing yet")
	_hero_hit(neighbour, 1000.0)
	_trophies.advance(0.1)
	check_near(health.hp, hurt + 5.0, "the neighbour dead, the fight on (one alive past 4 m): a quarter back")
	check(is_instance_valid(far), "control: the far one alive")
	return true


# --- the record ----------------------------------------------------------------------

func test_the_room_s_record_tells_the_trophies_apart() -> bool:
	_stage([&"thermo_loop", &"smoke_break"])
	_knob(&"crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)  # Task 67: a sure crit past the cap of 0.6.
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	check_eq(metrics.room_record().get("trophy_slots", []), ["thermo_loop", "smoke_break", "", ""] as Array[String], "§8яф.11 the room says which trophies stand in the slots")
	check_eq(metrics.room_record().get("trophies", {"?": 0}), {}, "nothing done yet")
	check_eq(int(metrics.room_record().get("crits", -1)), 0, "§8яф.17 the room's crits: none yet")
	var creep := _still(_creep(Vector3(3.0, 0.0, 0.0)))
	await physics_frames(3)
	_punch(creep)
	await seconds(1.2)
	var health := _player.get_node(^"Health") as Health
	# A hit that comes back (the creep past 4 m), then one that is lost.
	creep.global_position = Vector3(6.0, 0.0, 0.0)
	_hurt(20.0)
	var hurt := health.hp
	_trophies.advance(0.1)
	creep.global_position = Vector3(2.0, 0.0, 0.0)
	_hurt(20.0)
	_trophies.advance(4.1)
	var room := metrics.room_record()
	var record: Dictionary = room.get("trophies", {})
	metrics.detach()
	check_eq(int(room.get("crits", -1)), 1, "§8яф.17 the hero's crits that landed")
	check(record.has("thermo_loop") and record.has("smoke_break"), "§8яф.11 both in the room's record: %s" % [record])
	if not record.has("thermo_loop") or not record.has("smoke_break"):
		return true
	var burnt := 0.0
	for amount in _took(creep, &"thermo_loop"):
		burnt += amount
	check(burnt > 0.0, "control: the puddle burnt the creep")
	check_near(float(record["thermo_loop"]["damage"]), burnt, "§8яф.11 the puddle's damage is the trophy's", 0.11)
	check_eq(int(record["thermo_loop"]["procs"]), 1, "one puddle")
	check_near(float(record["smoke_break"]["healed"]), 5.0, "§8яф.17 what «Перекур» gave back", 0.01)
	check_near(health.hp, hurt + 5.0 - 20.0, "control: one hit's quarter back, the other's not")
	check_eq(int(record["smoke_break"]["procs"]), 1, "§8яф.17 the hits it gave back: one")
	check_eq(int(record["smoke_break"]["lost"]), 1, "§8яф.17 the hits that ran out: one")
	check_near(float(record["smoke_break"]["damage"]), 0.0, "it deals nothing")
	return true


func test_the_room_s_record_counts_the_dashes_through_and_the_sweep_s_far_blows() -> bool:
	_stage([&"ram_drive", &"coupling"])
	_knob(&"strike/knockback", 0.0)
	_controller.combat_active = false
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	var near := _still(_creep(Vector3(0.0, 0.0, -1.8)))
	var wide := _still(_creep(_off_aim(3.4, 62.0)))
	await physics_frames(3)
	await _strike_now()
	var record: Dictionary = metrics.room_record().get("trophies", {})
	check(record.has("ram_drive"), "control: the sweep in the record")
	if record.has("ram_drive"):
		check_near(float(record["ram_drive"]["damage"]), 15.0, "§8яф.14 the trophy's damage: the far one's blow alone - what it added (the near one's 30 is the strike's, §8ящ.3)", 0.01)
		check_eq(int(record["ram_drive"]["procs"]), 1, "one sweep")
	check(near.health.hp < 5000.0 and wide.health.hp < 5000.0, "control: both struck")
	# A dash through the near one (the wide one is not in its way): counted with or without «Сцепка».
	check(_player.dash_toward(AHEAD), "control: his dash")
	for step in 18:
		await physics_frames(1)
		metrics.tick(1.0 / 60.0, true)
	var room := metrics.room_record()
	metrics.detach()
	check_eq(int(room.get("dash_through", -1)), 1, "§8яф.17 the enemies his dash passed through: one")
	check_eq(int(room["actions"]["dash"]), 1, "control: one dash")
	record = room.get("trophies", {})
	check(record.has("coupling") and int(record["coupling"]["procs"]) == 1, "§8яф.17 «Сцепка»'s procs: the enemies coupled - %s" % [record.get("coupling", {})])
	return true
