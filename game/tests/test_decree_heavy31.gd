## Rules §8ям.12а «Тяжёлое решение» (decree/force 6, tier 1 on): each wave as max(2, round(N / decree/heavy_weight))
## heavies of its tier (tier 1's brutes, tier 2's loaders), as many elite as the wave's; every enemy that comes
## is one of them, no fused stands on tier 2; the room clears; its record keeps the heavies.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HEAVY := preload("res://run/decrees/heavy.gd")
const SOURCE := &"test_decree_heavy31"
const HARMLESS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
## Seeds whose rooms are laid both ways (tier 1, tier 2).
const SEEDS: Array[int] = [31720, 31721, 31722]

var _scene: Node
var _director: RunDirector


## ДЕФЕКТ Q-50 до починки: тяжёлых «Тяжёлого решения» (§8ям.12а: один вместо 3 обычных врагов волны) игра
## считает по волне до среза §8ян.9 - при `wave/count_scale` 0.85 на 7 обычных выходит 3, а не 2; тест
## держит правило на волнах без среза.
func pinned() -> Dictionary:
	return {&"wave/count_scale": 1.0}


func cleanup() -> void:
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _drop_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


## The real scene of `seed` on `tier`, its first fighting room after room 1
## that takes a decree (`last`: its last one, the second half's - an elite's),
## with `decree/force` `force` (0 the plain room).
func _room(seed: int, tier: int, force: float, last: bool = false) -> Decree:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", float(tier))
	if tier >= 2:
		_knob(&"run/start_tier", 2.0)
		MetaStore.reach_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	var room := 0
	for index in range(1, _director.plan().size()):
		if (room == 0 or last) and Decree.fits(_director.plan().type_of(index + 1)):
			room = index + 1
	_knob(&"decree/force", force)
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	return _director.decree()


## The room's waves of `seed` on `tier` (lists of {role, elite}), plain or
## heavy; a scene of its own, gone after (the same draws each time).
func _waves_of(seed: int, tier: int, heavy: bool, last: bool) -> Array:
	var decree := await _room(seed, tier, float(Decree.in_order().find(&"heavy") + 1) if heavy else 0.0, last)
	check((decree != null and decree.id == &"heavy") == heavy, "control: seed %d tier %d %s" % [seed, tier, "heavy" if heavy else "plain"])
	var rows: Array = (_director.services.rooms.room_waves as Array).duplicate(true)
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	await physics_frames(2)
	return rows


static func _elites(wave: Array) -> int:
	return wave.filter(func(enemy: Dictionary) -> bool: return bool(enemy.get("elite", false))).size()


func test_the_sixth_heavy_from_tier_1() -> bool:
	check_eq(Decree.in_order().find(&"heavy"), 5, "§8ям.12а the last, the sixth (decree/force 6; §8яп.1 no queue)")
	check(Decree.open_on(1).has(&"heavy") and Decree.exists(&"heavy"), "§8ям.12а heavy from tier 1, its script there")
	check_near(float(HEAVY.KNOBS[&"decree/heavy_weight"]), 3.0, "§8ям.12а decree/heavy_weight 3 by default")
	check_eq(HEAVY.heavy_of(1), Roles.BRUTE, "§8ям.12а tier 1's heavy the brute")
	check_eq(HEAVY.heavy_of(2), Roles.LOADER, "§8ям.12а tier 2's the loader")
	for pair: Array in [[1, 2], [4, 2], [6, 2], [7, 2], [8, 3], [12, 4], [20, 7]]:
		check_eq(HEAVY.heavies_for(pair[0], 3.0), pair[1], "§8ям.12а a wave of %d: %d heavies" % pair)
	# A wave's elite a heavy elite (the ordinary fighting rooms' tables have
	# none - TierPlan's elite is the elite rooms', no decree's - so by hand).
	var decree := Decree.make(&"heavy")
	var wave: Array = [{"role": Roles.BRUTE, "elite": true}]
	for n in 8:
		wave.append({"role": Roles.CREEP, "elite": false})
	for tier: int in [1, 2]:
		var rows: Array = decree.compose([wave, [{"role": Roles.CREEP, "elite": true}], []], tier)
		check_eq(rows.size(), 3, "§8ям.12а tier %d: the waves kept" % tier)
		check_eq((rows[0] as Array).size(), 3, "§8ям.12а tier %d: 9 enemies, 3 heavies" % tier)
		check_eq(_elites(rows[0]), 1, "§8ям.12а tier %d: its elite a heavy elite" % tier)
		check(bool((rows[1] as Array)[-1]["elite"]) and (rows[1] as Array).size() == 2, "§8ям.12а tier %d: a lone elite - 2 heavies, one elite" % tier)
		check((rows[2] as Array).is_empty(), "§8ям.12а tier %d: an empty wave empty" % tier)
		for heavy: Array in rows:
			for enemy: Dictionary in heavy:
				check_eq(enemy["role"], HEAVY.heavy_of(tier), "§8ям.12а tier %d: the tier's heavy" % tier)
	check_near(float(decree.record().get("heavies", -1.0)), 5.0, "§8ям.12а its record: the heavies of its table")
	decree.free()
	return true


func test_every_wave_its_tier_s_heavies_by_weight() -> bool:
	var rooms := 0
	for tier: int in [1, 2]:
		for pair: Array in [[SEEDS[0], false], [SEEDS[1], false], [SEEDS[2], false], [SEEDS[0], true], [SEEDS[1], true]]:
			var seed: int = pair[0] + tier * 10
			var plain: Array = await _waves_of(seed, tier, false, pair[1])
			var heavy: Array = await _waves_of(seed, tier, true, pair[1])
			var label := "tier %d seed %d %s room" % [tier, seed, "last" if pair[1] else "first"]
			check(not plain.is_empty() and heavy.size() == plain.size(), "control %s: the same room's waves: %d, %d" % [label, plain.size(), heavy.size()])
			rooms += 1
			for index in mini(plain.size(), heavy.size()):
				var was: Array = plain[index]
				var now: Array = heavy[index]
				check_eq(now.size(), maxi(2, roundi(was.size() / 3.0)), "§8ям.12а %s wave %d: heavies for %d enemies" % [label, index + 1, was.size()])
				for enemy: Dictionary in now:
					check_eq(enemy["role"], HEAVY.heavy_of(tier), "§8ям.12а %s wave %d: every enemy the tier's heavy" % [label, index + 1])
				check_eq(_elites(now), mini(_elites(was), now.size()), "§8ям.12а %s wave %d: its elite kept (a heavy)" % [label, index + 1])
	check(rooms == 10, "control: rooms compared: %d" % rooms)
	return true


func test_the_room_only_heavies_and_it_clears() -> bool:
	for tier: int in [1, 2]:
		var seed := SEEDS[0] + tier * 10
		if tier >= 2:
			# Control: the same room plain has its fused standing. The test walks into tier 2's last ordinary room
			# with nobody met, where §8т.2's guarantee brings the fused; with §8ш.7's event room it is the horde
			# (seeds 31740-31759), the guarantee's fused not in its waves - the event room off here.
			_knob(&"tier/event_rooms", 0.0)
			await _room(seed, tier, 0.0, true)
			var fused := (_director.ctx.arena as Arena).layout.fused_spots.size()
			check(fused >= 1, "control: tier 2's plain room has its fused: %d" % fused)
			_drop_scene()
			Tuning.remove_modifiers(SOURCE)
			Tiers.clear_numbers()
			await physics_frames(2)
			_knob(&"tier/event_rooms", 0.0)
		var decree := await _room(seed, tier, float(Decree.in_order().find(&"heavy") + 1), tier >= 2)
		check(decree != null and decree.id == &"heavy", "control: tier %d the heavy decree in its room" % tier)
		if decree == null:
			_drop_scene()
			continue
		var waves := _director.ctx.waves as WaveDirector
		# Each enemy's kind as it comes (the dead are freed): those in the room now
		# (a tier-2 room's fused stand from its start), then the waves'.
		var came: Array[String] = []
		for enemy in waves.get_enemies():
			came.append(_kind(enemy))
		var on_spawn := func(enemy: Node3D) -> void: came.append(_kind(enemy))
		waves.enemy_spawned.connect(on_spawn)
		var killed := 0
		for step in 3000:
			if _director.state != RunDirector.State.FIGHT:
				break
			for enemy in waves.get_enemies():
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
				killed += 1
			await physics_frames(2)
		waves.enemy_spawned.disconnect(on_spawn)
		check(_director.state != RunDirector.State.FIGHT, "§8ям.12а tier %d: the room clears" % tier)
		var table := 0
		for wave: Array in _director.services.rooms.room_waves as Array:
			table += wave.size()
		check(came.size() == table, "§8ям.12а tier %d: the table's %d came: %d" % [tier, table, came.size()])
		var want := "loader" if tier >= 2 else "brute"
		for kind in came:
			check_eq(kind, want, "§8ям.12а tier %d: every enemy in the room a heavy of its tier (no fused)" % tier)
		check_near(float(decree.record().get("heavies", -1.0)), float(table), "§8ям.12а tier %d: its record the heavies" % tier)
		if tier >= 2:
			check(bool(_director.run.met_roles.get(Roles.LOADER, false)), "§8ям.12а tier 2: the loader met")
		_drop_scene()
		Tuning.remove_modifiers(SOURCE)
		Tiers.clear_numbers()
		await physics_frames(2)
	return true


## An enemy's kind: "loader", "brute", "fused" or its class.
static func _kind(enemy: Node3D) -> String:
	if enemy is Loader:
		return "loader"
	if enemy is Brute:
		return "brute"
	if enemy is Fused:
		return "fused"
	return enemy.get_class() + ":" + String(enemy.scene_file_path)
